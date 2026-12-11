-- İl sayfaları: yerel haberin ilin altına ayrılması.
--
-- ── Karar (10 Ara 2026, kullanıcı) ────────────────────────────────────────
-- Yerel haberler masaya ulusal haberleri geçecek kadar çok düşmeye başladı.
-- Hepsi manşete ve kategorilere girerse portalın niteliği değişir. Bunun
-- yerine her habere bir il ve bir GÖRÜNÜM yazılıyor:
--
--   'genel' — bugünkü gibi: manşet, kategori, son haberler. İl sayfasında YOK.
--   'il'    — YALNIZ il sayfasında ve anasayfadaki il kutusunda.
--   'ikisi' — hem genelde hem il sayfasında.
--
-- Hat tavsiye eder (yerel kaynak → 'il'), kararı editör verir.
--
-- ── Neden NOT NULL ────────────────────────────────────────────────────────
-- Vitrin süzgeci `il_gorunum <> 'il'`. Sütun NULL olabilseydi bu süzgeç NULL
-- satırları da düşürürdü (SQL'de NULL <> 'il' doğru değil) ve eski haberlerin
-- tamamı vitrinden kaybolurdu. Sabit varsayılanlı NOT NULL sütun PG11'den beri
-- tabloyu yeniden yazmıyor; ekleme anlık.

alter table public.articles
  add column if not exists il text,
  add column if not exists il_gorunum text not null default 'genel',
  add column if not exists il_bildirildi timestamptz;

-- Slug: `mersin`, `kahramanmaras`. Uygulama ve sunucudaki 81 il listesiyle
-- (mazot sayfalarının listesi) aynı yazım.
alter table public.articles drop constraint if exists articles_il_check;
alter table public.articles add constraint articles_il_check
  check (il is null or il ~ '^[a-z]{3,20}$');

alter table public.articles drop constraint if exists articles_il_gorunum_check;
alter table public.articles add constraint articles_il_gorunum_check
  check (il_gorunum in ('genel', 'il', 'ikisi')
         and (il_gorunum = 'genel' or il is not null));

create index if not exists articles_il_yayin_idx
  on public.articles (il, created_at desc)
  where il is not null and status = 'published';

-- ── İl özeti: seçicideki sayılar ve il sayfasının Google kapısı ───────────
-- Yalnız il sayfasında görünen haberler sayılır ('il' ve 'ikisi').
create or replace function public.il_ozeti()
returns table (il text, sayi bigint, son timestamptz)
language sql stable
set search_path = public
as $$
  select a.il, count(*) as sayi, max(a.created_at) as son
  from public.articles a
  where a.status = 'published'
    and a.il is not null
    and a.il_gorunum in ('il', 'ikisi')
  group by a.il
$$;
grant execute on function public.il_ozeti() to anon, authenticated;

-- ── İl bildirimi: sahiplen ve damgala, tek ifadede ────────────────────────
-- `claim_breaking_article()` ile aynı kalıp: seçme ve işaretleme atomik, aynı
-- haber iki kez bildirilmez. Yalnız son yedi günde masaya gelmiş haberler:
-- geriye dönük bir işaretleme eski haberleri bildirim yağmuruna çevirmesin.
-- `published_at` KAYNAĞIN yayın saati, portalınki değil; ölçüt bu yüzden
-- `created_at` (onay gecikmesi yedi günü geçmiyor).
create or replace function public.il_bildirimlerini_sahiplen()
returns table (id uuid, title text, title_en text, il text)
language sql volatile
security definer
set search_path = public
as $$
  update public.articles a
     set il_bildirildi = now()
   where a.status = 'published'
     and a.il is not null
     and a.il_gorunum in ('il', 'ikisi')
     and a.il_bildirildi is null
     and a.created_at > now() - interval '7 days'
  returning a.id, a.title, a.title_en, a.il
$$;
-- Fonksiyonlar anon anahtarıyla konuşuyor; `claim_breaking_article()` ile aynı
-- yetki. Kötüye kullanımın en kötü sonucu bir il bildiriminin gitmemesi.
grant execute on function public.il_bildirimlerini_sahiplen() to anon, authenticated;

-- ── Bildirim aboneliği: cihazın takip ettiği iller ────────────────────────
-- `kinds`'a KATILMADI: orada NULL "hepsini al" demek. İl türleri oraya girseydi
-- tercih yapmamış her cihaz 81 ilin bütün haberlerini alırdı. Ayrı sütun:
-- NULL ya da boş = hiçbir il.
alter table public.push_tokens add column if not exists iller text[];

drop policy if exists "anon can register push token" on public.push_tokens;
drop policy if exists "anon can refresh push token"  on public.push_tokens;

create policy "anon can register push token"
  on public.push_tokens for insert
  to anon, authenticated
  with check (
    token is not null
    and length(token) between 20 and 500
    and (kinds is null or kinds <@ array['breaking','morning','weekly','author']::text[])
    and (locale is null or locale in ('tr','en'))
    and (iller is null or cardinality(iller) = 0
         or (cardinality(iller) <= 10
             and array_to_string(iller, ',') ~ '^[a-z]{3,20}(,[a-z]{3,20})*$'))
  );

create policy "anon can refresh push token"
  on public.push_tokens for update
  to anon, authenticated
  using (true)
  with check (
    token is not null
    and length(token) between 20 and 500
    and (kinds is null or kinds <@ array['breaking','morning','weekly','author']::text[])
    and (locale is null or locale in ('tr','en'))
    and (iller is null or cardinality(iller) = 0
         or (cardinality(iller) <= 10
             and array_to_string(iller, ',') ~ '^[a-z]{3,20}(,[a-z]{3,20})*$'))
  );

notify pgrst, 'reload schema';
