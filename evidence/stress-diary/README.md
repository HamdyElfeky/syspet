# Stress diary - how to run the experiments

**Every member** runs at least 3 experiments on **their own** Kali VM and writes
`evidence/stress-diary/memberN-<name>.md` from [TEMPLATE.md](TEMPLATE.md).
For each experiment: the commands, the times, a screenshot of Nilo changing mood
**with your username and hostname visible**, and the matching `history.csv` lines.
The brain is tested on this data, and DESIGN.md's thresholds come from it.

## Before you start

```bash
./start.sh                     # terminal 1 - keep it running
whoami; hostname; nproc; free -m; df -h /; cat /proc/sys/fs/file-nr   # terminal 2 - baseline numbers
```
Let it run **10 idle minutes first** so the brain learns your "normal".
Screenshots: put a terminal showing `whoami@hostname` next to the browser
(the dashboard header also shows `user@host`). Save them in `screenshots/` as `mN-cpu-1.png` etc.

`collector/stress.sh` writes every start/stop (with epoch, user and host) to `runs-<hostname>.log` (one file per VM). Give your VM its own name first: `sudo hostnamectl set-hostname kali-<yourname>`.
Get the matching history lines with the two epochs it prints:

```bash
awk -F, -v a=START_EPOCH -v b=END_EPOCH 'NR==1 || ($2 >= a && $2 <= b)' data/history.csv
```

## 1. CPU -> Tired

```bash
# the project sheet's version (one core) ...
yes > /dev/null &            # note the time:  date '+%T'
sleep 120; kill %1
# ... on a VM with 2+ vCPUs one "yes" is only 50%: load every core
for i in $(seq "$(nproc)"); do yes > /dev/null & done; sleep 120; kill $(jobs -p)
# or simply
./collector/stress.sh cpu 120
```
Watch: `top -bn1 | head -15`, the CPU tile, Nilo panting.

## 2. Disk -> Hungry

```bash
# the project sheet's version
fallocate -l 1G big.tmp; df -h /; sleep 60; rm big.tmp
# 1 GB is often not enough on an 80 GB disk - fill down to just below our 10% line:
./collector/stress.sh disk 120
# slow fill (12 chunks, 30 s apart) - the BRAIN should say Worried before Nilo is Hungry:
./collector/stress.sh disk-trend
```

## 3. Memory -> Hungry

```bash
# the project sheet's version: open many Firefox tabs / programs, watch free -m
# controlled version (python really writes the bytes, so the RAM is used):
./collector/stress.sh mem 120
```
Careful: on a small VM this can make it swap. It leaves a few % free on purpose.

## 4. Extra metric (open file handles) -> Feverish

```bash
cat /proc/sys/fs/file-nr          # before
./collector/stress.sh fds 120     # opens thousands of /dev/null handles
cat /proc/sys/fs/file-nr          # during (in another terminal)
```

## 5. Guard dog -> Scared (optional but great for the demo)

```bash
nc -lvnp 4444                     # new listening port
sudo -k; sudo true                # type a WRONG password 3 times -> failed logins
cp /usr/bin/yes /tmp/miner && /tmp/miner > /dev/null &   # unknown CPU hog ... then: kill %1
echo "# test" >> ~/.zshrc         # changed file (remove the line afterwards)
```

## 6. Sleeping

Close heavy programs, leave the VM alone for 3+ minutes, screenshot the Zzz.
