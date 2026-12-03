-- ╔══════════════════════════════════════════════════════════════════════════╗
-- ║  Sosyal çıkış kaydı — portaldan Instagram ve Facebook'a                  ║
-- ╚══════════════════════════════════════════════════════════════════════════╝
--
-- `src/sosyal` (Tarladan Paylaşım) dışarıdan içeri alıyordu. Bu tablo ters
-- yönü tutuyor: portalda yayımlanmış haberin mecralara gidişini.
--
-- TABLONUN ASIL İŞİ TEKRARI ÖNLEMEK. Hat gün içinde birden çok kez koşuyor;
-- "bu haberi attık mı" sorusunun cevabı bellekte değil veritabanında
-- durmalı. `unique (haber_id, mecra)` bunu şemanın kendisine yazıyor —
-- kodda bir kontrol unutulsa bile aynı haber aynı mecraya iki kez
-- gidemiyor.
--
-- NEDEN SATIR ÖNCE 'bekliyor' YAZILIYOR. Gönderim iki ağ çağrısı (kap
-- oluştur → yayımla) ve arada süreç ölebilir. Satır önce açılıyor, sonra
-- gönderiliyor: ölüm anında kayıt 'bekliyor' kalıyor ve insan ne olduğunu
-- görebiliyor. Önce gönderip sonra yazsaydık, çöken koşu yayımlanmış ama
-- kaydı olmayan bir gönderi bırakırdı — bir sonraki koşu onu tekrar atardı.
--
-- `dis_kimlik` mecranın verdiği gönderi kimliği. Sonradan silmek, ölçmek
-- ya da "gerçekten gitmiş mi" diye bakmak için tek çıpa bu.
--
-- HATA METNİ SAKLANIYOR. Meta hatayı 200 gövdesinde döndürüyor ve mesajı
-- çoğu zaman tek açıklama oluyor; günlüğe yazıp unutmak yerine satırda
-- duruyor.

create table if not exists public.sosyal_gonderiler (
  id            uuid primary key default gen_random_uuid(),
  haber_id      uuid not null references public.articles(id) on delete cascade,
  mecra         text not null
                check (mecra in ('instagram', 'facebook')),
  -- KUYRUK DURUMU. Beş hâl, ikisi geçici:
  --   kuyrukta     → sıraya girdi, henüz denenmedi
  --   gonderiliyor → deneme başladı; süreç burada ölürse insan görür
  --   gonderildi   → mecrada duruyor
  --   hata         → denendi, olmadı; `hata` alanı sebebi taşıyor
  --   iptal        → yayından geri çekildi ya da işaret kapatıldı
  durum         text not null default 'kuyrukta'
                check (durum in ('kuyrukta', 'gonderiliyor', 'gonderildi',
                                 'hata', 'iptal')),
  -- Mecranın döndürdüğü gönderi kimliği. 'gonderildi' ise dolu olmalı.
  dis_kimlik    text,
  -- Instagram bayt kabul etmiyor, açık adres istiyor; ürettiğimiz karenin
  -- depodaki adresi burada duruyor. Facebook satırlarında NULL.
  kare_adresi   text,
  -- Gönderilen açıklama metni. Aynı haber için metin sonradan değişirse
  -- ne gittiğini bilmek gerekiyor.
  metin         text,
  hata          text,
  -- Kaç sayfalık gönderi gitti. Tek kare 1, karosel 3-5. Hangi haberin
  -- karosel olduğunu sonradan sormanın tek yolu bu.
  sayfa_sayisi  smallint not null default 1,
  -- Gönderinin en erken çıkabileceği an. Kullanıcı kararı (3 Aralık 2026):
  -- bekleme penceresi YOK, satır `now()` ile açılıyor. Alan yine de
  -- duruyor; hız sınırına takılan bir satırı ileri atmanın tek yolu bu.
  planlanan     timestamptz not null default now(),
  gonderildi_at timestamptz,
  olusturuldu   timestamptz not null default now(),
  unique (haber_id, mecra)
);

create index if not exists sosyal_gonderiler_durum_idx
  on public.sosyal_gonderiler (durum, olusturuldu desc);
create index if not exists sosyal_gonderiler_haber_idx
  on public.sosyal_gonderiler (haber_id);
-- Göndericinin tek sorgusu: "vakti gelmiş, henüz gitmemiş olanlar".
create index if not exists sosyal_gonderiler_kuyruk_idx
  on public.sosyal_gonderiler (mecra, planlanan)
  where durum = 'kuyrukta';

-- ─── RLS ───────────────────────────────────────────────────────────────────
-- Bu tabloda okura ait hiçbir şey yok: yayın hattının iç defteri.
-- `anon` için politika AÇILMIYOR, yani anonim okuma da yazma da kapalı.
-- Hat servis anahtarıyla yazıyor (RLS'i aşıyor); panel authenticated.

alter table public.sosyal_gonderiler enable row level security;

drop policy if exists "authenticated sosyal gonderileri okur"
  on public.sosyal_gonderiler;
create policy "authenticated sosyal gonderileri okur"
  on public.sosyal_gonderiler for select
  to authenticated using (true);

drop policy if exists "authenticated sosyal gonderi yazar"
  on public.sosyal_gonderiler;
create policy "authenticated sosyal gonderi yazar"
  on public.sosyal_gonderiler for all
  to authenticated using (true) with check (true);
