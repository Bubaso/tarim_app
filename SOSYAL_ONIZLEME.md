# Sosyal Yayın — Önizleme ve Ölçüm Sonuçları

**3 Aralık 2026.** Üç iş yapıldı: 18 kare keskin kaynakla çizildi, Facebook tarafı ölçüldü,
yorum metinleri hazırlandı. **Hiçbir gönderi yayınlanmadı.**

---

## 1 · Keskin kaynak — ölçtüm, her haberde iyi değil

Beklentim "story görseli her zaman daha keskin" idi. **Yanlış çıktı.**

Sebebi şu: story görseli (1080×2340) iki ayrı yoldan üretilmiş. Haberin özgün sayfasındaki
büyük fotoğraf bulunabildiyse ondan — o zaman gerçekten daha fazla ayrıntı var. Bulunamadıysa
depodaki 1200×630'dan büyütülerek — o zaman **daha da bozuk**, çünkü dar bir şerit 3,7 kat
büyütülmüş oluyor.

Bu yüzden her haberin iki kaynağını da çizdim, kırpılmış 1080×1350 alanın **yüksek frekans
enerjisini** ölçtüm (gerçek ayrıntının sayısal karşılığı) ve haber haber hangisi daha iyiyse
onu seçtim.

| Sonuç | Adet |
|---|---|
| Keskin kaynak kazandı | 8 |
| Normal kaynak kazandı | 10 |

Beş haberde story görseli hiç yok; onlarda zaten seçenek tek.
Kaybeden story dosyalarında ölçüm 0,67–0,91 kat çıktı, yani **gözle görülür biçimde daha bulanık**.

Ekteki iki görsel:

- **`sira.jpg`** — 18 kare yayın sırasıyla (eskiden yeniye). Her karenin üstünde hangi kaynağın kullanıldığı yazıyor.
- **`izgara.jpg`** — 18'i de attıktan sonra **profil ızgarası nasıl görünecek**. Instagram en yeniyi sol üste koyuyor.

Künye artık karenin sağ altında basılıyor ("Fotoğraf: …"). On sekizinin de künyesi var.

---

## 2 · Yayın sırası — eskiden yeniye

Haklıydın, ters kurmuşum. Düzeltildi: **en eski haber ilk gidiyor**, en yeni son.
Böylece ızgarada yeni haber üstte kalıyor. Facebook listesinde zaten kronolojikti.

| Sıra | Haberin tarihi | Kaynak | Başlık |
|---|---|---|---|
| 1 | 2026-11-29 | keskin | Yumurta ihracatı 10,5 ayda 469 milyon dolara ulaştı |
| 2 | 2026-11-29 | normal | Isparta'da rekolte rekor kırdı ama alım fiyatı düştü |
| 3 | 2026-11-29 | normal | Türkiye Tocantins'in canlı sığır ihracatında lider oldu |
| 4 | 2026-11-29 | normal | Taşkınlara karşı 332 milyar liralık tedbir paketi |
| 5 | 2026-11-29 | normal | Bakanlık köye dönecek üreticilere 100 koyun veriyor |
| 6 | 2026-12-01 | keskin | ÖTV artışı sonrasında motorin 90 liraya dayandı |
| 7 | 2026-12-01 | normal | Rekor rekolte zeytinyağı fiyatlarını dünya seviyesine çekti |
| 8 | 2026-12-01 | keskin | Meyve ve sebze sepeti kasımda 280 liraya yükseldi |
| 9 | 2026-12-01 | keskin | Rusya pazarında Çin mandalinası Türk üreticisini zorluyor |
| 10 | 2026-12-01 | normal | Çiğ süt desteğinde askı listeleri incelemeye açıldı |
| 11 | 2026-12-02 | normal | Tohum üreticilerine sıfır faizli kredi limiti artıyor |
| 12 | 2026-12-02 | normal | Tarım sektörü 11 yılın zirvesiyle ekonomiyi sırtladı |
| 13 | 2026-12-02 | keskin | Laboratuvar üretimi tavuk eti helal sertifikası aldı |
| 14 | 2026-12-02 | normal | Arılı kovanda yeni destek tutarları ve ödeme takvimi netleşti |
| 15 | 2026-12-03 | normal | Fransa'da rekolte krizi şeker stoklarını eritiyor |
| 16 | 2026-12-03 | keskin | TZOB verilerine göre tarlayla market makası açıldı |
| 17 | 2026-12-03 | keskin | El Niño küresel tarımsal emtia üretimini tehdit ediyor |
| 18 | 2026-12-03 | keskin | Tarımda kadın girişimcilerin yüzde 91'i sosyal güvencesiz |

