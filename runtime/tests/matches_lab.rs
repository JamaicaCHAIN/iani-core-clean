//! Runs the same random transactions through the node's runtime and the lab
//! ledger. Both must accept and refuse the same calls and end every block with
//! the same books.

use codec::Encode;
use frame_support::{assert_noop, traits::fungible::Inspect};
use iani_rules::{
    claim::Claim,
    goods::Listing,
    ledger::{Call, Params, State, Tx},
};
use iani_runtime::{
    AccountId, Balances, Executive, Goods, Hash, Header, Mining, Runtime, RuntimeCall,
    RuntimeGenesisConfig, RuntimeOrigin, SignedPayload, System, TxExtension, UncheckedExtrinsic,
};
use sp_consensus_pow::POW_ENGINE_ID;
use sp_core::{sr25519::Pair, Pair as _, U256};
use sp_runtime::{
    generic::Era,
    traits::{Dispatchable, Header as _},
    BuildStorage, Digest, DigestItem, MultiAddress, MultiSignature,
};

const CHAIN: [u8; 32] = [7; 32];
const P: Params = Params {
    maturity: 3,
    redemption_window: 5,
};

fn network() -> sp_io::TestExternalities {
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

fn person(n: u8) -> Pair {
    Pair::from_seed(&[n; 32])
}

fn id(pair: &Pair) -> AccountId {
    pair.public().into()
}

fn open_block(height: u32, digest: Digest) {
    Executive::initialize_block(&Header::new(
        height,
        Hash::zero(),
        Hash::zero(),
        System::block_hash(height - 1),
        digest,
    ));
    let now = 1_800_000_000_000 + u64::from(height) * 10_000;
    let time = RuntimeCall::Timestamp(pallet_timestamp::Call::set { now });
    Executive::apply_extrinsic(UncheckedExtrinsic::new_bare(time))
        .unwrap()
        .unwrap();
}

fn mined_by(who: &AccountId) -> Digest {
    Digest {
        logs: vec![DigestItem::PreRuntime(POW_ENGINE_ID, who.encode())],
    }
}

fn sign(from: &Pair, call: RuntimeCall) -> UncheckedExtrinsic {
    sign_with(from, call, System::account_nonce(id(from)), 0)
}

fn sign_with(from: &Pair, call: RuntimeCall, nonce: u32, tip: u128) -> UncheckedExtrinsic {
    let extension: TxExtension = (
        frame_system::CheckNonZeroSender::new(),
        frame_system::CheckSpecVersion::new(),
        frame_system::CheckTxVersion::new(),
        frame_system::CheckGenesis::new(),
        frame_system::CheckEra::from(Era::Immortal),
        iani_runtime::CheckCollection(nonce),
        frame_system::CheckWeight::new(),
        pallet_transaction_payment::ChargeTransactionPayment::from(tip),
    );
    let payload = SignedPayload::new(call.clone(), extension.clone()).unwrap();
    let signature = MultiSignature::Sr25519(payload.using_encoded(|bytes| from.sign(bytes)));
    UncheckedExtrinsic::new_signed(call, MultiAddress::Id(id(from)), signature, extension)
}

fn for_node(call: &Call) -> RuntimeCall {
    use pallet_iani_goods::Call as G;
    let call = match call.clone() {
        Call::Transfer { to, amount } => {
            return RuntimeCall::Balances(pallet_balances::Call::transfer_allow_death {
                dest: MultiAddress::Id(to.into()),
                value: amount,
            })
        }
        Call::Collect(claim) => G::collect { claim },
        Call::CreateGoods(listing) => G::list { listing },
        Call::BuyGoods { goods, units } => G::buy { goods, units },
        Call::TransferGoods { goods, to, units } => G::send {
            goods,
            to: to.into(),
            units,
        },
        Call::Present { goods, units } => G::present { goods, units },
        Call::Fulfil { redemption } => G::fulfil { redemption },
        Call::Cancel { redemption } => G::cancel { redemption },
        Call::Refund { goods, units } => G::refund { goods, units },
    };
    RuntimeCall::Goods(call)
}

/// Runs a transaction on both. Returns whether they accepted it.
fn both(lab: &mut State, from: &Pair, call: Call) -> bool {
    let who: [u8; 32] = id(from).into();
    let before = pallet_iani_mining::Fees::<Runtime>::get();
    let result = Executive::apply_extrinsic(sign(from, for_node(&call)));
    let fee = pallet_iani_mining::Fees::<Runtime>::get() - before;
    let Ok(outcome) = result else {
        assert_eq!(fee, 0, "a transaction kept out of the block cost something");
        return false;
    };

    let tx = Tx {
        chain: CHAIN,
        from: who,
        nonce: lab.nonce(&who),
        fee,
        valid_until: u64::MAX,
        call,
    };
    let lab_outcome = lab.apply_tx(&P, &CHAIN, &tx);
    assert_eq!(
        outcome.is_ok(),
        lab_outcome.is_ok(),
        "{:?}: node {outcome:?}, lab {lab_outcome:?}",
        tx.call
    );
    if outcome.is_err() {
        // The one intended difference: the node still charges for this.
        let account = lab.accounts.get_mut(&who).unwrap();
        account.free -= fee;
        account.nonce += 1;
    }
    lab.claims
        .get_mut(&Claim::Reward(lab.height + P.maturity))
        .unwrap()
        .1 += fee;
    outcome.is_ok()
}

fn compare(lab: &State, people: &[Pair]) {
    lab.audit().unwrap();
    assert_eq!(Balances::total_issuance(), lab.issued);
    for who in people.iter().map(id) {
        let key: [u8; 32] = who.clone().into();
        assert_eq!(Balances::balance(&who), lab.free(&key));
        assert_eq!(u64::from(System::account_nonce(&who)), lab.nonce(&key));
        for goods in lab.goods.keys() {
            assert_eq!(
                pallet_iani_goods::Holdings::<Runtime>::get(goods, &who),
                lab.units(*goods, &key)
            );
        }
    }
    assert_eq!(
        pallet_iani_goods::NextGoods::<Runtime>::get(),
        lab.next_goods
    );
    for (goods, expected) in &lab.goods {
        let stored = pallet_iani_goods::Goods::<Runtime>::get(goods).unwrap();
        assert_eq!(stored.encode(), expected.encode());
    }
    assert_eq!(
        pallet_iani_goods::Redemptions::<Runtime>::iter().count(),
        lab.redemptions.len()
    );
    for (redemption, expected) in &lab.redemptions {
        let stored = pallet_iani_goods::Redemptions::<Runtime>::get(redemption).unwrap();
        assert_eq!(stored.encode(), expected.encode());
    }
    let locked: u128 = lab.goods.values().map(|g| g.escrow).sum();
    let mut payouts = 0;
    let mut rewards = 0;
    for (claim, (who, amount)) in &lab.claims {
        let actual = match claim {
            Claim::Reward(h) => {
                rewards += amount;
                pallet_iani_mining::Rewards::<Runtime>::get(h)
            }
            _ => {
                payouts += amount;
                pallet_iani_goods::Payouts::<Runtime>::get(claim)
            }
        };
        assert_eq!(actual, Some(((*who).into(), *amount)));
    }
    assert_eq!(
        lab.claims.len(),
        pallet_iani_mining::Rewards::<Runtime>::iter().count()
            + pallet_iani_goods::Payouts::<Runtime>::iter().count()
    );
    assert_eq!(Balances::balance(&Goods::escrow()), locked + payouts);
    assert_eq!(Mining::unpaid(), (rewards, rewards));
}

struct Dice(u64);

impl Dice {
    fn roll(&mut self, sides: u64) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0 % sides
    }
}

