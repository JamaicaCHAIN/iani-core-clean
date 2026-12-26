// Compiles every contract twice: with Solidity's own compiler for the Ethereum
// machine, and with resolc for PolkaVM. Writes built.txt.
const fs = require("fs");
const path = require("path");
const solc = require("solc");
const { compile } = require("@parity/resolc");

const files = fs.readdirSync(__dirname).filter((f) => f.endsWith(".sol")).sort();
const sources = Object.fromEntries(files.map((f) => [f, { content: fs.readFileSync(path.join(__dirname, f), "utf8") }]));

const input = {
  language: "Solidity",
  sources,
  settings: {
    evmVersion: "cancun",
    optimizer: { enabled: true, runs: 200 },
    metadata: { bytecodeHash: "none", appendCBOR: false },
    outputSelection: { "*": { "*": ["evm.bytecode.object"] } },
  },
};

function check(out) {
  const bad = (out.errors ?? []).filter((e) => e.severity === "error");
  if (bad.length) throw new Error(bad.map((e) => e.formattedMessage).join("\n"));
  return out.contracts;
}

(async () => {
  const evm = check(JSON.parse(solc.compile(JSON.stringify(input))));
  const pvm = check(await compile(sources, { optimizer: { enabled: true, mode: "3" } }));
  const lines = [];
  for (const f of files)
    for (const name of Object.keys(evm[f]).sort())
      lines.push([name, evm[f][name].evm.bytecode.object, pvm[f][name].evm.bytecode.object].join(" "));
  fs.writeFileSync(path.join(__dirname, "built.txt"), lines.join("\n") + "\n");
  for (const l of lines) {
    const [name, a, b] = l.split(" ");
    console.log(`${name}: ${a.length / 2} bytes for the Ethereum machine, ${b.length / 2} for PolkaVM`);
  }
})();
