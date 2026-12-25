#!/usr/bin/env bash
# Runs random blocks through the node's runtime and through JamExplorer.
#
#     explorer/check.sh [first seed] [runs]
set -euo pipefail
cd "$(dirname "$0")/.."

explorer/build.sh
cargo run -q --release --locked -p iani-runtime --example block_trace -- "$@" |
    target/explorer/check-trace
