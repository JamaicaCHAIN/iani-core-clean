{-# LANGUAGE OverloadedStrings #-}

-- | The web pages. They only show what 'Follow' worked out; nothing here can
-- change it. No scripts, no cookies, nothing fetched from anywhere else.
module Pages (site, iani, visible, scheduled) where

import Data.ByteString (ByteString)
import qualified Data.ByteString as B
import Data.ByteString.Builder (Builder, byteString, stringUtf8, toLazyByteString)
import qualified Data.ByteString.Char8 as C
import Data.Char (GeneralCategory (..), generalCategory, isDigit, isSpace)
import Data.IORef
import Data.List (intersperse)
import Data.Maybe (fromMaybe, listToMaybe)
import qualified Data.Map.Strict as Map
import qualified Data.Text as T
import qualified Data.Text.Encoding as T
import qualified Data.Text.Encoding.Error as T
import Data.Time.Clock.POSIX (posixSecondsToUTCTime)
import Data.Time.Format (defaultTimeLocale, formatTime)
import Network.HTTP.Types
import Network.Wai

import Follow
import Hash
import Ledger
import Rules
import Wire

site :: IORef World -> Application
site ref request respond = do
  w <- readIORef ref
  let ask = fromMaybe "" (lookup "q" [(k, fromMaybe "" v) | (k, v) <- queryString request])
      older = lookup "from" [(k, fromMaybe "" v) | (k, v) <- queryString request] >>= whole . C.unpack
  respond $ case (requestMethod request, map T.unpack (pathInfo request)) of
    (verb, _) | verb `notElem` ["GET", "HEAD"] -> responseLBS status405 [] ""
    (_, []) -> page w True "Blocks" (blocks w older)
    (_, ["style.css"]) -> responseLBS status200 (("content-type", "text/css; charset=utf-8") : safe) (toLazyByteString style)
    (_, ["block", which]) -> found w "Block" (blockAt w which >>= Just . block w)
    (_, ["tx", which]) -> case unhex which >>= (`Map.lookup` byTx (now w)) of
      Just (h, i) -> go ("/block/" ++ show h ++ "#tx" ++ show i)
      Nothing -> missing w
    (_, ["account", who]) -> found w "Account" (account w <$> fromAddress who)
    (_, ["listings"]) -> page w False "Goods tokens" (listings w)
    (_, ["listing", n]) -> found w "Goods token" (whole n >>= \i -> listingPage w i <$> Map.lookup i (goods (books (now w))))
    (_, ["supply"]) -> page w False "Supply" (supply w)
    (_, ["search"]) -> maybe (missing w) go (search w (filter (not . isSpace) (C.unpack ask)))
    _ -> missing w
  where
    go to = responseLBS status303 (("location", C.pack to) : safe) ""
    found w title = maybe (missing w) (page w False title)
    missing w =
      answer status404 w False "Not found" $
        el "p" "Nothing here has that name. Try a block number, a block or transaction hash, or an address."

safe :: ResponseHeaders
safe =
  [ ("content-security-policy", "default-src 'none'; style-src 'self'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'")
  , ("x-content-type-options", "nosniff")
  , ("referrer-policy", "no-referrer")
  , ("cache-control", "no-store")
  ]

-- | A whole number, and not one long enough to be a nuisance.
whole :: String -> Maybe Integer
whole s
  | not (null s), length s <= 18, all isDigit s = Just (read s)
  | otherwise = Nothing

search :: World -> String -> Maybe String
search w q
  | Just h <- whole q, Map.member h (entries w) = Just ("/block/" ++ q)
  | Just name' <- unhex (if take 2 q == "0x" then q else "0x" ++ q), B.length name' == 32 =
      if Map.member name' (byTx (now w)) then Just ("/tx/" ++ hex name') else "/block/" ++ hex name' <$ blockAt w (hex name')
  | Just _ <- fromAddress q = Just ("/account/" ++ q)
  | otherwise = Nothing