/// A random call and who makes it. Usually something that could work, since
/// blind guesses nearly always fail and would test little.
fn random_step(dice: &mut Dice, lab: &State, people: &[Pair]) -> (usize, Call) {
    let mut from = dice.roll(people.len() as u64) as usize;
    let to = id(&people[dice.roll(people.len() as u64) as usize]).into();
    let mut goods = lab.next_goods.saturating_sub(dice.roll(4));
    let mut units = dice.roll(4);
    let mut redemption = lab.next_redemption.saturating_sub(dice.roll(4));
    let kind = dice.roll(16);
    let person = |who: &[u8; 32]| people.iter().position(|p| id(p) == (*who).into()).unwrap();

    if dice.roll(4) > 0 {
        let pick = dice.roll(1 << 32) as usize;
        if matches!(kind, 5..=7 | 11) && !lab.holdings.is_empty() {
            let ((held, who), n) = lab.holdings.iter().nth(pick % lab.holdings.len()).unwrap();
            (goods, from, units) = (*held, person(who), 1 + dice.roll(*n));
        }
        if matches!(kind, 8..=10) && !lab.redemptions.is_empty() {
            let (key, r) = lab
                .redemptions
                .iter()
                .nth(pick % lab.redemptions.len())
                .unwrap();
            redemption = *key;
            let holder_asks = kind == 10 && dice.roll(2) == 0;
            from = person(if holder_asks {
                &r.holder
            } else {
                &lab.goods[&r.goods].issuer
            });
        }
    }

    let call = match kind {
        0 => Call::Transfer {
            to,
            amount: 1 + u128::from(dice.roll(60_000_000)),
        },
        1 => Call::CreateGoods(Listing {
            symbol: b"JERK".to_vec(),
            redeems_for: b"One quarter jerk chicken".to_vec(),
            price: 1 + u128::from(dice.roll(500_000)),
            // Sometimes over the limit of 5,000.
            upfront_bps: dice.roll(5_500) as u16,
            max_units: dice.roll(12),
            expires_at: lab.height + dice.roll(40),
        }),
        2..=4 => Call::BuyGoods { goods, units },
        5 => Call::TransferGoods { goods, to, units },
        6 | 7 => Call::Present { goods, units },
        8 | 9 => Call::Fulfil { redemption },
        10 => Call::Cancel { redemption },
        11 => Call::Refund { goods, units },
        _ => {
            let index = dice.roll(lab.claims.len() as u64) as usize;
            let (&claim, (who, _)) = lab.claims.iter().nth(index).unwrap();
            if dice.roll(4) > 0 {
                from = person(who);
            }
            Call::Collect(claim)
        }
    };
    (from, call)
}

