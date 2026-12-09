# İstatistik katmanı — çalışma notları (ESK, Sayı 08 "Piyasanın iki kapısı")

Üretim: `python3 -I istatistik_ayikla.py` → `istatistik.json` + öz denetim (817 sınama).
`--denetle` yalnız sınar, `--kayit` ham_kayit.json'u diskteki dosyalardan kurar, `--indir [--kuru] [--yalniz PARÇA]`
ağa çıkan tek yol (User-Agent `research-client/1.0`, istekler arası 1,5 sn). Ayıklama ağa çıkmaz; her sayı kayıtlı
ham dosyadan okunur, yanında kanıtı (PDF sayfa+satır, PSD satır kimliği, tablepress satırı ya da birebir alıntı) durur.

## Ne çalıştı

- **TEPGE (Tarım ve Orman Bakanlığı) PDF'leri** — Kırmızı Et ve Süt Durum-Tahmin 2025, TÜP Dana Eti ve Süt (Temmuz 2026).
  TÜİK kaynaklı ulusal seriler buradan, `aktarim: ikincil` işaretiyle: sığır eti üretimi ve kesilen sığır 2009–2024,
  sığır/manda varlığı 2010–2024, dana eti üretim–tüketim–ithalat–ihracat 2021–2025, süt üretimi 2010–2025,
  yağsız süt tozu (YSST) arz-kullanım 2021–2025.
- **Ulusal Süt Konseyi** — çiğ süt tavsiye fiyatı, 43 dönem, 1 Ocak 2011 – 1 Mayıs 2026 (24,30 TL/L), dönemler
  arasında boşluk yok. 16 Temmuz ve 30 Ekim 2026 açıklamaları: yeni fiyat kararı yok.
- **Resmî Gazete** — 2016/6'dan 2026/28'e tebliğ zinciri; ESK maddeleri madde/fıkra/bent numarasıyla birebir.
  Yürürlükten kaldırma zinciri metinden okunuyor: 2019/22 → 2020/15 → 2021/22 → 2023/8 → 2024/53.
- **EUR-Lex + Avrupa Komisyonu** — 1308/2013 (konsolide 18.08.2026 ve özgün metin), 1370/2013 (konsolide),
  2016/591, 2016/1042, 2018/147, 2018/1554; Komisyon'un 23.11.2016 haberi ve Polonya temsilciliğinin 21.06.2019 duyurusu.
- **USDA PSD** — açık, ama yalnız AB YSST üretimi/dönem sonu stoku (2014–2020) için işe yaradı (aşağıya bakın).

## Engellenen / bulunamayan

- **TÜİK doğrudan okunamadı.** data.tuik.gov.tr → veriportali (boş React kabuğu); SDMX `nsiws.tuik.gov.tr` 401;
  portal kodunda API anahtarı için telefon doğrulaması isteniyor. Veri portalının iç API çağrıları
  (POST `/api/tr/data/search`, GET `/api/tr/press`) **bu oturumun güvenlik sınıflandırıcısınca reddedildi, gönderilmedi**.
  Bu yolun açılması kullanıcı kararı. Sonuç: hiçbir seri TÜİK'ten doğrudan doğrulanmadı.
- **PSD'de Türkiye 2009–2025 yok:** sığır sayısı ve sığır eti 1960–2004, içme sütü 1982–1988, tereyağı/peynir 1986–1988,
  YSST hiç yok.
- Kaydedilen kaynaklarda **2025 kesilen sığır, 2025 hayvan varlığı ve ulusal canlı sığır ithalatı toplamı yok.**
  425.751 baş bu yüzden 2024 kesimine ve varlığına oranlandı (yıl uyuşmazlığı oranın uyarısında).
- **Görüntü PDF** (metin katmanı yok): 2016/26 tebliği, CBK 817, CBK 8760. Ad ve tarih fihristten; içerik alıntılanamadı.
- 2025 "Besilik Sığır Uygulama Talimatı" kaydedilmedi. HAYGEM Duyuru 244 (2026) ESK sayfasına yönlendiriyor.
  2027 talimatı diğer oturumun dosyasında (README).
- EUR-Lex bir kez WAF challenge (202), commission.europa.eu bir kez 429 verdi. İkisi de atlatılmadı; tek yeniden deneme 200.

## Tanım uyarıları

- **CWE ve karkas ağırlığı:** PSD sığır eti "1000 MT CWE" (karkas eşdeğeri). TÜİK/TEPGE üretimi karkas ağırlığı:
  üretim/kesim oranı metindeki ortalama karkasa eşit çıkıyor (227 / 233 / 287 kg; `karkas_agirligi`).
  PSD'de Türkiye olmadığı için bu fark yalnız tanım notu.
- **ESK'nin 57.122 tonu ürün ağırlığı:** 7.144 t kemiksiz + 49.978 t çeyrek karkas, karkas eşdeğerine çevrilmeden
  toplandı. Çevirme katsayısı kaynaklarda yok. TÜP ithalat satırının (65.708 t) ölçüsü belgede yazmıyor, bu yüzden
  %86,93 bir büyüklük göstergesi.
