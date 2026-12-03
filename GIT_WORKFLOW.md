# Git & GitHub workflow (4 members, 4 branches, pull requests)

Grading rules: one repo shared with the TA from Stage 1 · one branch per part (`senses`, `face`,
`brain`, `guard-dog`) · merged into `main` **only through pull requests reviewed by another member** ·
**at least 15 meaningful commits over at least 3 weeks** · no work committed straight to `main` and no
single giant commit at the end.

> **How to use the generated reference code honestly.** Keep the generated folder *outside* the repo
> (e.g. `~/syspet-reference`). Each member brings **their own** files into the repo **piece by piece**:
> read it, run it on your VM, change what your diary says, then commit that piece. Every commit below
> is a real step you can test. Record the AI use in `AI_LOG.md`.

Replace `<team>` with your GitHub org/user, and `@m1`...`@m4` with your teammates' GitHub logins.

> **We commit from Windows** (Git for Windows in PowerShell, GitHub website for pull requests) and only
> `git pull` + run on the Kali VM. The commands are the same; the one extra rule on Windows: add every
> `.sh` file with `git add --chmod=+x <file>` so it is executable on Linux. `.gitattributes` keeps LF line endings.

---

## 0. Once per member: identity and tools (Kali)

```bash
sudo apt install -y git gh
git config --global user.name  "Your Real Name"
git config --global user.email "you@example.com"     # the email of YOUR GitHub account
gh auth login                                          # GitHub.com -> HTTPS -> login with browser
```

## 1. Stage 1 - Member 2 creates the repo (tiny first commit only)

```bash
mkdir syspet && cd syspet
git init -b main
cp ~/syspet-reference/.gitignore ~/syspet-reference/.gitattributes .
printf '# SysPet - Nilo\n\nOS Project 12. Team: M1, M2, M3, M4.\n' > README.md
git add .gitignore .gitattributes README.md
git commit -m "Initial commit: README, .gitignore, LF line endings"
gh repo create <team>/syspet --private --source=. --remote=origin --push
```

On GitHub: **Settings -> Collaborators**: add the 3 teammates and the TA.
**Settings -> Branches -> Add rule** for `main`: *Require a pull request before merging* + *Require 1 approval*.
(From now on nobody can push to `main` directly - good for the Git mark.)

## 2. Every member: clone and create your branch

```bash
git clone https://github.com/<team>/syspet.git
cd syspet
git switch -c senses        # Member 1
git switch -c face          # Member 2
git switch -c brain         # Member 3
git switch -c guard-dog     # Member 4
git push -u origin HEAD     # publish the (still empty) branch
```

Daily routine, on your own branch:
```bash
git status                       # what changed?
git add <files>                  # only the files of this step
git commit -m "part: what and why"
git push                         # backup + the TA sees progress
```

---

## 3. Commits per member (spread over 3 weeks)

### Member 2 - `face` (starts first: Stage 1 documents)

```bash
# Week 1 - Stage 1 (this becomes PR #1, merged early so everyone has DESIGN.md)
mkdir -p evidence/stress-diary/screenshots data
cp ~/syspet-reference/{DESIGN.md,AI_LOG.md,GIT_WORKFLOW.md} .
cp ~/syspet-reference/evidence/{bug-stories.md,decisions.md} evidence/
cp ~/syspet-reference/evidence/stress-diary/{README.md,TEMPLATE.md} evidence/stress-diary/
touch data/.gitkeep evidence/stress-diary/screenshots/.gitkeep
git add DESIGN.md AI_LOG.md GIT_WORKFLOW.md evidence data/.gitkeep
git commit -m "docs: DESIGN.md with our 5 choices, evidence skeleton, AI log"
git push
gh pr create --base main --head face --title "Stage 1: design, evidence skeleton" \
  --body "DESIGN.md A-E, creature Nilo registered with the TA" --reviewer m1
#   -> Member 1 reviews and merges it (see section 4)

# Week 2
cp -r ~/syspet-reference/web .            # then trim to the layout only if you build it up step by step
git add web/index.html web/css/style.css
git commit -m "face: dashboard layout - stage, tiles, brain, guard and alert cards"
git add web/css/pet.css
git commit -m "face: Nilo SVG with breathing, blinking and per-mood CSS animations"
git add web/js/config.js web/js/data.js web/js/faces.js web/js/pet.js web/js/mood.js
git commit -m "face: mood decision by priority, sleeping rule and time of day"
git add web/js/app.js
git commit -m "face: live refresh every 2s, sparklines, last 5 alerts"
cp ~/syspet-reference/faces/{happy,sleeping}.txt faces/
git add faces/happy.txt faces/sleeping.txt
git commit -m "faces: Happy and Sleeping drawn by Member 2"
git push

# Week 3
git add start.sh index.html
git commit -m "skeleton: start.sh starts/stops all services with setsid + PID files"
git add web/report.html web/css/report.css web/js/report.js
git commit -m "face: last-hour report with charts, 5-minute table, achievements"
git add README.md
git commit -m "docs: README with setup on Kali, team roles and face credits"
git push
```

### Member 1 - `senses`

