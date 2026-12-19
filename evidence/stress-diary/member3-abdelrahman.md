# Stress diary - Member N (`<name>`)

> Copy this file to `memberN-<name>.md` in YOUR branch. Fill it while you run the experiments,
> not afterwards. Numbers and screenshots must come from your own machine.

## My machine

| | |
|---|---|
| user@host (`whoami`@`hostname`) | |
| OS (`cat /etc/os-release \| head -2`) | |
| VM software / host OS | |
| vCPUs (`nproc`) | |
| RAM (`free -m`, total) | |
| Disk (`df -h /`, size / free) | |
| Idle open files (`cat /proc/sys/fs/file-nr`) | |
| Date of the experiments | |

## Baseline (10 idle minutes, dashboard open)

| Metric | min | avg | max |
|---|---|---|---|
| CPU % | | | |
| load1 | | | |
| free RAM % | | | |
| free disk % | | | |
| open files | | | |

How I got these numbers (command):
```bash
awk -F, -v a=START -v b=END 'NR>1 && $2>=a && $2<=b {s+=$3; if($3>m)m=$3; n++} END {print "avg", s/n, "max", m}' data/history.csv
```

---

## Experiment 1 - CPU

* **Commands:**
  ```bash

  ```
* **Start:** `__:__:__` (epoch `__`)  **Stop:** `__:__:__` (epoch `__`)
* **What Nilo did:** (mood before -> after, how many seconds until he changed, the alert line)
* **Screenshot:** `screenshots/mN-cpu-1.png`  (username + hostname visible)
* **Matching history lines:**
  ```

  ```
* **What I learned / surprises:**

## Experiment 2 - Disk

* **Commands:**
* **Start / Stop:**
* **What Nilo did:**
* **Screenshot:**
* **Matching history lines:**
* **What I learned:**

## Experiment 3 - Memory

* **Commands:**
* **Start / Stop:**
* **What Nilo did:**
* **Screenshot:**
* **Matching history lines:**
* **What I learned:**

## Experiment 4 - Extra metric (open files) *(optional, recommended)*

* **Commands:**
* **Start / Stop:**
* **What Nilo did:**
* **Screenshot:**
* **Matching history lines:**

## What the brain said during my experiments

Paste the matching block from `data/brain.log` (did it say Worried before the real mood? was it right?):
```

```

## My threshold suggestion

"My VM idles at __% CPU and reached __% under stress, so I suggest the Tired line at __%."
