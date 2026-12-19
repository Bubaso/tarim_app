-- portal_stories — panelin "yayından kaldır" düğmesi (19 Aralık 2026)
--
-- SORUN. Yönetim ekranındaki düğme 6 Kasım'dan beri "İşlem başarısız — yetki
-- yok ya da kayıt yazılamadı" diyordu; 1.362 hikâyenin hiçbiri hiç
-- kaldırılamamış.
--
-- SEBEP. RLS açık ve yalnız okuma politikası var. UPDATE politikası olmayınca
-- PostgREST hata vermeden sıfır satır döndürüyor (aynısı columnists'te
-- yaşandı: 20261029010000_columnists_panel_yazma.sql).
--
-- ÇÖZÜM. Aynı kalıp: güncelleme giriş yapmış kullanıcıya. Panel yalnız
-- slaytın `gizli` işaretini yazdığı için yetki `items` sütunuyla sınırlı;
-- ekleme ve silme kapalı kalıyor. Üretici service_role ile yazıyor, etkilenmez.
--
-- Geri alma: drop policy "authenticated hikaye slaydi gizler" on public.portal_stories;

drop policy if exists "authenticated hikaye slaydi gizler" on public.portal_stories;
create policy "authenticated hikaye slaydi gizler"
  on public.portal_stories for update
  to authenticated using (true) with check (true);

revoke update on public.portal_stories from anon, authenticated;
grant update (items) on public.portal_stories to authenticated;
