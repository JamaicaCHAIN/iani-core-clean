//! Threads that look for a nonce.

use std::{thread, time::Duration};

use codec::Encode;
use futures::executor::block_on;
use iani_pow::{Algorithm, HasherContext, Mode};
use iani_runtime::opaque::Block;
use sc_consensus::JustificationSyncLink;
use sc_consensus_pow::MiningHandle;

use crate::pow::{input, meets, RandomX};

pub fn start<L>(handle: MiningHandle<Block, RandomX, L>, pow: RandomX, threads: u8, mode: Mode)
where
    L: JustificationSyncLink<Block> + 'static,
{
    let hashers = HasherContext::new(Algorithm::RandomX, mode).on_fallback(|err| {
        log::warn!(
            "RandomX fast mode could not create the ~2 GiB dataset ({err}); falling back to light mode (256 MiB per thread)"
        );
    });
    for index in 0..threads {
        let (handle, pow, hashers) = (handle.clone(), pow.clone(), hashers.clone());
        thread::Builder::new()
            .name(format!("miner-{index}"))
            .spawn(move || mine(&handle, &pow, &hashers, index))
            .expect("the system can start a thread");
    }
}

fn mine<L: JustificationSyncLink<Block>>(
    handle: &MiningHandle<Block, RandomX, L>,
    pow: &RandomX,
    hashers: &HasherContext,
    index: u8,
) {
    let mut hasher = hashers.hasher();
    loop {
        let version = handle.version();
        // Nothing to do while the node is still catching up.
        let Some(work) = handle.metadata() else {
            thread::sleep(Duration::from_millis(200));
            continue;
        };
        let (key, target) = match (pow.key(work.best_hash), pow.target(work.best_hash)) {
            (Ok(key), Ok(target)) => (key, target),
            (Err(e), _) | (_, Err(e)) => {
                log::warn!("Cannot prepare mining work: {e}");
                thread::sleep(Duration::from_secs(1));
                continue;
            }
        };
        // Each thread searches its own 2^56 nonces.
        let mut nonce = u64::from(index) << 56;
        while handle.version() == version {
            match hasher.hash(&key, &input(&work.pre_hash, nonce)) {
                Ok(hash) if meets(&hash, target) => {
                    block_on(handle.submit(nonce.encode()));
                    break;
                }
                Ok(_) => nonce += 1,
                Err(e) => {
                    log::error!("RandomX cannot run on this machine, mining stopped: {e}");
                    return;
                }
            }
        }
    }
}
