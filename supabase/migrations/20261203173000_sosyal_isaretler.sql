-- ╔══════════════════════════════════════════════════════════════════════════╗
-- ║  Sosyal işaretler ve yayın tetikleyicisi                                 ║
-- ╚══════════════════════════════════════════════════════════════════════════╝
--
-- NEDEN TETİKLEYİCİ, NEDEN PANEL DÜĞMESİ DEĞİL. Haberin `published` olmasının
-- ÜÇ kapısı var ve ikisi onay düğmesine uğramıyor:
--
--   1. tek onay      → `approveArticle`
--   2. toplu onay    → `topluOnayla`          (ayrı kod yolu)
--   3. zamanlanmış   → `zamanlanmislari_yayinla()`  (TAMAMEN POSTGRES İÇİNDE)
--
-- Üçüncüsü belirleyici: "yarın 09:00'da çıksın" denen haber veritabanının
-- kendi içinde yayına giriyor, o anda istemcide çalışan hiçbir kod yok.
-- Düğmeye takılan bir otomasyon o haberleri SESSİZCE atlardı. Tetikleyici
-- üç kapıyı da yapısı gereği yakalıyor; hangisinden geldiğini bilmesine
-- gerek yok.
--
-- İKİ MECRA, İKİ VARSAYILAN (kullanıcı kararı, 3 Aralık 2026). Ölçüm: günde
-- ortalama 18,9 haber yayınlanıyor.
--
--   Facebook  → varsayılan AÇIK. Bir haber sayfasının günde 19 bağlantı
--               paylaşması olağan; işaretleme yükü sıfır olmalı.
--   Instagram → varsayılan KAPALI. Günde 19 kare ızgarayı çöplüğe çevirir
--               ve erişimi düşürür. Yalnız işaretlenen gider.
--
-- KÜNYESİZ HABER SOSYALE ÇIKMAZ. Portalın kuralı; burada şemaya yazılıyor.
-- Ölçüm: son 14 günün 265 haberinden yalnız 2'sinin künyesi boş, yani şart
-- kimseyi engellemiyor, yalnız kazayı önlüyor.

alter table public.articles
  add column if not exists sosyal_instagram boolean not null default false;
alter table public.articles
  add column if not exists sosyal_facebook  boolean not null default true;

comment on column public.articles.sosyal_instagram is
  'Yayına alınınca Instagram karoseli çıksın mı. Varsayılan kapalı: '
  'günlük hacim ızgara için fazla, seçimi editör yapıyor.';
comment on column public.articles.sosyal_facebook is
  'Yayına alınınca Facebook bağlantı gönderisi çıksın mı. Varsayılan açık.';


-- ─── kuyruğa ekleme ────────────────────────────────────────────────────────
--
-- `security definer`: tetikleyici `zamanlanmislari_yayinla()` içinden de
-- ateşleniyor ve o fonksiyonu `anon` çağırabiliyor. Satırı açan rolün
-- `sosyal_gonderiler` üzerinde hakkı olması gerekmiyor.

create or replace function public.sosyal_kuyruga_ekle()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- Gönderilemeyecek haberi kuyruğa almıyoruz: kuyrukta hata olarak
  -- birikmesindense hiç girmemesi doğru. Üç şart da sosyal tarafın
  -- değil portalın kuralı.
  if coalesce(btrim(new.title), '') = ''
     or coalesce(btrim(new.image_url), '') = ''
     or coalesce(btrim(new.image_credit), '') = '' then
    return new;
  end if;

  if coalesce(new.sosyal_facebook, false) then
    insert into public.sosyal_gonderiler (haber_id, mecra, durum, planlanan)
    values (new.id, 'facebook', 'kuyrukta', now())
    on conflict (haber_id, mecra) do nothing;
  end if;

  if coalesce(new.sosyal_instagram, false) then
    insert into public.sosyal_gonderiler (haber_id, mecra, durum, planlanan)
    values (new.id, 'instagram', 'kuyrukta', now())
    on conflict (haber_id, mecra) do nothing;
  end if;

  return new;
end;
$$;

comment on function public.sosyal_kuyruga_ekle() is
  'articles.status published olduğunda sosyal kuyruğuna satır açar. '
  'Üç yayın kapısını da (tek onay, toplu onay, zamanlanmış yayın) yakalar.';

drop trigger if exists sosyal_kuyruga_al on public.articles;
create trigger sosyal_kuyruga_al
  after update of status on public.articles
  for each row
  when (new.status = 'published' and old.status is distinct from 'published')
  execute function public.sosyal_kuyruga_ekle();


-- ─── elle kuyruğa atma ─────────────────────────────────────────────────────
--
-- NEDEN GEREKLİ. Tetikleyici yayın anında BİR KEZ ateşleniyor. Editör
-- işaretlemeyi unutup sonradan anahtarı açarsa hiçbir şey olmaz — anahtar
-- bir sonraki yayın için okunur, bu haber için değil. Yayınlanmış haber
-- listesindeki "Sosyale gönder" düğmesi bu boşluğu kapatıyor.
--
-- `hata` ve `iptal` satırları yeniden kuyruğa alınıyor; `gonderildi`
-- olanlara dokunulmuyor. Tekrar göndermek isteniyorsa önce satır elle
-- silinmeli — kazara ikinci gönderi, eksik gönderiden pahalı.

create or replace function public.sosyale_gonder(p_haber uuid, p_mecra text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  h public.articles%rowtype;
  mevcut text;
begin
  if p_mecra not in ('instagram', 'facebook') then
    return 'gecersiz_mecra';
  end if;

  select * into h from public.articles where id = p_haber;
  if not found then
    return 'haber_yok';
  end if;
  if h.status <> 'published' then
    return 'yayinda_degil';
  end if;
  if coalesce(btrim(h.image_url), '') = ''
     or coalesce(btrim(h.image_credit), '') = '' then
    return 'gorsel_ya_da_kunye_yok';
  end if;

  select durum into mevcut from public.sosyal_gonderiler
   where haber_id = p_haber and mecra = p_mecra;

  if mevcut = 'gonderildi' then
    return 'zaten_gonderildi';
  elsif mevcut in ('kuyrukta', 'gonderiliyor') then
    return 'zaten_kuyrukta';
  elsif mevcut is null then
    insert into public.sosyal_gonderiler (haber_id, mecra, durum, planlanan)
    values (p_haber, p_mecra, 'kuyrukta', now());
  else
    update public.sosyal_gonderiler
       set durum = 'kuyrukta', planlanan = now(), hata = null
     where haber_id = p_haber and mecra = p_mecra;
  end if;

  return 'kuyruga_alindi';
end;
$$;

grant execute on function public.sosyale_gonder(uuid, text) to authenticated;
