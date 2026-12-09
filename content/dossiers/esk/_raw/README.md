# Et ve Süt Kurumu — Kurum Dosyası Sayı 08 · araştırma günlüğü

Rotasyon §8.13 sıra 8. Kullanıcı 8 Aralık 2026: *"kurum dosyalarından
Türkşeker'den sonra sıradaki kurum Et ve Süt kurumu. bu kurum ile alakalı
dosya hazırlığımıza başlayalım."*

- **Slug** `esk` — dizinin kısaltma geleneği (`tmo`, `dsi`, `tigem`, `tagem`).
- **Küme: Üretim.** Palet bir sayı önceden kararlaştırıldı; TİGEM'in tasarım
  dosyası ESK'yi adıyla anıyor ("üçü de devletin kendi tesisinde üretim yapan
  KİT'i"). Kağıt vurgusu `#1F5626`, kapak vurgusu `#4CC756`. Yeni palet
  üretilmeyecek.
- **Pencere:** Türkşeker'in bitişi `2026-12-09T21:00Z` (10 Aralık 00:00 TR).
  Bayrak elden ele: ESK aynı anda başlar, 14 gün sürer.
- **"Yakında" kartı zaten ESK'de.** `dossier_takvim` id 15, `tur='kurum'`,
  `ad_tr` "Et ve Süt Kurumu", `ad_en` "Meat and Dairy Board", teaser boş.
  Türkşeker'in devir göçü yazmıştı. ESK'nin devri kartı 9. sıraya
  (TZOB / Ziraat Odaları) devretmek zorunda.

---

## Tur 1 — KAYNAK ERİŞİM HARİTASI

`erisim_haritasi.py` → `erisim.json`. **32 hedefin 29'u açık.** Betik
Türkşeker'den devralındı (son adres sınaması dahil); yalnız hedef listesi ve
User-Agent değişti — UA artık nötr, proje adını da taşımıyor.

| kapalı | teşhis |
|---|---|
| FAOSTAT API | 401 — anahtar istiyor |
| AB tarım sitesi (kamu müdahale alımı) | 429 — istek sınırı, geçici |
| SALT Araştırma | 403 — Cloudflare; tarayıcıdan açılıyor (aşağıda) |

`mevzuat.gov.tr` bu ağdan **açık** — TMO dosyasında (§8.7) çekilemiyordu.

### KURUMUN KENDİ BELGELERİ — dizide en geniş seri

| belge | yıl | not |
|---|---|---|
| Faaliyet raporu | **2009–2025, 17 yıl kesintisiz** | hepsi metin PDF, `pypdf` okuyor |
| Sektör değerlendirme raporu | 2013–2023, 11 yıl | hepsi metin PDF |
| Stratejik plan | 2024–2028 | 140 sayfa |
| Ana statü | `mevzuat.gov.tr` 7.5.20070 | 7 sayfa |

Metinler `kaynak_dosyalari/*.txt` (`pdf_metin.py`). Görüntü olan belge yok;
en düşük oran 2023 FR'de 74/99 metinli sayfa (tablolar görsel).

Site sayfaları da kaydedildi (`kaynak_dosyalari/esk_*.html`): tarihçe,
genel müdürler, kombinalar, raporlar, stratejik plan, fiyat listeleri,
SSS, 74. yıl ve kurbanlık haberleri.

---

## Kurumun kendi anlatısı — birincil kaynaktan

### Kuruluş · 1952
Sitedeki tarihçeden (`esk_tarihce_genel.html`):

> "Et ve Balık Kurumu 3780 sayılı Milli Korunma Kanunu'nun 6. maddesi
> uyarınca, 28/08/1952 tarih ve 3/15557 sayılı Bakanlar Kurulu Kararı ile
> onaylanan, K/871 sayılı Koordinasyon Kurulu Kararı üzerine, 01/10/1952
> tarihinde 'Et ve Balık Kurumu' unvanı ile Ticaret Bakanlığına bağlı 40
> milyon TL sermayeli bir İktisadi Devlet Kuruluşu olarak kurulmuştur."

2009 FR (s. 3) ekliyor: **01.01.1953'te faaliyete geçti.** İlk kombina
**1953 Erzurum**; ardından 1955 Ankara, 1956 Konya ve Zeytinburnu.

İşyeri sayısı **35'e** çıktı. İki rapor sayımı farklı kuruyor ama aynı
yere varıyor: 2009 FR "dört kombina + 25", 2025 FR "Erzurum + 28" — ikisi
de **29 et kombinası** + 2 tavuk kombinası + 2 et işleme ünitesi + 1 balık
mamulleri fabrikası + 1 soğuk hava deposu.

### Kurumun kendi ölçüsü — kuruluş dönemi
2009 FR, giriş:

> "Kurumun kurulduğu yıllarda büyükbaş hayvanlarda karkas ortalaması 80 kg
> olup besicilik sadece yaz aylarında yaylaya dayalı olarak yapılmakta …
> Kurumun uyguladığı politikalar sayesinde besicilik; yılın 12 ayına
> yayılmıştır … büyükbaş gövde karkas ortalamasının 200 kg'ın üzerine
> çıkması sağlanmıştır."

Bu, kurumun beyanı. TÜİK/FAO karkas serisiyle sınanacak (tur 3).

### Özelleştirme · 1992–2005
- BKK 20.05.1992, **92/3088** → özelleştirme kapsamı
- YPK 22.01.1993, **93/2** → "Et ve Balık Ürünleri A.Ş."; ana sözleşmesi
  TTSG 19.02.1993, sayı 3225
- **13 yıl** kapsamda kaldı: **19 işletme satıldı, 5'i resmî kurumlara
  devredildi, 3'ü kapatıldı** (2009 FR ve 2025 FR aynı)
- ÖYK 26.08.2005, **2005/104** → kapsamdan çıkarıldı, eski statüsüne iade.
  2009 FR: **"7 adet işletmesi ile"**. RG 06.10.2005, 25958 → Tarım ve
  Köyişleri Bakanlığı ile ilişkilendirildi.

**ŞERH — sitedeki tarihçe "20 işletme satıldı" diyor.** Kurumun iki
faaliyet raporu (2009 ve 2025) 19 diyor. Metne raporların sayısı girer;
çelişki burada kalır (§8.2).

Özelleştirme döneminin ayrıntısı 2009 FR'de, ÖİB karar numaralarıyla:
**Fatsa Balık Mamulleri İşletmesi** ÖYK 28.02.2001, 2001/22 ile bedelsiz
Hazine'ye devredildi, 19 Mayıs Üniversitesi'ne tahsis edilmek üzere.
Haydarpaşa ve Zeytinburnu kombinaları ÖYK 24.04.2003, 2003/15 ile
kapatıldı. Eskişehir, Gaziantep, Sivas satışları ÖİB 04.02.2000, 2000/5.
Tam liste tur 2'de çıkarılacak.

