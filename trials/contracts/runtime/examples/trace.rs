//! Runs random contracts on the engine, inside IANI blocks, and writes down
//! everything that can be seen from outside. `haskell/Main.hs` works out the
//! same from the inputs alone and compares.
//!
//!     trace <evm|pvm> <first seed> <runs>
//!
//! `evm` runs the Ethereum machine code, and also random programs. `pvm` runs
//! the PolkaVM builds of the same contracts. The trace always names the
//! Ethereum code, so both are held to the same answers.
//!
//! | Line | Meaning |
//! |---|---|
//! | `B number seconds miner` | A block opens |
//! | `R` | A new run: forget everything |
//! | `D from value code address result data` | Deploy |
//! | `C from to value input result data` | Call |
//! | `L address topics data` | An event the last transaction left |
//! | `W address amount` | A contract's balance after it |
//! | `P address change` | What it did to a bystander's balance |
//! | `S address key value` | A stored value after it |

use codec::{Decode, Encode};
use frame_support::{storage::with_transaction, traits::fungible::Inspect, weights::Weight};
use iani_runtime::{
    AccountId, Balance, Balances, EngineExtrinsic, Executive, Hash, Header, Revive, Runtime,
    RuntimeCall, RuntimeEvent, RuntimeGenesisConfig, RuntimeOrigin, SignedPayload, System,
    TxExtension, UncheckedExtrinsic,
};
use pallet_revive::{
    AccountId32Mapper, AddressMapper, Code, ExecConfig, ExecReturnValue, TransactionLimits,
};
use sp_core::{sr25519::Pair, Pair as _, H160, U256};
use sp_io::hashing::keccak_256;
use sp_runtime::{
    generic::Era, traits::Header as _, BuildStorage, Digest, DigestItem, DispatchError,
    MultiAddress, MultiSignature, TransactionOutcome,
};
use std::collections::BTreeMap;

const PRICE: u64 = 2_000_000; // 0.02 IANI
const LIMIT: Weight = Weight::from_parts(200_000_000_000, 1 << 40);
const DEPOSIT: Balance = 1_000_000_000;

// ---- Random choices -------------------------------------------------------

struct Rng(u64);

impl Rng {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e37_79b9_7f4a_7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58_476d_1ce4_e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d0_49bb_1331_11eb);
        z ^ (z >> 31)
    }
    fn below(&mut self, n: u64) -> u64 {
        self.next() % n
    }
    fn one_in(&mut self, n: u64) -> bool {
        self.below(n) == 0
    }
    fn word(&mut self) -> U256 {
        let full = U256([self.next(), self.next(), self.next(), self.next()]);
        match self.below(9) {
            0 => U256::from(self.below(4)),
            1 => U256::from(self.below(300)),
            2 => U256::MAX - self.below(3),
            3 => (U256::one() << 255) + self.below(3),
            4 => (U256::one() << 255) - 1 - self.below(3),
            5 => U256::one() << self.below(256),
            6 => full >> self.below(256),
            7 => !(full >> self.below(256)),
            _ => full,
        }
    }
}

// ---- Calling contracts ----------------------------------------------------

enum Arg<'a> {
    Num(U256),
    Text(&'a str),
}

fn num(n: impl Into<U256>) -> Arg<'static> {
    Arg::Num(n.into())
}
fn addr(a: H160) -> Arg<'static> {
    Arg::Num(U256::from_big_endian(a.as_bytes()))
}

fn encode_args(args: &[Arg]) -> Vec<u8> {
    let (mut head, mut tail) = (Vec::new(), Vec::new());
    for arg in args {
        match arg {
            Arg::Num(n) => head.extend(n.to_big_endian()),
            Arg::Text(text) => {
                head.extend(U256::from(args.len() * 32 + tail.len()).to_big_endian());
                tail.extend(U256::from(text.len()).to_big_endian());
                tail.extend(text.bytes());
                tail.resize(tail.len().next_multiple_of(32), 0);
            }
        }
    }
    [head, tail].concat()
}

fn input(signature: &str, args: &[Arg]) -> Vec<u8> {
    [&keccak_256(signature.as_bytes())[..4], &encode_args(args)].concat()
}

fn hex(bytes: impl AsRef<[u8]>) -> String {
    match bytes.as_ref() {
        [] => "-".into(),
        some => hex::encode(some),
    }
}

// ---- One run --------------------------------------------------------------