---

## 3 · Facebook ölçümü — plan değişmek zorunda

Ölçümü yaptım. Üç şey **çalışıyor**, bir şey **çalışmıyor** ve o bir şey planın belkemiğiydi.

### Çalışanlar

- **Sayfaya yazma**: taslak gönderi yaratıldı, okundu, silindi. Yetki tam.
- **Bağlantı kartı**: Facebook kartı portalın kendi og etiketlerinden çiziyor —
  başlık "Tarım Portalı - Tarımın Doğru Adresi", açıklama da yerinde geldi. Görsel yüklemeye gerek yok.
- **İleri tarihe zamanlama** (`scheduled_publish_time`): kabul edildi, gönderi
  `is_published: false` olarak beklemeye alındı. Silerek temizledim.

### Çalışmayan: geri tarih

```
backdated_time → "Sayfanın oluşturulma tarihinden eski bir tarihi belirttin."
```

9 gün, 4 gün, 2 gün, 1 gün, hatta **1 saat** geriye denedim. Hepsi aynı hatayı verdi.

Sebebini buldum: **Facebook Sayfası bugün kuruldu.** Sayfanın kendi akışındaki ilk kayıt
*"Tarım Portalı profil resmini güncelledi — 3 Aralık 2026, 11:16"*. Meta, bir Sayfaya
kuruluşundan önceki bir tarihi yazmaya izin vermiyor — teknik bir eksiklik değil, kasıtlı bir kural.

**Bunun anlamı:** 23 Kasım–2 Aralık tarihli 80 haberi kendi tarihleriyle yazmak **mümkün değil.**
Ne bugün, ne sonra. "Profil bir-iki aydır aktifmiş gibi görünsün" hedefi bu yoldan kapandı.
Instagram'da zaten kapalıydı (orada geri tarih hiç yok); şimdi Facebook'ta da kapalı.

### Yerine ne öneriyorum

Geçmişi uyduramıyoruz ama **yoğunluğu ileri doğru kurabiliriz** — ve zamanlama ölçüldü, çalışıyor.

| | Bugün | Sonraki günler |
|---|---|---|
| Facebook | 15–20 gönderi | kalan ~60'ı günde 10, `scheduled_publish_time` ile |
| Instagram | 18 gönderi | hattın kendi akışı |

Neden böyle daha iyi:

1. **Tarihler gerçek olur.** Uydurma geçmiş yok — portalın kuralıyla da uyumlu.
2. **80 gönderi tek güne binmez.** Bugün kurulmuş bir Sayfanın aynı gün 80 gönderi atması
   Meta'nın spam sezgisi için en kötü desen. 15–20 ise yeni bir haber sayfasının
   açılış günü olarak makul.
3. **Profil bir hafta boyunca canlı görünür** — tek seferlik bir yığın yerine düzenli akış.
   Zaten vermek istediğin his buydu.

Karar senin: bugün 80'i de atalım mı (hepsi bugünün tarihiyle görünür), yoksa yayalım mı.

---

## 4 · Sabit yorum — metinler hazır, sabitleme sende

Dediğin gibi yaptım: hat yorum yazmıyor. Her gönderi için metni hazırladım, telefondan
kopyalayıp yapıştırıp sabitleyeceksin. Hepsi aynı kalıpta:

```
Haberin tamamı 👉 https://tarimportali.net/haber/<haber-kimliği>
Günün tarım haberleri: https://tarimportali.net
```

Adres açıklamada da var ama orası akışta "devamı"nın arkasında kalıyor; sabit yorum hep görünür.
Aynı adres, iki görünürlük.

---

## 5 · On sekizinin açıklama, etiket ve yorum metinleri

Yayın sırasıyla. Açıklama metni haberin kendi `title` ve `summary` alanlarından derleniyor —
hiçbir cümle uydurulmuyor.

**Etiketler üç katmandan geliyor:**

