#!/usr/bin/env bash
# Builds JamExplorer and its test into target/explorer.
#
# Needs GHC with warp, aeson, http-client and crypton. On Ubuntu:
#   apt install ghc libghc-warp-dev libghc-aeson-dev libghc-http-client-dev libghc-crypton-dev
# Set GHC to use a particular one.
set -euo pipefail
cd "$(dirname "$0")/.."

build() {
    mkdir -p "target/explorer/$1"
    "${GHC:-ghc}" -v0 -O1 -threaded -rtsopts -Wall -Wno-name-shadowing \
        -imodel -iexplorer/src \
        -outputdir "target/explorer/$1" -o "target/explorer/$2" "$3"
}

build program iani-explorer explorer/src/Main.hs &
program=$!
build test check-trace explorer/test/Trace.hs
wait "$program"
