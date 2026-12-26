#!/usr/bin/env python3
"""Starts the trial node, mines, deploys three builds of the Work contract in
real blocks, calls them, and times them. The network is thrown away after.

    python3 node.py [folder]

Give it a folder to keep the network in, and it carries on there next time.
"""
import contextlib, json, subprocess, sys, tempfile, time, urllib.request

SIGN = "target/release/examples/sign"
PORT = 9966


def rpc(method, *params):
    body = json.dumps({"jsonrpc": "2.0", "id": 1, "method": method, "params": params}).encode()
    req = urllib.request.Request(f"http://127.0.0.1:{PORT}", body, {"Content-Type": "application/json"})
    out = json.load(urllib.request.urlopen(req, timeout=60))
    if "error" in out:
        raise RuntimeError(out["error"])
    return out["result"]


def sign(*args):
    return subprocess.check_output([SIGN, *map(str, args)], text=True).split()


def compact(b, at):
    """Reads one compact number of the chain's encoding."""
    kind = b[at] & 3
    if kind < 3:
        size = 1 << kind
        return int.from_bytes(b[at:at + size], "little") >> 2, at + size
    size = (b[at] >> 2) + 4
    return int.from_bytes(b[at + 1:at + 1 + size], "little"), at + 1 + size


def word(n):
    return f"{n:064x}"


def height():
    return int(rpc("chain_getHeader")["number"], 16)


def until(what, test, limit):
    end = time.time() + limit
    while time.time() < end:
        try:
            if test():
                return
        except OSError:
            pass
        time.sleep(1)
    sys.exit(f"gave up waiting for {what}")


def dry_run(who, contract, data):
    """Runs a call on the node without a transaction. Returns seconds, the time
    the engine charged for, and what came back."""
    args = who + contract + "00" * 16 + "00" + "00" + f"{len(data) // 2 << 2:02x}" + data
    start = time.time()
    out = bytes.fromhex(rpc("state_call", "ReviveApi_call", "0x" + args)[2:])
    return time.time() - start, compact(out, 0)[0] / 1e12, out


def main():
    ss58, who = sign("account", 1)
    built = {w[0]: w[1:] for w in map(str.split, open("contracts/built.txt"))}
    codes = {
        "Solidity on the Ethereum machine": built["Work"][0],
        "Solidity on PolkaVM": built["Work"][1],
        "Rust on PolkaVM": open("rust-contract/work.polkavm", "rb").read().hex(),
    }
    keep = contextlib.nullcontext(sys.argv[1]) if sys.argv[1:] else tempfile.TemporaryDirectory()
    with keep as home, open("target/node.log", "w") as log:
        node = subprocess.Popen(
            ["target/release/iani-node", "--chain", "lab-from-source", "--mine", ss58, "--base-path", home,
             "--rpc-port", str(PORT), "--no-telemetry", "--no-mdns", "--no-prometheus"],
            stdout=log, stderr=log)
        try:
            until("the node", lambda: height() >= 0, 60)
            print("mining until there is IANI to spend", flush=True)
            until("block 22", lambda: height() >= 22, 900)
            genesis = rpc("chain_getBlockHash", 0)
            # The supply is stored under twox128("Balances") + twox128("TotalIssuance").
            supply = "0xc2261276cc9d1f8598ea4b6a74b15c2f57c875e4cff74148e4628f264b974c80"
            made = rpc("state_getStorage", supply, genesis)
            if int(made or "0x0", 16):
                sys.exit(f"IANI existed before anything was mined: {made}")
            count = lambda: rpc("system_accountNextIndex", ss58)
            contracts = {}

            def included(before, by):
                until("a transaction", lambda: count() >= before + by, 300)

            for name, code in codes.items():
                nonce = count()
                address, tx = sign("deploy", 1, genesis, nonce, 5_000_000_000, code)
                rpc("author_submitExtrinsic", tx)
                contracts[name] = address
                # Deploying counts twice: once as a transaction, once for the contract.
                included(nonce, 2)
            for address in contracts.values():
                nonce = count()
                [tx] = sign("call", 1, genesis, nonce, 20_000_000_000, address, "74e3fb3e" + word(5))
                rpc("author_submitExtrinsic", tx)
            # The count includes waiting transactions, so look for an empty pool.
            until("the calls", lambda: rpc("author_pendingExtrinsics") == [], 300)
            print(f"3 contracts deployed and called in mined blocks, now at block {height()}")
            for name, address in contracts.items():
                out = dry_run(who, address, "89b75816" + word(4))[2]
                if word(5) not in out.hex():
                    sys.exit(f"{name} did not keep what it was told: {out.hex()}")
            print("each kept what it was told")
            for what, selector, sizes in [("sums", "1f564a45", [0, 1_000, 10_000]), ("hashes", "501895ae", [1_000])]:
                for n in sizes:
                    for name, address in contracts.items():
                        runs = [dry_run(who, address, selector + word(n)) for _ in range(5)]
                        took = min(r[0] for r in runs)
                        print(f"{what}({n}) {name}: {took * 1e3:.1f} ms, charged as {runs[0][1] * 1e3:.1f} ms")
            took, charged, _ = dry_run(who, contracts["Solidity on the Ethereum machine"], "9ff9a603")
            print(f"a contract that never ends: stopped after {took:.1f} s, charged as {charged:.1f} s")
        finally:
            node.terminate()
            node.wait()


main()
