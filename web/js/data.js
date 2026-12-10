/* ==========================================================================
   SysPet - web/js/data.js   reading the files the scripts write (Member 2)
   The page is static: python's http.server just hands out the files in
   data/. We add "?t=<now>" + cache:"no-store" so the browser never shows
   an old copy.
   ========================================================================== */
SysPet.data = {
  async text(path) {
    const url = path + (path.includes("?") ? "&" : "?") + "t=" + Date.now();
    const res = await fetch(url, { cache: "no-store" });
    if (!res.ok) throw new Error(path + ": HTTP " + res.status);
    return res.text();
  },

  async json(path) {
    return JSON.parse(await this.text(path));
  },

  /* history.csv -> [{timestamp:"...", epoch:1764..., cpu_pct:12.3, ...}, ...]
     Columns are found by NAME from the header, so the senses may reorder them. */
  parseCSV(text) {
    const lines = text.trim().split("\n");
    if (lines.length < 2) return [];
    const head = lines[0].split(",");
    const rows = [];
    for (let i = 1; i < lines.length; i++) {
      const cells = lines[i].split(",");
      if (cells.length !== head.length) continue;          // half-written last line
      const row = {};
      head.forEach((h, j) => {
        const v = cells[j];
        row[h] = v !== "" && v !== "NA" && !isNaN(v) ? Number(v) : v;
      });
      rows.push(row);
    }
    return rows;
  },

  /* alerts.log line: "2026-12-02 19:50:01|1764700201|WARN|senses|CPU|CPU at 93% ..." */
  parseAlerts(text) {
    return text.split("\n").filter(Boolean).map((line) => {
      const p = line.split("|");
      return { time: p[0], epoch: Number(p[1]), level: p[2], source: p[3], code: p[4], msg: p.slice(5).join("|") };
    });
  },

  escape(s) {
    return String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  },

  ago(epoch) {
    const s = Math.max(0, Math.round(Date.now() / 1000 - epoch));
    if (s < 60) return s + " s ago";
    if (s < 3600) return Math.round(s / 60) + " min ago";
    return Math.round(s / 3600) + " h ago";
  },
};
