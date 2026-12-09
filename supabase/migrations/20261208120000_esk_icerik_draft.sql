-- ESK — Kurum Dosyası Sayı 08 · İÇERİK (draft)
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
-- ÜRETİLMİŞ DOSYA: content/dossiers/esk/_raw/kur_goc.py. Elle düzenlenmez;
-- içerik değişince üreteç yeniden koşturulur, sağlamalar kendiliğinden
-- güncellenir.
--
-- ONAY ALINDIĞINDA, SIRAYLA:
--   ls supabase/migrations/ | tail        # damga bundan SONRA mı, bak
--   mv content/dossiers/esk/beklemede/*.sql supabase/migrations/
--   supabase db push
--
-- DAMGA UYARISI: CLI, uygulanmış son göçten ESKİ damgalı bir göçü SESSİZCE
-- atlıyor ve "Remote database is up to date" diyor. 8 Aralık 2026'da depodaki
-- ve bütün dallardaki en yeni göç 20261203233000; bu damga ondan sonra.
--
-- NE YAPAR: içeriği DRAFT olarak yazar. Taslak satır anon anahtarıyla
-- görünmüyor (RLS), yani içerik sessizce yerleşir. Durum değişikliği ikinci
-- göçte. Galeri bölümü tur='galeri' taşıyor; kısıt 20261123140000 göçüyle
-- zaten tanınıyor (Türkşeker'de uygulandı).

-- ESK — Et ve Süt Kurumu — Ülke Dosyası · seed
--
-- ÜRETİLMİŞ DOSYA — elle düzenlemeyin.
-- Kaynak:  content/dossiers/esk/
-- Üretim:  node content/dossiers/seed_dossier.mjs esk
-- Tarih:   2026-12-09T18:10:28.002Z
--
-- Bölüm: 20 · TR ~4.064 kelime · EN ~5.685 kelime
-- Metindeki her rakam data.json'dan, data.json _raw/'dan geliyor.
--
-- Yeniden çalıştırılabilir: dosyayı günceller, bölümleri silip yeniden yazar.
-- Bölümler upsert değil sil-yaz, çünkü bir revizyonda bölüm sayısı azalırsa
-- upsert eski fazlalığı geride bırakırdı.


insert into public.country_dossiers
  (slug, name_tr, name_en, iso3, tur, kurulus_belgesi, edition,
   thesis_tr, thesis_en, theme, data, charts, anahtar_kelimeler,
   cover_url, cover_credit, video_url, status, starts_at, ends_at, published_at)
values (
  'esk',
  'ESK — Et ve Süt Kurumu',
  'ESK — Meat and Milk Board',
  null,
  'kurum',
  $dsr$Et ve Balık Kurumu · 1 Ekim 1952 — 3780 sayılı Milli Korunma Kanunu md. 6 · ve BKK 2013/4553 · RG 27/4/2013 · 28630$dsr$,
  8,
  $dsr$Piyasanın iki kapısı: arz fazlasında üreticiden alan, arz açığında ithal eden kurum.$dsr$,
  $dsr$The market's two doors: the institution that buys from producers in a glut and imports in a shortfall.$dsr$,
  $dsr${"_dosya":"Et ve Süt Kurumu — Kurum Dosyası Sayı 08 · tasarım künyesi","_amac":"Evrak görsel dilinin bu dosyadaki uygulaması. DossierTheme bu dosyadan üretilir.","_kural":"Buradaki hiçbir kontrast sayısı elle yazılmadı. Hepsi _ortak/kontrast.py'nin ölçü fonksiyonuyla ÖLÇÜLDÜ ve bu dosya _raw/kur_tasarim.py'den üretildi; dogrula_tasarim.py her sayıyı yeniden ölçüp karşılaştırıyor.","_uretec":"content/dossiers/esk/_raw/kur_tasarim.py","tez_cumlesi":{"tr":"Piyasanın iki kapısı: arz fazlasında üreticiden alan, arz açığında ithal eden kurum.","en":"The market's two doors: the institution that buys from producers in a glut and imports in a shortfall.","_not":"§8.2 — tez cümlesi İDDİA KURMAZ, tanıtır. Dizinin bir kez durdurulma sebebi iddianame tonuydu."},"kume":{"ad":"Üretim","sira":9,"kagit_vurgu":"#1F5626","kapak_vurgu":"#4CC756","_devralindi":"Küme TİGEM dosyasında (Sayı 06) kuruldu; Türkşeker (Sayı 07) ve Et ve Süt Kurumu orada ADIYLA anıldı. Yeni küme açılmadı, yeni renk üretilmedi.","gerekce":"Devletin BİZZAT ÜRETİCİ olması. ESK on dört işyerinde hayvan kesiyor, eti parçalıyor, şarküteri ve süt ürünü üretiyor; yalnız kural koyan düzenleyici değil, kendi tesisinde üreten KİT."},"palet":{"ad":"Evrak — kağıt gövde","kaynak_fikir":"Kurumun manzarası yok; maddi karşılığı kağıttır. Bu dosyada kağıt ayrıca konunun kendisi: kurum 1952'de bir kanun maddesiyle (3780 sayılı Milli Korunma Kanunu, md. 6) doğdu; besicinin ithal danası bir sözleşmeyle, kurbanlığı bir sevk raporuyla, süt üreticisinin tozu bir birlik sözleşmesiyle kuruma geliyor.","mod":"KOYU KAPAK → KAĞIT GÖVDE. Dosya sayfası sistem açık/koyu tercihini izlemez.","mod_gerekcesi":"Fiziksel dosyanın kendisi: dışı mukavva kapak, içi kağıt.","sayfa":{"zemin":{"hex":"#E3E7E5","rol":"Sayfa zemini — arşiv kağıdı","kontrast_app_krem":1.109},"yuzey":{"hex":"#F0F2F0","rol":"Kart, tablo, kayıt bloğu","kontrast_zemin":1.11},"murekkep":{"hex":"#15191A","rol":"Gövde metni","kontrast_zemin":14.19,"kontrast_yuzey":15.74},"sessiz":{"hex":"#575F61","rol":"Meta, kaynak satırı, altyazı","kontrast_zemin":5.23,"kontrast_yuzey":5.81},"vurgu":{"hex":"#1F5626","rol":"Üretim — rakamlar, başlık vurguları, ülke serisi","kontrast_zemin":6.96,"kontrast_yuzey":7.72},"ikincil":{"hex":"#575F61","rol":"Karşılaştırmanın ikinci ölçüsü — ithal/yerli ayrımında ikinci kapı","kontrast_zemin":5.23,"kontrast_yuzey":5.81,"_not":"Kasıtlı olarak NÖTR, TİGEM'deki kararın aynısı. Bu dosyada ikinci seri iki kapının öteki yüzü (yerli ↔ ithal) — başka bir KURUM TÜRÜ değil, aynı kurumun öbür eli. Başka kümenin rengi ödünç alınsaydı okur orada bir kurum türü arardı."},"cizgi":{"hex":"#C0C6C3","rol":"Marj rayı, tablo kuralı","kontrast_zemin":1.39},"cizgiVurgu":{"hex":"#767E7C","rol":"Bölüm ayırıcı, motif","kontrast_zemin":3.34}},"kapak":{"zemin":{"hex":"#131718","rol":"Kapak zemini — mukavva"},"yuzey":{"hex":"#1D2325","rol":"Kapak üstü blok","kontrast_zemin":1.13},"murekkep":{"hex":"#F0F2F0","rol":"Kapak başlığı","kontrast_zemin":16.04},"sessiz":{"hex":"#98A1A2","rol":"Seri etiketi, belge satırı","kontrast_zemin":6.84},"vurgu":{"hex":"#4CC756","rol":"Üretim, kapak karşılığı","kontrast_zemin":8.26}},"serit":{"_amac":"Ana sayfadaki dosya şeridi sayfanın içinde yaşıyor; krem zemin.","murekkep":{"hex":"#15191A","kontrast_krem":15.73},"vurguKoyu":{"hex":"#1F5626","rol":"Üretim'in krem zemindeki karşılığı","kontrast_krem":7.72},"ikincilKoyu":{"hex":"#575F61","kontrast_krem":5.8},"_ayrisma":{"uygulamanin_yapisal_yesili":"#2F4B2E","oran":1.12,"_not":"Aynı risk TİGEM'de ölçülmüştü ve bu dosyada aynen duruyor: kümenin rengi yeşil, uygulamanın yapısal yeşili #2F4B2E. Kart kendi zemininden parlaklıkla değil, krem zemin üzerindeki konumuyla ayrışıyor. Dizinin en dar aralığı."}}},"motif":{"ad":"Cetvel çizgisi","tanim":"Defter ve resmî evrak kağıdının marj rayı: solda dikey ray, aralarda ince yatay kural çizgileri.","gerekce":"Kuruma göre DEĞİŞMEZ, dizi kimliğidir (§8.4). Değişen renktir.","uygulama":{"opaklik":"%8","renk":"cizgiVurgu #767E7C üzerine opaklık","bicim":"Vektör (CustomPainter) — telif yok, ölçeklenir","yerlesim":"Bölüm ayırıcılarında ve kapak altı geçiş bandında. Gövde metninin ARKASINDA kullanılmaz.","aralik_notu":"Izgara aralığı 24 px'in altına inmeyecek (moiré)."}},"kapak":{"yon":"Kuruluş belgesinden kurulan tipografik kapak","gerekce":"Fotoğraf kapak yine reddedildi (§8.8). Bu dosyada ayrıca bir sebep daha var: kurumun kuruluş karesi YOK. Wikimedia Commons'ta da Salt Araştırma'da da Et ve Balık Kurumu'na ait tek kare bulunmuyor (ölçüldü, 8 Aralık 2026).","sinir":"Kapak bir belgeyi ALINTILAR, TAKLİT ETMEZ. Resmî Gazete anteti, mühür, arma veya kurum logosu yeniden üretilmez. Kapakta her zaman seri etiketi ve sayı numarası bulunur.","tipografi_katmani":{"ust_satir":"KURUM DOSYASI · 08 · ÜRETİM","baslik":"ET VE SÜT KURUMU","_baslik_notu":"Büyük harfler ELLE yazıldı. Türkçede upper() 'i' harfini 'I' yapıyor; dizide aynı hata iki kez yaşandı (§8.5, _Kartlar ve yaka başlığı). Bu başlıkta i yok ama kural harf harf değil, yöntem olarak uygulanıyor.","belge_satiri":"Et ve Balık Kurumu · 1 Ekim 1952 — 3780 sayılı Milli Korunma Kanunu, madde 6","_iki_ad_notu":"Kurum 1952'de Et ve Balık Kurumu adıyla kuruldu; adı 27 Nisan 2013'te Et ve Süt Kurumu oldu (BKK 2013/4553, RG 28630). Kapak bugünkü adı başlıkta, doğduğu adı belge satırında taşıyor."}},"_yasak":["Kurum logosu, arma, mühür, Resmî Gazete anteti — yeniden üretilmez.","Kapakta fotoğraf (§8.8).","Stok 'mutlu çiftçi' fotoğrafı ve dekoratif ikon seti.","Tabakta pişmiş et, mangal, kasap vitrininde süslü sunum: 'et' kelimesinin en yıpranmış stok karesi ve dosyanın anlattığı şey sofra değil, PİYASA.","Bardağa dökülen süt, süt sıçraması: 'süt' kelimesinin stok klişesi. Kurumun süt işi çiğ sütün toza, kremaya, tereyağına çevrilip piyasadan çekilmesi.","Çayırda otlayan tek inek, gün batımında sürü: 'hayvancılık' klişesi. Kurumun hayvanı kantarda, gemide, kesimhanede ve besicinin ahırında.","Grafikte rengi tek ayırt edici işaret yapmak (bkz. renk_korlugu)."],"renk_korlugu":{"_olcum":"TİGEM · _raw/kontrast.py · Viénot-Mollon benzetimi + CIE76 ΔE","_ayni_kume":"Küme TİGEM ile aynı olduğu için ayrışma ölçümü de aynı; yeniden ölçülmedi, kararı devralındı.","KARAR":"RENK TEK BAŞINA HİÇBİR YERDE ANLAM TAŞIMAZ. Üretim kümesinin kağıt vurgusu deuteranopi altında Kamu gücü'ne ΔE 3,6 mesafede; dizinin mevcut tabanı zaten 2,0. Her grafikte rol BİÇİMLE de ayrışıyor (etiket, tarama, konum)."}}$dsr$::jsonb,
  $dsr${"_dosya":"ESK — Kurum Dosyası Sayı 08","_kural":"KİLİTLİ KATMAN. Metindeki her rakam buradan okunur; metne elle rakam yazılmaz. Kaynaklar _raw/ altındaki çıkarımlar; onlar da kurumun kendi belgelerine (faaliyet raporları, ana statü, duyurular, HAYGEM talimatı) bağlı.","_uretim":"build_data.py · 2026-12-08","kimlik":{"milli_korunma":{"kanun_no":3780,"kabul":"1940-01-18","rg_tarih":"1940-01-26","rg_sayi":4417},"kurulus":{"tarih":"1952-10-01","faaliyete_gecis":"1953-01-01","sermaye_milyon_tl":40,"bakanlik":"Ticaret Bakanlığı","ilk_kombina":{"Erzurum":1953,"Ankara":1955,"Konya":1956,"Zeytinburnu":1956},"zirve_isyeri":35,"zirve_dokum":{"et_kombinasi":29,"tavuk_kombinasi":2,"et_isleme":2,"balik_mamulleri":1,"soguk_depo":1}},"karkas_beyani_kg":{"kurulus":80,"sonra_ustunde":200},"genel_mudur":{"sayi":28,"ilk":{"ad":"E. Celal BARLAS","baslangic":"19.12.1952"},"bugun":{"ad":"Mücahid TAYLAN","baslangic":"29.05.2025"}},"ad_degisikligi":{"rg":"2013-04-27","ana_statu_rg":"2014-09-25"},"et_kombinasi_zirve":29,"_zirve_dayanak":"2009 FR: ilk dört kombina (Erzurum 1953, Ankara 1955, Konya ve Zeytinburnu 1956) + 'müteakip yıllarda açılan 25 et kombinası' = 29. 2024 FR: Erzurum + 'müteakip yıllarda açılan 28 et kombinası' = 29.","_isyeri_toplami_serhi":"Toplam işyeri: 2009 FR, 2024 FR ve site 35; 2016 FR aynı kalıpla 37. Metne toplam girmez."},"ozellestirme":{"kapsama_alinma":"1992-05-20","as_donusum":"1993-01-22","sure_yil":13,"_sayim_serhi":"Satılan işletme: 12 raporda 19, 2016 FR'de 18, sitede 20; 2009 tarihçesinin kendi listesi 18/4/3, 2014 Tablo 1 19 satış + 8 devir. Ankara: 2009 'Haziran 1996 kapatıldı', 2014 ve site '03.07.1995 satıldı'. Metne sayım ve Ankara'nın akıbeti girmez.","_ham":{"ozellestirilen_1995":12,"satilan":19,"devredilen":5,"kapatilan":3,"kapsamdan_cikis":"2005-08-26","bakanlik_iliskisi":"2005-10-06"}},"isyeri":{"isyeri_sayisi":14,"et_kombinalari":[{"ad":"Adana Et Kombinası","buyukbas_kesim_gun_bas":200,"kucukbas_kesim_gun_bas":2200,"depo_ton":2193},{"ad":"Ağrı Et Kombinası","buyukbas_kesim_gun_bas":80,"kucukbas_kesim_gun_bas":500,"depo_ton":294},{"ad":"Bingöl Et Kombinası","buyukbas_kesim_gun_bas":176,"kucukbas_kesim_gun_bas":1760,"depo_ton":2130},{"ad":"Denizli Et Kombinası","buyukbas_kesim_gun_bas":150,"kucukbas_kesim_gun_bas":400,"depo_ton":1555},{"ad":"Diyarbakır Et Kombinası","buyukbas_kesim_gun_bas":200,"kucukbas_kesim_gun_bas":2000,"depo_ton":666},{"ad":"Erzurum Et Kombinası","buyukbas_kesim_gun_bas":200,"kucukbas_kesim_gun_bas":1490,"depo_ton":1529},{"ad":"İstanbul Et İşletmesi","buyukbas_kesim_gun_bas":null,"kucukbas_kesim_gun_bas":null,"depo_ton":496},{"ad":"Sakarya Et Kombinası","buyukbas_kesim_gun_bas":null,"kucukbas_kesim_gun_bas":null,"depo_ton":null},{"ad":"Sincan Et Kombinası","buyukbas_kesim_gun_bas":40,"kucukbas_kesim_gun_bas":200,"depo_ton":428},{"ad":"Sivas Et Kombinası","buyukbas_kesim_gun_bas":50,"kucukbas_kesim_gun_bas":395,"depo_ton":1073},{"ad":"Trabzon Et Kombinası","buyukbas_kesim_gun_bas":40,"kucukbas_kesim_gun_bas":70,"depo_ton":575},{"ad":"Van Et Kombinası","buyukbas_kesim_gun_bas":70,"kucukbas_kesim_gun_bas":200,"depo_ton":1506},{"ad":"Yozgat Et ve Süt Kombinası","buyukbas_kesim_gun_bas":100,"kucukbas_kesim_gun_bas":300,"depo_ton":640}],"erzincan_tavuk":{"kanatli_kesim_saat_adet":8000,"depo_ton":1750},"yozgat_sut":{"cig_sut_isleme_ton":45,"depo_ton":90},"sakarya_ara":{"tarih":"2025-12-26","_cumle":"Makamın 26.12.2025 tarihli Olurları gereği, Sakarya Et Kombinasının faaliyetlerine deprem riski nedeniyle ara verilmiştir."},"acilis_yili":{"Adana":{"ilk":1975,"yeni_kombina":null},"Ağrı":{"ilk":1976,"yeni_kombina":2006},"Sincan":{"ilk":1973,"yeni_kombina":null},"Bingöl":{"ilk":1988,"yeni_kombina":null},"Denizli":{"ilk":2014,"yeni_kombina":null},"Diyarbakır":{"ilk":1973,"yeni_kombina":null},"Erzincan":{"ilk":2016,"yeni_kombina":null},"Erzurum":{"ilk":1953,"yeni_kombina":2017},"Sakarya":{"ilk":1978,"yeni_kombina":null},"Sivas":{"ilk":2017,"yeni_kombina":null},"Van":{"ilk":1980,"yeni_kombina":2020},"Yozgat":{"ilk":2011,"yeni_kombina":null}},"yozgat_sut_isletmesi_eklendi":2022,"buyukbas_kesim_toplam_gun_bas":1306},"yerli_alim":{"seri_kurbanlik_haric":{"2018":157096,"2019":242049,"2020":27253,"2021":25011,"2022":44902,"2023":43516,"2024":16309,"2025":19912},"artis_2019":{"onceki_yil_bas":157096,"bas":242049,"artis_yuzde":54},"kucukbas_2025_bas":7146,"kanatli_2025_adet":4728998,"program_2025":{"govde_buyukbas":{"program_kg":29900000,"gerceklesme_kg":5175875,"gerceklesme_yuzde":17.3},"govde_kucukbas":{"program_kg":661000,"gerceklesme_kg":212126,"gerceklesme_yuzde":32.1},"govde_tavuk":{"program_kg":17801000,"gerceklesme_kg":11899199,"gerceklesme_yuzde":66.8},"ithal_mezbuh":{"program_kg":50000000,"gerceklesme_kg":49977655,"gerceklesme_yuzde":100},"ithal_canli_besilik":{"program_kg":110000000,"gerceklesme_kg":123189405,"gerceklesme_yuzde":112},"cig_sut":{"program_kg":10680000,"gerceklesme_kg":11408751,"gerceklesme_yuzde":106.8},"sut_tozu":{"program_kg":2000000,"gerceklesme_kg":34926356,"gerceklesme_yuzde":1746.3},"krema":{"program_kg":1000000,"gerceklesme_kg":3673946,"gerceklesme_yuzde":367.4}},"sozlesmeli":{"tar_et_yil":2006,"tar_et_il_sayisi":28,"buyukbas_baslangic":2011,"kucukbas_baslangic":2015,"cumhurbaskani_karari_yil":2022,"yeni_sozlesme_2025":9},"_seri_hesabi":"2018, 2019, 2022–2025: tablodaki 'Kurum büyükbaş' satırı. 2020 ve 2021: aynı satırdan Kızılay kurbanlık satırı düşüldü (34.178 − 6.925; 32.511 − 7.500); iki tablonun dipnotu 'Kurbanlık alımlar dahil edilmiştir'. 2019 yalnız sığır (manda 505 baş ayrı satırda); FR 2018 ile 2019'u kendi cümlesinde bu hâliyle kıyaslıyor.","_ham_seri":{"2009":62383,"2010":31492,"2011":45040,"2012":70356,"2013":87627,"2014":102431,"2015":60568,"2016":81133,"2018":157096,"2019":242049,"2020":34178,"2021":32511,"2022":44902,"2023":43516,"2024":16309,"2025":19912}},"kurbanlik_2026":{"duyuru_tarihi":"2026-05-28","alim_penceresi":["2026-05-28","2026-06-07"],"fiyat":[{"cins":"Tosun","cari_tl_karkas_kg":331,"kurban_primi_tl_karkas_kg":269,"kurbanlik_fiyati_tl_karkas_kg":600,"prim_payi_yuzde":44.8},{"cins":"Düve","cari_tl_karkas_kg":318,"kurban_primi_tl_karkas_kg":212,"kurbanlik_fiyati_tl_karkas_kg":530,"prim_payi_yuzde":40},{"cins":"İnek","cari_tl_karkas_kg":308,"kurban_primi_tl_karkas_kg":162,"kurbanlik_fiyati_tl_karkas_kg":470,"prim_payi_yuzde":34.5},{"cins":"Kuzu (Kuyruklu)","cari_tl_karkas_kg":381,"kurban_primi_tl_karkas_kg":99,"kurbanlik_fiyati_tl_karkas_kg":480,"prim_payi_yuzde":20.6},{"cins":"Toklu (Kuyruklu)","cari_tl_karkas_kg":335,"kurban_primi_tl_karkas_kg":75,"kurbanlik_fiyati_tl_karkas_kg":410,"prim_payi_yuzde":18.3},{"cins":"Koyun (Kuyruklu)","cari_tl_karkas_kg":323,"kurban_primi_tl_karkas_kg":77,"kurbanlik_fiyati_tl_karkas_kg":400,"prim_payi_yuzde":19.3},{"cins":"Kuzu (Kuyruksuz)","cari_tl_karkas_kg":381,"kurban_primi_tl_karkas_kg":219,"kurbanlik_fiyati_tl_karkas_kg":600,"prim_payi_yuzde":36.5},{"cins":"Toklu (Kuyruksuz)","cari_tl_karkas_kg":335,"kurban_primi_tl_karkas_kg":215,"kurbanlik_fiyati_tl_karkas_kg":550,"prim_payi_yuzde":39.1},{"cins":"Koyun (Kuyruksuz)","cari_tl_karkas_kg":323,"kurban_primi_tl_karkas_kg":167,"kurbanlik_fiyati_tl_karkas_kg":490,"prim_payi_yuzde":34.1},{"cins":"Oğlak","cari_tl_karkas_kg":249,"kurban_primi_tl_karkas_kg":21,"kurbanlik_fiyati_tl_karkas_kg":270,"prim_payi_yuzde":7.8},{"cins":"Çepiç","cari_tl_karkas_kg":208,"kurban_primi_tl_karkas_kg":42,"kurbanlik_fiyati_tl_karkas_kg":250,"prim_payi_yuzde":16.8},{"cins":"Keçi","cari_tl_karkas_kg":185,"kurban_primi_tl_karkas_kg":15,"kurbanlik_fiyati_tl_karkas_kg":200,"prim_payi_yuzde":7.5}],"tosun":{"cins":"Tosun","cari_tl_karkas_kg":331,"kurban_primi_tl_karkas_kg":269,"kurbanlik_fiyati_tl_karkas_kg":600,"prim_payi_yuzde":44.8}},"kizilay":{"kurbanlik_bas":{"2020":6925,"2021":7500,"2022":5000,"2023":1800,"2024":2000},"konserve_2022":{"konserve_kg":712388,"et_suyu_kg":20000}},"sut":{"mudahale_baslangic":"2016-03-24","sut_tozu_satisi_2017_kg":{"yurt_ici":26580831,"yurt_disi":18771097},"sut_regulasyonu_2025_kombina":{"Denizli":{"yagsiz_sut_tozu_kg":8628319,"krema_kg":2612364,"tereyag_kg":178531},"Sakarya":{"yagsiz_sut_tozu_kg":4330362,"krema_kg":0,"tereyag_kg":414934},"Sincan":{"yagsiz_sut_tozu_kg":21967675,"krema_kg":1061582,"tereyag_kg":3776400}},"sut_regulasyonu_2025_toplam":{"yagsiz_sut_tozu_kg":34926356,"krema_kg":3673946,"tereyag_kg":4369865},"alim_programi_2025":{"govde_buyukbas":{"program_kg":29900000,"gerceklesme_kg":5175875,"gerceklesme_yuzde":17.3},"govde_kucukbas":{"program_kg":661000,"gerceklesme_kg":212126,"gerceklesme_yuzde":32.1},"govde_tavuk":{"program_kg":17801000,"gerceklesme_kg":11899199,"gerceklesme_yuzde":66.8},"ithal_mezbuh":{"program_kg":50000000,"gerceklesme_kg":49977655,"gerceklesme_yuzde":100},"ithal_canli_besilik":{"program_kg":110000000,"gerceklesme_kg":123189405,"gerceklesme_yuzde":112},"cig_sut":{"program_kg":10680000,"gerceklesme_kg":11408751,"gerceklesme_yuzde":106.8},"sut_tozu":{"program_kg":2000000,"gerceklesme_kg":34926356,"gerceklesme_yuzde":1746.3},"krema":{"program_kg":1000000,"gerceklesme_kg":3673946,"gerceklesme_yuzde":367.4}},"sut_tozu_program_kati_2025":17.5,"yozgat":{"yapim_baslangic_yil":2018,"uretim_baslangic":"2022-01-19","tedarikci_2025":13,"cig_sut_2025_litre":11408751,"cig_sut_artis_2025_yuzde":3.81,"ilk_urun":"1 kg'lık tereyağı"},"teblig_2025":{"rg_tarih":"2025-02-22","rg_sayi":32821,"ad":"Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği"},"smp_seri_kg":{"2016":18766151.92,"2017":48499233,"2018":14151608,"2019":10911252,"2020":0,"2021":3842199,"2022":0,"2023":1783080,"2024":3608804,"2025":34926356},"smp_seri_milyon_kg":{"2016":18.77,"2017":48.5,"2018":14.15,"2019":10.91,"2020":0,"2021":3.84,"2022":0,"2023":1.78,"2024":3.61,"2025":34.93},"cig_sut_seri_litre":{"2022":1913643,"2023":7886397,"2024":10989273,"2025":11408751}},"ithalat":{"y2025":{"besilik_bas":425751,"kesimlik_bas":130884,"kemiksiz_ton":7144,"ceyrek_karkas_ton":49978,"damizlik_tigem_bas":20772,"sozlesmeli_yeni_sozlesme":9},"y2017":{"kesimlik_bas":90726,"besilik_bas":505446,"koyun_kuzu_bas":193794,"kemiksiz_ton":4160,"don_karkas_ton":10605,"taze_karkas_ton":8817},"kabul_noktasi_2017":["Kapıkule","Bandırma","Derince","İskenderun","Mersin","Samsun","Tekirdağ","Trabzon"],"kabul_noktasi_sayisi_2017":8,"yerli_2019":{"onceki_yil_bas":157096,"bas":242049,"artis_yuzde":54},"kesimlik_seri_bas":{"2010":129142,"2011":39488,"2012":42094,"2013":0,"2016":37181,"2017":90726,"2018":116760,"2019":0,"2020":0,"2021":0,"2022":0,"2023":74554,"2024":70562,"2025":130884},"besilik_seri_bas":{"2010":3138,"2016":273078,"2017":505446,"2018":210806,"2019":0,"2020":0,"2021":0,"2022":0,"2025":425751},"_besilik_2024_serhi":"ESK 'yaklaşık 545 bin baş tedarik'; AA 'fiilî ithalat 479.803'. Metne ESK'nin cümlesi 'yaklaşık' ile girer (kirilma_2024).","kemiksiz_seri_ton":{"2016":5662,"2017":4160,"2018":9682,"2019":2567,"2020":3970,"2021":1203,"2022":398,"2023":4293,"2024":10740,"2025":7144},"karkas_seri_ton":{"2016":9277,"2017":19422,"2018":33079,"2023":38641,"2024":66081,"2025":49978}},"alim_payi":[{"yil":"2017","dis_pay_yuzde":79.8,"ic_pay_yuzde":20.2,"dis_milyar_tl":3.124,"ic_milyar_tl":0.792},{"yil":"2018","dis_pay_yuzde":64.7,"ic_pay_yuzde":35.3,"dis_milyar_tl":2.963,"ic_milyar_tl":1.616},{"yil":"2019","dis_pay_yuzde":3.1,"ic_pay_yuzde":96.9,"dis_milyar_tl":0.079,"ic_milyar_tl":2.456},{"yil":"2020","dis_pay_yuzde":30.5,"ic_pay_yuzde":69.5,"dis_milyar_tl":0.164,"ic_milyar_tl":0.374},{"yil":"2021","dis_pay_yuzde":7,"ic_pay_yuzde":93,"dis_milyar_tl":0.063,"ic_milyar_tl":0.831},{"yil":"2022","dis_pay_yuzde":2,"ic_pay_yuzde":98,"dis_milyar_tl":0.05,"ic_milyar_tl":2.476},{"yil":"2023","dis_pay_yuzde":85.1,"ic_pay_yuzde":14.9,"dis_milyar_tl":9.587,"ic_milyar_tl":1.683},{"yil":"2024","dis_pay_yuzde":93.5,"ic_pay_yuzde":6.5,"dis_milyar_tl":38.111,"ic_milyar_tl":2.667},{"yil":"2025","dis_pay_yuzde":85,"ic_pay_yuzde":15,"dis_milyar_tl":50.018,"ic_milyar_tl":8.824}],"kirilma_2024":{"tedarik_uretici":11131,"tedarik_bas_yaklasik":545000,"kesimlik_bas":70562,"kesimlik_guney_amerika":58610,"kesimlik_avrupa":11952,"kemiksiz_ton":10740,"kemiksiz_avrupa_ton":9944,"kemiksiz_ukrayna_ton":796,"ceyrek_karkas_ton":66081,"tigem_damizlik_bas":10462,"tigem_besilik_stok_bas":8594},"besilik":{"fiyat_aralik_2026":{"gecerlilik":["03.12.2026","04.01.2027"],"satis":[{"satis_sekli":"Geri alımsız","ahir":"200 baş ve üzeri","agirlik":"161–300 kg","tl_canli_kg":450},{"satis_sekli":"Geri alımsız","ahir":"200 baş ve üzeri","agirlik":"301–399 kg","tl_canli_kg":415},{"satis_sekli":"Geri alımlı (Sözleşmeli)","ahir":"200 baş ve üzeri","agirlik":"Her iki ağırlık grubu","tl_canli_kg":365},{"satis_sekli":"Geri alımlı (Sözleşmeli)","ahir":"200 başın altında","agirlik":"Her iki ağırlık grubu","tl_canli_kg":340}],"karkas_gecerlilik":["03.12.2026","04.01.2027"],"karkas":[{"ahir":"200 baş ve üzeri","tl_kg_kdv_haric":605},{"ahir":"200 başın altında","tl_kg_kdv_haric":605}]},"fiyat_ilk_ilan_2026_11_05":{"geri_alimsiz_161_300":445,"geri_alimsiz_301_399":415,"geri_alimli_200_ustu":360,"geri_alimli_200_alti":335,"karkas_baslangic":600},"fiyat_2025_tl_canli_kg":228,"kural":{"hesap_kg_hafif":300,"hesap_kg_agir":399,"en_az_gun":120,"geri_alim_gun_ilk":121,"geri_alim_gun_son":270,"karkas_en_az_kg":280,"karkas_cezali_alt_kg":260,"fire_yuzde":10,"randevu_gun":30,"odeme_gun":7,"kontrol_gun":90,"karkas_katsayi":0.85},"agirlik_gruplari":[{"alt_kg":161,"ust_kg":300,"hesap_kg":300},{"alt_kg":301,"ust_kg":399,"hesap_kg":399}],"kontenjan_2027":{"toplam_bas":480000,"ahir_200_ve_ustu_bas":380000,"ahir_200_alti_bas":100000,"ahir_siniri_bas":200,"kucuk_izin_bas":[30,40],"kucuk_alt_sinir_kapasite":30,"carpan":1.5,"kucuk_izin_kapasite_esigi":{"kirk_bas_icin_en_az":40,"otuz_bas_icin":[30,39]},"basvuru":["2026-10-05","2026-10-16"],"teslim_donemleri":[{"donem":1,"aylar":"Ocak-Şubat-Mart"},{"donem":2,"aylar":"Nisan-Mayıs-Haziran"},{"donem":3,"aylar":"Temmuz-Ağustos-Eylül"},{"donem":4,"aylar":"Ekim-Kasım-Aralık"}],"dagitim_orani":[{"aralik":"200-299 baş","oran_yuzde":20,"alt_bas":200,"ust_bas":299},{"aralik":"300-399 baş","oran_yuzde":19,"alt_bas":300,"ust_bas":399},{"aralik":"400-499 baş","oran_yuzde":18,"alt_bas":400,"ust_bas":499},{"aralik":"500-599 baş","oran_yuzde":17,"alt_bas":500,"ust_bas":599},{"aralik":"600-699 baş","oran_yuzde":16,"alt_bas":600,"ust_bas":699},{"aralik":"700-799 baş","oran_yuzde":15,"alt_bas":700,"ust_bas":799},{"aralik":"800-899 baş","oran_yuzde":14,"alt_bas":800,"ust_bas":899},{"aralik":"900-999 baş","oran_yuzde":13,"alt_bas":900,"ust_bas":999},{"aralik":"1.000-1.999 baş","oran_yuzde":12,"alt_bas":1000,"ust_bas":1999},{"aralik":"2.000-2.999 baş","oran_yuzde":11,"alt_bas":2000,"ust_bas":2999},{"aralik":"3.000-3.999 baş","oran_yuzde":10,"alt_bas":3000,"ust_bas":3999},{"aralik":"4.000-4.999 baş","oran_yuzde":9,"alt_bas":4000,"ust_bas":4999},{"aralik":"5.000-9.999 baş","oran_yuzde":8,"alt_bas":5000,"ust_bas":9999},{"aralik":"10.000-19.999 baş","oran_yuzde":7,"alt_bas":10000,"ust_bas":19999},{"aralik":"20.000-29.999 baş","oran_yuzde":6,"alt_bas":20000,"ust_bas":29999},{"aralik":"30.000-39.999 baş","oran_yuzde":5,"alt_bas":30000,"ust_bas":39999},{"aralik":"40.000-49.999 baş","oran_yuzde":4,"alt_bas":40000,"ust_bas":49999},{"aralik":"50.000 baş ve üzeri","oran_yuzde":3,"alt_bas":50000,"ust_bas":null}]},"izin_listesi_2027":{"ahir_200_ve_ustu":{"asil":{"isletme":4978,"bas":379998},"yedek":{"isletme":2792,"bas":135025}},"ahir_200_alti":{"asil":{"isletme":2718,"bas":98060},"yedek":{"isletme":1652,"bas":49560}},"asil_toplam":{"isletme":7696,"bas":478058,"il_sayisi":75},"il_ilk_on":[{"il":"ANKARA","isletme":800,"bas":75490},{"il":"KAHRAMANMARAŞ","isletme":702,"bas":34584},{"il":"KAYSERİ","isletme":597,"bas":33068},{"il":"KONYA","isletme":460,"bas":29559},{"il":"KIRŞEHİR","isletme":302,"bas":28085},{"il":"MALATYA","isletme":509,"bas":24088},{"il":"BALIKESİR","isletme":388,"bas":22182},{"il":"ŞANLIURFA","isletme":329,"bas":21411},{"il":"ADANA","isletme":264,"bas":16888},{"il":"GAZİANTEP","isletme":229,"bas":15578}]}},"hak_edis_2027":{"listeler":{"200_alti":{"asil":{"isletme":2718,"bas":98060},"yedek":{"isletme":1652,"bas":49560},"il_sayisi_asil":65,"il_asil":[{"il":"KAHRAMANMARAŞ","isletme":380,"bas":13810},{"il":"MALATYA","isletme":315,"bas":11530},{"il":"KAYSERİ","isletme":169,"bas":6280},{"il":"KONYA","isletme":161,"bas":5930},{"il":"BALIKESİR","isletme":147,"bas":5420},{"il":"ANKARA","isletme":114,"bas":4150},{"il":"GAZİANTEP","isletme":96,"bas":3480},{"il":"AMASYA","isletme":90,"bas":3180},{"il":"ELAZIĞ","isletme":85,"bas":3130},{"il":"ADANA","isletme":80,"bas":2940},{"il":"AFYONKARAHİSAR","isletme":80,"bas":2920},{"il":"AKSARAY","isletme":59,"bas":2200},{"il":"MERSİN","isletme":55,"bas":2110},{"il":"SİVAS","isletme":56,"bas":2020},{"il":"YOZGAT","isletme":55,"bas":1980},{"il":"KIRŞEHİR","isletme":51,"bas":1760},{"il":"UŞAK","isletme":51,"bas":1730},{"il":"ŞANLIURFA","isletme":48,"bas":1640},{"il":"NEVŞEHİR","isletme":38,"bas":1380},{"il":"DİYARBAKIR","isletme":38,"bas":1270},{"il":"TEKİRDAĞ","isletme":34,"bas":1240},{"il":"KÜTAHYA","isletme":31,"bas":1120},{"il":"KARAMAN","isletme":30,"bas":1070},{"il":"AYDIN","isletme":28,"bas":1030},{"il":"HATAY","isletme":27,"bas":960},{"il":"ADIYAMAN","isletme":23,"bas":830},{"il":"KIRIKKALE","isletme":22,"bas":810},{"il":"MANİSA","isletme":22,"bas":810},{"il":"TOKAT","isletme":24,"bas":810},{"il":"SAMSUN","isletme":21,"bas":720},{"il":"DENİZLİ","isletme":19,"bas":630},{"il":"OSMANİYE","isletme":17,"bas":620},{"il":"İZMİR","isletme":16,"bas":600},{"il":"BURSA","isletme":15,"bas":540},{"il":"ÇANKIRI","isletme":16,"bas":540},{"il":"ESKİŞEHİR","isletme":16,"bas":530},{"il":"ÇANAKKALE","isletme":14,"bas":490},{"il":"ÇORUM","isletme":14,"bas":470},{"il":"KİLİS","isletme":13,"bas":450},{"il":"KASTAMONU","isletme":13,"bas":440},{"il":"ERZİNCAN","isletme":9,"bas":330},{"il":"BURDUR","isletme":10,"bas":320},{"il":"ISPARTA","isletme":10,"bas":320},{"il":"ERZURUM","isletme":9,"bas":300},{"il":"KARS","isletme":9,"bas":300},{"il":"ANTALYA","isletme":9,"bas":290},{"il":"KIRKLARELİ","isletme":8,"bas":280},{"il":"BİNGÖL","isletme":6,"bas":230},{"il":"BOLU","isletme":7,"bas":230},{"il":"BİLECİK","isletme":7,"bas":220},{"il":"MUĞLA","isletme":6,"bas":190},{"il":"BAYBURT","isletme":5,"bas":170},{"il":"AĞRI","isletme":5,"bas":160},{"il":"VAN","isletme":5,"bas":150},{"il":"NİĞDE","isletme":4,"bas":140},{"il":"EDİRNE","isletme":4,"bas":130},{"il":"TRABZON","isletme":4,"bas":130},{"il":"BATMAN","isletme":3,"bas":110},{"il":"DÜZCE","isletme":3,"bas":100},{"il":"IĞDIR","isletme":3,"bas":100},{"il":"SAKARYA","isletme":3,"bas":100},{"il":"MUŞ","isletme":2,"bas":70},{"il":"İSTANBUL","isletme":2,"bas":60},{"il":"ARDAHAN","isletme":1,"bas":30},{"il":"ORDU","isletme":1,"bas":30}],"donem_asil":{"1":{"isletme":871,"bas":30720},"2":{"isletme":901,"bas":32450},"3":{"isletme":731,"bas":27080},"4":{"isletme":215,"bas":7810}},"izin_miktari_dagilimi_asil":{"30":1066,"40":1652}},"200_ve_ustu":{"asil":{"isletme":4978,"bas":379998},"yedek":{"isletme":2792,"bas":135025},"il_sayisi_asil":73,"il_asil":[{"il":"ANKARA","isletme":686,"bas":71340},{"il":"KAYSERİ","isletme":428,"bas":26788},{"il":"KIRŞEHİR","isletme":251,"bas":26325},{"il":"KONYA","isletme":299,"bas":23629},{"il":"KAHRAMANMARAŞ","isletme":322,"bas":20774},{"il":"ŞANLIURFA","isletme":281,"bas":19771},{"il":"BALIKESİR","isletme":241,"bas":16762},{"il":"ADANA","isletme":184,"bas":13948},{"il":"MALATYA","isletme":194,"bas":12558},{"il":"GAZİANTEP","isletme":133,"bas":12098},{"il":"DİYARBAKIR","isletme":137,"bas":9167},{"il":"YOZGAT","isletme":122,"bas":7894},{"il":"MERSİN","isletme":103,"bas":7401},{"il":"KIRIKKALE","isletme":128,"bas":7309},{"il":"İZMİR","isletme":71,"bas":6714},{"il":"AFYONKARAHİSAR","isletme":68,"bas":5133},{"il":"AMASYA","isletme":71,"bas":4902},{"il":"NEVŞEHİR","isletme":65,"bas":4878},{"il":"OSMANİYE","isletme":63,"bas":4736},{"il":"AKSARAY","isletme":51,"bas":4559},{"il":"TOKAT","isletme":74,"bas":4416},{"il":"ESKİŞEHİR","isletme":64,"bas":4360},{"il":"ELAZIĞ","isletme":70,"bas":4053},{"il":"VAN","isletme":49,"bas":3981},{"il":"AYDIN","isletme":45,"bas":3788},{"il":"BURSA","isletme":36,"bas":3600},{"il":"HATAY","isletme":61,"bas":3397},{"il":"ADIYAMAN","isletme":31,"bas":3080},{"il":"SAMSUN","isletme":33,"bas":3005},{"il":"MANİSA","isletme":36,"bas":2622},{"il":"ANTALYA","isletme":36,"bas":2569},{"il":"SİVAS","isletme":46,"bas":2555},{"il":"ÇORUM","isletme":32,"bas":2234},{"il":"AĞRI","isletme":37,"bas":2188},{"il":"BATMAN","isletme":43,"bas":2149},{"il":"ÇANKIRI","isletme":27,"bas":1793},{"il":"UŞAK","isletme":27,"bas":1644},{"il":"KASTAMONU","isletme":30,"bas":1557},{"il":"KÜTAHYA","isletme":22,"bas":1519},{"il":"EDİRNE","isletme":18,"bas":1403},{"il":"NİĞDE","isletme":16,"bas":1266},{"il":"BURDUR","isletme":22,"bas":1250},{"il":"TEKİRDAĞ","isletme":20,"bas":1211},{"il":"ÇANAKKALE","isletme":15,"bas":1185},{"il":"KIRKLARELİ","isletme":9,"bas":1028},{"il":"DENİZLİ","isletme":12,"bas":928},{"il":"KARS","isletme":14,"bas":855},{"il":"SAKARYA","isletme":13,"bas":844},{"il":"İSTANBUL","isletme":16,"bas":840},{"il":"KARAMAN","isletme":12,"bas":765},{"il":"KOCAELİ","isletme":10,"bas":689},{"il":"ISPARTA","isletme":11,"bas":673},{"il":"DÜZCE","isletme":7,"bas":664},{"il":"MUŞ","isletme":13,"bas":618},{"il":"KARABÜK","isletme":10,"bas":497},{"il":"ERZURUM","isletme":9,"bas":482},{"il":"KİLİS","isletme":6,"bas":478},{"il":"ZONGULDAK","isletme":5,"bas":456},{"il":"TUNCELİ","isletme":2,"bas":386},{"il":"IĞDIR","isletme":6,"bas":385},{"il":"MARDİN","isletme":4,"bas":375},{"il":"MUĞLA","isletme":9,"bas":364},{"il":"YALOVA","isletme":4,"bas":244},{"il":"BİLECİK","isletme":2,"bas":187},{"il":"BOLU","isletme":3,"bas":174},{"il":"ARDAHAN","isletme":3,"bas":114},{"il":"BİNGÖL","isletme":2,"bas":112},{"il":"GİRESUN","isletme":2,"bas":86},{"il":"HAKKARİ","isletme":2,"bas":86},{"il":"ARTVİN","isletme":1,"bas":43},{"il":"ERZİNCAN","isletme":1,"bas":43},{"il":"GÜMÜŞHANE","isletme":1,"bas":43},{"il":"BAYBURT","isletme":1,"bas":28}],"donem_asil":{"1":{"isletme":2486,"bas":208654},"2":{"isletme":1389,"bas":96758},"3":{"isletme":832,"bas":55764},"4":{"isletme":271,"bas":18822}},"izin_miktari_dagilimi_asil":{"28":505,"39":174,"43":1578,"49":99,"56":46,"59":618,"63":36,"68":24,"73":470,"77":11,"84":191,"94":282,"102":40,"103":142,"109":95,"115":124,"152":349,"164":5,"215":2,"246":91,"253":2,"323":36,"365":1,"379":19,"547":25,"564":1,"846":9,"1287":1,"1428":1,"1447":1}}},"iki_liste_asil_il":[{"il":"ANKARA","isletme":800,"bas":75490},{"il":"KAHRAMANMARAŞ","isletme":702,"bas":34584},{"il":"KAYSERİ","isletme":597,"bas":33068},{"il":"KONYA","isletme":460,"bas":29559},{"il":"KIRŞEHİR","isletme":302,"bas":28085},{"il":"MALATYA","isletme":509,"bas":24088},{"il":"BALIKESİR","isletme":388,"bas":22182},{"il":"ŞANLIURFA","isletme":329,"bas":21411},{"il":"ADANA","isletme":264,"bas":16888},{"il":"GAZİANTEP","isletme":229,"bas":15578},{"il":"DİYARBAKIR","isletme":175,"bas":10437},{"il":"YOZGAT","isletme":177,"bas":9874},{"il":"MERSİN","isletme":158,"bas":9511},{"il":"KIRIKKALE","isletme":150,"bas":8119},{"il":"AMASYA","isletme":161,"bas":8082},{"il":"AFYONKARAHİSAR","isletme":148,"bas":8053},{"il":"İZMİR","isletme":87,"bas":7314},{"il":"ELAZIĞ","isletme":155,"bas":7183},{"il":"AKSARAY","isletme":110,"bas":6759},{"il":"NEVŞEHİR","isletme":103,"bas":6258},{"il":"OSMANİYE","isletme":80,"bas":5356},{"il":"TOKAT","isletme":98,"bas":5226},{"il":"ESKİŞEHİR","isletme":80,"bas":4890},{"il":"AYDIN","isletme":73,"bas":4818},{"il":"SİVAS","isletme":102,"bas":4575},{"il":"HATAY","isletme":88,"bas":4357},{"il":"BURSA","isletme":51,"bas":4140},{"il":"VAN","isletme":54,"bas":4131},{"il":"ADIYAMAN","isletme":54,"bas":3910},{"il":"SAMSUN","isletme":54,"bas":3725},{"il":"MANİSA","isletme":58,"bas":3432},{"il":"UŞAK","isletme":78,"bas":3374},{"il":"ANTALYA","isletme":45,"bas":2859},{"il":"ÇORUM","isletme":46,"bas":2704},{"il":"KÜTAHYA","isletme":53,"bas":2639},{"il":"TEKİRDAĞ","isletme":54,"bas":2451},{"il":"AĞRI","isletme":42,"bas":2348},{"il":"ÇANKIRI","isletme":43,"bas":2333},{"il":"BATMAN","isletme":46,"bas":2259},{"il":"KASTAMONU","isletme":43,"bas":1997},{"il":"KARAMAN","isletme":42,"bas":1835},{"il":"ÇANAKKALE","isletme":29,"bas":1675},{"il":"BURDUR","isletme":32,"bas":1570},{"il":"DENİZLİ","isletme":31,"bas":1558},{"il":"EDİRNE","isletme":22,"bas":1533},{"il":"NİĞDE","isletme":20,"bas":1406},{"il":"KIRKLARELİ","isletme":17,"bas":1308},{"il":"KARS","isletme":23,"bas":1155},{"il":"ISPARTA","isletme":21,"bas":993},{"il":"SAKARYA","isletme":16,"bas":944},{"il":"KİLİS","isletme":19,"bas":928},{"il":"İSTANBUL","isletme":18,"bas":900},{"il":"ERZURUM","isletme":18,"bas":782},{"il":"DÜZCE","isletme":10,"bas":764},{"il":"KOCAELİ","isletme":10,"bas":689},{"il":"MUŞ","isletme":15,"bas":688},{"il":"MUĞLA","isletme":15,"bas":554},{"il":"KARABÜK","isletme":10,"bas":497},{"il":"IĞDIR","isletme":9,"bas":485},{"il":"ZONGULDAK","isletme":5,"bas":456},{"il":"BİLECİK","isletme":9,"bas":407},{"il":"BOLU","isletme":10,"bas":404},{"il":"TUNCELİ","isletme":2,"bas":386},{"il":"MARDİN","isletme":4,"bas":375},{"il":"ERZİNCAN","isletme":10,"bas":373},{"il":"BİNGÖL","isletme":8,"bas":342},{"il":"YALOVA","isletme":4,"bas":244},{"il":"BAYBURT","isletme":6,"bas":198},{"il":"ARDAHAN","isletme":4,"bas":144},{"il":"TRABZON","isletme":4,"bas":130},{"il":"GİRESUN","isletme":2,"bas":86},{"il":"HAKKARİ","isletme":2,"bas":86},{"il":"ARTVİN","isletme":1,"bas":43},{"il":"GÜMÜŞHANE","isletme":1,"bas":43},{"il":"ORDU","isletme":1,"bas":30}],"iki_liste_asil_toplam":{"isletme":7696,"bas":478058,"il_sayisi":75}},"bir_suru":{"grup_disi_bas":15,"grup_erkek_bas":1,"grup_toplam_bas":16,"grup_en_az":1,"grup_en_fazla":3,"basvuru_baslangic":"2026-11-04","basvuru_bitis":"2026-11-13","kapasite_en_fazla_bas":200,"kayit_en_az_yil":1,"teminat_tl_hayvan_basi":3000,"teminat_grup_tl":[48000,96000,144000],"puan_yas_siniri":41,"puan_kucuk_isletme_bas":[1,20],"sonuc_aciklandi":"2026-11-27"},"satis":{"et_satisi_kg":{"Büyükbaş Gövde Sığır Eti":70613501,"Büyükbaş Parça Sığır Eti":13895381,"Küçükbaş (Gövde + Parça)":180930,"Beyaz Et (Gövde + Parça)":8525112,"Şarküteri":4396141,"Toplam":97611065},"musteri_kg":{"Gövde Sığır":{"msb":29129,"jandarma":1427439,"kamu":595474,"serbest_musteri":68561459,"magaza":0,"toplam":70613501},"Parça Sığır":{"msb":5722338,"jandarma":664495,"kamu":785750,"serbest_musteri":1037641,"magaza":5685157,"toplam":13895381},"Küçükbaş":{"msb":115274,"jandarma":30443,"kamu":1295,"serbest_musteri":0,"magaza":33918,"toplam":180930},"Beyaz Et":{"msb":3368411,"jandarma":787104,"kamu":777806,"serbest_musteri":1424696,"magaza":2167095,"toplam":8525112},"Şarküteri":{"msb":1931707,"jandarma":244602,"kamu":127792,"serbest_musteri":488678,"magaza":1603363,"toplam":4396141},"Toplam":{"msb":11166859,"jandarma":3154083,"kamu":2288117,"serbest_musteri":71512475,"magaza":9489533,"toplam":97611065}},"musteri_toplam_ozet":{"serbest_musteri":71512475,"ordu_msb_jandarma":14320942,"magaza":9489533,"kamu":2288117,"toplam":97611065,"serbest_musteri_pay_yuzde":73.3,"ordu_pay_yuzde":14.7,"magaza_pay_yuzde":9.7,"kamu_pay_yuzde":2.3},"canli_hayvan_satisi_bas":{"Besilik":427413,"Damızlık":22874,"Kasaplık Hayvanlardan Elde Edilen Ürün":22981,"Toplam":473268},"yan_urun_kg":{"Büyükbaş":38007066,"Kanatlı":2098692,"Küçükbaş":245011,"Toplam":40350769},"yagsiz_sut_tozu_satisi":{"e_ihale_sayisi":5,"ihrac_kosullu_satilan_ton":20092,"devreden_ton":15218,"kombina_kg":{"Denizli":6347238,"Sincan":13101250,"Sakarya":1873482},"kombina_toplam_kg":21321970},"sut_urunu_satisi_kg":{"Beyaz Peynir":126089,"Kaşar Peyniri":475815,"Tost Peyniri":583999,"Lor Peyniri":37968,"1 kg’lık Tereyağı":1008799,"25 kg’lık Dondurulmuş Tereyağ":3491384,"Krema":2760754,"Peynir Altı Suyu":7172384,"Toplam":15657192},"musteri_pay_yuzde":{"serbest_musteri":73.3,"ordu_msb_jandarma":14.7,"magaza":9.7,"kamu":2.3},"sut_urunu_satisi_ton":{"Beyaz Peynir":126,"Kaşar Peyniri":476,"Tost Peyniri":584,"Lor Peyniri":38,"1 kg’lık Tereyağı":1009,"25 kg’lık Dondurulmuş Tereyağ":3491,"Krema":2761,"Peynir Altı Suyu":7172,"Toplam":15657}},"magaza":{"magaza_sayisi":16,"magaza_il_sayisi":13,"magazalar":[{"ad":"Adana Et Kombinası Müdürlüğü Satış Mağazası","il":"Adana"},{"ad":"Ağrı Et Kombinası Müdürlüğü Satış Mağazası","il":"Ağrı"},{"ad":"Ankara Lodumlu Satış Mağazası","il":"Ankara"},{"ad":"Ankara Sincan Et Kombinası Müdürlüğü Satış Mağazası","il":"Ankara"},{"ad":"Aydın İncirliova Satış Mağazası","il":"Aydın"},{"ad":"Bingöl Et Kombinası Müdürlüğü Satış Mağazası","il":"Bingöl"},{"ad":"Denizli Satış Mağazası","il":"Denizli"},{"ad":"Diyarbakır Et Kombinası Müdürlüğü Satış Mağazası","il":"Diyarbakır"},{"ad":"Diyarbakır Kayapınar Satış Mağazası","il":"Diyarbakır"},{"ad":"Erzincan Tavuk Kombinası Müdürlüğü Satış Mağazası","il":"Erzincan"},{"ad":"Erzurum Et Kombinası Müdürlüğü Satış Mağazası","il":"Erzurum"},{"ad":"Erzurum Yakutiye Satış Mağazası","il":"Erzurum"},{"ad":"Sakarya Et Kombinası Müdürlüğü Satış Mağazası","il":"Sakarya"},{"ad":"Sivas Satış Mağazası","il":"Sivas"},{"ad":"Van İpekyolu Mağazası","il":"Van"},{"ad":"Yozgat Kombinası Müdürlüğü Satış Mağazası","il":"Yozgat"}],"ortak_satis_noktalari":["Türk Tarım A.Ş. Satış Noktaları","Tarım Kredi Kooperatif Market Satış Noktaları","Türk Şeker A.Ş. Satış Noktaları"]},"finans":{"net_satis_tl":{"2009":219352678.12,"2010":481311191,"2011":492713767,"2012":531972537,"2013":545790954.59,"2014":604218361.96,"2015":859852454.42,"2016":2491843707.59,"2017":4372714481.89,"2018":3907385157.24,"2019":2027521444.17,"2020":2421566620.65,"2021":1776389519.77,"2022":2573495793.16,"2023":13418970221.91,"2024":55632931361,"2025":71842401682},"net_satis_milyar_tl":{"2017":4.373,"2018":3.907,"2019":2.028,"2020":2.422,"2021":1.776,"2022":2.573,"2023":13.419,"2024":55.633,"2025":71.842},"faaliyet_kar_zarar_tl":{"2009":-32360271.64,"2010":-8090077,"2011":-49251851,"2012":21492300,"2013":-38434185.45,"2014":-86444893.31,"2015":71885625.3,"2016":230903809.43,"2017":195836223.68,"2018":-379193787.27,"2019":-93398832.8,"2020":-199536988.27,"2021":-262460467.54,"2022":-652443709.13,"2023":764249781.33,"2024":10998289800,"2025":8485409728},"donem_net_kar_zarar_tl":{"2009":-28663398.61,"2010":-9391556,"2011":-48854011,"2012":-25065523,"2013":-45447294.94,"2014":-91141508.28,"2015":67492614.29,"2016":202393532.52,"2017":223453487.86,"2018":-491116178.9,"2019":-34664593.03,"2020":-222991213.42,"2021":-520990486.65,"2022":-706449664.52,"2023":550375236.27,"2024":11017971772,"2025":8408483320},"canli_sigir_satis_tl":{"2023":2280401700,"2024":31390086231,"2025":30722996145.74},"canli_sigir_satis_milyar_tl":{"2023":2.28,"2024":31.39,"2025":30.723},"sermaye_kayitli_tl":4385000000,"sermaye_odenmis_tl":2785000000,"_sermaye_dayanak":"2025 FR Tablo 6: 'Sermayesinin tamamı Devlete aittir.' 4.385.000.000 / 2.785.000.000"},"istatistik":{"_kaynak":"_raw/istatistik.json (istatistik_ayikla.py, 817 öz sınama; bağımsız denetim 45 dosya özeti + 70 alıntı + 167 PDF satırı + 43 USK hücresi + 14 PSD satırı). Burada yalnız metnin kullandığı değerler var; kanıt izleri orada.","ab_mudahale":{"_belgeler":"1308/2013 md. 7(1)(e), 12(e), 13(1)(a)-(c); 1370/2013 md. 2-3; 2016/591; 2016/1042 gerekçe (5); 2018/147 gerekçe (1),(7); 2018/1554; Komisyon 23.11.2016; Komisyon Polonya temsilciliği 21.06.2019","donem":"1 Şubat – 30 Eylül","tereyagi_referans_esigi_eur_100kg":246.39,"ysst_referans_esigi_eur_100kg":169.8,"tereyagi_esik_yuzdesi":90,"tereyagi_mudahale_fiyati_eur_100kg":221.75,"tereyagi_sabit_fiyat_tavani_ton":50000,"ysst_sabit_fiyat_tavani_ton":109000,"ysst_tavan_doldugu_gun":"2016-03-31","ysst_tavani_2016_ilk_ton":218000,"ysst_tavani_2016_son_ton":350000,"tereyagi_tavani_2016_ton":100000,"kamu_stoku_kasim_2016_ton":355000,"ilk_satis_ihalesi_ton":22150,"ilk_satis_ihalesi_gunu":"2016-11-25","kamu_stoku_temmuz_2017_ton":357359,"ysst_tavani_2018_ton":0,"ysst_tavani_2019_ton":0,"toplam_alim_2015_2017_ton":380000,"son_satis_ton":162,"son_satis_gunu":"2019-06-21","stok_tutan_uye_devlet":14,"sut_fiyati_yaz_2016_sent_kg":26,"sut_fiyati_mayis_2019_sent_kg":34,"sigir_eti_mudahale_esigi_yuzde":85},"turkiye":{"ysst_uretimi_ton":{"2021":85866,"2022":89227,"2023":67628,"2024":76921,"2025":91248},"_ysst_uretimi_kaynak":"TEPGE, Süt ve Süt Ürünleri Durum ve Tahmin 2025 (TRGM/TEPGE) — Tablo 16 · 2025 TEPGE tahmini","esk_ysst_alimi_2025_ton":34926,"esk_ysst_alim_uretim_payi_2025_yuzde":38.3}},"galeri":{"_amac":"Dosya sonundaki kare galerisi. Bölüm görselleri yerinde duruyor; bunlar onların dışında, sonradan bulunan kareler.","_kural":"Atıfsız kare yayımlanmıyor (§2.4). Atıf ızgarada açıkta, dokunuşun ardında değil.","_kaynaklar":"Tek kaynak: esk.gov.tr (kurumun kendi yayını; kullanıcı 8 Aralık 2026'da yetkilendirdi). Ajans ve başka kurum izi taşıyan kareler elendi (gorsel_sec.py).","baslik_tr":"Galeri","baslik_en":"Gallery","kareler":[{"url":"https://tarimportali.net/dosya/esk/galeri_ithalat_ureticilere_besilik_danalar_teslim_05.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_ithalat_ureticilere_besilik_danalar_teslim_05.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Uruguay'dan getirilen besilik danaların Mersin Taşucu Limanı'nda üreticilere teslimi, 24 Mart 2024.","alt_en":"Feeder calves brought from Uruguay being handed over to producers at Taşucu port, Mersin, 24 March 2024.","en_boy":0.666,"kaynak":"https://www.esk.gov.tr/tr/16469/URETICILERE-BESILIK-DANALAR-TESLIM-EDILMEYE-BASLADI","_kimlik":"galeri_ithalat_ureticilere_besilik_danalar_teslim_05","_obek":"ithalat","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 16469 (https://www.esk.gov.tr/tr/16469/URETICILERE-BESILIK-DANALAR-TESLIM-EDILMEYE-BASLADI); haberin başlığı ('ÜRETİCİLERE BESİLİK DANALAR TESLİM EDİLMEYE BAŞLADI') ve tarihi; yer ve menşe haber metninden: 'Uruguay'dan getirilen ... nakliye işlemleri Mersin Taşucu Limanı'nda gerçekleştirildi'."},{"url":"https://tarimportali.net/dosya/esk/galeri_teslim_ureticilere_besilik_danalar_teslim_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_teslim_ureticilere_besilik_danalar_teslim_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Uruguay'dan getirilen besilik danaların Mersin Taşucu Limanı'nda üreticilere teslimi, 24 Mart 2024.","alt_en":"Feeder calves brought from Uruguay being handed over to producers at Taşucu port, Mersin, 24 March 2024.","en_boy":0.6674,"kaynak":"https://www.esk.gov.tr/tr/16469/URETICILERE-BESILIK-DANALAR-TESLIM-EDILMEYE-BASLADI","_kimlik":"galeri_teslim_ureticilere_besilik_danalar_teslim_01","_obek":"teslim","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 16469 (https://www.esk.gov.tr/tr/16469/URETICILERE-BESILIK-DANALAR-TESLIM-EDILMEYE-BASLADI); haberin başlığı ('ÜRETİCİLERE BESİLİK DANALAR TESLİM EDİLMEYE BAŞLADI') ve tarihi; yer ve menşe haber metninden: 'Uruguay'dan getirilen ... nakliye işlemleri Mersin Taşucu Limanı'nda gerçekleştirildi'."},{"url":"https://tarimportali.net/dosya/esk/galeri_teslim_ureticilere_besilik_danalar_teslim_02.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_teslim_ureticilere_besilik_danalar_teslim_02.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Uruguay'dan getirilen besilik danaların Mersin Taşucu Limanı'nda üreticilere teslimi, 24 Mart 2024.","alt_en":"Feeder calves brought from Uruguay being handed over to producers at Taşucu port, Mersin, 24 March 2024.","en_boy":2.0601,"kaynak":"https://www.esk.gov.tr/tr/16469/URETICILERE-BESILIK-DANALAR-TESLIM-EDILMEYE-BASLADI","_kimlik":"galeri_teslim_ureticilere_besilik_danalar_teslim_02","_obek":"teslim","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 16469 (https://www.esk.gov.tr/tr/16469/URETICILERE-BESILIK-DANALAR-TESLIM-EDILMEYE-BASLADI); haberin başlığı ('ÜRETİCİLERE BESİLİK DANALAR TESLİM EDİLMEYE BAŞLADI') ve tarihi; yer ve menşe haber metninden: 'Uruguay'dan getirilen ... nakliye işlemleri Mersin Taşucu Limanı'nda gerçekleştirildi'."},{"url":"https://tarimportali.net/dosya/esk/galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Depremden etkilenen üreticilerin hayvanlarının Et ve Süt Kurumunca yerinden alınması, 13 Şubat 2023.","alt_en":"The Meat and Milk Board collecting animals from earthquake-affected producers on site, 13 February 2023.","en_boy":0.75,"kaynak":"https://www.esk.gov.tr/tr/15983/Deprem-Bolgelerindeki-Ureticilerimizin-Yanindayiz","_kimlik":"galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_01","_obek":"alim","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 15983 (https://www.esk.gov.tr/tr/15983/Deprem-Bolgelerindeki-Ureticilerimizin-Yanindayiz); haberin başlığı ('Deprem Bölgelerindeki Üreticilerimizin Yanındayız') ve tarihi; konu haber metninden: 'sahipsiz kalmış veya bakım imkânı olmayan hayvanları, ET VE SÜT KURUMU tarafından mahallinden alınmakta'."},{"url":"https://tarimportali.net/dosya/esk/galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_02.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_02.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Depremden etkilenen üreticilerin hayvanlarının Et ve Süt Kurumunca yerinden alınması, 13 Şubat 2023.","alt_en":"The Meat and Milk Board collecting animals from earthquake-affected producers on site, 13 February 2023.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/15983/Deprem-Bolgelerindeki-Ureticilerimizin-Yanindayiz","_kimlik":"galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_02","_obek":"alim","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 15983 (https://www.esk.gov.tr/tr/15983/Deprem-Bolgelerindeki-Ureticilerimizin-Yanindayiz); haberin başlığı ('Deprem Bölgelerindeki Üreticilerimizin Yanındayız') ve tarihi; konu haber metninden: 'sahipsiz kalmış veya bakım imkânı olmayan hayvanları, ET VE SÜT KURUMU tarafından mahallinden alınmakta'."},{"url":"https://tarimportali.net/dosya/esk/galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_04.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_04.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Depremden etkilenen üreticilerin hayvanlarının Et ve Süt Kurumunca yerinden alınması, 13 Şubat 2023.","alt_en":"The Meat and Milk Board collecting animals from earthquake-affected producers on site, 13 February 2023.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/15983/Deprem-Bolgelerindeki-Ureticilerimizin-Yanindayiz","_kimlik":"galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_04","_obek":"alim","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 15983 (https://www.esk.gov.tr/tr/15983/Deprem-Bolgelerindeki-Ureticilerimizin-Yanindayiz); haberin başlığı ('Deprem Bölgelerindeki Üreticilerimizin Yanındayız') ve tarihi; konu haber metninden: 'sahipsiz kalmış veya bakım imkânı olmayan hayvanları, ET VE SÜT KURUMU tarafından mahallinden alınmakta'."},{"url":"https://tarimportali.net/dosya/esk/galeri_kurban_kurumunda_kurban_bayrami_mesaisi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kurban_kurumunda_kurban_bayrami_mesaisi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumunda Kurban Bayramı mesaisi: Türk Kızılay'a vekâletle bağışlanan kurbanlıkların kesimi, Temmuz 2022.","alt_en":"The Kurban Bayramı shift at the Meat and Milk Board: slaughter of animals donated by proxy to the Turkish Red Crescent, July 2022.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/15339/Et-ve-Sut-Kurumunda-Kurban-Bayrami-Mesaisi","_kimlik":"galeri_kurban_kurumunda_kurban_bayrami_mesaisi_01","_obek":"kurban","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 15339 (https://www.esk.gov.tr/tr/15339/Et-ve-Sut-Kurumunda-Kurban-Bayrami-Mesaisi); haberin başlığı ('Et ve Süt Kurumunda Kurban Bayramı Mesaisi') ve tarihi; konu haber metninden: 'Türk Kızılay'a Vekâletle Kurban Kesim Kampanyası kapsamında bağışlanan kurbanlıkların kesimini ... gerçekleştirdi'. Tarih ay düzeyinde: haber 18 Temmuz 2022 tarihli, kesim 9–12 Temmuz 2022 Kurban Bayramı'nda (9 Ara 2026 son denetim)."},{"url":"https://tarimportali.net/dosya/esk/galeri_kurban_kurumunda_kurban_bayrami_mesaisi_02.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kurban_kurumunda_kurban_bayrami_mesaisi_02.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumunda Kurban Bayramı mesaisi: Türk Kızılay'a vekâletle bağışlanan kurbanlıkların kesimi, Temmuz 2022.","alt_en":"The Kurban Bayramı shift at the Meat and Milk Board: slaughter of animals donated by proxy to the Turkish Red Crescent, July 2022.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/15339/Et-ve-Sut-Kurumunda-Kurban-Bayrami-Mesaisi","_kimlik":"galeri_kurban_kurumunda_kurban_bayrami_mesaisi_02","_obek":"kurban","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 15339 (https://www.esk.gov.tr/tr/15339/Et-ve-Sut-Kurumunda-Kurban-Bayrami-Mesaisi); haberin başlığı ('Et ve Süt Kurumunda Kurban Bayramı Mesaisi') ve tarihi; konu haber metninden: 'Türk Kızılay'a Vekâletle Kurban Kesim Kampanyası kapsamında bağışlanan kurbanlıkların kesimini ... gerçekleştirdi'. Tarih ay düzeyinde: haber 18 Temmuz 2022 tarihli, kesim 9–12 Temmuz 2022 Kurban Bayramı'nda (9 Ara 2026 son denetim)."},{"url":"https://tarimportali.net/dosya/esk/galeri_kesimhane_deprem_bolgesinde_calismalarini_araliksiz_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kesimhane_deprem_bolgesinde_calismalarini_araliksiz_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumunun deprem bölgesi için aralıksız süren çalışmaları, 19 Şubat 2023.","alt_en":"The Meat and Milk Board's continuing work for the earthquake zone, 19 February 2023.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/15989/Et-ve-Sut-Kurumu-Deprem-Bolgesinde-Calismalarini-Araliksiz-Surduruyor","_kimlik":"galeri_kesimhane_deprem_bolgesinde_calismalarini_araliksiz_01","_obek":"kesimhane","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 15989 (https://www.esk.gov.tr/tr/15989/Et-ve-Sut-Kurumu-Deprem-Bolgesinde-Calismalarini-Araliksiz-Surduruyor); haberin başlığı ('Et ve Süt Kurumu Deprem Bölgesinde Çalışmalarını Aralıksız Sürdürüyor') ve tarihi."},{"url":"https://tarimportali.net/dosya/esk/galeri_kesimhane_kurumunda_kurban_bayrami_mesaisi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kesimhane_kurumunda_kurban_bayrami_mesaisi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumunda Kurban Bayramı mesaisi: Türk Kızılay'a vekâletle bağışlanan kurbanlıkların kesimi, Temmuz 2022.","alt_en":"The Kurban Bayramı shift at the Meat and Milk Board: slaughter of animals donated by proxy to the Turkish Red Crescent, July 2022.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/15339/Et-ve-Sut-Kurumunda-Kurban-Bayrami-Mesaisi","_kimlik":"galeri_kesimhane_kurumunda_kurban_bayrami_mesaisi_01","_obek":"kesimhane","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 15339 (https://www.esk.gov.tr/tr/15339/Et-ve-Sut-Kurumunda-Kurban-Bayrami-Mesaisi); haberin başlığı ('Et ve Süt Kurumunda Kurban Bayramı Mesaisi') ve tarihi; konu haber metninden: 'Türk Kızılay'a Vekâletle Kurban Kesim Kampanyası kapsamında bağışlanan kurbanlıkların kesimini ... gerçekleştirdi'. Tarih ay düzeyinde: haber 18 Temmuz 2022 tarihli, kesim 9–12 Temmuz 2022 Kurban Bayramı'nda (9 Ara 2026 son denetim)."},{"url":"https://tarimportali.net/dosya/esk/galeri_isleme_yenilenen_sincan_kombinamizda_uretim_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_isleme_yenilenen_sincan_kombinamizda_uretim_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Yenilenen Sincan Et Kombinası'nda üretim, 10 Aralık 2021.","alt_en":"Production at the renovated Sincan meat plant, 10 December 2021.","en_boy":0.6674,"kaynak":"https://www.esk.gov.tr/tr/14973/Yenilenen-Sincan-Kombinamizda-Uretim-Hizla-Devam-Ediyor","_kimlik":"galeri_isleme_yenilenen_sincan_kombinamizda_uretim_01","_obek":"isleme","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 14973 (https://www.esk.gov.tr/tr/14973/Yenilenen-Sincan-Kombinamizda-Uretim-Hizla-Devam-Ediyor); haberin başlığı ('Yenilenen Sincan Kombinamızda Üretim Hızla Devam Ediyor') ve tarihi."},{"url":"https://tarimportali.net/dosya/esk/galeri_isleme_yenilenen_sincan_kombinamizda_uretim_02.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_isleme_yenilenen_sincan_kombinamizda_uretim_02.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Yenilenen Sincan Et Kombinası'nda üretim, 10 Aralık 2021.","alt_en":"Production at the renovated Sincan meat plant, 10 December 2021.","en_boy":1.4984,"kaynak":"https://www.esk.gov.tr/tr/14973/Yenilenen-Sincan-Kombinamizda-Uretim-Hizla-Devam-Ediyor","_kimlik":"galeri_isleme_yenilenen_sincan_kombinamizda_uretim_02","_obek":"isleme","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 14973 (https://www.esk.gov.tr/tr/14973/Yenilenen-Sincan-Kombinamizda-Uretim-Hizla-Devam-Ediyor); haberin başlığı ('Yenilenen Sincan Kombinamızda Üretim Hızla Devam Ediyor') ve tarihi."},{"url":"https://tarimportali.net/dosya/esk/galeri_soguk_depo_deprem_bolgesinde_calismalarini_araliksiz_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_soguk_depo_deprem_bolgesinde_calismalarini_araliksiz_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumunun deprem bölgesi için aralıksız süren çalışmaları, 19 Şubat 2023.","alt_en":"The Meat and Milk Board's continuing work for the earthquake zone, 19 February 2023.","en_boy":0.75,"kaynak":"https://www.esk.gov.tr/tr/15989/Et-ve-Sut-Kurumu-Deprem-Bolgesinde-Calismalarini-Araliksiz-Surduruyor","_kimlik":"galeri_soguk_depo_deprem_bolgesinde_calismalarini_araliksiz_01","_obek":"soguk_depo","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 15989 (https://www.esk.gov.tr/tr/15989/Et-ve-Sut-Kurumu-Deprem-Bolgesinde-Calismalarini-Araliksiz-Surduruyor); haberin başlığı ('Et ve Süt Kurumu Deprem Bölgesinde Çalışmalarını Aralıksız Sürdürüyor') ve tarihi."},{"url":"https://tarimportali.net/dosya/esk/galeri_sevkiyat_deprem_bolgesinde_calismalarini_araliksiz_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_sevkiyat_deprem_bolgesinde_calismalarini_araliksiz_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumunun deprem bölgesi için aralıksız süren çalışmaları, 19 Şubat 2023.","alt_en":"The Meat and Milk Board's continuing work for the earthquake zone, 19 February 2023.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/15989/Et-ve-Sut-Kurumu-Deprem-Bolgesinde-Calismalarini-Araliksiz-Surduruyor","_kimlik":"galeri_sevkiyat_deprem_bolgesinde_calismalarini_araliksiz_01","_obek":"sevkiyat","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 15989 (https://www.esk.gov.tr/tr/15989/Et-ve-Sut-Kurumu-Deprem-Bolgesinde-Calismalarini-Araliksiz-Surduruyor); haberin başlığı ('Et ve Süt Kurumu Deprem Bölgesinde Çalışmalarını Aralıksız Sürdürüyor') ve tarihi."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_yeni_satis_noktalari_hizmetinizde_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_yeni_satis_noktalari_hizmetinizde_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumunun Ulus ve Balgat'ta açılan yeni satış noktaları, Ankara, 28 Şubat 2025.","alt_en":"The Meat and Milk Board's new sales points in Ulus and Balgat, Ankara, 28 February 2025.","en_boy":1.4502,"kaynak":"https://www.esk.gov.tr/tr/16890/ESK-Yeni-Satis-Noktalari-ile-Hizmetinizde","_kimlik":"galeri_magaza_yeni_satis_noktalari_hizmetinizde_01","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 16890 (https://www.esk.gov.tr/tr/16890/ESK-Yeni-Satis-Noktalari-ile-Hizmetinizde); haberin başlığı ('ESK Yeni Satış Noktaları ile Hizmetinizde') ve tarihi; yer haber metninden: 'Ulus ve Balgat'ta yeni satış noktalarını hizmete açtı'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_yeni_satis_noktalari_hizmetinizde_02.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_yeni_satis_noktalari_hizmetinizde_02.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumunun Ulus ve Balgat'ta açılan yeni satış noktaları, Ankara, 28 Şubat 2025.","alt_en":"The Meat and Milk Board's new sales points in Ulus and Balgat, Ankara, 28 February 2025.","en_boy":0.7528,"kaynak":"https://www.esk.gov.tr/tr/16890/ESK-Yeni-Satis-Noktalari-ile-Hizmetinizde","_kimlik":"galeri_magaza_yeni_satis_noktalari_hizmetinizde_02","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 16890 (https://www.esk.gov.tr/tr/16890/ESK-Yeni-Satis-Noktalari-ile-Hizmetinizde); haberin başlığı ('ESK Yeni Satış Noktaları ile Hizmetinizde') ve tarihi; yer haber metninden: 'Ulus ve Balgat'ta yeni satış noktalarını hizmete açtı'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_yeni_satis_noktalari_hizmetinizde_03.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_yeni_satis_noktalari_hizmetinizde_03.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumunun Ulus ve Balgat'ta açılan yeni satış noktaları, Ankara, 28 Şubat 2025.","alt_en":"The Meat and Milk Board's new sales points in Ulus and Balgat, Ankara, 28 February 2025.","en_boy":0.7528,"kaynak":"https://www.esk.gov.tr/tr/16890/ESK-Yeni-Satis-Noktalari-ile-Hizmetinizde","_kimlik":"galeri_magaza_yeni_satis_noktalari_hizmetinizde_03","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 16890 (https://www.esk.gov.tr/tr/16890/ESK-Yeni-Satis-Noktalari-ile-Hizmetinizde); haberin başlığı ('ESK Yeni Satış Noktaları ile Hizmetinizde') ve tarihi; yer haber metninden: 'Ulus ve Balgat'ta yeni satış noktalarını hizmete açtı'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_urunleri_trabzon_tuketici_bulusuyor_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_urunleri_trabzon_tuketici_bulusuyor_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumu ürünlerinin Trabzon'da TRAMAR markette satışa sunulması, 15 Kasım 2024.","alt_en":"Meat and Milk Board products going on sale at the TRAMAR market in Trabzon, 15 November 2024.","en_boy":0.75,"kaynak":"https://www.esk.gov.tr/tr/16793/Et-ve-Sut-Kurumu-Urunleri-Trabzonda-Tuketici-ile-Bulusuyor","_kimlik":"galeri_magaza_urunleri_trabzon_tuketici_bulusuyor_01","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 16793 (https://www.esk.gov.tr/tr/16793/Et-ve-Sut-Kurumu-Urunleri-Trabzonda-Tuketici-ile-Bulusuyor); haberin başlığı ('Et ve Süt Kurumu Ürünleri Trabzon'da Tüketici ile Buluşuyor') ve tarihi; yer haber metninden: 'Trabzon Büyükşehir Belediyesi bünyesinde faaliyete geçen TRAMAR markette'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_urunleri_trabzon_tuketici_bulusuyor_02.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_urunleri_trabzon_tuketici_bulusuyor_02.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumu ürünlerinin Trabzon'da TRAMAR markette satışa sunulması, 15 Kasım 2024.","alt_en":"Meat and Milk Board products going on sale at the TRAMAR market in Trabzon, 15 November 2024.","en_boy":1.1227,"kaynak":"https://www.esk.gov.tr/tr/16793/Et-ve-Sut-Kurumu-Urunleri-Trabzonda-Tuketici-ile-Bulusuyor","_kimlik":"galeri_magaza_urunleri_trabzon_tuketici_bulusuyor_02","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 16793 (https://www.esk.gov.tr/tr/16793/Et-ve-Sut-Kurumu-Urunleri-Trabzonda-Tuketici-ile-Bulusuyor); haberin başlığı ('Et ve Süt Kurumu Ürünleri Trabzon'da Tüketici ile Buluşuyor') ve tarihi; yer haber metninden: 'Trabzon Büyükşehir Belediyesi bünyesinde faaliyete geçen TRAMAR markette'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_izmir_satis_magazamiz_hizmete_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_izmir_satis_magazamiz_hizmete_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Et ve Süt Kurumu İzmir satış mağazası, Karşıyaka, 2019.","alt_en":"The Meat and Milk Board's İzmir store, Karşıyaka, 2019.","en_boy":1.3211,"kaynak":"https://www.esk.gov.tr/tr/13782/ESK-IZMIR-SATIS-MAGAZAMIZ-HIZMETE-ACILMISTIR","_kimlik":"galeri_magaza_izmir_satis_magazamiz_hizmete_01","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr haberi 13782 (https://www.esk.gov.tr/tr/13782/ESK-IZMIR-SATIS-MAGAZAMIZ-HIZMETE-ACILMISTIR); haberin başlığı ('ESK İZMİR SATIŞ MAĞAZAMIZ HİZMETE AÇILMIŞTIR') ve tarihi; Haber 17 Haziran 2019 tarihli, mağaza metne göre 02.05.2019'da açılmış; altyazıya haber günü AÇILIŞ günü sanılmasın diye yalnız yıl yazıldı. Semt adresten: 'Yenigirne Karşıyaka'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_aydin_incirliova_satis_magazasi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_aydin_incirliova_satis_magazasi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Aydın İncirliova Satış Mağazası.","alt_en":"The Aydın İncirliova store.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/17048/Aydin-Incirliova-Satis-Magazasi","_kimlik":"galeri_magaza_aydin_incirliova_satis_magazasi_01","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 17048 (https://www.esk.gov.tr/tr/17048/Aydin-Incirliova-Satis-Magazasi); sayfanın başlığı: 'Aydın İncirliova Satış Mağazası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_van_ipekyolu_magazasi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_van_ipekyolu_magazasi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Van İpekyolu Mağazası.","alt_en":"The Van İpekyolu store.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/17047/Van-Ipekyolu-Magazasi","_kimlik":"galeri_magaza_van_ipekyolu_magazasi_01","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 17047 (https://www.esk.gov.tr/tr/17047/Van-Ipekyolu-Magazasi); sayfanın başlığı: 'Van İpekyolu Mağazası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_diyarbakir_kayapinar_satis_magazasi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_diyarbakir_kayapinar_satis_magazasi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Diyarbakır Kayapınar Satış Mağazası.","alt_en":"The Diyarbakır Kayapınar store.","en_boy":2.2222,"kaynak":"https://www.esk.gov.tr/tr/16076/Diyarbakir-Kayapinar-Satis-Magazasi","_kimlik":"galeri_magaza_diyarbakir_kayapinar_satis_magazasi_01","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 16076 (https://www.esk.gov.tr/tr/16076/Diyarbakir-Kayapinar-Satis-Magazasi); sayfanın başlığı: 'Diyarbakır Kayapınar Satış Mağazası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_bingol_kombinasi_mudurlugu_satis_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_bingol_kombinasi_mudurlugu_satis_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Bingöl Et Kombinası Müdürlüğü Satış Mağazası.","alt_en":"The store of the Bingöl meat plant.","en_boy":1.4984,"kaynak":"https://www.esk.gov.tr/tr/10406/Bingol-Et-Kombinasi-Mudurlugu-Satis-Magazasi","_kimlik":"galeri_magaza_bingol_kombinasi_mudurlugu_satis_01","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 10406 (https://www.esk.gov.tr/tr/10406/Bingol-Et-Kombinasi-Mudurlugu-Satis-Magazasi); sayfanın başlığı: 'Bingöl Et Kombinası Müdürlüğü Satış Mağazası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_magaza_adana_kombinasi_mudurlugu_satis_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_magaza_adana_kombinasi_mudurlugu_satis_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Adana Et Kombinası Müdürlüğü Satış Mağazası.","alt_en":"The store of the Adana meat plant.","en_boy":1.4984,"kaynak":"https://www.esk.gov.tr/tr/10379/Adana-Et-Kombinasi-Mudurlugu-Satis-Magazasi","_kimlik":"galeri_magaza_adana_kombinasi_mudurlugu_satis_01","_obek":"magaza","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 10379 (https://www.esk.gov.tr/tr/10379/Adana-Et-Kombinasi-Mudurlugu-Satis-Magazasi); sayfanın başlığı: 'Adana Et Kombinası Müdürlüğü Satış Mağazası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_kombina_trabzon_kombinasi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kombina_trabzon_kombinasi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Trabzon Et Kombinası.","alt_en":"The Trabzon meat plant.","en_boy":1.8629,"kaynak":"https://www.esk.gov.tr/tr/15035/Trabzon-Et-Kombinasi","_kimlik":"galeri_kombina_trabzon_kombinasi_01","_obek":"kombina","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 15035 (https://www.esk.gov.tr/tr/15035/Trabzon-Et-Kombinasi); sayfanın başlığı: 'Trabzon Et Kombinası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_kombina_erzincan_tavuk_kombinasi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kombina_erzincan_tavuk_kombinasi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Erzincan Tavuk Kombinası.","alt_en":"The Erzincan poultry plant.","en_boy":1.3346,"kaynak":"https://www.esk.gov.tr/tr/12756/Erzincan-Tavuk-Kombinasi","_kimlik":"galeri_kombina_erzincan_tavuk_kombinasi_01","_obek":"kombina","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 12756 (https://www.esk.gov.tr/tr/12756/Erzincan-Tavuk-Kombinasi); sayfanın başlığı: 'Erzincan Tavuk Kombinası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_kombina_istanbul_isletme_mudurlugu_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kombina_istanbul_isletme_mudurlugu_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"İstanbul Et İşletme Müdürlüğü.","alt_en":"The İstanbul Meat Operations Directorate.","en_boy":1.5174,"kaynak":"https://www.esk.gov.tr/tr/10240/Istanbul-Et-Isletme-Mudurlugu","_kimlik":"galeri_kombina_istanbul_isletme_mudurlugu_01","_obek":"kombina","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 10240 (https://www.esk.gov.tr/tr/10240/Istanbul-Et-Isletme-Mudurlugu); sayfanın başlığı: 'İstanbul Et İşletme Müdürlüğü'."},{"url":"https://tarimportali.net/dosya/esk/galeri_kombina_sakarya_kombinasi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kombina_sakarya_kombinasi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Sakarya Et Kombinası.","alt_en":"The Sakarya meat plant.","en_boy":1.6725,"kaynak":"https://www.esk.gov.tr/tr/10236/Sakarya-Et-Kombinasi","_kimlik":"galeri_kombina_sakarya_kombinasi_01","_obek":"kombina","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 10236 (https://www.esk.gov.tr/tr/10236/Sakarya-Et-Kombinasi); sayfanın başlığı: 'Sakarya Et Kombinası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_kombina_denizli_kombinasi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kombina_denizli_kombinasi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Denizli Et Kombinası.","alt_en":"The Denizli meat plant.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/10233/Denizli-Et-Kombinasi","_kimlik":"galeri_kombina_denizli_kombinasi_01","_obek":"kombina","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 10233 (https://www.esk.gov.tr/tr/10233/Denizli-Et-Kombinasi); sayfanın başlığı: 'Denizli Et Kombinası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_kombina_bingol_kombinasi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kombina_bingol_kombinasi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Bingöl Et Kombinası.","alt_en":"The Bingöl meat plant.","en_boy":1.3333,"kaynak":"https://www.esk.gov.tr/tr/10232/Bingol-Et-Kombinasi","_kimlik":"galeri_kombina_bingol_kombinasi_01","_obek":"kombina","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 10232 (https://www.esk.gov.tr/tr/10232/Bingol-Et-Kombinasi); sayfanın başlığı: 'Bingöl Et Kombinası'."},{"url":"https://tarimportali.net/dosya/esk/galeri_kombina_agri_kombinasi_01.jpg","kucuk":"https://tarimportali.net/dosya/esk/k/galeri_kombina_agri_kombinasi_01.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","lisans":"Et ve Süt Kurumu — kurumun kendi yayını","alt_tr":"Ağrı Et Kombinası.","alt_en":"The Ağrı meat plant.","en_boy":1.5016,"kaynak":"https://www.esk.gov.tr/tr/10231/Agri-Et-Kombinasi","_kimlik":"galeri_kombina_agri_kombinasi_01","_obek":"kombina","_kaynak_turu":"kurum","_dayanak":"esk.gov.tr işyeri sayfası 10231 (https://www.esk.gov.tr/tr/10231/Agri-Et-Kombinasi); sayfanın başlığı: 'Ağrı Et Kombinası'."}]},"turetilmis":{"_amac":"Grafik kayıtları. Değerler katmandan kopya; il ve izin payları burada hesaplanır.","dis_alim_payi_kayitlari":[{"yil":2017,"dis":79.8,"ic":20.2},{"yil":2018,"dis":64.7,"ic":35.3},{"yil":2019,"dis":3.1,"ic":96.9},{"yil":2020,"dis":30.5,"ic":69.5},{"yil":2021,"dis":7,"ic":93},{"yil":2022,"dis":2,"ic":98},{"yil":2023,"dis":85.1,"ic":14.9},{"yil":2024,"dis":93.5,"ic":6.5},{"yil":2025,"dis":85,"ic":15}],"yerli_alim_kayitlari":[{"yil":2018,"bas":157096},{"yil":2019,"bas":242049},{"yil":2020,"bas":27253},{"yil":2021,"bas":25011},{"yil":2022,"bas":44902},{"yil":2023,"bas":43516},{"yil":2024,"bas":16309},{"yil":2025,"bas":19912}],"sut_tozu_kayitlari":[{"yil":2016,"kg":18766151.92},{"yil":2017,"kg":48499233},{"yil":2018,"kg":14151608},{"yil":2019,"kg":10911252},{"yil":2020,"kg":0},{"yil":2021,"kg":3842199},{"yil":2022,"kg":0},{"yil":2023,"kg":1783080},{"yil":2024,"kg":3608804},{"yil":2025,"kg":34926356}],"net_satis_kayitlari":[{"yil":2009,"tl":219352678.12},{"yil":2010,"tl":481311191},{"yil":2011,"tl":492713767},{"yil":2012,"tl":531972537},{"yil":2013,"tl":545790954.59},{"yil":2014,"tl":604218361.96},{"yil":2015,"tl":859852454.42},{"yil":2016,"tl":2491843707.59},{"yil":2017,"tl":4372714481.89},{"yil":2018,"tl":3907385157.24},{"yil":2019,"tl":2027521444.17},{"yil":2020,"tl":2421566620.65},{"yil":2021,"tl":1776389519.77},{"yil":2022,"tl":2573495793.16},{"yil":2023,"tl":13418970221.91},{"yil":2024,"tl":55632931361},{"yil":2025,"tl":71842401682}],"kesim_kapasitesi":[{"ad":"Adana Et Kombinası","bas":200},{"ad":"Diyarbakır Et Kombinası","bas":200},{"ad":"Erzurum Et Kombinası","bas":200},{"ad":"Bingöl Et Kombinası","bas":176},{"ad":"Denizli Et Kombinası","bas":150},{"ad":"Yozgat Et ve Süt Kombinası","bas":100},{"ad":"Ağrı Et Kombinası","bas":80},{"ad":"Van Et Kombinası","bas":70},{"ad":"Sivas Et Kombinası","bas":50},{"ad":"Sincan Et Kombinası","bas":40},{"ad":"Trabzon Et Kombinası","bas":40}],"il_ilk_on_toplam_bas":300933,"il_ilk_on_pay_yuzde":62.9,"ankara_pay_yuzde":15.8,"izin_200_alti_isletme_pay_yuzde":35.3,"izin_200_alti_bas_pay_yuzde":20.5}}$dsr$::jsonb,
  $dsr${"dis_alimin_payi":{"tur":"cizgi","ondalik":1,"onek":{"tr":"%","en":""},"sonek":{"tr":"","en":"%"},"baslik":{"tr":"Dış alımın payı: 2019'da %3,1, 2024'te %93,5","en":"Imports' share: 3.1% in 2019, 93.5% in 2024"},"birim":{"tr":"dış alımın toplam alım tutarındaki payı","en":"imports as a share of total purchases, by value"},"kaynak":"Et ve Süt Kurumu · Faaliyet Raporları 2017–2025, hammadde ve malzeme alımları","not":{"tr":"Pay alım tutarı üzerinden. 2025'te 50,0 milyar liralık dış alıma karşılık iç alım 8,8 milyar liraydı. 2019'da kurum ithal canlı hayvan almadı.","en":"The share is by purchase value. In 2025 imports came to 50.0 billion lira against 8.8 billion lira of domestic purchases. In 2019 the institution bought no imported live animals."},"seriler":[{"ad":{"tr":"Dış alım","en":"Imports"},"rol":"vurgu","noktalar":{"liste":[{"yil":2017,"dis":79.8,"ic":20.2},{"yil":2018,"dis":64.7,"ic":35.3},{"yil":2019,"dis":3.1,"ic":96.9},{"yil":2020,"dis":30.5,"ic":69.5},{"yil":2021,"dis":7,"ic":93},{"yil":2022,"dis":2,"ic":98},{"yil":2023,"dis":85.1,"ic":14.9},{"yil":2024,"dis":93.5,"ic":6.5},{"yil":2025,"dis":85,"ic":15}],"x":"yil","y":"dis"}}]},"kesim_kapasitesi":{"tur":"siralama","ondalik":0,"baslik":{"tr":"Günde 1.306 baş büyükbaş kesim kapasitesi","en":"Capacity to slaughter 1,306 cattle a day"},"birim":{"tr":"baş/gün · büyükbaş kesim kapasitesi","en":"head per day · cattle slaughter capacity"},"kaynak":"Et ve Süt Kurumu · 2025 Faaliyet Raporu, Tablo 2: Kombinalar ve Kapasiteleri","not":{"tr":"Adana, Diyarbakır ve Erzurum günde 200'er başla en büyükleri; Sincan ve Trabzon 40'ar baş. Sakarya Et Kombinası Aralık 2025'te deprem riski nedeniyle faaliyetine ara verdi.","en":"Adana, Diyarbakır and Erzurum are the largest at 200 head a day each; Sincan and Trabzon handle 40 each. The Sakarya meat plant suspended operations in December 2025 because of earthquake risk."},"satirlar":[{"etiket":{"tr":"Adana","en":"Adana"},"deger":200,"rol":"vurgu"},{"etiket":{"tr":"Diyarbakır","en":"Diyarbakır"},"deger":200,"rol":"vurgu"},{"etiket":{"tr":"Erzurum","en":"Erzurum"},"deger":200,"rol":"vurgu"},{"etiket":{"tr":"Bingöl","en":"Bingöl"},"deger":176,"rol":"sessiz"},{"etiket":{"tr":"Denizli","en":"Denizli"},"deger":150,"rol":"sessiz"},{"etiket":{"tr":"Yozgat (et ve süt)","en":"Yozgat (meat and milk)"},"deger":100,"rol":"sessiz"},{"etiket":{"tr":"Ağrı","en":"Ağrı"},"deger":80,"rol":"sessiz"},{"etiket":{"tr":"Van","en":"Van"},"deger":70,"rol":"sessiz"},{"etiket":{"tr":"Sivas","en":"Sivas"},"deger":50,"rol":"sessiz"},{"etiket":{"tr":"Sincan","en":"Sincan"},"deger":40,"rol":"sessiz"},{"etiket":{"tr":"Trabzon","en":"Trabzon"},"deger":40,"rol":"sessiz"}]},"yerli_alim":{"tur":"cizgi","bolen":1000,"ondalik":1,"baslik":{"tr":"Birinci kapıdan geçen hayvan azaldı","en":"Fewer animals through the first door"},"birim":{"tr":"bin baş · yurt içinden alınan büyükbaş","en":"thousand head · cattle bought at home"},"kaynak":"Et ve Süt Kurumu · Faaliyet Raporları 2018–2025, yurt içi alımlar","not":{"tr":"Kurumun yurt içinden aldığı büyükbaş hayvanlar; Türk Kızılay adına alınan kurbanlıklar hariç. 2019'daki 242.049 baş serinin zirvesi; 2025'te sayı 19.912.","en":"Cattle the institution bought at home, excluding sacrificial animals bought on behalf of the Turkish Red Crescent. The 2019 figure of 242,049 head is the series peak; in 2025 it was 19,912."},"seriler":[{"ad":{"tr":"Yurt içi alım","en":"Domestic purchases"},"rol":"vurgu","noktalar":{"liste":[{"yil":2018,"bas":157096},{"yil":2019,"bas":242049},{"yil":2020,"bas":27253},{"yil":2021,"bas":25011},{"yil":2022,"bas":44902},{"yil":2023,"bas":43516},{"yil":2024,"bas":16309},{"yil":2025,"bas":19912}],"x":"yil","y":"bas"}}]},"kurban_primi":{"tur":"yigin","baslik":{"tr":"Tosunda fiyatın %44,8'i kurban primi","en":"Sacrifice premium: 44.8% of the young bull price"},"kaynak":"Et ve Süt Kurumu · Kurbanlık hayvan alım duyurusu, 28 Mayıs 2026","not":{"tr":"Karkas kilogramı başına lira. Kurbanlık fiyatı cari fiyat ile kurban priminin toplamı; tosunda 331 liralık cari fiyata 269 lira prim ekleniyor.","en":"Lira per kilogram of carcass. The sacrificial price is the current price plus the sacrifice premium; for a young bull a premium of 269 lira is added to a current price of 331 lira."},"cubuklar":[{"etiket":{"tr":"Tosun · 600 lira","en":"Young bull · 600 lira"},"dilimler":[{"ad":{"tr":"Cari fiyat","en":"Current price"},"rol":"ikincil","deger":331},{"ad":{"tr":"Kurban primi","en":"Sacrifice premium"},"rol":"vurgu","deger":269}]},{"etiket":{"tr":"Düve · 530 lira","en":"Heifer · 530 lira"},"dilimler":[{"ad":{"tr":"Cari fiyat","en":"Current price"},"rol":"ikincil","deger":318},{"ad":{"tr":"Kurban primi","en":"Sacrifice premium"},"rol":"vurgu","deger":212}]},{"etiket":{"tr":"İnek · 470 lira","en":"Cow · 470 lira"},"dilimler":[{"ad":{"tr":"Cari fiyat","en":"Current price"},"rol":"ikincil","deger":308},{"ad":{"tr":"Kurban primi","en":"Sacrifice premium"},"rol":"vurgu","deger":162}]},{"etiket":{"tr":"Kuzu (kuyruksuz) · 600 lira","en":"Lamb (thin-tailed) · 600 lira"},"dilimler":[{"ad":{"tr":"Cari fiyat","en":"Current price"},"rol":"ikincil","deger":381},{"ad":{"tr":"Kurban primi","en":"Sacrifice premium"},"rol":"vurgu","deger":219}]},{"etiket":{"tr":"Kuzu (kuyruklu) · 480 lira","en":"Lamb (fat-tailed) · 480 lira"},"dilimler":[{"ad":{"tr":"Cari fiyat","en":"Current price"},"rol":"ikincil","deger":381},{"ad":{"tr":"Kurban primi","en":"Sacrifice premium"},"rol":"vurgu","deger":99}]}]},"sut_tozu_alimi":{"tur":"cizgi","bolen":1000000,"ondalik":1,"baslik":{"tr":"Süt tozu alımı 2017 ve 2025'te tepe yaptı","en":"Milk powder purchases peaked in 2017 and 2025"},"birim":{"tr":"milyon kg · yağsız süt tozu alımı","en":"million kg · skimmed milk powder bought"},"kaynak":"Et ve Süt Kurumu · Faaliyet Raporları 2016–2025, süt regülasyonu alımları","not":{"tr":"Kurum süt piyasasına Mart 2016'da girdi. 2017'de 48,5, 2025'te 34,9 milyon kilogram toz alındı; 2020 ve 2022'de alım yapılmadı. 2025'te gerçekleşen, programın 17,5 katı.","en":"The institution entered the milk market in March 2016. It bought 48.5 million kilograms of powder in 2017 and 34.9 million in 2025; there were no purchases in 2020 and 2022. The 2025 figure was 17.5 times the programme."},"seriler":[{"ad":{"tr":"Yağsız süt tozu","en":"Skimmed milk powder"},"rol":"vurgu","noktalar":{"liste":[{"yil":2016,"kg":18766151.92},{"yil":2017,"kg":48499233},{"yil":2018,"kg":14151608},{"yil":2019,"kg":10911252},{"yil":2020,"kg":0},{"yil":2021,"kg":3842199},{"yil":2022,"kg":0},{"yil":2023,"kg":1783080},{"yil":2024,"kg":3608804},{"yil":2025,"kg":34926356}],"x":"yil","y":"kg"}}]},"ithalat_2025":{"tur":"kartlar","baslik":{"tr":"2025'te ikinci kapıdan geçenler","en":"Through the second door in 2025"},"kaynak":"Et ve Süt Kurumu · 2025 Faaliyet Raporu","not":{"tr":"Aynı yıl yurt içinden 19.912 baş büyükbaş alındı. İthal canlı besilik alımı programın %112'sine ulaştı.","en":"In the same year 19,912 cattle were bought at home. Purchases of imported live feeder cattle reached 112% of the programme."},"kartlar":[{"ust":{"tr":"Besilik sığır","en":"Feeder cattle"},"baslik":{"tr":"Besiciye verilmek üzere","en":"For fatteners"},"govde":{"tr":"Besilik Sığır Uygulama Talimatı kapsamında besici ve üreticilere.","en":"To fatteners and producers under the Feeder Cattle Implementation Instruction."},"rakam":{"deger":425751,"ondalik":0,"etiket":{"tr":"baş","en":"head"}}},{"ust":{"tr":"Kesimlik sığır","en":"Slaughter cattle"},"baslik":{"tr":"Güney Amerika'dan","en":"From South America"},"govde":{"tr":"Güney Amerika ülkelerinden canlı kesimlik sığır.","en":"Live slaughter cattle from South American countries."},"rakam":{"deger":130884,"ondalik":0,"etiket":{"tr":"baş","en":"head"}}},{"ust":{"tr":"Sığır eti","en":"Beef"},"baslik":{"tr":"Avrupa ve Ukrayna'dan","en":"From Europe and Ukraine"},"govde":{"tr":"Taze ya da soğutulmuş: çeyrek karkasın yanında 7.144 ton kemiksiz et.","en":"Fresh or chilled: alongside the quarter carcasses, 7,144 tonnes of boneless meat."},"rakam":{"deger":49978,"ondalik":0,"etiket":{"tr":"ton çeyrek karkas","en":"tonnes of quarter carcasses"}}},{"ust":{"tr":"Damızlık","en":"Breeding stock"},"baslik":{"tr":"TİGEM'e teslim için","en":"For delivery to TİGEM"},"govde":{"tr":"Tarım İşletmeleri Genel Müdürlüğü'ne teslim edilmek üzere damızlık sığır.","en":"Breeding cattle for delivery to the General Directorate of Agricultural Enterprises."},"rakam":{"deger":20772,"ondalik":0,"etiket":{"tr":"baş","en":"head"}}}]},"dagitim_orani":{"tur":"siralama","ondalik":0,"onek":{"tr":"%","en":""},"sonek":{"tr":"","en":"%"},"baslik":{"tr":"Ahır büyüdükçe pay küçülüyor","en":"The bigger the barn, the smaller the share"},"birim":{"tr":"kapasitenin yüzdesi · 200 baş ve üzeri ahırlar","en":"share of capacity · barns of 200 head or more"},"kaynak":"HAYGEM · 2027 Yılı Besilik Sığır İthalatı Başvuru ve Değerlendirme Talimatı","not":{"tr":"Kapasitesi 200–299 baş olan ahır kapasitesinin %20'si, 50.000 baş ve üzeri olan %3'ü kadar hayvan alabiliyor. 2026'da hayvan teslim alan işletmenin kapasitesi 1,5 katsayısıyla büyütülüyor; dağıtım 380.000 başı aşmıyor.","en":"A barn with a capacity of 200–299 head may take animals equal to 20% of its capacity; one of 50,000 head or more, 3%. For holdings that received animals in 2026 the capacity is multiplied by 1.5; distribution never exceeds 380,000 head."},"satirlar":[{"etiket":{"tr":"200–299 baş","en":"200–299 head"},"deger":20,"rol":"vurgu"},{"etiket":{"tr":"300–399 baş","en":"300–399 head"},"deger":19,"rol":"sessiz"},{"etiket":{"tr":"400–499 baş","en":"400–499 head"},"deger":18,"rol":"sessiz"},{"etiket":{"tr":"500–599 baş","en":"500–599 head"},"deger":17,"rol":"sessiz"},{"etiket":{"tr":"600–699 baş","en":"600–699 head"},"deger":16,"rol":"sessiz"},{"etiket":{"tr":"700–799 baş","en":"700–799 head"},"deger":15,"rol":"sessiz"},{"etiket":{"tr":"800–899 baş","en":"800–899 head"},"deger":14,"rol":"sessiz"},{"etiket":{"tr":"900–999 baş","en":"900–999 head"},"deger":13,"rol":"sessiz"},{"etiket":{"tr":"1.000–1.999 baş","en":"1,000–1,999 head"},"deger":12,"rol":"sessiz"},{"etiket":{"tr":"2.000–2.999 baş","en":"2,000–2,999 head"},"deger":11,"rol":"sessiz"},{"etiket":{"tr":"3.000–3.999 baş","en":"3,000–3,999 head"},"deger":10,"rol":"sessiz"},{"etiket":{"tr":"4.000–4.999 baş","en":"4,000–4,999 head"},"deger":9,"rol":"sessiz"},{"etiket":{"tr":"5.000–9.999 baş","en":"5,000–9,999 head"},"deger":8,"rol":"sessiz"},{"etiket":{"tr":"10.000–19.999 baş","en":"10,000–19,999 head"},"deger":7,"rol":"sessiz"},{"etiket":{"tr":"20.000–29.999 baş","en":"20,000–29,999 head"},"deger":6,"rol":"sessiz"},{"etiket":{"tr":"30.000–39.999 baş","en":"30,000–39,999 head"},"deger":5,"rol":"sessiz"},{"etiket":{"tr":"40.000–49.999 baş","en":"40,000–49,999 head"},"deger":4,"rol":"sessiz"},{"etiket":{"tr":"50.000 baş ve üzeri","en":"50,000 head or more"},"deger":3,"rol":"ikincil"}]},"izin_listesi":{"tur":"yigin","baslik":{"tr":"Küçük ahır: işletmelerin %35,3'ü, hayvanların %20,5'i","en":"Small barns: 35.3% of holdings, 20.5% of animals"},"kaynak":"HAYGEM · 2027 Yılı Besilik Sığır İthalatı izin listeleri, asil sıra","not":{"tr":"2027 izin listelerinin asil sırası. 200 baş ve üzeri ahırlarda 4.978 işletme 379.998 baş, 200 başın altında 2.718 işletme 98.060 baş alıyor.","en":"Main lists of the 2027 permits. Barns of 200 head or more: 4,978 holdings, 379,998 head; barns under 200: 2,718 holdings, 98,060 head."},"cubuklar":[{"etiket":{"tr":"İşletme · 7.696","en":"Holdings · 7,696"},"dilimler":[{"ad":{"tr":"200 baş ve üzeri ahır","en":"Barns of 200+ head"},"rol":"ikincil","deger":4978},{"ad":{"tr":"200 başın altındaki ahır","en":"Barns under 200 head"},"rol":"vurgu","deger":2718}]},{"etiket":{"tr":"Hayvan · 478.058 baş","en":"Animals · 478,058 head"},"dilimler":[{"ad":{"tr":"200 baş ve üzeri ahır","en":"Barns of 200+ head"},"rol":"ikincil","deger":379998},{"ad":{"tr":"200 başın altındaki ahır","en":"Barns under 200 head"},"rol":"vurgu","deger":98060}]}]},"besilik_yolu":{"tur":"islem_akisi","baslik":{"tr":"Başvurudan teslime yedi adım","en":"Seven steps from application to delivery"},"kaynak":"HAYGEM · 2027 Besilik Sığır Talimatı · Et ve Süt Kurumu duyuruları ve sözleşme davetleri","not":{"tr":"Davet duyuruları tebliğ hükmünde; süresinde imzalanmayan talep iptal ediliyor. Besici, besi süresince hayvanı satamıyor ve kendi adına bile olsa başka bir işletmeye götüremiyor.","en":"Invitation notices count as formal notification; a request not signed in time is cancelled. During fattening the fattener may not sell the animal or move it to another holding, even one in their own name."},"adimlar":[{"aktor":{"tr":"Besici","en":"Fattener"},"baslik":{"tr":"Başvuru il ya da ilçe müdürlüğüne","en":"Application to the provincial or district directorate"},"sure":{"tr":"2027 için 5–16 Ekim 2026","en":"For 2027: 5–16 October 2026"}},{"aktor":{"tr":"HAYGEM","en":"HAYGEM"},"baslik":{"tr":"Kapasite TÜRKVET'ten sınanır, izin listesi yayımlanır","en":"Capacity is checked in TÜRKVET; the permit list is published"}},{"aktor":{"tr":"ESK","en":"ESK"},"baslik":{"tr":"Davet listesi kurumun sitesinde ilan edilir","en":"The invitation list is posted on the institution's website"}},{"aktor":{"tr":"Besici ya da noter onaylı vekili","en":"Fattener or notarised proxy"},"baslik":{"tr":"Sözleşme listede yazılı kombinada imzalanır","en":"The contract is signed at the plant named on the list"},"sure":{"tr":"2027_8 ve 2027_9 listeleri: 4–14 Aralık 2026","en":"Lists 2027_8 and 2027_9: 4–14 December 2026"},"cikti":{"tr":"Noter onaylı taahhütname","en":"Notarised undertaking"}},{"aktor":{"tr":"Besici","en":"Fattener"},"baslik":{"tr":"Bedel peşin ödenir","en":"The price is paid in advance"},"sure":{"tr":"4–28 Aralık 2026","en":"4–28 December 2026"}},{"aktor":{"tr":"ESK ve besici","en":"ESK and fattener"},"baslik":{"tr":"Teslimle sorumluluk besiciye geçer","en":"On delivery, responsibility passes to the fattener"},"cikti":{"tr":"Teslim-tesellüm tutanağı","en":"Delivery and receipt record"}},{"aktor":{"tr":"Besici","en":"Fattener"},"baslik":{"tr":"Hayvan en az dört ay beslenir","en":"The animal is fattened for at least four months"},"secenekler":[{"tr":"Geri alımsız: besi Bakanlık onaylı bir kesimhanede biter","en":"Without buy-back: fattening ends at a ministry-approved slaughterhouse"},{"tr":"Geri alımlı: hayvan kesim için ESK'ye döner","en":"With buy-back: the animal returns to ESK for slaughter"}]}]},"besilik_fiyatlari":{"tur":"siralama","ondalik":0,"baslik":{"tr":"Besilik danaya dört fiyat","en":"Four prices for a feeder calf"},"birim":{"tr":"lira · canlı kilogram, KDV hariç","en":"lira · per kg live weight, excl. VAT"},"kaynak":"Et ve Süt Kurumu · Aralık 2026 besilik sığır satış ve karkas geri alım fiyatları","not":{"tr":"Aralık 2026 fiyat listesi. Bedel hafif grupta 300, ağır grupta 399 kilogram üzerinden hesaplanıyor. Aralık 2026 karkas geri alım fiyat listesinde karkasın kilogramı 605 lira (KDV hariç).","en":"December 2026 price list. The price is calculated on 300 kg for the light group and 399 kg for the heavy group. On the December 2026 carcass buy-back price list a kilogram of carcass is 605 lira (excluding VAT)."},"satirlar":[{"etiket":{"tr":"Geri alımsız · 161–300 kg","en":"No buy-back · 161–300 kg"},"deger":450,"rol":"sessiz"},{"etiket":{"tr":"Geri alımsız · 301–399 kg","en":"No buy-back · 301–399 kg"},"deger":415,"rol":"sessiz"},{"etiket":{"tr":"Geri alımlı · 200 baş ve üzeri ahır","en":"Buy-back · barns of 200+ head"},"deger":365,"rol":"ikincil"},{"etiket":{"tr":"Geri alımlı · 200 başın altındaki ahır","en":"Buy-back · barns under 200 head"},"deger":340,"rol":"vurgu"}]},"il_ilk_on":{"tur":"siralama","ondalik":0,"baslik":{"tr":"İthal danada Ankara önde: 75.490 baş","en":"Ankara leads: 75,490 head"},"birim":{"tr":"baş · 2027 izinleri, asil sıra","en":"head · 2027 permits, main list"},"kaynak":"HAYGEM · 2027 Yılı Besilik Sığır İthalatı izin listeleri, il toplamları","not":{"tr":"İlk on il, asil sıradaki 478.058 başın %62,9'unu alıyor; Ankara'nın payı %15,8. İzinler 75 ile yayılıyor.","en":"The top ten provinces take 62.9% of the 478,058 head on the main lists; Ankara's share is 15.8%. Permits are spread across 75 provinces."},"satirlar":[{"etiket":{"tr":"Ankara","en":"Ankara"},"deger":75490,"rol":"vurgu"},{"etiket":{"tr":"Kahramanmaraş","en":"Kahramanmaraş"},"deger":34584,"rol":"sessiz"},{"etiket":{"tr":"Kayseri","en":"Kayseri"},"deger":33068,"rol":"sessiz"},{"etiket":{"tr":"Konya","en":"Konya"},"deger":29559,"rol":"sessiz"},{"etiket":{"tr":"Kırşehir","en":"Kırşehir"},"deger":28085,"rol":"sessiz"},{"etiket":{"tr":"Malatya","en":"Malatya"},"deger":24088,"rol":"sessiz"},{"etiket":{"tr":"Balıkesir","en":"Balıkesir"},"deger":22182,"rol":"sessiz"},{"etiket":{"tr":"Şanlıurfa","en":"Şanlıurfa"},"deger":21411,"rol":"sessiz"},{"etiket":{"tr":"Adana","en":"Adana"},"deger":16888,"rol":"sessiz"},{"etiket":{"tr":"Gaziantep","en":"Gaziantep"},"deger":15578,"rol":"sessiz"}]},"damizlik_ve_stok":{"tur":"kartlar","baslik":{"tr":"Kesime değil, ahıra ve stoka","en":"For herds and stock, not slaughter"},"kaynak":"Et ve Süt Kurumu · 2024 Faaliyet Raporu · HAYGEM Bir Sürü Olsun Talimatı (2027)","not":{"tr":"Bir Sürü Olsun'a TÜRKVET'te kapasitesi en fazla 200 baş olan işletmeler başvurabildi; başvuran, istediği her hayvan için 3.000 lira teminat yatırdı.","en":"Only holdings registered in TÜRKVET with a capacity of up to 200 head could apply to Bir Sürü Olsun; applicants lodged a deposit of 3,000 lira for each animal requested."},"kartlar":[{"ust":{"tr":"Damızlık düve","en":"Breeding heifers"},"baslik":{"tr":"TİGEM işletmelerine","en":"To TİGEM farms"},"govde":{"tr":"Damızlık Düve Temini İşbirliği Protokolü kapsamında teslim edildi.","en":"Delivered under the Breeding Heifer Supply Cooperation Protocol."},"rakam":{"deger":10462,"ondalik":0,"etiket":{"tr":"baş · 2024","en":"head · 2024"}}},{"ust":{"tr":"Tampon stok","en":"Buffer stock"},"baslik":{"tr":"Piyasaya müdahale için","en":"For market intervention"},"govde":{"tr":"Besilik Sığır Temini İşbirliği Protokolü kapsamında TİGEM işletmelerine teslim edildi.","en":"Delivered to TİGEM farms under the Feeder Cattle Supply Cooperation Protocol."},"rakam":{"deger":8594,"ondalik":0,"etiket":{"tr":"baş · 2024","en":"head · 2024"}}},{"ust":{"tr":"Bir Sürü Olsun","en":"Bir Sürü Olsun"},"baslik":{"tr":"15 gebe dişi, 1 erkek","en":"15 pregnant females, 1 male"},"govde":{"tr":"Etçi ırk hayvanlar gruplar hâlinde yetiştiricilere veriliyor; her başvuru sahibi önce bir grup alıyor.","en":"Beef-breed animals go to breeders in groups (the project's name means 'Let There Be a Herd'); each applicant first receives one group."},"rakam":{"deger":16,"ondalik":0,"etiket":{"tr":"baş · bir grup","en":"head · one group"}}}]},"musteri_payi":{"tur":"siralama","ondalik":1,"onek":{"tr":"%","en":""},"sonek":{"tr":"","en":"%"},"baslik":{"tr":"Etin %73,3'ü serbest müşteriye","en":"73.3% of the meat goes to private buyers"},"birim":{"tr":"pay · satılan et ve et ürünü, kilogram","en":"share · meat and meat products sold, by weight"},"kaynak":"Et ve Süt Kurumu · 2025 Faaliyet Raporu, et satışlarının müşteriye göre dağılımı","not":{"tr":"2025'te satılan et ve et ürünlerinin müşteriye göre dağılımı. Serbest müşteri gerçek ve tüzel kişiler; gövde etin neredeyse tamamı onlara gitti.","en":"Meat and meat products sold in 2025, by buyer. Private buyers are individuals and companies; almost all carcass meat went to them."},"satirlar":[{"etiket":{"tr":"Serbest müşteri","en":"Private buyers"},"deger":73.3,"rol":"vurgu"},{"etiket":{"tr":"Milli Savunma Bakanlığı ve Jandarma","en":"Ministry of National Defence and Gendarmerie"},"deger":14.7,"rol":"ikincil"},{"etiket":{"tr":"Kurumun mağazaları","en":"The institution's own stores"},"deger":9.7,"rol":"sessiz"},{"etiket":{"tr":"Öteki kamu kurumları","en":"Other public bodies"},"deger":2.3,"rol":"sessiz"}]},"ab_mudahale":{"tur":"zaman_cizelgesi","baslik":{"tr":"Avrupa'da süt tozu: alım, stok, satış","en":"Milk powder in the EU: buy, store, sell"},"kaynak":"AB Tüzükleri 1308/2013 ve 1370/2013 · Avrupa Komisyonu · TEPGE Süt Durum ve Tahmin 2025 · Et ve Süt Kurumu 2025 Faaliyet Raporu","not":{"tr":"Kamu müdahalesi her yıl Şubat–Eylül arasında açık. Yağsız süt tozunda sabit alım fiyatı 100 kilogram için 169,80 avro; tereyağında 221,75 avro.","en":"Public intervention is open every year from February to September. The fixed buying-in price for skimmed milk powder is 169.80 euros per 100 kilograms; for butter, 221.75 euros."},"olaylar":[{"yil":2016,"baslik":{"tr":"Mart: tavan doldu","en":"March: the ceiling is reached"},"aciklama":{"tr":"Yağsız süt tozunda 109.000 tonluk sabit fiyat tavanı doldu. Konsey tavanı aynı yıl önce 218.000, sonra 350.000 tona çıkardı.","en":"The 109,000-tonne fixed-price ceiling for skimmed milk powder is reached. The Council raises it that year first to 218,000 and then to 350,000 tonnes."}},{"yil":2016,"baslik":{"tr":"Kasım: depoda 355.000 ton","en":"November: 355,000 tonnes in store"},"aciklama":{"tr":"Komisyon, Eylül 2014'ten bu yana depolanan tozun 355.000 tona ulaştığını açıkladı; stoktan ilk satış ihalesi 22.150 tonla açıldı.","en":"The Commission announces that powder stored since September 2014 has reached 355,000 tonnes; the first sale tender from the stock opens with 22,150 tonnes."}},{"yil":2018,"baslik":{"tr":"Sabit fiyata sıfır tavan","en":"A zero ceiling at fixed price"},"aciklama":{"tr":"Konsey 2018 ve 2019 için yağsız süt tozunda sabit fiyatlı alım tavanını sıfıra indirdi; müdahale alımı yalnız ihaleyle yapılır oldu.","en":"The Council sets the fixed-price ceiling for skimmed milk powder at zero for 2018 and 2019; intervention buying continues by tender only."}},{"yil":2019,"baslik":{"tr":"Haziran: stok boşaldı","en":"June: the stock is cleared"},"aciklama":{"tr":"2015–2017'de alınan 380.000 tonun son 162 tonu satıldı. Komisyona göre süt fiyatı 2016 yazında kilogram başına 26 sentti, Mayıs 2019'da 34 sent.","en":"The last 162 tonnes of the 380,000 tonnes bought in 2015–2017 are sold. According to the Commission, milk fetched 26 cents a kilogram in summer 2016 and 34 cents in May 2019."}},{"yil":2025,"baslik":{"tr":"ESK: 34,9 milyon kilogram","en":"ESK: 34.9 million kilograms"},"aciklama":{"tr":"Et ve Süt Kurumu yağsız süt tozu aldı: TEPGE'nin tahminine göre Türkiye üretiminin %38,3'ü. Toz beş e-ihaleyle, ihraç koşuluyla satıldı.","en":"The Meat and Milk Board buys skimmed milk powder: by TEPGE's estimate, 38.3% of Türkiye's output. The powder is sold in five e-tenders, on condition of export."}}]},"kunye_esk":{"tur":"kunye","baslik":{"tr":"Rakamlarla ESK 2025","en":"ESK in figures, 2025"},"kaynak":"Et ve Süt Kurumu · 2025 Faaliyet Raporu ve esk.gov.tr","not":{"tr":"Sermayenin tamamı devlete ait. Kurum 2018'den 2022'ye her yıl faaliyet zararı verdi; 2023'ten bu yana kârda.","en":"The entire capital belongs to the state. The institution made an operating loss every year from 2018 to 2022; it has been in profit since 2023."},"kalemler":[{"deger":14,"ondalik":0,"etiket":{"tr":"işyeri","en":"sites"},"alt":{"tr":"2025 sonu","en":"end of 2025"}},{"deger":1306,"ondalik":0,"etiket":{"tr":"baş/gün büyükbaş kesim","en":"cattle a day, slaughter capacity"},"alt":{"tr":"11 kombina","en":"11 plants"}},{"deger":16,"ondalik":0,"etiket":{"tr":"satış mağazası","en":"stores"},"alt":{"tr":"13 ilde","en":"in 13 provinces"}},{"deger":71842401682,"bolen":1000000000,"ondalik":1,"etiket":{"tr":"milyar lira net satış","en":"billion lira net sales"},"alt":{"tr":"2025","en":"2025"}},{"deger":8408483320,"bolen":1000000000,"ondalik":2,"etiket":{"tr":"milyar lira dönem net kârı","en":"billion lira net profit"},"alt":{"tr":"2025","en":"2025"}},{"deger":4385000000,"bolen":1000000000,"ondalik":3,"etiket":{"tr":"milyar lira kayıtlı sermaye","en":"billion lira registered capital"},"alt":{"tr":"2,785 milyarı ödenmiş","en":"2.785 billion paid in"}}]},"net_satislar":{"tur":"cizgi","bolen":1000000000,"ondalik":1,"baslik":{"tr":"Net satışlar 2023'ten bu yana katlandı","en":"Net sales have multiplied since 2023"},"birim":{"tr":"milyar lira · net satışlar, cari fiyatlarla","en":"billion lira · net sales, current prices"},"kaynak":"Et ve Süt Kurumu · Faaliyet Raporları 2009–2025, gelir tabloları","not":{"tr":"Cari lira; enflasyondan arındırılmamış. Net satışlar 2022'de 2,57 milyar, 2025'te 71,8 milyar lira. 2025 satışlarının 30,7 milyar lirası canlı sığır satışından.","en":"Current lira, not adjusted for inflation. Net sales were 2.57 billion lira in 2022 and 71.8 billion in 2025. Of 2025 sales, 30.7 billion lira came from selling live cattle."},"seriler":[{"ad":{"tr":"Net satışlar","en":"Net sales"},"rol":"vurgu","noktalar":{"liste":[{"yil":2009,"tl":219352678.12},{"yil":2010,"tl":481311191},{"yil":2011,"tl":492713767},{"yil":2012,"tl":531972537},{"yil":2013,"tl":545790954.59},{"yil":2014,"tl":604218361.96},{"yil":2015,"tl":859852454.42},{"yil":2016,"tl":2491843707.59},{"yil":2017,"tl":4372714481.89},{"yil":2018,"tl":3907385157.24},{"yil":2019,"tl":2027521444.17},{"yil":2020,"tl":2421566620.65},{"yil":2021,"tl":1776389519.77},{"yil":2022,"tl":2573495793.16},{"yil":2023,"tl":13418970221.91},{"yil":2024,"tl":55632931361},{"yil":2025,"tl":71842401682}],"x":"yil","y":"tl"}}]}}$dsr$::jsonb,
  array['Et ve Süt Kurumu', 'Et ve Balık Kurumu', 'besilik sığır', 'kırmızı et', 'çiğ süt', 'karkas', 'Bir Sürü Olsun', 'TÜKETBİR']::text[],
  null,
  null,
  null,
  'draft',
  '2026-12-09T21:00:00Z'::timestamptz,
  ('2026-12-09T21:00:00Z'::timestamptz + interval '14 days'),
  null
)
on conflict (slug) do update set
  name_tr      = excluded.name_tr,
  name_en      = excluded.name_en,
  iso3            = excluded.iso3,
  tur             = excluded.tur,
  kurulus_belgesi = excluded.kurulus_belgesi,
  edition         = excluded.edition,
  thesis_tr    = excluded.thesis_tr,
  thesis_en    = excluded.thesis_en,
  theme        = excluded.theme,
  data         = excluded.data,
  charts       = excluded.charts,
  anahtar_kelimeler = excluded.anahtar_kelimeler,
  cover_url    = excluded.cover_url,
  cover_credit = excluded.cover_credit,
  video_url    = excluded.video_url,
  -- DURUM GERİYE ALINMIYOR. Seed, dosya taslakken üretilmiş olabilir; o
  -- seed'i yayındaki bir dosya üzerinde yeniden koşmak dosyayı RAFTAN
  -- İNDİRİRDİ ve kimse görmezdi — çünkü göçün sonundaki "durum draft
  -- olmalı" sağlaması, draft'ı bu satır yazdığı için GEÇERDİ.
  --
  -- 12 Kasım 2026'da TİGEM devrinden hemen sonra fark edildi:
  -- 20261111090000 göçü hâlâ 'draft' taşıyor ve yeniden uygulansaydı
  -- (migration repair, sıfırlama, yeni ortam) kurum rafı sessizce boşalırdı.
  --
  -- Mantık hemen aşağıdaki pencere kuralıyla AYNI: seed'i yeniden koşmak
  -- metni günceller, YAYIN KARARINI değiştirmez. Yayına almak ve arşive
  -- atmak devir göçünün işi.
  status       = case
                   when country_dossiers.status in ('published', 'archived')
                        and excluded.status = 'draft'
                     then country_dossiers.status
                   else excluded.status
                 end,
  -- Pencere KASITLI olarak korunuyor. Yayındaki bir dosyanın metninde yazım
  -- hatası düzeltmek için seed'i yeniden çalıştırmak, 28 günlük sayacı
  -- sıfırlamamalı. Pencereyi bilerek kaydırmak istiyorsanız elle update.
  starts_at    = coalesce(country_dossiers.starts_at,    excluded.starts_at),
  ends_at      = coalesce(country_dossiers.ends_at,      excluded.ends_at),
  published_at = coalesce(country_dossiers.published_at, excluded.published_at),
  updated_at   = now();

delete from public.dossier_sections
 where dossier_id = (select id from public.country_dossiers where slug = 'esk');

insert into public.dossier_sections
  (dossier_id, ord, title_tr, title_en, body_tr, body_en, chart_keys, tur, gorsel)
select d.id, v.ord, v.title_tr, v.title_en, v.body_tr, v.body_en, v.chart_keys, v.tur, v.gorsel
from public.country_dossiers d
cross join (values
  (1::integer, $dsr$İki kapı$dsr$, $dsr$Two doors$dsr$, $dsr$Et ve Süt Kurumu'nun görevi, ana statüsünün beşinci maddesinde tek cümleye
sığıyor: gerektiğinde "et, süt ve balık fiyatlarındaki dengenin üretici ve
tüketici aleyhine bozulmasını önleyecek tedbirlerin" uygulanması. Bu
tedbirlerin işletmecilik gereklerinin dışında kalan ve kuruma ek mali yük
getiren kısmı, Cumhurbaşkanı kararlarıyla tarımsal destekleme bütçesinden
aktarılan kaynakla yürütülüyor.

Denge iki yönden bozulabiliyor; kurumun da iki kapısı var. Piyasada hayvan
ya da süt fazlası olduğunda kurum üreticiden alıyor: besicinin hayvanını,
bayramdan sonra elde kalan kurbanlığı, toza ve tereyağına dönüşmüş süt
fazlasını. Et arzı yetmediğinde öteki kapı açılıyor ve kurum yurt dışından
besilik dana, kesimlik sığır ve et getiriyor.

Hangi kapının açık olduğu yıldan yıla değişiyor. Faaliyet raporlarının alım
tablolarında dış alımın toplam alım tutarındaki payı 2017'de **%79,8**'di.
2019'da kurum yurt içinden **242.049** baş sığır aldı ve dış alımın payı
**%3,1**'e indi. 2023'ten bu yana kapı yeniden dışarıya açık: pay 2023'te
%85,1, 2024'te **%93,5**, 2025'te %85,0.

2025 iki kapının aynı anda nasıl çalıştığını gösteriyor. Kurum o yıl yurt
içinden **19.912** baş büyükbaş aldı; yurt dışından **425.751** baş besilik
ve **130.884** baş kesimlik sığır getirdi. Aynı yıl süt kapısından
**34,9 milyon** kilogram yağsız süt tozu girdi, yılın programının 17,5 katı.

Kapıların ardında 1952'den beri aynı kurum duruyor: önce Et ve Balık
Kurumu, 2013'ten bu yana Et ve Süt Kurumu.$dsr$, $dsr$The Meat and Milk Board's task fits into a single sentence in the fifth
article of its charter: where necessary, to apply "measures that will
prevent the balance in meat, milk and fish prices from being upset to the
detriment of producers and consumers". The part of these measures that falls
outside the demands of running a business and places an extra financial
burden on the institution is funded from the agricultural support budget,
transferred by Presidential Decision.

The balance can be upset from two directions, and the institution has two
doors. When the market has a surplus of animals or milk, the institution
buys from producers: the fattener's animal, the sacrificial animal left over
after the holiday, surplus milk turned into powder and butter. When the meat
supply falls short, the other door opens and the institution brings in
feeder calves, slaughter cattle and meat from abroad.

Which door is open changes from year to year. In the purchase tables of the
annual reports, imports made up **79.8%** of total purchases by value in
2017. In 2019 the institution bought **242,049** head of cattle at home, and
the share of imports fell to **3.1%**. Since 2023 the door has been open
outwards again: the share was 85.1% in 2023, **93.5%** in 2024 and 85.0% in
2025.

2025 shows how the two doors work at the same time. That year the
institution bought **19,912** head of cattle at home; from abroad it brought
in **425,751** head of feeder cattle and **130,884** head of slaughter
cattle. In the same year **34.9 million** kilograms of skimmed milk powder
came in through the milk door, 17.5 times the year's programme.

Behind the doors the same institution has stood since 1952: first as the
Meat and Fish Institution, and since 2013 as the Meat and Milk Board.$dsr$, array['dis_alimin_payi']::text[], 'anlati', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_liman_gemi_2024.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Uruguay'dan getirilen besilik danaların Mersin Taşucu Limanı'nda üreticilere teslimi, 24 Mart 2024.","alt_en":"Feeder calves brought from Uruguay being handed over to producers at Taşucu port, Mersin, 24 March 2024.","en_boy":1.5031}$dsr$::jsonb),
  (2, $dsr$1952: Milli Korunma'nın kurumu$dsr$, $dsr$1952: an institution of the National Protection Law$dsr$, $dsr$Kurumun dayanağı, 18 Ocak 1940'ta kabul edilen 3780 sayılı **Milli Korunma
Kanunu**. Kanun, ilk maddesinde amacını "fevkalade hallerde Devletin
bünyesini İktisat ve Milli müdafaa bakımından takviye" olarak koyuyordu.
Altıncı maddesinin beşinci fıkrası hükümete, "Halk ve Milli Müdafaa
ihtiyaçlarını temine matuf bilümum ticari ve sınai muameleleri ifa etmek"
üzere tüzel kişiliği olan kuruluşlar açma yetkisi veriyordu.

Et ve Balık Kurumu bu fıkrayla kuruldu. Kurumun kendi tarihçesine göre
kanunun altıncı maddesi uyarınca, 28 Ağustos 1952 tarihli Bakanlar Kurulu
Kararıyla onaylanan Koordinasyon Kurulu kararı üzerine, 1 Ekim 1952'de
Ticaret Bakanlığına bağlı ve **40 milyon** lira sermayeli bir iktisadi
devlet kuruluşu olarak kuruldu.

Tarihçe kuruluşu dönemin koşullarıyla açıklıyor: özel sektörün gelişmediği,
sermaye birikiminin olmadığı, yetişmiş eleman sıkıntısının yaşandığı bir
dönemde devlet, hayvancılık ve et sektöründe de iktisadi kuruluşlar açarak
öncülük etti. Et ve Balık Kurumu, Süt Endüstrisi Kurumu ve Yem Sanayi aynı
anlayışın kuruluşlarıydı. Kurum veteriner hekim kontrolünde hayvan alıp
kesen kombinalarıyla hayvanı ticari bir emtiaya, eti bir sanayiye
dönüştürdü.

Kurum 1 Ocak 1953'te faaliyete geçti. İlk genel müdürü E. Celal Barlas'ın
görevi 19 Aralık 1952'de başlamıştı. İlk kombina 1953'te Erzurum'da açıldı;
1955'te Ankara, 1956'da Konya ve İstanbul Zeytinburnu onu izledi. Sonraki
yıllarda açılanlarla et kombinalarının sayısı **29**'a ulaştı; kuruma iki
tavuk kombinası, iki et işleme ünitesi, bir balık mamulleri fabrikası ve
bir soğuk hava deposu da eklendi.

Kurum o yılları kendi ölçüsüyle, karkas ağırlığıyla anlatıyor. 2009
faaliyet raporuna göre kurulduğu yıllarda büyükbaş hayvanlarda karkas
ortalaması **80** kilogramdı ve besicilik yalnız yaz aylarında, yaylaya
dayalı yapılıyordu. Rapor, kurumun uyguladığı politikalarla besiciliğin
yılın 12 ayına yayıldığını ve büyükbaş karkas ortalamasının **200**
kilogramın üzerine çıktığını yazıyor.$dsr$, $dsr$The institution rests on the **National Protection Law**, Law No. 3780,
adopted on 18 January 1940. In its first article the law set out its aim as
"strengthening the structure of the State economically and in terms of
national defence in extraordinary circumstances". The fifth paragraph of its
sixth article gave the government the power to set up bodies with legal
personality to "carry out all commercial and industrial transactions aimed
at meeting the needs of the people and of national defence".

The Meat and Fish Institution was founded under that paragraph. According to
the institution's own history, under the sixth article of the law and
following a Coordination Council decision approved by a Council of Ministers
Decree of 28 August 1952, it was founded on 1 October 1952 as a state
economic enterprise attached to the Ministry of Commerce, with a capital of
**40 million** lira.

The history explains the founding by the conditions of the time: in a period
when the private sector was undeveloped, capital had not accumulated and
trained staff were scarce, the state took the lead by setting up economic
enterprises in livestock and meat as well. The Meat and Fish Institution,
the Dairy Industry Institution and Feed Industry were products of the same
approach. With plants that bought and slaughtered animals under veterinary
control, the institution turned the animal into a traded commodity and meat
into an industry.

The institution began operating on 1 January 1953. Its first director
general, E. Celal Barlas, took office on 19 December 1952. The first plant
opened in Erzurum in 1953, followed by Ankara in 1955 and by Konya and
Zeytinburnu in İstanbul in 1956. With those opened in later years the number
of meat plants reached **29**; the institution also gained two poultry
plants, two meat processing units, a fish products factory and a cold store.

The institution tells the story of those years in its own measure: carcass
weight. According to the 2009 annual report, the average cattle carcass
weighed **80** kilograms in its founding years, and fattening was done only
in the summer months, on the highland pastures. The report writes that the
institution's policies spread fattening across all 12 months of the year and
lifted the average cattle carcass above **200** kilograms.$dsr$, '{}'::text[], 'belge', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_diyarbakir_kombina.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Diyarbakır Et Kombinası.","alt_en":"The Diyarbakır meat plant.","en_boy":1.5063}$dsr$::jsonb),
  (3, $dsr$On üç yıl satış listesinde$dsr$, $dsr$Thirteen years on the sale list$dsr$, $dsr$20 Mayıs 1992'de Bakanlar Kurulu kurumu özelleştirilecek kuruluşlar
arasına aldı. Yüksek Planlama Kurulu'nun 22 Ocak 1993 tarihli kararıyla
kurum, "Et ve Balık Ürünleri AŞ" adını taşıyan bir şirkete dönüştü.

18 Mayıs 1994'te Mardin Kızıltepe'deki kombina Jandarma Genel
Komutanlığına devredildi. Satışlar 1995'te başladı. 23 Nisan 1995'te
Afyon, Ağrı, Bayburt, Bursa, Elazığ, Kars, Kastamonu, Malatya, Suluova,
Şanlıurfa ve Tatvan kombinaları aynı gün satıldı. Yüksekova Et Kombinası
1997'de Jandarma Genel Komutanlığına geçti. Şirket 1997'de Yem Sanayi AŞ ve
Süt Endüstrisi AŞ ile, 1999'da TESTAŞ ve ÇİTOSAN ile birleşti. 2000'de
Burdur, Eskişehir, Gaziantep ve Sivas kombinaları satıldı. Fatsa'daki balık
mamulleri işletmesi 2001'de, 19 Mayıs Üniversitesi'ne tahsis edilmek üzere
bedelsiz olarak Hazine'ye devredildi. 2003'te Haydarpaşa ve Zeytinburnu
kombinaları kapatıldı. 2004'te Samsun soğuk deposu ile Manisa et ve tavuk
kombinası satıldı; Konya ve Kayseri kombinaları belediyelere devredildi.

Kurum **13** yıl özelleştirme kapsamında kaldı.

Özelleştirme Yüksek Kurulu 26 Ağustos 2005'te kurumu özelleştirme kapsam ve
programından çıkardı ve eski statüsüne iade etti. Kurumun 2025 faaliyet
raporu kararın amacını, kurumun "AB normlarına uygun olarak hayvancılık
sektöründe düzenleyici ve destekleyici bir rol üstlenmesi" olarak yazıyor.
Kurum elinde kalan kombinalarla geri döndü ve 6 Ekim 2005'te Tarım ve
Köyişleri Bakanlığı ile ilişkilendirildi. Aynı ifade 2014'te ana statünün
ilk maddesine girdi.$dsr$, $dsr$On 20 May 1992 the Council of Ministers placed the institution among the
bodies to be privatised. By a High Planning Council decision of 22 January
1993 the institution was converted into a company named "Et ve Balık
Ürünleri AŞ" (Meat and Fish Products Inc.).

On 18 May 1994 the plant at Kızıltepe in Mardin was transferred to the
Gendarmerie General Command. Sales began in 1995. On 23 April 1995 the Afyon,
Ağrı, Bayburt, Bursa, Elazığ, Kars, Kastamonu, Malatya, Suluova, Şanlıurfa
and Tatvan plants were sold on the same day. The Yüksekova Meat Plant passed
to the Gendarmerie General Command in 1997. The company merged with Yem
Sanayi AŞ and Süt Endüstrisi AŞ in 1997, and with TESTAŞ and ÇİTOSAN in 1999.
In 2000 the Burdur, Eskişehir, Gaziantep and Sivas plants were sold. The fish
products plant in Fatsa was transferred free of charge to the Treasury in
2001, to be allocated to Ondokuz Mayıs University. In 2003 the Haydarpaşa and
Zeytinburnu plants were closed. In 2004 the Samsun cold store and the Manisa
meat and poultry plant were sold; the Konya and Kayseri plants were handed
over to the municipalities.

The institution remained within the scope of privatisation for **13** years.

On 26 August 2005 the Privatisation High Council removed the institution
from the privatisation scope and programme and restored its former status.
The institution's 2025 annual report gives the aim of the decision as the
institution "assuming a regulatory and supportive role in the livestock
sector in line with EU norms". The institution came back with the plants
still in its hands, and on 6 October 2005 it was attached to the Ministry of
Agriculture and Rural Affairs. The same wording entered the first article of
the charter in 2014.$dsr$, '{}'::text[], 'belge', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_adana_kombina.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Adana Et Kombinası.","alt_en":"The Adana meat plant.","en_boy":1.5635}$dsr$::jsonb),
  (4, $dsr$Balık gitti, süt geldi$dsr$, $dsr$The fish went, the milk came$dsr$, $dsr$Kurum adındaki balığı 2013'te bıraktı. 27 Nisan 2013'te yayımlanan Bakanlar
Kurulu Kararıyla (2013/4553) adı **Et ve Süt Kurumu Genel Müdürlüğü** oldu;
faaliyet raporunun ifadesiyle "faaliyet konularına süt ilave edilmiştir".
Yeni ana statü 25 Eylül 2014'te yayımlandı.

Ad değişse de balık görev listesinden çıkmadı. Ana statünün beşinci
maddesi kurumun temel amacını bugün de "hayvansal ürünler, et, süt ve balık
piyasasında" faaliyette bulunmak olarak tanımlıyor.

Geri dönen kurum yeniden büyüdü. Ağrı Et Kombinası 2006'da Ağrı İl Özel
İdaresinden devralındı ve yenilenerek açıldı. Yozgat Belediyesinden
devralınan tesisin et bölümü 2011'de Yozgat Et Kombinası oldu. Denizli
Belediyesinden 2011'de devralınan mezbahanenin yerine yapılan kombina 2014'te,
Erzincan İl Özel İdaresinden 2012'de devralınan alanda kurulan tavuk
kombinası 2016'da açıldı. Sivas İl Özel İdaresinden devralınan kombina
2017'de faaliyete geçti. Erzurum'da 2010'da Büyükşehir Belediyesiyle
yapılan arsa takasıyla belediyenin yaptırdığı yeni kombina da 2017'de
hizmete girdi. İstanbul Et İşletmesi açıldı; Van'da, 2011 depreminde hasar
gören kombinanın yerine şehir dışında yenisi yapıldı. Yozgat'taki süt
işletmesi Ocak 2022'de üretime başladı, Karadeniz'de Trabzon kombinası
faaliyete geçti. Yozgat'taki iki işyeri 20 Ağustos 2024'te Yozgat Et ve Süt
Kombinası adıyla birleşti.

2025 sonunda kurumun **14** işyeri var: on bir et kombinası, İstanbul Et
İşletmesi, Yozgat Et ve Süt Kombinası ve Erzincan Tavuk Kombinası. Et
kombinalarından Sakarya'nınki, 26 Aralık 2025 tarihli makam onayıyla deprem
riski nedeniyle faaliyetine ara verdi. Kombinaların günlük büyükbaş kesim
kapasitesi toplam **1.306** baş; en büyükleri Adana, Diyarbakır ve
Erzurum, günde 200'er baş.$dsr$, $dsr$The institution dropped the fish from its name in 2013. By a Council of
Ministers Decree (2013/4553) published on 27 April 2013 its name became the
**General Directorate of the Meat and Milk Board**; in the annual report's
words, "milk has been added to its fields of activity". The new charter was
published on 25 September 2014.

Although the name changed, fish did not leave the list of duties. The fifth
article of the charter still defines the institution's basic aim as
operating "in the market for animal products, meat, milk and fish".

The returning institution grew again. The Ağrı Meat Plant was taken over
from the Ağrı Special Provincial Administration in 2006 and reopened after
renovation. The meat section of the facility taken over from Yozgat
Municipality became the Yozgat Meat Plant in 2011. The plant built in place
of the slaughterhouse taken over from Denizli Municipality in 2011 opened in
2014, and the poultry plant set up on land taken over from the Erzincan
Special Provincial Administration in 2012 opened in 2016. The plant taken
over from the Sivas Special Provincial Administration began operating in
2017. In Erzurum, the new plant built by the Metropolitan Municipality under
a 2010 land swap also entered service in 2017. The İstanbul Meat Operations
Directorate opened; in Van, a new plant was built outside the city to
replace the one damaged in the 2011 earthquake. The dairy in Yozgat began
production in January 2022, and the Trabzon plant began operating on the
Black Sea coast. On 20 August 2024 the two sites in Yozgat merged under the
name Yozgat Meat and Milk Plant.

At the end of 2025 the institution has **14** sites: eleven meat plants, the
İstanbul Meat Operations Directorate, the Yozgat Meat and Milk Plant and the
Erzincan Poultry Plant. Among the meat plants, the one in Sakarya suspended
operations because of earthquake risk, under an approval dated 26 December
2025. The plants' combined daily slaughter capacity for cattle is **1,306**
head; the largest are Adana, Diyarbakır and Erzurum, at 200 head a day each.$dsr$, array['kesim_kapasitesi']::text[], 'veri', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_sut_urunleri_balgat_2025.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Et ve Süt Kurumu reyonlarının Türk Tarım A.Ş. Balgat Şubesinde hizmete açılması, Ankara, 28 Şubat 2025.","alt_en":"Meat and Milk Board counters opening at the Türk Tarım A.Ş. Balgat branch, Ankara, 28 February 2025.","en_boy":1.511}$dsr$::jsonb),
  (5, $dsr$Birinci kapı: çiftçinin hayvanı$dsr$, $dsr$The first door: the farmer's animal$dsr$, $dsr$Kurumun birinci kapısı üreticiye açılıyor. Kombinalar besicinin hayvanını
kurumun belirlediği fiyattan satın alıyor. 2025 faaliyet raporu fiyatın
nasıl belirlendiğini şöyle anlatıyor: "ESK besicileri korumak ve
hayvancılığın sürdürülebilirliğine katkı sağlamak amacıyla üretim
maliyetlerini göz önünde bulundurarak hayvan alım fiyatlarını
güncellemektedir." 2023 raporuna göre yetiştiriciye alım fiyatının yanında
verimlilik ve yol primi de ödeniyor.

Bu kapının bir yolu da sözleşmeli besicilik. Kökü 2006'da Doğu ve Güneydoğu
Anadolu'da başlayan TAR-ET projesine uzanıyor. **28** ilde uygulanan projeyi
Tarım Kredi Kooperatifleri Birliği, Ziraat Bankası ve Et ve Balık Kurumu
birlikte yürüttü. ESK 2011'de büyükbaş alımlarında sözleşmeli besiciliği
uygulamaya koydu; 2018 faaliyet raporu bunu "besicilerimize pazar ve fiyat
garantisi sunarak" yapılan bir iş olarak tanımlıyor. 2015'te küçükbaş da
modele katıldı. 2022'de "Sözleşmeli Besiciliğin Desteklenmesine İlişkin
Cumhurbaşkanı Kararı" yayımlandı ve Sözleşmeli Besicilik Projesi hayata
geçti; 2025'te bu kapsamda üreticilerle **9** yeni sözleşme imzalandı. Ana
statü sözleşmeli besicinin bir hakkını da tanımlıyor: hayvanın kesimi
sözleşme tarihinden öne ya da geriye alınırsa besiciye "erken/geç kesim
kademeli fiyat" adıyla ilave bedel ödeniyor.

Kapıdan geçen hayvan sayısı yıldan yıla çok değişiyor. 2018'de yerli
alımlarda **157.096** baş sığır alan kurum, 2019'da **242.049** baş aldı;
artış **%54**. 2019 faaliyet raporu aynı yıl ithal canlı hayvan alımı
yapılmadığını da kaydediyor. Sonraki yıllarda sayı küçüldü: 2022'de
**44.902**, 2024'te **16.309**, 2025'te **19.912** baş. Kurum 2025'te ayrıca
**7.146** baş küçükbaş ve **4.728.998** tavuk aldı.

2025 programı kurumun yurt içinden **29,9 milyon** kilogram büyükbaş gövde
eti almasını öngörüyordu. Yıl sonunda gerçekleşme **%17,3**'te kaldı.$dsr$, $dsr$The institution's first door opens onto producers. The plants buy the
fattener's animal at a price set by the institution. The 2025 annual report
describes how the price is set: "To protect fatteners and contribute to the
sustainability of livestock farming, ESK updates its animal purchase prices
taking production costs into account." According to the 2023 report,
breeders are paid a productivity premium and a transport premium on top of
the purchase price.

One path through this door is contract fattening. Its roots go back to the
TAR-ET project, launched in 2006 in Eastern and South-eastern Anatolia. The
project, run in **28** provinces, was carried out jointly by the Central
Union of Agricultural Credit Cooperatives, Ziraat Bankası and the Meat and
Fish Institution. ESK introduced contract fattening into its cattle purchases
in 2011; the 2018 annual report describes it as work done "by offering our
fatteners a market and price guarantee". Sheep and goats joined the model in
2015. In 2022 the "Presidential Decision on Supporting Contract Fattening"
was published and the Contract Fattening Project was launched; in 2025
**9** new contracts were signed with producers under it. The charter also
recognises one right of the contract fattener: if the animal's slaughter is
brought forward or put back from the contract date, the fattener is paid an
additional sum called the "early/late slaughter graduated price".

The number of animals passing through this door varies greatly from year to
year. The institution, which bought **157,096** head of cattle in domestic
purchases in 2018, bought **242,049** head in 2019, an increase of **54%**.
The 2019 annual report also records that no imported live animals were
bought that year. In the following years the number shrank: **44,902** in
2022, **16,309** in 2024 and **19,912** head in 2025. In 2025 the
institution also bought **7,146** sheep and goats and **4,728,998** chickens.

The 2025 programme envisaged the institution buying **29.9 million**
kilograms of cattle carcass meat at home. By the end of the year the outturn
stood at **17.3%**.$dsr$, array['yerli_alim']::text[], 'veri', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_deprem_alim_2023.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Depremden etkilenen üreticilerin hayvanlarının Et ve Süt Kurumunca yerinden alınması, 13 Şubat 2023.","alt_en":"The Meat and Milk Board collecting animals from earthquake-affected producers on site, 13 February 2023.","en_boy":1.3333}$dsr$::jsonb),
  (6, $dsr$Bayramdan sonra kalan kurbanlık$dsr$, $dsr$The sacrificial animals left after the holiday$dsr$, $dsr$ESK 28 Mayıs 2026'da bir duyuru yayımladı: Kurban Bayramı'nda kurban
pazarlarına getirilip satılamayan, elde kalan kurbanlık hayvanları kurumun
kombinaları 28 Mayıs–7 Haziran arasında satın alacaktı.

Duyuru üreticiden belge istiyordu: il ve ilçe tarım ve orman
müdürlüklerinin kurban satışı için verdiği sevk raporları, kurban pazarının
giriş, kira ve nakliye faturaları. Kayıtlar TÜRKVET sisteminde sınandıktan
sonra hayvanlar, kurumun Hayvan Alım Kriterleri ve Uygulama Esasları
Talimatları'na göre alınacaktı. Üreticiye bir kolaylık da tanındı:
hayvanlar bulundukları yere en yakın kesimhanede kesilecekti.

Fiyat iki parçadan oluşuyordu: cari fiyat ve kurban primi. Tosunda cari
fiyat karkas kilogramı başına **331** lira, prim **269** lira; kurbanlık
fiyatı **600** lira. Primin fiyattaki payı tosunda **%44,8**, düvede **%40**,
inekte **%34,5**. Kuyruksuz kuzu da **600** liradan alınacaktı; kuyruklu
kuzunun fiyatı **480**, keçininki **200** lira. Kurum fiyatların yaşa,
cinsiyete, randımana ve karkas ağırlığına göre değişebileceğini de duyurdu.

Kurumun kurbanla bir bağı daha var: Türk Kızılay'ın vekâletle kurban
kampanyası. Faaliyet raporlarına göre ESK, Kızılay adına 2020'de **6.925**,
2021'de **7.500**, 2022'de **5.000**, 2023'te **1.800**, 2024'te **2.000**
kurbanlık büyükbaş aldı. 2022 raporu iki kurum arasındaki protokolün
kurbanlık temini, kesimi ve konserve üretimini kapsadığını yazıyor; o yıl
Kızılay adına **712.388** kilogram konserve ve **20.000** kilogram et suyu
üretildi.$dsr$, $dsr$On 28 May 2026 ESK published an announcement: the institution's plants would
buy, between 28 May and 7 June, sacrificial animals that had been brought to
the markets for Eid al-Adha (Kurban Bayramı) but remained unsold.

The announcement asked producers for documents: the dispatch reports issued
for sacrificial sales by the provincial and district directorates of
agriculture and forestry, and the entry, rent and transport invoices from
the sacrificial animal market. Once the records had been checked in the
TÜRKVET system, the animals would be bought under the institution's Animal
Purchase Criteria and Implementation Principles Instructions. Producers were
also given one convenience: the animals would be slaughtered at the
slaughterhouse nearest to where they were.

The price had two parts: the current price and a sacrifice premium. For a
young bull the current price was **331** lira per kilogram of carcass and the
premium **269** lira; the sacrificial price was **600** lira. The premium's
share of the price was **44.8%** for young bulls, **40%** for heifers and
**34.5%** for cows. Thin-tailed lambs would also be bought at **600** lira;
the price for fat-tailed lambs was **480** lira, and for goats **200** lira.
The institution also announced that prices could vary with age, sex,
dressing percentage and carcass weight.

The institution has another link to the sacrifice: the Turkish Red
Crescent's proxy sacrifice campaign. According to the annual reports, ESK
bought **6,925** sacrificial cattle on behalf of the Red Crescent in 2020,
**7,500** in 2021, **5,000** in 2022, **1,800** in 2023 and **2,000** in
2024. The 2022 report writes that the protocol between the two institutions
covered the supply of sacrificial animals, their slaughter and the
production of canned meat; that year **712,388** kilograms of canned meat
and **20,000** kilograms of broth were produced on behalf of the Red
Crescent.$dsr$, array['kurban_primi']::text[], 'anlati', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_kurban_mesaisi_2022.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Et ve Süt Kurumunda Kurban Bayramı mesaisi: Türk Kızılay'a vekâletle bağışlanan kurbanlıkların kesimi, Temmuz 2022.","alt_en":"The Kurban Bayramı shift at the Meat and Milk Board: slaughter of animals donated by proxy to the Turkish Red Crescent, July 2022.","en_boy":1.3333}$dsr$::jsonb),
  (7, $dsr$Süt fazlası toza döner$dsr$, $dsr$Surplus milk turns to powder$dsr$, $dsr$Kurum süt piyasasına 24 Mart 2016'da girdi. 2018 faaliyet raporuna göre
ESK o gün, kuruluşundan bu yana ilk kez, süt piyasasına müdahale alımı başlattı.
Amaç iki yönlüydü: süt arzındaki fazlalığın düşürdüğü fiyatları düzenlemek
ve damızlık sığırların kesime gönderilmesini önlemek. Ölçü Ulusal Süt
Konseyi'nin belirlediği referans fiyat; kurum süt fiyatlarının bu fiyatın
altına inmesini engellemeyi amaçlıyor.

Müdahale çiğ süt alarak değil, yağsız süt tozu alarak yapılıyor. Kurum süt
üreticisi birlik ve kooperatiflerle sözleşme imzalıyor; şart, birliğin
üreticiye Ulusal Süt Konseyi'nin ilan ettiği referans çiğ süt fiyatını
uygulaması. 2025 raporu işleyişi şöyle anlatıyor: birlik ve kooperatifler
çiğ sütü yağsız süt tozuna, kremaya ve tereyağına işlenmek üzere gönderiyor;
üretilen ürünleri kurum muayene ve kabulden sonra satın alıyor.

Alınan toz miktarı yıldan yıla büyük oynuyor. 2017'de **48,5 milyon**
kilogram yağsız süt tozu alındı; kurum o yıl tozun **26,6 milyon**
kilogramını yurt içinde, **18,8 milyon** kilogramını yurt dışında sattı.
2020'de süt regülasyonu için talimat verilmedi ve alım yapılmadı. 2022'de de
alım olmadı; o yılın raporu gerekçeyi süt piyasalarında "regülasyon
ihtiyacı oluşmadığı" diye yazıyor.

2025 farklı bir yıl oldu. 22 Şubat 2025'te Resmî Gazete'de yayımlanan Çiğ
Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği de süt
piyasalarını düzenleme görevini ESK'ye verdi. Bakanlığın talimatıyla
belirlenen kota ve sürelerle birlik ve kooperatiflerle sözleşmeler
imzalandı. Kurum yıl içinde **34,9 milyon** kilogram yağsız süt tozu, 3,7
milyon kilogram krema ve 4,4 milyon kilogram tereyağı satın aldı. Tozun
**22,0 milyon** kilogramını Sincan, 8,6 milyon kilogramını Denizli, 4,3
milyon kilogramını Sakarya kombinası aldı. Programda yağsız süt tozu için 2
milyon kilogram öngörülmüştü; gerçekleşen bunun **17,5** katı.

Kurumun 2025 raporu düzenlemenin amacını tek cümleyle özetliyor: "Arz-talep
dengesinin bozulduğu dönemlerde uygulanan süt regülasyonu kapsamında
üreticilere alım garantisi sunulmakta; bu sayede damızlık hayvan varlığının
korunması ve üretim kapasitesinin devamlılığı sağlanmaktadır."$dsr$, $dsr$The institution entered the milk market on 24 March 2016. According to the
2018 annual report, on that date ESK launched intervention buying in the
milk market for the first time in its history. The aim was twofold: to
regulate prices driven down by surplus milk supply, and to stop breeding
cattle being sent to slaughter. The yardstick is the reference price set by
the National Dairy Council; the institution aims to keep milk prices from
falling below it.

The intervention is carried out not by buying raw milk but by buying skimmed
milk powder. The institution signs contracts with producer unions and
cooperatives; the condition is that the union pays producers the reference
raw milk price announced by the National Dairy Council. The 2025 report
describes how it works: the unions and cooperatives send raw milk to be
processed into skimmed milk powder, cream and butter; the institution buys
the resulting products after inspection and acceptance.

The amount of powder bought swings widely from year to year. In 2017
**48.5 million** kilograms of skimmed milk powder were bought; that year the
institution sold **26.6 million** kilograms of the powder at home and
**18.8 million** kilograms abroad. In 2020 no instruction was given for milk
regulation and nothing was bought. There were no purchases in 2022 either;
that year's report gives the reason as there being "no need for regulation"
in the milk markets.

2025 was a different year. The Implementing Communiqué on Raw Milk Support
and the Regulation of the Milk Market, published in the Official Gazette on
22 February 2025, also gave ESK the task of regulating the milk markets.
Contracts were signed with unions and cooperatives for quotas and periods
set by the Ministry's instruction. During the year the institution bought
**34.9 million** kilograms of skimmed milk powder, 3.7 million kilograms of
cream and 4.4 million kilograms of butter. Of the powder, **22.0 million**
kilograms were taken in by the Sincan plant, 8.6 million kilograms by
Denizli and 4.3 million kilograms by Sakarya. The programme had envisaged 2
million kilograms of skimmed milk powder; the outturn was **17.5** times
that.

The institution's 2025 report sums up the aim of the regulation in a single
sentence: "Under the milk regulation applied in periods when the
supply-demand balance is upset, producers are offered a purchase guarantee;
in this way the stock of breeding animals is protected and the continuity of
production capacity is ensured."$dsr$, array['sut_tozu_alimi']::text[], 'veri', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_tereyagi_2021.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Et ve Süt Kurumu markalı tereyağının satışa çıkması, 18 Ekim 2021.","alt_en":"Meat and Milk Board-branded butter going on sale, 18 October 2021.","en_boy":1.5484}$dsr$::jsonb),
  (8, $dsr$Yozgat'ta kurumun süt fabrikası$dsr$, $dsr$The institution's dairy in Yozgat$dsr$, $dsr$Kurumun sütle işi Yozgat'ta bir fabrikaya dönüştü. Yozgat Belediyesinden
devralınan Yozgat Entegre Et ve Süt İşleme Tesisi'nin et bölümü 2011'de
Yozgat Et Kombinası olarak açılmıştı. Süt işletmesinin yapımına 2018'de
başlandı. İşletme 19 Ocak 2022'de süt ürünleri üretmeye ve serbest ya da
sözleşmeli olarak çiğ süt almaya başladı.

İlk ürün 1 kilogramlık tereyağıydı. Onu sırasıyla 1 kilogramlık kaşar
peyniri, 500 gramlık lor peyniri, 1 kilogramlık beyaz peynir ve 2
kilogramlık tost peyniri izledi. Bugün işletmede kaşar peyniri, beyaz
peynir, tereyağı, lor peyniri ve pastörize krema üretiliyor. Kurum tesisin
bölge hayvancılığına, üretici birlik ve kooperatiflerin sütçülüğüne, yöre
ekonomisine ve istihdama katkı sağladığını yazıyor.

İşletmenin aldığı çiğ süt her yıl arttı: 2022'de **1.913.643** litre,
2023'te **7.886.397**, 2024'te **10.989.273** litre. 2025'te alım %3,81
artarak **11.408.751** litreye ulaştı; süt **13** farklı tedarikçiden
alındı.$dsr$, $dsr$The institution's work with milk turned into a factory in Yozgat. The meat
section of the Yozgat Integrated Meat and Milk Processing Facility, taken
over from Yozgat Municipality, had opened in 2011 as the Yozgat Meat Plant.
Construction of the dairy began in 2018. On 19 January 2022 the dairy began
making milk products and buying raw milk, on the open market or under
contract.

The first product was 1-kilogram butter. It was followed, in order, by
1-kilogram kashar cheese, 500-gram lor cheese, 1-kilogram white cheese and
2-kilogram toast cheese. Today the dairy produces kashar cheese, white
cheese, butter, lor cheese and pasteurised cream. The institution writes
that the facility contributes to livestock farming in the region, to the
dairying of producer unions and cooperatives, to the local economy and to
employment.

The raw milk the dairy buys has risen every year: **1,913,643** litres in
2022, **7,886,397** in 2023 and **10,989,273** litres in 2024. In 2025
purchases rose by 3.81% to **11,408,751** litres; the milk came from **13**
different suppliers.$dsr$, '{}'::text[], 'anlati', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_yozgat_kombina.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Yozgat Et ve Süt Kombinası.","alt_en":"The Yozgat meat and dairy plant.","en_boy":1.3333}$dsr$::jsonb),
  (9, $dsr$İkinci kapı: ithalat$dsr$, $dsr$The second door: imports$dsr$, $dsr$Kurumun ikinci kapısı dışarıya açılıyor. 2025 faaliyet raporu ithalatın
gerekçesini şöyle kuruyor: "Kırmızı et piyasalarında dönemsel olarak
yaşanan arz-talep dengesizliği nedeniyle fiyat dalgalanmaları hem üreticiyi
hem de tüketiciyi olumsuz etkilemektedir." Et ithalatının amacı aynı
raporda "kırmızı et arz açığını gidermek ve spekülatif fiyat hareketliliğinin
önüne geçmek" olarak yazılı.

2025'te bu kapıdan dört kalem geçti. "Besilik Sığır Uygulama Talimatı"
kapsamında besici ve üreticilere verilmek üzere **425.751** baş besilik
sığır, Güney Amerika ülkelerinden **130.884** baş canlı kesimlik sığır ithal
edildi. Avrupa ülkeleri ve Ukrayna'dan **7.144** ton kemiksiz ve **49.978**
ton çeyrek karkas taze ya da soğutulmuş sığır eti geldi. Dördüncü kalem damızlık: kurum TİGEM'e
teslim edilmek üzere **20.772** baş damızlık sığır ithal etti.

Bu hacim kurumun hesaplarında da görülüyor. 2025'te ESK'nin hammadde ve
malzeme alımlarının **%85**'i dış alımdı: **50,0 milyar** liralık dış alıma
karşılık iç alım 8,8 milyar lira. İthal canlı besilik alımı programın
**%112**'sine ulaştı; yurt içinden büyükbaş gövde eti alımında bu oran
**%17,3**'tü.

İthalat kurumun tarihinde yeni değil. Kurum 2010'da **129.142** baş kasaplık
büyükbaş ithal etmişti. 2017'de **505.446** baş besilik ve **90.726** baş
kesimlik sığırın yanında **193.794** baş koyun ve kuzu ithal edildi;
hayvanlar Kapıkule Gümrük Müdürlüğü ile Bandırma, Derince, İskenderun,
Mersin, Samsun, Tekirdağ ve Trabzon limanlarında ve kurumun kombinalarında
kabul edildi. 2019'dan 2022'ye kurum hiç ithal canlı hayvan almadı.

Kurumun 2025 raporu bu kapının geleceğini de yazıyor: canlı hayvan
varlığını ve üretimini artırmaya yönelik orta ve uzun vadeli politikalarla
"canlı hayvan stoku güçlendirilecek ve ithalat kademeli olarak
sonlandırılacaktır".$dsr$, $dsr$The institution's second door opens outwards. The 2025 annual report makes
the case for imports as follows: "Price fluctuations caused by periodic
supply-demand imbalances in the red meat markets affect both producers and
consumers adversely." The same report gives the aim of meat imports as
"closing the red meat supply gap and preventing speculative price
movements".

In 2025 four items passed through this door. Under the "Feeder Cattle
Implementation Instruction", **425,751** head of feeder cattle were imported
to be given to fatteners and producers, along with **130,884** head of live
slaughter cattle from South American countries. From European countries and
Ukraine came **7,144** tonnes of boneless and **49,978** tonnes of
quarter-carcass fresh or chilled beef. The fourth item was breeding cattle: the institution imported
**20,772** head for delivery to TİGEM.

This volume shows in the institution's accounts too. In 2025 **85%** of
ESK's purchases of raw materials and supplies were imports: **50.0 billion**
lira of imports against 8.8 billion lira of domestic purchases. Purchases of
imported live feeder cattle reached **112%** of the programme; for domestic
purchases of cattle carcass meat the figure was **17.3%**.

Imports are not new in the institution's history. In 2010 it imported
**129,142** head of slaughter cattle. In 2017, alongside **505,446** head of
feeder cattle and **90,726** head of slaughter cattle, **193,794** sheep and
lambs were imported; the animals were received at the Kapıkule Customs
Directorate, at the ports of Bandırma, Derince, İskenderun, Mersin, Samsun,
Tekirdağ and Trabzon, and at the institution's plants. From 2019 to 2022 the
institution bought no imported live animals at all.

The institution's 2025 report also writes about the future of this door:
through medium- and long-term policies aimed at increasing the live animal
stock and production, "the live animal stock will be strengthened and
imports will be phased out".$dsr$, array['ithalat_2025']::text[], 'veri', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_mersin_liman_2017.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Güney Amerika'dan getirilen besilik hayvanların Mersin Uluslararası Limanı'nda üreticilere teslimi, 4 Haziran 2017.","alt_en":"Feeder cattle brought from South America being handed over to producers at Mersin International Port, 4 June 2017.","en_boy":1.7778}$dsr$::jsonb),
  (10, $dsr$2024: ithalat kurumun eline geçti$dsr$, $dsr$2024: imports pass into the institution's hands$dsr$, $dsr$Besilik dana ithalatı 2024'te tek bir kurumun işi oldu. ESK'nin 2024
faaliyet raporu kararı ve gerekçesini şöyle kaydediyor: "Planlı üretimin sağlanması ve spekülatif
hareketlerin önüne geçilmesi amacıyla 2024 yılı besilik hayvan ithalatı
yetkisi Bakanlığımız tarafından Et ve Süt Kurumuna verilmiştir."

Aynı rapora göre kurum o yıl **11.131** farklı üreticiye yaklaşık **545 bin
baş** besilik hayvan tedarik etti. Yanında Güney Amerika ve Avrupa'dan
**70.562** baş kesimlik hayvan, **10.740 ton** kemiksiz ve **66.081 ton**
çeyrek karkas sığır eti ithal etti.

2027'nin kuralını Tarım ve Orman Bakanlığı Hayvancılık Genel Müdürlüğü
(HAYGEM) yazdı. Talimatın dördüncü maddesi işbölümünü açıkça koyuyor:
besilik erkek sığırların fiilî ithalatını ESK yapıyor ve ithal edilen
hayvanın satış fiyatını da ESK belirliyor. Başvuruyu il ve ilçe tarım
müdürlükleri alıyor, değerlendirmeyi ve izin listesini HAYGEM yapıyor.

2027 için planlanan miktar **480.000 baş**. Bunun **380.000**'i besi ahırı
200 baş ve üzerinde olan işletmelere, **100.000**'i 200 başın altındaki
işletmelere ayrıldı. Başvurular yılda bir kez, 5–16 Ekim 2026 arasında
alındı. Dağıtım dört döneme, yılın her çeyreğine planlanıyor.$dsr$, $dsr$In 2024 importing feeder calves became the business of a single
institution. ESK's 2024 annual report records the decision and its
rationale as follows: "In order to ensure planned production and prevent
speculative movements, the authority to import feeder animals in 2024 was
given to the Meat and Milk Board by our Ministry."

According to the same report, the institution supplied about **545
thousand head** of feeder animals to **11,131** different producers that
year. Alongside them it imported **70,562** head of slaughter animals from
South America and Europe, **10,740 tonnes** of boneless and **66,081
tonnes** of quarter-carcass beef.

The rules for 2027 were written by the Ministry of Agriculture and
Forestry's General Directorate of Livestock (HAYGEM). The fourth article of
its instruction sets out the division of labour plainly: ESK carries out the
actual import of male feeder cattle, and ESK also sets the sale price of the
imported animals. The provincial and district directorates of agriculture
take the applications; HAYGEM does the assessment and draws up the permit
list.

The quantity planned for 2027 is **480,000 head**. Of this, **380,000** is
reserved for holdings with fattening barns of 200 head or more and
**100,000** for holdings under 200 head. Applications were taken once a
year, between 5 and 16 October 2026. Distribution is planned in four
periods, one in each quarter of the year.$dsr$, '{}'::text[], 'belge', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_liman_gece_2024.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Uruguay'dan getirilen besilik danaların Mersin Taşucu Limanı'nda üreticilere teslimi, 24 Mart 2024.","alt_en":"Feeder calves brought from Uruguay being handed over to producers at Taşucu port, Mersin, 24 March 2024.","en_boy":1.5}$dsr$::jsonb),
  (11, $dsr$Kim kaç dana alır$dsr$, $dsr$Who gets how many calves$dsr$, $dsr$Kontenjan ahırın büyüklüğüne göre iki ayrı yoldan paylaşılıyor ve ikisinde
de küçük işletme kendi ölçüsüne göre daha geniş pay alıyor.

Besi ahırı 200 baş ve üzerinde olan işletmeler için talimat bir dağıtım oranı
tablosu kuruyor. 200–299 baş kapasiteli bir ahır kapasitesinin **%20**'si
oranında hayvan alabiliyor. Oran her kademede bir puan düşüyor: 1.000–1.999
baş arası %12, 10.000–19.999 baş arası %7, 50.000 baş ve üzeri **%3**. Tablo
on sekiz kademeden oluşuyor. 2025 faaliyet raporu aynı ilkeyi tek cümleyle
yazıyor: besilik sığırlar "işletme kapasiteleri ile ters orantılı olarak"
üreticilere veriliyor.

2026'da hayvanını teslim alan işletmenin kapasitesi hesapta **1,5** katsayısıyla
büyütülüyor. Toplam dağıtım hiçbir durumda 380.000 başı aşmıyor.

200 başın altındaki ahırlar için hesap daha sade: kapasitesi 40 baş ve
üzerinde olan ve 2026'da hayvan almış işletmeye 40 baş, diğerlerine 30 baş.
Kapasitesi 30 başın altındaki başvurular değerlendirmeye alınmıyor.

HAYGEM'in yayımladığı 2027 izin listelerinde asil sırada **7.696**
işletme ve **478.058** baş var: 200 baş ve üzeri ahırlarda **4.978** işletme
**379.998** baş, 200 başın altında **2.718** işletme **98.060** baş.$dsr$, $dsr$The quota is shared out along two separate paths according to barn size,
and on both the small holding gets a larger share relative to its own size.

For holdings whose fattening barns hold 200 head or more, the instruction
sets up a table of distribution rates. A barn with a capacity of 200–299 head
can receive animals equal to **20%** of its capacity. The rate falls by one
point at each tier: 12% for 1,000–1,999 head, 7% for 10,000–19,999 head and
**3%** for 50,000 head and above. The table has eighteen tiers. The 2025
annual report states the same principle in a single sentence: feeder cattle
are given to producers "in inverse proportion to holding capacities".

For a holding that took delivery of animals in 2026, the capacity is scaled
up in the calculation by a factor of **1.5**. Total distribution never
exceeds 380,000 head.

For barns under 200 head the calculation is simpler: a holding with a
capacity of 40 head or more that received animals in 2026 gets 40 head,
others 30. Applications from holdings with a capacity under 30 head are not
considered.

The 2027 permit lists published by HAYGEM put **7,696** holdings and
**478,058** head on the main lists: **4,978** holdings with **379,998** head
in barns of 200 head or more, and **2,718** holdings with **98,060** head in
barns under 200.$dsr$, array['dagitim_orani', 'izin_listesi']::text[], 'veri', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_teslim_belge_2024.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Uruguay'dan getirilen besilik danaların Mersin Taşucu Limanı'nda üreticilere teslimi, 24 Mart 2024.","alt_en":"Feeder calves brought from Uruguay being handed over to producers at Taşucu port, Mersin, 24 March 2024.","en_boy":1.5}$dsr$::jsonb),
  (12, $dsr$Besilik dananın yolu$dsr$, $dsr$The feeder calf's journey$dsr$, $dsr$Bir besicinin ithal danaya ulaşması, kurumun duyurularında adım adım
tarif ediliyor.

Başvuru, işletmenin bağlı olduğu il ya da ilçe tarım ve orman müdürlüğüne
verilen dilekçeyle başlıyor. İşletmenin kapasitesi TÜRKVET kayıtlarından
sınanıyor; kaydında kapasite bilgisi olmayan işletme başvuru yapamıyor.

HAYGEM izin listesini yayımladıktan sonra ESK, listedeki besicileri teslim
programına göre sözleşmeye davet ediyor. Davet listeleri kurumun internet
sitesinde ilan ediliyor ve bu duyurular tebliğ hükmünde sayılıyor. Besici,
listede adının yanında yazılı kombinaya kendisi ya da noter onaylı vekili
aracılığıyla gidip sözleşmeyi imzalıyor; süresinde imzalanmayan talep iptal
ediliyor. 26 Kasım 2026'da ilan edilen 2027_8 ve 2027_9 davet listelerindeki
besicilere sözleşme için 4–14 Aralık, ödeme için 4–28 Aralık 2026 süresi
verildi; fiyat Aralık 2026 satış fiyatı.

Sözleşmeyle birlikte kombinaya noter onaylı taahhütname, il ya da ilçe
müdürlüğünden onaylı karantina yeri ve işletme uygunluk belgesi, kapasite
raporu ve kontrol belgesi için dilekçe teslim ediliyor. Taahhütnamede besici,
hayvanları kesileceği güne kadar kendi işletmesinde tutacağını, satmayacağını
ve devretmeyeceğini beyan ediyor.

Bedel peşin ve kombinanın bildirdiği hesaba yatırılıyor. Geri alımlı
sözleşmenin tarifine göre hayvanlar Türkiye gümrük noktasındaki tartımdan
sonra besiciye teslim ediliyor; teslim-tesellüm tutanağı imzalandığı anda
nakliye dahil bütün sorumluluk besiciye geçiyor. Resmî karantina süresindeki
sağlık ve bildirim yükümlülükleri de besicinin.

Besici hayvanı en az dört ay besliyor. Bu sürede hayvan satılamıyor, kendi
adına bile olsa başka bir işletmeye götürülemiyor. Geri alımsız sözleşmede
besi Bakanlık onaylı bir kesimhanede bitiyor; geri alımlı sözleşmede hayvan
aynı kuruma geri dönüyor.$dsr$, $dsr$How a fattener reaches an imported calf is described step by step in the
institution's announcements.

The application starts with a petition to the provincial or district
directorate of agriculture and forestry to which the holding is attached.
The holding's capacity is checked against TÜRKVET records; a holding whose
record carries no capacity information cannot apply.

After HAYGEM publishes the permit list, ESK invites the fatteners on the list
to sign contracts according to the delivery schedule. The invitation lists
are posted on the institution's website, and these notices count as formal
notification. The fattener goes, in person or through a notarised proxy, to
the plant written next to their name on the list and signs the contract; a
request not signed in time is cancelled. Fatteners on the 2027_8 and 2027_9
invitation lists, posted on 26 November 2026, were given 4–14 December to
sign and 4–28 December 2026 to pay; the price is the December 2026 sale price.

Together with the contract, the fattener hands in to the plant a notarised
undertaking, a quarantine site and holding suitability certificate approved
by the provincial or district directorate, a capacity report and a petition
for a control certificate. In the undertaking the fattener declares that
they will keep the animals on their own holding until the day of slaughter,
and will neither sell nor transfer them.

Payment is made in advance into the account notified by the plant. Under the
definition in the buy-back contract, the animals are handed over to the
fattener after weighing at the Turkish customs point; the moment the
delivery and receipt record is signed, all responsibility, including
transport, passes to the fattener. The health and notification obligations
during the official quarantine period are also the fattener's.

The fattener feeds the animal for at least four months. During this time
the animal cannot be sold, nor taken to another holding, even one in the
fattener's own name. Under a contract without buy-back, fattening ends at a
ministry-approved slaughterhouse; under a buy-back contract the animal
returns to the same institution.$dsr$, array['besilik_yolu']::text[], 'akis', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_teslim_rampa_2024.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Uruguay'dan getirilen besilik danaların Mersin Taşucu Limanı'nda üreticilere teslimi, 24 Mart 2024.","alt_en":"Feeder calves brought from Uruguay being handed over to producers at Taşucu port, Mersin, 24 March 2024.","en_boy":1.4984}$dsr$::jsonb),
  (13, $dsr$Aynı danayı geri almak$dsr$, $dsr$Buying the same calf back$dsr$, $dsr$Geri alımlı sözleşme, kurumun iki kapısını tek kâğıtta birleştiriyor:
ithal danayı besiciye satan kurum, besiyi bitiren hayvanın karkasını
önceden belirlenmiş fiyattan geri alıyor.

Besi ahırı 200 başın altında olan işletmeler için bu yol zorunlu. HAYGEM
talimatının ifadesiyle bu işletmeler, sözleşmede belirtilen süre sonunda
hayvanları ESK'ye kestirmeyi "peşinen kabul ederler". 200 baş ve üzeri
ahırlar isterlerse geri alımlı, istemezlerse geri alımsız sözleşme yapıyor.

Aralık 2026 fiyat listesi üç satış şeklini yan yana koyuyor. Geri alımsız
satışta canlı kilogram 161–300 kilogramlık hayvanda **450 lira**, 301–399
kilogramlık hayvanda **415 lira**. Geri alımlı satışta fiyat düşüyor: 200 baş
ve üzeri ahıra **365 lira**, 200 başın altındaki ahıra **340 lira**. Fiyatlara
KDV ekleniyor. Bedel, hafif grupta 300, ağır grupta 399 kilogram üzerinden
hesaplanıyor. Aralık 2026 karkas geri alım fiyat listesinde karkasın kilogramı **605
lira** (KDV hariç).

Geri alımın takvimi de sözleşmede yazılı. Hayvan en az **120 gün**
beslendikten sonra, teslimi izleyen **121–270.** günler arasında kesime
getiriliyor. Karkasın en az **280 kilogram** gelmesi bekleniyor; 260 ile 280 kilogram
arası cezalı kabul ediliyor, 260'ın altı alınmıyor. Besici kesimden en az 30
gün önce randevu alıyor ve hayvanlarını en fazla üç partide getiriyor.
Karkas bedeli, kesim raporu onaylanıp fatura kuruma ulaştıktan sonra en geç
yedi gün içinde ödeniyor.

Satış ve geri alım fiyatları her ay Yurt İçi Üretici Fiyat Endeksi'ndeki
değişimle güncelleniyor; karkas fiyatında bu değişim **0,85** katsayısıyla
uygulanıyor. Danayı alırken imza günündeki fiyat geçerli; karkas ise
kesildiği gün yürürlükte olan fiyattan ödeniyor. 200 başın altındaki işletmelerde süreci Türkiye Kırmızı Et
Üreticileri Merkez Birliği (TÜKETBİR) koordine ediyor; hayvanlar 90 günde
bir kontrol ediliyor.$dsr$, $dsr$The buy-back contract joins the institution's two doors on a single sheet of
paper: the institution that sells the imported calf to the fattener buys
back the carcass of the finished animal at a price fixed in advance.

For holdings whose fattening barns hold fewer than 200 head this path is
compulsory. In the words of the HAYGEM instruction, these holdings "accept
in advance" to have the animals slaughtered by ESK at the end of the period
stated in the contract. Barns of 200 head or more sign a buy-back contract
if they wish, and one without buy-back if they do not.

The December 2026 price list sets out three forms of sale side by side. In a
sale without buy-back, a kilogram of live weight costs **450 lira** for
animals of 161–300 kilograms and **415 lira** for animals of 301–399
kilograms. With buy-back the price drops: **365 lira** for barns of 200 head
or more and **340 lira** for barns under 200 head. VAT is added to the
prices. The price is calculated on 300 kilograms for the light group and 399
kilograms for the heavy group. On the December 2026 carcass buy-back price
list, a kilogram of carcass is **605 lira** (excluding VAT).

The buy-back timetable is also written into the contract. After at least
**120 days** of fattening, the animal is brought for slaughter between the
**121st and 270th** days after delivery. The carcass is expected to weigh at least
**280 kilograms**; carcasses of 260 to 280 kilograms are accepted with a
penalty, and those under 260 are not taken. The fattener books an
appointment at least 30 days before slaughter and brings the animals in no
more than three batches. The carcass price is paid within seven days at the
latest after the slaughter report is approved and the invoice reaches the
institution.

Sale and buy-back prices are updated each month by the change in the
Domestic Producer Price Index; for the carcass price this change is applied
with a coefficient of **0.85**. When buying the calf, the price on the day
of signing applies; the carcass is paid at the price in force on the day it
is slaughtered. For holdings under 200 head the process is coordinated by
the Central Union of Turkish Red Meat Producers (TÜKETBİR); the animals are
checked every 90 days.$dsr$, array['besilik_fiyatlari']::text[], 'veri', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_sivas_kombina.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Sivas Et Kombinası.","alt_en":"The Sivas meat plant.","en_boy":1.6628}$dsr$::jsonb),
  (14, $dsr$Danalar hangi ile gidiyor$dsr$, $dsr$Which provinces the calves go to$dsr$, $dsr$İzin listeleri, ithal danaların Anadolu'ya nasıl dağıldığını da gösteriyor.
2027 listelerinde asil sıradaki izinler **75 ile** yayılıyor.

Liste başında Ankara var: **75.490 baş** ve **800** işletme. Onu Kahramanmaraş
(**34.584** baş), Kayseri (**33.068**), Konya (**29.559**) ve Kırşehir
(**28.085**) izliyor. Malatya, Balıkesir, Şanlıurfa, Adana ve Gaziantep ilk
onu tamamlıyor.$dsr$, $dsr$The permit lists also show how the imported calves are spread across
Anatolia. In the 2027 lists, the permits on the main lists are spread across
**75 provinces**.

Ankara heads the list: **75,490 head** and **800** holdings. It is followed
by Kahramanmaraş (**34,584** head), Kayseri (**33,068**), Konya (**29,559**)
and Kırşehir (**28,085**). Malatya, Balıkesir, Şanlıurfa, Adana and
Gaziantep complete the top ten.$dsr$, array['il_ilk_on']::text[], 'veri', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_liman_tirlar_2024.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Uruguay'dan getirilen besilik danaların Mersin Taşucu Limanı'nda üreticilere teslimi, 24 Mart 2024.","alt_en":"Feeder calves brought from Uruguay being handed over to producers at Taşucu port, Mersin, 24 March 2024.","en_boy":2.0601}$dsr$::jsonb),
  (15, $dsr$Damızlık ve tampon stok$dsr$, $dsr$Breeding stock and the buffer stock$dsr$, $dsr$Kurumun getirdiği her hayvan kesime gitmiyor. Bir kısmı damızlık olarak
ahırlara yerleşiyor, bir kısmı da gerektiğinde piyasaya çıkarılmak üzere
devletin kendi işletmelerinde bekliyor.

ESK'nin 2024 faaliyet raporu, Tarım İşletmeleri Genel Müdürlüğü (TİGEM) ile
imzalanan iki protokolü yan yana sayıyor. Hayvan varlığını ve kırmızı et
üretimini artırmak için imzalanan "Damızlık Düve Temini İşbirliği Protokolü"
kapsamında TİGEM işletmelerine **10.462** baş damızlık hayvan teslim edildi. İkinci protokolün
amacı raporda açıkça yazılı: TİGEM altyapısı kullanılarak "gerektiğinde
piyasaya anlık müdahale imkânı sağlayacak düzeyde canlı hayvan stoku"
oluşturmak. "Besilik Sığır Temini İşbirliği Protokolü" kapsamında **8.594**
baş hayvan TİGEM işletmelerine teslim edildi.

2025'te bu bağ genişledi. Kurum, temin ettiği sığırların kesilinceye kadar
bakım ve beslemesi için kamu ve özel çiftliklerle kiralama protokolleri ve
sözleşmeleri yaptı. TİGEM ile bir kiralama protokolü ve büyükbaş ile
küçükbaş hayvan alım sözleşmesi imzalandı.

Kasım 2026'da Bakanlık bu yola yeni bir proje ekledi: "Bir Sürü Olsun".
Hayvanları ESK temin ediyor; HAYGEM'in talimatına göre gebe etçi ırk
dişiler ve damızlık erkekler gruplar hâlinde yetiştiricilere veriliyor. Bir
grup **15** gebe dişi ve bir erkekten, toplam **16** baştan oluşuyor. Her
başvuru sahibi önce bir grup alıyor; ikinci ve üçüncü grup, kontenjanda
hayvan kalırsa veriliyor.

Başvuruyu yalnız TÜRKVET'te kayıtlı kapasitesi en fazla **200** baş olan ve
en az bir yıldır kendi adına kayıtlı işletmeler yapabildi; başvurular 4–13
Kasım 2026 arasında il ve ilçe müdürlüklerine verildi. Puanlamada kadın ve
genç yetiştiriciler, deprem bölgesi ve besi bölgesi illeri, aile
işletmeleri, meslek mensupları ve faal işletmeler esas alınıyor. Kadın olmak
ya da **41** yaşından gün almamış olmak puan getiriyor; 1–20 baş büyükbaş
hayvanı olan işletmeler de öyle. Başvuran, istediği her hayvan için ESK'nin hesabına **3.000** lira
teminat yatırdı; üç grup isteyen için bu **144.000** lira. Birim satış
bedeli, Kırsalda Bereket Hayvancılığa Destek Projesi için belirlenen bedel.
İlk etabın sonuçları 27 Kasım 2026'da açıklandı.$dsr$, $dsr$Not every animal the institution brings in goes to slaughter. Some settle
into barns as breeding stock, and some wait on the state's own farms to be
released onto the market when needed.

ESK's 2024 annual report lists two protocols signed with the General
Directorate of Agricultural Enterprises (TİGEM) side by side. Under the
"Breeding Heifer Supply Cooperation Protocol", signed to increase the animal
stock and red meat production, **10,462** head of breeding animals were
delivered to TİGEM farms. The aim of the second protocol is spelled out in
the report: using TİGEM's infrastructure to build up "a live animal stock at
a level that will allow instant intervention in the market when necessary".
Under the "Feeder Cattle Supply Cooperation Protocol", **8,594** head of
animals were delivered to TİGEM farms.

In 2025 this link widened. For the care and feeding of the cattle it
supplied until slaughter, the institution made lease protocols and contracts
with public and private farms. A lease protocol and a contract for buying
cattle, sheep and goats were signed with TİGEM.

In November 2026 the Ministry added a new project to this path: "Bir Sürü
Olsun" ("Let There Be a Herd"). ESK supplies the animals; under HAYGEM's
instruction, pregnant beef-breed females and breeding males are given to
breeders in groups. A group consists of **15** pregnant females and one
male, **16** head in all. Each applicant first receives one group; a second
and third group are given if animals remain in the quota.

Only holdings registered in TÜRKVET with a capacity of at most **200** head,
and registered in the applicant's own name for at least a year, could apply;
applications were made to the provincial and district directorates between
4 and 13 November 2026. Scoring is based on women and young breeders,
provinces in the earthquake zone and in fattening regions, family farms,
members of the profession and active holdings. Being a woman, or being no
older than **41**, earns points; so does a holding with 1–20 head of cattle.
Applicants paid a deposit of **3,000** lira into ESK's account for each
animal requested; for someone asking for three groups this came to
**144,000** lira. The unit sale price is the one set for the Kırsalda Bereket
livestock support project. The results of the first stage were announced on
27 November 2026.$dsr$, array['damizlik_ve_stok']::text[], 'anlati', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_erzurum_kombina.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Erzurum Et Kombinası.","alt_en":"The Erzurum meat plant.","en_boy":1.3333}$dsr$::jsonb),
  (16, $dsr$Kesimhaneden tezgâha$dsr$, $dsr$From slaughterhouse to counter$dsr$, $dsr$Kurumun satış tabloları, etin kime gittiğini kalem kalem gösteriyor. 2025
faaliyet raporuna göre ESK o yıl **97,6 milyon** kilogram et ve et ürünü
sattı. Bunun **70,6 milyon** kilogramı gövde, **13,9 milyon** kilogramı
parça sığır eti; **8,5 milyon** kilogramı beyaz et, **4,4 milyon**
kilogramı şarküteri ürünü.

Etin **%73,3**'ünü gerçek ve tüzel kişilerden oluşan serbest müşteriler
aldı. Milli Savunma Bakanlığı ile Jandarma Genel Komutanlığı'nın payı
**%14,7**, kurumun kendi mağazalarınınki **%9,7**, öteki kamu kurumlarınınki
**%2,3**. Gövde etin neredeyse tamamı serbest müşteriye gitti. Parça etin
en büyük iki alıcısı ise Milli Savunma Bakanlığı (**5,7 milyon**
kilogram) ve kurumun mağazaları (**5,7 milyon** kilogram).

Kurumun internet sitesinde **16** satış mağazası listeleniyor; Adana'dan
Van'a **13** ilde. Aynı sayfaya göre ESK ürünleri Tarım Kredi Kooperatif
marketlerinde, Türk Tarım A.Ş. ve Türkşeker satış noktalarında da satılıyor.

Kesimin yan ürünleri de ayrı bir satış kalemi: 2025'te **40,4 milyon**
kilogram yan ürün satıldı, **38,0 milyon** kilogramı büyükbaştan. Süt
ürünlerinin satışı **15,7 milyon** kilogram. En büyük kalem **7,2 milyon**
kilogramla peynir altı suyu; onu 25 kilogramlık dondurulmuş tereyağı
(**3,5 milyon**) ve krema (**2,8 milyon**) izliyor. Daha küçük kalemler 1
kilogramlık tereyağı (**1,0 milyon** kilogram), tost peyniri (**584** ton),
kaşar peyniri (**476** ton) ve beyaz peynir (**126** ton).$dsr$, $dsr$The institution's sales tables show, item by item, where the meat goes.
According to the 2025 annual report, ESK sold **97.6 million** kilograms of
meat and meat products that year. Of this, **70.6 million** kilograms were
carcass beef and **13.9 million** kilograms cut beef; **8.5 million**
kilograms were white meat and **4.4 million** kilograms charcuterie.

**73.3%** of the meat was bought by private buyers, individuals and
companies. The share of the Ministry of National Defence and the
Gendarmerie General Command was **14.7%**, that of the institution's own
stores **9.7%** and that of other public bodies **2.3%**. Almost all of the
carcass beef went to private buyers. The two largest buyers of cut beef, on
the other hand, were the Ministry of National Defence (**5.7 million**
kilograms) and the institution's stores (**5.7 million** kilograms).

The institution's website lists **16** stores, in **13** provinces from
Adana to Van. According to the same page, ESK products are also sold in
Agricultural Credit Cooperative markets and at Türk Tarım A.Ş. and
Türkşeker outlets.

The by-products of slaughter are a separate sales item: in 2025, **40.4
million** kilograms of by-products were sold, **38.0 million** kilograms of
them from cattle. Sales of milk products came to **15.7 million**
kilograms. The largest item, at **7.2 million** kilograms, was whey; it was
followed by 25-kilogram frozen butter (**3.5 million**) and cream (**2.8
million**). Smaller items were 1-kilogram butter (**1.0 million**
kilograms), toast cheese (**584** tonnes), kashar cheese (**476** tonnes)
and white cheese (**126** tonnes).$dsr$, array['musteri_payi']::text[], 'veri', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_sincan_parcalama_2021.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Yenilenen Sincan Et Kombinası'nda üretim, 10 Aralık 2021.","alt_en":"Production at the renovated Sincan meat plant, 10 December 2021.","en_boy":1.4984}$dsr$::jsonb),
  (17, $dsr$AB'de aynı kapı: müdahale alımı$dsr$, $dsr$The same door in the EU: intervention buying$dsr$, $dsr$Fiyat düştüğünde devletin süt ürününü alıp depoya koyması Türkiye'ye özgü
bir yol değil. Avrupa Birliği'nde tarım ürünleri piyasalarının ortak
düzenini kuran 1308/2013 sayılı Tüzük, tereyağı ve yağsız süt tozu için
**kamu müdahalesini** bugün her yıl 1 Şubat ile 30 Eylül arasında kendiliğinden
açık tutuyor. Alım fiyatı tüzükteki referans eşiklerine bağlı: yağsız süt
tozunda 100 kilogram için **169,80** avro, tereyağında 246,39 avroluk
eşiğin %90'ı, yani 221,75 avro.

Sabit fiyatla alımın bir tavanı var. 1370/2013 sayılı Konsey Tüzüğü'ne
göre her müdahale döneminde tereyağında 50.000, yağsız süt tozunda
**109.000** tona kadar sabit fiyattan alım yapılıyor; tavan dolunca alım
ihaleyle sürüyor.

Bu düzen, üreticinin eline geçen fiyatın düştüğü 2015–2016 süt
piyasası krizinde sınandı. Yağsız süt tozundaki 109.000 tonluk tavan
31 Mart 2016'da doldu. Konsey tavanı aynı yıl önce 218.000, sonra
**350.000** tona çıkardı; tereyağında tavanı 100.000 tona yükseltti.
Avrupa Komisyonu Kasım 2016'da, Eylül 2014'ten bu yana piyasadan çekilip
depolanan yağsız süt tozunun **355.000** tona ulaştığını açıkladı ve
stoktan ilk satış ihalesini 25 Kasım'da 22.150 tonla açtı.

Konsey 2018 ve 2019 için yağsız süt tozunda sabit fiyatlı alım tavanını
sıfıra indirdi; müdahale alımı yalnız ihaleyle yapılır oldu. Komisyonun
2015–2017 arasında aldığı toplam **380.000** tonun son 162 tonu 21 Haziran
2019'daki ihalede satıldı. Tozu Komisyon adına depolayan 14 üye devletin
stoku böylece boşaldı. Komisyona göre süt fiyatı bu sürede, 2016 yazındaki
kilogram başına 26 sentten Mayıs 2019'da 34 sente çıktı.

Sığır etinde kapı kendiliğinden açılmıyor. Komisyon, bir üye devlette ya
da bölgede ortalama piyasa fiyatı referans eşiğinin %85'inin altına inerse
müdahaleyi açabiliyor.

ESK'nin süt kapısı da aynı sırayla işliyor: önce alım, sonra ihaleyle
satış. Kurum 2025'te 34,9 milyon kilogram yağsız süt tozu aldı. Tarım ve
Orman Bakanlığına bağlı TEPGE'nin 2025 tahminine göre bu, Türkiye'de o yıl
üretilen yağsız süt tozunun **%38,3**'üne denk. Kurum aldığı tozu
Komisyon gibi ihaleyle satıyor; 2025'te beş e-ihale yaptı ve satışı ihraç
koşuluna bağladı.$dsr$, $dsr$The state buying a milk product when prices fall and putting it into store
is not a path peculiar to Türkiye. In the European Union, Regulation
1308/2013, which establishes the common organisation of the markets in
agricultural products, today keeps **public intervention** for butter and skimmed
milk powder open automatically every year between 1 February and 30
September. The buying-in price is tied to the regulation's reference
thresholds: for skimmed milk powder, **169.80** euros per 100 kilograms; for
butter, 90% of the threshold of 246.39 euros, that is, 221.75 euros.

Buying at a fixed price has a ceiling. Under Council Regulation 1370/2013,
in each intervention period up to 50,000 tonnes of butter and **109,000**
tonnes of skimmed milk powder may be bought at the fixed price; once the
ceiling is reached, buying continues by tender.

This arrangement was tested in the 2015–2016 milk market crisis, when
the prices producers received fell. The 109,000-tonne ceiling for skimmed
milk powder was reached on 31 March 2016. The Council raised the ceiling
that year first to 218,000 and then to **350,000** tonnes; for butter it
raised the ceiling to 100,000 tonnes. In November 2016 the European
Commission announced that the skimmed milk powder withdrawn from the market
and stored since September 2014 had reached **355,000** tonnes, and on 25
November it opened the first sale tender from the stock, with 22,150
tonnes.

For 2018 and 2019 the Council cut the ceiling for fixed-price buying of
skimmed milk powder to zero; intervention buying was done by tender only.
The last 162 tonnes of the total of **380,000** tonnes the Commission bought
between 2015 and 2017 were sold in a tender on 21 June 2019. The stocks of
the 14 member states that had stored the powder on the Commission's behalf
were thus emptied. According to the Commission, the milk price rose over
this period from 26 cents a kilogram in summer 2016 to 34 cents in May 2019.

For beef the door does not open by itself. The Commission can open
intervention if the average market price in a member state or region falls
below 85% of the reference threshold.

ESK's milk door works in the same order: first buying, then selling by
tender. In 2025 the institution bought 34.9 million kilograms of skimmed
milk powder. According to the 2025 estimate of TEPGE, part of the Ministry
of Agriculture and Forestry, this equals **38.3%** of the skimmed milk
powder produced in Türkiye that year. Like the Commission, the institution
sells the powder it buys by tender; in 2025 it held five e-tenders and made
the sales conditional on export.$dsr$, array['ab_mudahale']::text[], 'anlati', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_van_kombina.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Van Et Kombinası.","alt_en":"The Van meat plant.","en_boy":1.4008}$dsr$::jsonb),
  (18, $dsr$Rakamlarla ESK 2025$dsr$, $dsr$ESK 2025 in figures$dsr$, $dsr$2025 sonunda ESK'nin **14** işyeri var. Sermayesinin tamamı devlete
ait: kayıtlı sermayesi 4,385 milyar lira, bunun 2,785 milyar lirası ödenmiş.

Kurumun cirosu son üç yılda katlandı. Net satışlar 2022'de 2,57 milyar
liraydı; 2023'te **13,4 milyar**, 2024'te **55,6 milyar**, 2025'te **71,8
milyar** liraya çıktı. 2025 satışlarının **30,7 milyar** lirası canlı sığır
satışından geldi.

Kurum 2018'den 2022'ye her yıl faaliyet zararı verdi. 2023'ten bu yana
kârda: 2025'te faaliyet kârı 8,49 milyar, dönem net kârı 8,41 milyar lira.$dsr$, $dsr$At the end of 2025 ESK has **14** sites. All of its capital
belongs to the state: its registered capital is 4.385 billion lira, of which
2.785 billion lira has been paid in.

The institution's turnover has multiplied over the last three years. Net
sales were 2.57 billion lira in 2022; they rose to **13.4 billion** in 2023,
**55.6 billion** in 2024 and **71.8 billion** lira in 2025. Of 2025 sales,
**30.7 billion** lira came from selling live cattle.

The institution made an operating loss every year from 2018 to 2022. It has
been in profit since 2023: in 2025 its operating profit was 8.49 billion lira
and its net profit for the period 8.41 billion lira.$dsr$, array['kunye_esk', 'net_satislar']::text[], 'veri', $dsr${"url":"https://tarimportali.net/dosya/esk/esk_sincan_kombina.jpg","atif":"Et ve Süt Kurumu — kurumun kendi yayını","kaynak":null,"alt_tr":"Sincan Et Kombinası.","alt_en":"The Sincan meat plant.","en_boy":1.3333}$dsr$::jsonb),
  (19, $dsr$Galeri$dsr$, $dsr$Gallery$dsr$, $dsr$Taşucu Limanı'nda üreticiye teslim edilen besilik danalar; 2023
depreminde üreticilerden yerinde alınan hayvanlar ve kurumun deprem bölgesi
için aralıksız süren çalışmaları; Kurban Bayramı'nda Türk Kızılay adına
yapılan kesim; yenilenen Sincan kombinasında üretim;
Ankara, Trabzon, İzmir, Aydın, Van, Diyarbakır, Bingöl ve Adana'daki satış
noktaları; son olarak kurumun Karadeniz'den Doğu Anadolu'ya, Ege'den
Marmara'ya uzanan kombinaları.

Kareler Et ve Süt Kurumu'nun kendi sitesinden, esk.gov.tr'den. Her karenin
altında haberin konusu, yeri ve tarihi ya da işyerinin adı yazıyor.$dsr$, $dsr$Feeder calves handed over to producers at Taşucu port; animals collected
on the spot from producers affected by the 2023 earthquake, and the
institution's continuous work for the earthquake zone; slaughter for the
Turkish Red Crescent at Eid al-Adha; production at the renovated Sincan
plant; sales points in Ankara, Trabzon, İzmir, Aydın, Van,
Diyarbakır, Bingöl and Adana; and finally the institution's plants,
stretching from the Black Sea to Eastern Anatolia and from the Aegean to
Marmara.

The frames come from the Meat and Milk Board's own website, esk.gov.tr.
Under each frame is the subject, place and date of the news item, or the
name of the site.$dsr$, '{}'::text[], 'galeri', null),
  (20, $dsr$Kaynakça$dsr$, $dsr$Sources$dsr$, $dsr$**Et ve Süt Kurumu — Faaliyet Raporları, 2009–2025.** Kurumun yıllık
raporları: tarihçe (2009), alım ve satış tabloları, ithalat, süt regülasyonu
alımları, işyerleri, kesim kapasitesi, mali tablolar.

**Et ve Süt Kurumu Ana Statüsü.** Md. 1, md. 3 ve md. 5; 1 Mayıs 2025 tarihli
değişiklikle güncel metin (mevzuat.gov.tr).

**3780 sayılı Milli Korunma Kanunu.** 18 Ocak 1940. Md. 1 ve md. 6/5.

**Bakanlar Kurulu Kararı 2013/4553.** 27 Nisan 2013. Kurumun Et ve Süt
Kurumu Genel Müdürlüğü adını alması.

**Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği (No:
2024/53).** Resmî Gazete, 22 Şubat 2025, sayı 32821. Önceki tebliğler:
2016/6, 2019/22, 2020/15, 2021/22, 2023/8.

**Hayvancılık Genel Müdürlüğü — 2027 Yılı Besilik Sığır İthalatı Başvuru ve
Değerlendirme Talimatı ve izin listeleri.** HAYGEM duyuruları 273 ve 276,
Eylül–Ekim 2026.

**Hayvancılık Genel Müdürlüğü — "Bir Sürü Olsun" Projesi.** Etçi Irk Hayvan
Tahsisi Başvuru ve Değerlendirme Talimatı (2027); 1. etap sonuçları, 27
Kasım 2026.

**Et ve Süt Kurumu — duyurular ve fiyat listeleri.** 2027 besilik sığır
satışı davetleri ve fiyat listeleri; karkas geri alım fiyat listesi; 28
Mayıs 2026 kurbanlık alım duyurusu; "Bir Sürü Olsun" duyurusu (Kasım 2026);
satış noktaları ve işyeri sayfaları (esk.gov.tr).

**TEPGE — Süt ve Süt Ürünleri Durum ve Tahmin 2025.** Tarım ve Orman
Bakanlığı Tarımsal Ekonomi ve Politika Geliştirme Enstitüsü. Yağsız süt tozu
arz ve kullanımı (Tablo 16; 2025 tahmin).

**Avrupa Birliği — tarım ürünleri ortak piyasa düzeni.** 1308/2013 sayılı
Tüzük (md. 7, 12, 13; konsolide metin, 18 Ağustos 2026), 1370/2013 sayılı
Konsey Tüzüğü (md. 2, 3), 2016/591, 2016/1042, 2018/147 ve 2018/1554 sayılı
Konsey Tüzükleri (EUR-Lex).

**Avrupa Komisyonu.** Yağsız süt tozu müdahale stokundan satış ihalesi
duyurusu, 23 Kasım 2016; Komisyon Polonya Temsilciliği, stokun son satışı,
21 Haziran 2019.

**Et ve Süt Kurumu — esk.gov.tr haber ve işyeri sayfaları.** Bölüm görselleri ve galeri; her karenin kaynağı altyazısında.$dsr$, $dsr$**Meat and Milk Board — Annual Reports, 2009–2025.** The institution's
yearly reports: history (2009), purchase and sales tables, imports, milk
regulation purchases, sites, slaughter capacity, financial statements.

**Charter of the Meat and Milk Board.** Articles 1, 3 and 5; current text as
amended on 1 May 2025 (mevzuat.gov.tr).

**National Protection Law, Law No. 3780.** 18 January 1940. Articles 1 and
6/5.

**Council of Ministers Decree 2013/4553.** 27 April 2013. The institution
takes the name General Directorate of the Meat and Milk Board.

**Implementing Communiqué on Raw Milk Support and the Regulation of the Milk
Market (No: 2024/53).** Official Gazette, 22 February 2025, issue 32821.
Earlier communiqués: 2016/6, 2019/22, 2020/15, 2021/22, 2023/8.

**General Directorate of Livestock — 2027 Feeder Cattle Import
Application and Evaluation Instruction and permit lists.** HAYGEM notices
273 and 276, September–October 2026.

**General Directorate of Livestock — "Bir Sürü Olsun" Project.** Instruction
on applications and evaluation for allocating beef-breed animals (2027);
first-stage results, 27 November 2026.

**Meat and Milk Board — notices and price lists.** Invitations and price
lists for 2027 feeder cattle sales; carcass buy-back price list; the 28 May
2026 announcement on buying sacrificial animals; the "Bir Sürü Olsun"
announcement (November 2026); sales points and site pages (esk.gov.tr).

**TEPGE — Milk and Milk Products Situation and Outlook 2025.** Institute of
Agricultural Economics and Policy Development, Ministry of Agriculture and
Forestry. Supply and use of skimmed milk powder (Table 16; 2025 estimate).

**European Union — common organisation of the markets in agricultural
products.** Regulation 1308/2013 (Articles 7, 12, 13; consolidated text, 18
August 2026), Council Regulation 1370/2013 (Articles 2, 3), Council
Regulations 2016/591, 2016/1042, 2018/147 and 2018/1554 (EUR-Lex).

**European Commission.** Notice of a sale tender from the skimmed milk
powder intervention stock, 23 November 2016; Commission Representation in
Poland, final sale of the stock, 21 June 2019.

**Meat and Milk Board — esk.gov.tr news and site pages.** Section images and gallery; the source of each frame is in its caption.$dsr$, '{}'::text[], 'anlati', null)
) as v(ord, title_tr, title_en, body_tr, body_en, chart_keys, tur, gorsel)
where d.slug = 'esk';

-- Sağlama: beklenen bölüm sayısı yazılmadıysa işlem geri alınır.
do $kontrol$
declare n integer;
begin
  select count(*) into n
    from public.dossier_sections s
    join public.country_dossiers d on d.id = s.dossier_id
   where d.slug = 'esk';
  if n <> 20 then
    raise exception 'Bölüm sayısı 20 olmalıydı, % yazıldı', n;
  end if;
end
$kontrol$;


-- ── Ek sağlamalar ───────────────────────────────────────────────────────
do $kontrol$
begin
  -- Grafik sayısı: grafikler.json'daki tanımların hepsi charts sütununa
  -- yazılmış olmalı; eksik tanım bölümde boş bir yer bırakır.
  if not exists (select 1 from public.country_dossiers
                  where slug = 'esk' and jsonb_typeof(charts) = 'object'
                    and (select count(*) from jsonb_object_keys(charts)) = 16) then
    raise exception 'ESK grafik sayısı 16 değil';
  end if;

  -- Galeri data sütununun içinde; kareler yazılmadıysa §19 boş bir
  -- başlık olarak çıkar.
  if (select jsonb_array_length(coalesce(d.data #> '{galeri,kareler}', '[]'::jsonb))
        from public.country_dossiers d where d.slug = 'esk') <> 32 then
    raise exception 'ESK galerisinde 32 kare yok — içerik eski olabilir';
  end if;

  -- Kurum dosyası, sayı 8.
  if not exists (select 1 from public.country_dossiers
                  where slug = 'esk' and tur = 'kurum' and edition = 8) then
    raise exception 'ESK kurum/sayı 8 olarak yazılmadı';
  end if;
end
$kontrol$;