struct World {
    pvm: bool,
    rng: Rng,
    built: BTreeMap<String, (Vec<u8>, Vec<u8>)>,
    people: Vec<Pair>,
    contracts: Vec<H160>,
    height: u32,
    issued: Balance,
    /// What the last call returned.
    answer: Vec<u8>,
}

fn id(pair: &Pair) -> AccountId {
    pair.public().into()
}

fn address(pair: &Pair) -> H160 {
    AccountId32Mapper::<Runtime>::to_address(&id(pair))
}

/// Signed exactly as today's wallets sign, then read back as the engine's type.
fn sign(from: &Pair, call: RuntimeCall) -> EngineExtrinsic {
    let extension: TxExtension = (
        frame_system::CheckNonZeroSender::new(),
        frame_system::CheckSpecVersion::new(),
        frame_system::CheckTxVersion::new(),
        frame_system::CheckGenesis::new(),
        frame_system::CheckEra::from(Era::Immortal),
        frame_system::CheckNonce::from(System::account_nonce(id(from))),
        frame_system::CheckWeight::new(),
        pallet_transaction_payment::ChargeTransactionPayment::from(0),
    );
    let payload = SignedPayload::new(call.clone(), extension.clone()).unwrap();
    let signature = MultiSignature::Sr25519(payload.using_encoded(|bytes| from.sign(bytes)));
    let signed =
        UncheckedExtrinsic::new_signed(call, MultiAddress::Id(id(from)), signature, extension);
    EngineExtrinsic::decode(&mut &signed.encode()[..]).unwrap()
}

impl World {
    fn open(&mut self) {
        self.height += 1;
        let miner = id(&self.people[self.height as usize % self.people.len()]);
        let digest = Digest {
            logs: vec![DigestItem::PreRuntime(*b"pow_", miner.encode())],
        };
        Executive::initialize_block(&Header::new(
            self.height,
            Hash::zero(),
            Hash::zero(),
            System::block_hash(self.height - 1),
            digest,
        ));
        let now = 1_800_000_000_000 + u64::from(self.height) * 10_000;
        let time = RuntimeCall::Timestamp(pallet_timestamp::Call::set { now });
        Executive::apply_extrinsic(sp_runtime::generic::UncheckedExtrinsic::new_bare(time).into())
            .unwrap()
            .unwrap();
        let miner = AccountId32Mapper::<Runtime>::to_address(&miner);
        println!("B {} {} {}", self.height, now / 1_000, hex(miner));
    }

    /// Mining must stay the only source of IANI, and nothing may destroy it.
    fn close(&mut self) {
        Executive::finalize_block();
        self.issued += iani_rules::emission::subsidy(self.height.into());
        assert_eq!(
            Balances::total_issuance(),
            self.issued,
            "contracts changed the supply"
        );
    }

    fn next_block(&mut self) {
        self.close();
        self.open();
    }

