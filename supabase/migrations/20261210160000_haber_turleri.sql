-- ══════════════════════════════════════════════════════════════════════════
--  Haber türleri (Faz 3) — 10 Aralık 2026
-- ──────────────────────────────────────────────────────────────────────────
--  Vizyon belgesinin "haber türleri" tablosu: Haber (tek olay), Derleme
--  (seri olay ya da çok açılı açıklama; iller ya da açılar ara başlık),
--  Güncelleme (yayındaki habere tarihli ek). Hat üçünü de zaten üretiyordu;
--  okur ve künye ayırt edemiyordu:
--    · derlemenin künyesi tek kaynak gösteriyordu: derlenen kaynaklar olaya
--      `seri` bağıyla bağlı ve künye o bağı (doğru olarak) dışarıda bırakıyor;
--    · "güncellendi" bilgisi yalnız gövdedeki ek başlığındaydı.
--
--  articles.haber_turu  'haber' | 'derleme'. Derle işi (olay_isleri.derle)
--                       yazar.
--  articles.derlenen    muhabire giden kaynakların adresleri (16.000 karakter
--                       sınırına sığanlar). Künye derlemede YALNIZ bunları
--                       gösterir: olayda olup metne girmeyen kaynak haberde
--                       yoktur.
--  articles.guncellendi tarihli ekin yazıldığı an. updated_at kullanılmıyor:
--                       görüntülenme sayacı dahil her yazımda kayıyor; olay
--                       kaydındaki son_guncelleme de ek yazılmadığında bile
--                       ilerliyor.
-- ══════════════════════════════════════════════════════════════════════════

alter table public.articles
  add column if not exists haber_turu text not null default 'haber',
  add column if not exists derlenen text[],
  add column if not exists guncellendi timestamptz;

do $$ begin
  alter table public.articles add constraint articles_haber_turu_check
    check (haber_turu in ('haber', 'derleme'));
exception when duplicate_object then null; end $$;

-- Geçmiş: 8 Aralık'tan beri tek derleme (ÇKS) ve tarihli ek alan iki haber.
-- ÇKS derlemesi 8 Ara gecesi, o an olaya bağlı altı kaynaktan yazıldı; adları
-- haberin source_name'inde ("Aba Medya, Egeyön Haber, … ve Ordu Yeni Dönem
-- Gazetesi"). Sonradan bağlanan 10 kaynak derlemeye girmedi.
update public.articles a
set haber_turu = 'derleme',
    derlenen = (select array_agg(r.url order by r.ilk_gorulme, r.url)
                from public.raw_items r
                where r.olay_id = a.olay_id
                  and nullif(btrim(r.kaynak), '') is not null
                  and strpos(a.source_name, r.kaynak) > 0)
where a.id = '398537be-2937-4c1d-99bf-1e5a6f33fc6e' and a.olay_id is not null;

update public.articles a
set guncellendi = o.son_guncelleme
from public.olaylar o
where o.id = a.olay_id
  and a.guncellendi is null
  and o.son_guncelleme is not null
  and a.content like '%<h2>Güncelleme · %';

-- ── Künye: tür, güncelleme damgası, derlenen kaynaklar ────────────────────
--  Haber   : önceki gibi (kaynak + güçlü bağlarla aynı olayı verenler).
--  Derleme : 'kaynak' boş, 'digerleri' derlenen kaynaklar (her yayın bir
--            kez, en çok 20).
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
  'Yayımlanmış haberin künyesi: tür, güncelleme damgası, kaynak ve aynı olayı veren (derlemede derlenen) yayınlar (Faz 3).';

revoke all on function public.haber_kunyesi(uuid) from public;
grant execute on function public.haber_kunyesi(uuid) to anon, authenticated;
