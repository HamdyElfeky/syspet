/* ==========================================================================
   SysPet - web/js/pet.js   puts Nilo's SVG into a mood (Member 2)
   ========================================================================== */
SysPet.pet = {
  el: null,

  init() {
    this.el = document.getElementById("pet");
  },

  /* 1. swap the class "mood-xxx" (CSS animations in pet.css)
     2. show only the parts whose data-moods list contains the mood */
  setMood(mood) {
    if (!this.el) return;
    [...this.el.classList].filter((c) => c.startsWith("mood-")).forEach((c) => this.el.classList.remove(c));
    this.el.classList.add("mood-" + mood);
    this.el.querySelectorAll("[data-moods]").forEach((part) => {
      part.style.display = part.dataset.moods.split(" ").includes(mood) ? "" : "none";
    });
  },

  /* personality habit: flaps + packet-fish when the network is busy */
  setNetBusy(busy) {
    if (this.el) this.el.classList.toggle("net-busy", !!busy);
  },

  setTimeOfDay(stage, tod) {
    stage.classList.remove("tod-morning", "tod-day", "tod-evening", "tod-night");
    stage.classList.add("tod-" + tod);
  },
};
