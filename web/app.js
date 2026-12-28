// ---------------------------------------------------------------------------
// poff — Lilac Meadow tam animasyon motoru (boyalı çayır, parallax, parıltı, 3D blok çevirme)
//        + 6 gerçek renk & 2'li model önizleme
// ---------------------------------------------------------------------------
const BRAND_NAME = "poff";
const WAITLIST_EMAIL_ENDPOINT = "https://formsubmit.co/ajax/mehmetkarabul7tt@gmail.com";

const COLORS = [
  { id: "black", name: "Siyah",   bg: "#1A1B1F", img: "assets/colors/black.jpg" },
  { id: "white", name: "Beyaz",   bg: "#F3F3F0", img: "assets/colors/white.jpg" },
  { id: "red",   name: "Kırmızı", bg: "#C93338", img: "assets/colors/red.jpg"   },
  { id: "pink",  name: "Pembe",   bg: "#E99AB5", img: "assets/colors/pink.jpg"  },
  { id: "blue",  name: "Mavi",    bg: "#1557C0", img: "assets/colors/blue-v2.jpg"  },
  { id: "green", name: "Yeşil",   bg: "#269643", img: "assets/colors/green-v2.jpg" },
];

// Palet rampası (#384B70, #507687, #FCFAEE uyumlu boyalı çayır)
const MEADOW_PAL = {
  flowers: ["#182238", "#2b3b5c", "#384B70", "#507687", "#9fb8c4", "#eef3f5"],
  sky: "#FCFAEE",
  cardSky: "#d3dfe7",
  straw: ["#dfd3b6", "#9f9273"],
};

const MEADOW_LAYERS = {
  hero0: { base: 0.71, mounds: [[0.06, 0.16, 0.10], [0.30, 0.18, 0.065], [0.55, 0.20, 0.05], [0.78, 0.17, 0.09], [0.98, 0.14, 0.13]], size: [1.3, 2.5], density: 1.15, band: 70, haze: 0.42, straws: 14, wobble: 0.012 },
  hero1: { base: 0.81, mounds: [[0.00, 0.20, 0.17], [0.20, 0.16, 0.13], [0.44, 0.15, 0.08], [0.64, 0.17, 0.12], [0.92, 0.20, 0.17]], size: [1.9, 3.5], density: 1.20, band: 130, haze: 0.16, straws: 30, wobble: 0.016 },
  hero2: { base: 0.95, mounds: [[0.10, 0.15, 0.10], [0.31, 0.15, 0.24], [0.52, 0.12, 0.08], [0.70, 0.13, 0.13], [0.87, 0.15, 0.28]], size: [2.2, 4.6], density: 1.35, band: 999, haze: 0, straws: 40, wobble: 0.020, petals: true },
  cta0:  { base: 0.72, mounds: [[0.12, 0.20, 0.08], [0.45, 0.20, 0.05], [0.80, 0.22, 0.10]], size: [1.3, 2.5], density: 1.10, band: 70, haze: 0.42, straws: 10, wobble: 0.012 },
  cta1:  { base: 0.84, mounds: [[0.05, 0.18, 0.14], [0.30, 0.18, 0.09], [0.60, 0.15, 0.08], [0.90, 0.20, 0.15]], size: [1.9, 3.5], density: 1.20, band: 130, haze: 0.16, straws: 24, wobble: 0.016 },
  cta2:  { base: 0.97, mounds: [[0.16, 0.16, 0.14], [0.42, 0.14, 0.07], [0.74, 0.14, 0.20], [0.98, 0.14, 0.12]], size: [2.6, 5.2], density: 1.25, band: 999, haze: 0, straws: 30, wobble: 0.020, petals: true },
  card:  { base: 1.08, mounds: [[0.70, 0.20, 0.78], [0.94, 0.16, 0.66], [0.50, 0.10, 0.36]], size: [2.2, 4.4], density: 1.25, band: 999, haze: 0, straws: 16, wobble: 0.030, petals: true },
  art:   { base: 0.62, mounds: [[0.08, 0.20, 0.36], [0.36, 0.20, 0.12], [0.66, 0.20, 0.20], [0.95, 0.20, 0.42]], size: [2.2, 4.2], density: 1.25, band: 999, haze: 0, straws: 22, wobble: 0.030, petals: true },
};

let orderColor1 = COLORS[0];
let orderColor2 = COLORS[1];
let activeOrderPlan = "single";
let activeUseCase = 0;
let lastFocusedBeforeModal = null;

/* ---------------- Procedural Meadow Engine (Lilac Meadow) ---------------- */