1. **Dört sabit** — `#tarım #tarımhaber #çiftçi #tarimportali`. Hesabın kimliği.
2. **Konudan iki tane** — haberin `topic` alanı denetimli bir sözlük, serbest metin değil;
   o yüzden burada eş sesli tuzağı yok. (Ekonomi → `#tarımekonomisi #gıdafiyatları`,
   Hayvancılık → `#hayvancılık #besicilik` …)
3. **İçerikten kalanı** — başlık ve özette **geçen somut adlardan**: ürün, hayvan, girdi, olay.

Üçüncü katman elle denetlenmiş bir listeyle eşleştiriliyor; **fiil, meslek adı ve ay adıyla**
**çakışan kelime listeye hiç alınmadı**. Türkçede "ekim" ay adı, "çiftçi" ve "bağcı" soyadı —
bu tuzak hattın başka yerinde ölçülmüştü. Kısa ve çok anlamlı kelimeler de ayıklandı:
"bal" (balık, balya), "hal" (halk, halı), "sel" (selam), "don" (donanım), "süt" (sütun)
tek başına aranmıyor; yerine "bal üretimi", "sebze hali", "sel felaketi", "zirai don",
"çiğ süt" gibi tamlamalar var.

Gönderi başına **6–8 etiket** çıkıyor; üst sınır 12. Instagram'ın izni 30 ama oraya
yaklaşmak spam işareti.

### 1. Yumurta ihracatı 10,5 ayda 469 milyon dolara ulaştı

`2026-11-29T21:44` · kaynak: **keskin** · künye: Anadolu Ajansı

**Açıklama:**

```
Yumurta ihracatı 10,5 ayda 469 milyon dolara ulaştı

Türkiye'nin yumurta ihracatı, dış satım kısıtlamalarının kalkmasıyla 1 Ocak-14 Kasım döneminde 469 milyon dolara yükseldi.

Haberin tamamı: https://tarimportali.net/haber/6ea89cc0-36f5-4a66-9ddd-78df14bad4f8

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #yumurta #ihracat
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#yumurta` `#ihracat`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/6ea89cc0-36f5-4a66-9ddd-78df14bad4f8
Günün tarım haberleri: https://tarimportali.net
```

### 2. Isparta'da rekolte rekor kırdı ama alım fiyatı düştü

`2026-11-29T21:47` · kaynak: **normal** · künye: GıdaTarım

**Açıklama:**

```
Isparta'da rekolte rekor kırdı ama alım fiyatı düştü

Isparta'da 2026 gül hasadı 17 bin tonla rekor kırarken, Gülbirlik'in kesinleşen alım bedeli kilogram başına 95 TL ile geçen sezonun yüzde 13,6 altında kaldı.

Haberin tamamı: https://tarimportali.net/haber/f8ae75f1-e11a-42c3-b313-0e37456937e9

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #enflasyon
```

**Etiketler (7):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#enflasyon`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/f8ae75f1-e11a-42c3-b313-0e37456937e9
Günün tarım haberleri: https://tarimportali.net
```

### 3. Türkiye Tocantins'in canlı sığır ihracatında lider oldu

`2026-11-29T21:48` · kaynak: **normal** · künye: GıdaTarım

**Açıklama:**

```
Türkiye Tocantins'in canlı sığır ihracatında lider oldu

Brezilya Tocantins'ten ilk 10 ayda 37,28 milyon dolarlık 22 bin 434 baş sığır alan Türkiye, eyaletin canlı hayvan ihracatında ilk sıraya yerleşti.

Haberin tamamı: https://tarimportali.net/haber/a9fa6259-dae9-4526-9215-9a45bb9b75b6

#tarım #tarımhaber #çiftçi #tarimportali #hayvancılık #besicilik #büyükbaş #ihracat
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#hayvancılık` `#besicilik` `#büyükbaş` `#ihracat`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/a9fa6259-dae9-4526-9215-9a45bb9b75b6
Günün tarım haberleri: https://tarimportali.net
```

### 4. Taşkınlara karşı 332 milyar liralık tedbir paketi

`2026-11-29T22:10` · kaynak: **normal** · künye: Milliyet

**Açıklama:**

```
Taşkınlara karşı 332 milyar liralık tedbir paketi

Tarım ve Orman Bakanlığı 25 havzada 332 milyar liralık taşkın koruma planı hazırlayarak 855 milyar liralık hasarı önlemeyi hedefliyor.

