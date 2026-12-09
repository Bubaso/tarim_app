-- Kurum dosyası devri — Et ve Süt Kurumu yayına giriyor
--
-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  BU DOSYA supabase/migrations/ ALTINDA DEĞİL — ÖYLE OLMASI GEREKİYOR ║
-- ╚══════════════════════════════════════════════════════════════════════╝
--
-- Devir AÇIK ONAY ister ve `supabase db push` klasördeki her şeyi uygular.
-- ÜRETİLMİŞ DOSYA: content/dossiers/esk/_raw/kur_goc.py.
--
-- ÖN KOŞUL: 20261208120000_esk_icerik_draft.sql uygulanmış olmalı.
-- Birinci sağlama bunu sınıyor.
--
-- ── PENCERE ──────────────────────────────────────────────────────────────
-- ESK 2026-12-09T21:00:00Z'de (10.12.2026 00:00 Türkiye saati) açılıyor ve 14 gün sürüyor
-- (24.12.2026 00:00'e kadar). Göç önceden uygulansa bile dosya o ana kadar
-- GÖRÜNMEZ: active görünümü `starts_at <= now()` arıyor.
--
-- ── TÜRKŞEKER: ARŞİV DEĞİL, PENCERE ──────────────────────────────────────
-- Türkşeker'in penceresi zaten tam bu anda kapanıyor (25 Kasım 21:00Z + 14
-- gün). Bitiş yine de açıkça devir anına yazılıyor: biri pencereyi elle
-- kaydırmışsa bayrak elden ele tam o saniyede geçsin — ne boşluk ne örtüşme.
-- Türkşeker burada KOŞULSUZ arşivlenseydi şerit devir anına kadar BOŞ
-- kalırdı: arşiv satırı active görünümüne girmiyor, ESK henüz başlamamış.
--
-- STATUS'Ü BU GÖÇ DEĞİŞTİRMİYOR. 'archived' etiketini devir anında koşan iş
-- atıyor (scripts/devir_gecesi.py, LaunchAgent net.tarimportali.devir-gecesi).
-- O iş hiç koşmasa bile OKURUN GÖRDÜĞÜ her şey doğru: şerit, arşiv listesi
-- ve hikâye betiği üçü de pencereye bakıyor.
--
-- İçteki begin/commit yok: CLI her göçü tek işlemde çalıştırıyor.

-- ── 1. ESK yayına (zamanlanmış) ─────────────────────────────────────────
update public.country_dossiers
   set status       = 'published',
       starts_at    = timestamptz '2026-12-09T21:00:00Z',
       ends_at      = timestamptz '2026-12-09T21:00:00Z' + interval '14 days',
       published_at = coalesce(published_at, now())
 where slug = 'esk';

-- ── 2. Türkşeker'in penceresi devir anına ───────────────────────────────
update public.country_dossiers
   set ends_at = timestamptz '2026-12-09T21:00:00Z'
 where slug = 'turkseker'
   and status = 'published';

-- ── 3. "Yakında" kartı sıradaki kuruma ──────────────────────────────────
-- §8.13 kurum rotasyonu, sıra 9. ESK artık yayında; takvimde onun adının
-- durması, yayına aldığımız dosyayı "Yakında" diye göstermek olurdu.
update public.dossier_takvim t
   set etkin = false,
       sira  = 1 + coalesce((select max(x.sira) from public.dossier_takvim x
                              where x.tur = t.tur and x.sira >= 90), 89)
 where t.sira < 90
   and t.tur = 'kurum';

insert into public.dossier_takvim (tur, ad_tr, ad_en, sira, etkin, teaser_tr, teaser_en)
values ('kurum', 'TZOB / Ziraat Odaları', 'TZOB / Chambers of Agriculture', 1, true, null, null)
on conflict (tur, sira) do update set
  ad_tr     = excluded.ad_tr,
  ad_en     = excluded.ad_en,
  etkin     = true,
  teaser_tr = null,
  teaser_en = null;

-- ── Sağlamalar ───────────────────────────────────────────────────────────
do $kontrol$
declare
  n int;
  bas timestamptz;
  bit timestamptz;
begin
  -- 1 · içerik göçü uygulanmış mı
  select count(*) into n from public.dossier_sections s
    join public.country_dossiers d on d.id = s.dossier_id
   where d.slug = 'esk';
  if n <> 20 then
    raise exception 'ESK bölüm sayısı %, 20 olmalı — içerik göçü uygulanmamış olabilir', n;
  end if;

  -- 2 · durum ve pencere
  select starts_at, ends_at into bas, bit
    from public.country_dossiers where slug = 'esk';
  if bas is distinct from timestamptz '2026-12-09T21:00:00Z' then
    raise exception 'ESK başlangıcı % — 2026-12-09T21:00:00Z olmalı', bas;
  end if;
  if bit - bas <> interval '14 days' then
    raise exception 'ESK penceresi % — 14 gün olmalı', bit - bas;
  end if;

  select count(*) into n from public.country_dossiers
   where slug = 'esk' and status = 'published' and tur = 'kurum' and edition = 8;
  if n <> 1 then
    raise exception 'ESK yayında/kurum/sayı 8 değil';
  end if;

  -- 3 · grafik ve galeri bütünlüğü
  select count(*) into n from public.country_dossiers
   where slug = 'esk' and jsonb_typeof(charts) = 'object'
     and (select count(*) from jsonb_object_keys(charts)) = 16;
  if n <> 1 then
    raise exception 'ESK grafik sayısı 16 değil';
  end if;

  if (select jsonb_array_length(coalesce(d.data #> '{galeri,kareler}', '[]'::jsonb))
        from public.country_dossiers d where d.slug = 'esk') <> 32 then
    raise exception 'ESK galerisinde 32 kare yok — içerik göçü eski olabilir';
  end if;

  -- 4 · takvimde artık ESK sözü yok
  select count(*) into n from public.dossier_takvim
   where tur = 'kurum' and etkin and (ad_tr ilike '%Et ve Süt%' or ad_tr ilike '%ESK%');
  if n > 0 then
    raise exception 'Takvimde hâlâ etkin ESK sözü var — yayına aldığımız dosya '
      '"Yakında" kartında görünür';
  end if;

  -- 5 · "Yakında" kartı yerine oturdu
  if not exists (select 1 from public.dossier_takvim
                  where tur = 'kurum' and etkin and sira = 1
                    and ad_tr = 'TZOB / Ziraat Odaları') then
    raise exception 'Kurum takviminin birinci sırasında TZOB / Ziraat Odaları yok';
  end if;

  -- 6 · BAYRAK TAM ELDEN ELE GEÇİYOR: Türkşeker'in bitişi ESK'nin başlangıcı.
  select ends_at into bit from public.country_dossiers where slug = 'turkseker';
  if bit is distinct from timestamptz '2026-12-09T21:00:00Z' then
    raise exception 'Türkşeker bitişi % — ESK başlangıcıyla aynı olmalı', bit;
  end if;

  -- 7 · ŞU AN kurum şeridi boş değil. Göç devirden önce uygulanıyorsa bu
  -- anda hâlâ Türkşeker görünmeli.
  select count(*) into n from public.country_dossiers
   where tur = 'kurum' and status = 'published'
     and starts_at <= now() and ends_at > now();
  if now() < timestamptz '2026-12-09T21:00:00Z' and n <> 1 then
    raise exception 'Devir anından önce kurum şeridinde % dosya var, 1 olmalı', n;
  end if;
end
$kontrol$;
