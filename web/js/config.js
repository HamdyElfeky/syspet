/* ==========================================================================
   SysPet - web/js/config.js   EVERY setting of the face in one place (Member 2)
   Live-change examples:
     "the pet sleeps after midnight"  -> NIGHT_START_HOUR / NIGHT_END_HOUR
     "sleep sooner"                   -> SLEEP_MINUTES
     "add a new mood"                 -> MOODS + PRIORITY (+ faces/<mood>.txt)
   Thresholds for Tired/Hungry/Feverish are NOT here: they belong to the
   senses (collector/thresholds.conf) and reach us through data/meta.json.
   ========================================================================== */
window.SysPet = window.SysPet || {};

SysPet.config = {
  DATA_DIR: "../data",          // served by start.sh from the project root
  FACES_DIR: "../faces",

  REFRESH_MS: 2000,             // latest.json / guard / brain / alerts
  HISTORY_REFRESH_MS: 15000,    // history.csv (sparklines + sleep rule)
  META_REFRESH_MS: 60000,
  STALE_AFTER_S: 20,            // no new sample for this long = collector offline
  PREDICTION_MAX_AGE_S: 300,    // ignore a brain prediction older than this

  // ---- SLEEPING (face part): low activity for several minutes ----
  SLEEP_MINUTES: 3,
  SLEEP_CPU_PCT: 15,            // every sample in the period below this CPU %
  SLEEP_NET_KBS: 50,            // ... and below this network KB/s

  // ---- time of day (bonus): night hours, Nilo goes to bed if nothing is wrong ----
  NIGHT_START_HOUR: 0,          // 00:00
  NIGHT_END_HOUR: 6,            // 06:00
  SLEEP_AT_NIGHT: true,

  // ---- which mood wins when several are true (first = strongest) ----
  PRIORITY: ["scared", "feverish", "hungry", "tired", "worried", "sleeping", "happy"],

  SAY_ROTATE_MS: 9000,          // a new sentence under the picture every 9 s
  SPARK_POINTS: 60,             // samples in each sparkline
};

/* label, colour, fallback face (used if faces/<mood>.txt cannot be loaded) */
SysPet.MOODS = {
  happy:    { label: "Happy",    color: "#1f9d74", face: "(^v^)" },
  tired:    { label: "Tired",    color: "#d98a00", face: "(=v=);" },
  hungry:   { label: "Hungry",   color: "#e0632b", face: "(o v o)~" },
  feverish: { label: "Feverish", color: "#d62839", face: "(>v<)~*" },
  scared:   { label: "Scared",   color: "#7b4fd6", face: "\\(O v O)/!!" },
  worried:  { label: "Worried",  color: "#3d6fd9", face: "(._v_.)?" },
  sleeping: { label: "Sleeping", color: "#5f6b80", face: "(-v-) zZ" },
};

/* extra personality lines that depend on the time of day (bonus) */
SysPet.GREETINGS = {
  morning: "Good morning! I already polished my beak.",
  day:     "Afternoon swim time? The iceberg is warm today.",
  evening: "The sky is pink... my favourite colour after scarf-red.",
  night:   "It is late. Even penguins need sleep, you know.",
};
