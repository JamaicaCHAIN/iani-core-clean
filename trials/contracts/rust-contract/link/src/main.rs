//! link <compiled contract> <output>
//!
//! `polkatool link` cannot choose the engine's own instruction set, so this
//! calls the same linker and does.
use polkavm_linker::{program_from_elf, Config, TargetInstructionSet};

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut config = Config::default();
    config.set_strip(true);
    config.set_optimize(true);
    let elf = std::fs::read(&args[1]).expect("a compiled contract");
    let program = program_from_elf(config, TargetInstructionSet::ReviveV1, &elf).expect("links");
    std::fs::write(&args[2], program).expect("can write");
}