    /// Runs one transaction twice: first on a copy, to see what it returns, then
    /// for real, signed and inside the block.
    fn run(
        &mut self,
        from: usize,
        line: String,
        dry: impl FnOnce(RuntimeOrigin) -> Result<(ExecReturnValue, Option<H160>), DispatchError>,
        call: pallet_revive::Call<Runtime>,
        slots: Option<H160>,
    ) -> Option<H160> {
        let who = self.people[from].clone();
        let dry = with_transaction(|| {
            // A transaction counts itself before it runs, and that count decides
            // where a new contract lands.
            System::inc_account_nonce(id(&who));
            TransactionOutcome::Rollback(Ok::<_, DispatchError>(dry(RuntimeOrigin::signed(id(
                &who,
            )))))
        })
        .unwrap();
        let (result, data, made) = match dry {
            Ok((out, made)) if !out.did_revert() => ("ok", out.data, made),
            Ok((out, _)) => ("revert", out.data, None),
            Err(why) => {
                eprintln!("  stopped: {why:?}");
                ("stop", vec![], None)
            }
        };

        let before: Vec<Balance> = self
            .people
            .iter()
            .map(|p| Balances::balance(&id(p)))
            .collect();
        let seen = System::event_count() as usize;
        let applied = Executive::apply_extrinsic(sign(&who, RuntimeCall::Revive(call)))
            .expect("the transaction belongs in the block");
        assert_eq!(
            applied.is_ok(),
            result == "ok",
            "dry run {result}, real run {applied:?}"
        );

        match made {
            Some(address) => println!("D {line} {} {result} {}", hex(address), hex(&data)),
            None if line.matches(' ').count() == 2 => {
                println!("D {line} - {result} {}", hex(&data))
            }
            None => println!("C {line} {result} {}", hex(&data)),
        }
        self.answer = data;
        for record in System::events().into_iter().skip(seen) {
            match record.event {
                RuntimeEvent::Revive(pallet_revive::Event::ContractEmitted {
                    contract,
                    data,
                    topics,
                }) => {
                    let topics: Vec<_> = topics.iter().map(hex::encode).collect();
                    let topics = if topics.is_empty() {
                        "-".into()
                    } else {
                        topics.join(",")
                    };
                    println!("L {} {topics} {}", hex(contract), hex(data));
                }
                RuntimeEvent::Revive(pallet_revive::Event::Instantiated { contract, .. }) => {
                    self.contracts.push(contract)
                }
                _ => {}
            }
        }
        for contract in &self.contracts {
            println!("W {} {}", hex(contract), Revive::evm_balance(contract));
        }
        for (i, person) in self.people.iter().enumerate() {
            if i != from {
                let change = Balances::balance(&id(person)) as i128 - before[i] as i128;
                println!("P {} {change}", hex(address(person)));
            }
        }
        if let Some(address) = made {
            assert_eq!(self.contracts.last(), Some(&address));
        }
        if let Some(contract) = slots {
            for key in 0..16u8 {
                let key = U256::from(key).to_big_endian();
                let value = Revive::get_storage(contract, key)
                    .unwrap()
                    .unwrap_or_default();
                println!("S {} {} {}", hex(contract), hex(key), hex(value));
            }
        }
        made
    }

    fn deploy(
        &mut self,
        from: usize,
        value: u64,
        evm: Vec<u8>,
        pvm: Vec<u8>,
        args: Vec<u8>,
    ) -> Option<H160> {
        let whole = [evm, args.clone()].concat();
        let line = format!(
            "{} {value} {}",
            hex(address(&self.people[from])),
            hex(&whole)
        );
        let (code, data) = if self.pvm {
            (pvm, args)
        } else {
            (whole, vec![])
        };
        let call = pallet_revive::Call::instantiate_with_code {
            value: value.into(),
            weight_limit: LIMIT,
            storage_deposit_limit: DEPOSIT,
            code: code.clone(),
            data: data.clone(),
            salt: None,
        };
        let dry = move |origin| {
            Revive::bare_instantiate(
                origin,
                value.into(),
                TransactionLimits::WeightAndDeposit {
                    weight_limit: LIMIT,
                    deposit_limit: DEPOSIT,
                },
                Code::Upload(code),
                data,
                None,
                &ExecConfig::new_substrate_tx(),
            )
            .result
            // What a constructor returns is the contract's code, which differs by design.
            .map(|made| {
                let mut out = made.result;
                if !out.did_revert() {
                    out.data.clear();
                }
                (out, Some(made.addr))
            })
        };
        self.run(from, line, dry, call, None)
    }

    fn deploy_named(&mut self, from: usize, value: u64, name: &str, args: &[Arg]) -> H160 {
        let (evm, pvm) = self.built[name].clone();
        self.deploy(from, value, evm, pvm, encode_args(args))
            .expect("deploys")
    }

    fn call(&mut self, from: usize, to: H160, value: u64, data: Vec<u8>, slots: bool) {
        let line = format!(
            "{} {} {value} {}",
            hex(address(&self.people[from])),
            hex(to),
            hex(&data)
        );
        let call = pallet_revive::Call::call {
            dest: to,
            value: value.into(),
            weight_limit: LIMIT,
            storage_deposit_limit: DEPOSIT,
            data: data.clone(),
        };
        let dry = move |origin| {
            Revive::bare_call(
                origin,
                to,
                value.into(),
                TransactionLimits::WeightAndDeposit {
                    weight_limit: LIMIT,
                    deposit_limit: DEPOSIT,
                },
                data,
                &ExecConfig::new_substrate_tx(),
            )
            .result
            .map(|out| (out, None))
        };
        self.run(from, line, dry, call, slots.then_some(to));
    }

    fn someone(&mut self) -> usize {
        self.rng.below(self.people.len() as u64) as usize
    }