### Adındaki balık süte döndü · 2013
BKK **2013/4553**, RG 27.04.2013, 28630 → "Et ve Süt Kurumu Genel
Müdürlüğü"; 2025 FR: "faaliyet konularına süt ilave edilmiştir". Yeni ana
statü YPK 26.08.2014, 2014/T-14; RG 25.09.2014, 29130.

### Yeniden büyüme · 2006–2024
2025 FR tarihçesinden: Ağrı (2006 devir, 2007 açılış — sitedeki tarihçe:
"daha önce Kuruma bağlı iken özelleştirilen"), Yozgat (2011, belediyeden),
İstanbul Depo (2011; 2020'de İstanbul Et İşletme), Denizli (2011 devir,
2014 açılış), Erzincan Tavuk (2012 devir, 2016 açılış), Sivas (2015 devir,
2017), yeni Erzurum (2010'da arsa takası, 2017), yeni Van (2019), Trabzon ve
Yozgat Süt (2022), Yozgat birleşmesi (20.08.2024, YK kararı 45).

**Bugün 14 işyeri.** 2025 FR Tablo 2 notu: *"Makamın 26.12.2025 tarihli
Olurları gereği, Sakarya Et Kombinasının faaliyetlerine deprem riski
nedeniyle ara verilmiştir."*

### Bugün ne yapıyor · 2025 FR
| | 2025 |
|---|---|
| hammadde ve malzeme alımı | 58,84 milyar ₺ — **dış alım 50,02 milyar** |
| satış | 71,53 milyar ₺ — canlı sığır 30,72 milyar |
| işletme faaliyet kârı | 8,49 milyar ₺ |
| sermaye | 4,385 milyar ₺ (ödenen 2,785) — tamamı devletin |
| besilik sığır ithalatı | **425.751 baş** — besici/üreticiye |
| kesimlik sığır ithalatı | 130.884 baş, Güney Amerika |
| damızlık sığır ithalatı | 22.758 baş — 20.772 TİGEM, 1.985 TÜKETBİR |
| et ithalatı | 7.144 t kemiksiz + 49.978 t çeyrek karkas, Avrupa ve Ukrayna |
| süt regülasyonu | 34.926 t yağsız süt tozu, 3.674 t krema, 4.370 t tereyağı |
| çiğ süt (Yozgat) | 11.408.751 litre, 13 tedarikçi |

**ŞERH — damızlık toplamı:** 20.772 + 1.985 = 22.757; rapor 22.758 yazıyor.
Aynı raporun 33. sayfası TİGEM'e "30.712 adet" teslimden söz ediyor (teslim
ile ithalat ayrı kalemler olabilir). İkisi de tur 2'de çözülecek; metne
çözülmeden girmez.

**Çiftçi bu kurumla nerede karşılaşıyor** (§8.9 kategori 3) — kaynakta
yazılı olanlar:
- İthal besilik dana: *"işletme kapasiteleri ile ters orantılı olarak
  üreticilerimize verilmektedir"* (2025 FR s. 36). Sitede "sözleşmeye
  davet listeleri" yayımlanıyor.
- Kurbanlık: bayramda satılamayan hayvanı kurum alıyor — 28 Mayıs–7 Haziran
  2026, TÜRKVET kontrolüyle (`esk_haber_kurbanlik.html`).
- Süt: birlik ve kooperatiflerle sözleşmeli regülasyon, 2016'dan beri;
  2025'te RG 22.02.2025, 32821 sayılı tebliğle görev ESK'ye verildi.
- Karkas geri alım fiyat listesi, satış mağazaları.

**Dizinin kendi içine bağı** (§8.9 kategori 5): ESK 2025'te TİGEM'e 20.772
baş damızlık sığır ithal etti — Sayı 06. Sitedeki tarihçe ayrıca kurumu
**Süt Endüstrisi Kurumu** ile birlikte anıyor — rotasyonun 20. sırası (SEK,
kapanmış kurum).

---

## GÖRSEL — ölçüldü

| kaynak | sonuç |
|---|---|
| Wikimedia Commons | `"Et ve Balık Kurumu"` **0**, `"Et ve Süt Kurumu"` **0**, `"Et ve Balık"` 0 |
| SALT Araştırma | `"Et ve Balık Kurumu"` **0**, `"Et ve Süt"` 0, `"Et Kombinası"` 1 (bir mimarın proje listesi) |
| esk.gov.tr | 14 kombina sayfası, haber arşivi — **izin sorusu kullanıcıda** |

**Türkçe tuzağı dördüncü kez:** Commons'ta tırnaksız `Et Kombinası`
111.141 sonuç veriyor, ilk on ikisi doğum kontrol hapı —
"kombina" ≈ *combined (oral contraceptive)*.

SALT'ta teğet kayıtlar: "Zile Kaymakamı en iyi besi hayvanı yarışmasında
hakemlik yaparken", "Bursa Süt Tozu Fabrikası", "Akhisar pazar yeri ve
mezbaha", "Nazilli Belediye Mezbahası İnşaat Projesi". Kurumun kendisine ait
değil; galeriye girerse altyazısı bunu söyler.

---

## EKSEN SORUSU

Kurumun kendi belgelerinden dört aday çıktı. Kullanıcıya soruldu
(8 Aralık 2026).

### KULLANICI KARARLARI — 8 Aralık 2026

| soru | karar |
|---|---|
| eksen | **Piyasanın iki kapısı** — merkezde bugünkü rol: arz fazlasında çiftçiden alır (kurbanlık, süt), arz açığında ithal eder. Tarih kısa tutulur. |
| hacim | **Ağır** — 13+ bölüm, tam `data.json` + `_raw`, galeri |
| görsel | **esk.gov.tr, tam künyeyle** — kombina fotoğrafları ve haber arşivi; protokol kareleri elenir |

Önerim "satılığa çıkıp dönen kurum"du; kullanıcı bugünkü rolü seçti.
Özelleştirme dönemi metinde kalır ama omurga değil, iki kapının **neden
yeniden açıldığını** anlatan geçiş olur.

**ATIF — iki tur okumayla netleşti (8 Aralık 2026):** "düzenleyici ve
destekleyici bir rol" ÖYK kararının alıntılanmış metni değil; kararın
GEREKÇESİ olarak kurumun kendi raporunda yazıyor. 2025 FR (s. 3): "Şirketin
yeniden yapılanması, AB normlarına uygun olarak hayvancılık sektöründe
düzenleyici ve destekleyici bir rol üstlenmesi amacıyla, Özelleştirme Yüksek
Kurulunun 26.08.2005 tarih ve 2005/104 sayılı Kararı ile Kurumumuz
özelleştirme kapsam ve programından çıkartılarak eski statüsüne iade
edilmiştir." 2009 FR aynı kararı gerekçesiz anıyor. İfade ayrıca 2010 FR'nin
misyon cümlesinde ve 2014 ana statüsünün 1. maddesinde. Metin bunu "kurumun
faaliyet raporuna göre" diye verir — kararın metniymiş gibi tırnaklamaz.