Haberin tamamı: https://tarimportali.net/haber/d19bff16-83c0-4081-972a-14c8385a2305

#tarım #tarımhaber #çiftçi #tarimportali #tarımgündemi #afet
```

**Etiketler (6):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımgündemi` `#afet`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/d19bff16-83c0-4081-972a-14c8385a2305
Günün tarım haberleri: https://tarimportali.net
```

### 5. Bakanlık köye dönecek üreticilere 100 koyun veriyor

`2026-11-29T22:21` · kaynak: **normal** · künye: Nefes

**Açıklama:**

```
Bakanlık köye dönecek üreticilere 100 koyun veriyor

Tarım ve Orman Bakanlığı, kırsala dönecek çiftçilere 100 baş küçükbaş hayvan, 180 bin lira bakım desteği ve gençlere yüzde 70 hibe sağlıyor.

Haberin tamamı: https://tarimportali.net/haber/78d6d4d7-aae4-44e4-9e68-8a0279c3b8d9

#tarım #tarımhaber #çiftçi #tarimportali #hayvancılık #besicilik #küçükbaş #tarımsaldestek
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#hayvancılık` `#besicilik` `#küçükbaş` `#tarımsaldestek`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/78d6d4d7-aae4-44e4-9e68-8a0279c3b8d9
Günün tarım haberleri: https://tarimportali.net
```

### 6. ÖTV artışı sonrasında motorin 90 liraya dayandı

`2026-12-01T05:53` · kaynak: **keskin** · künye: Dünya

**Açıklama:**

```
ÖTV artışı sonrasında motorin 90 liraya dayandı

1 Aralık 2026 itibarıyla yapılan ÖTV artışıyla motorinin litresi Ankara'da 89,40 TL'ye, benzinin litresi ise 73,60 TL'ye çıktı.

Haberin tamamı: https://tarimportali.net/haber/149d80a1-7e80-4e03-86b9-3a25bbbb2c49

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #mazot
```

**Etiketler (7):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#mazot`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/149d80a1-7e80-4e03-86b9-3a25bbbb2c49
Günün tarım haberleri: https://tarimportali.net
```

### 7. Rekor rekolte zeytinyağı fiyatlarını dünya seviyesine çekti

`2026-12-01T05:59` · kaynak: **normal** · künye: GıdaTarım

**Açıklama:**

```
Rekor rekolte zeytinyağı fiyatlarını dünya seviyesine çekti

Türkiye'de 588 bin tonluk zeytinyağı rekoltesi beklentisiyle üretici fiyatları gerileyerek küresel piyasa ortalaması olan litrede 3,5 euro seviyesine yaklaştı.

Haberin tamamı: https://tarimportali.net/haber/2c050d7c-8465-4a17-9640-6c6fbfac26a3

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #zeytinyağı #enflasyon
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#zeytinyağı` `#enflasyon`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/2c050d7c-8465-4a17-9640-6c6fbfac26a3
Günün tarım haberleri: https://tarimportali.net
```

### 8. Meyve ve sebze sepeti kasımda 280 liraya yükseldi

`2026-12-01T06:01` · kaynak: **keskin** · künye: GıdaTarım

**Açıklama:**

```
Meyve ve sebze sepeti kasımda 280 liraya yükseldi

TÜRK-İŞ verilerine göre kasımda ortalama sebze kilogram fiyatı 128,86 TL'ye, meyve 151,11 TL'ye çıkarak mutfak masraflarını tırmandırdı.

Haberin tamamı: https://tarimportali.net/haber/8fdc72db-2777-4b8a-acea-57192a116b90

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #enflasyon #meyvesebze
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#enflasyon` `#meyvesebze`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/8fdc72db-2777-4b8a-acea-57192a116b90
Günün tarım haberleri: https://tarimportali.net
```

### 9. Rusya pazarında Çin mandalinası Türk üreticisini zorluyor

`2026-12-01T06:03` · kaynak: **keskin** · künye: GıdaTarım

**Açıklama:**

```
Rusya pazarında Çin mandalinası Türk üreticisini zorluyor

Çin'in Rusya'ya mandalina ihracatı ekimde 17,7 milyon dolara ulaştı; Dünya Narenciye Örgütü Türkiye'deki yüksek rekoltenin dış pazara aktarılamayabileceğini bildirdi.

