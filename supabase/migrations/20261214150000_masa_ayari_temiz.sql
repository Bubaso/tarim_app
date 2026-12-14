-- Faz 4 · 4. basamak, ilk ayar turu (14 Aralık 2026).
--
-- 95 kararla ilk ölçüm sıralama isabetini %43 gösterdi. Kararlar tek tek
-- incelenince ölçümün iki yerden kirlendiği görüldü:
--   1. Redlerin 17'si "Başka · kopya haber" notluydu (Muş deposu haberinin
--      dokuz ayrı yerel yayını, Anamur selinin üç yayını...). Kopya, haberin
--      değeri değil; masa puanı onu ölçmez, ölçmesi de beklenmez.
--   2. Panelde elle yazılan 10 haber (kaynak "Tarım Portalı") hattın
--      bileşenlerini taşımıyor (yayılma 0, kaynak gücü 3), hep ~33 puanla
--      "yayın" sayılıyordu.
-- İkisi ayıklanınca kalan 53 yayın / 16 red. Bu sette de hiçbir ağırlık
-- düzeni %54'ü geçmedi (kendi verisine uydurulmuş en iyi düzen); 16 redde bu
-- fark yazı turadan ayırt edilemez. Ağırlıklar DEĞİŞMEDİ. Ölçüm temizlendi;
-- karar panelde en az 30 değerlendirilebilir red birikince verilir.
--
-- Çip dağılımında "Başka" notu "kopya" ile başlayan redler 'kopya' diye
-- ayrı sayılır (çip listesinde kopya çipi yok; editör notla yazıyor).

create or replace function public.masa_ayari(p_gun integer default 14)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  with k0 as (
    select distinct on (d.article_id) d.article_id, d.karar, d.gerekce, d.gerekce_notu,
           d.kaynak, p.puan, p.bilesenler
      from decisions d
      join karar_puanlari p on p.article_id = d.article_id
     where d.zaman > now() - make_interval(days => p_gun)
       and d.karar in ('yayin', 'red')
     order by d.article_id, d.zaman desc
  ),
  k1 as (
    select k0.*,
           (karar = 'red' and (gerekce = 'zaten_yayinda'
                               or coalesce(gerekce_notu, '') ilike 'kopya%')) as kopya,
           coalesce(kaynak, '') = 'Tarım Portalı' as elle
      from k0
  ),
  k as (select * from k1 where not kopya and not elle),
  y as (select puan from k where karar = 'yayin'),
  r as (select puan from k where karar = 'red'),
  isabet as (
    select avg(case when y.puan > r.puan then 1.0 when y.puan = r.puan then 0.5 else 0 end) as oran
      from y cross join r
  ),
  bil as (
    select b.key as ad,
           round(avg((b.value->>'pay')::numeric) filter (where k.karar = 'yayin'), 1) as yayin,
           round(avg((b.value->>'pay')::numeric) filter (where k.karar = 'red'), 1) as red,
           max((b.value->>'tavan')::numeric) as tavan
      from k, jsonb_each(k.bilesenler) b
     group by b.key
  ),
  tum_red as (
    select case when d.gerekce = 'baska' and coalesce(d.gerekce_notu, '') ilike 'kopya%'
                then 'kopya' else coalesce(d.gerekce, 'yok') end as cip,
           count(*) as n
      from decisions d
     where d.zaman > now() - interval '7 days' and d.karar = 'red'
     group by 1
  )
  select jsonb_build_object(
    'gun', p_gun,
    'yayin', (select count(*) from y),
    'red', (select count(*) from r),
    'kopya', (select count(*) from k1 where kopya),
    'elle', (select count(*) from k1 where elle),
    'yayin_ort', (select round(avg(puan), 1) from y),
    'red_ort', (select round(avg(puan), 1) from r),
    'isabet', (select round(oran, 3) from isabet),
    'bilesenler', coalesce((select jsonb_agg(jsonb_build_object(
                     'ad', ad, 'yayin', yayin, 'red', red, 'tavan', tavan)
                     order by ad) from bil), '[]'::jsonb),
    'cipler_7_gun', coalesce((select jsonb_agg(jsonb_build_object(
                     'cip', cip, 'n', n,
                     'pay', round(n::numeric / nullif((select sum(n) from tum_red), 0), 3))
                     order by n desc) from tum_red), '[]'::jsonb),
    'ilk_kayit', (select min(zaman) from karar_puanlari)
  )
$$;
revoke all on function public.masa_ayari(integer) from public, anon;
grant execute on function public.masa_ayari(integer) to authenticated;
