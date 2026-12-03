# Sosyal Yayın Planı — Instagram ve Facebook

**3 Aralık 2026.** Hesaplar açık, yayın hattı kurulu ve ölçüldü
(`tarim-meta-yayin-belirteci` hafıza kaydı). Bu belge **ne yayımlanacağına
ve nasıl yürütüleceğine** dair planı taşıyor. Hiçbir gerçek gönderi
atılmadı.

Belgenin iki bölümü var:

1. **Arşivin profillere taşınması** — bugün profile giren biri boş ekran
   görmemeli.
2. **Bugünden sonrası** — portala giren haberin mecralara akışı.

---

## 0. Önünde duran kararlar

Aşağıdaki her şey ölçüme dayanıyor; bu beş madde sana ait:

| # | Karar | Öneri |
|---|---|---|
| 1 | Arşivden kaç gönderi | Instagram **40**, Facebook **80** |
| 2 | Instagram arşivinin ritmi | 12–14 güne yayılmış, günde 3 |
| 3 | Arşiv gönderilerinde tarih görünsün mü | **Evet** — gerekçesi §2.3 |
| 4 | Günlük akışın eşiği | `hero_score ≥ 8`, Instagram'a günde 2–3 |
| 5 | Yayının nerede koşacağı | Cloud Function (§3.3) |

---

## 1. Ölçülen gerçekler

### 1.1 Elimizdeki malzeme

Supabase'den sayıldı, 3 Aralık 2026:

| | |
|---|---|
| Yayımlanmış haber | **1.759** |
| Fotoğrafı olan | **1.745** |
| Fotoğraf künyesi boş | 33 |
| `hero_score ≥ 8` **ve** fotoğraflı | **463** |
| Özeti olmayan | **0** |
| 85 karakterden uzun başlık | 1 |

Aylara dağılım (yayımlanmış):

| Ay | Yayın | `skor ≥ 8` |
|---|---|---|
| 2026-12 | 56 | 25 |
| 2026-11 | 602 | 189 |
| 2026-10 | 268 | 70 |
| 2026-09 | 791 | 172 |
| 2026-08 | 18 | 7 |

Konu dağılımı (`skor ≥ 8` havuzunda): Ekonomi 264, Hayvancılık 65,
Bitkisel Üretim 59, Genel 44, Tarım-Bilim 21, YYT 10.

**Buradan çıkan ilk uyarı:** havuzun **%57'si Ekonomi**. Seçimi skora
bırakırsak profil ekonomik veri başlıklarından oluşan tekdüze bir ızgara
olur. Tekdüzelik portalın kendi "yapay zeka kokusu" denetiminde zaten
kırmızı madde; sosyal medyada daha da görünür. Konu kotası şart (§2.4).

### 1.2 Mecraların izin verdiği ve vermediği

Belgelenmiş ve kısmen ölçülmüş kısıtlar:

