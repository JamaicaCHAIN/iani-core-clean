-- | The node's binary format (SCALE): reading blocks and transactions, and
-- writing the records the node should have in its storage.
module Wire
  ( -- * Reading
    Sent (..)
  , Wanted (..)
  , readTx
  , readMiner
  , readMoment
  , decode
  , compact
  , text
  , u32
  , u64
    -- * Writing
  , putCompact
  , putU32
  , putU64
  , putU128
  , putText
  , putListing
  ) where

import Control.Monad (unless, void)
import Data.Binary.Get
import Data.Bits (shiftR, testBit, (.&.))
import qualified Data.ByteString as B
import Data.ByteString (ByteString)
import qualified Data.ByteString.Char8 as C
import qualified Data.ByteString.Lazy as L

import Rules (Action (..), Amount, Listing (..), Person)

-- | A transaction as it stands in a block.
data Sent
  = -- | Not sent by anyone. The only one the node allows sets the time, in
    -- milliseconds since 1970.
    SetTime Integer
  | -- | Paid for and signed.
    Signed
      { sender :: Person
      , count :: Integer
      , tip :: Amount
      , wanted :: Wanted
      , expires :: Bool -- ^ Whether it was only valid for a while.
      }
  | -- | An order its holder signed, to redeem units in one step. Nobody signs
    -- or pays for the transaction that carries it.
    Ordered
      { orderedBy :: Person
      , orderNumber :: Integer
      , lastBlock :: Integer
      , asks :: Action
      }
  | -- | Allowed by the format, but with nobody behind it, so it can do nothing.
    Unsigned

-- | What a transaction asks for, with the call's place in the runtime. That
-- decides what running it costs.
data Wanted
  = Do (Int, Int) Action
  | -- | A payment that may not empty the account.
    PayAndStay (Int, Int) Person Amount
  | -- | Everything the sender has. 'True' leaves the smallest amount behind.
    PayAll (Int, Int) Person Bool
  | -- | A payment to something that is not an account. It always fails.
    PayNobody (Int, Int)
  | -- | A call that people may not make. It fails, but still costs a fee.
    Refused (Int, Int)

-- | Reads one transaction, with its length in front.
readTx :: ByteString -> Either String Sent
readTx = decode $ do
  size <- compact
  left <- L.length <$> lookAhead getRemainingLazyByteString
  unless (toInteger left == size) $ fail "a transaction has the wrong length"
  version <- getWord8
  case version of
    0x84 -> do
      from <- account >>= maybe (fail "a sender is not an account") pure
      signature
      brief <- limited
      Signed from <$> compact <*> compact <*> call <*> pure brief
    -- Without a sender, but with the same extras as a signed one. The node only
    -- lets one of these into a block if it carries a good order.
    0x45 -> do
      extras <- getWord8
      unless (extras == 0) $ fail "an unknown kind of transaction"
      _ <- limited
      _ <- compact
      _ <- compact
      place <- (,) <$> getWord8 <*> getWord8
      case place of
        (5, 7) -> order <* signature
        _ -> Unsigned <$ getRemainingLazyByteString
    _ | version .&. 0x7f `elem` [4, 5], not (testBit version 7), version < 0x40 -> do
      place <- (,) <$> getWord8 <*> getWord8
      case place of
        (1, 0) -> SetTime <$> compact
        _ -> pure Unsigned
    _ -> Unsigned <$ getRemainingLazyByteString

signature :: Get ()
signature = do
  scheme <- getWord8
  case scheme of
    0 -> skip 64
    1 -> skip 64
    2 -> skip 65
    _ -> fail "an unknown kind of signature"

-- | Whether a transaction is only valid for a while.
limited :: Get Bool
limited = do
  era <- getWord8
  unless (era == 0) $ skip 1
  pure (era /= 0)

order :: Get Sent
order = do
  item <- u64
  units <- u64
  who <- getByteString 32
  to <- getByteString 32
  number <- u64
  end <- u64
  pure (Ordered who number end (Redeem item units to))

