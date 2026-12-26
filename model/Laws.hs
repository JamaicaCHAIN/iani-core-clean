{-# LANGUAGE OverloadedStrings #-}
-- | Checks the specification in 'Spec' by running it.
--
-- First it tries every sequence of moves up to a given length, in a small world
-- with two people, one listing and four contracts. Then it takes long random
-- walks. After every move the laws in 'Spec' must hold, and every cheating
-- transaction must be refused.
--
-- The cryptography here is a stand-in: a "proof" is the secret itself, and a
-- node checks the statement directly. This tests the rules, not the proofs.
module Main (main) where

import Control.Monad (forM_, unless, when)
import Data.List (foldl', maximumBy, partition)
import qualified Data.ByteString.Char8 as B
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import Data.Ord (comparing)
import qualified Data.Set as Set
import System.Environment (getArgs)
import System.Exit (die)

import Rules (Goods (..), Listing (..), Network (..))
import Spec

-- The stand-in world ---------------------------------------------------------

ann, bea :: SecretKey
ann = "ann"
bea = "bea"

toy :: Outside
toy = Outside
  { net = Network "toy" "IANI" 100 30
  , public = ("key " <>)
  , commit = writeCoin
  , marker = \k c -> k <> shown (serial c)
  , proves = \p s -> case B.breakSubstring " for " p of
      (w, rest) -> rest == " for " <> shown (whole s) && maybe False (holds toy s) (readSecret w)
  , signed = \tx k -> sign k tx `elem` signatures tx
  , agreed = \order -> orderSignature order == signOrder order
  , weight = const 0
  , computing = const 1
  , execute = programs
  }

shown :: Show a => a -> B.ByteString
shown = B.pack . show

writeCoin :: Coin -> B.ByteString
writeCoin c = B.intercalate "," [owner c, shown (value c), shown (serial c)]

readCoin :: B.ByteString -> Maybe Coin
readCoin s = case B.split ',' s of
  [who, v, n] -> Coin who . fst <$> B.readInteger v <*> (fst <$> B.readInteger n)
  _ -> Nothing

writeSecret :: Secret -> B.ByteString
writeSecret w = B.unwords [B.intercalate ";" [k <> ":" <> writeCoin c | (k, c) <- old w], "->", B.intercalate ";" (map writeCoin (new w))]

readSecret :: B.ByteString -> Maybe Secret
readSecret s = Secret <$> mapM input (B.split ';' (B.dropEnd 1 before)) <*> mapM readCoin (B.split ';' (B.drop 3 after))
  where
    (before, after) = B.breakSubstring "->" s
    input x = let (k, c) = B.break (== ':') x in (,) k <$> readCoin (B.drop 1 c)

sign :: Key -> Tx -> Signature
sign k tx = k <> shown tx {proof = "", signatures = []}

signOrder :: Order -> Signature
signOrder order = orderFrom order <> shown order {orderSignature = ""}

programs :: Code -> Input -> Store -> Maybe (Store, [Effect])
programs program input kept = case (program, caller input) of
  -- Keeps what it is given, and returns all of it when asked.
  ("vault", Person who) | message input == "out" -> Just ("", [Pay who (balance input)])
  ("vault", _) -> Just (kept <> "+", [])
  -- Keeps one and passes the rest on.
  ("chain", _) -> Just (kept, [Ask 0 (balance input - 1) "in"])
  -- Asks for more than it has.
  ("greedy", Person who) -> Just (kept, [Pay who (balance input), Pay who 1])
  -- Never stops calling itself.
  ("loop", _) -> Just (kept, [Ask 0 0 ""])
  _ -> Nothing

-- Moves ----------------------------------------------------------------------

data Move = Time Integer | Do Tx | Cheat String Refusal Tx

-- | A person's coins, which the stand-in cryptography lets us read back.
wallet :: Ledger -> SecretKey -> [Coin]
wallet l k = [c | Just c <- map readCoin (Set.toList (coins l)), owner c == public toy k, marker toy k c `Set.notMember` spent l]

secretOf :: Key -> SecretKey
secretOf = B.drop 4

-- | Builds an honest transaction: the payer's largest coin goes in, and what
-- does not leave the pool comes back as two coins.
build :: Ledger -> SecretKey -> Integer -> Integer -> (Integer, SecretKey) -> Action -> [Tx]
build l payer out cost (gift, to) a =
  [ finish l tx (Secret from made)
  | out <= 0 || not (null mine)
  , total >= out + gift
  ]
  where
    mine = wallet l payer
    from = [(payer, maximumBy (comparing value) mine) | out > 0]
    total = sum (map (value . snd) from)
    next = toInteger (Set.size (coins l))
    made = [Coin (public toy who) v (next + i) | (i, (who, v)) <- zip [0 ..] (filter ((> 0) . snd) [(to, gift), (payer, total - out - gift)])]
    tx = Tx (genesis (net toy)) (height l + 1) [marker toy k c | (k, c) <- from] (map (commit toy) made) out cost (public toy payer) a "" []

finish :: Ledger -> Tx -> Secret -> Tx
finish _ tx w = tx {proof = writeSecret w <> " for " <> shown bare, signatures = [sign k bare | k <- signers (action tx)]}
  where bare = tx {proof = "", signatures = []}

moves :: Ledger -> [Move]
moves l =
  [Time 1, Time 30]
    ++ concat [map Do (honest p) | p <- [ann, bea]]
    ++ cheats
  where
    other p = if p == ann then bea else ann
    -- Someone else pays the fee when they have no coins of their own.
    simple p a = take 1 (build l p 1 1 (0, p) a ++ build l (other p) 1 1 (0, other p) a)
    honest p =
      concat
        [ build l p 1 1 (1, other p) Transfer
        , concat [simple p (List (public toy p) (menu l)) | p == bea, Map.size (goods l) < 4, and [height l > expiresAt (listing x) | x <- Map.elems (goods l)]]
        , concat [build l p (1 + n * price (listing x) + extra) 1 (0, p) (Buy g (public toy p) n)
                 | (g, x) <- Map.toList (goods l), (n, extra) <- [(1, 0), (2, 0), (1, 1)]]
        , concat [simple p a | ((g, who), n) <- Map.toList (units l), who == public toy p
                 , a <- [Send g who (public toy (other p)) 1, Present g who n, Refund g who n, Send g who who (n + 1)]]
        , concat [simple p a | i <- Map.keys (orders l), a <- [Fulfil (public toy p) i, Cancel (public toy p) i]]
        , concat [build l p (1 - n) 1 (0, p) (Collect who from) | ((who, from), n) <- waiting, secretOf who == p, height l >= opens from]
        , concat [build l p 0 1 (0, p) (Redeem (order who n g x)) | ((g, who), n) <- Map.toList (units l), who == public toy p, Just x <- [Map.lookup g (goods l)], height l <= expiresAt (listing x)]
        , concat [simple p (Deploy c) | p == ann, Map.null (contracts l), c <- ["vault", "greedy", "loop"]]
        , concat [simple p (Deploy "chain") | p == ann, Map.size (contracts l) == 1]
        , concat [build l p 6 1 (0, p) (Call (public toy p) c "in") | c <- Map.keys (contracts l)]
        , concat [simple p (Call (public toy p) c "out") | c <- Map.keys (contracts l)]
        ]
    -- One mined reward is enough; the rest are all alike.
    waiting = take 1 rewards ++ others
    (rewards, others) = partition (mined . snd . fst) (Map.toList (held l))
    mined o = case o of Mined _ -> True; _ -> False
    order who n g x =
      let bare = Order (genesis (net toy)) g who (seller x) n (height l + 1) (toInteger (Map.size (used l))) ""
       in bare {orderSignature = signOrder bare}

    -- Each of these breaks one rule on purpose.
    cheats =
      concat
        [ [ Cheat "pay with a coin already spent" SpentTwice tx {markers = [m], proof = proof tx}
          | tx <- take 1 (simple ann Transfer), m <- take 1 (Set.toList (spent l)) ]
        , [ Cheat "show one coin twice" SpentTwice tx {markers = concat (replicate 2 (markers tx))} | tx <- pays ]
        , [ Cheat "make more than was spent" NotProved
              (finish l tx {outputs = map (commit toy) big} (Secret [(ann, c)] big))
          | tx <- pays, c <- take 1 [maximumBy (comparing value) (wallet l ann)]
          , let big = [Coin (public toy ann) (value c + 5) 9999] ]
        , [ Cheat "hide a debt in a negative coin" NotProved
              (finish l tx {outputs = map (commit toy) debt} (Secret [(ann, c)] debt))
          | tx <- pays, c <- take 1 [maximumBy (comparing value) (wallet l ann)]
          , let debt = [Coin (public toy ann) (value c + 4) 9998, Coin (public toy bea) (-5) 9999] ]
        , [ Cheat "spend someone else's coin" NotProved
              (finish l tx {markers = [marker toy bea c], outputs = map (commit toy) mine} (Secret [(bea, c)] mine))
          | tx <- pays, c <- take 1 (wallet l ann), let mine = [Coin (public toy bea) (value c - 1) 9999] ]
        , [ Cheat "reuse a proof for another action" NotProved tx {action = Deploy "vault"} | tx <- pays ]
        , [ Cheat "take a payment meant for someone else" NotProved tx {back = "key thief"} | tx <- pays ]
        , [ Cheat "use another network" WrongNetwork (finish l tx {network = "other"} (secret tx)) | tx <- pays ]
        , [ Cheat "come after the last block" Late (finish l tx {expiry = height l - 1} (secret tx)) | tx <- pays ]
        , [ Cheat "pay no fee" FeeTooLow tx | tx <- build l ann 0 0 (0, ann) Transfer ]
        , [ Cheat "let IANI vanish" WrongPayment tx | tx <- build l ann 3 1 (0, ann) Transfer ]
        , [ Cheat "make a coin that exists" NotNew tx {outputs = take 1 (Set.toList (coins l))} | tx <- pays ]
        , [ Cheat "act for someone else" NotSigned tx {signatures = [sign (public toy bea) tx]}
          | who <- [w | ((_, w), _) <- Map.toList (units l), w /= public toy bea], tx <- take 1 (simple ann (Send 0 who (public toy bea) 1)) ]
        , [ Cheat "collect a reward early" NothingToCollect tx
          | ((who, from), n) <- take 1 [h | h@((_, o), _) <- Map.toDescList (held l), height l < opens o]
          , tx <- build l ann (1 - n) 1 (0, ann) (Collect who from) ]
        , [ Cheat "use an order twice" BadOrder tx
          | ((who, no), _) <- take 1 (Map.toList (used l)), ((g, who'), _) <- Map.toList (units l), who == who', Just x <- [Map.lookup g (goods l)]
          , let bare = (order who 1 g x) {orderNo = no, orderSignature = ""}
          , tx <- build l ann 0 1 (0, ann) (Redeem bare {orderSignature = signOrder bare}) ]
        , [ Cheat "change an order after it was signed" BadOrder tx
          | ((g, who), n) <- take 1 (Map.toList (units l)), n > 1, Just x <- [Map.lookup g (goods l)]
          , tx <- build l ann 0 1 (0, ann) (Redeem (order who 1 g x) {orderSize = 2}) ]
        ]
      where
        pays = take 1 (simple ann Transfer)
        secret tx = fromMaybe (Secret [] []) (readSecret (fst (B.breakSubstring " for " (proof tx))))

-- | A price that does not divide evenly, so rounding is tested too.
menu :: Ledger -> Listing
menu l = Listing "JERK" "One quarter jerk chicken" 7 4900 2 (height l + 3)

-- Checking -------------------------------------------------------------------

type Tally = Map.Map String Int

-- | Carries out one move, or says which law it broke.
step :: Ledger -> Move -> Either String (String, Maybe Ledger)
step l move = case move of
  Time n -> after ("time passes", iterate (open . close (public toy ann)) l !! fromInteger n)
  Do tx -> case refusals toy l tx of
    [] -> do
      let l' = apply toy l tx
      forM_ steps $ \(law, ok) -> unless (ok l tx l') (Left ("step law " ++ law ++ ": " ++ show tx))
      after (named tx, l')
    why -> Right ("honest move refused: " ++ kind tx ++ show why, Nothing)
  Cheat what why tx
    | why `elem` refusals toy l tx -> Right ("refused: " ++ what, Nothing)
    | otherwise -> Left ("a cheat got through: " ++ what ++ "\n" ++ show (refusals toy l tx))
  where
    after (what, l') = sound what l' >> Right (what, Just l')
    -- The laws are about whole blocks, so the open one is closed first.
    sound what l' = forM_ laws $ \(law, ok) -> unless (ok (close (public toy ann) l')) (Left ("law " ++ law ++ " after: " ++ what ++ "\n" ++ show l'))
    named tx = kind tx ++ (if completed tx then "" else ", not completed")
    completed tx = act toy (leaving tx - fee tx) (fee tx) (action tx) l /= Nothing

kind :: Tx -> String
kind = head . words . show . action

-- | One hundred empty blocks, so that Ann has something to spend.
start :: Ledger
start = head [apply toy l tx | tx <- build l ann (1 - n) 1 (0, ann) (Collect (public toy ann) (Mined 1))]
  where
    l = open (iterate (fromMaybe empty . block toy (public toy ann) []) empty !! 100)
    n = amountHeld (public toy ann) (Mined 1) l

-- | Places to begin: with nothing for sale, with two units bought, and with
-- two contracts running.
starts :: [Ledger]
starts = [start, first "Buy" (first "Buy" shop), first "Deploy" (first "Deploy" start)]
  where
    shop = first "List" start
    first what l = head [apply toy l tx | Do tx <- moves l, kind tx == what, not (failed l tx)]
    failed l tx = act toy (leaving tx - fee tx) (fee tx) (action tx) l == Nothing

-- | Every state that can be reached, one move further out each time.
explore :: Int -> (Tally, Int) -> Set.Set Ledger -> [Ledger] -> Either String (Tally, Int)
explore 0 done _ _ = Right done
explore depth (tally, found) seen edge = do
  results <- concat <$> mapM (\l -> mapM (step l) (moves l)) edge
  let tally' = foldl' (\t (what, _) -> Map.insertWith (+) what 1 t) tally results
      fresh = Set.fromList [l | (_, Just l) <- results] `Set.difference` seen
  explore (depth - 1) (tally', found + Set.size fresh) (Set.union seen fresh) (Set.toList fresh)

-- | A long walk, choosing each move with a simple random number generator.
walk :: Int -> Integer -> Tally -> Ledger -> Either String Tally
walk 0 _ tally _ = Right tally
walk n seed tally l = do
  let (cheats, options) = partition isCheat (moves l)
      seed' = (seed * 6364136223846793005 + 1442695040888963407) `mod` 2 ^ (64 :: Int)
      pick = options !! fromInteger ((seed' `div` 2 ^ (33 :: Int)) `mod` toInteger (length options))
      cheat = cheats !! fromInteger (seed' `mod` toInteger (length cheats))
  (tried, _) <- if null cheats then Right ("", Nothing) else step l cheat
  (what, l') <- step l pick
  walk (n - 1) seed' (foldr (\k -> Map.insertWith (+) k 1) tally (what : [tried | not (null cheats)])) (fromMaybe l l')
  where isCheat m = case m of Cheat {} -> True; _ -> False

main :: IO ()
main = do
  args <- map read <$> getArgs
  let (depth, walks) = case args of
        [d, w] -> (d, w)
        _ -> (4, 300)
  (small, found) <- either die pure (explore depth (Map.empty, length starts) (Set.fromList starts) starts)
  long <- either die pure (foldl' (\t seed -> t >>= \t' -> walk 80 (toInteger seed) t' (starts !! (seed `mod` length starts))) (Right Map.empty) [1 .. walks])
  let tally = Map.unionWith (+) small long
  forM_ (Map.toList tally) $ \(what, n) -> putStrLn (what ++ replicate (max 1 (52 - length what)) ' ' ++ show n)
  let kinds = ["Transfer", "List", "Buy", "Send", "Present", "Fulfil", "Cancel", "Redeem", "Refund", "Collect", "Deploy", "Call"]
      missing = [k | k <- kinds, Map.notMember k tally]
      wrong = [k | k <- Map.keys tally, take 6 k == "honest"]
      unseen = [show r | r <- [minBound .. maxBound :: Refusal], r `notElem` tested]
      tested = [SpentTwice, NotProved, WrongNetwork, Late, FeeTooLow, WrongPayment, NotNew, NotSigned, NothingToCollect, BadOrder]
      cheated = length [k | k <- Map.keys tally, take 7 k == "refused"]
  unless (null missing) $ die ("Never done: " ++ unwords missing)
  unless (null wrong) $ die (unlines wrong)
  unless (null unseen) $ die ("Never refused for: " ++ unwords unseen)
  when (cheated < 16) $ die ("Only " ++ show cheated ++ " kinds of cheating were tried.")
  putStrLn $
    "All laws hold in the " ++ show found ++ " states within " ++ show depth ++ " moves of " ++ show (length starts) ++ " starting points, and on "
      ++ show walks ++ " walks of 80 moves."
