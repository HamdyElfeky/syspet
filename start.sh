#!/usr/bin/env bash
# =============================================================================
#  SysPet - start.sh   one command to wake Nilo up              owner: Member 2
#  (our course dropped Docker, so this replaces "docker compose up")
#
#    ./start.sh           start web + collector + guard + brain, show alerts live,
#                         Ctrl+C stops EVERYTHING cleanly
#    ./start.sh status    which services are running
#    ./start.sh stop      stop services left over from a closed terminal
#
#  Every service runs in its own process group (setsid), its PID is kept in
#  data/run/<name>.pid and its output goes to data/logs/<name>.log.
# =============================================================================
set -u

# ---- settings -------------------------------------------------------------------
WEB_PORT=8000
WEB_BIND=127.0.0.1             # only this machine can open the dashboard
OPEN_BROWSER=1                 # 1 = open the dashboard with xdg-open
SERVICES=(web collector guard brain)    # start order

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA="$ROOT/data"
RUN="$DATA/run"
LOGS="$DATA/logs"
URL="http://$WEB_BIND:$WEB_PORT/web/"

c_red=$'\033[1;31m'; c_grn=$'\033[1;32m'; c_yel=$'\033[1;33m'; c_mag=$'\033[1;35m'; c_cyn=$'\033[1;36m'; c_off=$'\033[0m'

pid_of()   { cat "$RUN/$1.pid" 2>/dev/null; }
is_alive() { local p; p=$(pid_of "$1"); [ -n "$p" ] && kill -0 "$p" 2>/dev/null; }

start_service() {
  local name=$1 cmd=()
  case "$name" in                              # the command line of each service
    web)       cmd=(python3 -m http.server "$WEB_PORT" --bind "$WEB_BIND" --directory "$ROOT") ;;
    collector) cmd=("$ROOT/collector/collector.sh") ;;
    guard)     cmd=("$ROOT/guard/guard.sh") ;;
    brain)     cmd=("$ROOT/brain/predict.sh") ;;
  esac
  # setsid = new session + process group, so we can later kill the service
  # AND its children (sleep, awk, ...) with one "kill -- -PGID".
  setsid "${cmd[@]}" > "$LOGS/$name.log" 2>&1 < /dev/null &
  echo $! > "$RUN/$name.pid"
  printf '  %-10s pid %-7s log data/logs/%s.log\n' "$name" "$!" "$name"
}

stop_all() {
  local name pid i
  for name in "${SERVICES[@]}"; do
    pid=$(pid_of "$name") || continue
    [ -z "$pid" ] && continue
    kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
  done
  for i in 1 2 3 4 5 6; do                       # give them 3 s to say goodbye
    local alive=0
    for name in "${SERVICES[@]}"; do is_alive "$name" && alive=1; done
    [ "$alive" = 0 ] && break
    sleep 0.5
  done
  for name in "${SERVICES[@]}"; do               # still there? force it
    if is_alive "$name"; then pid=$(pid_of "$name"); kill -KILL -- "-$pid" 2>/dev/null || kill -KILL "$pid" 2>/dev/null; fi
    rm -f "$RUN/$name.pid"
  done
}

status() {
  local name
  for name in "${SERVICES[@]}"; do
    if is_alive "$name"; then printf '  %-10s %srunning%s (pid %s)\n' "$name" "$c_grn" "$c_off" "$(pid_of "$name")"
    else printf '  %-10s %sstopped%s\n' "$name" "$c_red" "$c_off"; fi
  done
}

