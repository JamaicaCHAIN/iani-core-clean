-- | What the networked node does with a block, worked out from the block alone.
--
-- The rules for goods and payments are 'Rules', the same ones that are tested
-- against the Rust. This adds what only the node has: fees for computation,
-- failed transactions that still pay, and what it remembers about accounts that
-- are empty.
module Ledger
  ( Block (..)
  , Result (..)
  , Outcome (..)
  , Setup (..)
  , readGenesis
  , runBlock
  , runTx
  , knownCost
  , storage
  , prefixes
  ) where

import Control.Monad (foldM)
import qualified Data.ByteString as B
import Data.ByteString (ByteString)
import qualified Data.ByteString.Char8 as C
import Data.List ((\\))
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)

import Hash
import Rules
import Wire

data Block = Block
  { miner :: Person
  , sent :: [Sent]
  , sizes :: [Integer] -- ^ Bytes in each transaction.
  , costs :: [Amount] -- ^ What running each one costs.
  }

data Outcome = Done | Failed [Refusal]
  deriving (Eq, Show)

data Result = Result
  { outcomes :: [(Amount, Outcome)] -- ^ Fee paid, and whether it worked.
  , stages :: [Books] -- ^ The books as each transaction found them.
  , collected :: Amount -- ^ All fees.
  , created :: Amount -- ^ New IANI.
  }

-- | What a network's first block fixes.
data Setup = Setup
  { rules :: Network
  , legacy :: Bool
  , spacing :: Integer -- ^ Seconds a block should take.
  , escrowAccount, rewardsAccount :: Person
    -- ^ Accounts of the chain itself: one holds the IANI behind goods tokens,
    -- the other the rewards that are still waiting.
  , fixed :: Map ByteString ByteString -- ^ The records that say so. They never change.
  }

-- | Reads the rules from the first block's storage, so that they come from the
-- chain file and not from a node.
readGenesis :: Map ByteString ByteString -> Either String Setup
readGenesis first = do
  (wait, seconds) <- entry "Mining" "NetworkRules" $ do
    seconds <- u64
    _halfLife <- u64
    _target <- (,,,) <$> u64 <*> u64 <*> u64 <*> u64
    wait <- u32
    pure (wait, seconds)
  window <- entry "Goods" "RedemptionWindow" u64
  (version, name) <- entry "System" "LastRuntimeUpgrade" ((,) <$> compact <*> text)
  (coin, escrow, waiting) <- case C.unpack name of
    "iani" -> Right ("IANI", "goods/es", "mine/pot")
    -- The first test network began before the rename.
    "jamaicachain" -> Right ("JMC", "jmc/good", "jmc/mine")
    other -> Left ("These rules are for IANI, not for " ++ show other ++ ".")
  let kept = [place "Mining" "NetworkRules", place "Goods" "RedemptionWindow", place "System" "LastRuntimeUpgrade"]
  pure (Setup (Network B.empty (C.pack coin) wait window) (version == 1) seconds (chainAccount escrow) (chainAccount waiting) (Map.filterWithKey (\k _ -> k `elem` kept) first))
  where
    entry pallet item get = case Map.lookup (place pallet item) first of
      Nothing -> Left ("The first block has no " ++ pallet ++ " " ++ item ++ ".")
      Just bytes -> decode get bytes

-- | What running a transaction costs, given its size in bytes. The node counts
-- work in units that stand for a picosecond on one reference computer, and
-- charges 1 atomic unit for 10,000 of them. These are placeholders in the
-- node until they are measured. 'Nothing' is a call people may not make.
knownCost :: Integer -> Sent -> Maybe Amount
knownCost size t = case t of
  Signed _ _ _ asked limited -> (\n -> charged reading + charged (checking + n + (if limited then 98000 else 0))) <$> work asked
  _ -> Just 0
  where
    charged = (`div` 10000)
    reading = 108157000 + 124515 * size
    checking = 357883000
    work asked = case asked of
      Do at _ -> Map.lookup at calls
      PayAndStay at _ _ -> Map.lookup at calls
      PayAll at _ _ -> Map.lookup at calls
      PayNobody at -> Map.lookup at calls
      Refused _ -> Nothing

calls :: Map (Int, Int) Integer
calls =
  Map.fromList $
    [((2, 0), 181695000), ((2, 3), 169635000), ((2, 4), 179674000)]
      ++ [((5, i), 1100000000) | i <- [0 .. 7]]

-- | Runs a block. 'Left' means no honest node could have made it.
runBlock :: Setup -> Books -> Block -> Either String (Books, Result)
runBlock setup before block = do
  (after, results) <- foldM next (start, []) (zip3 (sent block) (sizes block) (costs block))
  let ran = reverse results
      fees = sum [fee | (_, (fee, _)) <- ran]
      done = seal net (miner block) fees after
      result = Result (map snd ran) (map fst ran) fees (subsidy (height done))
  case unsound done of
    [] -> Right (done, result)
    why -> Left (unlines why)
  where
    net = rules setup
    start = releaseLegacy (open before)
    -- Version 1 paid at maturity and on each successful goods operation.
    releaseLegacy b
      | legacy setup = Map.foldlWithKey' release b (claims b)
      | otherwise = b
    release b ref (owner, _)
      | available b owner ref > 0 = act owner (Collect ref) b
      | otherwise = b
    next (books, results) (tx, size, cost) = do
      (after, outcome) <- runTx net books tx size cost
      Right (releaseLegacy (forgetLegacy tx after), (books, outcome) : results)
    -- Version 1 forgot an account that was empty, and with it the count of its
    -- transactions. Version 2 keeps the count (open question J).
    forgetLegacy (Signed me _ _ _ _) b
      | legacy setup, coinsOf b me == 0 = b {counters = Map.delete me (counters b)}
    forgetLegacy _ b = b

