# SysPet - DESIGN.md

> Our five design choices (Section 4 of the project sheet). Written in Stage 1,
> updated as we learned. `git log -p DESIGN.md` shows how they changed.
>
> **Every `__` blank must be filled with OUR OWN measured numbers from
> `evidence/stress-diary/` before submission.** The defaults below are our
> starting guesses, not measurements.

## The creature: Nilo

| | |
|---|---|
| **Name** | **Nilo** (registered with our TA in Stage 1 on `__/__/____`) |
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
| Tired | `cpu_pct >= CPU_TIRED_PCT` | `__`% | `__`% (`stress.sh cpu`) | **70%** | idle is far below, a full `yes` per core goes far above; 70 leaves room for normal spikes such as opening Firefox (`__`%) |
| Tired | `load1 >= 1.5 x CPUs` | `__` | `__` | **1.5 x nproc** | load > number of CPUs means processes are waiting |
| Hungry | `disk_free_pct <= 10` | `__`% free | `__`% (`stress.sh disk`) | **10%** | below 10% Kali starts failing `apt upgrade` |
| Hungry | `mem_avail_pct <= 10` | `__`% free | `__`% (`stress.sh mem`) | **10%** | below this our VM started to swap (`__`) |
| Feverish | `open_fds >= 25000` | `__` handles | `__` (`stress.sh fds`) | **25000** | idle + Firefox stays around `__`; only a leak/attack opens thousands more |
| Sleeping | CPU < 15% and net < 50 KB/s for 3 min | `__`% with the dashboard open | - | **15%** | the dashboard's own animations cost `__`% CPU in the VM - measure it with the page open and closed |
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
* Why: in our diary, disk and RAM change **smoothly** (a straight line fits, R² ≈ `__`), while CPU **jumps**
  (R² ≈ `__`): a line through CPU noise predicted `__`% for CPU, which is nonsense. R² decides automatically
  which method each metric deserves, and the reason sentence says which one was used.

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
  (idle stays within `__` handles in our diary).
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
