#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
ESK (Et ve Süt Kurumu; 2013 öncesi Et ve Balık Kurumu) faaliyet raporlarından
yıllık veri katmanı — Kurum Dosyası Sayı 08, eksen: "Piyasanın iki kapısı".

  Kapı 1: fazlada yurt içi alım (canlı hayvan, kurbanlık, çiğ süt, süt tozu/krema/tereyağı)
  Kapı 2: açıkta ithalat (besilik/kesimlik/damızlık canlı sığır, kemiksiz ve karkas et)

Kurallar:
  * Her sayı kaydedilmiş metinden (kaynak_dosyalari/*.txt) bu betikçe ayrıştırılır;
    kaynağı ve birebir alıntısıyla saklanır. Bulunamayan yıl tahmin edilmez,
    bulunamayan_yillar altına gerekçesiyle yazılır.
  * Boşluklar hem metinde hem alıntıda tek boşluğa indirilir; kelimeler "düzeltilmez"
    (PDF'ten gelen "KES İMLİK", "T on" gibi bölünmeler şablonda aynen durur).
  * Türkçe metinde .lower()/.upper() doğrudan çağrılmaz; kucult() kullanılır.
  * Yuvarlama gerekirse Decimal + ROUND_HALF_UP.
  * Tanımı farklı rakamlar aynı seride birleştirilmez; ya ayrı seri ya not.

Çalıştırma:  python3 -I faaliyet_ayikla.py   (çıktı: faaliyet.json; öz denetim başarısızsa çıkış kodu 1)
"""
import json
import pathlib
import re
import sys
from decimal import Decimal, ROUND_HALF_UP

KOK = pathlib.Path(__file__).resolve().parent
KAYNAK = KOK / "kaynak_dosyalari"
CIKTI = KOK / "faaliyet.json"
YILLAR = list(range(2009, 2026))


# ---------------------------------------------------------------- yardımcılar
def norm(s):
    return re.sub(r"\s+", " ", (s or "").replace("\xa0", " ")).strip()


def kucult(s):
    return (s or "").replace("I", "ı").replace("İ", "i").lower()


_ONBELLEK = {}


def metin(dosya):
    if dosya not in _ONBELLEK:
        _ONBELLEK[dosya] = norm((KAYNAK / dosya).read_text(encoding="utf-8"))
    return _ONBELLEK[dosya]


def fr(yil):
    return f"esk_faaliyet_{yil}.txt"


_CARPAN = {"bin": 10 ** 3, "milyon": 10 ** 6, "milyar": 10 ** 9}


def dec(s):
    """Türkçe biçimli sayı metni -> Decimal ('1.234.567,89', '-32.360.272', '545 bin', '1 3')."""
    s = s.strip()
    eksi = s.startswith("-")
    s = s.lstrip("-").strip()
    carpan = 1
    m = re.fullmatch(r"(.+?) (bin|milyon|milyar)", s)
    if m:
        s, carpan = m.group(1), _CARPAN[m.group(2)]
    s = s.replace(" ", "").replace(".", "").replace(",", ".")
    d = Decimal(s) * carpan
    return -d if eksi else d


def jsayi(d):
    return int(d) if d == d.to_integral_value() else float(d)


def sayi(s):
    return jsayi(dec(s))


def yuvarla_tam(d):
    return d.quantize(Decimal(1), rounding=ROUND_HALF_UP)


# Şablon dili: düz metin birebir aranır; özel jetonlar:
#   {v} değer   {v1}..{v4} toplanacak bileşenler   {p} önceki yıl sütunu (çapraz denetim)
#   {pb} önceki yıl sütunu, en az iki binlik grubu olan büyük sayı (grafik etiketlerini dışarıda bırakır)
#   {vs} iç boşluklu sayı ("1 3")   {vb} "545 bin" biçimi   {n} herhangi bir sayı
#   {_} kısa boşluk (<=400 karakter)   {__} uzun boşluk (<=3000 karakter; tablo başlığı -> toplam satırı)
_SAYI = r"-?\d{1,3}(?:\.\d{3})+(?:,\d+)?|-?\d+(?:,\d+)?"


def _grup(ad):
    return rf"(?<![\d.,])(?P<{ad}>{_SAYI})(?!\d)"


_JETON = {
    "{v}": _grup("v"), "{p}": _grup("p"),
    "{pb}": r"(?<![\d.,])(?P<p>-?\d{1,3}(?:\.\d{3}){2,}(?:,\d+)?)(?!\d)",
    "{v1}": _grup("v1"), "{v2}": _grup("v2"), "{v3}": _grup("v3"), "{v4}": _grup("v4"),
    "{vs}": r"(?<![\d.,])(?P<v>\d(?: ?\d)+)(?!\d)",
    "{vb}": r"(?<![\d.,])(?P<v>\d+(?:,\d+)? (?:bin|milyon|milyar))",
    "{n}": rf"(?:{_SAYI})",
    "{_}": r".{0,400}?", "{__}": r".{0,3000}?",
}
_JETON_RX = re.compile("(" + "|".join(re.escape(j) for j in _JETON) + ")")


def derle(sablon):
    return re.compile("".join(_JETON.get(p, re.escape(p)) for p in _JETON_RX.split(sablon)))


class Hata(Exception):
    pass


def esles(dosya, sablon):
    t = metin(dosya)
    ms = list(derle(sablon).finditer(t))
    if not ms:
        raise Hata(f"eşleşme yok — {dosya}: {sablon[:110]}")
    imzalar = {tuple(sorted(m.groupdict().items())) for m in ms}
    if len(imzalar) > 1:
        raise Hata(f"çok anlamlı ({len(imzalar)} farklı değer) — {dosya}: {sablon[:110]}")
    return ms[0]


def say(dosya, kelime):
    return kucult(metin(dosya)).count(kucult(kelime))


# ---------------------------------------------------------------- seri tanımları
SERILER = {}
SPEC = []
BUL = {}


def seri(anahtar, birim, tanim, kapi=None):
    SERILER[anahtar] = {"birim": birim, "tanim": tanim, "kapi": kapi}


def D(anahtar, yil, sablon, dosya=None, **ek):
    SPEC.append(dict(seri=anahtar, yil=yil, sablon=sablon, dosya=dosya or fr(yil), **ek))


def S0(anahtar, yil, ifade, dosya=None, **ek):
    """Sıfır, kelimeyle ifade edilmiş (ör. 'ithal canlı hayvan alımı yapılmamıştır')."""
    SPEC.append(dict(seri=anahtar, yil=yil, sablon=ifade, sifir=ifade, dosya=dosya or fr(yil), **ek))


def DP(anahtar, yil, parcalar, **ek):
    """Uzak bileşenlerin toplamı: parcalar=[(dosya, şablon-{v}), ...]."""
    SPEC.append(dict(seri=anahtar, yil=yil, parcalar=parcalar, dosya=parcalar[0][0], **ek))


def B(anahtar, yillar, neden):
    for y in yillar:
        BUL.setdefault(anahtar, {})[str(y)] = neden


def R(a, b):
    return range(a, b + 1)


# ---- sık kullanılan sıfır ifadeleri (2019–2022: ithal canlı hayvan alımı yok)
SIFIR_CANLI = {
    2019: "2019 yılında ithal canlı hayvan alımının yapılmadığı görülmektedir",
    2020: "2020 yılında ithal canlı hayvan alımı yapılmamış olup",
    2021: "2021 yılında ithal canlı hayvan alımı yapılmamış olup",
    2022: "2022 yılında ithal canlı hayvan alımı yapılmamıştır.",
}
SIFIR_SUT = {
    2020: "süt regülasyon uygulama talimatı verilmemiştir",
    2022: "2022 yılında süt piyasalarında regülasyon ihtiyacı oluşmadığı için uygulanmamıştır.",
}
H17 = ("Kesimlik (Baş) Besilik (Baş) (Baş) T aze/Soğutulmuş kemiksiz sığır eti Don karkas sığır eti "
       "T aze/soğutulmuş karkas sığır eti ")
T25_16 = ("TAZE/ S OĞUTULMUŞ KARKAS TOPLAM AVRUPA BİRLİĞİ TAZE/SOĞUTULMUŞ KARKAS TOPLAM "
          "2016 YILI AYLARA GÖRE İTHAL EDİLEN KARKAS VE ET MİKTARI (Birim:ton)")
T23_15 = "2015 YILI KIRMIZI ET İTHALATIMIZ B.BAŞ BOSNA(Kg) AB(Kg) PARÇA TAZE KARKAS DON KARKAS DON KARKAS "
N_ITHAL_09 = "2009 raporunda 'ithal' kelimesi {} kez geçiyor; ithalat verisi yok."

# =============================================================== KAPI 2: İTHALAT
seri("ithal_kesimlik_sigir_bas", "baş",
     "İthal canlı kesimlik (kasaplık) sığır. 2016–2017 ithalat tablosu/verisi, 2018 ve 2023–2025 rapor "
     "metni; 2010–2012 Kurum alım tablosundaki ithal satırı (not alanına bakın).", kapi=2)
D("ithal_kesimlik_sigir_bas", 2010,
  "CANLI İTHAL ALIMLAR ADET CANLI KG. CANLI KG TUTAR (TL) KASAPLIK BÜYÜKBAŞ {v} 53.802.849 417 323.259.152,52",
  not_="Kurumun ithal canlı alımı (alım tablosu).")
D("ithal_kesimlik_sigir_bas", 2011, "Toplam İTHAL {v} 15.235.656 3.399.850 118.934.382,01",
  not_="Satır etiketi yalnız 'İTHAL'; kesimlik/besilik ayrımı yazmıyor. 2010'da aynı biçimli tabloda "
       "'Toplam İTHAL' kasaplık satırına (129.142) eşitti.")
D("ithal_kesimlik_sigir_bas", 2012, "Toplam İTHAL {v} 17.731.541 127.306.512,62",
  not_="Satır etiketi yalnız 'İTHAL'; kesimlik/besilik ayrımı yazmıyor (2011 notu gibi).")
D("ithal_kesimlik_sigir_bas", 2013, "SIĞIR İTHAL 61 26.291 192.031,87 {v} 0 0 0,00",
  not_="Hareket cetveli: yıl içi ithal sığır alımı 0; 61 baş önceki yıldan devir.")
D("ithal_kesimlik_sigir_bas", 2016, "KES İMLİK GENEL TO PLAM 71.500 303 826 2.309 2.334 22.172 5.357 3.880 {v}",
  not_="Tablo 26 (aylara göre ithalat, baş); 71.500 sözleşme/kontenjan sütunu. Alım tablosu 37.219 diyor (çelişkiler).")
D("ithal_kesimlik_sigir_bas", 2017, H17 + "{v} 505.446 193.794 4.160 10.605 8.817",
  not_="2017 ithalat verileri. Ek alım tablosu 94.711 diyor (çelişkiler).")
D("ithal_kesimlik_sigir_bas", 2018, "2018 yılı içerisinde;{_}{v} baş kesimlik sığır",
  not_="Alım tablosu dipnotu: ithal canlı kesimlik sığır alımlarına kurbanlık dahil.")
for _y in SIFIR_CANLI:
    S0("ithal_kesimlik_sigir_bas", _y, SIFIR_CANLI[_y])
D("ithal_kesimlik_sigir_bas", 2023,
  "Güney Amerika ülkelerinden {v1} baş canlı kesimlik sığır, Avrupa ülkelerinden ise {v2} baş canlı kesimlik sığır tedarik edilmiştir",
  not_="Raporda toplam yazmıyor; iki menşe toplanmıştır. Fiil 'tedarik'.")
D("ithal_kesimlik_sigir_bas", 2024,
  "Güney Amerika ülkelerinden 58.610 baş, Avrupa ülkelerinden ise 11.952 baş olmak üzere toplam {v} baş kesimlik hayvan")
D("ithal_kesimlik_sigir_bas", 2025, "Güney Amerika ülkelerinden {v} baş canlı kesimlik sığır ithalatı")
B("ithal_kesimlik_sigir_bas", [2009], N_ITHAL_09.format(say(fr(2009), "ithal")))
B("ithal_kesimlik_sigir_bas", [2014], "Alım tablosunda (Tablo 14) ithal canlı satırı yok; yılın tek ithal kalemi taze kemiksiz et (kg).")
B("ithal_kesimlik_sigir_bas", [2015], "Alım tablosunda (Tablo 13) ithal canlı satırı yok; ithalat tablosu (Tablo 23) yalnız et.")

seri("ithal_besilik_sigir_bas", "baş",
     "İthal canlı besilik sığır (üreticiye verilmek üzere).", kapi=2)
D("ithal_besilik_sigir_bas", 2010, "BESİLİK BÜYÜKBAŞ {v} 899.750 287 5.630.362,85",
  not_="Kurumun ithal canlı alım tablosu ('CANLI İTHAL ALIMLAR').")
D("ithal_besilik_sigir_bas", 2016, "BES İLİK GENEL TO PLAM 368.550 0 0 16.795 17.243 42.677 66.316 130.047 {v}",
  not_="Tablo 26 (aylara göre ithalat); 368.550 sözleşme/kontenjan sütunu. Alım tablosu 273.177 diyor (çelişkiler).")
D("ithal_besilik_sigir_bas", 2017, H17 + "90.726 {v} 193.794 4.160 10.605 8.817",
  not_="2017 ithalat verileri. Ek alım tablosu 539.817 diyor (çelişkiler).")
D("ithal_besilik_sigir_bas", 2018, "baş kesimlik sığır{_}{v} baş besilik sığır")
S0("ithal_besilik_sigir_bas", 2019, SIFIR_CANLI[2019])
S0("ithal_besilik_sigir_bas", 2020, "Kurumumuz tarafından 2020 yılında üreticilere yönelik besilik hayvan ithalatı ve sözleşme yapılmamıştır.")
S0("ithal_besilik_sigir_bas", 2021, SIFIR_CANLI[2021])
S0("ithal_besilik_sigir_bas", 2022, SIFIR_CANLI[2022])
D("ithal_besilik_sigir_bas", 2024, "11.131 farklı üreticiye toplamda yaklaşık {vb} baş besilik hayvan tedarik edilmiştir",
  yaklasik=True, not_="'yaklaşık 545 bin'; fiil 'tedarik'. Aynı yıl ithalat yetkisi ESK'ya verildi (olaylar).")
D("ithal_besilik_sigir_bas", 2025, "besici/üreticilere verilmek üzere {v} baş besilik sığır ithalatı")
B("ithal_besilik_sigir_bas", [2009], N_ITHAL_09.format(say(fr(2009), "ithal")))
B("ithal_besilik_sigir_bas", [2011, 2012], "Alım tablosunda yalnız 'İTHAL' satırı var; besilik ayrımı yazmıyor.")
B("ithal_besilik_sigir_bas", [2013], "Hareket cetvelinde yalnız 'SIĞIR İTHAL' satırı (yıl içi alım 0); besilik ayrımı yok.")
B("ithal_besilik_sigir_bas", [2014, 2015], "Alım ve ithalat tablolarında canlı ithal satırı yok.")
B("ithal_besilik_sigir_bas", [2023],
  "Baş sayısı verilmiyor. Rapor yalnız depremzedelere dağıtılan 1.600 baş 'tedarik edilen' besilik sığırdan söz ediyor "
  "(menşe yazmıyor); 2024 raporu Tablo 7'de 2023 için ton cinsinden ithal besilik alımı var.")

seri("ithal_damizlik_sigir_bas", "baş",
     "İthal damızlık sığır; alıcı kurum not alanında (TİGEM, TÜKETBİR).", kapi=2)
D("ithal_damizlik_sigir_bas", 2024, "Damızlık Düve Temini İşbirliği Protokolü” kapsamında {v} baş damızlık hayvan",
  not_="TİGEM ile protokol kapsamında teslim. Cümlede 'ithal' kelimesi yok; 2025 raporu Tablo 7'de 2024 için "
       "'Büyükbaş (İthal Damızlık)' alım tutarı var (474.345.806 TL).")
D("ithal_damizlik_sigir_bas", 2025, "1985 baş damızlık sığır olmak üzere toplam {v} baş damızlık sığır ithalatı",
  not_="TİGEM'e 20.772 + TÜKETBİR'e 1985 (kaynakta binlik ayraçsız) baş; bileşen toplamı 22.757 (çelişkiler).")
B("ithal_damizlik_sigir_bas", R(2009, 2023),
  "Raporda damızlık sığır ithalatı için baş sayısı yok (2010 tarife kontenjanı kararları 'damızlık olmayan' sığır içindir).")

seri("ithal_kesimlik_kucukbas_bas", "baş", "İthal canlı kesimlik (kasaplık) küçükbaş (koyun/kuzu).", kapi=2)
D("ithal_kesimlik_kucukbas_bas", 2017, H17 + "90.726 505.446 {v} 4.160 10.605 8.817",
  not_="2017 raporu: 'kasaplık küçükbaş ithalatına başlanmıştır'.")
D("ithal_kesimlik_kucukbas_bas", 2018, "{v} baş küçükbaş koyun/kuzu")
for _y in SIFIR_CANLI:
    S0("ithal_kesimlik_kucukbas_bas", _y, SIFIR_CANLI[_y])
B("ithal_kesimlik_kucukbas_bas", R(2009, 2016), "Küçükbaş ithalatı geçmiyor (2017 raporu ithalata 2017'de başlandığını yazıyor).")
B("ithal_kesimlik_kucukbas_bas", R(2023, 2025), "Raporda küçükbaş ithalatı için sayı yok.")

seri("ithal_kemiksiz_sigir_eti_ton", "ton",
     "İthal taze/soğutulmuş kemiksiz (parça) sığır eti, rapordaki ton rakamı.", kapi=2)
D("ithal_kemiksiz_sigir_eti_ton", 2016,
  "TAZE KEMİKS İZ S IĞIR ETİ BOSNA HERS EK 5.700 1.035 736 794 608 841 862 786 {v} " + T25_16,
  not_="Tablo 25, Bosna-Hersek; 5.700 sözleşme miktarı, son sütun toplam.")
D("ithal_kemiksiz_sigir_eti_ton", 2017, H17 + "90.726 505.446 193.794 {v} 10.605 8.817")
D("ithal_kemiksiz_sigir_eti_ton", 2018, "baş küçükbaş koyun/kuzu{_}{v} ton taze/soğutulmuş kemiksiz sığır eti")
D("ithal_kemiksiz_sigir_eti_ton", 2019, "2019 yılı içerisinde {v} ton taze/soğutulmuş kemiksiz sığır eti ithalatı gerçekleştirilmiştir")
D("ithal_kemiksiz_sigir_eti_ton", 2020, "Sırbistan’dan 1.570 ton olmak üzere toplam {v} ton taze/soğutulmuş kemiksiz sığır eti ithalatı",
  not_="Aynı rapor '4.012 ton ithal mezbuh alım' da diyor (çelişkiler).")
D("ithal_kemiksiz_sigir_eti_ton", 2021, "Bosna Hersek’ten yaklaşık {v} ton taze/soğutulmuş kemiksiz sığır eti ithalatı", yaklasik=True)
D("ithal_kemiksiz_sigir_eti_ton", 2022, "Bosna Hersek’den {v} ton Taze/Soğutulmuş Kemiksiz Sığır Eti tedarik edilmiştir.",
  not_="Fiil 'tedarik'; alım tablosunda 'İTHAL MEZBUH' 0 (çelişkiler).")
D("ithal_kemiksiz_sigir_eti_ton", 2023, "Bosna Hersek ’ten 801 ton olmak üzere {v} ton taze/soğutulmuş kemiksiz sığır eti",
  not_="Bileşenler 3.481 + 801 (çelişkiler).")
D("ithal_kemiksiz_sigir_eti_ton", 2024, "Ukrayna’dan 796 ton olmak üzere {v} ton taze/soğutulmuş kemiksiz sığır eti")
D("ithal_kemiksiz_sigir_eti_ton", 2025, "toplam {v} ton taze/soğutulmuş kemiksiz sığır eti ve 49.978 ton")
B("ithal_kemiksiz_sigir_eti_ton", [2009], N_ITHAL_09.format(say(fr(2009), "ithal")))
B("ithal_kemiksiz_sigir_eti_ton", R(2010, 2013),
  "Ton cinsinden et ithalatı verilmiyor; alım tablolarında ithal gövde/mezbuh sığır kg olarak var (ithal_mezbuh_alim_kg).")
B("ithal_kemiksiz_sigir_eti_ton", [2014, 2015], "Raporda kg cinsinden: ithal_kemiksiz_sigir_eti_kg serisine bakın.")

seri("ithal_karkas_sigir_eti_ton", "ton",
     "İthal karkas sığır eti (taze/soğutulmuş; 2023–2025 'çeyrek karkas'; 2017'de don + taze toplamı), ton.", kapi=2)
D("ithal_karkas_sigir_eti_ton", 2016, "15.000 0 1.129 1.508 1.332 1.648 1.658 2.002 {v} TAZE KEMİKS İZ S IĞIR ETİ BOSNA HERS EK 5.700{_}" + T25_16,
  not_="Tablo 25: satır etiketleri metinde sayılardan sonra geliyor; 9.277 aylık değerlerin toplamı olan "
       "'TAZE/SOĞUTULMUŞ KARKAS TOPLAM' satırıdır (15.000 sözleşme).")
D("ithal_karkas_sigir_eti_ton", 2017, H17 + "90.726 505.446 193.794 4.160 {v1} {v2}",
  not_="Don karkas (10.605) + taze/soğutulmuş karkas (8.817) toplanmıştır.")
D("ithal_karkas_sigir_eti_ton", 2018, "ton taze/soğutulmuş kemiksiz sığır eti{_}{v} ton taze/soğutulmuş karkas sığır eti")
D("ithal_karkas_sigir_eti_ton", 2023, "ve {v} ton taze/soğutulmuş çeyrek karkas sığır eti")
D("ithal_karkas_sigir_eti_ton", 2024, "ile {v} ton taze/soğutulmuş çeyrek karkas sığır eti ithalatı")
D("ithal_karkas_sigir_eti_ton", 2025, "kemiksiz sığır eti ve {v} ton taze/soğutulmuş çeyrek karkas sığır eti ithalatı")
B("ithal_karkas_sigir_eti_ton", [2009], N_ITHAL_09.format(say(fr(2009), "ithal")))
B("ithal_karkas_sigir_eti_ton", R(2010, 2013), "Ton cinsinden et ithalatı verilmiyor (ithal_mezbuh_alim_kg).")
B("ithal_karkas_sigir_eti_ton", [2014], "2014 et ithalatı yalnız taze kemiksiz (kg).")
B("ithal_karkas_sigir_eti_ton", [2015], "Raporda kg cinsinden: ithal_karkas_sigir_eti_kg serisine bakın.")
B("ithal_karkas_sigir_eti_ton", R(2019, 2022), "Raporda karkas et ithalatı geçmiyor; yalnız kemiksiz et.")

seri("ithal_kemiksiz_sigir_eti_kg", "kg", "İthal taze kemiksiz/parça sığır eti, kg (yalnız kg veren 2014–2015 tabloları).", kapi=2)
D("ithal_kemiksiz_sigir_eti_kg", 2014, "Taze Kemiksiz 06.11.2014 370 356.903 Toplam 730 {v}",
  not_="Tablo 25: 26.09.2014 ve 06.11.2014 teslimleri; 730 sütunu ikinci bir miktar (birimi metinde yok).")
D("ithal_kemiksiz_sigir_eti_kg", 2015, T23_15 + "{v} 407.737,00 2.004.515,00 8.708.665,80",
  not_="Tablo 23 sütun eşlemesi sıradan çıkarıldı: Bosna parça | Bosna taze karkas | Bosna don karkas | AB don karkas.")
B("ithal_kemiksiz_sigir_eti_kg", [y for y in YILLAR if y not in (2014, 2015)],
  "Bu seri yalnız kg veren 2014–2015 ithalat tabloları içindir; diğer yıllar ton serisinde.")

seri("ithal_karkas_sigir_eti_kg", "kg", "İthal karkas sığır eti, kg (2015 Tablo 23: Bosna taze + Bosna don + AB don karkas).", kapi=2)
D("ithal_karkas_sigir_eti_kg", 2015, T23_15 + "6.327.067,05 {v1} {v2} {v3}",
  not_="Sütun eşlemesi sıradan çıkarıldı (bkz. ithal_kemiksiz_sigir_eti_kg 2015).")
B("ithal_karkas_sigir_eti_kg", [y for y in YILLAR if y != 2015],
  "Bu seri yalnız kg veren 2015 ithalat tablosu içindir; diğer yıllar ton serisinde.")

seri("ithal_mezbuh_alim_kg", "kg",
     "Kurum alım tablolarında ithal mezbuh (gövde/parça) sığır eti alımı, kg. İthalat değil, Kurumun alımı.", kapi=2)
D("ithal_mezbuh_alim_kg", 2010, "GÖVDE SIĞIR (İTHAL) 12.229 {v} 39.177.724,02")
D("ithal_mezbuh_alim_kg", 2011, "İTHAL MEZBUH SIĞIR{__}Toplam SIĞIR 13.263 {v} 42.289.347,51")
D("ithal_mezbuh_alim_kg", 2012, "İTHAL MEZBUH SIĞIR{__}TOPLAM SIĞIR 9.159 {v} 29.019.795,93")
D("ithal_mezbuh_alim_kg", 2014,
  "Tablo 16: 2014 Yılı İthal Mezbuh Alımlar Ayrım Alım Şekli Baş Adet Et Kg Tutar (TL) B. Baş Parça - {v} 9.744.417,84")
D("ithal_mezbuh_alim_kg", 2016, "Toplam İthal Mezbuh 28.103 {v} 206.946.233",
  not_="Gövde 9.078.693 + parça 5.662.485.")
D("ithal_mezbuh_alim_kg", 2018, "Toplam İTHAL MEZBUH 94.115 {v} 950.452.407,90",
  not_="Gövde 33.079.280 + parça 9.682.022.")
D("ithal_mezbuh_alim_kg", 2019, "İTHAL MEZBUH B.BAŞ SIĞIR PARÇA {v} 79.035.653")
D("ithal_mezbuh_alim_kg", 2020, "İTHAL MEZBUH B.BAŞ SIĞIR {v} 163.611.727")
D("ithal_mezbuh_alim_kg", 2022, "İTHAL MEZBUH B.BAŞ SIĞIR {v} 0 KURBANLIK B.BAŞ 5.000",
  not_="Tabloda 0; aynı rapor 398 ton kemiksiz et tedarikinden söz ediyor (çelişkiler).")
D("ithal_mezbuh_alim_kg", 2023, "İthal Mezbuh Büyükbaş Sığır {v} Kurbanlık Büyükbaş 1.800")
D("ithal_mezbuh_alim_kg", 2024, "(Gövde/Parça) {v} Kurbanlık Büyükbaş 2.000")
D("ithal_mezbuh_alim_kg", 2025, "İthal Mezbuh Büyükbaş Sığır (Gövde/Parça) - {v}",
  not_="Aynı sayfada 'yaklaşık 57.211 ton' yazıyor (çelişkiler).")
B("ithal_mezbuh_alim_kg", [2009], N_ITHAL_09.format(say(fr(2009), "ithal")))
B("ithal_mezbuh_alim_kg", [2013], "Hareket cetvelinde ithal mezbuh satırı yok.")
B("ithal_mezbuh_alim_kg", [2015], "Mezbuh alım tablosunda (Tablo 14) ithal satırı yok; ithalat kg olarak Tablo 23'te.")
B("ithal_mezbuh_alim_kg", [2017], "Kurum alım tablosu metinde yok (görsel olarak basılmış).")
B("ithal_mezbuh_alim_kg", [2021],
  "Alım tablosunda 'İTHAL MEZBUH' satırı boş; metin '1.202.987 ton (kemiksiz lop et)' diyor, birim hatalı (çelişkiler).")

# =============================================================== KAPI 1: YURT İÇİ ALIM
seri("yurtici_buyukbas_alim_bas", "baş",
     "Kurumun yurt içinden büyükbaş alımı (canlı/et kg üzerinden). Manda, kurban, mezbuh kapsamı yıla göre "
     "değişir; not alanına bakın.", kapi=1)
D("yurtici_buyukbas_alim_bas", 2009, "Genel Toplam {v} 15.714.174 153.597.988 2009 yılında 62.383 adet büyükbaş alınmış",
  not_="Mezbuh (2.985 baş) ve manda (240) dahil; kurban hariç (kurbanla 70.049).")
D("yurtici_buyukbas_alim_bas", 2010, "ET KG. ÜZERİNDEN ALIMLAR ADET ET KG KARKAS KG TUTAR (TL) BÜYÜKBAŞ {v} 8.241.009",
  not_="Et kg üzerinden serbest alım; kombina toplamı 31.482 (çelişkiler).")
D("yurtici_buyukbas_alim_bas", 2011, "Toplam SERBEST {v} 13.639.133 11.345.755 148.942.337,41", not_="'SERBEST' (yerli) alım satırı.")
D("yurtici_buyukbas_alim_bas", 2012, "Toplam SERBEST {v} 27.801.568 17.172.140 230.105.062,09", not_="'SERBEST' (yerli) alım satırı.")
D("yurtici_buyukbas_alim_bas", 2013, "SERBEST 0 0 0,00 {v} 38.466.374 22.462.309 331.993.013,20",
  not_="Hareket cetveli, sığır; manda (106 baş) ayrı satırda.")
D("yurtici_buyukbas_alim_bas", 2014, "Toplam B. Baş {v} 24.376.027 420.000.441,90",
  not_="Tablo 14 dipnotu: kurban alımları hariç, manda dahil.")
D("yurtici_buyukbas_alim_bas", 2015, "Toplam B. Baş {v} 14.963.343 314.781.896",
  not_="Serbest 8.945 + sözleşmeli 51.623; kurban hariç, manda dahil.")
D("yurtici_buyukbas_alim_bas", 2016, "Toplam B.Baş {v} 22.604.443 37.262.067 522.428.657", not_="Kurum alımı (tosun, inek, düve, manda, öküz).")
D("yurtici_buyukbas_alim_bas", 2018, "Toplam B.BAŞ {v} 49.426.850 80.816.939 1.357.594.544,13", not_="Kurum alımı (manda dahil).")
D("yurtici_buyukbas_alim_bas", 2019, "KURUM B.BAŞ SIĞIR BAŞ {v} 75.506.625 2.175.821.781", not_="Yalnız sığır; manda 505 baş ayrı satırda.")
D("yurtici_buyukbas_alim_bas", 2020, "KURUM B.BAŞ SIĞIR MANDA {v}* 8.298.802", not_="Yıldızlı dipnot: kurbanlık alımlar dahil.")
D("yurtici_buyukbas_alim_bas", 2021, "KURUM B.BAŞ SIĞIR, MANDA {v} 6.910.710 13.209.921 202.649.408", not_="Dipnot: kurbanlık alımlar dahil.")
D("yurtici_buyukbas_alim_bas", 2022, "KURUM B.BAŞ SIĞIR, MANDA {v} 13.407.609 1.067.793.857")
D("yurtici_buyukbas_alim_bas", 2023, "Kurum Büyükbaş Sığır, Manda {v} 12.070.608")
D("yurtici_buyukbas_alim_bas", 2024, "Kurum Büyükbaş Sığır, Manda {v} 4.290.344", not_="Tablo notu: Kızılay için üretilen emtialar dahil edilmemiştir.")
D("yurtici_buyukbas_alim_bas", 2025, "Kurum Büyükbaş Sığır, Manda {v} 5.175.876")
B("yurtici_buyukbas_alim_bas", [2017], "Kurum alım tablosu metinde yok (görsel olarak basılmış).")

seri("yurtici_buyukbas_alim_et_kg", "kg", "Yurt içi büyükbaş alımı, sütun başlığı 'et kg' olan tablolar.", kapi=1)
D("yurtici_buyukbas_alim_et_kg", 2010, "ET KG. ÜZERİNDEN ALIMLAR ADET ET KG KARKAS KG TUTAR (TL) BÜYÜKBAŞ 31.492 {v} 262")
D("yurtici_buyukbas_alim_et_kg", 2014, "Toplam B. Baş 102.431 {v} 420.000.441,90", not_="Tablo 14 (Baş Adet / Et Kg / Tutar).")
D("yurtici_buyukbas_alim_et_kg", 2015, "Ayrım Alım Şekli Baş Adet Et Kg Tutar (TL){_}Toplam B. Baş 60.568 {v} 314.781.896")
D("yurtici_buyukbas_alim_et_kg", 2021, "TOPLAM ET (kg) TOPLAM SICAK TARTIM (kg) TOPLAM TUTAR KURUM B.BAŞ SIĞIR, MANDA 32.511 {v} 13.209.921")
B("yurtici_buyukbas_alim_et_kg", [2009, 2011, 2012, 2013, 2016, 2018, 2019, 2020],
  "Tabloda kg sütununun türü (et/canlı/karkas) metinden kesin okunamıyor ya da hücre eksik; birleştirilmedi.")
B("yurtici_buyukbas_alim_et_kg", [2017], "Kurum alım tablosu metinde yok (görsel).")
B("yurtici_buyukbas_alim_et_kg", R(2022, 2025), "Bu yıllarda tablo 'sıcak tartım karkas kg' veriyor (ayrı seri).")

seri("yurtici_buyukbas_alim_sicak_karkas_kg", "kg", "Yurt içi büyükbaş alımı, 'sıcak tartım karkas' kg.", kapi=1)
D("yurtici_buyukbas_alim_sicak_karkas_kg", 2022, "TOPLAM SICAK TARTIM KARKAS (kg) TOPLAM TUTAR KURUM B.BAŞ SIĞIR, MANDA 44.902 {v}")
D("yurtici_buyukbas_alim_sicak_karkas_kg", 2023, "Toplam Sıcak Tartım Karkas (Kg) Kurum Büyükbaş Sığır, Manda 43.516 {v}")
D("yurtici_buyukbas_alim_sicak_karkas_kg", 2024, "Toplam Sıcak Tartım Karkas (Kg) Kurum Büyükbaş Sığır, Manda 16.309 {v}")
D("yurtici_buyukbas_alim_sicak_karkas_kg", 2025, "Toplam Sıcak Tartım Karkas (Kg) Kurum Büyükbaş Sığır, Manda 19.912 {v}")
B("yurtici_buyukbas_alim_sicak_karkas_kg", R(2009, 2020), "Tabloda 'sıcak tartım karkas' sütunu yok.")
B("yurtici_buyukbas_alim_sicak_karkas_kg", [2021],
  "2021 tablosunda 'TOPLAM SICAK TARTIM (kg)' var ama başlıkta 'karkas' yok; tanım farklı olabileceğinden birleştirilmedi.")

seri("yurtici_kucukbas_alim_bas", "baş", "Kurumun yurt içinden küçükbaş alımı (koyun, kuzu, toklu, keçi).", kapi=1)
D("yurtici_kucukbas_alim_bas", 2009, "Genel Toplam {v} 235.829 3.173.574 Küçükbaş alımlarımızda mezbuh alım dâhil",
  not_="Mezbuh alım dahil.")
D("yurtici_kucukbas_alim_bas", 2010, "KÜÇÜKBAŞ {v} 104.655 29 1.884.133,05")
D("yurtici_kucukbas_alim_bas", 2011, "Toplam {v} 651.569 330.432 6.023.260,50")
D("yurtici_kucukbas_alim_bas", 2012, "KOYUN {v1} 568.126 275.403 4.569.118,00{__}KUZU {v2} 51.060 32.596 589.834,00 619.186 307.999 5.158.952,00 TOPLAM KÜÇÜKBAŞ",
  not_="Tabloda baş toplamı yok; koyun + kuzu toplanmıştır.")
D("yurtici_kucukbas_alim_bas", 2013, "G.Koyun {v1} 413.749{_}G.Kuzu {v2} 60.010 18,88",
  not_="Hareket cetveli; koyun + kuzu toplanmıştır.")
D("yurtici_kucukbas_alim_bas", 2014, "K. Baş Et Kg {v} 1.040.577 17.774.308,95")
D("yurtici_kucukbas_alim_bas", 2015, "K. Baş Serbest + Sözleşmeli {v} 2.666.571 49.008.402")
D("yurtici_kucukbas_alim_bas", 2016, "Toplam K.Baş {v} 671.625 1.387.309 14.031.654")
D("yurtici_kucukbas_alim_bas", 2018, "Toplam K.BAŞ {v} 31.481 63.431")
D("yurtici_kucukbas_alim_bas", 2019, "K.BAŞ BAŞ {v} 8.051 177.273")
D("yurtici_kucukbas_alim_bas", 2020, "K.BAŞ {v} 15.940 493.123")
D("yurtici_kucukbas_alim_bas", 2021, "K.BAŞ {v} 310.146 615.007 12.878.602")
D("yurtici_kucukbas_alim_bas", 2022, "K.BAŞ {v} 1.932.985 143.516.667")
D("yurtici_kucukbas_alim_bas", 2023, "Küçükbaş {v} 925.649 Kanatlı")
D("yurtici_kucukbas_alim_bas", 2024, "Küçükbaş {v} 285.390 Kanatlı")
D("yurtici_kucukbas_alim_bas", 2025, "Küçükbaş {v} 212.127 Kanatlı")
B("yurtici_kucukbas_alim_bas", [2017], "Kurum alım tablosu metinde yok (görsel).")

seri("yurtici_kanatli_alim_adet", "adet", "Kurumun kanatlı (tavuk) alımı, tablo başlığı 'BAŞ (adet)'.", kapi=1)
D("yurtici_kanatli_alim_adet", 2019, "KANATLI BAŞ {v} 9.736.469 12.933.650 78.044.827")
D("yurtici_kanatli_alim_adet", 2020, "KANATLI TAVUK {v} 7.419.451 9.928.296 66.268.637")
D("yurtici_kanatli_alim_adet", 2021, "KANATLI TAVUK {v} 9.549.317 12.560.193 121.795.860")
D("yurtici_kanatli_alim_adet", 2022, "KANATLI TAVUK {v} 12.988.365 407.775.311")
D("yurtici_kanatli_alim_adet", 2023, "Kanatlı Tavuk {v} 18.312.145")
D("yurtici_kanatli_alim_adet", 2024, "Kanatlı Tavuk {v} 12.769.443")
D("yurtici_kanatli_alim_adet", 2025, "Kanatlı Tavuk {v} 9.157.684")
B("yurtici_kanatli_alim_adet", R(2009, 2018), "Kanatlı satırı ya yok ya da sütun başlığı (adet/kg) metinde okunamıyor.")

seri("kurum_kurbanlik_alim_bas", "baş",
     "Kurumun kendi kurbanlık alımı (2009'da adak dahil). Bayram sonrası satılamayan hayvan alımı DEĞİLDİR.", kapi=1)
D("kurum_kurbanlik_alim_bas", 2009, "Toplam ADAK KURBANI 277 50.372 515.588 Genel Toplam {v} 1.084.832 12.308.848",
  not_="Kurban 7.389 + adak kurbanı 277.")
D("kurum_kurbanlik_alim_bas", 2014, "KURBANLIK ALIMLARIMIZ{__}Toplam {v} 399 6.851")
D("kurum_kurbanlik_alim_bas", 2015, "YOZGAT G. Sığır 1.230 183 149,03 4.775 26,05 TOPLAM {v} 411 9.780",
  not_="Tablo başlığı metinde yok; kurbanlık olduğu toplam eşitliğinden okunmuştur (öz denetimde sınanır): "
       "kurban hariç alım 60.568 + 2.703 = kurbanlık dahil tablodaki sığır 63.119 + manda 152.")
D("kurum_kurbanlik_alim_bas", 2016, "KURBANLIK ALIMLARIMIZ{__}TOPLAM {v} 1.196.509 15.951.109,00")
D("kurum_kurbanlik_alim_bas", 2017, "Toplam Kurbanlık B.Baş {v} 1.828.268 25.717.153")
for _y in (2010, 2011, 2012, 2013, 2019, 2025):
    B("kurum_kurbanlik_alim_bas", [_y],
      f"Kurbanlık alım sayısı verilmiyor ('kurban' {say(fr(_y), 'kurban')} kez geçiyor).")
B("kurum_kurbanlik_alim_bas", [2018], "Alım tablosu dipnotu: kurbanlık, ithal canlı kesimlik sığır alımına dahil edilmiş; ayrı sayı yok.")
B("kurum_kurbanlik_alim_bas", R(2020, 2024), "Yalnız Kızılay adına vekâletle kurban alımı var (kizilay_vekaletle_kurban_bas).")

seri("kizilay_vekaletle_kurban_bas", "adet", "Türk Kızılay adına vekâletle kurban kampanyası için alınan kurbanlık.", kapi=1)
D("kizilay_vekaletle_kurban_bas", 2020, "Türk Kızılay Genel Müdürlüğü adına {v} adet Kurbanlık alımı")
D("kizilay_vekaletle_kurban_bas", 2021, "Kızılay adına {v} adet Kurbanlık hayvan temin edilerek")
D("kizilay_vekaletle_kurban_bas", 2022, "Türk Kızılay Genel Müdürlüğü adına {v} adet Kurbanlık alımı")
D("kizilay_vekaletle_kurban_bas", 2023, "Türk Kızılay Genel Müdürlüğü adına {v} adet Kurbanlık alımı")
D("kizilay_vekaletle_kurban_bas", 2024, "Kızılay adına {v} adet kurbanlık büyükbaş hayvan temin edilerek")
for _y in list(R(2009, 2019)) + [2025]:
    B("kizilay_vekaletle_kurban_bas", [_y], f"Kızılay adına kurbanlık alımı geçmiyor ('kızılay' {say(fr(_y), 'kızılay')} kez geçiyor).")

seri("sut_regulasyon_cig_sut_ton", "ton",
     "Süt regülasyonu kapsamında süt tozuna işlenmek üzere alınan/gönderilen çiğ süt.", kapi=1)
D("sut_regulasyon_cig_sut_ton", 2016, "yaklaşık olarak {vb} ton çiğ süt alımı", yaklasik=True)
D("sut_regulasyon_cig_sut_ton", 2018, "yaklaşık {v} ton süt gönderilmiştir. 17 farklı tesiste", yaklasik=True)
D("sut_regulasyon_cig_sut_ton", 2019, "yaklaşık {v} ton süt gönderilmiştir. 17 farklı tesiste", yaklasik=True)
S0("sut_regulasyon_cig_sut_ton", 2020, SIFIR_SUT[2020])
D("sut_regulasyon_cig_sut_ton", 2021, "yaklaşık {v} ton süt gönderilmiştir", yaklasik=True)
S0("sut_regulasyon_cig_sut_ton", 2022, SIFIR_SUT[2022])
D("sut_regulasyon_cig_sut_ton", 2023, "yaklaşık {v} ton süt gönderilmiştir. 15 farklı tesiste", yaklasik=True)
B("sut_regulasyon_cig_sut_ton", R(2009, 2015), "Süt regülasyonu yok; ilk resmi müdahale alımı 24.03.2016 (2016 raporu).")
B("sut_regulasyon_cig_sut_ton", [2017], "Çiğ süt miktarı verilmiyor; yalnız süt tozu alımı var.")
B("sut_regulasyon_cig_sut_ton", [2024, 2025], "Regülasyon için çiğ süt miktarı verilmiyor; yalnız ürün (süt tozu/krema/tereyağı) alımı var.")

seri("sut_regulasyon_yagsiz_sut_tozu_kg", "kg", "Süt regülasyonu kapsamında satın alınan yağsız süt tozu.", kapi=1)
D("sut_regulasyon_yagsiz_sut_tozu_kg", 2016, "SÜT TOZU ALIM TABLOSU{__}TOPLAM {v} 178.301.095,30",
  not_="2016 regülasyonunda 20.072 ton üretimin 18.766 tonu 2016'da alındı, 1.306 tonu 2017'ye kaldı.")
D("sut_regulasyon_yagsiz_sut_tozu_kg", 2017, "2017 YILI SÜT TOZU ALIMLARI{__}Genel Toplam {v} 508.710.369")
D("sut_regulasyon_yagsiz_sut_tozu_kg", 2018, "SİNCAN 8.514.125 89.202.040 GENEL TOPLAM {v} 148.637.247",
  not_="Metin 'yaklaşık 14.153 ton' diyor (çelişkiler).")
D("sut_regulasyon_yagsiz_sut_tozu_kg", 2019, "SİNCAN 6.982.100 90.633.505 Toplam {v} 140.819.114,75")
S0("sut_regulasyon_yagsiz_sut_tozu_kg", 2020, SIFIR_SUT[2020])
D("sut_regulasyon_yagsiz_sut_tozu_kg", 2021, "toplam yağsız süt tozu miktarı {v} kg")
S0("sut_regulasyon_yagsiz_sut_tozu_kg", 2022, SIFIR_SUT[2022])
D("sut_regulasyon_yagsiz_sut_tozu_kg", 2023, "Sincan Et Kombinası Müdürlüğü Yağsız Süt Tozu 1.528.375 kg TOPLAM {v} kg")
D("sut_regulasyon_yagsiz_sut_tozu_kg", 2024, "Sincan Et Kombinası Müdürlüğü Yağsız Süt Tozu 2.699.825 kg TOPLAM {v} kg")
D("sut_regulasyon_yagsiz_sut_tozu_kg", 2025, "Genel Toplam {v} 3.673.946 4.369.865",
  not_="Tablo 27 (süt tozu | krema | tereyağı). Performans bölümü 34.020.890 kg diyor (çelişkiler).")
B("sut_regulasyon_yagsiz_sut_tozu_kg", R(2009, 2015), "Süt regülasyonu yok; ilk resmi müdahale alımı 24.03.2016 (2016 raporu).")

seri("sut_regulasyon_krema_kg", "kg", "Süt regülasyonu kapsamında satın alınan %65'lik pastörize krema.", kapi=1)
D("sut_regulasyon_krema_kg", 2019, "2019 % 65’lik Pastörize Krema DENİZLİ {v} 339.498",
  not_="Tablo 20; metnin bir yerinde 18.816 kg yazıyor (çelişkiler).")
S0("sut_regulasyon_krema_kg", 2020, SIFIR_SUT[2020])
D("sut_regulasyon_krema_kg", 2021, "%65’lik pastörize krema miktarı {v} kg")
S0("sut_regulasyon_krema_kg", 2022, SIFIR_SUT[2022])
D("sut_regulasyon_krema_kg", 2025, "Genel Toplam 34.926.356 {v} 4.369.865")
B("sut_regulasyon_krema_kg", R(2009, 2018), "Krema alımı yok; ilk krema alımı 2019 (2019 raporu: 'ilk defa').")
B("sut_regulasyon_krema_kg", [2023, 2024], "Krema alım miktarı verilmiyor.")

seri("sut_regulasyon_tereyag_kg", "kg", "Süt regülasyonu kapsamında satın alınan tereyağı.", kapi=1)
S0("sut_regulasyon_tereyag_kg", 2020, SIFIR_SUT[2020])
S0("sut_regulasyon_tereyag_kg", 2022, SIFIR_SUT[2022])
D("sut_regulasyon_tereyag_kg", 2025, "Genel Toplam 34.926.356 3.673.946 {v}")
B("sut_regulasyon_tereyag_kg", [y for y in YILLAR if y not in (2020, 2022, 2025)], "Tereyağı alımı geçmiyor (yalnız 2025 tablosunda).")

seri("cig_sut_alim_litre", "litre", "Kurumun kendi süt işletmesi için çiğ süt alımı (serbest + sözleşmeli).", kapi=1)
D("cig_sut_alim_litre", 2022, "SERBEST ÇİĞ SÜT 270.459 SÖZLEŞMELİ ÇİĞ SÜT 1.643.184 TOPLAM {v}")
D("cig_sut_alim_litre", 2023, "toplamda {v} litre çiğ süt alınmıştır")
D("cig_sut_alim_litre", 2024, "toplamda {v} litre çiğ süt alınmıştır")
D("cig_sut_alim_litre", 2025, "{v} litre çiğ süt alınmıştır")
B("cig_sut_alim_litre", R(2009, 2021),
  "Litre cinsinden çiğ süt alımı yok (Yozgat Süt İşletmesi üretime 19.01.2022'de başladı — 2022 raporu).")

# =============================================================== İKİ KAPI, PARA CİNSİNDEN
seri("ic_alim_tutari_tl", "TL", "Alım faaliyetleri tablosu, 'İç Alım Toplamı' (gerçekleşen; hammadde + malzeme).", kapi=1)
seri("dis_alim_tutari_tl", "TL", "Alım faaliyetleri tablosu, 'Dış Alım Toplamı' (gerçekleşen).", kapi=2)
_PROG = {2018: ("1.163.450.000,00", "3.292.192.000,00"), 2019: ("2.990.060.000,00", "232.320.000,00"),
         2020: ("432.872.000,00", "157.510.250,00"), 2021: ("1.241.151.600,00", "0,00"),
         2022: ("2.717.543.230,00", "49.881.340,00"), 2023: ("4.604.440.251,00", "7.034.678.950,00"),
         2024: ("6.044.617.400", "46.322.722.050"), 2025: ("13.242.924.800", "34.755.100.000")}
for _y, (_pi, _pd) in _PROG.items():
    D("ic_alim_tutari_tl", _y, "İç Alım Toplamı {p} " + _pi + " {v}")
    D("dis_alim_tutari_tl", _y, "Dış Alım Toplamı {p} " + _pd + " {v}")
D("ic_alim_tutari_tl", 2017, "İç Alım Toplamı {v} 1.163.450.000,00", dosya=fr(2018), not_="2018 raporunun önceki yıl sütunu.")
D("dis_alim_tutari_tl", 2017, "Dış Alım Toplamı {v} 3.292.192.000,00", dosya=fr(2018), not_="2018 raporunun önceki yıl sütunu.")
for _k in ("ic_alim_tutari_tl", "dis_alim_tutari_tl"):
    B(_k, R(2009, 2016), "Alım tablosunda iç/dış alım ayrımı yok (ilk kez 2018 raporunda, 2017 karşılaştırmasıyla).")

# =============================================================== FİNANS
seri("net_satislar_tl", "TL", "Gelir tablosu 'Net Satışlar' (her yıl kendi raporundan).")
seri("faaliyet_kar_zarar_tl", "TL", "Gelir tablosu 'Faaliyet Kârı veya Zararı' (her yıl kendi raporundan).")
seri("donem_net_kar_zarar_tl", "TL", "Gelir tablosu 'Dönem Net Kârı veya Zararı' (her yıl kendi raporundan).")
D("net_satislar_tl", 2009, "C) NET SATIŞLAR {v}")
D("faaliyet_kar_zarar_tl", 2009, "FAALİYET KÂRI VEYA ZARARI {v}")
D("donem_net_kar_zarar_tl", 2009, "D Ö N E M N E T KÂRI veya Z A R A R I {v}")
for _y in (2010, 2011, 2013, 2014, 2015, 2016, 2017):
    D("faaliyet_kar_zarar_tl", _y, "FAALİYET KARI VEYA ZARARI {p} {v}")
    D("donem_net_kar_zarar_tl", _y, "DÖNEM NET KARI VEYA ZARARI {p} {v}")
for _y in (2010, 2011, 2013, 2015, 2016, 2017):
    D("net_satislar_tl", _y, "NET SATIŞLAR {p} {v}")
D("net_satislar_tl", 2014, "C. N ET S ATIŞ LAR {p} {v}")
D("net_satislar_tl", 2012, "C. NET SATIŞLAR {v} {p}", not_="2012 raporunda sütun sırası (2012, 2011).")
D("faaliyet_kar_zarar_tl", 2012, "FAALİYET KARI VEYA ZARARI {v} {p}",
  not_="Kaynakta eksi işareti yok; 2013 raporu aynı tutarı -21.492.300,48 veriyor (çelişkiler).")
D("donem_net_kar_zarar_tl", 2012, "DÖNEM NET KARI VEYA ZARARI {v} {p}")
for _y in R(2018, 2025):
    D("net_satislar_tl", _y, "Net Satışlar {pb} {v}")
    _ka = "Kârı" if _y in (2022, 2023) else "Karı"
    D("faaliyet_kar_zarar_tl", _y, f"Faaliyet {_ka}/Zararı {{pb}} {{v}}")
    D("donem_net_kar_zarar_tl", _y, f"Dönem Net {_ka}/Zararı {{pb}} {{v}}")

seri("sermaye_kayitli_tl", "TL", "Kayıtlı (taahhüt edilen) sermaye; raporun verdiği son karar itibarıyla.")
seri("sermaye_odenmis_tl", "TL", "Ödenmiş sermaye.")
D("sermaye_kayitli_tl", 2009, "Öz kaynakların; {v} TL Kayıtlı sermaye, 474.102.000,00 TL Ödenmiş sermaye")
D("sermaye_odenmis_tl", 2009, "TL Kayıtlı sermaye, {v} TL Ödenmiş sermaye")
D("sermaye_kayitli_tl", 2010, "Sermayesinin tamamı Devlete aittir. {v} 610.000.000,00 532.652.000 87,32")
D("sermaye_odenmis_tl", 2010, "Sermayesinin tamamı Devlete aittir. 610.000.000 610.000.000,00 {v} 87,32")
D("sermaye_kayitli_tl", 2011, "{v} 645.000.000,00 601.652.600 93,28 43.347.400")
D("sermaye_odenmis_tl", 2011, "645.000.000 645.000.000,00 {v} 93,28 43.347.400")
D("sermaye_kayitli_tl", 2012, "kayıtlı sermayesi {v} TL olup 643.652.600 TL ödenmiş")
D("sermaye_odenmis_tl", 2012, "kayıtlı sermayesi 725.000.000 TL olup {v} TL ödenmiş")
D("sermaye_kayitli_tl", 2013, "2012/T-20 sayılı kararları ile Kurumumuzun sermayesi 80.000.000,00 TL artırılarak {v} TL ye çıkarılmıştır",
  not_="2013 raporundaki son sermaye kararı (YPK 31/12/2012).")
D("sermaye_odenmis_tl", 2013, "2013 yılı itibariyle kurumumuzun ödenmiş sermayesi {v} TL dir")
for _y, _od in ((2014, "780.000.000,00"), (2015, "829.000.000,00"), (2016, "854.000.000,00"), (2017, "854.000.000,00")):
    D("sermaye_kayitli_tl", _y, "Kayıtlı sermaye tutarı {v} Ödenmiş sermaye " + _od)
    D("sermaye_odenmis_tl", _y, "Kayıtlı sermaye tutarı {n} Ödenmiş sermaye {v}")
D("sermaye_kayitli_tl", 2018, "Kayıtlı Sermaye Tutarı {v}* Ödenmiş Sermaye 1.004.000.000",
  not_="Dipnot: 14/03/2019 tarihli 820 sayılı CB Kararı ile 1.230.000.000 TL olarak belirlendi.")
D("sermaye_odenmis_tl", 2018, "Ödenmiş Sermaye {v} Ödenmemiş Sermaye 26.000.000")
D("sermaye_kayitli_tl", 2019, "Kayıtlı Sermaye Tutarı {v} Ödenmiş Sermaye 1.304.000.000")
D("sermaye_odenmis_tl", 2019, "Kayıtlı Sermaye Tutarı 1.304.000.000 Ödenmiş Sermaye {v}")
D("sermaye_kayitli_tl", 2020, "Sermayesinin tamamı Devlete aittir. {v} 1.304.000.000 1.304.000.000 100")
D("sermaye_odenmis_tl", 2020, "Sermayesinin tamamı Devlete aittir. 1.304.000.000 1.304.000.000 {v} 100")
D("sermaye_kayitli_tl", 2021, "Sermayesinin tamamı Devlete aittir. {v} 1.704.000.000 1.304.000.000 400.000.000")
D("sermaye_odenmis_tl", 2021, "Sermayesinin tamamı Devlete aittir. 1.704.000.000 1.704.000.000 {v} 400.000.000")
D("sermaye_kayitli_tl", 2022, "Sermayesinin tamamı Devlete aittir. {v} 2.585.000.000 200.000.000",
  not_="Kararın tarihi 06/01/2023 (rapor yılından sonra).")
D("sermaye_odenmis_tl", 2022, "Sermayesinin tamamı Devlete aittir. 2.785.000.000 {v} 200.000.000")
for _y in (2023, 2024, 2025):
    D("sermaye_kayitli_tl", _y, "Sermayesinin tamamı Devlete aittir. {v} 2.785.000.000 1.600.000.000")
    D("sermaye_odenmis_tl", _y, "Sermayesinin tamamı Devlete aittir. 4.385.000.000 {v} 1.600.000.000")

# =============================================================== KURUMSAL
seri("personel_toplam", "kişi",
     "Personel durumu tablosu genel toplamı (memur + sözleşmeli + işçi). 2017–2019: merkez + taşra toplamı.")
D("personel_toplam", 2009, "GENEL TOPLAM 94 180 274 716 0 716 {v}")
D("personel_toplam", 2010, "GENEL TOPLAM 98 202 300 665 665 {v}")
D("personel_toplam", 2011, "GENEL TOPLAM 102 257 359 742 {v} 31.12.2011")
D("personel_toplam", 2012, "769 işçi olmak üzere toplam personel sayısı {v} adet")
D("personel_toplam", 2014, "GENEL TOPLAM 114 293 407 665 0 665 {v}")
D("personel_toplam", 2015, "GENEL TOPLAM 123 305 428 676 - 676 {v}")
D("personel_toplam", 2016, "GENEL TOPLAM 112 304 416 761 - 761 {v}")
DP("personel_toplam", 2017, [(fr(2017), "{v} Personel 160 Erkek"), (fr(2017), "Taşra Teşkilatı {v} Personel 1.042 Erkek")],
   not_="Merkez 227 + taşra 1.146; bilanço dipnotundaki 'ortalama personel sayısı' ile aynı.")
DP("personel_toplam", 2018, [(fr(2018), "Teşkilatı Personel Durumu MERKEZ {v} PERSONEL 78 MEMUR"),
                             (fr(2018), "Teşkilatı Personel Durumu {v} PERSONEL 55 MEMUR 332 SÖZLEŞMELİ 786 İŞÇİ TAŞRA")],
   not_="Merkez + taşra.")
D("personel_toplam", 2019, "Teşkilatı Personel Durumu 81 MEMUR 122 SÖZLEŞMELİ 62 İŞÇİ {v1} PERSONEL 17 1.8.2. Taşra "
  "Teşkilatı Personel Durumu 57 MEMUR 339 SÖZLEŞMELİ 901 İŞÇİ {v2} PERSONEL", not_="Merkez + taşra.")
D("personel_toplam", 2021, "GENEL TOPLAM 142 492 634 888 92 980 {v}")
B("personel_toplam", [2013], "Raporda personel tablosu ya da sayısı yok.")
B("personel_toplam", [2020] + list(R(2022, 2025)), "İnsan kaynakları bölümü metinde sayı içermiyor (görsel olarak basılmış).")

seri("personel_ortalama_dipnot", "kişi", "Bilanço dipnotu 'cari dönemdeki ortalama personel sayısı'.")
for _y in (2014, 2015, 2016, 2017):
    D("personel_ortalama_dipnot", _y, "ortalama personel sayısı :{v}")
for _y in (2018, 2019):
    D("personel_ortalama_dipnot", _y, "ortalama personel sayısı: {v}")
B("personel_ortalama_dipnot", [y for y in YILLAR if not 2014 <= y <= 2019], "Dipnotta ortalama personel sayısı metinde yok.")

seri("isyeri_sayisi", "adet", "Raporun verdiği iş yeri sayısı (kombina + depo/işletme; irtibat bürosu ve mağaza hariç).")
D("isyeri_sayisi", 2009, "Ağrı Et Kombinası 2006 yılında kurumumuz tarafından devir alınmıştır. İşyeri sayımız {v} adete çıkmıştır.",
  not_="2009 raporundaki son sayı; 2006 devralmasından sonraki durum olarak yazılmış.")
D("isyeri_sayisi", 2010, "işyeri sayımız {v}’e çıkmıştır")
D("isyeri_sayisi", 2011, "işyeri sayımız {v}’e çıkmıştır")
D("isyeri_sayisi", 2012, "olmak üze- re toplam {v} iş yeri ile faaliyetlerini sürdürmektedir",
  not_="Faal iş yeri (9 et kombinası + İstanbul depo). Aynı rapor Erzincan dahil '12' de diyor (çelişkiler).")
for _y in (2014, 2015, 2016, 2017):
    D("isyeri_sayisi", _y, "toplam {v} adet iş yeri")
DP("isyeri_sayisi", 2018, [(fr(2018), "Kurumumuz {v} adet kombinası ve 1 adet de- posu ile"),
                           (fr(2018), "Kurumumuz 12 adet kombinası ve {v} adet de- posu ile")],
   not_="Kombina + depo toplanmıştır; raporda toplam yazmıyor.")
D("isyeri_sayisi", 2020, "toplam {vs} adet iş yeri", not_="Kaynakta rakamlar arasında boşluk var ('1 3').")
D("isyeri_sayisi", 2021, "olmak üzere toplam {v} adet iş yeri ve satış mağazaları")
D("isyeri_sayisi", 2022, "toplam {v} adet iş yeri, 4 irtibat bürosu")
D("isyeri_sayisi", 2023, "toplam {v} adet iş yeri, 3 irtibat bürosu ve 1 6 satış mağazası")
D("isyeri_sayisi", 2024, "olmak üzere {v} iş yeri ile faaliyetlerini sürdürmektedir")
D("isyeri_sayisi", 2025, "olmak üzere {v} iş yeri ile faaliyetlerini sürdürmektedir")
B("isyeri_sayisi", [2013, 2019], "Raporda toplam iş yeri sayısı yazmıyor.")

seri("canli_hayvan_satis_geliri_tl", "TL", "Raporun 'canlı hayvan satış geliri' notu.")
D("canli_hayvan_satis_geliri_tl", 2016, "Canlı hayvan satış geliri {v} TL")
D("canli_hayvan_satis_geliri_tl", 2017, "canlı hayvan satış geliri {v} TL, süt tozu")
D("canli_hayvan_satis_geliri_tl", 2018, "canlı hayvan satış geliri {v} TL, süt tozu")
B("canli_hayvan_satis_geliri_tl", [y for y in YILLAR if not 2016 <= y <= 2018],
  "'Canlı hayvan satış geliri' notu yok (2019 sonrası yalnız faaliyet kâr/zarar tablosunda, 2023 sonrası satış tablosunda 'Canlı Sığır').")

seri("canli_sigir_satis_tutari_tl", "TL", "Satış faaliyetleri tablosu, ticari mal satışları 'Canlı Sığır' (gerçekleşen).")
D("canli_sigir_satis_tutari_tl", 2023, "Canlı Sığır 84.000.000,00 1.768.258.008,00 {v}")
D("canli_sigir_satis_tutari_tl", 2024, "Canlı Sığır 22.230 {p} 195.946 36.524.342.840 170.098 {v}")
D("canli_sigir_satis_tutari_tl", 2025, "Canlı Sığır {p} 25.887.400.000,00 {v}")
B("canli_sigir_satis_tutari_tl", R(2009, 2022), "Satış tablosunda 'Canlı Sığır' satırı yok.")

seri("canli_hayvan_satis_besilik_adet", "adet", "Kurumun sattığı besilik canlı hayvan (2025 Tablo 40).", kapi=2)
seri("canli_hayvan_satis_damizlik_adet", "adet", "Kurumun sattığı damızlık canlı hayvan (2025 Tablo 40).", kapi=2)
D("canli_hayvan_satis_besilik_adet", 2025, "Satış Tipi Adet Besilik {v} Damızlık 22.874")
D("canli_hayvan_satis_damizlik_adet", 2025, "Satış Tipi Adet Besilik 427.413 Damızlık {v}")
for _k in ("canli_hayvan_satis_besilik_adet", "canli_hayvan_satis_damizlik_adet"):
    B(_k, R(2009, 2024), "Canlı hayvan satışı adet olarak yalnız 2025 raporunda var.")

seri("bayram_sonrasi_kurbanlik_alim", "baş", "Kurban Bayramı sonrası satılamayan kurbanlıkların Kurumca alımı.", kapi=1)

# =============================================================== OLAYLAR
OLAY_SPEC = []


def OL(yil, tarih, olay, dosya, sablon, tarih_metni=None):
    OLAY_SPEC.append(dict(yil=yil, tarih=tarih, olay=olay, dosya=dosya, sablon=sablon, tarih_metni=tarih_metni))


OL(1952, "1952-08-28", "Kurum 3/15557 sayılı kararname ve k/871 sayılı Bakanlar Kurulu kararıyla kuruldu.", fr(2013),
   "28.08.1952 gün 3/15557 sayılı kararname ve k/871 sayılı Bakanlar Kurulu kararı ile 40.TL. sermaye ile kurulmuştur.", "28.08.1952")
OL(1953, "1953", "İlk et kombinası Erzurum'da açıldı.", fr(2009), "İlk Et Kombinası 1953 yılında Erzurum’ da hizmete açılmış", "1953")
OL(1990, "1990-02-08", "ERSAN (Erzincan Gıda) payının %99,8161'i alınarak bağlı ortaklık yapıldı.", fr(2009),
   "08.02.1990 tarih 90/138 sayılı Bakanlar Kurulu Kararı ile Erzincan’da Kurulu bulunan ERSAN", "08.02.1990")
OL(1992, "1992", "Kurum özelleştirme kapsamına alındı.", fr(2009), "Kurumumuz 1992 yılında özelleştirme kapsamına alınmış", "1992")
OL(1995, "1995", "12 et kombinasının özelleştirilmesi tamamlandı.", fr(2009),
   "1995 Yılı içinde toplam 12 et kombinasının ö zelleştirilmesi tamamlanmıştır.", "1995")
OL(2005, "2005-08-26", "ÖYK 2005/104 kararıyla özelleştirme kapsamından çıkarıldı.", fr(2009),
   "26.08.2005 tarih ve 2005/104 sayılı Özelleştirme Yüks ek Kurulu Kararı ile kurumumuz ö zelleştirme kapsam ve programından çıkartılarak eski statüsüne iade edilmiştir.", "26.08.2005")
OL(2006, "2006", "Ağrı Et Kombinası geri devralındı; iş yeri sayısı 8.", fr(2009),
   "Ağrı Et Kombinası 2006 yılında kurumumuz tarafından devir alınmıştır. İşyeri sayımız 8 adete çıkmıştır.", "2006")
OL(2006, "2006-08-22", "Et ve Balık Kurumu ana statüsü Resmî Gazete'de yayımlandı.", fr(2009),
   "22.08.2006 tarih ve 26267 sayılı Resmi Gazete’de ana statümüz yayınlanarak yürürlüğe girmiştir.", "22.08.2006")
OL(2010, "2010-04-30", "Kuruma damızlık olmayan canlı sığır ve sığır eti ithalatında tarife kontenjanı (2010/373) verildi.", fr(2010),
   "2010/373 kanun karar no 30.04.2010 tarih 27567 sayılı Et ve Balık Kurumu Genel Müdürlüğünce Kullanılmak Üzere Damızlık Olmayan Canlı Sığır ve Sığır Eti İthalatında Tarife Kontenjanı", "30.04.2010")
OL(2010, "2010-06-29", "Damızlık olmayan canlı sığır ithalatında ikinci tarife kontenjanı kararı (2010/623).", fr(2010),
   "2010/623 Kanun karar no ile 29.06.2010 tarih 27626 sayılı Et ve Balık Kurumu Genel Müdürlüğünce Kullanılmak Üzere Damızlık Olmayan Canlı Sığır İthalatında Tarife Kontenjanı", "29.06.2010")
OL(2012, "2012", "Erzincan Tavuk Kombinası devralındı.", fr(2012),
   "2012 yılında ise Erzincan Tavuk Kombinası devralınması ile birlikte bu sayı 12 olmuştur.", "2012")
OL(2013, "2013-04-27", "Kurumun adı Et ve Süt Kurumu Genel Müdürlüğü olarak değiştirildi (BKK 2013/4553).", fr(2014),
   "27.04.2013 tarihli ve 28630 sayılı Resmi Gazete’ de yayımlanan 2013/4553 sayılı Bakanlar Kurulu Kararı ile Kurumun adı Et ve Süt Kurumu Genel Müdürlüğü olarak değiştirilmiştir.", "27.04.2013")
OL(2014, "2014-09-25", "Et ve Süt Kurumu Ana Statüsü (YPK 26.08.2014, 2014/T-14) Resmî Gazete'de yayımlandı.", fr(2021),
   "Yüksek Planlama Kurulunun 26.08.2014 tarihli ve 2014/T-14 sayılı Kararıyla onaylanan{_}25 Eylül 2014 tarih ve 29130 sayılı Resmi Gazete’de yayınlanmıştır.", "25 Eylül 2014")
OL(2014, "2014-07", "Denizli Et Kombinası hizmete açıldı (mezbaha 2011'de belediyeden devralınmıştı).", fr(2021),
   "2011 yılında Denizli Belediyesinden devralınan mezbahane yıkılarak yerine inşa edilen Denizli Et Kombinası Temmuz 2014 yılında hizmete açılmıştır.", "Temmuz 2014")
OL(2014, "2014-09-26", "İthal taze kemiksiz sığır eti teslimi (2014 Tablo 25'teki ilk teslim tarihi).", fr(2014),
   "Taze Kemiksiz 26.09.2014 360 162.193", "26.09.2014")
OL(2016, "2016-03-24", "Süt piyasasına ilk resmi müdahale alımı (süt regülasyonunun ilk yılı).", fr(2016),
   "İlk resmi müdahale alımlarını 24.03.2016 tarihinde başlatan", "24.03.2016")
OL(2016, "2016", "Erzincan Tavuk Kombinası faaliyete geçti.", fr(2017),
   "Erzincan T avuk Kombinası ise 2016 yılında faaliyete geç- miştir.", "2016")
OL(2017, "2017", "Kasaplık küçükbaş ithalatına başlandı.", fr(2017),
   "Ayrıca 2017 yılında kasaplık küçükbaş ithalatına başlanmıştır.", "2017")
OL(2017, "2017", "Sivas Et Kombinası faaliyete geçti (devralma tarihi raporlar arasında çelişkili).", fr(2017),
   "Sivas Kombinası ise 21.10.2015 tarihinde devralınmış olup eksiklikleri tamamlandıktan son- ra 2017 yılında faaliyete geçirilmiştir.", "2017")
OL(2019, "2019", "İlk kez %65'lik pastörize krema alındı.", fr(2019), "2019 yılında ilk defa{_}krema alımı yapılmıştır", "2019")
OL(2019, "2019", "İthal canlı hayvan alımı yapılmadı (2020, 2021, 2022 raporları da aynı).", fr(2019), SIFIR_CANLI[2019], "2019")
OL(2022, "2022-01-19", "Yozgat Süt İşletme Müdürlüğü süt ürünleri üretimine başladı.", fr(2022),
   "19.01.2022 tarihinde Yozgat Süt İşletme Müdürlüğü süt ürünleri üretim faaliyetlerine başlamış", "19.01.2022")
OL(2023, None, "İlk kez gövde tavuk eti ihraç edildi (42.493 kg); cümlede tarih boş bırakılmış.", fr(2023),
   "İhracat Kurumumuz tarafından tarihinde ilk defa 42.493 kg gövde tavuk eti ihracatı gerçekleştirilmiştir.")
OL(2023, "2023", "Depremden zarar gören yetiştiricilere 1.600 baş besilik sığır ücretsiz dağıtıldı.", fr(2023),
   "1.600 baş canlı besilik sığır, 2023 yılında meydana gelen deprem nedeniyle zarar gören yetiştiricilere Bakanlığımızca ücretsiz olarak dağıtımı yapılmıştır", "2023")
OL(2024, "2024", "Besilik hayvan ithalatı yetkisi Bakanlıkça ESK'ya verildi.", fr(2024),
   "2024 yılı besilik hayvan ithalatı yetkisi Bakanlığımız tarafından Et ve Süt Kurumuna verilmiştir.", "2024")
OL(2024, "2024", "TİGEM ile damızlık düve ve besilik sığır temini protokolleri imzalandı.", fr(2024),
   "Et ve Süt Kurumu ile Tarım İşletmeleri Genel Müdürlüğü (TİGEM) arasında “Damızlık Düve Temini ve Besilik Sığır Temini İşbirliği Protokolleri” imzalanmıştır.")
OL(2024, "2024-08-20", "Yozgat Et Kombinası ile Yozgat Süt İşletmesi birleşti (YK kararı 45).", fr(2024),
   "Yozgat Et Kombinası ve Yozgat Süt İşletme Müdürlüğü, 20 Ağustos 2024 tarihinde alınan 45 sayılı Yönetim Kurulu kararıyla birleşerek", "20 Ağustos 2024")
OL(2025, "2025-02-22", "Süt piyasası regülasyonu görevi tebliğle (RG 32821) ESK'ya verildi.", fr(2025),
   "22 Şubat 2025 tarihli 32821 sayılı Resmi Gazete’de yayımlanan Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği doğrultusunda 2025 yılında süt piyasaları regülasyonu görevi Et ve Süt Kurumuna verilmiştir.", "22 Şubat 2025")
OL(2025, "2025-12-26", "Sakarya Et Kombinasının faaliyetine deprem riski nedeniyle ara verildi.", fr(2025),
   "Makamın 26.12.2025 tarihli Olurları gereği, Sakarya Et Kombinasının faaliyetlerine deprem riski nedeniyle ara verilmiştir", "26.12.2025")

# =============================================================== ÖZELLEŞTİRME
OZEL_SPEC = []
_T09 = {
    "1995": "1995 Yılı içinde toplam 12 et kombinasının ö zelleştirilmesi tamamlanmıştır.",
    "ank": "1996 Hazir an ayında Ankara Et Kombinası, 1997 yılı Mart ayında Yüksekova Et Kombinası kapatılmıştır.",
    "brd": "05.01.2000 tarih ÖİB/K/01 sayılı k ararı ile Burdur Et Kombinası Öİ B/K 04.02.2000 t arih ve 2000/5 sayılı kararı ile Eskişehir, Gaziantep ve Sivas Et Kombinaları’nın satışları gerçekleşmiştir.",
    "fts": "28.02.2001– 2001/22 sayılı ÖYK k ararı ile Fatsa Balık Mamulleri İşletmesi ’ni 19 Mayıs Üniversitesi Rektörlüğü ’ne tahsis edilmek üzere bila bedelle Maliye Hazinesi’ne devir işlemleri yapılmıştır.",
    "hpz": "24.04.2003 tarih ve 2003/15 s ayılı Ö.Y.K.K. gereğince Haydarpaşa ve Zeyti nburnu Et Kombinası kapatılmıştır.",
    "sms": "03.05.2004 tarih ve 2004/21 s ayılı Ö.Y.K.K. gereğince Samsun Soğuk Depo Şefliği ’nin satışı yapılmıştır.",
    "mns": "12.05.2004 tarih 2004/36 sayılı Ö.Y.K.K. ile Manisa Et ve Tavuk Kombinası Müdürlüğü’nün satışı yapılmıştır.",
    "kny": "08.11.2004 tarih ve 2004/114 sayılı Ö.Y.K.K gereğince Konya Et Kombinası Müdürlüğü’nün Konya Meram Belediye Başkanlığı’na devri yapılmıştır.",
    "kys": "08.11.2004 tarih ve 2004/111 sayılı Ö.Y.K.K. gereğince Kayseri Et Kombinası Müdürlüğü’nün Kayseri Büyük Şehir Belediyesi Başkanlığı’na tapu devri yapılmıştır.",
}
for _isim, _ak, _tar, _tm, _karar, _dev, _k, _adet in [
    (None, "satış", "1995", "1995", None, None, "1995", 12),
    ("Ankara Et Kombinası", "kapatma", "1996-06", "1996 Hazir an", None, None, "ank", 1),
    ("Yüksekova Et Kombinası", "kapatma", "1997-03", "1997 yılı Mart", None, None, "ank", 1),
    ("Burdur Et Kombinası", "satış", "2000-01-05", "05.01.2000", "ÖİB/K/01", None, "brd", 1),
    ("Eskişehir Et Kombinası", "satış", "2000-02-04", "04.02.2000", "2000/5", None, "brd", 1),
    ("Gaziantep Et Kombinası", "satış", "2000-02-04", "04.02.2000", "2000/5", None, "brd", 1),
    ("Sivas Et Kombinası", "satış", "2000-02-04", "04.02.2000", "2000/5", None, "brd", 1),
    ("Fatsa Balık Mamulleri İşletmesi", "devir", "2001-02-28", "28.02.2001", "2001/22",
     "Maliye Hazinesi’ne", "fts", 1),
    ("Haydarpaşa Et Kombinası", "kapatma", "2003-04-24", "24.04.2003", "2003/15", None, "hpz", 1),
    ("Zeytinburnu Et Kombinası", "kapatma", "2003-04-24", "24.04.2003", "2003/15", None, "hpz", 1),
    ("Samsun Soğuk Depo Şefliği", "satış", "2004-05-03", "03.05.2004", "2004/21", None, "sms", 1),
    ("Manisa Et ve Tavuk Kombinası", "satış", "2004-05-12", "12.05.2004", "2004/36", None, "mns", 1),
    ("Konya Et Kombinası", "devir", "2004-11-08", "08.11.2004", "2004/114", "Konya Meram Belediye Başkanlığı", "kny", 1),
    ("Kayseri Et Kombinası", "devir", "2004-11-08", "08.11.2004", "2004/111", "Kayseri Büyük Şehir Belediyesi Başkanlığı", "kys", 1),
]:
    OZEL_SPEC.append(dict(liste="2009_tarihce", isletme=_isim, adet=_adet, akibet=_ak, tarih=_tar, tarih_metni=_tm,
                          karar=_karar, devralan=_dev, dosya=fr(2009), sablon=_T09[_k]))
_SAT14 = ["AFYON 23.04.1995", "AĞRI 23.04.1995", "BAYBURT 23.04.1995", "BURSA 23.04.1995", "ELAZIĞ 23.04.1995",
          "KARS 23.04.1995", "KASTAMONU 23.04.1995", "MALATYA 23.04.1995", "SULUOVA 23.04.1995", "ŞANLIURFA 23.04.1995",
          "TATVAN 23.04.1995", "ANKARA 03.07.1995", "ERSAN ERZ. G. SAN. 11.08.1995", "BURDUR 04.02.2000",
          "ESKİŞEHİR 04.02.2000", "GAZİANTEP 04.02.2000", "SİVAS 04.02.2000", "MANİSA 12.05.2004", "SAMSUN 03.05.2004"]
_DEV14 = [("H.PAŞA 24.04.2003", "TCDD"), ("Z.BURNU 24.04.2003", "Emlak Konut A.Ş."),
          ("TRABZON BAL. MAM. 08.07.1999", "Maliye Bakanlığı"), ("KAYSERİ 08.11.2004", "Kayseri Büyükşehir Bel."),
          ("KONYA 08.11.2004", "Konya Meram Belediyesi"), ("MARDİN 18.05.1994", "Jandarma Gen. Kom."),
          ("YÜKSEKOVA 13.08.1997", "Jandarma Gen. Kom."), ("FATSA BALIK MAM. FAB 28.02.2001", "Samsun 19 Mayıs Üniv.")]


def _tarih_iso(t):
    g, a, y = t.split(".")
    return f"{y}-{a}-{g}"


for _satir in _SAT14:
    _isim, _tm = _satir.rsplit(" ", 1)
    OZEL_SPEC.append(dict(liste="2014_tablo1", isletme=_isim, adet=1, akibet="satış", tarih=_tarih_iso(_tm), tarih_metni=_tm,
                          karar=None, devralan=None, dosya=fr(2014), sablon=_satir, grup="SATILAN"))
for _satir, _dev in _DEV14:
    _isim, _tm = _satir.rsplit(" ", 1)
    OZEL_SPEC.append(dict(liste="2014_tablo1", isletme=_isim, adet=1, akibet="devir", tarih=_tarih_iso(_tm), tarih_metni=_tm,
                          karar=None, devralan=_dev, dosya=fr(2014), sablon=_satir + " " + _dev, grup="DEVREDİLEN"))
T1_BAS, T1_DEV, T1_SON = "Tablo 1: Özelleştirme Sürecinde", "DEVREDİLEN KOMBİNALAR", "2. Fiziki Yapı"

# =============================================================== ÇELİŞKİLER (elle tanımlı)
CEL_SPEC = []


def C(konu, yil, kayitlar, not_=None, hesap=None):
    CEL_SPEC.append(dict(konu=konu, yil=yil, kayitlar=kayitlar, not_=not_, hesap=hesap))


def _fmt(d):
    """Decimal -> Türkçe biçim (yalnız notlarda)."""
    neg = d < 0
    d = abs(d)
    tam, _, kes = f"{d:f}".partition(".")
    gr = []
    while len(tam) > 3:
        gr.insert(0, tam[-3:])
        tam = tam[:-3]
    gr.insert(0, tam)
    s = ".".join(gr) + ("," + kes if kes and int(kes) != 0 else "")
    return ("-" if neg else "") + s


C("İthal kesimlik sığır: ithalat tablosu ile alım tablosu farklı", 2016,
  [(fr(2016), "KES İMLİK GENEL TO PLAM 71.500 303 826 2.309 2.334 22.172 5.357 3.880 {v}"),
   (fr(2016), "İthal B.Baş Kasaplık Canlı Kg {v} 5.862.896"),
   (fr(2016), "İTHAL CANLI KASAPLIK SIĞIR ALIMLARIMIZ{__}TOPLAM {v} 18.518.042")])
C("İthal besilik sığır: ithalat tablosu ile alım tablosu farklı", 2016,
  [(fr(2016), "BES İLİK GENEL TO PLAM 368.550 0 0 16.795 17.243 42.677 66.316 130.047 {v}"),
   (fr(2016), "İTHAL BESİLİK SIĞIR ALIMLARIMIZ{__}TOPLAM {v} 76.298.925 1.039.658.891,55")])
C("İthal karkas: ithalat (ton) ile ithal gövde alımı (kg) farklı", 2016,
  [(fr(2016), "15.000 0 1.129 1.508 1.332 1.648 1.658 2.002 {v} TAZE KEMİKS İZ"),
   (fr(2016), "İthal Mezbuh B.Baş Sığır Gövde 28.103 {v} 100.417.159")],
  "9.277 ton ithalata karşılık 9.078.693 kg gövde alımı; kemiksizde ithalat (5.662 t) ile parça alımı (5.662.485 kg) tutarlı.")
C("İthal kesimlik ve besilik: ithalat verileri ile ek alım tabloları farklı", 2017,
  [(fr(2017), H17 + "{v} 505.446"), (fr(2017), "İTHAL CANLI KESİMLİK SIĞIR ALIMLARIMIZ{__}TOPLAM {v} 50.635.640 555.635.135"),
   (fr(2017), H17 + "90.726 {v} 193.794"), (fr(2017), "İTHAL BESİLİK SIĞIR ALIMLARIMIZ{__}TOPLAM {v} 147.209.224 2.026.489.041")])
C("Yağsız süt tozu: tablo (kg) ile metin (ton) farklı", 2018,
  [(fr(2018), "SİNCAN 8.514.125 89.202.040 GENEL TOPLAM {v} 148.637.247"),
   (fr(2018), "17 farklı tesiste yaklaşık {v} ton yağsız süt tozu")])
C("Krema ve Denizli süt tozu: aynı raporda iki farklı rakam", 2019,
  [(fr(2019), "Ayrıca {v} kg %65’lik pastörize krema"), (fr(2019), "2019 % 65’lik Pastörize Krema DENİZLİ {v} 339.498"),
   (fr(2019), "2019 Yağsız Süt Tozu DENİZLİ {v} 42.423.922,25"),
   (fr(2019), "Denizli Kombinası yağsız süt tozu alım miktarı {v} kg")])
C("İthal et: ithal mezbuh alım ile kemiksiz et ithalatı farklı", 2020,
  [(fr(2020), "{v} ton ithal mezbuh alım gerçekleştirilmiştir"),
   (fr(2020), "toplam {v} ton taze/soğutulmuş kemiksiz sığır eti ithalatı")])
C("Birim hatası: kemiksiz lop et 'ton' yazılmış ama kg büyüklüğünde", 2021,
  [(fr(2021), "ithal canlı hayvan alımı yapılmamış olup {v} ton (kemiksiz lop et)"),
   (fr(2021), "yaklaşık {v} ton taze/soğutulmuş kemiksiz sığır eti ithalatı")])
C("İthal et: alım tablosunda 0, metinde 398 ton tedarik", 2022,
  [(fr(2022), "İTHAL MEZBUH B.BAŞ SIĞIR {v} 0 KURBANLIK"),
   (fr(2022), "Bosna Hersek’den {v} ton Taze/Soğutulmuş Kemiksiz Sığır Eti tedarik edilmiştir."),
   (fr(2022), "İthal Parça Büyükbaş {v} 398.269")])
C("Kemiksiz et ithalatı: bileşenler toplamı tutmuyor", 2023,
  [(fr(2023), "Avrupa ülkelerinden {v} ton, Bosna Hersek ’ten 801 ton"),
   (fr(2023), "Bosna Hersek ’ten {v} ton olmak üzere"),
   (fr(2023), "olmak üzere {v} ton taze/soğutulmuş kemiksiz sığır eti")],
  hesap=lambda d: f"{_fmt(d[0])} + {_fmt(d[1])} = {_fmt(d[0] + d[1])}; rapor {_fmt(d[2])} diyor.")
C("İthal et 2023: ithalat (2023 raporu) ile mezbuh alım (2024 raporu Tablo 7, 2023 sütunu) farklı", 2023,
  [(fr(2023), "ve {v} ton taze/soğutulmuş çeyrek karkas sığır eti"),
   (fr(2024), "D) Mezbuh Alımlar Büyükbaş (İthal) {v} 5.853.187.143"),
   (fr(2023), "İthal Mezbuh Büyükbaş Sığır {v} Kurbanlık")],
  "Tanım farkı olabilir: ithalat (karkas 38.641 t + kemiksiz 4.293 t) ile Kurum alımı (42.587.072 kg).")
C("İthal et 2024: mezbuh alım (Tablo 7, ton) ile ithalat metni farklı", 2024,
  [(fr(2024), "Büyükbaş (İthal) 38.294 5.853.187.143 59.109 13.076.684.070 {v}"),
   (fr(2024), "ile {v} ton taze/soğutulmuş çeyrek karkas sığır eti ithalatı"),
   (fr(2024), "Parça etler (İthal) 4.293 810.718.841 10.458 {n} {v}"),
   (fr(2024), "Ukrayna’dan 796 ton olmak üzere {v} ton taze/soğutulmuş kemiksiz")],
  "Alım (Tablo 7) ile ithalat (metin) tanım olarak farklı olabilir; kayıt amaçlı.")
C("Damızlık ithalatı: bileşenler toplamı ile toplam ve teslim rakamları farklı", 2025,
  [(fr(2025), "(TİGEM) teslim edilmek üzere {v} baş damızlık sığır"),
   (fr(2025), "(TÜKETBİR) teslim edilmek üzere {v} baş damızlık sığır"),
   (fr(2025), "olmak üzere toplam {v} baş damızlık sığır ithalatı"),
   (fr(2025), "protokol imzalanarak {v} adet etçi damızlık büyükbaş canlı hayvan teslimi"),
   (fr(2025), "bu kapsamda, {v} adet damızlık ve besilik büyükbaş canlı hayvan teslimi")],
  hesap=lambda d: (f"TİGEM {_fmt(d[0])} + TÜKETBİR {_fmt(d[1])} = {_fmt(d[0] + d[1])}; rapor toplamı {_fmt(d[2])}. "
                   f"TÜKETBİR'e teslim başka yerde {_fmt(d[3])}; TİGEM'e teslim {_fmt(d[4])} (damızlık + besilik)."))
C("Yağsız süt tozu 2025: Tablo 27 ile performans bölümü farklı", 2025,
  [(fr(2025), "Genel Toplam {v} 3.673.946 4.369.865"),
   (fr(2025), "kapsamında {v} kilogram yağsız süt tozunun 18.802.677 kilogramı yurtdışına satılmıştır")])
C("İthal mezbuh alım 2025: tablo (kg) ile metin (ton) farklı", 2025,
  [(fr(2025), "İthal Mezbuh Büyükbaş Sığır (Gövde/Parça) - {v}"),
   (fr(2025), "yaklaşık {v} ton mezbuh büyükbaş karkas ve lop et alımı")],
  "57.121.710 kg ≈ 57.122 ton; metin 57.211 ton (rakam yer değiştirmesi olabilir).")
C("Yurt içi serbest büyükbaş: genel tablo ile kombina toplamı farklı", 2010,
  [(fr(2010), "ET KG. ÜZERİNDEN ALIMLAR ADET ET KG KARKAS KG TUTAR (TL) BÜYÜKBAŞ {v} 8.241.009"),
   (fr(2010), "Toplam SERBEST {v} 8.239.009 112.575.268")])
C("Yurt içi büyükbaş 2009: tablo ile metin kg/TL farklı", 2009,
  [(fr(2009), "Genel Toplam 62.383 {v} 153.597.988"),
   (fr(2009), "62.383 adet büyükbaş alınmış olup {v} kg et üretilmiş"),
   (fr(2009), "Genel Toplam 62.383 15.714.174 {v} 2009 yılında"),
   (fr(2009), "kg et üretilmiş ve üreticiye {v} TL ödenmiştir")],
  "Tablo manda dahil (sığır: 15.658.380 kg / 153.060.523 TL); metin rakamları ikisine de uymuyor.")
C("İş yeri sayısı 2012: aynı raporda 12 ve 10", 2012,
  [(fr(2012), "Erzincan Tavuk Kombinası devralınması ile birlikte bu sayı {v} olmuştur"),
   (fr(2012), "olmak üze- re toplam {v} iş yeri ile faaliyetlerini sürdürmektedir")],
  "12 devralınanlar dahil, 10 faal iş yeri olarak okunabilir.")
C("Sivas Et Kombinası devralma tarihi raporlar arasında farklı", 2016,
  [(fr(2016), "Sivas Kombinası ise 10.11.2016 tarihinde devralınmış"),
   (fr(2017), "Sivas Kombinası ise 21.10.2015 tarihinde devralınmış")])
C("Özelleştirme öncesi zirve: kombina ve iş yeri sayısı raporlar arasında farklı", None,
  [(fr(2009), "Müteakip yıllarda açılan {v} et kombinası"), (fr(2009), "işyeri sayımız {v}’e ulaşmıştır"),
   (fr(2024), "müteakip yıllarda açılan {v} et kombinası"), (fr(2024), "iş yeri sayısı {v}’e ulaşmıştır"),
   (fr(2016), "1990’lı yıllara kadar {v} iş yeri ile faaliyetini sürdürürken")],
  "2009: 25 et kombinası / 35 iş yeri; 2024: 28 et kombinası / 35 iş yeri; 2016: 37 iş yeri.")
C("Özelleştirme özet cümlesi raporlar arasında farklı", None,
  [(fr(2009), "{v} adet işletmesi satılmış, 3 adet işletmesi kapatılmış, 5 adet işletmesi ise başka kurum lara devredilmiştir"),
   (fr(2016), "özelleştirme kapsamında Kurumun {v} işletmesi satılmış, 5 işletmesi bedelsiz olarak resmi kurumlara devredilmiş, 3 işletmesi ise kapatılmıştır"),
   (fr(2019), "Et ve Balık Kurumunun {v} işletmesi satılmış, 5 işletmesi resmi kurumlara devredilmiş, 3 işletmesi ise kapatılmış")])
C("Özelleştirme: tek tek işletmelerin akıbeti/tarihi 2009 tarihçesi ile 2014 Tablo 1 arasında farklı", None,
  [(fr(2009), _T09["ank"]), (fr(2014), "ANKARA 03.07.1995"), (fr(2014), "YÜKSEKOVA 13.08.1997 Jandarma Gen. Kom."),
   (fr(2009), _T09["hpz"]), (fr(2014), "H.PAŞA 24.04.2003 TCDD"), (fr(2014), "Z.BURNU 24.04.2003 Emlak Konut A.Ş."),
   (fr(2014), "BURDUR 04.02.2000")],
  "2009: Ankara (Haziran 1996) ve Yüksekova (Mart 1997) kapatıldı; 2014: Ankara 03.07.1995 satıldı, Yüksekova 13.08.1997 "
  "Jandarma'ya devredildi. 2009: Haydarpaşa ve Zeytinburnu kapatıldı; 2014: TCDD'ye ve Emlak Konut'a devredildi. "
  "Burdur: 2009'da 05.01.2000 (ÖİB/K/01), 2014'te 04.02.2000. 2014 tablosunda Mardin (1994) ve Trabzon Balık (1999) "
  "var, 2009 tarihçesinde yok.")


# =============================================================== ÇALIŞTIRMA
def kayit_cikar(sp):
    rec = {"kaynak": sp["dosya"]}
    onceki = None
    if "parcalar" in sp:
        bil = []
        for dosya, sab in sp["parcalar"]:
            m = esles(dosya, sab)
            bil.append({"sayi_metni": m.group("v"), "deger": sayi(m.group("v")), "kaynak": dosya, "alinti": m.group(0)})
        rec["alinti"] = bil[0]["alinti"]
        rec["deger"] = jsayi(sum(dec(b["sayi_metni"]) for b in bil))
        rec["turetilmis"] = "toplam"
        rec["bilesenler"] = bil
    else:
        m = esles(sp["dosya"], sp["sablon"])
        gd = m.groupdict()
        rec["alinti"] = m.group(0)
        if sp.get("sifir"):
            rec["deger"] = 0
            rec["sifir_ifadesi"] = sp["sifir"]
        elif "v" in gd:
            rec["deger"] = sayi(gd["v"])
            rec["sayi_metni"] = gd["v"]
        else:
            parca = [gd[k] for k in sorted(k for k in gd if re.fullmatch(r"v\d", k))]
            rec["deger"] = jsayi(sum(dec(p) for p in parca))
            rec["turetilmis"] = "toplam"
            rec["bilesenler"] = [{"sayi_metni": p, "deger": sayi(p)} for p in parca]
        if "p" in gd:
            onceki = {"seri": sp["seri"], "yil": sp["yil"] - 1, "sayi_metni": gd["p"], "kaynak": sp["dosya"], "alinti": m.group(0)}
    if sp.get("yaklasik"):
        rec["yaklasik"] = True
    if sp.get("not_"):
        rec["not"] = sp["not_"]
    return rec, onceki


def esit_mi(a_metin, b_metin):
    a, b = dec(a_metin), dec(b_metin)
    if "," not in a_metin or "," not in b_metin:
        a, b = yuvarla_tam(a), yuvarla_tam(b)
    return a == b


def bayram_sonrasi_tarama():
    ifadeler = ["satılamayan", "satılamamış", "bayram sonrası", "bayramdan sonra", "bayram sonunda"]
    dosyalar = sorted(p.name for p in KAYNAK.glob("*.txt"))
    yakin = 0
    toplam = {i: 0 for i in ifadeler}
    for d in dosyalar:
        k = kucult(metin(d))
        for i in ifadeler:
            for m in re.finditer(re.escape(i), k):
                toplam[i] += 1
                if "kurban" in k[max(0, m.start() - 300): m.end() + 300]:
                    yakin += 1
    return dosyalar, toplam, yakin


def calistir():
    hatalar = []
    seriler = {k: {"birim": v["birim"], "tanim": v["tanim"], "kapi": v["kapi"], "degerler": {}, "bulunamayan_yillar": {}}
               for k, v in SERILER.items()}
    oncekiler = []
    for sp in SPEC:
        try:
            rec, onc = kayit_cikar(sp)
        except Hata as e:
            hatalar.append(f"[{sp['seri']} {sp['yil']}] {e}")
            continue
        y = str(sp["yil"])
        if y in seriler[sp["seri"]]["degerler"]:
            hatalar.append(f"[{sp['seri']} {y}] aynı yıl iki kez tanımlı")
        seriler[sp["seri"]]["degerler"][y] = rec
        if onc:
            oncekiler.append(onc)
    for k, d in BUL.items():
        seriler[k]["bulunamayan_yillar"].update(d)

    # bayram sonrası kurbanlık: tüm kaynaklarda otomatik tarama
    dosyalar, toplam, yakin = bayram_sonrasi_tarama()
    neden = (f"kaynak_dosyalari içindeki {len(dosyalar)} metnin tamamında (faaliyet ve sektör raporları, stratejik plan, "
             f"ana statü, besilik talimat/davet metinleri, mevzuat) tarandı: "
             + ", ".join(f"'{i}' {n}" for i, n in toplam.items())
             + f" isabet; 'kurban' yakınında {yakin}. Bayram sonrası satılamayan kurbanlık alımı hiçbir raporda geçmiyor.")
    if yakin:
        hatalar.append("bayram sonrası kurbanlık taraması: 'kurban' yakınında isabet var, elle incelenmeli")
    for y in YILLAR:
        seriler["bayram_sonrasi_kurbanlik_alim"]["bulunamayan_yillar"][str(y)] = neden

    # 2015 kurbanlık kimliği: kurban hariç + kurbanlık = kurbanlık dahil (sığır + manda)
    try:
        a = dec(esles(fr(2015), "Toplam B. Baş {v} 14.963.343").group("v"))
        b = dec(esles(fr(2015), "TOPLAM {v} 411 9.780").group("v"))
        c = esles(fr(2015), "TOPLAM G. Sığır {v1} 15.343{_}G. Manda {v2} 31 203,88")
        if a + b != dec(c.group("v1")) + dec(c.group("v2")):
            hatalar.append("2015 kurbanlık kimliği tutmadı")
    except Hata as e:
        hatalar.append(f"2015 kurbanlık kimliği: {e}")

    # önceki yıl sütunu çapraz denetimi -> çelişkiler
    celiskiler = []
    for o in oncekiler:
        kendi = seriler[o["seri"]]["degerler"].get(str(o["yil"]))
        if not kendi or "sayi_metni" not in kendi:
            continue
        if not esit_mi(kendi["sayi_metni"], o["sayi_metni"]):
            celiskiler.append({
                "konu": f"{o['seri']}: {o['yil']} değeri kendi raporunda ve sonraki raporun önceki yıl sütununda farklı",
                "yil": o["yil"], "tur": "onceki_yil_sutunu",
                "kayitlar": [
                    {"kaynak": kendi["kaynak"], "alinti": kendi["alinti"], "sayi_metni": kendi["sayi_metni"], "deger": kendi["deger"]},
                    {"kaynak": o["kaynak"], "alinti": o["alinti"], "sayi_metni": o["sayi_metni"], "deger": sayi(o["sayi_metni"])}],
                "not": "Seride kendi yılının raporu kullanıldı."})
    for cs in CEL_SPEC:
        kay = []
        try:
            for dosya, sab in cs["kayitlar"]:
                m = esles(dosya, sab)
                k = {"kaynak": dosya, "alinti": m.group(0)}
                if "v" in m.groupdict():
                    k["sayi_metni"] = m.group("v")
                    k["deger"] = sayi(m.group("v"))
                kay.append(k)
        except Hata as e:
            hatalar.append(f"[çelişki: {cs['konu']}] {e}")
            continue
        c = {"konu": cs["konu"], "yil": cs["yil"], "tur": "elle", "kayitlar": kay}
        notlar = [x for x in (cs["not_"], cs["hesap"]([dec(k["sayi_metni"]) for k in kay if "sayi_metni" in k]) if cs["hesap"] else None) if x]
        if notlar:
            c["not"] = " ".join(notlar)
        celiskiler.append(c)

    # olaylar
    olaylar = []
    for o in OLAY_SPEC:
        try:
            m = esles(o["dosya"], o["sablon"])
        except Hata as e:
            hatalar.append(f"[olay {o['yil']}] {e}")
            continue
        rec = {"yil": o["yil"], "tarih": o["tarih"], "olay": o["olay"], "kaynak": o["dosya"], "alinti": m.group(0)}
        if o["tarih_metni"]:
            rec["tarih_metni"] = o["tarih_metni"]
        olaylar.append(rec)

    # özelleştirme
    ozel = []
    t14 = metin(fr(2014))
    i_bas = t14.find(T1_BAS)
    i_dev = t14.find(T1_DEV, i_bas)
    i_son = t14.find(T1_SON, i_dev)
    for o in OZEL_SPEC:
        try:
            m = esles(o["dosya"], o["sablon"])
        except Hata as e:
            hatalar.append(f"[özelleştirme {o['isletme']}] {e}")
            continue
        if o["liste"] == "2014_tablo1":
            aralik = (i_bas, i_dev) if o["grup"] == "SATILAN" else (i_dev, i_son)
            if not any(aralik[0] <= mm.start() < aralik[1] for mm in derle(o["sablon"]).finditer(t14)):
                hatalar.append(f"[özelleştirme {o['isletme']}] 2014 Tablo 1'de beklenen grupta değil")
        rec = {k: o[k] for k in ("liste", "isletme", "adet", "akibet", "tarih", "tarih_metni", "karar", "devralan")}
        rec.update(kaynak=o["dosya"], alinti=m.group(0))
        ozel.append(rec)
    say09 = {a: sum(r["adet"] for r in ozel if r["liste"] == "2009_tarihce" and r["akibet"] == a) for a in ("satış", "kapatma", "devir")}
    say14 = {a: sum(r["adet"] for r in ozel if r["liste"] == "2014_tablo1" and r["akibet"] == a) for a in ("satış", "devir")}
    if say14 != {"satış": 19, "devir": 8}:
        hatalar.append(f"2014 Tablo 1 sayımı beklenenden farklı: {say14}")
    ozet = esles(fr(2009), "{v1} adet işletmesi satılmış, {v2} adet işletmesi kapatılmış, {v3} adet işletmesi ise başka kurum lara devredilmiştir")
    o_sat, o_kap, o_dev = (int(dec(ozet.group(g))) for g in ("v1", "v2", "v3"))
    celiskiler.append({
        "konu": "Özelleştirme sayımı: 2009 tarihçesinde adı geçenler, 2009 özet cümlesi ve 2014 Tablo 1",
        "yil": None, "tur": "sayim",
        "kayitlar": [{"kaynak": fr(2009), "alinti": ozet.group(0)}],
        "sayim": {"tarihce_2009": say09, "ozet_2009": {"satış": o_sat, "kapatma": o_kap, "devir": o_dev},
                  "tablo1_2014": say14},
        "not": (f"2009 tarihçesi: satış {say09['satış']} (1995'teki 12 adsız dahil), kapatma {say09['kapatma']}, "
                f"devir {say09['devir']} = {sum(say09.values())}. Özet cümle: {o_sat}/{o_kap}/{o_dev} = {o_sat + o_kap + o_dev}. "
                f"2014 Tablo 1: {say14['satış']} satılan + {say14['devir']} devredilen = {sum(say14.values())}; tabloda ayrı "
                f"'kapatılan' grubu yok, 8 devredilenin 3'ü (H.Paşa, Z.Burnu, Yüksekova) 2009 tarihçesinde 'kapatıldı' diye geçiyor. "
                f"2014 tablosunun satış sayısı özetle {'aynı' if say14['satış'] == o_sat else 'farklı'}; "
                f"2009 tarihçesinin kendi sayımı özetle {'aynı' if sum(say09.values()) == o_sat + o_kap + o_dev else 'farklı'}.")})

    for s in seriler.values():  # yıllar sıralı
        s["degerler"] = dict(sorted(s["degerler"].items()))
        s["bulunamayan_yillar"] = dict(sorted(s["bulunamayan_yillar"].items()))
    sonuc = {
        "_dosya": "ESK (Et ve Süt Kurumu, önceki adı Et ve Balık Kurumu) faaliyet raporlarından yıllık veri katmanı — "
                  "Kurum Dosyası Sayı 08, eksen 'Piyasanın iki kapısı' (kapi=1 yurt içi alım, kapi=2 ithalat).",
        "_yontem": ("Her değer kaynak_dosyalari/esk_faaliyet_YYYY.txt metninden düzenli ifadeyle ayrıştırıldı. Metin ve alıntı "
                    "boşlukları tek boşluğa indirildi (\\xa0 dahil); PDF'ten gelen kelime içi boşluklar düzeltilmedi. "
                    "Bir şablon farklı değerlerle birden çok yerde eşleşirse hata sayılır; aynı değerin tekrarları (yinelenen "
                    "sayfalar) kabul edilir. Sayılar Türkçe biçimden Decimal ile çevrildi. 'turetilmis: toplam' olan değerler "
                    "raporda tek tek yazan bileşenlerin toplamıdır; 'sifir_ifadesi' olanlar kelimeyle ifade edilmiş sıfırdır; "
                    "'yaklasik' kaynağın 'yaklaşık' dediği değerlerdir. Önceki yıl sütunu veren tablolar sonraki raporla "
                    "otomatik karşılaştırıldı (TL'de kuruşsuz yazımlar ROUND_HALF_UP ile tam sayıya yuvarlanarak); farklar "
                    "celiskiler'de, seride her yılın kendi raporu kullanıldı. Tanımı farklı rakamlar ayrı serilere konuldu."),
        "_uretec": "faaliyet_ayikla.py",
        "seriler": seriler, "olaylar": sorted(olaylar, key=lambda o: (o["yil"], o["tarih"] or "")),
        "ozellestirme": ozel, "celiskiler": celiskiler,
    }
    return sonuc, hatalar


# =============================================================== ÖZ DENETİM
def oz_denetim(veri):
    hatalar = []
    taze = {}

    def tm(d):
        if d not in taze:
            taze[d] = norm((KAYNAK / d).read_text(encoding="utf-8"))
        return taze[d]

    def alinti_var(d, a, yer):
        if a != norm(a):
            hatalar.append(f"{yer}: alıntı normalize değil")
        if a not in tm(d):
            hatalar.append(f"{yer}: alıntı {d} içinde yok")

    tr_sayi = re.compile(rf"(?:{_SAYI}|\d(?: ?\d)+|\d+(?:,\d+)? (?:bin|milyon|milyar))")
    for k, s in veri["seriler"].items():
        dy, by = set(s["degerler"]), set(s["bulunamayan_yillar"])
        if dy & by:
            hatalar.append(f"{k}: yıl hem değerde hem bulunamayanda: {sorted(dy & by)}")
        eksik = {str(y) for y in YILLAR} - dy - by
        if eksik:
            hatalar.append(f"{k}: kapsanmayan yıllar: {sorted(eksik)}")
        for y, r in s["degerler"].items():
            yer = f"{k} {y}"
            alinti_var(r["kaynak"], r["alinti"], yer)
            if not isinstance(r["deger"], (int, float)):
                hatalar.append(f"{yer}: değer sayı değil")
            if "sifir_ifadesi" in r:
                if r["sifir_ifadesi"] not in r["alinti"] or r["deger"] != 0:
                    hatalar.append(f"{yer}: sıfır ifadesi alıntıda yok")
            elif r.get("turetilmis"):
                top = Decimal(0)
                for b in r["bilesenler"]:
                    a = b.get("alinti", r["alinti"])
                    if "alinti" in b:
                        alinti_var(b["kaynak"], a, yer + " bileşen")
                    if b["sayi_metni"] not in a or sayi(b["sayi_metni"]) != b["deger"]:
                        hatalar.append(f"{yer}: bileşen {b['sayi_metni']} alıntıda yok/uyuşmuyor")
                    top += dec(b["sayi_metni"])
                if jsayi(top) != r["deger"]:
                    hatalar.append(f"{yer}: bileşen toplamı değeri vermiyor")
            else:
                sm = r.get("sayi_metni", "")
                if not tr_sayi.fullmatch(sm) or sm not in r["alinti"] or sayi(sm) != r["deger"]:
                    hatalar.append(f"{yer}: değer '{sm}' alıntıda Türkçe biçimiyle yok ya da uyuşmuyor")
    for o in veri["olaylar"]:
        alinti_var(o["kaynak"], o["alinti"], f"olay {o['yil']}")
        if o.get("tarih_metni") and o["tarih_metni"] not in o["alinti"]:
            hatalar.append(f"olay {o['yil']}: tarih alıntıda yok")
    for o in veri["ozellestirme"]:
        yer = f"özelleştirme {o['isletme']}"
        alinti_var(o["kaynak"], o["alinti"], yer)
        for f in ("tarih_metni", "karar", "devralan"):
            if o.get(f) and o[f] not in o["alinti"]:
                hatalar.append(f"{yer}: {f} alıntıda yok")
    for c in veri["celiskiler"]:
        for kk in c["kayitlar"]:
            alinti_var(kk["kaynak"], kk["alinti"], f"çelişki '{c['konu'][:40]}'")
            if "sayi_metni" in kk and (kk["sayi_metni"] not in kk["alinti"] or sayi(kk["sayi_metni"]) != kk["deger"]):
                hatalar.append(f"çelişki '{c['konu'][:40]}': sayı alıntıda yok")
    return hatalar


def ozet_tablo(veri):
    bas = f"{'seri':<40}" + "".join(f"{str(y)[2:]:>3}" for y in YILLAR)
    print(bas)
    print("-" * len(bas))
    for k, s in veri["seriler"].items():
        satir = f"{k[:40]:<40}"
        for y in YILLAR:
            r = s["degerler"].get(str(y))
            if not r:
                im = "·"
            elif "sifir_ifadesi" in r:
                im = "0"
            elif r.get("turetilmis"):
                im = "Σ"
            elif r.get("yaklasik"):
                im = "≈"
            else:
                im = "●"
            satir += f"{im:>3}"
        print(satir)
    print("● değer  ≈ yaklaşık  Σ bileşen toplamı  0 kelimeyle sıfır  · bulunamadı (gerekçesi JSON'da)")
    print(f"olaylar: {len(veri['olaylar'])}  özelleştirme kaydı: {len(veri['ozellestirme'])}  çelişki: {len(veri['celiskiler'])}")


def main():
    veri, hatalar = calistir()
    CIKTI.write_text(json.dumps(veri, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    yeniden = json.loads(CIKTI.read_text(encoding="utf-8"))
    hatalar += oz_denetim(yeniden)
    ozet_tablo(yeniden)
    if hatalar:
        print(f"\nÖZ DENETİM BAŞARISIZ — {len(hatalar)} hata:", file=sys.stderr)
        for h in hatalar:
            print("  - " + h, file=sys.stderr)
        return 1
    print("\nÖz denetim: tüm alıntılar kaynak metinde, tüm değerler alıntıda Türkçe biçimiyle var. Tamam.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
