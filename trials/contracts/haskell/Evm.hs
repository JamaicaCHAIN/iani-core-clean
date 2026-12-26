{-# LANGUAGE BangPatterns #-}
-- | The Ethereum machine, in Haskell: a second opinion on what a contract
-- does. Written from the published rules (the Ethereum Yellow Paper, and the
-- EIPs named below), not from the engine's source.
--
-- It does not count gas. It says what a program does when it is given enough.
module Evm where

import Data.Bits
import qualified Data.ByteString as B
import qualified Data.IntMap.Strict as I
import qualified Data.IntSet as S
import qualified Data.Map.Strict as M
import Data.Maybe (fromMaybe)

import Keccak (keccak256)

type Bytes = B.ByteString
type Address = Integer

data Account = Account
  { nonce :: !Integer
  , balance :: !Integer
  , code :: !Bytes
  , storage :: !(M.Map Integer Integer)
  }

data Event = Event Address [Integer] Bytes deriving (Eq, Show)

data World = World
  { accounts :: !(M.Map Address Account)
  , transient :: !(M.Map (Address, Integer) Integer) -- ^ EIP-1153
  , events :: [Event] -- ^ Newest first.
  , used :: !(I.IntMap Int) -- ^ How often each instruction ran, even if undone.
  }

data Block = Block { number :: Integer, seconds :: Integer, miner :: Address, chain :: Integer }

-- | One running program.
data Frame = Frame
  { self :: Address
  , sender :: Address
  , value :: Integer
  , input :: Bytes
  , program :: Bytes
  , origin :: Address
  , static :: Bool
  , depth :: Int
  }

data Outcome
  = Done World Bytes
  | Reverted World Bytes -- ^ World before the program ran, except for `used`.
  | Stopped World -- ^ Broke a rule, and took everything back.

-- ---- Numbers -------------------------------------------------------------

word :: Integer -> Integer
word = (.&. (2 ^ (256 :: Int) - 1))

signed :: Integer -> Integer
signed x = if testBit x 255 then x - 2 ^ (256 :: Int) else x

toInteger' :: Bytes -> Integer
toInteger' = B.foldl' (\acc b -> acc * 256 + fromIntegral b) 0

toBytes :: Int -> Integer -> Bytes
toBytes n x = B.pack [fromIntegral (x `shiftR` (8 * k)) | k <- [n - 1, n - 2 .. 0]]

truth :: Bool -> Integer
truth b = if b then 1 else 0

power :: Integer -> Integer -> Integer
power b e = go 1 b e
  where
    go !acc _ 0 = acc
    go !acc x n = go (if odd n then word (acc * x) else acc) (word (x * x)) (n `shiftR` 1)

-- | Part of some bytes, with zeros past the end.
slice :: Integer -> Integer -> Bytes -> Bytes
slice from size b
  | from >= fromIntegral (B.length b) = B.replicate (fromIntegral size) 0
  | otherwise = part <> B.replicate (fromIntegral size - B.length part) 0
  where part = B.take (fromIntegral size) (B.drop (fromIntegral from) b)

-- ---- Accounts ------------------------------------------------------------

blank :: Account
blank = Account 0 0 B.empty M.empty

account :: Address -> World -> Account
account a w = fromMaybe blank (M.lookup a (accounts w))

change :: Address -> (Account -> Account) -> World -> World
change a f w = w { accounts = M.insert a (f (account a w)) (accounts w) }

move :: Address -> Address -> Integer -> World -> World
move from to n =
  change to (\a -> a { balance = balance a + n }) . change from (\a -> a { balance = balance a - n })

-- | RLP of [address, nonce], hashed: the address of a contract made by CREATE.
created :: Address -> Integer -> Address
created from n = address (B.concat [B.singleton (0xc0 + fromIntegral (B.length body)), body])
  where
    body = B.concat [B.singleton 0x94, toBytes 20 from, count]
    count
      | n == 0 = B.singleton 0x80
      | n < 0x80 = B.singleton (fromIntegral n)
      | otherwise = let b = B.dropWhile (== 0) (toBytes 8 n) in B.cons (0x80 + fromIntegral (B.length b)) b

address :: Bytes -> Address
address = toInteger' . B.drop 12 . keccak256

-- ---- Calls ---------------------------------------------------------------

-- | Takes back everything except the count of instructions.
undo :: World -> World -> World
undo old new = old { used = used new }

-- | Runs a program, having moved the money that comes with it.
enter :: Block -> Frame -> Bool -> World -> Outcome
enter block frame pays before = case run block frame (if pays then paid else before) of
  Done w out -> Done w out
  Reverted w out -> Reverted (undo before w) out
  Stopped w -> Stopped (undo before w)
  where paid = move (sender frame) (self frame) (value frame) before

-- | Makes a contract at an address, by running its constructor.
create :: Block -> Frame -> World -> Outcome
create block frame before
  | taken = Stopped before
  | otherwise = case enter block frame True (change (self frame) (\a -> a { nonce = 1 }) before) of
      Done w out
        | B.length out > 24576 || B.take 1 out == B.singleton 0xef -> Stopped (undo before w)
        | otherwise -> Done (change (self frame) (\a -> a { code = out }) w) out
      Reverted w out -> Reverted (undo before w) out
      Stopped w -> Stopped (undo before w)
  where
    old = account (self frame) before
    taken = nonce old /= 0 || not (B.null (code old))

-- ---- The machine ---------------------------------------------------------

data Machine = Machine
  { pc :: !Int
  , stack :: [Integer]
  , memory :: !(I.IntMap Integer) -- ^ By byte.
  , size :: !Integer -- ^ In bytes, always whole words.
  , returned :: !Bytes -- ^ What the last call gave back.
  , world :: !World
  }

run :: Block -> Frame -> World -> Outcome
run block frame start
  | B.null (program frame) = Done start B.empty
  | otherwise = go (Machine 0 [] I.empty 0 B.empty start)
  where
    text = program frame
    me = self frame

    landings = marks 0 S.empty
    marks i !found
      | i >= B.length text = found
      | op == 0x5b = marks (i + 1) (S.insert i found)
      | op >= 0x60 && op <= 0x7f = marks (i + op - 0x5e) found
      | otherwise = marks (i + 1) found
      where op = fromIntegral (B.index text i) :: Int

    go m
      | pc m >= B.length text = Done (world m) B.empty
      | length (take 1025 (stack m)) > 1024 = Stopped (world m)
      | otherwise = step op m { world = (world m) { used = I.insertWith (+) op 1 (used (world m)) } }
      where op = fromIntegral (B.index text (pc m))

    step op m = case (op, stack m) of
      (0x00, _) -> Done w B.empty
      (0x01, a : b : s) -> push s (a + b)
      (0x02, a : b : s) -> push s (a * b)
      (0x03, a : b : s) -> push s (a - b)
      (0x04, a : b : s) -> push s (if b == 0 then 0 else a `div` b)
      (0x05, a : b : s) -> push s (if b == 0 then 0 else signed a `quot` signed b)
      (0x06, a : b : s) -> push s (if b == 0 then 0 else a `mod` b)
      (0x07, a : b : s) -> push s (if b == 0 then 0 else signed a `rem` signed b)
      (0x08, a : b : n : s) -> push s (if n == 0 then 0 else (a + b) `mod` n)
      (0x09, a : b : n : s) -> push s (if n == 0 then 0 else (a * b) `mod` n)
      (0x0a, a : b : s) -> push s (power a b)
      (0x0b, k : x : s) -> push s (extend k x)
      (0x10, a : b : s) -> push s (truth (a < b))
      (0x11, a : b : s) -> push s (truth (a > b))
      (0x12, a : b : s) -> push s (truth (signed a < signed b))
      (0x13, a : b : s) -> push s (truth (signed a > signed b))
      (0x14, a : b : s) -> push s (truth (a == b))
      (0x15, a : s) -> push s (truth (a == 0))
      (0x16, a : b : s) -> push s (a .&. b)
      (0x17, a : b : s) -> push s (a .|. b)
      (0x18, a : b : s) -> push s (a `xor` b)
      (0x19, a : s) -> push s (complement a)
      (0x1a, i : x : s) -> push s (if i > 31 then 0 else (x `shiftR` (8 * (31 - fromIntegral i))) .&. 0xff)
      (0x1b, n : x : s) -> push s (if n > 255 then 0 else x `shiftL` fromIntegral n)
      (0x1c, n : x : s) -> push s (if n > 255 then 0 else x `shiftR` fromIntegral n)
      (0x1d, n : x : s) -> push s (signed x `shiftR` (if n > 255 then 255 else fromIntegral n))
      -- EIP-7939
      (0x1e, x : s) -> push s (fromIntegral (length (takeWhile (not . testBit x) [255, 254 .. 0])))
      (0x20, at : n : s) -> touch at n m $ \m' -> pushOn m' s (toInteger' (keccak256 (peek' at n m')))
      (0x30, s) -> push s me
      (0x31, a : s) -> push s (balance (account (a .&. mask) w))
      (0x32, s) -> push s (origin frame)
      (0x33, s) -> push s (sender frame)
      (0x34, s) -> push s (value frame)
      (0x35, i : s) -> push s (toInteger' (slice i 32 (input frame)))
      (0x36, s) -> push s (len (input frame))
      (0x37, to : from : n : s) -> copy to from n s (input frame)
      (0x38, s) -> push s (len text)
      (0x39, to : from : n : s) -> copy to from n s text
      (0x3b, a : s) -> push s (len (code (account (a .&. mask) w)))
      (0x3c, a : to : from : n : s) -> copy to from n s (code (account (a .&. mask) w))
      (0x3d, s) -> push s (len (returned m))
      (0x3e, to : from : n : s)
        | from + n > len (returned m) -> Stopped w
        | otherwise -> copy to from n s (returned m)
      (0x3f, a : s) -> push s $ case M.lookup (a .&. mask) (accounts w) of
        Just found -> toInteger' (keccak256 (code found))
        Nothing -> 0
      (0x41, s) -> push s (miner block)
      (0x42, s) -> push s (seconds block)
      (0x43, s) -> push s (number block)
      (0x46, s) -> push s (chain block)
      (0x47, s) -> push s (balance (account me w))
      (0x50, _ : s) -> next m { stack = s }
      (0x51, at : s) -> touch at 32 m $ \m' -> pushOn m' s (toInteger' (peek' at 32 m'))
      (0x52, at : x : s) -> touch at 32 m $ \m' -> next (poke at (toBytes 32 x) m') { stack = s }
      (0x53, at : x : s) -> touch at 1 m $ \m' -> next (poke at (toBytes 1 x) m') { stack = s }
      (0x54, k : s) -> push s (M.findWithDefault 0 k (storage (account me w)))
      (0x55, k : x : s) -> writing $ next m { stack = s, world = change me (keep k x) w }
      (0x56, to : s) -> jump to s
      (0x57, to : c : s) -> if c == 0 then next m { stack = s } else jump to s
      (0x58, s) -> push s (fromIntegral (pc m))
      (0x59, s) -> push s (size m)
      (0x5a, s) -> push s (2 ^ (62 :: Int)) -- Plenty. See the note at the top.
      (0x5b, s) -> next m { stack = s }
      (0x5c, k : s) -> push s (M.findWithDefault 0 (me, k) (transient w))
      (0x5d, k : x : s) -> writing $ next m { stack = s, world = w { transient = M.insert (me, k) x (transient w) } }
      -- EIP-5656
      (0x5e, to : from : n : s) -> touch (max to from) n m $ \m' ->
        next (poke to (peek' from n m') m') { stack = s }
      -- EIP-3855
      (0x5f, s) -> push s 0
      (_, s)
        | op >= 0x60 && op <= 0x7f ->
            let n = op - 0x5f
             in go m { pc = pc m + 1 + n, stack = toInteger' (slice (fromIntegral (pc m) + 1) (fromIntegral n) text) : s }
        | op >= 0x80 && op <= 0x8f, x : _ <- drop (op - 0x80) s -> push s x
        | op >= 0x90 && op <= 0x9f, (a : mid, b : rest) <- splitAt (op - 0x8f) s ->
            next m { stack = b : mid ++ a : rest }
      (_, at : n : s)
        | op >= 0xa0 && op <= 0xa4, (topics, rest) <- splitAt (op - 0xa0) s, length topics == op - 0xa0 ->
            writing $ touch at n m $ \m' ->
              next m' { stack = rest, world = w { events = Event me topics (peek' at n m') : events w } }
      (0xf0, v : at : n : s) -> writing $ touch at n m $ \m' ->
        make m' s v (peek' at n m') (created me (nonce (account me w)))
      -- EIP-1014
      (0xf5, v : at : n : salt : s) -> writing $ touch at n m $ \m' ->
        let start' = peek' at n m'
         in make m' s v start' (address (B.concat [B.singleton 0xff, toBytes 20 me, toBytes 32 salt, keccak256 start']))
      (0xf1, _ : a : v : at : n : at' : n' : s)
        | v /= 0 && static frame -> Stopped w
        | otherwise -> ask m s (a .&. mask) at n at' n' v True $ \f ->
            f { self = a .&. mask, sender = me, value = v }
      (0xf4, _ : a : at : n : at' : n' : s) -> ask m s (a .&. mask) at n at' n' 0 False id
      (0xfa, _ : a : at : n : at' : n' : s) -> ask m s (a .&. mask) at n at' n' 0 True $ \f ->
        f { self = a .&. mask, sender = me, value = 0, static = True }
      (0xf3, at : n : _) -> touch at n m $ \m' -> Done (world m') (peek' at n m')
      (0xfd, at : n : _) -> touch at n m $ \m' -> Reverted (world m') (peek' at n m')
      -- Anything else is not an instruction, or found too little to work on.
      _ -> Stopped w
      where
        w = world m
        push = pushOn m
        writing continue = if static frame then Stopped w else continue
        jump to s
          | to < len text && S.member (fromIntegral to) landings = go m { pc = fromIntegral to, stack = s }
          | otherwise = Stopped w
        copy to from n s source = touch to n m $ \m' ->
          next (if n == 0 then m' else poke to (slice from n source) m') { stack = s }

    mask = 2 ^ (160 :: Int) - 1
    len = fromIntegral . B.length
    next m = go m { pc = pc m + 1 }
    pushOn m s x = next m { stack = word x : s }

    extend k x
      | k > 30 = x
      | testBit x top = x .|. (word (-1) `shiftL` top)
      | otherwise = x .&. (bit (top + 1) - 1)
      where top = 8 * fromIntegral k + 7

    keep k x a = a { storage = if x == 0 then M.delete k (storage a) else M.insert k x (storage a) }

    -- Memory grows to cover whatever is touched. The engine allows 1 MiB.
    touch at n m continue
      | n == 0 = continue m
      | at + n > 1048576 = Stopped (world m)
      | otherwise = continue m { size = max (size m) ((at + n + 31) `div` 32 * 32) }
    peek' :: Integer -> Integer -> Machine -> Bytes
    peek' at n m = B.pack [fromIntegral (I.findWithDefault 0 i (memory m)) | i <- take (fromIntegral n) [fromIntegral at ..]]
    poke at b m = m { memory = I.union (I.fromDistinctAscList (zip [fromIntegral at ..] (map fromIntegral (B.unpack b)))) (memory m) }

    -- CALL, DELEGATECALL and STATICCALL.
    ask m s a at n at' n' v pays adjust = touch at n m $ \m1 -> touch at' n' m1 $ \m2 ->
      let w = world m2
          sent = peek' at n m2
          frame' = adjust frame { input = sent, program = code (account a w), depth = depth frame + 1 }
          back out w' ok =
            let kept = B.take (fromIntegral n') out
             in next (if B.null kept then m2 else poke at' kept m2) { stack = truth ok : s, returned = out, world = w' }
       in if a >= 1 && a <= 10 && a /= 4 then error ("built-in contract " ++ show a ++ " is not written yet")
          else if v > balance (account me w) || depth frame' > 1024 then back B.empty w False
          else if a == 4 then back sent w True
          else case enter block frame' pays w of
            Done w' out -> back out w' True
            Reverted w' out -> back out w' False
            Stopped w' -> back B.empty w' False

    -- CREATE and CREATE2.
    make m s v start' a
      | v > balance (account me w0) = next m { stack = 0 : s, returned = B.empty }
      | otherwise = case create block frame' w of
          Done w' _ -> next m { stack = a : s, returned = B.empty, world = w' }
          Reverted w' out -> next m { stack = 0 : s, returned = out, world = w' }
          Stopped w' -> next m { stack = 0 : s, returned = B.empty, world = w' }
      where
        w0 = world m
        w = change me (\x -> x { nonce = nonce x + 1 }) w0
        frame' = frame { self = a, sender = me, value = v, input = B.empty, program = start', depth = depth frame + 1 }
