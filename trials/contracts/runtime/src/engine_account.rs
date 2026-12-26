//! Trial: opens the engine's own account before the engine starts.
//!
//! At genesis the engine makes one atomic unit of IANI if its account does not
//! exist yet. Only mining may create IANI, so the account is opened empty first
//! and the engine leaves it alone. This pallet must have a lower number
//! than the engine in the runtime, because genesis runs in that order.

pub use pallet::*;

#[frame_support::pallet]
pub mod pallet {
    use frame_support::pallet_prelude::*;

    #[pallet::pallet]
    pub struct Pallet<T>(_);

    #[pallet::config]
    pub trait Config: frame_system::Config + pallet_revive::Config {}

    #[pallet::genesis_config]
    #[derive(frame_support::DefaultNoBound)]
    pub struct GenesisConfig<T: Config> {
        #[serde(skip)]
        _config: core::marker::PhantomData<T>,
    }

    #[pallet::genesis_build]
    impl<T: Config> BuildGenesisConfig for GenesisConfig<T> {
        fn build(&self) {
            frame_system::Pallet::<T>::inc_providers(&pallet_revive::Pallet::<T>::account_id());
        }
    }
}
