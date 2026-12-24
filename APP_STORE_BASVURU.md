# poff — Apple Developer & App Store Başvuru Rehberi

## 1. Hemen Bugün Yap: Family Controls (Distribution) Başvurusu
Apple, `FamilyControls` (Ekran Süresi API) kullanan uygulamaların App Store’da yayınlanması için tek seferlik onay ister (geliştirme / kendi iPhone’unda kabloyla test hemen çalışır, ama App Store onayı 1–3 hafta sürdüğü için **bugün gönder**).

**Resmi Apple Başvuru Formu:**
`https://developer.apple.com/contact/request/family-controls-distribution/`

### Forma Kopyala-Yapıştır Yapacağın Bilgiler
* **App Name:** `poff`
* **Bundle ID:** `tr.com.poff.app` *(ve Shield Extension için ikinci Bundle ID sorarsa: `tr.com.poff.app.shield-configuration`)*
* **Target Mode:** `Individual` (Self-control / Digital Wellbeing)
* **Support URL:** `https://poff.com.tr/destek`
* **Privacy Policy URL:** `https://poff.com.tr/gizlilik`

**How does your app use Family Controls? (İngilizce kopyala-yapıştır):**
> poff is a personal digital wellbeing and focus companion app designed to help adults and students reduce distracting smartphone habits using physical friction. Users authorize Screen Time individually (`AuthorizationCenter.shared.requestAuthorization(for: .individual)`) and select the specific apps, categories, or web domains they wish to temporarily shield via Apple's native `FamilyActivityPicker`.
>
> To activate or deactivate a focus session, users physically tap their iPhone to their paired passive NFC poff block (verified cryptographically via `CoreNFC`). While a session is active, `ManagedSettingsStore` shields the user-selected tokens, displays a custom branded shield via our `ShieldConfigurationExtension`, and optionally enables `denyAppRemoval` (Strict Mode) per user preference. Five emergency unlocks are always provided in-app so users can never be permanently locked out if they misplace their physical device.
>
> All app selections and session data remain strictly on-device using Apple's privacy-preserving opaque tokens; no installed-app list or personal usage data is ever collected or transmitted to any server.

---

## 2. Kendi iPhone’unda Kablo ile Hemen Test Etme (5 Dakika)
1. Masaüstündeki `poff/ios/poff.xcodeproj` dosyasını Xcode’da aç.
2. Soldan **poff** projesine tıkla → **Targets** altında **HER İKİ hedef** (`poff` ve `PoffShieldConfiguration`) için **Signing & Capabilities** sekmesinden kendi **Apple Developer Team** hesabını seç.
3. Üstten kendi kabloyla bağlı iPhone’unu seçip **Run (`⌘R`)** tuşuna bas.
4. *(İsteğe bağlı — Universal Link)* Apple Developer hesabındaki **Team ID**’ni (10 haneli kod) `web/.well-known/apple-app-site-association` dosyasındaki `TEAMID` yerine yazıp pushlarsan, uygulama kapalıyken bile iPhone’u bloğa yaklaştırdığında otomatik açılır.

---

## 3. App Store Connect Bilgileri (Yayına Gönderirken)
* **Privacy Policy URL:** `https://poff.com.tr/gizlilik`
* **Support URL:** `https://poff.com.tr/destek`
* **Marketing URL:** `https://poff.com.tr`
* **App Store Review Notes (İnceleme Ekibi Notu):**
> poff pairs with a passive NFC focus block sold at https://poff.com.tr. Users authorize Screen Time in Individual mode, pick distracting apps via FamilyActivityPicker, and tap their physical poff block to shield/unshield those apps. A short demonstration video showing physical NFC tapping and system app shielding on a real iPhone is attached for App Review.
