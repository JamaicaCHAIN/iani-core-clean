{-# LANGUAGE OverloadedStrings #-}

-- | JamExplorer: follows an IANI node, works out every balance and goods token
-- from the blocks, and shows them on web pages.
module Main (main) where

import Control.Concurrent (forkIO)
import Control.Exception (try)
import Control.Monad (unless, void)
import Data.Aeson
import Data.Aeson.Types (parseEither)
import Data.IORef
import qualified Data.Map.Strict as Map
import Data.Maybe (isNothing)
import Data.String (fromString)
import Network.Wai.Handler.Warp (defaultSettings, runSettings, setHost, setPort)
import System.Environment (getArgs)
import System.Exit (die, exitFailure)
import System.IO
import Text.Read (readMaybe)

import Follow
import Hash
import Ledger
import Node
import Pages

data Asked = Asked
  { nodeAt :: String
  , chainFile :: FilePath
  , port :: Int
  , everyOne :: Bool
  , once :: Bool
  }

usage :: String
usage =
  unlines
    [ "Follows an IANI node and shows its blocks, accounts and goods tokens."
    , ""
    , "  --node URL      The node's address. http://127.0.0.1:9944 unless you say."
    , "  --chain FILE    The network's chain file. node/chains/lab.json unless you say."
    , "  --port NUMBER   Where to show the pages, on this computer only. 8080 unless you say."
    , "  --every-block   Compare with the node after every old block too. The node has to"
    , "                  keep old records: start it with --state-pruning archive."
    , "  --once          Read up to the newest block, compare, and stop. No pages."
    ]

arguments :: Asked -> [String] -> Either String Asked
arguments a args = case args of
  [] -> Right a
  "--node" : url : more -> arguments a {nodeAt = url} more
  "--chain" : file : more -> arguments a {chainFile = file} more
  "--port" : n : more | Just p <- readMaybe n, p > 0, p < 65536 -> arguments a {port = p} more
  "--every-block" : more -> arguments a {everyOne = True} more
  "--once" : more -> arguments a {once = True} more
  _ -> Left usage

main :: IO ()
main = do
  hSetBuffering stdout LineBuffering
  asked <- either die pure . arguments (Asked "http://127.0.0.1:9944" "node/chains/lab.json" 8080 False False) =<< getArgs
  chain <- either die pure =<< eitherDecodeFileStrict (chainFile asked)
  first <- either die pure $ flip parseEither chain $ withObject "chain file" $ \o ->
    o .: "genesis" >>= (.: "raw") >>= (.: "top")
  records <- maybe (die "The chain file has something in it that is not hex.") pure $
    Map.fromList <$> mapM (\(k, v) -> (,) <$> unhex k <*> unhex v) (Map.toList first)
  setup' <- either die pure (readGenesis records)
  node <- connect (nodeAt asked)
  ref <- newIORef (newWorld setup')
  let options = Options (everyOne asked)
  if once asked
    then do
      result <- try (catchUp options node ref)
      either (\(Trouble why) -> die why) pure result
      w <- readIORef ref
      unless (null (differs w)) exitFailure
      if isNothing (checked w)
        then putStrLn "The node has no blocks yet."
        else putStrLn ("Every balance and goods token matches the node's at block " ++ show (top w) ++ ".")
    else do
      void (forkIO (follow options node ref))
      putStrLn ("JamExplorer is at http://127.0.0.1:" ++ show (port asked))
      runSettings (setHost (fromString "127.0.0.1") (setPort (port asked) defaultSettings)) (site ref)