Haberin tamamı: https://tarimportali.net/haber/b3828cea-02d0-46d1-832e-8ad65f55a104

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #narenciye #ihracat
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#narenciye` `#ihracat`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/b3828cea-02d0-46d1-832e-8ad65f55a104
Günün tarım haberleri: https://tarimportali.net
```

### 10. Çiğ süt desteğinde askı listeleri incelemeye açıldı

`2026-12-01T06:04` · kaynak: **normal** · künye: Gıda Bülteni

**Açıklama:**

```
Çiğ süt desteğinde askı listeleri incelemeye açıldı

Tarım ve Orman Bakanlığı 2026 yılı üçüncü çeyrek çiğ süt destekleme listelerini yayımladı; itirazlar 3 Aralık mesai bitimine kadar kabul edilecek.

Haberin tamamı: https://tarimportali.net/haber/6a8c2521-62ca-4572-b00b-b871e8740227

#tarım #tarımhaber #çiftçi #tarimportali #hayvancılık #besicilik #süt #tarımsaldestek
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#hayvancılık` `#besicilik` `#süt` `#tarımsaldestek`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/6a8c2521-62ca-4572-b00b-b871e8740227
Günün tarım haberleri: https://tarimportali.net
```

### 11. Tohum üreticilerine sıfır faizli kredi limiti artıyor

`2026-12-02T06:11` · kaynak: **normal** · künye: Sabah

**Açıklama:**

```
Tohum üreticilerine sıfır faizli kredi limiti artıyor

Bakan İbrahim Yumaklı, tohum üreticilerine yönelik 80 milyon liralık faiz indirimli kredi limitinin yeni yılda üç yıllık dönem için artırılacağını bildirdi.

Haberin tamamı: https://tarimportali.net/haber/b23f5d96-cbd3-4fe4-b4e1-6d814a481b15

#tarım #tarımhaber #çiftçi #tarimportali #bitkiselüretim #üretici #tohum #tarımsaldestek
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#bitkiselüretim` `#üretici` `#tohum` `#tarımsaldestek`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/b23f5d96-cbd3-4fe4-b4e1-6d814a481b15
Günün tarım haberleri: https://tarimportali.net
```

### 12. Tarım sektörü 11 yılın zirvesiyle ekonomiyi sırtladı

`2026-12-02T06:25` · kaynak: **normal** · künye: GıdaTarım

**Açıklama:**

```
Tarım sektörü 11 yılın zirvesiyle ekonomiyi sırtladı

TÜİK verilerine göre Türkiye ekonomisi 2026 yılı üçüncü çeyreğinde yüzde 3 büyürken, tarım sektörü yüzde 19'luk artışla büyümeye 1,67 puan katkı sağladı.

Haberin tamamı: https://tarimportali.net/haber/9c171d7d-e840-4479-8f8b-e98d8be001cf

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları
```

**Etiketler (6):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/9c171d7d-e840-4479-8f8b-e98d8be001cf
Günün tarım haberleri: https://tarimportali.net
```

### 13. Laboratuvar üretimi tavuk eti helal sertifikası aldı

`2026-12-02T06:28` · kaynak: **keskin** · künye: GıdaTarım

**Açıklama:**

```
Laboratuvar üretimi tavuk eti helal sertifikası aldı

Upside Foods, Circle H'den helal sertifikası aldığı hibrit laboratuvar tavuğunu yıllık 450 ton kapasiteyle Kaliforniya'da restoranlara sundu.

Haberin tamamı: https://tarimportali.net/haber/68d8e515-1f47-46b1-af3f-770a80848915

#tarım #tarımhaber #çiftçi #tarimportali #tarımteknolojisi #tarımbilim #kanatlı
```

**Etiketler (7):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımteknolojisi` `#tarımbilim` `#kanatlı`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/68d8e515-1f47-46b1-af3f-770a80848915
Günün tarım haberleri: https://tarimportali.net
```

### 14. Arılı kovanda yeni destek tutarları ve ödeme takvimi netleşti

`2026-12-02T06:36` · kaynak: **normal** · künye: Gıda Bülteni

**Açıklama:**

```
Arılı kovanda yeni destek tutarları ve ödeme takvimi netleşti

Arılı kovanda 2026 yılı temel desteği birlik üyeleri için 250 liraya çıkarılırken askı süreci 11 Aralık'ta sona eriyor.

