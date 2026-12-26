//! What the engine offers that IANI does not want stays out of reach.

use frame_support::traits::Contains;
use iani_runtime::{AccountId, Allowed, Runtime, RuntimeCall};
use pallet_revive::Call;
use sp_core::{H160, H256};

fn allowed(call: Call<Runtime>) -> bool {
    Allowed::contains(&RuntimeCall::Revive(call))
}

#[test]
fn nobody_can_replace_a_contract_or_act_for_another() {
    let (dest, code_hash) = (H160::zero(), H256::zero());
    assert!(!allowed(Call::set_code { dest, code_hash }));
    let accounts: Vec<AccountId> = vec![];
    assert!(!allowed(Call::batch_map_accounts { accounts }));
    let payload = vec![];
    assert!(!allowed(Call::eth_transact { payload }));
    let inner = RuntimeCall::System(frame_system::Call::set_code { code: vec![] });
    assert!(!allowed(Call::dispatch_as_fallback_account {
        call: Box::new(inner.into())
    }));
}

#[test]
fn anyone_can_deploy_and_call() {
    let weight_limit = Default::default();
    assert!(allowed(Call::call {
        dest: H160::zero(),
        value: 0,
        weight_limit,
        storage_deposit_limit: 0,
        data: vec![],
    }));
    let code_hash = H256::zero();
    assert!(allowed(Call::remove_code { code_hash }));
}

/// Ethereum's tools count 18 decimals and IANI has 8. The engine's setting for
/// that is a `u32`, and the 10^10 it would take does not fit.
#[test]
fn ethereum_decimals_do_not_fit() {
    assert!(u32::try_from(10u64.pow(18 - 8)).is_err());
}
