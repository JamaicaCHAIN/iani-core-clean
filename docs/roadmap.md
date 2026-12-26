# Roadmap

<!--
Milestones are in delivery order. Epics use the scholar-coordination roadmap
format; the size:kind:stack on each work item is its routing key.
-->

Order matters more than dates here, so there are none yet. Each milestone ends with something a person can use.

## What runs today

The [design](design.md) describes the whole of IANI. This table says how much of it exists. No public network exists, nothing here has been audited, and coins on any network built from this repository are worth nothing.

| Part | State |
|---|---|
| Coin schedule, difficulty, RandomX mining, fork choice | Built and tested, in the lab chain and the node |
| Node on several computers | First version. A Windows PC, a MacBook and a Windows laptop have mined one chain together |
| Finding other nodes | Built. No built-in or DNS seeds exist yet |
| Goods tokens | Built, with separate steps to present and confirm. One full test sale has gone through between home computers |
| Second version of the rules, and JamExplorer | Built in Haskell, for the public test rules |
| Formal specification | Runs in Haskell, with a model checker for its laws. It covers the whole design, most of which the node does not have yet |
| One-scan handover | Designed and specified |
| Private payments, held amounts, block weight | Designed and specified. Test networks use public accounts ([Appendix B](design.md#appendix-b-test-network-rules)) |
| Sponsored fees, gifts, swaps | Designed |
| Sovereignty and smart contracts | Designed and specified. They run on PolkaVM, which works in a trial outside the node |
| Private claims, app manifests, cultural records | Designed |

## M1 — Lab chain
Goal: The whole idea runs on one computer.
Exit: Mining, payments, goods tokens and reorganisations pass their tests; a second chain replays the demo and agrees.

### lab — Rules and reference chain
Coin schedule, ASERT difficulty, RandomX, signed transactions, fork choice, goods tokens. Done in the first pull request.

## M2 — Networked node
Goal: Several computers mine one chain together.
Exit: Three nodes and two miners on separate machines stay in agreement through a disconnect and a reorganisation.

### node — IANI node
A standalone Polkadot SDK node with proof of work in place of its default Aura, GRANDPA and Sudo.
- `M:spike:chain` Boot the pinned SDK release and list every privileged call that must go.
- `L:feature:chain` RandomX in `sc-consensus-pow`, with ASERT and most-work fork choice.
- `M:feature:money` Block rewards, maturity and fees from `iani-rules`.
- `M:feature:money` Goods tokens as a pallet that calls `iani-rules`.
- `M:test:chain` Feed the same random transactions to the node and the lab chain; balances must match.

### ops — Running it
Depends on: node
- `S:docs:docs` Guide: run a node on a Windows desktop.
- `M:feature:infra` Release builds for Windows, macOS and Linux with checksums.
- `S:test:infra` Measure memory, disk and hash rate on older desktops.

## M3 — The counter
Goal: Someone who has never used crypto redeems a plate of food from a phone.
Exit: A buyer and a seller complete the full jerk chicken flow by QR code on the test network, with any compatible wallet.

### redeem — One scan
Depends on: node
- `M:feature:money` Redeem with one scan: the holder signs, the seller sends, and the fee comes out of the locked IANI.
- `S:test:sec` Publish the exact bytes a wallet must produce for every action.
- `S:feature:money` Public seller record: units sold, handed over, refunded.

### gasless — No IANI needed to eat
Depends on: node
- `M:feature:money` A seller or sponsor can pay the network fee for a customer.
- `M:feature:money` Airdrops: a sponsor locks IANI or goods tokens for people to claim; unclaimed ones go back.

### explorer — JamExplorer
Depends on: node
- `M:feature:web` Blocks, transactions and goods tokens, with reorganisations shown honestly.

## M4 — Market
Goal: Goods tokens trade.
Exit: Two strangers swap JERK for APPLE without trusting each other.

### market — Trading
Depends on: node
- `M:feature:money` Swap offers that complete in full or not at all.
- `M:feature:web` Prices, volume and holders for each token.

## M5 — Sovereignty
Goal: Anyone can build on IANI.
Exit: Someone outside the project writes, tests and deploys a contract with the kit, and other people use it from an app on the test network.

### contracts — Smart contracts
Depends on: node
- `M:spike:chain` Hold contracts on PolkaVM to the shape in the specification (question Q in [decisions.md](decisions.md#open)).
- `L:feature:chain` Deploy and call contracts, with fees in IANI, the limits in the design and separate accounting for each contract.
- `M:test:sec` Try to create coins, pay out more than was put in, and stop the network from inside a contract.

### sovereignty — The development kit
Depends on: contracts
- `M:feature:sdk` Client library that talks directly to a node.
- `M:feature:sdk` Build, test, deploy and call contracts, with a local network on one computer.
- `M:feature:sdk` Templates: tickets, art and music, community votes, agreements that pay on acceptance.
- `M:feature:sec` Signed app manifests.

### claims — Private claims
Depends on: gasless, contracts
- `L:feature:sec` Valid credential, one claim per campaign, nothing personal published, checked by IANI's own nodes.

## M6 — Public testnet
Goal: People everywhere run it without us.
Exit: 60 days of public operation, the last 30 without a critical fault; at least 20 independent miners in at least five different places.

### private — Private payments
Depends on: node
- `L:spike:sec` Run Zcash's Orchard library alone: licence, proof time on a cheap phone, checking time on an old desktop.
- `L:feature:chain` A pool of private coins in place of public accounts, with mining rewards paid into it.
- `M:feature:money` Hold rewards, seller payouts, refunds and failed purchases until their owner collects them.
- `M:feature:chain` Count blocks and fees by weight, with a separate limit on proof checking time.
- `L:feature:sec` Library for wallets: keys, scanning, proofs and viewing keys.
- `M:feature:money` Buying goods from the private pool without showing the buyer.
- `M:test:chain` Try to create coins, spend one twice, and link payments.

### testnet — Open network
Depends on: node, private
- `M:test:chain` Attack drills: rented hash power, bad clocks, network splits.
- `S:docs:docs` Workshop kit for schools and community centres.

## Before a public testnet

- Two implementations agree on issuance and difficulty, and both chains agree on balances.
- Three nodes and two miners on separate machines stay in agreement through a disconnect and a reorganisation.
- Questions A to D in [decisions.md](decisions.md#open) are settled. The 6, 12, 24 and 48-hour difficulty settings are compared under sudden changes from 0.1x to 10x hash power, dishonest clocks and network splits.
- Memory, disk, sync time and hash rate are measured on older desktops.

## Before a network with real value

- At least 60 days of public testnet, the last 30 without a critical fault.
- At least 20 independent miners in at least five different places.
- An external security audit of consensus, node, private payments and contracts, including a search for hidden privileged powers.
- Attack drills covering rented hash power, bad clocks and network splits.
- At least two independently built clients or verifiers, and several independent first-contact nodes.
