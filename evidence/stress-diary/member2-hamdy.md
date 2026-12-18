# Stress diary - Member 2 (`hamdy`)

## My machine

| | |
|---|---|
| user@host (`whoami`@`hostname`) | `hamdy@kali-hamdy` (was `hamdy@kali` during the initial baseline command; renamed to `kali-hamdy` before stress tests) |
| OS (`cat /etc/os-release \| head -2`) | `Kali GNU/Linux Rolling` (`NAME="Kali GNU/Linux"`) |
| VM software / host OS | VirtualBox (`VBoxClient` running) / Windows 11 |
| vCPUs (`nproc`) | `4` |
| RAM (`free -m`, total) | `3918` MB (`1301` used, `2024` free, `2617` available; Swap `1588` MB, `0` used) |
| Disk (`df -h /`, size / free) | `28G` total / `9.5G` avail (`17G` used, `64%`) on `/dev/sda1` |
| Idle open files (`cat /proc/sys/fs/file-nr`) | `7277 0 9223372036854775807` (dashboard open; `5737–5741` in `history.csv` when Firefox closed) |
| Date of the experiments | `2026-12-18` |

## Baseline (before stress, dashboard open)

**Full pre-stress `history.csv` window** (`$2 < 1797615561`, `rows=365` — includes startup / browser activity spikes up to `100%` CPU and `7.21` load):

| Metric | min | avg | max |
|---|---|---|---|
| CPU % | `0.90` | `19.17` | `100.00` |
| load1 | `0.01` | `1.41` | `7.21` |
| free RAM % | `62.00` | `67.41` | `74.10` |
| free disk % | `35.80` | `36.33` | `36.50` |
| open files | `6653` | `7331.2` | `7678` |

**Steady-state idle dashboard-open snapshot** (`19:48:34`–`19:49:44`, 15 rows, ~70s, no user activity):

| Metric | min | avg | max |
|---|---|---|---|
| CPU % | `7.7` | `11.29` | `13.6` |
| load1 | `0.27` | `0.39` | `0.49` |
| free RAM % | `66.8` | `66.95` | `67.2` |
| free disk % | `36.3` | `36.3` | `36.3` |
| open files | `7257` | `7258.1` | `7261` |

How I got these numbers (command):

```bash
awk -F, -v a=1797615561 -v b=1797616340 'NR>1 && $2<1797615561 {n++; c+=$3; if(n==1||$3<cmin)cmin=$3; if($3>cmax)cmax=$3; l+=$4; if(n==1||$4<lmin)lmin=$4; if($4>lmax)lmax=$4; m+=$6; if(n==1||$6<mmin)mmin=$6; if($6>mmax)mmax=$6; d+=$8; if(n==1||$8<dmin)dmin=$8; if($8>dmax)dmax=$8; f+=$13; if(n==1||$13<fmin)fmin=$13; if($13>fmax)fmax=$13} END {if(n) printf "rows=%d\nCPU: %.2f / %.2f / %.2f\nload1: %.2f / %.2f / %.2f\nfreeRAM: %.2f / %.2f / %.2f\nfreeDisk: %.2f / %.2f / %.2f\nopenFDs: %d / %.1f / %d\n", n,cmin,c/n,cmax,lmin,l/n,lmax,mmin,m/n,mmax,dmin,d/n,dmax,fmin,f/n,fmax}' data/history.csv
```

---

## Experiment 1 - CPU (`Tired`)

- **Commands:**

  ```bash
  whoami; hostname
  ./collector/stress.sh cpu 120
  ```

- **Start:** `19:39:21` (epoch `1797615561`)  **Stop:** `19:41:21` (epoch `1797615681`)
- **What Nilo did:** Collector moved from `OK` (`19:39:23`, `12.5%` CPU) to **`TIRED` after ~8s** (`19:39:29`, `100.0%` CPU). **13 of 15** samples were `TIRED`, with one brief dip to `47.3%` (`OK`) at `19:39:55`. Alerts written to `data/alerts.log`:

  ```text
  2026-12-18 19:39:31|1797615571|WARN|senses|CPU|CPU at 100.0% (tired line 70%) - Nilo is tired
  2026-12-18 19:39:55|1797615595|INFO|senses|CPU|CPU back to 47.3%
  2026-12-18 19:40:04|1797615604|WARN|senses|CPU|CPU at 100.0% (tired line 70%) - Nilo is tired
  2026-12-18 19:40:24|1797615624|WARN|senses|LOAD|Load average 6.14 (tired line 6.00)
  ```

