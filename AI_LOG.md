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
| M2-1 | | | | | |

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
