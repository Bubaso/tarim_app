-- TURKSEKER · çizim düzeltmesi (§22 ve `pancarin_yolu`)
--
-- BU DOSYA supabase/migrations/ ALTINDA DEĞİL. content/dossiers/_ortak/arsiv_cizim_goc.py
-- üretti; elle düzenlemeyin. Onay alındığında: önce `ls supabase/migrations/ | tail`,
-- sonra bu dosyayı supabase/migrations/'a taşıyın ve `supabase db push`.
-- DAMGA: 20261208130000 — migrations/'daki en yeni göçten (20261203233000) ve ESK'nin bekleyen
-- devir göçünden (20261208121000) sonra; CLI eski damgalı göçü sessizce atlar.
--
-- NE YAPAR: yalnız §22 gövdesini ve `pancarin_yolu` grafiğini yeniler. status, tarih ve öteki
-- bölümlere dokunmaz; arşivdeki satırda da çalışır.

do $goc$
declare n integer;
begin
  update public.dossier_sections
     set body_tr = $dsr$**TÜRKŞEKER — Şeker Sektör Raporu 2025.** Türkiye Şeker Fabrikaları A.Ş.
Sektörün tarihsel gelişimi, kota tabloları (Tablo 23, 24), üretici ve
üretim tabloları (Tablo 26, 27), ithalat tablosu (Tablo 36).

**TÜRKŞEKER — 2024-2028 Stratejik Plan.** Türkiye Şeker Fabrikaları A.Ş.
Kurumsal tarihçe, personel tabloları (Tablo 16, 17, 18), gayrimenkul
tablosu (Tablo 21).

**4634 sayılı Şeker Kanunu.** 19 Nisan 2001. Kota rejimi, fiyat esasları.

**Türkiye Şeker Fabrikaları A.Ş. Ana Statüsü.**

**FAOSTAT — Production: Crops and livestock products.** Türkiye şeker
pancarı üretim, alan ve verim serisi, 1961-2024.

**USDA Foreign Agricultural Service — Production, Supply and
Distribution.** Dünya ve Türkiye şeker üretim, tüketim ve ticaret verileri.$dsr$,
         body_en = $dsr$**TÜRKŞEKER — Sugar Sector Report 2025.** Türkiye Şeker Fabrikaları A.Ş.
Historical development of the sector, quota tables (Tables 23, 24), grower
and production tables (Tables 26, 27), import table (Table 36).

**TÜRKŞEKER — Strategic Plan 2024-2028.** Türkiye Şeker Fabrikaları A.Ş.
Institutional history, staff tables (Tables 16, 17, 18), property table
(Table 21).

**Sugar Law 4634.** 19 April 2001. Quota regime, pricing principles.

**Articles of Association of Türkiye Şeker Fabrikaları A.Ş.**

**FAOSTAT — Production: Crops and livestock products.** Türkiye sugar beet
production, area and yield series, 1961-2024.

