# =============================================================================
#  SysPet - THE BRAIN's maths   brain/model.awk                owner: Member 3
#
#  Reads data/history.csv (the header names the columns, so the column ORDER
#  can change without breaking the brain) and, for each watched metric:
#
#    baseline  = mean and standard deviation over the last BASELINE period
#                ("what is normal for OUR machine")
#    window    = the last WINDOW minutes, used for the forecast
#    trend     = least-squares straight line  v = intercept + slope * minutes
#    r2        = how well that line fits (1 = perfect line, 0 = pure noise)
#
#    forecast in HORIZON minutes:
#      if r2 >= r2_min  -> follow the trend line   (disk / RAM fill up smoothly)
#      else             -> moving average of window (CPU jumps around: a line
#                          through noise would predict nonsense)
#
#  Variables passed with -v by predict.sh:
#    now window_s baseline_s horizon min_n r2_min
#    cpu_t load_t mem_t disk_t fever_t           (the senses' thresholds)
#
#  Output: one line per metric, "|" separated (predict.sh turns it into words):
#    name|now|win_avg|base_avg|base_std|slope_per_min|r2|predicted|method|
#    threshold|direction|trouble|now_bad|eta_min|mood|samples|z
# =============================================================================
BEGIN {
  FS = ","
  nm = split("cpu_pct load1 mem_avail_pct disk_free_pct extra", M, " ")

  # direction "up"   = trouble when the value goes ABOVE the line
  # direction "down" = trouble when the value goes BELOW the line
  thr["cpu_pct"]       = cpu_t;   dir["cpu_pct"]       = "up";   mood["cpu_pct"]       = "TIRED"
  thr["load1"]         = load_t;  dir["load1"]         = "up";   mood["load1"]         = "TIRED"
  thr["mem_avail_pct"] = mem_t;   dir["mem_avail_pct"] = "down"; mood["mem_avail_pct"] = "HUNGRY"
  thr["disk_free_pct"] = disk_t;  dir["disk_free_pct"] = "down"; mood["disk_free_pct"] = "HUNGRY"
  thr["extra"]         = fever_t; dir["extra"]         = "up";   mood["extra"]         = "FEVERISH"
}

NR == 1 { for (i = 1; i <= NF; i++) col[$i] = i; next }     # header -> column numbers

{
  t = $(col["epoch"]) + 0
  if (t < now - baseline_s || t > now + 60) next              # outside the baseline period

  for (k = 1; k <= nm; k++) {
    m = M[k]
    if (!(m in col)) continue
    v = $(col[m])
    if (v == "" || v == "NA") continue
    v += 0

    bn[m]++; bs[m] += v; bss[m] += v * v                      # baseline sums

    if (t >= now - window_s) {                                # recent window
      x = (t - now) / 60                                      # minutes; 0 = now, past < 0
      wn[m]++
      sx[m] += x; sy[m] += v
      sxx[m] += x * x; sxy[m] += x * v; syy[m] += v * v
      last[m] = v                                             # rows are in time order
    }
  }
}

END {
  for (k = 1; k <= nm; k++) {
    m = M[k]; n = wn[m] + 0
    if (n < min_n) {
      printf "%s|NA|NA|NA|NA|NA|NA|NA|nodata|%s|%s|0|0|NA|%s|%d|0\n", m, thr[m], dir[m], mood[m], n
      continue
    }

    avg  = sy[m] / n                                          # moving average of the window
    bavg = bs[m] / bn[m]
    var  = bss[m] / bn[m] - bavg * bavg
    bstd = (var > 0) ? sqrt(var) : 0
    z    = (bstd > 0) ? (avg - bavg) / bstd : 0               # how unusual is "now"?

    # least squares:  slope = (n*Sxy - Sx*Sy) / (n*Sxx - Sx^2)
    den = n * sxx[m] - sx[m] * sx[m]
    slope = 0; icpt = avg; r2 = 0
    if (den > 0) {
      slope = (n * sxy[m] - sx[m] * sy[m]) / den
      icpt  = (sy[m] - slope * sx[m]) / n                     # trend value at x = 0 (now)
      dy    = n * syy[m] - sy[m] * sy[m]
      if (dy > 0) r2 = (n * sxy[m] - sx[m] * sy[m]) ^ 2 / (den * dy)
    }

    if (r2 >= r2_min) { pred = icpt + slope * horizon; method = "trend" }
    else              { pred = avg;                    method = "average" }

    if (m ~ /_pct$/) { if (pred > 100) pred = 100; if (pred < 0) pred = 0 }
    else if (pred < 0) pred = 0

    if (dir[m] == "up") { trouble = (pred >= thr[m]); nowbad = (last[m] >= thr[m]) }
    else                { trouble = (pred <= thr[m]); nowbad = (last[m] <= thr[m]) }

    # minutes until the trend line crosses the threshold
    eta = "NA"
    if (method == "trend" && !nowbad && slope != 0) {
      e = (thr[m] - icpt) / slope
      if (e > 0 && e <= horizon) eta = sprintf("%.0f", e)
    }

    printf "%s|%.2f|%.2f|%.2f|%.2f|%.3f|%.2f|%.2f|%s|%s|%s|%d|%d|%s|%s|%d|%.1f\n", \
      m, last[m], avg, bavg, bstd, slope, r2, pred, method, thr[m], dir[m], \
      trouble, nowbad, eta, mood[m], n, z
  }
}
