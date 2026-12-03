# Sosyal otomasyon — kurulum ve işletme

Teklif: `SOSYAL_OTOMASYON_TEKLIFI.md`. Bu dosya kurulanın ne olduğunu,
nasıl çalıştığını ve açılması için ne gerektiğini anlatıyor.

**Durum: 3 Aralık 2026 — SİSTEM AÇIK.** Göçler uygulandı, panel
dağıtıldı, hat `main`'e push'landı, sırlar eklendi ve iş akışı **yeşil
koştu**. Kuyruk şu an boş, yani koşular hiçbir şey yapmadan çıkıyor.

Canlıda görülmemiş tek halka: **tetikleyicinin ateşlenmesi.** İlk gerçek
onaydan sonra panelin Sosyal sekmesine bakılmalı.

---

## Zincir

```
Panelde işaret          →  articles.sosyal_instagram / sosyal_facebook
   (onay kuyruğu kartı)

Haber yayına girer      →  DB tetikleyicisi  sosyal_kuyruga_al
   (üç kapıdan biri)        · tek onay      approveArticle
                            · toplu onay    topluOnayla
                            · zamanlanmış   zamanlanmislari_yayinla()

Kuyruk satırı açılır    →  sosyal_gonderiler  durum='kuyrukta'
   planlanan = now()        BEKLEME YOK (kullanıcı kararı, 3 Ara 2026)

GitHub Actions koşusu   →  sosyal_kuyrugu_bosalt.py --gercek
   7-22-37-52            →  Graph API'ye gönderim
                         →  satıra sonuç yazılır

Panelde görünür         →  Sosyal sekmesi: kuyrukta / gitti / hata
```

### "Anında" ne demek

Kuyruk satırı **anında** açılıyor; gönderi **ilk koşuda** gidiyor. Koşu
15 dakikada bir, üstüne GitHub'ın kendi gecikmesi var. Yani onaydan
gönderiye **0–20 dakika** geçiyor. Bunu sıfıra indirmenin tek yolu
göndericiyi Cloud Functions'a taşımak; kare üretici Python + Pillow +
gömülü font olduğu için o, çalışan bir şeyi yeniden yazmak demek.

---

## İşaretleme nerede, nasıl

**Onay kuyruğu kartında**, "Manşet adayı / Son dakika" çiplerinin hemen
altında iki çip:

| | Varsayılan | Sebep |
|---|---|---|
| **Facebook** | AÇIK | Bağlantı tıklanabiliyor, okur portala geliyor. Günde 19 bağlantı paylaşmak bir haber sayfası için olağan. |
| **Instagram** | KAPALI | Bağlantı ölü, her gönderi karosel üretiyor, günde 19 kare ızgarayı çöplüğe çevirir. Seçimi editör yapıyor. |

Ek davranışlar:

- **Künyesiz haber gidemiyor** ve bu görünür: çipler soluyor, altında
  sebep yazıyor ("Görsel künyesi yok — sosyale çıkmaz"). Aynı şart
  tetikleyicinin ve RPC'nin içinde de var — üç kapı, üçü de kendi başına
  doğru.
- **Öneri**: `hero_score ≥ 8` + künyeli + henüz işaretsizse Instagram
  çipinin yanında *"skor 9 — Instagram'a değer"* çıkıyor. Öneri, karar
  değil.
- **Toplu işaretleme**: seçim çubuğunda "Instagram'a işaretle". Yalnız
  Instagram var (Facebook zaten açık) ve yalnız işaretleme var — toplu
  kaldırma yok, kazara 30 haberin işaretini silmek sessiz bir kayıp olur.

### Sonradan işaretlemek

Tetikleyici yayın anında **bir kez** ateşleniyor. Yayından sonra anahtarı
açmak o haberi göndermiyor. Telafi: **Sosyal sekmesi → "İşaretlenmeden
yayına girenler"**. Son yedi günün yayınları, iki düğmeyle kuyruğa
atılıyor (`sosyale_gonder` RPC). Daha eskisi listede yok; onu paylaşmak
haber değil arşiv paylaşmak olur.

---

## Hız sınırları — ölçülmüş

