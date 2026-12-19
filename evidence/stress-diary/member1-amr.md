# Stress diary - Member 1 (`Amr`)

> Copy this file to `member1-amr.md` in YOUR branch. Fill it while you run the experiments,
> not afterwards. Numbers and screenshots must come from your own machine.

## My machine

| | |
|---|---|
| user@host (`whoami`@`hostname`) | `amr@kali` |
| OS (`cat /etc/os-release \| head -2`) | Kali Linux |
| VM software / host OS | Oracle VirtualBox / Windows |
| vCPUs (`nproc`) | 14 |
| RAM (`free -m`, total) | 7942 MB total (6974 MB available) |
| Disk (`df -h /`, size / free) | 47G size / 28G free (baseline) |
| Idle open files (`cat /proc/sys/fs/file-nr`) | 5753 |
| Date of the experiments | 2026-12-19 |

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
