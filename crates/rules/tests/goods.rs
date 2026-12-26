//! The life of a goods token, and a random walk over every transaction type.

use iani_rules::{
    claim::Claim,
    goods::{Listing, Refused},
    ledger::{Call, Error, Params, State, Tx},
    AccountId, COIN,
};

const CHAIN: [u8; 32] = [7; 32];
const P: Params = Params {
    maturity: 1,
    redemption_window: 3,
};
const MINER: AccountId = [1; 32];
const COOK: AccountId = [2; 32];
const ANN: AccountId = [3; 32];
const BOB: AccountId = [4; 32];

fn collect_once(s: &mut State, who: AccountId, claim: Claim, amount: u128) {
    let call = Call::Collect(claim);
    assert_eq!(s.claims[&claim], (who, amount));
    assert_eq!(send(s, BOB, call.clone()), Err(Error::Unavailable));
    let before = s.free(&who);
    let fees = s.free(&MINER);
    send(s, who, call.clone()).unwrap();
    assert_eq!(s.free(&who) + (s.free(&MINER) - fees), before + amount);
    assert_eq!(send(s, who, call), Err(Error::Unavailable));
    s.audit().unwrap();
}

#[test]
fn an_open_reward_is_not_a_fee_balance() {
    let mut s = State::default();
    mine(&mut s, 2);
    let reward = Claim::Reward(2);
    assert_eq!(s.free(&MINER), 0);
    assert_eq!(
        send(&mut s, MINER, Call::Transfer { to: ANN, amount: 1 }),
        Err(Error::InsufficientFunds)
    );
    let gross = iani_rules::emission::subsidy(1);
    assert_eq!(s.claims[&reward], (MINER, gross));
    let tx = Tx {
        chain: CHAIN,
        from: MINER,
        nonce: 0,
        fee: 20_000,
        valid_until: u64::MAX,
        call: Call::Collect(reward),
    };
    s.apply_block(&P, &CHAIN, ANN, [&tx]).unwrap();
    assert_eq!(s.free(&MINER), gross - tx.fee);
    assert_eq!(
        s.claims[&Claim::Reward(4)],
        (ANN, iani_rules::emission::subsidy(3) + tx.fee)
    );
    assert_eq!(send(&mut s, MINER, tx.call), Err(Error::Unavailable));
    s.audit().unwrap();
}

#[test]
fn opening_is_not_payment_and_fees_are_held_too() {
    let mut s = funded();
    let tx = Tx {
        chain: CHAIN,
        from: ANN,
        nonce: 0,
        fee: 20_000,
        valid_until: u64::MAX,
        call: Call::Transfer { to: BOB, amount: 1 },
    };
    s.apply_block(&P, &CHAIN, COOK, [&tx]).unwrap();
    let claim = Claim::Reward(s.height + 1);
    let amount = iani_rules::emission::subsidy(s.height) + tx.fee;
    assert_eq!(
        send(&mut s, COOK, Call::Collect(claim)),
        Err(Error::Unavailable)
    );
    let before = s.free(&COOK);
    mine(&mut s, 1);
    assert_eq!(s.free(&COOK), before);
    collect_once(&mut s, COOK, claim, amount);
}

fn jerk_chicken(expires_at: u64) -> Listing {
    Listing {
        symbol: b"JERK".to_vec(),
        redeems_for: "One quarter jerk chicken with festival".into(),
        price: 800_000,
        upfront_bps: 2_500,
        max_units: 10,
        expires_at,
    }
}

fn send(s: &mut State, from: AccountId, call: Call) -> Result<(), Error> {
    let mut tx = Tx {
        chain: CHAIN,
        from,
        nonce: s.nonce(&from),
        fee: 0,
        valid_until: u64::MAX,
        call,
    };
    tx.fee = tx.min_fee();
    let fee = tx.fee;
    let before = s.clone();
    let result = s.apply_tx(&P, &CHAIN, &tx);
    if result.is_err() {
        assert_eq!(*s, before, "a failed transaction changed something");
    } else {
        // Stand in for the miner's half of `apply_block`.
        s.accounts.entry(MINER).or_default().free += fee;
        s.audit().unwrap();
    }
    result
}