| | Instagram | Facebook Sayfası |
|---|---|---|
| **Geri tarihlendirme** | **YOK** | **VAR** — `backdated_time` + `backdated_time_granularity` (yıl/ay/gün/saat/dakika) |
| **İleri zamanlama** | **YOK** (API'de alan yok) | **VAR** — `scheduled_publish_time`, 10 dakika ile 75 gün arası |
| **Üst düzey yorum açmak** | **YOK** | VAR |
| **Yorum sabitlemek** | **YOK** | — |
| Yoruma cevap / gizleme / silme | VAR (`instagram_manage_comments`) | VAR |
| **Görsel alt metni** | **VAR** — `alt_text`, Mart 2025'ten beri, yalnız fotoğraf gönderileri | — |
| Günlük sınır | **100 gönderi / 24 saat** (ölçüldü: kota 100, kullanılan 0) | — |
| Görsel biçimi | **yalnız JPEG** | — |

Bu tablo planın tamamını belirliyor. İki satırın altını çiziyorum:

**Instagram geri tarihlendiremiyor.** Bugün attığımız eylül haberi
"şimdi" damgası taşır. Facebook taşımaz — orada haberin gerçek tarihini
yazabiliyoruz.

**Instagram'da sabit yorum API ile yapılamıyor.** Uç nokta listesinde
`POST /<IG_MEDIA_ID>/comments` **yok**; yalnız var olan bir yoruma cevap
(`POST /<IG_COMMENT_ID>/replies`), gizleme, silme ve yorumları kapatma
var. Sabitleme uç noktası da yok. Yani "her gönderiye otomatik sabit
yorumda bağlantı" **kurulamaz**. Alternatifi §4.1'de.

---

## 2. Bölüm 1 — Arşivin profillere taşınması

Amaç: profile bugün giren biri dolu bir ızgara görsün; hesabın bir
süredir yayında olduğunu hissetsin.

### 2.1 Facebook: gerçek tarihleriyle

Facebook geri tarihlendirmeye izin verdiği için burada **uydurmaya gerek
yok**: her gönderiye haberin **kendi yayın tarihi** yazılıyor.

```
POST /{sayfa}/feed
  message=...  link=https://tarimportali.net/haber/<id>
  backdated_time=<haberin created_at>
  backdated_time_granularity=day
```

Bu, sahte bir geçmiş kurmak değil; haber gerçekten o gün yayımlandı.
Sayfanın zaman tüneli eylülden bugüne gerçek bir arşiv gösterir.

**Bedeli dürüstçe söylenmeli:** geri tarihli gönderi takipçi akışında
görünmez, doğrudan zaman tüneline düşer. Yani **erişim getirmez**,
yalnız sayfayı dolu gösterir. Zaten istenen de bu.

Tek oturumda 80 gönderi atılabilir; yine de 3–4 partiye bölünmesini
öneriyorum (parti başına ~20), hata halinde nerede kaldığımız belli
olsun diye.

### 2.2 Instagram: damlatarak

Geri tarihlendirme olmadığı için iki şey aynı anda yapılıyor:

**Ritim.** 40 gönderi 12–14 güne yayılıyor, günde 3. İki gerekçe:

- Takipçisi sıfır olan yeni bir hesabın bir saatte 40 gönderi atması
  kitap gibi bir spam sinyali. Meta'nın 100/24sa sınırı teknik sınır;
  hesap güvenliği eşiği ondan çok daha düşük ve açıklanmıyor.
- Damlatma ızgaraya **gerçek** iki haftalık bir zaman izi bırakıyor.
  Gönderilerin tarihleri gerçekten iki haftaya yayılmış oluyor.

**Hacim.** 40 gönderi = **13 tam ızgara satırı**. Profilin ilk ekranında
boşluk kalmıyor, aşağı kaydıran da dolu bir arşiv görüyor.

### 2.3 Arşiv gönderileri tarih taşır

**Bu bir dürüstlük meselesi, görünüm meselesi değil.**

Eylülde yayımlanmış "Tarım Bakanlığı üçüncü çeyrekte %19 büyüme
açıkladı" haberini bugün tarihsiz paylaşırsak, okur bunu **bugünün
haberi** sanır. Portalın kendi kuralı net: kaynağı olmayan bilgi yayına
çıkmaz. Tarihi gizlenmiş eski haber, kaynağı çarpıtılmış habere eşittir.

Uygulaması:

- **Karede:** "TARIM PORTALI" etiketinin yanına ince bir tarih —
  `TARIM PORTALI · 14 EYLÜL 2026`.
- **Açıklamada:** ilk satırdan sonra `Bu haber 14 Eylül 2026'da
  yayımlandı.`

Ek yarar: tarih damgalı bir ızgara "arşivini taşıyan yayın organı" gibi
okunuyor; tarihsiz olsa "eski haberi yeni gibi satan hesap" gibi
okunurdu.

**Eşik:** son 7 günden eski her gönderi tarih taşır. Günlük akışta
(§3) tarihe gerek yok.

### 2.4 Seçim ölçütü

Sırayla uygulanan süzgeçler:

1. **`hero_score ≥ 8`** → 463 aday.
2. **Fotoğraf künyesi olmalı** → künyesiz 33 haber elenir. Künyesiz
   kare basamayız; portalın kuralı bu.
3. **Süreli haber elenir.** Eylülde doğru olan bir fiyat bugün yanlış.
   Elenecekler: fiyat/kur/emtia rakamı taşıyan başlıklar, "bugün",
   "yarın", "bu hafta" geçenler, hava durumu, süresi dolmuş başvuru ve
   destek duyuruları. Bu süzgeç **elle denetlenmeli** — otomatik
   anahtar kelime eşleşmesine güvenmiyorum, Türkçe tuzakları
   `src/sosyal/anahtarlar.py` içinde ölçülmüş durumda.
4. **Konu kotası.** Ekonomi en çok **%40**; kalanı Bitkisel Üretim,
   Hayvancılık, Genel, Tarım-Bilim arasında paylaştırılır. Gerekçe
   §1.1.
5. **Tekrar elenir.** Aynı olayın farklı günlerdeki haberlerinden biri
   alınır.
6. **Zamana yayılır.** Seçilenler eylül–aralık arasına dengeli
   dağıtılır; arka arkaya aynı haftadan üç haber gitmez.

Seçimi ben hazırlayıp **liste halinde sana sunacağım**; onayladığın
satırlar gider.

### 2.5 Önerilen hacim

| Mecra | Gönderi | Süre | Tarih damgası |
|---|---|---|---|
| Facebook | 80 | tek oturum, 4 parti | gerçek tarih (`backdated_time`) |
| Instagram | 40 | 12–14 gün, günde 3 | karede + açıklamada |

Instagram listesi Facebook listesinin alt kümesi olsun: aynı haber iki
mecrada da görünsün, Facebook daha geniş arşiv tutsun.

---

## 3. Bölüm 2 — Bugünden sonrası

### 3.1 Hangi haberler çıkacak

**Eşik:** `hero_score ≥ 8` **ve** fotoğraf **ve** künye.

Ölçülen akış: kasımda günde ~20 haber yayımlanmış, bunun ~6'sı skor 8+.
Aralıkta günde ~19 yayın, ~8'i skor 8+.

| Mecra | Günlük | Gerekçe |
|---|---|---|
| Instagram | **2–3** | Izgara kalitesi hacimden önemli; günde 6 gönderi hesabı akışta bastırır |
| Facebook | **5–8** | Bağlantı gönderisi ucuz, zaman tünelinde birikmesi sorun değil |

Instagram'a giden, günün en yüksek skorlu ve **görsel olarak en güçlü**
haberleri olur. Skor haberin değerini ölçüyor, fotoğrafın gücünü değil —
bu ikinci yargı insanda kalır.

**Hiçbir şey kendiliğinden yayımlanmaz.** Portalın her katmanında geçerli
olan kural: hat aday hazırlar, **yayına insan alır.**

### 3.2 Panelden nasıl yürütülecek

Mevcut mekanizma zaten var ve bu işe birebir uyuyor: panel
`agent_jobs` tablosuna iş yazıyor, `src/listener.py` alıp koşuyor
(`gorsel_turev`, `yz_tarama` aynı desen).

**Yeni panel sekmesi: "Sosyal".** Onay Kuyruğu ve Tarladan sekmelerinin
kardeşi, rozetli:

- **Kuyruk** — eşiği geçen haberler, en yenisi üstte.
- Her satırda: **kare önizlemesi**, açıklama metni, alt metin, etiketler,
  planlanan zaman.
- Düğmeler: **Onayla · Reddet · Metni düzenle · Zamanı değiştir ·
  Şimdi gönder**.
- Üstte: bugün kaç gönderi gitti, Instagram kotasının ne kadarı
  kullanıldı.
- **Gönderilenler** sekmesi: `sosyal_gonderiler` defterinin okunur hali,
  hata satırları kırmızı.

Kuyruğu dolduran iş: `agent_jobs` içine `job_type = 'sosyal_hazirla'`.
Dinleyici bunu alınca kareyi üretir, metni derler, depoya yükler ve
`sosyal_gonderiler` satırını **`taslak`** durumunda açar. Yani panel
onaya bastığında kare çoktan hazırdır; onay bir ağ çağrısı beklemez.

### 3.3 Yayın nerede koşacak

**Üç katman, her biri gücünün olduğu yerde:**

| Katman | Nerede | İşi |
|---|---|---|
| **Hazırlık** | Mac, `listener.py` | Kare üretimi (Pillow + Outfit), metin, depoya yükleme, defter satırı |
| **Yayın** | **Cloud Function `sosyalYayin`** (5 dakikada bir) | Zamanı gelen `onayli` satırları alır, iki HTTP çağrısı atar |
| **Facebook zamanlaması** | Facebook'un kendisi | `scheduled_publish_time` ile; fonksiyon bile gerekmez |

**Neden ikiye bölünüyor.** Kare üretimi yazı tipi, Pillow ve kaynak
fotoğrafın indirilmesini istiyor; bu Mac'te hazır. Yayın ise iki HTTP
çağrısından ibaret. **Ama Mac her zaman açık değil** — yayın Mac'e
bağlı kalırsa sabah 09:00 gönderisi sessizce atlanır. Oysa portalda
`zamanlanmisYayin` fonksiyonu tam bu deseni yıllardır koşuyor: 5
dakikada bir bak, zamanı geleni yayınla. `sosyalYayin` onun kardeşi
olur.

Belirteç fonksiyona **Firebase gizli anahtarı** olarak verilir; `.env`
Mac'te kalır.

**Facebook için kısayol:** `scheduled_publish_time` 10 dakika–75 gün
aralığını kabul ettiği için, Facebook gönderilerini hazırlarken zamanı
doğrudan Facebook'a bildirebiliyoruz. Fonksiyonun Facebook'a hiç
dokunması gerekmez.

### 3.4 Defterin durum makinesi

`sosyal_gonderiler` göçü **henüz uygulanmadı** — tam zamanı, iki sütun
ekleyip öyle uygulayalım:

```
taslak      → hat hazırladı, kare ve metin var, insan görmedi
onayli      → insan onayladı, planlanan_zaman dolu
gonderildi  → mecra kimliği döndü
reddedildi  → insan istemedi; bir daha kuyruğa düşmez
hata        → deneme düştü, hata metni satırda
```

Eklenecek sütunlar: `planlanan_zaman timestamptz`, `alt_metin text`,
`arsiv boolean` (tarih damgası taşıyacak mı), `haber_tarihi date`.

Tekilliğin kilidi yerinde kalıyor: `unique (haber_id, mecra)`.

---

## 4. Instagram ayrıntıları

### 4.1 Sabit yorum — kurulamıyor, alternatifi şu

API'de üst düzey yorum açma uç noktası **yok**, sabitleme uç noktası da
**yok** (§1.2). Dolayısıyla "her gönderiye otomatik olarak bağlantı
taşıyan sabit yorum" **otomasyona dahil edilemez.**

Yerine geçen üçlü:

1. **Biyografi bağlantısı sabit:** `tarimportali.net`. Instagram'da
   tıklanabilir tek yer orası.
2. **Açıklamada tam adres yazılı durur:** `Haberin tamamı:
   tarimportali.net/haber/<id>`. Tıklanmaz ama haberin nereden geldiğini
   söyler ve gönderi paylaşıldığında metinde kalır.
3. **İstersen elle sabitleme:** gönderi atıldıktan sonra uygulamadan tek
   dokunuş. Otomatikleştirilemez; günde 2–3 gönderide elle yapılabilir
   bir iş.

Not: `instagram_manage_comments` iznini **almadık**. Yorumlara cevap
vermeyi otomatikleştirmek istersek hem o izin hem Instagram varlığında
"Topluluk hareketleri" yetkisi açılmalı. Şu an gerek görmüyorum —
yoruma insan cevabı, otomatik cevaptan iyidir.

### 4.2 Açıklama metni ilkeleri

Yazılı ve kodda uygulanmış hali `src/sosyal_cikis/metin.py`:

1. **İlk satır başlıktır.** Akışta ilk iki satır görünüyor, gerisi
   "devamı" arkasında. İlk satır haberi söylemeli.
2. **Sonra özetin ilk cümleleri** (240 karakter, cümle sınırında
   kesilir — kelime ortasından değil).
3. **Sonra adres.**
4. **Sonra etiketler.**
5. **Bizim yazdığımız yorum yok.** "Editörden", "günün seçkisi", "ne
   dersiniz?" gibi hiçbir ek metin girmiyor. Portalın her katmanında
   geçerli olan kural.
6. **Toplam 900 karakteri geçmiyor.** Instagram sınırı 2.200 ama uzun
   metin okunmuyor.
7. **Arşiv gönderilerinde tarih satırı** (§2.3).

### 4.3 Etiket (hashtag) ilkeleri

**Sabit çekirdek:** `#tarım #tarımhaber #çiftçi #tarimportali`

**Konudan tek etiket eklenebilir — ama yalnız `topic` alanından.**
Buradaki ayrım önemli: `topic` **denetimli bir sözlük** (Ekonomi,
Bitkisel Üretim, Hayvancılık, Tarım-Bilim, YYT, Gıda ve Beslenme,
Su & İklim). Serbest metinden etiket türetmek yasak — "ekim" hem fiil
hem ay adı, "çiftçi" ve "bağcı" soyadı olarak geçiyor; bu tuzak
`src/sosyal/anahtarlar.py` içinde ölçülmüş durumda. Denetimli sözlükte
böyle bir risk yok:

| `topic` | Etiket |
|---|---|
| Ekonomi | `#tarımekonomisi` |
| Bitkisel Üretim | `#bitkiselüretim` |
| Hayvancılık | `#hayvancılık` |
| Tarım-Bilim | `#tarımbilim` |
| Gıda ve Beslenme | `#gıdagüvenliği` |
| Su & İklim | `#iklim` |

**Toplam 5–6 etiket.** Sınır 30 ama etiket yığını spam sinyali ve
ciddiyeti düşürüyor.

### 4.4 Görsel alt metni (`alt_text`)

API destekliyor: `/media` çağrısında `alt_text` alanı, Mart 2025'ten
beri, **yalnız fotoğraf gönderilerinde** (Reels ve hikâyede yok).

**Ne yazılacağı bir ilke meselesi ve bizde kaynak eksik.** Doğru alt
metin fotoğrafın **içeriğini** anlatır — ama bizim elimizde fotoğrafın
ne gösterdiğine dair veri yok; sadece başlık ve künye var. Fotoğrafa
bakıp "tarlada traktör süren bir çiftçi" yazmak **tahlildir ve
uydurmadır**; portalda iki kez düzeltilmiş bir hata.

Önerilen kalıp — doğru olanı söyler, görmediğini söylemez:

```
Haber görseli: <başlık>. Kaynak: <künye>.
```

Örnek: *"Haber görseli: Bursa'da üreticilere 5 ton hibeli tohum
dağıtıldı. Kaynak: bursadabugun.com."*

Bu, ekran okuyucu kullanan birine **bu görselin ne olduğunu** söylüyor;
karede ne göründüğünü iddia etmiyor. Alt metin boş bırakılırsa
Instagram kendi otomatik tanımını üretiyor — o tanım yanlış olabilir ve
bizim adımıza konuşur. Kendi doğru ama sınırlı metnimizi koymak daha
iyi.

İleride fotoğraflara gerçek betimleme eklenirse (`image_alt` sütunu),
alt metin oradan gelir.

### 4.5 Kare

Kurulu ve ölçülü (`src/sosyal_cikis/kare.py`): 1080×1350, portalın
Outfit Bold yüzü, karartma + gölge, künye karenin içinde.

Eklenecek tek şey: **arşiv gönderilerinde tarih damgası** (§2.3).

---

## 5. Riskler ve bilinmeyenler

Bunlar **ölçülmedi**; "çalışır" diye yazmıyorum:

1. **Page Publishing Authorization (PPA).** Meta'nın belgesi diyor ki:
   PPA gerektiren bir Sayfaya bağlı Instagram hesabına, PPA
   tamamlanmadan yayın yapılamaz. Sayfamızın PPA isteyip istemediğini
   API'den öğrenmenin yolu yok. İlk kap sınamasında ortaya çıkar.
2. **`ads_management` / `ads_read`.** Belge, Sayfa rolü Business
   Manager üzerinden verilmişse uygulamanın bu iki izne de ihtiyaç
   duyabileceğini söylüyor. Biz bunları belirtece **koymadık**. Yayın
   reddedilirse ilk bakılacak yer burası.
3. **Yeni hesap eşiği.** 100/24sa Meta'nın teknik sınırı; hesap güvenlik
   eşiği açıklanmıyor ve daha düşük. Damlatma kararı (§2.2) bu yüzden.
4. **Geri tarihli Facebook gönderileri erişim getirmez** (§2.1).
5. **Mac bağımlılığı.** Cloud Function yazılana kadar yayın, dinleyici
   açıkken çalışır. Portalda otomatik koşu zaten yok; bu yeni bir
   kısıt değil ama planın parçası.
6. **Künyesiz 33 haber** arşiv havuzunun dışında kalıyor.
7. **Instagram kare oranı.** 4:5 kabul ediliyor; Instagram ileride
   ızgara oranını değiştirirse kare yeniden ölçülmeli.

---

## 6. Önerilen sıra

| # | Adım | Onay gerekir mi |
|---|---|---|
| 1 | Göçü §3.4'teki sütunlarla tamamla ve uygula | **evet** (canlı şema) |
| 2 | **Kap sınaması** — Instagram'da kap oluştur, **yayımlama**. PPA ve izin duvarını ölçer; kap 24 saatte kendiliğinden düşer | **evet** |
| 3 | Tek gerçek deneme gönderisi, ardından silinir | **evet** |
| 4 | Arşiv seçimi: liste hazırlanır, sana sunulur | hayır (liste onaya gelir) |
| 5 | Facebook arşivi — 80 gönderi, gerçek tarihlerle, 4 parti | **evet** |
| 6 | Instagram arşivi — 40 gönderi, 12–14 güne yayılmış | **evet** |
| 7 | Panel "Sosyal" sekmesi + `sosyal_hazirla` işi | hayır |
| 8 | `sosyalYayin` Cloud Function | **evet** (dağıtım) |
| 9 | Günlük akış açılır | **evet** |

2. adımı ayrıca vurguluyorum: **kap oluşturmak yayımlamak değildir.**
Kap, Meta'nın kendi kuru koşu imkânı — 24 saat içinde yayımlanmazsa
kendiliğinden düşüyor, kimse görmüyor. Yayın hattındaki tek
ölçülmemiş halka orada kapanır.
