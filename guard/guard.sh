#!/usr/bin/env bash
# =============================================================================
#  SysPet - THE GUARD DOG   guard/guard.sh                      owner: Member 4
#
#  Defensive checks on OUR OWN Kali VM, every GUARD_INTERVAL seconds:
#    1. logins  - failed login / sudo / su attempts      (journalctl or auth.log)
#    2. ports   - a NEW listening port appeared           (ss -ltn)
#    3. procs   - an UNKNOWN process is eating the CPU    (ps --sort=-pcpu)
#    4. files   - an important file changed               (sha256sum -c)
#    5. self    - the guard itself is not running as root
#
#  Any event -> one ALERT line in data/alerts.log and Nilo is SCARED for
#  SCARED_HOLD_SECONDS. The state for the web page is in data/guard.json.
#
#  Usage:  ./guard/guard.sh           run forever
#          ./guard/guard.sh --once    one round of checks, printed
#          ./guard/guard.sh --reset   forget all baselines (ports, files)
#
#  Runs as a normal user. It only READS system state; it never changes it.
# =============================================================================
set -u
export LC_ALL=C                          # stable sort/comm order, "." decimals
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"

# ---- guard settings (edit these live) -------------------------------------------
GUARD_INTERVAL=15                # seconds between two rounds of checks
SCARED_HOLD_SECONDS=120          # how long Nilo stays scared after an event

CHECK_LOGINS=1; CHECK_PORTS=1; CHECK_PROCS=1; CHECK_FILES=1    # 0 = switch a check off

# 1. failed logins
FAILED_LOGIN_LIMIT=1             # this many failures in one round = alarm
FAIL_REGEX='Failed password|authentication failure|FAILED (LOGIN|SU)|incorrect password attempt|Invalid user'

# 2. listening ports
ALLOWED_PORTS="8000"             # our own dashboard (start.sh) - never an alarm
WATCH_UDP=0                      # 1 = also watch UDP (noisier: DHCP, mDNS come and go)

# 3. high-CPU processes (ps %CPU = CPU time / lifetime of the process)
HIGH_CPU_PCT=50
TOP_N=10
KNOWN_PROCS=(                    # process names (ps "comm", max 15 chars) we trust
  yes stress stress-ng           # our own stress tests from the diary
  python3                        # the dashboard web server
  firefox-esr firefox "Web Content" "Isolated Web Co" "WebExtensions" "Privileged Cont"
  "GPU Process" "RDD Process" "Socket Process" chromium chrome
  Xorg xfwm4 xfdesktop xfce4-panel gnome-shell kwin_x11 plasmashell
  qterminal xfce4-terminal code bash zsh sh awk ps sort
  VBoxClient vmtoolsd packagekitd apt dpkg updatedb.plocate
)

# 4. file integrity - files a normal user can read and an attacker likes to touch
WATCH_FILES=(
  /etc/passwd /etc/group /etc/hosts /etc/crontab /etc/ssh/sshd_config
  "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.profile" "$HOME/.ssh/authorized_keys"
)
REBASELINE_ON_CHANGE=1           # 1 = alert once per change, then accept the new version

# ---- files ------------------------------------------------------------------------
DATA="$ROOT/data"
STATE="$DATA/guard"                 # baselines live here
ALERTS="$DATA/alerts.log"
STATUS_JSON="$DATA/guard.json"
mkdir -p "$STATE"