-- | Runs one transaction. 'Left' if it may not be in a block at all.
runTx :: Network -> Books -> Sent -> Integer -> Amount -> Either String (Books, (Amount, Outcome))
runTx net books tx size cost = case tx of
  SetTime _ -> Right (books, (0, Done))
  Unsigned -> Right (books, (0, Failed []))
  Signed me counted extra asked _
    | counted /= counterOf books me -> Left ("Transaction " ++ show counted ++ " of " ++ toAddress me ++ " is out of order.")
    | Do _ (Collect ref) <- asked, available books me ref == 0 -> Left "This amount cannot be collected."
    | Do _ (Collect ref) <- asked, available books me ref < fee -> Left "The held amount cannot cover the fee."
    | Do _ (Collect ref) <- asked -> Right (collectAfterFee me ref fee books, (fee, Done))
    -- An ordinary fee may not empty the account.
    | coinsOf books me <= fee -> Left (toAddress me ++ " cannot pay the fee.")
    | otherwise -> Right (after, (fee, outcome))
    where
      fee = 100 * size + cost + extra
      paid = charge me fee books
      all' = coinsOf paid me
      (after, outcome) = case asked of
        Do _ wanted -> try 0 wanted
        PayAndStay _ to amount -> try (if amount > 0 then 1 else 0) (Pay to amount)
        PayAll _ to stay -> let spare = if stay then 1 else 0 in try spare (Pay to (all' - spare))
        PayNobody _ -> (paid, Failed [])
        Refused _ -> (paid, Failed [])
      try spare wanted = case objections net paid me spare wanted \\ allowed wanted of
        [] -> (act me wanted paid, Done)
        why -> (paid, Failed why)
      -- The lab ledger refuses to pay nothing. The node lets it through.
      allowed (Pay _ _) = [Zero]
      allowed _ = []

-- Storage --------------------------------------------------------------------

chainAccount :: String -> Person
chainAccount name = B.take 32 (C.pack "modl" <> C.pack name <> B.replicate 32 0)

-- | Everything these books say the node must have stored, byte for byte.
storage :: Setup -> Books -> Map ByteString ByteString
storage setup b =
  Map.fromList $
    [(place "Balances" "TotalIssuance", putU128 issued)]
      ++ [(place "System" "Account" <> blake2_128 who <> who, account who n) | (who, n) <- Map.toList everyone]
      ++ [(claimKey ref, who <> putU128 n) | (ref, (who, n)) <- Map.toList (claims b)]
      ++ [(place "Goods" "Goods" <> hashed (putU64 i), item g) | (i, g) <- Map.toList (goods b)]
      ++ [(place "Goods" "Holdings" <> hashed (putU64 i) <> blake2_128 who <> who, putU64 n) | ((i, who), n) <- Map.toList (held b)]
      ++ [(place "Goods" "Redemptions" <> hashed (putU64 i), order o) | (i, o) <- Map.toList (orders b)]
      ++ [(place "Goods" "NextGoods", putU64 n) | n <- [toInteger (Map.size (goods b))], n > 0]
      ++ [(place "Goods" "NextRedemption", putU64 (nextOrder b)) | nextOrder b > 0]
  where
    hashed key = twox64 key <> key
    claimKey (Reward h)
      | legacy setup = place "Mining" "Immature" <> hashed (putU32 h)
      | otherwise = place "Mining" "Rewards" <> hashed (putU64 h)
    claimKey (Seller i) = place "Goods" "Payouts" <> hashed (B.singleton 1 <> putU64 i)
    claimKey (Repaid i n) = place "Goods" "Payouts" <> hashed (B.singleton 2 <> putU64 i <> putU64 n)
    waiting = sum [n | (Reward _, (_, n)) <- Map.toList (claims b)]
    behind = sum (map locked (Map.elems (goods b))) + sum (map snd (Map.elems (claims b))) - waiting
    issued = sum (coins b) + waiting + behind
    everyone = give (escrowAccount setup) behind (give (rewardsAccount setup) waiting (coins b)) `Map.union` (0 <$ counters b)
    -- Transactions sent, three counts of what keeps the account alive, then
    -- the balance. A balance is one reason to keep it. Since version 2, having
    -- sent a transaction is another. IANI uses none of the other three kinds of balance.
    account who n =
      B.concat
        [ putU32 (counterOf b who)
        , putU32 0
        , putU32 (if n > 0 then 1 else 0)
        , putU32 (if counterOf b who > 0 && not (legacy setup) then 1 else 0)
        , putU128 n
        , putU128 0
        , putU128 0
        , putU128 (2 ^ (127 :: Int))
        ]
    item g = seller g <> putListing (listing g) <> B.concat (map putU64 [sold g, handedOver g, refunded g]) <> putU128 (locked g)
    order o = putU64 (orderOf o) <> holder o <> putU64 (orderUnits o) <> putU64 (presentedAt o)

-- | Where those records are. Anything else found there is a difference too.
prefixes :: [ByteString]
prefixes =
  [ place "Balances" "TotalIssuance"
  , place "System" "Account"
  , place "Mining" "Immature"
  , place "Mining" "Rewards"
  , place "Goods" "Payouts"
  , place "Goods" "Goods"
  , place "Goods" "Holdings"
  , place "Goods" "Redemptions"
  , place "Goods" "NextGoods"
  , place "Goods" "NextRedemption"
  ]

place :: String -> String -> ByteString
place pallet item = twox128 (C.pack pallet) <> twox128 (C.pack item)
