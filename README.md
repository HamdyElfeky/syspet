# SysPet - Nilo, the penguin who lives in your computer

```
      .---.
     / ^ ^ \     "I feel great! Nothing is burning
    |   v   |      and my scarf is perfectly fluffy."
   /|=======|\
     \_____/
     _/   \_
```

**SysPet** turns the health of our own Kali Linux VM into **Nilo**, an animated penguin on a web page.
Nilo is happy when the machine is healthy, tired when the CPU works hard, hungry when the disk or RAM
fills up, feverish when too many files are open (our VM's replacement for temperature), scared when the
guard dog sees something suspicious, worried when the brain predicts trouble, and asleep when nothing happens.

Operating Systems - Project 12 · Arab Academy for Science, Technology & Maritime Transport

---

## Team and ownership

| Part | Branch | Owner | Folder / files | Faces drawn |
|---|---|---|---|---|
| **The senses** (collect & log) | `senses` | **Member 1** - Amr | `collector/collector.sh`, `collector/thresholds.conf`, `collector/stress.sh` | **Tired** `(=v=);` · **Hungry** `(o v o)~` |
| **The face & skeleton** (assemble) | `face` | **Member 2** - Hamdy | `web/` (dashboard, report, CSS, JS), `start.sh`, `index.html`, `README.md`, `DESIGN.md`, `.gitignore` | **Happy** `(^v^)` · **Sleeping** `(-v-) zZ` |
| **The brain** (predict) | `brain` | **Member 3** - Abdelrahman | `brain/predict.sh`, `brain/model.awk` | **Worried** `(._v_.)?` · **Feverish** `(>v<)~*` |
| **The guard dog** (protect) | `guard-dog` | **Member 4** - Mahmoud | `guard/guard.sh` | **Scared** `\(O v O)/!!` |

Each face (one-line face, big ASCII drawing and the 4 sentences Nilo says) is in `faces/<mood>.txt`,
committed by the member who drew it. The dashboard shows "drawn by ..." under every face.
`evidence/` is shared: every member writes their own stress diary and at least one bug story.

> Everyone must understand the whole project: the TA can ask any member about any part.

---

## How it fits together

```
 /proc /sys df ps  ──► collector ──► data/history.csv ──► brain ──► data/prediction.json ─┐
                          │     └──► data/latest.json ────────────────────────────────────┤
                          └────────► data/alerts.log ◄── guard dog ──► data/guard.json ───┤
 journalctl ss ps sha256sum ─────────────────────────────────┘                             ▼
 ./start.sh ── python3 -m http.server 127.0.0.1:8000 ──────────────► web page + last-hour report
```

| Mood | Rule | Decided by |
|---|---|---|
| Happy `(^v^)` | everything below the warning lines | face (default) |
| Tired `(=v=);` | CPU >= 70% or load >= 1.5 x CPUs | senses |
| Hungry `(o v o)~` | free disk <= 10% or free RAM <= 10% | senses |
| Feverish `(>v<)~*` | open file handles >= 25000 (VM extra metric) | senses |
| Scared `\(O v O)/!!` | failed login, new port, unknown CPU hog or changed file | guard dog |
| Worried `(._v_.)?` | the brain predicts one of the above within 30 min | brain |
| Sleeping `(-v-) zZ` | CPU < 15% and quiet network for 3 min, or 00:00-06:00 | face |

Thresholds are explained with our own measurements in [DESIGN.md](DESIGN.md).

---

## Setup on a Kali Linux VM (no Docker)

Everything runs natively as your **normal user** (e.g. `kali`). Never use `sudo` to run SysPet.

```bash
# 1. tools (most are already in Kali)
sudo apt update
sudo apt install -y git python3 iproute2 procps coreutils util-linux gawk libnotify-bin

# 2. let the guard dog read the system journal (failed logins) without root
sudo usermod -aG adm "$USER"        # then LOG OUT and log in again
id -nG                              # must now list "adm"

# 3. get the code
git clone https://github.com/<team>/syspet.git
cd syspet
chmod +x start.sh collector/*.sh brain/*.sh guard/*.sh

# 4. wake Nilo up
./start.sh
```

Open **http://127.0.0.1:8000/web/** (start.sh tries to open it for you).
The terminal shows every alert live. **Ctrl+C** stops all four services.

| Command | What it does |
|---|---|
| `./start.sh` | starts web server, collector, guard dog and brain; Ctrl+C stops them all |
| `./start.sh status` | shows which services are running |
| `./start.sh stop` | stops services left over from a closed terminal |
| `./collector/collector.sh --once` | one sample on the screen, nothing written |
| `./brain/predict.sh --once` | one prediction with its reason |
| `./guard/guard.sh --once` | one round of security checks |
| `./guard/guard.sh --reset` | forget the port / file baselines |
| `tail -f data/logs/collector.log` | the collector's live status lines (one per sample) |

Runtime files (all in `data/`, never committed): `history.csv`, `alerts.log`, `latest.json`, `meta.json`,
`prediction.json`, `brain.log`, `guard.json`, `guard/` (baselines), `logs/`, `run/` (PID files).

---

## Demo script (5 minutes)

```bash
./start.sh                                  # terminal 1 - Nilo is Happy
./collector/stress.sh cpu 120               # terminal 2 - Tired after one sample
./collector/stress.sh fds 90                # Feverish
./collector/stress.sh disk 60               # Hungry
nc -lvnp 4444                               # Scared: new listening port (Ctrl+C to close)
su root  # type a WRONG password            # Scared: failed login
./collector/stress.sh disk-trend            # Worried first (brain), then Hungry
```
Leave the VM alone for 3 minutes and Nilo falls asleep. Without stressing anything you can preview
every animation by clicking a face in the "Nilo's 7 moods" panel (or open `web/?mood=scared`).

## Live-change cheat sheet

| TA asks for... | Change |
|---|---|
| change the log interval | `INTERVAL=` in `collector/thresholds.conf` |
| change a threshold | `collector/thresholds.conf` (collector **and** brain use it) |
| the pet sleeps after midnight | `NIGHT_START_HOUR` / `NIGHT_END_HOUR` in `web/js/config.js` |
| alert on a new metric | add a reader in `collector.sh`, a column in `HEADER` + `write_outputs`, one `check` line in `raise_alerts` |
| add a new mood | `faces/<mood>.txt`, one line in `SysPet.MOODS` + `PRIORITY` (`web/js/config.js`), a rule in `web/js/mood.js`, parts with `data-moods` + a CSS block in `web/css/pet.css` |
| a new guard check | a `check_xxx` function in `guard/guard.sh`, call it in `run_checks`, add its name to the two `for c in ...` lists |
| predict further ahead | `HORIZON_MIN` in `brain/predict.sh` |

After changing a **bash** file: Ctrl+C and `./start.sh` again. After changing a **web** file: press
**Ctrl+Shift+R** in the browser (a plain reload may keep the old CSS/JS from the cache).

---

## Project structure

```
syspet/
├── start.sh                   one command: start / status / stop        (Member 2)
├── index.html                 redirects to web/                          (Member 2)
├── collector/                 THE SENSES                                 (Member 1)
│   ├── collector.sh
│   ├── thresholds.conf
│   └── stress.sh
├── brain/                     THE BRAIN                                  (Member 3)
│   ├── predict.sh
│   └── model.awk
├── guard/                     THE GUARD DOG                              (Member 4)
│   └── guard.sh
├── web/                       THE FACE                                   (Member 2)
│   ├── index.html  report.html
│   ├── css/  style.css  pet.css  report.css
│   └── js/   config.js data.js faces.js mood.js pet.js app.js report.js
├── faces/                     one file per mood, by the member who drew it
├── data/                      created at runtime (git-ignored)
├── evidence/
│   ├── stress-diary/          README.md (commands), TEMPLATE.md, memberN-*.md, screenshots/
│   ├── bug-stories.md
│   └── decisions.md
├── DESIGN.md  README.md  AI_LOG.md  GIT_WORKFLOW.md  .gitignore
```

## Git

One branch per part (`senses`, `face`, `brain`, `guard-dog`), merged into `main` only through pull requests
reviewed by another member. Exact commands: [GIT_WORKFLOW.md](GIT_WORKFLOW.md).

## AI use

Recorded honestly in [AI_LOG.md](AI_LOG.md).