- **Screenshot:** `screenshots/m2-cpu-1.png` (username + hostname visible)
- **Matching history lines:**

  ```csv
  timestamp,epoch,cpu_pct,load1,mem_pct,mem_avail_pct,disk_used_pct,disk_free_pct,net_rx_kbs,net_tx_kbs,procs,zombies,open_fds,extra,status
  2026-12-18 19:39:23,1797615563,12.5,2.05,32.1,67.9,63.7,36.3,0.0,0.0,219,0,7338,7338,OK
  2026-12-18 19:39:29,1797615569,100.0,1.88,32.1,67.9,63.7,36.3,0.0,0.0,219,2,7328,7328,TIRED
  2026-12-18 19:39:38,1797615578,100.0,3.04,32.2,67.8,63.7,36.3,0.0,0.0,220,2,7345,7345,TIRED
  2026-12-18 19:39:47,1797615587,100.0,4.27,32.2,67.8,63.7,36.3,0.0,0.0,225,1,7337,7337,TIRED
  2026-12-18 19:39:55,1797615595,47.3,4.67,32.1,67.9,63.7,36.3,0.0,0.0,219,0,7323,7323,OK
  2026-12-18 19:40:01,1797615601,100.0,4.78,32.2,67.8,63.7,36.3,0.5,0.6,220,0,7325,7325,TIRED
  2026-12-18 19:40:11,1797615611,100.0,5.52,32.1,67.9,63.7,36.3,0.0,0.0,224,0,7317,7317,TIRED
  2026-12-18 19:40:20,1797615620,100.0,6.14,32.2,67.8,63.7,36.3,0.0,0.0,221,0,7313,7313,TIRED
  2026-12-18 19:40:30,1797615630,100.0,7.10,32.1,67.9,63.7,36.3,0.0,0.0,223,0,7321,7321,TIRED
  2026-12-18 19:40:37,1797615637,100.0,6.93,32.1,67.9,63.7,36.3,0.0,0.0,221,0,7318,7318,TIRED
  2026-12-18 19:40:44,1797615644,100.0,7.26,32.2,67.8,63.7,36.3,0.0,0.0,218,0,7304,7304,TIRED
  2026-12-18 19:40:52,1797615652,100.0,7.29,32.2,67.8,63.7,36.3,0.0,0.0,218,0,7302,7302,TIRED
  2026-12-18 19:40:59,1797615659,100.0,7.40,32.3,67.7,63.7,36.3,0.0,0.0,222,0,7326,7326,TIRED
  2026-12-18 19:41:08,1797615668,100.0,9.05,32.3,67.7,63.7,36.3,0.0,0.0,220,0,7314,7314,TIRED
  2026-12-18 19:41:17,1797615677,100.0,8.66,32.3,67.7,63.7,36.3,0.0,0.0,223,0,7315,7315,TIRED
  ```

- **What I learned / surprises:**
  - Avg CPU was **90.65%** across all 15 rows (**96.24%** excluding the initial `12.5%` tick), and `load1` peaked at **`9.05`** on 4 vCPUs (>2.2× core capacity).
  - Under `4 x 'yes > /dev/null'` CPU contention, the collector sampling interval stretched from `5s` to **`6–10s`** (15 rows in 120s instead of ~24).
  - `1–2` transient zombie processes appeared right after startup (`19:39:29`–`19:39:47`) before clearing back to `0`.
  - Both the CPU alert (`70%` line) and the LOAD alert (`6.00` line, firing at `6.14`) triggered properly; the one `47.3%` dip triggered an `INFO` recovery line and immediately returned to `WARN` 9s later.

## Experiment 2 - Idle recovery (`Sleeping`) *(Member 2 assigned; Disk not assigned to Member 2)*

- **Commands:**

  ```bash
  whoami; hostname; date +%s
  # waited 5m 20s with no load and dashboard open
  date +%s
  awk -F, -v a=1797615777 -v b=1797616097 'NR==1 || ($2 >= a && $2 <= b)' data/history.csv | head -30
  ```