function clamp(v, a, b) {
  return Math.min(b, Math.max(a, v));
}

function mulberry32(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function hexToRgb(hex) {
  let h = hex.trim().replace(/^#/, "");
  if (h.length === 3) h = h.split("").map((c) => c + c).join("");
  const n = parseInt(h, 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
}

function rgbToHex(rgb) {
  return "#" + rgb.map((v) => clamp(Math.round(v), 0, 255).toString(16).padStart(2, "0")).join("");
}

function mixColor(a, b, t) {
  const x = hexToRgb(a);
  const y = hexToRgb(b);
  const k = clamp(t, 0, 1);
  return rgbToHex([x[0] + (y[0] - x[0]) * k, x[1] + (y[1] - x[1]) * k, x[2] + (y[2] - x[2]) * k]);
}

function rampColor(stops, t) {
  const f = clamp(t, 0, 1) * (stops.length - 1);
  const i = Math.min(stops.length - 2, Math.floor(f));
  return mixColor(stops[i], stops[i + 1], f - i);
}

function ridgeAt(x, W, H, L, phase, s) {
  const base = L.base * H;
  let top = base;
  for (const m of L.mounds) {
    const u = (x - m[0] * W) / Math.max(1, m[1] * W);
    if (u <= -1 || u >= 1) continue;
    top = Math.min(top, base - m[2] * H * Math.pow(1 - u * u, 0.7));
  }
  const q = x / s;
  const n = Math.sin(q * 0.031 + phase) * 0.5 + Math.sin(q * 0.077 + phase * 2.3) * 0.3 + Math.sin(q * 0.19 + phase * 4.1) * 0.2;
  return top + n * L.wobble * H;
}

function buildMeadow(L, W, H, seed, colors) {
  const rnd = mulberry32(seed);
  const s = clamp(W / 1200, 0.6, 1.4);
  const phase = rnd() * 100;
  const ridge = (x) => ridgeAt(x, W, H, L, phase, s);
  const haze = (c, d) => (L.haze > 0 ? mixColor(c, colors.sky, L.haze * (1 - d * 0.35)) : c);
  const LEVELS = 48;
  const shades = [];
  const lights = [];
  const darks = [];
  for (let i = 0; i < LEVELS; i++) {
    const c = rampColor(colors.flowers, i / (LEVELS - 1));
    shades.push(c);
    lights.push(mixColor(c, "#ffffff", 0.3));
    darks.push(mixColor(c, colors.flowers[0], 0.35));
  }

  const ridgePts = [];
  let top = H;
  for (let x = -12; x <= W + 12; x += 6) {
    const y = ridge(x);
    ridgePts.push([x, y]);
    top = Math.min(top, y);
  }

  const r0 = L.size[0] * s;
  const r1 = L.size[1] * s;
  const rm = (r0 + r1) / 2;
  const band = L.band * s;
  let area = 0;
  for (const p of ridgePts) area += Math.max(0, Math.min(band, H - p[1]) + r1 * 1.4) * 6;
  const n = Math.min(28000, Math.round((L.density * area) / (Math.PI * rm * rm)));
  const items = [];
  const grow = L.petals ? 1.5 : 1;
  const cr0 = 24 * s * grow;
  const cr1 = 62 * s * grow;
  const clumps = [];
  const kc = Math.min(600, Math.round((area / (Math.PI * Math.pow((cr0 + cr1) / 2, 2))) * 2.4));
  for (let i = 0; i < kc; i++) {
    const x = rnd() * (W + 60) - 30;
    const rg = ridge(x);
    clumps.push([x, rg + rnd() * (Math.max(0, Math.min(band, H - rg)) + 10 * s), cr0 + (cr1 - cr0) * rnd()]);
  }

  let guard = n * 8;
  let count = 0;
  while (count < n && guard-- > 0) {
    const x = rnd() * (W + 24) - 12;
    const rg = ridge(x);
    const depth = Math.max(0, Math.min(band, H - rg));
    const y = rg - r1 * 1.4 + rnd() * (depth + r1 * 1.4);
    const d = clamp((y - rg) / Math.max(40 * s, Math.min(H - rg, band) * 0.95), 0, 1);
    const r = (r0 + (r1 - r0) * Math.pow(rnd(), 1.7)) * (1 + d * (L.petals ? 0.45 : 0.2));
    if (y < rg - r * (0.3 + rnd() * 0.9)) continue;
    const slope = (ridge(x - 8 * s) - ridge(x + 8 * s)) / (16 * s);
    let dome = 0;
    let lit = 0;
    for (const c of clumps) {
      const dx = x - c[0];
      const dy = y - c[1];
      if (dx > c[2] || dx < -c[2] || dy > c[2] || dy < -c[2]) continue;
      const q = (dx * dx + dy * dy) / (c[2] * c[2]);
      if (q >= 1) continue;
      const hh = Math.sqrt(1 - q);
      if (hh > dome) {
        dome = hh;
        lit = clamp((-0.55 * dx - 0.83 * dy) / c[2], -1, 1);
      }
    }
    const lum = dome * (0.45 + (lit * 0.5 + 0.5) * 0.55);
    const glow = Math.exp(-Math.max(0, y - rg) / (22 * s));
    let b = 0.22 + lum * 0.72 + glow * 0.2 - d * 0.16 + clamp(slope, -1, 1) * 0.12 + (rnd() - 0.5) * 0.2;
    if (lum > 0.55 && rnd() < 0.035) b += 0.22;
    const idx = Math.round(clamp(b, 0, 1) * (LEVELS - 1));
    items.push({ t: 0, x, y, r, c: haze(shades[idx], d), h: haze(lights[idx], d), k: haze(darks[idx], d), p: !!L.petals && r > 2.2, a: rnd() * Math.PI });
    count++;
  }

  for (let i = 0; i < L.straws; i++) {
    const x = rnd() * W;
    if (ridge(x) > H - 6 * s) continue;
    const y = ridge(x) + (3 + rnd() * 16) * s;
    const len = (14 + rnd() * 38) * s * (L.petals ? 1.3 : 1);
    const lean = (rnd() - 0.5) * 0.9;
    const x2 = x + Math.sin(lean) * len;
    const y2 = y - Math.cos(lean) * len;
    const bow = (rnd() - 0.5) * len * 0.35;
    items.push({
      t: 1, x, y, x2, y2,
      cx: (x + x2) / 2 + bow,
      cy: (y + y2) / 2,
      w: (0.5 + rnd() * 0.9) * s * (L.petals ? 1.3 : 1),
      c: haze(mixColor(colors.straw[0], colors.straw[1], rnd()), 0),
      head: rnd() < 0.4,
    });
  }

  items.sort((p, q) => p.y - q.y);
  return {
    W, H, ridge: ridgePts, top,
    fill: [haze(rampColor(colors.flowers, 0.32), 0), haze(rampColor(colors.flowers, 0.1), 1)],
    items,
  };
}

function paintMeadow(ctx, m) {
  const g = ctx.createLinearGradient(0, m.top, 0, m.H);
  g.addColorStop(0, m.fill[0]);
  g.addColorStop(1, m.fill[1]);
  ctx.fillStyle = g;
  ctx.beginPath();
  ctx.moveTo(m.ridge[0][0], m.H + 2);
  for (const p of m.ridge) ctx.lineTo(p[0], p[1] + 3);
  ctx.lineTo(m.ridge[m.ridge.length - 1][0], m.H + 2);
  ctx.closePath();
  ctx.fill();
  ctx.lineCap = "round";
  const TAU = Math.PI * 2;
  for (const it of m.items) {
    if (it.t === 1) {
      ctx.strokeStyle = it.c;
      ctx.lineWidth = it.w;
      ctx.beginPath();
      ctx.moveTo(it.x, it.y);
      ctx.quadraticCurveTo(it.cx, it.cy, it.x2, it.y2);
      ctx.stroke();
      if (it.head) {
        ctx.fillStyle = it.c;
        ctx.beginPath();
        ctx.ellipse(it.x2, it.y2, it.w * 1.3, it.w * 3.4, Math.atan2(it.y2 - it.cy, it.x2 - it.cx) + Math.PI / 2, 0, TAU);
        ctx.fill();
      }
      continue;
    }
    const { x, y, r } = it;
    if (it.p) {
      ctx.fillStyle = it.k;
      ctx.beginPath();
      ctx.arc(x + r * 0.15, y + r * 0.35, r * 0.95, 0, TAU);
      ctx.fill();
      ctx.fillStyle = it.c;
      ctx.beginPath();
      for (let j = 0; j < 5; j++) {
        const a = it.a + (j * TAU) / 5;
        const px = x + Math.cos(a) * r * 0.52;
        const py = y + Math.sin(a) * r * 0.46;
        ctx.moveTo(px + r * 0.47, py);
        ctx.arc(px, py, r * 0.47, 0, TAU);
      }
      ctx.fill();
      ctx.fillStyle = it.h;
      ctx.beginPath();
      ctx.arc(x - r * 0.1, y - r * 0.12, r * 0.24, 0, TAU);
      ctx.fill();
    } else {
      ctx.fillStyle = it.c;
      ctx.beginPath();
      ctx.arc(x, y, r, 0, TAU);
      ctx.fill();
      if (r > 1.6) {
        ctx.fillStyle = it.h;
        ctx.beginPath();
        ctx.arc(x - r * 0.3, y - r * 0.35, r * 0.34, 0, TAU);
        ctx.fill();
      }
    }
  }
}

function initMeadowCanvases() {
  const canvases = Array.from(document.querySelectorAll("canvas[data-meadow]"));
  canvases.forEach((cv) => {
    const key = cv.dataset.meadow;
    const seed = Number(cv.dataset.seed || 11);
    const layer = MEADOW_LAYERS[key];
    if (!layer) return;
    const isCard = key === "card" || key === "art";
    const colors = {
      flowers: MEADOW_PAL.flowers,
      sky: isCard ? MEADOW_PAL.cardSky : MEADOW_PAL.sky,
      straw: MEADOW_PAL.straw,
    };

    let lastSig = "";
    let timer = 0;
    const draw = () => {
      const w = cv.clientWidth;
      const h = cv.clientHeight;
      if (!w || !h) return;
      const sig = w + "x" + h;
      if (sig === lastSig) return;
      lastSig = sig;
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      cv.width = Math.round(w * dpr);
      cv.height = Math.round(h * dpr);
      const ctx = cv.getContext("2d");
      if (!ctx) return;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      ctx.clearRect(0, 0, w, h);
      paintMeadow(ctx, buildMeadow(layer, w, h, seed, colors));
      cv.dataset.drawn = "true";
    };

    draw();
    if (typeof ResizeObserver !== "undefined") {
      const ro = new ResizeObserver(() => {
        clearTimeout(timer);
        timer = setTimeout(draw, lastSig ? 150 : 0);
      });
      ro.observe(cv);
    }
  });
}

function initHeroMotion() {
  const stage = document.getElementById("heroStage");
  if (stage) {
    stage.addEventListener("pointermove", (e) => {
      if (e.pointerType === "touch") return;
      const r = stage.getBoundingClientRect();
      stage.style.setProperty("--lml-px", (((e.clientX - r.left) / r.width) * 2 - 1).toFixed(3));
      stage.style.setProperty("--lml-py", (((e.clientY - r.top) / r.height) * 2 - 1).toFixed(3));
    });
    stage.addEventListener("pointerleave", () => {
      stage.style.setProperty("--lml-px", "0");
      stage.style.setProperty("--lml-py", "0");
    });
  }

  const pollen = document.getElementById("heroPollen");
  if (pollen) {
    const rnd = mulberry32(5);
    for (let i = 0; i < 16; i++) {
      const dot = document.createElement("i");
      const size = 2 + rnd() * 3;
      dot.style.left = (4 + rnd() * 92).toFixed(1) + "%";
      dot.style.bottom = (10 + rnd() * 26).toFixed(1) + "%";
      dot.style.width = size + "px";
      dot.style.height = size + "px";
      dot.style.animationDuration = (8 + rnd() * 8).toFixed(1) + "s";
      dot.style.animationDelay = (-rnd() * 14).toFixed(1) + "s";
      pollen.appendChild(dot);
    }
  }
}

function flipHeroBlock(btn) {
  if (!btn) return;
  btn.dataset.spin = "false";
  void btn.offsetWidth;
  btn.dataset.spin = "true";

  const oldPop = btn.querySelector(".lml-coinpop");
  if (oldPop) oldPop.remove();

  const pop = document.createElement("span");
  pop.className = "lml-coinpop";
  pop.textContent = btn.dataset.toast || "Kilitlendi";
  btn.appendChild(pop);
  setTimeout(() => pop.remove(), 1650);
  setTimeout(() => {
    btn.dataset.spin = "false";
  }, 1150);
}

/* ---------------- Storefront & UI Interactions ---------------- */

function initStorefront() {
  renderHeroSwatches("heroSwatches", 1);
  renderHeroSwatches("heroSwatches2", 2);

  document.querySelectorAll("#heroThumbs .thumb").forEach((thumb) => {
    thumb.addEventListener("click", () => {
      showHeroSinglePhoto(thumb.dataset.src);
      document.querySelectorAll("#heroThumbs .thumb").forEach((t) => t.classList.remove("active"));
      thumb.classList.add("active");
    });
  });

  renderModalSwatches("modalSwatches1", 1);
  renderModalSwatches("modalSwatches2", 2);
  syncHeroDuoVisuals();
  updateOrderPreview();
  updateStickyBar();

  initNavScroll();
  initSectionSpy();
  initScrollReveal();
  initUseCaseTabs();
  initHeroMotion();
  initMeadowCanvases();
}

function initNavScroll() {
  const nav = document.getElementById("siteNav");
  if (!nav) return;
  const onScroll = () => {
    const drawerOpen = document.getElementById("mobileDrawer")?.dataset.open === "true";
    nav.dataset.scrolled = window.scrollY > 8 || drawerOpen ? "true" : "false";
  };
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();
}

function initSectionSpy() {
  if (typeof IntersectionObserver === "undefined") return;
  const secs = Array.from(document.querySelectorAll("[data-sec]"));
  const links = Array.from(document.querySelectorAll(".lml-link[data-nav]"));
  const io = new IntersectionObserver(
    (entries) => {
      entries.forEach((e) => {
        if (!e.isIntersecting) return;
        const id = e.target.dataset.sec;
        links.forEach((a) => {
          if (a.dataset.nav === id) a.setAttribute("aria-current", "true");
          else a.removeAttribute("aria-current");
        });
      });
    },
    { rootMargin: "-42% 0px -50% 0px" }
  );
  secs.forEach((s) => io.observe(s));
}

function toggleMobileMenu() {
  const btn = document.getElementById("mobileMenuBtn");
  const drawer = document.getElementById("mobileDrawer");
  const nav = document.getElementById("siteNav");
  if (!btn || !drawer) return;
  const open = drawer.dataset.open !== "true";
  drawer.dataset.open = open ? "true" : "false";
  btn.setAttribute("aria-expanded", open ? "true" : "false");
  if (nav) nav.dataset.scrolled = window.scrollY > 8 || open ? "true" : "false";
}

function closeMobileMenu() {
  const btn = document.getElementById("mobileMenuBtn");
  const drawer = document.getElementById("mobileDrawer");
  if (!btn || !drawer) return;
  drawer.dataset.open = "false";
  btn.setAttribute("aria-expanded", "false");
}

function initScrollReveal() {
  if (typeof IntersectionObserver === "undefined") return;
  const items = Array.from(document.querySelectorAll("[data-rv]"));
  const below = items.filter((n) => n.getBoundingClientRect().top > window.innerHeight * 0.92);
  below.forEach((n) => n.classList.add("lml-pre"));
  const io = new IntersectionObserver(
    (entries) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return;
        entry.target.classList.add("lml-rv");
        entry.target.classList.remove("lml-pre");
        io.unobserve(entry.target);
      });
    },
    { rootMargin: "0px 0px -8% 0px" }
  );
  below.forEach((n) => io.observe(n));
}

