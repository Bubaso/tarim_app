# ESK galeri taraması — notlar (8 Ara 2026)

Betik: `galeri_tara.py` · envanter: `gorsel_envanteri.json` · öneri: `galeri_aday_onerisi.json` · kareler: `galeri_ham/` (jpg, git dışı).

## Arşiv

| Kaynak | Sayfa / öğe | Tarih aralığı | Görsel adresi |
|---|---|---|---|
| Haberler (13378) | 23 / 221 | 2015-10-30 → 2026-11-11 | 759 |
| Gündem (10101) | 49 / 483 | 2015-03-14 → 2026-10-14 | 2.939 |
| Foto Galeri (10276) | 18 albüm | 2014-03-19 → 2024-03-24 | 423 |
| Kombinalarımız | 14 sayfa | tarihsiz | 46 |
| Mağazalarımız | 17 sayfa | tarihsiz | 33 |

- Toplam 753 öğe, 4.200 görsel adresi; 30 öğe görselsiz. Haberler ve Gündem ayrı akışlar (ortak düğüm yok). Duyurular görselsiz, Basın Odası yalnız iletişim: taranmadı.
- İstek: 828 HTML + 408 görsel (betikten önce ~12 elle keşif isteği). 400 kare indirildi (80 MB), hepsine paftada, kuşkulu olanlara tek tek bakıldı.
- CMS asıl dosyayı 1440 px uzun kenarda kesiyor; daha büyük boy yok.

## Protokol payı

- Başlık düzeyinde (haber + albüm, 722 öğe): yalnız protokol 353 (%49), karma 175 (%24), yalnız eksen 114 (%16), hiçbiri 80.
- Kare düzeyinde (bakılan 400; indirme eksen puanına göre yapıldığı için protokol burada AZ görünür): 60 aday, 6 küçük-iyi, 45 yedek, 289 elenen. Elenenler: protokol 133, ajans/stok/künye şüphesi 72, yinelenen ya da yanlış sayfa 40, afiş/logo/belge 32, küçük 8, zayıf 4.

## Öbekler ve eksen kapsaması

Aday öbekleri: mağaza 19, kombina 14, kurban 7, ithalat 6, alım 4, teslim 3, işleme 2, süt 2, kesimhane 1, soğuk depo 1, sevkiyat 1.

İyi karşılanan:
- İthal besilik gelişi ve teslim: 16469 (2024-03-24, liman) 9 kare, ESK_ kamera adlı; 13045 (2017) liman karesi.
- Tüketiciye satış: 16455 (Ramazan 2024), 16889/16890 (2025 satış noktaları), mağaza cepheleri.
- İşyeri dış görünüşü: 14 kombinanın 14'ü, birer kare (kombina sayfaları).
- Kurban: 15339 kesim/parçalama, 15329 konserve hattı (2022).

Zayıf ya da yok:
- Soğuk depoda karkas: tek aday (15989 koli/transpalet) + 1024 px WhatsApp karesi (14676).
- Hayvan pazarı: yalnız DHA kareleri (14243 Erzurum) — ESK'ye künyelenemez.
- Çiğ süt alımı, süt tozu, Yozgat süt tesisi üretimi: ESK'ye bağlanabilecek kare YOK. Üretim kareleri ya AA (15030) ya İHA kod biçimli (15294). Seçilen 2 süt karesi raf ve ürün fotoğrafı.
- Kurbanlık alımı: yalnız afiş (17283). En yakın "üreticiden alım" kareleri 15983 (deprem bölgesi, 4 kare).
- TİGEM'e ya da üreticiye damızlık teslimi: kare yok.
- Sözleşme imzalayan çiftçi: yalnız sahnede belge takdimi (15643, tören) — elendi.
- Kurban dışı kesimhane: 1 kare (14973 Sincan).

## Tuzaklar

Türkçe eşleşme:
- "Adana" içinde "dana" → `\bdana`. "Et ve Süt Kurumu" her başlıkta "süt" ve "et" verir → kurum adı önce silinir. "pazartesi", "pazarlama" içinde "pazar".
- "Kurban Bayramınız kutlu olsun" kutlamadır; "Kurban Bayramında tam kadro" iş haberidir → "bayramı" protokol sayılmadı.
- Ters tuzak: ASCII dosya adında `kucult("ISO")` = "ıso", belge süzgeci kaçırır → `dosya_kucult` (ı→i).
- "anadolu" tek başına ajans değil (Doğu Anadolu Kırmızısı ırkı, ANADOLU_KOYUNU); UUID içindeki "-aa28-" sahte AA. Yazım hatalı belge adları: SERTIFAKA, NISSERT.

Yanıltıcı sayfa ve başlık:
- Mağaza sayfaları çoğu kez kombina kapısını gösteriyor; aynı kare kombina sayfasında varsa künye oradan alındı.
- Yanlış yere konmuş kareler: İstanbul Et İşletme sayfasında Sakarya kapısı, Van sayfasında Erzurum kapısı, Lodumlu mağaza sayfasında Sincan havadan görünüş.
- İncirliova ve İpekyolu ikon dosya adları ters (içerik sayfaya uygun).
- Albümler haber kopyası: 16789 = 16469 (yeniden adlandırılmış), 15303 = 15294, 16784 ≈ 16057; 15325 ≈ 15329. Kombina sayfalarında pics/icons çiftleri.

Başka kaynak (ESK künyesi yanlış olur):
- Dosya adı izi (4.200 adres): AA 342, DHA/İHA web adı 150, X/Twitter kimliği 96, İHA kod biçimi olası 19, başka site yükleme adı 9, stok 3, ekran görüntüsü 3, FB/IG 2, haber sitesi 2 → 626 adres (%15), 135 öğe.
- 15030 Yozgat süt tesisi açılışı: AA. 15294/15303 "AW644733_NN": İHA abone kod biçimine benziyor (doğrulanmadı), metin ajans dilinde → en iyi süt tesisi kareleri bu yüzden elendi.
- 14235 Kızılay 2020: AA çekimi; AA adı taşımayan kardeş kareler de şüpheli. 14369 İstanbul mağazası ve 14243 Erzurum pazarı: DHA.
- Stok: 12521, 15201 shutterstock; 17192 (PERDER), 13738, 14219 stok görünümlü. 16978 Bakanlık etkinliği.
- 14676'daki 800 px kareler Kızılay kampanya seçkisinden indirilmiş ("-GG-AA-YYYY-8 hane" eki).
- X adlı kareler çoğu kez ESK'nin kendi dosyasının kopyası (15983): X adlısı elendi, büyük asıl seçildi.
- Metin kaynağı: 16455 Ramazan haberi "Kaynak: (DHA)" ile bitiyor. Kareler UUID adlı telefon paylaşımı ve farklı illerden; 7 kare seçildi, gerekçeye teyit notu düşüldü. 15329 konserve kareleri ISCI önekli (ESK_ değil, Kızılay ortak etkinliği).
- Haberler akışında 2020–22 sektör haberlerinin çoğu DHA; "Bakan…" başlıkları Bakanlık basını.
- Seçilen karelerde filigran görülmedi. 16455 ve 16889 mağaza karelerinde müşteri yüzleri seçiliyor.

## Yeniden çalıştırma

`python3 -I galeri_tara.py tara|aday|indir|pafta|oneri --onbellek <dizin>` — `tara` önbellekte olmayan sayfayı ister, `indir` görsel ister (tavan 400); `aday`, `pafta`, `oneri` ağa çıkmaz. Seçim (`SECIM`, `KUCUK_AMA_IYI`, `ELENENLER`) betiğin içinde; künye alanları envanterden okunur.
