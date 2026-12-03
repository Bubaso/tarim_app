# Sosyal Yayın Otomasyonu — Değerlendirme ve Teklif

**3 Aralık 2026.** Hayal ettiğin şey doğru: *panelde işaretle, onayda kendiliğinden gitsin.*
Teklifim o. Ama kurmadan önce üç yerde durmak gerekiyor — ikisi hayalin kendisinde değil,
onu bağlayacağımız yerde.

---

## 1 · Kritik değerlendirme

### 1.1 "Onay düğmesi tetiklesin" — yanlış kanca

Haberin `published` olmasının **üç kapısı** var ve ikisi onay düğmesine hiç uğramıyor:

| Kapı | Nerede | Düğmeye uğruyor mu |
|---|---|---|
| Tek onay | `home_repository.dart` → `approveArticle` | evet |
| **Toplu onay** | `home_repository.dart` → `topluOnayla` | hayır, ayrı yol |
| **Zamanlanmış yayın** | `zamanlanmislari_yayinla()` — **tamamen Postgres içinde** | hayır, istemci kodu hiç koşmuyor |

Üçüncüsü belirleyici: "yarın 09:00'da çıksın" denen haber veritabanının kendi içinde yayına
giriyor; Flutter tarafında o anda çalışan **hiçbir kod yok**. Onay düğmesine takılan bir
otomasyon o haberleri sessizce atlardı — ve atladığı fark edilmezdi.

**Doğru kanca veritabanı tetikleyicisi.** `articles.status` `published` olduğunda ateşlenen bir
trigger üç kapıyı da yapısı gereği yakalar. Hangi yoldan geldiğini bilmesine gerek yok.

### 1.2 "Anında gitsin" — tehlikeli

Ölçüm (son 14 gün): **günde ortalama 18,9 haber yayınlanıyor**, zirve günü 35.
Toplu onayda 20 haber tek tuşla yayına giriyor.

Anında tetikleme, o tuşa basıldığında **saniyeler içinde 20 gönderi** demek. Bugün kurulmuş,
sıfır takipçili bir hesap için bu Meta'nın spam deseninin tarifi. Araya **kuyruk** ve
**hız sınırı** girmeli.

Kuyruğun ikinci faydası daha değerli: **yanlışlıkla onaylanan haber.** Panelden yayına alıp
"olmadı" deyip geri çektiğin bir haber, anında tetiklemede çoktan Instagram'a gitmiş olurdu.
Kuyrukta **10 dakikalık bekleme penceresi** varsa, geri çekersen hiç gitmez.

### 1.3 Varsayılan, mekanizmadan önemli

İki mecra aynı şey değil:

- **Facebook** — günde 19 bağlantı gönderisi bir haber sayfası için normal. Zaten yaptığımız iş
  bu. **Varsayılan açık** olmalı; işaretleme yükü olmamalı.
- **Instagram** — günde 19 kare ızgarayı çöplüğe çevirir, erişimi de düşürür.
  Skor ≥ 8 süzgeci bile **günde 6,4 haber** bırakıyor, o da çok.
  **Yalnız işaretlenen gitmeli**, günde **3 üst sınırla**.

Yani tek bir "sosyale gönder" kutusu yetmiyor; iki ayrı işaret gerekiyor. Yükü de doğru yere
koyuyor: yönetici her haber için değil, **yalnız Instagram'a çıkacaklar için** bir şey yapıyor.

### 1.4 Nerede koşacak — üç seçenek, biri uygun

| Yer | Neden olmaz / olur |
|---|---|
| **Mac (hat)** | Haber çekme hattı elle tetikleniyor, makine her zaman açık değil. Gece onaylanan haber sabaha kadar bekler. **Olmaz.** |
| **Cloud Functions** | Kare üretici Python + Pillow + gömülü font. Node'a taşımak, ölçülmüş ve çalışan bir şeyi yeniden yazmak demek. **Gereksiz.** |
| **GitHub Actions** | `generate_stories.yml` zaten saatlik koşuyor ve çalışıyor. Python var, kare kodu var, font var. **Bu.** |

**Ama hangi depoda — kritik.** `tarim_app` **herkese açık** (ölçüldü: GitHub API 200 dönüyor).
Hiç dolmayan Meta belirtecini açık bir deponun iş akışına bağlamak, patlama yarıçapını
gereksiz büyütür. `tarim_ai_pipeline` **gizli** ve sosyal kodun tamamı zaten orada.
**İş akışı gizli depoya.**

### 1.5 GitHub cron'u dakik değil

`generate_stories.yml` saat başında koşuyor ve bu kabul edilebilir, çünkü hikâye birkaç dakika
geç üretilse bir şey olmuyor. Sosyalde de öyle — ama saat başı GitHub'ın en yoğun anı ve
zamanlanmış iş akışları orada **5–15 dakika gecikebiliyor**. Dakikayı kaydırmak bedava:
`7,22,37,52 * * * *`.

### 1.6 Görünmezlik riski

Otomasyonun en sinsi hâli: işaretleme yapılmıyor, kuyruk boş, hiçbir şey gitmiyor ve
**kimse fark etmiyor**. Panelde kuyruğun ve hataların görünmesi, otomasyonun kendisi kadar
gerekli.

