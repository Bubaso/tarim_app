# ESK faaliyet raporları: veri katmanı notları (Kurum Dosyası Sayı 08)

Bu notlar `faaliyet_ayikla.py` betiğinin ürettiği `faaliyet.json` dosyasını açıklar. Betik 2009–2025 faaliyet raporlarının metinlerini okur ve her rakamı kaynak dosyası ile birebir alıntısıyla birlikte saklar. Betiği yeniden çalıştırmak için:

```
python3 -I faaliyet_ayikla.py
```

Betik çıktıyı her seferinde aynı biçimde üretir ve sonunda bir öz denetim yapar. Denetim başarısız olursa betik 1 koduyla çıkar. Sözlükte bir seri için "bulunamadı" görünüyorsa gerekçesi `bulunamayan_yillar` alanındadır.

## İki kapının ana rakamları

### Kapı 2: ithalat

**Kesimlik sığır (baş):**

| Yıl | Baş | Not |
|---|---|---|
| 2010 | 129.142 | |
| 2011 | 39.488 | Satır yalnız "İTHAL" diye etiketli |
| 2012 | 42.094 | Satır yalnız "İTHAL" diye etiketli |
| 2013 | 0 | |
| 2016 | 37.181 | |
| 2017 | 90.726 | |
| 2018 | 116.760 | Kurbanlık dâhil |
| 2019–2022 | 0 | Raporlar bunu yazıyla söylüyor |
| 2023 | 74.554 | Raporda toplam yok; 56.249 + 18.305 |
| 2024 | 70.562 | |
| 2025 | 130.884 | |

**Besilik sığır (baş):**

| Yıl | Baş |
|---|---|
| 2010 | 3.138 |
| 2016 | 273.078 |
| 2017 | 505.446 |
| 2018 | 210.806 |
| 2019–2022 | 0 |
| 2024 | yaklaşık 545 bin |
| 2025 | 425.751 |

ESK'ya besilik ithalatı yetkisi 2024'te verildi.

**Damızlık sığır (baş):**
- 2024: 10.462. Bu hayvanlar TİGEM protokolü kapsamında teslim edildi. Cümlede "ithal" kelimesi geçmiyor.
- 2025: 22.758. Bunun 20.772 başı TİGEM'e, 1985 başı TÜKETBİR'e gitti.

**Küçükbaş:** 2017'de 193.794 baş, 2018'de 213.097 baş. İthalat 2017'de başladı.

**Et (ton):**

| Yıl | Kemiksiz | Karkas |
|---|---|---|
| 2016 | 5.662 | 9.277 |
| 2017 | 4.160 | 19.422 (don + taze) |
| 2018 | 9.682 | 33.079 |
| 2019 | 2.567 | — |
| 2020 | 3.970 | — |
| 2021 | yaklaşık 1.203 | — |
| 2022 | 398 | — |
| 2023 | 4.293 | 38.641 |
| 2024 | 10.740 | 66.081 |
| 2025 | 7.144 | 49.978 |

2023–2025 karkas rakamları çeyrek karkastır. 2014 ve 2015 ithalatı raporlarda yalnız kg olarak veriliyor; bunlar ayrı serilerde duruyor.

**Kurum alım tablolarında ithal mezbuh (kg):** 2010'dan 2025'e 12 yıllık bir seri var. İthalat rakamından ayrı tutuldu.

### Kapı 1: yurt içi alım

**Yurt içi büyükbaş (baş):**

| Yıl | Baş | Not |
|---|---|---|
| 2009 | 62.383 | |
| 2014 | 102.431 | |
| 2018 | 157.096 | |
| 2019 | 242.049 | Zirve; yalnız sığır |
| 2020 | 34.178 | |
| 2024 | 16.309 | |
| 2025 | 19.912 | |

**Süt regülasyonu:**
- İlk resmi müdahale alımı 24.03.2016'da yapıldı.
- Çiğ süt alımı yıllara göre (ton): 2016'da yaklaşık 238 bin, 2018'de 174.116, 2019'da 133.019, 2021'de 47.390, 2023'te 22.057. 2020 ve 2022'de regülasyon uygulanmadı (0).
- Yağsız süt tozu en yüksek 2017'de: 48.499.233 kg. 2025'te yeniden yükseldi: 34.926.356 kg. 2025'te ayrıca 3.673.946 kg krema ve 4.369.865 kg tereyağı alındı.
- İlk krema alımı 2019'da yapıldı.

