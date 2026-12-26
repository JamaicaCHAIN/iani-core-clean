#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
cargo build -q --release -p guest --target wasm32-unknown-unknown
cargo run -q --release -- target/wasm32-unknown-unknown/release/guest.wasm
