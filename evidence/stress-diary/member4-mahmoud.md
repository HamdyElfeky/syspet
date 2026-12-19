
# Stress diary - Member 4 (Mahmoud Elhossiny)

> Personal stress diary documenting experiments performed on my Kali Linux VM.

## My machine

| | |
|---|---|
| user@host (`whoami`@`hostname`) | mahmoud@kali-mahmoud |
| OS (`cat /etc/os-release \| head -2`) | Kali GNU/Linux Rolling |
| VM software / host OS | Oracle VirtualBox / Windows 11 |
| vCPUs (`nproc`) | 6 |
| RAM (`free -m`, total) | 3906 MB |
| Disk (`df -h /`, size / free) | 47 GB / 27 GB |
| Idle open files (`cat /proc/sys/fs/file-nr`) | 7465 |
| Date of the experiments | 2026-12-18 |

## Baseline (10 idle minutes, dashboard open)

| Metric | min | avg | max |
|---|---|---|---|
| CPU % | Not recorded | Not recorded | Not recorded |
| load1 | Not recorded | Not recorded | Not recorded |
| free RAM % | Not recorded | Not recorded | Not recorded |
| free disk % | 61.1% | 61.1% | 61.1% |
| open files | 7465 | Not recorded | Not recorded |

How I got these numbers (command):

```bash
awk -F, -v a=START -v b=END 'NR>1 && $2>=a && $2<=b {s+=$3; if($3>m)m=$3; n++} END {print "avg", s/n, "max", m}' data/history.csv
```

---

## Experiment 1 - CPU

* **Commands:**
  ```bash
  ./collector/stress.sh cpu 60
  ```

* **Start:** `12:20:43` (epoch `1797614443`)  
* **Stop:** `12:21:43` (epoch `1797614503`)

* **What Nilo did:** Nilo changed from OK to Tired when CPU usage exceeded the configured 70% threshold. The first recorded Tired state appeared approximately 8 seconds after the stress command started. CPU usage reached 98.9%. After the stress test stopped, CPU usage dropped below the threshold and Nilo returned to OK. Alert: CPU at 70.9% (tired line 70%).

* **Screenshot:** `screenshots/member4-cpu-1.png` (to be saved)

* **Matching history lines:**
  ```text
  2026-12-18 12:20:45,1797614445,45.8,2.63,67.0,33.0,38.9,61.1,0.0,0.0,244,0,7520,7520,OK
  2026-12-18 12:20:51,1797614451,87.3,3.30,67.1,32.9,38.9,61.1,0.0,0.0,245,0,7518,7518,TIRED
  2026-12-18 12:20:57,1797614457,89.3,4.31,67.1,32.9,38.9,61.1,0.0,0.0,246,0,7526,7526,TIRED
  2026-12-18 12:21:04,1797614464,87.7,4.77,67.1,32.9,38.9,61.1,0.0,0.0,247,0,7536,7536,TIRED
  2026-12-18 12:21:12,1797614472,98.9,5.49,69.2,30.8,38.9,61.1,0.0,0.0,247,0,7536,7536,TIRED
  2026-12-18 12:21:19,1797614479,90.6,5.93,69.3,30.7,38.9,61.1,0.0,0.0,245,0,7517,7517,TIRED
  2026-12-18 12:21:27,1797614487,81.4,6.40,69.4,30.6,38.9,61.1,0.0,0.0,250,0,7528,7528,TIRED
  2026-12-18 12:21:36,1797614496,46.8,7.81,69.5,30.5,38.9,61.1,0.0,0.0,246,0,7520,7520,OK
  2026-12-18 12:21:43,1797614503,47.9,8.14,69.5,30.5,38.9,61.1,0.0,0.0,240,0,7490,7490,OK
  ```

* **What I learned / surprises:** CPU stress successfully triggered the Tired mood when CPU usage exceeded the configured threshold. The system recovered after the stress process stopped. SysPet successfully monitored CPU usage and dynamically changed Nilo's mood.

## Experiment 2 - Disk

* **Commands:** Not performed.
* **Start / Stop:** Not recorded.
* **What Nilo did:** No dedicated disk stress experiment was performed.
* **Screenshot:** Not available.
* **Matching history lines:** Not collected.
* **What I learned:** The dashboard reported approximately 61.1% free disk space during the CPU experiment.

## Experiment 3 - Memory

* **Commands:** Not performed.
* **Start / Stop:** Not recorded.
* **What Nilo did:** No dedicated memory stress experiment was performed.
* **Screenshot:** Not available.
* **Matching history lines:** Not collected.
* **What I learned:** The dashboard monitors memory usage, but a dedicated memory stress experiment was not performed.

## Experiment 4 - Extra metric (open files) *(optional, recommended)*

* **Commands:**
  ```bash
  cat /proc/sys/fs/file-nr
  ```

* **Start / Stop:** Baseline reading collected on 2026-12-18.
* **What Nilo did:** No dedicated open-files stress experiment was performed.
* **Screenshot:** Not available.
* **Matching history lines:** Open file counts during CPU stress ranged from 7490 to 7536.
* **What I learned:** Linux exposes system-wide file handle usage through `/proc/sys/fs/file-nr`, allowing the collector to monitor open files.

## Additional guard experiments

### New listening port

* **Commands:**
  ```bash
  nc -lvnp 4444
  ```
* **What Nilo did:** Changed to Scared after the guard detected a new listening port.
* **Alert:** New listening port tcp 0.0.0.0:4444 (process: nc).

### Failed login

* **Commands:**
  ```bash
  su root
  ```
* **What Nilo did:** Changed to Scared after failed root authentication attempts.
* **Alert:** Failed login attempts detected by the guard.

### File modification

* **Commands:**
  ```bash
  echo '# test' >> ~/.bashrc
  sed -i '$d' ~/.bashrc
  ```
* **What Nilo did:** Changed to Scared after detecting a file modification.
* **Alert:** File changed or deleted: /home/mahmoud/.bashrc.

## What the brain said during my experiments

The matching entries from `data/brain.log` have not yet been extracted. The dashboard displayed brain predictions, but the exact log entries still need verification.

## My threshold suggestion

"My VM reached approximately 98.9% CPU under stress and triggered the Tired mood at the configured 70% threshold. I suggest keeping the Tired line at 70% because it successfully detected high CPU usage during the experiment."