    /// People buying, sending, presenting, handing over, cancelling, trading and
    /// stealing, often with wrong numbers.
    fn town(&mut self) {
        let market = self.deploy_named(0, 0, "Market", &[]);
        let craft = self.deploy_named(1, 0, "Craft", &[]);
        let open = "open(string,uint256,uint256,uint256)";
        let long = "One quarter jerk chicken with festival and pepper sauce";
        self.call(
            0,
            market,
            0,
            input(open, &[Arg::Text(long), num(PRICE), num(20u8), num(2u8)]),
            false,
        );
        let first = H160::from_slice(&self.answer[12..]);
        self.call(
            1,
            market,
            0,
            if self.pvm {
                // CREATE2 makes the address from the code, so another build of
                // the same contract rightly lands elsewhere.
                input(open, &[Arg::Text("Apples"), num(PRICE), num(5u8), num(1u8)])
            } else {
                input(
                    "openAt(bytes32,string,uint256)",
                    &[num(7u8), Arg::Text("Apples"), num(PRICE)],
                )
            },
            false,
        );
        let stalls = [first, H160::from_slice(&self.answer[12..])];
        self.contracts.extend(stalls);
        self.next_block();

        let thief = self.deploy_named(2, 10 * PRICE, "Thief", &[addr(stalls[0])]);
        self.call(2, thief, 0, input("shop(uint256)", &[num(2u8)]), false);
        let box_ = self.deploy_named(3, 0, "Careless", &[]);
        self.call(1, box_, 5 * PRICE, input("save()", &[]), false);
        let bad = self.deploy_named(2, PRICE, "CarelessThief", &[addr(box_)]);
        self.call(2, bad, 0, input("go()", &[]), false);

        for step in 0..60 {
            if step % 6 == 5 {
                self.next_block();
            }
            let from = self.someone();
            let other = {
                let n = self.someone();
                address(&self.people[n])
            };
            let stall = stalls[self.rng.below(2) as usize];
            let n = self.rng.below(5);
            let small = self.rng.below(4);
            let piece = 1 + self.rng.below(4);
            let paid = if self.rng.one_in(8) { PRICE } else { n * PRICE };
            let (to, value, data) = match self.rng.below(21) {
                0..=2 => (stall, paid, input("buy(uint256)", &[num(n)])),
                3 => (
                    stall,
                    0,
                    input("transfer(address,uint256)", &[addr(other), num(small)]),
                ),
                4 | 5 => (stall, 0, input("present(uint64)", &[num(small)])),
                6 | 7 => {
                    // Usually the right seller.
                    let seller = if stall == stalls[0] { 0 } else { 1 };
                    let from = if self.rng.one_in(4) { from } else { seller };
                    self.call(from, stall, 0, input("fulfil(uint256)", &[num(n)]), false);
                    continue;
                }
                8 => (stall, 0, input("cancel(uint256)", &[num(n)])),
                9 | 10 => (
                    craft,
                    0,
                    input(
                        "make(string,uint16)",
                        &[
                            Arg::Text(["Carving", long][small as usize % 2]),
                            num(self.rng.below(5200)),
                        ],
                    ),
                ),
                11 => (
                    craft,
                    0,
                    input("approve(address,uint256)", &[addr(other), num(piece)]),
                ),
                12 => (
                    craft,
                    0,
                    input(
                        "transferFrom(address,address,uint256)",
                        &[addr(address(&self.people[from])), addr(other), num(piece)],
                    ),
                ),
                13 | 14 => (
                    craft,
                    0,
                    input("offer(uint256,uint96)", &[num(piece), num(PRICE)]),
                ),
                15 | 16 => (craft, PRICE, input("buy(uint256)", &[num(piece)])),
                17 => (craft, 0, input("withdraw()", &[])),
                19 => (
                    market,
                    0,
                    input(open, &[Arg::Text("Soursop"), num(n), num(small), num(1u8)]),
                ),
                18 => (thief, 0, input("steal(uint256)", &[num(0u8)])),
                _ => {
                    let junk = (0..self.rng.below(80))
                        .map(|_| self.rng.next() as u8)
                        .collect();
                    (stall, if self.rng.one_in(2) { n } else { 0 }, junk)
                }
            };
            self.call(from, to, value, data, false);
        }

        // Read everything back.
        for stall in stalls {
            for get in [
                "left()",
                "supply()",
                "taken()",
                "name()",
                "orderCount()",
                "seller()",
                "window()",
            ] {
                self.call(0, stall, 0, input(get, &[]), false);
            }
            for n in 0..4u8 {
                self.call(0, stall, 0, input("orders(uint256)", &[num(n)]), false);
            }
        }
        self.next_block();
        for n in 0..4u8 {
            self.call(
                0,
                market,
                0,
                input("ask(uint256,uint256)", &[num(n % 2), num(n)]),
                false,
            );
            self.call(0, craft, 0, input("pieces(uint256)", &[num(n)]), false);
            self.call(0, craft, 0, input("about(uint256)", &[num(n)]), false);
        }
        for get in ["tries()", "paidBack()", "lastError()"] {
            self.call(0, thief, 0, input(get, &[]), false);
        }
        self.call(0, bad, 0, input("rounds()", &[]), false);
        self.next_block();
        self.work("Work");
        if self.pvm {
            // The same contract again, written in Rust.
            self.work("WorkInRust");
        }
    }

