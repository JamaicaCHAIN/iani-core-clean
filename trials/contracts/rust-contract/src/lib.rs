//! The same contract as `Work` in `contracts/Tricks.sol`, in Rust, answering
//! the same calls. For PolkaVM it is a whole contract. For WebAssembly only its
//! sums are exported, to time an engine of that kind on the same work.
#![no_std]

#[panic_handler]
fn panic(_: &core::panic::PanicInfo) -> ! {
    loop {}
}

/// 256-bit numbers as four 64-bit parts, lowest first.
type Word = [u64; 4];

fn from_u64(n: u64) -> Word {
    [n, 0, 0, 0]
}

fn add(a: Word, b: Word) -> Word {
    let mut out = [0; 4];
    let mut carry = 0;
    for i in 0..4 {
        let sum = u128::from(a[i]) + u128::from(b[i]) + carry;
        out[i] = sum as u64;
        carry = sum >> 64;
    }
    out
}

fn times(a: Word, b: u64) -> Word {
    let mut out = [0; 4];
    let mut carry = 0;
    for i in 0..4 {
        let product = u128::from(a[i]) * u128::from(b) + carry;
        out[i] = product as u64;
        carry = product >> 64;
    }
    out
}

fn sums(n: u64) -> Word {
    let mut x = [0; 4];
    for i in 0..n {
        x = add(times(x, 1664525), from_u64(i));
    }
    x
}

#[cfg(target_arch = "wasm32")]
#[no_mangle]
pub extern "C" fn sums_mixed(n: u64) -> u64 {
    // All four parts, or the compiler would skip most of the work.
    sums(n).iter().fold(0, |all, part| all ^ part)
}

#[cfg(target_arch = "riscv64")]
mod contract {
    use super::{from_u64, sums, Word};
    use pallet_revive_uapi::{HostFn, HostFnImpl as api, ReturnFlags, StorageFlags};

    fn bytes(w: Word) -> [u8; 32] {
        let mut out = [0; 32];
        for i in 0..4 {
            out[24 - 8 * i..32 - 8 * i].copy_from_slice(&w[i].to_be_bytes());
        }
        out
    }

    fn refuse() -> ! {
        api::return_value(ReturnFlags::REVERT, &[])
    }

    /// Where Solidity's mappings keep things: keccak(key, slot).
    fn place(key: u64) -> [u8; 32] {
        let mut both = [0; 64];
        both[..32].copy_from_slice(&bytes(from_u64(key)));
        let mut out = [0; 32];
        api::hash_keccak_256(&both, &mut out);
        out
    }

    #[no_mangle]
    #[polkavm_derive::polkavm_export]
    pub extern "C" fn deploy() {}

    #[no_mangle]
    #[polkavm_derive::polkavm_export]
    pub extern "C" fn call() {
        let mut value = [0; 32];
        api::value_transferred(&mut value);
        if api::call_data_size() < 36 || value != [0; 32] {
            refuse();
        }
        let mut input = [0; 36];
        api::call_data_copy(&mut input, 0);
        if input[4..28] != [0; 24] {
            refuse();
        }
        let n = u64::from_be_bytes(input[28..].try_into().unwrap());
        let done = |out: &[u8]| api::return_value(ReturnFlags::empty(), out);
        match [input[0], input[1], input[2], input[3]] {
            SUMS => done(&bytes(sums(n))),
            HASHES => {
                let mut both = [0; 64];
                for i in 0..n {
                    both[32..].copy_from_slice(&bytes(from_u64(i)));
                    let mut hash = [0; 32];
                    api::hash_keccak_256(&both, &mut hash);
                    both[..32].copy_from_slice(&hash);
                }
                done(&both[..32])
            }
            WRITES => {
                for i in 0..n {
                    api::set_storage_or_clear(StorageFlags::empty(), &place(i), &bytes(from_u64(i + 1)));
                }
                done(&[])
            }
            KEPT => {
                let mut out = [0; 32];
                api::get_storage_or_zero(StorageFlags::empty(), &place(n), &mut out);
                done(&out)
            }
            _ => refuse(),
        }
    }

    // The first four bytes of keccak(name and argument types).
    const SUMS: [u8; 4] = [0x1f, 0x56, 0x4a, 0x45];
    const HASHES: [u8; 4] = [0x50, 0x18, 0x95, 0xae];
    const WRITES: [u8; 4] = [0x74, 0xe3, 0xfb, 0x3e];
    const KEPT: [u8; 4] = [0x89, 0xb7, 0x58, 0x16];
}