```bash
# Week 1
mkdir -p collector
cp ~/syspet-reference/collector/thresholds.conf collector/
# write collector.sh with read_cpu + the loop first, test it:
./collector/collector.sh --once
git add collector/thresholds.conf collector/collector.sh
git commit -m "senses: CPU% from /proc/stat deltas, one CSV line every INTERVAL s"
git push

# Week 2
git commit -am "senses: memory (MemAvailable), disk (df), load and network readers"
git commit -am "senses: VM extra metric = open file handles for the Feverish mood"
git commit -am "senses: edge-triggered threshold alerts to alerts.log, screen and notify-send"
cp ~/syspet-reference/faces/{tired,hungry}.txt faces/
git add faces/tired.txt faces/hungry.txt
git commit -m "faces: Tired and Hungry drawn by Member 1"
git push

# Week 3
git add collector/stress.sh
git commit -m "senses: stress.sh experiments that log start/stop epochs"
git add evidence/stress-diary/member1-*.md evidence/stress-diary/screenshots/m1-*
git commit -m "evidence: Member 1 stress diary (cpu, disk, memory)"
git commit -am "senses: thresholds from our stress diary"        # after editing thresholds.conf + DESIGN.md section B
git push
```

### Member 3 - `brain`

```bash
# Week 1
mkdir -p brain
git add brain/model.awk
git commit -m "brain: awk reads history.csv columns by header name"
# Week 2
git commit -am "brain: 24h baseline mean and standard deviation per metric"
git commit -am "brain: least-squares trend with R2, moving average when R2 is low"
git add brain/predict.sh
git commit -m "brain: predict.sh writes prediction.json and a human reason"
cp ~/syspet-reference/faces/{worried,feverish}.txt faces/
git add faces/worried.txt faces/feverish.txt
git commit -m "faces: Worried and Feverish drawn by Member 3"
# Week 3
git add evidence/stress-diary/member3-*.md evidence/stress-diary/screenshots/m3-*
git commit -m "evidence: Member 3 stress diary + brain tested on disk-trend data"
git push
```

### Member 4 - `guard-dog`

```bash
# Week 1
mkdir -p guard
git add guard/guard.sh
git commit -m "guard: failed logins from journalctl with a cursor file"
# Week 2
git commit -am "guard: alert on new listening ports compared with a baseline"
git commit -am "guard: unknown processes above HIGH_CPU_PCT"
git commit -am "guard: sha256sum integrity check of watched files"
git commit -am "guard: guard.json with scared state held for 120 s, refuse root"
cp ~/syspet-reference/faces/scared.txt faces/
git add faces/scared.txt
git commit -m "faces: Scared drawn by Member 4"
# Week 3
git add evidence/stress-diary/member4-*.md evidence/stress-diary/screenshots/m4-*
git commit -m "evidence: Member 4 stress diary + guard dog tests"
git push
```

That is 9 + 8 + 6 + 7 = **30 commits** by 4 people over 3 weeks.

---

## 4. Pull requests - exact order (no conflicts)

Every member only touches **their own folder**, their **own face files** and their **own section** of the
shared evidence files, so Git can merge everything automatically. Merge in this order:

| PR | Branch -> main | Opened by | Reviewed & merged by | Why this order |
|---|---|---|---|---|
| #1 | `face` (Stage 1 docs) | Member 2 | Member 1 | everyone needs DESIGN.md + the evidence skeleton |
| #2 | `senses` | Member 1 | Member 3 | creates the history format + thresholds the brain reads |
| #3 | `brain` | Member 3 | Member 4 | reads `history.csv` + `collector/thresholds.conf` |
| #4 | `guard-dog` | Member 4 | Member 2 | independent, writes `alerts.log` / `guard.json` |
| #5 | `face` (web + start.sh) | Member 2 | Member 1 | last: it shows the output of all three parts |

**Before opening each PR**, bring the newest `main` into your branch and test:

```bash
git fetch origin
git merge origin/main            # usually "Already up to date" or a clean merge
./start.sh                       # does everything still start?
git push
gh pr create --base main --head senses \
  --title "The senses: collector, alerts, thresholds, stress tests" \
  --body "What: ... How I tested: ./collector/collector.sh --once, stress.sh cpu ... Faces: Tired, Hungry" \
  --reviewer m3
```

**The reviewer** (a different member) tests the PR on their own VM, then approves and merges:

```bash
gh pr checkout 2                 # gets the branch locally
./collector/collector.sh --once  # try it
gh pr review 2 --approve --body "Ran it on my VM (kali@vm-m3): one line every 5 s, CPU alert fires at 70%"
gh pr merge 2 --merge            # a merge commit keeps the branch visible in the history graph
git switch main && git pull
```
(Or use the GitHub web page: *Files changed* -> *Review changes* -> *Approve*, then *Merge pull request*.)
Do **not** delete the branches: the TA grades the branch history.

**Everyone else after each merge:**
```bash
git switch <your-branch>
git fetch origin && git merge origin/main
git push
```

### If Git says CONFLICT

```bash
git status                       # lists the conflicted files
# open each file: keep BOTH people's lines, delete the <<<<<<< ======= >>>>>>> markers
git add <file>
git commit                       # finishes the merge
git push
```

### Later changes (evidence, bug fixes after the merges)

Keep working on your own branch; open a new PR from the same branch whenever you have something
finished (a branch can be merged many times):

```bash
git switch senses && git fetch origin && git merge origin/main
# ... edit, commit ...
git push && gh pr create --base main --head senses --title "senses: bug fix ..." --reviewer m2
```

## 5. Check the result

```bash
git log --oneline --graph --all | head -40       # 4 branches joining main through merges
git shortlog -sn                                  # commits per member
```