#[test]
fn random_transactions_give_the_same_books() {
    let people: Vec<Pair> = (1..=4).map(person).collect();
    // How often each kind of call went through, and was refused.
    let mut seen = std::collections::BTreeMap::<String, [u32; 2]>::new();
    for seed in 1..=4 {
        let mut dice = Dice(seed * 0x9e37_79b9);
        let mut lab = State::default();
        network().execute_with(|| {
            for height in 1..=257u32 {
                let miner = id(&people[height as usize % people.len()]);
                open_block(height, mined_by(&miner));
                lab.apply_block(&P, &CHAIN, miner.into(), []).unwrap();
                // Replay seven empty historical blocks for existing fee balances.
                if height <= 7 {
                    let claim = Claim::Reward(height.into());
                    if let Some((who, n)) = lab.claims.remove(&claim) {
                        lab.accounts.entry(who).or_default().free += n;
                        Goods::collect(RuntimeOrigin::signed(who.into()), claim).unwrap();
                    }
                    Executive::finalize_block();
                    compare(&lab, &people);
                    continue;
                }
                for _ in 0..dice.roll(8) {
                    let (from, call) = random_step(&mut dice, &lab, &people);
                    let kind = format!("{call:?}");
                    let kind = kind.split([' ', '(']).next().unwrap().to_string();
                    let ok = both(&mut lab, &people[from], call);
                    seen.entry(kind).or_default()[usize::from(!ok)] += 1;
                }
                Executive::finalize_block();
                compare(&lab, &people);
            }
        });
    }
    println!("{seen:?}");
    assert_eq!(seen.len(), 9);
    for (kind, [accepted, refused]) in seen {
        assert!(accepted >= 20 && refused >= 20, "{kind} is barely tested");
    }
}

#[test]
fn nobody_can_reach_the_dangerous_calls() {
    network().execute_with(|| {
        let who = id(&person(1));
        open_block(1, mined_by(&who));
        let calls = [
            RuntimeCall::System(frame_system::Call::set_code { code: vec![1] }),
            RuntimeCall::System(frame_system::Call::remark { remark: vec![1] }),
            RuntimeCall::Balances(pallet_balances::Call::force_transfer {
                source: MultiAddress::Id(who.clone()),
                dest: MultiAddress::Id(id(&person(2))),
                value: 1,
            }),
            RuntimeCall::Balances(pallet_balances::Call::force_set_balance {
                who: MultiAddress::Id(who.clone()),
                new_free: 1,
            }),
        ];
        for call in calls {
            assert_noop!(
                call.dispatch(RuntimeOrigin::signed(who.clone())),
                frame_system::Error::<Runtime>::CallFiltered
            );
        }
    });
}

