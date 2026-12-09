#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""KURUMUN KENDİ ANLATISI — kuruluş, özelleştirme, dönüş, 2024 kırılması.

Her değer kaynağın kendi cümlesinden; cümle kaynakta aranıyor (boşluklar
sadeleştirilerek; pypdf'in sözcük içine koyduğu boşluk için ikinci deneme
bütün boşluklar atılarak). Cümle bulunmazsa betik durur.

Kaynaklar (kaynak_dosyalari/):
  esk_tarihce_genel.html          kurumun sitesindeki tarihçe
  esk_genel_mudurler.html         "Geçmişten Günümüze Genel Müdürlerimiz"
  esk_faaliyet_2009.txt           tarihçe, özelleştirme kronolojisi
  esk_faaliyet_2024.txt           ithalat yetkisi (s. 44)
  esk_faaliyet_2025.txt           tarihçe, 2005 kararının gerekçesi
  mevzuat_3780_milli_korunma.txt  Milli Korunma Kanunu
  ana_statu_7.5.20070.txt         ESK Ana Statüsü (mevzuat.gov.tr)
"""
import html, json, pathlib, re, sys

KOK = pathlib.Path(__file__).parent
KD = KOK / "kaynak_dosyalari"
hata = []


def duz(s):
    return re.sub(r"\s+", " ", s).strip()


def html_metin(ad):
    s = (KD / ad).read_text(encoding="utf-8", errors="ignore")
    s = re.sub(r"<(script|style)[^>]*>.*?</\1>", " ", s, flags=re.S)
    s = re.sub(r"<[^>]+>", " ", s)
    return duz(html.unescape(s))


K = {
    "tarihce": html_metin("esk_tarihce_genel.html"),
    "gm": html_metin("esk_genel_mudurler.html"),
    "fr2009": duz((KD / "esk_faaliyet_2009.txt").read_text(encoding="utf-8")),
    "fr2024": duz((KD / "esk_faaliyet_2024.txt").read_text(encoding="utf-8")),
    "fr2025": duz((KD / "esk_faaliyet_2025.txt").read_text(encoding="utf-8")),
    "mkk": duz((KD / "mevzuat_3780_milli_korunma.txt").read_text(encoding="utf-8")),
    "statu": duz((KD / "ana_statu_7.5.20070.txt").read_text(encoding="utf-8")),
}


def dayanak(k, parca):
    if duz(parca) in K[k]:
        return duz(parca)
    if re.sub(r"\s+", "", parca) in re.sub(r"\s+", "", K[k]):
        return duz(parca)
    hata.append(f"{k}: bulunamadı → {parca[:100]}")
    return duz(parca)


# ── Milli Korunma Kanunu ─────────────────────────────────────────────
mkk = {
    "kabul": dayanak("mkk", "Kabul Tarihi : 18/ 1/1940"),
    "rg": dayanak("mkk", "Tarih : 26/1/1940 Sayı : 4417"),
    "md1": dayanak("mkk", "Fevkalade hallerde Devletin bünyesini İktisat ve Milli müdafaa bakımından takviye maksadiyle"),
    "md6_v": dayanak("mkk", "V - Halk ve Milli Müdafaa ihtiyaçlarını temine matuf bilümum ticari ve sınai muameleleri ifa etmek"),
}

# ── Kuruluş ──────────────────────────────────────────────────────────
kurulus = {
    # KESME İŞARETİ SAYFADA YOK: "Milli Korunma Kanunu nun" — kaynak cümle bu
    # yüzden kanun adından SONRA başlatılıyor; metin cümleyi alıntılamıyor,
    # aktarıyor.
    "cumle": dayanak("tarihce", "6. maddesi uyarınca, 28/08/1952 tarih ve 3/15557 sayılı Bakanlar Kurulu Kararı ile onaylanan, K/871 sayılı Koordinasyon Kurulu Kararı üzerine, 01/10/1952 tarihinde “Et ve Balık Kurumu” unvanı ile Ticaret Bakanlığına bağlı 40 milyon TL sermayeli bir İktisadi Devlet Kuruluşu olarak kurulmuştur."),
    "faaliyet": dayanak("fr2009", "01.01.1953 tarihinde faaliyete geçmiştir"),
    "ilk_kombinalar": dayanak("fr2009", "İlk Et Kombinası 1953 yılında Erzurum’ da hizmete açılmış bunu 1955 yılında Ankara, 1956 yılında Konya ve Zeytinburnu Kombinaları takip etmiştir."),
    "otuz_bes": dayanak("fr2009", "Müteakip yıllarda açılan 25 et kombinası, 2 tavuk kombinası, 2 et işleme ünitesi, 1 balık mamulleri fabrikası, 1 soğuk hava deposu ile üretim ve muhafazaya yönelik işyeri sayımız 35’e ulaşmıştır."),
}
# 2009 FR: "dört kombina + 25" → 29 et kombinası (Erzurum, Ankara, Konya, Zeytinburnu + 25).
karkas = {
    "seksen": dayanak("fr2009", "büyükbaş hayvanlarda karkas ortalaması 80 kg"),
    "iki_yuz": dayanak("fr2009", "200 kg"),
}
# Karkas cümlesinin tamamı ayrıca aranıyor (yalnız "200 kg" çok gevşek bir dayanak).
m = re.search(r"Kurumun kurulduğu yıllarda büyükbaş hayvanlarda karkas ortalaması 80 kg.{0,600}?200 kg", K["fr2009"])
if not m:
    hata.append("fr2009: karkas 80 → 200 cümlesi bütün hâlinde bulunamadı")
else:
    karkas["cumle"] = m.group(0)

# ── Genel müdürler ───────────────────────────────────────────────────
# AD SATIRI + TARİH SATIRI. Sayfa her genel müdürü bir ad satırı ve onu
# izleyen tarih aralığıyla veriyor; vekâlet/asalet iki aralık taşıyanlarda
# ikinci aralığın önünde ad yok, o yüzden yalnız AD'dan sonraki ilk aralık
# sayılıyor. İlk sayım "29" diye not edilmişti; sayfa 28 ad taşıyor.
_gm_ham = (KD / "esk_genel_mudurler.html").read_text(encoding="utf-8", errors="ignore")
_gm_ham = re.sub(r"<(script|style)[^>]*>.*?</\1>", " ", _gm_ham, flags=re.S)
_satir = [x.strip() for x in html.unescape(re.sub(r"<[^>]+>", "\n", _gm_ham)).splitlines() if x.strip()]
gm = []
for i, x in enumerate(_satir[:-1]):
    # Aralığın ardından "(Vekil)", "(Vekaleten)" gibi bir ek gelebiliyor.
    t = re.match(r"\((\d{1,2}\.\d{1,2}\.\d{4})\s*-\s*(\d{1,2}\.\d{1,2}\.\d{4}|Devam Ediyor)\)(?:\s*\([^)]*\))?$", _satir[i + 1])
    if t and re.search(r"[A-ZÇĞİÖŞÜ]{3,}$", x) and not x.startswith("("):
        gm.append((x, t.group(1), t.group(2)))
if len(gm) != 28 or gm[0][0] != "E. Celal BARLAS" or gm[-1] != ("Mücahid TAYLAN", "29.05.2025", "Devam Ediyor"):
    hata.append(f"genel müdür listesi 28 ad değil ya da uçlar tutmuyor: {len(gm)} · {gm[:1]} … {gm[-1:]}")

# ── Özelleştirme ve dönüş ────────────────────────────────────────────
ozel = {
    "bkk_1992": dayanak("fr2025", "20.05.1992 tarih ve 92/3088 sayılı Bakanlar Kurulu Kararı ile özelleştirme kapsamına alınmış"),
    "ypk_1993": dayanak("fr2025", "Yüksek Planlama Kurulunun 22.01.1993 tarih ve 93/2 sayılı Kararı ile ''Et ve Balık Ürünleri A.Ş.'' haline dönüştürülmüştür"),
    "on_iki_1995": dayanak("fr2009", "1995 Yılı içinde toplam 12 et kombinasının özelleştirilmesi tamamlanmıştır."),
    "birlesme_1997": dayanak("fr2009", "11.11.1997 tarihinde Yem Sanayi AŞ ve Süt Endüstrisi AŞ ile şirketimizin birleşmesi tamamlanmıştır."),
    "fatsa_2001": dayanak("fr2009", "2001/22 sayılı ÖYK kararı ile Fatsa Balık Mamulleri İşletmesi ’ni 19 Mayıs Üniversitesi Rektörlüğü ’ne tahsis edilmek üzere bila bedelle Maliye Hazinesi’ne devir işlemleri yapılmıştır."),
    "bilanco": dayanak("fr2025", "13 yıllık özelleştirme sürecinde; Et ve Balık Kurumunun 19 işletmesi satılmış, 5 işletmesi resmi kurumlara devredilmiş, 3 işletmesi ise kapatılmış"),
    "donus_gerekce": dayanak("fr2025", "Şirketin yeniden yapılanması, AB normlarına uygun olarak hayvancılık sektöründe düzenleyici ve destekleyici bir rol üstlenmesi amacıyla, Özelleştirme Yüksek Kurulunun 26 .08.2005 tarih ve 2005/104 sayılı Kararı ile Kurumumuz özelleştirme kapsam ve programından çıkartılarak eski statüsüne iade edilmiştir."),
    "donus_2009_yedi": dayanak("fr2009", "Et ve Balık Kurumu,7 adet işletmesi ile"),
    "donus_2025_sekiz": dayanak("fr2025", "sonrasında Kurum, 8 kombina ile faaliyetlerine devam etmiştir"),
    "bakanlik_2005": dayanak("fr2025", "06.10.2005 tarihli ve 25958 sayılı Resmi Gazete’de yayımlanan Kararla da Tarım ve Köyişleri Bakanlığı"),
    "ad_2013": dayanak("fr2025", "Et ve Balık Kurumu Genel Müdürlüğünün adı “Et ve Süt Kurumu Genel Müdürlüğü” olarak değiştirilmiş ve faaliyet konularına süt ilave edilmiştir."),
    "on_dort": dayanak("fr2025", "11 adet Et Kombinası, Erzincan’da 1 adet Tavuk Kombinası, İstanbul’da 1 adet Et İşletme Müdürlüğü ve Yozgat’ta 1 adet Et ve Süt Kombinası olmak üzere 14 iş yeri ile faaliyetlerini sürdürmektedir."),
}

# ── Ana statü — iki kapının hukuki cümlesi ───────────────────────────
statu = {
    "md1": dayanak("statu", "hayvancılık sektöründe düzenleyici ve destekleyici bir rol üstlenmesini temin etmek"),
    "md5_1": dayanak("statu", "hayvansal ürünler, et, süt ve balık piyasasında"),
    "md5_2": dayanak("statu", "et, süt ve balık fiyatlarındaki dengenin üretici ve tüketici aleyhine bozulmasını önleyecek tedbirlerin uygulanması"),
    "md5_2_kaynak": dayanak("statu", "tarımsal destekleme bütçesinden aktarılacak kaynak ile yerine getirir"),
    "kademeli_fiyat": dayanak("statu", "Erken/geç kesim imkânı verecek kademeli fiyat uygulaması yapmak."),
}

# ── 2024 kırılması ───────────────────────────────────────────────────
kirilma = {
    "yetki": dayanak("fr2024", "Planlı üretimin sağlanması ve spekülatif hareketlerin önüne geçilmesi amacıyla 2024 yılı besilik hayvan ithalatı yetkisi Bakanlığımız tarafından Et ve Süt Kurumuna verilmiştir."),
    "tedarik": dayanak("fr2024", "ESK tarafından 11.131 farklı üreticiye toplamda yaklaşık 545 bin baş besilik hayvan tedarik edilmiştir."),
    "kesimlik": dayanak("fr2024", "Güney Amerika ülkelerinden 58.610 baş, Avrupa ülkelerinden ise 11.952 baş olmak üzere toplam 70.562 baş kesimlik hayvan"),
    "et": dayanak("fr2024", "Avrupa ülkelerinden 9.944 ton, Ukrayna’dan 796 ton olmak üzere 10.740 ton taze/soğutulmuş kemiksiz sığır eti ile 66.081 ton taze/soğutulmuş çeyrek karkas sığır eti"),
    "tigem_damizlik": dayanak("fr2024", "“Damızlık Düve Temini İşbirliği Protokolü” kapsamında 10.462 baş damızlık hayvan"),
    "tigem_stok": dayanak("fr2024", "gerektiğinde piyasaya anlık müdahale imkânı sağlayacak düzeyde canlı hayvan stoku oluşturulması amacıyla imzalanan “Besilik Sığır Temini İşbirliği Protokolü” kapsamında ise 8.594 baş hayvan TİGEM işletmelerine teslim edilmiştir."),
}
if 58_610 + 11_952 != 70_562 or 9_944 + 796 != 10_740:
    hata.append("2024 kesimlik/et alt toplamları tutmuyor")

if hata:
    print("✗ kurum_ayikla durdu:")
    for h in hata:
        print("   ·", h)
    sys.exit(1)

d = {
    "_kaynak": "ESK sitesi (tarihçe, genel müdürler); ESK Faaliyet Raporları 2009, 2024, 2025; "
               "3780 sayılı Milli Korunma Kanunu; ESK Ana Statüsü",
    "_cekim": "2026-12-08",
    "milli_korunma": {"kanun_no": 3780, "kabul": "1940-01-18", "rg_tarih": "1940-01-26", "rg_sayi": 4417},
    "kurulus": {"tarih": "1952-10-01", "faaliyete_gecis": "1953-01-01", "sermaye_milyon_tl": 40,
                "bakanlik": "Ticaret Bakanlığı", "ilk_kombina": {"Erzurum": 1953, "Ankara": 1955,
                                                                 "Konya": 1956, "Zeytinburnu": 1956},
                "zirve_isyeri": 35,
                "zirve_dokum": {"et_kombinasi": 29, "tavuk_kombinasi": 2, "et_isleme": 2,
                                "balik_mamulleri": 1, "soguk_depo": 1}},
    "karkas_beyani_kg": {"kurulus": 80, "sonra_ustunde": 200},
    "genel_mudur": {"sayi": len(gm), "ilk": {"ad": gm[0][0], "baslangic": gm[0][1]},
                    "bugun": {"ad": gm[-1][0], "baslangic": gm[-1][1]}},
    "ozellestirme": {"kapsama_alinma": "1992-05-20", "as_donusum": "1993-01-22",
                     "ozellestirilen_1995": 12, "sure_yil": 13, "satilan": 19,
                     "devredilen": 5, "kapatilan": 3, "kapsamdan_cikis": "2005-08-26",
                     "bakanlik_iliskisi": "2005-10-06"},
    "_donus_serhi": "2009–2012 FR '7 adet işletmesi ile', 2021 ve 2025 FR '8 kombina ile' — metne sayı girmez.",
    "ad_degisikligi": {"rg": "2013-04-27", "ana_statu_rg": "2014-09-25"},
    "kirilma_2024": {"tedarik_uretici": 11_131, "tedarik_bas_yaklasik": 545_000,
                     "kesimlik_bas": 70_562, "kesimlik_guney_amerika": 58_610, "kesimlik_avrupa": 11_952,
                     "kemiksiz_ton": 10_740, "kemiksiz_avrupa_ton": 9_944, "kemiksiz_ukrayna_ton": 796,
                     "ceyrek_karkas_ton": 66_081,
                     "tigem_damizlik_bas": 10_462, "tigem_besilik_stok_bas": 8_594},
    "_dayanak": {"mkk": mkk, "kurulus": kurulus, "karkas": karkas, "ozellestirme": ozel,
                 "ana_statu": statu, "kirilma_2024": kirilma},
}
(KOK / "kurum.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"✓ kurum.json — {len(gm)} genel müdür ({gm[0][0]} → {gm[-1][0]}), "
      f"özelleştirme 19/5/3, 2024: 11.131 üretici · ~545 bin baş")
