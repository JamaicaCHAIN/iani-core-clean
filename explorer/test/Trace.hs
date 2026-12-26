-- | Replays blocks that the node's runtime made up at random
-- (@runtime/examples/block_trace.rs@), and compares every record.
module Main (main) where

import Control.Monad (foldM_, unless, when)
import Data.ByteString (ByteString)
import qualified Data.ByteString as Bytes
import qualified Data.ByteString.Char8 as B
import Data.Maybe (fromMaybe, isNothing)
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import System.Exit (die)

import Hash
import Ledger
import Rules
import Wire

data Replay = Replay
  { seed :: String
  , setup :: Maybe Setup
  , books :: Books
  , mined :: [ByteString]
  , txs :: [(ByteString, Amount, Bool)]
  , out :: [(Int, ByteString)] -- ^ Kept out of the block, and after how many others.
  , records :: Map ByteString ByteString
  , tally :: Map String Int
  }

main :: IO ()
main = do
  text' <- B.lines <$> B.getContents
  unless (not (null text') && last text' == B.pack "done") $ die "The trace is incomplete."
  foldM_ step (Replay "" Nothing empty [] [] [] Map.empty Map.empty) text'

step :: Replay -> ByteString -> IO Replay
step r line = case map B.unpack (B.words line) of
  ["network", n] -> pure r {seed = n, setup = Nothing, books = empty, records = Map.empty}
  ["block", item] -> pure r {mined = [bytes item], txs = [], out = [], records = Map.empty}
  ["history"] -> do
    -- The fixture starts with empty version 1 blocks to fund normal fees.
    s <- maybe (stop "Missing network rules.") pure (setup r)
    who <- maybe (stop "Missing miner.") pure (readMiner (mined r))
    let b = open (books r)
        ref = Reward (height b)
        funded = case Map.lookup ref (claims b) of
          Just (owner, _) -> act owner (Collect ref) b
          Nothing -> b
    pure r {books = seal (rules s) who 0 funded, mined = []}
  ["tx", raw, fee, ok] -> pure r {txs = (bytes raw, read fee, ok == "1") : txs r}
  ["kept-out", raw] -> pure r {out = (length (txs r), bytes raw) : out r}
  ["record", k, v] -> pure r {records = Map.insert (bytes k) (bytes v) (records r)}
  ["end"] | null (mined r), Just s <- setup r -> do
    let theirs = Map.filterWithKey (\k _ -> any (`Bytes.isPrefixOf` k) prefixes) (records r)
    unless (storage s (books r) == theirs && null (unsound (books r))) $ stop "Historical balances differ."
    pure r
  ["end"] -> maybe first (block r) (setup r)
  ["done"] -> r <$ finish (tally r)
  _ -> stop "Unreadable line."
  where
    bytes = fromMaybe (error "not hex") . unhex
    stop :: String -> IO a
    stop why = die ("Seed " ++ seed r ++ ", block " ++ show (height (books r) + 1) ++ ": " ++ why)
    first = either stop (\s -> pure r {setup = Just s}) (readGenesis (records r))

    block _ s = do
      let sent' = reverse (txs r)
      parsed <- either stop pure (mapM (\(raw, _, _) -> readTx raw) sent')
      who <- maybe (stop "No miner.") pure (readMiner (mined r))
      let size = toInteger . Bytes.length
          -- Only for calls people may not make, whose price the node gives.
          price (t, (raw, fee, _)) = case (knownCost (size raw) t, t) of
            (Just n, _) -> n
            (Nothing, Signed _ _ extra _ _) -> fee - extra - 100 * size raw
            _ -> 0
          zipped = zip parsed sent'
      (after, result) <- either stop pure (runBlock s (books r) (Block who parsed [size raw | (raw, _, _) <- sent'] (map price zipped)))
      let compareTx (t, (raw, fee, ok)) (ours, outcome) =
            when (fee /= ours || ok /= (outcome == Done)) $
              stop (kind t ++ " " ++ hex raw ++ "\n  Rust: fee " ++ show fee ++ ", " ++ show ok ++ "\n  Haskell: fee " ++ show ours ++ ", " ++ show outcome)
      sequence_ (zipWith compareTx zipped (outcomes result))
      let refuse (i, raw) = do
            t <- either stop pure (readTx raw)
            found <- maybe (stop "A refused call has no price.") pure (knownCost (size raw) t)
            case runTx (rules s) ((stages result ++ [after]) !! i) t (size raw) found of
              Left _ -> pure ()
              Right _ -> stop ("The node keeps this out, but the explorer does not: " ++ hex raw)
      mapM_ refuse [x | x@(_, raw) <- out r, Right t <- [readTx raw], knownCost (size raw) t /= Nothing]
      let expected = storage s after
          theirs = Map.filterWithKey (\k _ -> any (`Bytes.isPrefixOf` k) prefixes) (records r)
          differs = [k | k <- Map.keys (Map.union expected theirs), Map.lookup k expected /= Map.lookup k theirs]
      unless (null differs) $
        stop (unlines ("Records differ." : [hex k ++ "\n  Rust:    " ++ show (hex <$> Map.lookup k theirs) ++ "\n  Haskell: " ++ show (hex <$> Map.lookup k expected) | k <- differs]))
      let seen = [(kind t ++ (if ok then " worked" else " failed"), 1) | (t, (_, _, ok)) <- zipped]
      pure r {books = after, tally = Map.unionWith (+) (tally r) (Map.fromListWith (+) (("blocks", 1) : ("kept out", length (out r)) : seen))}

kind :: Sent -> String
kind t = case t of
  Signed _ _ _ asked _ -> case asked of
    Do at _ -> show at
    PayAndStay at _ _ -> show at
    PayAll at _ _ -> show at
    PayNobody _ -> "pay nobody"
    Refused _ -> "refused call"
  SetTime _ -> "time"
  Unsigned -> "unsigned"

finish :: Map String Int -> IO ()
finish seen = do
  mapM_ (\(what, n) -> putStrLn (what ++ ": " ++ show n)) (Map.toList seen)
  let calls = [(2, 0), (2, 3), (2, 4)] ++ [(5, i) | i <- [0 .. 6]] :: [(Int, Int)]
      expected = ["(5,7) worked", "kept out", "pay nobody failed", "refused call failed"] ++ [show c ++ end | c <- calls, end <- [" worked", " failed"], (c, end) /= ((2, 4), " failed")]
      rare = [e | e <- expected, maybe True (< 20) (Map.lookup e seen)]
  when (isNothing (Map.lookup "blocks" seen)) $ die "No blocks."
  unless (null rare) $ die ("Barely tested: " ++ show rare)
  putStrLn "The explorer and the node's runtime agree."