#[test]
#[should_panic(expected = "every block names the account that mined it")]
fn a_block_without_a_miner_is_invalid() {
    network().execute_with(|| {
        open_block(1, Digest::default());
        Executive::finalize_block();
    });
}

#[test]
fn refused_collections_leave_the_entire_runtime_unchanged() {
    network().execute_with(|| {
        let owner = person(1);
        let other = person(2);
        for height in 1..=5 {
            open_block(
                height,
                mined_by(&id(if height == 2 { &other } else { &owner })),
            );
            Executive::finalize_block();
        }
        open_block(6, mined_by(&id(&owner)));
        let collect = |who: &Pair, opens| sign(who, for_node(&Call::Collect(Claim::Reward(opens))));
        let refuse = |who: &Pair, opens| {
            let before = sp_io::storage::root(sp_runtime::StateVersion::V1);
            // Run the signed payload and every extension directly. Executive
            // records the offered bytes before validation, a temporary write
            // discarded by the block builder on invalid transactions.
            use frame_support::dispatch::GetDispatchInfo;
            use sp_runtime::traits::{Applyable, Checkable};
            let xt = collect(who, opens);
            let len = xt.encoded_size();
            let checked = xt
                .check(&frame_system::ChainContext::<Runtime>::default())
                .unwrap();
            let info = checked.get_dispatch_info();
            assert!(checked
                .validate::<Runtime>(
                    sp_runtime::transaction_validity::TransactionSource::External,
                    &info,
                    len
                )
                .is_err());
            assert!(checked.apply::<Runtime>(&info, len).is_err());
            assert_eq!(sp_io::storage::root(sp_runtime::StateVersion::V1), before);
        };
        refuse(&owner, 7);
        refuse(&other, 6);
        refuse(&owner, 1);
        // No previous public payments. Each owner starts with an empty account.
        for (who, opens) in [(&owner, 4), (&other, 5)] {
            assert_eq!(Balances::balance(&id(who)), 0);
            let gross = pallet_iani_mining::Rewards::<Runtime>::get(opens)
                .unwrap()
                .1;
            let fees = pallet_iani_mining::Fees::<Runtime>::get();
            Executive::apply_extrinsic(collect(who, opens))
                .unwrap()
                .unwrap();
            let paid = pallet_iani_mining::Fees::<Runtime>::get() - fees;
            assert!(paid > 0);
            assert_eq!(Balances::balance(&id(who)), gross - paid);
            assert_eq!(System::account_nonce(id(who)), 1);
            refuse(who, opens);
        }
        refuse(&owner, 7);
        refuse(&other, 6);
        let issued = Balances::total_issuance();
        Executive::apply_extrinsic(collect(&owner, 6))
            .unwrap()
            .unwrap();
        assert_eq!(Balances::total_issuance(), issued);
        refuse(&owner, 6);
    });
}

#[test]
fn pool_rejects_a_flood_and_conflicts_on_both_nonce_and_record() {
    use frame_support::dispatch::GetDispatchInfo;
    use sp_runtime::{
        traits::{Applyable, Checkable},
        transaction_validity::TransactionSource,
    };
    network().execute_with(|| {
        let owner = person(1);
        let stranger = person(2);
        assert_eq!(Balances::total_issuance(), 0);
        for h in 1..=4 {
            open_block(h, mined_by(&id(&owner)));
            Executive::finalize_block();
        }
        open_block(5, mined_by(&id(&owner)));
        let validate = |who: &Pair, opens, nonce, tip| {
            let xt = sign_with(
                who,
                for_node(&Call::Collect(Claim::Reward(opens))),
                nonce,
                tip,
            );
            let len = xt.encoded_size();
            let checked = xt
                .check(&frame_system::ChainContext::<Runtime>::default())
                .unwrap();
            checked.validate::<Runtime>(
                TransactionSource::External,
                &checked.get_dispatch_info(),
                len,
            )
        };
        let before = sp_io::storage::root(sp_runtime::StateVersion::V1);
        let first = validate(&owner, 4, 0, 0).unwrap();
        assert!(first.requires.is_empty());
        assert_eq!(first.provides.len(), 2);
        assert_eq!(first.provides[0], (id(&owner), 0u32).encode());
        for i in 1..=128 {
            assert!(validate(&owner, 4, i, 0).is_err());
            assert!(validate(&owner, 4, 0, 1_000_000 + u128::from(i)).is_err());
            assert!(validate(&owner, 6, 0, 0).is_err());
            assert!(validate(&stranger, 4, 0, 0).is_err());
            assert!(validate(&owner, 0, 0, 0).is_err());
            assert_eq!(
                validate(&owner, 4, 0, i.into()).unwrap().provides,
                first.provides
            );
        }
        assert_eq!(sp_io::storage::root(sp_runtime::StateVersion::V1), before);
        let xt = sign(&owner, for_node(&Call::Collect(Claim::Reward(4))));
        Executive::apply_extrinsic(xt).unwrap().unwrap();
        for i in 0..128 {
            assert!(validate(&owner, 4, 1, i).is_err());
        }
        Executive::finalize_block();
        let (owed, pot) = Mining::unpaid();
        assert_eq!(owed, pot);
        assert_eq!(
            owed + Balances::balance(&id(&owner)),
            Balances::total_issuance()
        );
    });
}