function initUseCaseTabs() {
  const wrap = document.getElementById("ucWrap");
  if (!wrap) return;
  wrap.addEventListener("pointerenter", () => (wrap.dataset.paused = "true"));
  wrap.addEventListener("pointerleave", () => (wrap.dataset.paused = "false"));
  const tabs = Array.from(wrap.querySelectorAll(".lml-tab"));
  tabs.forEach((tab, idx) => {
    tab.addEventListener("keydown", (e) => {
      let next = null;
      if (e.key === "ArrowDown" || e.key === "ArrowRight") next = (idx + 1) % tabs.length;
      else if (e.key === "ArrowUp" || e.key === "ArrowLeft") next = (idx - 1 + tabs.length) % tabs.length;
      else if (e.key === "Home") next = 0;
      else if (e.key === "End") next = tabs.length - 1;
      if (next !== null) {
        e.preventDefault();
        wrap.dataset.paused = "true";
        selectUseCase(next);
        tabs[next].focus();
      }
    });
  });
  wrap.querySelectorAll(".lml-tabbar").forEach((bar, idx) => {
    bar.addEventListener("animationend", () => {
      if (activeUseCase === idx) selectUseCase((idx + 1) % 3);
    });
  });
}

function selectUseCase(index) {
  activeUseCase = index;
  document.querySelectorAll(".lml-tab").forEach((tab, idx) => {
    const selected = idx === index;
    tab.setAttribute("aria-selected", selected ? "true" : "false");
    tab.setAttribute("tabindex", selected ? "0" : "-1");
  });
  document.querySelectorAll(".lml-card[data-panel]").forEach((card, idx) => {
    card.dataset.on = idx === index ? "true" : "false";
  });
}

