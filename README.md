# poff — Dokun. Zamanını Geri Al.

Fiziksel NFC odak bloğu (**50 × 50 × 15 mm**, ~90g), native **iOS (`poff.xcodeproj`)** uygulaması, **`poff.com.tr`** web sitesi ve Instagram lansman kiti.

## Klasör Yapısı

```
poff/
├── ios/
│   ├── poff.xcodeproj           # Xcode'da açıp hemen çalıştırılabilir iOS uygulaması (tr.com.poff.app)
│   └── poff/                    # SwiftUI ekranlar, FamilyControls/ScreenTime kilidi, CoreNFC + Üretici Modu
├── web/
│   ├── index.html               # poff.com.tr canlı web sitesi (Vercel otomatik deploy)
│   ├── styles.css
│   ├── app.js
│   └── assets/                  # Ürün fotoğrafları, favicon, logolar
├── hardware/
│   ├── poff-body.stl            # 50 × 50 × 15 mm ana gövde (ön yüz oyma poff + 4 köşe kanalı)
│   ├── poff-backplate.stl       # 44.5 × 44.5 × 1.6 mm arka kapak (arka yüz oyma poff)
│   ├── generate_poff_stl.py     # Parametrik 3D STL üretim scripti
│   └── URETIM_REHBERI.md        # Malzeme listesi, baskı ayarları ve montaj
└── instagram/
    ├── pp-*.png                 # 1080×1080 profil fotoğrafları
    ├── post-01..04.jpg          # 1080×1350 4:5 gönderiler
    ├── story-01-lansman.jpg     # 1080×1920 lansman story
    └── INSTA_KURULUM.md         # Bio ve gönderi metinleri
```

## Xcode'da Çalıştırma
1. `ios/poff.xcodeproj` dosyasını Xcode'da aç.
2. Simülatörde hemen test etmek için herhangi bir iPhone seçip **Run (`⌘R`)** tuşuna bas.
3. Gerçek iPhone'da NFC + Ekran Süresi testi için **Signing & Capabilities** bölümünden kendi Apple Developer hesabını seç.