- **Start / Stop:** `2026-12-18 19:42:57` (epoch `1797615777`) → `19:48:17` (epoch `1797616097`) — **320s** (5m 20s)
- **What Nilo did:** Collector status stayed `OK` across all captured rows while the system cooled down (`Sleeping` is computed on the dashboard side in `web/js/mood.js`).
- **Screenshot:** `screenshots/m2-sleeping-1.png`
- **Matching history lines** *(first 29 rows shown via `head -30`, `19:42:57`–`19:45:18`)*:

  ```csv
  timestamp,epoch,cpu_pct,load1,mem_pct,mem_avail_pct,disk_used_pct,disk_free_pct,net_rx_kbs,net_tx_kbs,procs,zombies,open_fds,extra,status
  2026-12-18 19:42:57,1797615777,11.0,1.99,32.3,67.7,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:02,1797615782,9.7,1.83,33.1,66.9,63.7,36.3,1.9,0.8,212,0,7257,7257,OK
  2026-12-18 19:43:07,1797615787,12.6,1.76,32.6,67.4,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:12,1797615792,11.7,1.70,32.5,67.5,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:17,1797615797,12.6,1.65,32.5,67.5,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:22,1797615802,12.8,1.59,32.4,67.6,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:27,1797615807,11.4,1.47,32.4,67.6,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:32,1797615812,11.8,1.35,32.3,67.7,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:37,1797615817,12.6,1.24,32.4,67.6,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:42,1797615822,10.6,1.14,32.3,67.7,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:47,1797615827,11.5,1.13,32.3,67.7,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:52,1797615832,12.0,1.12,32.3,67.7,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:43:57,1797615837,11.4,1.03,32.3,67.7,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:44:02,1797615842,11.5,0.95,32.3,67.7,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:44:07,1797615847,13.8,0.87,32.3,67.7,63.7,36.3,0.0,0.0,212,0,7257,7257,OK
  2026-12-18 19:44:12,1797615852,13.1,0.80,32.3,67.7,63.7,36.3,0.0,0.0,210,0,7257,7257,OK
  2026-12-18 19:44:17,1797615857,11.2,0.74,32.4,67.6,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:44:22,1797615862,15.8,0.68,32.3,67.7,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:44:28,1797615868,14.3,0.62,32.4,67.6,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:44:33,1797615873,9.4,0.57,32.4,67.6,63.7,36.3,0.0,0.0,211,0,7263,7263,OK
  2026-12-18 19:44:38,1797615878,14.3,0.61,32.6,67.4,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:44:43,1797615883,15.2,0.56,32.6,67.4,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:44:48,1797615888,14.9,0.59,32.6,67.4,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:44:53,1797615893,14.0,0.63,32.6,67.4,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:44:58,1797615898,14.1,0.58,32.6,67.4,63.7,36.3,0.0,0.0,211,0,7259,7259,OK
  2026-12-18 19:45:03,1797615903,15.3,0.53,32.7,67.3,63.7,36.3,0.0,0.0,211,0,7259,7259,OK
  2026-12-18 19:45:08,1797615908,15.1,0.49,32.6,67.4,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:45:13,1797615913,14.7,0.53,32.6,67.4,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  2026-12-18 19:45:18,1797615918,14.3,0.49,32.6,67.4,63.7,36.3,0.0,0.0,211,0,7257,7257,OK
  ```

- **What I learned:** Avg CPU over those 29 rows was **12.85%** (range `9.4%–15.8%`), sampling snapped back to its normal `5s` cadence (`6s` once), and `load1` decayed smoothly from **`1.99` → `0.49`**.

## Experiment 3 - Dashboard overhead (open vs closed) *(Member 2 assigned; Memory not assigned to Member 2)*

- **Commands:**

  ```bash
  whoami; hostname
  ps -eo pid,pcpu,pmem,comm --sort=-pcpu | head -n 10
  tail -n 15 data/history.csv
  ```

- **Start / Stop:**
  - **Open:** `19:48:34`–`19:49:44` (within `date +%s` marks `1797616097` → `1797616243`)
  - **Closed:** `19:51:25`–`19:52:20` (12 steady-state rows; excludes 3 teardown rows `19:51:10`–`19:51:20` while Firefox exited)