function toggleFaq(btn) {
  const expanded = btn.getAttribute("aria-expanded") === "true";
  document.querySelectorAll(".lml-q").forEach((other) => {
    other.setAttribute("aria-expanded", "false");
    const panel = other.closest(".lml-qa")?.querySelector(".lml-a");
    if (panel) panel.dataset.open = "false";
  });
  if (!expanded) {
    btn.setAttribute("aria-expanded", "true");
    const panel = btn.closest(".lml-qa")?.querySelector(".lml-a");
    if (panel) panel.dataset.open = "true";
  }
}

function toggleStrictPreview() {
  const sw = document.getElementById("strictPreviewSwitch");
  const lbl = document.getElementById("strictPreviewLabel");
  const orbit = document.getElementById("strictOrbit");
  if (!sw || !lbl) return;
  const next = sw.getAttribute("aria-checked") !== "true";
  sw.setAttribute("aria-checked", next ? "true" : "false");
  lbl.textContent = next ? "Katı Mod · açık" : "Katı Mod · kapalı";
  if (orbit) orbit.dataset.on = next ? "true" : "false";
}

function renderHeroSwatches(containerId, slot) {
  const container = document.getElementById(containerId);
  if (!container) return;
  container.innerHTML = "";
  const activeColor = slot === 1 ? orderColor1 : orderColor2;
  COLORS.forEach((c) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "hero-swatch" + (c.id === activeColor.id ? " active" : "");
    btn.style.background = c.bg;
    btn.title = c.name;
    btn.setAttribute("aria-label", `${slot}. renk: ${c.name}`);
    btn.onclick = () => selectHeroColor(slot, c, true);
    container.appendChild(btn);
  });
}