---

## 2 · Teklif — dört katman

```
  PANEL                VERİTABANI                GITHUB ACTIONS          META
  ─────                ──────────                ──────────────          ────
  işaret koy  ──┐
                │   articles.sosyal_instagram
  onayla ───────┼─→ status='published'
                │         │
                │         ├─ TRIGGER ──→ sosyal_gonderiler
                │         │              durum='beklemede'
                │         │              planlanan=now()+10dk
                │         │                      │
  Sosyal sekmesi ←───────────────────────────────┤
  (kuyruk/hata)           │                      │
                          │          15 dakikada bir ──→ kuyruğu boşalt ──→ IG / FB
                          │                                    │
                          └────────── durum='gonderildi' ←──────┘
```

### Katman 1 — İşaretleme (panel)

`articles` tablosuna iki alan:

```sql
alter table articles add column sosyal_instagram boolean not null default false;
alter table articles add column sosyal_facebook  boolean not null default true;
```

Onay kuyruğundaki kartın üstüne iki küçük anahtar. Instagram anahtarı kapalı geliyor;
**skor ≥ 8 ve fotoğrafı ve künyesi olan** haberlerde yanında soluk bir "önerilir" işareti
çıkıyor. İşaret öneri, karar değil — seçimi yönetici yapıyor.

> Künye şartı pazarlık dışı: künyesi olmayan haber sosyale çıkmaz. Ölçtüm, son 14 günün
> 265 haberinden yalnız 2'sinin künyesi boş; yani bu şart kimseyi engellemiyor, sadece
> kazayı önlüyor.

### Katman 2 — Kuyruk (veritabanı)

Bekleyen `sosyal_gonderiler` göçü artık **zorunlu**: `unique (haber_id, mecra)` ikinci kez
göndermenin tek gerçek kilidi.

Üstüne tetikleyici:

```sql
create trigger sosyal_kuyruga_al
  after update of status on articles
  for each row
  when (new.status = 'published' and old.status is distinct from 'published')
  execute function sosyal_kuyruga_ekle();
```

Fonksiyon, haberin işaretlerine bakıp satır açıyor. Açmama şartları: görsel yok, künye yok,
başlık yok, ya da o mecra için işaret kapalı.

`planlanan_zaman = now() + interval '10 minutes'` — geri çekme penceresi.

### Katman 3 — Gönderici (GitHub Actions, **gizli depoda**)

`.github/workflows/sosyal_yayin.yml`, `7,22,37,52 * * * *`, `concurrency` ile üst üste
binmesin.

`sosyal_kuyrugu_bosalt.py`, koşu başına:

| Mecra | Koşu başına | Günlük tavan | Aralık |
|---|---|---|---|
| Facebook | 6 | yok (haber sayısı kadar) | 15 sn |
| Instagram | 1 | **3** | koşular arası zaten 15 dk |

Instagram'ın koşu başına 1 olması kasıtlı: 15 dakikada bir tek gönderi, insan temposu.
Günlük tavan dolunca kuyrukta bekleyenler **ertesi güne** kalıyor, düşmüyor.

Sırlar (gizli depoda): `META_SISTEM_BELIRTECI`, `META_SAYFA_KIMLIGI`,
`META_INSTAGRAM_KIMLIGI`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`.

### Katman 4 — Görünürlük (panel)

Panelde "Sosyal" sekmesi: bekleyen / gönderilen / hata, gönderinin bağlantısı, hatalı olanı
yeniden kuyruğa atma düğmesi. Üç sayı yeter; mesele raporlama değil, **otomasyonun sessizce
durduğunun fark edilmesi**.

---

## 3 · Bu teklifin kabul ettiği sınırlar

- **Geri tarih yok.** Facebook Sayfası bugün kurulduğu için Meta kuruluştan önceki tarihi
  kabul etmiyor (ölçüldü). Bundan sonraki haberler zaten günü gününe gideceği için bu
  otomasyonu etkilemiyor.
- **Sabit yorum elle.** Graph API'de Instagram'a yorum yazma ve sabitleme uç noktası yok.
  Hat metni hazırlıyor, sabitlemeyi sen yapıyorsun.
- **15 dakikalık gecikme.** Haber yayına girdikten en erken 10, en geç ~25 dakika sonra
  sosyale düşüyor. Son dakika haberinde bu uzun; istersen `ozel_bolum='son_dakika'` için
  pencereyi 0'a indiren bir dal eklenebilir.

---

## 4 · Senin kararını bekleyen üç şey

1. **Facebook varsayılan açık mı?** Ben açık öneriyorum — günde 19 bağlantı bir haber
   sayfası için normal ve işaretleme yükü sıfır olur. Kapalı istersen her haber için
   işaret gerekir.
2. **Instagram günlük tavanı 3 mü?** Ölçüm skor ≥ 8'de günde 6,4 haber bırakıyor; 3 bana
   ızgara için doğru yoğunluk görünüyor.
3. **10 dakikalık geri çekme penceresi** — kabul mü, yoksa haber yayına girer girmez
   sosyale de gitsin mi?

Üçüne de "senin dediğin gibi" dersen kurmaya başlarım.