- **What Nilo did:** Normal idle / `OK` backend state in both runs; closing Firefox dropped processes from `211 → 200`, open FDs from `7262 → 5737`, and RAM from `33.3% → 22.3%`.
- **Screenshot:** `screenshots/m2-dashboard-open-1.png`
- **Matching history lines (last 12 steady-state rows with Firefox closed):**

  ```csv
  timestamp,epoch,cpu_pct,load1,mem_pct,mem_avail_pct,disk_used_pct,disk_free_pct,net_rx_kbs,net_tx_kbs,procs,zombies,open_fds,extra,status
  2026-12-18 19:51:25,1797616285,1.5,0.54,22.3,77.7,63.7,36.3,0.0,0.0,200,0,5741,5741,OK
  2026-12-18 19:51:30,1797616290,0.6,0.50,22.3,77.7,63.7,36.3,0.0,0.0,200,0,5741,5741,OK
  2026-12-18 19:51:35,1797616295,1.0,0.46,22.3,77.7,63.7,36.3,0.0,0.0,200,0,5741,5741,OK
  2026-12-18 19:51:40,1797616300,1.1,0.42,22.3,77.7,63.7,36.3,0.0,0.0,200,0,5741,5741,OK
  2026-12-18 19:51:45,1797616305,0.9,0.39,22.3,77.7,63.7,36.3,0.0,0.0,200,0,5741,5741,OK
  2026-12-18 19:51:50,1797616310,0.8,0.35,22.3,77.7,63.7,36.3,0.0,0.0,200,0,5741,5741,OK
  2026-12-18 19:51:55,1797616315,1.6,0.33,22.3,77.7,63.7,36.3,0.0,0.0,200,0,5741,5741,OK
  2026-12-18 19:52:00,1797616320,0.9,0.30,22.4,77.6,63.7,36.3,0.0,0.0,200,0,5741,5741,OK
  2026-12-18 19:52:05,1797616325,0.8,0.28,22.4,77.6,63.7,36.3,0.0,0.0,200,0,5737,5737,OK
  2026-12-18 19:52:10,1797616330,1.0,0.25,22.4,77.6,63.7,36.3,0.0,0.0,200,0,5737,5737,OK
  2026-12-18 19:52:15,1797616335,0.7,0.23,22.3,77.7,63.7,36.3,0.0,0.0,200,0,5737,5737,OK
  2026-12-18 19:52:20,1797616340,0.6,0.21,22.3,77.7,63.7,36.3,0.0,0.0,200,0,5738,5738,OK
  ```

- **What I learned:**
  - **Open:** avg CPU **`11.29%`** (`7.7%–13.6%`), RAM `32.8%–33.2%`, `ps`: `x-www-browser` `26.0%` CPU / `9.8%` RAM, `Isolated Web Co` `3.0%` / `3.7%`, `python3` `0.1%` / `0.6%`, `bash` `0.1%` / `0.0%`.
  - **Closed:** avg CPU **`0.96%`** (`0.6%–1.6%`), RAM `22.3%–22.4%`, `load1` fell `0.69 → 0.21`, `python3` `0.1%` / `0.6%`, `bash` `0.1%` / `0.0%`.
  - The **`~10.33%` total CPU** (`~425 MB` RAM, `11` processes, `~1,520` FDs) overhead comes almost entirely from Firefox rendering the animated dashboard — SysPet's backend (`collector` + `python3 -m http.server`) runs under **`1%` total CPU**. (`Xorg` stayed `7.8%` vs `7.9%` in `ps` because `ps` reports cumulative lifetime average CPU.)

## Experiment 4 - Extra metric (open files) *(optional, recommended)*

- Observed incidentally during Experiment 3: closing Firefox dropped `open_fds` from **`7257–7262`** down to **`5737–5741`** (~**1,520 open file descriptors** released), and CPU stress transiently pushed `open_fds` to **`7345`**. No dedicated FD-limit stress test was run.

## What the brain said during my experiments

Latest blocks captured from `data/brain.log` (post-experiment, after Firefox was closed):

