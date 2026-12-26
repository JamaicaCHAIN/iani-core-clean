{-# LANGUAGE OverloadedStrings #-}
-- | IANI's formal specification: private coins, amounts held until collected,
-- goods tokens and contracts, as functions that can be run.
--
-- The Haskell in section 7.5 of the whitepaper is copied from this file and
-- from 'Rules', and @model/check.sh@ fails if the two ever differ. 'Laws'
-- tries every short sequence of moves and checks what must always hold.
--
-- The rules for a listing and the coin schedule come from 'Rules', which is
-- also tested against the Rust that nodes run.
module Spec where

import Control.Monad (foldM, guard)
import Data.ByteString (ByteString)
import qualified Data.ByteString as Bytes
import Data.List (nub)
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import Data.Maybe (isJust, maybeToList)
import qualified Data.Set as Set
import Data.Set (Set)

import Rules (Amount, Goods (..), Height, Listing (..), Network (..), Units, backing, locked, outstanding, proper, subsidy, upfront)

-- What the rules are built on ------------------------------------------------

type Hash = ByteString
type Key = ByteString
type SecretKey = ByteString
type Commitment = ByteString
type Marker = ByteString
type Signature = ByteString
type GoodsId = Integer
type OrderId = Integer
type ContractId = Integer
type Code = ByteString
type Store = ByteString
type Message = ByteString

data Outside = Outside
  { net       :: Network                          -- its first block, and its name
  , public    :: SecretKey -> Key                 -- cannot be reversed
  , commit    :: Coin -> Commitment               -- hides the coin, fits no other
  , marker    :: SecretKey -> Coin -> Marker      -- one for each coin
  , proves    :: Proof -> Statement -> Bool       -- checks a zero-knowledge proof
  , signed    :: Tx -> Key -> Bool                -- this key signed all of this transaction
  , agreed    :: Order -> Bool                    -- its holder signed this order
  , weight    :: Tx -> Integer                    -- 4 * ledger bytes + proof bytes
  , computing :: Tx -> Amount                     -- the price of the computing used
  , execute   :: Code -> Input -> Store -> Maybe (Store, [Effect])
  }

-- Private coins --------------------------------------------------------------

data Coin = Coin
  { owner  :: Key
  , value  :: Amount
  , serial :: Integer   -- makes every coin different
  } deriving (Eq, Ord, Read, Show)

-- | What a transaction claims in public.
data Statement = Statement
  { existing :: Set Commitment   -- every coin in the ledger
  , spends   :: [Marker]
  , makes    :: [Commitment]
  , leaves   :: Amount           -- what comes out of the private pool
  , whole    :: Tx               -- so the proof fits this transaction and no other
  }

-- | What only the sender knows.
data Secret = Secret
  { old :: [(SecretKey, Coin)]
  , new :: [Coin]
  } deriving (Read, Show)

type Proof = ByteString

-- | A proof convinces a node that the sender knows a secret for which this
-- is true. It shows nothing else about the secret.
holds :: Outside -> Statement -> Secret -> Bool
holds o s w = and
  [ all ((`Set.member` existing s) . commit o . snd) (old w)     -- the coins exist
  , and [public o k == owner c | (k, c) <- old w]                -- they are the sender's
  , [marker o k c | (k, c) <- old w] == spends s                 -- their markers are shown
  , map (commit o) (new w) == makes s                            -- the new coins are the ones listed
  , all inRange (map (value . snd) (old w) ++ map value (new w))
  , sum (map (value . snd) (old w)) == sum (map value (new w)) + leaves s
  ]
  where inRange v = 0 <= v && v < 2 ^ (64 :: Int)

-- The ledger -----------------------------------------------------------------

data Ledger = Ledger
  { height    :: Height
  , coins     :: Set Commitment             -- every private coin ever made
  , spent     :: Set Marker                 -- a marker for every coin ever spent
  , pool      :: Amount                     -- IANI inside private coins
  , held      :: Map (Key, Origin) Amount   -- IANI waiting to be collected
  , goods     :: Map GoodsId Goods
  , units     :: Map (GoodsId, Key) Units
  , orders    :: Map OrderId Presented
  , nextOrder :: OrderId
  , used      :: Map (Key, Integer) Height  -- one-scan orders already used
  , contracts :: Map ContractId Contract
  , fees      :: Amount                     -- paid so far in this block
  } deriving (Eq, Ord, Show)

data Origin
  = Mined Height          -- a block's reward and fees
  | Sales GoodsId         -- what a listing has earned
  | Repaid                -- a refund, or a purchase that failed
  | Paid ContractId       -- paid out by a contract
  deriving (Eq, Ord, Show)

data Presented = Presented
  { item :: GoodsId, holder :: Key, count :: Units, since :: Height
  } deriving (Eq, Ord, Show)

data Contract = Contract
  { code :: Code, store :: Store, funds :: Amount
  } deriving (Eq, Ord, Show)

-- | Rewards open after 100 blocks. Everything else opens at once.
opens :: Origin -> Height
opens (Mined h) = h + 100
opens _         = 0

-- | All the IANI there is.
supply :: Ledger -> Amount
supply l = pool l + sum (held l) + sum (locked <$> goods l) + sum (funds <$> contracts l) + fees l

-- Transactions ---------------------------------------------------------------

data Tx = Tx
  { network :: Hash
  , expiry  :: Height         -- the last block it can be in
  , markers :: [Marker]       -- coins spent
  , outputs :: [Commitment]   -- coins made
  , leaving :: Amount         -- IANI that leaves the private pool
  , fee     :: Amount
  , back    :: Key            -- where a payment goes if the action fails
  , action  :: Action
  , proof   :: Proof
  , signatures :: [Signature]
  } deriving (Eq, Ord, Show)

data Action
  = Transfer
  | List Key Listing
  | Buy GoodsId Key Units
  | Send GoodsId Key Key Units
  | Present GoodsId Key Units
  | Fulfil Key OrderId
  | Cancel Key OrderId
  | Redeem Order
  | Refund GoodsId Key Units
  | Collect Key Origin
  | Deploy Code
  | Call Key ContractId Message
  deriving (Eq, Ord, Show)

-- | What a holder's phone shows as a code for one-scan redemption.
data Order = Order
  { orderFor  :: Hash          -- the network
  , orderItem :: GoodsId
  , orderFrom :: Key           -- the holder
  , orderTo   :: Key           -- the seller
  , orderSize :: Units
  , orderLast :: Height        -- the last block it is good for
  , orderNo   :: Integer       -- used once
  , orderSignature :: Signature
  } deriving (Eq, Ord, Show)

-- What is refused ------------------------------------------------------------

data Refusal
  = WrongNetwork | Late | SpentTwice | NotNew | NotProved | NotSigned
  | FeeTooLow | WrongPayment | NothingToCollect | BadOrder
  deriving (Bounded, Enum, Eq, Ord, Show)

-- | A transaction can go in a block only when this list is empty.
refusals :: Outside -> Ledger -> Tx -> [Refusal]
refusals o l tx = concat
  [ [WrongNetwork     | network tx /= genesis (net o)]
  , [Late             | height l > expiry tx]
  , [SpentTwice       | any (`Set.member` spent l) (markers tx) || repeats (markers tx)]
  , [NotNew           | any (`Set.member` coins l) (outputs tx) || repeats (outputs tx)]
  , [NotProved        | not (proves o (proof tx) (claim l tx))]
  , [NotSigned        | not (all (signed o tx) (signers (action tx)))]
  , [FeeTooLow        | fee tx < 25 * weight o tx + computing o tx]
  , [WrongPayment     | not (paysRight (action tx))]
  , [NothingToCollect | Collect who from <- [action tx], not (ready who from)]
  , [BadOrder         | Redeem order <- [action tx], not (fits order)]
  ]
  where
    repeats xs = length (nub xs) /= length xs

    paysRight (Buy _ _ _)        = leaving tx >= fee tx
    paysRight (Call _ _ _)       = leaving tx >= fee tx
    paysRight (Collect who from) = leaving tx == fee tx - amountHeld who from l
    paysRight (Redeem _)         = leaving tx == 0
    paysRight _                  = leaving tx == fee tx

    ready who from = height l >= opens from && amountHeld who from l >= fee tx && amountHeld who from l > 0

    fits order = agreed o order
      && orderFor order == genesis (net o)
      && height l <= orderLast order && orderLast order <= height l + 10
      && Map.notMember (orderFrom order, orderNo order) (used l)
      && isJust (redeem order (fee tx) l)

-- | What the proof in a transaction has to show.
claim :: Ledger -> Tx -> Statement
claim l tx = Statement (coins l) (markers tx) (outputs tx) (leaving tx) tx {proof = "", signatures = []}

-- | Whose signature an action needs.
signers :: Action -> [Key]
signers a = case a of
  List seller' _     -> [seller']
  Send _ from _ _    -> [from]
  Present _ who _    -> [who]
  Fulfil who _       -> [who]
  Cancel who _       -> [who]
  Refund _ who _     -> [who]
  Collect who _      -> [who]
  Call who _ _       -> [who]
  _                  -> []

