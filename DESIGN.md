# SysPet - DESIGN.md

> Our five design choices (Section 4 of the project sheet). Written in Stage 1,
> updated as we learned. `git log -p DESIGN.md` shows how they changed.
>
> All numbers below come from our Kali VirtualBox runs in `evidence/stress-diary/` (`member2-hamdy.md`, `member4-mahmoud.md`, Amr's `b55de37` & `8a3efe4`).

## The creature: Nilo

| | |
|---|---|
| **Name** | **Nilo** (registered in Stage 1 on `28/11/2026`) |
| **What** | A small, round, deep-navy penguin with big teal anime eyes, pink cheeks, one curly feather on top, and a red scarf with yellow stripes that he never takes off |
| **Why it is ours** | Our own design. It is not Tux (Linux's penguin), not Pingu and not any other cartoon penguin: different colours, different body shape, the scarf, the feather curl and the anime eyes |
| **Where** | `web/index.html` (animated SVG), `faces/*.txt` (ASCII faces) |

---

## A. Log format

**Choice: CSV with a header line, comma separated, one line per sample, every `INTERVAL` seconds (5 s).**

```
timestamp,epoch,cpu_pct,load1,mem_pct,mem_avail_pct,disk_used_pct,disk_free_pct,net_rx_kbs,net_tx_kbs,procs,zombies,open_fds,extra,status
2026-12-02 19:50:01,1764697801,12.4,0.31,41.0,59.0,63.2,36.8,1.2,0.4,212,0,9876,9876,OK
2026-12-02 19:50:06,1764697806,97.9,1.84,41.2,58.8,63.2,36.8,0.9,0.3,214,0,9880,9880,TIRED
```

| Field | Source | Why we keep it |
|---|---|---|
| `timestamp` | `printf '%(...)T'` | humans read it in the diary |
| `epoch` | seconds since 1970 | the brain and the report do maths on time |
| `cpu_pct` | `/proc/stat` difference between two samples | Tired |
| `load1` | `/proc/loadavg` | Tired (second rule) |
| `mem_pct`, `mem_avail_pct` | `/proc/meminfo` (`MemAvailable`) | Hungry (RAM) |
| `disk_used_pct`, `disk_free_pct` | `df -P -k /` | Hungry (disk) |
| `net_rx_kbs`, `net_tx_kbs` | `/proc/net/dev` difference, without `lo` | Nilo's habit + Sleeping |
| `procs`, `zombies`, `open_fds` | `/proc`, `ps`, `/proc/sys/fs/file-nr` | always logged, so we can switch the extra metric later |
| `extra` | the metric chosen in `EXTRA_METRIC` | Feverish |
| `status` | `OK` or flags joined with `+`, e.g. `TIRED+HUNGRY` | the report's mood timeline |

**Why CSV and not JSON Lines:** `awk -F,` reads it directly (the brain is in awk), a spreadsheet opens it,
and every line has the same columns. The header lets the brain and the web page find columns
**by name**, so adding a column does not break them. If the header changes, the collector moves the old file to
`history.csv.<epoch>.bak` so one file never mixes two formats.

**Alerts** use a second, pipe-separated format (`data/alerts.log`) because a message can contain commas:

```
2026-12-02 19:50:06|1764697806|WARN|senses|CPU|CPU at 97.9% (tired line 70%) - Nilo is tired
2026-12-02 19:52:40|1764697960|ALERT|guard|PORT|New listening port tcp 0.0.0.0:4444 (process: nc)
```
`date|epoch|LEVEL|source|CODE|message`. Levels: `WARN` (a line was crossed), `INFO` (back to normal), `ALERT` (security).

---

## B. Thresholds (from our stress diary)

All of them live in **`collector/thresholds.conf`** (one file, read by both the collector and the brain).

| Mood | Rule | Idle on our VM | Under stress | Our line | Reason |
|---|---|---|---|---|---|
| Tired | `cpu_pct >= CPU_TIRED_PCT` | `0.96%` closed / `11.29%` open (Hamdy); `0.4-3.5%` (Amr) | `96.24%` avg excl. first tick, peak `100.0%` (Hamdy `cpu 120`); peak `98.9%` (Mahmoud `cpu 60`) | **70%** | kept at 70% (confirmed by Amr & Mahmoud; Hamdy noted 80% as extra headroom): idle stays far below, `yes` per core goes far above, and 70 leaves room for brief spikes such as opening Firefox (`94.1%` per-core `ps %CPU` in `guard`, ~`23.5%` of 4 vCPUs; system settled to `1.2%`) |
| Tired | `load1 >= 1.5 x CPUs` | `0.21-0.49` (`0.39` avg open; `0.02-0.06` long idle, Hamdy) | peak `9.05` on 4 vCPUs (`WARN` at `6.14`, Hamdy); peak `8.14` on 6 vCPUs (Mahmoud) | **1.5 x nproc** | load > number of CPUs means processes are waiting (`6.00` on 4 vCPUs, `9.00` on 6 vCPUs) |
| Hungry | `disk_free_pct <= 10` | `36.3%` free (Hamdy, `9.5G / 28G`); `61.1%` free (Mahmoud, `27G / 47G`); `28G / 47G` free in `df -h /` (Amr, `~36.8%` in `b55de37`) | **`8.0%` free** (`92.0%` used, `HUNGRY`, Amr `stress.sh disk 60`; same `8.0%` from `36.2%`, Hamdy `stress.sh disk 120`) | **10%** | below 10% Kali starts failing `apt upgrade`; cleanly triggered `HUNGRY` during `disk 60` |
| Hungry | `mem_avail_pct <= 10` | `66.95%` avg free open / `77.6-77.7%` closed (Hamdy); `~82-83%` free (`17-18%` used, Amr) | **`6.8-6.9%` free** (`93.1-93.2%` used, `HUNGRY`; `OK` at `82.3%` used, Amr `stress.sh mem 60`); **`7.9-9.7%` free** from `70.0%` (`HUNGRY`, Hamdy `stress.sh mem 120`) | **10%** | keeps normal desktop use safely `OK` while catching real memory exhaustion (Hamdy idle swap stayed `0 / 1588 MB`; swap onset during `mem 60` was not logged) |
| Feverish | `open_fds >= 25000` | `5737-5741` closed / `7257-7262` open (Hamdy); `5753-7469` (Amr); `7465-7536` (Mahmoud) | crossed **`25,000`** (`stress.sh fds 90`, Amr; screenshot `m1-fds-1.png` on `senses`) | **25000** | idle + Firefox stays around `7,257-7,536` handles; only a leak/attack opens thousands more |
| Sleeping | CPU < 15% and net < 50 KB/s for 3 min | `11.29%` avg with the dashboard open (`7.7-13.6%`, Hamdy) | - | **15%** | the dashboard's own animations cost `~10.33%` CPU in the VM (`11.29%` open vs `0.96%` closed; `python3` stayed at `0.1%` in `ps`) |
| Scared | any guard-dog event, held 120 s | - | - | **1 event** | one failed login is already suspicious on a single-user VM |
| Worried | brain predicts a line will be crossed within 30 min | - | `stress.sh disk-trend` | - | see choice of the brain below |

**Priority when several moods are true:** Scared > Feverish > Hungry > Tired > Worried > Sleeping > Happy
(`web/js/config.js`, `PRIORITY`). Security first, then real problems, then predicted problems, then rest.

**Alerts are edge-triggered**: a line in `alerts.log` only when a threshold is *crossed* (and an `INFO`
line when it goes back), not every 5 seconds while it stays high.

### The brain's method (why it fits our data)
* **Baseline** = mean and standard deviation of the last 24 h: "what is normal for this VM".
* **Forecast** = least-squares straight line over the last 10 minutes, projected 30 minutes ahead,
  **only if the line fits well (R² >= 0.6)**. Otherwise the brain uses the **10-minute moving average**.
* Why: in Hamdy's post-recovery `data/brain.log` (`2026-12-18 19:56-19:58`), steady `Free disk` stayed flat (`R² = 0.00`, `average -> 36.30%`), while a one-time drop after closing Firefox made `Free RAM` (`R² = 0.66-0.73`) and `open_fds` (`R² = 0.67-0.75`) extrapolate to clamped extremes (`100.00%` free RAM and `0.00` open FDs). Meanwhile `CPU` varied with `R² = 0.53-0.60`: at `19:58:04`, fitting a straight line (`R² = 0.60`) predicted **`0.00%`** CPU, which is nonsense. R² decides automatically which method each metric deserves, and the reason sentence says which one was used. *(Abdelrahman's `member3-abdelrahman.md` on `main` still holds the blank template; his `disk-trend` R² reading should be appended once recorded.)*

---

## C. Personality

* **Name:** Nilo. **Talks** in short, dramatic, slightly food-obsessed sentences ("My bowl is empty...
  not a single free block left for a fish"). Each mood has 4 sentences in `faces/<mood>.txt`, written by
  the member who drew that face.
* **Habit:** when the network is busy (`rx + tx >= NET_BUSY_KBS`), Nilo **flaps his flippers as if he
  could fly** and little **packet-fish** swim across the screen.
* **Time of day (bonus):** the sky behind him changes (morning, day, evening, night with moon and stars),
  he greets you differently, and **between 00:00 and 06:00 he goes to sleep** if nothing is wrong.
* **Look:** hand-drawn sticker style (dark outlines, cream belly) and a small scene per mood. No text sits on the picture: what Nilo says is shown in one line under it ("Nilo says: ..."), changing every 9 s.
* **The beak is the mouth:** there is no separate mouth. The beak stays closed when Nilo is hungry, worried or sleeping, and opens (dark inside + tongue) when he laughs (happy), pants (tired), screams (scared) or holds the thermometer (feverish).
* **Animations per mood** (`web/css/pet.css`):

| Mood | ASCII | What the SVG does |
|---|---|---|
| Happy | `(^v^)` | `^ ^` laughing eyes, open beak, hops and kicks a foot, waves, sparkles and music notes |
| Tired | `(=v=);` | flipper on his head, heavy eyelids, pants with tongue out, sweat drops, a "phew" puff, sags |
| Hungry | `(o v o)~` | sits at a table with fork and knife up, angry brows, stares at an EMPTY plate, drools, tummy growls |
| Feverish | `(>v<)~*` | in a pink armchair under a knitted blanket, ice bag on the head, `> <` eyes, red glow, thermometer in the beak, shivers, heat waves |
| Scared | `\(O v O)/!!` | flippers up, tiny pupils, trembles, screaming beak pumps up to 2.2x its size |
| Worried | `(._v_.)?` | hugs a teddy bear, eyes dart left and right, fidgets, bobbing `?!`, one sweat drop |
| Sleeping | `(-v-) zZ` | tucked into bed under a knitted blanket that rises as he breathes, closed eyes, floating Zzz |

---

## D. Extra metric (our Kali VM has no temperature sensor)

**Choice: open file handles system-wide** - the first number of `/proc/sys/fs/file-nr`.

* **Why it means "fever":** every program that leaks files or sockets, a fork bomb, or a scanner
  opening thousands of connections makes it climb. Like a fever, it is a sign that something inside
  is working abnormally, even if CPU looks fine.
* **Readable without root**, always present in a VM, changes only when something really happens
  (idle stays within `5,737-5,741` closed / `7,257-7,262` open on Hamdy's VM, `5,753-7,469` on Amr's VM, and `7,465-7,536` on Mahmoud's VM).
* **Stress test:** `./collector/stress.sh fds` opens enough `/dev/null` handles to pass the line.
* Alternatives we kept switchable in `EXTRA_METRIC`: `zombies` (rarely non-zero, hard to show),
  `procs` (too noisy when compiling), `temp` (only on real hardware). On a member's laptop with a sensor
  we can set `EXTRA_METRIC="temp"` and `FEVER_THRESHOLD=80`.

---

## E. Report style

`web/report.html` - built in the browser from `history.csv` and `alerts.log`, styled with
`css/report.css`, printable to PDF:

1. **Header** band with user@host, OS, kernel, sample count and time range; window selector (15/30/60/180 min).
2. **Six summary cards**: average/peak CPU, peak load, lowest free RAM, lowest free disk, peak extra metric,
   % of time happy. A card turns red if its line was crossed.
3. **Mood timeline**: one coloured block per sample.
4. **Charts** (`<canvas>`, no library): CPU / free RAM / free disk with our threshold lines; extra metric
   with the fever line; network in/out.
5. **Table**: one row per 5 minutes (avg & max CPU, max load, min free RAM and disk, max extra, net, worst mood).
6. **Alerts** of the window, the **brain's** latest reason, and **pet memory** (worst day of the week)
   plus **achievements** ("One hour without a fever", "Nobody broke in", "Full belly").

---

## Architecture (no Docker - native on Kali)

```
 /proc /sys df ps  ──► collector/collector.sh ──► data/history.csv ──► brain/predict.sh ──► data/prediction.json
                                │            └──► data/latest.json                                   │
                                └──► data/alerts.log ◄── guard/guard.sh ──► data/guard.json           │
 journalctl ss ps sha256sum ────────────────────────────────┘                                         │
                                                                                                      ▼
 start.sh ── python3 -m http.server 127.0.0.1:8000 ──► web/index.html + web/report.html (read data/*)
```
All four services run as the normal user; only `data/` is written.