```text
==== SysPet brain  2026-12-18 19:56:04  (next 30 min) ====
Prediction : calm
Reason     : All calm for the next 30 min - Nilo stays happy. CPU ~5.73% (normal 17.48+/-25.59); Load ~0.30 (normal 1.35+/-1.73); Free RAM ~72.10% (normal 68.44+/-3.31); Free disk ~36.30% (normal 36.32+/-0.06); Extra metric (fds) ~6519.34 (normal 7149.52+/-493.10).
Details    :
  CPU                        now    0.70%  avg    5.73%  normal    17.48+/-25.59   slope  -1.207/min  R2 0.53  average ->    5.73%  ok
  Load                       now     0.06  avg     0.30  normal     1.35+/-1.73    slope  -0.052/min  R2 0.64  trend   ->     0.00  ok
  Free RAM                   now   77.60%  avg   72.10%  normal    68.44+/-3.31    slope   1.586/min  R2 0.73  trend   ->  100.00%  ok
  Free disk                  now   36.30%  avg   36.30%  normal    36.32+/-0.06    slope   0.000/min  R2 0.00  average ->   36.30%  ok
  Extra metric (fds)         now  5707.00  avg  6519.34  normal  7149.52+/-493.10  slope -232.109/min  R2 0.75  trend   ->     0.00  ok

==== SysPet brain  2026-12-18 19:57:04  (next 30 min) ====
Prediction : calm
Reason     : All calm for the next 30 min - Nilo stays happy. CPU ~5.00% (normal 17.13+/-25.43); Load ~0.26 (normal 1.32+/-1.73); Free RAM ~73.15% (normal 68.63+/-3.54); Free disk ~36.30% (normal 36.32+/-0.06); Extra metric (fds) ~6363.04 (normal 7118.99+/-530.19).
Details    :
  CPU                        now    0.70%  avg    5.00%  normal    17.13+/-25.43   slope  -1.305/min  R2 0.59  average ->    5.00%  ok
  Load                       now     0.06  avg     0.26  normal     1.32+/-1.73    slope  -0.049/min  R2 0.62  trend   ->     0.00  ok
  Free RAM                   now   77.70%  avg   73.15%  normal    68.63+/-3.54    slope   1.566/min  R2 0.72  trend   ->  100.00%  ok
  Free disk                  now   36.30%  avg   36.30%  normal    36.32+/-0.06    slope   0.000/min  R2 0.00  average ->   36.30%  ok
  Extra metric (fds)         now  5707.00  avg  6363.04  normal  7118.99+/-530.19  slope -227.141/min  R2 0.74  trend   ->     0.00  ok

==== SysPet brain  2026-12-18 19:58:04  (next 30 min) ====
Prediction : calm
Reason     : All calm for the next 30 min - Nilo stays happy. CPU ~4.30% (normal 16.79+/-25.28); Load ~0.22 (normal 1.30+/-1.72); Free RAM ~74.17% (normal 68.82+/-3.73); Free disk ~36.30% (normal 36.32+/-0.06); Extra metric (fds) ~6215.49 (normal 7089.72+/-561.91).
Details    :
  CPU                        now    0.70%  avg    4.30%  normal    16.79+/-25.28   slope  -1.304/min  R2 0.60  trend   ->    0.00%  ok
  Load                       now     0.02  avg     0.22  normal     1.30+/-1.72    slope  -0.051/min  R2 0.65  trend   ->     0.00  ok
  Free RAM                   now   77.80%  avg   74.17%  normal    68.82+/-3.73    slope   1.410/min  R2 0.66  trend   ->  100.00%  ok
  Free disk                  now   36.30%  avg   36.30%  normal    36.32+/-0.06    slope   0.000/min  R2 0.00  average ->   36.30%  ok
  Extra metric (fds)         now  5707.00  avg  6215.49  normal  7089.72+/-561.91  slope -203.247/min  R2 0.67  trend   ->     0.00  ok
```

**Observation on the brain:** It correctly stayed `calm` after recovery, but showed two realistic linear-regression limitations:
1. Prior CPU spikes inflated the "normal" standard deviation (`17.48 +/- 25.59`), making future anomalies harder to separate from baseline noise.
2. The one-time step drop from closing Firefox created steep slopes (`Free RAM` `+1.586/min` with `R2 0.73`, `open_fds` `-232.109/min` with `R2 0.75`), causing linear extrapolation to clamp to unrealistic targets (`100.00%` free RAM and `0.00` open FDs).

## My threshold suggestion

"My VM idles at **0.96%** CPU with the dashboard closed (**11.29%** steady with the animated Firefox dashboard open; `19.17%` avg across the 365 pre-stress rows with spikes) and reached **100.0%** under stress (avg **96.24%** excluding the initial tick). The current **70%** Tired line in `senses` caught the stress cleanly (and `6.00` caught `load1 = 6.14`), though raising the CPU Tired line slightly to **80%** avoids false positives from brief VM spikes."