-- What is done ---------------------------------------------------------------

-- | Carries out a transaction that is not refused. If its action cannot be
-- completed, only the fee is taken, and the rest is held for the payer.
apply :: Outside -> Ledger -> Tx -> Ledger
apply o l tx = case act o payment (fee tx) (action tx) paid of
  Just done -> done
  Nothing   -> hold (back tx) Repaid payment paid
  where
    payment = leaving tx - fee tx
    paid = l
      { spent = foldr Set.insert (spent l) (markers tx)
      , coins = foldr Set.insert (coins l) (outputs tx)
      , pool  = pool l - leaving tx
      , fees  = fees l + fee tx
      }

act :: Outside -> Amount -> Amount -> Action -> Ledger -> Maybe Ledger
act o payment cost a l = case a of
  Transfer -> Just l

  List who new' -> do
    guard (proper (net o) (height l) new')
    Just (putGoods (toInteger (Map.size (goods l))) (Goods who new' 0 0 0) l)

  Buy g who n -> do
    x <- Map.lookup g (goods l)
    guard (n > 0 && height l <= expiresAt (listing x))
    guard (sold x + n <= maxUnits (listing x))
    guard (payment == n * price (listing x))
    Just . hold (seller x) (Sales g) (n * upfront (listing x))
         . give g who n
         . putGoods g x {sold = sold x + n} $ l

  Send g from to n -> give g to n <$> takeFrom g from n l

  Present g who n -> do
    x <- Map.lookup g (goods l)
    guard (height l <= expiresAt (listing x))
    l' <- takeFrom g who n l
    Just l' { orders = Map.insert (nextOrder l) (Presented g who n (height l)) (orders l)
            , nextOrder = nextOrder l + 1 }

  Fulfil who i -> do
    p <- Map.lookup i (orders l)
    x <- Map.lookup (item p) (goods l)
    guard (who == seller x)
    Just (handOver (item p) x (count p) 0 l {orders = Map.delete i (orders l)})

  Cancel who i -> do
    p <- Map.lookup i (orders l)
    x <- Map.lookup (item p) (goods l)
    guard (who == seller x || who == holder p && height l >= since p + 30)
    Just (give (item p) (holder p) (count p) l {orders = Map.delete i (orders l)})

  Redeem order -> redeem order cost l

  Refund g who n -> do
    x <- Map.lookup g (goods l)
    guard (height l > expiresAt (listing x))
    l' <- takeFrom g who n l
    Just . hold who Repaid (n * backing (listing x))
         . putGoods g x {refunded = refunded x + n} $ l'

  Collect who from -> Just l {held = Map.delete (who, from) (held l)}

  Deploy program -> do
    guard (Bytes.length program <= 1048576)
    Just l {contracts = Map.insert (toInteger (Map.size (contracts l))) (Contract program "" 0) (contracts l)}

  Call who c message -> call o 0 (Person who) c payment message l

-- | The seller hands over the goods: the units are burned, and the IANI locked
-- behind them is held for the seller, less any fee taken from it.
handOver :: GoodsId -> Goods -> Units -> Amount -> Ledger -> Ledger
handOver g x n cost =
  hold (seller x) (Sales g) (n * backing (listing x) - cost)
    . putGoods g x {handedOver = handedOver x + n}

-- | One scan: the holder signed the order, and the fee comes out of what is locked.
redeem :: Order -> Amount -> Ledger -> Maybe Ledger
redeem order cost l = do
  x <- Map.lookup (orderItem order) (goods l)
  guard (orderTo order == seller x && height l <= expiresAt (listing x))
  guard (cost <= orderSize order * backing (listing x))
  l' <- takeFrom (orderItem order) (orderFrom order) (orderSize order) l
  Just (handOver (orderItem order) x (orderSize order) cost
    l' {used = Map.insert (orderFrom order, orderNo order) (orderLast order) (used l')})

