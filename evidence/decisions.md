# Decision log

> For each main component: the options we considered, our choice, and **why, in our own words**.
> Each owner writes their section (different sections = no merge conflicts).
> The first rows are filled with the decisions already visible in the code; rewrite them in your
> own words and add the ones you made yourself (with the date).

---

## Team-wide (written together in Stage 1)

| Date | Decision | Options | Choice | Why |
|---|---|---|---|---|
| | How to run without Docker | systemd user units · tmux · one bash launcher | `start.sh` with `setsid` + PID files | one command like `docker compose up`, Ctrl+C stops everything, nothing to install |
| | Creature | cat · robot · camel · penguin | Nilo the penguin | `__` (your reason) |
| | Extra metric for the VM | zombies · open files · process count · USB devices | open file handles | `__` (your reason, with the numbers from your diary) |
| | Who decides the mood | one big script · each part writes its own verdict | each part writes a verdict (`latest.json`, `guard.json`, `prediction.json`), the page picks by priority | matches the 4 parts of the sheet, each member can test their part alone |

---

## The senses - Member 1 (Amr)

### Member 1 - Amr - **Thresholds decision (`collector/thresholds.conf`):** Kept the current default thresholds unchanged. Based on the Kali Linux `data/history.csv` runs, idle usage stayed well below the limits (`CPU` ~0.4%–3.5%, `MEM` ~17%–18%, `DISK` ~36.8%, `open_fds` ~7,469 — all `OK`). Under stress, each mood triggered cleanly at the expected point: `DISK` hit `92.0%` used (`8.0%` free → `HUNGRY`), `MEM` transitioned from `OK` at `82.3%` to `HUNGRY` at `93.1%–93.2%` (`6.8%–6.9%` available), and `FDS` crossed the `25,000` fever line during `fds 90`.

- **Decision:** Run the `syspet` stress experiments **one at a time** in a dedicated second terminal, starting with the lighter tests (`disk 60`, `mem 60`, `fds 90`) and using a **VirtualBox Shared Folder** (`/mnt/syspet` mounted via `vboxsf`) to sync the updated `main` branch into Kali instead of relying on VM internet access.
- **Why:**
  - The Kali VM had a Bridged Wi-Fi network adapter issue (`Realtek RTL8852BE WiFi 6`) that prevented reliable DHCP/internet connectivity for pulling updates directly inside Kali. Using `git pull` on Windows and copying the files via a VirtualBox Shared Folder kept the project unblocked without changing the VM networking stack mid-session.
  - Running multiple stress commands together—or running `cpu 120` with 14 vCPUs—starved both the host and guest OS, making it impossible to observe Nilo's mood transitions or capture clean screenshots. Running them sequentially with `./collector/stress.sh clean` afterward produced clean, isolated CSV windows in `data/history.csv`.

---

## The face & skeleton - Member 2 (Hamdy)

