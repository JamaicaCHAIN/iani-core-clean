//! The node compiles its runtime with wasmtime, and a contract engine runs
//! inside that. This does the same with wasmi, so the times can be set beside
//! those `node.py` prints for the engine under trial.
use std::time::Instant;
use wasmtime::{Engine, Instance, Module, Store};

fn main() {
    let guest = std::fs::read(std::env::args().nth(1).expect("the guest")).unwrap();
    println!("the guest is {} KB", guest.len() / 1024);
    let engine = Engine::default();
    let module = Module::new(&engine, guest).unwrap();
    let mut store = Store::new(&engine, ());
    let made = Instance::new(&mut store, &module, &[]).unwrap();
    let sums = made.get_typed_func::<u64, u64>(&mut store, "sums").unwrap();
    for n in [0, 0, 1_000, 10_000, 100_000] {
        let start = Instant::now();
        let answer = sums.call(&mut store, n).unwrap();
        println!("sums({n}) = {answer:016x} in {:.2} ms", start.elapsed().as_secs_f64() * 1e3);
    }
}
