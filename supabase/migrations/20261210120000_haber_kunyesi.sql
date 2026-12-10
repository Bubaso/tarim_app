-- ══════════════════════════════════════════════════════════════════════════
--  Haber künyesi (Faz 3) — 10 Aralık 2026
-- ──────────────────────────────────────────────────────────────────────────
--  Haber sayfası okura üç şey gösteriyor: haberin kaynağı (adı, bağlantısı,
--  kaynağın kendi başlığı ve yayın saati), aynı olayı veren öteki yayınlar
--  ve aralarında resmî bir kaynak varsa o.
--
--  Veri `raw_items`te duruyor (haber hattının ham kaydı, 8 Aralık 2026'dan
--  beri). Tablo yalnız panele açık; bu işlev okura YALNIZ yayımlanmış bir
--  haberin künyesini ve yalnız şu alanları veriyor: ad, bağlantı, başlık,
--  saat. Kaynak metni (`metin`) ve hattın iç kayıtları dışarı çıkmıyor.
--
--  "AYNI OLAYI VERENLER" YALNIZ GÜÇLÜ BAĞLARDAN. Ölçüldü (10 Ara, yayındaki
--  haberler): metin imzası, anlam, kanıt ve hakem bağlarının hepsi doğru
--  olaya bağlanmıştı. Yerel "program serisi" bağı (`seri`) ise 16 kaynaklı
--  ÇKS olayına üç başka haberi de bağlamıştı (Büyük Menderes'te ürün deseni,
--  bir ziraat odası başkanının değerlendirmesi…). Okura yanlış kaynak
--  göstermek göstermemekten kötü; `seri` künyeye girmiyor.
--
--  SAAT KESİN Mİ. İl müdürlüklerinin listesi yalnız günü veriyor; hat o
--  günün öğlesini (12.00 TSİ) ya da gördüğü anı yazıyor. Bu bir yayın saati
--  değil. `saat_kesin` false ise sayfa yalnız tarihi yazar. Gece yarısı ve
--  tam öğle de aynı sebeple tarih sayılıyor.
--
--  Aynı yayının ikinci haberi (ör. ertesi günün akaryakıt yazısı) "öteki
--  kaynak" değil: ana kaynakla aynı ad taşıyanlar listeden çıkıyor, her
--  yayın bir kez ve en erken haberiyle giriyor. Liste en çok 12 kaynak.
-- ══════════════════════════════════════════════════════════════════════════

create index if not exists raw_items_article
  on public.raw_items (article_id) where article_id is not null;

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
    order by resmi desc, kaynak_zamani nulls last
    limit 12
  )
  select case when not exists (select 1 from a) then null else
    jsonb_build_object(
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

comment on function public.haber_kunyesi(uuid) is
  'Yayımlanmış haberin künyesi: kaynak ve aynı olayı veren öteki yayınlar (Faz 3).';

revoke all on function public.haber_kunyesi(uuid) from public;
grant execute on function public.haber_kunyesi(uuid) to anon, authenticated;
