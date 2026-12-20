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
| M4-1 | | | | | |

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