function showHeroSinglePhoto(src) {
  const img = document.getElementById("heroMainImg");
  const duo = document.getElementById("heroDuoStage");
  if (duo) duo.classList.add("hidden");
  if (!img) return;
  img.classList.remove("hidden");
  img.classList.add("fading");
  setTimeout(() => {
    img.src = src;
    img.classList.remove("fading");
  }, 90);
}

function showHeroDuoStage(popSlot) {
  const img = document.getElementById("heroMainImg");
  const duo = document.getElementById("heroDuoStage");
  if (img) img.classList.add("hidden");
  if (duo) duo.classList.remove("hidden");
  document.querySelectorAll("#heroThumbs .thumb").forEach((t) => t.classList.remove("active"));
  syncHeroDuoVisuals();
  if (popSlot === 1) animatePreviewCard("heroDuoCard1");
  if (popSlot === 2) animatePreviewCard("heroDuoCard2");
}

function syncHeroDuoVisuals() {
  const i1 = document.getElementById("heroDuoImg1");
  const l1 = document.getElementById("heroDuoLabel1");
  const i2 = document.getElementById("heroDuoImg2");
  const l2 = document.getElementById("heroDuoLabel2");
  if (i1) i1.src = orderColor1.img;
  if (l1) l1.textContent = orderColor1.name;
  if (i2) i2.src = orderColor2.img;
  if (l2) l2.textContent = orderColor2.name;

  const lbl1 = document.getElementById("heroColorLabel");
  const lbl2 = document.getElementById("heroColor2Label");
  if (lbl1) lbl1.textContent = orderColor1.name;
  if (lbl2) lbl2.textContent = orderColor2.name;
}