- **Pazarlama yılı ve takvim yılı:** PSD `Market_Year` kullanıyor ve CSV'de yıl tanımı yok. TEPGE/TÜİK takvim yılı.
  PSD AB stoku kamu + özel stok; Komisyon'un 355.000 / 357.359 / 380.000 t rakamları yalnız kamu müdahalesi.
- **Tahminler:** TEPGE 2025 YSST üretimi (91.248 t, "2025/a") tahmin, %38,28 oranının paydası tahmin.
  Tablo 7/8'in 2025 sütunları tahmin olduğu için alınmadı.
- **USK fiyatlarının yağ/protein bazı:** 2017 Ocak–Temmuz %3,5/%3,1 (**), sonrası %3,6/%3,2 (*).
  2021 Mayıs–Haziran tek fiyat değil, sınıf aralığı (2,80–2,90), seride null.
- **Yaklaşık ve yuvarlanmış değerler:** ESK 2024 besilik tedariki metinde "yaklaşık 545 bin". Toplanan inek sütü
  (11,2 milyon t, 2024) ve satılan süt (13 milyon t, 2025) yalnız metinde, yuvarlanmış.

## Ölçek (betik hesabı, Decimal + ROUND_HALF_UP)

- ESK 2025 sığır eti ithalatı 57.122 t, Türkiye 2025 dana eti ithalatının (65.708 t) **%86,93**'ü. 2024'te
  76.821 / 81.164 t = %94,65. 2025 üretiminin %4,35'i, tüketiminin %4,15'i.
- 425.751 baş besilik sığır, 2024'te kesilen 5.077.812 sığırın %8,38'i ve 2024 sığır varlığının (16.824.208, mandasız)
  %2,53'ü.
- ESK 2025 YSST alımı 34.926 t, 2025 YSST üretim tahmininin %38,28'i. 2024'te 3.609 t, üretimin %4,69'u.
- AB: Kasım 2016 kamu YSST stoku 355.000 t, 2016 AB YSST üretiminin (PSD 1.582 bin t) %22,44'ü.

## Sürprizler

- **YSST alımında sıçrama:** ESK 2025 alımı (34.926.356 kg) 2025 programının (2.000.000 kg) 17,46 katı.
  2024 alımı 3.608.804 kg idi. 2025'te tereyağı ve krema alımı eklendi (ESK beyanı).
- **"Çıkış kapısı" AB'ninkine benziyor:** ESK 2025'te 5 e-ihaleyle 20.092 t YSST'yi "ihraç koşullu" sattı;
  15.218 t 2026'ya kaldı. Ancak stok hesabı kapanmıyor: 2024'ten devreden 2.519 t + alım − satış tablosu 21.322 t
  ≠ 15.218 t (`esk_ysst_stok_2025`).
- **2024/53 tebliği alım fiyatının esasını yazmıyor:** "Konsey", "tavsiye", "referans" sözcükleri sıfır kez geçiyor.
  "Bakanlıkça alınacak Olur kapsamında" ifadesi zincirde yalnız bu tebliğde var. USK referans fiyatı esası yalnız
  ESK raporlarında (2016, 2025) ve 2016/6'nın tanımında.
- **Kapsam genişledi:** 2017/32–2019/22 "süt tozu", 2020/15'ten itibaren "süt ürünü"; 2024/53'te "üretici örgütleri"
  yerine "tarımsal amaçlı örgütler". 2026/28 ESK hükmüne dokunmuyor.
- **AB tavanları:** 109.000 t YSST sabit fiyat tavanı 31 Mart 2016'da doldu. Tavan 2016'da iki kez yükseltildi
  (218.000, sonra 350.000 t), 2018 ve 2019 için sıfırlandı. Stok Temmuz 2017'de 357.359 t; son 162 t 21.06.2019'da satıldı
  (toplam 380.000 t). Müdahale dönemi 2021/2117 ile 1 Mart'tan 1 Şubat'a çekildi.
- **Kaynak hataları** (değerler kaynaktaki gibi bırakıldı, `capraz_denetimler`'de):
  - TEPGE Ek Tablo 9'un 2014 toplamına manda bin baş olarak eklenmiş görünüyor.
  - 2023 dana eti ihracatı TÜP'te 1.677, DT Tablo 8'de 1.691; denge Tablo 8 ile kapanıyor.
  - Süt TÜP 2026'nın ilk çeyreği için birbiriyle çelişen iki cümle veriyor.
  - ESK'de çiğ süt bir yerde "11.409 ton", bir yerde "11.408.751 litre".
  - ESK damızlık sığır: 20.772 + 1985 = 22.757, toplam olarak 22.758 yazılmış.
  - USK sayfası "12 Ocak 2026" tarihli ama Mayıs 2026 satırını içeriyor.
