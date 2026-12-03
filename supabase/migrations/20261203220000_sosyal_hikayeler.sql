-- ╔══════════════════════════════════════════════════════════════════════════╗
-- ║  Portal hikâyeleri → Instagram ve Facebook Story                         ║
-- ╚══════════════════════════════════════════════════════════════════════════╝
--
-- Portala düşen her hikâye aynı anda iki mecraya Story olarak da gidiyor
-- (kullanıcı kararı, 3 Aralık 2026). Kare sunucuda üretiliyor:
-- `src/sosyal_cikis/hikaye.py`.
--
-- NEDEN AYRI TABLO DEĞİL, AYNI KUYRUK. Gönderici (`sosyal_kuyrugu_bosalt.py`)
-- mecra üzerinden genelleşmiş durumda; ayrı tablo ikinci bir gönderici,
-- ikinci bir panel sorgusu ve ikinci bir iş akışı demekti. Mecra değerine
-- `instagram_story` ve `facebook_story` eklemek yetiyor.
--
-- BEDELİ ŞEMADA: kuyruk satırı artık ya bir HABERE ya bir HİKÂYEYE bağlı.
-- `haber_id` zorunlu olmaktan çıkıyor, `hikaye_id` geliyor ve ikisinden
-- tam olarak biri dolu olmak zorunda. Tekillik için ikinci bir kısıt
-- ekleniyor; eskisine DOKUNULMUYOR (gerekçe 3. bölümde).
--
-- ÖLÇÜMLER (3 Aralık 2026):
--   · günlük hikâye satırı ortalaması      10,1
--   · satır başına kart ortalaması          1,09  → günde ~11 Story karesi
--   · yayındaki 8 satırın 8'inde arka plan var
--   · `image_url` son 400 haberin %96'sında, `story_image_url` %47'sinde
--
-- ZAMANLAMA: tetikleyici INSERT'te ateşleniyor, yani hikâye üretildiği an
-- kuyruğa giriyor. Haber onayından farkı bu — hikâyenin onayı yok, hat
-- saat başı kendi üretiyor.

begin;

-- ─── 1) kuyruk satırı artık hikâyeye de bağlanabiliyor ────────────────────

alter table public.sosyal_gonderiler
  alter column haber_id drop not null;

alter table public.sosyal_gonderiler
  add column if not exists hikaye_id uuid
    references public.portal_stories(id) on delete cascade;

-- Hikâye satırının `items` dizisindeki kaçıncı kart olduğu. Portaldaki
-- diziliş Story'de de korunuyor; ölçümde kart ortalaması 1,09, yani çoğu
-- hikâye tek kare ama olduğunda sıra önemli.
alter table public.sosyal_gonderiler
  add column if not exists sira smallint not null default 0;

comment on column public.sosyal_gonderiler.hikaye_id is
  'portal_stories satırı. haber_id ile birlikte DEĞİL, onun YERİNE dolu.';
comment on column public.sosyal_gonderiler.sira is
  'portal_stories.items dizisindeki kart sırası (0 tabanlı).';

-- Tam olarak biri dolu. Boş bir satır kuyrukta ne göndereceğini bilemez;
-- ikisi birden dolu olan satır hangi içeriğin gideceğini belirsiz bırakır.
alter table public.sosyal_gonderiler
  drop constraint if exists sosyal_gonderiler_kaynak_check;
alter table public.sosyal_gonderiler
  add constraint sosyal_gonderiler_kaynak_check
  check ((haber_id is not null) <> (hikaye_id is not null));

-- ─── 2) dört mecra ────────────────────────────────────────────────────────

alter table public.sosyal_gonderiler
  drop constraint if exists sosyal_gonderiler_mecra_check;
alter table public.sosyal_gonderiler
  add constraint sosyal_gonderiler_mecra_check
  check (mecra in ('instagram', 'facebook',
                   'instagram_story', 'facebook_story'));

-- ─── 3) ikinci tekillik ───────────────────────────────────────────────────
--
-- Eski `unique (haber_id, mecra)` OLDUĞU GİBİ KALIYOR. Haber kimliği artık
-- null olabildiği için hikâye satırları ona hiç takılmıyor: SQL'de iki NULL
-- birbirine eşit sayılmaz, yani `haber_id` boş satırlar birbiriyle
-- çakışmaz. Aynı mantık tersine de çalışıyor — haber satırlarında
-- `hikaye_id` boş, aşağıdaki kısıt onlara değmiyor.
--
-- KISMİ İNDEKS DENENDİ, VAZGEÇİLDİ. İlk taslak iki `create unique index
-- ... where ... is not null` kuruyordu. Postgres kısmi bir indeksi
-- ANCAK `on conflict (kolonlar) where yüklem` yazıldığında seçiyor;
-- PostgREST'in `on_conflict` parametresi ise yalnız kolon adı alıyor,
-- yüklem taşıyamıyor. Yani gönderici `_defter_ac`taki upsert "no unique
-- or exclusion constraint matching the ON CONFLICT specification" ile
-- düşerdi — üstelik HABER tarafında da, çünkü o kısıt da kısmiye
-- dönüşüyordu. Düz tekillik hem yetiyor hem upsert'ü bozmuyor.

alter table public.sosyal_gonderiler
  drop constraint if exists sosyal_gonderiler_hikaye_benzersiz;
