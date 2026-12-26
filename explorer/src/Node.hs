{-# LANGUAGE OverloadedStrings #-}

-- | Asks an IANI node for blocks and records, over its HTTP interface.
module Node
  ( Node
  , Trouble (..)
  , connect
  , Header (..)
  , bestNumber
  , hashesAt
  , blocksAt
  , recordsAt
  , keysUnder
  , costOf
  ) where

import Control.Exception (Exception, throwIO, try)
import Control.Monad (unless)
import Data.Aeson
import Data.Aeson.Types (Parser, parseEither)
import Data.ByteString (ByteString)
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import Data.Text (Text)
import qualified Data.Text as T
import Network.HTTP.Client
import Numeric (readHex)

import Hash
import Wire (putCompact)

data Node = Node Manager Request

-- | The node could not be reached, or did not make sense.
newtype Trouble = Trouble String

instance Show Trouble where
  show (Trouble why) = why

instance Exception Trouble

connect :: String -> IO Node
connect url = Node <$> newManager defaultManagerSettings <*> parseRequest url

data Header = Header
  { number :: Integer
  , parent :: ByteString
  , logs :: [ByteString]
  , digest :: ByteString -- ^ The hash worked out from the header itself.
  }

-- | Bytes, written as hex.
newtype Hex = Hex ByteString

instance FromJSON Hex where
  parseJSON = withText "hex" $ \t -> maybe (fail "not hex") (pure . Hex) (unhex (T.unpack t))

instance FromJSON Header where
  parseJSON = withObject "header" $ \o -> do
    n <- o .: "number" >>= quantity
    Hex up <- o .: "parentHash"
    Hex state <- o .: "stateRoot"
    Hex inside <- o .: "extrinsicsRoot"
    items <- o .: "digest" >>= (.: "logs")
    let found = [item | Hex item <- items]
        written = up <> putCompact n <> state <> inside <> putCompact (toInteger (length found)) <> mconcat found
    pure (Header n up found (blake2_256 written))

quantity :: Text -> Parser Integer
quantity t = case readHex (T.unpack (T.drop 2 t)) of
  [(n, "")] | "0x" `T.isPrefixOf` t -> pure n
  _ -> fail "not a number"

-- | Asks several things in one request. The answers keep the order.
askAll :: Node -> Text -> [[Value]] -> (Value -> Parser a) -> IO [a]
askAll _ _ [] _ = pure []
askAll (Node manager base) method questions parser = do
  let body = [object ["jsonrpc" .= ("2.0" :: Text), "id" .= i, "method" .= method, "params" .= params] | (i, params) <- zip [0 :: Int ..] questions]
      request = base {Network.HTTP.Client.method = "POST", requestBody = RequestBodyLBS (encode body), requestHeaders = [("content-type", "application/json")]}
  sent <- try (httpLbs request manager)
  reply <- case sent of
    Left why -> bad ("The node did not answer: " ++ brief why)
    Right r -> pure (responseBody r)
  answers <- either (\_ -> bad "The node's answer could not be read.") pure (eitherDecode reply :: Either String [Value])
  let byId = Map.fromList (concatMap (either (const []) pure . parseEither answer) answers) :: Map Int (Either Text Value)
  mapM (\i -> maybe (bad (T.unpack method ++ " got no answer.")) (either (bad . refused) (either (bad . refused . T.pack) pure . parseEither parser)) (Map.lookup i byId)) [0 .. length questions - 1]
  where
    bad = throwIO . Trouble
    refused why = T.unpack method ++ ": " ++ T.unpack why
    answer = withObject "answer" $ \o -> do
      i <- o .: "id"
      failure <- o .:? "error"
      case failure of
        Just e -> (\m -> (i, Left m)) <$> e .: "message"
        Nothing -> (\v -> (i, Right v)) <$> o .: "result"
    brief (HttpExceptionRequest _ (ConnectionFailure _)) = "nothing is listening at that address."
    brief (HttpExceptionRequest _ ResponseTimeout) = "it took too long."
    brief _ = "the connection failed."

ask :: Node -> Text -> [Value] -> (Value -> Parser a) -> IO a
ask node method params parser = head <$> askAll node method [params] parser

bestNumber :: Node -> IO Integer
bestNumber node = number <$> ask node "chain_getHeader" [] parseJSON

-- | Hashes on the node's best chain. 'Nothing' above its newest block.
hashesAt :: Node -> [Integer] -> IO [Maybe ByteString]
hashesAt node heights =
  askAll node "chain_getBlockHash" [[toJSON h] | h <- heights] $ \v ->
    fmap (\(Hex h) -> h) <$> parseJSON v

-- | Whole blocks. Each header must hash to the block that was asked for.
blocksAt :: Node -> [ByteString] -> IO [(Header, [ByteString])]
blocksAt node wanted = do
  found <- askAll node "chain_getBlock" [[toJSON (hex h)] | h <- wanted] $ withObject "block" $ \o -> do
    block <- o .: "block"
    header <- block .: "header"
    inside <- block .: "extrinsics"
    pure (header, [x | Hex x <- inside])
  unless (map (digest . fst) found == wanted) $
    throwIO (Trouble "The node sent a block that does not match its own hash.")
  pure found

-- | What the node has stored under these keys, as of a block.
recordsAt :: Node -> ByteString -> [ByteString] -> IO (Map ByteString ByteString)
recordsAt node at keys = Map.unions <$> mapM batch (chunks 500 keys)
  where
    batch some = ask node "state_queryStorageAt" [toJSON (map hex some), toJSON (hex at)] $ \v -> do
      sets <- parseJSON v :: Parser [Value]
      pairs <- concat <$> mapM (withObject "changes" (.: "changes")) sets
      pure (Map.fromList [(k, x) | (Hex k, Just (Hex x)) <- pairs])

-- | Every key that starts this way.
keysUnder :: Node -> ByteString -> ByteString -> IO [ByteString]
keysUnder node at prefix = go Nothing
  where
    page = 1000 :: Int
    go after = do
      found <- ask node "state_getKeysPaged" [toJSON (hex prefix), toJSON page, toJSON (hex <$> after), toJSON (hex at)] $ \v ->
        map (\(Hex k) -> k) <$> parseJSON v
      if length found < page then pure found else (found ++) <$> go (Just (last found))

-- | What the node charges for running a transaction, apart from its size.
-- Only needed for calls that people may not make.
costOf :: Node -> ByteString -> IO Integer
costOf node tx = ask node "payment_queryFeeDetails" [toJSON (hex tx)] $ withObject "fees" $ \o -> do
  parts <- o .: "inclusionFee"
  (+) <$> (parts .: "baseFee" >>= amount) <*> (parts .: "adjustedWeightFee" >>= amount)
  where
    amount v = case v of
      String t -> quantity t
      _ -> parseJSON v

chunks :: Int -> [a] -> [[a]]
chunks _ [] = []
chunks n xs = let (a, b) = splitAt n xs in a : chunks n b
