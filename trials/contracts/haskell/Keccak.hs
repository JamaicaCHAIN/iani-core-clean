-- | Keccak-256, as Ethereum uses it. Written from the Keccak team's
-- specification: https://keccak.team/keccak_specs_summary.html
module Keccak (keccak256) where

import Data.Bits
import qualified Data.ByteString as B
import Data.List (foldl')
import Data.Word

-- | The state is 25 lanes, lane (x, y) at position x + 5y.
type State = [Word64]

keccak256 :: B.ByteString -> B.ByteString
keccak256 input = B.pack (concatMap bytes (take 4 final))
  where
    rate = 136
    gap = rate - B.length input `mod` rate
    padding
      | gap == 1 = [0x81]
      | otherwise = 0x01 : replicate (gap - 2) 0 ++ [0x80]
    padded = B.append input (B.pack padding)
    blocks b = if B.null b then [] else let (h, t) = B.splitAt rate b in h : blocks t
    final = foldl' absorb (replicate 25 0) (blocks padded)
    absorb state block = permute (zipWith xor state (map lane [0 .. 16] ++ replicate 8 0))
      where lane i = foldr (\k acc -> acc `shiftL` 8 .|. fromIntegral (B.index block (8 * i + k))) 0 [0 .. 7]
    bytes w = [fromIntegral (w `shiftR` (8 * k)) | k <- [0 .. 7]]

permute :: State -> State
permute s = foldl' step s constants

step :: State -> Word64 -> State
step a rc = force (iota [chi x y | y <- [0 .. 4], x <- [0 .. 4]])
  where
    c = [foldr1 xor [a !! (x + 5 * y) | y <- [0 .. 4]] | x <- [0 .. 4]]
    d = [c !! ((x + 4) `mod` 5) `xor` rotateL (c !! ((x + 1) `mod` 5)) 1 | x <- [0 .. 4]]
    theta = [v `xor` (d !! (i `mod` 5)) | (i, v) <- zip [0 ..] a]
    -- The rule is b[y, 2x + 3y] = rot(a[x, y]). For b[x', y'] that means y = x'
    -- and x = 3(y' - 3x'), because 3 is one half modulo 5.
    b = [ rotateL (theta !! i) (offsets !! i)
        | y' <- [0 .. 4], x' <- [0 .. 4]
        , let i = (3 * (y' - 3 * x')) `mod` 5 + 5 * x' ]
    chi x y = at x y `xor` (complement (at ((x + 1) `mod` 5) y) .&. at ((x + 2) `mod` 5) y)
    at x y = b !! (x + 5 * y)
    iota (v : vs) = xor v rc : vs
    iota [] = []
    force xs = foldr seq xs xs

-- | Rotation of lane (x, y), found by walking (x, y) -> (y, 2x + 3y).
offsets :: [Int]
offsets = [maybe 0 id (lookup (x, y) walk) | y <- [0 .. 4], x <- [0 .. 4]]
  where
    walk = zip path [((t + 1) * (t + 2) `div` 2) `mod` 64 | t <- [0 .. 23]]
    path = iterate (\(x, y) -> (y, (2 * x + 3 * y) `mod` 5)) (1, 0 :: Int)

-- | Round constants, from the degree-8 shift register in the specification.
constants :: [Word64]
constants = [foldr (.|.) 0 [bit (2 ^ j - 1) | j <- [0 .. 6 :: Int], rc (j + 7 * i)] | i <- [0 .. 23]]
  where
    register = iterate (\r -> let r' = r `shiftL` 1 in if testBit r' 8 then r' `xor` 0x171 else r') (1 :: Word16)
    rc t = testBit (register !! t) 0