#[test]
fn first_reward_can_cover_exactly_the_fee_but_never_one_unit_more() {
    use frame_support::dispatch::GetDispatchInfo;
    use sp_runtime::{
        traits::{Applyable, Checkable},
        transaction_validity::TransactionSource,
    };
    network().execute_with(|| {
        let owner = person(1);
        let who = id(&owner);
        for h in 1..4 {
            open_block(h, mined_by(&who));
            Executive::finalize_block();
        }
        open_block(4, mined_by(&who));
        let gross = pallet_iani_mining::Rewards::<Runtime>::get(4).unwrap().1;
        let collect = |tip| sign_with(&owner, for_node(&Call::Collect(Claim::Reward(4))), 0, tip);
        let sample = collect(gross);
        let base = iani_runtime::TransactionPayment::compute_fee(
            sample.encoded_size() as u32,
            &sample.get_dispatch_info(),
            0,
        );
        let tip = gross.checked_sub(base).unwrap();
        let before = sp_io::storage::root(sp_runtime::StateVersion::V1);
        let too_much = collect(tip + 1);
        let len = too_much.encoded_size();
        let checked = too_much
            .check(&frame_system::ChainContext::<Runtime>::default())
            .unwrap();
        let info = checked.get_dispatch_info();
        assert!(checked
            .validate::<Runtime>(TransactionSource::External, &info, len)
            .is_err());
        assert!(checked.apply::<Runtime>(&info, len).is_err());
        assert_eq!(sp_io::storage::root(sp_runtime::StateVersion::V1), before);
        let exact = collect(tip);
        assert_eq!(sample.encoded_size(), exact.encoded_size());
        Executive::apply_extrinsic(exact).unwrap().unwrap();
        assert_eq!(Balances::balance(&who), 0);
        assert_eq!(System::account_nonce(&who), 1);
        assert!(!pallet_iani_mining::Rewards::<Runtime>::contains_key(4));
        assert_eq!(pallet_iani_mining::Fees::<Runtime>::get(), gross);
        Executive::finalize_block();
        assert_eq!(
            Mining::unpaid(),
            (Balances::total_issuance(), Balances::total_issuance())
        );
    });
}

/// Sends everything `from` has to `to`, less the fee.
fn send_all(from: &Pair, to: &AccountId) -> UncheckedExtrinsic {
    let call = RuntimeCall::Balances(pallet_balances::Call::transfer_all {
        dest: MultiAddress::Id(to.clone()),
        keep_alive: false,
    });
    sign(from, call)
}

/// The pool and the block builder must both turn this transaction away, and
/// neither may change the books.
fn refuse_resent(old: UncheckedExtrinsic) {
    use sp_runtime::transaction_validity::{InvalidTransaction, TransactionSource};
    let who = id(&person(1));
    let books = || {
        (
            Balances::balance(&who),
            System::account_nonce(&who),
            pallet_iani_mining::Fees::<Runtime>::get(),
            pallet_iani_goods::Payouts::<Runtime>::iter().collect::<Vec<_>>(),
        )
    };
    let before = books();
    let stale = InvalidTransaction::Stale.into();
    let pool =
        Executive::validate_transaction(TransactionSource::External, old.clone(), Hash::zero());
    assert_eq!(pool, Err(stale));
    assert_eq!(Executive::apply_extrinsic(old), Err(stale));
    assert_eq!(books(), before);
}

