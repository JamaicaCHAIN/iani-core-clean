//! Runs random blocks through the node's runtime and writes down the blocks
//! and everything in storage after each one. The explorer in `explorer/`
//! replays the blocks alone and must end with the same bytes.
//!
//!     cargo run --release -p iani-runtime --example block_trace [first seed] [runs]

use std::io::{self, BufWriter, Write};

use codec::Encode;
use frame_support::{dispatch::GetDispatchInfo, storage::storage_prefix};
use iani_rules::{
    goods::{Listing, Order},
    ledger::Params,
};
use iani_runtime::{
    AccountId, Executive, Goods, Hash, Header, Mining, Runtime, RuntimeCall, RuntimeGenesisConfig,
    SignedPayload, System, TransactionPayment, TxExtension, UncheckedExtrinsic,
};
use pallet_iani_goods::Call as G;
use sp_consensus_pow::POW_ENGINE_ID;
use sp_core::{crypto::Pair as _, ecdsa, ed25519, sr25519, U256};
use sp_runtime::{
    generic::Era, traits::Header as _, traits::IdentifyAccount, BuildStorage, Digest, DigestItem,
    MultiAddress, MultiSignature, MultiSigner,
};

/// Short waits, so that a run of 60 blocks gets past all of them.
const P: Params = Params {
    maturity: 3,
    redemption_window: 5,
};
const BLOCKS: u32 = 60;

/// One of each kind of key the node accepts, and one spare.
enum Key {
    Ed(Box<ed25519::Pair>),
    Sr(sr25519::Pair),
    Ecdsa(ecdsa::Pair),
}

impl Key {
    fn id(&self) -> AccountId {
        match self {
            Key::Ed(k) => MultiSigner::from(k.public()),
            Key::Sr(k) => MultiSigner::from(k.public()),
            Key::Ecdsa(k) => MultiSigner::from(k.public()),
        }
        .into_account()
    }

    fn sign(&self, bytes: &[u8]) -> MultiSignature {
        match self {
            Key::Ed(k) => k.sign(bytes).into(),
            Key::Sr(k) => k.sign(bytes).into(),
            Key::Ecdsa(k) => k.sign(bytes).into(),
        }
    }
}

fn people() -> [Key; 4] {
    [
        Key::Ed(Box::new(ed25519::Pair::from_seed(&[1; 32]))),
        Key::Sr(sr25519::Pair::from_seed(&[2; 32])),
        Key::Ecdsa(ecdsa::Pair::from_seed(&[3; 32])),
        Key::Ed(Box::new(ed25519::Pair::from_seed(&[4; 32]))),
    ]
}

/// Small xorshift, so a failure replays from its seed.
struct Dice(u64);

impl Dice {
    fn roll(&mut self, sides: u64) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        // The high bits, because the low ones of an xorshift are weaker.
        (self.0 >> 16) % sides
    }
}

fn genesis() -> sp_io::TestExternalities {
    let mut genesis = RuntimeGenesisConfig::default();
    genesis.mining.rules = pallet_iani_mining::Rules {
        spacing: 10,
        half_life: 600,
        first_target: U256::MAX >> 8,
        maturity: P.maturity as u32,
    };
    genesis.goods.redemption_window = P.redemption_window;
    genesis.build_storage().unwrap().into()
}

fn sign(from: &Key, call: RuntimeCall, nonce: u32, tip: u128, height: u32) -> UncheckedExtrinsic {
    // Born in the block before, so its hash is known.
    let era = if nonce % 2 == 0 {
        Era::Immortal
    } else {
        Era::mortal(64, u64::from(height) - 1)
    };
    let extension = extension(era, nonce, tip);
    let payload = SignedPayload::new(call.clone(), extension.clone()).unwrap();
    let signature = payload.using_encoded(|bytes| from.sign(bytes));
    UncheckedExtrinsic::new_signed(call, MultiAddress::Id(from.id()), signature, extension)
}

fn extension(era: Era, nonce: u32, tip: u128) -> TxExtension {
    (
        frame_system::AuthorizeCall::new(),
        frame_system::CheckNonZeroSender::new(),
        frame_system::CheckSpecVersion::new(),
        frame_system::CheckTxVersion::new(),
        frame_system::CheckGenesis::new(),
        frame_system::CheckEra::from(era),
        frame_system::CheckNonce::from(nonce),
        frame_system::CheckWeight::new(),
        pallet_transaction_payment::ChargeTransactionPayment::from(tip),
    )
}

