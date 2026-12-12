-- ══════════════════════════════════════════════════════════════════════════
--  Karşıt haber masası — K2 · araştırmacı (13 Aralık 2026)
-- ──────────────────────────────────────────────────────────────────────────
--  Editör "Bakılmalı" dediğinde panel `karsit_arastir` işi açar; araştırmacı
--  (tarim_ai_pipeline/src/karsit/arastirmaci.py) her iddia için Google'da
--  arar, kaynak sayfaları KENDİSİ indirir, hükmü yalnız indirilen metne
--  dayandırır ve her delilin alıntısının sayfada geçtiğini sınar.
--
--  karsit_deliller (iddia başına bir satır)
--    dogrusu     İddianın doğru hali, kendi cümlemizle (hüküm "doğru"ysa boş).
--    tur         Hakemin çarpıtma türü (rakam/eksik/eski/tek_tarafli).
--    tur_sayisi  Kaç arama turu gerekti (önem yüksekse daha derin).
--    deliller    [{url, baslik, kurum, tarih, tur, alinti, dogrulandi}]
--
--  karsit_adaylar.arastirma
--    {durum: kosuyor|bitti|hata, genel: carpitma_var|eksik|dogru|belirsiz,
--     ozet, zaman, model, hata}
-- ══════════════════════════════════════════════════════════════════════════

alter table public.karsit_deliller
  add column if not exists dogrusu text,
  add column if not exists tur text,
  add column if not exists tur_sayisi smallint not null default 1;

alter table public.karsit_adaylar
  add column if not exists arastirma jsonb;

grant select (arastirma) on public.karsit_adaylar to authenticated;
