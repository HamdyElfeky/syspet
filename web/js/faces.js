/* ==========================================================================
   SysPet - web/js/faces.js   loads faces/<mood>.txt (Member 2)
   Each member draws their faces in their own text file, so the page shows
   exactly what they drew. File format:
       AUTHOR=Member 1
       FACE=(=v=);
       SAYS=one sentence        (as many SAYS lines as you like)
       ---ART---
       multi-line ASCII drawing
   ========================================================================== */
SysPet.faces = {
  data: {},

  parse(text) {
    const out = { author: "", face: "", says: [], art: "" };
    const parts = text.split(/^---ART---[ \t]*$/m);
    parts[0].split("\n").forEach((line) => {
      if (line.startsWith("#")) return;
      const eq = line.indexOf("=");
      if (eq < 0) return;
      const key = line.slice(0, eq).trim(), val = line.slice(eq + 1).trim();
      if (key === "AUTHOR") out.author = val;
      if (key === "FACE") out.face = val;
      if (key === "SAYS" && val) out.says.push(val);
    });
    out.art = (parts[1] || "").replace(/^\r?\n/, "").replace(/\s+$/, "");
    return out;
  },

  async load() {
    const C = SysPet.config;
    await Promise.all(Object.keys(SysPet.MOODS).map(async (mood) => {
      try {
        this.data[mood] = this.parse(await SysPet.data.text(`${C.FACES_DIR}/${mood}.txt`));
      } catch (e) {
        this.data[mood] = { author: "?", face: SysPet.MOODS[mood].face, says: ["..."], art: "" };
      }
    }));
  },

  get(mood) {
    return this.data[mood] || { author: "?", face: SysPet.MOODS[mood]?.face || "(?v?)", says: ["..."], art: "" };
  },

  randomLine(mood) {
    const says = this.get(mood).says;
    return says[Math.floor(Math.random() * says.length)] || "...";
  },
};
