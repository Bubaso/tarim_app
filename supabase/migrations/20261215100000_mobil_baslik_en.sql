-- `mobil_baslik`ın İngilizcesi: manşette yalnız dar ekranda ve İngilizce
-- görünümde title_en yerine gösterilir (boşsa title_en).
--
-- DİKKAT: istemci bu sütunu liste sorgusunda istiyor. Göç, istemci
-- derlemesi yayına girmeden ÖNCE uygulanmalı.
alter table public.articles
  add column if not exists mobil_baslik_en text;

comment on column public.articles.mobil_baslik_en is
  'Manşette yalnız dar ekranda ve İngilizce görünümde title_en yerine gösterilen kısa başlık (boşsa title_en).';
