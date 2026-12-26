//! A signed collection pays the ordinary fee from its backing account.
//! Only the current nonce can enter the pool, even for a new account.
use crate::{
    AccountId, Balance, Balances, Goods, Mining, Nonce, Runtime, RuntimeCall, RuntimeOrigin,
    System, TransactionPayment,
};
use alloc::vec;
use codec::{Decode, DecodeWithMemTracking, Encode};
use frame_support::{
    dispatch::{DispatchInfo, PostDispatchInfo},
    traits::{
        fungible::{Balanced, Credit},
        tokens::{Fortitude, Precision, Preservation},
        Imbalance, OriginTrait,
    },
    weights::Weight,
};
use pallet_iani_goods::{Call, Claim, Payouts};
use pallet_iani_mining::{FeesToMiner, Rewards};
use pallet_transaction_payment::{FungibleAdapter, OnChargeTransaction, TxCreditHold};
use sp_runtime::{
    traits::{TransactionExtension, ValidateResult},
    transaction_validity::{
        InvalidTransaction, TransactionSource, TransactionValidityError, ValidTransaction,
    },
    DispatchResult,
};

type OrdinaryNonce = frame_system::CheckNonce<Runtime>;
type OrdinaryPayment = FungibleAdapter<Balances, FeesToMiner<Runtime>>;

