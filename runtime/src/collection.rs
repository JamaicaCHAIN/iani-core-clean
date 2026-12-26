//! Reject unavailable collections before charging the ordinary transaction
//! fee or advancing the nonce. Dispatch repeats the check before payment.
use crate::{Runtime, RuntimeCall, RuntimeOrigin, System};
use codec::{Decode, DecodeWithMemTracking, Encode};
use frame_support::{traits::OriginTrait, weights::Weight};
use pallet_iani_goods::{Call, Claim, Payouts};
use sp_runtime::{
    impl_tx_ext_default,
    traits::{DispatchInfoOf, TransactionExtension, ValidateResult},
    transaction_validity::{InvalidTransaction, TransactionSource},
};

#[derive(
    Debug, Clone, Eq, PartialEq, Encode, Decode, DecodeWithMemTracking, scale_info::TypeInfo,
)]
pub struct CheckCollection;

impl TransactionExtension<RuntimeCall> for CheckCollection {
    const IDENTIFIER: &'static str = "CheckCollection";
    type Implicit = ();
    type Val = ();
    type Pre = ();

    fn weight(&self, _: &RuntimeCall) -> Weight {
        // The collect call's storage allowance includes this lookup.
        Weight::zero()
    }

    fn validate(
        &self,
        origin: RuntimeOrigin,
        call: &RuntimeCall,
        _: &DispatchInfoOf<RuntimeCall>,
        _: usize,
        _: (),
        _: &impl Encode,
        _: TransactionSource,
    ) -> ValidateResult<(), RuntimeCall> {
        if let RuntimeCall::Goods(Call::collect { claim }) = call {
            let who = origin.as_signer().ok_or(InvalidTransaction::BadSigner)?;
            let record = match claim {
                Claim::Reward(h) => pallet_iani_mining::Rewards::<Runtime>::get(h),
                _ => Payouts::<Runtime>::get(claim),
            };
            if !claim.open(System::block_number().into())
                || !record.is_some_and(|(owner, _)| &owner == who)
            {
                return Err(InvalidTransaction::Call.into());
            }
        }
        Ok((Default::default(), (), origin))
    }
    impl_tx_ext_default!(RuntimeCall; prepare);
}