function selectHeroColor(slot, color, updateStage = false) {
  if (slot === 1) {
    orderColor1 = color;
    renderHeroSwatches("heroSwatches", 1);
    renderModalSwatches("modalSwatches1", 1);
  } else {
    orderColor2 = color;
    renderHeroSwatches("heroSwatches2", 2);
    renderModalSwatches("modalSwatches2", 2);
  }

  syncHeroDuoVisuals();

  if (updateStage) {
    if (activeOrderPlan === "duo") {
      showHeroDuoStage(slot);
    } else {
      showHeroSinglePhoto(color.img);
      document.querySelectorAll("#heroThumbs .thumb").forEach((t) => t.classList.remove("active"));
    }
  }

  updateOrderPreview();
  updateStickyBar();
}

function setHeroPlan(plan) {
  activeOrderPlan = plan;
  const isDuo = plan === "duo";
  document.getElementById("heroQty1")?.setAttribute("aria-pressed", !isDuo ? "true" : "false");
  document.getElementById("heroQty2")?.setAttribute("aria-pressed", isDuo ? "true" : "false");

  const title1 = document.getElementById("heroColor1Title");
  if (title1) title1.textContent = isDuo ? "1. Renk" : "Renk";
  document.getElementById("heroColor2Block")?.classList.toggle("hidden", !isDuo);

  document.getElementById("heroPrice").textContent = isDuo ? "899 TL" : "499 TL";
  document.getElementById("heroPriceNote").textContent = isDuo
    ? "2 adet, tanesi 449 TL. İki farklı renk seçebilirsin."
    : "Tek seferlik ödeme, aylık abonelik yok.";

  const ctaText = isDuo ? "Hemen Ayırt — 899 TL" : "Hemen Ayırt — 499 TL";
  const buyBtn = document.getElementById("heroBuyBtn");
  const navBtn = document.getElementById("navCtaBtn");
  if (buyBtn) buyBtn.textContent = ctaText;
  if (navBtn) navBtn.textContent = ctaText;

  if (isDuo) {
    showHeroDuoStage(2);
  } else {
    showHeroSinglePhoto(orderColor1.img);
    document.querySelectorAll("#heroThumbs .thumb").forEach((t) => t.classList.remove("active"));
  }

  syncModalPlanUI(plan);
  updateOrderPreview();
  updateStickyBar();
}

