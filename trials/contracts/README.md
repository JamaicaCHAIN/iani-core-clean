# Contracts trial

Can people build and deploy their own contracts on IANI? This puts a contract engine, the Polkadot SDK's `pallet-revive`, into a copy of IANI's runtime and tries it. It is not part of the node, not for real money, and settles nothing: which engine IANI uses is still open.

The node's own source is used unchanged. `runtime/src/lib.rs` is a copy of the real runtime, and the parts that differ are marked "Trial".

```sh
./check.sh                  # random contracts on the engine, worked out again in Haskell
./check.sh 5000 100 7       # 100 other seeds, and sequences of up to 7 steps
cargo test --release -p iani-runtime

cargo build --release -p iani-node -p iani-runtime --bins --examples
python3 node.py             # deploys on a mining node, and times it. About 7 minutes
wasm-speed/run.sh           # the same sums in a WebAssembly engine
```

`check.sh` needs GHC 9.4 and `protoc`. The compiled contracts are included. To build them again: `npm ci && npm run build` in `contracts/`, and `rust-contract/build.sh`.

| Path | Contents |
|---|---|
| `contracts/` | Test contracts in Solidity: a stall selling goods, one-of-a-kind crafts, and thieves |
| `rust-contract/` | One of them again, in Rust |
| `haskell/Evm.hs` | The Ethereum machine, written from its published rules |
| `haskell/Main.hs` | Compares it with what the engine did |
| `haskell/Explore.hs` | A small model checker: tries every short sequence of actions on a compiled contract |
| `runtime/examples/trace.rs` | Runs the contracts and random programs in IANI blocks, and writes down the results |

## What it found, 2026-12-26

**It works.** `pallet-revive` 0.25.0 needs exactly the SDK versions IANI has, and nothing from proof of stake. Contracts ran in mined blocks, and one that never ends was stopped. The transactions that today's wallets sign still decode as they are.

**The engine and the Haskell agree** on all 26,400 random transactions: results, refusals, events, balances and stored values. Three builds were held to the same answers: Ethereum machine code, PolkaVM code from Solidity, and PolkaVM code from Rust.

**The stall's money rules hold** in all 3,388 situations that up to 7 actions can reach. The same checker finds the theft in a contract written badly on purpose. The engine does not stop such a theft by itself.

What would need deciding or changing before IANI could use this engine:

- **It creates IANI.** At the start it makes one atomic unit for its own account. That breaks the rule that only mining creates IANI. After that the supply always matched what was mined.
- **8 decimals.** Ethereum wallets and tools expect 18. The engine's setting for the difference cannot hold the 10^10 it needs, so here contracts count atomic units, and Solidity's `1 ether` would mean 10,000,000,000 IANI.
- **Balances in contracts are public.** Nothing here fits with private payments yet.
- **Deploying counts as two transactions** in an account's sequence, which a wallet has to know.
- **Fees are not tuned.** The engine charged 2 to 13 times the time the longer runs really took on this computer.
- **No built-in BLS12-381**, the curve many Groth16 proofs use. It has BN254, an older curve with a smaller safety margin.

## Compared with a WebAssembly engine

| | `pallet-revive` | WebAssembly |
|---|---|---|
| Contracts in Rust | Yes, on PolkaVM (RISC-V, not WebAssembly), through a low-level library | Yes |
| Contracts in Solidity | Yes | Not directly |
| Ready for IANI's SDK version | Yes | No. The SDK's own, `pallet-contracts`, stops one version behind (52.0.0). CosmWasm's machine needs code outside the runtime. A custom one is ours to write |
| Tools | Solidity's. [ink!, the main Rust toolkit, ended in January 2026](https://forum.polkadot.network/t/discontinuation-of-ink-rust-smart-contract-language/16849) | CosmWasm's, if its interface is copied |
| `sums(10000)`, from Rust | 2.5 ms, including about 1 ms to ask the node | 25.5 ms, with wasmi 2.0.6 |
| A small Rust contract | 1.2 KB with no library | 0.8 KB with no library and only the sums. 175 KB for a tiny stall with CosmWasm's library, before shrinking tools |

The WebAssembly time is for one kind of work, 256-bit sums, which suits WebAssembly badly. It ran as it would inside the runtime, but outside a node.

## Not covered

- Gas. The Haskell does not count it, so nothing here checks that the engine charges the same everywhere.
- Ethereum wallets such as MetaMask, which this runtime refuses.
- The built-in contracts for signatures and proofs.
- Several nodes, long chains, attacks on fees or storage, and a security review.
- Instructions used by contracts to read gas or block details that IANI has no use for.
