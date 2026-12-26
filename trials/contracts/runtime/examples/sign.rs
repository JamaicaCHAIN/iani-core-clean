//! Signs contract transactions for `node.py`. The keys are made up on the spot
//! from a number, for a test network that is thrown away.
//!
//!     sign account <key>
//!     sign deploy <key> <genesis hash> <nonce> <limit> <code>
//!     sign call <key> <genesis hash> <nonce> <limit> <contract> <input>
use codec::Encode;
use frame_support::weights::Weight;
use iani_runtime::{
    Hash, Runtime, RuntimeCall, SignedPayload, TxExtension, UncheckedExtrinsic, VERSION,
};
use pallet_revive::{create1, AccountId32Mapper, AddressMapper, Call};
use sp_core::{crypto::Ss58Codec, sr25519::Pair, Pair as _, H160};
use sp_runtime::{generic::Era, AccountId32, MultiSignature};

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let bytes = |i: usize| hex::decode(args[i].trim_start_matches("0x")).unwrap();
    let pair = Pair::from_seed(&[args[1].parse().unwrap(); 32]);
    let who: AccountId32 = pair.public().into();
    let address = AccountId32Mapper::<Runtime>::to_address(&who);
    if args[0] == "account" {
        println!("{} {}", who.to_ss58check(), hex::encode(&who));
        return;
    }
    let genesis = Hash::from_slice(&bytes(2));
    let nonce: u32 = args[3].parse().unwrap();
    let weight_limit = Weight::from_parts(args[4].parse().unwrap(), 1 << 40);
    let storage_deposit_limit = 100_000_000;
    let call = RuntimeCall::Revive(if args[0] == "deploy" {
        println!("{}", hex::encode(create1(&address, nonce.into())));
        let (code, data, salt) = (bytes(5), vec![], None);
        Call::instantiate_with_code {
            value: 0,
            weight_limit,
            storage_deposit_limit,
            code,
            data,
            salt,
        }
    } else {
        let (dest, data) = (H160::from_slice(&bytes(5)), bytes(6));
        Call::call {
            dest,
            value: 0,
            weight_limit,
            storage_deposit_limit,
            data,
        }
    });
    let extension: TxExtension = (
        frame_system::CheckNonZeroSender::new(),
        frame_system::CheckSpecVersion::new(),
        frame_system::CheckTxVersion::new(),
        frame_system::CheckGenesis::new(),
        frame_system::CheckEra::from(Era::Immortal),
        frame_system::CheckNonce::from(nonce),
        frame_system::CheckWeight::new(),
        pallet_transaction_payment::ChargeTransactionPayment::from(0),
    );
    let implied = (
        (),
        VERSION.spec_version,
        VERSION.transaction_version,
        genesis,
        genesis,
        (),
        (),
        (),
    );
    let payload = SignedPayload::from_raw(call.clone(), extension.clone(), implied);
    let signature = MultiSignature::Sr25519(payload.using_encoded(|bytes| pair.sign(bytes)));
    let signed = UncheckedExtrinsic::new_signed(call, who.into(), signature, extension);
    println!("0x{}", hex::encode(signed.encode()));
}
