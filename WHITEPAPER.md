# IANI: A Decentralized Digital Infrastructure for Everyone's Economic Future

## Abstract

This white paper introduces IANI, said "I an' I", a modified Bitcoin-based blockchain infrastructure designed to accelerate digital transformation and give people everywhere an equal place in the digital economy. It includes:

- Proof of work that ordinary computers can mine
- Payments that are private for everyone
- A base for a decentralized web, where anyone can create and deploy apps and smart contracts
- Cultural heritage preservation
- Tokens that can be redeemed for real, everyday goods

IANI is the name of the network and of its coin. It comes from the Rastafari "I and I", which speaks of people as one.

## Table of Contents

- [Founding Declaration](#founding-declaration)
- [1. Introduction](#1-introduction)
- [2. Technical Architecture](#2-technical-architecture)
- [3. Key Features](#3-key-features)
- [4. Economic Model](#4-economic-model)
- [5. Security Considerations](#5-security-considerations)
- [6. Governance](#6-governance)
- [7. Technical Specifications](#7-technical-specifications)
- [8. Future Development](#8-future-development)
- [9. Conclusion](#9-conclusion)
- [References](#references)
- [Appendix](#appendix)

## Founding Declaration

This is the declaration IANI began from, written on December 1, 2024, when the project was called JamaicaChain. Its words are kept exactly as they were.

The declaration speaks of a genesis block and a launch, but neither has happened yet. IANI has no genesis block today. It will be created when the public network starts.

```text
██████████████████████████
  ██                          ██
██      ████████    ████████    ██
██      ██ ○○ ██    ██ ○○ ██    ██
██      ████████    ████████    ██
██          ████████████        ██
██            ██████            ██
██          ██▀▀▀▀██           ██
  ██      ████████████       ██
    ██     ▄▄▄▄▄▄▄▄     ██
      ██              ██
        ████████████████
```

**December 1, 2024**

> In the digital dawn of our nation's future, we establish JamaicaChain not merely as a blockchain, but as a declaration of Jamaica's technological independence. For too long have our artists lost their rightful claims to their creations, our people paid excessive fees to move their own money, and our cultural heritage remained vulnerable to the tides of time.
>
> We hold these truths to be self-evident: that all Jamaicans deserve equal access to the digital economy, that our culture is our strength, and that technology should serve the people, not control them.
>
> Through this genesis block, we lay the foundation for:
> - A future where every parish has a voice
> - A system where artists truly own their creations
> - An economy where value flows freely within our shores
> - A platform where our culture is preserved eternally
> - A network built by Jamaicans, for Jamaicans
>
> Let it be known that on this day, we did not simply launch a blockchain - we ignited a digital revolution. From Port Royal to Portland, from Kingston to Montego Bay, this network shall stand as testament to Jamaica's innovation, preservation of our cultural sovereignty, and our unwavering march toward a digital future of our own design.
>
> For our artists, for our people, for our future.
>
> Out of many blocks, one chain.  
> One people, one chain, one destiny.
>
> Created by Ethan  
> In the spirit of Marcus Garvey's vision of self-reliance  
> And Bob Marley's dream of unity  
> We move forward, unstoppable  
> 🇯🇲

## 1. Introduction

### 1.1 Vision

IANI aims to create a robust digital infrastructure that powers the transition into a blockchain economy while preserving unique cultural identities and fostering financial inclusion.

It rests on three kinds of sovereignty:

- **Economic sovereignty.** Independently control and exchange value.
- **Data sovereignty.** Prove rights and eligibility without unnecessary disclosure.
- **Infrastructure sovereignty.** Participate in operating the systems people rely on.

### 1.2 Background

The evolution of digital currency and blockchain technology represents a four-decade journey of innovation, from which IANI draws key foundational principles:

#### 1.2.1 Historical Foundations

**Digital Privacy and Authentication (1983)**

David Chaum's groundbreaking work on blind signatures established the foundational cryptographic techniques that enable modern blockchain privacy. IANI's identity management system builds upon these principles: a person can prove what is needed without revealing who they are.

**Digital Currency Pioneers (1996)**

E-gold demonstrated the first successful implementation of digital currency backed by physical assets, processing billions in transactions during its peak. While E-gold ultimately faced regulatory challenges, and could be stopped because one company ran it, it provided valuable lessons that inform IANI's approach to:

- Secure asset backing mechanisms, with IANI locked behind every goods token
- Having no company in charge and no central reserve to seize
- Rules that anyone can check, instead of an operator's books

**Decentralized Consensus Innovation (1998)**

Nick Szabo's Bit Gold proposed the first decentralized digital currency system using proof-of-work, predating Bitcoin. IANI adapts several key concepts from Bit Gold:

- The importance of unforgeable costliness
- Secure property titles (applied to goods and cultural assets)
- Decentralized consensus mechanisms (modified for household computers)

#### 1.2.2 Modern Context

As blockchain technology reshapes the global financial landscape, communities everywhere stand at a crucial junction. By building on these historical foundations while introducing accessible mining, redeemable goods and cultural preservation mechanisms, IANI creates a bridge between:

- Traditional blockchain principles
- Modern financial requirements
- Unique cultural heritage
- Community structures

#### 1.2.3 Concepts Adapted from Other Networks

IANI has its own consensus, coin and rules, but it did not begin from nothing. The objective is to adopt proven design patterns without reproducing an entire existing blockchain.

Three convictions decide what is taken:

- **Work over wealth.** Power over the network is earned by doing work that anyone can do. It is not bought by holding coins.
- **Rules over rulers.** What can be written as a rule and checked by everyone should not depend on trusting someone.
- **Use over speculation.** A coin is worth having when it can get a person something real, such as a plate of food.

They stand on these principles:

- **No stake barrier.** Mining does not require purchasing or immobilizing IANI.
- **Founder independence.** Anyone may independently implement, inspect, verify and run the protocol. Founders have no exclusive minting, seizure, upgrade or block-production privilege.
- **Real utility before speculation.** Wallets, redeemable goods, merchant services and independently useful education are priorities regardless of IANI's market price.

| Network | Lesson |
|---|---|
| Bitcoin | Permissionless work, independent rule verification, predictable issuance and public improvement proposals |
| Monero | General-purpose CPU-oriented RandomX mining and community-operated miners, with privacy for every payment: sender, receiver and amount |
| Zcash | Shielded payments, viewing keys and a slow start to mining rewards |
| Bitcoin Cash | Scaling disagreements can produce permanent forks; adaptive capacity and ASERT are researched precedents |
| Ethereum | General-purpose execution, composable asset standards, wallet authentication, gas accounting and Layer 2 settlement |
| Cardano | Explicit design rationale, rigorous engineering, documented governance and coordinated upgrades |
| Polkadot | Rust SDK, FRAME runtime modules, pluggable consensus |
| Solana | Fast, low-cost transactions, one shared token program, memecoins, DeFi, NFTs, gaming and DePIN |
| XRP Ledger | Order books, and a native coin in the middle of a trade |
| Stellar | Payments without borders, claimable balances and asset-issuer controls |
| TRON | Standard token interfaces, resource accounting and accessible payment UX |
| Sui | Typed objects, programmable transaction blocks, isolated execution, sponsored fees, modern wallet UX and state economics |
| Avalanche | Application-specific L1s and modular infrastructure |
| Polygon | EVM-compatible payment network, modular chain architectures and risk isolation |
| Midnight | Programmable privacy, private/public state separation, selective disclosure, privacy-oriented dApp development |
| DOOM | Small, portable code that runs on almost anything |

The rest of this section says what each one does, and what IANI adapts from it. The last, DOOM, is a game and not a network.

**The foundation: who may write the ledger, and how money is made**

##### Bitcoin (2009)

Bitcoin is digital money with no company behind it. Miners compete to solve a puzzle about every ten minutes. The winner adds a block of payments to a public ledger and is paid in new bitcoin. Every node checks every block for itself and follows the chain with the most work. The reward halves every 210,000 blocks, so there will never be more than 21 million. Since 2017 it has measured blocks by weight: signatures, which are only needed to check a payment, count for a quarter of what other data does. It proved that strangers can keep one honest ledger if writing to it costs real work and checking it costs almost nothing.

**The idea:** trust can come from proof instead of permission. Strangers can keep one honest ledger if writing to it costs real work and checking it costs almost nothing.

IANI adapts:

- Open mining, where the chain with the most total work wins
- Full nodes that check every rule and are free to refuse a change
- A public issuance schedule that halves, every 2,000,000 blocks
- A 100-block wait before mined coins can be spent
- Block weight, where the proofs and signatures count for a quarter of other data
- Changes proposed and argued in public
- Restraint about upgrades, and capacity counted by cost instead of bytes alone

**Why:** nobody can print, freeze or confiscate money when nobody is in charge of it.

Bitcoin's own puzzle now needs specialised machines, so IANI uses a different one.

##### Monero (2014)

Monero is private digital cash. Every payment hides three things. One-time addresses hide who received it. Ring signatures mix the real sender with 15 decoys. The amount is encrypted, with a proof that nothing was created. Privacy is on for everyone, so using it makes nobody stand out. Its mining algorithm, RandomX, runs small random programs that suit an ordinary processor, and a block arrives about every two minutes.

**The idea:** a network belongs to the people who can afford to run it. If only factories can mine, only factories decide.

IANI adapts:

- RandomX, so that a laptop can mine
- The two-minute block
- Privacy for every payment, with no public option
- Shared mining without a pool operator
- A RandomX key that changes every 2,048 blocks
- The small permanent reward, as one possible answer to how miners are paid in the far future

**On privacy:** privacy belongs to everyone or it protects no one. If there were a public option, the few people who chose the private one would stand out.

**Why:** a laptop should be able to earn IANI, so that the first way to get the coin is to take part.

Instead of ring signatures, IANI hides the sender among every private coin on the network, not a group of 16.

##### Zcash (2016)

Zcash brought zero-knowledge proofs to money. Its shielded payments are encrypted, and a short proof shows that the sender had the coins, had not spent them before and created none. Nodes can check the proof without seeing who paid, who was paid or how much. Zcash also offers public addresses, so privacy there is a choice. Its mining rewards started near zero and grew over the first weeks, and part of the early rewards went to its founders.

**The idea:** a fair launch is about time as well as rules. The first days of a network are when it is easiest to mine and fewest people have heard of it.

IANI adapts:

- Shielded coins and proofs as the way every payment works
- Viewing keys, which let someone show their own payments to a person they choose
- The slow start: the reward climbs evenly to 250 IANI over the first 43,200 blocks, about 60 days

**Why:** hearing about IANI a week late should not cost someone their chance. For privacy, Zcash's proofs hide the sender, receiver and amount together, need no secret setup, and have been checked by machine for flaws that would let someone create coins.

IANI has no public addresses, and no founders' share.

##### Bitcoin Cash (2017)

Bitcoin Cash split from Bitcoin on August 1, 2017, after a long argument about how to handle more payments. It chose larger blocks, to keep everyday payments cheap on the main chain. In 2020 it adopted ASERT, a formula that sets each block's difficulty from how far the chain is ahead of or behind its schedule. In 2024 it let its block limit adjust to demand.

**The idea:** a network should stay steady even when its miners do not.

IANI adapts:

- ASERT, with a 12-hour half-life, so blocks stay steady when miners come and go
- The lesson of the split: people must be free to disagree and leave
- Block size that follows demand, as a research subject
- Whole-number arithmetic, so every computer gets the same answer

**Why:** a young network can lose half its miners overnight. Blocks should recover quickly, without anyone stepping in.

IANI limits its blocks by weight, so that household computers can keep up.

**The spark: a token for anything**

##### Solana (2020)

Solana is built for fast, low-cost transactions and decentralized applications. A new block arrives several times a second, and a payment costs a fraction of a cent. It powers DeFi platforms, where people trade and lend without a bank, as well as NFT marketplaces and games. It is also home to memecoins: anyone can make a token in minutes, without writing code, and a community can form around it the same day. Every token uses one shared program, so any wallet can hold any of them. Each transaction names what it will touch, so unrelated ones run at the same time, and a rush on one app does not have to raise the price of everyone else's payments. In DePIN, short for decentralized physical infrastructure networks, people earn by running real equipment, such as wireless hotspots, mapping cameras and graphics processors.

**The idea:** when making and moving a token costs almost nothing, people will make one for anything.

This is where the goods token comes from. Memecoins showed that a token can be simple, fun and shared by a whole community. They also left a question open: what is it for? IANI answers it with a plate of jerk chicken. A goods token is made and passed around as easily as a memecoin, but it can be redeemed for something real, and mined coins are locked behind every unit.

IANI adapts:

- The memecoin, turned into a token that somebody will honour at a counter
- Tokens anyone can make, with no code to write and nobody's approval
- One shared set of rules for every goods token, built into the protocol
- Payments cheap enough for a snack
- Art, music and game items as tokens that people own and can trade
- Open markets, where goods tokens are swapped directly between people
- DePIN's principle that ordinary people can run the infrastructure and be paid for it. On IANI, miners earn new coins and fees, and hosts and other services earn their own fees
- Fees that rise only where the rush is, and unrelated transactions run side by side, as research subjects

**Why:** people came to memecoins because they were easy and fun. The same ease can sell a meal, fill a small shop or support an artist, and leave the buyer holding something of use.

**What it leaves out:** agreement by stake, burning part of the fee, and tokens with nothing behind them. Solana reaches its speed with powerful machines in data centres. IANI's blocks take about two minutes, so that a laptop can mine and a household computer can check everything. Payment channels are its route to instant small payments.

**The craft: how the network is built and checked**

##### Ethereum (2015)

Ethereum is a shared computer. Anyone can put a program on it, called a smart contract, and every node runs it the same way. Common standards came out of it: ERC-20 for tokens that are all alike, and ERC-721 for one-of-a-kind items, or NFTs. Because of them, any wallet or market can handle any token. Rollups settle many payments on it at once. Ethereum used proof of work until September 2022, when it moved to proof of stake, and it burns part of every fee.

**The idea:** a ledger can hold agreements as well as money, and common standards let strangers' software work together.

IANI adapts:

- One common format for every goods token, so any wallet can show any seller's token
- Approval screens that say in plain words what is being signed
- A clear quote of the fee before anyone signs, though the whole fee goes to the miner and none is burned
- Fees that someone else can pay for a user
- Price limits and deadlines on trades, because whoever builds a block can choose the order of the trades in it
- Standard wallet connections, so any wallet can use any app
- Smart contracts that anyone can write and deploy, through IANI's own development kit, Sovereignty
- Rollups, as a way to settle many payments at once
- Counters and expiry dates on approvals, so an old one cannot be used again

**Why:** a shared format lets a small seller appear everywhere without asking each app.

When a contract failed in 2016, Ethereum changed its history to repair it, and the network split. IANI does not rewrite its history to rescue an application.

**What it leaves out:** proof of stake, and burning fees.

##### Cardano (2017)

Cardano is a proof-of-stake network built from published, peer-reviewed research. Its core is written in Haskell, a language suited to checking that a program does what its mathematics says. It records money as separate unspent pieces instead of account balances, and it moves from one set of rules to the next through planned, rehearsed transitions.

**The idea:** software that holds people's money should be argued for in writing and checked like a proof.

IANI adapts:

- Reasons written down next to every decision
- Money rules written twice, independently, and required to agree exactly
- A specification that can be run, in the same language the mathematics is close to
- Upgrades that are rehearsed before they are used
- Money rules checked against independent models

**Why:** a mistake in money rules cannot be quietly undone once people rely on them.

IANI has no stake pools.

##### Polkadot (2020)

Polkadot connects many blockchains. A central relay chain, secured by staked coins, protects the chains attached to it and lets them exchange messages. To make building those chains easier, it offers an open toolkit in Rust, with networking, storage, a transaction queue and modules that fit together. The toolkit can also build a chain that stands alone.

**The idea:** a new chain should be free to make its own rules without rebuilding everything beneath them.

IANI adapts:

- The toolkit, for its networking, storage and module system
- Separate modules for mining rewards and goods tokens, each tested by itself
- Versioned upgrades with checks, which node operators still choose for themselves

**Why:** proven parts leave more care for the parts that are new.

IANI stands alone. It does not use Polkadot's shared security, coin, validators or voting by coins held.

**The experience: what it feels like to use**

##### XRP Ledger (2012)

The XRP Ledger settles payments in seconds and has an exchange built into it. People can trade any asset issued there through order books and shared pools. When two assets rarely trade with each other, the ledger can route the trade through its own coin, XRP, if that is cheaper. Agreement comes from lists of validators that each participant trusts, not from mining, and all XRP was created at the start.

**The idea:** one coin in the middle can connect many things that would never trade directly.

IANI adapts:

- The coin in the middle of a trade between goods: a jerk chicken token sold for IANI and an apple token bought with it, in one step
- Offers made by people themselves, with the full cost shown before anyone agrees to a trade
- Direct swaps too. Nobody is forced to go through IANI

**Why:** it gives the coin a job, and small goods a market.

IANI has open mining, and no coins existed before it.

##### Stellar (2014)

Stellar was made to move money across borders. Independent businesses called anchors connect it to local money. For example, someone in Europe can pay in euros, and the person in Nigeria or Kenya can receive naira or shillings, with Stellar carrying the value between them in seconds for a tiny fee. Its path payments let the sender pay in one currency while the receiver gets another. Its claimable balances let money wait for someone who has not opened an account yet. Payment companies use it to reach regions such as Africa, where sending small amounts has long been slow and expensive.

**The idea:** money should be able to reach someone before they are ready for it.

IANI adapts:

- Payments that ignore borders. A payment from the Caribbean to West Africa works like one across the street, with no added charge for the distance
- Gifts that wait to be claimed, and return to the sponsor if they are not
- Controls that an issuer can place only on its own asset, never on IANI, and that a wallet must show

**Why:** a meal can be given to someone who has never held a coin, and a promise can be kept without a company holding the money.

Stellar created its whole supply at the start and relies on validators that participants choose to trust. IANI does neither.

##### TRON (2018)

TRON carries a very large share of the world's everyday stablecoin payments. Its TRC-20 tokens follow one familiar format. Instead of a plain fee, each action uses bandwidth and energy, which people get by locking up coins, and an app can cover them for its users. Twenty-seven elected representatives produce its blocks.

**The idea:** most people want to send something and be done. The chain should stay out of the way.

IANI adapts:

- Plain, familiar token payments
- Businesses that can cover their customers' fees
- Predictable costs

**Why:** a customer at a counter should not have to think about fees.

IANI has no elected block producers, and nobody locks up coins to earn cheaper use.

##### Sui (2023)

Sui treats everything on the ledger as an object with its own identity, owner and history, much like a thing in the real world. One transaction can string many steps together, and either all of them happen or none do. An app can pay a user's fees, and a person can sign in with an account they already have. Transactions that do not touch the same objects run side by side.

**The idea:** digital things should behave like things. Each has an owner and a history, and can be handed over.

IANI adapts:

- Tickets and collectibles as objects of their own
- Several actions that succeed or fail together
- Fees paid by a sponsor
- Easy sign-in, without making any one company's login necessary
- Clearing away offers that have ended, so the ledger does not grow forever
- Running unrelated transactions side by side, as a research subject
- Paying for what stays stored

**Why:** paying and receiving should be one step, with no moment when one side has everything.

Sui agrees by stake. IANI agrees by work.

**What it leaves out:** consensus by stake, and its contract language.

**The edges: growing, containing failure and keeping private**

##### Avalanche (2020)

Avalanche is a network of networks. A game, a company or an institution can run its own chain on it, with its own rules and validators, and still connect to the others. Its validators agree quickly by repeatedly asking small random groups of each other what they have seen.

**The idea:** one chain does not have to do every job.

IANI adapts:

- A separate network for a special purpose, when one is truly needed

Proof of work is only as strong as the miners behind it. Splitting a young community would make every part easier to attack, so IANI starts as one chain.

##### Polygon (2020)

Polygon runs a low-cost network that works with Ethereum's apps and tools, and is widely used for payments. It also builds Agglayer, which links separate chains together. Agglayer keeps an account for each chain, so one that fails cannot take out more than was put into it.

**The idea:** keep a separate account for every part, and assume that one of them will fail.

IANI adapts:

- Separate accounting for every contract. A contract can never pay out more than was put into it, so one that breaks cannot take from another
- One simple payment flow for a shop, whatever happens behind it
- Keys and coins that never depend on one app staying open, because services do close. Polygon shut down one of its own networks in July 2026

**Why:** a failure in one place should not become a loss everywhere.

IANI does not need Polygon's coin, and does not settle on another chain.

##### Midnight (2026)

Midnight is a platform for private apps, and a base for a decentralized web. On most of the internet, an app's owner holds everyone's data and can shut anyone out. On Midnight, an app's rules run on a shared network, while private data stays on each person's own device. The app receives a proof that a rule was met, not the data behind it. Developers write these apps in Compact, a language based on TypeScript, which many web developers already know. Compact makes them declare anything that becomes public.

**The idea:** the internet can be rebuilt so that people own their part of it.

IANI adapts:

- The decentralized web itself, built on IANI's own network with Sovereignty: a marketplace for art, music and crafts made as NFTs, private community votes, and tickets that do not name their holder
- Proof of a single fact, such as claiming a gift once without revealing who you are
- Credentials that a trusted issuer signs and the person keeps, such as proof of finishing a workshop
- Private agreements, where payment is released when agreed terms are met and the terms stay between the two sides
- The rule that an app must say openly what it makes public
- Apps that feel familiar, so nobody has to understand the chain to use it
- Privacy as choosing what to show
- Fees kept apart from the coin people hold, which IANI does with sponsors instead of a second token

**Why:** money is only one part of a free internet. People should be able to build the rest of it without asking anyone.

Midnight has its own coin and approved block producers. IANI uses neither. Its apps run on its own network, where anyone can produce a block.

**The body: running on almost anything**

##### DOOM (1993)

DOOM is a game, and it is here because it runs on almost everything. People have made it play on calculators, a thermostat, a robotic lawn mower and even a satellite. It can do that because it is tiny, written in portable C, and needs no graphics card. It draws a picture of 320 by 200 dots entirely in software, using whole-number math, so even a small chip without a floating-point unit can handle it. id Software released its source code in December 1997, from the Linux version and for non-commercial use, so that anyone could rebuild it for any platform. It has since moved to a free software license. The thin layer that touches the machine is what makes a port easy. Projects such as doomgeneric reduce it to six small functions, one of them optional: start, draw a frame, wait, tell the time, read a key, and set the window's title.

**The idea:** software that asks for little can live anywhere, and outlive the machines and the people it started with.

IANI adapts:

- A low bar for hardware: an ordinary processor, no graphics card and no special machine
- Whole-number math in every rule, so every computer gets the same answer
- Rules kept apart from the machine, with a thin layer around them for each platform
- Open source code that anyone can read, rebuild and carry to a new device
- Old computers put back to work

**Why:** a network belongs to everyone only if it runs on what everyone already has. An old laptop in a community center should be enough to check every block.

IANI needs more memory than DOOM does. Checking RandomX takes 256 MB, so it is meant for ordinary computers and not for the smallest chips.

Taken together, Bitcoin gives IANI its principle. Monero gives it its doorway and its belief in privacy for all, and Zcash the means to keep that promise. Zcash and Bitcoin Cash also give it a fair and steady start. Ethereum, Cardano and Polkadot shape how it is built. The rest shape how it should feel, reach across borders and grow. Solana gave it the spark: a token that anyone can make for anything. DOOM gave it the wish to run everywhere. What IANI adds is the goods token: a claim on an everyday thing, with real mined coins locked behind it.

These are inspirations, not partnerships. IANI shares no coin, security or miners with any of these networks, connects to none of them, and depends on none of them.

## 2. Technical Architecture

### 2.1 Core Implementation

IANI builds upon Bitcoin's proven architecture while introducing several key modifications:

- RandomX mining in place of SHA-256
- A new difficulty target for every block
- Private coins in place of public balances
- Goods tokens built into the protocol
- A fingerprint of the whole ledger in every header

#### 2.1.1 Block Structure

```cpp
class CBlockHeader {
    // Kept from Bitcoin
    uint256  hashPrevBlock;      // the block before this one
    uint256  hashMerkleRoot;     // everything listed in this block
    uint64_t nNonce;             // the number a miner searches for

    // Added by IANI
    uint32_t nHeight;            // position in the chain
    uint256  hashStateRoot;      // fingerprint of the ledger after this block
    uint256  minerReward;        // the one-time key that can collect the reward
};

class CBlock {
    CBlockHeader header;
    uint64_t     nTime;          // the first entry in every block, in milliseconds
    vector<CTransaction> transactions;
};
```

Three fields of Bitcoin's header are kept elsewhere:

| Bitcoin's field | Where IANI keeps it |
|---|---|
| `nVersion` | In the network's rules. Every transaction is signed for one version of them |
| `nTime` | The first entry inside the block, so `hashMerkleRoot` covers it |
| `nBits` | Not written in the block. Every node works the target out for itself |

The miner's reward and the nonce are stored in the header's digest, a list of short records at its end. The nonce is added last, as the seal. The header says nothing about who or where the miner is. The amount of the reward stays public, so anyone can check it against the schedule.

#### 2.1.2 Private Transactions

IANI is private by design. A payment shows the network that it is valid, and nothing about who paid, who was paid or how much.

There are no public account balances. Money is held as separate private coins, much like cash in a pocket:

- **A coin** is recorded only as a sealed commitment. Its owner and amount are encrypted, and only the receiver can open them.
- **Spending** publishes a one-time marker. It stops the coin from being spent twice, and does not say which coin it was.
- **A proof** shows that the coins spent exist, that the sender may spend them, and that no more comes out than went in.

```cpp
class CTransaction {
    uint32_t nVersion;           // which rules it follows
    uint32_t nExpiry;            // the block after which it is void
    uint256  hashAnchor;         // the ledger the proof was made against
    vector<uint256> markers;     // one for each coin spent, never repeated
    vector<SealedCoin> outputs;  // new coins, encrypted to their receivers
    uint64_t nFee;               // public, paid to the miner
    int64_t  leaving;            // what comes out of private coins, or goes in when below zero
    uint256  back;               // who can collect the payment if the action fails
    Action   action;             // optional goods action, from the list in 7.3
    Proof    proof;              // shows all of the above is honest
    vector<Signature> signatures;
};
```

The proofs are built on Zcash's Orchard protocol, in the corrected form that went live in 2026. IANI does not invent its own cryptography.

#### 2.1.3 Held Until Collected

A private coin needs a proof made for its receiver, who may be offline or unknown to the network. So whatever the network itself pays out is first held on the ledger, and its owner turns it into a private coin later:

```cpp
struct Held {
    uint256  key;                // who can collect it
    uint64_t amount;             // public until it is collected
    uint64_t opensAt;            // first block in which it can be collected
};
```

This is how four things are paid:

- **Mining rewards and fees**, held under a one-time key in the header. They open after 100 blocks.
- **A seller's share and the locked IANI**, held under the shop's public key.
- **Refunds**, held under the token's one-time key.
- **Purchases that could not be completed**, such as something sold out. The price, less the fee, is held under the buyer's one-time key.

The amount can be seen until it is collected. A one-time key says nothing about whose it is, and only its owner can collect. The fee for collecting comes out of the amount.

### 2.2 Consensus Mechanism

IANI implements a Proof of Work (PoW) consensus mechanism with open participation. Miners compete to find a valid block, every node checks it, and the chain with the most total work is the one everybody follows.

#### 2.2.1 Proof of Work Implementation

- **Miners:** anyone, with no limit on number and no approval
- **Algorithm:** RandomX, designed for general-purpose processors
- **Block time:** 120 seconds on average
- **Difficulty:** adjusted every block by the ASERT formula, with a 12-hour half-life
- **Stake requirement:** none
- **What is hashed:** the header without its seal, together with the nonce. The result must not exceed the target
- **RandomX key:** the hash of an earlier block, changed every 2,048 blocks
- **Choosing between chains:** most total work, never the number of blocks. An exact tie goes to the block whose nonce hashes lower

#### 2.2.2 Open Participation

- **Miners** propose blocks and earn the reward and fees.
- **Full nodes** check every rule for themselves. They are what stops a dishonest miner from printing coins.
- **Users** hold their own keys and sign their own transactions.

Nobody needs permission, membership or coins to take part, and the rules are the same wherever someone is.

#### 2.2.3 Mining Rewards

```cpp
struct MiningParameters {
    uint64_t blockReward     = 250 * COIN;   // full reward
    uint32_t slowStart       = 43200;        // blocks to reach it, about 60 days
    uint32_t halvingInterval = 2000000;      // blocks, about 7.6 years
    uint32_t maturity        = 100;          // blocks before a reward can be spent
    uint64_t minStake        = 0;            // mining needs no stake
};
```

#### 2.2.4 Validation Process

```cpp
bool ValidateBlock(const CBlock& block) {
    // It extends a block we already know, at the next height
    if (!ExtendsKnownBlock(block)) return false;

    // At least a second after its parent, and at most 10 minutes ahead of our clock
    if (!CheckTime(block)) return false;

    // The work meets the target we calculate ourselves
    uint256 target = NextTarget(block.header.hashPrevBlock);
    uint256 key    = RandomXKey(block.header.hashPrevBlock);
    if (RandomX(key, HashWithoutSeal(block.header), block.header.nNonce) > target)
        return false;

    // Every proof is valid, no marker is repeated, and every fee is paid
    if (!ApplyTransactions(block)) return false;

    // The miner is owed exactly the reward and fees, and the results match
    PayMiner(block.header.minerReward);
    return StateRoot() == block.header.hashStateRoot;
}
```

A transaction that is valid but cannot be completed, such as buying something sold out, changes nothing. Its fee is still paid, which keeps the network from being flooded for free.

## 3. Key Features

### 3.1 Identity Management System

A built-in identity management system facilitates:

- Secure digital identity verification
- Privacy-preserving transaction validation

It is cryptographic. An identity is a pair of keys that a person makes and holds, and nothing else:

- **Keys.** Anyone can make an identity on their own device, without asking, registering or being online. A person can have as many as they like.
- **Addresses.** An address can be shared safely. It carries no name, and nobody can use it to look up a balance or a payment.
- **Viewing keys.** A person can let someone they choose, such as an accountant, see their payments without being able to spend.
- **Signatures.** Only the private key can sign for its address, and every node checks every signature.
- **Self-custody.** Nobody can sign for someone else, freeze their account or recover a lost key.

Private payments rest on zero-knowledge proofs. The same kind of proof lets a person show one fact, such as "I have not claimed this yet", without showing who is asking.

### 3.2 Cultural Heritage Integration

Cultural records on the ledger enable:

- Digital preservation of cultural assets
- NFT creation for art, music and crafts
- Cultural token economics, where creators sell their own work
- Heritage-based smart contracts
- Tickets and passes sold by the artist
- A public, dated record that a work existed, unchanged
- Support for the communities a work comes from

A record proves that a file existed. It does not prove who made it or transfer copyright.

### 3.3 Goods Tokens

A goods token is a claim on one real thing from one seller: a plate of jerk chicken, a bag of apples. It moves as freely as a memecoin, with one difference. IANI is locked behind every unit.

1. A seller lists an item, its price, how many there are and when the offer ends.
2. A buyer pays. The seller receives part of the price now, never more than half. The rest is locked with the token.
3. The holder keeps it, gives it away or trades it.
4. At the counter, the holder presents the token and the seller hands over the goods.
5. The token is burned and the locked IANI goes to the seller.
6. If the offer ends first, the holder takes the locked IANI back.

Steps 4 and 5 can happen in one scan. The holder's phone signs an order that names the token, the seller and a last block. The seller scans it and sends it, the token is burned, and the network fee comes out of the locked IANI. The holder needs no IANI and does not wait for a block. For a large order, a seller can ask for the token to be presented first.

The network cannot see whether food changed hands. It limits what a dishonest seller can take, and it keeps a public count of what each seller has sold, handed over and refunded. The listing is public because it is an offer to everyone. Who bought is not.

### 3.4 Payments and Financial Inclusion

- Direct payments from one person to another, with nobody in between
- The same payment within a town or between continents, with no added charge for crossing a border
- Private payments by default, for everyone
- No account to open and no minimum balance to keep
- Reduced transaction costs and enhanced financial inclusion
- Fees that a sponsor can pay, so a free meal token costs its holder nothing to use

### 3.5 Infrastructure Sovereignty and the Decentralized Web

People should be able to participate in operating the systems they rely on. Users can run or choose independent clients and application infrastructure, instead of depending on one web host or identity provider.

#### 3.5.1 Layered Architecture

A decentralized web is not a blockchain-only internet. Distributed ledgers provide shared verifiable state and settlement; content-addressed storage can distribute application files; peer networking, independent service operators and conventional connectivity remain necessary. A user can benefit from one layer without adopting every other layer.

| Layer | Role | Mechanisms |
|---|---|---|
| Physical connectivity | Get online and communicate | Existing ISPs, lawful community connectivity and local networks |
| Peer networking | Discover peers, relay blocks or retrieve content | Native node networking, independent service peers and existing Internet transport |
| Shared ledger and settlement | Record native transactions, commitments and asset state | IANI's proof of work and native coin |
| Data sovereignty | Prove facts, consent and contract conditions without unnecessary disclosure | Verified credentials, scoped proofs, user private state |
| Content and application distribution | Retrieve public app bundles and other intentionally publishable content | Signed manifests, mirrors, content identifiers and IPFS or ordinary HTTPS |
| Developer and service infrastructure | Discover and use compatible clients, APIs, proofs and payment rails | Sovereignty, IANI's own development kit, and optional independent providers |

A resident may use an independently hosted website, installed client or local node to interact with IANI. They do not need to own a mining computer, maintain a public content server or run a complete full node on a phone.

Each layer works without the ones above it. If an app or a host disappears, IANI payments continue.

#### 3.5.2 Application Manifests

Applications are published with signed, versioned public manifests hosted at more than one endpoint. A manifest describes:

- App identity, content hash and publisher key
- Supported networks and contracts
- Required permissions and data policy
- Distribution endpoints, issue date and expiry

A person signs in with a key they hold, and can move to another host or app and take that key with them. The wallet independently checks manifest authenticity before use. A matching hash proves that bytes match a known digest, not that software is secure or authorized. Public content and app binaries live off-chain, and a single node's content gateway never becomes consensus-critical.

#### 3.5.3 Public Content and Confidential Records

A content identifier identifies content, not a server. Documentation, release files, open learning materials, cultural content deliberately licensed for sharing, and static app frontends can be mirrored through multiple independent nodes and gateways. Availability is contingent on actual replication.

A publicly accessible distributed content network is not a confidential database. Raw credentials, medical records, personal documents, private agreement content and user location histories are never published to public peer networks.

#### 3.5.4 Community Computing

| Voluntary role | Contribution | Economic treatment |
|---|---|---|
| Mining participant | Computes PoW and proposes blocks | Block reward and native transaction fees |
| Full node operator | Independently verifies and relays native ledger data | No automatic block reward merely for validation |
| Independent RPC/indexer operator | Serves query and transaction interfaces | Separately funded operations or service agreements |
| Public content mirror | Hosts licensed educational materials, app releases or other approved public files | Grants or voluntary separately funded service fees |
| Developer or educator | Maintains clients, documentation and workshops | Grants, sponsorship or ordinary contracted payments |
| Privacy-capable user device | Constructs private proofs or stores user credentials securely | User-controlled operation; no native reward for supplying private information |

Community centres, schools and businesses may choose suitable roles based on power, broadband, disk, maintenance and consent. No IANI is minted to pay a website, and home IP addresses and exact device locations are not exposed.

#### 3.5.5 Sovereignty: Building on IANI

Sovereignty is IANI's own development kit. With it, every user and node participant can easily create and deploy decentralized apps and smart contracts. IANI facilitates this. It does not approve, choose or own what people build.

It is programmatic. Wallet providers, developers and apps already on the blockchain can all create and deploy new apps and contracts on top of it.

| Who | What they can do |
|---|---|
| Users | Deploy a ready-made contract, such as tickets or an art collection, by filling in its settings |
| Node participants | Deploy and use contracts through their own node, with nobody in between |
| Developers | Write a contract, test it on their own computer, deploy it and build an app around it |
| Wallet providers | Let people use apps and deploy contracts from inside a wallet |
| Apps | Create and use other contracts |

- Deploying is an ordinary transaction, open to everyone and paid for in IANI.
- A contract cannot create IANI, change the network's rules, or touch coins that were not given to it.
- A contract that fails affects only itself. The rest of the network continues.
- Private information stays with the person it belongs to. An app receives a proof, not the data behind it.
- Goods tokens need no contract. They are part of the protocol, so a seller needs no code.

### 3.6 Education and Community Initiatives

IANI encourages community initiatives to participate in running and maintaining nodes. Keeping a node running is an opportunity for computer and IT, blockchain and cybersecurity education, especially amongst youth.

#### 3.6.1 The Community Node Center

A community could build a node center and maintain it together. It can literally consist of a room of old laptops. Those that can still keep up with the network check every block for themselves, and some can mine. The rest are for learning, repairs and play.

Kids would also love to play games on them. A room where people learn, fix things and play side by side promotes community, teamwork and socialization.

#### 3.6.2 What People Can Learn

| Subject | Learned by |
|---|---|
| Computers and IT | Repairing old laptops, installing an operating system, setting up a network, keeping machines running |
| Blockchain | Following a block from a miner to every node, and seeing why a false one is refused |
| Cybersecurity | Protecting keys, spotting scams, installing updates, making backups |
| Teamwork | Sharing the upkeep, helping newcomers, running game nights |

#### 3.6.3 How It Works

- The community owns the machines and decides how the room is run.
- Machines, power and internet can be paid for by gifts, sponsors or a community fund. Checking blocks earns nothing by itself. Coins mined in the room go wherever the community decides.
- Nobody needs to buy, hold or trade IANI to join in. For young people, the point is the skills, not speculation.
- Children's names, finances and locations are never published.

Every center also makes the network stronger, because it adds independent nodes in one more place.

## 4. Economic Model

### 4.1 Token Economics

- **Native token:** IANI
- **Total supply:** about 994.6 million IANI, never more than 1 billion
- **Initial distribution:** none. Supply starts at zero
  - 100% - Mining
  - 0% - Public sale, team, advisors, founders or reserve
- **Launch:** mining opens to everyone at once
- **Price:** floating, with no peg and no promised return
- **Getting IANI:** mine it, sell something for it, receive it as a gift, or buy it from someone who has it. Two people can agree on any price in any currency, such as US dollars or Jamaican dollars

### 4.2 Network Economics

#### 4.2.1 Transaction Fees

- **Base transaction fee:** 0.00000025 IANI per unit of weight, which is 0.000001 per byte of ledger data
- **Smart contract execution:** dynamic pricing based on computational resources, as for any transaction that needs computing
- **Tip:** optional
- **Fee distribution:** 100% to the miner of the block

#### 4.2.2 Issuance Model

```text
scheduled(h) = 250 IANI, halved once for every 2,000,000 blocks completed before block h
reward(0)    = 0
reward(h)    = scheduled(h) * h / 43,200      for the first 43,200 blocks
reward(h)    = scheduled(h)                   after that
```

| Milestone | IANI in existence, rounded |
|---|---:|
| Genesis | 0 |
| End of the slow start | 5.4 million |
| Year 1 | 60.3 million |
| Year 4 | 257.4 million |
| First halving | 494.6 million |
| End of schedule | 994.6 million |

One question is left for the community to settle: whether supply should end, or a small permanent reward should keep paying miners for security.

### 4.3 Community Fund

The protocol takes no share for a fund. A community fund holds only IANI that people give it, and has no power over the network.

#### 4.3.1 Fund Allocation

A suggested split:

- **Infrastructure:** 40%
- **Technical training and education:** 25%
- **Community projects:** 20%
- **Emergency reserve:** 15%

#### 4.3.2 Distribution Mechanism

Gifts from a fund use claims that the network enforces:

```cpp
struct Campaign {
    Account  sponsor;        // who gave the IANI
    uint64_t budget;         // already mined, locked at the start
    uint64_t amountPerClaim;
    Rule     whoCanClaim;    // published before it opens
    uint64_t deadline;       // what is left goes back to the sponsor
};
```

### 4.4 Cultural Preservation Incentives

#### 4.4.1 Cultural Asset Registration

Registering a work creates no new coins. Artists earn by selling their own NFTs, tickets and passes, and sponsors can reward preservation work from IANI they already hold.

#### 4.4.2 Cultural Fund Distribution

A suggested split for a voluntary cultural fund:

- **Preservation projects:** 35%
- **Digitising physical works:** 25%
- **Cultural education:** 20%
- **New preservation technology:** 15%
- **Emergency preservation:** 5%

### 4.5 Economic Sustainability

#### 4.5.1 Long-term Viability

- Sustainable issuance model, on a public schedule that nobody can change alone
- Balanced incentive structure for all stakeholders
- Demand that comes from goods people want
- Community development funded by gifts and ordinary trade, never by new coins
- Economic alignment with community development goals

#### 4.5.2 Economic Security

```cpp
struct SecurityParameters {
    uint32_t rewardMaturity   = 100;      // blocks before mined coins can be spent
    uint8_t  minLockedShare   = 50;       // percent of a goods token's price
    uint32_t silentSeller     = 30;       // blocks, about an hour, to take a token back
    uint32_t maxOfferLifetime = 525600;   // blocks, about two years
};
```

## 5. Security Considerations

### 5.1 Network Security

#### 5.1.1 Proof of Work Security Model

A block is as safe as the work piled on top of it. A young network with little mining can be attacked cheaply, so larger payments should wait for more blocks.

Even an attacker with most of the mining power cannot:

- Create coins outside the schedule
- Spend someone else's coins
- Change the rules other nodes check

#### 5.1.2 Resistance Through Distribution

- Many independent miners, so no one group decides what gets in a block
- Many independent nodes in many places, so there is no single thing to switch off
- Software and first-contact nodes from more than one source

Location is never checked by the protocol, because it cannot be proved.

### 5.2 Protocol Security

#### 5.2.1 Verification

- The coin schedule and difficulty rules are written twice, independently, and must agree
- The rules in 7.5 can be run, their laws are checked by a model checker, and the node has to agree with them
- An outside audit is required before any network with real value
- Releases can be rebuilt by anyone and compared
- There is no administrator key, emergency pause or forced upgrade

#### 5.2.2 Smart Contract Security

Smart contracts are held to these requirements. The upgrade controls belong to a single contract, and reach nothing else on the network.

```cpp
struct ContractSecurity {
    // Verification requirements
    bool     formalProof;              // mathematical proof required
    bool     auditComplete;            // professional audit required
    bool     testCoverage;             // 100% test coverage required
    uint16_t minTestCases  = 50;       // minimum test scenarios

    // Upgrade controls
    uint32_t timelock      = 604800;   // seconds, 7 days
    uint8_t  minApprovals  = 66;       // percent
    bool     emergencyPause;           // this contract only
};
```

### 5.3 Cultural Asset Security

#### 5.3.1 Cultural Data Protection

Cultural records follow these rules:

- Only a fingerprint of the work goes on the ledger
- The work itself is stored by its keepers, in more than one place
- The artist or community decides what is published
- A disputed claim can be marked as disputed, and the history stays
- Metadata can be encrypted, with a list of who may view it. The key stays with the keeper, never on the ledger

A record can also carry a verified mark. It is optional, and shows that cultural authorities stand behind the record:

```cpp
struct VerificationProcess {
    uint8_t  minCulturalAuthorities = 3;    // to verify a record
    uint32_t verificationPeriod     = 180;  // days until it is checked again
};
```

### 5.4 Incident Response

#### 5.4.1 Emergency Procedures

Nobody can pause the network or reverse a payment. When something goes wrong:

1. The fault is reported privately, then fixed.
2. The fix is published with an explanation.
3. Each person running a node decides whether to install it.

Faults are ranked, so the most serious are answered first:

```cpp
enum EmergencyLevel {
    LOW,        // minor issues
    MEDIUM,     // significant problems
    HIGH,       // critical situations
    CRITICAL    // network threatening
};
```

A failure in one application is repaired in that application. The ledger's history is not rewritten for it.

### 5.5 Auditing and Monitoring

#### 5.5.1 Continuous Monitoring

- Anyone can check every block, every proof and every reward ever issued
- Mining concentration is estimated and published, and a group near 25% is looked into
- Node operators can watch their own machines with the settings below
- Sellers' counts of sales, handovers and refunds are public, and buyers are not

```cpp
struct MonitoringConfig {
    uint16_t alertThreshold     = 90;    // percent of resources used
    uint16_t warningThreshold   = 75;    // percent
    uint32_t monitoringInterval = 60;    // seconds
    uint16_t maxResponseTime    = 300;   // seconds, 5 minutes
};
```

### 5.6 Privacy Considerations

#### 5.6.1 Data Protection

- Zero-knowledge proofs for identity verification
- Encrypted cultural asset metadata
- Private transactions, which hide the sender, receiver and amount
- Selective disclosure mechanisms: people choose who may see their own payments, with viewing keys
- Rewards, fees, listings, and the number of units each seller has sold are public
- Personal details stay off the ledger even in private form, because the ledger cannot forget

#### 5.6.2 The Cost of Privacy

Private money asks for a different kind of trust. On a public ledger, anyone can add up every balance. On a private one, the proofs stand in for that sum, so a flaw in them could let someone create coins without being seen. Zcash found and repaired such a flaw in 2026. IANI answers this in three ways:

- It uses a proof system that others have already reviewed and checked by machine.
- Rewards are public, so the coins that should exist are always known.
- An outside audit of the private payments is required before any network with real value.

Privacy on the ledger is not complete anonymity. Internet addresses, timing, and what people tell each other can still give someone away.

Private transactions are also larger, and need more work to check.

## 6. Governance

### 6.1 Network Governance

#### 6.1.1 Governance Structure

No company, council or founder governs IANI. Each person running a node chooses which rules to run. Coins give no vote.

#### 6.1.2 A Protocol, Not a Business

IANI is not concerned with fitting within legal or regulatory frameworks. At its core, it is just like Bitcoin: open software and a set of rules that anyone can run. IANI is earned by nodes that mine, and by people who decide to agree on using it to transact.

Such frameworks concern the businesses that choose to build on it, such as a wallet provider or an exchange. They answer for themselves, and none of them is part of IANI.

### 6.2 Community Participation

Communities can form their own groups, choose their own representatives and vote on their own budgets, one member to one vote if they like. Those votes direct a group's own money and never the protocol.

A community that wants a council can use this form:

- A dedicated council of 7 representatives
- Rotating leadership structure
- Quarterly performance reviews

Its proposals follow a set course:

```cpp
struct CommunityVoting {
    uint32_t discussionPeriod   = 7;    // days, before voting
    uint32_t votingPeriod       = 14;   // days
    uint8_t  quorumRequirement  = 66;   // percent
    uint8_t  approvalThreshold  = 66;   // percent
    uint16_t maxActiveProposals = 10;   // at one time
};
```

### 6.3 Cultural Preservation Governance

Artists and cultural institutions decide how their work is recorded and described. An institution can publicly vouch for a record, and nobody's approval is required to make one.

When a cultural group votes on verifying a work or funding its preservation:

```cpp
struct CulturalGovernance {
    uint8_t  minValidators      = 5;    // cultural validators
    uint32_t validationPeriod   = 14;   // days
    uint8_t  approvalThreshold  = 80;   // percent
    uint8_t  emergencyThreshold = 75;   // percent, to use emergency funds
};
```

### 6.4 Technical Governance

#### 6.4.1 Protocol Upgrades

1. A change is proposed in public, with its reasons, exact rules and risks.
2. It is discussed, reviewed and tested in the open.
3. Software that includes it is released with a starting block.
4. Node operators adopt it or do not.

People who disagree deeply enough are free to go separate ways. A change to the coin schedule needs its own proposal and its own independent review.

## 7. Technical Specifications

### 7.1 Network Parameters

```cpp
struct NetworkParameters {
    // Blocks
    uint32_t blockTime        = 120;           // seconds, on average
    uint32_t maxBlockWeight   = 4 * 1024 * 1024; // units of weight
    uint8_t  ledgerWeight     = 4;             // units for each byte of ledger data
    uint8_t  proofWeight      = 1;             // units for each byte of proofs and signatures
    uint8_t  transactionShare = 75;            // percent of a block open to transactions
    uint32_t maxExecution     = 2;             // seconds of computing per block
    uint32_t maxClockDrift    = 600;           // seconds ahead of a node's clock

    // Mining
    uint32_t difficultyHalfLife = 43200;       // seconds, 12 hours
    uint32_t randomxKeyInterval = 2048;        // blocks between key changes
    uint32_t randomxKeyDelay    = 64;          // blocks before a new key is used
    uint32_t randomxMemoryMB    = 256;         // to check blocks, and for each mining thread

    // Coins
    uint64_t COIN             = 100000000;     // smallest parts in 1 IANI
    // Blocks and state are hashed with BLAKE2b-256
};
```

Following Bitcoin, a block is limited by weight instead of plain size:

```text
weight = 4 * ledger bytes + 1 * proof and signature bytes
```

Ledger data, such as new coins and spent markers, has to be kept and searched by every node. Proofs and signatures are checked once and matter less after that, so they count for a quarter. This suits a private network, because most of a private payment is its proof. A block of ledger data alone can reach 1 MiB, and no block can pass 4 MiB.

The limits grow only if household computers can keep up.

### 7.2 Node Interface

Any node answers the same questions, with no account or permission needed:

```text
Transactions    submit, follow until included, estimate the fee
Blocks          by height, by hash, latest
Sealed coins    new ones, for wallets to find their own
Goods           listings, holdings, presented tokens
Contracts       deploy, call, read, estimate the cost
Cultural        register a work, look one up
Network         current rules, connected nodes
```

### 7.3 Transaction Types

```cpp
enum TransactionType {
    TRANSFER,         // send IANI privately
    LIST_GOODS,       // offer an item
    BUY_GOODS,
    SEND_GOODS,       // give or send a token
    PRESENT,          // show a token at the counter
    FULFIL,           // seller confirms the handover
    REDEEM,           // both in one scan: the holder signs, the seller sends
    CANCEL,           // seller declines, or holder takes the token back
    COLLECT,          // turn a held amount into a private coin
    REFUND,           // reclaim locked IANI after an offer ends
    DEPLOY,           // put a smart contract on the network
    CALL              // use one
};
```

These are the core actions. There is no action that mints, seizes, pauses or changes the rules.

### 7.4 Smart Contract Specifications

Smart contracts are written in Rust and compiled to RISC-V machine code, which runs in PolkaVM, a small virtual machine. They are deployed and called with Sovereignty (3.5.5), and stay within these limits:

```cpp
struct ContractSpecifications {
    uint32_t maxGasLimit  = 10000000;   // maximum gas per contract
    uint32_t maxCodeSize  = 1048576;    // bytes, 1 MiB
    uint16_t maxCallDepth = 1024;       // call stack depth

    enum ContractTypes {
        STANDARD,
        CULTURAL_ASSET,
        COMMUNITY_GOVERNANCE,
        IDENTITY_MANAGEMENT             // cryptographic, as in 3.1
    };
};
```

### 7.5 Formal Specification

This section states IANI's rules exactly. It is written in Haskell, because rules written that way read much like the mathematics they come from, and they can also be run.

#### 7.5.1 From Paper to Code

A rule reaches the network in five steps, and each one is checked against the one before:

1. **Paper.** The rule and its reason are written down, and reviewed in public.
2. **Specification.** The rule becomes a function, as below. The specification is part of this paper and of the source code, letter for letter.
3. **Laws.** What must always be true is stated separately (7.5.8), argued for, and searched for exceptions by a model checker that tries every short sequence of moves.
4. **Code.** The node, mining, networking and the tools for apps are written in Rust.
5. **Conformance.** The Rust and the specification are given the same random transactions. They have to refuse the same ones and end with the same ledger.

The two languages have different jobs. Rust is fast, and has no pauses for collecting memory. Haskell is close to the mathematics. A mistake has to be made in both, in the same way, to go unnoticed.

#### 7.5.2 Notation

- `Amount`, `Height` and `Units` are whole numbers of any size. `Hash`, `Key`, `Code` and similar names are strings of bytes.
- `Set a` is a set. `Map k v` gives each `k` at most one `v`.
- `Maybe a` is either `Just` a result or `Nothing`. In a `do` block, one `guard` that fails makes the whole result `Nothing`.
- `l {height = 5}` is the ledger `l` with one thing changed. Nothing is ever changed in place, so a step that fails leaves no trace.

The rules stand on a few things that come from outside them. Everything assumed about cryptography is in this list:

```haskell
data Outside = Outside
  { net       :: Network                          -- its first block, and its name
  , public    :: SecretKey -> Key                 -- cannot be reversed
  , commit    :: Coin -> Commitment               -- hides the coin, fits no other
  , marker    :: SecretKey -> Coin -> Marker      -- one for each coin
  , proves    :: Proof -> Statement -> Bool       -- checks a zero-knowledge proof
  , signed    :: Tx -> Key -> Bool                -- this key signed all of this transaction
  , agreed    :: Order -> Bool                    -- its holder signed this order
  , weight    :: Tx -> Integer                    -- 4 * ledger bytes + proof bytes
  , computing :: Tx -> Amount                     -- the price of the computing used
  , execute   :: Code -> Input -> Store -> Maybe (Store, [Effect])
  }
```

#### 7.5.3 Private Coins

A coin is an owner, a value and a serial number. The ledger holds only its commitment. This is the statement that every private payment proves:

```haskell
data Coin = Coin
  { owner  :: Key
  , value  :: Amount
  , serial :: Integer   -- makes every coin different
  } deriving (Eq, Ord, Read, Show)

-- | What a transaction claims in public.
data Statement = Statement
  { existing :: Set Commitment   -- every coin in the ledger
  , spends   :: [Marker]
  , makes    :: [Commitment]
  , leaves   :: Amount           -- what comes out of the private pool
  , whole    :: Tx               -- so the proof fits this transaction and no other
  }

-- | What only the sender knows.
data Secret = Secret
  { old :: [(SecretKey, Coin)]
  , new :: [Coin]
  } deriving (Read, Show)

-- ...

-- | A proof convinces a node that the sender knows a secret for which this
-- is true. It shows nothing else about the secret.
holds :: Outside -> Statement -> Secret -> Bool
holds o s w = and
  [ all ((`Set.member` existing s) . commit o . snd) (old w)     -- the coins exist
  , and [public o k == owner c | (k, c) <- old w]                -- they are the sender's
  , [marker o k c | (k, c) <- old w] == spends s                 -- their markers are shown
  , map (commit o) (new w) == makes s                            -- the new coins are the ones listed
  , all inRange (map (value . snd) (old w) ++ map value (new w))
  , sum (map (value . snd) (old w)) == sum (map value (new w)) + leaves s
  ]
  where inRange v = 0 <= v && v < 2 ^ (64 :: Int)
```

The proof is made against an earlier ledger, named by `hashAnchor` in 2.1.2. Coins are never erased, so a coin that existed then still exists.

The range check matters as much as the sum. Without it, someone could make a coin worth less than nothing, and a second one worth the difference.

#### 7.5.4 The Ledger

```haskell
data Ledger = Ledger
  { height    :: Height
  , coins     :: Set Commitment             -- every private coin ever made
  , spent     :: Set Marker                 -- a marker for every coin ever spent
  , pool      :: Amount                     -- IANI inside private coins
  , held      :: Map (Key, Origin) Amount   -- IANI waiting to be collected
  , goods     :: Map GoodsId Goods
  , units     :: Map (GoodsId, Key) Units
  , orders    :: Map OrderId Presented
  , nextOrder :: OrderId
  , used      :: Map (Key, Integer) Height  -- one-scan orders already used
  , contracts :: Map ContractId Contract
  , fees      :: Amount                     -- paid so far in this block
  } deriving (Eq, Ord, Show)

data Origin
  = Mined Height          -- a block's reward and fees
  | Sales GoodsId         -- what a listing has earned
  | Repaid                -- a refund, or a purchase that failed
  | Paid ContractId       -- paid out by a contract
  deriving (Eq, Ord, Show)

data Presented = Presented
  { item :: GoodsId, holder :: Key, count :: Units, since :: Height
  } deriving (Eq, Ord, Show)

data Contract = Contract
  { code :: Code, store :: Store, funds :: Amount
  } deriving (Eq, Ord, Show)

-- | Rewards open after 100 blocks. Everything else opens at once.
opens :: Origin -> Height
opens (Mined h) = h + 100
opens _         = 0

-- | All the IANI there is.
supply :: Ledger -> Amount
supply l = pool l + sum (held l) + sum (locked <$> goods l) + sum (funds <$> contracts l) + fees l
```

Payments inside the pool are hidden, but everything that enters or leaves it is public. So the size of the pool is always known, and nobody can take out more than went in.

A listing keeps its terms and three counts. What is locked behind it follows from them:

```haskell
upfront :: Listing -> Amount
upfront l = price l * upfrontShare l `div` 10000

-- ...

backing :: Listing -> Amount
backing l = price l - upfront l

outstanding :: Goods -> Units
outstanding g = sold g - handedOver g - refunded g

-- | Locked IANI always equals what the outstanding units are owed.
locked :: Goods -> Amount
locked g = outstanding g * backing (listing g)
```

A listing is proper when its symbol is 1 to 12 capital letters or digits and is not "IANI", its text is 1 to 96 bytes of valid UTF-8, its price and number of units are above zero, its upfront share is at most half, and it ends after this block but no more than 525,600 blocks from now.

#### 7.5.5 Transactions

```haskell
data Tx = Tx
  { network :: Hash
  , expiry  :: Height         -- the last block it can be in
  , markers :: [Marker]       -- coins spent
  , outputs :: [Commitment]   -- coins made
  , leaving :: Amount         -- IANI that leaves the private pool
  , fee     :: Amount
  , back    :: Key            -- where a payment goes if the action fails
  , action  :: Action
  , proof   :: Proof
  , signatures :: [Signature]
  } deriving (Eq, Ord, Show)

data Action
  = Transfer
  | List Key Listing
  | Buy GoodsId Key Units
  | Send GoodsId Key Key Units
  | Present GoodsId Key Units
  | Fulfil Key OrderId
  | Cancel Key OrderId
  | Redeem Order
  | Refund GoodsId Key Units
  | Collect Key Origin
  | Deploy Code
  | Call Key ContractId Message
  deriving (Eq, Ord, Show)

-- | What a holder's phone shows as a code for one-scan redemption.
data Order = Order
  { orderFor  :: Hash          -- the network
  , orderItem :: GoodsId
  , orderFrom :: Key           -- the holder
  , orderTo   :: Key           -- the seller
  , orderSize :: Units
  , orderLast :: Height        -- the last block it is good for
  , orderNo   :: Integer       -- used once
  , orderSignature :: Signature
  } deriving (Eq, Ord, Show)
```

A transaction can go in a block only if nothing is wrong with it. This is the full list of what can be wrong:

```haskell
data Refusal
  = WrongNetwork | Late | SpentTwice | NotNew | NotProved | NotSigned
  | FeeTooLow | WrongPayment | NothingToCollect | BadOrder
  deriving (Bounded, Enum, Eq, Ord, Show)

-- | A transaction can go in a block only when this list is empty.
refusals :: Outside -> Ledger -> Tx -> [Refusal]
refusals o l tx = concat
  [ [WrongNetwork     | network tx /= genesis (net o)]
  , [Late             | height l > expiry tx]
  , [SpentTwice       | any (`Set.member` spent l) (markers tx) || repeats (markers tx)]
  , [NotNew           | any (`Set.member` coins l) (outputs tx) || repeats (outputs tx)]
  , [NotProved        | not (proves o (proof tx) (claim l tx))]
  , [NotSigned        | not (all (signed o tx) (signers (action tx)))]
  , [FeeTooLow        | fee tx < 25 * weight o tx + computing o tx]
  , [WrongPayment     | not (paysRight (action tx))]
  , [NothingToCollect | Collect who from <- [action tx], not (ready who from)]
  , [BadOrder         | Redeem order <- [action tx], not (fits order)]
  ]
  where
    repeats xs = length (nub xs) /= length xs

    paysRight (Buy _ _ _)        = leaving tx >= fee tx
    paysRight (Call _ _ _)       = leaving tx >= fee tx
    paysRight (Collect who from) = leaving tx == fee tx - amountHeld who from l
    paysRight (Redeem _)         = leaving tx == 0
    paysRight _                  = leaving tx == fee tx

    ready who from = height l >= opens from && amountHeld who from l >= fee tx && amountHeld who from l > 0

    fits order = agreed o order
      && orderFor order == genesis (net o)
      && height l <= orderLast order && orderLast order <= height l + 10
      && Map.notMember (orderFrom order, orderNo order) (used l)
      && isJust (redeem order (fee tx) l)

-- | What the proof in a transaction has to show.
claim :: Ledger -> Tx -> Statement
claim l tx = Statement (coins l) (markers tx) (outputs tx) (leaving tx) tx {proof = "", signatures = []}

-- | Whose signature an action needs.
signers :: Action -> [Key]
signers a = case a of
  List seller' _     -> [seller']
  Send _ from _ _    -> [from]
  Present _ who _    -> [who]
  Fulfil who _       -> [who]
  Cancel who _       -> [who]
  Refund _ who _     -> [who]
  Collect who _      -> [who]
  Call who _ _       -> [who]
  _                  -> []
```

What happens next depends on whether its action can be completed. If someone buys the last plate a moment earlier, the buyer's payment is held for them to collect, and only the fee is gone.

```haskell
-- | Carries out a transaction that is not refused. If its action cannot be
-- completed, only the fee is taken, and the rest is held for the payer.
apply :: Outside -> Ledger -> Tx -> Ledger
apply o l tx = case act o payment (fee tx) (action tx) paid of
  Just done -> done
  Nothing   -> hold (back tx) Repaid payment paid
  where
    payment = leaving tx - fee tx
    paid = l
      { spent = foldr Set.insert (spent l) (markers tx)
      , coins = foldr Set.insert (coins l) (outputs tx)
      , pool  = pool l - leaving tx
      , fees  = fees l + fee tx
      }

act :: Outside -> Amount -> Amount -> Action -> Ledger -> Maybe Ledger
act o payment cost a l = case a of
  Transfer -> Just l

  List who new' -> do
    guard (proper (net o) (height l) new')
    Just (putGoods (toInteger (Map.size (goods l))) (Goods who new' 0 0 0) l)

  Buy g who n -> do
    x <- Map.lookup g (goods l)
    guard (n > 0 && height l <= expiresAt (listing x))
    guard (sold x + n <= maxUnits (listing x))
    guard (payment == n * price (listing x))
    Just . hold (seller x) (Sales g) (n * upfront (listing x))
         . give g who n
         . putGoods g x {sold = sold x + n} $ l

  Send g from to n -> give g to n <$> takeFrom g from n l

  Present g who n -> do
    x <- Map.lookup g (goods l)
    guard (height l <= expiresAt (listing x))
    l' <- takeFrom g who n l
    Just l' { orders = Map.insert (nextOrder l) (Presented g who n (height l)) (orders l)
            , nextOrder = nextOrder l + 1 }

  Fulfil who i -> do
    p <- Map.lookup i (orders l)
    x <- Map.lookup (item p) (goods l)
    guard (who == seller x)
    Just (handOver (item p) x (count p) 0 l {orders = Map.delete i (orders l)})

  Cancel who i -> do
    p <- Map.lookup i (orders l)
    x <- Map.lookup (item p) (goods l)
    guard (who == seller x || who == holder p && height l >= since p + 30)
    Just (give (item p) (holder p) (count p) l {orders = Map.delete i (orders l)})

  Redeem order -> redeem order cost l

  Refund g who n -> do
    x <- Map.lookup g (goods l)
    guard (height l > expiresAt (listing x))
    l' <- takeFrom g who n l
    Just . hold who Repaid (n * backing (listing x))
         . putGoods g x {refunded = refunded x + n} $ l'

  Collect who from -> Just l {held = Map.delete (who, from) (held l)}

  Deploy program -> do
    guard (Bytes.length program <= 1048576)
    Just l {contracts = Map.insert (toInteger (Map.size (contracts l))) (Contract program "" 0) (contracts l)}

  Call who c message -> call o 0 (Person who) c payment message l

-- | The seller hands over the goods: the units are burned, and the IANI locked
-- behind them is held for the seller, less any fee taken from it.
handOver :: GoodsId -> Goods -> Units -> Amount -> Ledger -> Ledger
handOver g x n cost =
  hold (seller x) (Sales g) (n * backing (listing x) - cost)
    . putGoods g x {handedOver = handedOver x + n}

-- | One scan: the holder signed the order, and the fee comes out of what is locked.
redeem :: Order -> Amount -> Ledger -> Maybe Ledger
redeem order cost l = do
  x <- Map.lookup (orderItem order) (goods l)
  guard (orderTo order == seller x && height l <= expiresAt (listing x))
  guard (cost <= orderSize order * backing (listing x))
  l' <- takeFrom (orderItem order) (orderFrom order) (orderSize order) l
  Just (handOver (orderItem order) x (orderSize order) cost
    l' {used = Map.insert (orderFrom order, orderNo order) (orderLast order) (used l')})
```

The small functions `hold`, `give`, `takeFrom` and `putGoods` add to or take from one entry of the ledger. `takeFrom` gives `Nothing` when there is not enough.

#### 7.5.6 Smart Contracts

Contracts are written in Rust and compiled to RISC-V machine code, which runs in PolkaVM. To the ledger, a contract is a function. It is given a message and its own saved state, and returns its new state and a list of things it asks for:

```haskell
data Caller = Person Key | Program ContractId
  deriving (Eq, Ord, Show)

-- | Everything a contract is told. It can see nothing else.
data Input = Input
  { caller   :: Caller
  , attached :: Amount      -- IANI sent with the call
  , message  :: Message
  , now      :: Height
  , balance  :: Amount      -- its own IANI, with what was attached
  } deriving (Eq, Ord, Show)

-- | Everything a contract can ask for.
data Effect
  = Pay Key Amount                    -- held until the key's owner collects it
  | Ask ContractId Amount Message     -- call another contract
  deriving (Eq, Ord, Show)

-- | Runs a contract, saves its new state, and only then does what it asked.
-- If any part fails, all of it does.
call :: Outside -> Integer -> Caller -> ContractId -> Amount -> Message -> Ledger -> Maybe Ledger
call o depth who c amount msg l = do
  guard (depth < 1024)
  k <- Map.lookup c (contracts l)
  let total = funds k + amount
  (store', effects) <- execute o (code k) (Input who amount msg (height l) total) (store k)
  let saved = l {contracts = Map.insert c k {store = store', funds = total} (contracts l)}
  foldM (perform o depth c) saved effects

perform :: Outside -> Integer -> ContractId -> Ledger -> Effect -> Maybe Ledger
perform o depth c l effect = case effect of
  Pay who n    -> hold who (Paid c) n <$> withdraw n
  Ask to n msg -> withdraw n >>= call o (depth + 1) (Program c) to n msg
  where
    withdraw n = do
      k <- Map.lookup c (contracts l)
      guard (0 <= n && n <= funds k)
      Just l {contracts = Map.insert c k {funds = funds k - n} (contracts l)}
```

Four things follow from this shape:

- **A contract cannot be interrupted.** Its new state is saved before anything it asked for is done, so nobody can call back into it halfway through.
- **It touches only its own.** It sees what is in `Input` and nothing else, and it can pay out only what it holds.
- **It is all or nothing.** If one call in a chain of calls fails, all of them are undone.
- **It gives the same answer everywhere.** The machine it runs in has no floating point, clock, randomness, files, network or threads.

`execute` stops with `Nothing` when the gas runs out.

#### 7.5.7 Blocks and Difficulty

```haskell
subsidy :: Height -> Amount
subsidy h
  | h == 0 = 0
  | h <= 43200 = scheduled * h `div` 43200
  | otherwise = scheduled
  where
    scheduled = 250 * 100000000 `div` 2 ^ ((h - 1) `div` 2000000)

-- ...

-- | Before the first block there is nothing, not even one coin.
empty :: Ledger
empty = Ledger 0 Set.empty Set.empty 0 Map.empty Map.empty Map.empty Map.empty 0 Map.empty Map.empty 0

-- | A block is valid when every transaction in it is, one after another.
block :: Outside -> Key -> [Tx] -> Ledger -> Maybe Ledger
block o miner txs l = do
  guard (sum (map (weight o) txs) <= 4194304)
  close miner <$> foldM step (open l) txs
  where step l' tx = apply o l' tx <$ guard (null (refusals o l' tx))

open :: Ledger -> Ledger
open l = l {height = h, used = Map.filter (>= h) (used l)}
  where h = height l + 1

close :: Key -> Ledger -> Ledger
close miner l = hold miner (Mined (height l)) (subsidy (height l) + fees l) l {fees = 0}
```

For the block after one at height `h` with time `t`, where block 1 has target `T1` and time `t1`, all times in seconds:

```text
target = T1 * 2 ^ ((t - t1 - 120 * (h - 1)) / 43200)
work   = floor(2^256 / (target + 1))
```

The power of two is worked out in whole numbers, with the polynomial of Bitcoin Cash's `aserti3-2d`. The target never passes the easiest one the network allows. A block counts when `RandomX(key, header, nonce)` is at most its target, and the chain with the largest sum of `work` is the one to follow.

#### 7.5.8 Laws

These hold after every block, whatever anyone sends:

```haskell
laws :: [(String, Ledger -> Bool)]
laws =
  [ ("supply",  \l -> supply l == sum (map subsidy [1 .. height l]))
  , ("debts",   \l -> pool l >= 0 && all (> 0) (held l) && all (> 0) (units l)
                        && all ((>= 0) . funds) (contracts l))
  , ("backing", \l -> and [unitsOf g l == outstanding x | (g, x) <- Map.toList (goods l)])
  , ("limit",   \l -> and [sold x <= maxUnits (listing x) | x <- Map.elems (goods l)])
  , ("half",    \l -> and [2 * upfront (listing x) <= price (listing x) | x <- Map.elems (goods l)])
  , ("exit",    \l -> and [isJust (refundOf g who n l) | ((g, who), n) <- Map.toList (units l), ended g l])
  ]
  where
    unitsOf g l = sum [n | ((g', _), n) <- Map.toList (units l), g' == g]
                    + sum [count p | p <- Map.elems (orders l), item p == g]
    ended g l = or [height l > expiresAt (listing x) | x <- maybeToList (Map.lookup g (goods l))]
    refundOf g who n l = act nowhere 0 0 (Refund g who n) l
    nowhere = error "a refund depends on nothing outside the ledger"
```

These hold for every single transaction:

```haskell
steps :: [(String, Ledger -> Tx -> Ledger -> Bool)]
steps =
  [ ("forever",  \a _ b  -> coins a `Set.isSubsetOf` coins b && spent a `Set.isSubsetOf` spent b)
  , ("spending", \a tx b -> Set.size (spent b) == Set.size (spent a) + length (markers tx))
  , ("supply",   \a _ b  -> supply a == supply b)
  , ("terms",    \a _ b  -> and [(seller <$> y) == Just (seller x) && (listing <$> y) == Just (listing x)
                                 | (g, x) <- Map.toList (goods a), let y = Map.lookup g (goods b)])
  , ("consent",  \a tx b -> and [who `elem` signers (action tx) || byOrder who tx
                                 | ((g, who), n) <- Map.toList (units a), Map.findWithDefault 0 (g, who) (units b) < n])
  , ("timing",   \a tx b -> and [height a > expiresAt (listing x)
                                 | (g, x) <- Map.toList (goods a), (refunded <$> Map.lookup g (goods b)) > Just (refunded x)]
                          && and [who == seller x || height a >= since p + 30
                                 | Cancel who i <- [action tx], Map.notMember i (orders b)
                                 , p <- maybeToList (Map.lookup i (orders a)), x <- maybeToList (Map.lookup (item p) (goods a))])
  ]
  where
    byOrder who tx = case action tx of
      Redeem order -> orderFrom order == who
      _            -> False
```

In words:

| Law | What it promises |
|---|---|
| `supply` | IANI comes only from block rewards. None is made or lost anywhere else |
| `debts` | Nobody, no contract and not even the private pool can go below zero |
| `backing` | Every unit of a goods token that exists has its IANI locked behind it |
| `limit`, `half` | A seller cannot sell more than was listed, or take more than half at sale |
| `exit` | Once a listing ends, everyone who holds a unit can take the locked IANI back |
| `forever`, `spending` | A coin or a marker is never erased, and every spend leaves its marker |
| `terms` | A listing's seller and terms never change |
| `consent` | Nobody's goods tokens move without their signature |
| `timing` | No refund before a listing ends, and no way to withdraw before the seller has had 30 blocks |

**Why `supply` holds.** Take any transaction. Let `F` be its fee, `L` what leaves the pool, `P = L - F` its payment, `n` the units, `u` the upfront part of the price and `b` the locked part. Each row adds up to zero:

| Transaction | Pool | Held | Locked | Contracts | Fees |
|---|---|---|---|---|---|
| Transfer, list, send, present, cancel, deploy | `-F` | | | | `+F` |
| Buy, where `P = n(u + b)` | `-F - P` | `+nu` | `+nb` | | `+F` |
| Fulfil | `-F` | `+nb` | `-nb` | | `+F` |
| Redeem in one scan | | `+nb - F` | `-nb` | | `+F` |
| Refund | `-F` | `+nb` | `-nb` | | `+F` |
| Collect an amount `a` | `+a - F` | `-a` | | | `+F` |
| Call, paying out `x` | `-F - P` | `+x` | | `+P - x` | `+F` |
| Anything that could not be completed | `-F - P` | `+P` | | | `+F` |

Ending a block moves the fees to what is held for the miner and adds the block's new coins, and nothing else. The ledger starts empty. So after every block, the total is exactly the sum of the rewards so far.

**What this rests on.** The table counts what is public. The coins inside the pool add up to `pool` as well, because the statement in 7.5.3 balances. That part is only as good as the proofs. If the proof system were broken, someone could make coins inside the pool unseen, but `debts` still caps what could ever come out at what went in.

#### 7.5.9 Proof Systems

Two proof systems are used, each where it fits:

| | Coins | Apps |
|---|---|---|
| Proof system | Halo 2, as in Zcash's Orchard | Groth16, on the curve BLS12-381 |
| Setup | None, so there is no secret to leak | A ceremony for every app's circuit |
| Size of a proof | 2,720 bytes, plus 2,272 for each action | 192 bytes, whatever is proved |
| If it fails | Coins could be made unseen, for everyone | One app's own funds are at risk |

Groth16 proofs are the smallest in wide use, and quick to check. They come at a price: someone has to run a setup for each circuit, and anyone who kept its secret could prove things that are false. With at least one honest person in the ceremony, no such secret survives. On a private network, a bad setup for the coin itself could not be seen from outside, so IANI's coins do not take that risk. An app can, because a contract can never pay out more than was put into it.

A contract checks a Groth16 proof `(A, B, C)` for public inputs `x1 ... xn` with one built-in function. It accepts when

```text
e(A, B) = e(alpha, beta) * e(K0 + x1*K1 + ... + xn*Kn, gamma) * e(C, delta)
```

where `alpha`, `beta`, `gamma`, `delta` and `K0 ... Kn` are the app's verifying key. The function also refuses:

- A point that is not on the curve, or not in the right subgroup
- An input that is not below the size of the field
- A key whose `delta` is the same as its `gamma`, or is the curve's generator, which is the mark of a setup that was never finished

Anyone can turn one valid Groth16 proof into another that says the same thing. So an app remembers a marker from the public inputs and never the proof itself, and the inputs name the transaction the proof is for.

## 8. Future Development

### 8.1 Features

- **Layer 2 Scaling Solutions**
  - State channels for high-frequency trading and small, frequent payments
  - Cultural asset channels
  - Rollups
- **Decentralized Web**
  - Private apps built with Sovereignty, with IANI as the money
  - Apps and public files kept by many independent hosts
  - Sign-in with a key the person holds, in place of an account a company holds
- **Culture and Commerce**
  - Art, music and crafts as NFTs, with private proofs
  - Common formats for tickets and collectibles
  - Agreements that release payment when work is accepted

### 8.2 Research Areas

- **Scaling solutions:** optimistic rollups, zero-knowledge proofs, adaptive block size, parallel processing
- **Privacy enhancements:** ring signatures, confidential transactions, zero-knowledge identity, private smart contracts, hiding how goods tokens move, smaller and faster proofs
- **Contracts:** how smart contracts work with private coins
- **Preservation:** keeping cultural works available for the long term

## 9. Conclusion

### 9.1 Summary of Innovation

IANI represents a groundbreaking approach to blockchain technology that uniquely combines:

- Technical innovation through accessible mining, private payments, redeemable goods and cultural preservation mechanisms
- Economic empowerment via self-custody and financial inclusion features
- Cultural heritage preservation using blockchain technology
- Sustainable development through balanced incentives and community participation

### 9.2 Vision for the Digital Future

As IANI evolves, it will serve as:

- A catalyst for digital transformation in communities everywhere
- A guardian of cultural heritage in the digital age
- An engine for economic growth and financial inclusion
- A model for blockchain innovation

### 9.3 Call to Action

The success of IANI depends on active participation from:

- Developers and technologists to build and enhance the platform
- Cultural institutions to preserve and digitize heritage
- Miners and node operators to maintain network integrity
- Schools, youth groups and community centres to run nodes and teach the skills behind them
- Community members to engage with and govern the platform
- Businesses to build innovative applications and services

Together, we can build a blockchain infrastructure that not only serves the needs of the people who use it but also leads in blockchain innovation while preserving their rich cultural heritage for future generations.

The test of sovereignty is not whether the network can make its founders wealthy. It is whether people can use it, verify it, build on it and continue operating it when its creators are no longer present.

**Accessible to the world. Governed by no single owner.**

## References

**Technical Foundations**

- Chaum, D. (1983). "Blind Signatures for Untraceable Payments." Advances in Cryptology
- Nakamoto, S. (2008). "Bitcoin: A Peer-to-Peer Electronic Cash System"
- Szabo, N. (1998). "Bit Gold." Personal Blog
- E-gold, Ltd. (1996). "Electronic Currency System"

**Technical Standards**

- Bitcoin Core Development Team. "Bitcoin Core GitHub Repository"
- Ethereum Foundation. "Ethereum Yellow Paper: A Formal Specification of Ethereum"
- RandomX. https://github.com/tevador/RandomX
- id Software (1997). "DOOM Source Code." https://github.com/id-Software/DOOM/tree/master
- doomgeneric. https://github.com/ozkl/doomgeneric
- ASERT difficulty algorithm. https://reference.cash/protocol/forks/2020-11-15-asert
- Zcash Protocol Specification. https://zips.z.cash/protocol/protocol.pdf
- Groth, J. (2016). "On the Size of Pairing-Based Non-interactive Arguments." https://eprint.iacr.org/2016/260
- Knispel, A. et al. (2024). "Formal Specification of the Cardano Blockchain Ledger, Mechanized in Agda." https://doi.org/10.4230/OASIcs.FMBC.2024.2
- PolkaVM, a virtual machine based on RISC-V. https://github.com/paritytech/polkavm

**Cultural Preservation**

- UNESCO (2003). "Convention for the Safeguarding of the Intangible Cultural Heritage"

## Appendix

### A. Technical Diagrams

#### A.1 Network Architecture

```text
     [Miner]              [Miner]              [Miner]
        |                    |                    |
   [Full Node] <------> [Full Node] <------> [Full Node]
        |                    |                    |
        +--------------------+--------------------+
                             |
            [ IANI: blocks, private coins, goods ]
                             |
        +--------------------+--------------------+
        |                    |                    |
     [Wallet]       [Seller's Counter]     [Cultural Records]
        |                    |                    |
        +--------------------+--------------------+
                             |
          [ Apps and contracts, with Sovereignty ]
```

#### A.2 Block Structure Diagram

```text
+------------------------------+
|         Block Header         |
|------------------------------|
| - Previous Block Hash        |
| - Height                     |
| - State Root                 |
| - Merkle Root                |
| - Digest                     |
|     Miner Reward             |
|     Seal (Nonce)             |
+------------------------------+
|          Block Body          |
|------------------------------|
| - Timestamp                  |
| - Transactions               |
|     Private Payments         |
|     Goods Token Actions      |
|     Cultural Records         |
|     Contract Actions         |
+------------------------------+
```

### B. Goods Token Protocol

#### B.1 Listing

```cpp
struct Listing {
    string    symbol;            // 1 to 12 letters or digits, never "IANI"
    string    redeemsFor;        // what one unit gets you, up to 96 bytes
    uint128_t price;             // per unit
    uint16_t  upfrontShare;      // paid to the seller at sale, 50% at most
    uint64_t  maxUnits;
    uint64_t  expiresAt;         // last block to buy or present a unit
};

struct Goods {
    Account   seller;            // a public key for the shop
    Listing   listing;           // never changes
    uint64_t  sold;
    uint64_t  redeemed;          // handed over and burned
    uint64_t  refunded;          // expired, repaid and burned
    uint128_t locked;            // IANI held for every unit still out
};
```

Symbols are not unique. A token is identified by its number and its seller.

#### B.2 Life of a Token

```text
LIST ----> BUY ----> PRESENT ----> FULFIL
                 |        |           token burned, locked IANI to the seller
                 |        |
                 |        +------> CANCEL
                 |                    token returns to the holder
                 |
                 +---------------> REFUND, after the offer ends
                                      token burned, locked IANI to the holder
                 |
                 +---------------> REDEEM, in one scan
                                      token burned, locked IANI to the seller, less the fee
```

### C. Cultural Records

How a cultural work is recorded and checked.

#### C.1 Cultural Data Structure

```cpp
struct CulturalRecord {
    string   workType;       // music, art, dance and so on
    string   description;
    string   origin;         // optional, in the community's own words
    uint256  fingerprint;    // hash of the work itself
    Account  registeredBy;
    uint64_t height;         // the block that dates it
};
```

#### C.2 Verification

```cpp
bool VerifyRecord(const Bytes& work, const CulturalRecord& record) {
    // The same file always gives the same fingerprint
    return Hash(work) == record.fingerprint;
}
```

This shows that the work is unchanged since that block. Who made it is a separate question, answered by the people and institutions who vouch for it.