call :: Get Wanted
call = do
  pallet <- fromIntegral <$> getWord8
  index <- fromIntegral <$> getWord8
  let place = (pallet, index)
      pay make = account >>= maybe (PayNobody place <$ getRemainingLazyByteString) make
  case place of
    (2, 0) -> pay (\to -> Do place . Pay to <$> compact)
    (2, 3) -> pay (\to -> PayAndStay place to <$> compact)
    (2, 4) -> pay (\to -> PayAll place to . (/= 0) <$> getWord8)
    (5, 0) -> Do place . List <$> getListing
    (5, 1) -> Do place <$> (Buy <$> u64 <*> u64)
    (5, 2) -> Do place <$> (Send <$> u64 <*> getByteString 32 <*> u64)
    (5, 3) -> Do place <$> (Present <$> u64 <*> u64)
    (5, 4) -> Do place . HandOver <$> u64
    (5, 5) -> Do place . Cancel <$> u64
    (5, 6) -> Do place <$> (Refund <$> u64 <*> u64)
    _ -> Refused place <$ getRemainingLazyByteString

-- | An account can be written in several ways. The chain accepts one.
account :: Get (Maybe Person)
account = do
  kind <- getWord8
  case kind of
    0 -> Just <$> getByteString 32
    1 -> pure Nothing
    2 -> Nothing <$ text
    3 -> Nothing <$ skip 32
    4 -> Nothing <$ skip 20
    _ -> fail "an unknown kind of account"

getListing :: Get Listing
getListing = Listing <$> text <*> text <*> u128 <*> (toInteger <$> getWord16le) <*> u64 <*> u64

-- | The account named in a block's proof of work, from the header's logs.
readMiner :: [ByteString] -> Maybe Person
readMiner logs = case [who | Right who <- map (decode named) logs] of
  who : _ -> Just who
  [] -> Nothing
  where
    named = do
      kind <- getWord8
      engine <- getByteString 4
      unless (kind == 6 && engine == C.pack "pow_") $ fail "another kind of log"
      void compact
      who <- getByteString 32
      who <$ getRemainingLazyByteString

-- | A block's time in milliseconds.
readMoment :: [Sent] -> Maybe Integer
readMoment sent = case [t | SetTime t <- sent] of
  t : _ -> Just t
  [] -> Nothing

-- | Reads something that must take up all the bytes given.
decode :: Get a -> ByteString -> Either String a
decode get bytes = case runGetOrFail (get <* end) (L.fromStrict bytes) of
  Left (_, _, why) -> Left why
  Right (_, _, a) -> Right a
  where
    end = isEmpty >>= \done -> unless done (fail "bytes left over")

text :: Get ByteString
text = compact >>= getByteString . fromInteger

u32, u64, u128 :: Get Integer
u32 = toInteger <$> getWord32le
u64 = toInteger <$> getWord64le
u128 = (\low high -> low + high * 2 ^ (64 :: Int)) <$> u64 <*> u64

-- | A whole number that takes fewer bytes when it is small.
compact :: Get Integer
compact = do
  first <- lookAhead getWord8
  case first .&. 3 of
    0 -> toInteger . (`shiftR` 2) <$> getWord8
    1 -> toInteger . (`shiftR` 2) <$> getWord16le
    2 -> toInteger . (`shiftR` 2) <$> getWord32le
    _ -> little <$> (skip 1 >> getByteString (fromIntegral (first `shiftR` 2) + 4))
  where
    little = B.foldr' (\b acc -> acc * 256 + toInteger b) 0

putCompact :: Integer -> ByteString
putCompact n
  | n < 2 ^ (6 :: Int) = little 1 (n * 4)
  | n < 2 ^ (14 :: Int) = little 2 (n * 4 + 1)
  | n < 2 ^ (30 :: Int) = little 4 (n * 4 + 2)
  | otherwise =
      let size = head [s | s <- [4 ..], n < 256 ^ s]
       in B.cons (fromIntegral ((size - 4) * 4 + 3)) (little size n)

-- | A number in a fixed count of bytes, smallest first.
little :: Int -> Integer -> ByteString
little size n = B.pack [fromInteger (n `div` 256 ^ i) | i <- [0 .. size - 1]]

putU32, putU64, putU128 :: Integer -> ByteString
putU32 = little 4
putU64 = little 8
putU128 = little 16

putText :: ByteString -> ByteString
putText s = putCompact (toInteger (B.length s)) <> s

putListing :: Listing -> ByteString
putListing l =
  B.concat
    [ putText (symbol l)
    , putText (redeemsFor l)
    , putU128 (price l)
    , little 2 (upfrontShare l)
    , putU64 (maxUnits l)
    , putU64 (expiresAt l)
    ]