fn mine(s: &mut State, blocks: u64) {
    for _ in 0..blocks {
        s.apply_block(&P, &CHAIN, MINER, []).unwrap();
        s.audit().unwrap();
    }
}

/// Mined coins, shared out so everyone can pay fees.
fn funded() -> State {
    let mut s = State::default();
    mine(&mut s, 200);
    // Model an already funded public account using only past mined IANI.
    let (_, past) = s.claims.remove(&Claim::Reward(2)).unwrap();
    s.accounts.entry(MINER).or_default().free = past;
    for h in 190..=195 {
        send(&mut s, MINER, Call::Collect(Claim::Reward(h))).unwrap();
    }
    for who in [COOK, ANN, BOB] {
        send(
            &mut s,
            MINER,
            Call::Transfer {
                to: who,
                amount: COIN,
            },
        )
        .unwrap();
    }
    s
}

#[test]
fn buy_present_and_eat() {
    let mut s = funded();
    let end = s.height + 50;
    send(&mut s, COOK, Call::CreateGoods(jerk_chicken(end))).unwrap();
    let cook = s.free(&COOK);
    send(&mut s, ANN, Call::BuyGoods { goods: 0, units: 2 }).unwrap();
    assert_eq!(s.free(&COOK), cook);
    assert_eq!(
        s.claims[&Claim::Seller(0)],
        (COOK, 400_000),
        "a quarter of 1,600,000 up front"
    );
    assert_eq!(s.goods[&0].escrow, 1_200_000);

    // It trades like any token: Ann gives one to Bob, and Bob eats.
    send(
        &mut s,
        ANN,
        Call::TransferGoods {
            goods: 0,
            to: BOB,
            units: 1,
        },
    )
    .unwrap();
    send(&mut s, BOB, Call::Present { goods: 0, units: 1 }).unwrap();
    assert_eq!(s.units(0, &BOB), 0);
    assert_eq!(
        send(&mut s, BOB, Call::Fulfil { redemption: 0 }),
        Err(Error::Goods(Refused::NotYours))
    );
    send(&mut s, COOK, Call::Fulfil { redemption: 0 }).unwrap();
    assert_eq!(s.goods[&0].redeemed, 1);
    assert_eq!(s.goods[&0].escrow, 600_000);
    assert_eq!(s.claims[&Claim::Seller(0)], (COOK, 1_000_000));
    collect_once(&mut s, COOK, Claim::Seller(0), 1_000_000);
    assert_eq!(
        send(&mut s, COOK, Call::Fulfil { redemption: 0 }),
        Err(Error::UnknownRedemption),
        "one token, one meal"
    );
}

#[test]
fn seller_disappears_and_holder_is_repaid() {
    let mut s = funded();
    let end = s.height + 5;
    send(&mut s, COOK, Call::CreateGoods(jerk_chicken(end))).unwrap();
    send(&mut s, ANN, Call::BuyGoods { goods: 0, units: 1 }).unwrap();
    send(&mut s, ANN, Call::Present { goods: 0, units: 1 }).unwrap();
    let cancel = Call::Cancel { redemption: 0 };
    assert_eq!(
        send(&mut s, BOB, cancel.clone()),
        Err(Error::Goods(Refused::NotYours))
    );
    assert_eq!(
        send(&mut s, ANN, cancel.clone()),
        Err(Error::Goods(Refused::TooEarly))
    );
    mine(&mut s, 3);
    send(&mut s, ANN, cancel).unwrap();

    let refund = Call::Refund { goods: 0, units: 1 };
    assert_eq!(
        send(&mut s, ANN, refund.clone()),
        Err(Error::Goods(Refused::NotExpired))
    );
    mine(&mut s, 3);
    assert_eq!(
        send(&mut s, ANN, Call::Present { goods: 0, units: 1 }),
        Err(Error::Goods(Refused::Expired))
    );
    send(&mut s, ANN, refund.clone()).unwrap();
    assert_eq!(s.goods[&0].escrow, 0);
    collect_once(&mut s, ANN, Claim::Refund(0, 1), 600_000);
    assert_eq!(send(&mut s, ANN, refund), Err(Error::InsufficientUnits));
}

