{-# LANGUAGE OverloadedStrings #-}
-- | A small model checker. It takes the compiled contract, tries every
-- sequence of actions up to a given length, and checks the money rules after
-- each one. A broken rule is shown with the shortest sequence that breaks it.
--
--     explore <length>
module Main (main) where

import Control.Monad (foldM)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import qualified Data.Map.Strict as M
import qualified Data.Set as S
import qualified Data.IntMap.Strict as I
import System.Environment (getArgs)
import System.Exit (die)

import Evm
import Keccak (keccak256)

data State = State { height :: Integer, chainState :: World }

type Action = (String, State -> State)
type Rule = (String, State -> Bool)

seller, ann, ben, stall, box, thief :: Address
[seller, ann, ben, stall, box, thief] = [0x5e11e4, 0xa44, 0xbe4, 0x57a11, 0xb0c5, 0x7417ef]

price, units :: Integer
price = 100
units = 3

main :: IO ()
main = do
  [size] <- map read <$> getArgs
  built <- M.fromList . map ((\w -> (head w, unhex (w !! 1))) . C.words) . C.lines <$> C.readFile "contracts/built.txt"
  let make at who args name s = case create (blockAt s) (frameTo at who 0 B.empty) { program = built M.! name <> args } (chainState s) of
        Done w _ -> s { chainState = w }
        _ -> error "does not deploy"
      start = State 1 (World M.empty M.empty [] I.empty)
      shop = make stall seller (B.concat (map num [seller, 160, price, units, 1, 6]) <> B.take 32 ("Apples" <> B.replicate 32 0)) "Stall" start
  found <- explore size shop stallActions stallRules
  either (die . ("Stall: " ++)) (\n -> putStrLn ("Stall: " ++ show n ++ " different situations, every rule holds in all of them")) found
  -- A checker that never complains proves nothing, so give it a bad contract.
  let careless = make thief ann (num box) "CarelessThief" (make box seller B.empty "Careless" start)
  bad <- explore size careless carelessActions carelessRules
  case bad of
    Left why -> putStrLn ("Careless, which is wrong on purpose: " ++ why)
    Right _ -> die "Careless: the checker missed the mistake"

explore :: Int -> State -> [Action] -> [Rule] -> IO (Either String Int)
explore size start actions rules = go 0 (S.singleton (key start)) [([], start)]
  where
    go n seen now
      | (path, name) : _ <- [(p, r) | (p, s) <- now, (r, ok) <- rules, not (ok s)] =
          pure (Left ("breaks \"" ++ name ++ "\" after: " ++ show (reverse path)))
      | n == size || null now = pure (Right (S.size seen))
      | otherwise = do
          (seen', next) <- foldM visit (seen, []) [(name : p, act s) | (p, s) <- now, (name, act) <- actions]
          go (n + 1) seen' (reverse next)
    visit (seen, out) (p, s)
      | S.member k seen = pure (seen, out)
      | otherwise = pure (S.insert k seen, (p, s) : out)
      where k = key s
    key s = (height s, [(a, balance x, M.toList (storage x)) | (a, x) <- M.toList (accounts (chainState s))])

-- ---- The stall -----------------------------------------------------------

stallActions :: [Action]
stallActions =
  ("a block passes", \s -> s { height = height s + 1 })
    : [(name ++ " buys " ++ show n ++ " paying " ++ show paid, send who stall paid "buy(uint256)" [n])
        | (name, who) <- [("Ann", ann), ("Ben", ben)], (n, paid) <- [(1, price), (2, 2 * price), (2, price), (0, 0)]]
    ++ [("Ann sends Ben 1", send ann stall 0 "transfer(address,uint256)" [ben, 1])]
    ++ [("Ann sends herself 1", send ann stall 0 "transfer(address,uint256)" [ann, 1])]
    ++ [(name ++ " presents " ++ show n, send who stall 0 "present(uint64)" [n]) | (name, who) <- people, n <- [1, 2]]
    ++ [(name ++ " says order " ++ show i ++ " was handed over", send who stall 0 "fulfil(uint256)" [i])
        | (name, who) <- ("The seller", seller) : take 1 people, i <- [0, 1]]
    ++ [(name ++ " cancels order " ++ show i, send who stall 0 "cancel(uint256)" [i]) | (name, who) <- people, i <- [0, 1]]
  where people = [("Ann", ann), ("Ben", ben)]

stallRules :: [Rule]
stallRules =
  [ ("the stall holds exactly the price of every unit not yet handed over", \s -> held s == price * ask s "supply()" [])
  , ("every unit is on sale, owned, presented or finished", \s ->
      ask s "supply()" [] == sum [ask s "balanceOf(address)" [p] | p <- [seller, ann, ben]] + sum (map (openUnits s) (orders s)))
  , ("the seller got the price of what was handed over, and nothing else", \s -> purse seller s == ask s "taken()" [])
  , ("no IANI appears or disappears", \s -> held s + sum [purse p s | p <- [seller, ann, ben]] == 0)
  , ("a buyer whose goods never come gets all the money back", \s ->
      let late = foldl (\t (who, n) -> if n == 0 then t else send who stall 0 "present(uint64)" [n] t) s
                   [(p, ask s "balanceOf(address)" [p]) | p <- [seller, ann, ben]]
          after = late { height = height late + 5 }
          final = foldl (\t i -> send (ask after "orders(uint256)" [i]) stall 0 "cancel(uint256)" [i] t) after (orders after)
       in held final == 0 && purse seller final == purse seller s)
  ]
  where
    held = purse stall
    orders s = [0 .. ask s "orderCount()" [] - 1]
    openUnits s i = let o = askAll s "orders(uint256)" [i] in part 1 o * part 3 o

carelessActions :: [Action]
carelessActions =
  [ ("Ben saves 100", send ben box 100 "save()" [])
  , ("the thief gets 50", \s -> s { chainState = move ann thief 50 (chainState s) })
  , ("the thief goes to work", send ann thief 0 "go()" [])
  , ("Ben takes his money out", send ben box 0 "takeOut()" [])
  ]

carelessRules :: [Rule]
carelessRules = [("the box holds what people saved", \s -> purse box s >= sum [first (view s box "saved(address)" [p]) | p <- [ben, thief]])]

-- ---- Talking to contracts ------------------------------------------------

blockAt :: State -> Block
blockAt s = Block (height s) (1000 * height s) seller 42

frameTo :: Address -> Address -> Integer -> B.ByteString -> Frame
frameTo to who v text = Frame to who v text B.empty who False 0

purse :: Address -> State -> Integer
purse a = balance . account a . chainState

num :: Integer -> B.ByteString
num = toBytes 32

outcome :: State -> Address -> Address -> Integer -> String -> [Integer] -> Outcome
outcome s who to v name args = enter (blockAt s) f { program = code (account to w) } True w
  where
    w = (chainState s) { events = [], transient = M.empty }
    f = frameTo to who v (B.take 4 (keccak256 (C.pack name)) <> B.concat (map num args))

send :: Address -> Address -> Integer -> String -> [Integer] -> State -> State
send who to v name args s = s { chainState = case outcome s who to v name args of
  Done w _ -> w
  Reverted w _ -> w
  Stopped w -> w }

view :: State -> Address -> String -> [Integer] -> B.ByteString
view s to name args = case outcome s 0 to 0 name args of
  Done _ out -> out
  _ -> error (name ++ " refused to answer")

ask :: State -> String -> [Integer] -> Integer
ask s name args = first (askAll s name args)

askAll :: State -> String -> [Integer] -> B.ByteString
askAll s = view s stall

first :: B.ByteString -> Integer
first = part 0

part :: Integer -> B.ByteString -> Integer
part i = toInteger' . slice (32 * i) 32

unhex :: C.ByteString -> B.ByteString
unhex s = B.pack [16 * digit (B.index s i) + digit (B.index s (i + 1)) | i <- [0, 2 .. B.length s - 2]]
  where digit c = if c >= 97 then c - 87 else c - 48
