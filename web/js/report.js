/* ==========================================================================
   SysPet - web/js/report.js   builds the last-hour report (Member 2)
   ========================================================================== */
(function () {
  const C = SysPet.config, D = SysPet.data, MOODS = SysPet.MOODS;
  const $ = (id) => document.getElementById(id);
  const fmt = (x, d = 1) => (x == null || isNaN(x) ? "-" : Number(x).toFixed(d));
  const hhmm = (epoch) => new Date(epoch * 1000).toTimeString().slice(0, 5);
  const avg = (a) => (a.length ? a.reduce((s, x) => s + x, 0) / a.length : NaN);
  const max = (a) => (a.length ? Math.max(...a) : NaN);
  const min = (a) => (a.length ? Math.min(...a) : NaN);

  /* mood of ONE sample: guard alert in the last hold seconds -> scared,
     otherwise the strongest flag the senses wrote in the status column */
  function moodOf(row, guardTimes, hold) {
    if (guardTimes.some((t) => t <= row.epoch && row.epoch - t < hold)) return "scared";
    const s = String(row.status || "OK");
    if (s === "OK") return "happy";
    return s.split("+")[0].toLowerCase();
  }

  /* ---------------- a small line-chart engine on <canvas> ---------------- */
  function lineChart(cv, { series, t0, t1, yMax, lines = [], unit = "" }) {
    const ctx = cv.getContext("2d"), W = cv.width, H = cv.height;
    const L = 46, R = 12, T = 26, B = 26, w = W - L - R, h = H - T - B;
    const css = getComputedStyle(document.documentElement);
    const ink = css.getPropertyValue("--muted").trim() || "#6a7891";
    const grid = css.getPropertyValue("--line").trim() || "#d9e3ef";
    ctx.clearRect(0, 0, W, H);
    ctx.font = "12px system-ui, sans-serif";
    const top = yMax || Math.max(1, ...series.flatMap((s) => s.points.map((p) => p.v)), ...lines.map((l) => l.v)) * 1.1;
    const X = (t) => L + ((t - t0) / Math.max(1, t1 - t0)) * w;
    const Y = (v) => T + h - (Math.min(v, top) / top) * h;

    // grid + y labels
    ctx.strokeStyle = grid; ctx.fillStyle = ink; ctx.lineWidth = 1;
    for (let i = 0; i <= 4; i++) {
      const v = (top / 4) * i, y = Y(v);
      ctx.beginPath(); ctx.moveTo(L, y); ctx.lineTo(L + w, y); ctx.stroke();
      ctx.fillText(fmt(v, top < 10 ? 1 : 0) + unit, 4, y + 4);
    }
    // x labels
    for (let i = 0; i <= 6; i++) {
      const t = t0 + ((t1 - t0) / 6) * i;
      ctx.fillText(hhmm(t), X(t) - 15, H - 6);
    }
    // threshold lines
    lines.forEach((l) => {
      ctx.setLineDash([6, 5]); ctx.strokeStyle = l.color; ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.moveTo(L, Y(l.v)); ctx.lineTo(L + w, Y(l.v)); ctx.stroke(); ctx.setLineDash([]);
      ctx.fillStyle = l.color; ctx.fillText(l.label, L + w - ctx.measureText(l.label).width - 4, Y(l.v) - 4);
    });
    // series
    series.forEach((s) => {
      if (s.points.length < 2) return;
      ctx.strokeStyle = s.color; ctx.lineWidth = 2.2; ctx.lineJoin = "round";
      ctx.beginPath();
      s.points.forEach((p, i) => (i ? ctx.lineTo(X(p.t), Y(p.v)) : ctx.moveTo(X(p.t), Y(p.v))));
      ctx.stroke();
    });
    // legend
    let lx = L;
    series.forEach((s) => {
      ctx.fillStyle = s.color; ctx.fillRect(lx, 8, 12, 4);
      ctx.fillStyle = ink; ctx.fillText(s.name, lx + 16, 14);
      lx += ctx.measureText(s.name).width + 40;
    });
  }

  /* ---------------- build everything ---------------- */
  async function build() {
    const minutes = Number($("rWindow").value);
    let history = [], alerts = [], meta = null, pred = null, guard = null;
    try { history = D.parseCSV(await D.text(`${C.DATA_DIR}/history.csv`)); } catch (e) {}
    try { alerts = D.parseAlerts(await D.text(`${C.DATA_DIR}/alerts.log`)); } catch (e) {}
    try { meta = await D.json(`${C.DATA_DIR}/meta.json`); } catch (e) {}
    try { pred = await D.json(`${C.DATA_DIR}/prediction.json`); } catch (e) {}
    try { guard = await D.json(`${C.DATA_DIR}/guard.json`); } catch (e) {}

    const now = Date.now() / 1000, t0 = now - minutes * 60;
    const rows = history.filter((r) => r.epoch >= t0);
    const win = alerts.filter((a) => a.epoch >= t0);
    const th = (meta && meta.thresholds) || {};
    const hold = (guard && guard.scared_hold_s) || 120;
    const guardTimes = alerts.filter((a) => a.source === "guard").map((a) => a.epoch);
    rows.forEach((r) => (r.mood = moodOf(r, guardTimes, hold)));

    $("rGenerated").textContent = new Date().toLocaleString();
    document.querySelector(".r-head h1").textContent = minutes === 60 ? "The last hour" : `The last ${minutes} minutes`;
    $("rMeta").textContent = meta
      ? `${meta.user}@${meta.host} · ${meta.os} · kernel ${meta.kernel} · ${rows.length} samples every ${meta.interval}s · ${hhmm(t0)}-${hhmm(now)}`
      : "no meta.json yet - is the collector running?";

    if (!rows.length) {
      $("rCards").innerHTML = `<div class="r-card"><span>No data</span><b>0</b><small>no samples in the last ${minutes} min - run ./start.sh</small></div>`;
      return;
    }

    /* summary cards */
    const col = (k) => rows.map((r) => Number(r[k])).filter((v) => !isNaN(v));
    const moodCount = {};
    rows.forEach((r) => (moodCount[r.mood] = (moodCount[r.mood] || 0) + 1));
    const happyPct = Math.round(((moodCount.happy || 0) / rows.length) * 100);
    const cards = [
      ["Average CPU", fmt(avg(col("cpu_pct"))) + "%", `peak ${fmt(max(col("cpu_pct")))}%`, max(col("cpu_pct")) >= th.cpu_tired],
      ["Peak load", fmt(max(col("load1")), 2), `tired line ${th.load_tired ?? "-"}`, max(col("load1")) >= th.load_tired],
      ["Lowest free RAM", fmt(min(col("mem_avail_pct"))) + "%", `hungry line ${th.mem_hungry_avail ?? "-"}%`, min(col("mem_avail_pct")) <= th.mem_hungry_avail],
      ["Lowest free disk", fmt(min(col("disk_free_pct"))) + "%", `hungry line ${th.disk_hungry_free ?? "-"}%`, min(col("disk_free_pct")) <= th.disk_hungry_free],
      [`Peak ${meta ? meta.extra_metric : "extra"}`, fmt(max(col("extra")), 0), `fever line ${th.fever ?? "-"}`, max(col("extra")) >= th.fever],
      ["Happy time", happyPct + "%", `${win.length} alert(s) in window`, happyPct < 50],
    ];
    $("rCards").innerHTML = cards.map(([t, v, s, bad]) => `<div class="r-card ${bad ? "bad" : ""}"><span>${t}</span><b>${v}</b><small>${D.escape(s)}</small></div>`).join("");

    /* mood timeline */
    $("rTimeline").innerHTML = rows.map((r) => `<i title="${r.timestamp} - ${r.mood}" style="background:${MOODS[r.mood] ? MOODS[r.mood].color : "#999"}"></i>`).join("");
    $("rTimelineLegend").innerHTML = Object.entries(moodCount)
      .map(([m, n]) => `<span style="--c:${MOODS[m] ? MOODS[m].color : "#999"}">${MOODS[m] ? MOODS[m].label : m}: ${Math.round((n / rows.length) * 100)}%</span>`).join("");

    /* charts */
    const pts = (k) => rows.filter((r) => !isNaN(Number(r[k]))).map((r) => ({ t: r.epoch, v: Number(r[k]) }));
    lineChart($("chartPct"), {
      t0, t1: now, yMax: 100, unit: "%",
      series: [
        { name: "CPU %", color: "#e0632b", points: pts("cpu_pct") },
        { name: "free RAM %", color: "#3d6fd9", points: pts("mem_avail_pct") },
        { name: "free disk %", color: "#1f9d74", points: pts("disk_free_pct") },
      ],
      lines: [
        th.cpu_tired != null && { v: th.cpu_tired, color: "#e0632b", label: `tired ${th.cpu_tired}%` },
        th.disk_hungry_free != null && { v: th.disk_hungry_free, color: "#1f9d74", label: `hungry ${th.disk_hungry_free}%` },
      ].filter(Boolean),
    });
    $("extraTitle").textContent = `Extra metric: ${meta ? meta.extra_metric : "extra"} (Feverish)`;
    lineChart($("chartExtra"), {
      t0, t1: now,
      series: [{ name: meta ? meta.extra_metric : "extra", color: "#d62839", points: pts("extra") }],
      lines: th.fever != null ? [{ v: th.fever, color: "#d62839", label: `fever ${th.fever}` }] : [],
    });
    lineChart($("chartNet"), {
      t0, t1: now,
      series: [
        { name: "received", color: "#5bc0be", points: pts("net_rx_kbs") },
        { name: "sent", color: "#7b4fd6", points: pts("net_tx_kbs") },
      ],
    });

    /* 5-minute table */
    const buckets = {};
    rows.forEach((r) => (buckets[Math.floor(r.epoch / 300)] ||= []).push(r));
    const order = C.PRIORITY;
    $("rTable").innerHTML = `<tr><th>from</th><th>samples</th><th>avg CPU</th><th>max CPU</th><th>max load</th><th>min free RAM</th><th>min free disk</th><th>max extra</th><th>avg net KB/s</th><th>worst mood</th></tr>` +
      Object.keys(buckets).sort().map((k) => {
        const b = buckets[k], g = (key) => b.map((r) => Number(r[key])).filter((v) => !isNaN(v));
        const worst = order.find((m) => b.some((r) => r.mood === m)) || "happy";
        return `<tr><td>${hhmm(k * 300)}</td><td class="num">${b.length}</td>
          <td class="num">${fmt(avg(g("cpu_pct")))}%</td><td class="num">${fmt(max(g("cpu_pct")))}%</td>
          <td class="num">${fmt(max(g("load1")), 2)}</td><td class="num">${fmt(min(g("mem_avail_pct")))}%</td>
          <td class="num">${fmt(min(g("disk_free_pct")))}%</td><td class="num">${fmt(max(g("extra")), 0)}</td>
          <td class="num">${fmt(avg(b.map((r) => Number(r.net_rx_kbs) + Number(r.net_tx_kbs))))}</td>
          <td class="mood" style="--c:${MOODS[worst].color}">${MOODS[worst].label}</td></tr>`;
      }).join("");

    /* alerts table */
    $("rAlerts").innerHTML = win.length
      ? `<tr><th>time</th><th>level</th><th>from</th><th>message</th></tr>` + win.slice().reverse().map((a) =>
          `<tr><td>${D.escape(a.time.slice(11))}</td><td class="lvl ${a.level}">${D.escape(a.level)}</td><td>${D.escape(a.source)}</td><td>${D.escape(a.msg)}</td></tr>`).join("")
      : `<tr><td class="muted">No alerts in this window.</td></tr>`;

    /* brain */
    if (pred) $("rBrain").textContent = `${pred.worried ? "WORRIED -> " + pred.predicted_mood : "Calm"} (made ${D.ago(pred.epoch)}): ${pred.reason}`;

    /* pet memory (bonus): worst day of the week over ALL history + achievements */
    const days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
    const byDay = {};
    history.forEach((r) => {
      const d = new Date(r.epoch * 1000).getDay();
      (byDay[d] ||= []).push(r.status && r.status !== "OK" ? 1 : 0);
    });
    const worstDay = Object.entries(byDay).sort((a, b) => avg(b[1]) - avg(a[1]))[0];
    const spanH = history.length ? (history[history.length - 1].epoch - history[0].epoch) / 3600 : 0;
    const mem = [];
    mem.push(`Nilo remembers ${history.length} samples (${fmt(spanH)} hours).`);
    if (worstDay && avg(worstDay[1]) > 0) mem.push(`Worst day of the week: <b>${days[worstDay[0]]}</b> - unhappy ${Math.round(avg(worstDay[1]) * 100)}% of the time.`);
    const covered = (rows[rows.length - 1].epoch - rows[0].epoch) / 60;
    if (covered >= 55 && !rows.some((r) => r.mood === "feverish")) mem.push("🏅 <b>One hour without a fever</b>");
    if (!win.some((a) => a.source === "guard")) mem.push("🛡 <b>Nobody broke in</b> during this window");
    if (rows.every((r) => r.mood !== "hungry")) mem.push("🐟 <b>Full belly</b> - never hungry in this window");
    const peak = rows.reduce((a, b) => (Number(b.cpu_pct) > Number(a.cpu_pct) ? b : a));
    mem.push(`Busiest moment: ${peak.timestamp.slice(11)} with CPU ${fmt(peak.cpu_pct)}%.`);
    $("rMemory").innerHTML = mem.map((m) => `<li>${m}</li>`).join("");
  }

  $("rRefresh").addEventListener("click", build);
  $("rWindow").addEventListener("change", build);
  build();
})();
