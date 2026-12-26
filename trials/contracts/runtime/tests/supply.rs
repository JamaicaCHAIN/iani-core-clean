//! Only mining creates IANI, and contracts count it in the same unit as
//! everything else.

use frame_support::{
    assert_ok,
    traits::fungible::{Inspect, InspectHold, Mutate},
};
use iani_runtime::{
    AccountId, Balance, Balances, Revive, Runtime, RuntimeEvent, RuntimeGenesisConfig,
    RuntimeOrigin, System,
};
use pallet_revive::{AccountId32Mapper, AddressMapper, HoldReason, Weight};
use sp_core::U256;
use sp_runtime::BuildStorage;

const IANI: Balance = 100_000_000;
const LIMIT: Weight = Weight::from_parts(500_000_000_000, 5_000_000);

/// A chain just started, with nothing mined.
fn chain() -> sp_io::TestExternalities {
    let storage = RuntimeGenesisConfig::default().build_storage().unwrap();
    let mut chain: sp_io::TestExternalities = storage.into();
    chain.execute_with(|| System::set_block_number(1));
    chain
}

fn compiled(name: &str, machine: usize) -> Vec<u8> {
    let line = include_str!("../../contracts/built.txt")
        .lines()
        .find(|line| line.split(' ').next() == Some(name))
        .unwrap();
    hex::decode(line.split(' ').nth(machine).unwrap()).unwrap()
}

fn word(n: impl Into<U256>) -> [u8; 32] {
    n.into().to_big_endian()
}

fn selector(signature: &str) -> [u8; 4] {
    let hash = pallet_revive::keccak_256(signature.as_bytes());
    [hash[0], hash[1], hash[2], hash[3]]
}

#[test]
fn a_new_network_starts_with_no_iani() {
    chain().execute_with(|| {
        assert_eq!(Balances::total_issuance(), 0);
        let engine = Revive::account_id();
        assert!(System::account_exists(&engine));
        assert_eq!(Balances::total_balance(&engine), 0);
    });
}

/// Sells jerk chicken at 1 IANI. The stall itself refuses any payment that is not
/// exactly its price, so it only sells if it sees the 100,000,000 it was sent.
#[test]
fn a_contract_sees_atomic_units() {
    for machine in [1, 2] {
        chain().execute_with(|| {
            let (seller, buyer) = (AccountId::new([1; 32]), AccountId::new([2; 32]));
            for who in [&seller, &buyer] {
                assert_ok!(Balances::mint_into(who, 1_000 * IANI));
            }
            let before = Balances::total_issuance();

            let paid_to = AccountId32Mapper::<Runtime>::to_address(&seller);
            let mut input = word(U256::from_big_endian(paid_to.as_bytes())).to_vec();
            for n in [160, IANI, 10, 5, 4] {
                input.extend(word(n));
            }
            input.extend([b"jerk".as_slice(), &[0; 28]].concat());
            let code = compiled("Stall", machine);
            let (code, data) = if machine == 1 {
                ([code, input].concat(), vec![])
            } else {
                (code, input)
            };
            assert_ok!(Revive::instantiate_with_code(
                RuntimeOrigin::signed(seller.clone()),
                0,
                LIMIT,
                100 * IANI,
                code,
                data,
                None,
            ));
            let stall = System::events()
                .into_iter()
                .find_map(|record| match record.event {
                    RuntimeEvent::Revive(pallet_revive::Event::Instantiated {
                        contract, ..
                    }) => Some(contract),
                    _ => None,
                })
                .unwrap();

            let buy = |value: Balance| {
                let data = [selector("buy(uint256)").as_slice(), &word(1)].concat();
                let who = RuntimeOrigin::signed(buyer.clone());
                Revive::call(who, stall, value, LIMIT, 100 * IANI, data)
            };
            assert!(buy(IANI - 1).is_err());
            assert!(buy(IANI + 1).is_err());
            assert_ok!(buy(IANI));

            assert_eq!(Revive::evm_balance(&stall), U256::from(IANI));
            assert_eq!(Balances::total_issuance(), before);
        });
    }
}

/// The engine's account holds the deposits for uploaded code. It has to manage
/// that without the unit it used to be given, and give everything back.
#[test]
fn the_engine_account_works_empty() {
    chain().execute_with(|| {
        let who = AccountId::new([1; 32]);
        assert_ok!(Balances::mint_into(&who, 1_000 * IANI));
        let code = include_bytes!("../../rust-contract/work.polkavm").to_vec();
        let code_hash = sp_core::H256(pallet_revive::keccak_256(&code));
        let origin = || RuntimeOrigin::signed(who.clone());
        let reason = HoldReason::CodeUploadDepositReserve.into();
        let engine = Revive::account_id();

        assert_ok!(Revive::upload_code(origin(), code, 100 * IANI));
        assert!(Balances::balance_on_hold(&reason, &engine) > 0);
        assert_eq!(Balances::total_issuance(), 1_000 * IANI);

        assert_ok!(Revive::remove_code(origin(), code_hash));
        assert_eq!(Balances::total_balance(&engine), 0);
        assert_eq!(Balances::total_balance(&who), 1_000 * IANI);
        assert!(System::account_exists(&engine));
    });
}
