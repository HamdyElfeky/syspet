#!/usr/bin/env bash
# =============================================================================
#  SysPet - THE BRAIN   brain/predict.sh                        owner: Member 3
#
#  Learns what is "normal" from data/history.csv and predicts Nilo's mood for
#  the next 30 minutes. The maths is in brain/model.awk; this script turns the
#  numbers into a human sentence and writes:
#     data/prediction.json   read by the web page (Worried mood)
#     data/brain.log         every prediction, for the evidence pack
#
#  Usage:  ./brain/predict.sh          predict every BRAIN_INTERVAL seconds
#          ./brain/predict.sh --once   one prediction, printed (demo / testing)
# =============================================================================
set -u
export LC_ALL=C
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"

# ---- thresholds: the SAME lines the senses use (defaults if the file is missing)
CPU_TIRED_PCT=70; LOAD_TIRED_PER_CPU=1.5; DISK_HUNGRY_FREE_PCT=10
MEM_HUNGRY_AVAIL_PCT=10; FEVER_THRESHOLD=25000; EXTRA_METRIC="fds"
# shellcheck source=../collector/thresholds.conf
[ -f "$ROOT/collector/thresholds.conf" ] && source "$ROOT/collector/thresholds.conf"

# ---- brain settings (edit these live) -----------------------------------------
BRAIN_INTERVAL=60        # seconds between two predictions
HORIZON_MIN=30           # how far ahead we predict (minutes)
WINDOW_MIN=10            # recent window used for the trend / moving average (minutes)
BASELINE_HOURS=24        # "normal" = mean of the last N hours of history
MIN_SAMPLES=6            # fewer samples than this in the window -> no opinion
R2_MIN=0.60              # trust the straight-line trend only if it fits at least this well
UNUSUAL_Z=2              # mention a metric when it is this many std-devs from normal

HISTORY="${HISTORY:-$ROOT/data/history.csv}"
OUT_JSON="$ROOT/data/prediction.json"
OUT_LOG="$ROOT/data/brain.log"
CPUS=$(nproc 2>/dev/null || echo 1)
LOAD_TIRED=$(awk -v p="$LOAD_TIRED_PER_CPU" -v n="$CPUS" 'BEGIN { printf "%.2f", p * n }')

if [ "$(id -u)" -eq 0 ] && [ "${ALLOW_ROOT:-0}" != "1" ]; then
  echo "brain: refusing to run as root (ALLOW_ROOT=1 overrides)" >&2; exit 1
fi