Haberin tamamı: https://tarimportali.net/haber/81207521-5183-44bc-a07e-2e4333398ab6

#tarım #tarımhaber #çiftçi #tarimportali #hayvancılık #besicilik #arıcılık #tarımsaldestek
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#hayvancılık` `#besicilik` `#arıcılık` `#tarımsaldestek`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/81207521-5183-44bc-a07e-2e4333398ab6
Günün tarım haberleri: https://tarimportali.net
```

### 15. Fransa'da rekolte krizi şeker stoklarını eritiyor

`2026-12-03T05:40` · kaynak: **normal** · künye: Bloomberg HT

**Açıklama:**

```
Fransa'da rekolte krizi şeker stoklarını eritiyor

Avrupa'da şeker üretiminin 4 milyon ton azalması beklenirken Fransa'da rekolte 24,4 milyon tona geriledi ve sektörde 1 milyar euro kayıp oluştu.

Haberin tamamı: https://tarimportali.net/haber/c349b465-e81e-4599-9904-c67de4bf2a80

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #şeker
```

**Etiketler (7):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#şeker`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/c349b465-e81e-4599-9904-c67de4bf2a80
Günün tarım haberleri: https://tarimportali.net
```

### 16. TZOB verilerine göre tarlayla market makası açıldı

`2026-12-03T05:52` · kaynak: **keskin** · künye: GıdaTarım

**Açıklama:**

```
TZOB verilerine göre tarlayla market makası açıldı

TZOB verilerine göre tarlada 1.329 lira eden sebze ve meyve sepeti markette 4 bin liraya ulaşırken, limonda fiyat farkı yüzde 517,5 oldu.

Haberin tamamı: https://tarimportali.net/haber/11688e0e-60e3-4229-9cfd-672177a8b1be

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #enflasyon #meyvesebze
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#enflasyon` `#meyvesebze`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/11688e0e-60e3-4229-9cfd-672177a8b1be
Günün tarım haberleri: https://tarimportali.net
```

### 17. El Niño küresel tarımsal emtia üretimini tehdit ediyor

`2026-12-03T05:55` · kaynak: **keskin** · künye: GıdaTarım

**Açıklama:**

```
El Niño küresel tarımsal emtia üretimini tehdit ediyor

Pasifik'teki 2,5 derecelik sıcaklık anomalisiyle güçlenen El Niño, küresel kahve, kakao ve palm yağı üretiminde arz kesintisi riski yaratıyor.

Haberin tamamı: https://tarimportali.net/haber/97c7bb55-71d1-44e0-960f-4691b29208d6

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #iklimdeğişikliği
```

**Etiketler (7):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#iklimdeğişikliği`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/97c7bb55-71d1-44e0-960f-4691b29208d6
Günün tarım haberleri: https://tarimportali.net
```

### 18. Tarımda kadın girişimcilerin yüzde 91'i sosyal güvencesiz

`2026-12-03T06:20` · kaynak: **keskin** · künye: Bloomberg HT

**Açıklama:**

```
Tarımda kadın girişimcilerin yüzde 91'i sosyal güvencesiz

KAGİDER raporuna göre tarımdaki 289 bin kadın girişimcinin yüzde 91,3'ü SGK kaydı olmadan yüksek iklim riskleri altında üretim yapıyor.

Haberin tamamı: https://tarimportali.net/haber/ac358cd9-34de-4c83-876f-bcc78252c29a

#tarım #tarımhaber #çiftçi #tarimportali #tarımekonomisi #gıdafiyatları #kadınçiftçi #iklimdeğişikliği
```

**Etiketler (8):** `#tarım` `#tarımhaber` `#çiftçi` `#tarimportali` `#tarımekonomisi` `#gıdafiyatları` `#kadınçiftçi` `#iklimdeğişikliği`

**Sabit yorum (elle):**

```
Haberin tamamı 👉 https://tarimportali.net/haber/ac358cd9-34de-4c83-876f-bcc78252c29a
Günün tarım haberleri: https://tarimportali.net
```

---
## Bekleyen kararlar

1. **Instagram 18** — kareler böyle mi gitsin?
2. **Facebook** — 80'i bugün mü, yoksa bugün 15–20 + kalanı zamanlanmış mı?
3. Onay gelince ilk parti o an gider.
