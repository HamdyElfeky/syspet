# AI-use log

The project rules allow AI tools for **learning**, if every use is written here:
**what we asked, what we kept, what we changed**. Code we cannot explain gets zero, whoever wrote it,
so every member must be able to explain every line they commit.

> One section per member, so four branches can add rows without merge conflicts.
> Add a row for EVERY use, even small ones ("what does `kill -- -PGID` do?").

## Team (shared)

| # | Date | Who typed it | Tool | What we asked | What we kept | What we changed / learned |
|---|---|---|---|---|---|---|
| T1 | 2026-12-02 | Hamdy | Claude (Anthropic) | We gave it the project PDF and asked for a complete first version of SysPet for 4 members without Docker on a Kali VM: collector, brain (bash + awk), guard dog, animated penguin dashboard, report, `start.sh`, docs templates and a Git plan. | First structure and drafts for `start.sh`, `collector/`, `brain/` (bash + awk linear regression + moving average), `guard/` (non-root checks + cursor), `web/` (inline SVG Nilo dashboard + `report.html`), `faces/*.txt`, docs templates (`DESIGN.md`, `AI_LOG.md`, `evidence/*`), and the 4-branch Git workflow. | Ran natively on Kali VirtualBox VMs without Docker; Amr (`senses`) tested `cpu 45`, `disk 60`, `mem 60`, and `fds 90`, synced via VirtualBox Shared Folder, drew `tired.txt` & `hungry.txt`, and confirmed keeping default thresholds (`b55de37`); Hamdy (`face`) ran `cpu 120` (`96.24%` steady avg, `load1` `9.05`), measured dashboard overhead (`11.29%` open vs `0.96%` closed), verified `! -s` -> `! -f` in `guard/guard.sh:173,236`, documented `x-www-browser` + `faces/scared.txt:7` false alarms, drew `happy.txt` & `sleeping.txt`, and compiled `DESIGN.md`; Abdelrahman (`brain`) integrated `predict.sh` with the collector; Mahmoud (`guard-dog`) drew `scared.txt`, pushed the `! -f` fix (`aa308d6`), tested `cpu 60` (`98.9%` peak) + `nc -lvnp 4444` / `su root` / `~/.bashrc` guard alerts, and logged the `head` false-alarm investigation. |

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
| M2-1 | 2026-12-18 | Gemini (Google) | Draft PR #5 title, description, and reviewer WhatsApp note for merging `face` into `main` | Kept the structured PR description and test-command summary | Checked that only commands I actually ran were listed, and flagged that `feverish.txt` and `worried.txt` were still missing in `faces/` |
| M2-2 | 2026-12-18 | Gemini (Google) | Steps to run `./start.sh` from `main` on Kali and record baseline machine specs | Kept the `hostnamectl` rename steps and baseline logging command | Renamed hostname from `kali` to `kali-hamdy` after the first baseline screenshot and saw `/` was already 64% full (`9.5G` free) |
| M2-3 | 2026-12-18 | Gemini (Google) | How to run CPU stress (`stress.sh cpu 120`), idle `Sleeping` recovery, open-vs-closed dashboard overhead checks, and `awk` epoch slices | Kept the `awk` filtering commands and `ps` overhead checks | Executed every test on my own VM; noticed sampling stretched from `5s` to `6–10s` under load, and excluded 3 Firefox teardown rows to get `0.96%` closed vs `11.29%` open avg CPU |
| M2-4 | 2026-12-18 | Gemini (Google) | Help structuring `evidence/stress-diary/member2-hamdy.md` from my terminal logs, `alerts.log`, and `brain.log` | Kept the Markdown tables and linear-regression observations on `brain.log` | Fixed broken nested code fences before saving, verified all numbers against terminal outputs, and pushed `member2-hamdy.md` + screenshots (commit `167b166`) |
| M2-5 | 2026-12-18 | Gemini (Google) | Why Nilo turned `Scared` showing `"Wrong password!"` and alerting `x-www-browser` at `94.1%` CPU while the CPU tile showed `1.2%` | Kept the diagnostic commands (`tail data/alerts.log`, `cat data/guard.json`, `grep`, `sed -n '40,55p' guard/guard.sh`) | Ran the commands myself and traced both causes: `x-www-browser` is missing from `KNOWN_PROCS` (`guard/guard.sh:46`) and `faces/scared.txt:7` hardcodes `"Wrong password!"`; left code untouched post-merge and documented it |
| M2-6 | 2026-12-19 | Gemini (Google) | How to troubleshoot Amr's VirtualBox error (`Could not resolve host: github.com` and missing `collector/collector.sh`) | Kept the VirtualBox NAT/DNS checks and `git switch main` + `git pull` steps | Shared the fix with Amr so he pulls the missing commits before starting `./start.sh` |
| M2-7 | 2026-12-19 | Gemini (Google) | Help drafting my entries for `evidence/bug-stories.md`, `evidence/decisions.md`, and `AI_LOG.md` from our real logs | Kept the concise summaries and threshold justification | Verified every path, metric, and date against my own repo and terminal output; left other members' sections unchanged |
| M2-8 | 2026-12-19 | Claude (Anthropic) | Exact steps for the disk and memory experiments, then to write both sections of `member2-hamdy.md` from my terminal output and screenshots | Kept the two sections, built from the output I pasted | I ran both experiments and took the screenshots myself on `kali-hamdy`; repeated the memory run because the first screenshot was too early |

## Member 3 (Abdelrahman) - brain

## Member 3 (Abdelrahman) - brain

| # | Date | Tool | What I asked | What I kept | What I changed / learned |
|---|---   |---   |---           |---           |---                       |
| M3-1 | 2026-12-19 | ChatGPT | Asked for explanations of slope, intercept and R² in the brain's linear regression model, why a straight line can predict disk usage better than fluctuating CPU usage, and what happens when there are fewer than `MIN_SAMPLES` samples. | Kept the explanations of linear regression, prediction reliability and the minimum-sample requirement. | Learned how the brain uses historical readings to estimate future values and why an unreliable trend should not be trusted. |
| M3-2 | 2026-12-20 | ChatGPT | Asked how to find the missing `worried.txt` and `feverish.txt` face files in the project and reference folders. | Kept the PowerShell commands for checking the folders and searching for the missing files. | Confirmed that the reference files were unavailable in my local folders, so I created new versions instead of copying files that did not exist. |
| M3-3 | 2026-12-20 | ChatGPT | Asked for help creating `faces/worried.txt` and `faces/feverish.txt` using the same format as the existing SysPet mood files. | Kept the file structure, `AUTHOR`, `FACE`, `SAYS` entries and `---ART---` separator. | Created both files myself using PowerShell and used original descriptions and ASCII drawings rather than claiming they came from the reference files. |
| M3-4 | 2026-12-20 | ChatGPT | Asked whether pushing my changes meant they were already included in `main`. | Kept the explanation of how Git pushes changes to the currently checked-out branch and how a Pull Request merges them into `main`. | Learned to check my current branch and Git status instead of assuming that `git push` updates `main`. |
| M3-5 | 2026-12-20 | ChatGPT | Asked which Phase G experiment and documentation commands should run in Kali Linux and which should run in Windows PowerShell. | Kept the separation between Linux experiment commands, Windows documentation commands and the GitHub Pull Request workflow. | Learned to run the stress experiments on Kali and handle the documentation and branch updates from Windows. |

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