function updateStickyBar() {
  const isDuo = activeOrderPlan === "duo";
  const t = document.getElementById("stickyTitle");
  const p = document.getElementById("stickyPrice");
  if (t) t.textContent = isDuo ? `2× poff (${orderColor1.name} + ${orderColor2.name})` : `poff — ${orderColor1.name}`;
  if (p) p.textContent = isDuo ? "899 TL" : "499 TL";
}

function renderModalSwatches(containerId, slot) {
  const container = document.getElementById(containerId);
  if (!container) return;
  container.innerHTML = "";
  COLORS.forEach((c) => {
    const isActive = (slot === 1 ? orderColor1.id : orderColor2.id) === c.id;
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "modal-swatch" + (isActive ? " active" : "");
    btn.style.background = c.bg;
    btn.title = c.name;
    btn.setAttribute("aria-label", c.name);
    btn.onclick = () => selectOrderColor(slot, c);
    container.appendChild(btn);
  });
}

function selectOrderColor(slot, color) {
  if (slot === 1) {
    orderColor1 = color;
    renderModalSwatches("modalSwatches1", 1);
    renderHeroSwatches("heroSwatches", 1);
    animatePreviewCard("previewCard1");
  } else {
    orderColor2 = color;
    renderModalSwatches("modalSwatches2", 2);
    renderHeroSwatches("heroSwatches2", 2);
    animatePreviewCard("previewCard2");
  }
  syncHeroDuoVisuals();
  if (activeOrderPlan === "duo") {
    showHeroDuoStage();
  }
  updateOrderPreview();
  updateStickyBar();
}

function animatePreviewCard(cardId) {
  const el = document.getElementById(cardId);
  if (!el) return;
  el.classList.add("pop");
  setTimeout(() => el.classList.remove("pop"), 160);
}

function updateOrderPreview() {
  const isDuo = activeOrderPlan === "duo";
  document.getElementById("previewQtyBadge").textContent = isDuo ? "2 Adet" : "1 Adet";
  document.getElementById("previewPriceTag").textContent = isDuo ? "899 TL" : "499 TL";

  document.getElementById("previewImg1").src = orderColor1.img;
  document.getElementById("previewLabel1").textContent = orderColor1.name;
  document.getElementById("pickedColor1Text").textContent = orderColor1.name;

  document.getElementById("previewImg2").src = orderColor2.img;
  document.getElementById("previewLabel2").textContent = orderColor2.name;
  document.getElementById("pickedColor2Text").textContent = orderColor2.name;

  document.getElementById("previewCard2").classList.toggle("hidden", !isDuo);
  document.getElementById("previewSummaryTitle").textContent = isDuo
    ? `2× poff — ${orderColor1.name} + ${orderColor2.name}`
    : `1× poff — ${orderColor1.name}`;
}

function openWaitlistModal(plan) {
  lastFocusedBeforeModal = document.activeElement;
  if (plan) setHeroPlan(plan);
  else syncModalPlanUI(activeOrderPlan);
  document.getElementById("orderError")?.classList.add("hidden");
  document.getElementById("orderFormWrap").classList.remove("hidden");
  document.getElementById("orderSuccessWrap").classList.add("hidden");
  const modal = document.getElementById("orderModal");
  modal.classList.add("open");
  modal.setAttribute("aria-hidden", "false");
  const closeBtn = modal.querySelector(".modal-close");
  setTimeout(() => closeBtn?.focus(), 20);
}

function closeOrderModal() {
  const modal = document.getElementById("orderModal");
  modal.classList.remove("open");
  modal.setAttribute("aria-hidden", "true");
  if (lastFocusedBeforeModal && typeof lastFocusedBeforeModal.focus === "function") {
    lastFocusedBeforeModal.focus();
  }
}

