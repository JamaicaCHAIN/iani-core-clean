{-# LANGUAGE OverloadedStrings #-}
-- | Reads a trace from `runtime/examples/trace.rs`, works out every result
-- again with "Evm", and stops at the first difference.
module Main (main) where

import Control.Monad (foldM, unless, when)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import qualified Data.IntMap.Strict as I
import qualified Data.Map.Strict as M
import Data.List (intercalate)
import Numeric (showHex)
import System.Exit (die)

import Evm
import Keccak (keccak256)

data Check = Check
  { block :: Block
  , now :: World
  , was :: World -- ^ Before the last transaction.
  , waiting :: [Event] -- ^ Events of the last transaction not yet seen in the trace.
  , tally :: M.Map String Int
  }

main :: IO ()
main = do
  -- Known answers, so that a wrong hash cannot hide as a disagreement.
  check "Keccak of nothing" (hexed (keccak256 "")) "c5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470"
  check "Keccak of abc" (hexed (keccak256 "abc")) "4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45"
  trace <- C.lines <$> C.getContents
  end <- foldM line (Check (Block 0 0 0 0) nothing nothing [] M.empty) (zip [1 ..] trace)
  finished end
  let count k = M.findWithDefault 0 k (tally end)
  putStrLn $ "Rust and Haskell agree on " ++ show (count "D" + count "C") ++ " transactions: "
    ++ intercalate ", " [show (count k) ++ " " ++ name | (k, name) <-
      [("D", "deployments"), ("C", "calls"), ("ok", "accepted"), ("revert", "refused by the contract"), ("stop", "stopped by the machine"), ("L", "events"), ("W", "balances"), ("S", "stored values")]]
  let runs = used (now end)
      rare = [showHex op "" | op <- instructions, I.findWithDefault 0 op runs < 20]
  putStrLn $ show (sum (I.elems runs)) ++ " instructions of " ++ show (I.size runs) ++ " kinds"
  unless (null rare) $ putStrLn ("Ran fewer than 20 times: " ++ unwords rare)
  when (count "D" == 0) $ die "The trace is empty."

nothing :: World
nothing = World M.empty M.empty [] I.empty

-- | What the machine knows, apart from gas and what IANI has no use for.
instructions :: [Int]
instructions = [0x00 .. 0x0b] ++ [0x10 .. 0x1e] ++ [0x20, 0x30, 0x32, 0x33, 0x34, 0x35, 0x36, 0x37, 0x38, 0x39, 0x3b, 0x3d, 0x3e]
  ++ [0x41, 0x42, 0x43, 0x46, 0x47] ++ [0x50 .. 0x59] ++ [0x5b .. 0x9f] ++ [0xa1 .. 0xa3] ++ [0xf0, 0xf1, 0xf3, 0xf5, 0xfa, 0xfd]

finished :: Check -> IO ()
finished c = unless (null (waiting c)) $ die ("Haskell expected more events: " ++ show (waiting c))

line :: Check -> (Int, C.ByteString) -> IO Check
line c (at, text) = case C.words text of
  ["R", _] -> finished c >> pure c { now = nothing { used = used (now c) }, waiting = [] }
  ["B", n, t, who] -> pure c { block = Block (dec n) (dec t) (hex who) 42 }
  ["D", from, v, start, made, result, out] -> do
    finished c
    -- Where a person's contract lands is the chain's choice. Take its word.
    let w = fresh (now c)
        a = if made == "-" then 1 else hex made
        frame = Frame a (hex from) (dec v) B.empty (raw start) (hex from) False 0
    settle "D" w result B.empty (if result == "ok" then B.empty else raw out) (create (block c) frame w)
  ["C", from, to, v, sent, result, out] -> do
    finished c
    let w = fresh (now c)
        a = hex to
        frame = Frame a (hex from) (dec v) (raw sent) (code (account a w)) (hex from) False 0
    settle "C" w result (raw out) (raw out) (enter (block c) frame True w)
  ["L", a, topics, out] -> do
    let seen = Event (hex a) (if topics == "-" then [] else map hex (C.split ',' topics)) (raw out)
    case waiting c of
      e : rest | e == seen -> pure (counted "L" c) { waiting = rest }
      other -> bad (show (take 1 other)) (show seen)
  ["W", a, n] -> same "W" (balance (account (hex a) (now c))) (dec n)
  ["P", a, n] -> same "P" (balance (account (hex a) (now c)) - balance (account (hex a) (was c))) (dec n)
  ["S", a, k, v] -> same "S" (M.findWithDefault 0 (hex k) (storage (account (hex a) (now c)))) (hex v)
  _ -> bad "a line it can read" "another"
  where
    fresh w = w { transient = M.empty, events = [] }
    bad mine theirs = die $ "Line " ++ show at ++ ": " ++ C.unpack (C.take 300 text)
      ++ "\n  Haskell: " ++ mine ++ "\n  Rust:    " ++ theirs
    same k mine theirs = if mine == theirs then pure (counted k c) else bad (show mine) (show theirs)
    settle kind before result good refused outcome = do
      let (w, verdict, out) = case outcome of
            Done w' o -> (w', "ok", if kind == "D" then B.empty else o)
            Reverted w' o -> (w', "revert", o)
            Stopped w' -> (w', "stop", B.empty)
          theirs = if result == "ok" then good else refused
      if verdict /= result || out /= theirs
        then bad (C.unpack verdict ++ " " ++ hexed out) (C.unpack result ++ " " ++ hexed theirs)
        else pure (counted kind (counted (C.unpack result) c)) { was = before, now = w, waiting = reverse (events w) }

counted :: String -> Check -> Check
counted k c = c { tally = M.insertWith (+) k 1 (tally c) }

check :: String -> String -> String -> IO ()
check what mine right = unless (mine == right) $ die (what ++ " is " ++ mine ++ ", not " ++ right)

dec :: C.ByteString -> Integer
dec = read . C.unpack

hex :: C.ByteString -> Integer
hex = toInteger' . raw

raw :: C.ByteString -> Bytes
raw "-" = B.empty
raw s = B.pack [16 * digit (B.index s i) + digit (B.index s (i + 1)) | i <- [0, 2 .. B.length s - 2]]
  where digit c = if c >= 97 then c - 87 else c - 48

hexed :: Bytes -> String
hexed = concatMap (\b -> [d | d <- pad (showHex b "")]) . B.unpack
  where pad s = replicate (2 - length s) '0' ++ s
