-- Faz 4 · 3. basamak: konu kapısının elemeleri eleme denetimine girer (13 Aralık 2026).
--
-- Hattın src/konu_kapisi.py'si anahtar kelime tutmayan öğeyi modele soruyor;
-- konu dışı dediği 'konu_disi' akıbetine düşüyor, gerekçesi konu_kararlari'nda
-- (hattın sql/2026-12-13_konu_kapisi.sql'i). Burada: konu_disi makine
-- elemesi sayılır ve örneklemde gerekçesiyle görünür.

create or replace function public.makine_elemesi_mi(a text)
returns boolean
language sql immutable
as $$
  select a in ('anahtar_kelime', 'konu_disi', 'raf', 'tarim_disi', 'kuru', 'eski',
               'yas_suzgeci', 'mnt_kotasi', 'sinir')
$$;

create or replace function public.eleme_orneklemi()
returns setof public.eleme_denetimi
language plpgsql
security definer
set search_path = public
as $$
declare
  bugun date := (now() at time zone 'Europe/Istanbul')::date;
begin
  if auth.uid() is null then
    raise exception 'oturum gerekli';
  end if;
  if not exists (select 1 from eleme_denetimi where gun = bugun) then
    insert into eleme_denetimi (url, gun, akibet, kaynak, baslik, ozet, kaynak_zamani, gerekce)
    select r.url, bugun, r.akibet, r.kaynak, r.baslik, left(r.ozet, 400), r.kaynak_zamani,
           coalesce(s.gerekce, k.gerekce)
      from raw_items r
      left join secim_kararlari s on s.url = r.url
      left join konu_kararlari k on k.url = r.url
     where makine_elemesi_mi(r.akibet)
       and r.akibet_zamani > now() - interval '48 hours'
       and not exists (select 1 from eleme_denetimi e where e.url = r.url)
     order by md5(r.url || bugun::text)
     limit 20
    on conflict (url) do nothing;
  end if;
  return query select * from eleme_denetimi where gun = bugun order by akibet, kaynak;
end
$$;
revoke all on function public.eleme_orneklemi() from public, anon;
grant execute on function public.eleme_orneklemi() to authenticated;
