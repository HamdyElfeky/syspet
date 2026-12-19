# Bug stories (at least 3 per team)

> Only **real** bugs that happened to us, with a **real screenshot** of the error.
> One section per story. Each member owns the section with their number, so four people can
> edit this file in different branches without merge conflicts. Do not edit someone else's section.
>
> Places where bugs like to hide in this project (use them as hints when debugging, do not
> copy them as stories unless they really happened to you):
> CPU% from a single `/proc/stat` reading · `bash` cannot compare decimals · `yes` loading only one
> core of a multi-core VM · `journalctl` showing nothing without the `adm` group · a half-written JSON
> read by the browser · the browser caching `latest.json` · the dashboard's own animations keeping the
> CPU above the sleep line · CSS `transform` replacing an SVG `transform` attribute · `ss` printing an
> extra "Netid" column with `-tu` · `sort`/`comm` locale order · Ctrl+C leaving `sleep` children alive.

---

## Story 1 - Member 1 (Amr)

**The error (screenshot):** `screenshots/bug1.png`

### Story 1 - Member 1 (Amr)
- **What broke:** When running the CPU stress experiment (`./collector/stress.sh cpu 120`) inside the Kali Linux VirtualBox VM, the entire VM froze, the laptop fans spiked loudly, and `awk` returned only the CSV header with zero data rows (`timestamp,epoch,...`) after interrupting the run.
- **Why it happened:** Two separate issues happened at the same time:
  1. The Kali VM was allocated **14 vCPUs** (`14 Processors` in VirtualBox settings), so `stress.sh cpu` spawned `14 x 'yes > /dev/null'`, saturating all host CPU cores and starving Windows and the browser.
  2. `collector.sh` (started by `./start.sh`) had stopped about 15 seconds before the interrupted CPU run (`last row 22:13:58` vs. `CPU start 22:14:13`), so nothing was being written to `data/history.csv` during that window.
- **How I fixed it:**
  1. Interrupted the stuck run (`Ctrl+C`), cleaned up leftover processes with `./collector/stress.sh clean`, and confirmed `collector.sh` was actually running via `./start.sh` in the first terminal before running the stress tests in the second terminal.
  2. Verified live logging with `tail -n 5 data/history.csv` before starting `disk 60`, `mem 60`, and `fds 90`, which all recorded cleanly (`HUNGRY` at 92.0% disk / 93.2% memory, and `FEVERISH` above 25,000 open FDs).
  3. Recommended lowering VirtualBox CPU allocation from 14 to 2–4 vCPUs and using shorter durations (`cpu 30`–`45`) so the host stays responsive during CPU stress tests.


---

## Story 2 - Member 2 (Hamdy)

**The error (screenshot):** `screenshots/bug2.png`

```text
Popup: SysPet guard dog: PROC
Unknown process 'x-www-browser' (pid 52649, user hamdy) is using 94.1% CPU
Mood: Scared  \(O v O)/ !!
Nilo says: "Wrong password! That was not you... was it?"

From data/alerts.log:
2026-12-18 19:35:05|1797615305|ALERT|guard|PROC|Unknown process 'x-www-browser' (pid 2154, user hamdy) is using 69.6% CPU
2026-12-18 20:06:44|1797617204|ALERT|guard|PROC|Unknown process 'x-www-browser' (pid 52649, user hamdy) is using 94.1% CPU

From data/guard.json (at 2026-12-18 20:08:59):
"scared": false, "scared_hold_s": 120, "last_event_epoch": 1797617204
{"name":"logins","status":"ok","detail":"no failed logins (journalctl)"}
```

**What we thought it was:** A real failed login attempt (because Nilo literally said `"Wrong password! That was not you... was it?"`) or a rogue process pinning the CPU at `94.1%` while the dashboard CPU tile showed only `1.2%`.

**What it really was:** Three things happening together (verified in `data/alerts.log`, `data/guard.json`, `guard/guard.sh`, and `faces/scared.txt`):
1. **False positive in `guard/guard.sh:46` (`KNOWN_PROCS`):** The allowlist includes `firefox-esr` and `firefox`, but omits `x-www-browser` (the `ps comm` name Firefox uses on Kali Linux). Because `ps %CPU` is a lifetime average over process age (and calculated per single core out of `400%` on a 4-vCPU VM), launching Firefox briefly exceeded `HIGH_CPU_PCT=50` and fired a `PROC` alert while the later 5-second collector sample had already calmed down to `1.2%`.
2. **Hardcoded mood message in `faces/scared.txt:7`:** The line `SAYS=Wrong password! That was not you... was it?` is displayed for *every* `Scared` state—even when the real trigger is `PROC` rather than `AUTH` (the guard card itself still showed `guard.scared_reason`).
3. **Hold timer working as designed:** `scared` stayed active while inside `scared_hold_s: 120` (around 59s after `20:06:44` when the screenshot was taken) and cleared automatically to `false` by `20:08:59`.

*(Separate PR #4 review bug also fixed earlier: `guard/guard.sh` lines `173` and `236` used `[ ! -s "$baseline" ]` instead of `[ ! -f "$baseline" ]`, so a 0-byte `ports.baseline` silently saved the first opened port as the baseline instead of raising an `ALERT`. Fixed to `! -f` while keeping `! -s` on line `128` for the `journalctl` cursor, verified with `nc -l -p 4444` / `5555`, and merged into `face` via `38cd892`.)*

**The fix (not applied in the code yet):** Documented post-merge without modifying `main` (recommended code fix: add `x-www-browser` to `KNOWN_PROCS` in `guard/guard.sh:46` and change `faces/scared.txt:7` to a trigger-neutral line such as `SAYS=Guard dog barked! Check the alert - was that you?`).

**What we learned:**
- Always verify `alerts.log` and `guard.json` before panicking over a scary UI message.
- On Linux, `ps %CPU` measures cumulative per-core CPU over process lifetime, so newly launched browsers spike high and differ from `collector`'s 5-second system-wide `/proc/stat` percentage.
- Process allowlists need the distro's actual `ps comm` name (`x-www-browser` on Kali), and shared mood text in `faces/*.txt` should never assume only one cause when multiple triggers map to the same mood.

## Story 3 - Member 3 (Abdelrahman)

**The error (screenshot):**

```

```

**What we thought it was:**

**What it really was:**

**The fix (commit `<hash>`):**

**What we learned:**

---

## Story 4 - Member 4 (Mahmoud)

**The error (screenshot):** 

```text
su: Authentication failure
SysPet guard dog: LOGIN
2 failed login attempt(s): FAILED SU (to root)
```

**What we thought it was:**

At first, I thought the failed login might indicate a problem with the guard or the Linux authentication system.

**What it really was:**

The `su root` command failed because the root password was incorrect. This was an expected security event, and the SysPet guard successfully detected it and displayed a LOGIN alert on the dashboard.

**The fix (commit `<hash>`):**

No code fix was required. I continued running the experiments using my normal user account and verified that the guard detected the failed login correctly.

**What we learned:**

I learned that a security monitoring system should detect and report suspicious authentication attempts, even when they do not result in successful access. I also learned how to verify guard alerts through the terminal logs and the dashboard.
