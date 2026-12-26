{-# LANGUAGE StrictData #-}

-- | Keeps up with a node's best chain, works out the books after every block
-- and compares them with the node's own.
module Follow
  ( World (..)
  , Entry (..)
  , Shown (..)
  , Point (..)
  , Replaced (..)
  , Options (..)
  , newWorld
  , top
  , now
  , follow
  , catchUp
  , addBlock
  , rewind
  ) where

import Control.Concurrent (threadDelay)
import Control.Exception (try)
import Control.Monad (foldM, forM, unless, when)
import qualified Data.ByteString as B
import Data.ByteString (ByteString)
import Data.IORef
import Data.List (foldl')
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import Data.Maybe (isNothing)
import System.IO (hPutStrLn, stderr)

import Hash
import Ledger
import Node
import Rules
import Wire

-- | A block as the pages show it.
data Entry = Entry
  { at :: Height
  , name :: ByteString -- ^ Its hash.
  , before :: ByteString
  , moment :: Integer -- ^ Milliseconds since 1970.
  , foundBy :: Person
  , inside :: [Shown]
  , earned :: Amount -- ^ New IANI.
  , feesPaid :: Amount
  }

data Shown = Shown
  { txName :: ByteString
  , tx :: Sent
  , cost :: Amount
  , ended :: Outcome
  , about :: Maybe ListingId -- ^ The listing it concerns.
  }

-- | Everything known once a block has run. An older one is kept as it was, so
-- undoing a block is only going back to the point before it.
data Point = Point
  { books :: Books
  , byName :: Map ByteString Height
  , byTx :: Map ByteString (Height, Int)
  , history :: Map Person [(Height, Int)] -- ^ Newest first.
  , trade :: Map ListingId [(Height, Int)] -- ^ The same, for each listing.
  }

-- | Blocks that were on the best chain and then were not.
data Replaced = Replaced
  { lost :: [Entry]
  , noticedAt :: Height
  }

data World = World
  { setup :: Setup
  , entries :: Map Height Entry
  , points :: Map Height Point
  , replaced :: [Replaced]
  , best :: Height -- ^ The node's newest block.
  , checked :: Maybe Height -- ^ Newest block whose books matched the node's.
  , differs :: [String] -- ^ Once there is anything here, following stops.
  , away :: Maybe String -- ^ Why the node cannot be read right now.
  }

data Options = Options
  { everyBlock :: Bool -- ^ Compare after every old block too. Needs a node that keeps old records.
  }

-- | How many blocks can be undone. The node never undoes as many as 4,096.
-- A longer change of chain starts again from the first block.
depth :: Integer
depth = 4200

newWorld :: Setup -> World
newWorld s = World s Map.empty (Map.singleton 0 start) [] 0 Nothing [] Nothing
  where
    start = Point empty Map.empty Map.empty Map.empty Map.empty

top :: World -> Height
top = fst . Map.findMax . points

now :: World -> Point
now = snd . Map.findMax . points

-- | Goes back to an earlier block, and remembers what was undone.
rewind :: Height -> World -> World
rewind to w
  | to >= top w = w
  | otherwise =
      w
        { entries = kept
        , points = if Map.null old then points (newWorld (setup w)) else old
        , replaced = take 100 (Replaced (Map.elems gone) (top w) : replaced w)
        , checked = if fmap (> to) (checked w) == Just True then Nothing else checked w
        }
  where
    old = Map.takeWhileAntitone (<= to) (points w)
    (kept, gone)
      | Map.null old = (Map.empty, entries w)
      | otherwise = Map.spanAntitone (<= to) (entries w)

-- | Runs the next block. The costs are for transactions 'knownCost' cannot
-- price, by their place in the block.
addBlock :: Header -> [ByteString] -> Map Int Amount -> World -> Either String World
addBlock header raw extra w = do
  sent' <- mapM readTx raw
  who <- maybe (Left "It names no miner.") Right (readMiner (logs header))
  time <- maybe (Left "It has no time.") Right (readMoment sent')
  prices <- forM (zip3 [0 ..] raw sent') $ \(i, b, t) ->
    maybe (maybe (Left "A call has no known price.") Right (Map.lookup i extra)) Right (knownCost (size b) t)
  let point = now w
      block = Block who sent' (map size raw) prices
  (after, result) <- runBlock (setup w) (books point) block
  let h = height after
      shown =
        [ Shown (blake2_256 bytes) t fee outcome (concerns b t)
        | (bytes, t, (b, (fee, outcome))) <- zip3 raw sent' (zip (stages result) (outcomes result))
        ]
      entry = Entry h (digest header) (parent header) time who shown (created result) (collected result)
      placed = zip (map ((,) h) [0 ..]) shown
      touched = [(person, ref) | ((ref, s), b) <- zip placed (stages result), person <- people b (tx s)]
      traded = [(item, ref) | (ref, s) <- placed, Just item <- [about s]]
      note m (key, ref) = Map.insertWith (++) key [ref] m
      next =
        Point
          { books = after
          , byName = Map.insert (digest header) h (byName point)
          , byTx = foldr (\(ref, s) -> Map.insert (txName s) ref) (byTx point) placed
          , history = foldl' note (history point) touched
          , trade = foldl' note (trade point) traded
          }
  pure
    w
      { entries = Map.insert h entry (entries w)
      , points = Map.dropWhileAntitone (< h - depth) (Map.insert h next (points w))
      }

size :: ByteString -> Integer
size = toInteger . B.length

-- | The listing a transaction is about, if there is one.
concerns :: Books -> Sent -> Maybe ListingId
concerns b t = case t of
  Signed _ _ _ (Do _ a) _ -> case a of
    Pay _ _ -> Nothing
    List _ -> Just (toInteger (Map.size (goods b)))
    Buy item _ -> Just item
    Send item _ _ -> Just item
    Present item _ -> Just item
    HandOver o -> orderOf <$> Map.lookup o (orders b)
    Cancel o -> orderOf <$> Map.lookup o (orders b)
    Refund item _ -> Just item
    Redeem item _ _ -> Just item
  Ordered _ _ _ (Redeem item _ _) -> Just item
  _ -> Nothing

-- | Whose page a transaction belongs on.
people :: Books -> Sent -> [Person]
people b t = case t of
  Signed me _ _ asked _ -> me : filter (/= me) (others asked)
  Ordered who _ _ (Redeem _ _ to) -> who : filter (/= who) [to]
  _ -> []
  where
    others asked = case asked of
      Do _ a -> case a of
        Pay to _ -> [to]
        Send _ to _ -> [to]
        Buy item _ -> [seller g | Just g <- [Map.lookup item (goods b)]]
        HandOver o -> [holder x | Just x <- [Map.lookup o (orders b)]]
        Cancel o -> concat [[holder x, seller g] | Just x <- [Map.lookup o (orders b)], Just g <- [Map.lookup (orderOf x) (goods b)]]
        _ -> []
      PayAndStay _ to _ -> [to]
      PayAll _ to _ -> [to]
      _ -> []

-- | Follows until something differs.
follow :: Options -> Node -> IORef World -> IO ()
follow options node ref = do
  result <- try (catchUp options node ref)
  case result of
    Left (Trouble why) -> do
      was <- away <$> readIORef ref
      when (was /= Just why) $ hPutStrLn stderr why
      modifyIORef' ref (\w -> w {away = Just why})
      threadDelay 5000000
    Right () -> modifyIORef' ref (\w -> w {away = Nothing}) >> threadDelay 1500000
  w <- readIORef ref
  when (null (differs w)) $ follow options node ref

-- | Brings the books up to the node's newest block and compares them.
catchUp :: Options -> Node -> IORef World -> IO ()
catchUp options node ref = do
  newest <- bestNumber node
  modifyIORef' ref (\w -> w {best = newest})
  w <- readIORef ref
  shared <- commonBlock node w (min newest (top w))
  when (shared < top w) $ do
    let undone = top w - shared
    putStrLn ("The chain changed: undoing " ++ show undone ++ if undone == 1 then " block." else " blocks.")
    modifyIORef' ref (rewind shared)
  from <- top <$> readIORef ref
  steps node (from + 1) newest $ \header raw -> do
    old <- readIORef ref
    let above = maybe B.empty name (Map.lookup (top old) (entries old))
    if number header /= top old + 1 || (top old > 0 && parent header /= above)
      then pure False -- The chain changed while it was being read.
      else do
        extra <- unusual node raw
        case addBlock header raw extra old of
          Left why -> do
            halt ref ["Block " ++ show (number header) ++ " breaks the rules. " ++ why]
            pure False
          Right new -> do
            writeIORef ref $! new
            when (number header `mod` 5000 == 0) $ putStrLn ("Read " ++ show (number header) ++ " of " ++ show newest ++ " blocks.")
            when (everyBlock options) $ compareBooks node ref
            null . differs <$> readIORef ref
  end <- readIORef ref
  when (null (differs end) && top end > 0 && checked end /= Just (top end)) $ compareBooks node ref

-- | The newest block both have, looking back from one we hold.
commonBlock :: Node -> World -> Height -> IO Height
commonBlock _ _ 0 = pure 0
commonBlock node w h = do
  let look = [h, h - 1 .. max 1 (h - 49)]
  theirs <- hashesAt node look
  case [n | (n, Just t) <- zip look theirs, fmap name (Map.lookup n (entries w)) == Just t] of
    n : _ -> pure n
    [] -> commonBlock node w (max 0 (h - 50))

-- | Fetches blocks in batches and hands them over one by one, until told to
-- stop.
steps :: Node -> Height -> Height -> (Header -> [ByteString] -> IO Bool) -> IO ()
steps node from to each = when (from <= to) $ do
  let end = min to (from + 63)
  hashes <- hashesAt node [from .. end]
  found <- blocksAt node [h | Just h <- takeWhile (/= Nothing) hashes]
  go <- foldM (\ok (header, raw) -> if ok then each header raw else pure False) (not (null found)) found
  when (go && length found == length hashes) $ steps node (end + 1) to each

unusual :: Node -> [ByteString] -> IO (Map Int Amount)
unusual node raw =
  Map.fromList <$> sequence [(,) i <$> costOf node bytes | (i, bytes) <- zip [0 ..] raw, Right t <- [readTx bytes], isNothing (knownCost (size bytes) t)]

-- | Compares every record. Once there are more than a few thousand, it does
-- that at every hundredth block, and in between only for what changed here
-- since the last block that matched.
compareBooks :: Node -> IORef World -> IO ()
compareBooks node ref = do
  w <- readIORef ref
  let h = top w
      constant = fixed (setup w)
      ours = Map.union constant (storage (setup w) (books (now w)))
      earlier = checked w >>= \c -> if h `mod` 100 == 0 || Map.size ours <= 5000 then Nothing else Map.lookup c (points w)
      place' = maybe B.empty name (Map.lookup h (entries w))
  keys <- case earlier of
    Just point ->
      let old = Map.union constant (storage (setup w) (books point))
       in pure (Map.keys (Map.filterWithKey (\k v -> Map.lookup k old /= Just v) ours) ++ Map.keys (Map.difference old ours))
    Nothing -> do
      theirs <- concat <$> mapM (keysUnder node place') prefixes
      pure (Map.keys (Map.union ours (Map.fromList [(k, B.empty) | k <- theirs])))
  theirs <- recordsAt node place' keys
  let wrong = [k | k <- keys, Map.lookup k ours /= Map.lookup k theirs]
      say k =
        "Record " ++ hex k ++ ": the node has " ++ maybe "nothing" hex (Map.lookup k theirs)
          ++ ", but the blocks give " ++ maybe "nothing" hex (Map.lookup k ours) ++ "."
  if null wrong
    then writeIORef ref w {checked = Just h}
    else halt ref (("The books differ from the node's after block " ++ show h ++ ".") : map say (take 20 wrong))

halt :: IORef World -> [String] -> IO ()
halt ref why = do
  unless (null why) $ mapM_ (hPutStrLn stderr) why
  modifyIORef' ref (\w -> w {differs = why})