label_of() {
  case "$1" in
    cpu_pct) echo "CPU" ;;            load1) echo "Load" ;;
    mem_avail_pct) echo "Free RAM" ;; disk_free_pct) echo "Free disk" ;;
    extra) echo "Extra metric ($EXTRA_METRIC)" ;; *) echo "$1" ;;
  esac
}
unit_of() { case "$1" in *_pct) echo "%" ;; *) echo "" ;; esac; }
rank_of() { case "$1" in FEVERISH) echo 3 ;; HUNGRY) echo 2 ;; TIRED) echo 1 ;; *) echo 0 ;; esac; }
json_escape() { local s=$1; s=${s//\\/\\\\}; s=${s//\"/\\\"}; printf '%s' "$s"; }
is_unusual() { awk -v z="$1" -v k="$UNUSUAL_Z" 'BEGIN { exit !(z >= k || z <= -k) }'; }

predict_once() {
  local now ts
  printf -v now '%(%s)T' -1
  printf -v ts '%(%Y-%m-%d %H:%M:%S)T' "$now"

  if [ ! -s "$HISTORY" ] || [ "$(wc -l < "$HISTORY")" -lt 2 ]; then
    REASON="Not enough history yet - let the collector run for a few minutes."
    WORRIED=false; PRED_MOOD="NONE"; METRICS_JSON=""
    write_outputs "$now" "$ts"; return
  fi

  local rows
  mapfile -t rows < <(awk -v now="$now" -v window_s=$(( WINDOW_MIN * 60 )) \
      -v baseline_s=$(( BASELINE_HOURS * 3600 )) -v horizon="$HORIZON_MIN" \
      -v min_n="$MIN_SAMPLES" -v r2_min="$R2_MIN" \
      -v cpu_t="$CPU_TIRED_PCT" -v load_t="$LOAD_TIRED" -v mem_t="$MEM_HUNGRY_AVAIL_PCT" \
      -v disk_t="$DISK_HUNGRY_FREE_PCT" -v fever_t="$FEVER_THRESHOLD" \
      -f "$HERE/model.awk" "$HISTORY")

  WORRIED=false; PRED_MOOD="HAPPY"; METRICS_JSON=""; DETAILS=""
  local trouble_txt=() calm_txt=() note_txt=() best_rank=0
  local row name last avg bavg bstd slope r2 pred method thr dir trouble nowbad eta mood n z label u word

  for row in "${rows[@]}"; do
    IFS='|' read -r name last avg bavg bstd slope r2 pred method thr dir trouble nowbad eta mood n z <<< "$row"
    label=$(label_of "$name"); u=$(unit_of "$name")

    if [ "$method" = "nodata" ]; then
      calm_txt+=("$label: only $n samples in the last ${WINDOW_MIN} min")
      DETAILS+=$(printf '  %-26s not enough data (%s samples)' "$label" "$n")$'\n'
      continue
    fi

    [[ $slope == -* ]] && word="falling" || word="rising"

    if [ "$trouble" = 1 ]; then
      WORRIED=true
      if [ "$(rank_of "$mood")" -gt "$best_rank" ]; then best_rank=$(rank_of "$mood"); PRED_MOOD=$mood; fi
      local eta_txt=""
      [ "$eta" != "NA" ] && eta_txt=" in ~$eta min"
      if [ "$method" = "trend" ] && [ "$nowbad" = 0 ]; then
        trouble_txt+=("$label is $word ${slope#-}$u per minute and the line fits well (R2=$r2). Now ${last}$u; in ${HORIZON_MIN} min about ${pred}$u, crossing our ${thr}$u line${eta_txt} -> Nilo will be $mood.")
      elif [ "$method" = "trend" ]; then
        trouble_txt+=("$label is already past the line (${last}$u vs ${thr}$u) and still $word -> $mood will last.")
      else
        trouble_txt+=("$label averaged ${avg}$u over the last ${WINDOW_MIN} min (line ${thr}$u). There is no clear trend (R2=$r2), so the brain expects it to stay there -> $mood.")
      fi
    else
      calm_txt+=("$label ~${avg}$u (normal ${bavg}+/-${bstd})")
    fi
    if is_unusual "$z"; then note_txt+=("$label is ${z} std-devs away from its normal ${bavg}$u."); fi

    DETAILS+=$(printf '  %-26s now %8s  avg %8s  normal %8s+/-%-7s slope %7s/min  R2 %4s  %-7s -> %8s  %s' \
      "$label" "$last$u" "$avg$u" "$bavg" "$bstd" "$slope" "$r2" "$method" "$pred$u" \
      "$([ "$trouble" = 1 ] && echo "TROUBLE ($mood)" || echo ok)")$'\n'

    METRICS_JSON+="{\"name\":\"$name\",\"label\":\"$(json_escape "$label")\",\"now\":$last,\"avg\":$avg,\"baseline\":$bavg,\"std\":$bstd,\"slope\":$slope,\"r2\":$r2,\"predicted\":$pred,\"method\":\"$method\",\"threshold\":$thr,\"direction\":\"$dir\",\"trouble\":$([ "$trouble" = 1 ] && echo true || echo false),\"mood\":\"$mood\",\"samples\":$n},"
  done

  if [ "$WORRIED" = true ]; then
    REASON="${trouble_txt[*]}"
  else
    local IFS_SAVE=$IFS; IFS=';'
    REASON="All calm for the next ${HORIZON_MIN} min - Nilo stays happy. ${calm_txt[*]}."
    IFS=$IFS_SAVE
    REASON=${REASON//;/; }
  fi
  [ "${#note_txt[@]}" -gt 0 ] && REASON+=" Unusual: ${note_txt[*]}"

  write_outputs "$now" "$ts"
}

write_outputs() {
  local now=$1 ts=$2 tmp="$OUT_JSON.tmp.$$"
  cat > "$tmp" <<EOF
{
  "generated": "$ts", "epoch": $now,
  "horizon_min": $HORIZON_MIN, "window_min": $WINDOW_MIN, "baseline_hours": $BASELINE_HOURS,
  "worried": $WORRIED, "predicted_mood": "$PRED_MOOD",
  "reason": "$(json_escape "$REASON")",
  "metrics": [${METRICS_JSON%,}]
}
EOF
  mv -f "$tmp" "$OUT_JSON"

  {
    echo "==== SysPet brain  $ts  (next ${HORIZON_MIN} min) ===="
    if [ "$WORRIED" = true ]; then echo "Prediction : WORRIED -> $PRED_MOOD"; else echo "Prediction : calm"; fi
    echo "Reason     : $REASON"
    [ -n "${DETAILS:-}" ] && { echo "Details    :"; printf '%s' "$DETAILS"; }
    echo
  } | tee -a "$OUT_LOG"
}

# ---- main ----------------------------------------------------------------------
mkdir -p "$ROOT/data"
if [ "${1:-}" = "--once" ]; then predict_once; exit 0; fi

trap 'echo "brain: stopped"; rm -f "$OUT_JSON".tmp.*; exit 0' INT TERM
echo "brain: predicting every ${BRAIN_INTERVAL}s (window ${WINDOW_MIN} min, horizon ${HORIZON_MIN} min, R2 >= ${R2_MIN} -> trend)"
while true; do
  predict_once
  sleep "$BRAIN_INTERVAL" & wait $!
done
