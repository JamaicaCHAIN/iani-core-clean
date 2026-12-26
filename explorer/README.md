# JamExplorer

Follows an IANI node and shows its blocks, accounts and goods tokens as web pages. It is written in Haskell.

It does not take the node's word for a balance. It reads the blocks from the first one, works out every balance, fee, reward and goods token itself, and compares its records with the node's, byte for byte. At the first difference it stops and says what differs.

It is for test networks, whose coins are worth nothing. Everything on them is public.

## Run it

You need [GHC](https://www.haskell.org/ghcup/) 9.4 or newer with four libraries. On Ubuntu 24.04:

```sh
sudo apt install ghc libghc-warp-dev libghc-aeson-dev libghc-http-client-dev libghc-crypton-dev
explorer/build.sh
```

Then start [a node](../docs/running-a-node.md), and beside it:

```sh
target/explorer/iani-explorer
```

The pages are at <http://127.0.0.1:8080>, for this computer only. `--help` lists the options:

- `--node URL` and `--chain FILE` follow another node or network. A network you made with `--chain lab-from-source` needs the file that `iani-node export-chain-spec --chain lab-from-source --raw` prints.
- `--once` reads to the newest block, compares, and stops.
- `--every-block` compares after every old block too. The node has to keep its old records, so start it with `--state-pruning archive`.

## What it checks

- Each block's hash matches its contents' header, and it builds on the block before.
- Transaction counters are in order, and every fee could be paid.
- Balances, counters, waiting rewards, listings, units, orders and the total supply match the node's records. It compares every record at every new block it sees. Above 5,000 records it does that at every hundredth block, and in between only for what changed. While it catches up on old blocks it compares only at the end, because nodes drop old records.
- New IANI follow the schedule. The Supply page shows both sums.

When the network switches to a longer chain, it goes back to the last shared block and reads on from there. Replaced blocks stay visible, marked as replaced, until the program is restarted.

## What it does not check

- Signatures and proof of work. It trusts the node for those, so follow a node of your own.
- That a block's transactions match the root in its header.
- What a call costs that people may not make. Such a call fails but still pays a fee, and the node is asked how much.

It keeps everything in memory and reads the chain again each time it starts.

## The parts

| File | Contents |
|---|---|
| `../model/Rules.hs` | The rules for payments, rewards and goods tokens, shared with the [model](../model/README.md) |
| `src/Ledger.hs` | What the node adds: fees for computation, failed transactions, and its records |
| `src/Wire.hs`, `src/Hash.hs` | The node's binary format, hashes and addresses |
| `src/Node.hs` | Questions to the node |
| `src/Follow.hs` | Keeping up, undoing blocks and comparing |
| `src/Pages.hs` | The web pages |
| `test/Trace.hs` | The test below |

## Test it

```sh
explorer/check.sh          # seeds 1 to 100, each a chain of 60 blocks
explorer/check.sh 500 200  # 200 others, starting at 500
```

This runs random blocks through the node's own runtime (`runtime/examples/block_trace.rs`), and compares every fee, result and record after every block. Transactions the runtime keeps out of a block must be refused here too. If they disagree, one has a bug or the written rule is unclear. Report it before changing either.

The prices of calls in `src/Ledger.hs` were taken from the runtime, because the design leaves them open. After changing a call's weight, this check fails until they are updated.
