-- TMO · çizim düzeltmesi (§3 ve `urun_yetkisi_cizelge`)
--
-- BU DOSYA supabase/migrations/ ALTINDA DEĞİL. content/dossiers/_ortak/arsiv_cizim_goc.py
-- üretti; elle düzenlemeyin. Onay alındığında: önce `ls supabase/migrations/ | tail`,
-- sonra bu dosyayı supabase/migrations/'a taşıyın ve `supabase db push`.
-- DAMGA: 20261208131000 — migrations/'daki en yeni göçten (20261203233000) ve ESK'nin bekleyen
-- devir göçünden (20261208121000) sonra; CLI eski damgalı göçü sessizce atlar.
--
-- NE YAPAR: yalnız §3 gövdesini ve `urun_yetkisi_cizelge` grafiğini yeniler. status, tarih ve öteki
-- bölümlere dokunmaz; arşivdeki satırda da çalışır.

do $goc$
declare n integer;
begin
  update public.dossier_sections
     set body_tr = $dsr$Ofis kurulduktan bir yıl sonra dünya savaşa girdi. Türkiye savaşa girmedi ama ekonomisi
savaş şartlarına girdi — ve TMO'nun görev listesi hızla uzadı.

27 Ekim 1939'da arpa ve yulaf eklendi. 28 Kasım 1940'ta çavdar. 25 Nisan 1941'de mısır.
13 Ağustos 1941'de kuru fasulye ve pirinç. Üç yıl içinde tek ürünlü bir kurum, hububat ve
bakliyatın neredeyse tamamını kapsayan bir kuruma dönüştü.

Sonra liste tarımın da dışına taştı. O yıllarda ve sonrasında TMO benzin, otomobil
lastiği, et kavurması, margarin, kahve, nohut, akdarı, fasulye, mercimek, bakla, börülce,
susam, yağlı tohum, kasaplık hayvan, balık ve yonca tohumu alımıyla da görevlendirildi.

Bu liste bir kurumun görev tanımından çok bir ülkenin ihtiyaç listesi gibi okunuyor —
çünkü öyle. Kıtlık döneminde temel malların toplanması ve dağıtılması işini büyük ölçüde
bu kurum yürüttü. Ekmeklik buğdayı toplayan aynı ofis, benzin ve otomobil lastiği de
dağıtıyordu.

Savaş bitince liste daraldı; TMO asıl alanına, hububat ve bakliyata döndü. Ama o dönemden
kalıcı bir ilke miras kaldı: **ihtiyaç doğduğunda Ofis'e yeni görev verilir.** Kanunu
değiştirmeye gerek yoktur; bir kararla ürün listesine ekleme yapılır.

Bu mekanizmanın bugün de çalıştığını görmek zor değil:

**2006–2009** arasında ve yeniden **Nisan 2017**'de kabuklu fındık alımıyla
görevlendirildi. Fındık, Türkiye'nin dünya pazarında lider olduğu bir üründür ve fiyat
dalgalanması doğrudan Karadeniz'in gelirini etkiler.

**2017**'de, tarihinde ilk defa, çekirdeksiz kuru üzüm aldı.

**2019**'da kuru incir, **2020**'de kuru kayısı listeye girdi. Üçü de Ege ve Akdeniz'in
ihracat ürünleri; üçünde de fiyat, dünya talebine bağlı olarak sert oynayabiliyor.

**2021**'de kuru soğan ve yemeklik patates alındı. Bu sonuncusu farklıydı: üreticinin
piyasaya arz edemediği ürün satın alındı ve ihtiyaç sahiplerine ücretsiz dağıtıldı.
Yani yapılan iş bir piyasa müdahalesi değil, bir yardım operasyonuydu.

Son yıllarda kuruma tarım dışından sayılabilecek bir görev daha verildi: ilaç etken
maddesi üretimi amaçlı kenevir yetiştiriciliğinin kontrolü.

Seksen sekiz yılda kurumun ne yaptığı defalarca değişti. Değişmeyen, kurumun ne için var
olduğu: fiyat çiftçinin aleyhine döndüğünde devletin sahaya inebileceği bir eli olması.$dsr$,
         body_en = $dsr$A year after the Office was founded, the world went to war. Türkiye did not enter the war, but its economy entered war conditions — and TMO's list of duties grew quickly.

Barley and oats were added on 27 October 1939. Rye on 28 November 1940. Maize on 25 April 1941. Dry beans and rice on 13 August 1941. Within three years a single-product institution came to cover almost all cereals and pulses.

Then the list spilled outside agriculture. In those years and after, TMO was also charged with buying petrol, car tyres, tinned meat, margarine, coffee, chickpeas, millet, beans, lentils, broad beans, cowpeas, sesame, oilseeds, slaughter animals, fish and alfalfa seed.

That list reads less like an institution's mandate than a country's list of needs — because that is what it was. During shortage, the work of collecting and distributing basic goods fell largely to this body. The same office that collected bread wheat was also distributing petrol and tyres.

