#!/usr/bin/env bash
# Builds the Rust contract for PolkaVM (work.polkavm) and its sums for
# WebAssembly (work.wasm). Needs `cargo install polkatool --version 0.38.0` and
# `rustup target add wasm32-unknown-unknown`.
set -euo pipefail
cd "$(dirname "$0")"
# The PolkaVM target is not in Rust yet, which is what the bootstrap flag is for.
RUSTC_BOOTSTRAP=1 cargo build -q --release -Zbuild-std=core -Zjson-target-spec \
    --target "$(polkatool get-target-json-path --bitness 64)"
cargo run -q --release --manifest-path link/Cargo.toml -- target/riscv64emac-unknown-none-polkavm/release/work.elf work.polkavm
cargo build -q --release --target wasm32-unknown-unknown
cp target/wasm32-unknown-unknown/release/work.wasm work.wasm
ls -l work.polkavm work.wasm
