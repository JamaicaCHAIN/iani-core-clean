//! Runs the Rust contract's sums inside wasmi, counting fuel as a chain must.
use wasmi::{Config, Engine, Linker, Module, Store};

#[no_mangle]
pub extern "C" fn sums(n: u64) -> u64 {
    let mut config = Config::default();
    config.consume_fuel(true);
    let engine = Engine::new(&config);
    let module = Module::new(&engine, include_bytes!("../../../rust-contract/work.wasm")).unwrap();
    let mut store = Store::new(&engine, ());
    store.set_fuel(u64::MAX).unwrap();
    let made = Linker::<()>::new(&engine).instantiate_and_start(&mut store, &module).unwrap();
    let run = made.get_typed_func::<u64, u64>(&store, "sums_mixed").unwrap();
    run.call(&mut store, n).unwrap()
}
