-- Karşıt haber masası: editör ham metni okuyamaz (13 Aralık 2026).
--
-- 20261213120000'deki `revoke select (ham_metin)` etkisizdi: Postgres'te
-- tablo düzeyinde verilen SELECT bütün sütunları kapsar, tek sütunu geri
-- almak onu daraltmaz. Doğrusu tablo iznini kaldırıp sütunları tek tek
-- vermek. Panel bu tabloda `select('*')` KULLANAMAZ; sütunları adıyla ister.

revoke select on public.karsit_adaylar from authenticated;
grant select (
  id, kanal, dis_kimlik, adres, instagram_adres, baslik, yayin_zamani,
  kategori, vitrinde, ilk_tarama, son_tarama, ilk_gorulme, son_gorulme,
  ham_silindi, iddia_ozeti, suphe, onem, turler, gerekce, masada, durum,
  durum_notu, created_at, updated_at
) on public.karsit_adaylar to authenticated;
