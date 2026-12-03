-- ╔══════════════════════════════════════════════════════════════════════════╗
-- ║  Kuyrukta iş var mı — tek bitlik kapı                                    ║
-- ╚══════════════════════════════════════════════════════════════════════════╝
--
-- NEDEN GEREKLİ. Sosyal kuyruğunu boşaltan iş GitHub Actions'ta koşuyor ama
-- GitHub'ın `schedule:` tetiği bu depoda GÜVENİLİR DEĞİL — ölçüldü:
--
--   `haber-cekimi` cron'u 2 Eylül 2026'da `45 4 * * *` olarak eklendi.
--   İlk zamanlanmış koşu 3 KASIM'da geldi (iki ay sonra). Sonraki yedi gün
--   koştu ve her biri 6,5–8,6 saat gecikmeliydi (11:21 · 12:23 · 12:35 ·
--   12:45 · 13:24 UTC). 15 dakikalık bir cron bu koşullarda anlamsız.
--
-- Zamanlama bu yüzden Cloud Scheduler'a taşınıyor: `functions/index.js`
-- içindeki `sosyalKuyrukTetigi` GitHub'ın `workflow_dispatch` ucunu çağırıyor.
-- Elle tetikleme ANINDA koşuyor; gecikip düşen yalnız `schedule:`.
--
-- AMA HER 15 DAKİKADA BİR KOŞU TETİKLEMEK PAHALI. Günde 96 koşu, özel
-- depoda ayda ~2880 dakika; ücretsiz kota 2000. Köprü bu yüzden önce
-- "yapacak iş var mı" diye soruyor. Soruyu soran taraf Cloud Function ve
-- elinde yalnız ANON anahtarı var — `sosyal_gonderiler` ona kapalı
-- (ölçüldü: anon 0 satır, servis anahtarı 17 satır görüyor).
--
-- Çözüm RLS'i gevşetmek DEĞİL: `security definer` bir fonksiyon tek bir
-- boolean döndürüyor. Dışarı sızan bilgi "kuyrukta bekleyen bir şey var"
-- cümlesinden ibaret; kimlik, başlık, mecra, hata metni yok.

begin;

create or replace function public.sosyal_kuyrukta_is_var()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  -- `planlanan <= now()` ŞART. Günlük tavana takılan satırların planlanan
  -- zamanı ileriye atılıyor (bkz. `sosyal_kuyrugu_bosalt.py`); o satırlar
  -- kuyrukta DURUYOR ama şimdi gönderilemiyor. Bu filtre olmadan, tavanı
  -- dolmuş tek bir Instagram satırı yüzünden köprü gün boyu boşuna koşu
  -- tetiklerdi — tam da kaçınmak istediğimiz şey.
  select exists (
    select 1 from public.sosyal_gonderiler
     where durum = 'kuyrukta'
       and planlanan <= now()
  );
$$;

comment on function public.sosyal_kuyrukta_is_var() is
  'Cloud Scheduler köprüsü için tek bitlik kapı: şimdi gönderilebilecek '
  'bir satır var mı. İçerik sızdırmaz.';

-- Köprü anon anahtarıyla çağırıyor.
grant execute on function public.sosyal_kuyrukta_is_var() to anon;
grant execute on function public.sosyal_kuyrukta_is_var() to authenticated;

commit;