**USDA Foreign Agricultural Service — Production, Supply and
Distribution.** World and Türkiye sugar production, consumption and trade.$dsr$
   where dossier_id = (select id from public.country_dossiers where slug = 'turkseker')
     and ord = 22;
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception 'turkseker §22: % satır güncellendi, 1 olmalı', n;
  end if;

  update public.country_dossiers
     set charts = jsonb_set(charts, '{pancarin_yolu}', $dsj${"tur": "islem_akisi", "baslik": {"tr": "Çiftçi pancarını nasıl satar", "en": "How a grower sells their beet"}, "kaynak": "TÜRKŞEKER · Şeker Sektör Raporu 2025 · 4634 sayılı Şeker Kanunu, madde 4", "not": {"tr": "Sözleşmeli üretimin Türkiye'de ilk ve en yaygın uygulandığı ürün şeker pancarıdır. Pancar bir münavebe bitkisi: bölgeye göre üç ya da dört yılda bir ekiliyor.", "en": "Sugar beet is the crop for which contract farming was first and is most widely used in Türkiye. Beet is a rotation crop, sown every three or four years depending on the region."}, "adimlar": [{"aktor": {"tr": "Üretici ve şirket", "en": "Grower and company"}, "baslik": {"tr": "Sözleşme imzalanır", "en": "The contract is signed"}, "aciklama": {"tr": "Her yıl ekimden önce Şeker Pancarı Üretim Sözleşmesi yapılır.", "en": "A Sugar Beet Production Contract is made each year before sowing."}, "cikti": {"tr": "Şeker Pancarı Üretim Sözleşmesi", "en": "Sugar Beet Production Contract"}}, {"aktor": {"tr": "Şirket", "en": "Company"}, "baslik": {"tr": "Fiyat ekimden önce belirlenir", "en": "The price is set before sowing"}, "aciklama": {"tr": "A kotası pancar fiyatı; yıllık enflasyon, üretici maliyetlerindeki artış, dünya pancar fiyatları ve alternatif ürün paritesi dikkate alınarak belirlenir.", "en": "The A quota beet price is set with regard to annual inflation, the rise in growers' costs, world beet prices and the parity of alternative crops."}}, {"aktor": {"tr": "Şirket", "en": "Company"}, "baslik": {"tr": "Avans verilir", "en": "An advance is paid"}, "aciklama": {"tr": "Tohum ve gübre gibi ayni destekler ile nakdi avanslar. Pancar teslim edilmeden önce bedelin yaklaşık yüzde 35'i faiz yansıtılmaksızın ödenir.", "en": "Support in kind, such as seed and fertiliser, and cash advances. About 35 per cent of the price is paid before delivery, with no interest charged."}}, {"aktor": {"tr": "Üretici", "en": "Grower"}, "baslik": {"tr": "Ekim ve hasat", "en": "Sowing and harvest"}, "aciklama": {"tr": "Pancar münavebe ile ekilir; bölgeye göre üç ya da dört yılda bir.", "en": "Beet is sown in rotation, every three or four years by region."}}, {"aktor": {"tr": "Üretici", "en": "Grower"}, "baslik": {"tr": "Pancar teslim edilir", "en": "The beet is delivered"}, "aciklama": {"tr": "Teslimle birlikte nakliye destek ödemesi devreye girer.", "en": "Delivery brings the transport support payment into play."}}, {"aktor": {"tr": "Şirket", "en": "Company"}, "baslik": {"tr": "Bedel ve primler ödenir", "en": "Price and premiums are paid"}, "aciklama": {"tr": "Kota tamamlama primi, pancar üretimini teşvik primi, temizleme ve yükleme primi.", "en": "Quota completion premium, production incentive premium, cleaning and loading premium."}, "secenekler": [{"tr": "İstihkak posa bedelsiz verilir", "en": "Pulp is supplied free of charge"}]}]}$dsj$::jsonb, false),
         updated_at = now()
   where slug = 'turkseker' and charts ? 'pancarin_yolu';
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception 'turkseker pancarin_yolu: % satır güncellendi, 1 olmalı', n;
  end if;
end
$goc$;

do $kontrol$
declare c jsonb;
begin
  if exists (select 1 from public.dossier_sections s
              join public.country_dossiers d on d.id = s.dossier_id
             where d.slug = 'turkseker' and s.ord = 22
               and (s.body_tr ~ '(^|\n)[ \t]*- ' or s.body_en ~ '(^|\n)[ \t]*- ')) then
    raise exception 'turkseker §22 hâlâ madde satırı taşıyor';
  end if;
  select charts into c from public.country_dossiers where slug = 'turkseker';
  if exists (select 1 from jsonb_array_elements(c->'pancarin_yolu'->'adimlar') a where a ? 'belge') then
    raise exception 'pancarin_yolu hâlâ belge alanı taşıyor';
  end if;
  if (c->'pancarin_yolu'->'not'->>'tr') like '%boş bırakıldı%' then
    raise exception 'pancarin_yolu notunda süreç cümlesi duruyor';
  end if;
end
$kontrol$;