/// An order to redeem in one step, always with a good signature, because the
/// explorer does not check those. Sometimes one that was made before.
fn random_order(
    dice: &mut Dice,
    people: &[Key],
    height: u32,
    made: &mut Vec<Order<AccountId>>,
) -> UncheckedExtrinsic {
    let held: Vec<_> = pallet_iani_goods::Holdings::<Runtime>::iter().collect();
    let order = if dice.roll(4) == 0 && !made.is_empty() {
        let recent = dice.roll(made.len().min(4) as u64) as usize;
        made[made.len() - 1 - recent].clone()
    } else {
        let (goods, holder, units) = if dice.roll(8) > 0 && !held.is_empty() {
            let (goods, who, n) = held[dice.roll(held.len() as u64) as usize].clone();
            // Now and then one more than they have, or none.
            (goods, who, dice.roll(n + 2))
        } else {
            let who = people[dice.roll(4) as usize].id();
            (dice.roll(8), who, 1 + dice.roll(3))
        };
        let seller = match pallet_iani_goods::Goods::<Runtime>::get(goods) {
            Some(g) if dice.roll(8) > 0 => g.issuer,
            _ => people[dice.roll(4) as usize].id(),
        };
        Order {
            goods,
            units,
            holder,
            seller,
            number: dice.roll(3),
            // From one block too late to one block too long.
            last_block: u64::from(height) - 1 + dice.roll(13),
        }
    };
    made.push(order.clone());
    let genesis = System::block_hash(0);
    let signature = people
        .iter()
        .find(|p| p.id() == order.holder)
        .map(|p| p.sign(&order.message(genesis.as_ref())))
        .expect("only these people hold units");
    // Whoever sends it can fill these in as they like. None of them counts.
    let era = if dice.roll(2) == 0 {
        Era::Immortal
    } else {
        Era::mortal(64, u64::from(height) - 1)
    };
    let extension = extension(era, dice.roll(100) as u32, u128::from(dice.roll(100_000)));
    UncheckedExtrinsic::new_transaction(
        RuntimeCall::Goods(G::redeem { order, signature }),
        extension,
    )
}

