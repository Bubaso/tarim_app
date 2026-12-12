-- ══════════════════════════════════════════════════════════════════════════
--  Birincil kaynak işareti (Faz 3) — 13 Aralık 2026
-- ──────────────────────────────────────────────────────────────────────────
--  Vizyon belgesi, kaynak kaydı: "birincil kaynak işareti: kurumun kendisi
--  mi, aktaran mı". Künye: "varsa birincil kaynağa doğrudan bağlantı".
--
--  Birincil: bilgiyi ÜRETEN kurumun kendi sitesi. Devlet (her ülkenin
--  gov/gouv/gob/go alanı, belediye), uluslararası kuruluş (.int, AB, BM
--  ailesi, FAO, OECD, Dünya Bankası, CGIAR…), üniversite (edu, ac), hakemli
--  dergi, ve kendi adına konuşan meslek kuruluşu (TZOB, TOBB, ZMO, ticaret
--  borsaları, TÜRİB, PANKOBİRLİK). Gerisi aktaran: haber siteleri, ajanslar,
--  bilim haberi siteleri (sciencedaily, phys.org).
--
--  Kural tek yerde tanımlı: bu işlev. Uygulamadaki yedek (raw_items'ı
--  olmayan eski haber) ve SSR aynı deseni taşıyor; ortak test vektörleri
--  test/birincil_kaynak_test.dart'ta.
--
--  Ölçüm (7–13 Ara, 108 ham kaynak): 6'sı birincil, hepsi il müdürlüğü ya
--  da bakanlık. Faz 4'te "kaynak gücü" bileşeni bu işlevi okur.
--
--  `resmi` alanı eski istemciler için duruyor; künye artık `birincil`e
--  bakıyor, birinciller "aynı haberi verenler"de önce geliyor.
-- ══════════════════════════════════════════════════════════════════════════

create or replace function public.kaynak_birincil_mi(p_url text)
returns boolean
language sql
immutable
parallel safe
as $$
  select coalesce(
    lower(substring(p_url from '^https?://(?:www\.)?([^/:?#]+)')) ~ (
      '((^|\.)gov(\.[a-z]{2})?|\.gob\.[a-z]{2}|\.gouv\.[a-z]{2}|\.gc\.ca|\.go\.[a-z]{2}'
      || '|\.bel\.tr|\.edu(\.[a-z]{2})?|\.ac\.[a-z]{2}|\.int|(^|\.)europa\.eu'
      || '|(^|\.)(un|fao|wfp|ifad|oecd|worldbank|imf|wto|cgiar|ifpri|unep|undp|wmo|iea|amis-outlook)\.org'
      || '|(^|\.)(tzob|tobb|zmo|tarimkredi)\.org\.tr|(^|\.)[a-z]{1,6}tb\.org\.tr|(^|\.)[a-z]+borsasi\.org\.tr'
      || '|(^|\.)(turib|pankobirlik)\.com\.tr'
      || '|(^|\.)(nature\.com|science\.org|sciencedirect\.com|cell\.com|pnas\.org|frontiersin\.org'
      || '|mdpi\.com|springer\.com|wiley\.com|plos\.org|tandfonline\.com|oup\.com|biorxiv\.org))$'),
    false)
$$;

comment on function public.kaynak_birincil_mi(text) is
  'Adres bilgiyi üreten kurumun kendisine mi ait (birincil), yoksa aktaran bir yayına mı (Faz 3).';

grant execute on function public.kaynak_birincil_mi(text) to anon, authenticated;

create or replace function public.haber_kunyesi(p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  with a as (
    select id, olay_id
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
      public.kaynak_birincil_mi(r.url) as birincil,
      (r.kaynak_zamani is not null
        and coalesce(substring(r.url from '^https?://([^/:?#]+)'), '') !~* 'tarimorman\.gov\.tr$'
        and to_char(r.kaynak_zamani at time zone 'Europe/Istanbul', 'HH24:MI:SS')
            not in ('00:00:00', '12:00:00')) as saat_kesin
    from public.raw_items r
    join a on r.article_id = a.id
       or (a.olay_id is not null
           and r.olay_id = a.olay_id
           and r.akibet = 'olaya_baglandi'
           and r.bag_gerekcesi in ('metin', 'anlam', 'kanit', 'hakem'))
    where r.url ~* '^https?://'
  ),
  ana as (
    select * from satir
    where article_id = p_id
    order by kaynak_zamani nulls last
    limit 1
  ),
  oteki as (
    select distinct on (lower(s.ad)) s.*
    from satir s
    where s.article_id is distinct from p_id
      and lower(s.ad) is distinct from (select lower(ad) from ana)
    order by lower(s.ad), s.kaynak_zamani nulls last
  ),
  secilen as (
    select * from oteki
    order by birincil desc, resmi desc, kaynak_zamani nulls last
    limit 12
  )
  select case when not exists (select 1 from a) then null else
    jsonb_build_object(
      'kaynak', (select jsonb_build_object(
                   'ad', ad, 'url', url, 'baslik', baslik, 'zaman', kaynak_zamani,
                   'saat_kesin', saat_kesin, 'resmi', resmi, 'birincil', birincil)
                 from ana),
      'digerleri', coalesce((select jsonb_agg(jsonb_build_object(
                   'ad', ad, 'url', url, 'baslik', baslik, 'zaman', kaynak_zamani,
                   'saat_kesin', saat_kesin, 'resmi', resmi, 'birincil', birincil)
                   order by birincil desc, resmi desc, kaynak_zamani nulls last)
                 from secilen), '[]'::jsonb)
    )
  end
$$;

comment on function public.haber_kunyesi(uuid) is
  'Yayımlanmış haberin künyesi: kaynak ve aynı olayı veren öteki yayınlar, birincil kaynak işaretiyle (Faz 3).';

revoke all on function public.haber_kunyesi(uuid) from public;
grant execute on function public.haber_kunyesi(uuid) to anon, authenticated;
