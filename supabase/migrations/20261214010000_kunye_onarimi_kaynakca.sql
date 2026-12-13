-- ══════════════════════════════════════════════════════════════════════════
--  Künye onarımı + araştırma haberinin kaynakçası — 14 Aralık 2026
-- ──────────────────────────────────────────────────────────────────────────
--  1. ONARIM. 20261213190000_birincil_kaynak.sql künye işlevini birincil
--     kaynak işaretiyle yeniden yazarken 20261210200000'in üç alanını
--     düşürmüştü (canlıda ölçüldü, 14 Ara gecesi):
--       · 'duzeltmeler' — habere düşülmüş tarihli düzeltme notları künyede
--         görünmüyordu (düzeltme akışının okura görünen yarısı);
--       · 'tur' ve 'guncellendi' — derleme etiketi ve güncelleme damgası;
--       · derlemenin kaynakları: derlemede 'kaynak' boş, 'digerleri'
--         derlenen kaynaklar olmalı; yeni sürüm olayın öteki yayınlarını
--         gösteriyordu.
--     Bu sürüm ikisinin birleşimi: 20261210200000'in mantığı + birincil
--     işareti ve birincil-önce sıralaması.
--
--  2. KAYNAKÇA (karşıt haber K4). Kendi araştırma haberimizin kaynakları
--     raw_items'ta yok: araştırmacı onları kendisi okudu. articles.kaynakca
--     [{ad, url, baslik, tarih, birincil}] doluysa künye 'kaynak' boş,
--     'digerleri' bu liste olur. Tür etiketi YOK (karar: normal haber +
--     zengin künye, rozet yok).
-- ══════════════════════════════════════════════════════════════════════════

alter table public.articles add column if not exists kaynakca jsonb;

comment on column public.articles.kaynakca is
  'Kendi araştırma haberimizin (karşıt haber K4) kaynakçası: [{ad, url, baslik, tarih, birincil}]. Doluysa künye bunu gösterir.';

create or replace function public.haber_kunyesi(p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  with a as (
    select id, olay_id, haber_turu, derlenen, guncellendi, kaynakca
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
    join a on (select kaynakca from a) is null
          and case when a.haber_turu = 'derleme'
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
    order by birincil desc, resmi desc, kaynak_zamani nulls last
    limit case when (select haber_turu from a) = 'derleme' then 20 else 12 end
  ),
  kaynakca as (
    select k
    from a, jsonb_array_elements(a.kaynakca) with ordinality as e(k, sira)
    where k->>'url' ~* '^https?://'
    order by coalesce((k->>'birincil')::boolean, false) desc, sira
    limit 20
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
                   'saat_kesin', saat_kesin, 'resmi', resmi, 'birincil', birincil)
                 from ana),
      'digerleri', case when (select kaynakca from a) is not null then
                   coalesce((select jsonb_agg(jsonb_build_object(
                     'ad', k->>'ad', 'url', k->>'url', 'baslik', k->>'baslik',
                     'zaman', k->>'tarih', 'saat_kesin', false,
                     'resmi', coalesce(substring(k->>'url' from '^https?://([^/:?#]+)') ~* '\.gov\.tr$', false),
                     'birincil', coalesce((k->>'birincil')::boolean, false)))
                   from kaynakca), '[]'::jsonb)
                 else coalesce((select jsonb_agg(jsonb_build_object(
                   'ad', ad, 'url', url, 'baslik', baslik, 'zaman', kaynak_zamani,
                   'saat_kesin', saat_kesin, 'resmi', resmi, 'birincil', birincil)
                   order by birincil desc, resmi desc, kaynak_zamani nulls last)
                 from secilen), '[]'::jsonb) end
    )
  end
$$;
comment on function public.haber_kunyesi(uuid) is
  'Yayımlanmış haberin künyesi: tür, güncelleme damgası, düzeltme notları, kaynak ve aynı olayı veren (derlemede derlenen, araştırma haberinde kaynakça) yayınlar; birincil kaynak işaretiyle.';

revoke all on function public.haber_kunyesi(uuid) from public;
grant execute on function public.haber_kunyesi(uuid) to anon, authenticated;