/// Usually something that could work, since blind guesses nearly always fail.
fn random_call(dice: &mut Dice, people: &[Key], height: u32) -> (usize, RuntimeCall) {
    let mut from = dice.roll(4) as usize;
    let to = people[dice.roll(4) as usize].id();
    // Now and then the chain's own accounts, or nobody.
    let dest = match dice.roll(24) {
        0 => MultiAddress::Id(Goods::escrow()),
        1 => MultiAddress::Id(Mining::pot()),
        2 => MultiAddress::Id([99; 32].into()),
        3 => MultiAddress::Raw(b"nobody".to_vec()),
        4 => MultiAddress::Index(()),
        5 => MultiAddress::Address32([9; 32]),
        6 => MultiAddress::Address20([9; 20]),
        _ => MultiAddress::Id(to.clone()),
    };
    let free = frame_system::Account::<Runtime>::get(people[from].id())
        .data
        .free;
    let next = pallet_iani_goods::NextGoods::<Runtime>::get();
    let mut goods = next.saturating_sub(dice.roll(5));
    let mut units = dice.roll(5);
    let mut redemption =
        pallet_iani_goods::NextRedemption::<Runtime>::get().saturating_sub(dice.roll(4));
    let kind = dice.roll(20);
    let position = |who: &AccountId| people.iter().position(|p| p.id() == *who).unwrap_or(0);
    if dice.roll(5) > 0 {
        let held: Vec<_> = pallet_iani_goods::Holdings::<Runtime>::iter().collect();
        if matches!(kind, 9..=12 | 17 | 18) && !held.is_empty() {
            let (id, who, n) = &held[dice.roll(held.len() as u64) as usize];
            (goods, from, units) = (*id, position(who), 1 + dice.roll(n + 1));
        }
        let open: Vec<_> = pallet_iani_goods::Redemptions::<Runtime>::iter().collect();
        if matches!(kind, 13..=16) && !open.is_empty() {
            let (id, r) = &open[dice.roll(open.len() as u64) as usize];
            redemption = *id;
            let seller = pallet_iani_goods::Goods::<Runtime>::get(r.goods)
                .unwrap()
                .issuer;
            from = position(if kind == 16 && dice.roll(3) > 0 {
                &r.holder
            } else {
                &seller
            });
        }
    }
    let amount = match dice.roll(8) {
        0 => 0,
        1 => free,
        2 => u128::MAX,
        _ => u128::from(dice.roll(3_000_000)),
    };
    let pay = |call| RuntimeCall::Balances(call);
    let call = match kind {
        0 | 1 => pay(pallet_balances::Call::transfer_allow_death {
            dest,
            value: amount,
        }),
        2 | 3 => pay(pallet_balances::Call::transfer_keep_alive {
            dest,
            value: amount,
        }),
        4 => pay(pallet_balances::Call::transfer_all {
            dest,
            keep_alive: dice.roll(2) == 0,
        }),
        5 | 6 => RuntimeCall::Goods(G::list {
            listing: Listing {
                symbol: [&b"JERK"[..], b"IANI", b"JMC", b"low"][dice.roll(4) as usize].to_vec(),
                redeems_for: description(dice),
                price: 1 + u128::from(dice.roll(500_000)),
                upfront_bps: dice.roll(5_300) as u16,
                max_units: dice.roll(12),
                expires_at: u64::from(height) + dice.roll(25),
            },
        }),
        7 | 8 | 19 => RuntimeCall::Goods(G::buy { goods, units }),
        9 => RuntimeCall::Goods(G::send { goods, to, units }),
        10..=12 => RuntimeCall::Goods(G::present { goods, units }),
        13..=15 => RuntimeCall::Goods(G::fulfil { redemption }),
        16 => RuntimeCall::Goods(G::cancel { redemption }),
        17 => RuntimeCall::Goods(G::refund { goods, units }),
        // People may not make this call. Its price depends on its length.
        _ => RuntimeCall::System(frame_system::Call::remark {
            remark: vec![1; dice.roll(50) as usize],
        }),
    };
    (from, call)
}

/// The amount, if this is a payment with one.
fn payment(call: &mut RuntimeCall) -> Option<&mut u128> {
    match call {
        RuntimeCall::Balances(
            pallet_balances::Call::transfer_allow_death { value, .. }
            | pallet_balances::Call::transfer_keep_alive { value, .. },
        ) => Some(value),
        _ => None,
    }
}

/// Text of every length that matters, and bytes that are nearly text.
fn description(dice: &mut Dice) -> Vec<u8> {
    let length = [0, 1, 38, 63, 64, 96, 97][dice.roll(7) as usize];
    let mut text = vec![b'x'; length];
    let piece: &[u8] = [
        &b"plain"[..],
        "é".as_bytes(),
        "€".as_bytes(),
        "🍗".as_bytes(),
        b"\xc1\xbf",         // Two bytes for what fits in one.
        b"\xe0\x9f\xbf",     // Three for what fits in two.
        b"\xed\xa0\x80",     // Half of a pair, only for UTF-16.
        b"\xf4\x90\x80\x80", // Past the last character.
        b"\xe2\x82",         // Cut short.
        b"\x80",             // The middle of nothing.
    ][dice.roll(10) as usize];
    if dice.roll(2) == 0 && piece.len() <= length {
        text[length - piece.len()..].copy_from_slice(piece);
    }
    text
}

/// Every record under the pallets the explorer works out.
fn write_storage(out: &mut impl Write) -> io::Result<()> {
    let places: [(&[u8], &[u8]); 12] = [
        (b"System", b"Account"),
        (b"System", b"LastRuntimeUpgrade"),
        (b"Balances", b"TotalIssuance"),
        (b"Mining", b"NetworkRules"),
        (b"Mining", b"Immature"),
        (b"Goods", b"RedemptionWindow"),
        (b"Goods", b"Goods"),
        (b"Goods", b"Holdings"),
        (b"Goods", b"Redemptions"),
        (b"Goods", b"NextGoods"),
        (b"Goods", b"NextRedemption"),
        (b"Goods", b"UsedOrders"),
    ];
    for (pallet, item) in places {
        let prefix = storage_prefix(pallet, item);
        let mut key = prefix.to_vec();
        loop {
            if let Some(value) = sp_io::storage::get(&key) {
                writeln!(out, "record {} {}", hex(&key), hex(&value))?;
            }
            match sp_io::storage::next_key(&key) {
                Some(next) if next.starts_with(&prefix) => key = next,
                _ => break,
            }
        }
    }
    writeln!(out, "end")
}