**ŞERH — 2005'te kaç işletmeyle döndü:** 2009–2012 FR'ler "7 adet işletmesi
ile", 2021 ve 2025 FR'ler "8 kombina ile". 2025 FR'nin fiziki yapı
tablosundaki açılış yılları 2005 öncesi olan ve bugün duran kombinalar
yedi: Adana 1975, Sincan 1973, Bingöl 1988, Diyarbakır 1973, Erzurum 1953,
Sakarya 1978, Van 1980 (Ağrı 1976/2006 — 2006'da İl Özel İdaresinden geri
alındı). Metne sayı GİRMEZ; "elinde kalan kombinalarla" denir.

---

## İKİNCİ KAPI — besilik dana nasıl dağıtılıyor (kurumun duyurularından)

Kaynak: `kaynak_dosyalari/esk_besilik_2027_*.html` (5 Kasım 2026 tarihli üç
duyuru), `esk_besilik_fiyat_listesi.html`, `esk_karkas_geri_alim_fiyat_listesi.html`
(Aralık 2026, geçerlilik 03.12.2026–04.01.2027), davet duyuruları
`esk_davet_2027_*.html`, `esk_duyuru_besilik_2027.html` (17480), form örnekleri
(`esk_besilik_*_Ornegi.txt`).

**Üç sözleşme türü, tek kontenjan.** Kontenjanı Cumhurbaşkanlığı Kararı
tahsis ediyor; başvuruyu HAYGEM'in "2027 Yılı Besilik Sığır İthalatı Başvuru
ve Değerlendirme Talimatı" alıyor, izin listesini HAYGEM yayımlıyor, ESK
davet ediyor ve sözleşmeyi kombina imzalıyor.

| satış şekli | ahır kapasitesi | Aralık 2026 fiyatı (TL/canlı kg + KDV) | geri alım |
|---|---|---|---|
| geri alımsız | 200 baş ve üzeri | 450,00 (161–300 kg) · 415,00 (301–399 kg) | yok |
| geri alımlı (sözleşmeli) | 200 baş ve üzeri, yazılı talep | 365,00 | karkas 605,00 TL/kg |
| geri alımlı (sözleşmeli) | 200 başın altında | 340,00 | karkas 605,00 TL/kg |

Kasım 2026 ilk ilan fiyatları: 445 / 415 · 360 · 335; karkas 600 (01.11.2026).
Güncelleme Yİ-ÜFE aylık değişimiyle; karkas için Yİ-ÜFE × 0,85; negatifse
indirim yok; kur Yİ-ÜFE'yi geçerse Genel Müdürlük takdiriyle daha yüksek.
Hesap: 161–300 kg grubu 300 kg, 301–399 kg grubu 399 kg üzerinden.

**İki kapı tek sözleşmede.** Geri alımlı sözleşmede kurum ithal danayı
besiciye satıyor (ikinci kapı), en az 4 ay (120 gün) beslenen hayvanı
teslimi izleyen **121–270. günler** arasında karkas olarak geri alıyor
(birinci kapı). Karkas en az 280 kg; 260–280 kg cezalı, 260 altı alınmaz.
Kesim randevusu en az 30 gün önce, en geç 240. güne kadar, en fazla 3 parti.
%10'a kadar fire tolere. Karkas bedeli kesim raporu onayı + fatura
sonrası en geç 7 günde. Takvim primi ve il dışı nakliye primi var.
200 altı ahırlarda süreci **TÜKETBİR** koordine ediyor, periyodik kontrol
90 günde bir TÜKETBİR'e; 200 üstünde kontrol ESK'nin kendisi.

**Adımlar (islem_akisi için, duyuru madde numaralarıyla):**
1. Başvuru — il/ilçe tarım müdürlüğü üzerinden HAYGEM talimatına göre (Ek-1
   dilekçe "ET VE SÜT KURUMU GENEL MÜDÜRLÜĞÜNE (HAYVANCILIK GENEL
   MÜDÜRLÜĞÜNE SUNULMAK ÜZERE)").
2. İzin listesi — HAYGEM.
3. Davet — ESK sitesinde "sözleşmeye davet listesi"; duyuru tebliğ hükmünde
   (md. 8.1 / 5.1).
4. Sözleşme — listede yazılı kombinada, bizzat veya noter vekâletiyle
   (md. 8.2). İmzalanmazsa talep iptal.
5. Ödeme — peşin, kombinanın bildirdiği IBAN'a; teminat ayrıca (geri alımlıda
   hayvan başına).
6. Teslim — Türkiye gümrük noktasında tartım, teslim-tesellüm (yediemin)
   tutanağı; nakliye besicide; resmî karantina.
7. Besi — en az 4 ay; hayvan satılamaz, başka işletmeye nakledilemez.
8. Kesim — geri alımlıda ESK'ye 121–270. gün; geri alımsızda en az 4 ay
   sonra Bakanlık onaylı kesimhanede.

Örnek davet: 2027_1 ve 2027_2 listeleri 5 Kasım 2026'da ilan edildi;
sözleşme ve ödeme 6–16 Kasım 2026; "2026 yılı Kasım ayı satış fiyatı".
2027_8/2027_9: sözleşme 4–14 Aralık, ödeme 4–28 Aralık 2026.

Önceki fiyat: 2025 yılı (28 Ocak 2025 duyurusu) **228,00 TL/canlı kg + KDV**
(3 Şubat 2025 ve sonrası sözleşmeler).

Davet listelerinde besici adları maskeli (MUS*********UER). **Yayına kişi
düzeyinde hiçbir şey girmez;** yalnız toplam/il dağılımı kullanılabilir.