    fn work(&mut self, name: &str) {
        let work = self.deploy_named(0, 0, name, &[]);
        for (what, n) in [
            ("sums(uint256)", 300u32),
            ("hashes(uint256)", 40),
            ("writes(uint256)", 12),
            ("kept(uint256)", 5),
        ] {
            self.call(0, work, 0, input(what, &[num(n)]), false);
        }
    }

    /// A program of random instructions that then saves its whole stack.
    fn program(&mut self) -> Vec<u8> {
        const ONE: &[u8] = &[0x15, 0x19, 0x1e, 0x35, 0x51, 0x54, 0x5c];
        const TWO: &[u8] = &[
            0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x0a, 0x0b, 0x10, 0x11, 0x12, 0x13, 0x14,
            0x16, 0x17, 0x18, 0x1a, 0x1b, 0x1c, 0x1d,
        ];
        const NONE: &[u8] = &[
            0x30, 0x32, 0x33, 0x34, 0x36, 0x38, 0x3d, 0x41, 0x42, 0x43, 0x46, 0x47, 0x58, 0x59,
            0x5f,
        ];
        let mut code: Vec<u8> = Vec::new();
        let mut depth = 0usize;
        fn small(code: &mut Vec<u8>, n: u64) {
            code.push(0x61);
            code.extend((n as u16).to_be_bytes());
        }
        for _ in 0..20 + self.rng.below(60) {
            match self.rng.below(16) {
                0..=3 => {
                    let word = self.rng.word().to_big_endian();
                    let skip = word.iter().take_while(|b| **b == 0).count().min(31);
                    code.push(0x60 + (31 - skip) as u8);
                    code.extend(&word[skip..]);
                    depth += 1;
                }
                4 => {
                    code.push(NONE[self.rng.below(NONE.len() as u64) as usize]);
                    depth += 1;
                }
                5 if depth >= 1 => {
                    let op = ONE[self.rng.below(ONE.len() as u64) as usize];
                    if matches!(op, 0x35 | 0x51 | 0x54 | 0x5c) {
                        // An address or key that fits.
                        let n = self.rng.below(if op < 0x52 { 200 } else { 8 });
                        small(&mut code, n);
                        depth += 1;
                    }
                    code.push(op);
                }
                6..=9 if depth >= 2 => {
                    code.push(TWO[self.rng.below(TWO.len() as u64) as usize]);
                    depth -= 1;
                }
                10 if depth >= 3 => {
                    code.push([0x08, 0x09][self.rng.below(2) as usize]);
                    depth -= 2;
                }
                11 if depth >= 1 => {
                    let n = self.rng.below(200);
                    small(&mut code, n);
                    code.push([0x52, 0x53][self.rng.below(2) as usize]);
                    depth -= 1;
                }
                12 if depth >= 1 => {
                    let n = self.rng.below(8);
                    small(&mut code, n);
                    code.push([0x55, 0x5d][self.rng.below(2) as usize]);
                    depth -= 1;
                }
                13 => {
                    // Hash, or copy: from memory, call data or the code itself.
                    for _ in 0..3 {
                        let n = self.rng.below(120);
                        small(&mut code, n);
                    }
                    let op = [0x20, 0x37, 0x39, 0x5e][self.rng.below(4) as usize];
                    if op == 0x20 {
                        code.push(0x50);
                        depth += 1;
                    }
                    code.push(op);
                }
                14 if depth >= 1 => {
                    let most = depth.min(16) as u64;
                    if self.rng.one_in(2) || depth < 2 {
                        code.push(0x80 + self.rng.below(most) as u8);
                        depth += 1;
                    } else {
                        code.push(0x90 + self.rng.below((depth - 1).min(16) as u64) as u8);
                    }
                }
                15 if depth >= 1 => {
                    // Skip something, depending on the top of the stack.
                    let hidden = 1 + self.rng.below(4);
                    let to = code.len() as u64 + 4 + hidden * 2;
                    small(&mut code, to);
                    code.push(0x57);
                    for _ in 0..hidden {
                        code.extend([0x5f, 0x50]);
                    }
                    code.push(0x5b);
                    depth -= 1;
                }
                _ => {}
            }
        }
        if self.rng.one_in(4) {
            // Break it somewhere.
            let at = self.rng.below(code.len() as u64) as usize;
            code[at] = [0x50, 0x56, 0x5b, 0xfe, 0xfd, 0x0c, 0x01, 0xf3][self.rng.below(8) as usize];
        }
        if self.rng.one_in(3) && depth >= 2 {
            code.extend([0x60, 0x40, 0x60, 0x10, 0xa2]); // LOG2
            depth -= 2;
        }
        for key in 8..(8 + depth.min(8)) as u8 {
            code.extend([0x60, key, 0x55]);
        }
        code.extend([0x60, 0xff, 0x5f, 0xf3]);
        code
    }

