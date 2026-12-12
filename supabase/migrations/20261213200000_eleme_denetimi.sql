-- Faz 4 · 1. basamak: eleme denetimi (13 Aralık 2026).
--
-- NEDEN. Hat her gün yüzlerce öğeyi makine kararıyla eliyor (anahtar kelime
-- süzgeci, yerel raf ve günlük tavan, tarım dışı hakemi, tazelik) ve bu
-- kararların hiçbiri denetlenmiyor. 8–13 Aralık: 7.989 ham öğenin ~7.300'ü
-- elendi. Vizyon belgesinin Faz 4 geçiş ölçütü "raf örnekleminde yanlış
-- eleme %2'nin altında"; ölçmeden makineye daha çok iş verilemez.
--
-- NASIL. Her gün son 48 saatte elenenlerden rastgele 20 öğe editöre gelir.
-- Editör yanlış elenmiş olanı "Kurtar"ır, kalanları "doğru elendi" sayar.
-- Kurtarılan:
--   · yerel/il seçiminde rafa kalkmışsa → secim_kararlari 'masa' + elle
--     (rafdan_al'ın aynısı; hat sonraki çekimde getirir)
--   · başka bir süzgeçte düşmüşse → sonuc='hat'; hat sonraki çekimde alır
--     (src/eleme_denetimi.py)
-- Ölçüt: son 7 günde kurtarılan / denetlenen.
--
-- Silmez, mevcut tabloya dokunmaz. Geri alma dosyanın sonunda.

create table if not exists public.eleme_denetimi (
  url            text primary key,          -- raw_items.url
  gun            date not null,             -- örneklem günü (İstanbul)
  akibet         text not null,             -- örneklemdeki akıbeti
  kaynak         text,
  baslik         text,
  ozet           text,
  kaynak_zamani  timestamptz,
  gerekce        text,                      -- seçim gerekçesi (varsa)
  karar          text check (karar in ('dogru', 'kurtar')),
  karar_zamani   timestamptz,
  sonuc          text check (sonuc in ('masa', 'hat')),
  islendi        timestamptz                -- hat kurtarılanı aldı
);
create index if not exists eleme_denetimi_gun on public.eleme_denetimi (gun desc);

alter table public.eleme_denetimi enable row level security;
drop policy if exists "panel okur" on public.eleme_denetimi;
create policy "panel okur" on public.eleme_denetimi for select to authenticated using (true);
revoke all on public.eleme_denetimi from anon;

-- Makine kararıyla elenen akıbetler. Editörün kendi kararı (red_hafizasi),
-- teknik düşüş (kisa, eksik_alan, hata) ve rakip kara listesi dışarıda.
create or replace function public.makine_elemesi_mi(a text)
returns boolean
language sql immutable
as $$
  select a in ('anahtar_kelime', 'raf', 'tarim_disi', 'kuru', 'eski',
               'yas_suzgeci', 'mnt_kotasi', 'sinir')
$$;

-- Günün örneklemi: yoksa kurar, varsa olduğu gibi döner.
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
           s.gerekce
      from raw_items r
      left join secim_kararlari s on s.url = r.url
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

-- Editörün kararı. p_karar: 'dogru' | 'kurtar' | null (geri al).
create or replace function public.eleme_kararla(p_url text, p_karar text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  satir eleme_denetimi;
  rafta boolean;
begin
  if auth.uid() is null then
    raise exception 'oturum gerekli';
  end if;
  select * into satir from eleme_denetimi where url = p_url;
  if not found then
    raise exception 'örneklemde yok';
  end if;
  if satir.islendi is not null and satir.sonuc = 'hat' then
    return 'hat aldı';                       -- iş başladı, karar artık değişmez
  end if;
  if p_karar = 'kurtar' then
    select exists (select 1 from secim_kararlari where url = p_url and karar = 'raf') into rafta;
    if rafta then
      update secim_kararlari set karar = 'masa', elle = true, degisti = now()
       where url = p_url and karar = 'raf';
      update eleme_denetimi set karar = 'kurtar', karar_zamani = now(), sonuc = 'masa',
             islendi = now() where url = p_url;
      return 'masa';
    end if;
    update eleme_denetimi set karar = 'kurtar', karar_zamani = now(), sonuc = 'hat'
     where url = p_url;
    return 'hat';
  end if;
  if satir.sonuc = 'masa' then
    -- Rafa geri koy: kurtarma geri alındı.
    update secim_kararlari set karar = 'raf', elle = false, degisti = now()
     where url = p_url and karar = 'masa' and elle;
  end if;
  update eleme_denetimi set karar = p_karar,
         karar_zamani = case when p_karar is null then null else now() end,
         sonuc = null, islendi = null
   where url = p_url;
  return coalesce(p_karar, 'geri');
end
$$;
revoke all on function public.eleme_kararla(text, text) from public, anon;
grant execute on function public.eleme_kararla(text, text) to authenticated;

-- Günün kalanını "doğru elendi" say.
create or replace function public.eleme_kalanlari_dogru()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  n integer;
begin
  if auth.uid() is null then
    raise exception 'oturum gerekli';
  end if;
  update eleme_denetimi set karar = 'dogru', karar_zamani = now()
   where gun = (now() at time zone 'Europe/Istanbul')::date and karar is null;
  get diagnostics n = row_count;
  return n;
end
$$;
revoke all on function public.eleme_kalanlari_dogru() from public, anon;
grant execute on function public.eleme_kalanlari_dogru() to authenticated;

-- Faz 4 ölçütü: son 7 günde yanlış eleme oranı, akıbete göre döküm.
create or replace function public.eleme_olcumu()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'denetlenen', count(*) filter (where karar is not null),
    'kurtarilan', count(*) filter (where karar = 'kurtar'),
    'akibet', coalesce((
      select jsonb_object_agg(akibet, jsonb_build_object('denetlenen', d, 'kurtarilan', k))
        from (select akibet, count(*) filter (where karar is not null) d,
                     count(*) filter (where karar = 'kurtar') k
                from eleme_denetimi
               where gun > (now() at time zone 'Europe/Istanbul')::date - 7
               group by akibet) t), '{}'::jsonb))
    from eleme_denetimi
   where gun > (now() at time zone 'Europe/Istanbul')::date - 7
$$;
revoke all on function public.eleme_olcumu() from public, anon;
grant execute on function public.eleme_olcumu() to authenticated;

-- Geri alma:
--   drop function if exists public.eleme_olcumu();
--   drop function if exists public.eleme_kalanlari_dogru();
--   drop function if exists public.eleme_kararla(text, text);
--   drop function if exists public.eleme_orneklemi();
--   drop function if exists public.makine_elemesi_mi(text);
--   drop table if exists public.eleme_denetimi;
