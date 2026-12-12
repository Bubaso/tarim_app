-- ══════════════════════════════════════════════════════════════════════════
--  Karşıt haber masası — K1 · hakem ve editör kararı (13 Aralık 2026)
-- ──────────────────────────────────────────────────────────────────────────
--  parmak_izi   Hakem ham metni silmeden önce 6 kelimelik dizilerin
--               karmasını (sha1, ilk 12 hane) saklar. K3'teki denetçi
--               taslağımızın onların cümlelerini devralıp devralmadığını
--               metni hiç tutmadan bununla ölçer.
--  tarim        Hakem: bu bir tarım haberi mi (yayının kendi tanıtımı,
--               personel ilanı gibi işler false).
--  editor_karari  Editörün masadaki hükmü: 'bak' (araştırılmalı) ya da
--               'gec'. K1'in geçiş ölçütü hakemle uyum: şüphe ≥ 50 ile
--               'bak' aynı yönde mi. Uyum karsit_hakem_uyumu görünümünde.
--
--  Editör yalnız bu dört alanı güncelleyebilir: durum, durum_notu,
--  editor_karari, editor_karar_zamani. (Önceki göçün tablo düzeyindeki
--  UPDATE izni ham_metin'e de yazmaya izin veriyordu; daraltıldı.)
-- ══════════════════════════════════════════════════════════════════════════

alter table public.karsit_adaylar
  add column if not exists parmak_izi text[],
  add column if not exists tarim boolean,
  add column if not exists konu text,
  add column if not exists hakem_zamani timestamptz,
  add column if not exists hakem_modeli text,
  add column if not exists editor_karari text
      check (editor_karari in ('bak', 'gec')),
  add column if not exists editor_karar_zamani timestamptz;

grant select (tarim, konu, hakem_zamani, hakem_modeli, editor_karari,
              editor_karar_zamani)
  on public.karsit_adaylar to authenticated;

revoke update on public.karsit_adaylar from authenticated;
grant update (durum, durum_notu, editor_karari, editor_karar_zamani)
  on public.karsit_adaylar to authenticated;

create or replace view public.karsit_hakem_uyumu
with (security_invoker = true) as
select
  count(*)                                                        as karar,
  count(*) filter (where (suphe >= 50) = (editor_karari = 'bak')) as uyusan,
  round(100.0 * count(*) filter (where (suphe >= 50) = (editor_karari = 'bak'))
        / nullif(count(*), 0), 1)                                 as yuzde
from public.karsit_adaylar
where editor_karari is not null and suphe is not null;

grant select on public.karsit_hakem_uyumu to authenticated;
revoke all on public.karsit_hakem_uyumu from anon;
