# Blok — Donanım Üretim & Tedarik Rehberi (v2 — 50 × 50 × 15 mm)

## 1. Teknik Özellikler (Orijinal Brick Ölçüleri)
| Özellik | Değer |
| :--- | :--- |
| **Dış Ölçüler** | **50.0 × 50.0 × 15.0 mm** |
| **Hedef Ağırlık** | **~85 – 95 gram** (çelik ağırlık plakası + 4 neodyum mıknatıs) |
| **Üst Yüzey** | **%100 düz pürüzsüz** (sonradan UV baskı / ikon / özel seri eklemeye hazır) |
| **NFC Üst Duvar Kalınlığı** | 1.4 mm (iPhone NFC anteni anında okur) |
| **6 Ana Renk** | Beyaz, Siyah, Kırmızı, Pembe, Yeşil, Lacivert |

---

## 2. Malzeme Listesi (BOM — 1 Adet Ürün)

1. **Gövde + Arka Kapak:**
   * `blok-body.stl` (50 × 50 × 15 mm ana gövde)
   * `blok-backplate.stl` (44.5 × 44.5 × 1.6 mm arka kapak)
2. **Anti-Metal NFC Çip (1 adet):**
   * **Ø25 mm Anti-Metal (On-Metal / Ferrit Katmanlı) NTAG215** yuvarlak etiket.
   * *Kritik:* Çelik plaka ve mıknatısların üzerinde sorunsuz çalışması için mutlaka ferrit katmanlı anti-metal versiyon alın.
3. **Çelik Ağırlık Plakası (1 adet):**
   * **38 × 38 × 6 mm** (veya 5 mm) lazer kesim DKP sac / çelik kare plaka (~57–68 gram).
   * Herhangi bir sanayi lazer kesim atölyesinde 200'lü partide tanesi çok ucuza çıkar.
4. **Mıknatıs (4 adet):**
   * **Ø8 × 3 mm N52 Neodyum Mıknatıs** (çelik plakanın 4 köşesine kendiliğinden yapışır).
5. **Kaydırmaz Alt Silikon / EVA Ped (1 adet):**
   * **44 × 44 × 1.0 mm** yapışkanlı mat siyah/şeffaf silikon veya ince EVA ped.
   * Arka kapak `0.4 mm` gömülü oturduğu için bu ped hem kapak çizgisini tamamen gizler hem masada kaymayı/buzdolabını çizmeyi önler.

---

## 3. 3D Baskı Ayarları (İlk 50–200 Adet)
* **Malzeme:** Mat PLA veya Mat PETG (Porima Matte / Bambu Matte / eSUN Matte — 6 rengin tamamı boyasız doğrudan renkte basılır).
* **Yönlendirme:** `blok-body.stl` üst yüzeyi (düz yüzü) **düz (smooth) PEI baskı tablasına** bakacak şekilde yatırılır — **0 destek (Zero Supports)**.
* **Katman Yüksekliği:** 0.12 mm veya 0.16 mm.
* **Duvar (Wall loops):** 3–4 duvar, **Doluluk:** %25–%35 (ağırlığı çelik plaka verdiği için fazla filament harcamaya gerek yok).

---

## 4. Montaj Sırası (60 Saniye)
1. **NFC Kodlama:** Blok iOS uygulamasındaki **Cihaz → NFC Çip Kodlayıcı (Üretici Modu)** ekranından boş NTAG215 çipe imzalı seri numarasını yaz ve test et.
2. **NFC Yerleştirme:** Çipi merkezdeki Ø26.5 mm yuvanın en dip tavanına (üst duvara) yapıştır.
3. **Ağırlık Plakası:** İnce 1 mm çift taraflı bant/EVA ile `38 × 38 × 6 mm` çelik plakayı oturt (ses/tıkırtı yapmaz).
4. **Mıknatıslar:** 4 adet Ø8×3 mm N52 mıknatısı çelik plakanın 4 köşesine (aynı kutuplar dışa bakacak şekilde) yerleştir + birer damla yapıştırıcı.
5. **Kapatma & Kaydırmaz Ped:** `blok-backplate.stl` kapağını kenarından yapıştırıp kapat, üstüne `44 × 44 × 1 mm` kaydırmaz silikon pedi yapıştır.

---

## 5. İleride Üst Yüzeye Baskı (Şekiller / Özel Seriler)
Üst yüzey tamamen düz olduğu için Türkiye'de herhangi bir reklam/promosyon atölyesindeki **Flatbed UV Baskı** makinesiyle sıfır kalıp maliyetiyle tek tek veya seri halinde logo, sembol, desen basılabilir.