hold :: Key -> Origin -> Amount -> Ledger -> Ledger
hold _ _ 0 l         = l
hold who from n l    = l {held = Map.insertWith (+) (who, from) n (held l)}

amountHeld :: Key -> Origin -> Ledger -> Amount
amountHeld who from l = Map.findWithDefault 0 (who, from) (held l)

putGoods :: GoodsId -> Goods -> Ledger -> Ledger
putGoods g x l = l {goods = Map.insert g x (goods l)}

give :: GoodsId -> Key -> Units -> Ledger -> Ledger
give g who n l = l {units = Map.insertWith (+) (g, who) n (units l)}

takeFrom :: GoodsId -> Key -> Units -> Ledger -> Maybe Ledger
takeFrom g who n l = do
  owned <- Map.lookup (g, who) (units l)
  guard (0 < n && n <= owned)
  Just l {units = Map.update (\u -> if u == n then Nothing else Just (u - n)) (g, who) (units l)}

-- Contracts ------------------------------------------------------------------

data Caller = Person Key | Program ContractId
  deriving (Eq, Ord, Show)

-- | Everything a contract is told. It can see nothing else.
data Input = Input
  { caller   :: Caller
  , attached :: Amount      -- IANI sent with the call
  , message  :: Message
  , now      :: Height
  , balance  :: Amount      -- its own IANI, with what was attached
  } deriving (Eq, Ord, Show)

