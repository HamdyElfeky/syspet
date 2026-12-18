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

| # | Date | Tool | What I asked | What I kept | What I changed / learned |
|---|---|---|---|---|---|
| M1-1 | | | | | |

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

## Member 3 (Abdelrahman) - brain

| # | Date | Tool | What I asked | What I kept | What I changed / learned |
|---|---|---|---|---|---|
| M3-1 | | | | | |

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