3 Aralık 2026'da 18 karosel art arda gönderildi ve Meta'nın **uygulama
istek sınırına** takıldı (`OAuthException 4`). Karosel başına ~10 Graph
çağrısı gidiyor. Buradan:

| | Koşu başına | Günlük tavan |
|---|---|---|
| Instagram | **2** | **6** |
| Facebook | 6 | yok |

3 Aralık 2026'da önce 1/3 kondu, aynı gün 2/6 yapıldı (kullanıcı kararı).

### Bu ayar sınıra değiyor — bilerek

Koddan sayıldı, tahmin değil:

| | Graph çağrısı |
|---|---|
| Instagram haberi (3 slaytlık karosel) | 3 çocuk kap + 3 yoklama + 1 karosel + 1 yoklama + 1 yayın ≈ **10** |
| Facebook haberi | **1** |
| Instagram Story | **3** |
| Facebook Story | **2** |

Dört kuyruğun dördü de dolu bir koşu:

```
2×10 + 6×1 + 4×3 + 4×2 ≈ 46 çağrı   →   saatte dört koşu ≈ 184
```

Ölçülmüş kırılma noktası **~180** (18 karosel art arda, `OAuthException 4`).
Yani en kötü senaryo tam sınırın üstünde. Her koşuda dört kuyruğun birden
dolu olması nadir — ama olduğu gün yalnız Instagram değil **Facebook ve
Story'ler de** düşerdi.

**Bu yüzden sınıra takılan satır artık `hata` işaretlenmiyor.** Kuyruğa
geri dönüyor, `planlanan` zamanı 45 dakika ileri atılıyor ve kendiliğinden
yeniden deneniyor. Koşu da kırmızı yanmıyor: ekranda
`N satır istek sınırına takıldı, kuyrukta bekliyor` yazıyor. Ayrım
`yayinci.kisitlama_mi` içinde ve yalnız Meta'nın sınır kodlarını (#4,
#17, #32) tanıyor — içerik hatası ertelenmiyor, yoksa bozuk bir satır
sonsuza kadar kuyrukta dönerdi.

Günlük tavan dolunca da satırlar düşmüyor: `planlanan` zamanları kayan
24 saatlik pencerenin serbest kalacağı ana atılıyor.

Günde ortalama 18,9 haber yayınlanıyor. Facebook kuyruğu aynı gün
boşalıyor, Instagram kuyruğu işaretlenen sayıya bağlı — günde 6'dan fazla
işaretlenirse birikir.

---

## Çift gönderi neden olmuyor

Dört duvar üst üste:

1. `unique (haber_id, mecra)` — şemada.
2. Tetikleyici `on conflict do nothing`.
3. `zaten_gitti()` — `gonderildi` **ve** `gonderiliyor` satırını atlıyor.
4. `_defter_ac()` Graph'a gitmeden ÖNCE satırı `gonderiliyor` yapıyor.
   Süreç gönderim ortasında ölürse satır `gonderiliyor` kalıyor, kuyruk
   sorgusu onu almıyor ve panelde insan görüyor.

