-- ══════════════════════════════════════════════════════════════════════════
--  Düzeltme akışı (Faz 3) — 10 Aralık 2026
-- ──────────────────────────────────────────────────────────────────────────
--  Vizyon belgesi, riskler: "Tek kaynakla yanlış haber → düzeltme gerekir;
--  önlem: şeffaf künye, birincil kaynak işareti, düzeltme akışı."
--
--  Yayındaki haberde esasa ilişkin bir yanlış düzeltildiğinde okura tarihli
--  bir not düşülür: neyin yanlış olduğu ve neyin değiştiği. Yazım ya da
--  biçim düzeltmesi not almaz. Not paneldeki düzenleme formundan (yayındaki
--  haber kaydedilirken "bu bir düzeltme mi?" sorusu) ya da elle yapılan
--  düzeltmede doğrudan bu tabloya yazılır.
--
--  Okur notları `haber_kunyesi(p_id)` cevabındaki `duzeltmeler` dizisinden
--  görür (künye kartı ve SSR); tablo anon'a açık değil, işlev yalnız
--  yayımlanmış haberin notlarını veriyor.
-- ══════════════════════════════════════════════════════════════════════════

create table if not exists public.haber_duzeltmeleri (
  id          uuid primary key default gen_random_uuid(),
  article_id  uuid not null references public.articles(id) on delete cascade,
  zaman       timestamptz not null default now(),
  aciklama    text not null check (char_length(btrim(aciklama)) between 10 and 800),
  aciklama_en text,
  yazan       uuid default auth.uid(),
  created_at  timestamptz not null default now()
);

create index if not exists haber_duzeltmeleri_article_idx
  on public.haber_duzeltmeleri (article_id, zaman);

alter table public.haber_duzeltmeleri enable row level security;

drop policy if exists "editor duzeltmeleri okur" on public.haber_duzeltmeleri;
create policy "editor duzeltmeleri okur" on public.haber_duzeltmeleri
  for select to authenticated using (true);
drop policy if exists "editor duzeltme yazar" on public.haber_duzeltmeleri;
create policy "editor duzeltme yazar" on public.haber_duzeltmeleri
  for insert to authenticated with check (true);
drop policy if exists "editor duzeltme degistirir" on public.haber_duzeltmeleri;
create policy "editor duzeltme degistirir" on public.haber_duzeltmeleri
  for update to authenticated using (true) with check (true);

grant select, insert, update on public.haber_duzeltmeleri to authenticated;
-- Okur notları yalnız işlevden görür; Supabase'in varsayılan anon yetkisi
-- (RLS yüzünden zaten boş dönerdi) açıkça kaldırılıyor.
revoke all on public.haber_duzeltmeleri from anon;

-- Künye: düzeltme notları da dönüyor. Gövde 20261210160000_haber_turleri.sql
-- ile aynı; tek fark `duzeltmeler` alanı.
create or replace function public.haber_kunyesi(p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  with a as (
    select id, olay_id, haber_turu, derlenen, guncellendi
    from public.articles
    where id = p_id and status = 'published'
  ),
  satir as (
    select
      r.article_id,
      r.kaynak_zamani,
      coalesce(nullif(btrim(r.kaynak), ''),
               substring(r.url from '^https?://(?:www\.)?([^/:?#]+)')) as ad,
      r.url,
      nullif(btrim(r.baslik), '') as baslik,
      coalesce(substring(r.url from '^https?://([^/:?#]+)') ~* '\.gov\.tr$', false) as resmi,
      (r.kaynak_zamani is not null
        and coalesce(substring(r.url from '^https?://([^/:?#]+)'), '') !~* 'tarimorman\.gov\.tr$'
        and to_char(r.kaynak_zamani at time zone 'Europe/Istanbul', 'HH24:MI:SS')
            not in ('00:00:00', '12:00:00')) as saat_kesin
    from public.raw_items r
    join a on case when a.haber_turu = 'derleme'
                   then r.url = any(a.derlenen)
                   else r.article_id = a.id
                     or (a.olay_id is not null
                         and r.olay_id = a.olay_id
                         and r.akibet = 'olaya_baglandi'
                         and r.bag_gerekcesi in ('metin', 'anlam', 'kanit', 'hakem'))
              end
    where r.url ~* '^https?://'
  ),
  ana as (
    select * from satir
    where article_id = p_id
      and (select haber_turu from a) <> 'derleme'
    order by kaynak_zamani nulls last
    limit 1
  ),
  oteki as (
    select distinct on (lower(s.ad)) s.*
    from satir s
    where (s.article_id is distinct from p_id or (select haber_turu from a) = 'derleme')
      and lower(s.ad) is distinct from (select lower(ad) from ana)
    order by lower(s.ad), s.kaynak_zamani nulls last
  ),
  secilen as (
    select * from oteki
    order by resmi desc, kaynak_zamani nulls last
    limit case when (select haber_turu from a) = 'derleme' then 20 else 12 end
  )
  select case when not exists (select 1 from a) then null else
    jsonb_build_object(
      'tur', (select haber_turu from a),
      'guncellendi', (select guncellendi from a),
      'duzeltmeler', coalesce((select jsonb_agg(jsonb_build_object(
                   'zaman', d.zaman, 'aciklama', d.aciklama,
                   'aciklama_en', d.aciklama_en) order by d.zaman)
                 from public.haber_duzeltmeleri d
                 where d.article_id = p_id), '[]'::jsonb),
      'kaynak', (select jsonb_build_object(
                   'ad', ad, 'url', url, 'baslik', baslik, 'zaman', kaynak_zamani,
                   'saat_kesin', saat_kesin, 'resmi', resmi)
                 from ana),
      'digerleri', coalesce((select jsonb_agg(jsonb_build_object(
                   'ad', ad, 'url', url, 'baslik', baslik, 'zaman', kaynak_zamani,
                   'saat_kesin', saat_kesin, 'resmi', resmi)
                   order by resmi desc, kaynak_zamani nulls last)
                 from secilen), '[]'::jsonb)
    )
  end
$$;

grant execute on function public.haber_kunyesi(uuid) to anon, authenticated;
