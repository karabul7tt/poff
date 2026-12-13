// ---------------------------------------------------------------------------
// poff — Canlı Demo & Görsel Ön Sipariş (FormSubmit E-posta Entegrasyonu)
// ---------------------------------------------------------------------------
const BRAND_NAME = "poff";
const WAITLIST_EMAIL_ENDPOINT = "https://formsubmit.co/ajax/mehmetkarabul7tt@gmail.com";

const COLORS = [
  { id: "black", name: "Siyah",    bg: "#1A1B1F", border: "#2F3138", light: false, img: "assets/colors/black.jpg" },
  { id: "white", name: "Beyaz",    bg: "#F3F3F0", border: "#DAD9D4", light: true,  img: "assets/colors/white.jpg" },
  { id: "red",   name: "Kırmızı",  bg: "#C93338", border: "#A6262B", light: false, img: "assets/colors/red.jpg"   },
  { id: "pink",  name: "Pembe",    bg: "#E99AB5", border: "#D37E9B", light: true,  img: "assets/colors/pink.jpg"  },
  { id: "green", name: "Yeşil",    bg: "#2D6A4F", border: "#21513C", light: false, img: "assets/colors/green.jpg" },
  { id: "navy",  name: "Lacivert", bg: "#1D3154", border: "#14233D", light: false, img: "assets/colors/navy.jpg"  },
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
let orderColor1 = COLORS[0]; // Varsayılan 1. renk: Siyah
let orderColor2 = COLORS[1]; // Varsayılan 2. renk: Beyaz
let activeScenario = "focus";
let isDemoLocked = false;
let activeOrderPlan = "single";

function initSwatches() {
  // 1) Ana sayfa canlı demo renk seçicisi
  const demoContainer = document.getElementById("colorSwatches");
  COLORS.forEach((c, idx) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "swatch" + (idx === 0 ? " active" : "");
    btn.style.background = c.bg;
    btn.title = c.name;
    btn.setAttribute("aria-label", c.name);
    btn.onclick = () => applyDemoColor(c, btn);
    demoContainer.appendChild(btn);
  });
  applyDemoColor(COLORS[0], demoContainer.firstChild);

  // 2) Ön sipariş modalı renk seçicileri (1. ve 2. renk)
  renderModalSwatches("modalSwatches1", 1);
  renderModalSwatches("modalSwatches2", 2);
  updateOrderPreview();
}

function renderModalSwatches(containerId, slot) {
  const container = document.getElementById(containerId);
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
    animatePreviewCard("previewCard1");
  } else {
    orderColor2 = color;
    renderModalSwatches("modalSwatches2", 2);
    animatePreviewCard("previewCard2");
  }
  updateOrderPreview();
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
  document.getElementById("previewImg1").alt = `poff ${orderColor1.name}`;
  document.getElementById("previewLabel1").textContent = orderColor1.name;
  document.getElementById("pickedColor1Text").textContent = orderColor1.name;

  document.getElementById("previewImg2").src = orderColor2.img;
  document.getElementById("previewImg2").alt = `poff ${orderColor2.name}`;
  document.getElementById("previewLabel2").textContent = orderColor2.name;
  document.getElementById("pickedColor2Text").textContent = orderColor2.name;

  document.getElementById("previewCard2").classList.toggle("hidden", !isDuo);

  document.getElementById("previewSummaryTitle").textContent = isDuo
    ? `2× poff — ${orderColor1.name} + ${orderColor2.name}`
    : `1× poff — ${orderColor1.name}`;
}

function applyDemoColor(color, activeBtn) {
  selectedColor = color;
  const poffEl = document.getElementById("poffVisual");
  poffEl.style.background = color.bg;
  poffEl.style.borderColor = color.border;
  poffEl.classList.toggle("light-surface", color.light);

  document.getElementById("selectedColorName").textContent = color.name;
  document.querySelectorAll(".swatch").forEach((s) => s.classList.remove("active"));
  if (activeBtn) activeBtn.classList.add("active");

  // Modalın 1. rengini demo rengine senkronla
  orderColor1 = color;
  renderModalSwatches("modalSwatches1", 1);
  updateOrderPreview();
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

  document.getElementById("demoStatusPill").textContent = isDemoLocked ? "KİLİTLENDİ" : "BLOĞA DOKUN";
  document.getElementById("poffTapCaption").textContent = isDemoLocked ? "Aç" : "Dokun";
  renderDemoPhone();
}

// Ön Sipariş Modalı
function openWaitlistModal(plan = "single") {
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
  updateOrderPreview();
}

async function submitOrder(e) {
  e.preventDefault();
  const btn = document.getElementById("submitBtn");
  btn.disabled = true;
  btn.textContent = "Gönderiliyor...";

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
      headers: {
        "Content-Type": "application/json",
        Accept: "application/json",
      },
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

    if (!res.ok) {
      throw new Error(`HTTP ${res.status}`);
    }

    const colorText = isDuo ? `${payload.color1} + ${payload.color2}` : payload.color1;
    document.getElementById("successSummary").textContent =
      `${payload.name}, ${payload.plan} (${colorText}) ön siparişin kaydedildi. Kargoya hazır olduğunda ${payload.contact} üzerinden sana ulaşacağız.`;

    document.getElementById("orderFormWrap").classList.add("hidden");
    document.getElementById("orderSuccessWrap").classList.remove("hidden");
    document.getElementById("orderForm").reset();
  } catch (err) {
    alert("Kayıt gönderilirken bir hata oldu, lütfen tekrar dene.");
  } finally {
    btn.disabled = false;
    btn.textContent = "Ön Sipariş Ayırt";
  }
}

document.addEventListener("DOMContentLoaded", () => {
  initSwatches();
  renderDemoPhone();
  document.getElementById("orderModal").addEventListener("click", (e) => {
    if (e.target.id === "orderModal") closeOrderModal();
  });
});
