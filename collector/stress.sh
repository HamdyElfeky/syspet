#!/usr/bin/env bash
# =============================================================================
#  SysPet - collector/stress.sh   controlled experiments for the stress diary
#  owner: Member 1 (every member runs it on their own Kali VM)
#
#  Every start/stop is logged with date, user and host to
#  evidence/stress-diary/runs-<hostname>.log (one file per VM, so no merge conflicts) so you can find the matching history lines:
#     awk -F, '$2 >= START && $2 <= END' data/history.csv
#
#  Usage:
#    ./collector/stress.sh cpu        [seconds]   -> Tired     (one "yes" per CPU)
#    ./collector/stress.sh disk       [seconds]   -> Hungry    (fallocate until below the line)
#    ./collector/stress.sh disk-trend [steps]     -> Worried, then Hungry (slow fill for the brain)
#    ./collector/stress.sh mem        [seconds]   -> Hungry    (python holds RAM)
#    ./collector/stress.sh fds        [seconds]   -> Feverish  (thousands of open files)
#    ./collector/stress.sh zombies    [seconds]   -> zombie experiment (EXTRA_METRIC=zombies)
#    ./collector/stress.sh clean                  -> remove fill files, kill leftovers
#  Ctrl+C always cleans up.
# =============================================================================
set -u
export LC_ALL=C
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"
source "$HERE/thresholds.conf"

LOG="$ROOT/evidence/stress-diary/runs-$(hostname).log"
FILL_DIR="$HOME/syspet-fill"          # big files go here, never inside the repo
CPUS=$(nproc 2>/dev/null || echo 1)
PIDS=()

mkdir -p "$(dirname "$LOG")"
note() { echo "$(date '+%F %T') | epoch $(date +%s) | $(id -un)@$(hostname) | $*" | tee -a "$LOG"; }

cleanup() {
  [ "${#PIDS[@]}" -gt 0 ] && kill "${PIDS[@]}" 2>/dev/null
  wait 2>/dev/null
  rm -rf "$FILL_DIR"
}
trap 'cleanup; note "$MODE STOP (interrupted)"; exit 0' INT TERM

disk_numbers() {   # prints: total_kb avail_kb  (same maths as the collector)
  df -P -k "$DISK_PATH" | awk 'NR == 2 { print $3 + $4, $4 }'
}

MODE=${1:-help}
case "$MODE" in
  cpu)
    secs=${2:-120}
    note "CPU START: $CPUS x 'yes > /dev/null' for ${secs}s"
    for ((i = 0; i < CPUS; i++)); do yes > /dev/null & PIDS+=($!); done
    sleep "$secs"; cleanup
    note "CPU STOP"
    ;;

  disk)
    secs=${2:-120}
    read -r total avail < <(disk_numbers)
    target_pct=$(( DISK_HUNGRY_FREE_PCT > 5 ? DISK_HUNGRY_FREE_PCT - 2 : 3 ))
    fill_kb=$(( avail - total * target_pct / 100 ))
    if [ "$fill_kb" -le 0 ]; then echo "Disk is already below ${target_pct}% free - nothing to do."; exit 0; fi
    mkdir -p "$FILL_DIR"
    note "DISK START: fallocate -l ${fill_kb}K $FILL_DIR/big.tmp (leaves ~${target_pct}% free) for ${secs}s"
    fallocate -l "${fill_kb}K" "$FILL_DIR/big.tmp" || { echo "fallocate failed"; cleanup; exit 1; }
    df -h "$DISK_PATH"
    sleep "$secs"; cleanup
    note "DISK STOP: big.tmp deleted"
    ;;

  disk-trend)
    steps=${2:-12}
    read -r total avail < <(disk_numbers)
    target_pct=$(( DISK_HUNGRY_FREE_PCT > 5 ? DISK_HUNGRY_FREE_PCT - 2 : 3 ))
    fill_kb=$(( avail - total * target_pct / 100 ))
    [ "$fill_kb" -le 0 ] && { echo "Disk already below target."; exit 0; }
    chunk=$(( fill_kb / steps ))
    mkdir -p "$FILL_DIR"
    note "DISK-TREND START: $steps chunks of ${chunk}K, one every 30s (brain should say Worried before Hungry)"
    for ((i = 1; i <= steps; i++)); do
      fallocate -l "${chunk}K" "$FILL_DIR/chunk_$i.tmp" || break
      echo "  chunk $i/$steps written - $(df -h --output=avail "$DISK_PATH" | tail -1) left"
      sleep 30
    done
    note "DISK-TREND FULL: holding 60s"
    sleep 60; cleanup
    note "DISK-TREND STOP: chunks deleted"
    ;;

  mem)
    secs=${2:-120}
    total_mb=$(awk '/^MemTotal:/ { print int($2 / 1024) }' /proc/meminfo)
    avail_mb=$(awk '/^MemAvailable:/ { print int($2 / 1024) }' /proc/meminfo)
    keep_pct=$(( MEM_HUNGRY_AVAIL_PCT > 7 ? MEM_HUNGRY_AVAIL_PCT - 3 : 4 ))
    hold_mb=$(( avail_mb - total_mb * keep_pct / 100 ))
    [ "$hold_mb" -le 0 ] && { echo "RAM already low."; exit 0; }
    note "MEM START: python3 holds ${hold_mb} MB for ${secs}s (leaves ~${keep_pct}% free)"
    # b'x' * N really writes N bytes, so the kernel must give us real pages
    python3 -c "import time; b = b'x' * ($hold_mb * 1024 * 1024); time.sleep($secs)" & PIDS+=($!)
    wait "${PIDS[@]}" 2>/dev/null; PIDS=()
    note "MEM STOP"
    ;;

  fds)
    secs=${2:-120}
    now_fds=$(awk '{ print $1 }' /proc/sys/fs/file-nr)
    need=$(( FEVER_THRESHOLD - now_fds + 3000 )); [ "$need" -lt 1000 ] && need=1000
    hard=$(ulimit -Hn); [ "$hard" = "unlimited" ] && hard=1048576
    per=$(( hard - 64 )); [ "$per" -gt "$need" ] && per=$need
    procs=$(( (need + per - 1) / per ))
    note "FDS START: $procs python3 process(es) x $per open files (now $now_fds, fever line $FEVER_THRESHOLD) for ${secs}s"
    for ((i = 0; i < procs; i++)); do
      python3 -c "
import resource, time
soft, hard = resource.getrlimit(resource.RLIMIT_NOFILE)
resource.setrlimit(resource.RLIMIT_NOFILE, (hard, hard))   # a normal user may raise soft up to hard
files = [open('/dev/null') for _ in range($per)]
time.sleep($secs)" & PIDS+=($!)
    done
    wait "${PIDS[@]}" 2>/dev/null; PIDS=()
    note "FDS STOP"
    ;;

  zombies)
    secs=${2:-120}; n=${3:-50}
    note "ZOMBIES START: $n children exit, parent never calls wait() for ${secs}s"
    python3 -c "
import os, time
for _ in range($n):
    if os.fork() == 0:
        os._exit(0)          # child dies at once ...
time.sleep($secs)            # ... parent does not reap it -> zombie (state Z)" & PIDS+=($!)
    wait "${PIDS[@]}" 2>/dev/null; PIDS=()
    note "ZOMBIES STOP (parent exited, init reaped the zombies)"
    ;;

  clean)
    pkill -u "$(id -un)" -x yes 2>/dev/null
    rm -rf "$FILL_DIR"
    echo "cleaned: killed leftover 'yes', removed $FILL_DIR"
    ;;

  *)
    sed -n '10,20p' "$0"
    ;;
esac
