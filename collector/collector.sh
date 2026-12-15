#!/usr/bin/env bash
# =============================================================================
#  SysPet - THE SENSES   collector/collector.sh               owner: Member 1
#
#  Every $INTERVAL seconds this script reads the machine's vital signs from
#  /proc, /sys, df and ps, then:
#    1. appends ONE line to data/history.csv             (the pet's memory)
#    2. rewrites data/latest.json                        (read by the web page)
#    3. writes data/alerts.log + the screen when a threshold is CROSSED
#
#  Usage:   ./collector/collector.sh            run forever (Ctrl+C stops it)
#           ./collector/collector.sh --once     take one sample, print it, write nothing
#
#  Runs as a normal user: everything it reads is world-readable.
# =============================================================================
set -u
export LC_ALL=C                        # awk/printf always use "." as decimal point

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"

# ---- settings: log interval + thresholds live in ONE file --------------------
# shellcheck source=thresholds.conf
source "$HERE/thresholds.conf"

DATA_DIR="$ROOT/data"
HISTORY="$DATA_DIR/history.csv"
ALERTS="$DATA_DIR/alerts.log"
LATEST="$DATA_DIR/latest.json"
META="$DATA_DIR/meta.json"
FACES_DIR="$ROOT/faces"

# Log format (DESIGN.md choice A): CSV with a header line, comma separated.
# If you add a column here, add it to write_outputs() too - the old file is
# rotated automatically because its header no longer matches.
HEADER="timestamp,epoch,cpu_pct,load1,mem_pct,mem_avail_pct,disk_used_pct,disk_free_pct,net_rx_kbs,net_tx_kbs,procs,zombies,open_fds,extra,status"

ONCE=0
[ "${1:-}" = "--once" ] && ONCE=1

# ---- safety: the senses never need root ---------------------------------------
if [ "$(id -u)" -eq 0 ] && [ "${ALLOW_ROOT:-0}" != "1" ]; then
  echo "collector: refusing to run as root - start it as your normal user (ALLOW_ROOT=1 overrides)" >&2
  exit 1
fi

CPUS=$(nproc 2>/dev/null || echo 1)
LOAD_TIRED=$(awk -v p="$LOAD_TIRED_PER_CPU" -v n="$CPUS" 'BEGIN { printf "%.2f", p * n }')

# =============================================================================
#  READERS - each one prints plain numbers on stdout
# =============================================================================

# /proc/stat line 1:  cpu  user nice system idle iowait irq softirq steal guest guest_nice
# The numbers are "jiffies" spent in each state since boot. CPU% is computed
# from the DIFFERENCE between two readings (see sample()).
# Prints: <total_jiffies> <idle_jiffies>
read_cpu() {
  local _ user nice system idle iowait irq softirq steal
  read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
  echo "$(( user + nice + system + idle + iowait + irq + softirq + steal )) $(( idle + iowait ))"
}

# /proc/net/dev: bytes received (field 1) and sent (field 9) per interface.
# We add up every interface except the loopback "lo".
# Prints: <rx_bytes> <tx_bytes>
read_net() {
  awk 'NR > 2 {
         split($0, a, ":"); iface = a[1]; gsub(/ /, "", iface)
         if (iface == "lo") next
         split(a[2], f, " "); rx += f[1]; tx += f[9]
       }
       END { printf "%.0f %.0f\n", rx, tx }' /proc/net/dev
}

# /proc/meminfo: MemAvailable = what programs can still get without swapping.
# Prints: <used_pct> <available_pct>
read_mem() {
  awk '/^MemTotal:/ { t = $2 } /^MemAvailable:/ { a = $2 }
       END { if (t > 0) printf "%.1f %.1f\n", (t - a) * 100 / t, a * 100 / t; else print "0 0" }' /proc/meminfo
}

# df -P -k: column 3 = used KB, column 4 = available KB (same maths as df's "Use%").
# Prints: <used_pct> <free_pct>
read_disk() {
  df -P -k "$DISK_PATH" | awk 'NR == 2 { tot = $3 + $4
       if (tot > 0) printf "%.1f %.1f\n", $3 * 100 / tot, $4 * 100 / tot; else print "0 100" }'
}

read_zombies() { ps -eo stat= | awk '$1 ~ /^Z/ { z++ } END { print z + 0 }'; }
read_procs()   { local p=(/proc/[0-9]*); echo "${#p[@]}"; }

