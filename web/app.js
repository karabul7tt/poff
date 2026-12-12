// ---------------------------------------------------------------------------
// poff — Ön Sipariş & Canlı Demo Scripti
// Gerçek sipariş toplamak için ücretsiz Formspree linkini aşağıya ekle:
// ---------------------------------------------------------------------------
const BRAND_NAME = "poff";
const FORMSPREE_ENDPOINT = ""; // Örn: "https://formspree.io/f/xxxxxxxx"

const COLORS = [
  { id: "black", name: "Siyah",    bg: "#1A1B1F", border: "#2F3138", light: false },
  { id: "white", name: "Beyaz",    bg: "#F3F3F0", border: "#DAD9D4", light: true  },
  { id: "red",   name: "Kırmızı",  bg: "#C93338", border: "#A6262B", light: false },
  { id: "pink",  name: "Pembe",    bg: "#E99AB5", border: "#D37E9B", light: true  },
  { id: "green", name: "Yeşil",    bg: "#2D6A4F", border: "#21513C", light: false },
  { id: "navy",  name: "Lacivert", bg: "#1D3154", border: "#14233D", light: false },
];

const SCENARIOS = {
  focus: {
    title: "Çalışma Modu",
    apps: [
      { name: "Instagram", blockable: true },
      { name: "TikTok", blockable: true },
      { name: "X / YouTube", blockable: true },
      { name: "Arama & WhatsApp", blockable: false },
    ],
  },
  night: {
    title: "Uyku Modu",
    apps: [
      { name: "Instagram & Reels", blockable: true },
      { name: "TikTok & Shorts", blockable: true },
      { name: "Safari & Haberler", blockable: true },
      { name: "Alarm & Acil Arama", blockable: false },
    ],
  },
};

let selectedColor = COLORS[0];
let activeScenario = "focus";
let isDemoLocked = false;
let activeOrderPlan = "single";

function initSwatches() {
  const container = document.getElementById("colorSwatches");
  const select1 = document.getElementById("color1Select");
  const select2 = document.getElementById("color2Select");

  COLORS.forEach((c, idx) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "swatch" + (idx === 0 ? " active" : "");
    btn.style.background = c.bg;
    btn.title = c.name;
    btn.setAttribute("aria-label", c.name);
    btn.onclick = () => applyColor(c, btn);
    container.appendChild(btn);

    select1.add(new Option(c.name, c.name));
    select2.add(new Option(c.name, c.name));
  });
  select2.selectedIndex = 1; // 2. varsayılan renk Beyaz
  applyColor(COLORS[0], container.firstChild);
}

function applyColor(color, activeBtn) {
  selectedColor = color;
  const poffEl = document.getElementById("poffVisual");
  poffEl.style.background = color.bg;
  poffEl.style.borderColor = color.border;
  poffEl.classList.toggle("light-surface", color.light);

  document.getElementById("selectedColorName").textContent = color.name;
  document.querySelectorAll(".swatch").forEach((s) => s.classList.remove("active"));
  if (activeBtn) activeBtn.classList.add("active");

  const select1 = document.getElementById("color1Select");
  if (select1) select1.value = color.name;
}

function setDemoScenario(key) {
  activeScenario = key;
  document.getElementById("tabFocus").classList.toggle("active", key === "focus");
  document.getElementById("tabNight").classList.toggle("active", key === "night");
  renderDemoPhone();
}

function renderDemoPhone() {
  const scenario = SCENARIOS[activeScenario];
  const phone = document.getElementById("demoPhone");
  const list = document.getElementById("phoneAppsList");
  document.getElementById("phoneModeTitle").textContent = scenario.title;
  document.getElementById("phoneStateBadge").textContent = isDemoLocked ? "poff Aktif — Kilitli" : "Serbest Mod";

  phone.classList.toggle("is-locked", isDemoLocked);
  list.innerHTML = scenario.apps
    .map((app) => {
      const cls = app.blockable ? "phone-app-row blockable" : "phone-app-row safe";
      const stateText = app.blockable ? (isDemoLocked ? "Kilitli" : "Açık") : "Her Zaman Açık";
      return `<div class="${cls}"><span>${app.name}</span><span class="state">${stateText}</span></div>`;
    })
    .join("");
}