| Date | Decision | Options | Choice | Why |
|---|---|---|---|---|
| 2026-12-02 | How the page gets data | a backend API · reading the files directly | static files from `python3 -m http.server` | Zero extra frameworks or dependencies: `collector`, `brain`, and `guard` already write JSON/CSV into `data/`, and the browser polls them with `fetch(..., { cache: "no-store" })` to avoid stale cached readings. Measured at ~`0.1%` CPU in `ps` (`0.96%` total VM CPU with the browser closed). |
| 2026-12-02 | Pet drawing | images · canvas · inline SVG + CSS | inline SVG + CSS keyframes | Stays sharp at any window size, loads with no external assets, and lets CSS mood classes (`.mood-scared`, `.mood-tired`, etc.) animate eyes, flippers, sweat drops, and the round `O` beak using `data-moods`. |
| 2026-12-02 | Sleeping rule | CPU only · CPU + network · time of day | CPU + network for 3 min, and night hours | Prevents Nilo from falling asleep during brief quiet gaps or active downloads while matching real night-time idle periods; keeping this logic in `web/js/mood.js` keeps `collector` focused on raw metrics. |
| 2026-12-02 | Report | bash-generated HTML · page built in JS | page built in JS from the CSV, printable | Reuses `data/history.csv` on demand with no duplicate HTML files or cron jobs, always reflects the latest last-hour charts, mood timeline, and alerts, and prints cleanly from the browser. |
| 2026-12-02 | Web server bind | 0.0.0.0 · 127.0.0.1 | 127.0.0.1 | Restricts the dashboard and `data/` files to the local Kali VM only instead of exposing system metrics and logs to the entire LAN via `0.0.0.0`. |
| 2026-12-18 | CPU Tired threshold | keep 70% · raise to 80% · raise to 90% | Recommend `80%` (pending team edit in `collector/thresholds.conf`; keep LOAD at `6.00`) | On `hamdy@kali-hamdy` (4 vCPUs), steady idle averaged `0.96%` CPU closed / `11.29%` with Firefox open, while `stress.sh cpu 120` averaged `96.24%` (excluding the initial `12.5%` tick) and hit `load1 = 9.05`. `70%` and `6.00` both triggered cleanly, while `80%` adds headroom against brief VM/browser startup spikes (pre-stress 365 rows averaged `19.17%` with spikes). |
| 2026-12-18 | Empty `ports.baseline` guard check | `! -s` · `! -f` | `! -f` on lines `173` & `236` (kept `! -s` on line `128` for `journalctl` cursor) | An empty 0-byte `ports.baseline` caused `! -s` to treat the first opened port as baseline instead of raising an `ALERT`; `! -f` initializes the baseline only when the file does not exist. |
| 2026-12-18 | Post-merge `x-www-browser` & `scared.txt` findings | patch `main` immediately · document in bug stories | Document post-merge without touching `main` | Both issues are low-risk (false-positive `PROC` alert on Firefox launch and hardcoded `SAYS=` text in `faces/scared.txt`); documenting them keeps `main` stable before submission. |

## The brain - Member 3 (Abdelrahman)

| Date | Decision | Options | Choice | Why |
|---|---|---|---|---|
| | Language | bash + awk · JavaScript | bash + awk | |
| | Prediction method | moving average · linear trend · both | trend if R² >= 0.6, else moving average | |
| | Window / horizon | | 10 min window, 30 min horizon | |
| | Baseline | whole history · last 24 h | last 24 h | |

---

## The guard dog - Member 4 (Mahmoud)

| Date | Decision | Options | Choice | Why |
|---|---|---|---|---|
| 2026-12-18 | Failed-login source | `/var/log/auth.log` · `journalctl` | `journalctl` (auth.log as fallback) | Kali Linux does not have rsyslog enabled by default, so journalctl provides a reliable way to monitor authentication events. |
| 2026-12-18 | Not counting a failure twice | `--since` time · cursor | `--cursor-file` | A cursor remembers the last processed journal entry, preventing the same failed login from triggering repeated alerts. |
| 2026-12-18 | Ports to watch | TCP · TCP + UDP | TCP (UDP switchable) | TCP listening ports are useful for detecting unexpected services. Keeping UDP switchable allows additional monitoring when needed. |
| 2026-12-18 | Which processes are "known" | none · a whitelist | whitelist in `KNOWN_PROCS` | A whitelist helps distinguish expected system processes from unknown processes and reduces unnecessary alerts. |
| 2026-12-18 | Files to hash | `/etc/shadow` (needs root) · user-readable files | user-readable files | The guard should operate without root privileges, following the principle of least privilege. |
| 2026-12-18 | Running as root | allowed · refused | refused | Running as a normal user reduces security risks and prevents unnecessary elevated privileges. |

### Step 18 — False Alarm Investigation

- Tested SysPet on my Kali Linux machine during normal usage.
- Observed three CPU alerts involving the `head` process.
- Investigated the reported PIDs; all three processes had already terminated.
- No changes were made to `KNOWN_PROCS` because the false alarm was not conclusively verified.
- Further investigation may be required.