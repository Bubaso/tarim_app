-- Faz 4 · 2. basamak: masanın sırası (13 Aralık 2026).
--
-- Vizyon belgesi: "Elenmeyen her olay 0 ile 100 arası bir puan alır. Puan
-- kartta bileşenleriyle görünür; editör olayın neden üstte olduğunu okur."
-- Ağırlıklar ilk ay elle verilir, sonra editör kararlarından öğrenilir.
--
-- Bileşen (ağırlık)  sinyal
--   Etki (25)          muhabirin hero_score'u (1–10; masada 3–9)
--   Yakınlık (15)      il var → 1 · Türkiye → 0,8 · dünya → 0,3
--   Yayılma (20)       olaydaki bağımsız kaynak: 1 → 0 … 5+ → 1
--   Kaynak gücü (10)   olayın kaynaklarından biri birincil mi (kaynak_birincil_mi)
--   Yenilik (10)       yeni olay → 1 · yayındaki olaya güncelleme → 0,4
--   Kapsam boşluğu (10) ilde son 7 günde yayın yok → 1; il yoksa konu doygunluğu
--   Zamanlama (10)     metinde son başvuru / süre bildiren ifade
--
-- Hesap okuma anında yapılır (kapsam ve yayılma zamanla değişir); saklanan
-- bir puan yok, geri alınacak veri yok.

create or replace function public.masa_puanlari()
returns table (article_id uuid, puan integer, bilesenler jsonb)
language sql
stable
security definer
set search_path = public
as $$
  with a as (
    select ar.id, ar.hero_score, ar.il, ar.region, ar.topic, ar.source_url, ar.olay_id,
           lower(coalesce(ar.spot, '') || ' ' || coalesce(ar.summary, '') || ' '
                 || left(coalesce(ar.content, ''), 6000)) as metin,
           coalesce(o.guncelleme_adayi, false) as guncelleme
      from articles ar
      left join olaylar o on o.id = ar.olay_id
     where ar.status = 'reviewing'
  ),
  k as (
    select a.id,
           count(distinct coalesce(r.kaynak, r.url)) as kaynak,
           bool_or(kaynak_birincil_mi(r.url)) as birincil
      from a join raw_items r on r.olay_id = a.olay_id
     group by a.id
  ),
  yayin as (
    select il, topic from articles
     where status = 'published' and created_at > now() - interval '7 days'
  ),
  il_say as (select il, count(*) n from yayin where il is not null group by il),
  konu_say as (select topic, count(*) n from yayin where topic is not null group by topic),
  d as (
    select a.id, a.il, coalesce(k.kaynak, 1) as kaynak, coalesce(il_say.n, 0) as il_n,
           coalesce(konu_say.n, 0) as konu_n, a.topic,
           greatest(0, least(1, (coalesce(a.hero_score, 5) - 3) / 6.0)) as etki,
           case when a.il is not null then 1
                when a.region ilike 't_rk_ye' then 0.8 else 0.3 end as yakinlik,
           least(1, greatest(coalesce(k.kaynak, 1) - 1, 0) / 4.0) as yayilma,
           case when coalesce(k.birincil, false) or kaynak_birincil_mi(a.source_url)
                then 1 else 0.3 end as kaynak_gucu,
           case when a.guncelleme then 0.4 else 1 end as yenilik,
           case when a.il is not null
                then case when coalesce(il_say.n, 0) = 0 then 1
                          when il_say.n <= 2 then 0.6 else 0.2 end
                else greatest(0, 1 - coalesce(konu_say.n, 0) / 25.0) end as kapsam,
           -- "son günlerde" ve "başvuru tarihindeki (kur)" eşleşmez: süre bildiren ifade aranır.
           case when a.metin ~ '(son başvuru|son gün(ü)? [0-9]|başvuru süresi|kayıt süresi|başvuru(lar)?[^.]{0,60}(tarihine kadar|tarihleri arasında|kadar (devam|sürecek|alınacak|yapılabilecek))|başvuruya açıl)'
                then 1 else 0 end as zamanlama,
           a.guncelleme
      from a
      left join k on k.id = a.id
      left join il_say on il_say.il = a.il
      left join konu_say on konu_say.topic = a.topic
  )
  select d.id,
         round(25 * etki + 15 * yakinlik + 20 * yayilma + 10 * kaynak_gucu
               + 10 * yenilik + 10 * kapsam + 10 * zamanlama)::integer,
         jsonb_build_object(
           'etki',        jsonb_build_object('pay', round(25 * etki, 1), 'tavan', 25),
           'yakinlik',    jsonb_build_object('pay', round(15 * yakinlik, 1), 'tavan', 15),
           'yayilma',     jsonb_build_object('pay', round(20 * yayilma, 1), 'tavan', 20,
                                             'kaynak', d.kaynak),
           'kaynak_gucu', jsonb_build_object('pay', round(10 * kaynak_gucu, 1), 'tavan', 10),
           'yenilik',     jsonb_build_object('pay', round(10 * yenilik, 1), 'tavan', 10,
                                             'guncelleme', d.guncelleme),
           'kapsam',      jsonb_build_object('pay', round(10 * kapsam, 1), 'tavan', 10,
                                             'il', d.il, 'il_yayin', d.il_n,
                                             'konu', d.topic, 'konu_yayin', d.konu_n),
           'zamanlama',   jsonb_build_object('pay', round(10 * zamanlama, 1), 'tavan', 10))
    from d
$$;
revoke all on function public.masa_puanlari() from public, anon;
grant execute on function public.masa_puanlari() to authenticated;

-- Geri alma:
--   drop function if exists public.masa_puanlari();