# /proc/sys/fs/file-nr: "<allocated handles> <free handles> <max>"
read_fds()     { local used _; read -r used _ < /proc/sys/fs/file-nr; echo "$used"; }

# Real CPU temperature (only on bare metal - a VM prints NA)
read_temp() {
  local z
  for z in /sys/class/thermal/thermal_zone*/temp; do
    if [ -r "$z" ]; then awk '{ printf "%.1f\n", $1 / 1000 }' "$z"; return; fi
  done
  echo "NA"
}

# =============================================================================
#  ALERTS - edge-triggered: we log when a line is CROSSED, not every 5 seconds
# =============================================================================
declare -A ACTIVE=()                     # which alerts are currently "on"

# alerts.log format:  date time|epoch|LEVEL|source|CODE|message
# Two scripts (collector + guard) append to the same file. A single short
# write with >> (O_APPEND) is atomic, so lines never get mixed up.
log_alert() {                            # $1=level $2=code $3=message
  local level=$1 code=$2 msg=$3 ts ep
  printf -v ts '%(%Y-%m-%d %H:%M:%S)T' -1
  printf -v ep '%(%s)T' -1
  echo "$ts|$ep|$level|senses|$code|$msg" >> "$ALERTS"
  if [ "$level" = "WARN" ]; then
    printf '\033[1;31m[ALERT] %s  %s\033[0m\n' "$ts" "$msg"
  else
    printf '\033[1;32m[ OK  ] %s  %s\033[0m\n' "$ts" "$msg"
  fi
  if [ "$NOTIFY" = "1" ] && [ -n "${DISPLAY:-}" ] && command -v notify-send >/dev/null 2>&1; then
    notify-send -a SysPet "SysPet: $code" "$msg" 2>/dev/null || true
  fi
}

check() {                                # $1=key $2=is_on(0/1) $3=msg_when_on $4=msg_when_off
  local key=$1 on=$2
  if [ "$on" = 1 ] && [ -z "${ACTIVE[$key]:-}" ]; then
    ACTIVE[$key]=1
    log_alert WARN "$key" "$3"
  elif [ "$on" = 0 ] && [ -n "${ACTIVE[$key]:-}" ]; then
    unset "ACTIVE[$key]"
    log_alert INFO "$key" "$4"
  fi
}

# =============================================================================
#  ONE SAMPLE
# =============================================================================
declare -A FACE=()
declare -A WHY=()                        # flag -> human reason, e.g. TIRED -> "CPU 93% (line: 70%)"
FLAGS=()
load_faces() {                           # one-line ASCII faces for the terminal
  local m
  for m in happy tired hungry feverish; do
    FACE[$m]=$(sed -n 's/^FACE=//p' "$FACES_DIR/$m.txt" 2>/dev/null | head -n 1)
    [ -z "${FACE[$m]}" ] && FACE[$m]="(?v?)"
  done
}

sample() {
  local now cpu_t cpu_i rx tx dt
  read -r cpu_t cpu_i < <(read_cpu)
  read -r rx tx < <(read_net)
  printf -v now '%(%s)T' -1
  dt=$(( now - PREV_T )); [ "$dt" -lt 1 ] && dt=1

  # CPU% = busy jiffies / all jiffies, measured over the last interval
  CPU=$(awk -v t=$(( cpu_t - PREV_CPU_T )) -v i=$(( cpu_i - PREV_CPU_I )) \
            'BEGIN { printf "%.1f", (t > 0) ? (t - i) * 100 / t : 0 }')
  # network speed = byte difference / seconds, in KB/s (negative = counter reset -> 0)
  NET_RX=$(awk -v b=$(( rx - PREV_RX )) -v d="$dt" 'BEGIN { v = b / 1024 / d; if (v < 0) v = 0; printf "%.1f", v }')
  NET_TX=$(awk -v b=$(( tx - PREV_TX )) -v d="$dt" 'BEGIN { v = b / 1024 / d; if (v < 0) v = 0; printf "%.1f", v }')
  PREV_CPU_T=$cpu_t; PREV_CPU_I=$cpu_i; PREV_RX=$rx; PREV_TX=$tx; PREV_T=$now

  read -r LOAD1 _ < /proc/loadavg
  read -r MEM MEM_AVAIL < <(read_mem)
  read -r DISK_USED DISK_FREE < <(read_disk)
  ZOMBIES=$(read_zombies)
  PROCS=$(read_procs)
  OPEN_FDS=$(read_fds)
  case "$EXTRA_METRIC" in
    fds)     EXTRA=$OPEN_FDS ;;
    zombies) EXTRA=$ZOMBIES ;;
    procs)   EXTRA=$PROCS ;;
    temp)    EXTRA=$(read_temp) ;;
    *)       EXTRA="NA" ;;
  esac

  EPOCH=$now
  printf -v TS '%(%Y-%m-%d %H:%M:%S)T' "$now"
}

