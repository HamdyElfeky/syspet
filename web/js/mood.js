/* ==========================================================================
   SysPet - web/js/mood.js   which mood wins? (Member 2)
   Each part of the project gives its own verdict:
     senses (collector)  -> latest.json "flags": TIRED / HUNGRY / FEVERISH
     guard dog           -> guard.json "scared": true
     brain               -> prediction.json "worried": true
     face (this file)    -> SLEEPING (low activity / night) and HAPPY (default)
   The first mood of config.PRIORITY that is "true" is shown.
   ========================================================================== */
SysPet.mood = {
  isNight(date) {
    const c = SysPet.config, h = date.getHours();
    return c.NIGHT_START_HOUR <= c.NIGHT_END_HOUR
      ? h >= c.NIGHT_START_HOUR && h < c.NIGHT_END_HOUR
      : h >= c.NIGHT_START_HOUR || h < c.NIGHT_END_HOUR;     // e.g. 22 -> 6
  },

  timeOfDay(date) {
    const h = date.getHours();
    if (this.isNight(date) || h >= 20 || h < 5) return "night";
    if (h < 11) return "morning";
    if (h < 17) return "day";
    return "evening";
  },

  /* SLEEPING = every sample of the last SLEEP_MINUTES is quiet */
  lowActivity(history, nowS) {
    const c = SysPet.config;
    const from = nowS - c.SLEEP_MINUTES * 60;
    const recent = history.filter((r) => r.epoch >= from);
    if (recent.length < 2) return false;
    const span = recent[recent.length - 1].epoch - recent[0].epoch;
    if (span < c.SLEEP_MINUTES * 60 * 0.8) return false;          // not enough minutes recorded yet
    return recent.every((r) => r.cpu_pct < c.SLEEP_CPU_PCT &&
                               (r.net_rx_kbs + r.net_tx_kbs) < c.SLEEP_NET_KBS);
  },

  decide({ latest, history, prediction, guard, now }) {
    const c = SysPet.config;
    const nowS = now.getTime() / 1000;
    const why = {};

    if (guard && guard.scared) why.scared = guard.scared_reason || "the guard dog barked";

    if (latest && Array.isArray(latest.flags)) {
      latest.flags.forEach((f) => { why[f.toLowerCase()] = (latest.why && latest.why[f]) || f; });
    }

    if (prediction && prediction.worried && nowS - prediction.epoch < c.PREDICTION_MAX_AGE_S) {
      why.worried = "the brain predicts " + prediction.predicted_mood + " within " + prediction.horizon_min + " min";
    }

    if (this.lowActivity(history || [], nowS)) {
      why.sleeping = `CPU < ${c.SLEEP_CPU_PCT}% and network quiet for ${c.SLEEP_MINUTES} min`;
    } else if (c.SLEEP_AT_NIGHT && this.isNight(now)) {
      why.sleeping = `it is night (${c.NIGHT_START_HOUR}:00-${c.NIGHT_END_HOUR}:00) and nothing is wrong`;
    }

    const mood = c.PRIORITY.find((m) => why[m]) || "happy";
    if (mood === "happy") why.happy = "every metric is below its warning line";
    return { mood, why: why[mood], others: Object.keys(why).filter((m) => m !== mood && m !== "happy") };
  },
};
