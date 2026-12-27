// ---------------------------------------------------------------------------
// poff — Apple Store Tarzı Ürün Sayfası & Görsel Ön Sipariş
// ---------------------------------------------------------------------------
const BRAND_NAME = "poff";
const WAITLIST_EMAIL_ENDPOINT = "https://formsubmit.co/ajax/mehmetkarabul7tt@gmail.com";

const COLORS = [
  { id: "black", name: "Siyah",    bg: "#1A1B1F", img: "assets/colors/black.jpg", appImg: "assets/app/app-black.jpg", glow: "rgba(37, 99, 235, 0.34)" },
  { id: "white", name: "Beyaz",    bg: "#F3F3F0", img: "assets/colors/white.jpg", appImg: "assets/app/app-white.jpg", glow: "rgba(255, 255, 255, 0.18)" },
  { id: "red",   name: "Kırmızı",  bg: "#C93338", img: "assets/colors/red.jpg",   appImg: "assets/app/app-red.jpg",   glow: "rgba(239, 68, 68, 0.34)" },
  { id: "pink",  name: "Pembe",    bg: "#E99AB5", img: "assets/colors/pink.jpg",  appImg: "assets/app/app-pink.jpg",  glow: "rgba(236, 72, 153, 0.32)" },
  { id: "green", name: "Yeşil",    bg: "#2D6A4F", img: "assets/colors/green.jpg", appImg: "assets/app/app-green.jpg", glow: "rgba(34, 197, 94, 0.32)" },
  { id: "navy",  name: "Lacivert", bg: "#1D3154", img: "assets/colors/navy.jpg",  appImg: "assets/app/app-navy.jpg",  glow: "rgba(59, 130, 246, 0.38)" },
];

let orderColor1 = COLORS[0];
let orderColor2 = COLORS[1];
let activeOrderPlan = "single";

function initStorefront() {
  // 1) Hero renk seçici
  const heroSwatches = document.getElementById("heroSwatches");
  COLORS.forEach((c, idx) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "hero-swatch" + (idx === 0 ? " active" : "");
    btn.style.background = c.bg;
    btn.title = c.name;
    btn.setAttribute("aria-label", c.name);
    btn.onclick = () => selectHeroColor(c, true);
    heroSwatches.appendChild(btn);
  });

  // 2) Hero galeri thumbnail tıklamaları
  document.querySelectorAll("#heroThumbs .thumb").forEach((thumb) => {
    thumb.addEventListener("click", () => {
      swapHeroImage(thumb.dataset.src);
      document.querySelectorAll("#heroThumbs .thumb").forEach((t) => t.classList.remove("active"));
      thumb.classList.add("active");
    });
  });

  // 3) Bento iOS Uygulama 6-renk noktaları
  const bentoDots = document.getElementById("bentoAppDots");
  COLORS.forEach((c, idx) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "bento-dot" + (idx === 0 ? " active" : "");
    btn.style.background = c.bg;
    btn.title = c.name;
    btn.setAttribute("aria-label", `${c.name} teması`);
    btn.onclick = () => applyBentoAppTheme(c);
    bentoDots.appendChild(btn);
  });

  // 4) Modal renk seçicileri
  renderModalSwatches("modalSwatches1", 1);
  renderModalSwatches("modalSwatches2", 2);
  updateOrderPreview();
  updateStickyBar();
}

function swapHeroImage(src) {
  const img = document.getElementById("heroMainImg");
  if (!img) return;
  img.classList.add("fading");
  setTimeout(() => {
    img.src = src;
    img.classList.remove("fading");
  }, 100);
}

function selectHeroColor(color, showColorPhoto = false) {
  orderColor1 = color;
  document.getElementById("heroColorLabel").textContent = color.name;

  document.querySelectorAll(".hero-swatch").forEach((el, idx) => {
    el.classList.toggle("active", COLORS[idx].id === color.id);
  });

  if (showColorPhoto) {
    swapHeroImage(color.img);
    document.querySelectorAll("#heroThumbs .thumb").forEach((t) => t.classList.remove("active"));
  }

  applyBentoAppTheme(color);
  renderModalSwatches("modalSwatches1", 1);
  updateOrderPreview();
  updateStickyBar();
}

function applyBentoAppTheme(color) {
  const img = document.getElementById("bentoAppImg");
  const glow = document.getElementById("bentoAppGlow");
  if (img) {
    img.classList.add("fading");
    setTimeout(() => {
      img.src = color.appImg;
      img.alt = `poff iOS uygulaması — ${color.name}`;
      img.classList.remove("fading");
    }, 100);
  }
  if (glow) {
    glow.style.background = `radial-gradient(circle at 50% 72%, ${color.glow}, transparent 65%)`;
  }
  document.querySelectorAll(".bento-dot").forEach((el, idx) => {
    el.classList.toggle("active", COLORS[idx].id === color.id);
  });
}

function setHeroPlan(plan) {
  activeOrderPlan = plan;
  const isDuo = plan === "duo";
  document.getElementById("heroQty1").classList.toggle("active", !isDuo);
  document.getElementById("heroQty2").classList.toggle("active", isDuo);
  document.getElementById("heroPrice").textContent = isDuo ? "899 TL" : "499 TL";
  document.getElementById("heroPriceNote").textContent = isDuo
    ? "2 adet • Tanesi 449 TL"
    : "Tek seferlik • Abonelik yok";
  setOrderPlan(plan);
  updateStickyBar();
}

function updateStickyBar() {
  const isDuo = activeOrderPlan === "duo";
  const t = document.getElementById("stickyTitle");
  const p = document.getElementById("stickyPrice");
  if (t) t.textContent = isDuo ? `2× poff (${orderColor1.name} + ${orderColor2.name})` : `poff • ${orderColor1.name}`;
  if (p) p.textContent = isDuo ? "899 TL" : "499 TL";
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
    document.getElementById("heroColorLabel").textContent = color.name;
    document.querySelectorAll(".hero-swatch").forEach((el, idx) => {
      el.classList.toggle("active", COLORS[idx].id === color.id);
    });
  } else {
    orderColor2 = color;
    renderModalSwatches("modalSwatches2", 2);
    animatePreviewCard("previewCard2");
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
  if (plan) setOrderPlan(plan);
  else setOrderPlan(activeOrderPlan);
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
  updateStickyBar();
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
    alert("Kayıt gönderilirken bir hata oldu, lütfen tekrar dene.");
  } finally {
    btn.disabled = false;
    btn.textContent = "Ön Sipariş Ayırt";
  }
}

function initStickyMobileBar() {
  const stickyBar = document.getElementById("mobileStickyBar");
  const hero = document.getElementById("heroSection");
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
});