#[derive(
    Debug, Clone, Eq, PartialEq, Encode, Decode, DecodeWithMemTracking, scale_info::TypeInfo,
)]
pub struct CheckCollection(#[codec(compact)] pub Nonce);

/// Keeps the account's transaction count after its balance reaches zero.
///
/// The SDK deletes an account that nothing refers to, count included. Its next
/// transaction would then start from zero again, and anyone could resend an old
/// signed one. One reference, added with the first transaction, prevents that.
/// Nothing removes it. An account that has never signed has no count to lose.
fn remember(who: &AccountId) {
    if System::sufficients(who) == 0 {
        System::inc_sufficients(who);
    }
}

impl TransactionExtension<RuntimeCall> for CheckCollection {
    const IDENTIFIER: &'static str = "CheckCollection";
    type Implicit = ();
    type Val = AccountId;
    type Pre = Option<AccountId>;

    fn weight(&self, call: &RuntimeCall) -> Weight {
        OrdinaryNonce::from(self.0).weight(call)
    }

    fn validate(
        &self,
        origin: RuntimeOrigin,
        call: &RuntimeCall,
        _: &DispatchInfo,
        _: usize,
        _: (),
        _: &impl Encode,
        _: TransactionSource,
    ) -> ValidateResult<AccountId, RuntimeCall> {
        let who = origin.as_signer().ok_or(InvalidTransaction::BadSigner)?;
        let validity = if let RuntimeCall::Goods(Call::collect { claim }) = call {
            let current = System::account_nonce(who);
            if self.0 < current {
                return Err(InvalidTransaction::Stale.into());
            }
            if self.0 > current {
                return Err(InvalidTransaction::Future.into());
            }
            // Same nonce tag as ordinary transactions. Also conflict across
            // revalidation if another transaction advanced the owner's nonce.
            ValidTransaction {
                provides: vec![(who, self.0).encode(), (b"iani/collect", claim).encode()],
                ..Default::default()
            }
        } else {
            let tags = OrdinaryNonce::validate_nonce_for_account(who, self.0)?;
            ValidTransaction {
                provides: tags.provides,
                requires: tags.requires,
                ..Default::default()
            }
        };
        Ok((validity, who.clone(), origin))
    }

    fn prepare(
        self,
        who: AccountId,
        _: &RuntimeOrigin,
        call: &RuntimeCall,
        _: &DispatchInfo,
        _: usize,
    ) -> Result<Self::Pre, TransactionValidityError> {
        if matches!(call, RuntimeCall::Goods(Call::collect { .. })) {
            Ok(Some(who))
        } else {
            OrdinaryNonce::prepare_nonce_for_account(&who, self.0)?;
            // Before the fee or the call can empty the account.
            remember(&who);
            Ok(None)
        }
    }

    fn post_dispatch_details(
        pre: Self::Pre,
        _: &DispatchInfo,
        _: &PostDispatchInfo,
        _: usize,
        result: &DispatchResult,
    ) -> Result<Weight, TransactionValidityError> {
        if let Some(who) = pre {
            // A failed payout must invalidate the transaction, including its fee.
            if result.is_err() {
                return Err(InvalidTransaction::Payment.into());
            }
            // Exactly the fee can leave a new account empty. Its count still
            // has to advance, because a seller's record can be filled again.
            remember(&who);
            System::inc_account_nonce(who);
        }
        Ok(Weight::zero())
    }
}

pub struct Payment;

impl TxCreditHold<Runtime> for Payment {
    type Credit = <OrdinaryPayment as TxCreditHold<Runtime>>::Credit;
}

fn remainder(
    who: &AccountId,
    claim: Claim,
    fee: Balance,
) -> Result<Balance, TransactionValidityError> {
    if !claim.open(System::block_number().into()) {
        return Err(InvalidTransaction::Call.into());
    }
    let record = match claim {
        Claim::Reward(h) => Rewards::<Runtime>::get(h),
        _ => Payouts::<Runtime>::get(claim),
    };
    let (_, gross) = record
        .filter(|(owner, _)| owner == who)
        .ok_or(InvalidTransaction::Call)?;
    gross
        .checked_sub(fee)
        .ok_or(InvalidTransaction::Payment.into())
}

impl OnChargeTransaction<Runtime> for Payment {
    type Balance = Balance;
    type LiquidityInfo = Option<Credit<AccountId, Balances>>;

    fn can_withdraw_fee(
        who: &AccountId,
        call: &RuntimeCall,
        info: &DispatchInfo,
        fee: Balance,
        tip: Balance,
    ) -> Result<(), TransactionValidityError> {
        if let RuntimeCall::Goods(Call::collect { claim }) = call {
            return remainder(who, *claim, fee).map(|_| ());
        }
        <OrdinaryPayment as OnChargeTransaction<Runtime>>::can_withdraw_fee(
            who, call, info, fee, tip,
        )
    }

    fn withdraw_fee(
        who: &AccountId,
        call: &RuntimeCall,
        info: &DispatchInfo,
        fee: Balance,
        tip: Balance,
    ) -> Result<Self::LiquidityInfo, TransactionValidityError> {
        let RuntimeCall::Goods(Call::collect { claim }) = call else {
            return <OrdinaryPayment as OnChargeTransaction<Runtime>>::withdraw_fee(
                who, call, info, fee, tip,
            );
        };
        let net = remainder(who, *claim, fee)?;
        let source = match claim {
            Claim::Reward(_) => Mining::pot(),
            _ => Goods::escrow(),
        };
        let credit = Balances::withdraw(
            &source,
            fee,
            Precision::Exact,
            Preservation::Expendable,
            Fortitude::Polite,
        )
        .map_err(|_| InvalidTransaction::Payment)?;
        // Dispatch consumes the remainder, including a zero remainder.
        match claim {
            Claim::Reward(h) => Rewards::<Runtime>::insert(h, (who, net)),
            _ => Payouts::<Runtime>::insert(claim, (who, net)),
        }
        let (tip, inclusion) = credit.split(tip);
        TransactionPayment::deposit_txfee(inclusion);
        Ok(Some(tip))
    }

    fn correct_and_deposit_fee(
        who: &AccountId,
        info: &DispatchInfo,
        post: &PostDispatchInfo,
        fee: Balance,
        tip: Balance,
        paid: Self::LiquidityInfo,
    ) -> Result<(), TransactionValidityError> {
        <OrdinaryPayment as OnChargeTransaction<Runtime>>::correct_and_deposit_fee(
            who, info, post, fee, tip, paid,
        )
    }
}
