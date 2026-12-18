/* ==========================================================================
   SysPet - web/js/app.js   the dashboard main loop (Member 2)
   every REFRESH_MS: read latest/brain/guard/alerts -> decide mood -> draw
   ========================================================================== */
(function () {
  const S = SysPet, C = S.config, D = S.data;
  const $ = (id) => document.getElementById(id);

  const st = {
    latest: null, history: [], alerts: [], prediction: null, guard: null, meta: null,
    mood: null, forced: null, sayTimer: null,
  };

  /* ---------------- metric tiles (one row per vital sign) ---------------- */
  const thr = (k) => (st.meta && st.meta.thresholds ? st.meta.thresholds[k] : undefined);
  const TILES = [
    { key: "cpu_pct",       label: "CPU",          unit: "%",     dir: "up",   thr: "cpu_tired",        max: () => 100 },
    { key: "load1",         label: "Load (1 min)", unit: "",      dir: "up",   thr: "load_tired",       max: () => (thr("load_tired") || 2) * 1.5 },
    { key: "mem_avail_pct", label: "Free RAM",     unit: "%",     dir: "down", thr: "mem_hungry_avail", max: () => 100 },
    { key: "disk_free_pct", label: "Free disk",    unit: "%",     dir: "down", thr: "disk_hungry_free", max: () => 100 },
    { key: "net",           label: "Network",      unit: " KB/s", dir: "up",   thr: "net_busy",         max: () => (thr("net_busy") || 300) * 2,
      get: (r) => (Number(r.net_rx_kbs) || 0) + (Number(r.net_tx_kbs) || 0) },
    { key: "extra",         label: "Extra metric", unit: "",      dir: "up",   thr: "fever",            max: () => (thr("fever") || 100) * 1.25 },
  ];
  const valueOf = (t, row) => (t.get ? t.get(row) : Number(row[t.key]));

  function buildTiles() {
    $("tiles").innerHTML = TILES.map((t) => `
      <div class="tile" id="tile-${t.key}">
        <div class="tile-head"><span>${t.label}</span><b class="val">-</b></div>
        <div class="bar"><i></i><span class="thr"></span></div>
        <canvas width="300" height="60"></canvas>
        <small class="sub"></small>
      </div>`).join("");
  }

  function renderTiles() {
    const L = st.latest;
    if (!L) return;
    TILES.forEach((t) => {
      const el = $("tile-" + t.key);
      const v = valueOf(t, L), line = thr(t.thr), max = t.max();
      const fmt = (x) => (x == null || isNaN(x) ? "-" : (Math.round(x * 10) / 10).toLocaleString());
      el.querySelector(".val").textContent = fmt(v) + (isNaN(v) ? "" : t.unit);
      el.querySelector(".bar i").style.width = Math.min(100, Math.max(0, (v / max) * 100)) + "%";
      const marker = el.querySelector(".thr");
      marker.style.display = line == null ? "none" : "";
      if (line != null) marker.style.left = Math.min(100, (line / max) * 100) + "%";

      let cls = "";
      if (line != null && !isNaN(v)) {
        if (t.dir === "up") cls = v >= line ? "bad" : v >= line * 0.8 ? "warn" : "";
        else cls = v <= line ? "bad" : v <= line * 1.5 ? "warn" : "";
      }
      el.className = "tile " + cls;

      let sub = line != null ? `line: ${t.dir === "up" ? "≥" : "≤"} ${line}${t.unit}` : "";
      if (t.key === "extra") {
        el.querySelector(".tile-head span").textContent = "Extra: " + (L.extra_metric || "?");
        sub += ` · procs ${L.procs} · zombies ${L.zombies}`;
      }
      if (t.key === "net") sub += ` · ↓${L.net_rx_kbs} ↑${L.net_tx_kbs}`;
      if (t.key === "mem_avail_pct") sub += ` · used ${L.mem_pct}%`;
      el.querySelector(".sub").textContent = sub;

      drawSpark(el.querySelector("canvas"), st.history.slice(-C.SPARK_POINTS).map((r) => valueOf(t, r)), line, max);
    });
    $("sampleAge").textContent = "· sample " + D.ago(L.epoch);
  }

  function drawSpark(cv, values, line, max) {
    const ctx = cv.getContext("2d"), w = cv.width, h = cv.height;
    ctx.clearRect(0, 0, w, h);
    const vals = values.filter((v) => !isNaN(v));
    if (vals.length < 2) return;
    const top = Math.max(max, ...vals) || 1;
    const y = (v) => h - 4 - (v / top) * (h - 8);
    if (line != null) {
      ctx.setLineDash([4, 4]); ctx.strokeStyle = "rgba(224,67,91,.6)"; ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.moveTo(0, y(line)); ctx.lineTo(w, y(line)); ctx.stroke(); ctx.setLineDash([]);
    }
    const color = getComputedStyle(document.documentElement).getPropertyValue("--mood").trim() || "#1f9d74";
    ctx.beginPath();
    vals.forEach((v, i) => { const x = (i / (vals.length - 1)) * w; i ? ctx.lineTo(x, y(v)) : ctx.moveTo(x, y(v)); });
    ctx.strokeStyle = color; ctx.lineWidth = 2.5; ctx.lineJoin = "round"; ctx.stroke();
    ctx.lineTo(w, h); ctx.lineTo(0, h); ctx.closePath();
    ctx.globalAlpha = 0.12; ctx.fillStyle = color; ctx.fill(); ctx.globalAlpha = 1;
  }

  /* ---------------- mood + pet ---------------- */
  function applyMood(result) {
    const mood = st.forced || result.mood;
    const info = S.MOODS[mood], face = S.faces.get(mood);
    document.documentElement.style.setProperty("--mood", info.color);
    $("moodPill").textContent = info.label;
    $("asciiFace").textContent = face.face;
    $("brandFace").textContent = face.face;
    document.title = face.face + " SysPet - Nilo is " + info.label.toLowerCase();
    $("moodWhy").textContent = st.forced ? "Preview - forced from the legend." : "Because " + result.why + ".";
    $("moodAlso").textContent = !st.forced && result.others.length ? "also: " + result.others.join(", ") : "";
    $("asciiArt").textContent = face.art;
    $("artAuthor").textContent = "- drawn by " + face.author;

    S.pet.setNetBusy(st.latest && st.latest.net_busy);
    S.pet.setTimeOfDay($("stage"), S.mood.timeOfDay(new Date()));

    if (mood !== st.mood) {
      st.mood = mood;
      S.pet.setMood(mood);
      say(mood);
      document.querySelectorAll(".legend button").forEach((b) => b.classList.toggle("current", b.dataset.mood === mood));
    }
  }

  /* what Nilo says (dialogue from faces/<mood>.txt), shown under the picture */
  function say(mood) {
    let line = S.faces.randomLine(mood);
    const tod = S.mood.timeOfDay(new Date());
    if (mood === "happy" && Math.random() < 0.3) line = S.GREETINGS[tod];
    $("saysLine").innerHTML = `<b>Nilo says:</b> “${D.escape(line)}”`;
    clearTimeout(st.sayTimer);
    st.sayTimer = setTimeout(() => say(st.mood), C.SAY_ROTATE_MS);
  }

  /* ---------------- brain / guard / alerts cards ---------------- */
  function renderBrain() {
    const P = st.prediction;
    if (!P) return;
    const fc = $("forecast");
    fc.className = "forecast " + (P.worried ? "worried" : "calm");
    fc.textContent = P.worried ? `(._v_.)? Worried - expects ${P.predicted_mood} soon` : "(^v^) Calm - no trouble expected";
    $("brainReason").textContent = P.reason;
    const rows = (P.metrics || []).map((m) => `
      <tr class="${m.trouble ? "trouble" : ""}">
        <td>${D.escape(m.label)}</td><td class="num">${m.now}</td><td class="num">${m.baseline}±${m.std}</td>
        <td class="num">${m.slope > 0 ? "+" : ""}${m.slope}/min</td><td class="num">${m.r2}</td>
        <td>${m.method}</td><td class="num">${m.predicted}</td></tr>`).join("");
    $("brainTable").innerHTML = rows ? `<tr><th>metric</th><th>now</th><th>normal</th><th>trend</th><th>R²</th><th>method</th><th>in ${P.horizon_min}m</th></tr>${rows}` : "";
    $("brainAge").textContent = "prediction made " + D.ago(P.epoch);
  }

  function renderGuard() {
    const G = st.guard;
    if (!G) return;
    const gs = $("guardState");
    gs.className = "guard-state " + (G.scared ? "scared" : "calm");
    gs.textContent = G.scared ? "WOOF! " + G.scared_reason : "All quiet - no intruders.";
    const icon = { ok: "✔", alert: "⚠", skipped: "–", off: "·" };
    $("guardChecks").innerHTML = (G.checks || []).map((c) =>
      `<li class="${c.status}"><span>${icon[c.status] || "?"}</span><b>${c.name}</b><span class="detail">${D.escape(c.detail)}</span></li>`).join("");
    $("guardAge").textContent = `checked ${D.ago(G.epoch)} as ${G.user} (non-root)`;
  }

  function renderAlerts() {
    const last5 = st.alerts.slice(-5).reverse();
    $("alerts").innerHTML = last5.length
      ? last5.map((a) => `<li class="${a.level}"><time>${D.escape(a.time.slice(11))}</time><span class="tag">${D.escape(a.level)}</span><b>${D.escape(a.source)}</b> ${D.escape(a.msg)}</li>`).join("")
      : '<li class="muted">No alerts yet - Nilo is having a calm day.</li>';
  }

  function renderConn() {
    const conn = $("conn");
    const fresh = st.latest && Date.now() / 1000 - st.latest.epoch < C.STALE_AFTER_S;
    conn.className = "conn " + (fresh ? "online" : "offline");
    $("connText").textContent = fresh ? "live" : st.latest ? "collector stopped?" : "no data - is ./start.sh running?";
    if (st.meta) $("host").textContent = `${st.meta.user}@${st.meta.host} · ${st.meta.os} · ${st.meta.cpus} CPU · every ${st.meta.interval}s`;
  }

  /* ---------------- legend: all 7 faces + who drew them ---------------- */
  function buildLegend() {
    $("legend").innerHTML = Object.entries(S.MOODS).map(([mood, info]) => {
      const f = S.faces.get(mood);
      return `<button data-mood="${mood}" style="--c:${info.color}">
        <code>${D.escape(f.face)}</code><b>${info.label}</b><small>drawn by ${D.escape(f.author)}</small></button>`;
    }).join("");
    $("legend").addEventListener("click", (e) => {
      const b = e.target.closest("button");
      if (b) setForced(st.forced === b.dataset.mood ? null : b.dataset.mood);
    });
  }

  function setForced(mood) {
    st.forced = mood;
    $("previewBanner").hidden = !mood;
    if (mood) $("previewName").textContent = S.MOODS[mood].label;
    update();
  }

  /* ---------------- loops ---------------- */
  async function refreshFast() {
    const [latest, pred, guard, alerts] = await Promise.allSettled([
      D.json(`${C.DATA_DIR}/latest.json`),
      D.json(`${C.DATA_DIR}/prediction.json`),
      D.json(`${C.DATA_DIR}/guard.json`),
      D.text(`${C.DATA_DIR}/alerts.log`),
    ]);
    if (latest.status === "fulfilled") st.latest = latest.value;
    if (pred.status === "fulfilled") st.prediction = pred.value;
    if (guard.status === "fulfilled") st.guard = guard.value;
    if (alerts.status === "fulfilled") st.alerts = D.parseAlerts(alerts.value);
    update();
  }

  async function refreshHistory() {
    try { st.history = D.parseCSV(await D.text(`${C.DATA_DIR}/history.csv`)); } catch (e) { /* not yet */ }
  }

  async function refreshMeta() {
    try { st.meta = await D.json(`${C.DATA_DIR}/meta.json`); } catch (e) { /* not yet */ }
  }

  function update() {
    renderConn();
    renderTiles();
    renderBrain();
    renderGuard();
    renderAlerts();
    const result = S.mood.decide({ latest: st.latest, history: st.history, prediction: st.prediction, guard: st.guard, now: new Date() });
    if (!st.latest && !st.forced) result.why = "no data yet - start the collector with ./start.sh";
    applyMood(result);
  }

  async function main() {
    S.pet.init();
    buildTiles();
    await S.faces.load();
    buildLegend();

    $("previewOff").addEventListener("click", () => setForced(null));

    const wanted = new URLSearchParams(location.search).get("mood");   // e.g. index.html?mood=scared
    if (wanted && S.MOODS[wanted]) setForced(wanted);

    await Promise.all([refreshMeta(), refreshHistory()]);
    await refreshFast();
    setInterval(refreshFast, C.REFRESH_MS);
    setInterval(refreshHistory, C.HISTORY_REFRESH_MS);
    setInterval(refreshMeta, C.META_REFRESH_MS);
  }

  main();
})();
