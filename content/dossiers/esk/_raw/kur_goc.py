#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Beklemedeki iki göçün üreteci — ESK, Kurum Dosyası Sayı 08.

NEDEN ÜRETEÇ. Türkşeker'de göçler elle yazıldı ve içindeki sağlamalar
(bölüm 29 → 22, galeri 173 → 139) içerik her değiştiğinde bayatladı;
dogrula_goc.py bunun için yazıldı. Burada sayılar yayin.json, grafikler.json
ve galeri.json'dan OKUNUYOR; içerik değişince göç yeniden üretilir.

  1. <damga>_esk_icerik_draft.sql — seed_dossier.mjs çıktısı; dış
     begin/commit sökülmüş (CLI her göçü tek işlemde koşturuyor; içeride
     commit kalsaydı sondaki sağlamalar düşse bile içerik yazılmış olurdu).
  2. <damga>_dosya_devri_esk.sql — ESK yayına (zamanlanmış), Türkşeker'in
     penceresi devir anına, "Yakında" kartı sıradaki kuruma.

GÖÇLER supabase/migrations/ ALTINA YAZILMAZ. `supabase db push` oradaki her
şeyi uygular; onay alınana kadar beklemede/ altında dururlar.

    python3 content/dossiers/esk/_raw/kur_goc.py