    fn programs(&mut self) {
        for n in 0..12 {
            if n % 3 == 0 {
                self.next_block();
            }
            let code = self.program();
            // A constructor that returns the program.
            let mut init = vec![0x61];
            init.extend((code.len() as u16).to_be_bytes());
            init.extend([0x80, 0x60, 0x0b, 0x5f, 0x39, 0x5f, 0xf3, 0x00]);
            assert_eq!(init.len(), 11);
            init.extend(&code);
            let from = self.someone();
            let contract = self.deploy(from, 0, init, vec![], vec![]).expect("deploys");
            for _ in 0..3 {
                let from = self.someone();
                let mut data = self.rng.word().to_big_endian().to_vec();
                data.extend(self.rng.word().to_big_endian());
                data.truncate(self.rng.below(65) as usize);
                let value = self.rng.below(3);
                self.call(from, contract, value, data, true);
            }
            self.contracts.clear();
        }
    }
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let pvm = args[0] == "pvm";
    let (first, runs): (u64, u64) = (args[1].parse().unwrap(), args[2].parse().unwrap());
    let mut built = include_str!("../../contracts/built.txt")
        .lines()
        .map(|line| {
            let part: Vec<_> = line.split(' ').collect();
            let code = |i: usize| hex::decode(part[i]).unwrap();
            (part[0].to_string(), (code(1), code(2)))
        })
        .collect::<BTreeMap<_, _>>();
    let rust = include_bytes!("../../rust-contract/work.polkavm").to_vec();
    built.insert("WorkInRust".into(), (built["Work"].0.clone(), rust));
    for seed in first..first + runs {
        println!("R {seed}");
        let mut genesis = RuntimeGenesisConfig::default();
        genesis.mining.rules.maturity = 2;
        let mut chain: sp_io::TestExternalities = genesis.build_storage().unwrap().into();
        chain.execute_with(|| {
            let mut world = World {
                pvm,
                rng: Rng(seed),
                built: built.clone(),
                people: (1..=4).map(|n| Pair::from_seed(&[n; 32])).collect(),
                contracts: vec![],
                height: 0,
                // The engine makes one atomic unit for its own account at the start.
                issued: 1,
                answer: vec![],
            };
            world.open();
            // Everyone mines a little first, so there is IANI to spend.
            for _ in 0..200 {
                world.next_block();
            }
            if pvm {
                // A contract that makes others needs their code to be there.
                for (name, (_, code)) in world.built.clone() {
                    let call = pallet_revive::Call::upload_code {
                        code,
                        storage_deposit_limit: DEPOSIT,
                    };
                    Executive::apply_extrinsic(sign(&world.people[3], RuntimeCall::Revive(call)))
                        .unwrap()
                        .unwrap_or_else(|why| panic!("{name}: {why:?}"));
                    world.next_block();
                }
            }
            world.town();
            if !pvm {
                world.contracts.clear();
                world.programs();
            }
            world.close();
        });
    }
}