# Compare every value with its threshold. Bash cannot compare decimals,
# so one awk call does all comparisons and prints 0/1 flags.
evaluate() {
  read -r CPU_HI LOAD_HI DISK_LO MEM_LO EXTRA_HI NET_BUSY < <(awk \
      -v cpu="$CPU" -v ct="$CPU_TIRED_PCT" -v ld="$LOAD1" -v lt="$LOAD_TIRED" \
      -v df="$DISK_FREE" -v dt="$DISK_HUNGRY_FREE_PCT" \
      -v ma="$MEM_AVAIL" -v mt="$MEM_HUNGRY_AVAIL_PCT" \
      -v ex="$EXTRA" -v ft="$FEVER_THRESHOLD" \
      -v net="$NET_RX" -v net2="$NET_TX" -v nt="$NET_BUSY_KBS" \
      'BEGIN {
         a = (cpu + 0 >= ct + 0); b = (ld + 0 >= lt + 0)
         c = (df + 0 <= dt + 0);  d = (ma + 0 <= mt + 0)
         e = (ex != "NA" && ex + 0 >= ft + 0)
         f = (net + net2 >= nt + 0)
         print a, b, c, d, e, f
       }')

  # Senses verdict, most serious first (DESIGN.md: Feverish > Hungry > Tired)
  FLAGS=(); WHY=()
  if [ "$EXTRA_HI" = 1 ]; then FLAGS+=(FEVERISH); WHY[FEVERISH]="$EXTRA_METRIC = $EXTRA (line: $FEVER_THRESHOLD)"; fi
  if [ "$DISK_LO" = 1 ]; then FLAGS+=(HUNGRY); WHY[HUNGRY]="free disk ${DISK_FREE}% (line: ${DISK_HUNGRY_FREE_PCT}%)"
  elif [ "$MEM_LO" = 1 ]; then FLAGS+=(HUNGRY); WHY[HUNGRY]="free RAM ${MEM_AVAIL}% (line: ${MEM_HUNGRY_AVAIL_PCT}%)"; fi
  if [ "$CPU_HI" = 1 ]; then FLAGS+=(TIRED); WHY[TIRED]="CPU ${CPU}% (line: ${CPU_TIRED_PCT}%)"
  elif [ "$LOAD_HI" = 1 ]; then FLAGS+=(TIRED); WHY[TIRED]="load ${LOAD1} (line: ${LOAD_TIRED})"; fi

  if [ "${#FLAGS[@]}" -eq 0 ]; then STATUS="OK"; else STATUS=$(IFS=+; echo "${FLAGS[*]}"); fi
}

raise_alerts() {
  check CPU   "$CPU_HI"   "CPU at ${CPU}% (tired line ${CPU_TIRED_PCT}%) - Nilo is tired"      "CPU back to ${CPU}%"
  check LOAD  "$LOAD_HI"  "Load average ${LOAD1} (tired line ${LOAD_TIRED})"                    "Load back to ${LOAD1}"
  check DISK  "$DISK_LO"  "Only ${DISK_FREE}% disk free (hungry line ${DISK_HUNGRY_FREE_PCT}%)" "Disk free back to ${DISK_FREE}%"
  check MEM   "$MEM_LO"   "Only ${MEM_AVAIL}% RAM free (hungry line ${MEM_HUNGRY_AVAIL_PCT}%)"  "RAM free back to ${MEM_AVAIL}%"
  check EXTRA "$EXTRA_HI" "${EXTRA_METRIC} = ${EXTRA} (fever line ${FEVER_THRESHOLD}) - Nilo has a fever" "${EXTRA_METRIC} back to ${EXTRA}"
}

