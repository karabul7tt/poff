# poff — İlk Parti (20 Adet) Alışveriş Listesi & Tedarikçi Linkleri

Bu liste, tek parça ve en düşük maliyetli **`hardware/poff-slim.stl`** (50 × 50 × 8.5 mm) modelinin iç yuva ölçülerine göre hazırlanmıştır:
- **NFC yuvası:** `Ø26.5 mm × 1.5 mm` → **Ø25 mm Anti-Metal NFC Etiket**
- **Mıknatıs + ağırlık yuvası:** `36 × 36 mm × 4.6 mm` → **Neodyum disk mıknatıs + Ø30 mm demir pul**
- **Arka taban yuvası:** `45.5 × 45.5 mm × 1.0 mm` → **1 mm kendinden yapışkanlı siyah EVA/silikon ped**

---

## 1. Hemen Sepete Atılacak 6 Parça (20 Adetlik İlk Parti)

| # | Parça | Tam Ölçü / Özellik | 20 Adet İçin Miktar | Tahmini Tutar | Nereden Alınır? |
|---|---|---|---|---|---|
| 1 | **Anti-Metal NFC Etiket** *(KRİTİK)* | **Ø25 mm**, **NTAG213** veya **NTAG215**, **Ferritli / Metal Üstü (Anti-Metal)** | 25 adet *(5 yedek)* | ~550 – 850 TL | [RFIDbazaar](https://www.rfidbazaar.com) • [NFCpazar](https://www.nfcpazar.com) • [Trendyol Arama](https://www.trendyol.com/sr?q=anti+metal+nfc+etiket+25mm) • [Hepsiburada Arama](https://www.hepsiburada.com/ara?q=anti+metal+nfc+etiket+25mm) |
| 2 | **Neodyum Disk Mıknatıs** | **15×2 mm** (veya **20×2 mm** ya da **10×2 mm × 2 adet**), Nikel kaplı (N35/N52) | 20 adet (20×2) veya 40 adet (10×2) | ~350 – 550 TL | [Mıknatıs Market](https://www.miknatismarket.com.tr) • [Mıknatıs AVM](https://www.miknatisavm.com) • [Mıknatıs Shop](https://www.miknatisshop.com) • [Trendyol 15x2](https://www.trendyol.com/sr?q=neodyum+miknatis+15x2+mm) |
| 3 | **3D Baskı Gövde** | `hardware/poff-slim.stl` — **Mat PLA+** (Siyah + Beyaz 10'ar adet başla), 0.16 mm katman, %20 doluluk | 20 adet | ~500 – 750 TL | [TridiPortal (STL Yükle)](https://www.tridiportal.com) • [3dörtgen](https://www.3dortgen.com) • [Yazdır Gelsin](https://www.yazdirgelsin.com) • [3Dhane](https://www.3dhane.net) |
| 4 | **Yapışkanlı Siyah EVA / Silikon Levha** | **1 mm kalınlık**, kendinden yapışkanlı siyah tabaka *(45×45 mm kesilir, 1 tabakadan 25+ adet çıkar)* | 1–2 tabaka | ~100 – 150 TL | [Trendyol 1mm Yapışkanlı EVA](https://www.trendyol.com/sr?q=yapiskanli+1+mm+siyah+eva+sunger) • [Hepsiburada Arama](https://www.hepsiburada.com/ara?q=kendinden+yapiskanli+siyah+eva+levha+1mm) |
| 5 | **Geniş Çelik/Demir Pul (Ağırlık İçin)** | **M10** veya **M12** geniş pul (**Ø30 mm × 2 mm**) | 20 adet | ~50 – 80 TL | Mahalle nalburu veya [Trendyol M10 Geniş Pul](https://www.trendyol.com/sr?q=m10+genis+celik+pul) |
| 6 | **Yapıştırıcı + Mini Kraft Kutu** | **B7000** veya hızlı yapıştırıcı + **7×7×3 cm** (veya 7×7×4 cm) kare kraft kutu | 1 tüp + 20 kutu | ~250 – 350 TL | [Trendyol B7000](https://www.trendyol.com/sr?q=b7000+yapistirici) • [Trendyol 7x7 Kraft Kutu](https://www.trendyol.com/sr?q=7x7+kraft+kutu) |

### Toplam İlk Parti (20 Adet) Maliyet & Kâr Özeti
- **Toplam Malzeme + Baskı + Kutu:** **~1.800 – 2.730 TL** *(Adet başı **~90 – 135 TL**)*
- **20 Adet Satış Cirosu (499 TL × 20):** **9.980 TL**
- **Kargo + Paketleme sonrası tahmini net kâr:** **~5.500 – 6.500 TL** *(İlk parti kendi reklam bütçesini + 100'lük ikinci partiyi rahatlıkla finanse eder!)*

---

## 2. Alırken Dikkat Etmen Gereken 3 Kritik Detay
1. **NFC Etikette "Anti-Metal / Metal Üstü / Ferritli" Şartı:**
   - Şeffaf/düz 0.12$'lık etiketler mıknatıs ve buzdolabı üzerinde **ASLA OKUMAZ**.
   - **NTAG213** (144 bayt) veya **NTAG215** (504 bayt) ikisi de `poff` için %100 çalışır (bizim şifreli NFC linkimiz sadece ~38 bayt). Türkiye'de **25 mm Anti-Metal NTAG213** çok daha kolay ve ucuz bulunur — `rfidbazaar.com` ve `nfcpazar.com` sitelerinde doğrudan var.
2. **3D Baskı Sipariş Notu (Kopyala-Yapıştır):**
   > *"Merhaba, ekteki `poff-slim.stl` dosyasından ilk etapta 10 adet Mat Siyah, 10 adet Mat Beyaz (toplam 20 adet) fiyat teklifi rica ediyorum. Malzeme: Mat PLA veya Mat PETG, katman yüksekliği 0.16 mm, doluluk %20, ön yüzey ('poff' yazısı olan yüz) pürüzsüz tabladan/üstten temiz çıkmalı. Adetli devamı gelecek."*
3. **15 Saniyelik Montaj Sırası (Malzemeler Gelince):**
   1. En dip `Ø26.5 mm` yuvaya **Anti-Metal NFC** etiketi yapıştır.
   2. Orta yuvaya 1 damla yapıştırıcı ile **Ø30 mm demir pul + neodyum mıknatısı** oturt.
   3. Arkasına **45×45 mm** kestiğin **1 mm siyah yapışkanlı EVA/silikon pedi** yapıştırıp kapat.
   4. `poff` iOS uygulamasında **Ayarlar → Üretici Modu**ndan iPhone'u üstüne dokundurup `POFF-0001` kodunu 1 saniyede yaz — satışa hazır!