#[test]
fn seller_can_decline() {
    let mut s = funded();
    let end = s.height + 50;
    send(&mut s, COOK, Call::CreateGoods(jerk_chicken(end))).unwrap();
    send(&mut s, ANN, Call::BuyGoods { goods: 0, units: 1 }).unwrap();
    send(&mut s, ANN, Call::Present { goods: 0, units: 1 }).unwrap();
    send(&mut s, COOK, Call::Cancel { redemption: 0 }).unwrap();
    assert_eq!(s.units(0, &ANN), 1);
}

#[test]
fn bad_listings_are_refused() {
    let mut s = funded();
    let good = jerk_chicken(s.height + 50);
    let bad = [
        Listing {
            symbol: iani_rules::SYMBOL.into(),
            ..good.clone()
        },
        Listing {
            symbol: b"jerk".to_vec(),
            ..good.clone()
        },
        Listing {
            symbol: vec![],
            ..good.clone()
        },
        Listing {
            redeems_for: vec![],
            ..good.clone()
        },
        Listing {
            redeems_for: vec![0xff],
            ..good.clone()
        },
        Listing {
            price: 0,
            ..good.clone()
        },
        Listing {
            upfront_bps: 5_001,
            ..good.clone()
        },
        Listing {
            max_units: 0,
            ..good.clone()
        },
        Listing {
            expires_at: s.height,
            ..good.clone()
        },
        Listing {
            expires_at: u64::MAX,
            ..good
        },
    ];
    for listing in bad {
        assert_eq!(
            send(&mut s, COOK, Call::CreateGoods(listing.clone())),
            Err(Error::Goods(Refused::BadListing)),
            "{listing:?}"
        );
    }
}

#[test]
fn overselling_and_overspending_are_refused() {
    let mut s = funded();
    let end = s.height + 50;
    send(&mut s, COOK, Call::CreateGoods(jerk_chicken(end))).unwrap();
    let huge = Listing {
        price: u128::MAX,
        ..jerk_chicken(end)
    };
    send(&mut s, COOK, Call::CreateGoods(huge)).unwrap();
    let buy = |goods, units| Call::BuyGoods { goods, units };
    assert_eq!(
        send(&mut s, ANN, buy(0, 11)),
        Err(Error::Goods(Refused::SoldOut))
    );
    assert_eq!(
        send(&mut s, ANN, buy(0, 0)),
        Err(Error::Goods(Refused::NoUnits))
    );
    assert_eq!(send(&mut s, ANN, buy(1, 1)), Err(Error::InsufficientFunds));
    assert_eq!(
        send(&mut s, ANN, buy(1, 2)),
        Err(Error::Goods(Refused::Overflow))
    );
    assert_eq!(send(&mut s, ANN, buy(9, 1)), Err(Error::UnknownGoods));
    let all = s.free(&ANN);
    assert_eq!(
        send(
            &mut s,
            ANN,
            Call::Transfer {
                to: BOB,
                amount: all
            }
        ),
        Err(Error::InsufficientFunds),
        "nothing left for the fee"
    );
}

/// Small xorshift, so a failure replays from its seed.
struct Rng(u64);

impl Rng {
    fn below(&mut self, n: u64) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0 % n
    }
}

