-- Manşet karuselinde yalnız dar ekranda gösterilen kısa başlık.
-- Boşsa istemci `title`'ı gösterir; masaüstü, haber sayfası, sosyal kartlar
-- ve İngilizce görünüm bu sütunu okumaz.
--
-- DİKKAT: istemci bu sütunu liste sorgusunda istiyor. Göç, istemci
-- derlemesi yayına girmeden ÖNCE uygulanmalı; yoksa PostgREST olmayan
-- sütun için hata verir ve anasayfa boş kalır.
alter table public.articles
  add column if not exists mobil_baslik text;

comment on column public.articles.mobil_baslik is
  'Manşette yalnız dar ekranda title yerine gösterilen kısa başlık (boşsa title).';