When the war ended the list narrowed and TMO returned to its core field. But one principle survived: **when a need arises, the Office is given a new duty.** No change of law is required; a decision adds a product to the list.

It is not hard to see the same mechanism working today:

Between **2006 and 2009**, and again in **April 2017**, it was charged with buying hazelnuts. Türkiye leads the world market in hazelnuts, and price swings feed straight into the income of the Black Sea coast.

In **2017**, for the first time in its history, it bought raisins.

**2019** brought dried figs, **2020** dried apricots. All three are export crops of the Aegean and Mediterranean, and in all three the price can swing hard with world demand.

In **2021** it bought onions and table potatoes. This one was different: crops the producer could not place on the market were purchased and distributed free of charge to those in need. What was done there was not a market intervention but a relief operation.

In recent years one more duty arrived, arguably from outside agriculture: control of hemp cultivation for pharmaceutical active ingredients.

Over eighty-eight years what the institution does has changed many times. What has not changed is why it exists: so that the state has a hand it can put into the field when the price turns against the farmer.$dsr$
   where dossier_id = (select id from public.country_dossiers where slug = 'tmo')
     and ord = 3;
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception 'tmo §3: % satır güncellendi, 1 olmalı', n;
  end if;

  update public.country_dossiers
     set charts = jsonb_set(charts, '{urun_yetkisi_cizelge}', $dsj${"tur": "zaman_cizelgesi", "baslik": {"tr": "Yetki alanı kanunla değil kararla genişledi", "en": "The mandate widened by decree, not by law"}, "olaylar": [{"yil": 1938, "baslik": {"tr": "13 Temmuz: kuruluş, buğday ve uyuşturucu madde tekeli", "en": "13 July: founding, wheat and the narcotics monopoly"}, "aciklama": {"tr": "3491 sayılı Kanun. Alım yeri ve fiyatı Bakanlar Kurulu kararına bırakıldı.", "en": "Law 3491. Where and at what price to buy was left to cabinet decision."}}, {"yil": 1939, "baslik": {"tr": "27 Ekim: arpa ve yulaf", "en": "27 October: barley and oats"}, "aciklama": {"tr": "", "en": ""}}, {"yil": 1940, "baslik": {"tr": "28 Kasım: çavdar", "en": "28 November: rye"}, "aciklama": {"tr": "", "en": ""}}, {"yil": 1941, "baslik": {"tr": "25 Nisan: mısır", "en": "25 April: maize"}, "aciklama": {"tr": "", "en": ""}}, {"yil": 1941, "baslik": {"tr": "13 Ağustos: kuru fasulye ve pirinç", "en": "13 August: dry beans and rice"}, "aciklama": {"tr": "Savaş yıllarında liste tarımı aştı: benzin, otomobil lastiği, kahve, margarin, et kavurması.", "en": "During the war the list outgrew agriculture: petrol, tyres, coffee, margarine, tinned meat."}}, {"yil": 2017, "baslik": {"tr": "Kuru üzüm — tarihinde ilk defa", "en": "Raisins — for the first time"}, "aciklama": {"tr": "Aynı yıl kabuklu fındıkta yeniden görevlendirme.", "en": "The same year, hazelnuts were assigned again."}}, {"yil": 2019, "baslik": {"tr": "Kuru incir", "en": "Dried figs"}, "aciklama": {"tr": "", "en": ""}}, {"yil": 2020, "baslik": {"tr": "Kuru kayısı", "en": "Dried apricots"}, "aciklama": {"tr": "", "en": ""}}, {"yil": 2021, "baslik": {"tr": "Kuru soğan ve yemeklik patates", "en": "Onions and table potatoes"}, "aciklama": {"tr": "Üreticinin piyasaya arz edemediği ürünler alınıp ihtiyaç sahiplerine ücretsiz dağıtıldı.", "en": "Crops producers could not place on the market were bought and distributed free of charge."}}]}$dsj$::jsonb, false),
         updated_at = now()
   where slug = 'tmo' and charts ? 'urun_yetkisi_cizelge';
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception 'tmo urun_yetkisi_cizelge: % satır güncellendi, 1 olmalı', n;
  end if;
end
$goc$;

do $kontrol$
declare c jsonb;
begin
  if exists (select 1 from public.dossier_sections s
              join public.country_dossiers d on d.id = s.dossier_id
             where d.slug = 'tmo' and s.ord = 3
               and (s.body_tr ~ '(^|\n)[ \t]*- ' or s.body_en ~ '(^|\n)[ \t]*- ')) then
    raise exception 'tmo §3 hâlâ madde satırı taşıyor';
  end if;
  select charts into c from public.country_dossiers where slug = 'tmo';
  if exists (select 1 from jsonb_array_elements(c->'urun_yetkisi_cizelge'->'olaylar') o where o ? 'yil_ek') then
    raise exception 'urun_yetkisi_cizelge hâlâ yil_ek taşıyor';
  end if;
end
$kontrol$;