-- | A block by its number or hash, and whether it is still in the chain.
blockAt :: World -> String -> Maybe (Bool, Entry)
blockAt w which
  | Just h <- whole which = (,) True <$> Map.lookup h (entries w)
  | otherwise = do
      wanted' <- unhex which
      case Map.lookup wanted' (byName (now w)) >>= (`Map.lookup` entries w) of
        Just e -> Just (True, e)
        Nothing -> (,) False <$> listToMaybe [e | r <- replaced w, e <- lost r, name e == wanted']

-- Pages ----------------------------------------------------------------------

blocks :: World -> Maybe Height -> Builder
blocks w older =
  el "section" (el "h1" "Blocks" <> table ["Block", "Found", "Transactions", "Miner", "New IANI and fees"] (map row shown) <> more)
    <> (if null (replaced w) || start < top w then "" else el "section" (el "h2" "Replaced blocks" <> el "p" "Two miners can find a block at almost the same time. The network keeps the longer chain, and the other blocks stop counting. Their transactions go back to waiting, unless the new blocks already hold them." <> table ["Block", "Hash", "Transactions", "Replaced when the chain had"] (take 50 (concatMap gone (replaced w)))))
  where
    start = maybe (top w) (min (top w)) older
    shown = [e | h <- [start, start - 1 .. max 1 (start - 24)], Just e <- [Map.lookup h (entries w)]]
    row e = [blockLink (at e), time (moment e), number' (people' e), person (foundBy e), iani' (earned e + feesPaid e)]
    more = if start > 25 then el "p" (link ("/?from=" ++ show (start - 25)) "Older blocks") else ""
    gone r = [[number' (at e), link ("/block/" ++ hex (name e)) (short (hex (name e))), number' (people' e), number' (noticedAt r) <> " blocks"] | e <- reverse (lost r)]
    people' e = length [() | s <- inside e, someone (tx s)]

block :: World -> (Bool, Entry) -> Builder
block w (stands, e) =
  (if stands then "" else el' "p" "class=\"warn\"" "This block was replaced by a longer chain. Nothing in it counts any more, unless a later block holds the same transaction.")
    <> el
      "section"
      ( el "h1" ("Block " <> number' (at e))
          <> facts
            ( [ ("Found", time (moment e))
              , ("Miner", person (foundBy e))
              , ("New IANI", iani' (earned e))
              , ("Fees, paid to the miner", iani' (feesPaid e))
              , ("The miner can spend these from", "block " <> number' (at e + maturity (rules (setup w))))
              ]
                ++ [("Blocks after it", number' (top w - at e)) | stands]
                ++ [("Hash", code (hex (name e))), ("Block before", link (if at e == 1 then "/" else "/block/" ++ hex (before e)) (code (hex (before e))))]
            )
          <> (if stands && Map.member (at e + 1) (entries w) then el "p" (link ("/block/" ++ show (at e + 1)) "Next block") else "")
      )
    <> el "section" (el "h2" "Transactions" <> (if null signed then el "p" "None." else mconcat signed))
  where
    signed = [transaction w stands (at e, i) s | (i, s) <- zip [0 ..] (inside e), someone (tx s)]

-- | Whether a person is behind it, and not only the chain.
someone :: Sent -> Bool
someone t = case t of
  Signed {} -> True
  Ordered {} -> True
  _ -> False

-- | One transaction, in words. Those of a replaced block do not link to
-- listings, whose numbers may since have gone to something else.
transaction :: World -> Bool -> (Height, Int) -> Shown -> Builder
transaction w stands (h, i) s = case tx s of
  Signed me n extra asked _ ->
    el' "article" ("id=\"tx" ++ show i ++ "\"") $
      el "p" (person me <> " " <> words' asked)
        <> (case ended s of
              Done -> ""
              Failed why -> el' "p" "class=\"bad\"" ("It failed, so only the fee was paid. " <> reasons asked why))
        <> el' "p" "class=\"soft\"" ("Fee " <> iani' (cost s) <> (if extra > 0 then ", with a tip of " <> iani' extra else "") <> ". Number " <> number' n <> " from this account. " <> where')
  Ordered who n end (Redeem k units to) ->
    el' "article" ("id=\"tx" ++ show i ++ "\"") $
      el "p" (person who <> " redeemed " <> number' units <> " of " <> item k <> " with " <> person to <> " in one step")
        <> el' "p" "class=\"soft\"" ("Fee " <> iani' (cost s) <> ", out of the locked IANI. Order " <> number' n <> ", good until block " <> number' end <> ". " <> where')
  _ -> ""
  where
    where' = (if stands then link ("/block/" ++ show h ++ "#tx" ++ show i) ("Block " <> number' h) <> ". " else "") <> code (hex (txName s))
    current = goods (books (now w))
    item k = case Map.lookup k current of
      Just g | stands -> listingLink k g
      _ -> "listing " <> number' k
    concerned = maybe "" item (about s)
    did done undone = if ended s == Done then done else "tried to " <> undone
    words' asked = case asked of
      Do _ a -> case a of
        Pay to amount -> did "paid" "pay" <> " " <> iani' amount <> " to " <> person to
        List l -> did "listed" "list" <> " " <> number' (maxUnits l) <> " of " <> (if ended s == Done then concerned else text' (symbol l)) <> " at " <> iani' (price l) <> " each"
        Buy k n -> did "bought" "buy" <> " " <> number' n <> " of " <> item k <> maybe "" (\g -> " for " <> iani' (n * price (listing g))) (if stands then Map.lookup k current else Nothing)
        Send k to n -> did "sent" "send" <> " " <> number' n <> " of " <> item k <> " to " <> person to
        Present k n -> did "presented" "present" <> " " <> number' n <> " of " <> item k <> " to the seller"
        HandOver o -> did "handed over" "hand over" <> " order " <> number' o <> of'
        Cancel o -> did "cancelled" "cancel" <> " order " <> number' o <> of'
        Refund k n -> did "took back" "take back" <> " the locked IANI for " <> number' n <> " expired units of " <> item k
        Redeem k n _ -> did "redeemed" "redeem" <> " " <> number' n <> " of " <> item k
      PayAndStay _ to amount -> did "paid" "pay" <> " " <> iani' amount <> " to " <> person to
      PayAll _ to _ -> did "paid" "pay" <> " everything to " <> person to
      PayNobody _ -> did "paid" "pay" <> " something that is not an account"
      Refused _ -> did "made" "make" <> " a call that people may not make"
    of' = if about s == Nothing then "" else " of " <> concerned
    reasons asked why = case (asked, why) of
      (Refused _, _) -> "IANI does not allow this call."
      (PayNobody _, _) -> "Only accounts can hold IANI."
      _ -> mconcat (intersperse " " (map (str . reason) why))

reason :: Refusal -> String
reason why = case why of
  WrongNetwork -> "It was made for another network."
  WrongCounter -> "It was out of order."
  TxExpired -> "It came too late."
  FeeTooLow -> "The fee was too low."
  NotEnoughCoins -> "The account did not have enough IANI."
  NotEnoughUnits -> "The account did not have that many units."
  Zero -> "The amount was zero."
  UnknownListing -> "There is no such listing."
  UnknownOrder -> "There is no such open order."
  TooBig -> "The total was too large."
  BadListing -> "The listing breaks the rules for listings."
  SoldOut -> "Not enough units were left."
  ListingExpired -> "The listing had expired."
  ListingNotExpired -> "The listing had not expired yet."
  NotYours -> "It belonged to someone else."
  TooEarly -> "The seller still had time to answer."
  OrderOver -> "The order came too late."
  OrderTooLong -> "The order was good for too long."
  OrderUsed -> "The order had already been used."
  FeeNotCovered -> "The locked IANI did not cover the fee."

account :: World -> Person -> Builder
account w who =
  el
    "section"
    ( el "h1" "Account"
        <> el "p" (code (toAddress who))
        <> (if who == escrowAccount (setup w) then el "p" "This account belongs to the chain. It holds the IANI locked behind goods tokens." else "")
        <> (if who == rewardsAccount (setup w) then el "p" "This account belongs to the chain. It holds mining rewards until the miners can spend them." else "")
        <> facts [("Can spend", iani' (coinsOf b who)), ("Mining rewards still waiting", iani' (sum (map snd waiting))), ("Transactions sent", number' (counterOf b who))]
    )
    <> section' "Goods tokens" ["Token", "Units", "IANI locked behind them"] [[listingLink k g, number' n, iani' (n * backing (listing g))] | ((k, p), n) <- Map.toList (held b), p == who, Just g <- [Map.lookup k (goods b)]]
    <> section' "Selling" ["Token", "Sold", "Left"] [[listingLink k g, number' (sold g), number' (maxUnits (listing g) - sold g)] | (k, g) <- Map.toList (goods b), seller g == who]
    <> section' "Rewards waiting" ["Can be spent from block", "Amount"] [[number' h, iani' n] | (h, n) <- take 25 waiting]
    <> past w (Map.findWithDefault [] who (history (now w)))
  where
    b = books (now w)
    waiting = [(h, n) | (h, (p, n)) <- Map.toList (rewards b), p == who]

past :: World -> [(Height, Int)] -> Builder
past w refs
  | null refs = ""
  | otherwise = el "section" (el "h2" title <> mconcat [transaction w True (h, i) s | (h, i) <- take most refs, Just e <- [Map.lookup h (entries w)], s <- take 1 (drop i (inside e))])
  where
    most = 100
    title = if length (take (most + 1) refs) > most then "Newest 100 transactions" else "Transactions"

listings :: World -> Builder
listings w =
  el "section" $
    el "h1" "Goods tokens"
      <> el "p" "Each unit is a claim on something from its seller, with IANI locked behind it until the seller hands it over. Anyone can list anything, and nobody has checked these."
      <> if Map.null found
        then el "p" "None yet."
        else table ["Token", "What one unit is", "Price", "Sold", "Last block for buying"] [[listingLink k g, text' (redeemsFor (listing g)), iani' (price (listing g)), number' (sold g) <> " of " <> number' (maxUnits (listing g)), number' (expiresAt (listing g))] | (k, g) <- take 200 (Map.toDescList found)]
  where
    found = goods (books (now w))

listingPage :: World -> ListingId -> Goods -> Builder
listingPage w k g =
  el
    "section"
    ( el "h1" (text' (symbol l) <> " " <> el' "span" "class=\"soft\"" ("listing " <> number' k))
        <> el "p" ("One unit is: " <> text' (redeemsFor l))
        <> el' "p" "class=\"soft\"" "Written by the seller. Nobody has checked it, and other listings can have the same name."
        <> facts
          [ ("Seller", person (seller g))
          , ("Price", iani' (price l))
          , ("Paid to the seller at sale", iani' (upfront l))
          , ("Locked behind each unit", iani' (backing l))
          , ("Sold", number' (sold g) <> " of " <> number' (maxUnits l))
          , ("Handed over", number' (handedOver g))
          , ("Taken back after expiry", number' (refunded g))
          , ("Still owed to holders", number' (outstanding g))
          , ("IANI locked now", iani' (locked g))
          , ("Last block for buying and presenting", number' (expiresAt l) <> if height b > expiresAt l then ", which has passed" else "")
          ]
    )
    <> section' "Holders" ["Account", "Units"] [[person p, number' n] | ((_, p), n) <- takeWhile ((== k) . fst . fst) (Map.toAscList (Map.dropWhileAntitone ((< k) . fst) (held b)))]
    <> section' "Waiting for the seller" ["Order", "Account", "Units", "Presented in block"] [[number' i, person (holder o), number' (orderUnits o), number' (presentedAt o)] | (i, o) <- Map.toList (orders b), orderOf o == k]
    <> past w (Map.findWithDefault [] k (trade (now w)))
  where
    l = listing g
    b = books (now w)

supply :: World -> Builder
supply w =
  el
    "section"
    ( el "h1" "Supply"
        <> facts
          [ ("IANI that exists", iani' total)
          , ("Scheduled by block " ++ show h, iani' (scheduled h) <> if scheduled h == total then ", the same" else ", which differs")
          ]
        <> el "p" "IANI comes only from mining. The first number adds up every account, waiting reward and lock. The second comes from the schedule alone."
    )
    <> el "section" (el "h2" "Where it is" <> facts [("In accounts", iani' free), ("Mining rewards still waiting", iani' waiting), ("Locked behind goods tokens", iani' behind)])
    <> el
      "section"
      ( el "h2" "Schedule"
          <> table ["Blocks", "New IANI in each block", "IANI by the end"] [[number' (from' + 1) <> " to " <> number' (from' + era), (if from' == 0 then "rising to " else "") <> iani' (subsidy (from' + era)), iani' (scheduled (from' + era))] | from' <- [0, era .. 7 * era]]
          <> el "p" "It keeps halving every 2,000,000 blocks until nothing is left to halve."
      )
  where
    era = 2000000
    b = books (now w)
    h = height b
    free = sum (coins b)
    waiting = sum (map snd (Map.elems (rewards b)))
    behind = sum (map locked (Map.elems (goods b)))
    total = free + waiting + behind

-- | All the IANI there should be once this block is found.
scheduled :: Height -> Amount
scheduled h = sum (map subsidy [1 .. min h ramp]) + eras ramp
  where
    ramp = 43200
    eras from'
      | from' >= h = 0
      | otherwise =
          let end = min h ((from' `div` 2000000 + 1) * 2000000)
           in (end - from') * subsidy end + eras end

-- Shared parts ---------------------------------------------------------------

page :: World -> Bool -> String -> Builder -> Response
page = answer status200

answer :: Status -> World -> Bool -> String -> Builder -> Response
answer status w live title body =
  responseLBS status (("content-type", "text/html; charset=utf-8") : safe) . toLazyByteString $
    "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
      <> (if live then "<meta http-equiv=\"refresh\" content=\"10\">" else "")
      <> el "title" (str title <> " · JamExplorer")
      <> "<link rel=\"stylesheet\" href=\"/style.css\"></head><body><header><a class=\"brand\" href=\"/\">JamExplorer</a><nav>"
      <> link "/" "Blocks"
      <> link "/listings" "Goods tokens"
      <> link "/supply" "Supply"
      <> "</nav><form action=\"/search\"><input name=\"q\" aria-label=\"Search\" placeholder=\"Block, transaction or address\"><button>Search</button></form></header><main>"
      <> state
      <> body
      <> "</main><footer><p>An IANI test network. Its coins are worth nothing, and every account and payment on it is public.</p></footer></body></html>"
  where
    state
      | why : more <- differs w =
          el' "div" "class=\"warn\" role=\"alert\"" (el "p" ("Stopped. " <> str why <> " These pages show what the blocks give.") <> foldMap (el "p" . str) more)
      | Just why <- away w = el' "p" "class=\"warn\" role=\"alert\"" (str why <> " These pages stop at block " <> number' (top w) <> ".")
      | top w < best w = el' "p" "class=\"soft\"" ("Reading block " <> number' (top w) <> " of " <> number' (best w) <> ".")
      | Just h <- checked w = el' "p" "class=\"soft\"" ("Worked out from the blocks. Every balance and goods token matched the node's at block " <> number' h <> ".")
      | otherwise = ""

section' :: Builder -> [Builder] -> [[Builder]] -> Builder
section' title heads rows = if null rows then "" else el "section" (el "h2" title <> table heads rows)

table :: [Builder] -> [[Builder]] -> Builder
table heads rows = el' "div" "class=\"scroll\"" (el "table" (el "thead" (el "tr" (foldMap (el "th") heads)) <> el "tbody" (foldMap (el "tr" . foldMap (el "td")) rows)))

facts :: [(String, Builder)] -> Builder
facts rows = el "dl" (foldMap (\(k, v) -> el "div" (el "dt" (str k) <> el "dd" v)) rows)

el :: Builder -> Builder -> Builder
el name' body = "<" <> name' <> ">" <> body <> "</" <> name' <> ">"

-- | With attributes. They are ours, never someone else's text.
el' :: Builder -> String -> Builder -> Builder
el' name' attributes body = "<" <> name' <> " " <> stringUtf8 attributes <> ">" <> body <> "</" <> name' <> ">"

link :: String -> Builder -> Builder
link to = el' "a" ("href=\"" ++ to ++ "\"")

str :: String -> Builder
str = foldMap $ \c -> case c of
  '&' -> "&amp;"
  '<' -> "&lt;"
  '>' -> "&gt;"
  '"' -> "&quot;"
  '\'' -> "&#39;"
  _ -> stringUtf8 [c]

-- | Text that a stranger wrote.
text' :: ByteString -> Builder
text' = el "bdi" . str . visible

-- | Leaves out characters that cannot be seen or that turn text around.
visible :: ByteString -> String
visible = filter ((`notElem` [Control, Format, LineSeparator, ParagraphSeparator]) . generalCategory) . T.unpack . T.decodeUtf8With T.lenientDecode

code :: String -> Builder
code = el "code" . str

short :: String -> Builder
short s = code (take 10 s ++ "…" ++ drop (length s - 6) s)

person :: Person -> Builder
person who = link ("/account/" ++ toAddress who) (short (toAddress who))

blockLink :: Height -> Builder
blockLink h = link ("/block/" ++ show h) (number' h)

listingLink :: ListingId -> Goods -> Builder
listingLink k g = link ("/listing/" ++ show k) (text' (symbol (listing g)) <> " (listing " <> number' k <> ")")

time :: Integer -> Builder
time ms = str (formatTime defaultTimeLocale "%-d %b %Y, %H:%M:%S UTC" (posixSecondsToUTCTime (fromInteger (ms `div` 1000))))

number' :: (Integral a) => a -> Builder
number' = str . grouped . toInteger

grouped :: Integer -> String
grouped n = reverse (go (reverse (show n)))
  where
    go s = case splitAt 3 s of
      (a, "") -> a
      (a, more) -> a ++ "," ++ go more

iani' :: Amount -> Builder
iani' = str . iani

-- | @0.5 IANI@: never an s, and no zeros at the end.
iani :: Amount -> String
iani n = grouped (n `div` unit) ++ (if part == 0 then "" else '.' : trimmed) ++ " IANI"
  where
    unit = 100000000
    part = n `mod` unit
    digits = drop 1 (show (unit + part))
    trimmed = reverse (dropWhile (== '0') (reverse digits))

style :: Builder
style =
  byteString $
    B.concat
      [ ":root{color-scheme:light dark;--ground:#f2f3f7;--card:#fff;--ink:#191c26;--soft:#5a6072;--line:#d6d9e3;--action:#2b4fb8;--bad:#b3261e}"
      , "@media(prefers-color-scheme:dark){:root{--ground:#11131a;--card:#1b1e28;--ink:#e9ebf2;--soft:#a3a9ba;--line:#333847;--action:#8fabff;--bad:#ff9d94}}"
      , "*{box-sizing:border-box}body{margin:0;background:var(--ground);color:var(--ink);font:16px/1.5 system-ui,sans-serif}"
      , "header,main,footer{max-width:60rem;margin:auto;padding:1rem}header{display:flex;flex-wrap:wrap;gap:.75rem 1.5rem;align-items:center}"
      , "nav{white-space:nowrap;display:flex;gap:1rem;flex:1}.brand{font-weight:700;font-size:1.2rem;color:var(--ink);text-decoration:none}a{color:var(--action)}"
      , "form{display:flex;gap:.5rem;flex:1 1 18rem}input{flex:1;min-width:0}input,button{font:inherit;padding:.5rem .75rem;border:1px solid var(--line);border-radius:.5rem;background:var(--card);color:var(--ink)}"
      , "button{border-color:var(--action);color:var(--action);cursor:pointer}:focus-visible{outline:2px solid var(--action);outline-offset:2px}"
      , "section{background:var(--card);border:1px solid var(--line);border-radius:.75rem;padding:1rem 1.25rem;margin:0 0 1rem}h1{font-size:1.4rem;margin:0 0 .5rem}h2{font-size:1.1rem;margin:0 0 .5rem}"
      , ".scroll{overflow-x:auto}table{width:100%;border-collapse:collapse}th,td{text-align:left;padding:.5rem .75rem .5rem 0;border-bottom:1px solid var(--line);font-variant-numeric:tabular-nums;vertical-align:top}td,th{white-space:nowrap}td>bdi{display:inline-block;min-width:12rem;white-space:normal}th{color:var(--soft);font-weight:500;font-size:.9rem}tr:last-child td{border-bottom:0}"
      , "dl{margin:0}dl div{display:flex;flex-wrap:wrap;gap:0 1rem;padding:.4rem 0;border-bottom:1px solid var(--line)}dl div:last-child{border:0}dt{color:var(--soft);flex:0 0 16rem}dd{margin:0;flex:1 1 16rem;min-width:0;overflow-wrap:anywhere}"
      , "article{padding:.6rem 0;border-bottom:1px solid var(--line)}article:last-child{border:0}article:target{border-left:3px solid var(--action);padding-left:.75rem}article p{margin:0;overflow-wrap:anywhere}"
      , ".soft,footer{color:var(--soft);font-size:.9rem}h1 .soft{font-weight:400}.bad{color:var(--bad)}.warn{background:var(--card);border:1px solid var(--bad);border-left-width:4px;border-radius:.5rem;padding:.75rem 1rem;margin:0 0 1rem;overflow-wrap:anywhere}"
      , "code{font-size:.9em;overflow-wrap:anywhere}"
      ]