Dördüncüsü ölçülmüş bir olaydan geliyor: **Meta hata döndürdüğü hâlde
gönderi yayınlanıyor** (3 Aralık 2026'da 13 gönderi hata verdi ve çıktı).
Bu yüzden hata yolunda `_profilde_var()` ile profil kontrol ediliyor.

---

## Açma listesi

Üçü de elle, sırayla.

**1. ~~Göçleri uygula~~ — YAPILDI, 3 Aralık 2026**

```
20261203120000_sosyal_gonderiler.sql   ✓ uygulandı
20261203173000_sosyal_isaretler.sql    ✓ uygulandı
```

`supabase db push` ile gitti; `--dry-run` önce yalnız bu ikisinin bekçide
olduğunu doğruladı (başka oturumun bekleyen göçü yoktu).

Uygulama sonrası ölçüldü:

| Denetim | Sonuç |
|---|---|
| `sosyal_instagram` arşiv dağılımı | 1000/1000 `false` ✓ |
| `sosyal_facebook` arşiv dağılımı | 1000/1000 `true` ✓ |
| `sosyal_gonderiler` | tablo var, 0 satır ✓ |
| Onay kuyruğu sorgusu (yeni sütunlarla) | çalışıyor ✓ |
| Ana sayfa sorgusu (42 sütun) | bozulmadı ✓ |
| `sosyale_gonder` RPC | `gecersiz_mecra` / `haber_yok` doğru dönüyor ✓ |
| `sosyal_kuyrugu_bosalt.py` kuru koşu | "kuyruk boş", tavan okunuyor ✓ |
| Panel derlemesi (commit `6613ad5`) | dağıtıldı; canlı `main.dart.js` içinde `sosyal_instagram`, `sosyale_gonder` ve "İşaretlenmeden yayına girenler" var ✓ |

**HENÜZ SINANMAYAN TEK ŞEY: tetikleyicinin gerçekten ateşlenmesi.**
Sınamak için bir haberi `published` yapmak gerekiyor; bunu denemek için
canlı portala çöp haber yayınlamak gerekirdi. Tetikleyicinin VARLIĞI
kesin (göç `create trigger` ile hatasız geçti), DAVRANIŞI ilk gerçek
onayda görülecek. O onaydan sonra Sosyal sekmesinde satırın açıldığını
doğrulamak gerekiyor.

> Göç **sütun ekliyor, düşürmüyor** — yani canlı derlemeyi bozmuyor.
> `dagitim_sonrasi/OKU.md`'deki "önce dağıtım" kuralı düşürülen sütunlar
> için; burada sıra tersi ve zorunlu: önce göç, sonra dağıtım, çünkü yeni
> derleme bu iki sütunu ADIYLA istiyor.

**2. ~~Depo sırlarını ekle~~ — YAPILDI, 3 Aralık 2026** — `tarim_ai_pipeline` → Settings → Secrets and
variables → Actions:

| Sır | Değer |
|---|---|
| `SUPABASE_URL` | var (haber çekimi kullanıyor) |
| `SUPABASE_KEY` | var |
| `META_SISTEM_BELIRTECI` | `.env` içindeki sistem kullanıcısı belirteci |
| `META_SAYFA_KIMLIGI` | `1549242331599266` |
| `META_INSTAGRAM_KIMLIGI` | `17841479753717545` |

İş akışının ilk adımı sırların varlığını denetliyor: eksikse koşu
**gürültüyle** düşüyor, sessizce hiçbir şey yapmıyor. İlk kurulumda tam
bu oldu ve işe yaradı — `SUPABASE_URL` ile `SUPABASE_KEY` hat deposunda
hiç yoktu (hat elle koşuyordu, Actions'tan hiç Supabase'e bağlanmamıştı).

**İKİ KOŞU DÜŞTÜ, İKİSİ DE ÖĞRETİCİ:**

1. `setup-python` düştü: `ubuntu-latest` Ubuntu 26.04'e geçmiş ve o imaj
   için Python 3.9 yapısı yayınlanmıyor. Koşucu `ubuntu-24.04`'e
   sabitlendi (gerekçe ve ölçüm iş akışının içinde).
   **`haber-cekimi.yml` AYNI KUSURU TAŞIYOR** — `ubuntu-latest` + 3.9.
   Elle tetiklendiği için kimse görmemiş; bir sonraki tetiklemede düşer.
2. Sır denetimi düştü: iki Supabase sırrı eksikti.

Üçüncü koşu yeşil yandı.

**3. ~~Hat deposunu push'la~~ — YAPILDI, 3 Aralık 2026**

`tarim_ai_pipeline` commit `f1ca91b`, **doğrudan `main`'e**. Yazı tipleri
(Outfit-Bold + Newsreader-Regular, OFL lisanslarıyla) commit'e girdi;
olmadan slayt üretici Actions'ta `ImageFont.truetype` ile düşerdi.

> **NEDEN `main`, NEDEN ÇALIŞMA DALI DEĞİL.** GitHub Actions'ta
> `schedule:` yalnız **varsayılan daldan** ateşleniyor. İş akışı bir
> çalışma dalında kalsaydı push edilmiş olsa bile cron hiç çalışmazdı ve
> bu sessiz olurdu — Actions sekmesinde hiçbir hata görünmez, yalnız koşu
> olmaz. Yerel dal `origin/main` + tek commit'ten oluştuğu için başka
> oturumun işi binmedi.

`.gitignore`'a `.env.yedek*` ve `veri/` eklendi — `.env` yedekleri
yoksayılmıyordu ve içlerinde çalışan belirteçler var.

---

## Zamanlama Cloud Scheduler'da — GitHub'ın cron'u güvenilmez

**ÖLÇÜLDÜ, 3 Aralık 2026.** GitHub'ın `schedule:` tetiği bu depoda
çalışmıyor:

| | |
|---|---|
| `haber-cekimi` cron'u eklendi | 2 Eylül 2026, `45 4 * * *` (04:45 UTC) |
| İlk zamanlanmış koşu | **3 Kasım** — iki ay sonra |
| Koşan günler | 3–9 Kasım (7 gün) |
| Gerçekleşen saatler | 11:21 · 12:23 · 12:35 · 12:45 · 13:24 UTC |
| Gecikme | **6,5 – 8,6 saat**, her gün |

`sosyal_yayin` iş akışı `7,22,37,52 * * * *` ile eklendi ve iki buçuk
saatte tek bir zamanlanmış koşu vermedi. Aynı dakikada elle tetiklenince
**anında** koştu. Gecikip düşen yalnız `schedule:`; `workflow_dispatch`
o kuyruğa hiç girmiyor.

**Çözüm:** `functions/index.js` → `sosyalKuyrukTetigi`. Cloud Scheduler
üzerinde 15 dakikada bir koşuyor ve tek iş yapıyor — GitHub'ın
`workflow_dispatch` ucunu çağırıyor. Ağır işin yeri değişmiyor.

### Neden önce "iş var mı" diye soruyor

Her 15 dakikada koşu tetiklemek günde **96 Actions koşusu** demek; özel
depoda ayda ~2880 dakika, ücretsiz kota **2000**. Gerçek hacim günde
~20-30 satır.

Kapı `sosyal_kuyrukta_is_var()` — `security definer`, tek boolean.
İçerik sızdırmıyor; anon anahtarı `sosyal_gonderiler`i zaten okuyamıyor
(ölçüldü: anon 0 satır, servis anahtarı 17 satır).

**Tavana takılan satır kapıyı açık tutmuyor.** Gönderici günlük tavana
takıldığında o mecranın kuyruktaki satırlarının `planlanan` zamanını
pencerenin serbest kalacağı ana atıyor (kayan 24 saat: en eski gönderim
+ 24 saat). Satır kuyrukta kalıyor, iptal edilmiyor.

### Belirteç

`GITHUB_ACTIONS_BELIRTECI` — Firebase Secret Manager'da, `config.js`'te
**değil**: `tarim_app` herkese açık bir depo. Yetki en dar hâliyle
yeter: yalnız `tarim_ai_pipeline` üzerinde *Actions: Read and write*.
Belirteç süresi dolarsa fonksiyon günlüğe `401/403` yazıyor; panelde
satırlar "kuyrukta" takılı kalır, ilk bakılacak yer Functions günlüğü.

İş akışındaki `schedule:` **kaldırılmadı** — bedava yedek. Saatler sonra
da olsa ateşlenirse kuyruğu boşaltır; `concurrency` grubu çakışmayı
engelliyor.

## Zamanlama: depo kuralına istisna

Bu depoda `haber-cekimi.yml` ve `telegram-gonderimi.yml` cron'u **bilerek
kaldırmış**. Gerekçesi dosyada yazıyor: atıl bir cron GitHub tarafından
hareketsizlikten devre dışı bırakılıyor, sonra yeni bir commit gelince
yeniden etkinleşiyor ve kimsenin istemediği bir koşu kendiliğinden
ateşleniyor.

`sosyal_yayin.yml` o kuralın **tek istisnası**, çünkü durum tersi: bu işin
tamamı zamanlamaya dayanıyor, atıl kalması diye bir hâli yok — kuyruk
boşsa koşu saniyeler içinde hiçbir şey yapmadan çıkıyor.

Ama aynı mekanizmanın öteki yüzü geçerli: **depoya 60 gün commit girmezse
GitHub zamanlamayı susturuyor ve kimse haber vermiyor.** O gün gelirse
panelde haberler "kuyrukta" takılı kalır. İlk bakılacak yer Actions
sekmesi.

---

## Sorun giderme

| Belirti | Bakılacak yer |
|---|---|
| Hiçbir gönderi gitmiyor, satırlar "kuyrukta" | Actions sekmesi: zamanlama susmuş olabilir (60 gün kuralı) ya da sır eksik |
| Satır "hata", mesaj `OAuthException 4` | Uygulama istek sınırı. Kendiliğinden geçiyor; satır "Yeniden kuyruğa al" ile tekrar denenir |
| Satır "gönderiliyor"da takılı | Koşu gönderim ortasında ölmüş. **Önce mecrada gerçekten var mı diye bak**, sonra karar ver |
| Instagram günde 6'da duruyor | Tavan. `GUNLUK_TAVAN` içinde |
| Satırda "istek sınırı" yazıyor | Hata değil. 45 dk sonra kendiliğinden gider |
| Çipler her haberde kapalı | Göç uygulanmamış ya da `_kuyrukSutunlari` sütunları çekmiyor |
| Onay kuyruğu komple boş | Göç uygulanmadan dağıtım yapılmış. Göçü uygula |

### Elle koşturma

```
cd ~/tarim_ai_pipeline
python3 sosyal_kuyrugu_bosalt.py            # kuru koşu, hiçbir şey göndermez
python3 sosyal_kuyrugu_bosalt.py --gercek   # gerçekten gönderir
```

Actions'tan: **Sosyal yayın → Run workflow**.

---

## Hikâyeler → Instagram ve Facebook Story

**Portala düşen her hikâye, onay beklemeden iki mecraya da Story olarak
gidiyor.** Haber gönderisinden üç farkı var ve üçü de bilerek:

| | Haber gönderisi | Story |
|---|---|---|
| onay | editör işaretler | **yok** — hat üretir, o an gider |
| metin | açıklama + bağlantı | **yok** — her şey karenin içinde |
| bağlantı | tıklanabilir | **yok** (aşağıda) |
| durdurma | işareti kaldır | `sosyal_ayarlar` anahtarı |

### Bağlantı neden yok

Meta'nın kendi belgesi: Story çıkartmaları — link, anket, konum —
**API'den yayınlanamıyor**. Elle eklenen çıkartma çalışıyor ama
yayınlanmış bir Story sonradan düzenlenemiyor. Yani API'den çıkan Story
tıklanamaz. Kareye `tarimportali.net` basılıyor; bu kabul edilmiş bir
sınır, çözülecek bir hata değil.

### Kare nasıl üretiliyor

`src/sosyal_cikis/hikaye.py` — 1080×1920. Haberin fotoğrafı arka planda:
üstte net bant, altta aynı fotoğrafın bulanık dolgusu, metnin arkasında
ölçülerek koyulaştırılan perde. 9:16'ya kırpmak yerine bulanık dolgu
seçildi; kırpmak yatay fotoğrafın genişliğinin ~%70'ini atıyordu.

**Perde ölçülüyor, sabit değil.** Fotoğrafın parlaklığı önceden
bilinemiyor; perde, metin alanının ortalama parlaklığı eşiğin altına
inene kadar dört kademede koyulaşıyor. Başlık puntosu 46'nın altına
inmiyor — tabana dayanınca punto değil BAŞLIK kısalıyor.

**Künye zorunlu.** Habere bağlı hikâyenin künyesi yoksa Story'ye
çıkmıyor; görseli olmayan hikâye de çıkmıyor. Dosya hikâyelerinde
(`gorsel_url` dolu) künye aranmıyor — o grafiği biz üretiyoruz.

### Font yedeği — ölçülmüş tuzak

**Outfit-Bold Türk lirası işaretini çizmiyor.** `₺` (U+20BA) ve `‰`
(U+2030) o fontta boş kutu olarak çıkıyor; `€` çıkıyor. Hata sessiz:
Pillow uyarmıyor, ölçüm bir genişlik döndürüyor, kare üretiliyor ve
"80 milyon ▯" yayına gidiyor. Gerçek bir hikâye karesinde görüldü.

Çözüm `slayt.py:yaz()`: ana fontun çizemediği harf Roboto-Bold ile, aynı
taban çizgisine oturtularak çiziliyor. **Karosel slaytları da bu yoldan
geçiyor** — aynı font, aynı risk.

### Kaç tane gidiyor

Ölçüm: günde ortalama 10,1 hikâye, hikâye başına 1,09 kart → **günde
~11 Story karesi**, iki mecrada. Koşu başına 4, günlük tavan 30.

Tavan burada **görünüm değil kaçak freni**: Instagram gönderi tavanı
profil ızgarasını korumak içindi, Story ızgaraya hiç girmiyor ve 24
saatte siliniyor. 30 rakamı gerçek hacmin üç katı — normal günde
değmiyor, hat döngüye girerse durduruyor.

### Durdurma

Panel → **Sosyal** → *Hikâye hattı*. İki anahtar: Instagram Story,
Facebook Story. Anahtar **kuyruğa girişi** kesiyor, kuyrukta bekleyeni
değil; bekleyeni aşağıdaki listeden tek tek çıkarmak gerekiyor.
"Hepsini sil" yok — gitmiş sanılan bir gönderiyi sessizce yok etmek
olurdu.

Anahtar satırı yoksa **açık** sayılıyor (veritabanında, hatta ve panelde
aynı varsayım): eksik bir ayar yüzünden hattın sessizce durması,
fazladan bir gönderiden kötü.

### Süresi geçmiş hikâye gitmiyor

`portal_stories.expires_at` geçmişse satır gönderim anında iptale
düşüyor. Portalda görünmeyen bir hikâyeyi Story'ye koymak, okurun dönüp
bakacağı bir yer bırakmamak demek. Anahtar günlerce kapalı kalıp sonra
açılırsa eski içerik aniden akmıyor.

### Tekillik neden kısmi indeks değil

İlk taslak `create unique index ... where haber_id is not null` kuruyordu.
Postgres kısmi bir indeksi **ancak** `on conflict (kolonlar) where yüklem`
yazıldığında seçiyor; PostgREST'in `on_conflict` parametresi ise yalnız
kolon adı alıyor. Göndericideki upsert "no unique or exclusion constraint
matching" ile düşerdi — üstelik **haber tarafında da**, çünkü o kısıt da
kısmiye dönüşüyordu.

Düz kısıt yetiyor: `haber_id` artık null olabildiği için hikâye satırları
eski kısıta takılmıyor (SQL'de iki NULL birbirine eşit sayılmaz).
Çalışan haber tekilliğine hiç dokunulmuyor.

### Göç sırası ZORUNLU

`sosyal_kuyrugu_bosalt.py` artık `hikaye_id` ve `sira` kolonlarını
sorguluyor. Göç uygulanmadan bu dosya `main`'e giderse **yalnız
hikâyeler değil, haber kuyruğu da düşer** (ölçüldü: `42703 column does
not exist`, dört mecranın dördü).

Sıra: **önce** `supabase/migrations/20261203220000_sosyal_hikayeler.sql`,
**sonra** hat deposuna push.

### Geçmişe dönük gönderim yok

Tetikleyici `after insert`. Göçten önceki 1211 hikâye satırı kuyruğa
GİRMİYOR — yalnız bundan sonra üretilenler gidiyor.

## Sınamalar

`test/sosyal_yayin_test.dart` — 31 sınama. Zinciri denetliyor, görünümü
değil: varsayılanların yönü, `toJson`'un işaretleri taşımaması, sütun
listesi, tetikleyicinin üç yayın kapısını da yakalaması, künye şartı,
iş akışının sırları; Story tarafında satırın hangi kaynağa bağlı olduğu,
`null` haber kimliğinin `"null"` dizesine dönmemesi, tekilliğin KISMİ
İNDEKS değil düz kısıt olması, her kartın ayrı satır açması.

Hat tarafında `tests/test_story_karesi.py` — 9 sınama: font yedeği
(liranın kutu olarak çıkmaması, taban çizgisinin kaymaması, genişliğin
yedeği sayması), parlak fotoğrafta perdenin yetmesi, uzun başlığın
kareye sığması, arka plan kaynak sırasının göçteki tetikleyiciyle aynı
olması.

Bu otomasyonun kırılma biçimi sessiz: hiçbir ekran kararmıyor, hiçbir
istek düşmüyor, yalnız gönderi gitmiyor. Sınamalar o yüzden metin okuyor.