alter table public.sosyal_gonderiler
  add constraint sosyal_gonderiler_hikaye_benzersiz
  unique (hikaye_id, mecra, sira);

-- ─── 4) acil kapatma anahtarı ─────────────────────────────────────────────
--
-- NEDEN GEREKLİ. Hikâye gönderimi onaydan geçmiyor: hat saat başı üretiyor,
-- tetikleyici kuyruğa atıyor, gönderici yayınlıyor. Arada insan yok. Bir
-- şey ters giderse durdurmanın tek yolu GitHub'daki iş akışını kapatmak
-- olurdu — ama o aynı zamanda haber gönderilerini de durdururdu.
--
-- Anahtar KUYRUĞA GİRİŞİ kesiyor, kuyrukta bekleyeni değil. Bekleyeni
-- panelden tek tek iptal etmek gerekiyor; "hepsini sil" demek, gitmiş
-- sanılan bir gönderiyi sessizce yok etmek demek olurdu.

create table if not exists public.sosyal_ayarlar (
  anahtar     text primary key,
  acik        boolean not null default true,
  guncellendi timestamptz not null default now()
);

insert into public.sosyal_ayarlar (anahtar, acik) values
  ('hikaye_instagram', true),
  ('hikaye_facebook',  true)
on conflict (anahtar) do nothing;

comment on table public.sosyal_ayarlar is
  'Sosyal hattın açma/kapama anahtarları. Kuyruğa GİRİŞİ keser, '
  'kuyrukta bekleyeni değil.';

alter table public.sosyal_ayarlar enable row level security;

drop policy if exists "authenticated sosyal ayar okur" on public.sosyal_ayarlar;
create policy "authenticated sosyal ayar okur"
  on public.sosyal_ayarlar for select to authenticated using (true);

drop policy if exists "authenticated sosyal ayar yazar" on public.sosyal_ayarlar;
create policy "authenticated sosyal ayar yazar"
  on public.sosyal_ayarlar for update to authenticated
  using (true) with check (true);

create or replace function public.sosyal_ayar(p_anahtar text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  -- Satır yoksa AÇIK sayılıyor: eksik bir ayar yüzünden hattın sessizce
  -- durması, fazladan bir gönderiden daha kötü.
  select coalesce((select acik from public.sosyal_ayarlar
                    where anahtar = p_anahtar), true);
$$;

-- ─── 5) haber tetikleyicisi DEĞİŞMİYOR ───────────────────────────────────
--
-- `sosyal_kuyruga_ekle()` olduğu gibi kalıyor. Tekillik kısıtı
-- değişmediği için `on conflict (haber_id, mecra) do nothing` hâlâ
-- geçerli. Çalışan ve dağıtılmış bir fonksiyonu gereksiz yere yeniden
-- yazmak, bu göçün en büyük riski olurdu.

-- ─── 6) hikâye tetikleyicisi ──────────────────────────────────────────────

create or replace function public.sosyal_hikayeyi_kuyruga_ekle()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  h          public.articles%rowtype;
  gorsel     text;
  kunye      text;
  kart_sayisi int;
  i          int;
begin
  kart_sayisi := coalesce(jsonb_array_length(new.items), 0);
  if kart_sayisi = 0 then
    return new;
  end if;

  -- Arka plan kaynağı — `hikaye.py:arkaplan_adresi` ile AYNI sıra.
  -- İki yerde durması tekrar değil: kuyruğa alınmayacak bir satırı
  -- kuyrukta hata olarak biriktirmemek için burada da eleniyor.
  if coalesce(btrim(new.gorsel_url), '') <> '' then
    gorsel := new.gorsel_url;         -- dosya hikâyesi: künye aranmıyor
    kunye  := 'yok-gerekmiyor';
  elsif new.article_id is not null then
    select * into h from public.articles where id = new.article_id;
    if found then
      gorsel := coalesce(nullif(btrim(h.story_image_url), ''),
                         nullif(btrim(h.image_url), ''));
      kunye  := nullif(btrim(h.image_credit), '');
    end if;
  end if;

  -- Görseli ya da künyesi olmayan HABER hikâyesi Story'ye çıkmıyor.
  if gorsel is null or kunye is null then
    return new;
  end if;

  for i in 0 .. kart_sayisi - 1 loop
    if public.sosyal_ayar('hikaye_facebook') then
      insert into public.sosyal_gonderiler
             (hikaye_id, sira, mecra, durum, planlanan)
      values (new.id, i, 'facebook_story', 'kuyrukta', now())
      on conflict (hikaye_id, mecra, sira) do nothing;
    end if;
    if public.sosyal_ayar('hikaye_instagram') then
      insert into public.sosyal_gonderiler
             (hikaye_id, sira, mecra, durum, planlanan)
      values (new.id, i, 'instagram_story', 'kuyrukta', now())
      on conflict (hikaye_id, mecra, sira) do nothing;
    end if;
  end loop;

  return new;
end;
$$;

comment on function public.sosyal_hikayeyi_kuyruga_ekle() is
  'portal_stories satırı açıldığında her kartı iki Story kuyruğuna atar.';

-- INSERT'te, çünkü hikâyenin onayı yok: hat üretir, o an gider.
drop trigger if exists sosyal_hikayeyi_kuyruga_al on public.portal_stories;
create trigger sosyal_hikayeyi_kuyruga_al
  after insert on public.portal_stories
  for each row
  execute function public.sosyal_hikayeyi_kuyruga_ekle();

commit;
