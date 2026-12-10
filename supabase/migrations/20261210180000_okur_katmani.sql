-- ══════════════════════════════════════════════════════════════════════════
--  Okur katmanı (Faz 3) — 10 Aralık 2026
-- ──────────────────────────────────────────────────────────────────────────
--  Vizyon belgesi: "Her olay bir birincil okur katmanı alır: çiftçi, sektör,
--  politika ya da araştırmacı. Katman metnin açısını belirler. Çiftçi için
--  başvuru tarihi, şart ve tutar başa gelir; sektör için fiyat ve pazar,
--  politika için mevzuat ve karar, araştırmacı için yöntem ve veri."
--
--  Muhabir (src/agents/reporter.py) katmanı malzemeyi çıkarırken seçer;
--  ilk paragraf ve spot o okura göre açılır. Burada saklanması: onay
--  kuyruğunda editör görsün, dağılım ölçülsün. Tanınmayan değer yazılmaz
--  (NULL); eski haberler NULL kalır, geriye dönük atama yok.
-- ══════════════════════════════════════════════════════════════════════════

alter table public.articles
  add column if not exists okur_katmani text;

do $$ begin
  alter table public.articles add constraint articles_okur_katmani_check
    check (okur_katmani in ('ciftci', 'sektor', 'politika', 'arastirmaci'));
exception when duplicate_object then null; end $$;