"""
import json
import pathlib
import subprocess
from datetime import datetime, timedelta

KOK = pathlib.Path(__file__).resolve().parent.parent
DEPO = KOK.parent.parent.parent
BEK = KOK / "beklemede"
Y = json.loads((KOK / "yayin.json").read_text(encoding="utf-8"))
G = json.loads((KOK / "grafikler.json").read_text(encoding="utf-8"))["grafikler"]
GAL = json.loads((KOK / "_raw" / "galeri.json").read_text(encoding="utf-8"))

SLUG, ONCEKI = Y["slug"], "turkseker"
EDITION = int(Y["edition"])
BOLUM = len([n for n in Y["_bolum_basliklari"] if not n.startswith("_")])
GRAFIK, KARE = len(G), len(GAL["kareler"])
BAS = Y["pencere"]["baslangic"]
GUN = int(Y["pencere"]["gun"])
SON_UYGULANAN = "20261203233000"   # 8 Aralık 2026: depodaki ve bütün dallardaki en yeni göç
DAMGA_ICERIK, DAMGA_DEVIR = "20261208120000", "20261208121000"
# §8.13 kurum rotasyonu, sıra 9. Kart devir anında yayına giren dosyayı
# "Yakında" diye göstermesin diye sıradakine dönüyor.
SIRADAKI_TR, SIRADAKI_EN = "TZOB / Ziraat Odaları", "TZOB / Chambers of Agriculture"

assert DAMGA_ICERIK > SON_UYGULANAN and DAMGA_DEVIR > DAMGA_ICERIK
bas_dt = datetime.strptime(BAS, "%Y-%m-%dT%H:%M:%SZ")
bas_tr = (bas_dt + timedelta(hours=3)).strftime("%d.%m.%Y %H:%M")
bit_tr = (bas_dt + timedelta(days=GUN, hours=3)).strftime("%d.%m.%Y %H:%M")

seed = subprocess.run(["node", str(DEPO / "content" / "dossiers" / "seed_dossier.mjs"), SLUG, "--stdout"],
                      cwd=str(DEPO), capture_output=True, text=True, check=True).stdout
satirlar = seed.splitlines()
assert satirlar.count("begin;") == 1 and satirlar.count("commit;") == 1, "seed'in dış işlem satırları beklenen biçimde değil"
govde = "\n".join(s for s in satirlar if s not in ("begin;", "commit;"))
assert f"if n <> {BOLUM} then" in govde, "seed'in bölüm sağlaması metindeki bölüm sayısını taşımıyor"

icerik = f"""-- ESK — Kurum Dosyası Sayı {EDITION:02d} · İÇERİK (draft)
--
-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  BU DOSYA supabase/migrations/ ALTINDA DEĞİL — ÖYLE OLMASI GEREKİYOR ║
-- ╚══════════════════════════════════════════════════════════════════════╝
--
-- `supabase db push` klasördeki HER ŞEYİ uygular. Göç migrations/ altında
-- dursa, ilgisiz bir sebeple atılan tek bir push dosyayı onay alınmadan
-- veritabanına yazardı. TMO, TİGEM, Mısır ve Türkşeker göçleri aynı
-- gerekçeyle burada beklemişti.
--
-- ÜRETİLMİŞ DOSYA: content/dossiers/{SLUG}/_raw/kur_goc.py. Elle düzenlenmez;
-- içerik değişince üreteç yeniden koşturulur, sağlamalar kendiliğinden
-- güncellenir.
--
-- ONAY ALINDIĞINDA, SIRAYLA:
--   ls supabase/migrations/ | tail        # damga bundan SONRA mı, bak
--   mv content/dossiers/{SLUG}/beklemede/*.sql supabase/migrations/
--   supabase db push
--
-- DAMGA UYARISI: CLI, uygulanmış son göçten ESKİ damgalı bir göçü SESSİZCE
-- atlıyor ve "Remote database is up to date" diyor. 8 Aralık 2026'da depodaki
-- ve bütün dallardaki en yeni göç {SON_UYGULANAN}; bu damga ondan sonra.
--
-- NE YAPAR: içeriği DRAFT olarak yazar. Taslak satır anon anahtarıyla
-- görünmüyor (RLS), yani içerik sessizce yerleşir. Durum değişikliği ikinci
-- göçte. Galeri bölümü tur='galeri' taşıyor; kısıt 20261123140000 göçüyle
-- zaten tanınıyor (Türkşeker'de uygulandı).

{govde}

-- ── Ek sağlamalar ───────────────────────────────────────────────────────
do $kontrol$
begin
  -- Grafik sayısı: grafikler.json'daki tanımların hepsi charts sütununa
  -- yazılmış olmalı; eksik tanım bölümde boş bir yer bırakır.
  if not exists (select 1 from public.country_dossiers
                  where slug = '{SLUG}' and jsonb_typeof(charts) = 'object'
                    and (select count(*) from jsonb_object_keys(charts)) = {GRAFIK}) then
    raise exception 'ESK grafik sayısı {GRAFIK} değil';
  end if;

  -- Galeri data sütununun içinde; kareler yazılmadıysa §{BOLUM - 1} boş bir
  -- başlık olarak çıkar.
  if (select jsonb_array_length(coalesce(d.data #> '{{galeri,kareler}}', '[]'::jsonb))
        from public.country_dossiers d where d.slug = '{SLUG}') <> {KARE} then
    raise exception 'ESK galerisinde {KARE} kare yok — içerik eski olabilir';
  end if;

  -- Kurum dosyası, sayı {EDITION}.
  if not exists (select 1 from public.country_dossiers
                  where slug = '{SLUG}' and tur = 'kurum' and edition = {EDITION}) then
    raise exception 'ESK kurum/sayı {EDITION} olarak yazılmadı';
  end if;
end
$kontrol$;
"""

devir = f"""-- Kurum dosyası devri — Et ve Süt Kurumu yayına giriyor
--
-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  BU DOSYA supabase/migrations/ ALTINDA DEĞİL — ÖYLE OLMASI GEREKİYOR ║
-- ╚══════════════════════════════════════════════════════════════════════╝
--
-- Devir AÇIK ONAY ister ve `supabase db push` klasördeki her şeyi uygular.
-- ÜRETİLMİŞ DOSYA: content/dossiers/{SLUG}/_raw/kur_goc.py.
--
-- ÖN KOŞUL: {DAMGA_ICERIK}_esk_icerik_draft.sql uygulanmış olmalı.
-- Birinci sağlama bunu sınıyor.
--
-- ── PENCERE ──────────────────────────────────────────────────────────────
-- ESK {BAS}'de ({bas_tr} Türkiye saati) açılıyor ve {GUN} gün sürüyor
-- ({bit_tr}'e kadar). Göç önceden uygulansa bile dosya o ana kadar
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
       starts_at    = timestamptz '{BAS}',
       ends_at      = timestamptz '{BAS}' + interval '{GUN} days',
       published_at = coalesce(published_at, now())
 where slug = '{SLUG}';

-- ── 2. Türkşeker'in penceresi devir anına ───────────────────────────────
update public.country_dossiers
   set ends_at = timestamptz '{BAS}'
 where slug = '{ONCEKI}'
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
values ('kurum', '{SIRADAKI_TR}', '{SIRADAKI_EN}', 1, true, null, null)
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
   where d.slug = '{SLUG}';
  if n <> {BOLUM} then
    raise exception 'ESK bölüm sayısı %, {BOLUM} olmalı — içerik göçü uygulanmamış olabilir', n;
  end if;

  -- 2 · durum ve pencere
  select starts_at, ends_at into bas, bit
    from public.country_dossiers where slug = '{SLUG}';
  if bas is distinct from timestamptz '{BAS}' then
    raise exception 'ESK başlangıcı % — {BAS} olmalı', bas;
  end if;
  if bit - bas <> interval '{GUN} days' then
    raise exception 'ESK penceresi % — {GUN} gün olmalı', bit - bas;
  end if;

  select count(*) into n from public.country_dossiers
   where slug = '{SLUG}' and status = 'published' and tur = 'kurum' and edition = {EDITION};
  if n <> 1 then
    raise exception 'ESK yayında/kurum/sayı {EDITION} değil';
  end if;

  -- 3 · grafik ve galeri bütünlüğü
  select count(*) into n from public.country_dossiers
   where slug = '{SLUG}' and jsonb_typeof(charts) = 'object'
     and (select count(*) from jsonb_object_keys(charts)) = {GRAFIK};
  if n <> 1 then
    raise exception 'ESK grafik sayısı {GRAFIK} değil';
  end if;

  if (select jsonb_array_length(coalesce(d.data #> '{{galeri,kareler}}', '[]'::jsonb))
        from public.country_dossiers d where d.slug = '{SLUG}') <> {KARE} then
    raise exception 'ESK galerisinde {KARE} kare yok — içerik göçü eski olabilir';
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
                    and ad_tr = '{SIRADAKI_TR}') then
    raise exception 'Kurum takviminin birinci sırasında {SIRADAKI_TR} yok';
  end if;

  -- 6 · BAYRAK TAM ELDEN ELE GEÇİYOR: Türkşeker'in bitişi ESK'nin başlangıcı.
  select ends_at into bit from public.country_dossiers where slug = '{ONCEKI}';
  if bit is distinct from timestamptz '{BAS}' then
    raise exception 'Türkşeker bitişi % — ESK başlangıcıyla aynı olmalı', bit;
  end if;

  -- 7 · ŞU AN kurum şeridi boş değil. Göç devirden önce uygulanıyorsa bu
  -- anda hâlâ Türkşeker görünmeli.
  select count(*) into n from public.country_dossiers
   where tur = 'kurum' and status = 'published'
     and starts_at <= now() and ends_at > now();
  if now() < timestamptz '{BAS}' and n <> 1 then
    raise exception 'Devir anından önce kurum şeridinde % dosya var, 1 olmalı', n;
  end if;
end
$kontrol$;
"""

BEK.mkdir(exist_ok=True)
# Eski damgalı bir kopya kalmasın: beklemede/ altında yalnız bu iki dosya durur.
for eski in BEK.glob("*.sql"):
    if eski.name not in (f"{DAMGA_ICERIK}_esk_icerik_draft.sql", f"{DAMGA_DEVIR}_dosya_devri_esk.sql"):
        raise SystemExit(f"✗ beklemede/ altında tanınmayan göç var: {eski.name} — elle bak, silme")
(BEK / f"{DAMGA_ICERIK}_esk_icerik_draft.sql").write_text(icerik, encoding="utf-8")
(BEK / f"{DAMGA_DEVIR}_dosya_devri_esk.sql").write_text(devir, encoding="utf-8")
print(f"  ✓ beklemede/{DAMGA_ICERIK}_esk_icerik_draft.sql · {len(icerik) / 1024:.1f} KB")
print(f"  ✓ beklemede/{DAMGA_DEVIR}_dosya_devri_esk.sql · {len(devir) / 1024:.1f} KB")
print(f"    {BOLUM} bölüm · {GRAFIK} grafik · {KARE} kare · pencere {BAS} + {GUN} gün "
      f"({bas_tr} → {bit_tr} TR)")