**Kurbanlık:**
- Bayram sonrası satılamayan kurbanlık alımı hiçbir raporda geçmiyor. Betik bunu `kaynak_dosyalari` içindeki 38 metnin tamamında (faaliyet ve sektör raporları, stratejik plan, ana statü, talimatlar, mevzuat) beş ifadeyle tarayarak denetliyor.
- Kurumun kendi kurbanlık alımları: 2009'da 7.666 (adak dâhil), 2014'te 2.530, 2015'te 2.703, 2016'da 3.300, 2017'de 4.484.
- 2020–2024 arasında yalnız Kızılay adına vekâletle kurban için alım yapıldı: 2020'de 6.925, 2021'de 7.500, 2022'de 5.000, 2023'te 1.800, 2024'te 2.000.

### İki kapı para cinsinden

Alım tablosundaki "Dış Alım"ın toplam alım içindeki payı:

| Yıl | Dış alım payı | Toplam alım |
|---|---|---|
| 2017 | %79,8 | 3,92 milyar TL |
| 2018 | %64,7 | |
| 2019 | %3,1 | |
| 2020 | %30,5 | |
| 2021 | %7,0 | |
| 2022 | %2,0 | |
| 2023 | %85,1 | |
| 2024 | %93,5 | 40,78 milyar TL |
| 2025 | %85,0 | 58,84 milyar TL |

## Bulunamayanlar ve nedenleri

- **2009:** Raporda "ithal" kelimesi hiç geçmiyor. O yıl için ithalat serisi yok.
- **2014–2015:** Canlı ithalat satırı yok.
- **2011–2012 besilik ayrımı:** Bu yıllarda yalnız "İTHAL" satırı var, besilik ayrı verilmiyor.
- **2023 ithal besilik:** Baş sayısı verilmiyor.
- **2017 Kurum yurt içi alım tablosu:** PDF'te görsel olarak basılmış; metinde yok.
- **Personel:**
  - 2013 raporunda personel tablosu yok.
  - 2020 ve 2022–2025 raporlarında insan kaynakları bölümü görsel olarak basılmış.
- **İş yeri toplamı:** 2013 ve 2019 raporlarında yazmıyor.
- **Yurt içi alımın kg cinsinden değeri:** Sütunun et mi, canlı mı, karkas mı olduğu metinden okunamayan yıllar boş bırakıldı. Okunabilen yıllar iki ayrı seride:
  - "et kg": 2010, 2014, 2015, 2021
  - "sıcak tartım karkas kg": 2022–2025

## Tanım değişimleri

Aşağıdaki farklı tanımlar aynı seride birleştirilmedi; her biri ya ayrı seride duruyor ya da değerin not alanında belirtiliyor.

- **Yurt içi büyükbaş alımının kapsamı yıldan yıla değişiyor:**
  - 2009: mezbuh ve manda dâhil, kurban hariç.
  - 2013 ve 2019: yalnız sığır.
  - 2014–2015: kurban hariç.
  - 2020–2021: kurbanlık dâhil.
  - 2024: Kızılay hariç.
- **Kurbanlığın yeri değişiyor:**
  - 2018'de ithal kesimliğe katılmış.
  - 2020'den sonra yalnız Kızılay kurbanı var.
- **İthalat ile Kurum alımı her yıl ayrı rakamlar:** Örneğin 2016'da ithal kesimlik ithalatı 37.181 baş, Kurumun alım tablosunda 37.219 baş. Bu yüzden ithal et için ithalat serisi ile mezbuh alım serisi ayrı tutuldu.
- **Personel:** 2014–2019 raporlarındaki bilanço dipnotunun "ortalama personel sayısı" ile personel tablosunun toplamı aynı rakam. Yine de ayrı seri olarak tutuldu.
- **İş yeri sayısının iki okuması var:**
  - Devralınanlar dâhil: 2010–2011'de 11, 2012'de 12.
  - Faal iş yerleri: 2012'de 10. Seride bu okuma kullanıldı.