## YENİ KAPI — "Bir Sürü Olsun" (Kasım 2026)
ESK duyurusu 17456 + HAYGEM haber 538 ve talimatı (`haygem_bir_suru_olsun_*`).
HAYGEM'in Kırsalda Bereket projesine ek. ESK **gebe etçi ırk düve + damızlık
boğa** temin ediyor; grup = 15 gebe dişi + 1 erkek; kişi başı 1–3 grup.
Başvuru 04–13.11.2026 il/ilçe müdürlüğüne; ahır kapasitesi **en fazla 200
baş**, işletme en az 1 yıldır kendi adına TÜRKVET'te; hayvan başına 3.000 TL
teminat ESK hesabına. Puanlama: kadın veya 41 yaş altı, 1–20 baş varlık,
2 yıldan eski işletme, son iki yılda hayvan hareketi. Askı 18–19.11,
itiraz 20.11. **1. etap sonuçları 27.11.2026'da açıklandı** (HAYGEM haber
553). Kontenjan ve birim bedel kaynakta sayıyla yok ("Kırsalda Bereket için
belirlenen bedel") → metne sayı girmez.

## 2027 KONTENJANI — HAYGEM'in kendi belgesinden (haber sitesinden değil)
Portaldaki haberler (73 haber, aşağıda) 480 bin başı ikinci el kaynaktan
veriyordu; birincil kaynak bulundu: HAYGEM Duyuru 273 ve 276,
`haygem_2027_besilik_talimat.pdf` (12 s., 30.09/02.10.2026).

- **md. A.4:** "Besilik erkek sığırların fiili ithalatı … Et ve Süt Kurumu
  Genel Müdürlüğü (ESK) tarafından gerçekleştirilir. İthal edilecek besilik
  sığırların satış fiyatını da ESK belirler."
- **md. A.5–6:** 2027'de 480.000 baş; 200 baş ve üstü ahırlara 380.000,
  200 altına 100.000.
- **md. A.7–8:** başvuru yılda bir kez, 05–16.10.2026; teslim dört dönem
  (çeyrek yıl).
- **md. B.3 — dağıtım oranı kapasiteyle AZALIYOR:** 200–299 baş %20 →
  50.000+ baş %3, on sekiz kademe. 2025 FR'deki "işletme kapasiteleri ile
  ters orantılı" cümlesinin işleyişi bu tablo. 2026'da hayvan alana 1,5 çarpan.
- **md. B.9:** 200 üstü isterse ESK'ye kestirir (geri alımlı sözleşme).
- **md. C.4–5:** 200 altına sabit izin: 40 baş (kapasite ≥40, 2026'da almış)
  ya da 30 baş; kapasitesi 30'un altındaki başvuru değerlendirilmez.
- **md. C.11 — küçük ahırda geri alım ZORUNLU:** "ESK tarafından yapılan
  sözleşmede belirtilen süre sonunda hayvanları ESK'ya kestirmeyi peşinen
  kabul ederler." İki kapı küçük besici için tek sözleşmede ve isteğe bağlı
  değil.

**İzin listeleri il düzeyinde toplandı** — `hak_edis_ayikla.py` →
`hak_edis_2027.json` (Duyuru 277; "200 Baş Altı" 92 s., "200 Baş ve Üstü"
156 s.). Satır ayrışması 12.140/12.140; uzun ilçe adının işletme numarasına
yapışma tuzağı betiğin içinde not edildi. İşletme numarası saklanmadı.

| liste | asil işletme | asil baş | yedek işletme | yedek baş |
|---|---|---|---|---|
| 200 baş ve üstü | 4.978 | 379.998 | 2.792 | 135.025 |
| 200 baş altı | 2.718 | 98.060 | 1.652 | 49.560 |
| **toplam asil** | **7.696** | **478.058** | | |

Sınama: 379.998 ≤ 380.000 ("toplam dağıtım her hâlükârda 380.000 başı
aşmaz") · 98.060 ≤ 100.000 · 75 il. İlk beş il (asil baş): Ankara 75.490 ·
Kahramanmaraş 34.584 · Kayseri 33.068 · Konya 29.559 · Kırşehir 28.085.

**İthalat 2024'te ESK'ye geçti** — AA (26.09.2026 tarihli haberimizin
kaynağı): 2023'te özel sektör 686.348 baş; 2024'te ESK koordinasyonu, izin
600 bin, fiilî 479.803; 2025 izin 520 bin, fiilî 428.569; 2026 izin 500 bin.
**ŞERH:** AA'nın 2025 fiilî sayısı (428.569) ile 2025 FR'nin besilik
ithalatı (425.751) farklı. İkincil kaynağın sayısı metne girmez; FR'ler
(ajan A) ve Cumhurbaşkanlığı tarife kontenjanı kararı birincil kaynak.

## ANAHTAR KELİMELER — ölçüldü (`olc_anahtar.py`, 1.823 yayımlanmış haber)
Seçilenler: Et ve Süt Kurumu 17 · besilik sığır 14 · kırmızı et 27 ·
çiğ süt 22 · karkas 10 · Bir Sürü Olsun 8 · TÜKETBİR 2 · Et ve Balık Kurumu 0
→ birleşim **73 haber**.
Elenenler: `et` 69 ve `süt` 80 (gürültü: et ürünü standardı, öğrenci
gezisi, ırk haberi) · `canlı hayvan` 13 (ABD vida kurdu, Kazakistan) ·
`besici` 5 (üçü TMO arpa satışı) · `besi` 14 (hibe haberi) · `ESK` 0 ·
`kurbanlık` 0 · `süt tozu` 0 · `Kırsalda Bereket` 10 (ESK'nin bu projeyi
yürüttüğüne dair kaynak yok; yalnız bedeli ortak).

## 2024 KIRILMASI — kurumun kendi cümlesi (2024 FR, s. 44)
> "Planlı üretimin sağlanması ve spekülatif hareketlerin önüne geçilmesi
> amacıyla 2024 yılı besilik hayvan ithalatı yetkisi Bakanlığımız tarafından
> Et ve Süt Kurumuna verilmiştir. 2024 yılı besilik sığır ithalatı
> kapsamında ESK tarafından 11.131 farklı üreticiye toplamda yaklaşık 545 bin
> baş besilik hayvan tedarik edilmiştir."

Aynı sayfa: 70.562 baş kesimlik (Güney Amerika 58.610 + Avrupa 11.952);
10.740 t kemiksiz (Avrupa 9.944 + Ukrayna 796) + 66.081 t çeyrek karkas.
**TİGEM bağı (Sayı 06):** "Damızlık Düve Temini" protokolüyle 10.462 baş
damızlık; "gerektiğinde piyasaya anlık müdahale imkânı sağlayacak düzeyde
canlı hayvan stoku oluşturulması amacıyla" "Besilik Sığır Temini"
protokolüyle 8.594 baş TİGEM işletmelerine. → TİGEM'in ahırı ESK'nin
tampon stoku.
2023 FR: "Sözleşmeli Besiciliğin Desteklenmesine İlişkin Cumhurbaşkanı
Kararı … Sözleşmeli Besicilik Projesi 2022 yılında hayata geçirilmiştir."
→ geri alımlı sözleşmenin kökü 2022.

**ŞERH — 2024 sayıları:** ESK "yaklaşık 545 bin baş tedarik"; AA "fiilî
ithalat 479.803". Biri tedarik, öteki ithalat olabilir (2023'ten devreden
sözleşmeler?). Metne yalnız ESK'nin cümlesi, "yaklaşık" kelimesiyle girer.

## ÇIKARICILAR (benim yazdıklarım; ajanlarınki ayrı)
| betik | çıktı | sınama |
|---|---|---|
| `besilik_ayikla.py` | `besilik.json` | her kural/fiyat cümlesi kaynakta aranıyor; 18 kademe kesintisiz azalıyor; izin toplamları kontenjanı aşmıyor |
| `hak_edis_ayikla.py` | `hak_edis_2027.json` | 12.140 satırın tamamı ayrıştı; 81 il listesiyle sınandı |
| `satis_ayikla.py` | `satis.json` | Tablo 37/39/40/41/43 satır ve sütun toplamları (kaynak 1–2 kg yuvarlıyor, tolerans 2 kg) |
| `bir_suru_ayikla.py` | `bir_suru.json` | kurallar kaynak cümlesiyle; teminat aritmetiği ESK'nin cümlesiyle |
| `isyeri_ayikla.py` | `isyeri.json` | 13 et + Erzincan tavuk = 14; Sakarya notu |

2025 satış: 97.611.065 kg et ve et ürünü — serbest müşteri %73,3 · ordu
(MSB + Jandarma) %14,7 · kurum mağazası %9,7 · kamu %2,3. Canlı hayvan
satışı 473.268 baş (besilik 427.413 · damızlık 22.874). Yağsız süt tozu:
5 e-ihale, **20.092 t ihraç koşullu** satıldı, 15.218 t 2026'ya devretti.
**ŞERH:** Tablo 40'ın besilik SATIŞI 427.413; FR'nin besilik İTHALATI
425.751. Satış ile ithalat ayrı kalem — iki sayı aynı cümlede eşitlenmez.

## EKSENİN HUKUKİ CÜMLESİ — Ana Statü md. 5/2
> "… Teşekkül; gerektiğinde et, süt ve balık fiyatlarındaki dengenin
> **üretici ve tüketici aleyhine** bozulmasını önleyecek tedbirlerin
> uygulanması veya sektörün desteklenmesi çerçevesinde işletmecilik
> gereklerinin dışında kalan ve Teşekküle ilave mali yük getirecek
> mahiyetteki görevleri … Cumhurbaşkanı Kararları uyarınca tarımsal
> destekleme bütçesinden aktarılacak kaynak ile yerine getirir."

İki kapı kurumun ana statüsünde tek cümle: üretici aleyhine bozulma →
birinci kapı (alım), tüketici aleyhine bozulma → ikinci kapı (arz/ithalat).
Bedeli işletme kârından değil **tarımsal destekleme bütçesinden**.
md. 1 aynı ruhu söylüyor: "hayvancılık sektöründe düzenleyici ve
destekleyici bir rol üstlenmesini temin etmek" (ÖYK 2005/104'ün ifadesiyle
aynı). md. 3/c ve 5/1-b: "Erken/geç kesim imkânı verecek kademeli fiyat"
— sözleşmeli besiciliğin ana statüdeki adı.

**Ad değişti, balık ana statüde duruyor:** md. 5/1 "hayvansal ürünler, et,
süt ve balık piyasasında"; md. 5/1-a "kırmızı et, balık, kümes hayvanları,
süt ve süt ürünlerini satın almak …". 2013'te adından çıkan balık görev
listesinde kaldı.

Milli Korunma Kanunu: 3780 sayılı, kabul 18/1/1940, RG 26/1/1940 sayı 4417.
md. 6/V (Değişik: 3/8/1944 - 4648/1 md.): "Halk ve Milli Müdafaa
ihtiyaçlarını temine matuf bilümum ticari ve sınai muameleleri ifa etmek
… üzere İcra Vekilleri Heyeti karariyle hükmi şahsiyeti haiz müesseseler
ihdas olunabilir." — kurum bir savaş yılı kanununun bu fıkrasıyla doğdu.

## ÖZELLEŞTİRME YILLARI — 2009 FR tarihçesi (s. 3), tam sıra
- 08.02.1990 BKK 90/138: ERSAN (Erzincan Gıda) %99,8161 → bağlı ortaklık
- 20.05.1992 BKK 92/3088: özelleştirme kapsamı · 22.01.1993 YPK 93/2: "Et ve
  Balık Ürünleri AŞ" · TTSG 19.02.1993, 3225
- **1995: 12 et kombinasının özelleştirmesi tamamlandı**
- Haziran 1996 Ankara Et Kombinası, Mart 1997 Yüksekova Et Kombinası kapatıldı
- **11.11.1997: Yem Sanayi AŞ ve Süt Endüstrisi AŞ ile birleşme** — SEK
  (rotasyon 20) bu kurumun içinde kapandı; 1999: TESTAŞ (30 Haziran),
  ÇİTOSAN (7 Temmuz) ile birleşme
- 05.01.2000 ÖİB/K/01: Burdur · 04.02.2000 2000/5: Eskişehir, Gaziantep, Sivas
- 28.02.2001 ÖYK 2001/22: Fatsa Balık Mamulleri → bedelsiz Hazine'ye, 19 Mayıs
  Üniversitesi'ne tahsis için
- 24.04.2003 ÖYK 2003/15: Haydarpaşa ve Zeytinburnu kapatıldı
- 2004: Samsun Soğuk Depo (2004/21) ve Manisa Et ve Tavuk (2004/36) satıldı;
  Konya → Meram Belediyesi (2004/114), Kayseri → Kayseri BB (2004/111)
- 26.08.2005 ÖYK 2005/104: kapsamdan çıkarıldı, "eski statüsüne iade"
- 06.10.2005 RG: Tarım Bakanlığı ile ilgilendirildi

İlk genel müdür sitede **"E. Celal BARLAS (19.12.1952-12.09.1958)"** — ilk
ad kısaltmalı; metne kaynağın yazdığı gibi "E. Celal Barlas" girer, açılımı
uydurulmaz. Bugünkü: Mücahid Taylan (29.05.2025'ten). Listede **28 ad** (ilk not "29" diyordu; `kurum_ayikla.py` sayfayı satır satır sayınca 28 çıktı — vekâlet/asalet iki aralık taşıyan altı ad bir kez sayılıyor).

## SİTEDEKİ ÖZELLEŞTİRME LİSTESİ — işyeri işyeri (esk_tarihce_genel.html)
Sayfa "toplam 20 işletmesinin satışı yapılmış, 5 adedi de bedelsiz olarak
resmi Kurumlara devredilmiş, 3 adeti ise kapatılmıştır" diyor ve satılanları
tarihleriyle sayıyor: 23.04.1995 on bir kombina (Şanlıurfa, Elazığ, Bursa,
Kars, Tatvan, Suluova, Afyon, Malatya, Kastamonu, Bayburt, Ağrı) · 03.07.1995
Ankara Et Kombinası ve İskenderun Soğuk Depo · 11.08.1995 Erzincan ·
04.02.2000 Burdur, Gaziantep, Eskişehir, Sivas · 03.05.2004 Samsun Soğuk Depo
· 12.05.2004 Manisa = 20.
**ŞERH:** 2009 FR "Haziran 1996 Ankara Et Kombinası … kapatılmıştır" diyor;
site Ankara'yı 03.07.1995 satılanlar arasında sayıyor. FR'ler 19 satış,
site 20. Metin FR'lerin 19/5/3'ünü kullanır; işyeri listesi metne girerse
sitenin listesi olarak, kendi tarihleriyle girer.
Sayfanın tonu ("yanlış ve siyasi yatırımlar, atıl kapasiteler …") metne
taşınmaz (§8.2 tanıtım dili).

## İNGİLİZCE AD — kurumun kendi sitesinden (esk.gov.tr/en, 8 Ara 2026)
`<title>Meat and Milk Board</title>`; eski ad sitede "Meat and Fish
Institution". name_en ve EN metin bu iki adı kullanır; "Meat and Dairy
Board" gibi bir çeviri UYDURULMAZ. Kaynak: `kaynak_dosyalari/esk_en_anasayfa.html`.

## BÖLÜM PLANI v2 (8 Ara 2026) — eksen "piyasanın iki kapısı"
Ana statü md. 5/2 eksenin hukuki cümlesi: arz-talep dengesinin "üretici ve
tüketici aleyhine" bozulmasını önlemek. Birinci kapı: fazlada çiftçiden
alım (yerli alım, kurbanlık, süt tozu). İkinci kapı: açıkta ithalat
(besilik, kesimlik, et). Tarih kısa tutulur (§2–§4).

| §  | başlık                                   | tür     | veri                         |
|----|------------------------------------------|---------|------------------------------|
| 1  | İki kapı                                 | anlati  | kunye                        |
| 2  | 1952: Milli Korunma'nın kurumu           | belge   | kurum.json                   |
| 3  | On üç yıl satış listesinde               | belge   | kurum.json (özelleştirme)    |
| 4  | Balık gitti, süt geldi                   | veri    | isyeri.json · zaman çizelgesi|
| 5  | Birinci kapı: çiftçinin hayvanı          | veri    | faaliyet.json (yerli alım)   |
| 6  | Bayramdan sonra kalan kurbanlık          | anlati  | faaliyet.json (kurbanlık)    |
| 7  | Süt fazlası toza döner                   | veri    | faaliyet + istatistik        |
| 8  | Yozgat'ta kurumun süt fabrikası          | anlati  | isyeri.json                  |
| 9  | İkinci kapı: ithalat                     | veri    | faaliyet.json (seri)         |
| 10 | 2024: ithalat kurumun eline geçti        | belge   | kurum.json kirilma_2024      |
| 11 | Kim kaç dana alır                        | veri    | besilik.json 18 kademe       |
| 12 | Besilik dananın yolu                     | akis    | islem_akisi                  |
| 13 | Aynı danayı geri almak                   | veri    | besilik.json fiyat kartları  |
| 14 | Danalar hangi ile gidiyor                | veri    | hak_edis il sıralaması       |
| 15 | Damızlık ve tampon stok                  | anlati  | kurum/satis/bir_suru         |
| 16 | Kesimhaneden tezgâha                     | veri    | satis.json                   |
| 17 | Dünyada benzeri                          | anlati  | istatistik (AB müdahalesi)   |
| 18 | Rakamlarla ESK 2025                      | veri    | faaliyet (finans/personel)   |
| 19 | Galeri                                   | galeri  | ESK sitesi, tam künye        |
| 20 | Kaynakça                                 | —       |                              |

Beş kategori: kurucu fikir §2 (MKK md. 6/V) · para §2 (40 milyon TL) ve
§18 · gündelik karşılık §12–§13 (besicinin sözleşmesi) · dünyada benzeri
§17 · bıraktığı iş §3–§4 (balık, özelleştirme).

## FAALİYET AJANI (A) — denetim sonucu (8 Ara 2026)
`faaliyet_ayikla.py` yeniden koşturuldu: çıkış 0, `faaliyet.json` bayt bayt
aynı (öz denetim: her alıntı kaynakta, her değer alıntıda). Elle sınanan:
2017 ithalat satırı (90.726 kesimlik · 505.446 besilik · 193.794 koyun/kuzu),
2019 yerli alım 242.049, 2024 yerli alım 16.309, süt müdahalesi 24.03.2016.
**Ajanın özetinde bir hata:** "dış alım payı 2019–2022 %2–7" dedi; 2020'de
pay **%30,5** (163,6 mn / 537,3 mn TL). Paylar build_data'da hesaplanır,
özetten alınmaz.

Dış alımın hammadde ve malzeme alımındaki payı (iç/dış alım tablosu, her
raporun KENDİ yılı sütunu): 2017 %79,8 · 2018 %64,7 · 2019 %3,1 · 2020
%30,5 · 2021 %7,0 · 2022 %2,0 · 2023 %85,1 · 2024 %93,5 · 2025 %85,0.

2019 FR'nin cümlesi: "2019 yılında ithal canlı hayvan alımının yapılmadığı
görülmektedir … yerli alımlarda … alımlar % 54 artarak 242.049 baş". Artışın
SEBEBİ yazmıyor → metin iki olguyu yan yana koyar, sebep kurmaz.

**Kurbanlık:** ajan 38 metinde bayram sonrası alım bulamadı — doğru, FR'lerde
yok. Kaynak ESK'nin kendi haberi (`esk_haber_kurbanlik.html`, 2026). FR'deki
`kurum_kurbanlik_alim_bas` (2009, 2014–2017) BAŞKA şey: kurumun kendi
kurbanlık alımı. İkisi aynı cümlede birleşmez.

## SÖZLEŞMELİ BESİCİLİĞİN KÖKÜ — 2018 FR s. 11
- 2006 **TAR-ET**: Doğu ve Güneydoğu'da 28 ilde sözleşmeli besi; Tarım Kredi
  Kooperatifleri Birliği, Ziraat Bankası ve Et ve Balık Kurumu ortak (Sayı 02
  Ziraat Bankası bağı).
- 2011: ESK "besicilerimize pazar ve fiyat garantisi sunarak" büyükbaş
  alımlarında sözleşmeli besiciliği başlattı. 2015: küçükbaş da girdi.
- 2022: "Sözleşmeli Besiciliğin Desteklenmesine İlişkin Cumhurbaşkanı
  Kararı" (2023 FR). 2025'te bu kapsamda 9 yeni sözleşme (2025 FR).
→ README'nin eski "kökü 2022" notu EKSİKTİ; kök 2006.

## SÜT REGÜLASYONUNUN CÜMLESİ — 2018 FR s. 11 (2016 FR'de de)
"Piyasadaki süt fiyatlarının Ulusal Süt Konseyi tarafından belirlenen
referans fiyatın altına inmesini engellemeyi amaçlayan" kurum, "süt arzındaki
fazlalıktan dolayı fiyatları regüle etmek ve damızlık sığırların kesime
sevkini engellemek için" ilk resmî müdahale alımını 24.03.2016'da başlattı;
birlik/kooperatiflerden, referans çiğ süt fiyatını ödemeleri ŞARTIYLA yağsız
süt tozu alarak.

## AÇILIŞ YILLARI — Fiziki Yapı tablosu (isyeri_ayikla.py)
Dipnot (2024 FR): "*Yeni Kombina **Kombinaya Süt İşletmesi eklendi".
Ölçü 2020–2025 tabloları (aynı şema, aynı dipnot). 2018 tablosu BAŞKA
şemada ve hakem değil: on iki kombinanın üçünde hiçbir kaynakla örtüşmeyen
yıl veriyor (Denizli 2013, Van 2018, Yozgat 2017); ilk denemede veto hakkı
verildi ve dört kombinayı yanlış şerhe düşürdü.
Kesin: Erzurum 1953 / yeni 2017 · Sincan 1973 · Diyarbakır 1973 · Adana 1975 ·
Ağrı 1976 / yeni 2006 · Sakarya 1978 · Van 1980 / yeni 2020 · Bingöl 1988 ·
Yozgat 2011 (süt işletmesi 2022) · Denizli 2014 · Erzincan Tavuk 2016 ·
Sivas 2017.
**ŞERH:** Trabzon 2022↔2023 (2024 ve 2025 tabloları; tarihçe 2022 diyor).
Van'ın yeni kombinası: 2025 tarihçesi "2019 yılsonu itibariyle … faaliyete
geçirilmiştir", 2022 FR ve tablolar 2020 → metinde Van'a ve İstanbul'a YIL
YAZILMAZ. Sivas'ın devir yılı 2015↔2016 (faaliyet ajanı) → yazılmaz.

## SATIŞ KANALI — sitenin menüsü (magaza_ayikla.py)
16 satış mağazası, 13 il. ESK ürünleri ayrıca Tarım Kredi Kooperatif
marketlerinde, Türk Tarım A.Ş. ve **Türkşeker** satış noktalarında (Sayı 07
bağı). 2019 FR: "Uygun Fiyata Et Projesi" — 81 ilde zincir marketlerle
sözleşme.

---

# ÜRETİM — 8 Aralık 2026 (gece)

## Görseller — 18 bölüm görseli, 35 galeri karesi
Hepsi esk.gov.tr'den (`galeri_tara.py`), künye alanları aday listesinden;
elle yazılan yalnız SEÇİM ve altyazılar. 59 kare üç paftada gözle seçildi.
Elenenler (`gorsel_sec.py` belgesinde de):
- 16455 Ramazan haberi (7 kare) — metin "Kaynak: (DHA)" ile bitiyor.
- 15329 Kızılay konserve kareleri (3) — dosya öneki ISCI; fotoğrafçı Kızılay
  olabilir. Ajans ya da başka kurum izi taşıyan kare ESK'ye atfedilmez.
- 16889 DSC_0503 / DSC_0501 — müşteri yüzleri seçiliyor.
- 10413 Erzurum Yakutiye mağazası — 800 × 600, eşik altı.

Hikâye: beş slayt, beş ayrı görsel (`kur_hikaye.py` aynı görselin iki kez
kullanılmasını ve künyesiz görseli durduruyor).

## İstatistik katmanı — TÜİK'e doğrudan erişilmedi
Ulusal seriler TEPGE yayınlarından, yani İKİNCİ EL. İstatistik ajanının (C)
TÜİK API çağrıları oturumun güvenlik sınıflandırıcısınca reddedildi ve hiç
gönderilmedi; TÜİK'in anahtarı ayrıca telefon doğrulaması istiyor. Birinci
el TÜİK serisi istenirse anahtarı kullanıcı alır — **karar kullanıcıda.**

Şerh düşülen değerler metne de grafiğe de girmez. Grafik tarafında
`dogrula_grafik.py` kural 12b bunu zorluyor (altı değer, gerekçeleriyle:
YSST 20.092 t ↔ 21.321.970 kg ↔ devreden 15.218 t · damızlık 22.757 ↔ 22.758
· 2024 fiilî besilik 479.803 ↔ "yaklaşık 545 bin"). İlk sürüm ölçekli
yaklaşık eşleşmeyle kuzunun 480 lirasını 479.803'ün binde biri sandı;
eşleşme artık tam (fark < 0,0005).

## Grafikler — 16 tanım, 14 bölümde
| § | grafik | tür |
|---|---|---|
| 1 | dis_alimin_payi | çizgi (%) |
| 4 | kesim_kapasitesi | sıralama — 11 kombina, 1.306 baş/gün |
| 5 | yerli_alim | çizgi (bin baş) |
| 6 | kurban_primi | yığın — cari fiyat + prim |
| 7 | sut_tozu_alimi | çizgi (milyon kg) |
| 9 | ithalat_2025 | kartlar |
| 11 | dagitim_orani · izin_listesi | sıralama (%) · yığın |
| 12 | besilik_yolu | işlem akışı — yedi adım |
| 13 | besilik_fiyatlari | sıralama |
| 14 | il_ilk_on | sıralama |
| 15 | damizlik_ve_stok | kartlar |
| 16 | musteri_payi | sıralama (%) |
| 17 | ab_mudahale | zaman çizelgesi |
| 18 | kunye_esk · net_satislar | künye · çizgi (milyar lira, cari) |

**İki pay karıştırılmaz** (`yayin.json` → `_olcu_uyarisi`): §1'deki dış alım
payı DEĞERDEN (%85,0, 2025), §9'daki program gerçekleşmesi MİKTARDAN (%112).

**İşlem akışı çizicisi `aciklama` alanını çizmiyor**; `besilik_yolu`
adımları o yüzden aktör · başlık · süre · çıktı · seçenekler taşıyor.
YAN BULGU: Türkşeker'in canlıdaki `pancarin_yolu` adımlarında `aciklama` ve
`belge` var ve okura hiç görünmüyor.

## Tez cümlesi metne eşitlendi
Kapakta görünen `tez_cumlesi` (`kur_tasarim.py` → `tasarim.json`) metnin
tanıtım cümlesinden ayrışıyordu. İkisi artık aynı:
"Piyasanın iki kapısı: fazlada üreticiden alan, açıkta ithal eden kurum."

## Zincir — `yenile.sh`
Türkşeker'den alınan zincir düşen çıkarıcıyı SESSİZCE atlıyordu
(`set -e`, `&&` zincirinin sol tarafında devreye girmiyor). Ölçüldü: ESK
klasöründe yedi çıkarıcı düştü, zincir hiçbirinde durmadı. Yeni zincirde her
adım çıkış koduyla sınanıyor. Sona yükleyici (`seed_dossier.mjs` →
`supabase/seed/dossier_esk.sql`, `web/onizleme/esk.json`) ve göç üreteci
(`kur_goc.py`) eklendi: metin değişince önizleme ve göç eski içerikte
kalmasın. Son koşu: 22 adım ✓, altı denetçi ✓.

## Göçler — `beklemede/`, üreteçten
`kur_goc.py` iki göçü yazıyor; sağlamalardaki sayılar `yayin.json`,
`grafikler.json`, `galeri.json`'dan okunuyor (Türkşeker'de elle yazılıp iki
kez bayatlamıştı).
- `20261208120000_esk_icerik_draft.sql` — içerik DRAFT; 20 bölüm, 16 grafik,
  35 kare, kurum/sayı 8 sağlaması. Dış begin/commit sökülü.
- `20261208121000_dosya_devri_esk.sql` — ESK published,
  2026-12-09T21:00Z + 14 gün; Türkşeker'in bitişi devir anına; "Yakında"
  kartı TZOB / Ziraat Odaları'na. Yedi sağlama.

Damga: depodaki ve bütün dallardaki en yeni göç 20261203233000. CLI ondan
eski damgalı göçü sessizce atlıyor. `dogrula_goc.py` artık yedi kural:
6 · bekleyen göç migrations/'daki en yeni göçten sonra mı · 7 · dış
begin/commit yok. Bozulmuş kopyada sınandı: altı hatanın altısı yakalandı.

## Devir betikleri
- `scripts/devir_gecesi.py` → DEVIR 2026-12-09T21:00Z, turkseker → esk.
  LaunchAgent (`net.tarimportali.devir-gecesi`) zaten kurulu ve her gün
  koşuyor; devirden önce kilide takılıp hiçbir şey yapmadan çıkıyor (ölçüldü:
  2.696 dakika kala, çıkış 0). Göçler uygulanmadan devir anı gelirse
  Türkşeker'i arşivlemeden 1 ile çıkar.
- `scripts/devir_sonrasi.py` → SLUG esk; Türkşeker'in bitişi ESK'nin
  başlangıcına eşit mi.

## Önizleme
`OnizlemeDeposu` görsel adreslerinde yalnız `tarim-app-2026.web.app`
konağını yerel köke çeviriyordu; Türkşeker'den bu yana üreteçler
`tarimportali.net` yazıyor, görseller önizlemede boş çıkıyordu. İki konak da
çevriliyor (yalnız `DOSYA_ONIZLEME` derlemesinde çalışan kod).

## Önizlemede bulunan üç çizim kusuru (8 Aralık 2026)
Önizleme (`flutter run -d web-server --dart-define=DOSYA_ONIZLEME=esk`)
1280 ve 375 piksel genişlikte baştan sona gezildi; 16 grafiğin hepsi çiziliyor.
- **Zaman çizelgesi yıl sütunu.** §17'de ay adları `yil_ek` alanına yazılmıştı;
  çizicinin yıl sütunu 62 piksel ve ek yıla boşluksuz ekleniyor ("1940–45"
  için). "2016Ma / rt" diye kelime ortasından bölündü. Ay adları olay
  başlığına alındı ("Mart: tavan doldu"); `dogrula_grafik.py` kural 14
  `yil_ek`'e yalnız aralık eki izin veriyor.
- **Kaynakça tek paragraf.** Gövde çizicisi listeyi desteklemiyor; `- **…**`
  kalemleri ` - ` ile birbirine yapışık tek paragraf oldu. TMO, TİGEM ve DSİ
  kaynakçayı ayrı paragraflarla yazmıştı, Türkşeker'den beri liste
  kullanılıyordu. Kalemler paragrafa çevrildi; `dogrula_metin.py` kural 11
  madde satırını durduruyor.
- **Süs harfi yıldız.** Bölümün ilk paragrafı süs harfiyle çiziliyor;
  paragraf `**` ile açılınca büyüyen şey yıldız oluyor, kalın başlık italiğe
  dönüyordu. `dossier_prose.dart` artık işaretle açılan ilk paragrafa süs
  harfi uygulamıyor (`test/dossier_prose_ilk_paragraf_test.dart`; düzeltme
  olmadan iki test düşüyor). Aynı kusur TMO, TİGEM ve DSİ kaynakçalarında da
  vardı; bu düzeltme onları da kapsıyor.

Görsel tekrarı (karar kullanıcıda): 18 bölüm görselinin beşi (§1, §10, §11,
§12, §14) Taşucu teslim haberinden, üçü (§13, §15, §17) 2021 kurban haberinden.
Künye kuralı gereği aynı haberin karelerinin altyazısı da aynı.

## Ham kaynak kaydı (8 Aralık 2026)
`ham_kaydet.py` ikili ham kaynakları `content/dossiers/_ortak/ham_kaynaklar.json`'a
işledi: 48 kaynak dosyası + 53 görsel = 101 kalem, her biri yol, bayt, sha256
ve kaynakla. Öteki dosyaların kalemlerine dokunulmadı (önce/sonra karşılaştırıldı).
Adres, istatistik ajanının dosyalarında indirme adresi; öteki ajanlarınkinde
adla eşleştirilen adres ya da liste sayfası (sha256 ile sınanmadı, betikte
yazılı). Yedi kalemin adresi boş: üç besilik form örneği ve dört HAYGEM
belgesi, bulundukları sayfa kaydedilmemiş. Aday havuzu `galeri_ham/` (400
kare) kayda girmedi; her karenin adresi `gorsel_envanteri.json`'da.

## ONAYDAN SONRA, SIRAYLA
    ls supabase/migrations/ | tail
    mv content/dossiers/esk/beklemede/*.sql supabase/migrations/
    supabase db push
    python3 scripts/devir_sonrasi.py      # yayin.json → published
    git commit                            # yalnız ESK dosyaları ve devir betikleri
    ./deploy.sh --hosting                 # web/dosya/esk + süs harfi düzeltmesi
deploy.sh kirli ağaçta durur: başka oturumun commit edilmemiş dosyaları
varken dağıtım yapılmaz, karar kullanıcıda.