if [ "${1:-}" = "--reset" ]; then
  rm -f "$STATE"/*; echo "guard: baselines forgotten - the next run takes new ones"; exit 0
fi

if [ "$(id -u)" -eq 0 ] && [ "${ALLOW_ROOT:-0}" != "1" ]; then
  echo "guard: refusing to run as root - a guard dog does not need the master key (ALLOW_ROOT=1 overrides)" >&2
  exit 1
fi

declare -A CHECK_STATUS=() CHECK_DETAIL=()
LAST_EVENT=$(cat "$STATE/last_event" 2>/dev/null || echo 0)
LAST_REASON=$(cat "$STATE/last_reason" 2>/dev/null || echo "")
NOW=0

# =============================================================================
#  helpers
# =============================================================================
set_check() { CHECK_STATUS[$1]=$2; CHECK_DETAIL[$1]=$3; }

log_event() {                     # $1=code $2=message
  local ts
  printf -v ts '%(%Y-%m-%d %H:%M:%S)T' -1
  LAST_EVENT=$NOW; LAST_REASON=$2
  echo "$LAST_EVENT" > "$STATE/last_event"
  echo "$LAST_REASON" > "$STATE/last_reason"
  echo "$ts|$NOW|ALERT|guard|$1|$2" >> "$ALERTS"
  printf '\033[1;35m[GUARD] %s  %s: %s\033[0m\n' "$ts" "$1" "$2"
  if [ -n "${DISPLAY:-}" ] && command -v notify-send >/dev/null 2>&1; then
    notify-send -u critical -a SysPet "SysPet guard dog: $1" "$2" 2>/dev/null || true
  fi
}

is_known_proc() {
  local p
  for p in "${KNOWN_PROCS[@]}"; do [ "$p" = "$1" ] && return 0; done
  return 1
}

is_allowed_port() {
  local p
  for p in $ALLOWED_PORTS; do [ "$p" = "$1" ] && return 0; done
  return 1
}

can_read_system_journal() {
  id -nG | tr ' ' '\n' | grep -qxE 'adm|systemd-journal|wheel|root'
}

json_escape() { local s=$1; s=${s//\\/\\\\}; s=${s//\"/\\\"}; s=${s//$'\t'/ }; printf '%s' "$s"; }

# =============================================================================
#  CHECK 1 - failed logins
#  journalctl --cursor-file remembers where we stopped, so each failure is
#  counted exactly once. Kali has no auth.log by default (no rsyslog), so the
#  journal is the main source; auth.log is the fallback (byte offset).
# =============================================================================
check_logins() {
  local lines="" n=0 src
  if command -v journalctl >/dev/null 2>&1 && can_read_system_journal; then
    src="journalctl"
    local cursor="$STATE/journal.cursor"
    if [ ! -s "$cursor" ]; then           # first run: start from "now", ignore old failures
      journalctl -n 1 -q --no-pager --show-cursor 2>/dev/null | sed -n 's/^-- cursor: //p' > "$cursor"
    fi
    lines=$(journalctl --cursor-file="$cursor" -q --no-pager 2>/dev/null | grep -E "$FAIL_REGEX" || true)
  elif [ -r /var/log/auth.log ]; then
    src="/var/log/auth.log"
    local size offset
    size=$(stat -c %s /var/log/auth.log)
    offset=$(cat "$STATE/auth.offset" 2>/dev/null || echo "$size")
    [ "$size" -lt "$offset" ] && offset=0      # the log was rotated
    lines=$(tail -c +"$(( offset + 1 ))" /var/log/auth.log | grep -E "$FAIL_REGEX" || true)
    echo "$size" > "$STATE/auth.offset"
  else
    set_check logins skipped "cannot read the system journal - run: sudo usermod -aG adm \$USER, then log out and in"
    return
  fi

  [ -n "$lines" ] && n=$(printf '%s\n' "$lines" | wc -l)
  if [ "$n" -ge "$FAILED_LOGIN_LIMIT" ]; then
    local last; last=$(printf '%s\n' "$lines" | tail -n 1 | cut -c1-160)
    log_event LOGIN "$n failed login attempt(s): $last"
    set_check logins alert "$n failed attempt(s) - $last"
  else
    set_check logins ok "no failed logins ($src)"
  fi
}

# =============================================================================
#  CHECK 2 - new listening ports
#  baseline = the ports open the first time the guard ran. A port that is not
#  in the baseline (and not allowed) raises ONE alert; if it closes and opens
#  again it alerts again.
# =============================================================================
list_ports() {          # prints "proto address process" - process only if it is ours
  {
    ss -Hltnp 2>/dev/null | awk '{ p = "-"; if (match($0, /users:\(\("[^"]+"/)) p = substr($0, RSTART + 9, RLENGTH - 10); print "tcp", $4, p }'
    if [ "$WATCH_UDP" = 1 ]; then
      ss -Hlunp 2>/dev/null | awk '{ p = "-"; if (match($0, /users:\(\("[^"]+"/)) p = substr($0, RSTART + 9, RLENGTH - 10); print "udp", $4, p }'
    fi
  } | sort -u
}

check_ports() {
  local now_file="$STATE/ports.now" base="$STATE/ports.baseline" alerted="$STATE/ports.alerted"
  list_ports > "$now_file"
  if [ ! -f "$base" ]; then
    cut -d' ' -f1,2 "$now_file" | sort -u > "$base"
    set_check ports ok "baseline saved: $(wc -l < "$base") listening port(s)"
    return
  fi
  touch "$alerted"

  local new count=0 list="" proto addr port proc
  new=$(cut -d' ' -f1,2 "$now_file" | sort -u | comm -23 - "$base")
  while read -r proto addr; do
    [ -z "$proto" ] && continue
    port=${addr##*:}
    is_allowed_port "$port" && continue
    count=$(( count + 1 )); list+="$proto $addr "
    if ! grep -qxF "$proto $addr" "$alerted"; then
      proc=$(awk -v p="$proto" -v a="$addr" '$1 == p && $2 == a { print $3; exit }' "$now_file")
      log_event PORT "New listening port $proto $addr (process: $proc)"
      echo "$proto $addr" >> "$alerted"
    fi
  done <<< "$new"

  # forget closed ports so that re-opening them alerts again
  cut -d' ' -f1,2 "$now_file" | sort -u > "$STATE/ports.keys"
  grep -xFf "$STATE/ports.keys" "$alerted" > "$alerted.new" || true
  mv -f "$alerted.new" "$alerted"

  if [ "$count" -gt 0 ]; then set_check ports alert "unexpected: $list"
  else set_check ports ok "$(wc -l < "$now_file") listening port(s), all known"; fi
}

# =============================================================================
#  CHECK 3 - unknown processes using a lot of CPU
# =============================================================================
check_procs() {
  local alerted="$STATE/procs.alerted" hits=0 list="" pid user pcpu comm
  touch "$alerted"
  while read -r pid user pcpu comm; do
    [ -z "$pid" ] && continue
    # list is sorted by CPU: the first one below the line ends the loop
    awk -v c="$pcpu" -v t="$HIGH_CPU_PCT" 'BEGIN { exit !(c >= t) }' || break
    is_known_proc "$comm" && continue
    hits=$(( hits + 1 )); list+="$comm(pid $pid, $user, $pcpu%) "
    if ! grep -qx "$pid" "$alerted"; then
      log_event PROC "Unknown process '$comm' (pid $pid, user $user) is using ${pcpu}% CPU"
      echo "$pid" >> "$alerted"
    fi
  done < <(ps -eo pid=,user=,pcpu=,comm= --sort=-pcpu | head -n "$TOP_N")

  if [ "$hits" -gt 0 ]; then set_check procs alert "$list"
  else set_check procs ok "no unknown process above ${HIGH_CPU_PCT}% CPU"; fi
}

# =============================================================================
#  CHECK 4 - file integrity with sha256sum
# =============================================================================
make_file_baseline() {
  local f files=()
  for f in "${WATCH_FILES[@]}"; do [ -f "$f" ] && [ -r "$f" ] && files+=("$f"); done
  [ "${#files[@]}" -gt 0 ] && sha256sum "${files[@]}" > "$STATE/files.sha256"
}

check_files() {
  local base="$STATE/files.sha256"
  if [ ! -f "$base" ]; then
    make_file_baseline
    set_check files ok "baseline saved: $(wc -l < "$base" 2>/dev/null || echo 0) file(s)"
    return
  fi
  local failed
  failed=$(sha256sum -c "$base" 2>/dev/null | grep ': FAILED' || true)
  if [ -n "$failed" ]; then
    local line names=""
    while IFS= read -r line; do
      log_event FILE "File changed or deleted: ${line%%:*}"
      names+="${line%%:*} "
    done <<< "$failed"
    set_check files alert "changed: $names"
    [ "$REBASELINE_ON_CHANGE" = 1 ] && make_file_baseline
  else
    set_check files ok "$(wc -l < "$base") watched file(s) unchanged"
  fi
}

# =============================================================================
#  CHECK 5 - least privilege (the replacement for "non-root containers")
# =============================================================================
check_self() {
  set_check self ok "running as $(id -un) (uid $(id -u), not root), writes only to data/"
}

# =============================================================================
#  status for the web page
# =============================================================================
write_status() {
  local scared=false ts items="" c
  if [ "$LAST_EVENT" -gt 0 ] && [ $(( NOW - LAST_EVENT )) -lt "$SCARED_HOLD_SECONDS" ]; then scared=true; fi
  printf -v ts '%(%Y-%m-%d %H:%M:%S)T' "$NOW"
  for c in logins ports procs files self; do
    [ -z "${CHECK_STATUS[$c]:-}" ] && set_check "$c" off "check switched off"
    items+="{\"name\":\"$c\",\"status\":\"${CHECK_STATUS[$c]}\",\"detail\":\"$(json_escape "${CHECK_DETAIL[$c]}")\"},"
  done
  cat > "$STATUS_JSON.tmp.$$" <<EOF
{
  "updated": "$ts", "epoch": $NOW, "interval": $GUARD_INTERVAL,
  "scared": $scared, "scared_hold_s": $SCARED_HOLD_SECONDS,
  "last_event_epoch": $LAST_EVENT, "scared_reason": "$(json_escape "$LAST_REASON")",
  "user": "$(id -un)", "root": false,
  "checks": [${items%,}]
}
EOF
  mv -f "$STATUS_JSON.tmp.$$" "$STATUS_JSON"
}

run_checks() {
  printf -v NOW '%(%s)T' -1
  CHECK_STATUS=(); CHECK_DETAIL=()
  [ "$CHECK_LOGINS" = 1 ] && check_logins
  [ "$CHECK_PORTS" = 1 ]  && check_ports
  [ "$CHECK_PROCS" = 1 ]  && check_procs
  [ "$CHECK_FILES" = 1 ]  && check_files
  check_self
  write_status
}

print_status() {
  local c
  for c in logins ports procs files self; do
    printf '  %-7s %-7s %s\n' "$c" "${CHECK_STATUS[$c]}" "${CHECK_DETAIL[$c]}"
  done
}

# =============================================================================
#  MAIN
# =============================================================================
touch "$ALERTS"
if [ "${1:-}" = "--once" ]; then run_checks; print_status; exit 0; fi

trap 'echo "guard: stopped"; rm -f "$STATUS_JSON".tmp.*; exit 0' INT TERM
echo "guard: watching as $(id -un) every ${GUARD_INTERVAL}s (logins=$CHECK_LOGINS ports=$CHECK_PORTS procs=$CHECK_PROCS files=$CHECK_FILES)"
while true; do
  run_checks
  sleep "$GUARD_INTERVAL" & wait $!
done