preflight() {
  if [ "$(id -u)" -eq 0 ]; then
    echo "${c_red}Do not run SysPet as root.${c_off} Use your normal user (e.g. kali). Least privilege!"
    exit 1
  fi
  local missing=() cmd
  for cmd in bash awk sed ps ss df sha256sum setsid python3 nproc; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    echo "${c_red}Missing commands:${c_off} ${missing[*]}  ->  sudo apt install -y iproute2 procps coreutils util-linux python3 gawk"
    exit 1
  fi
  if command -v ss >/dev/null && ss -Hltn "sport = :$WEB_PORT" 2>/dev/null | grep -q .; then
    echo "${c_red}Port $WEB_PORT is already in use.${c_off} Change WEB_PORT at the top of start.sh, or run ./start.sh stop"
    exit 1
  fi
}

# ---- sub-commands ----------------------------------------------------------------
case "${1:-start}" in
  status) status; exit 0 ;;
  stop)   stop_all; echo "SysPet stopped."; exit 0 ;;
  start)  ;;
  *) echo "usage: $0 [start|status|stop]"; exit 1 ;;
esac

for name in "${SERVICES[@]}"; do
  if is_alive "$name"; then echo "SysPet is already running ($name). Use: ./start.sh status | ./start.sh stop"; exit 1; fi
done

preflight
umask 027                                      # our files: owner rw, group r, others nothing
mkdir -p "$DATA" "$RUN" "$LOGS" "$DATA/guard"
chmod +x "$ROOT"/collector/*.sh "$ROOT"/brain/*.sh "$ROOT"/guard/*.sh 2>/dev/null
touch "$DATA/alerts.log"

CLEANED=0
cleanup() {
  [ "$CLEANED" = 1 ] && return
  CLEANED=1
  echo; echo "${c_yel}Stopping SysPet...${c_off}"
  stop_all
  echo "Nilo is asleep. Bye! (-v-) zZ"
}
trap cleanup EXIT
trap 'exit 0' INT TERM                         # Ctrl+C -> EXIT trap -> cleanup

cat <<'EOF'

      .---.
     / ^ ^ \     SysPet - waking Nilo up...
    |   v   |
   /|=======|\
     \_____/
     _/   \_
EOF
echo "Starting services as $(id -un)@$(hostname):"
for name in "${SERVICES[@]}"; do
  start_service "$name"
  sleep 0.4
done

sleep 1.5
for name in "${SERVICES[@]}"; do
  if ! is_alive "$name"; then
    echo "${c_red}$name failed to start. Last lines of data/logs/$name.log:${c_off}"
    tail -n 15 "$LOGS/$name.log"
    exit 1
  fi
done

echo
echo "  Dashboard : ${c_cyn}$URL${c_off}"
echo "  Report    : ${c_cyn}${URL}report.html${c_off}"
echo "  Stress it : ./collector/stress.sh cpu 120   (in another terminal)"
echo "  Stop      : Ctrl+C"
echo
echo "Live alerts (data/alerts.log):"

if [ "$OPEN_BROWSER" = 1 ] && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v xdg-open >/dev/null; then
  (xdg-open "$URL" >/dev/null 2>&1 &)
fi

# ---- foreground: print new alert lines in colour + watch the services ----------
seen=$(wc -l < "$DATA/alerts.log")
while true; do
  total=$(wc -l < "$DATA/alerts.log")
  if [ "$total" -lt "$seen" ]; then seen=0; fi           # file was emptied
  if [ "$total" -gt "$seen" ]; then
    tail -n +"$((seen + 1))" "$DATA/alerts.log" | head -n "$((total - seen))" | while IFS='|' read -r ts _ level src code msg; do
      case "$level" in
        ALERT) col=$c_mag ;; WARN) col=$c_red ;; *) col=$c_grn ;;
      esac
      printf '%s[%-5s] %s %-9s %-6s %s%s\n' "$col" "$level" "$ts" "$src" "$code" "$msg" "$c_off"
    done
    seen=$total
  fi
  for name in "${SERVICES[@]}"; do
    if ! is_alive "$name"; then
      echo "${c_red}$name stopped unexpectedly - see data/logs/$name.log${c_off}"
      tail -n 5 "$LOGS/$name.log"
      exit 1
    fi
  done
  sleep 1
done