write_outputs() {
  # 1) history line - same order as $HEADER
  echo "$TS,$EPOCH,$CPU,$LOAD1,$MEM,$MEM_AVAIL,$DISK_USED,$DISK_FREE,$NET_RX,$NET_TX,$PROCS,$ZOMBIES,$OPEN_FDS,$EXTRA,$STATUS" >> "$HISTORY"

  # 2) latest.json - written to a temp file, then renamed: mv is atomic, so
  #    the browser never reads a half-written file.
  local flags_json="" why_json="" f
  for f in "${FLAGS[@]}"; do
    flags_json+="\"$f\","
    why_json+="\"$f\":\"${WHY[$f]}\","
  done
  local tmp="$LATEST.tmp.$$"
  cat > "$tmp" <<EOF
{
  "timestamp": "$TS", "epoch": $EPOCH, "interval": $INTERVAL,
  "cpu_pct": $CPU, "load1": $LOAD1, "mem_pct": $MEM, "mem_avail_pct": $MEM_AVAIL,
  "disk_used_pct": $DISK_USED, "disk_free_pct": $DISK_FREE,
  "net_rx_kbs": $NET_RX, "net_tx_kbs": $NET_TX, "net_busy": $([ "$NET_BUSY" = 1 ] && echo true || echo false),
  "procs": $PROCS, "zombies": $ZOMBIES, "open_fds": $OPEN_FDS,
  "extra_metric": "$EXTRA_METRIC", "extra": ${EXTRA/NA/null},
  "status": "$STATUS", "flags": [${flags_json%,}], "why": {${why_json%,}}
}
EOF
  mv -f "$tmp" "$LATEST"
}

print_line() {
  local mood=happy
  [ "${#FLAGS[@]}" -gt 0 ] && mood=${FLAGS[0],,}
  printf '%s  %-10s %-8s CPU %5s%%  load %5s  RAM free %5s%%  disk free %5s%%  net %s/%s KB/s  %s=%s\n' \
    "${TS:11}" "${FACE[$mood]}" "$mood" "$CPU" "$LOAD1" "$MEM_AVAIL" "$DISK_FREE" "$NET_RX" "$NET_TX" "$EXTRA_METRIC" "$EXTRA"
}

init_history() {
  if [ -f "$HISTORY" ] && [ "$(head -n 1 "$HISTORY")" != "$HEADER" ]; then
    local bak; bak="$HISTORY.$(date +%s).bak"
    mv "$HISTORY" "$bak"
    echo "collector: log format changed - old history moved to $bak"
  fi
  [ -f "$HISTORY" ] || echo "$HEADER" > "$HISTORY"
  touch "$ALERTS"
}

write_meta() {
  local os="Linux"
  [ -r /etc/os-release ] && os=$(. /etc/os-release && echo "${PRETTY_NAME:-Linux}")
  cat > "$META.tmp.$$" <<EOF
{
  "user": "$(id -un)", "host": "$(hostname)", "kernel": "$(uname -r)", "os": "$os",
  "cpus": $CPUS, "interval": $INTERVAL, "extra_metric": "$EXTRA_METRIC",
  "started": "$(date '+%F %T')",
  "thresholds": {
    "cpu_tired": $CPU_TIRED_PCT, "load_tired": $LOAD_TIRED,
    "disk_hungry_free": $DISK_HUNGRY_FREE_PCT, "mem_hungry_avail": $MEM_HUNGRY_AVAIL_PCT,
    "fever": $FEVER_THRESHOLD, "net_busy": $NET_BUSY_KBS
  }
}
EOF
  mv -f "$META.tmp.$$" "$META"
}

# =============================================================================
#  MAIN
# =============================================================================
mkdir -p "$DATA_DIR"
load_faces

# first reading = the "previous" values for the first difference
read -r PREV_CPU_T PREV_CPU_I < <(read_cpu)
read -r PREV_RX PREV_TX < <(read_net)
printf -v PREV_T '%(%s)T' -1

if [ "$ONCE" = 1 ]; then
  sleep 1
  sample; evaluate
  echo "$HEADER"
  echo "$TS,$EPOCH,$CPU,$LOAD1,$MEM,$MEM_AVAIL,$DISK_USED,$DISK_FREE,$NET_RX,$NET_TX,$PROCS,$ZOMBIES,$OPEN_FDS,$EXTRA,$STATUS"
  print_line
  exit 0
fi

init_history
write_meta
trap 'echo; echo "collector: stopped"; rm -f "$LATEST".tmp.* "$META".tmp.*; exit 0' INT TERM
echo "collector: $(id -un)@$(hostname) - one line every ${INTERVAL}s -> $HISTORY (extra metric: $EXTRA_METRIC)"

while true; do
  sleep "$INTERVAL" & wait $!            # "& wait" lets Ctrl+C / kill stop us instantly
  sample
  evaluate
  write_outputs
  raise_alerts
  print_line
done