/// Lists a meal. Half its price goes to the seller's record at each sale.
fn shop(seller: &Pair, price: u128) -> UncheckedExtrinsic {
    let listing = Listing {
        symbol: b"JERK".to_vec(),
        redeems_for: b"One quarter jerk chicken".to_vec(),
        price,
        upfront_bps: 5_000,
        max_units: 10,
        expires_at: 1_000,
    };
    sign(seller, for_node(&Call::CreateGoods(listing)))
}

/// Blocks 1 to 7, mined in turn by `a` and `b`, leaving block 8 open.
fn mine_for(a: &Pair, b: &Pair) {
    for height in 1..=7 {
        open_block(height, mined_by(&id(if height % 2 == 1 { a } else { b })));
        Executive::finalize_block();
    }
    open_block(8, mined_by(&id(b)));
}

#[test]
fn an_emptied_account_never_accepts_an_old_transaction_again() {
    network().execute_with(|| {
        let (seller, buyer) = (person(1), person(2));
        let (who, friend) = (id(&seller), id(&person(3)));
        let run = |xt: UncheckedExtrinsic| Executive::apply_extrinsic(xt).unwrap().unwrap();
        let claim = |who: &Pair, claim| sign(who, for_node(&Call::Collect(claim)));
        let buy = || for_node(&Call::BuyGoods { goods: 0, units: 1 });
        mine_for(&seller, &buyer);

        run(claim(&buyer, Claim::Reward(5)));
        run(claim(&buyer, Claim::Reward(7)));
        run(claim(&seller, Claim::Reward(4)));
        run(shop(&seller, 600_000));
        run(sign(&buyer, buy()));
        let old_collect = claim(&seller, Claim::Seller(0));
        run(old_collect.clone());
        let old_payment = send_all(&seller, &friend);
        run(old_payment.clone());
        assert_eq!(Balances::balance(&who), 0);
        let count = System::account_nonce(&who);
        assert_eq!(count, 4);

        // Emptied, then owed and paid again by a new sale.
        refuse_resent(old_collect.clone());
        run(sign(&buyer, buy()));
        refuse_resent(old_collect.clone());
        run(sign(
            &buyer,
            for_node(&Call::Transfer {
                to: who.clone().into(),
                amount: 300_000,
            }),
        ));
        refuse_resent(old_collect);
        refuse_resent(old_payment);

        // The owner still collects the new sale, and only once.
        assert_eq!(System::account_nonce(&who), count);
        let new_collect = claim(&seller, Claim::Seller(0));
        run(new_collect.clone());
        assert!(Balances::balance(&who) > 300_000);
        refuse_resent(new_collect);
    });
}

#[test]
fn a_collection_that_only_pays_its_fee_still_counts() {
    use frame_support::dispatch::GetDispatchInfo;
    network().execute_with(|| {
        let (seller, buyer) = (person(1), person(2));
        let who = id(&seller);
        let run = |xt: UncheckedExtrinsic| Executive::apply_extrinsic(xt).unwrap().unwrap();
        let buy = || sign(&buyer, for_node(&Call::BuyGoods { goods: 0, units: 1 }));
        mine_for(&seller, &buyer);
        run(sign(&buyer, for_node(&Call::Collect(Claim::Reward(5)))));
        run(sign(&buyer, for_node(&Call::Collect(Claim::Reward(7)))));
        run(sign(&seller, for_node(&Call::Collect(Claim::Reward(4)))));
        run(shop(&seller, 600_000));
        run(send_all(&seller, &id(&person(3))));
        run(buy());

        // A tip that takes the whole record leaves the seller nothing.
        let count = System::account_nonce(&who);
        let held = pallet_iani_goods::Payouts::<Runtime>::get(Claim::Seller(0))
            .unwrap()
            .1;
        let collect = |tip| {
            sign_with(
                &seller,
                for_node(&Call::Collect(Claim::Seller(0))),
                count,
                tip,
            )
        };
        let sample = collect(held);
        let fee = iani_runtime::TransactionPayment::compute_fee(
            sample.encoded_size() as u32,
            &sample.get_dispatch_info(),
            0,
        );
        let old = collect(held - fee);
        run(old.clone());
        assert_eq!(Balances::balance(&who), 0);
        assert_eq!(System::account_nonce(&who), count + 1);
        run(buy());
        refuse_resent(old);
    });
}
