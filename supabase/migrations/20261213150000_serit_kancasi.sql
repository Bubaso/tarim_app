-- Ana sayfa dosya kartlarının tek rakamı (13 Aralık 2026).
-- theme jsonb = tasarim.json; yalnız serit_kanca anahtarı ekleniyor, temanın
-- geri kalanına dokunulmuyor. Kaynak: content/dossiers/<slug>/_raw/kur_tasarim.py
-- (rakamlar dosyaların kendi metninden birebir).
update public.country_dossiers
   set theme = coalesce(theme, '{}'::jsonb) || jsonb_build_object('serit_kanca', '{"rakam": "%85", "rakam_en": "85%", "etiket_tr": "hammadde ve malzeme alımlarının dış alım payı, 2025", "etiket_en": "share of imports in raw material and supply purchases, 2025"}'::jsonb)
 where slug = 'esk' and tur = 'kurum';
update public.country_dossiers
   set theme = coalesce(theme, '{}'::jsonb) || jsonb_build_object('serit_kanca', '{"rakam": "%96,9", "rakam_en": "96.9%", "etiket_tr": "tarım arazisini sulayan suyun ülke dışından gelen payı", "etiket_en": "share of the water irrigating its farmland that originates outside the country"}'::jsonb)
 where slug = 'misir' and tur = 'ulke';