-- | Everything a contract can ask for.
data Effect
  = Pay Key Amount                    -- held until the key's owner collects it
  | Ask ContractId Amount Message     -- call another contract
  deriving (Eq, Ord, Show)

-- | Runs a contract, saves its new state, and only then does what it asked.
-- If any part fails, all of it does.
call :: Outside -> Integer -> Caller -> ContractId -> Amount -> Message -> Ledger -> Maybe Ledger
call o depth who c amount msg l = do
  guard (depth < 1024)
  k <- Map.lookup c (contracts l)
  let total = funds k + amount
  (store', effects) <- execute o (code k) (Input who amount msg (height l) total) (store k)
  let saved = l {contracts = Map.insert c k {store = store', funds = total} (contracts l)}
  foldM (perform o depth c) saved effects

perform :: Outside -> Integer -> ContractId -> Ledger -> Effect -> Maybe Ledger
perform o depth c l effect = case effect of
  Pay who n    -> hold who (Paid c) n <$> withdraw n
  Ask to n msg -> withdraw n >>= call o (depth + 1) (Program c) to n msg
  where
    withdraw n = do
      k <- Map.lookup c (contracts l)
      guard (0 <= n && n <= funds k)
      Just l {contracts = Map.insert c k {funds = funds k - n} (contracts l)}

-- Blocks ---------------------------------------------------------------------

-- | Before the first block there is nothing, not even one coin.
empty :: Ledger
empty = Ledger 0 Set.empty Set.empty 0 Map.empty Map.empty Map.empty Map.empty 0 Map.empty Map.empty 0

-- | A block is valid when every transaction in it is, one after another.
block :: Outside -> Key -> [Tx] -> Ledger -> Maybe Ledger
block o miner txs l = do
  guard (sum (map (weight o) txs) <= 4194304)
  close miner <$> foldM step (open l) txs
  where step l' tx = apply o l' tx <$ guard (null (refusals o l' tx))

open :: Ledger -> Ledger
open l = l {height = h, used = Map.filter (>= h) (used l)}
  where h = height l + 1

close :: Key -> Ledger -> Ledger
close miner l = hold miner (Mined (height l)) (subsidy (height l) + fees l) l {fees = 0}

-- What always holds ----------------------------------------------------------

laws :: [(String, Ledger -> Bool)]
laws =
  [ ("supply",  \l -> supply l == sum (map subsidy [1 .. height l]))
  , ("debts",   \l -> pool l >= 0 && all (> 0) (held l) && all (> 0) (units l)
                        && all ((>= 0) . funds) (contracts l))
  , ("backing", \l -> and [unitsOf g l == outstanding x | (g, x) <- Map.toList (goods l)])
  , ("limit",   \l -> and [sold x <= maxUnits (listing x) | x <- Map.elems (goods l)])
  , ("half",    \l -> and [2 * upfront (listing x) <= price (listing x) | x <- Map.elems (goods l)])
  , ("exit",    \l -> and [isJust (refundOf g who n l) | ((g, who), n) <- Map.toList (units l), ended g l])
  ]
  where
    unitsOf g l = sum [n | ((g', _), n) <- Map.toList (units l), g' == g]
                    + sum [count p | p <- Map.elems (orders l), item p == g]
    ended g l = or [height l > expiresAt (listing x) | x <- maybeToList (Map.lookup g (goods l))]
    refundOf g who n l = act nowhere 0 0 (Refund g who n) l
    nowhere = error "a refund depends on nothing outside the ledger"

-- | What one transaction can never do, whatever it is.
steps :: [(String, Ledger -> Tx -> Ledger -> Bool)]
steps =
  [ ("forever",  \a _ b  -> coins a `Set.isSubsetOf` coins b && spent a `Set.isSubsetOf` spent b)
  , ("spending", \a tx b -> Set.size (spent b) == Set.size (spent a) + length (markers tx))
  , ("supply",   \a _ b  -> supply a == supply b)
  , ("terms",    \a _ b  -> and [(seller <$> y) == Just (seller x) && (listing <$> y) == Just (listing x)
                                 | (g, x) <- Map.toList (goods a), let y = Map.lookup g (goods b)])
  , ("consent",  \a tx b -> and [who `elem` signers (action tx) || byOrder who tx
                                 | ((g, who), n) <- Map.toList (units a), Map.findWithDefault 0 (g, who) (units b) < n])
  , ("timing",   \a tx b -> and [height a > expiresAt (listing x)
                                 | (g, x) <- Map.toList (goods a), (refunded <$> Map.lookup g (goods b)) > Just (refunded x)]
                          && and [who == seller x || height a >= since p + 30
                                 | Cancel who i <- [action tx], Map.notMember i (orders b)
                                 , p <- maybeToList (Map.lookup i (orders a)), x <- maybeToList (Map.lookup (item p) (goods a))])
  ]
  where
    byOrder who tx = case action tx of
      Redeem order -> orderFrom order == who
      _            -> False
