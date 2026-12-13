-- ══════════════════════════════════════════════════════════════════════════
--  Bağlı haber — karşıt haber K4, 14 Aralık 2026
-- ──────────────────────────────────────────────────────────────────────────
--  Karar (13 Ara): konu bizde zaten haber olmuşsa yeni haber yazılır ve
--  ESKİSİNE BAĞLANIR. Bağ gövdeye bağlantı olarak gömülmüyor: haber
--  gövdesindeki bağlantılar tıklanmıyor (Html'de onLinkTap yok) ve gövdeye
--  sonradan satır eklemek yayımlanmış metni değiştirmek olurdu.
--
--  Bağ yeni haberde tutuluyor (articles.bagli_haber = eski haber). Haberin
--  altındaki "İlgili haberler" şeridi bağlı haberi İKİ YÖNDE de en başa
--  koyuyor: yeni haberde eskisi, eski haberde yenisi.
-- ══════════════════════════════════════════════════════════════════════════

alter table public.articles
  add column if not exists bagli_haber uuid references public.articles(id) on delete set null;

create index if not exists articles_bagli_haber_idx
  on public.articles (bagli_haber) where bagli_haber is not null;

comment on column public.articles.bagli_haber is
  'Bu haberin devamı olduğu eski haberimiz (karşıt haber K4). İlgili haberler şeridi iki yönde de en başa koyar.';

-- Okunan haberin iki yöndeki bağlı haberleri (yalnız yayımlanmışlar).
create or replace function public.bagli_haberler(p_id uuid)
returns setof uuid
language sql
stable
security definer
set search_path = public
as $$
  select b.id
  from public.articles a
  join public.articles b on b.id = a.bagli_haber
  where a.id = p_id and b.status = 'published'
  union
  select b.id
  from public.articles b
  where b.bagli_haber = p_id and b.status = 'published'
$$;

revoke all on function public.bagli_haberler(uuid) from public;
grant execute on function public.bagli_haberler(uuid) to anon, authenticated;
