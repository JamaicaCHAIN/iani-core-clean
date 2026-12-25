{-# LANGUAGE DataKinds #-}
{-# LANGUAGE PackageImports #-}

-- | The hashes and address format the node uses.
module Hash
  ( blake2_128
  , blake2_256
  , twox64
  , twox128
  , toAddress
  , fromAddress
  , hex
  , unhex
  ) where

-- Where the older cryptonite is installed too, it has a module of this name.
import "crypton" Crypto.Hash (Blake2b, Digest, hash)
import Data.Bits (rotateL, shiftL, shiftR, xor, (.|.))
import qualified Data.ByteArray as Memory
import qualified Data.ByteString as B
import Data.ByteString (ByteString)
import qualified Data.ByteString.Char8 as C
import Data.Char (digitToInt, isHexDigit)
import Data.List (foldl')
import Data.Word (Word64)

blake2_128, blake2_256, blake2_512 :: ByteString -> ByteString
blake2_128 = Memory.convert . (hash :: ByteString -> Digest (Blake2b 128))
blake2_256 = Memory.convert . (hash :: ByteString -> Digest (Blake2b 256))
blake2_512 = Memory.convert . (hash :: ByteString -> Digest (Blake2b 512))

-- | Two xxHash64 results with seeds 0 and 1. Names a place in storage; it is
-- not a secure hash.
twox128 :: ByteString -> ByteString
twox128 s = little (xxh64 0 s) <> little (xxh64 1 s)

twox64 :: ByteString -> ByteString
twox64 = little . xxh64 0

little :: Word64 -> ByteString
little w = B.pack [fromIntegral (w `shiftR` (8 * i)) | i <- [0 .. 7]]

-- | xxHash64, from its published specification.
xxh64 :: Word64 -> ByteString -> Word64
xxh64 seed input = avalanche (tailBytes (body + fromIntegral (B.length input)) rest)
  where
    p1 = 11400714785074694791
    p2 = 14029467366897019727
    p3 = 1609587929392839161
    p4 = 9650029242287828579
    p5 = 2870177450012600261

    (body, rest)
      | B.length input < 32 = (seed + p5, input)
      | otherwise = stripes (seed + p1 + p2, seed + p2, seed, seed - p1) input

    stripes (a, b, c, d) s
      | B.length s >= 32 =
          stripes (rnd a (word s 0), rnd b (word s 8), rnd c (word s 16), rnd d (word s 24)) (B.drop 32 s)
      | otherwise =
          let start = rotateL a 1 + rotateL b 7 + rotateL c 12 + rotateL d 18
           in (foldl' merge start [a, b, c, d], s)

    rnd acc lane = rotateL (acc + lane * p2) 31 * p1
    merge acc lane = (acc `xor` rnd 0 lane) * p1 + p4

    tailBytes h s
      | B.length s >= 8 = tailBytes (rotateL (h `xor` rnd 0 (word s 0)) 27 * p1 + p4) (B.drop 8 s)
      | B.length s >= 4 = tailBytes (rotateL (h `xor` (number (B.take 4 s) * p1)) 23 * p2 + p3) (B.drop 4 s)
      | otherwise = B.foldl' (\acc byte -> rotateL (acc `xor` (fromIntegral byte * p5)) 11 * p1) h s

    avalanche h0 =
      let h1 = (h0 `xor` (h0 `shiftR` 33)) * p2
          h2 = (h1 `xor` (h1 `shiftR` 29)) * p3
       in h2 `xor` (h2 `shiftR` 32)

    word s at = number (B.take 8 (B.drop at s))
    number = B.foldr' (\byte acc -> acc `shiftL` 8 .|. fromIntegral byte) 0

-- | An account as people write it: base 58, with a network prefix and a
-- checksum.
toAddress :: ByteString -> String
toAddress account = base58 (body <> checksum body)
  where
    body = B.cons 42 account

fromAddress :: String -> Maybe ByteString
fromAddress text = do
  n <- foldl' digit (Just 0) text
  let bytes = B.pack (reverse (littleBytes n))
      body = B.take 33 bytes
  if B.length bytes == 35 && B.head bytes == 42 && B.drop 33 bytes == checksum body
    then Just (B.drop 1 body)
    else Nothing
  where
    digit acc c = (\a i -> a * 58 + i) <$> acc <*> lookup c (zip alphabet [0 :: Integer ..])
    littleBytes 0 = []
    littleBytes n = fromInteger (n `mod` 256) : littleBytes (n `div` 256)

checksum :: ByteString -> ByteString
checksum body = B.take 2 (blake2_512 (C.pack "SS58PRE" <> body))

base58 :: ByteString -> String
base58 bytes = go (B.foldl' (\acc b -> acc * 256 + toInteger b) 0 bytes) ""
  where
    go 0 out = out
    go n out = go (n `div` 58) (alphabet !! fromInteger (n `mod` 58) : out)

alphabet :: String
alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"

-- | With @0x@ in front, as the node writes it.
hex :: ByteString -> String
hex = ("0x" ++) . concatMap byte . B.unpack
  where
    byte b = [digits !! fromIntegral (b `shiftR` 4), digits !! fromIntegral (b `mod` 16)]
    digits = "0123456789abcdef"

unhex :: String -> Maybe ByteString
unhex text = case text of
  '0' : 'x' : digits | even (length digits), all isHexDigit digits -> Just (B.pack (pairs digits))
  _ -> Nothing
  where
    pairs (a : b : more) = fromIntegral (16 * digitToInt a + digitToInt b) : pairs more
    pairs _ = []
