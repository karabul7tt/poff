// ---------------------------------------------------------------------------
// poff — Temiz Stüdyo + NFC Sinyal Dalgaları + 6 gerçek renk & 2'li model önizleme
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

let orderColor1 = COLORS[0];
let orderColor2 = COLORS[1];
let activeOrderPlan = "single";
let activeUseCase = 0;
let lastFocusedBeforeModal = null;

function initHeroMotion() {
  const stage = document.getElementById("heroStage");
  if (!stage) return;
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
