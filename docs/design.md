# IANI design

The technical specification of IANI: exact rules, parameters and the reasons for them. It gives the detail behind the [whitepaper](../WHITEPAPER.md). If the two disagree, the whitepaper wins and this document has a mistake.

This document describes the design, not the state of the software. [What runs today](roadmap.md#what-runs-today) is in the roadmap. The test networks follow the simpler rules in [Appendix B](#appendix-b-test-network-rules), where payments are public and coins are worth nothing. Numbers still to be settled by measurement or by the community are listed in [decisions.md](decisions.md#open).

## Contents

1. [Mission and principles](#1-mission-and-principles)
2. [System overview](#2-system-overview)
3. [Consensus and mining](#3-consensus-and-mining)
4. [Monetary policy](#4-monetary-policy)
5. [Goods tokens](#5-goods-tokens)
6. [Payments, transactions and fees](#6-payments-transactions-and-fees)
7. [Implementation](#7-implementation)
8. [Wallets](#8-wallets)
9. [Getting IANI](#9-getting-iani)
10. [Sovereignty: apps and smart contracts](#10-sovereignty-apps-and-smart-contracts)
11. [Data sovereignty](#11-data-sovereignty)
12. [Infrastructure sovereignty](#12-infrastructure-sovereignty)
13. [Community distribution](#13-community-distribution)
14. [Governance, upgrades and forks](#14-governance-upgrades-and-forks)
15. [Security](#15-security)
16. [Appendix A. What we derive from other networks](#appendix-a-what-we-derive-from-other-networks)
17. [Appendix B. Test network rules](#appendix-b-test-network-rules)
18. [References](#references)

## Abstract

IANI, said "I an' I", is an independent Layer 1 blockchain secured by proof of work that favours ordinary CPUs. Its native coin has the same name and is created only by mining. There is no premine, founder share, presale or stake requirement, and the price floats. Every payment is private.

On top of IANI, any seller can issue **goods tokens**: tradable claims on real everyday things, such as a plate of jerk chicken or a bag of apples. A goods token moves as freely as a memecoin, but every unit has IANI locked behind it. When the seller hands over the food, the token is burned and the seller is paid. If the listing expires first, the holder takes the locked IANI back.

A sponsor can pay the network fee, so someone with a free meal token needs no IANI to eat.

Anyone can also build on IANI. **Sovereignty** is its own development kit, with which users, node operators and developers create and deploy apps and smart contracts.

IANI depends on no other chain, exchange, bank or company. The project grows through access, education and local commerce, and is open to everyone. It should keep working after the people who started it are gone.

### Names

IANI is the name of the network, its coin and the coin's ticker. It is said "I an' I" and comes from the Rastafari "I and I", which speaks of people as one [[44]](#references). Where the difference matters, this document says "the network" or "the coin". Until December 24, 2026 the network was called JamaicaCHAIN and the coin JMC.

## 1. Mission and principles

The 2024 manifesto called for technological independence, protection of culture, equal access to the digital economy and a voice for every community [[1]](#references). That mission stands. The means have changed: accessible mining replaces delegated stake, and voluntary distribution replaces fixed allocations to a team and a public sale.

1. **Founder independence.** Anyone can inspect, build and run the protocol. Founders have no special power to mint, seize, pause, upgrade or produce blocks.
2. **Open to everyone.** Local ownership comes from access, training and funding. Consensus never checks where someone is.
3. **No stake barrier.** Mining does not require buying or locking IANI.
4. **Self-custody.** People hold their own keys. No service in the middle can become mandatory.
5. **Fixed, public money rules.** Issuance is part of consensus, and only a public rule change that node operators choose to run can alter it.
6. **Use before speculation.** Wallets, meals, merchants and education matter whatever IANI trades at.
7. **Privacy by design.** Names, identity documents, home addresses, location history and private agreements never go on the public ledger.
8. **Explicit trust.** Anything that depends on a seller, an app or a proof system says so, and says what happens when it fails.
9. **A protocol, not a business.** Like Bitcoin, IANI is software and rules that anyone can run. Businesses that use it answer for themselves (section 14.4).

### Three kinds of sovereignty

| Pillar | What a person gets | How |
|---|---|---|
| Economic | Hold and exchange value without asking permission | IANI, goods tokens, self-custody, open commerce |
| Data | Prove what is needed and disclose nothing else | Data kept on the user's device, selective disclosure, zero-knowledge proofs |
| Infrastructure | Run the systems they rely on | Independent nodes, Sovereignty, verifiable releases, community mirrors |

The network does not claim absolute anonymity, guaranteed uptime or independence from internet providers and electricity.

### Out of scope

Homes, land, vehicles, company shares and other titled property are out of scope. They need courts, registries and legal wrappers. A plate of food needs a cook. An earlier concept built on tokenized property has been set aside.

## 2. System overview

| Part | What it does | Who controls it |
|---|---|---|
| IANI | The coin, private payments, goods tokens, contracts, blocks, consensus | Independent miners and full nodes |
| Sovereignty | The development kit for creating and deploying apps and smart contracts on IANI | Open source; anyone can use or change it |
| Wallets | Keys, signing, payments, presenting tokens | The person using one; any compatible software |
| Sellers | Listing goods, confirming handovers | Each seller |
| JamExplorer | Blocks, transactions, tokens and seller records, recomputed from the chain | Anyone who runs one |
| Apps | Whatever people build | Whoever builds and uses them |
| Community funds | Gifts, education, equipment | Independent stewards, using money they hold |

None of the parts below the first row has authority over consensus. If every one of them disappeared, a person with a node and a key could still send IANI and redeem a token.

```text
   Users, sellers, sponsors, node operators, developers
                          |
        Wallets       Apps       JamExplorer
                          |
      Sovereignty kit and public node interfaces
                          |
                        IANI
        RandomX proof of work, independent nodes
      private payments, goods tokens, smart contracts
```

### What we derive from other networks

The main ideas are below. [Appendix A](#appendix-a-what-we-derive-from-other-networks) covers each in full.

| Network | What IANI takes | What it leaves |
|---|---|---|
| Bitcoin | Permissionless mining, independent verification, predictable issuance, public improvement proposals | Hardware-specialised mining |
| Monero | RandomX, a mining community built on ordinary computers [[2]](#references) [[3]](#references), and privacy that is on for everyone | Ring signatures |
| Bitcoin Cash | ASERT difficulty adjustment [[4]](#references) | Large blocks at launch |
| Zcash | Slow-start issuance [[5]](#references) and shielded payments (section 6) | Founder reward, public addresses |
| Ethereum | Token interfaces, readable signing, shared contracts that anyone can deploy [[6]](#references) | Proof of stake, fee burning |
| Polkadot | A Rust SDK for building a standalone chain [[7]](#references) | Relay chain, DOT staking, token voting |
| Cardano | Written design reasons, money rules checked against independent models [[8]](#references) | Stake pools |
| Avalanche | Special-purpose networks, if ever needed [[9]](#references) | Several chains at launch |
| TRON | Simple payments and one common token format [[10]](#references) | Elected block producers |
| Stellar | Claimable balances [[11]](#references) | Pre-issued supply |
| Solana | Memecoins as the origin of goods tokens, one shared token program, low fees, people paid to run real equipment [[54]](#references) [[55]](#references) | Proof of stake, fee burning, data-centre hardware |
| XRP Ledger | A native coin that connects trades between goods [[12]](#references) | Trusted validator lists |
| Sui | Sponsored fees, simple sign-in, assets as objects, several actions in one step [[13]](#references) [[14]](#references) | Stake-based consensus |
| Polygon | Separate accounts for each part, so one failure stays contained [[15]](#references) | POL, shared settlement |
| Midnight | Private inputs with public proofs [[16]](#references) | Its platform, its tokens and its approved block producers |
| DOOM | Small, portable code that needs no special hardware [[59]](#references) | The game |

These networks' security and economics do not carry over, and naming them does not imply a partnership.

## 3. Consensus and mining

### 3.1 Parameters

| Parameter | Value |
|---|---|
| Consensus | Nakamoto-style proof of work |
| Hash function | RandomX, unmodified reference implementation |
| Chain choice | Most total valid work, never block count |
| Exact tie in work | The lower proof-of-work hash wins, so all nodes agree |
| Block interval | 120 seconds on average |
| Difficulty | ASERT, adjusted every block, 12-hour half-life |
| Timestamp floor | Later than the parent block |
| Timestamp ceiling | At most 600 seconds ahead of the checking node's clock |
| RandomX key | Id of an earlier block; changes every 2,048 blocks after a 64-block delay |
| Mining reward maturity | 100 blocks, about 200 minutes |
| Block limit | 4,194,304 units of weight (section 3.5), and 2 seconds of computing |
| Share of a block open to ordinary transactions | 75% |
| Empty blocks | Valid |
| Finality | Probabilistic; more confirmations lower the risk but never remove it |

There is no finality vote, because a vote needs a fixed set of voters.

A block header carries the parent hash, height, state root, transactions root and a digest. The digest holds the one-time key that can collect the miner's reward, and then the seal, which is the nonce. The time is the first entry in the block body, and the target is not stored in the block, because every node calculates it. The node hashes the header without its seal. The RandomX hash of that and the nonce, read as a big-endian number, must not exceed the target. Every node recomputes the target, the work, the ledger and the reward for itself. A failed transaction never leaves a half-applied change behind.

### 3.2 Why RandomX

RandomX is designed around what general-purpose processors do well. Miners can use a fast mode needing about 2,080 MiB of shared memory, while nodes can verify in a light mode using 256 MiB. Both give the same result [[2]](#references). This keeps a household desktop useful. It does not make every CPU equal, make mining profitable or rule out specialised hardware forever.

### 3.3 Difficulty

ASERT sets each target from how far the chain is ahead of or behind schedule since block 1, using integer arithmetic only [[4]](#references). With a 12-hour half-life, falling 12 hours behind makes mining twice as easy. No difficulty rule creates blocks if everybody stops mining.

### 3.4 Who does what

- **Miners** propose blocks and earn the block reward and fees.
- **Full nodes** check every rule and relay valid blocks. They earn nothing for this, and they are what stops a dishonest miner from printing coins.
- **Light clients** check headers and proofs, with their limits shown to the user.

Anyone in the world can do any of these without identity papers, membership or a stake, and the rules are the same everywhere. Independent pools and pool-free designs such as P2Pool are encouraged [[17]](#references), and no official pool should control the network. Published figures on places, nodes and mining concentration are estimates, never consensus facts.

### 3.5 Capacity

Blocks are limited by weight, following Bitcoin's BIP 141 [[26]](#references):

`weight = 4 × ledger bytes + 1 × proof and signature bytes`, with at most 4,194,304 units in a block.

Ledger bytes are what every node keeps and searches: headers, new coins, spent markers, encrypted notes, fees, goods actions and contract state. Proofs and signatures are only needed to check a block. Fees follow weight at 25 atomic units per unit, so a ledger byte costs 100.

| Private payment of about 9.2 kB | 1 MiB size limit | 4 MiB weight limit |
|---|---:|---:|
| Counts as | 9,163 bytes | about 14,280 units |
| Payments in a block, using 75% of it | about 85 | about 220 |
| Payments a second | 0.7 | 1.8 |
| Real bytes in such a block | 0.8 MB | 2.0 MB |

The gain has a cost. Blocks full of private payments add about 530 GB a year, or about 100 GB for a node that drops old proofs after checking them. A block made almost only of proofs can approach 4 MiB. Proofs are light in weight and slow to check, so the computing limit covers them separately.

The limits are set by what household computers can keep up with, in sync time, disk, memory and bandwidth. A change that shuts those computers out does not ship.

### 3.6 How nodes find each other

A blockchain has no central server, so a new node has to be told about at least one other node. IANI follows Bitcoin Core, which uses five methods [[52]](#references) [[53]](#references).

| Method | In Bitcoin Core | In the IANI node |
|---|---|---|
| Built-in seeds | A list of nodes compiled into each release, used when DNS fails | `bootNodes` in the network's file |
| DNS seeds | Domain names, run by volunteers, that answer with working nodes | `--dns-seed NAME` |
| Asking peers | Nodes pass on the addresses they know | The SDK's Kademlia table |
| Remembered peers | `peers.dat`, saved every 15 minutes, with addresses forgotten after about 30 days | `peers.txt` in the node's data folder, with the same times |
| Opening the router's port | PCP and NAT-PMP, on by default | `--open-port`: PCP, NAT-PMP and UPnP, off by default |

It differs from Bitcoin in three ways:

- An IANI address includes the node's identity, so a node can tell that it reached the computer it meant to. DNS seeds therefore answer with `dnsaddr` text records at `_dnsaddr.NAME`, not plain IP addresses.
- Only peers that a node followed the chain with are saved. Bitcoin also keeps addresses it has only heard of.
- Opening a port exposes a home computer to the internet, so the person running the node has to ask for it.

None of this removes the need for one node that anyone can reach. If every node is behind a home router, no newcomer can get in. Whoever runs the first contacts can also choose what a newcomer sees first, so a public network needs several independent ones. Proof of work still protects a newcomer who reaches even one honest node.

Each network ships its first block as a fixed file. Different computers can compile the same rules to slightly different bytes, which would otherwise put them on separate chains.

## 4. Monetary policy

### 4.1 Supply

| Property | Value |
|---|---|
| Coin | IANI |
| Smallest unit | 1 IANI = 100,000,000 atomic units |
| Supply at genesis | 0 |
| Only source of new coins | Block rewards |
| Full block reward | 250 IANI |
| Slow start | Reward rises linearly over the first 43,200 blocks, about 60 days |
| Halving | Every 2,000,000 blocks, about 7.61 years |
| Total ever issued under this schedule | 994,600,124.69979200 IANI |
| Hard ceiling | 1,000,000,000 IANI |
| Founder, team or treasury share | None |
| Fees | 100% to the miner of the block |

IANI is the only named unit, and it is written the same for any amount: 2 IANI, 0.5 IANI.

The slow start limits the windfall for whoever hears about the network first. The gap between the schedule and the ceiling can never be minted by anyone.

### 4.2 Formula

For a block at height `h`, with genesis at height 0:

```text
U = 100,000,000                    atomic units per IANI
era(h)       = floor((h - 1) / 2,000,000)
scheduled(h) = floor(250 * U / 2^era(h))
subsidy(0)   = 0
subsidy(h)   = floor(scheduled(h) * h / 43,200)    when 1 <= h <= 43,200
subsidy(h)   = scheduled(h)                        when h > 43,200
```

Issuance follows block height, not the calendar. The dates below assume blocks arrive exactly on target.

| Milestone | Block | Reward in IANI | IANI in existence, rounded |
|---|---:|---:|---:|
| Genesis | 0 | 0 | 0 |
| End of day 1 | 720 | 4.17 | 1,502 |
| Slow start ends | 43,200 | 250 | 5,400,125 |
| Year 1 | 262,800 | 250 | 60,300,125 |
| Year 4 | 1,051,200 | 250 | 257,400,125 |
| Last block before the first halving | 2,000,000 | 250 | 494,600,125 |
| Last block before the second halving | 4,000,000 | 125 | 744,600,125 |
| End of schedule | | 0 | 994,600,125 |

Two independent implementations, `crates/rules` in Rust and `tools/reference.py` in Python, are compared on every pull request.

### 4.3 Price

IANI floats. It is not pegged to the Jamaican dollar or anything else. The protocol makes no promise of a price floor, a return, redemption from a reserve or a buyback. Airdrops and payments move coins that already exist and never create new ones.

### 4.4 Paying for security

Miners are paid by new coins plus fees. Once new coins run out, only fees pay for security, and nobody can promise that will be enough. The alternative is a small permanent reward. Ten IANI a block, for example, would add about 2.6 million IANI a year and end the hard ceiling. The two policies cannot both be true, so the choice between them is made in public (question A in [decisions.md](decisions.md#open)). The schedule above is the finite one.

## 5. Goods tokens

### 5.1 What one is

A goods token is a claim on one real everyday thing from one named seller. It is not a share, a loan or a claim on the network, and only the seller owes the goods. It differs from a memecoin in one way: IANI is locked behind every unit.

### 5.2 Life of a token

1. **List.** A seller publishes what one unit redeems for, the price in IANI, the share taken at sale, how many units exist and when the listing expires.
2. **Buy.** The buyer pays the listed price. The seller receives the share taken at sale, never more than half. The rest is locked with the token.
3. **Send.** The holder can give, sell or trade the token to anyone.
4. **Present.** At the counter, the holder presents the token. The unit is locked so it cannot be spent elsewhere.
5. **Hand over.** The seller gives the goods and confirms. The unit is burned and its locked IANI goes to the seller.
6. **Or refund.** After the listing expires, whoever holds an unredeemed unit returns it for the locked IANI.

**One scan at the counter.** Steps 4 and 5 can be one action, `redeem`:

- The holder's phone signs an order naming the network, the listing, the units, the seller and the last block at which it is valid. It shows this as a code. Nothing is sent yet.
- The seller's phone checks the signature and that the token is still held, then sends the order. The chain checks both again, burns the units and pays the seller the locked IANI less the network fee.
- The holder needs no IANI and makes no private payment. The seller's side needs no private proof either.
- An order works only once. It carries a number the chain remembers until the order expires, so a seller cannot send it again to burn other units under the same key. It lasts at most 10 blocks, about 20 minutes. If the locked IANI is less than the fee, the order is refused.
- Until it is in a block, the holder could still move the token, and the seller would lose that sale. For a large order, the seller can ask for steps 4 and 5 as above, which lock the unit first. Each seller chooses that limit in their own wallet.
- Once the seller has the order, they could send it without handing over the goods, as they can with a presented token.

If a token is presented and the seller declines, the holder gets it back at once. If the seller says nothing, the holder can take it back after 30 blocks, about an hour, and refund it once the listing has expired.

**Example.** Miss P lists JERK: one quarter jerk chicken with festival, at 2 IANI, with 25% taken at sale. Ann buys one. Miss P gets 0.5 IANI towards ingredients and 1.5 IANI is locked. Ann presents the token at lunch, Miss P hands over the plate and confirms, the token is burned, and Miss P receives the 1.5 IANI. If Miss P never opened, Ann would get 1.5 IANI back after the listing expired and would be out 0.5 IANI.

### 5.3 Rules

| Rule | Why |
|---|---|
| At least half the price is locked | A seller who vanishes cannot take everything |
| A listing's price and terms never change; a new price is a new listing | Every unit of one token is worth the same, so they trade freely |
| The item is described in up to 96 bytes of plain text on the chain | The buyer has the promise in writing |
| Symbols are not unique; a token is identified by its id and its seller | Nobody can own the word JERK, and wallets must show who the seller is |
| No token can be called IANI | Goods tokens are never mistaken for the native coin |
| A listing lasts at most 525,600 blocks, about two years | Nobody's IANI is locked forever |
| Locked IANI always equals what the outstanding units are owed | Checked by the chain's own audit after tests |

### 5.4 What the chain cannot do

The chain cannot see whether food changed hands. It limits what a dishonest seller can take, and records how many units each seller sold, handed over and refunded. Buyers should know three things:

- The share taken at sale is not refundable by the protocol. A buyer's worst case is losing that share.
- A refund returns the locked IANI, not whatever the holder paid someone else for the token.
- A seller can confirm a handover that did not happen once a token has been presented, so holders present only at the counter.

Sellers carry a risk too. IANI floats, so if its price falls, they still owe food they already sold. Short expiry dates limit this.

### 5.5 Trading

Trading goods tokens for IANI or for each other uses swap offers. One person offers, another accepts, and the swap completes in full or not at all. No pool of deposited coins stands in between. Offers carry a price limit and a deadline, because a miner can see waiting transactions and choose their order [[18]](#references).

## 6. Payments, transactions and fees

### Private payments

Every IANI payment hides its sender, receiver and amount. There is no public option.

| Part | Design |
|---|---|
| Money | Separate private coins ("notes") in one pool that starts empty, instead of account balances |
| Who paid | Hidden among every coin in the pool. A one-time marker stops double spending |
| Base | Zcash's Orchard protocol as corrected for Ironwood: written in Rust, no trusted setup, supply rule machine-checked [[46]](#references) [[47]](#references) |
| Mining reward | Held under a one-time key named in the header, and collected as a private coin after 100 blocks. The amount is public and checked against the schedule |
| Seller payouts, refunds, failed purchases | Held on the chain until the owner collects them (below) |
| Fee | Public, paid to the miner |
| Viewing keys | The holder can let someone see their payments without being able to spend |
| Replay protection | Every transaction names the network's genesis hash and the last block at which it is valid. Signatures carry a fixed prefix, so a login or document signature can never be replayed as a payment |

What this costs:

- **Supply.** Nobody can add up balances. Total supply rests on public rewards and on the proofs being sound. An outside audit of this part is required before the network carries real value.
- **Size.** A payment in Zcash's format with two actions takes about 9.2 kB [[48]](#references). With block weight, about 1.8 fit in a second (section 3.5).
- **Keys and wallets.** Orchard uses its own key type. A wallet has to scan new coins to find its own, and make proofs on the phone.
- **The node.** Private coins replace the Polkadot SDK's account, nonce and fee modules.
- **What still leaks.** Internet addresses, timing, fees and public goods actions.

**Held until collected.** A private coin needs a proof made for its receiver. The chain cannot make one for a seller who is offline or a holder it does not know, so it records an amount, a key and the first block in which it can be collected. The owner later sends `collect`, which moves the amount into the private pool as a coin of theirs.

| What | Held under | Can be collected |
|---|---|---|
| Mining reward and fees | A one-time key the miner puts in the header | After 100 blocks. A private spend does not show which coin it was, so the wait has to be enforced here |
| Seller's share at sale | The shop's key, added up per listing | At once |
| Locked IANI at handover, less the fee in a one-scan handover | The shop's key, added up per listing | At once |
| Refund after expiry | The unit's one-time key | At once |
| Purchase that fails | The buyer's one-time key. The price, less the fee | At once |

- The miner needs no private proof while mining, and none has to be remade when a block's fees change.
- The fee for collecting comes out of the amount, so nobody needs other IANI first.
- A held amount never lapses. It takes up space until it is collected.
- After every block, the private pool, the IANI locked in listings and contracts, and everything held must add up to the coins issued. This shows if more left the pool than went in. It does not show fake coins still inside it.
- The amount is visible until it is collected, and so is the time. Collecting several at once shows that they belong together, so a wallet should collect rewards and refunds one at a time.

**Goods tokens.** Listings stay public, because they are offers to everyone, and so do each seller's counts of units sold, handed over and refunded. The locked IANI is public per listing, so it can still be checked. Who bought is hidden. Each unit is held under a fresh one-time key, which hides the person but shows that the unit moved. Hiding the movement too takes private assets, as in Zcash's ZIP 226 [[49]](#references).

### Sponsored fees

A person holding a free meal token should not have to buy IANI to use it. A sponsor, usually the seller, can sign to pay the fee from IANI it already owns. The holder still signs the action, and the sponsor signs for that exact action, a maximum fee and an expiry. A sponsor can limit its total spend and the actions it covers. It never gains control of the holder's tokens, and miners are paid as usual.

At the counter no sponsor is needed: in a one-scan handover (section 5.2) the fee comes out of the locked IANI. Sponsors remain for other actions, such as giving a token to someone else.

### Fees

A transaction pays 25 atomic units for each unit of weight, plus the computing it uses, plus an optional tip. All of it goes to the miner of the block. Nothing is burned.

## 7. Implementation

| Piece | Choice |
|---|---|
| Consensus rules | One Rust crate of pure functions, with no clock, network or signature code |
| Node | Standalone chain on the Polkadot SDK, using the rules crate |
| Lab chain | One-machine reference chain, to check the node against |
| Second version of the rules | Haskell, in `model/`, outside the node |
| Formal specification | Haskell that can be run, in `model/Spec.hs`, and word for word in section 7.5 of the whitepaper |
| JamExplorer | Haskell, in `explorer/`. Recomputes every balance from the blocks with the rules in `model/` |
| Mining library | RandomX reference implementation through a thin Rust wrapper |
| Sovereignty | IANI's own development kit (section 10) |

Using the Polkadot SDK does not make IANI part of Polkadot. It uses no relay chain, validator set, DOT or parachain slot. The SDK's standalone template ships with authority-based block production, a finality vote and an administrator key [[19]](#references). All three are removed, and proof of work takes their place [[20]](#references). The audit covers what privileged calls can do, not just whether a module with that name is present.

Given the same successful transactions, the lab chain and the networked node must end with the same balances. A second version of the rules, written in Haskell in `model/`, must also agree with the Rust on the same random transactions, on every change. JamExplorer runs the same Haskell rules on the blocks of a live node and compares its records with the node's as each block arrives. It trusts the node for signatures and proof of work. Tests cover these properties:

- New IANI equals the schedule exactly, and nothing else creates any.
- All balances, unspendable rewards and locked IANI add up to the coins issued.
- Each goods token is redeemed or refunded at most once.
- A failed transaction changes nothing except the fee. A reorganisation undoes everything it should.
- Replayed, wrong-network and unauthorised transactions fail.

### The formal specification

`model/Spec.hs` states the full design: private coins, held amounts, goods tokens, contracts and blocks. `model/Laws.hs` checks it in two ways. It tries every sequence of up to four moves from three starting points in a small world, and then takes long random walks. Every state must obey the laws, and every cheating transaction must be refused. The cryptography is a stand-in there: a node reads the secret and checks the statement directly. So this tests the rules, not the proofs. A search of a small world is strong evidence and not a proof for every size.

The listing rules and the coin schedule are shared with `model/Rules.hs`, which is compared with the Rust.

No new cryptography is invented here. Dependencies are pinned, and public releases are reproducible, with checksums.

### Being small and portable

IANI should run on almost anything, as DOOM does [[59]](#references). Four rules serve that:

- Consensus rules use whole numbers only: no floating point, and so no processor that rounds differently.
- Nothing needs a graphics card or special hardware. Checking blocks takes 256 MiB of memory for RandomX.
- The rules crate touches no clock, file, network or operating system, and builds without the standard library.
- Everything that belongs to one platform sits in a thin layer around the rules, so a port replaces the layer and not the rules.

## 8. Wallets

A wallet is any software that holds a person's keys and signs for them. The network does not depend on a particular one, and anyone can write one. `runtime/tests/encoding.json` lists the exact bytes a wallet must produce.

A compatible wallet:

- Creates and keeps keys on the person's own device.
- Shows the app, the exact action, the amounts, the fee and the expiry before anyone signs.
- Shows who the seller of a goods token is, because symbols are not unique.
- Sets an expiry on every transaction.
- Finds the person's coins by scanning new ones, and collects held amounts one at a time.

## 9. Getting IANI

IANI is earned by nodes that mine, and it moves when people agree to use it with each other. A person can mine it, sell something for it, receive it as a gift, or buy it from someone who has it. No exchange account is needed to own, mine, send or verify IANI.

Two people can agree on any price in any currency, such as US dollars or Jamaican dollars. For example, a sponsor has US$500 and willing sellers ask US$0.10 for 1 IANI. The sponsor can buy 5,000 existing IANI and give 100 people 50 IANI each. The same trade works at J$10 for 1 IANI with J$50,000. No coins are created. The dollars change hands between the people themselves. The network records only the IANI.

## 10. Sovereignty: apps and smart contracts

### 10.1 What it is

**Sovereignty** is IANI's own development kit. With it, every user and node operator can create and deploy decentralized apps and smart contracts on IANI. IANI facilitates this and takes no part in what is built: there is no approval, listing fee or account to apply for.

It is programmatic. Wallet providers, developers and apps already on the chain can all use it to create and deploy further apps and contracts.

| Who | What they do with it |
|---|---|
| Users | Deploy a ready-made contract, such as tickets or a collection of art, by filling in its settings |
| Node operators | Deploy and call contracts through their own node, with nobody in between |
| Developers | Write contracts, test them on their own computer, deploy them and build apps on them |
| Wallet providers | Let people sign for apps and deploy contracts from inside a wallet |
| Apps and contracts | Create and call other contracts |

### 10.2 What is in it

| Part | What it does |
|---|---|
| Client library | Talks directly to a node: keys, signing, blocks, coins, goods tokens and contracts. It needs no account or API key from anyone |
| Contract tools | Build, test, estimate the cost of, deploy and call a contract |
| Local network | Runs a private chain on one computer, so nothing has to be tested with real coins |
| Templates | Starting points for tickets, art, music and crafts as NFTs, community votes, and agreements that pay when work is accepted |
| App manifest | Packages an app so that anyone can host it and a wallet can check it (section 12) |

### 10.3 Contract rules

- **Deploying is open to everyone.** It is an ordinary transaction, paid for in IANI like any other.
- **Fees** are paid in IANI by weight and by the computing used. A sponsor can pay them for a user.
- **Limits.** At most 10,000,000 gas a transaction, 1,048,576 bytes (1 MiB) of code a contract, and 1,024 calls deep. Code is ledger data, so each byte weighs 4 units (section 3.5). A whole block holds 1 MiB of ledger data, so the largest contract that fits is slightly smaller than the limit, and it fills a block.
- **All or nothing.** A call completes in full, or changes nothing except the fee.
- **No special power.** A contract cannot create IANI, change the rules, stop the network or touch coins that were not given to it.
- **Contained failure.** The network keeps account of the IANI each contract holds. A contract can never pay out more than was put into it, so one that breaks cannot take from another.
- **Upgrades** belong to a single contract. One that can be changed or paused says so, and waits at least 7 days before a change takes effect.
- **Repairs happen in the contract.** The chain does not reverse history for one.

Contracts are written in Rust and compiled to RISC-V machine code, which runs in PolkaVM. A contract is a function from its state and a message to its new state and a list of requests. The network saves the new state first and carries out the requests after, so nobody can call back into a contract halfway through. Its state and the IANI it holds are public. People pay into it from private coins, and what it pays out is held until collected. Section 7.5.6 of the whitepaper has the exact rules. How Sovereignty holds contracts to this is question Q in [decisions.md](decisions.md#open).

### 10.4 What people can build

- Event tickets, access passes and collectibles from artists.
- Art, music and crafts as NFTs, and items for games.
- Community votes, and private agreements between two sides.
- A simple business directory, so buyers can recognise a seller. It is not company registration.
- Service agreements between people and AI agents, including through ScholarCal, with a scope, a budget and an expiry agreed before money is locked.

### 10.5 Goods tokens and contracts

Goods tokens stay part of the protocol, not a contract. Every seller's token follows the same rules, any wallet can show it, and no seller needs code. Collectibles, tickets and access passes follow the same pattern through a template. A record proves that a file existed unchanged. It does not prove authorship or transfer copyright.

## 11. Data sovereignty

### 11.1 The idea

A person should be able to prove one fact without handing over the document behind it. Private data stays on their own device, and a zero-knowledge proof shows only that a stated rule was met [[16]](#references). An app has to declare anything that becomes public.

Private payments work this way already (section 6). The same kind of proof serves apps built with Sovereignty.

### 11.2 One claim per person

A gift that each person can take once works like this:

1. An issuer the campaign trusts checks a fact, such as finishing a workshop, and gives the person a signed credential privately.
2. The person approves a request that states what will be proved, to whom and for which campaign.
3. Their device makes a proof, along with a one-time marker that works only for that campaign. The marker is never a hash of an ID number.
4. The network checks the proof and records the marker. The IANI or goods token already set aside is released to the recipient named in the claim.
5. Unclaimed funds go back to the sponsor after the deadline.

A proof shows that a rule was met. It cannot show that the issuer told the truth, or stop an issuer giving one person two credentials. People without a capable phone need another route that is just as private.

### 11.3 Which proofs

Coins use Halo 2, through Orchard. Apps check Groth16 proofs [[63]](#references) with a function built into the network. The two compare like this for a private payment with two coins in and two out:

| | Orchard, Halo 2 | The same with Groth16 |
|---|---:|---:|
| Proofs | 7,264 bytes | 768 bytes, as four proofs of 192 in Zcash's Sapling format [[48]](#references) |
| Weight, with the same ledger data | about 14,280 units | about 7,780 units |
| Payments in a block | about 220 | about 400 |
| Secret setup | None | One for each circuit |

The difference in weight is real. The reason to stay with Halo 2 for coins is what happens when a setup goes wrong. In February 2026, two live apps were found to have skipped the last step of their Groth16 setup, so anyone could prove anything, and their funds were taken [[64]](#references). In an app, the loss stops at what the app held. In the coin of a private network, it could go unseen.

An app that uses Groth16 publishes its circuit, its verifying key and a record of its setup ceremony. Neither system is safe against a large quantum computer.

### 11.4 Rules for private data

- Proofs are made on the user's own device. A remote prover may see the private inputs, so using one needs clear consent.
- Private data stays out of logs, web addresses, analytics and crash reports.
- Private data is backed up separately from the wallet key. Losing it can make a proof impossible.
- Only existing audited tools are used.
- Apps say plainly what still leaks. Timing, network addresses and repeated use of one key can link activity.
- The public ledger cannot delete anything. Identity numbers, hashes of them, home addresses, exact locations and private records therefore never go on it.

## 12. Infrastructure sovereignty

People should be able to run what they rely on. In practice:

- The node, the explorer and Sovereignty are open source and can be hosted by anyone.
- Releases are signed and reproducible, and downloadable from more than one place.
- Several independent operators run the first-contact nodes and public query servers.
- Learning materials, releases and static app pages can be mirrored by community centres, by ordinary websites or over IPFS [[23]](#references).

IPFS addresses content by its hash. It does not keep a file online unless someone hosts it, and it is not private. Personal records never go there. A matching hash proves the bytes are the ones expected, not that the software is safe.

Apps are published as signed packages. A package names the app, its publisher's key, its content hash, its version, the networks it uses, the permissions it asks for, what it makes public, where copies are and when it expires. A wallet checks this before opening the app.

Volunteers can mine, run a full node, host a mirror or teach. Only mining is paid by the protocol. Other work can be paid from grants or ordinary fees, never from newly created coins. Home addresses and exact device locations are not published.

## 13. Community distribution

Airdrops use IANI that has already been mined. A sponsor buys it, mines it or is given it, then locks it for a campaign. Each campaign publishes who can claim, how much, until when and what happens to the remainder. Unclaimed funds go back to the sponsor or to the use stated at the start, following the pattern of Stellar's claimable balances [[11]](#references).

Priorities:

- Refurbished computers and community mining and node operation.
- Community node centers: a room, even of old laptops, that a community maintains, where young people learn IT, blockchain and cybersecurity, and can also play games. Checking blocks needs 256 MB of memory for RandomX alone, and disk space grows with the chain.
- Donated phones, with no obligation to hold, trade or mine.
- Workshops on programming, Linux, digital safety and wallet security.
- Sponsored meals and goods tokens from local sellers.
- Digitising cultural work, led by the artists.
- Youth technology education without speculation, and without exposing children's finances or location.

A community fund can control its own money through several signers. It has no power over the protocol or other people's coins. Later international users are not exit liquidity for early ones. Success means skills, working sellers and useful infrastructure, even if IANI never gains market value.

## 14. Governance, upgrades and forks

### 14.1 No administrator

There is no administrator key, pause, seizure, forced upgrade or mint call. An audit must show this before a public network opens.

### 14.2 How rules change

Before a public network exists, a change to the design is a pull request that edits this document, with the reason recorded in [decisions.md](decisions.md).

After that, changing a consensus rule means a fork, so it goes through an IANI Improvement Proposal (IIP), modelled on Bitcoin's process [[24]](#references). An IIP states the problem, alternatives, exact specification, security effects, test vectors and activation point. Editors keep the process tidy and have no power to approve rules. Each node operator chooses which rules to run. Token holdings give no vote.

A change to coin issuance needs its own IIP and independent economic and security review.

### 14.3 Forks

People can disagree and split a network, as Bitcoin and Bitcoin Cash did in 2017. That right is part of being permissionless. A contentious fork needs a new network identity and protection against replaying transactions on the other side. A shared genesis hash alone cannot separate two forks. If an application fails, it is repaired within that application. The base layer does not reverse history for it.

Community groups can vote on their own budgets, one verified member to one vote if they like. Those votes never reach the protocol.

### 14.4 What the network leaves to others

IANI is not concerned with fitting within legal or regulatory frameworks. At its core it is like Bitcoin: open software and a set of rules that anyone can run. It has no company, no customers and nobody to apply for a licence. IANI is earned by nodes that mine, and by people who decide to use it with each other. Running a node, mining or holding a key requires no registration with anyone.

Such frameworks are the concern of the businesses that choose to build on IANI, such as a wallet provider or an exchange. What a business has to check or record, it does itself, off the chain.

## 15. Security

### 15.1 Main risks

| Risk | What it means | Response |
|---|---|---|
| Rented hash power | A young chain with little mining can be attacked cheaply, reversing recent payments | Measure attack cost, scale the value at risk to it, wait for more confirmations |
| Hidden mining concentration | One party may control more than it appears to | Watch and publish estimates; treat 25% of observed work as a trigger to investigate |
| Dishonest seller | Takes the share paid at sale and disappears | Half-price limit, public seller record, short expiry |
| IANI price swings | Sellers owe goods worth more than they were paid | Short expiry |
| Transaction ordering | Miners can profit by reordering trades | Price limits and deadlines on swaps |
| Lost or stolen keys | Nobody can reverse it | Tested backup and restore, clear signing screens |
| Faulty or hostile contract | Its own users can lose what they put in | Contained failure and limits (section 10.3), clear signing screens |
| Compromised software | A bad release reaches many users | Reproducible builds, signatures, more than one publisher |

Many nodes in many places make the network harder to shut down, but they do not raise the cost of a mining attack. Only honest hash power does. Even a majority miner cannot create extra coins or spend someone else's, because full nodes reject those blocks.

### 15.2 Fair launch

The formula, genesis settings, test vectors and software are published well before the announced start. Testnet coins never convert. Starting difficulty is set from public testnet measurements. Mining starts for everyone at once, from zero supply, with no private mining beforehand and no price or profit claims.

## Appendix A. What we derive from other networks

IANI has its own consensus, coin and rules, and it builds on what earlier networks proved. This appendix lists each one, what is taken from it, and what is deliberately different. Some entries are precedents that IANI studies and does not use. They say so.

### Bitcoin

- **Mining open to anyone, and every node checks every rule**. Sections 3 and 6.
- **A public, fixed issuance schedule with halvings**. IANI halves every 2,000,000 blocks, against Bitcoin's 210,000, because blocks come every two minutes.
- **Rewards that cannot be spent until buried**. IANI uses the same 100-block wait [[25]](#references).
- **A public improvement process**. IIPs follow the BIPs [[24]](#references). Editors organise; node operators decide.
- **Block weight**. SegWit counts signature data at a quarter of other data [[26]](#references). IANI does the same for proofs and signatures (section 3.5).
- **Different here:** RandomX in place of SHA-256, so ordinary computers can take part.

### Bitcoin Cash

- **ASERT difficulty**, including its integer-only design and published test vectors [[4]](#references).
- **Adaptive block size**, as a precedent only [[27]](#references). Any version here would need hard upper and lower limits, a slow rate of change, resistance to miners filling their own blocks, and proof that household computers keep up.
- **A lesson about splits.** Bitcoin and Bitcoin Cash shared one history until August 1, 2017, then divided over scaling [[28]](#references). Lasting technical disagreement can become a permanent fork, which is why section 14 covers forks.
- **Different here:** the block limit is fixed, and counted by weight.

### Monero

- **RandomX mining** and the idea that a network belongs to people with ordinary computers [[2]](#references).
- **The two-minute block interval** [[3]](#references).
- **P2Pool**, which lets small miners share rewards without a pool operator [[17]](#references).
- **Tail emission**, the small permanent reward, one possible answer in section 4.4 [[3]](#references).
- **Privacy for everyone, always on**. Optional privacy makes the few who use it stand out.
- **Different here:** no ring signatures, which hide a sender among 16 possible coins. Monero is testing a replacement, FCMP++, that covers every coin on the chain. It had no mainnet date in November 2026 [[45]](#references).

### Zcash

- **Slow-start issuance**, where the reward rises gradually at launch [[5]](#references).
- **Shielded payments** that hide sender, receiver and amount (the base for section 6).
- **A lesson about hidden supply.** A flaw in Zcash's Orchard pool from 2022 to 2026 could have created coins unseen. Its replacement, Ironwood, went live on July 28, 2026 with machine-checked proofs [[46]](#references).
- **Different here:** no founder reward and no public addresses.

### Ethereum

- **Standard token interfaces.** ERC-20, ERC-721 and ERC-1155 show why wallets, markets and explorers should treat every token the same way [[29]](#references) [[30]](#references) [[31]](#references). Goods tokens follow one common format from the start.
- **Readable signing**. EIP-712 is the model for approvals that show the app, network and exact action [[32]](#references). Signing alone does not prevent replay, so counters and expiries are still needed.
- **Sponsored fees**. ERC-4337's paymasters show how someone else can pay a user's fee [[33]](#references). IANI builds this in more simply (section 6).
- **Contracts that anyone can deploy** [[6]](#references). Sovereignty brings this to IANI, with fees paid in IANI (section 10).
- **Predictable fees.** EIP-1559 separates a base fee from a tip, which makes quotes clearer [[34]](#references). Quotes here are as clear, and the whole fee goes to miners.
- **Scaling by layers**, as a precedent only. Rollups settle many payments in one transaction [[35]](#references). They need fraud or validity proofs, available data and a safe exit, and a separate chain that posts occasional records is not one.
- **A lesson about rescues.** After a contract failed in 2016, the DAO fork changed Ethereum's history and left two networks [[36]](#references). Here, failed applications are repaired within the application.
- **A lesson about ordering.** Miners can profit by choosing the order of trades [[18]](#references), so swaps carry price limits and deadlines.
- **Different here:** proof of work, no staking and no fee burning.

### Polkadot

- **The Polkadot SDK**. Its networking, storage, transaction pool and module system are the base of the networked node [[7]](#references).
- **Runtime modules that can be tested alone**. Mining rewards and goods tokens are separate modules.
- **Versioned upgrades with migration checks.** The tools are useful, but an upgrade is still a rule change that node operators must choose.
- **Different here:** no relay chain, shared security, DOT staking or token-weighted voting.

### Cardano

- **Written design reasons** in [decisions.md](decisions.md) [[8]](#references).
- **Checking money rules against independent models**. The coin schedule exists twice, and the node and lab chain are compared on random transactions.
- **Rehearsed upgrades.** Its hard-fork combinator is a precedent for planned transitions [[37]](#references).
- **Different here:** no stake pools.

### Avalanche

- **Separate networks for special purposes**, as a precedent only [[9]](#references).
- **Different here:** one chain first. Dividing a small mining community across several chains would make each easier to attack.

### TRON

- **Cheap, familiar payments and one common token format** [[10]](#references).
- **Fees a business can cover for its customers**, without its stake-based resource system.
- **Different here:** open mining instead of a small set of elected block producers.

### Stellar

- **Claimable balances**. A sponsor locks funds, the recipient claims them, and unclaimed funds return [[11]](#references). This is the model for airdrops in section 13.
- **Payments between regions.** Stellar is used to move money across borders, including into Africa [[51]](#references). An IANI payment has no notion of a border.
- **Controls limited to one issuer's own asset** [[38]](#references). A regulated issuer might need them for its own token. They never apply to IANI, and a wallet must show them.
- **Different here:** no supply created at launch, and no trusted validator lists.

### Solana

- **Memecoins**. The idea of a token for jerk chicken came from them. Goods tokens keep the ease and add something to redeem, with IANI locked behind each unit (section 5).
- **One shared token program.** A new token on Solana needs no new code [[54]](#references). Goods tokens work the same way: a seller fills in a listing.
- **Low fees.** Solana charges 5,000 lamports, or 0.000005 SOL, per signature, plus an optional priority fee [[56]](#references). IANI's fee is set by weight (section 3.5).
- **Local fee markets and parallel execution.** Transactions name the accounts they touch, so a rush on one does not raise fees for the rest [[54]](#references). This is a precedent only, because private coins leave less to name.
- **DeFi, NFTs and games.** People swap directly with each other (section 5.5). Collectibles and games are built with Sovereignty (section 10).
- **DePIN.** People earn by running real equipment, such as Helium's hotspots and Hivemapper's cameras [[55]](#references). Here only mining is paid by the protocol. Other services charge fees or use grants (section 12).
- **Different here:** proof of work, no fee burning, and two-minute blocks. Solana's blocks took about 0.21 seconds in December 2026 [[57]](#references), but a validator needs 256 GB of memory and a 2 Gbit/s connection [[58]](#references). Payment channels are the route to instant small payments here.
- IANI does not run on Solana.

### XRP Ledger

- **A native coin that connects other assets** [[12]](#references). Someone can sell JERK for IANI and buy APPLE with it in one step, from people's own offers. Nobody is forced to go through IANI.
- **Different here:** open mining in place of trusted validator lists.

### Sui

- **Assets as objects** with an id, a type, an owner and a history [[14]](#references). This suits goods tokens, tickets and collectibles.
- **Several actions in one step** [[39]](#references). Pay, receive a token and get a receipt, all or nothing. This covers actions on the chain, never the physical handover.
- **Sponsored fees and easy sign-in** [[13]](#references). A person's first use should not require buying a coin. Optional sign-in with a familiar account needs study first [[40]](#references), and no single company's login can become required.
- **Paying for what stays stored** [[41]](#references). Long-lived data has a cost, so expired listings and campaigns are cleaned up.
- **Running unrelated transactions in parallel** [[42]](#references), as a precedent only.
- **Different here:** proof of work, and no Move contracts.

### Polygon

- **Containing damage.** Polygon's Agglayer keeps an account for each chain it connects, so a broken one cannot withdraw more than it deposited [[15]](#references). IANI applies the same idea inside itself: a contract can never pay out more than was put into it (section 10.3).
- **A lesson about endings.** Polygon shut down its zkEVM Mainnet Beta in July 2026 [[43]](#references). A person's keys and coins on IANI never depend on one app or host staying open.
- **Different here:** no POL, and no settlement on another chain.

### Midnight

- **Proving a fact without showing the document** (section 11) [[16]](#references).
- **The idea of a decentralized web**, with apps whose rules run on a shared network and whose private data stays with the user [[50]](#references). IANI builds this on its own network with Sovereignty.
- **Explicit disclosure.** A developer must say what becomes public [[21]](#references).
- **Familiar products on new rails.** People should not need to understand the chain to use it.
- **Different here:** open mining. Midnight's blocks are made by approved operators [[22]](#references). IANI does not run on Midnight, use its tokens or need it for anything.

### DOOM

DOOM is a game, not a network. It is here for how it was built, and because people have made it run on almost everything.

- **Portable code.** It is written almost entirely in C. John Carmack wrote on releasing it in December 1997 that it "should be straightforward to bring it up on just about any platform" [[59]](#references).
- **A low bar for hardware.** It draws a 320 by 200 picture in software, with no graphics card. Its geometry uses 16.16 fixed-point whole numbers. One division routine in the released C source does use floating point [[60]](#references). IANI's rules use none at all.
- **A thin layer for each platform.** doomgeneric reduces a port to five functions and an optional sixth: start, draw a frame, sleep, read the time, read a key, and set the window title [[61]](#references). Section 7 asks the same of IANI.
- **Open source.** The first release was for non-profit use. It has been under the GNU General Public License since 1999 [[62]](#references). IANI is under the MIT license.

### What none of this means

These are precedents, not partnerships. Copying an idea does not copy a network's security, liquidity or users, and no project named here has endorsed IANI.

## Appendix B. Test network rules

The lab chain and the current test network use a simpler set of rules. They are public: anyone can see every balance and payment on them, and their coins are worth nothing.

- **Accounts.** Each account is a public key with a balance and a counter. Whoever holds the key holds the account.
- **Signatures.** The lab chain uses Ed25519. The node accepts Ed25519, sr25519 and secp256k1.
- **Replay protection.** Every transaction names the network's genesis hash, the account's counter and the last block at which it is valid. The genesis hash covers the network's rules, so no test network accepts another's transactions. The node also allows transactions with no expiry, and forgets an account's counter when its balance reaches exactly zero. If that account is funded again, an old transaction without an expiry could be replayed (question J).
- **Block limit.** A plain 1 MiB. Full blocks add about 257 GiB of raw blocks a year. By size alone, 250-byte transactions fit about 35 a second on the lab chain and about 26 on the node.
- **Fees.** 100 atomic units per encoded byte, all paid to the miner. The node adds a placeholder for execution.
- **Header.** The digest holds the miner's account in place of a one-time key. The lab chain's simpler header holds the version, parent id, height, time, target, both roots, the miner's account and the nonce.
- **Handover.** Present, then confirm.

The two chains share the coin schedule, difficulty and goods-token rules. They differ in two places:

| Rule | Lab chain | Node |
|---|---|---|
| Exact tie in work | Lower block id | Lower hash of the proof-of-work seal, which the node knows sooner |
| Transaction that fails | Makes its block invalid; no fee is paid | Its changes are undone; the fee is still paid, which stops free spam |

## References

Links were consulted in December 2026. Cited projects are precedents, not endorsements.

1. [JamaicaCHAIN, original 2024 manifesto and whitepaper](history/original-manifesto/genesis-block.md)
2. [RandomX reference implementation and design](https://github.com/tevador/RandomX)
3. [Monero technical specifications](https://docs.getmonero.org/technical-specs/)
4. [ASERT difficulty algorithm specification and test vectors](https://reference.cash/protocol/forks/2020-11-15-asert)
5. [Zcash protocol specification, slow start](https://zips.z.cash/protocol/protocol.pdf)
6. [Ethereum Virtual Machine](https://ethereum.org/developers/docs/evm/)
7. [Polkadot SDK](https://github.com/paritytech/polkadot-sdk)
8. [Cardano design rationale](https://docs.cardano.org/about-cardano/evolution/cardano-design-rationale)
9. [Avalanche multi-chain architecture](https://build.avax.network/academy/avalanche-l1/avalanche-fundamentals/03-multi-chain-architecture-intro/03-L1)
10. [TRON TRC-20 and resource model](https://developers.tron.network/docs/resource-model)
11. [Stellar claimable balances](https://developers.stellar.org/docs/build/guides/transactions/claimable-balances)
12. [XRP Ledger auto-bridging](https://xrpl.org/docs/concepts/tokens/decentralized-exchange/autobridging)
13. [Sui sponsored transactions](https://docs.sui.io/develop/transaction-payment/sponsor-txn)
14. [Sui object model](https://docs.sui.io/develop/objects)
15. [Agglayer pessimistic proof](https://docs.polygon.technology/interoperability/agglayer/core-concepts/pessimistic-proof/architecture)
16. [Midnight, what it is and how private state works](https://docs.midnight.network/what-is-midnight)
17. [Monero mining approaches, including P2Pool](https://docs.getmonero.org/interacting/mining/)
18. [Maximal extractable value](https://ethereum.org/developers/docs/mev/)
19. [Polkadot SDK standalone chain template](https://github.com/paritytech/polkadot-sdk-solochain-template)
20. [Substrate proof-of-work consensus crate](https://docs.rs/sc-consensus-pow/latest/sc_consensus_pow/)
21. [Compact, explicit disclosure](https://docs.midnight.network/compact/reference/explicit-disclosure)
22. [Midnight consensus architecture](https://docs.midnight.network/concepts/network-architecture/consensus)
23. [IPFS persistence and pinning](https://docs.ipfs.tech/concepts/persistence/)
24. [Bitcoin improvement proposal process](https://github.com/bitcoin/bips/blob/master/bip-0003.md)
25. [Bitcoin developer guide, block chain](https://developer.bitcoin.org/devguide/block_chain.html)
26. [BIP 141, Segregated Witness](https://github.com/bitcoin/bips/blob/master/bip-0141.mediawiki)
27. [Bitcoin Cash 2024 upgrade, adaptive block size limit](https://upgradespecs.bitcoincashnode.org/2024-05-15-upgrade/)
28. [Bitcoin Cash upgrade history](https://bitcoincash.org/en/upgrade-history/)
29. [ERC-20 token standard](https://ethereum.org/developers/docs/standards/tokens/erc-20/)
30. [ERC-721 unique token standard](https://ethereum.org/developers/docs/standards/tokens/erc-721/)
31. [ERC-1155 multi-token standard](https://ethereum.org/developers/docs/standards/tokens/erc-1155/)
32. [EIP-712 typed data signing](https://eips.ethereum.org/EIPS/eip-712)
33. [ERC-4337 account abstraction and paymasters](https://eips.ethereum.org/EIPS/eip-4337)
34. [EIP-1559 fee market](https://eips.ethereum.org/EIPS/eip-1559)
35. [Zero-knowledge rollups](https://ethereum.org/developers/docs/scaling/zk-rollups/)
36. [EIP-779, the DAO fork](https://eips.ethereum.org/EIPS/eip-779)
37. [Cardano hard forks](https://docs.cardano.org/about-cardano/evolution/about-hard-forks)
38. [Stellar asset issuer controls](https://developers.stellar.org/docs/tokens/control-asset-access)
39. [Sui programmable transaction blocks](https://docs.sui.io/develop/transactions/ptbs/prog-txn-blocks)
40. [Sui zkLogin](https://docs.sui.io/sui-stack/zklogin-integration/)
41. [Sui storage](https://docs.sui.io/develop/sui-architecture/sui-storage)
42. [Sui consensus and parallel execution](https://docs.sui.io/develop/sui-architecture/consensus)
43. [Polygon zkEVM Mainnet Beta sunset notice](https://polygon.technology/polygon-zkevm)
44. [Iyaric, on the meaning of "I and I"](https://en.wikipedia.org/wiki/Iyaric)
45. [FCMP++ status](https://blog.monerica.com/articles/what-is-fcmp-plus-plus)
46. [Formal verification of Zcash Ironwood](https://tachyon.z.cash/blog/ironwood-verification-complete/)
47. [Ironwood is live on Zcash](https://zodl.com/ironwood-is-live-on-zcash/)
48. [ZIP 225, transaction format and sizes](https://zips.z.cash/zip-0225)
49. [Zcash Shielded Assets, status](https://zechub.wiki/zcash-tech/zcash-shielded-assets)
50. [Building on Midnight with Compact](https://midnight.network/blog/Developer-Experience)
51. [Flutterwave, Europe to Africa payments on Stellar](https://stellar.org/press/flutterwave-enables-new-europe-africa-payment-corridors-via-stellar)
52. [Bitcoin Core 31.1, `net.cpp`: DNS seeds, fixed seeds, saved peers and port mapping](https://github.com/bitcoin/bitcoin/blob/v31.1/src/net.cpp)
53. [Bitcoin Core, how the built-in seeds are made](https://github.com/bitcoin/bitcoin/blob/master/contrib/seeds/README.md)
54. [Solana for Ethereum developers](https://solana.com/developers/evm-to-svm/complete-guide)
55. [DePIN on Solana](https://solana.com/solutions/depin)
56. [Solana fee structure](https://solana.com/docs/core/fees/fee-structure)
57. [Solana after Alpenglow, measurements](https://blog.stake.fish/solana-after-alpenglow-data/)
58. [Solana validator requirements](https://docs.anza.xyz/operations/requirements)
59. [DOOM source code, with the 1997 release note](https://github.com/id-Software/DOOM/tree/master)
60. [DOOM source code, fixed-point arithmetic](https://github.com/id-Software/DOOM/blob/master/linuxdoom-1.10/m_fixed.c)
61. [doomgeneric](https://github.com/ozkl/doomgeneric)
62. [Doom source code, release and licence history](https://www.doomwiki.org/wiki/Doom_source_code)
63. [Groth, "On the Size of Pairing-based Non-interactive Arguments"](https://eprint.iacr.org/2016/260)
64. [zkSecurity, the Groth16 setup exploits of 2026](https://blog.zksecurity.xyz/posts/groth16-setup-exploit/)
