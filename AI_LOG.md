# AI-use log

The project rules allow AI tools for **learning**, if every use is written here:
**what we asked, what we kept, what we changed**. Code we cannot explain gets zero, whoever wrote it,
so every member must be able to explain every line they commit.

> One section per member, so four branches can add rows without merge conflicts.
> Add a row for EVERY use, even small ones ("what does `kill -- -PGID` do?").

## Team (shared)

| # | Date | Who typed it | Tool | What we asked | What we kept | What we changed / learned |
|---|---|---|---|---|---|---|
| T1 | 2026-12-02 | Hamdy | Claude (Anthropic) | We gave it the project PDF and asked for a complete first version of SysPet for 4 members without Docker on a Kali VM: collector, brain (bash + awk), guard dog, animated penguin dashboard, report, `start.sh`, docs templates and a Git plan. | `__` which files / ideas we kept | `__` what each member rewrote, tested on their VM, or changed after their stress diary (thresholds, extra metric, faces, sentences...) |

## Member 1 (Amr) - senses

### Member 1 (Amr)
| Date | What I asked AI | What I kept | What I changed / fixed myself |
| :--- | :--- | :--- | :--- |
| 2026-12-18 | How to show the hidden VirtualBox menu bar (`Devices -> USB`) and set up a Shared Folder to copy `syspet` from Windows to Kali. | Used `Right Ctrl + Home` / `Right Ctrl + F`, added the `syspet` shared folder in VirtualBox Manager Settings, and mounted it at `/mnt/syspet` with `mount -t vboxsf`. | Verified paths against my Windows folder (`C:\Users\Amr Mohamed\syspet`) and confirmed `start.sh` and scripts were executable with `chmod +x`. |
| 2026-12-18 | Why `./collector/stress.sh` returned `no such file or directory` and why the VM froze during `./collector/stress.sh cpu 120`. | Ran from `~/syspet` instead of `~`, stopped the hanging run with `Ctrl+C`, ran `./collector/stress.sh clean`, and executed tests one at a time. | Tested shorter durations (`cpu 45`) and checked VM processor count (`14` vCPUs) in VirtualBox Manager. |
| 2026-12-18 | Why `awk` returned only the CSV header after the `cpu 45` run. | Used `tail -n 5 data/history.csv` to check the latest timestamp and discovered `collector.sh` had stopped 15 seconds earlier. | Restarted `./start.sh` in terminal 1, kept it open, and re-ran `disk 60`, `mem 60`, and `fds 90` in terminal 2. |
| 2026-12-18 | Formatting CSV snippets from `awk` for `member1-amr.md` and checking why `git commit` said `nothing to commit`. | Used the generated Markdown/CSV blocks for `disk` (`HUNGRY`, 92.0%) and `mem` (`HUNGRY`, 93.2%) and ran `ls evidence\stress-diary\screenshots` + `git log -n 3 --stat`. | Saved missing screenshots and updated local docs on Windows before committing and pushing to `origin/senses`. |

## Member 2 (Hamdy) - face & skeleton

| # | Date | Tool | What I asked | What I kept | What I changed / learned |
|---|---|---|---|---|---|
| M2-1 | | | | | |

## Member 3 (Abdelrahman) - brain

| # | Date | Tool | What I asked | What I kept | What I changed / learned |
|---|---|---|---|---|---|
| M3-1 | | | | | |

## Member 4 (Mahmoud) - guard dog

| # | Date | Tool | What I asked | What I kept | What I changed / learned |
|---|---|---|---|---|---|
| M4-1 | 2026-12-18 | ChatGPT | Asked for explanations of the guard dog's checks, including failed logins, listening ports, unknown processes and file monitoring. | Explanations of the monitoring mechanisms and how the guard dog detects suspicious activity. | Learned how each security check works and why the guard dog runs without root privileges. |
| M4-2 | 2026-12-18 | ChatGPT | Asked how to run the SysPet project on Kali Linux and how to monitor the dashboard during the 10-minute baseline experiment. | Step-by-step terminal commands and instructions for collecting baseline system information. | Executed the commands on my own Kali Linux VM and recorded my machine's actual system information. |
| M4-3 | 2026-12-18 | ChatGPT | Asked how to perform CPU, disk and memory stress experiments and interpret Nilo's mood changes and alerts. | Explanations of the stress commands, alert behavior and how to extract matching records from `data/history.csv`. | Ran the experiments on my own VM, observed Nilo's reactions and examined the actual history records. |
| M4-4 | 2026-12-18 | ChatGPT | Asked how to investigate false alarms, failed root authentication, unexpected listening ports and file-change alerts. | Explanations of the terminal outputs and troubleshooting steps. | Learned to distinguish actual security events from possible false positives and why process and port monitoring require investigation. |
| M4-5 | 2026-12-18 | ChatGPT | Asked for help documenting the stress diary, bug story, decision log and AI-use log. | Documentation structure and explanations of the decisions and experiments. | Used my own VM observations and actual experiment results rather than inventing measurements or screenshots. |



## Rules we follow

1. The thresholds in `collector/thresholds.conf` and `DESIGN.md` are **our measurements**, not AI numbers.
2. The stress diary, screenshots, bug stories and decisions are written by us, from our own machines.
3. Before committing anything that came from an AI tool, the owner runs it on their own VM and can explain
   what each line does, why it is there, and what breaks if it is removed.

## Questions each owner must be able to answer about their own code

| Member | Files | Questions |
|---|---|---|
| Member 1 | `collector/*` | Why is CPU% a *difference* of two `/proc/stat` readings? Why `MemAvailable` and not `MemFree`? Why write `latest.json` to a temp file and `mv` it? Why are alerts edge-triggered? |
| Member 2 | `web/*`, `start.sh` | Why `setsid` + `kill -- -PGID`? Why `cache: "no-store"`? Why can't a CSS transform animate an SVG element that has a `transform` attribute? How is the winning mood chosen? |
| Member 3 | `brain/*` | What are slope, intercept and R²? Why does a straight line fit disk but not CPU? What does the brain do with fewer than `MIN_SAMPLES` samples? |
| Member 4 | `guard/*` | Why does `journalctl` need the `adm` group? What does `--cursor-file` do? Why is `ps %CPU` a lifetime average? Why `LC_ALL=C` before `sort` and `comm`? |
