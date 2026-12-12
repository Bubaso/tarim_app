-- ══════════════════════════════════════════════════════════════════════════
--  Karşıt haber masası — K0 zemini (13 Aralık 2026)
-- ──────────────────────────────────────────────────────────────────────────
--  Kara listedeki bir yayının tarım haberlerini tarayıp iddialarını birincil
--  kaynaklarla sınayan, doğruyu muhatabını anmadan yazan hattın tabloları.
--  Kararlar: tarim_ai_pipeline/src/karsit/README.md.
--
--  AKIŞ: tarama → aday (hakem puanı, gerekçe) → delil zinciri → taslak
--  → editör onayı → articles. Onlardan hiçbir haber haber hattına (raw_items)
--  girmez; bu tablolar yalnız "hangi konuya bakmalıyız" işaretini tutar.
--
--  HAM METİN GEÇİCİDİR. `karsit_adaylar.ham_metin` hakem için tutulur,
--  hakem iddia özetini yazınca silinir; tarayıcı 72 saatten eski ham
--  metni her koşuda ayrıca siler. Yazar ajanı bu alanı hiç okumaz.
--
--  Yetki: hat servis anahtarıyla yazar; editör (authenticated) okur ve
--  durum günceller; anon hiçbir şey görmez.
-- ══════════════════════════════════════════════════════════════════════════

create table if not exists public.karsit_taramalar (
  id          uuid primary key default gen_random_uuid(),
  baslatan    uuid,
  tetik       text not null default 'elle' check (tetik in ('elle', 'panel', 'plan')),
  baslangic   timestamptz not null default now(),
  bitis       timestamptz,
  durum       text not null default 'kosuyor'
              check (durum in ('kosuyor', 'bitti', 'hata')),
  ozet        jsonb not null default '{}'::jsonb,
  hata        text
);

create table if not exists public.karsit_adaylar (
  id               uuid primary key default gen_random_uuid(),
  kanal            text not null check (kanal in ('site', 'instagram')),
  dis_kimlik       text not null,
  adres            text not null,
  instagram_adres  text,
  baslik           text,
  yayin_zamani     timestamptz,
  kategori         text,
  vitrinde         boolean not null default false,
  ilk_tarama       uuid references public.karsit_taramalar(id) on delete set null,
  son_tarama       uuid references public.karsit_taramalar(id) on delete set null,
  ilk_gorulme      timestamptz not null default now(),
  son_gorulme      timestamptz not null default now(),
  ham_metin        text,
  ham_silindi      timestamptz,
  iddia_ozeti      jsonb,
  suphe            smallint check (suphe between 0 and 100),
  onem             smallint check (onem between 0 and 100),
  turler           text[] not null default '{}',
  gerekce          text,
  masada           boolean not null default false,
  durum            text not null default 'yeni'
                   check (durum in ('yeni', 'arastirmada', 'dogru_kapandi',
                                    'dogru_derin', 'taslakta', 'yayinlandi',
                                    'elendi')),
  durum_notu       text,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  unique (kanal, dis_kimlik)
);

create index if not exists karsit_adaylar_masa_idx
  on public.karsit_adaylar (masada, durum, suphe desc nulls last);
create index if not exists karsit_adaylar_son_tarama_idx
  on public.karsit_adaylar (son_tarama);

create table if not exists public.karsit_deliller (
  id          uuid primary key default gen_random_uuid(),
  aday_id     uuid not null references public.karsit_adaylar(id) on delete cascade,
  sira        smallint not null default 1,
  iddia       text not null,
  hukum       text not null
              check (hukum in ('dogru', 'eksik', 'carpitilmis', 'abartili',
                               'eski', 'dogrulanamadi')),
  gerekce     text,
  deliller    jsonb not null default '[]'::jsonb,
  created_at  timestamptz not null default now()
);

create index if not exists karsit_deliller_aday_idx
  on public.karsit_deliller (aday_id, sira);

create table if not exists public.karsit_taslaklar (
  id          uuid primary key default gen_random_uuid(),
  aday_id     uuid not null references public.karsit_adaylar(id) on delete cascade,
  surum       smallint not null default 1,
  baslik      text,
  govde       text,
  rakamlar    jsonb not null default '[]'::jsonb,
  kaynakca    jsonb not null default '[]'::jsonb,
  denetim     jsonb,
  durum       text not null default 'taslak'
              check (durum in ('taslak', 'denetimde', 'geri', 'onayda',
                               'yayinlandi', 'reddedildi')),
  article_id  uuid references public.articles(id) on delete set null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create index if not exists karsit_taslaklar_aday_idx
  on public.karsit_taslaklar (aday_id, surum desc);

-- updated_at
create or replace function public.karsit_guncellendi()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists karsit_adaylar_guncellendi on public.karsit_adaylar;
create trigger karsit_adaylar_guncellendi before update on public.karsit_adaylar
  for each row execute function public.karsit_guncellendi();
drop trigger if exists karsit_taslaklar_guncellendi on public.karsit_taslaklar;
create trigger karsit_taslaklar_guncellendi before update on public.karsit_taslaklar
  for each row execute function public.karsit_guncellendi();

-- Yetki
alter table public.karsit_taramalar enable row level security;
alter table public.karsit_adaylar   enable row level security;
alter table public.karsit_deliller  enable row level security;
alter table public.karsit_taslaklar enable row level security;

drop policy if exists "editor karsit taramalari okur" on public.karsit_taramalar;
create policy "editor karsit taramalari okur" on public.karsit_taramalar
  for select to authenticated using (true);

drop policy if exists "editor karsit adaylari okur" on public.karsit_adaylar;
create policy "editor karsit adaylari okur" on public.karsit_adaylar
  for select to authenticated using (true);
drop policy if exists "editor karsit aday durumu" on public.karsit_adaylar;
create policy "editor karsit aday durumu" on public.karsit_adaylar
  for update to authenticated using (true) with check (true);

drop policy if exists "editor karsit delilleri okur" on public.karsit_deliller;
create policy "editor karsit delilleri okur" on public.karsit_deliller
  for select to authenticated using (true);

drop policy if exists "editor karsit taslaklari okur" on public.karsit_taslaklar;
create policy "editor karsit taslaklari okur" on public.karsit_taslaklar
  for select to authenticated using (true);
drop policy if exists "editor karsit taslak durumu" on public.karsit_taslaklar;
create policy "editor karsit taslak durumu" on public.karsit_taslaklar
  for update to authenticated using (true) with check (true);

grant select on public.karsit_taramalar, public.karsit_deliller to authenticated;
grant select, update on public.karsit_adaylar, public.karsit_taslaklar to authenticated;
-- Editör ham metni okuyamaz: masada iddia özeti ve adres yeterli.
revoke select (ham_metin) on public.karsit_adaylar from authenticated;

revoke all on public.karsit_taramalar, public.karsit_adaylar,
              public.karsit_deliller, public.karsit_taslaklar from anon;