- **2025 satışları:** Gelir tablosundaki net satış 71.842.401.682 TL. README'deki 71,53 milyar TL ise satış faaliyetleri tablosunun genel toplamı (71.527.474.801,58 TL). İkisi farklı tanımlardır.

## Çelişkiler

`celiskiler` alanında 30 kayıt var. Bunlar çözülmedi, yalnız kaydedildi.

**Otomatik bulunanlar (7):** Bir raporun "önceki yıl" sütunu, o yılın kendi raporundan farklı.
- 2012'de faaliyet sonucunun işareti farklı: kendi raporunda +21.492.300, 2013 raporunda −21.492.300,48. Aynı yılın net zararı ve net satışları da iki raporda farklı.
- 2016 ve 2017 dönem net kârı vergiden önce ve sonra iki ayrı rakamla verilmiş.

**Elle kaydedilenler (22), öne çıkanlar:**
- **2016–2017:** İthalat ve alım rakamları farklı. 2017'de 90.726'ya karşı 94.711 kesimlik, 505.446'ya karşı 539.817 besilik.
- **2021:** "1.202.987 ton" yazılmış; rakam kg büyüklüğünde, birim hatalı.
- **2022:** Alım tablosunda ithal et 0, metinde 398 ton tedarik.
- **2023:** 3.481 + 801 = 4.282 ediyor, rapor 4.293 yazıyor.
- **2025:**
  - Damızlıkta bileşenlerin toplamı 22.757, raporun toplamı 22.758.
  - TÜKETBİR'e teslim bir yerde 1985, başka yerde 1981.
  - Yağsız süt tozu tabloda 34.926.356 kg, performans bölümünde 34.020.890 kg.
  - İthal mezbuh tabloda 57.121.710 kg, metinde 57.211 ton.
- **Sivas'ın devralma tarihi:** 2016 raporunda 10.11.2016, 2017 raporunda 21.10.2015.
- **Özelleştirme sayımı tutmuyor:**
  - 2009 tarihçesinde adı geçenler 18 satış, 4 kapatma, 3 devir: toplam 25.
  - Aynı raporun özet cümlesi 19/3/5: toplam 27.
  - 2014 Tablo 1: 19 satılan, 8 devredilen. Tabloda ayrı bir kapatılan grubu yok.
  - 2016 raporu "18 satılmış" diyor.
  - 2009'a göre Ankara 1996'da kapatıldı; 2014 tablosuna göre 03.07.1995'te satıldı.
  - 2009'a göre Haydarpaşa, Zeytinburnu ve Yüksekova kapatıldı; 2014 tablosunda bu üçü TCDD'ye, Emlak Konut'a ve Jandarma'ya devredilmiş görünüyor.
  - Özelleştirme öncesi zirve: 2009 raporuna göre 25 et kombinası ve 35 iş yeri; 2024 raporuna göre 28 et kombinası ve 35 iş yeri; 2016 raporuna göre 37 iş yeri.

## Sürprizler

- **Sıfır yılları:** Dış kapı 2019–2022 arasında neredeyse kapalı. Canlı ithalat 0, dış alımın payı %2–7. Aynı dönemde yurt içi büyükbaş alımı 2019'da zirve yaptı.
- **2023 sonrası:** Dış alımın payı %85–94'e çıktı.
- **Tarihi boş cümle:** 2023 raporunda ilk tavuk eti ihracatını anlatan cümlede tarih boş bırakılmış: "… tarafından tarihinde ilk defa 42.493 kg …".
- **2018 sermaye yazımı:** 2018 raporu sermayeyi "880.000.00,00 TL" diye yazıyor; bir basamak grubu eksik.
- **2022 kayıtlı sermayesi:** Bu rakam 06/01/2023 tarihli bir karara dayanıyor; karar rapor yılından sonra alınmış.
- **2015 kurbanlık tablosu:** Tablonun başlığı metne geçmemiş. Kurbanlık olduğu toplam eşitliğinden anlaşılıyor: 60.568 + 2.703 = 63.119 + 152. Betik bu eşitliği her çalıştırmada sınıyor.