#[test]
fn random_use_never_breaks_the_books() {
    let people = [MINER, COOK, ANN, BOB];
    // Successes per kind of call, to prove the walk really reaches them all.
    let mut done = [0u32; 8];
    for seed in 1..=20 {
        let mut rng = Rng(0x9e37_79b9_7f4a_7c15_u64.wrapping_mul(seed));
        let mut s = funded();
        for _ in 0..1_500 {
            let mut from = people[rng.below(4) as usize];
            let to = people[rng.below(4) as usize];
            // Lean toward things that exist, or most calls would just miss.
            let goods = match s.holdings.keys().nth(rng.below(40) as usize) {
                Some((id, who)) if rng.below(2) == 0 => {
                    from = *who;
                    *id
                }
                _ => s.next_goods.saturating_sub(rng.below(5)),
            };
            let open = s.redemptions.len() as u64;
            let picked = s.redemptions.iter().nth(rng.below(open + 1) as usize);
            let redemption = picked.map_or(u64::MAX, |(id, _)| *id);
            if let (Some((_, r)), 0) = (picked, rng.below(2)) {
                from = s.goods[&r.goods].issuer;
            }
            let units = rng.below(4);
            let kind = rng.below(9) as usize;
            let call = match kind {
                0 => Call::Transfer {
                    to,
                    amount: u128::from(rng.below(5_000)),
                },
                1 => Call::CreateGoods(Listing {
                    price: u128::from(rng.below(3_000)),
                    upfront_bps: rng.below(5_500) as u16,
                    ..jerk_chicken(s.height + rng.below(40))
                }),
                2 => Call::BuyGoods { goods, units },
                3 => Call::TransferGoods { goods, to, units },
                4 => Call::Present { goods, units },
                5 => Call::Fulfil { redemption },
                6 => Call::Cancel { redemption },
                7 => Call::Refund { goods, units },
                _ => {
                    mine(&mut s, 1);
                    continue;
                }
            };
            done[kind] += u32::from(send(&mut s, from, call).is_ok());
        }
    }
    assert!(done.iter().all(|&n| n > 20), "barely exercised: {done:?}");
}

#[test]
fn cannot_top_up_a_small_claim_even_with_spendable_coins() {
    let mut s = funded();
    let claim = Claim::Reward(3);
    let gross = s.claims[&claim].1;
    let mut tx = Tx {
        chain: CHAIN,
        from: MINER,
        nonce: s.nonce(&MINER),
        fee: gross + 1,
        valid_until: u64::MAX,
        call: Call::Collect(claim),
    };
    let before = s.clone();
    for _ in 0..1000 {
        assert_eq!(s.apply_tx(&P, &CHAIN, &tx), Err(Error::InsufficientFunds));
    }
    assert_eq!(s, before);
    mine(&mut s, 100);
    assert_eq!(s.claims[&claim], (MINER, gross));
    tx.fee = gross;
    s.apply_block(&P, &CHAIN, ANN, [&tx]).unwrap();
    assert_eq!(s.free(&MINER), before.free(&MINER));
    assert!(!s.claims.contains_key(&claim));
    s.audit().unwrap();
}

#[test]
fn tiny_seller_proceeds_and_refunds_stay_held() {
    let mut s = funded();
    let mut listing = jerk_chicken(s.height + 1);
    listing.price = 800;
    send(&mut s, COOK, Call::CreateGoods(listing)).unwrap();
    send(&mut s, ANN, Call::BuyGoods { goods: 0, units: 1 }).unwrap();
    mine(&mut s, 2);
    send(&mut s, ANN, Call::Refund { goods: 0, units: 1 }).unwrap();
    for (who, claim, amount) in [
        (COOK, Claim::Seller(0), 200),
        (ANN, Claim::Refund(0, 1), 600),
    ] {
        assert_eq!(
            send(&mut s, who, Call::Collect(claim)),
            Err(Error::InsufficientFunds)
        );
        assert_eq!(s.claims[&claim], (who, amount));
    }
    s.audit().unwrap();
}
