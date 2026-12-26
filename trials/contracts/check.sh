#!/usr/bin/env bash
# Runs random contracts on the engine and works everything out again in Haskell.
#
#     check.sh [first seed] [runs] [steps]
set -euo pipefail
cd "$(dirname "$0")"

mkdir -p target/haskell target/explore
ghc -v1 -O1 -Wall -Wno-name-shadowing -ihaskell -outputdir target/haskell -o target/haskell/check haskell/Main.hs
SKIP_WASM_BUILD=1 cargo build -q --release --locked -p iani-runtime --example trace
for machine in evm pvm; do
    echo "== $machine"
    target/release/examples/trace "$machine" "${1:-1}" "${2:-20}" 2> "target/$machine.log" | target/haskell/check
done
echo "== every sequence of up to ${3:-6} steps"
ghc -v1 -O1 -Wall -Wno-name-shadowing -Wno-incomplete-uni-patterns -ihaskell -outputdir target/explore -o target/explore/explore haskell/Explore.hs
target/explore/explore "${3:-6}"