function handleModalKeydown(e) {
  const modal = document.getElementById("orderModal");
  if (!modal || !modal.classList.contains("open")) return;
  if (e.key === "Escape") {
    e.preventDefault();
    closeOrderModal();
    return;
  }
  if (e.key === "Tab") {
    const focusables = Array.from(
      modal.querySelectorAll('button:not([disabled]), input:not([disabled]), a[href], [tabindex]:not([tabindex="-1"])')
    ).filter((el) => el.offsetParent !== null);
    if (!focusables.length) return;
    const first = focusables[0];
    const last = focusables[focusables.length - 1];
    if (e.shiftKey && document.activeElement === first) {
      e.preventDefault();
      last.focus();
    } else if (!e.shiftKey && document.activeElement === last) {
      e.preventDefault();
      first.focus();
    }
  }
}

function syncModalPlanUI(plan) {
  const isDuo = plan === "duo";
  document.getElementById("segSingle").classList.toggle("active", !isDuo);
  document.getElementById("segDuo").classList.toggle("active", isDuo);
  document.getElementById("color2Field").classList.toggle("hidden", !isDuo);
}

function setOrderPlan(plan) {
  setHeroPlan(plan);
}

async function submitOrder(e) {
  e.preventDefault();
  const btn = document.getElementById("submitBtn");
  const errBox = document.getElementById("orderError");
  if (errBox) {
    errBox.textContent = "";
    errBox.classList.add("hidden");
  }
  btn.disabled = true;
  btn.textContent = "Gönderiliyor…";

  const isDuo = activeOrderPlan === "duo";
  const payload = {
    brand: BRAND_NAME,
    plan: isDuo ? "2 Adet (899 TL)" : "1 Adet (499 TL)",
    color1: orderColor1.name,
    color2: isDuo ? orderColor2.name : "-",
    name: document.getElementById("customerName").value.trim(),
    city: document.getElementById("customerCity").value.trim() || "Belirtilmedi",
    contact: document.getElementById("customerContact").value.trim(),
    createdAt: new Date().toISOString(),
  };

  try {
    const existing = JSON.parse(localStorage.getItem("poff_preorders") || "[]");
    existing.push(payload);
    localStorage.setItem("poff_preorders", JSON.stringify(existing));

    const res = await fetch(WAITLIST_EMAIL_ENDPOINT, {
      method: "POST",
      headers: { "Content-Type": "application/json", Accept: "application/json" },
      body: JSON.stringify({
        _subject: `poff.com.tr — Yeni Ön Sipariş (${payload.plan} • ${payload.name})`,
        _template: "table",
        _captcha: "false",
        "Adet": payload.plan,
        "1. Renk": payload.color1,
        "2. Renk": payload.color2,
        "Ad Soyad": payload.name,
        "Şehir": payload.city,
        "İletişim": payload.contact,
        "Tarih": new Date().toLocaleString("tr-TR"),
      }),
    });

    if (!res.ok) throw new Error(`HTTP ${res.status}`);

    const colorText = isDuo ? `${payload.color1} + ${payload.color2}` : payload.color1;
    document.getElementById("successSummary").textContent =
      `${payload.name}, ${payload.plan} (${colorText}) ön siparişin kaydedildi. Kargoya hazır olduğunda ${payload.contact} üzerinden sana ulaşacağız.`;

    document.getElementById("orderFormWrap").classList.add("hidden");
    document.getElementById("orderSuccessWrap").classList.remove("hidden");
    document.getElementById("orderForm").reset();
  } catch (err) {
    if (errBox) {
      errBox.textContent = "Kayıt gönderilemedi. İnternet bağlantını kontrol edip tekrar dene.";
      errBox.classList.remove("hidden");
    }
  } finally {
    btn.disabled = false;
    btn.textContent = "Ön Sipariş Ayırt";
  }
}

function initStickyMobileBar() {
  const stickyBar = document.getElementById("mobileStickyBar");
  const hero = document.getElementById("top");
  if (!stickyBar || !hero) return;
  const onScroll = () => {
    const show = hero.getBoundingClientRect().bottom < 80;
    stickyBar.classList.toggle("visible", show);
    stickyBar.setAttribute("aria-hidden", show ? "false" : "true");
  };
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();
}

document.addEventListener("DOMContentLoaded", () => {
  initStorefront();
  initStickyMobileBar();
  document.getElementById("orderModal").addEventListener("click", (e) => {
    if (e.target.id === "orderModal") closeOrderModal();
  });
  document.addEventListener("keydown", handleModalKeydown);
});