function toggleDemoLock() {
  isDemoLocked = !isDemoLocked;
  const poffEl = document.getElementById("poffVisual");
  poffEl.classList.toggle("is-locked", isDemoLocked);

  document.getElementById("demoStatusPill").textContent = isDemoLocked
    ? "POFF KİLİDİ AKTİF"
    : "CANLI DEMO — BLOĞA DOKUN";
  document.getElementById("poffTapCaption").textContent = isDemoLocked
    ? "Açmak için dokun"
    : "Dokun & Dene";

  renderDemoPhone();
}

// Modal Yönetimi
function openOrderModal(plan = "single") {
  setOrderPlan(plan);
  document.getElementById("orderFormWrap").classList.remove("hidden");
  document.getElementById("orderSuccessWrap").classList.add("hidden");
  const modal = document.getElementById("orderModal");
  modal.classList.add("open");
  modal.setAttribute("aria-hidden", "false");
}

function closeOrderModal() {
  const modal = document.getElementById("orderModal");
  modal.classList.remove("open");
  modal.setAttribute("aria-hidden", "true");
}

function setOrderPlan(plan) {
  activeOrderPlan = plan;
  const isDuo = plan === "duo";
  document.getElementById("segSingle").classList.toggle("active", !isDuo);
  document.getElementById("segDuo").classList.toggle("active", isDuo);
  document.getElementById("color2Field").classList.toggle("hidden", !isDuo);
}

async function submitOrder(e) {
  e.preventDefault();
  const btn = document.getElementById("submitBtn");
  btn.disabled = true;
  btn.textContent = "Kaydediliyor...";

  const payload = {
    brand: BRAND_NAME,
    plan: activeOrderPlan === "duo" ? "2'li Paket (899 TL)" : "Tekli (499 TL)",
    color1: document.getElementById("color1Select").value,
    color2: activeOrderPlan === "duo" ? document.getElementById("color2Select").value : "-",
    name: document.getElementById("customerName").value.trim(),
    contact: document.getElementById("customerContact").value.trim(),
    createdAt: new Date().toISOString(),
  };

  try {
    if (FORMSPREE_ENDPOINT) {
      await fetch(FORMSPREE_ENDPOINT, {
        method: "POST",
        headers: { "Content-Type": "application/json", Accept: "application/json" },
        body: JSON.stringify(payload),
      });
    } else {
      const existing = JSON.parse(localStorage.getItem("poff_preorders") || "[]");
      existing.push(payload);
      localStorage.setItem("poff_preorders", JSON.stringify(existing));
    }

    const colorText = activeOrderPlan === "duo"
      ? `${payload.color1} + ${payload.color2}`
      : payload.color1;
    document.getElementById("successSummary").textContent =
      `${payload.name}, ${payload.plan} (${colorText}) için sıran kaydedildi. İlk parti kargoya hazır olduğunda ${payload.contact} üzerinden sana ulaşacağız.`;

    document.getElementById("orderFormWrap").classList.add("hidden");
    document.getElementById("orderSuccessWrap").classList.remove("hidden");
    document.getElementById("orderForm").reset();
  } catch (err) {
    alert("Bir bağlantı hatası oldu, lütfen tekrar dene.");
  } finally {
    btn.disabled = false;
    btn.textContent = "Ön Sipariş Sırasına Gir";
  }
}

document.addEventListener("DOMContentLoaded", () => {
  initSwatches();
  renderDemoPhone();
  document.getElementById("orderModal").addEventListener("click", (e) => {
    if (e.target.id === "orderModal") closeOrderModal();
  });
});
