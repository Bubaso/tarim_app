-- Faz 4 · 4. basamak: haftalık ayar (13 Aralık 2026).
--
-- Vizyon belgesi: "makinenin kararları da o anki puanla kararlar tablosuna
-- yazılır"; "haftada bir makinenin puanı editörün kararıyla karşılaştırılır;
-- ağırlıklar ve eşikler güncellenir"; "bir çip haftalık redlerin çoğunu tek
-- başına topluyorsa, o kapının kuralı makineye devredilmeye adaydır".
--
-- 1. masa_puanlari_secili(p_id): masa puanı tek bir haber için (durumu ne
--    olursa olsun). masa_puanlari() artık onu null ile çağırır; sonuç aynı.
-- 2. karar_puanlari: masadaki haber yayınlanırken ya da silinirken (red) o
--    anki puan ve bileşenleri. BEFORE tetikleyicisi: satır henüz yerinde.
--    Mevcut karar tetikleyicilerine dokunulmaz; hata kararı asla durdurmaz.
-- 3. masa_ayari(p_gun): puan ile editör kararının karşılaştırması.

create or replace function public.masa_puanlari_secili(p_id uuid)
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
     where (p_id is null and ar.status = 'reviewing') or ar.id = p_id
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
revoke all on function public.masa_puanlari_secili(uuid) from public, anon;

create or replace function public.masa_puanlari()
returns table (article_id uuid, puan integer, bilesenler jsonb)
language sql stable security definer set search_path = public
as $$ select * from masa_puanlari_secili(null) $$;
revoke all on function public.masa_puanlari() from public, anon;
grant execute on function public.masa_puanlari() to authenticated;

create table if not exists public.karar_puanlari (
  article_id uuid primary key,
  puan       smallint not null,
  bilesenler jsonb not null,
  karar      text not null,          -- yayin | sil (decisions'taki red/temizlik ayrımı orada)
  zaman      timestamptz not null default now()
);
alter table public.karar_puanlari enable row level security;
drop policy if exists "panel okur" on public.karar_puanlari;
create policy "panel okur" on public.karar_puanlari for select to authenticated using (true);
revoke all on public.karar_puanlari from anon;

create or replace function public.karar_puani_kaydet()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  r record;
begin
  begin
    select * into r from masa_puanlari_secili(old.id);
    if found then
      insert into karar_puanlari (article_id, puan, bilesenler, karar)
      values (old.id, r.puan, r.bilesenler, case when tg_op = 'DELETE' then 'sil' else 'yayin' end)
      on conflict (article_id) do update
        set puan = excluded.puan, bilesenler = excluded.bilesenler,
            karar = excluded.karar, zaman = now();
    end if;
  exception when others then
    raise warning 'karar puanı kaydedilemedi (%): %', old.id, sqlerrm;
  end;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end
$$;

drop trigger if exists articles_karar_puani_yayin on public.articles;
create trigger articles_karar_puani_yayin
  before update of status on public.articles
  for each row when (old.status = 'reviewing' and new.status = 'published')
  execute function public.karar_puani_kaydet();

drop trigger if exists articles_karar_puani_silme on public.articles;
create trigger articles_karar_puani_silme
  before delete on public.articles
  for each row when (old.status = 'reviewing')
  execute function public.karar_puani_kaydet();

-- Puan ile editör kararının karşılaştırması. Yalnız editörün kararları
-- (decisions.karar yayin | red; 'temizlik' = hattın kendi silmesi, sayılmaz).
create or replace function public.masa_ayari(p_gun integer default 14)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  with k as (
    select distinct on (d.article_id) d.article_id, d.karar, d.gerekce, p.puan, p.bilesenler
      from decisions d
      join karar_puanlari p on p.article_id = d.article_id
     where d.zaman > now() - make_interval(days => p_gun)
       and d.karar in ('yayin', 'red')
     order by d.article_id, d.zaman desc
  ),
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
    select coalesce(d.gerekce, 'yok') as cip, count(*) as n
      from decisions d
     where d.zaman > now() - interval '7 days' and d.karar = 'red'
     group by 1
  )
  select jsonb_build_object(
    'gun', p_gun,
    'yayin', (select count(*) from y),
    'red', (select count(*) from r),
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
