# Run a node on Windows

This guide is for running `iani-node` on an ordinary 64-bit Windows 10 or Windows 11 desktop. It covers only what is specific to Windows and builds on [Run a node](running-a-node.md), which explains the test-network rules, general flags, key and CLI wallet commands, and how nodes discover each other.

> **Not yet tested on Windows:** The steps in this guide have not yet been tried on a real Windows PC. Every command, flag, path, download, and log message was checked against the code and workflows in this repository (`node/`, `tools/tester-kit/`, and `.github/workflows/tester-kit.yml`); the items under [Still to check on Windows](#still-to-check-on-windows) still need hands-on testing.

## What you need

- **64-bit Windows 10 or Windows 11.**
- **Memory:** At least 4 GB of RAM for a non-mining node or 1 mining thread (the node uses a 256 MB RandomX cache to check blocks, plus about 256 MB per mining thread, on top of Windows itself).
- **Disk space:** Under 1 GB to download and run the prebuilt Tester kit, plus room for the chain as it grows. For building from source, see [Run a node](running-a-node.md) for the required disk space and build time.
- **Power:** Keep laptops and desktops plugged in while mining; mining keeps the CPU busy and makes the computer warm.

## Get the node

### Option A: Download the Tester kit (recommended for most people)

The Tester kit includes `iani-node.exe`, a bundled `node.exe` launcher (`Start IANI.cmd`), and the Microsoft C++ runtime DLLs it needs, with no developer tools required.

1. Download `IANI-for-Windows.zip` from the [tester-kit release](https://github.com/JamaicaCHAIN/iani-core-clean/releases/tag/tester-kit) (no GitHub account is needed).
2. *(Optional)* To verify the download against `SHA256SUMS.txt` from the same release, open **PowerShell** in your `Downloads` folder and compare the hash:
   ```powershell
   Get-FileHash .\IANI-for-Windows.zip -Algorithm SHA256
   ```
3. Right-click `IANI-for-Windows.zip`, choose **Extract All...**, and click **Extract**. Do not run anything directly from inside the zip preview window.

### Option B: Build from source on Windows

Install the tools listed in [Run a node](running-a-node.md) and [Build guide](build.md) in this Windows order:

1. Install [Visual Studio Build Tools](https://visualstudio.microsoft.com/downloads/) and select the **Desktop development with C++** workload (which includes CMake).
2. Install [Rust](https://rustup.rs) (`rustup-init.exe`) after Visual Studio Build Tools so Rust finds the MSVC C++ linker.
3. Install [Strawberry Perl](https://strawberryperl.com).
4. Download the `win64` zip from [protoc releases](https://github.com/protocolbuffers/protobuf/releases), extract it (for example to `C:\protoc`), and add its `bin` folder (`C:\protoc\bin`) to your user `Path` in Windows **Edit the system environment variables** -> **Environment Variables**.
5. Install [Git for Windows](https://git-scm.com/download/win) if you do not have `git`.
6. Open a **new** PowerShell or Command Prompt window (so it picks up the updated `Path`), then clone and build:
   ```powershell
   git clone https://github.com/JamaicaCHAIN/iani-core-clean
   cd iani-core-clean
   cargo build --release --locked -p iani-node
   ```
   The finished program is `target\release\iani-node.exe`.

## Start the node

### With the Tester kit

1. Open the extracted folder, open the `IANI` folder inside it, and double-click `Start IANI` (`Start IANI.cmd`).
2. If Windows shows **"Windows protected your PC"** (SmartScreen), see [Common problems and fixes](#common-problems-and-fixes).
3. If Windows Defender Firewall pops up, choose **Cancel** unless you want other computers to initiate connections into yours (see [Firewall prompts](#firewall-prompts)).
4. A text window opens and asks for a **JOIN CODE** (optional; press **Enter** to skip if you are only connecting on your home network). Keep this window open — closing it stops the node.
5. When asked for an **ADDRESS** to mine test IANI, paste a receiving address from your wallet (it starts with `5`) and press **Enter**, or press **Enter** to skip and only check blocks. (If a wallet page was added under `app\wallet`, `Start IANI` opens it at `http://127.0.0.1:8080`; otherwise you can also generate an address with `iani-node.exe key generate` as shown in [Run a node](running-a-node.md).)

### Directly from PowerShell or Command Prompt

Use the commands in [Run a node](running-a-node.md), adjusting for Windows shells:

- In **PowerShell**, prefix a program in the current folder with `.\` (for example `.\iani-node.exe` inside `target\release\` or `app\`). In **Command Prompt**, `iani-node.exe` works without `.\`.
- If you save `key generate` output in PowerShell with `>`, PowerShell writes UTF-16 text by default, which `iani-node.exe wallet --key-file` accepts. Write your 12-word secret phrase on paper and never share or commit the key file.

## Join other nodes

[Run a node — Finding other nodes](running-a-node.md#finding-other-nodes) explains local discovery, saved peers (`peers.txt`), `--bootnodes`, `--dns-seed`, and `--open-port`. On Windows:

- **Tester kit:** Paste the join code (`/ip4/ADDRESS/tcp/30333/ws/p2p/IDENTITY` or `/dns/...`) when `Start IANI` prompts for it, or paste it on its own line in `network.txt` inside the `IANI` folder before double-clicking `Start IANI`.
- **Command line (`iani-node.exe`):** Pass `--bootnodes`, `--dns-seed`, or `--open-port` as shown in [Run a node — Finding other nodes](running-a-node.md#finding-other-nodes).

To let another computer on your home Wi-Fi or LAN join your Windows node:

1. Find your Windows PC's local IP address by running `ipconfig` in PowerShell or Command Prompt and looking for **IPv4 Address** (for example `192.168.1.25`).
2. Copy your node's identity (`Local node identity is: 12D3Koo...`) from the startup lines in the terminal (or from `data\node.log` in the Tester kit).
3. Give the other computer `/ip4/YOUR_IPv4_ADDRESS/tcp/30333/ws/p2p/YOUR_IDENTITY`, and allow `iani-node.exe` on **Private networks** in Windows Defender Firewall.

## Mine with a chosen number of threads

By default, `--mine` uses `1` CPU thread. Add `--threads N` (where `N` is a whole number) alongside `--mine` (see [Run a node](running-a-node.md) for `--mine` usage and the 256 MB-per-thread memory note):

```powershell
.\iani-node.exe --mine YOUR_ADDRESS --threads 4 --allow-private-ip --no-telemetry
```

- `--threads` requires `--mine`.
- To see how many cores and how much free RAM your PC has, press `Ctrl + Shift + Esc` to open **Task Manager**, go to **Performance** -> **CPU** (check **Cores** / **Logical processors**) and **Memory**. Starting with half your cores leaves the desktop responsive for normal use.
- Mining threads wait while the node is still catching up and start hashing once the node is synced.
- **Tester kit note:** `Start IANI` uses the default `1` thread. To choose `--threads`, run `.\app\iani-node.exe` directly from PowerShell inside the `IANI` folder with `--base-path data\chain`:
  ```powershell
  .\app\iani-node.exe --base-path data\chain --mine YOUR_ADDRESS --threads 2 --allow-private-ip --no-telemetry
  ```

## Check that it is in sync

For the first-run genesis block check, see [Run a node — Which network you join](running-a-node.md#which-network-you-join). While running:

- **In the Tester kit window:** Every 10 seconds when the status changes, it prints a line like:
  `Block 42, connected to 2 other computers`
  While it is still catching up, the line ends with `, catching up`. Once `, catching up` is gone, at least 1 other computer is connected, and the block number keeps climbing and matches the other nodes, you are in sync.
- **In PowerShell or Command Prompt:** Every few seconds `iani-node.exe` prints a status line:
  - Still syncing: `Syncing ... bps, target=#..., (N peers), best: #... (...), ...`
  - In sync: `Idle (N peers), best: #... (...), ...`
  Check that `N peers` is at least `1`, the state says `Idle`, and `best: #...` (number and short hash) matches another node on the network.
- **Optional PowerShell check (local RPC):** While the node is running on the same PC, you can query its local RPC port (`127.0.0.1:9944`):
  ```powershell
  Invoke-RestMethod -Method Post -Uri http://127.0.0.1:9944 -ContentType 'application/json' -Body '{"jsonrpc":"2.0","id":1,"method":"system_health","params":[]}'
  ```
  `peers` should be `1` or more and `isSyncing` should be `False`.

## Stop the node

- **Tester kit (`Start IANI`):** Close the text window (or click in it and press `Ctrl + C`). Closing it stops `iani-node.exe`.
- **PowerShell or Command Prompt:** Click in the window and press `Ctrl + C` once, then wait a few seconds for the node to close its database cleanly. If Command Prompt asks `Terminate batch job (Y/N)?`, type `Y` and press **Enter**.

Avoid ending `iani-node.exe` with Task Manager unless it is completely frozen, so the database is not interrupted mid-write.

## Where its data lives

- **Tester kit:** Everything stays inside the extracted `IANI\data\` folder:
  - `data\chain\` — chain database and saved peers (`chains\jamaica_lab_1\network\peers.txt`)
  - `data\join-code.txt` — saved join code
  - `data\address.txt` — saved mining reward address
  - `data\node.log` — node log
  To uninstall the Tester kit, close it and delete the `IANI` folder.
- **Running `iani-node.exe` directly (without `--base-path`):** Windows stores the data in:
  ```text
  %LOCALAPPDATA%\iani-node.exe\data
  ```
  (`C:\Users\<YourName>\AppData\Local\iani-node.exe\data`). Because `AppData` is hidden by default in File Explorer, press `Win + R`, paste `%LOCALAPPDATA%\iani-node.exe\data`, and press **Enter** to open it. Inside it, chain data and `network\peers.txt` live under `chains\jamaica_lab_1\` (see [Run a node — Which network you join](running-a-node.md#which-network-you-join) for why that subfolder starts with `jamaica_` and how to reuse data from an older `jamaica-node` build with `--base-path`).
  - Use `--base-path D:\iani-data` to store chain data in another folder or drive.
  - To wipe the local chain database and start fresh, stop the node and run `.\iani-node.exe purge-chain`.

## Common problems and fixes

### Firewall prompts

When `iani-node.exe` starts, **Windows Defender Firewall** may ask whether to allow it to communicate on Private or Public networks:

- **Joining others only (outbound):** Click **Cancel**. Outbound connections to a join code / `--bootnodes` and local RPC (`127.0.0.1:9944`) work without a firewall exception.
- **Letting other computers connect to yours (inbound on TCP port `30333`):** Tick **Private networks** (leave **Public networks** unticked unless you know you need it) and click **Allow access**.
- **If you clicked Cancel earlier and now want inbound connections:** Open **Windows Security** -> **Firewall & network protection** -> **Allow an app through firewall** -> **Change settings**, find `iani-node.exe` (or click **Allow another app...** and browse to it), and enable **Private**.
- **Same Wi-Fi nodes do not find each other:** Windows sets some home Wi-Fi networks to **Public**, which blocks local discovery. In **Settings** -> **Network & internet** -> **Wi-Fi** (or **Ethernet**) -> your network's properties, set **Network profile type** to **Private**.

### Other common issues

- **"Windows protected your PC" (SmartScreen):** `iani-node.exe` is not code-signed yet. Make sure you got it from the official release (or verified its SHA-256 hash) or someone you trust, then click **More info** -> **Run anyway**.
- **Antivirus blocks or deletes `iani-node.exe`:** Do **not** turn your antivirus off. Stop and report it (or build from source yourself).
- **"The app folder is missing" when opening `Start IANI`:** You opened `Start IANI.cmd` from inside the `.zip` file without extracting it. Right-click `IANI-for-Windows.zip` -> **Extract All...** -> **Extract**, then open `Start IANI` from the `IANI` folder inside the extracted folder.
- **Missing `VCRUNTIME140.dll` or `MSVCP140.dll`:** Do not move `iani-node.exe` out of the Tester kit's `app\` folder, which ships those Microsoft C++ runtime DLLs alongside it. If you built or copied `iani-node.exe` onto another Windows PC without Visual Studio Build Tools, install the Microsoft Visual C++ Redistributable (x64).
- **`0 peers` or "not connected to another computer yet":**
  - Include `--allow-private-ip` when connecting on a home or private network.
  - Check that the join code / `--bootnodes` address has no extra spaces or missing characters and looks like `/ip4/ADDRESS/tcp/30333/ws/p2p/12D3Koo...` (or `/dns/...`).
  - If joining over the internet, the other node must be reachable on TCP port `30333`. If your own router blocks `--open-port` or your ISP shares one IPv4 address across homes (CGNAT), your node can still connect out to reachable peers, but others cannot initiate connections to you.
- **`RandomX cannot run on this machine` or out-of-memory error while mining:** Lower `--threads` (for example `--threads 1`) or remove `--mine` to run without mining.
- **Blocks rejected or node fails to sync due to clock drift:** Blocks more than 10 minutes ahead of your clock are rejected. Open **Settings** -> **Time & language** -> **Date & time**, turn on **Set time automatically**, and click **Sync now**.
- **Computer gets warm or goes to sleep:** Keep laptops plugged in while mining. If Windows sleeps, mining pauses and resumes when it wakes; adjust **Settings** -> **System** -> **Power & battery** if you want it to stay awake.
- **Build errors on Windows:**
  - `protoc` not found: add `protoc`'s `bin` folder to `Path` and open a new terminal.
  - OpenSSL / Perl errors: install [Strawberry Perl](https://strawberryperl.com) and open a new terminal.
  - `link.exe` not found: install Visual Studio Build Tools with **Desktop development with C++**.
  - Long path errors: clone into a short path such as `C:\src\iani-core-clean`.

## Still to check on Windows

These steps need hands-on testing on a real Windows 10 and Windows 11 desktop:

- Downloading `IANI-for-Windows.zip`, checking `SHA256SUMS.txt` with `Get-FileHash`, extracting, and stepping through SmartScreen and Windows Defender Firewall prompts.
- Running `Start IANI.cmd` interactively (join code prompt, mining address prompt, status lines, and stopping by closing the window).
- Building `iani-node.exe` from source on Windows 10/11 and running it directly in PowerShell and Command Prompt with `--threads`, `--bootnodes`, `purge-chain`, and `Ctrl + C`.
- Verifying the default `%LOCALAPPDATA%\iani-node.exe\data` path, the `Invoke-RestMethod` RPC check on `http://127.0.0.1:9944`, and firewall behavior for inbound LAN connections on port `30333`.
