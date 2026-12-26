//! Public accounts identify the owner until private coins exist.
use codec::{Decode, DecodeWithMemTracking, Encode};

/// Rewards are indexed by opening height. Seller proceeds accrue per listing.
/// A refund is identified by the listing and its cumulative refunded unit count.
#[derive(
    Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Encode, Decode, DecodeWithMemTracking,
)]
#[cfg_attr(feature = "scale-info", derive(scale_info::TypeInfo))]
pub enum Claim {
    Reward(u64),
    Seller(u64),
    Refund(u64, u64),
}

impl Claim {
    pub fn open(self, height: u64) -> bool {
        !matches!(self, Self::Reward(first) if height < first)
    }
}

pub fn accrue(balance: u128, amount: u128) -> Option<u128> {
    balance.checked_add(amount)
}