fn hex(bytes: &[u8]) -> String {
    sp_core::bytes::to_hex(bytes, false)
}

fn main() -> io::Result<()> {
    let mut args = std::env::args()
        .skip(1)
        .map(|a| a.parse::<u64>().expect("seeds and runs are whole numbers"));
    let first = args.next().unwrap_or(1);
    let runs = args.next().unwrap_or(100);
    let mut out = BufWriter::new(io::stdout().lock());

    for seed in first..first + runs {
        let mut dice = Dice(seed.wrapping_mul(0x9e37_79b9_7f4a_7c15) | 1);
        let people = people();
        let mut made = Vec::new();
        writeln!(out, "network {seed}")?;
        genesis().execute_with(|| -> io::Result<()> {
            write_storage(&mut out)?;
            for height in 1..=BLOCKS {
                let miner = people[dice.roll(4) as usize].id();
                let digest = Digest {
                    logs: vec![DigestItem::PreRuntime(POW_ENGINE_ID, miner.encode())],
                };
                writeln!(out, "block {}", hex(&digest.logs[0].encode()))?;
                Executive::initialize_block(&Header::new(
                    height,
                    Hash::zero(),
                    Hash::zero(),
                    System::block_hash(height - 1),
                    digest,
                ));
                let now = 1_800_000_000_000 + u64::from(height) * 10_000;
                let time = UncheckedExtrinsic::new_bare(RuntimeCall::Timestamp(
                    pallet_timestamp::Call::set { now },
                ));
                let mut offered = vec![time];
                for _ in 0..=dice.roll(18) {
                    if let Some(xt) = offered.pop() {
                        let bytes = xt.encode();
                        let before = pallet_iani_mining::Fees::<Runtime>::get();
                        // One that cannot pay, for example, is kept out.
                        match Executive::apply_extrinsic(xt) {
                            Ok(outcome) => {
                                let fee = pallet_iani_mining::Fees::<Runtime>::get() - before;
                                let ok = outcome.is_ok();
                                writeln!(out, "tx {} {fee} {}", hex(&bytes), u8::from(ok))?;
                            }
                            Err(_) => writeln!(out, "kept-out {}", hex(&bytes))?,
                        }
                    }
                    if dice.roll(6) == 0 {
                        offered.push(random_order(&mut dice, &people, height, &mut made));
                        continue;
                    }
                    let (from, mut call) = random_call(&mut dice, &people, height);
                    let nonce = System::account_nonce(people[from].id());
                    let mut tip = [0, 0, 0, 1, 70_000][dice.roll(5) as usize];
                    let free = frame_system::Account::<Runtime>::get(people[from].id())
                        .data
                        .free;
                    let short = u128::from(dice.roll(2));
                    // What is left after the fee, in a transaction this long.
                    let left = |call: &RuntimeCall, tip| {
                        let xt = sign(&people[from], call.clone(), nonce, tip, height);
                        let len = xt.encoded_size() as u32;
                        let fee = TransactionPayment::compute_fee(len, &xt.get_dispatch_info(), 0);
                        free.saturating_sub(fee + short)
                    };
                    // Now and then a tip or payment that takes the last of
                    // someone's IANI, or leaves one unit.
                    match dice.roll(12) {
                        0 => tip = left(&call, free),
                        1..=3 => {
                            tip = 0;
                            if let Some(value) = payment(&mut call) {
                                *value = free;
                                let rest = left(&call, 0);
                                *payment(&mut call).unwrap() = rest;
                            }
                        }
                        _ => {}
                    }
                    offered.push(sign(&people[from], call, nonce, tip, height));
                }
                Executive::finalize_block();
                write_storage(&mut out)?;
            }
            Ok(())
        })?;
    }
    writeln!(out, "done")?;
    out.flush()
}
