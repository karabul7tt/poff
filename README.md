# Blok — Minimal NFC Fiziksel Odak Bloğu (Donanım + iOS)

Telefonu fiziksel bir kare bloğa dokundurunca seçtiğin dikkat dağıtıcı uygulamaları (Instagram, TikTok, X, YouTube vb.) sistem düzeyinde kilitleyen, tekrar dokundurmadan kilidi açtırmayan minimal odak sistemi.

## Proje Yapısı

```
blok/
├── hardware/
│   ├── blok-body.stl            # Ana gövde (50 × 50 × 15 mm, üstü tam düz, desteksiz baskı)
│   ├── blok-backplate.stl       # Arka kapak (44.5 × 44.5 × 1.6 mm, 0.25 mm tolerans)
│   ├── blok-preview.png         # 6 renk (Beyaz/Siyah/Kırmızı/Pembe/Yeşil/Lacivert) & kesit önizlemesi
│   ├── generate_blok_stl.py     # Parametrik 3D model üretim scripti
│   └── URETIM_REHBERI.md        # BOM (Anti-Metal NTAG215, 38x38 çelik ağırlık, N52 mıknatıs, silikon ped)
├── web/
│   ├── index.html               # 6 renkli etkileşimli ön sipariş & talep testi web sitesi (499 / 899 TL)
│   ├── styles.css
│   └── app.js                   # Tek satırdan marka adı (BRAND_NAME) + Formspree entegrasyonu
└── ios/
    ├── Blok.xcodeproj           # Xcode'da açıp hemen çalıştırılabilir iOS projesi
    └── Blok/
        ├── BlokApp.swift
        ├── ContentView.swift
        ├── Models/BlokModels.swift
        ├── Services/
        │   ├── BlokCrypto.swift         # HMAC-SHA256 NFC imza doğrulama
        │   ├── NFCManager.swift         # CoreNFC okuma + Üretici Modu çip kodlama
        │   └── ScreenTimeManager.swift  # Apple FamilyControls + ManagedSettings kilit motoru
        ├── Store/BlokStore.swift
        └── Views/
            ├── Components/BlokHardwareView.swift
            ├── HomeView.swift
            ├── ModesView.swift
            ├── StatsView.swift
            └── SettingsView.swift
```

## Hızlı Başlangıç

### 1. 3D Baskı & Donanım
1. `hardware/blok-body.stl` ve `hardware/blok-backplate.stl` dosyalarını 3D baskı atölyesine (SLA mat reçine veya mat PLA) gönder.
2. **Ø25 mm Anti-Metal NTAG215** NFC etiketi + **4× Ø8×3 mm N52 neodyum mıknatıs** temin et.
3. Detaylar için `hardware/URETIM_REHBERI.md` dosyasına bak.

### 2. iOS Uygulamasını Xcode'da Çalıştırma
1. `ios/Blok.xcodeproj` dosyasını Xcode'da aç.
2. **Simülatörde hemen test:** Hedef olarak herhangi bir iPhone Simülatör seçip **Run (`⌘R`)** tuşuna bas. Simülatörde bloğa veya butona dokunarak kilitleme/açma, modlar, renk değiştirme ve 3 saniyelik acil kilit açma akışlarını test edebilirsin.
3. **Fiziksel iPhone'da NFC + Gerçek Uygulama Kilidi:**
   * Xcode → `Blok` target → **Signing & Capabilities** sekmesinden kendi **Apple Developer Team** hesabını seç ve Bundle Identifier'ı kendine göre güncelle (ör. `com.seninadin.blok`).
   * Apple Developer Portal üzerinden `Family Controls (Distribution)` / individual izin başvurusunu yap.
   * Uygulama içinden **Cihaz → NFC Çip Kodlayıcı (Üretici Modu)** ekranıyla boş NTAG215 çiplerini doğrudan kendi iPhone'unla imzalayıp kodlayabilirsin.
