// TempoRun's site: the pink track, its runners and the live song list follow the scroll.
(() => {
  const reduceMotion = matchMedia("(prefers-reduced-motion: reduce)");

  // ---------- The track, drawn like the app icon: a bend through the bottom-left corner ----------
  // Centre on the diagonal, off the corner, so the track meets both edges at the same distance.
  const C = { x: -117, y: 1117 };
  const LINES = [690, 760, 830, 900, 970];
  const INNER = 625, OUTER = 1035;
  const FROM = -97, TO = 7;            // the visible span of the bend, in degrees
  const FINISH = -12;                  // the finish line across the lanes
  const NS = "http://www.w3.org/2000/svg";

  const rad = (d) => (d * Math.PI) / 180;
  const at = (r, d) => [C.x + r * Math.cos(rad(d)), C.y + r * Math.sin(rad(d))];
  const arc = (r, a0, a1) => {
    const [x0, y0] = at(r, a0), [x1, y1] = at(r, a1);
    return `M${x0.toFixed(1)} ${y0.toFixed(1)} A${r} ${r} 0 0 1 ${x1.toFixed(1)} ${y1.toFixed(1)}`;
  };

  function drawTrack(svg) {
    const [ox0, oy0] = at(OUTER, FROM), [ox1, oy1] = at(OUTER, TO);
    const [ix1, iy1] = at(INNER, TO), [ix0, iy0] = at(INNER, FROM);
    svg.querySelector(".band").setAttribute("d",
      `M${ox0} ${oy0} A${OUTER} ${OUTER} 0 0 1 ${ox1} ${oy1} L${ix1} ${iy1} A${INNER} ${INNER} 0 0 0 ${ix0} ${iy0} Z`);
    const lanes = svg.querySelector(".lanes");
    for (const r of LINES) {
      const path = document.createElementNS(NS, "path");
      path.setAttribute("class", "lane");
      path.setAttribute("d", arc(r, FROM, TO));
      path.setAttribute("pathLength", "1");
      lanes.append(path);
    }
    const finish = svg.querySelector(".finish");
    if (finish) {
      const [a, b] = at(INNER + 8, FINISH), [c, d] = at(OUTER - 8, FINISH);
      finish.setAttribute("d", `M${a} ${b} L${c} ${d}`);
    }
  }
  document.querySelectorAll(".track").forEach(drawTrack);

  // ---------- Four runners, one per lane, staggered like the start of a 400 m ----------
  const runnersGroup = document.querySelector(".run .runners");
  const RUNNERS = [
    { r: (LINES[0] + LINES[1]) / 2, start: -82, wobble: 0.07 },
    { r: (LINES[1] + LINES[2]) / 2, start: -78, wobble: -0.05 },
    { r: (LINES[2] + LINES[3]) / 2, start: -74, wobble: 0.04 },
    { r: (LINES[3] + LINES[4]) / 2, start: -70, wobble: -0.06 },
  ].map((runner) => {
    const g = document.createElementNS(NS, "g");
    const dot = document.createElementNS(NS, "circle");
    dot.setAttribute("class", "runner");
    dot.setAttribute("cx", C.x + runner.r);
    dot.setAttribute("cy", C.y);
    dot.setAttribute("r", "19");
    g.append(dot);
    runnersGroup.append(g);
    return { ...runner, g };
  });

  // ---------- Songs: real songs, with the tempo the app measured from their previews ----------
  // Covers are illustrations, not the real artwork: two colours and a motif each.
  const SONGS = [
    ["Wake Me Up Before You Go-Go", "Wham!", 163, "#F08A2C", "#FFF4E2", "sun"],
    ["Levels", "Avicii", 126, "#1E2A78", "#7FD3F7", "ring"],
    ["Runaway Baby", "Bruno Mars", 164, "#2F4B3F", "#E9C77B", "half"],
    ["Ça Plane Pour Moi", "Plastic Bertrand", 165.6, "#F2C14E", "#1C1B22", "stripes"],
    ["Uptown Funk", "Mark Ronson", 115, "#C8102E", "#FFD166", "dots"],
    ["good 4 u", "Olivia Rodrigo", 83, "#7B5CD6", "#F3D3F0", "wave"],
    ["Take On Me", "a-ha", 169, "#E9E2D3", "#22304F", "stripes"],
    ["Dog Days Are Over", "Florence + the Machine", 150, "#F4A6A0", "#5B2A3C", "sun"],
    ["Blinding Lights", "The Weeknd", 171, "#1C1B22", "#E8453C", "ring"],
    ["Happy", "Pharrell Williams", 160, "#F6D7C3", "#3A2A20", "sun"],
    ["Mr. Brightside", "The Killers", 147.9, "#0F3D3E", "#F2E9DC", "half"],
    ["Shake It Off", "Taylor Swift", 80, "#9CC3E6", "#1D3557", "wave"],
    ["Hey Ya!", "OutKast", 159, "#3D5A40", "#F7E27B", "dots"],
    ["Maniac", "Michael Sembello", 159.2, "#EC4E8B", "#2A1A3E", "stripes"],
    ["As It Was", "Harry Styles", 174, "#D7E3F0", "#E2725B", "sun"],
    ["I’m Still Standing", "Elton John", 177.3, "#FFE08A", "#D7263D", "ring"],
    ["Footloose", "Kenny Loggins", 174, "#8B5E34", "#F5E6C8", "half"],
    ["Baddadan", "Chase & Status", 175, "#111113", "#3BCEAC", "wave"],
  ];

  // The app's rule: a song fits when its tempo, or twice its tempo, is within 4% of the cadence.
  function songsFor(cadence) {
    return SONGS.flatMap(([title, artist, tempo, a, b, motif]) => {
      for (const [beat, doubled] of [[tempo, false], [tempo * 2, true]]) {
        if (Math.abs(beat - cadence) / cadence <= 0.04) return [{ title, artist, tempo, beat, doubled, a, b, motif }];
      }
      return [];
    }).sort((a, b) => Math.abs(a.beat - cadence) - Math.abs(b.beat - cadence)).slice(0, 5);
  }

  const list = document.querySelector(".song-list");
  let shownKey = null;
  function showSongs(cadence) {
    const songs = songsFor(cadence);
    const key = songs.map((s) => s.title).join("|");
    if (key === shownKey) return;
    const before = new Set((shownKey || "").split("|"));
    shownKey = key;
    list.replaceChildren(...(songs.length ? songs.map((s) => {
      const li = document.createElement("li");
      li.className = "song";
      if (before.has(s.title)) li.style.animation = "none";   // only new songs slide in
      const tempo = `${Math.round(s.tempo)}<small> BPM${s.doubled ? " ×2" : ""}</small>`;
      li.innerHTML = `<span class="cover" data-motif="${s.motif}"></span><span><span class="song-name"></span><br><span class="song-artist"></span></span><span class="song-tempo">${tempo}</span>`;
      li.querySelector(".cover").style.cssText = `--a: ${s.a}; --b: ${s.b}`;
      li.querySelector(".song-name").textContent = s.title;
      li.querySelector(".song-artist").textContent = s.artist;
      return li;
    }) : [Object.assign(document.createElement("li"), { className: "song-empty", textContent: "Aucun morceau de l’exemple à cette cadence : l’app en cherche des centaines." })]));
  }

  // ---------- The scene, driven by the scroll ----------
  const run = document.querySelector(".run");
  const intro = document.querySelector(".intro");
  const cadenceBox = document.querySelector(".cadence");
  const songsBox = document.querySelector(".songs");
  const spmFigures = document.querySelectorAll(".spm");
  const effort = document.querySelector(".effort");
  const marker = document.querySelector(".marker");
  const beat = document.querySelector(".beat");
  const bar = document.querySelector(".bar");
  const laneLine = document.querySelector(".lane-line");
  const laneRunner = document.querySelector(".lane-runner");

  const clamp = (v, lo = 0, hi = 1) => Math.min(hi, Math.max(lo, v));
  const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
  const LOW = 148, HIGH = 178;
  const effortName = (c) => (c < 158 ? "Footing" : c < 172 ? "Allure régulière" : "Course rapide");

  function render(p) {
    const fadeOut = smooth(0.03, 0.15, p);
    const fadeIn = smooth(0.13, 0.25, p);
    intro.style.opacity = 1 - fadeOut;
    intro.style.transform = `translateY(${-40 * fadeOut}px)`;
    intro.style.visibility = fadeOut >= 1 ? "hidden" : "visible";
    for (const box of [cadenceBox, songsBox]) {
      box.style.opacity = fadeIn;
      box.style.visibility = fadeIn <= 0 ? "hidden" : "visible";
    }
    songsBox.style.transform = `translateY(${30 * (1 - fadeIn)}px)`;

    // The sample songs run from about 148 to 177 steps per minute, so the counter climbs over that span.
    const cadence = Math.round(LOW + (HIGH - LOW) * clamp((p - 0.18) / 0.72));
    spmFigures.forEach((el) => { el.textContent = cadence; });
    effort.textContent = effortName(cadence);
    marker.style.left = `${((cadence - 140) / 50) * 100}%`;
    beat.style.setProperty("--beat", `${(60 / cadence).toFixed(3)}s`);
    showSongs(cadence);

    // Runners: from their staggered start to the finish line, overtaking each other on the way.
    const q = clamp((p - 0.06) / 0.88);
    for (const runner of RUNNERS) {
      const f = clamp(q + runner.wobble * Math.sin(Math.PI * q));
      const angle = runner.start + (FINISH - runner.start) * f;
      runner.g.setAttribute("transform", `rotate(${angle.toFixed(2)} ${C.x} ${C.y})`);
    }
  }

  let ticking = false;
  function onScroll() {
    if (ticking) return;
    ticking = true;
    requestAnimationFrame(() => {
      ticking = false;
      const box = run.getBoundingClientRect();
      const travel = run.offsetHeight - innerHeight;
      bar.classList.toggle("is-solid", box.bottom < 72);
      const line = laneLine.getBoundingClientRect();
      laneRunner.style.top = `${clamp((innerHeight / 2 - line.top) / line.height) * 100}%`;
      if (!reduceMotion.matches) render(travel > 0 ? clamp(-box.top / travel) : 0.5);
    });
  }

  function start() {
    if (reduceMotion.matches) {
      // No long scene: the run is shown as it is at 165 steps per minute.
      intro.removeAttribute("style");
      render(0.18 + ((165 - LOW) / (HIGH - LOW)) * 0.72);
      intro.style.opacity = 1;
      intro.style.transform = "none";
      intro.style.visibility = "visible";
    }
    addEventListener("scroll", onScroll, { passive: true });
    onScroll();
  }
  reduceMotion.addEventListener("change", start);
  addEventListener("resize", onScroll);
  start();

  // ---------- Three steps: the phone shows the step in the middle of the screen ----------
  const screens = document.querySelectorAll(".phone .screen");
  const steps = document.querySelectorAll(".step");
  const observer = new IntersectionObserver((entries) => {
    for (const entry of entries) {
      if (!entry.isIntersecting) continue;
      const index = Number(entry.target.dataset.screen);
      screens.forEach((screen, i) => screen.classList.toggle("is-active", i === index));
    }
  }, { rootMargin: "-45% 0px -45% 0px" });
  steps.forEach((step) => observer.observe(step));

  // ---------- The end: the straight track sweeps in from the left, with the text ----------
  const install = document.querySelector(".install");
  if (!reduceMotion.matches && "IntersectionObserver" in window) {
    install.classList.add("will-reveal");
    const reveal = new IntersectionObserver((entries) => {
      if (entries.some((e) => e.isIntersecting)) {
        install.classList.add("is-in");
        reveal.disconnect();
      }
    }, { threshold: 0.25 });
    reveal.observe(install);
  }
})();
