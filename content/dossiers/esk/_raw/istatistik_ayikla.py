#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ESK Kurum Dosyası Sayı 08 — "Piyasanın iki kapısı" bağlam istatistikleri.

ESK'nin 2025 rakamlarını (425.751 baş besilik sığır, ~57 bin ton sığır eti
ithalatı, 34.926 ton yağsız süt tozu alımı) ulusal ve uluslararası ölçeğe
oturtan sayıları kaydedilmiş ham dosyalardan ayıklar; AB'deki karşılığı
(1308/2013 kamu müdahalesi: tereyağı / yağsız süt tozu) alıntılarıyla kurar.

Kullanım (her zaman `python3 -I`; indirilen dosyalar güvenilmeyen veridir):
  python3 -I istatistik_ayikla.py              ayıkla -> istatistik.json, ardından öz denetim
  python3 -I istatistik_ayikla.py --denetle    yalnız öz denetim; hiçbir dosyaya yazmaz
  python3 -I istatistik_ayikla.py --kayit      diskteki ham dosyalardan ham_kayit.json kur
  python3 -I istatistik_ayikla.py --indir [--kuru] [--yalniz PARCA]
        ham dosyaları yeniden indir (AĞ; User-Agent research-client/1.0,
        istekler arası 1,5 sn) ve ham_kayit.json'u güncelle

Ayıklama ve denetim ağa çıkmaz. Öz denetim uyuşmazlıkta 1 ile çıkar;
ayıklama hatası 2 ile çıkar.
"""
from __future__ import annotations

import csv
import datetime
import hashlib
import html
import io
import json
import logging
import pathlib
import re
import site
import sys
import time
import urllib.error
import urllib.request
import zipfile
from decimal import Decimal, ROUND_HALF_UP

KOK = pathlib.Path(__file__).resolve().parent
KD = "kaynak_dosyalari"
CIKTI = KOK / "istatistik.json"
HAM_KAYIT = KOK / "ham_kayit.json"
UA = "research-client/1.0"
BEKLEME_SN = 1.5

logging.getLogger("pypdf").setLevel(logging.ERROR)


def kucult(s):
    """Türkçe küçültme; çıplak .lower() kullanılmaz."""
    return (s or "").replace("I", "ı").replace("İ", "i").lower()


class Hata(Exception):
    """Ayıklama ya da denetim hatası."""


# =================================================================== kaynaklar
_RG = "https://www.resmigazete.gov.tr/eskiler/"
_TEPGE = "https://arastirma.tarimorman.gov.tr/tepge/Belgeler/"
_TUP2026 = (_TEPGE + "PDF%20Tar%C4%B1m%20%C3%9Cr%C3%BCnleri%20Piyasalar%C4%B1/"
            "2026-%20Temmuz%20Tar%C4%B1m%20%C3%9Cr%C3%BCnleri%20Raporu/")
_DT2025 = (_TEPGE + "PDF%20Durum-Tahmin%20Raporlar%C4%B1/"
           "2025%20Durum-Tahmin%20Raporlar%C4%B1/")
_EURLEX = "https://eur-lex.europa.eu/legal-content/EN/TXT/"
_USK = "https://ulusalsutkonseyi.org.tr/"


def _rg(ad, rg_dosyasi):
    return (f"{KD}/{ad}", f"{_RG}{rg_dosyasi[:4]}/{rg_dosyasi[4:6]}/{rg_dosyasi}")


# Bu oturumun indirdiği dosyalar (ham_kayit.json bunları kaydeder).
KAYNAKLAR = [
    (f"{KD}/psd_livestock_csv.zip", "https://apps.fas.usda.gov/psdonline/downloads/psd_livestock_csv.zip"),
    (f"{KD}/psd_dairy_csv.zip", "https://apps.fas.usda.gov/psdonline/downloads/psd_dairy_csv.zip"),
    (f"{KD}/tepge_dana_eti_tup_2026_07.pdf",
     _TUP2026 + "Dana%20Eti%20Tar%C4%B1m%20%C3%9Cr%C3%BCnleri%20Piyasalar%C4%B1%20Raporu%202026.pdf"),
    (f"{KD}/tepge_sut_tup_2026_07.pdf",
     _TUP2026 + "S%C3%BCt%20%C3%9Cr%C3%BCnleri%20Tar%C4%B1m%20%C3%9Cr%C3%BCnleri%20Piyasalar%C4%B1%20Raporu%20Temmuz-2026.pdf"),
    (f"{KD}/tepge_kirmizi_et_durum_tahmin_2025.pdf",
     _DT2025 + "K%C4%B1rm%C4%B1z%C4%B1%20Et%20Durum%20Tahmin%20Raporu%202025-422.pdf"),
    (f"{KD}/tepge_sut_durum_tahmin_2025.pdf",
     _DT2025 + "S%C3%BCt%20ve%20S%C3%BCt%20%C3%9Cr%C3%BCnleri%20Durum%20Tahmin%20Raporu%202025-423.pdf"),
    (f"{KD}/usk_cig_sut_fiyatlari_2011_2026.html", _USK + "yillara-gore-cig-sut-fiyatlari-2194/"),
    (f"{KD}/usk_2026_tavsiye_fiyatlari.html", _USK + "2026-yili-cig-inek-sutu-tavsiye-fiyatlari-5051/"),
    (f"{KD}/usk_aciklama_5238.html", _USK + "cig-sut-tavsiye-fiyati-ile-ilgili-aciklama-5238/"),
    (f"{KD}/usk_kamuoyu_5320.html", _USK + "kamuoyu-duyurusu-5320/"),
    _rg("rg_20160201_fihrist.htm", "20160201.htm"),
    _rg("rg_20160201-4_teblig_2016-6.htm", "20160201-4.htm"),
    _rg("rg_20160624_fihrist.htm", "20160624.htm"),
    _rg("rg_20160624-5_teblig_2016-26.pdf", "20160624-5.pdf"),
    _rg("rg_20170826_fihrist.htm", "20170826.htm"),
    _rg("rg_20170826-3_teblig_2017-32.htm", "20170826-3.htm"),
    _rg("rg_20180508_fihrist.htm", "20180508.htm"),
    _rg("rg_20180508-5_teblig_2018-21.htm", "20180508-5.htm"),
    _rg("rg_20190311_fihrist.htm", "20190311.htm"),
    _rg("rg_20190311-13_cbk_817.pdf", "20190311-13.pdf"),
    _rg("rg_20190314_fihrist.htm", "20190314.htm"),
    _rg("rg_20190314-9_teblig_2019-22.htm", "20190314-9.htm"),
    _rg("rg_20200609_fihrist.htm", "20200609.htm"),
    _rg("rg_20200609-23_teblig_2020-15.htm", "20200609-23.htm"),
    _rg("rg_20210627_fihrist.htm", "20210627.htm"),
    _rg("rg_20210627-9_teblig_2021-22.htm", "20210627-9.htm"),
    _rg("rg_20230228_fihrist.htm", "20230228.htm"),
    _rg("rg_20230228-7_teblig_2023-8.htm", "20230228-7.htm"),
    _rg("rg_20240726_fihrist.htm", "20240726.htm"),
    _rg("rg_20240726-4_cbk_8760.pdf", "20240726-4.pdf"),
    _rg("rg_20250222_fihrist.htm", "20250222.htm"),
    _rg("rg_20250222-2_teblig_2024-53.htm", "20250222-2.htm"),
    _rg("rg_20261014_fihrist.htm", "20261014.htm"),
    _rg("rg_20261014-3_teblig_2026-28.htm", "20261014-3.htm"),
    (f"{KD}/eurlex_02013R1308-20260818.html", _EURLEX + "HTML/?uri=CELEX:02013R1308-20260818"),
    (f"{KD}/eurlex_32013R1308.pdf", _EURLEX + "PDF/?uri=CELEX:32013R1308"),
    (f"{KD}/eurlex_02013R1370-20181019.html", _EURLEX + "HTML/?uri=CELEX:02013R1370-20181019"),
    (f"{KD}/eurlex_32016R0591.html", _EURLEX + "HTML/?uri=CELEX:32016R0591"),
    (f"{KD}/eurlex_32016R1042.html", _EURLEX + "HTML/?uri=CELEX:32016R1042"),
    (f"{KD}/eurlex_32018R0147.html", _EURLEX + "HTML/?uri=CELEX:32018R0147"),
    (f"{KD}/eurlex_32018R1554.html", _EURLEX + "HTML/?uri=CELEX:32018R1554"),
    (f"{KD}/ec_haber_20161123_smp_ihale.html",
     "https://commission.europa.eu/news-and-media/news/"
     "commission-launches-tender-procedure-limited-quantity-skimmed-milk-powder-intervention-2016-11-23_en"),
    (f"{KD}/ec_pl_20190621_smp_stok_bitti.html",
     "https://poland.representation.ec.europa.eu/news/zapasy-mleka-w-proszku-wyprzedane-2019-06-21_pl"),
    (f"{KD}/esk_2026_besilik_ithalat_sartlari.html",
     "https://www.esk.gov.tr/tr/17194/Yeni-2026-YILI-BESILIK-SIGIR-ITHALATI-BASVURU-SOZLESME-VE-KESIM-SARTLARI"),
    (f"{KD}/haygem_duyuru_244_besilik_talimat.html",
     "https://www.tarimorman.gov.tr/HAYGEM/Duyuru/244/"
     "2026-Yili-Besilik-Hayvan-Ithalati-Basvuru-Ve-Degerlendirme-Talimati-Yayinlanmistir"),
]

# Diğer oturumun kaydettiği ESK faaliyet raporu metinleri (salt okunur; ham_kayit dışı).
# Metin, aynı klasördeki pdf_metin.py'nin pypdf çıktısıdır.
DIS_KAYNAKLAR = [
    (f"{KD}/esk_faaliyet_2025.txt", "https://www.esk.gov.tr/upload/Node/10256/files/2025_Yili_Faaliyet_Raporu+2.pdf"),
    (f"{KD}/esk_faaliyet_2024.txt", "https://www.esk.gov.tr/upload/Node/16534/files/2024_Faaliyet_Raporu.pdf"),
    (f"{KD}/esk_faaliyet_2016.txt", "https://www.esk.gov.tr/upload/Node/16534/files/2016_Yili_Faaliyet_Raporu.pdf"),
]
ADRES = dict(KAYNAKLAR + DIS_KAYNAKLAR)

PSD_HAYVAN = f"{KD}/psd_livestock_csv.zip"
PSD_SUT = f"{KD}/psd_dairy_csv.zip"
DANA_TUP = f"{KD}/tepge_dana_eti_tup_2026_07.pdf"
SUT_TUP = f"{KD}/tepge_sut_tup_2026_07.pdf"
KIRMIZI_DT = f"{KD}/tepge_kirmizi_et_durum_tahmin_2025.pdf"
SUT_DT = f"{KD}/tepge_sut_durum_tahmin_2025.pdf"
USK_TABLO = f"{KD}/usk_cig_sut_fiyatlari_2011_2026.html"
USK_2026 = f"{KD}/usk_2026_tavsiye_fiyatlari.html"
USK_5238 = f"{KD}/usk_aciklama_5238.html"
USK_5320 = f"{KD}/usk_kamuoyu_5320.html"
ESK25, ESK24, ESK16 = (y for y, _ in DIS_KAYNAKLAR)
C1308 = f"{KD}/eurlex_02013R1308-20260818.html"
O1308 = f"{KD}/eurlex_32013R1308.pdf"
C1370 = f"{KD}/eurlex_02013R1370-20181019.html"
R591 = f"{KD}/eurlex_32016R0591.html"
R1042 = f"{KD}/eurlex_32016R1042.html"
R147 = f"{KD}/eurlex_32018R0147.html"
R1554 = f"{KD}/eurlex_32018R1554.html"
EC16 = f"{KD}/ec_haber_20161123_smp_ihale.html"
ECPL = f"{KD}/ec_pl_20190621_smp_stok_bitti.html"
ESK_17194 = f"{KD}/esk_2026_besilik_ithalat_sartlari.html"
HAYGEM_244 = f"{KD}/haygem_duyuru_244_besilik_talimat.html"

AKTARIM_TEPGE = "ikincil: TEPGE (Tarım ve Orman Bakanlığı) yayını; tablonun kaynak satırı TÜİK'i gösteriyor"
AKTARIM_TEPGE_TAHMIN = "ikincil: TEPGE yayını; TÜİK + TEPGE hesaplaması, son yıl TEPGE TAHMİNİ"

# =================================================================== okuma
_ONBELLEK = {}


def oku(yol):
    k = ("b", yol)
    if k not in _ONBELLEK:
        _ONBELLEK[k] = (KOK / yol).read_bytes()
    return _ONBELLEK[k]


def bosluk(s):
    return re.sub(r"\s+", " ", (s or "").replace("\xa0", " ")).strip()


def html_coz(raw):
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return raw.decode("windows-1254")


def html_metin(yol):
    """Etiketler satır sonuna, varlıklar karaktere; boşluklar tekleştirilir."""
    k = ("h", yol)
    if k not in _ONBELLEK:
        s = html_coz(oku(yol))
        s = re.sub(r"(?is)<(style|script)[^>]*>.*?</\1>", " ", s)
        s = re.sub(r"(?is)<!--.*?-->", " ", s)
        s = re.sub(r"<[^>]+>", "\n", s)
        _ONBELLEK[k] = bosluk(html.unescape(s))
    return _ONBELLEK[k]


def pdf_sayfalari(yol):
    k = ("p", yol)
    if k not in _ONBELLEK:
        kullanici = site.getusersitepackages()
        if kullanici not in sys.path:
            sys.path.append(kullanici)
        from pypdf import PdfReader  # noqa: E402  (yalnız PDF gerektiğinde)
        r = PdfReader(io.BytesIO(oku(yol)))
        _ONBELLEK[k] = [(s.extract_text() or "") for s in r.pages]
    return _ONBELLEK[k]


def metin(yol):
    """Alıntı araması için tek satıra indirgenmiş metin."""
    k = ("m", yol)
    if k not in _ONBELLEK:
        if yol.endswith((".htm", ".html")):
            t = html_metin(yol)
        elif yol.endswith(".pdf"):
            t = bosluk(" ".join(pdf_sayfalari(yol)))
        else:
            t = bosluk(oku(yol).decode("utf-8"))
        _ONBELLEK[k] = t
    return _ONBELLEK[k]


def pdf_satirlari(yol, sayfa):
    return [bosluk(s) for s in pdf_sayfalari(yol)[sayfa - 1].split("\n")]


# =================================================================== sayılar
_TR_SAYI = re.compile(r"\d{1,3}(?:\.\d{3})+(?:,\d+)?|\d+(?:,\d+)?")
_AB_SAYI = re.compile(r"\d{1,3}(?: \d{3})+(?:,\d+)?|\d+(?:,\d+)?")


def tr_sayi(s):
    """'1.460.719' -> 1460719 ; '0,735' -> 0.735 ; '5 954 333' -> 5954333."""
    s = s.strip().replace(" ", "")
    if not re.fullmatch(r"\d{1,3}(?:\.\d{3})+(?:,\d+)?|\d+(?:,\d+)?", s):
        raise Hata(f"sayı biçimi tanınmadı: {s!r}")
    return Decimal(s.replace(".", "").replace(",", "."))


def ab_sayi(s):
    """AB metni: '109 000' -> 109000 ; '246,39' -> 246.39."""
    s = s.strip()
    if not re.fullmatch(r"\d{1,3}(?: \d{3})+(?:,\d+)?|\d+(?:,\d+)?", s):
        raise Hata(f"AB sayı biçimi tanınmadı: {s!r}")
    return Decimal(s.replace(" ", "").replace(",", "."))


BICIM = {"tr": (_TR_SAYI, tr_sayi), "ab": (_AB_SAYI, ab_sayi)}


def sayiya(d):
    """Decimal -> JSON sayısı (tamsa int)."""
    if d is None:
        return None
    d = Decimal(d)
    return int(d) if d == d.to_integral_value() else float(d)


def ondalik(x):
    return Decimal(str(x))


def yuvarla(d, adim="0.01"):
    return Decimal(d).quantize(Decimal(adim), rounding=ROUND_HALF_UP)


# Tablo satırı -> n sayı. Boşlukla bölünmüş binlikler ("5 954 333") ve kırık
# ayırıcılar ("19.961. 908") yüzünden olası tüm bölmeler denenir; tek aday kalmalı.
_TEK = re.compile(r"(?:[1-9]\d{0,2}(?:\.\d{3})+|[1-9]\d*|0)(?:,\d+)?")
_BAS = re.compile(r"[1-9]\d{0,2}")
_KUYRUK = re.compile(r"\d{3}")


def _on_isle(s):
    return re.sub(r"(\d)\.\s+(\d{3})(?!\d)", r"\1.\2", s)


def bolumlemeler(parcalar, n):
    sonuc = []

    def git(i, acc):
        if len(acc) > n:
            return
        if i == len(parcalar):
            if len(acc) == n:
                sonuc.append(tuple(acc))
            return
        p = parcalar[i]
        if _TEK.fullmatch(p):
            acc.append(tr_sayi(p))
            git(i + 1, acc)
            acc.pop()
        if _BAS.fullmatch(p):
            j, birlesik = i + 1, p
            while j < len(parcalar) and _KUYRUK.fullmatch(parcalar[j]):
                birlesik += parcalar[j]
                j += 1
                acc.append(Decimal(birlesik))
                git(j, acc)
                acc.pop()

    git(0, [])
    return sonuc


KONTROLLER = {
    None: lambda d: True,
    "son_toplam": lambda d: sum(d[:-1]) == d[-1],
}


def satir_sayilari(govde, n, kontrol=None):
    """Satırı n sayıya böl. Birden çok bölme mümkünse (boşluklu binlikler) `kontrol`
    özdeşliği yalnız aralarında seçim için kullanılır; tek bölme varsa özdeşlik aranmaz
    (kaynaktaki toplam hatası değeri değiştirmez, capraz_denetimler'de raporlanır)."""
    parcalar = _on_isle(govde).split()
    adaylar = bolumlemeler(parcalar, n)
    if len(adaylar) > 1 and kontrol:
        adaylar = [a for a in adaylar if KONTROLLER[kontrol](a)]
    if len(adaylar) != 1:
        raise Hata(f"satır {n} sayıya tek biçimde bölünemedi ({len(adaylar)} aday): {govde!r}")
    return list(adaylar[0])


# =================================================================== kanıt kalıpları
def alinti_bul(yol, desen, bicim="tr", ham=()):
    """Deseni normalize metinde ara; alıntı ve adlandırılmış grupların değerleri.
    Her grup alıntıdaki bir sayıya birebir oturmalı; `ham` içindeki gruplar
    doğrulanmadan metin olarak döner (ör. PDF'te bölünmüş '2 33')."""
    t = metin(yol)
    m = re.search(desen, t)
    if not m:
        raise Hata(f"alıntı deseni bulunamadı: {yol}: {desen[:100]}")
    alinti = m.group(0)
    sayi_re, cevir = BICIM[bicim]
    sayilar = [(x.start(), x.end()) for x in sayi_re.finditer(alinti)]
    degerler = {}
    for ad, deger in m.groupdict().items():
        if deger is None:
            continue
        if ad in ham:
            degerler[ad] = deger
            continue
        bas, son = m.start(ad) - m.start(0), m.end(ad) - m.start(0)
        if (bas, son) not in sayilar:
            raise Hata(f"grup sayı sınırına oturmuyor: {ad}={deger!r} ({yol})")
        degerler[ad] = (cevir(deger), sayilar.index((bas, son)))
    return alinti, degerler


def alinti_kaniti(yol, alinti, sira=None, bicim="tr", carpan=None):
    k = {"tur": "alinti", "dosya": yol, "alinti": alinti}
    if sira is not None:
        k["sayi_sirasi"] = sira
        k["bicim"] = bicim
    if carpan is not None:
        k["carpan"] = carpan
    return k


def olgu(yol, desen, grup, birim, tanim, bicim="tr", carpan=None, **ek):
    """Tek sayılık olgu: değer + birebir alıntı kanıtı."""
    alinti, d = alinti_bul(yol, desen, bicim)
    deger, sira = d[grup]
    if carpan is not None:
        deger = deger * Decimal(str(carpan))
    o = {"deger": sayiya(deger), "birim": birim, "tanim": tanim}
    o.update(ek)
    o["kaynak"] = {"dosya": yol, "adres": ADRES.get(yol)}
    o["kanit"] = alinti_kaniti(yol, alinti, sira, bicim, carpan)
    return o


def beyan(yol, desen, konu, **ek):
    """Sayısız birebir alıntı."""
    alinti, _ = alinti_bul(yol, desen)
    b = {"konu": konu}
    b.update(ek)
    b["kaynak"] = {"dosya": yol, "adres": ADRES.get(yol)}
    b["kanit"] = alinti_kaniti(yol, alinti)
    return b


# =================================================================== PDF tabloları
def pdf_tablo(yol, sayfa, baslik):
    satirlar = pdf_satirlari(yol, sayfa)
    for i, s in enumerate(satirlar):
        if baslik in s:
            kaynak = next((x for x in satirlar[i + 1:] if x.startswith("Kaynak")), None)
            return satirlar, i, kaynak
    raise Hata(f"tablo başlığı bulunamadı: {yol} s.{sayfa}: {baslik!r}")


def pdf_tablo_satiri(yol, sayfa, baslik, etiket, n, kontrol=None):
    satirlar, i, _ = pdf_tablo(yol, sayfa, baslik)
    for s in satirlar[i + 1:]:
        if s.startswith("Kaynak"):
            break
        m = re.fullmatch(re.escape(etiket) + r" (.+)", s)
        if m:
            return s, satir_sayilari(m.group(1), n, kontrol)
    raise Hata(f"satır bulunamadı: {yol} s.{sayfa} [{baslik}] {etiket!r}")


def yil_basligi(yol, sayfa, baslik, yillar):
    satirlar, i, _ = pdf_tablo(yol, sayfa, baslik)
    desen = r"(?<!\d)" + r"\s+".join(str(y) for y in yillar) + r"(?!\d)"
    for s in satirlar[i:i + 6]:
        if re.search(desen, s):
            return s
    raise Hata(f"yıl başlığı bulunamadı: {yol} s.{sayfa} [{baslik}]")


def pdf_kaniti(yol, sayfa, baslik, etiket, satir, n, sutun, kontrol=None, yil_satiri=None):
    k = {"tur": "pdf_satir", "dosya": yol, "sayfa": sayfa, "baslik": baslik, "etiket": etiket,
         "satir": satir, "sutun_sayisi": n}
    if isinstance(sutun, list):
        k["sutunlar_toplami"] = sutun
    else:
        k["sutun"] = sutun
    if kontrol:
        k["kontrol"] = kontrol
    if yil_satiri:
        k["yil_satiri"] = yil_satiri
    return k


def yil_satirli(yol, sayfa, baslik, yillar, n, sutun, kontrol=None):
    degerler, kanit = {}, {}
    for y in yillar:
        satir, sayilar = pdf_tablo_satiri(yol, sayfa, baslik, str(y), n, kontrol)
        d = sum(sayilar[i] for i in sutun) if isinstance(sutun, list) else sayilar[sutun]
        degerler[str(y)] = sayiya(d)
        kanit[str(y)] = pdf_kaniti(yol, sayfa, baslik, str(y), satir, n, sutun, kontrol)
    return degerler, kanit


def etiket_satirli(yol, sayfa, baslik, etiket, yillar, secili):
    yil_satiri = yil_basligi(yol, sayfa, baslik, yillar)
    satir, sayilar = pdf_tablo_satiri(yol, sayfa, baslik, etiket, len(yillar))
    degerler, kanit = {}, {}
    for i, y in enumerate(yillar):
        if y in secili:
            degerler[str(y)] = sayiya(sayilar[i])
            kanit[str(y)] = pdf_kaniti(yol, sayfa, baslik, etiket, satir, len(yillar), i,
                                       yil_satiri=yil_satiri)
    return degerler, kanit


def seri_yap(kaynak, dosya, birim, tanim, aktarim, satir_kimligi, degerler, kanit, **ek):
    s = {"kaynak": kaynak, "dosya": dosya, "adres": ADRES.get(dosya), "birim": birim, "tanim": tanim,
         "aktarim": aktarim, "satir_kimligi": satir_kimligi, "degerler": degerler}
    s.update(ek)
    s["kanit"] = kanit
    return s


def kaynak_satiri(yol, sayfa, baslik):
    _, _, k = pdf_tablo(yol, sayfa, baslik)
    if not k:
        raise Hata(f"'Kaynak' satırı yok: {yol} s.{sayfa} {baslik}")
    return k


# =================================================================== TEPGE (TÜİK kaynaklı)
T9 = "türlerine göre büyükbaş hayvan sayıları (Adet)"
T11 = "büyükbaş ve küçükbaş kesilen hayvan sayıları (Baş)"
T14 = "büyükbaş ve küçükbaş et üretimi (ton)"
T7 = "Tablo 7. Türkiye kırmızı et arz ve kullanımı (Ton)"
T8 = "Tablo 8. Türkiye büyükbaş kırmızı et arz ve kullanımı (Ton)"
S12 = "Tablo 12. Türkiye süt üretimi (Ton)"
S16 = "Tablo 16. Türkiye yağsız süt tozu arz ve kullanımı (Ton)"
SE16 = "Ek Tablo 16. Türkiye Cins ve Irklara Göre Süt Üretimi: 2010-2024 (Bin Ton)"
TUP_D = "Türkiye dana eti verileri (ton)"
TUP_S = "Türkiye süt verileri tablosu (1.000 ton)"
KED = "TEPGE, Kırmızı Et Durum ve Tahmin 2025 (TRGM/TEPGE)"
SDT = "TEPGE, Süt ve Süt Ürünleri Durum ve Tahmin 2025 (TRGM/TEPGE)"
TUPD = "TEPGE, Tarım Ürünleri Piyasaları — Dana Eti, 2026 Temmuz"
TUPS = "TEPGE, Tarım Ürünleri Piyasaları — Süt, 2026 Temmuz"
TUP_KAYNAK_D = r"Tablo ve grafiklerin kaynakları TÜİK, ATB, UKON, TÜRKİYEMBİR ve USDA’dır\."
TUP_KAYNAK_S = r"Tablo ve grafiklerin kaynakları TÜİK, HAYGEM, USK, UNComtrade, FAO, IDF ve CLAL’dir\."


def tepge_serileri():
    s = {}
    y0924 = list(range(2009, 2025))

    d, k = yil_satirli(KIRMIZI_DT, 32, T14, y0924, 3, 0)
    s["tr_sigir_eti_uretimi_ton"] = seri_yap(
        f"{KED} — Ek Tablo 14", KIRMIZI_DT, "ton",
        "Türkiye sığır eti üretimi (Ek Tablo 14, 'Sığır' sütunu). Aynı sayılar Tablo 8'de 'büyükbaş kırmızı et', "
        "TÜP'te 'dana eti' adıyla geçiyor; mandanın ayrıca gösterilmediği, dahil olup olmadığının yazılmadığı not edildi.",
        AKTARIM_TEPGE, "PDF s.32, Ek Tablo 14, yıl satırları 2009–2024, 1. sayı sütunu (Sığır)", d, k,
        kaynak_satiri=kaynak_satiri(KIRMIZI_DT, 32, T14))

    d, k = yil_satirli(KIRMIZI_DT, 27, T11, y0924, 3, 0)
    s["tr_kesilen_sigir_bas"] = seri_yap(
        f"{KED} — Ek Tablo 11", KIRMIZI_DT, "baş",
        "Türkiye'de kesilen sığır sayısı (Ek Tablo 11, 'Sığır' sütunu).",
        AKTARIM_TEPGE, "PDF s.27, Ek Tablo 11, yıl satırları 2009–2024, 1. sayı sütunu (Sığır)", d, k,
        kaynak_satiri=kaynak_satiri(KIRMIZI_DT, 27, T11))

    y1024 = list(range(2010, 2025))
    ks9 = kaynak_satiri(KIRMIZI_DT, 26, T9)
    d, k = yil_satirli(KIRMIZI_DT, 26, T9, y1024, 5, [0, 1, 2], "son_toplam")
    s["tr_sigir_varligi_bas"] = seri_yap(
        f"{KED} — Ek Tablo 9", KIRMIZI_DT, "baş",
        "Türkiye sığır varlığı = kültür + melez + yerli (Ek Tablo 9'un ilk üç sayı sütunu; mandasız). "
        "Satır ayrıştırması 'ilk dört sütun = Toplam' özdeşliğiyle doğrulanır.",
        AKTARIM_TEPGE, "PDF s.26, Ek Tablo 9, yıl satırları 2010–2024, sütun 1+2+3", d, k, kaynak_satiri=ks9)
    d, k = yil_satirli(KIRMIZI_DT, 26, T9, y1024, 5, 3, "son_toplam")
    s["tr_manda_varligi_bas"] = seri_yap(
        f"{KED} — Ek Tablo 9", KIRMIZI_DT, "baş", "Türkiye manda varlığı (Ek Tablo 9, 4. sayı sütunu).",
        AKTARIM_TEPGE, "PDF s.26, Ek Tablo 9, yıl satırları 2010–2024, 4. sayı sütunu (Manda)", d, k,
        kaynak_satiri=ks9)
    d, k = yil_satirli(KIRMIZI_DT, 26, T9, y1024, 5, 4, "son_toplam")
    s["tr_buyukbas_varligi_bas"] = seri_yap(
        f"{KED} — Ek Tablo 9", KIRMIZI_DT, "baş", "Türkiye büyükbaş varlığı (sığır + manda; Ek Tablo 9 'Toplam').",
        AKTARIM_TEPGE, "PDF s.26, Ek Tablo 9, yıl satırları 2010–2024, 5. sayı sütunu (Toplam)", d, k,
        kaynak_satiri=ks9)

    d, k = etiket_satirli(KIRMIZI_DT, 16, T7, "Üretim", list(range(2020, 2026)), range(2020, 2025))
    s["tr_kirmizi_et_uretimi_ton"] = seri_yap(
        f"{KED} — Tablo 7", KIRMIZI_DT, "ton",
        "Türkiye toplam kırmızı et üretimi (büyükbaş + küçükbaş). Tablonun 2025 sütunu TEPGE tahmini olduğu için alınmadı.",
        AKTARIM_TEPGE, "PDF s.16, Tablo 7, 'Üretim' satırı, 2020–2024 sütunları", d, k,
        kaynak_satiri=kaynak_satiri(KIRMIZI_DT, 16, T7))

    tup_kaynak = alinti_kaniti(DANA_TUP, alinti_bul(DANA_TUP, TUP_KAYNAK_D)[0])
    y2125 = list(range(2021, 2026))
    for etiket, anahtar, tanim in (
            ("Üretim", "tr_dana_eti_uretimi_ton", "Türkiye 'dana eti' üretimi (TÜP tablosu). 2021–2024 değerleri Ek Tablo 14 'Sığır' ile aynı."),
            ("Tüketim", "tr_dana_eti_tuketimi_ton", "Türkiye 'dana eti' tüketimi (TÜP tablosu)."),
            ("İthalat", "tr_dana_eti_ithalati_ton", "Türkiye 'dana eti' ithalatı (TÜP tablosu). Ürün ağırlığı mı karkas eşdeğeri mi olduğu belgede yazmıyor."),
            ("İhracat", "tr_dana_eti_ihracati_ton", "Türkiye 'dana eti' ihracatı (TÜP tablosu).")):
        d, k = etiket_satirli(DANA_TUP, 1, TUP_D, etiket, y2125, y2125)
        s[anahtar] = seri_yap(f"{TUPD} — 'Türkiye dana eti verileri (ton)'", DANA_TUP, "ton", tanim,
                              "ikincil: TEPGE yayını; kaynak notu TÜİK, ATB, UKON, TÜRKİYEMBİR ve USDA'yı sayıyor",
                              f"PDF s.1, 'Türkiye dana eti verileri (ton)', '{etiket}' satırı, 2021–2025", d, k,
                              kaynak_satiri=tup_kaynak)

    ks12 = kaynak_satiri(SUT_DT, 28, S12)
    y2024 = list(range(2020, 2025))
    d, k = yil_satirli(SUT_DT, 28, S12, y2024, 5, 0)
    s["tr_toplam_sut_uretimi_ton"] = seri_yap(
        f"{SDT} — Tablo 12", SUT_DT, "ton", "Türkiye toplam süt üretimi (inek + manda + koyun + keçi).",
        AKTARIM_TEPGE, "PDF s.28, Tablo 12, yıl satırları 2020–2024, 1. sayı sütunu (Toplam)", d, k,
        kaynak_satiri=ks12)
    d, k = yil_satirli(SUT_DT, 28, S12, y2024, 5, 1)
    s["tr_inek_sutu_uretimi_ton"] = seri_yap(
        f"{SDT} — Tablo 12", SUT_DT, "ton", "Türkiye inek sütü üretimi.",
        AKTARIM_TEPGE, "PDF s.28, Tablo 12, yıl satırları 2020–2024, 2. sayı sütunu (İnek)", d, k,
        kaynak_satiri=ks12)

    kse16 = kaynak_satiri(SUT_DT, 46, SE16)
    d, k = yil_satirli(SUT_DT, 46, SE16, y1024, 5, 0)
    s["tr_inek_sutu_uretimi_bin_ton"] = seri_yap(
        f"{SDT} — Ek Tablo 16", SUT_DT, "bin ton", "Türkiye sığır (inek) sütü üretimi, uzun seri.",
        AKTARIM_TEPGE, "PDF s.46, Ek Tablo 16, yıl satırları 2010–2024, 1. sayı sütunu (Sığır)", d, k,
        kaynak_satiri=kse16)
    d, k = yil_satirli(SUT_DT, 46, SE16, y1024, 5, 4)
    s["tr_toplam_sut_uretimi_bin_ton"] = seri_yap(
        f"{SDT} — Ek Tablo 16", SUT_DT, "bin ton", "Türkiye toplam süt üretimi, uzun seri.",
        AKTARIM_TEPGE, "PDF s.46, Ek Tablo 16, yıl satırları 2010–2024, 5. sayı sütunu (Toplam)", d, k,
        kaynak_satiri=kse16)

    tups_kaynak = alinti_kaniti(SUT_TUP, alinti_bul(SUT_TUP, TUP_KAYNAK_S)[0])
    d, k = etiket_satirli(SUT_TUP, 1, TUP_S, "Üretim", y2125, y2125)
    s["tr_toplam_sut_uretimi_bin_ton_tup"] = seri_yap(
        f"{TUPS} — 'Türkiye süt verileri tablosu (1.000 ton)'", SUT_TUP, "bin ton",
        "Türkiye toplam süt üretimi; 2025'in tek kaynağı. 2021–2024 Ek Tablo 16 ile aynı.",
        "ikincil: TEPGE yayını; kaynak notu TÜİK, HAYGEM, USK, UNComtrade, FAO, IDF ve CLAL'i sayıyor",
        "PDF s.1, 'Türkiye süt verileri tablosu (1.000 ton)', 'Üretim' satırı, 2021–2025", d, k,
        kaynak_satiri=tups_kaynak)

    ks16 = kaynak_satiri(SUT_DT, 32, S16)
    for etiket, anahtar, tanim in (
            ("Üretim", "tr_yagsiz_sut_tozu_uretimi_ton", "Türkiye yağsız süt tozu üretimi."),
            ("İthalat", "tr_yagsiz_sut_tozu_ithalati_ton", "Türkiye yağsız süt tozu ithalatı."),
            ("İhracat", "tr_yagsiz_sut_tozu_ihracati_ton", "Türkiye yağsız süt tozu ihracatı."),
            ("Toplam Yurtiçi Kullanım", "tr_yagsiz_sut_tozu_yurtici_kullanim_ton", "Türkiye yağsız süt tozu yurt içi kullanımı.")):
        d, k = etiket_satirli(SUT_DT, 32, S16, etiket, y2125, y2125)
        s[anahtar] = seri_yap(
            f"{SDT} — Tablo 16", SUT_DT, "ton", tanim + " 2025 sütunu '2025/a' = TEPGE tahmini.",
            AKTARIM_TEPGE_TAHMIN, f"PDF s.32, Tablo 16, '{etiket}' satırı, 2021–2025/a", d, k,
            tahmin_yillari=["2025"], kaynak_satiri=ks16)

    s["tr_toplanan_inek_sutu_milyon_ton"] = tekil_seri(
        f"{SDT} — 3. Türkiye'de Durum: 2024 (metin)", SUT_DT, "milyon ton (metinde yuvarlanmış)",
        "Ticari işletmelerce toplanan inek sütü; yalnız metinde, yuvarlanmış olarak var (TÜİK aylık serisi erişilemedi).",
        AKTARIM_TEPGE, "2024",
        r"Toplanan inek sütü miktarı %(?P<a>10) artarak (?P<d>11,2) milyon tona", "d")
    s["tr_sut_toplama_isleme_satilan_milyon_ton"] = tekil_seri(
        f"{TUPS} (metin)", SUT_TUP, "milyon ton (metinde yuvarlanmış)",
        "Süt toplama merkezlerine ve süt işleme tesislerine satılan süt (tüm türler olabilir; belgede tür ayrımı yok).",
        "ikincil: TEPGE yayını", "2025",
        r"(?P<y>2025) yılı süt toplama merkezlerine ve süt işleme tesislerine satılan süt miktarı (?P<d>13) milyon tondur\.",
        "d")
    return s


def tekil_seri(kaynak, dosya, birim, tanim, aktarim, yil, desen, grup):
    alinti, d = alinti_bul(dosya, desen)
    deger, sira = d[grup]
    return seri_yap(kaynak, dosya, birim, tanim, aktarim, "metin alıntısı (kanit.alinti)",
                    {yil: sayiya(deger)}, {yil: alinti_kaniti(dosya, alinti, sira)})


# =================================================================== PSD
def psd_oku(yol):
    k = ("psd", yol)
    if k not in _ONBELLEK:
        z = zipfile.ZipFile(io.BytesIO(oku(yol)))
        adlar = z.namelist()
        if len(adlar) != 1:
            raise Hata(f"PSD zip'inde beklenmeyen içerik: {adlar}")
        satirlar = list(csv.DictReader(io.StringIO(z.read(adlar[0]).decode("utf-8-sig"))))
        _ONBELLEK[k] = (adlar[0], satirlar)
    return _ONBELLEK[k]


def psd_deger(yol, emtia, ulke, oznitelik, yil):
    _, satirlar = psd_oku(yol)
    bul = [x for x in satirlar if x["Commodity_Code"].strip() == emtia and x["Country_Code"].strip() == ulke
           and x["Attribute_ID"].strip() == oznitelik and x["Market_Year"].strip() == str(yil)]
    if len(bul) != 1:
        raise Hata(f"PSD satırı tek değil ({len(bul)}): {emtia}/{ulke}/{oznitelik}/{yil}")
    return Decimal(bul[0]["Value"].strip()), bul[0]


PSD_TR_EMTIA = [(PSD_HAYVAN, "0011000"), (PSD_HAYVAN, "0111000"), (PSD_SUT, "0223000"), (PSD_SUT, "0224200"),
                (PSD_SUT, "0224400"), (PSD_SUT, "0230000"), (PSD_SUT, "0240000")]


def psd_turkiye_kapsam():
    out = []
    for yol, kod in PSD_TR_EMTIA:
        csv_adi, satirlar = psd_oku(yol)
        adlar = {x["Commodity_Description"].strip() for x in satirlar if x["Commodity_Code"].strip() == kod}
        if len(adlar) != 1:
            raise Hata(f"PSD emtia adı tek değil: {kod} {adlar}")
        ad = adlar.pop()
        tr = [x for x in satirlar if x["Country_Code"].strip() == "TU" and x["Commodity_Code"].strip() == kod]
        yillar = sorted({int(x["Market_Year"]) for x in tr})
        birimler = sorted({x["Unit_Description"].strip() for x in tr})
        out.append({
            "dosya": yol, "csv": csv_adi, "emtia_kodu": kod, "emtia": ad, "ulke_kodu": "TU",
            "satir_sayisi": len(tr), "ilk_yil": yillar[0] if yillar else None,
            "son_yil": yillar[-1] if yillar else None,
            "yil_2009_2025_satir_sayisi": sum(1 for x in tr if 2009 <= int(x["Market_Year"]) <= 2025),
            "birimler": birimler,
        })
    return out


def psd_ab_serileri():
    s = {}
    for oznitelik, anahtar, tanim in (
            ("028", "ab_yagsiz_sut_tozu_uretimi_bin_ton", "AB yağsız süt tozu üretimi (PSD 'Production')."),
            ("176", "ab_yagsiz_sut_tozu_donem_sonu_stok_bin_ton",
             "AB yağsız süt tozu dönem sonu stoku (PSD 'Ending Stocks'); kamu müdahale stoku ile özel stoklar ayrılmıyor.")):
        degerler, kanit, birimler = {}, {}, set()
        for yil in range(2014, 2021):
            d, satir = psd_deger(PSD_SUT, "0224200", "E4", oznitelik, yil)
            degerler[str(yil)] = sayiya(d)
            birimler.add(satir["Unit_Description"].strip())
            kanit[str(yil)] = {"tur": "psd", "dosya": PSD_SUT, "Commodity_Code": "0224200", "Country_Code": "E4",
                               "Attribute_ID": oznitelik, "Market_Year": str(yil),
                               "Attribute_Description": satir["Attribute_Description"].strip(),
                               "Calendar_Year": satir["Calendar_Year"].strip(), "Month": satir["Month"].strip()}
        if birimler != {"(1000 MT)"}:
            raise Hata(f"PSD birimi beklenmedik: {birimler}")
        s[anahtar] = seri_yap(
            "USDA FAS PSD toplu CSV (psd_dairy.csv), ülke 'European Union' (E4)", PSD_SUT, "bin ton (PSD '(1000 MT)')",
            tanim + " AB üye kapsamı PSD tanımına bağlı.", "birincil (USDA tahmini)",
            f"psd_dairy.csv: Commodity_Code=0224200, Country_Code=E4, Attribute_ID={oznitelik}, Market_Year=2014–2020",
            degerler, kanit)
    return s


# =================================================================== USK
AYLAR = {"ocak": 1, "şubat": 2, "mart": 3, "nisan": 4, "mayıs": 5, "haziran": 6, "temmuz": 7,
         "ağustos": 8, "eylül": 9, "ekim": 10, "kasım": 11, "aralık": 12}
_DONEM = re.compile(r"(\d{1,2})\s*(?:([^\W\d_]+)(?:\s+(\d{4}))?)?\s*[–-]\s*"
                    r"(?:(\d{1,2})\s*([^\W\d_]+)(?:\s+(\d{4}))?)?")
_FIYAT = re.compile(r"(\d+,\d+)(?:\s*[–-]\s*(\d+,\d+))?\s*(\**)")


def tablepress_satirlari(yol, tablo_id):
    s = html_coz(oku(yol))
    m = re.search(r'(?s)<table[^>]*id="%s".*?</table>' % re.escape(tablo_id), s)
    if not m:
        raise Hata(f"tablo yok: {yol} #{tablo_id}")
    out = []
    for r in re.finditer(r'(?s)<tr class="(row-\d+)(?: [^"]*)?">(.*?)</tr>', m.group(0)):
        hucreler = [bosluk(html.unescape(re.sub(r"<[^>]+>", " ", h)))
                    for h in re.findall(r"(?s)<t[dh][^>]*>(.*?)</t[dh]>", r.group(2))]
        out.append((r.group(1), hucreler))
    return out


def usk_donem(metin_, yil):
    m = _DONEM.fullmatch(metin_.strip())
    if not m or yil is None:
        raise Hata(f"USK dönem metni çözülemedi: {metin_!r}")
    g1, ay1, y1, g2, ay2, y2 = m.groups()
    ay1 = ay1 or ay2
    if ay1 is None or kucult(ay1) not in AYLAR:
        raise Hata(f"USK ayı tanınmadı: {metin_!r}")
    bas = datetime.date(int(y1 or yil), AYLAR[kucult(ay1)], int(g1))
    bit = None
    if g2:
        if kucult(ay2) not in AYLAR:
            raise Hata(f"USK ayı tanınmadı: {metin_!r}")
        bit = datetime.date(int(y2 or yil), AYLAR[kucult(ay2)], int(g2))
    return bas, bit


def usk_fiyat(metin_):
    m = _FIYAT.fullmatch(metin_.strip())
    if not m:
        raise Hata(f"USK fiyat metni çözülemedi: {metin_!r}")
    a, b, yildiz = m.groups()
    if b:
        return None, [tr_sayi(a), tr_sayi(b)], yildiz
    return tr_sayi(a), None, yildiz


def usk_tablosu():
    """tablepress-27 satırları -> dönemler (yürürlük tarihleriyle)."""
    yil, yil_satiri, donemler = None, None, []
    for sid, h in tablepress_satirlari(USK_TABLO, "tablepress-27"):
        if len(h) != 2:
            raise Hata(f"USK satırı iki hücreli değil: {sid} {h}")
        if h[0] == "DÖNEM":
            continue
        m = re.fullmatch(r"(\d{4}) YILI\s*\**", h[0])
        if m and h[1] == "TL/litre":
            yil, yil_satiri = int(m.group(1)), sid
            continue
        bas, bit = usk_donem(h[0], yil)
        fiyat, aralik, yildiz = usk_fiyat(h[1])
        donemler.append({"baslangic": bas.isoformat(), "bitis": bit.isoformat() if bit else None,
                         "fiyat_tl_litre": sayiya(fiyat), "aralik_tl_litre": [sayiya(x) for x in aralik] if aralik else None,
                         "dipnot": yildiz or None,
                         "kanit": {"tur": "tablepress", "dosya": USK_TABLO, "tablo": "tablepress-27", "satir": sid,
                                   "hucreler": h, "yil_satiri": yil_satiri, "yil": yil}})
    return donemler


def usk_dipnotlari():
    t = metin(USK_TABLO)
    i = t.find("* %3,6 yağlı")
    j = t.find("Kategoriler:", i)
    if i < 0 or j < 0:
        raise Hata("USK dipnot alanı bulunamadı")
    out = {}
    for p in re.split(r" (?=\*{1,4} )", t[i:j].strip()):
        m = re.fullmatch(r"(\*{1,4}) (.+)", p)
        if not m:
            raise Hata(f"USK dipnotu çözülemedi: {p!r}")
        out[m.group(1)] = m.group(2)
    return out


def usk_serisi():
    donemler = usk_tablosu()
    degerler = {d["baslangic"]: d["fiyat_tl_litre"] for d in donemler}
    sureklilik = []
    for a, b in zip(donemler, donemler[1:]):
        if a["bitis"] is None:
            sureklilik.append(f"{a['baslangic']} dönemi açık uçlu ama ardından {b['baslangic']} geliyor")
            continue
        ertesi = (datetime.date.fromisoformat(a["bitis"]) + datetime.timedelta(days=1)).isoformat()
        if ertesi != b["baslangic"]:
            sureklilik.append(f"{a['bitis']} ile {b['baslangic']} arası boşluk/çakışma")
    sayfa_tarihi, _ = alinti_bul(USK_TABLO, r"2011 – 2026 Yılları Arası Çiğ Süt Fiyatları (?P<g>12) Ocak (?P<y>2026)")
    return seri_yap(
        "Ulusal Süt Konseyi — '2011 – 2026 Yılları Arası Çiğ Süt Fiyatları' (tablepress-27)", USK_TABLO, "TL/litre",
        "USK çiğ (inek) süt tavsiye fiyatı; anahtar = yürürlük başlangıcı. Yağ/protein bazı dipnotla değişiyor "
        "(*: %3,6/%3,2; **: %3,5/%3,1). 1 Mayıs–30 Haziran 2021 tek fiyat değil sınıf aralığı (****) olduğundan null.",
        "birincil", "tablepress-27, row-N satırları; yıl başlık satırı + dönem satırı", degerler,
        {d["baslangic"]: d["kanit"] for d in donemler},
        donemler=[{k: v for k, v in d.items() if k != "kanit"} for d in donemler],
        dipnotlar=usk_dipnotlari(), sureklilik_denetimi=sureklilik or ["kesintisiz"],
        sayfa_tarihi_alintisi=alinti_kaniti(USK_TABLO, sayfa_tarihi),
        son_durum=[
            beyan(USK_5238, r"%3,6 yağ ve %3,2 protein içeriğine sahip çiğ inek sütü tavsiye satış fiyatı üreticinin "
                            r"eline litre başına net geçecek şekilde \(çiğ süt desteği hariç\) 24,30 TL/Litre olarak "
                            r"uygulanmasına devam edilecektir\.",
                  "16 Temmuz 2026 açıklaması: 24,30 TL/L sürüyor", tarih="2026-07-16"),
            beyan(USK_5320, r"Toplantıda çiğ süt tavsiye fiyatına ilişkin nihai bir karar alınmamış olup, konunun "
                            r"ilerleyen bir tarihte gerçekleştirilecek Yönetim Kurulu toplantısında yeniden "
                            r"değerlendirilmesi kararlaştırılmıştır\.",
                  "30 Ekim 2026 duyurusu: yeni fiyat kararı yok", tarih="2026-10-30"),
        ])


# =================================================================== ESK (diğer oturumun metinleri)
ESK25_DAMIZLIK = (r"Kurumumuz tarafından Tarım İşletmeleri Genel Müdürlüğüne \(TİGEM\) teslim edilmek üzere (?P<a>[\d.]+) "
                  r"baş damızlık sığır ve Türkiye Kırımızı Et Üreticileri Merkez Birliğine \(TÜKETBİR\) teslim edilmek "
                  r"üzere (?P<b>[\d.]+) baş damızlık sığır olmak üzere toplam (?P<d>[\d.]+) baş damızlık sığır ithalatı "
                  r"gerçekleştirilmiştir\.")
ESK24_KESIMLIK = (r"Güney Amerika ülkelerinden (?P<g>[\d.]+) baş, Avrupa ülkelerinden ise (?P<a>[\d.]+) baş olmak "
                  r"üzere toplam (?P<d>[\d.]+) baş kesimlik hayvan")
ESK24_ET = (r"Avrupa ülkelerinden (?P<ab>[\d.]+) ton, Ukrayna’dan (?P<ua>[\d.]+) ton olmak üzere (?P<k>[\d.]+) ton "
            r"taze/soğutulmuş kemiksiz sığır eti ile (?P<c>[\d.]+) ton taze/soğutulmuş çeyrek karkas sığır eti "
            r"ithalatı gerçekleştirilmiştir\.")
ESK25_PROGRAM = (r"2025 Yılı Süt Alım Faaliyetleri Programı Değerlendirme \(Kg\) Cinsi Program Gerçekleşme Çiğ Süt "
                 r"(?P<cp>[\d.]+) (?P<cg>[\d.]+) Süt Tozu \(Regülasyon\) (?P<sp>[\d.]+) (?P<sg>[\d.]+) Krema "
                 r"\(Regülasyon\) (?P<kp>[\d.]+) (?P<kg>[\d.]+)")
ESK25_YSST_SATIS = (r"e -ihale yöntemi ile yağsız süt tozu satışı için (?P<n>\d+) defa e -ihale yapılmış olup toplam "
                    r"(?P<s>[\d.]+) ton yağsız süt tozu nun ihraç koşullu olmak k aydıyla satışı tamamlanmıştır\. 2025 "
                    r"yılında satışı gerçekleştirilmeyen (?P<d>[\d.]+) ton yağsız süt tozu satışının ise 2026 yılında "
                    r"gerçekleştirilmesi planlanmaktadır\.")
ESK25_YSST_SATIS_TABLO = (r"2025 Yılı Süt Regülasyonu Kapsamında Alınan Yağsız Süt Tozlarının Satış Miktarları Kombina "
                          r"Ürün Adı Miktar \(Kg\) Denizli Et Kombinası Müdürlüğü Yağsız Süt Tozu (?P<a>[\d.]+) Sincan Et "
                          r"Kombinası Müdürlüğü Yağsız Süt Tozu (?P<b>[\d.]+) Sakarya Et Kombinası Müdürlüğü Yağsız Süt "
                          r"Tozu (?P<c>[\d.]+) Toplam (?P<t>[\d.]+)")
ESK24_YSST_SATIS = (r"2024 yılında; e-ihale yöntemi ile 14\.03\.2024 tarihinde yurt içi piyasaya toplam (?P<yi>[\d.]+) kg "
                    r"\(2023 yılından devreden\); 23\.08\.2024 ve 18\.10\.2024 tarihlerinde ise yurt dışı piyasaya toplam "
                    r"(?P<yd>[\d.]+) kg yağsız süt tozu satışı gerçekleştirilmiştir\. 2024 yılında satışı "
                    r"gerçekleştirilmeyen (?P<d>[\d.]+) kg yağsız süt tozu satışının ise 2025 yılında gerçekleştirilmesi "
                    r"planlanmaktadır\.")
ESK24_YSST_SATIS_TABLO = (r"2024 Yılı Süt Regülasyonu Kapsamında Alınan Yağsız Süt Tozlarının Satış Miktarları Kombina "
                          r"Ürün Adı Miktar \(Kg\) Denizli Et Kombinası Müdürlüğü Yağsız Süt Tozu (?P<a>[\d.]+) Sincan Et "
                          r"Kombinası Müdürlüğü Yağsız Süt Tozu (?P<b>[\d.]+) TOPLAM (?P<t>[\d.]+)")


def esk_olcek():
    e25 = {
        "besilik_sigir_ithalati_bas": olgu(
            ESK25, r"“Besilik Sığır Uygulama Talimatı” kapsamında (?P<y>2025) yılında besici/üreticilere verilmek "
                   r"üzere (?P<d>[\d.]+) baş besilik sığır ithalatı gerçekleştirilmiştir\.",
            "d", "baş", "ESK'nin 2025'te besici/üreticilere verilmek üzere ithal ettiği besilik sığır."),
        "kesimlik_canli_sigir_ithalati_bas": olgu(
            ESK25, r"Güney Amerika ülkelerinden (?P<d>[\d.]+) baş canlı kesimlik sığır ithalatı gerçekleştirilmiştir\.",
            "d", "baş", "ESK'nin 2025'te Güney Amerika'dan ithal ettiği canlı kesimlik sığır."),
        "damizlik_sigir_ithalati_bas": olgu(
            ESK25, ESK25_DAMIZLIK, "d", "baş",
            "ESK'nin 2025'te TİGEM ve TÜKETBİR'e teslim edilmek üzere ithal ettiği damızlık sığır (cümledeki toplam; "
            "parçaların toplamı için bkz. capraz_denetimler/esk_metin_toplamlari)."),
        "kemiksiz_sigir_eti_ithalati_ton": olgu(
            ESK25, r"Avrupa ülkeleri ve Ukrayna’dan toplam (?P<k>[\d.]+) ton taze/soğutulmuş kemiksiz sığır eti ve "
                   r"(?P<c>[\d.]+) ton taze/soğutulmuş çeyrek karkas sığır eti ithalatı gerçekleştirilmiştir\.",
            "k", "ton (ürün ağırlığı)", "ESK 2025 taze/soğutulmuş kemiksiz sığır eti ithalatı."),
        "ceyrek_karkas_sigir_eti_ithalati_ton": olgu(
            ESK25, r"Avrupa ülkeleri ve Ukrayna’dan toplam (?P<k>[\d.]+) ton taze/soğutulmuş kemiksiz sığır eti ve "
                   r"(?P<c>[\d.]+) ton taze/soğutulmuş çeyrek karkas sığır eti ithalatı gerçekleştirilmiştir\.",
            "c", "ton (ürün ağırlığı)", "ESK 2025 taze/soğutulmuş çeyrek karkas sığır eti ithalatı."),
    }
    t27 = (r"Tablo 27: 2025 Yılı Süt Regülasyonu Kapsamında Satın Alınan Yağsız Süt Tozu, Krema ve Tereyağı "
           r"Miktarları Kombinalar Yağsız Süt Tozu \(Kg\) Krema \(Kg\) Tereyağı \(Kg\) "
           r"Denizli (?P<a1>[\d.]+) (?P<a2>[\d.]+) (?P<a3>[\d.]+) Sakarya (?P<b1>[\d.]+) - (?P<b3>[\d.]+) "
           r"Sincan (?P<c1>[\d.]+) (?P<c2>[\d.]+) (?P<c3>[\d.]+) Genel Toplam (?P<t1>[\d.]+) (?P<t2>[\d.]+) (?P<t3>[\d.]+)")
    e25["yagsiz_sut_tozu_alimi_kg"] = olgu(ESK25, t27, "t1", "kg", "ESK 2025 süt regülasyonu yağsız süt tozu alımı (Tablo 27 Genel Toplam).")
    e25["krema_alimi_kg"] = olgu(ESK25, t27, "t2", "kg", "ESK 2025 süt regülasyonu krema alımı (Tablo 27).")
    e25["tereyagi_alimi_kg"] = olgu(ESK25, t27, "t3", "kg", "ESK 2025 süt regülasyonu tereyağı alımı (Tablo 27).")
    ozet = (r"(?P<cs>[\d.]+) ton çiğ süt alımı, (?P<st>[\d.]+) ton süt tozu alımı ve (?P<kr>[\d.]+) ton krema alımı")
    e25["metin_cig_sut_alimi_ton"] = olgu(ESK25, ozet, "cs", "ton (metin)", "Faaliyet raporu özet cümlesindeki çiğ süt alımı; tabloda aynı miktar LİTRE olarak geçiyor (bkz. capraz_denetimler).")
    e25["metin_sut_tozu_alimi_ton"] = olgu(ESK25, ozet, "st", "ton (metin)", "Özet cümlesindeki süt tozu alımı (Tablo 27'nin yuvarlanmışı).")
    e25["cig_sut_alimi_litre"] = olgu(
        ESK25, r"2025 yılında sözleşmeli usulde süt alımı yapılarak süt ürünleri üretimine devam edilmiştir\. Yıl "
               r"içerisinde (?P<n>\d+) farklı tedarikçiden çiğ süt alımı yapılmıştır\. 2025 yılında çiğ süt alım "
               r"miktarında 2024 yılına göre % (?P<a>\d+,\d+) artış sağlanarak toplamda (?P<d>[\d.]+) litre çiğ süt alınmıştır\.",
        "d", "litre",
        "ESK'nin kendi süt ürünleri üretimi için sözleşmeli usulde aldığı çiğ süt (regülasyon alımı değil; Tablo 28'de "
        "Yozgat Et ve Süt Kombinası satırı, bkz. tablo_28_satiri).",
        tablo_28_satiri=alinti_kaniti(ESK25, alinti_bul(
            ESK25, r"Yozgat Et ve Süt Kombinası Müdürlüğü Çiğ Süt (?P<p>[\d.]+) (?P<g>[\d.]+)")[0]))
    e25["ysst_alim_programi_kg"] = olgu(
        ESK25, ESK25_PROGRAM, "sp", "kg",
        "ESK 2025 süt alım programındaki yağsız süt tozu (regülasyon) hedefi; aynı satırın gerçekleşmesi Tablo 27 toplamıyla aynı.")
    e25["ysst_e_ihale_sayisi"] = olgu(ESK25, ESK25_YSST_SATIS, "n", "ihale",
                                      "2025'te regülasyon yağsız süt tozu satışı için yapılan e-ihale sayısı.")
    e25["ysst_ihrac_kosullu_satis_ton"] = olgu(
        ESK25, ESK25_YSST_SATIS, "s", "ton",
        "2025'te e-ihaleyle 'ihraç koşullu' satışı tamamlanan regülasyon yağsız süt tozu (metindeki 'e -ihale', "
        "'tozu nun', 'k aydıyla' boşlukları PDF metin çıkarımından).")
    e25["ysst_2026ya_devreden_ton"] = olgu(ESK25, ESK25_YSST_SATIS, "d", "ton",
                                           "2025'te satılmayan, 2026'da satılması planlanan regülasyon yağsız süt tozu.")
    e25["ysst_satis_tablosu_kg"] = olgu(ESK25, ESK25_YSST_SATIS_TABLO, "t", "kg",
                                        "Tablo 42 (2025 regülasyon yağsız süt tozu satışları) toplamı; metindeki 20.092 tondan farklı.")
    e25["sigir_eti_ithalati_toplam_ton"] = {
        "deger": e25["kemiksiz_sigir_eti_ithalati_ton"]["deger"] + e25["ceyrek_karkas_sigir_eti_ithalati_ton"]["deger"],
        "birim": "ton (ürün ağırlığı)", "tanim": "Kemiksiz + çeyrek karkas (karkas eşdeğerine çevrilmeden toplandı).",
        "kanit": {"tur": "hesap", "islem": "toplam",
                  "girdiler": ["olcek/esk_2025/kemiksiz_sigir_eti_ithalati_ton/deger",
                               "olcek/esk_2025/ceyrek_karkas_sigir_eti_ithalati_ton/deger"]}}
    e25["beyanlar"] = [
        beyan(ESK25, r"Tarım ve Orman Bakanlığı tarafından 22 Şubat 2025 tarihli 32821 sayılı Resmi Gazete’de "
                     r"yayımlanan Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği doğrultusunda 2025 "
                     r"yılında süt piyasaları regülasyonu görevi Et ve Süt Kurumuna verilmiştir\.",
              "2025 süt regülasyonunun dayanağı: RG 22.02.2025/32821 tebliği"),
        beyan(ESK25, r"Et ve Süt Kurumu, süt piyasasında yaşanan fiyat dalgalanmalarına karşı süt üreticilerimizi "
                     r"korumak, çiğ süt fiyatlarının Ulusal Süt Konseyi tarafından belirlenen tavsiye fiyatın altına "
                     r"inmesini engellemek, istikrarı sağlamak, damızlık sığırların kesime sevkini önlemek için sektörde "
                     r"oluşan arz fazlası sütü Ulusal Süt Konseyinin belirlediği referans fiyattan alarak süt piyasasını "
                     r"2016 yılından bu yana regüle etmektedir\.",
              "alım fiyatı esası: USK referans fiyatı (ESK beyanı; tebliğde yazmıyor)"),
        beyan(ESK25, r"2025 yılında regülasyon faaliyetlerimize süt tozu alımının yanı sıra tereyağı ve krema alımı da "
                     r"eklenmiştir\.", "2025'te regülasyona tereyağı ve krema alımı eklendi"),
    ]
    e24 = {
        "besilik_tedarik_yaklasik_bas": olgu(
            ESK24, r"2024 yılı besilik sığır ithalatı kapsamında ESK tarafından (?P<u>[\d.]+) farklı üreticiye "
                   r"toplamda yaklaşık (?P<d>\d+) bin baş besilik hayvan tedarik edilmiştir\.",
            "d", "baş (yaklaşık; metinde 'yaklaşık 545 bin')", "ESK 2024 besilik hayvan tedariki.", carpan=1000),
        "kesimlik_hayvan_ithalati_bas": olgu(
            ESK24, ESK24_KESIMLIK, "d", "baş", "ESK 2024 kesimlik hayvan ithalatı (Güney Amerika + Avrupa)."),
    }
    e24["kemiksiz_sigir_eti_ithalati_ton"] = olgu(ESK24, ESK24_ET, "k", "ton (ürün ağırlığı)", "ESK 2024 kemiksiz sığır eti ithalatı (Avrupa + Ukrayna).")
    e24["ceyrek_karkas_sigir_eti_ithalati_ton"] = olgu(ESK24, ESK24_ET, "c", "ton (ürün ağırlığı)", "ESK 2024 çeyrek karkas sığır eti ithalatı.")
    e24["sigir_eti_ithalati_toplam_ton"] = {
        "deger": e24["kemiksiz_sigir_eti_ithalati_ton"]["deger"] + e24["ceyrek_karkas_sigir_eti_ithalati_ton"]["deger"],
        "birim": "ton (ürün ağırlığı)", "tanim": "Kemiksiz + çeyrek karkas.",
        "kanit": {"tur": "hesap", "islem": "toplam",
                  "girdiler": ["olcek/esk_2024/kemiksiz_sigir_eti_ithalati_ton/deger",
                               "olcek/esk_2024/ceyrek_karkas_sigir_eti_ithalati_ton/deger"]}}
    t37 = (r"2024 Yılı Süt Regülasyonu Kapsamında Satın Alınan Yağsız Süt Tozu Miktarları Kombina Ürün Adı Miktar "
           r"Denizli Et Kombinası Müdürlüğü Yağsız Süt Tozu (?P<a>[\d.]+) kg Sakarya Et Kombinası Müdürlüğü Yağsız "
           r"Süt Tozu (?P<b>[\d.]+) kg Sincan Et Kombinası Müdürlüğü Yağsız Süt Tozu (?P<c>[\d.]+) kg TOPLAM (?P<t>[\d.]+) kg")
    e24["yagsiz_sut_tozu_alimi_kg"] = olgu(ESK24, t37, "t", "kg", "ESK 2024 süt regülasyonu yağsız süt tozu alımı (Tablo 37 TOPLAM).")
    e24["ysst_yurtici_satis_kg"] = olgu(ESK24, ESK24_YSST_SATIS, "yi", "kg",
                                        "14.03.2024 e-ihalesiyle yurt içi piyasaya satılan yağsız süt tozu (2023'ten devreden).")
    e24["ysst_yurtdisi_satis_kg"] = olgu(ESK24, ESK24_YSST_SATIS, "yd", "kg",
                                         "23.08.2024 ve 18.10.2024 e-ihaleleriyle yurt dışı piyasaya satılan yağsız süt tozu.")
    e24["ysst_2025e_devreden_kg"] = olgu(ESK24, ESK24_YSST_SATIS, "d", "kg",
                                         "2024'te satılmayan, 2025'te satılması planlanan yağsız süt tozu.")
    e16 = {"beyanlar": [beyan(
        ESK16, r"İlk resmi müdahale alımlarını 24\.03\.2016 tarihinde başlatan Et ve Süt Kurumu, sütte müdahale "
               r"alımlarını sözleşme kapsamında birlikler/kooperatifler aracılığı ile Ulusal Süt Konseyinin ilan "
               r"ettiği referans çiğ süt fiyatını uygulamak şartıyla yağsız süt tozu alımı olarak gerçekleştirmiştir\.",
        "ilk müdahale alımı 24.03.2016; USK referans fiyatı şartı", tarih="2016-03-24")]}
    return {"esk_2025": e25, "esk_2024": e24, "esk_2016": e16}


def oran(tanim, pay_yolu, payda_yolu, veri, uyari, pay_carpan=None, payda_carpan=None):
    pay = ondalik(yol_degeri(veri, pay_yolu))
    payda = ondalik(yol_degeri(veri, payda_yolu))
    p = pay * Decimal(str(pay_carpan or 1))
    q = payda * Decimal(str(payda_carpan or 1))
    o = {"tanim": tanim, "pay": {"yol": pay_yolu, "deger": sayiya(pay)}, "payda": {"yol": payda_yolu, "deger": sayiya(payda)}}
    if pay_carpan:
        o["pay"]["carpan"] = pay_carpan
    if payda_carpan:
        o["payda"]["carpan"] = payda_carpan
    o["oran_yuzde"] = sayiya(yuvarla(p / q * 100))
    o["uyari"] = uyari
    return o


def yol_degeri(veri, yol):
    """'a/b/0/c' biçimli iç yolu çöz; listede sayı sıra, ad ise 'ad'/'anahtar' alanıyla eşleşir."""
    x = veri
    for p in yol.split("/"):
        if isinstance(x, list):
            if p.isdigit() and int(p) < len(x):
                x = x[int(p)]
                continue
            bul = [e for e in x if isinstance(e, dict) and p in (e.get("ad"), e.get("anahtar"))]
            if len(bul) != 1:
                raise Hata(f"yol çözülemedi: {yol} ({p})")
            x = bul[0]
        else:
            if not isinstance(x, dict) or p not in x:
                raise Hata(f"yol çözülemedi: {yol} ({p})")
            x = x[p]
    return x


REFERANS_ALANLARI = ("esk_beyani_2025", "esk_beyani_2016", "teblig_2016_6_fiyat_tanimi", "esk_2025_raporundaki_ad",
                     "ayrinti", "yol")
REFERANS_LISTELERI = ("girdiler", "psd_baglam")


def referanslar(x):
    """Çıktıdaki iç yol göndermeleri (öz denetimde çözülebilmeleri sınanır)."""
    if isinstance(x, dict):
        for k, val in x.items():
            if k in REFERANS_ALANLARI and isinstance(val, str):
                yield val
            elif k in REFERANS_LISTELERI and isinstance(val, list) and all(isinstance(s, str) for s in val):
                yield from val
            else:
                yield from referanslar(val)
    elif isinstance(x, list):
        for val in x:
            yield from referanslar(val)


def olcek_oranlari(veri):
    s = "seriler"
    return {
        "sigir_eti_ithalati_ulusal_paya_2025": oran(
            "ESK 2025 sığır eti ithalatının Türkiye 2025 'dana eti' ithalatındaki payı", "olcek/esk_2025/sigir_eti_ithalati_toplam_ton/deger",
            f"{s}/tr_dana_eti_ithalati_ton/degerler/2025", veri,
            "Pay ESK faaliyet raporu (ürün ağırlığı, kemiksiz + çeyrek karkas), payda TEPGE TÜP (TÜİK/UKON vb.); birim tanımı ve "
            "gümrük/teslim zamanlaması aynı olmayabilir. Büyüklük göstergesidir."),
        "sigir_eti_ithalati_ulusal_paya_2024": oran(
            "ESK 2024 sığır eti ithalatının Türkiye 2024 'dana eti' ithalatındaki payı", "olcek/esk_2024/sigir_eti_ithalati_toplam_ton/deger",
            f"{s}/tr_dana_eti_ithalati_ton/degerler/2024", veri, "2025 satırındaki uyarılar geçerli."),
        "sigir_eti_ithalati_ulusal_uretime_2025": oran(
            "ESK 2025 sığır eti ithalatının Türkiye 2025 dana eti üretimine oranı", "olcek/esk_2025/sigir_eti_ithalati_toplam_ton/deger",
            f"{s}/tr_dana_eti_uretimi_ton/degerler/2025", veri, "Üretim karkas ağırlığı (bkz. capraz_denetimler/karkas_agirligi); ithalat ürün ağırlığı."),
        "sigir_eti_ithalati_ulusal_tuketime_2025": oran(
            "ESK 2025 sığır eti ithalatının Türkiye 2025 dana eti tüketimine oranı", "olcek/esk_2025/sigir_eti_ithalati_toplam_ton/deger",
            f"{s}/tr_dana_eti_tuketimi_ton/degerler/2025", veri, "Üretim satırındaki uyarı geçerli."),
        "ulusal_ithalatin_tuketime_orani_2025": oran(
            "Türkiye 2025 dana eti ithalatının tüketime oranı (bağlam)", f"{s}/tr_dana_eti_ithalati_ton/degerler/2025",
            f"{s}/tr_dana_eti_tuketimi_ton/degerler/2025", veri, "Aynı TEPGE tablosu."),
        "besilik_ithalati_kesilen_sigira_2025_2024": oran(
            "ESK 2025 besilik sığır ithalatının Türkiye'de 2024'te kesilen sığıra oranı", "olcek/esk_2025/besilik_sigir_ithalati_bas/deger",
            f"{s}/tr_kesilen_sigir_bas/degerler/2024", veri,
            "YIL UYUŞMAZLIĞI: kaydedilen kaynaklarda 2025 kesim sayısı yok, payda 2024. Besilik hayvan en az 4 ay beslenip "
            "kesildiği için akışlar aynı yıla düşmez."),
        "besilik_tedarik_kesilen_sigira_2024": oran(
            "ESK 2024 besilik tedarikinin (yaklaşık 545 bin baş) 2024 kesilen sığıra oranı", "olcek/esk_2024/besilik_tedarik_yaklasik_bas/deger",
            f"{s}/tr_kesilen_sigir_bas/degerler/2024", veri, "Pay metinde 'yaklaşık 545 bin'; oran da yaklaşıktır."),
        "besilik_ithalati_sigir_varligina_2025_2024": oran(
            "ESK 2025 besilik sığır ithalatının 2024 sığır varlığına (mandasız) oranı", "olcek/esk_2025/besilik_sigir_ithalati_bas/deger",
            f"{s}/tr_sigir_varligi_bas/degerler/2024", veri, "YIL UYUŞMAZLIĞI: 2025 hayvan varlığı kaydedilen kaynaklarda yok."),
        "ysst_alimi_ulusal_uretime_2025": oran(
            "ESK 2025 yağsız süt tozu alımının Türkiye 2025 yağsız süt tozu üretimine oranı", "olcek/esk_2025/yagsiz_sut_tozu_alimi_kg/deger",
            f"{s}/tr_yagsiz_sut_tozu_uretimi_ton/degerler/2025", veri,
            "PAYDA TAHMİN: 2025 üretimi TEPGE tahmini ('2025/a'). ESK'nin aldığı toz da yurt içi üretimin parçasıdır.",
            pay_carpan="0.001"),
        "ysst_alimi_ulusal_uretime_2024": oran(
            "ESK 2024 yağsız süt tozu alımının Türkiye 2024 yağsız süt tozu üretimine oranı", "olcek/esk_2024/yagsiz_sut_tozu_alimi_kg/deger",
            f"{s}/tr_yagsiz_sut_tozu_uretimi_ton/degerler/2024", veri, "İki taraf da gerçekleşme.", pay_carpan="0.001"),
    }


# =================================================================== mevzuat (Resmî Gazete)
TEBLIGLER = [
    dict(kod="2016/6", dosya=f"{KD}/rg_20160201-4_teblig_2016-6.htm", fihrist=f"{KD}/rg_20160201_fihrist.htm",
         ad="Çiğ Sütün Değerlendirilmesine Yönelik Destekleme Uygulama Esasları Tebliği (No: 2016/6)",
         ozel=[
             (r"\(1\) Bu Tebliğin amacı, ülkemiz süt üretiminin geliştirilmesi, kayıt altına alınması, çiğ süt arzının "
              r"fazla olduğu dönemlerde piyasadan çekmek suretiyle üretici fiyatlarında istikrarın sağlanması amacıyla; "
              r"ihracatçı firmaların ihraç ettikleri ürünlerde kullandıkları çiğ süt ve/veya süt tozunun iç piyasadan "
              r"temin edilmesinin desteklenmesi ile ilgili usul ve esasları düzenlemektir\.", "amaç: arz fazlasını piyasadan çekmek"),
             (r"ç\) Çiğ süt referans birim fiyatı: Konsey tavsiye fiyatları ve üretim maliyetleri dikkate alınarak Genel "
              r"Müdürlükçe çiğ süt alımı için belirlenen fiyatı,", "fiyat tanımı: Konsey (USK) tavsiye fiyatı + maliyet"),
             (r"\(2\) Et ve Süt Kurumu Genel Müdürlüğü, piyasaya müdahale amacıyla süt tozu alımı yapmış ise süt tozu bu "
              r"kurumdan temin edilir\. Piyasa müdahalesinin olmadığı durumlarda süt tozu, Bakanlıkça üretim kotası tahsis "
              r"edilen süt tozu üreten/ürettiren firmalardan temin edilir\.", "ESK müdahale stoku ihracatçıya kaynak"),
         ]),
    dict(kod="2017/32", dosya=f"{KD}/rg_20170826-3_teblig_2017-32.htm", fihrist=f"{KD}/rg_20170826_fihrist.htm",
         ad="Hayvancılık Desteklemeleri Hakkında Uygulama Esasları Tebliği (No: 2017/32)", ozel=[]),
    dict(kod="2018/21", dosya=f"{KD}/rg_20180508-5_teblig_2018-21.htm", fihrist=f"{KD}/rg_20180508_fihrist.htm",
         ad="Hayvancılık Desteklemeleri Uygulama Tebliği (No: 2018/21)",
         ozel=[
             (r"ç\) Süt regülasyonu uygulaması kapsamında sütünü üretici örgütleri aracılığı ile satanlar da "
              r"desteklemeden yararlandırılır\. Desteklemede 1 kg süt tozuna karşılık Bakanlıkça belirlenen süt miktarı "
              r"esas alınır\.", "regülasyona süt satan üreticiye destek"),
             (r"i\) Süt regülasyonu kapsamında, maliyet bedeli ile satış bedeli arasında oluşan farkı gösteren ıslak "
              r"imzalı icmal, Et ve Süt Kurumu Genel Müdürlüğü tarafından HAYGEM’e gönderilir\.", "ESK zarar farkı icmali"),
             (r"\(1\) Desteklemeler için gerekli kaynak, bütçede hayvancılığın desteklenmesi için ayrılan ödenekten "
              r"karşılanır\. Bakanlık tarafından Banka aracılığı ile ödenir\. Süt regülasyonu kapsamındaki ödeme ise Et ve "
              r"Süt Kurumu Genel Müdürlüğüne aktarılarak yapılır\.", "regülasyon ödemesi ESK'ye aktarılır"),
         ]),
    dict(kod="2019/22", dosya=f"{KD}/rg_20190314-9_teblig_2019-22.htm", fihrist=f"{KD}/rg_20190314_fihrist.htm",
         ad="Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği (No: 2019/22)", ozel=[]),
    dict(kod="2020/15", dosya=f"{KD}/rg_20200609-23_teblig_2020-15.htm", fihrist=f"{KD}/rg_20200609_fihrist.htm",
         ad="Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği (No: 2020/15)", ozel=[]),
    dict(kod="2021/22", dosya=f"{KD}/rg_20210627-9_teblig_2021-22.htm", fihrist=f"{KD}/rg_20210627_fihrist.htm",
         ad="Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği (No: 2021/22)", ozel=[]),
    dict(kod="2023/8", dosya=f"{KD}/rg_20230228-7_teblig_2023-8.htm", fihrist=f"{KD}/rg_20230228_fihrist.htm",
         ad="Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği (No: 2023/8)", ozel=[]),
    dict(kod="2024/53", dosya=f"{KD}/rg_20250222-2_teblig_2024-53.htm", fihrist=f"{KD}/rg_20250222_fihrist.htm",
         ad="Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği (No: 2024/53)",
         ozel=[(r"g\) ESK: Et ve Süt Kurumu Genel Müdürlüğünü,", "tanım")]),
    dict(kod="2026/28", dosya=f"{KD}/rg_20261014-3_teblig_2026-28.htm", fihrist=f"{KD}/rg_20261014_fihrist.htm",
         ad="Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği (Tebliğ No: 2024/53)’nde Değişiklik "
            "Yapılmasına Dair Tebliğ (No: 2026/28)",
         ozel=[(r"22/2/2025 tarihli ve 32821 sayılı Resmî Gazete’de yayımlanan Çiğ Süt Desteği ve Süt Piyasasının "
                r"Düzenlenmesi Uygulama Tebliği \(Tebliğ No: 2024/53\)’nin 4 üncü maddesinin ikinci fıkrasına aşağıdaki "
                r"bent eklenmiş ve onbeşinci fıkrasının \(p\) bendi aşağıdaki şekilde değiştirilmiştir\.",
                "değişiklik kapsamı: md. 4/2 ve 4/15-p (ESK hükmü değil)")]),
]
GORUNTU_BELGELER = [
    dict(kod="2016/26", dosya=f"{KD}/rg_20160624-5_teblig_2016-26.pdf", fihrist=f"{KD}/rg_20160624_fihrist.htm",
         ad="Hayvancılık Desteklemeleri Hakkında Uygulama Esasları Tebliği (No: 2016/26)", tur="tebliğ"),
    dict(kod="CBK 817", dosya=f"{KD}/rg_20190311-13_cbk_817.pdf", fihrist=f"{KD}/rg_20190311_fihrist.htm",
         ad="2019 Yılında Yapılacak Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesine İlişkin Karar (Karar Sayısı: 817)",
         tur="Cumhurbaşkanı Kararı", ust_bilgi=r"Karar Sayısı: 817 10 Mart 2019"),
    dict(kod="CBK 8760", dosya=f"{KD}/rg_20240726-4_cbk_8760.pdf", fihrist=f"{KD}/rg_20240726_fihrist.htm",
         ad="2024-2026 Yıllarında Yapılacak Hayvancılık Desteklemelerine İlişkin Karar (Karar Sayısı: 8760)",
         tur="Cumhurbaşkanı Kararı", ust_bilgi=r"Karar Sayısı: 8760 25 Temmuz 2024"),
]
ESK_SATIS = (r"(?:\(\d+\)) Üretmiş olduğu çiğ sütü, [^()]{0,200}?(?:Et ve Süt Kurumu Genel Müdürlüğüne|ESK’ye) satan "
             r"üreticiler desteklemeden yararlandırılır\.(?: Desteklemede[^.]*\.)?")
ESK_BELGE = (r"\(\d+\) Üretmiş olduğu çiğ sütü, [^()]{0,120}?(?:ESK’ya|ESK’ye) satan üreticilerden(?: istenen belgeler "
             r"şunlardır)?;?:? a\) (?:Üretici örgütü|Tarımsal amaçlı örgüt) ile ESK(?: arasında yapılan sözleşme\.)?")
ESK_FARK = (r"\(\d+\) (?:Çiğ süt piyasasında istikrarın korunması amacıyla, Bakanlıkça alınacak Olur kapsamında çiğ süt "
            r"piyasasında regülasyon uygulaması yürütülür\. )?ESK tarafından gerçekleştirilen süt (?:tozu|ürünü) alım "
            r"satımı neticesindeki fark, icmal karşılığında, [^.]*?aktarılır\.")
DAYANAK = r"\(1\) Bu Tebliğ, 18/4/2006 tarihli ve 5488 sayılı Tarım Kanununun 19 uncu maddesi ile [^.]{0,400}?dayanılarak hazırlanmıştır\."
YURURLUK = (r"(?:\(1\) )?Bu Tebliğ(?: hükümleri,)? (?:(?P<t>\d{1,2}/\d{1,2}/\d{4}) tarihinden geçerli olmak üzere )?"
            r"yayımı tarihinde yürürlüğe girer\.")
KALDIRMA = (r"\(1\) (?P<t>\d{1,2}/\d{1,2}/\d{4}) tarihli ve (?P<s>\d+) sayılı Resmî Gazete’de yayımlanan Çiğ Süt Desteği "
            r"ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği \(Tebliğ No: (?P<k>\d{4}/\d+)\) yürürlükten kaldırılmıştır\.")
OLUR = "Bakanlıkça alınacak Olur kapsamında çiğ süt piyasasında regülasyon uygulaması yürütülür"
TR_AY = "(Ocak|Şubat|Mart|Nisan|Mayıs|Haziran|Temmuz|Ağustos|Eylül|Ekim|Kasım|Aralık)"


def fihrist_bilgisi(yol, ad):
    t = metin(yol)
    m = re.search(r"(\d{1,2}) " + TR_AY + r" (\d{4}) Tarihli ve (\d+) Sayılı Resmî Gazete", t)
    if not m:
        raise Hata(f"fihrist başlığı yok: {yol}")
    if ad not in t:
        raise Hata(f"fihristte belge adı yok: {yol}: {ad}")
    tarih = datetime.date(int(m.group(3)), AYLAR[kucult(m.group(2))], int(m.group(1))).isoformat()
    return tarih, m.group(4), m.group(0)


MADDE_RE = re.compile(r"(GEÇİCİ )?MADDE (\d+) ?[–-]")


def madde_bul(t, konum, alinti):
    son = None
    for m in MADDE_RE.finditer(t, 0, konum + 1):
        son = m
    if son is None:
        return None
    etiket = ("Geçici Madde " if son.group(1) else "Madde ") + son.group(2)
    m = re.match(r"\((\d+)\)", alinti)
    if m:
        return f"{etiket} ({m.group(1)})"
    fikralar = re.findall(r"\((\d+)\) ", t[son.end():konum])
    bent = re.match(r"([a-zçğıöşü])\)", alinti)
    parca = etiket
    if fikralar:
        parca += f" ({fikralar[-1]})"
    if bent:
        parca += f" ({bent.group(1)})"
    return parca


def mevzuat_girdisi(belge, tarih, sayi, desen, konu):
    t = metin(belge["dosya"])
    m = re.search(desen, t)
    if not m:
        return None
    alinti = m.group(0)
    return {"belge": belge["ad"], "kod": belge["kod"], "tarih": tarih, "sayi": sayi,
            "madde": madde_bul(t, m.start(), alinti), "konu": konu, "alinti": alinti,
            "kaynak": {"dosya": belge["dosya"], "adres": ADRES.get(belge["dosya"])}}


def pdf_olcumu(yol):
    sayfalar = pdf_sayfalari(yol)
    return {"sayfa": len(sayfalar), "karakter": sum(len(s) for s in sayfalar),
            "metinli_sayfa_40_karakter_ustu": sum(1 for s in sayfalar if len(s.strip()) > 40)}


def mevzuat_ve_zincir():
    mevzuat, zincir = [], []
    for b in TEBLIGLER:
        tarih, sayi, fihrist_alinti = fihrist_bilgisi(b["fihrist"], b["ad"])
        t = metin(b["dosya"])
        bas = re.search(r"(\d{1,2}) " + TR_AY + r" (\d{4}) [A-ZÇĞİÖŞÜ]+ Resmî Gazete Sayı : (\d+)", t)
        if not bas:
            raise Hata(f"tebliğ başlığında tarih/sayı yok: {b['dosya']}")
        bt = datetime.date(int(bas.group(3)), AYLAR[kucult(bas.group(2))], int(bas.group(1))).isoformat()
        if (bt, bas.group(4)) != (tarih, sayi):
            raise Hata(f"fihrist ile tebliğ başlığı uyuşmuyor: {b['kod']}")
        girdiler = [mevzuat_girdisi(b, tarih, sayi, d, k) for d, k in b["ozel"]]
        for desen, konu in ((ESK_SATIS, "ESK'ye süt (tozu/ürünü) satan üreticiye destek"),
                            (ESK_BELGE, "ESK ile sözleşme (istenen belgeler)"),
                            (ESK_FARK, "ESK alım-satım farkının bütçeden aktarımı")):
            g = mevzuat_girdisi(b, tarih, sayi, desen, konu)
            if g and all(g["alinti"] != x["alinti"] for x in girdiler if x):
                girdiler.append(g)
        for g in girdiler:
            if g is None:
                raise Hata(f"tebliğe özel alıntı bulunamadı: {b['kod']}")
        mevzuat.extend(girdiler)
        kaldirma = re.search(KALDIRMA, t)
        yururluk = re.search(YURURLUK, t)
        dayanak = re.search(DAYANAK, t)
        zincir.append({
            "kod": b["kod"], "ad": b["ad"], "tur": "tebliğ", "rg_tarihi": tarih, "rg_sayisi": sayi,
            "dosya": b["dosya"], "adres": ADRES.get(b["dosya"]), "metin": "HTML metin",
            "esk_gecen_alinti_sayisi": sum(1 for g in girdiler if re.search(r"\bESK\b|Et ve Süt Kurumu", g["alinti"])),
            "esk_ifadesi_var": bool(re.search(r"\bESK\b", t)) or "Et ve Süt Kurumu" in t,
            "olur_ifadesi_var": OLUR in t,
            "fiyat_esasi_ifadeleri": {"konsey": kucult(t).count("konsey"), "tavsiye": kucult(t).count("tavsiye"),
                                      "referans": kucult(t).count("referans")},
            "yururluk": yururluk.group(0) if yururluk else None,
            "yururlukten_kaldirdigi": {"kod": kaldirma.group("k"), "rg_tarihi": kaldirma.group("t"),
                                       "rg_sayisi": kaldirma.group("s"), "alinti": kaldirma.group(0)} if kaldirma else None,
            "dayanak": dayanak.group(0) if dayanak else None,
            "fihrist": {"dosya": b["fihrist"], "alinti": fihrist_alinti},
        })
    for b in GORUNTU_BELGELER:
        tarih, sayi, fihrist_alinti = fihrist_bilgisi(b["fihrist"], b["ad"])
        z = {"kod": b["kod"], "ad": b["ad"], "tur": b["tur"], "rg_tarihi": tarih, "rg_sayisi": sayi,
             "dosya": b["dosya"], "adres": ADRES.get(b["dosya"]),
             "metin": "GÖRÜNTÜ PDF — metin katmanı yok; içerik alıntılanamadı", "olcum": pdf_olcumu(b["dosya"]),
             "fihrist": {"dosya": b["fihrist"], "alinti": fihrist_alinti}}
        if b.get("ust_bilgi"):
            z["ust_bilgi_alintisi"] = alinti_bul(b["dosya"], b["ust_bilgi"])[0]
        zincir.append(z)
    zincir.sort(key=lambda z: z["rg_tarihi"])
    return mevzuat, zincir


def fiyat_esasi(zincir, mevzuat):
    son = next(z for z in zincir if z["kod"] == "2024/53")
    olurlu = [z["kod"] for z in zincir if z.get("olur_ifadesi_var")]
    if any(son["fiyat_esasi_ifadeleri"].values()) or not son["olur_ifadesi_var"]:
        raise Hata("2024/53 fiyat esası varsayımı değişti; sonuç cümlesini yeniden yazın")
    return {
        "sonuc": ("Yürürlükteki 2024/53 tebliğinde ESK'nin alım fiyatının esası yazmıyor: metinde 'Konsey', 'tavsiye', "
                  "'referans' sözcükleri geçmiyor; regülasyon 'Bakanlıkça alınacak Olur kapsamında' yürütülüyor. "
                  "USK referans fiyatı esası ESK'nin kendi faaliyet raporlarında (2016 ve 2025) yazıyor."),
        "teblig_2024_53_sozcuk_sayilari": son["fiyat_esasi_ifadeleri"],
        "olur_ifadesi_gecen_tebligler": olurlu,
        "esk_beyani_2025": "olcek/esk_2025/beyanlar/1",
        "esk_beyani_2016": "olcek/esk_2016/beyanlar/0",
        "teblig_2016_6_fiyat_tanimi": "mevzuat/%d" % next(
            i for i, g in enumerate(mevzuat) if g["kod"] == "2016/6" and g["konu"].startswith("fiyat tanımı")),
    }


# =================================================================== AB müdahalesi
AB_OLGULARI = [
    # (anahtar, dosya, belge, madde, desen, {deger_anahtari: (grup, birim, tanim)}, konu)
    ("referans_esikleri", C1308, "Regulation (EU) No 1308/2013 (konsolide metin, 18.08.2026)", "Art. 7(1)(e)",
     r"\(e\) as regards the milk and milk products sector: \(i\) EUR (?P<t>\d+,\d+) per 100 kg for butter; \(ii\) EUR "
     r"(?P<s>\d+,\d+) per 100 kg for skimmed milk powder;",
     {"tereyagi_referans_esigi_eur_100kg": ("t", "EUR/100 kg", "Tereyağı referans eşiği"),
      "ysst_referans_esigi_eur_100kg": ("s", "EUR/100 kg", "Yağsız süt tozu referans eşiği")}, "referans eşikleri"),
    ("uygun_urunler", C1308, "Regulation (EU) No 1308/2013 (konsolide)", "Art. 11(e)",
     r"\(e\) skimmed milk powder of top quality made from cow's milk in an approved undertaking in the Union by the "
     r"spray process, with a minimum protein content of (?P<p>34,0) % by weight of the fat free dry matter\.",
     {"ysst_asgari_protein_yuzde": ("p", "% (yağsız kuru maddede)", "Müdahaleye uygun YSST asgari protein")},
     "müdahaleye uygun ürün: sprey kurutulmuş, inek sütünden YSST"),
    ("donem_guncel", C1308, "Regulation (EU) No 1308/2013, Regulation (EU) 2021/2117 ile değişik (►M7)", "Art. 12(e)",
     r"\(e\) butter and skimmed milk powder, from (?P<g1>1) February to (?P<g2>30) September\.", {},
     "müdahale dönemi bugün: 1 Şubat – 30 Eylül"),
    ("donem_ozgun", O1308, "Regulation (EU) No 1308/2013 (OJ L 347, 20.12.2013, özgün metin)", "Art. 12(d)",
     r"\(d\) butter and skimmed milk powder, from (?P<g1>1) March to (?P<g2>30) September\.", {},
     "müdahale dönemi özgün metinde: 1 Mart – 30 Eylül"),
    ("otomatik_acilis", C1308, "Regulation (EU) No 1308/2013 (konsolide)", "Art. 13(1)(a)",
     r"\(a\) shall be open for common wheat, butter and skimmed milk powder;", {},
     "dönem içinde tereyağı ve YSST için müdahale kendiliğinden açık (komisyon kararı gerekmez)"),
    ("konsey_yetkisi", C1308, "Regulation (EU) No 1308/2013 (konsolide)", "Art. 14",
     r"Where public intervention is open pursuant to Article 13\(1\), measures on fixing buying-in prices for the "
     r"products referred to in Article 11 as well as, where applicable, measures on quantitative limitations where "
     r"buying-in is carried out at a fixed price, shall be taken by the Council in accordance with Article 43\(3\) TFEU\.",
     {}, "alım fiyatı ve sabit fiyat miktar tavanı Konsey'de"),
    ("ysst_fiyati", C1370, "Council Regulation (EU) No 1370/2013 (konsolide, 19.10.2018)", "Art. 2(1)(a)",
     r"\(a\) for common wheat, durum wheat, barley, maize, paddy rice and skimmed milk powder shall be equal to the "
     r"respective reference threshold set out in Article 1a in the case of buying-in at a fixed price and shall not "
     r"exceed the respective reference threshold in the case of buying-in by tendering;", {},
     "YSST müdahale fiyatı = referans eşiği (sabit fiyat); ihalede tavan"),
    ("tereyagi_fiyati", C1370, "Council Regulation (EU) No 1370/2013 (konsolide)", "Art. 2(1)(b)",
     r"\(b\) for butter shall be equal to (?P<y>90) % of the reference threshold set out in Article 1a in the case of "
     r"buying-in at a fixed price and shall not exceed 90 % of that reference threshold in the case of buying-in by tendering;",
     {"tereyagi_fiyati_esigin_yuzdesi": ("y", "%", "Tereyağı müdahale fiyatı, referans eşiğinin yüzdesi")},
     "tereyağı müdahale fiyatı = eşiğin %90'ı"),
    ("sabit_fiyat_tavanlari", C1370, "Council Regulation (EU) No 1370/2013 (konsolide)", "Art. 3(1)",
     r"\(b\) for butter, (?P<t>\d{1,3}(?: \d{3})*) tonnes; \(c\) for skimmed milk powder, (?P<s>\d{1,3}(?: \d{3})*) tonnes\.",
     {"tereyagi_sabit_fiyat_tavani_ton": ("t", "ton / müdahale dönemi", "Tereyağı sabit fiyatla alım tavanı"),
      "ysst_sabit_fiyat_tavani_ton": ("s", "ton / müdahale dönemi", "YSST sabit fiyatla alım tavanı")},
     "sabit fiyatla alım tavanları (dönem başına)"),
    ("tavan_ustu_ihale", C1370, "Council Regulation (EU) No 1370/2013 (konsolide)", "Art. 3(2)",
     r"buying-in shall be carried out by way of a tendering procedure to determine the maximum buying-in price\.", {},
     "tavan aşılınca alım ihaleyle (azami fiyat belirlenerek)"),
    ("tavan_2016_ilk_artis", R591, "Council Regulation (EU) 2016/591", "Art. 1",
     r"in the year 2016, the quantitative limitations for the buying-in of butter and skimmed milk powder at a fixed "
     r"price shall be (?P<t>\d{1,3}(?: \d{3})*) tonnes for butter and (?P<s>\d{1,3}(?: \d{3})*) tonnes for skimmed milk powder\.",
     {"tereyagi_tavani_2016_ilk_ton": ("t", "ton", "2016 tereyağı tavanı (2016/591)"),
      "ysst_tavani_2016_ilk_ton": ("s", "ton", "2016 YSST tavanı (2016/591)")}, "2016 tavanları iki katına"),
    ("donem_2016_ocak", R591, "Council Regulation (EU) 2016/591", "gerekçe (5)",
     r"\(5\) As an exceptional measure to secure the undisrupted availability of the public intervention mechanism in a "
     r"situation of market disturbance in the milk and milk products sector, Commission Delegated Regulation \(EU\) "
     r"2015/1549 \( 2 \) brought forward the start of the public intervention period for butter and skimmed milk powder "
     r"in the year 2016 to 1 January\.", {}, "2016'da dönem 1 Ocak'a çekildi (2015/1549)"),
    ("yari_doldu", R591, "Council Regulation (EU) 2016/591", "gerekçe (6)",
     r"\(6\) In the additional public intervention period opened by Delegated Regulation \(EU\) 2015/1549 for the year "
     r"2016, half of the volume of the quantitative limitation set by Regulation \(EU\) No 1370/2013 for the buying-in "
     r"of skimmed milk powder at a fixed price has been reached\.", {}, "ek dönemde YSST tavanının yarısı doldu"),
    ("tavan_doldu", R1042, "Council Regulation (EU) 2016/1042", "gerekçe (5)",
     r"\(5\) The (?P<s>\d{1,3}(?: \d{3})*) tonnes initial quantitative limitation for buying-in skimmed milk powder at "
     r"fixed price set by Regulation \(EU\) No 1370/2013 was reached on (?P<g>31) March 2016\.",
     {"ilk_tavan_ton": ("s", "ton", "Dolan ilk YSST tavanı")}, "109.000 t tavan 31 Mart 2016'da doldu"),
    ("ihale_alimi_2016", R1042, "Council Regulation (EU) 2016/1042", "gerekçe (7)",
     r"\(7\) A tendering procedure took place before the entry in force of Regulation \(EU\) 2016/591 and "
     r"(?P<m>\d{1,3}(?: \d{3})*) tonnes skimmed milk powder were bought in under that procedure\.",
     {"ihaleyle_alinan_ton": ("m", "ton", "2016/591 öncesi ihaleyle alınan YSST")}, "tavan dolduktan sonra ihaleyle alım"),
    ("tavan_2016_ikinci_artis", R1042, "Council Regulation (EU) 2016/1042", "Art. 1",
     r"in the year 2016, the quantitative limitations for the buying-in of butter and skimmed milk powder at fixed "
     r"price shall be (?P<t>\d{1,3}(?: \d{3})*) tonnes for butter and (?P<s>\d{1,3}(?: \d{3})*) tonnes for skimmed milk powder\.",
     {"tereyagi_tavani_2016_son_ton": ("t", "ton", "2016 tereyağı tavanı (2016/1042)"),
      "ysst_tavani_2016_son_ton": ("s", "ton", "2016 YSST tavanı (2016/1042)")}, "2016 YSST tavanı 350.000 t"),
    ("stok_2017", R147, "Council Regulation (EU) 2018/147", "gerekçe (1)",
     r"\(1\) Public intervention stocks of skimmed milk powder in the Union were reported to be at "
     r"(?P<s>\d{1,3}(?: \d{3})*) tonnes at the end of July 2017\. An additional (?P<e>\d{1,3}(?: \d{3})*) tonnes were "
     r"offered for buying-in at fixed price until the intervention period closed on 30 September 2017\.",
     {"kamu_stoku_temmuz_2017_ton": ("s", "ton", "Temmuz 2017 sonu kamu YSST stoku"),
      "ek_teklif_eylul_2017_ton": ("e", "ton", "30 Eylül 2017'ye kadar sabit fiyata ek teklif")}, "stok seviyesi 2017"),
    ("sifir_2018", R147, "Council Regulation (EU) 2018/147", "Art. 1",
     r"in the year 2018, the quantitative limitation for buying-in skimmed milk powder at fixed price shall be "
     r"(?P<s>0) tonnes\.", {"ysst_tavani_2018_ton": ("s", "ton", "2018 YSST sabit fiyat tavanı")},
     "2018: sabit fiyat kapalı, yalnız ihale"),
    ("fiyat_ayrisma_2018", R1554, "Council Regulation (EU) 2018/1554", "gerekçe (3)",
     r"\(3\) Within the milk and milk product sector, fat and protein prices continue to diverge\. In 2018, Union market "
     r"prices for skimmed milk powder have remained below the public intervention level, while butter prices are more "
     r"than double the public intervention level\.", {}, "2018: YSST müdahale fiyatının altında, tereyağı iki katının üstünde"),
    ("sifir_2019", R1554, "Council Regulation (EU) 2018/1554", "Art. 1",
     r"the quantitative limitation for buying-in skimmed milk powder at a fixed price shall be (?P<s>0) tonnes for the "
     r"year 2019\.", {"ysst_tavani_2019_ton": ("s", "ton", "2019 YSST sabit fiyat tavanı")}, "2019: sabit fiyat kapalı"),
    ("stok_kasim_2016", EC16, "Avrupa Komisyonu haberi, 23 Kasım 2016", None,
     r"In order to test the market reaction, the quantity of product concerned by the tender procedure is limited, "
     r"corresponding to only (?P<y>6)% of the total amount of (?P<s>\d{1,3}(?: \d{3})*) tonnes of SMP stored and taken "
     r"off the markets since the opening of the measure in September 2014\.",
     {"kamu_stoku_kasim_2016_ton": ("s", "ton", "Kasım 2016 kamu YSST stoku (Eylül 2014'ten beri alınan)")},
     "stok seviyesi Kasım 2016"),
    ("ilk_satis_ihalesi", EC16, "Avrupa Komisyonu haberi, 23 Kasım 2016", None,
     r"A tender procedure to release the first amounts \((?P<m>\d{1,3}(?: \d{3})*) tonnes\) of skimmed milk powder \(SMP\) "
     r"out of public intervention stocks will open this Friday 25 November",
     {"ilk_satis_ihalesi_ton": ("m", "ton", "Stoktan ilk satış ihalesi miktarı")}, "stoktan çıkış başlıyor"),
    ("alim_durdu", EC16, "Avrupa Komisyonu haberi, 23 Kasım 2016", None,
     r"no more quantities of SMP have been put into public intervention since September 2016, even though this market "
     r"measure remains open\.", {}, "Eylül 2016'dan sonra müdahaleye yeni giriş yok"),
    ("toplam_alim", ECPL, "Avrupa Komisyonu Polonya Temsilciliği, 21 Haziran 2019 (Lehçe)", None,
     r"w latach 2015–2017 Komisja Europejska zakupiła ogółem (?P<s>\d{1,3}(?: \d{3})*) ton odtłuszczonego mleka w "
     r"proszku w ramach interwencji publicznej\.",
     {"toplam_alim_2015_2017_ton": ("s", "ton", "2015–2017 kamu müdahalesiyle alınan toplam YSST")}, "toplam alım"),
    ("stok_bitti", ECPL, "Avrupa Komisyonu Polonya Temsilciliği, 21 Haziran 2019 (Lehçe)", None,
     r"Podczas dzisiejszego przetargu sprzedano ostatnie (?P<s>\d+) tony odtłuszczonego mleka w proszku z całkowitej "
     r"pierwotnej ilości (?P<t>\d{1,3}(?: \d{3})*) ton\. Wszystkie (?P<u>\d+) państw członkowskich, które przechowywały "
     r"odtłuszczone mleko w proszku w imieniu Komisji, zdołało opróżnić swoje zapasy\.",
     {"son_satis_ton": ("s", "ton", "21 Haziran 2019 ihalesinde satılan son miktar"),
      "stok_tutan_uye_devlet": ("u", "ülke", "Stoğu boşaltan üye devlet sayısı")}, "stok sıfırlandı (21.06.2019)"),
    ("sut_fiyati", ECPL, "Avrupa Komisyonu Polonya Temsilciliği, 21 Haziran 2019 (Lehçe)", None,
     r"cena mleka znacząco wzrosła: z (?P<a>\d+) centów za kilogram w lecie 2016 r\. do (?P<b>\d+) centów za kilogram w "
     r"maju 2019 r\.",
     {"sut_fiyati_yaz_2016_sent_kg": ("a", "sent/kg", "Metindeki 'cena mleka' (süt fiyatı), yaz 2016; hangi fiyat olduğu (çiftlik/AB ortalaması) yazılmamış"),
      "sut_fiyati_mayis_2019_sent_kg": ("b", "sent/kg", "Metindeki 'cena mleka' (süt fiyatı), Mayıs 2019; ölçüsü yazılmamış")}, "süt fiyatı toparlandı"),
]


def ab_madde_dogrula(dosya, konum, madde):
    """EUR-Lex metninde alıntıdan önceki son 'Article N <Başlık>' başlığı beklenen madde mi?"""
    if madde is None or madde.startswith("gerekçe"):
        return None
    t = metin(dosya)
    son = None
    for m in re.finditer(r"\bArticle (\d+[a-z]?) (?=[A-Z‘])", t[:konum]):
        son = m.group(1)
    beklenen = re.match(r"Art\. (\d+[a-z]?)", madde).group(1)
    if son != beklenen:
        raise Hata(f"madde doğrulanamadı: {dosya}: beklenen {beklenen}, bulunan {son}")
    return f"Article {son}"


def ab_mudahale(veri_seriler):
    olgular, alintilar = {}, []
    for anahtar, dosya, belge, madde, desen, degerler, konu in AB_OLGULARI:
        alinti, d = alinti_bul(dosya, desen, "ab")
        dogrulanan = ab_madde_dogrula(dosya, metin(dosya).find(alinti), madde)
        kayit = {"anahtar": anahtar, "belge": belge, "madde": madde, "konu": konu,
                 "kaynak": {"dosya": dosya, "adres": ADRES.get(dosya)},
                 "kanit": alinti_kaniti(dosya, alinti)}
        if dogrulanan:
            kayit["madde_basligi_dogrulandi"] = dogrulanan
        alintilar.append(kayit)
        for deger_anahtari, (grup, birim, tanim) in degerler.items():
            deger, sira = d[grup]
            olgular[deger_anahtari] = {"deger": sayiya(deger), "birim": birim, "tanim": tanim, "belge": belge,
                                       "madde": madde, "kaynak": {"dosya": dosya, "adres": ADRES.get(dosya)},
                                       "kanit": alinti_kaniti(dosya, alinti, sira, "ab")}
    m7 = alinti_bul(C1308, r"►M7 REGULATION \(EU\) 2021/2117 OF THE EUROPEAN PARLIAMENT AND OF THE COUNCIL of 2 December 2021")[0]
    m7_madde = alinti_bul(C1308, r"▼M7 Article 12 Public intervention periods")[0]
    esik_t = ondalik(olgular["tereyagi_referans_esigi_eur_100kg"]["deger"])
    yuzde = ondalik(olgular["tereyagi_fiyati_esigin_yuzdesi"]["deger"])
    ham = esik_t * yuzde / 100
    stok16 = ondalik(olgular["kamu_stoku_kasim_2016_ton"]["deger"])
    psd16 = ondalik(veri_seriler["ab_yagsiz_sut_tozu_uretimi_bin_ton"]["degerler"]["2016"])
    return {
        "ozet": ("AB'de tereyağı ve yağsız süt tozu (YSST) için kamu müdahalesi 1308/2013 md. 11–16 ile kurulu; dönem içinde "
                 "kendiliğinden açık, alım fiyatı ve sabit fiyat tavanları Konsey Tüzüğü 1370/2013 md. 2–3'te. Sabit fiyat "
                 "tavanı dolunca alım ihaleyle sürer. 2015–2017 süt krizinde Komisyon toplam 380.000 t YSST aldı; tavan "
                 "2016'da iki kez yükseltildi, 2018 ve 2019 için sıfırlandı; stok 21 Haziran 2019'da bitti."),
        "olgular": olgular,
        "hesaplar": {
            "tereyagi_mudahale_fiyati_eur_100kg": {
                "deger": sayiya(yuvarla(ham)), "birim": "EUR/100 kg",
                "hesap": f"{esik_t} × {yuzde} % = {ham} → ROUND_HALF_UP 0,01",
                "girdiler": ["ab_mudahale/olgular/tereyagi_referans_esigi_eur_100kg/deger",
                             "ab_mudahale/olgular/tereyagi_fiyati_esigin_yuzdesi/deger"]},
            "ysst_mudahale_fiyati_eur_100kg": {
                "deger": olgular["ysst_referans_esigi_eur_100kg"]["deger"], "birim": "EUR/100 kg",
                "hesap": "1370/2013 md. 2(1)(a): sabit fiyatlı alımda referans eşiğine eşit",
                "girdiler": ["ab_mudahale/olgular/ysst_referans_esigi_eur_100kg/deger"]},
            "kamu_stoku_kasim_2016_uretime_orani_yuzde": {
                "deger": sayiya(yuvarla(stok16 / (psd16 * 1000) * 100)), "birim": "%",
                "hesap": "Kasım 2016 kamu YSST stoku (Komisyon) / 2016 AB YSST üretimi (PSD, bin ton × 1000)",
                "girdiler": ["ab_mudahale/olgular/kamu_stoku_kasim_2016_ton/deger",
                             "seriler/ab_yagsiz_sut_tozu_uretimi_bin_ton/degerler/2016"],
                "uyari": "Stok 2015–2016 alımlarının birikimi, payda tek yıllık üretim; kaynaklar farklı (Komisyon / USDA)."},
        },
        "degisiklik_isareti": {"konsolide_metin_basligi": alinti_kaniti(C1308, m7),
                               "madde_12_isareti": alinti_kaniti(C1308, m7_madde)},
        "alintilar": alintilar,
        "psd_baglam": ["seriler/ab_yagsiz_sut_tozu_uretimi_bin_ton", "seriler/ab_yagsiz_sut_tozu_donem_sonu_stok_bin_ton"],
    }


# =================================================================== çapraz denetimler
def capraz_denetimler(v):
    s = v["seriler"]

    def esit(a, b, yillar, ad, aciklama):
        fark = {str(y): [s[a]["degerler"][str(y)], s[b]["degerler"][str(y)]] for y in yillar
                if s[a]["degerler"][str(y)] != s[b]["degerler"][str(y)]}
        return {"ad": ad, "aciklama": aciklama, "sonuc": "tutarlı" if not fark else "fark var",
                "farklar": fark}

    out = [
        esit("tr_dana_eti_uretimi_ton", "tr_sigir_eti_uretimi_ton", range(2021, 2025), "tup_uretim_ek_tablo_14",
             "TÜP 'dana eti' üretimi = Kırmızı Et DT Ek Tablo 14 'Sığır' (2021–2024)"),
        esit("tr_toplam_sut_uretimi_bin_ton_tup", "tr_toplam_sut_uretimi_bin_ton", range(2021, 2025), "tup_sut_ek_tablo_16",
             "TÜP süt üretimi = Süt DT Ek Tablo 16 Toplam (2021–2024)"),
    ]
    t8 = {}
    for etiket in ("Üretim", "İthalat", "İhracat", "Tüketim"):
        satir, sayilar = pdf_tablo_satiri(KIRMIZI_DT, 18, T8, etiket, 6)
        t8[etiket] = dict(zip(range(2020, 2026), sayilar))
        t8[etiket + "_satir"] = satir
    fark = {}
    for etiket, anahtar in (("Üretim", "tr_dana_eti_uretimi_ton"), ("İthalat", "tr_dana_eti_ithalati_ton"),
                            ("İhracat", "tr_dana_eti_ihracati_ton"), ("Tüketim", "tr_dana_eti_tuketimi_ton")):
        for y in range(2021, 2025):
            a, b = s[anahtar]["degerler"][str(y)], sayiya(t8[etiket][y])
            if a != b:
                fark[f"{etiket} {y}"] = {"TUP": a, "DT_Tablo_8": b}
    out.append({"ad": "tup_dt_tablo_8", "aciklama": "TÜP dana eti tablosu ile Kırmızı Et DT Tablo 8 (büyükbaş) 2021–2024",
                "sonuc": "tutarlı" if not fark else "fark var", "farklar": fark,
                "kanit": {"tur": "pdf_satirlari", "dosya": KIRMIZI_DT, "sayfa": 18,
                          "satirlar": [t8[e + "_satir"] for e in ("Üretim", "İthalat", "İhracat", "Tüketim")]}})
    denge = {}
    for y in range(2021, 2026):
        u, i, h, t = (ondalik(s[k]["degerler"][str(y)]) for k in (
            "tr_dana_eti_uretimi_ton", "tr_dana_eti_ithalati_ton", "tr_dana_eti_ihracati_ton", "tr_dana_eti_tuketimi_ton"))
        denge[str(y)] = sayiya(u + i - h - t)
    denge_notu = None
    if [y for y, x in denge.items() if x] == ["2023"]:
        ihr_farki = sayiya(t8["İhracat"][2023] - ondalik(s["tr_dana_eti_ihracati_ton"]["degerler"]["2023"]))
        if ihr_farki == denge["2023"]:
            denge_notu = (f"2023 açığı ({denge['2023']} ton), TÜP ihracatı ile DT Tablo 8 ihracatı arasındaki farka eşit: "
                          "Tablo 8'in 2023 ihracatıyla denge tam kapanıyor; TÜP'teki 2023 ihracat rakamı tutarsız.")
    out.append({"ad": "tup_dana_denge", "aciklama": "TÜP: Üretim + İthalat − İhracat − Tüketim (stok değişimi yoksa 0)",
                "sonuc": "tutarlı" if not any(denge.values()) else "fark var", "farklar": denge, "not": denge_notu})
    e9, e9not = {}, []
    for y in range(2010, 2025):
        satir, d = pdf_tablo_satiri(KIRMIZI_DT, 26, T9, str(y), 5, "son_toplam")
        if sum(d[:4]) != d[4]:
            artik = d[4] - sum(d[:3])
            manda_bin = yuvarla(d[3] / 1000, "1")
            e9[str(y)] = {"dort_sutun_toplami": sayiya(sum(d[:4])), "tablodaki_toplam": sayiya(d[4]),
                          "sigir_toplami": sayiya(sum(d[:3])), "tablodaki_toplam_eksi_sigir": sayiya(artik),
                          "manda_bin_bas_yuvarlanmis": sayiya(manda_bin), "satir": satir}
            if artik == manda_bin:
                e9not.append(f"{y}: tablodaki toplam = sığır toplamı + {sayiya(artik)}; bu artık, manda sayısının bin baş "
                             "cinsinden yuvarlanmışına eşit (manda baş yerine bin baş eklenmiş görünüyor).")
    out.append({"ad": "ek_tablo_9_toplam", "aciklama": "Kırmızı Et DT Ek Tablo 9: Kültür + Melez + Yerli + Manda = Toplam (2010–2024)",
                "sonuc": "tutarlı" if not e9 else "kaynakta toplam hatası", "farklar": e9,
                "not": (" ".join(e9not) + " Sığır ve manda sütunları etkilenmiyor; tr_buyukbas_varligi_bas bu yıl(lar)da "
                        "kaynaktaki hatalı toplamı taşıyor.") if e9 else None})
    toplamlar = {}
    for ad, yol, desen, parcalar, toplam in (
            ("esk_2025_damizlik_bas", ESK25, ESK25_DAMIZLIK, ("a", "b"), "d"),
            ("esk_2024_kesimlik_bas", ESK24, ESK24_KESIMLIK, ("g", "a"), "d"),
            ("esk_2024_kemiksiz_ton", ESK24, ESK24_ET, ("ab", "ua"), "k")):
        alinti, g = alinti_bul(yol, desen)
        toplamlar[ad] = {"parcalar": [sayiya(g[p][0]) for p in parcalar], "cumledeki_toplam": sayiya(g[toplam][0]),
                         "fark": sayiya(sum(g[p][0] for p in parcalar) - g[toplam][0]),
                         "kanit": alinti_kaniti(yol, alinti)}
    out.append({"ad": "esk_metin_toplamlari", "aciklama": "ESK faaliyet raporu cümlelerinde parçaların toplamı − cümledeki toplam",
                "sonuc": "tutarlı" if not any(x["fark"] for x in toplamlar.values()) else "kaynakta toplam farkı",
                "farklar": toplamlar})
    t7 = dict(zip(range(2020, 2026), pdf_tablo_satiri(KIRMIZI_DT, 16, T7, "Üretim", 6)[1]))
    t7fark = {}
    for y in range(2020, 2025):
        _, d = pdf_tablo_satiri(KIRMIZI_DT, 32, T14, str(y), 3)
        t7fark[str(y)] = sayiya(t7[y] - sum(d))
    out.append({"ad": "tablo_7_ek_tablo_14", "aciklama": ("Kırmızı Et DT Tablo 7 toplam kırmızı et üretimi − Ek Tablo 14 "
                                                          "(Sığır + Koyun + Keçi), ton. Ek Tablo 14'te manda sütunu yok."),
                "sonuc": "tutarlı (±1 ton yuvarlama)" if all(abs(ondalik(x)) <= 1 for x in t7fark.values()) else "fark var",
                "farklar": t7fark})
    k12 = {}
    for y in range(2020, 2025):
        satir, d = pdf_tablo_satiri(SUT_DT, 28, S12, str(y), 5)
        k12[str(y)] = sayiya(d[0] - sum(d[1:]))
    out.append({"ad": "sut_tablo_12_ozdeslik", "aciklama": "Süt DT Tablo 12: Toplam − (İnek + Manda + Koyun + Keçi), ton",
                "sonuc": "tutarlı" if not any(k12.values()) else "yuvarlama farkı", "farklar": k12})
    ozd = {}
    for y in range(2021, 2026):
        u, i, ta, yk, ih, tk = (pdf_tablo_satiri(SUT_DT, 32, S16, e, 5)[1][y - 2021] for e in (
            "Üretim", "İthalat", "Toplam Arz", "Toplam Yurtiçi Kullanım", "İhracat", "Toplam kullanım"))
        ozd[str(y)] = {"arz": sayiya(u + i - ta), "kullanim": sayiya(yk + ih - tk), "arz_kullanim": sayiya(ta - tk)}
    out.append({"ad": "ysst_tablo_16_ozdeslik", "aciklama": "Süt DT Tablo 16: Üretim+İthalat=Toplam Arz; Yurtiçi+İhracat=Toplam kullanım; Arz=Kullanım",
                "sonuc": "tutarlı" if not any(x for d in ozd.values() for x in d.values()) else "fark var", "farklar": ozd})
    kg = {}
    for y in range(2020, 2025):
        a = yuvarla(ondalik(s["tr_toplam_sut_uretimi_ton"]["degerler"][str(y)]) / 1000, "1")
        b = ondalik(s["tr_toplam_sut_uretimi_bin_ton"]["degerler"][str(y)])
        if a != b:
            kg[str(y)] = {"tablo_12_bin_ton": sayiya(a), "ek_tablo_16": sayiya(b)}
    out.append({"ad": "sut_tablo_12_ek_tablo_16", "aciklama": "Tablo 12 toplamı (ton → bin ton, HALF_UP) = Ek Tablo 16 Toplam",
                "sonuc": "tutarlı" if not kg else "fark var", "farklar": kg})
    karkas_alinti, kd = alinti_bul(
        KIRMIZI_DT, r"2011 yılında (?P<k1>227) kg olan ortalama sığır karkas ağırlığı, 2015 yılında "
                    r"(?P<k2>2 33) kg’a ulaşmıştır\. 2023 yılı itibarıyla ise (?P<k3>2 87) kg seviyesindedir\.",
        ham=("k1", "k2", "k3"))
    hesap = {}
    for yil, grup in (("2011", "k1"), ("2015", "k2"), ("2023", "k3")):
        kar = ondalik(s["tr_sigir_eti_uretimi_ton"]["degerler"][yil]) * 1000 / ondalik(s["tr_kesilen_sigir_bas"]["degerler"][yil])
        metin_kg = Decimal(kd[grup].replace(" ", ""))
        hesap[yil] = {"uretim_bolu_kesim_kg": sayiya(yuvarla(kar)), "metin_kg": sayiya(metin_kg),
                      "metindeki_yazim": kd[grup], "tam_sayiya_yuvarlanmis_esit": yuvarla(kar, "1") == metin_kg}
    out.append({"ad": "karkas_agirligi",
                "aciklama": "Ek Tablo 14 üretimi / Ek Tablo 11 kesim = metindeki ortalama sığır karkas ağırlığı mı? "
                            "(Metin PDF çıkarımında '2 33', '2 87' diye bölünmüş; 233 ve 287 okunur.) Eşitse üretim karkas ağırlığı üzerinden.",
                "sonuc": "tutarlı" if all(x["tam_sayiya_yuvarlanmis_esit"] for x in hesap.values()) else "fark var",
                "hesap": hesap, "kanit": alinti_kaniti(KIRMIZI_DT, karkas_alinti)})
    t27, g = alinti_bul(ESK25, (r"Denizli (?P<a1>[\d.]+) (?P<a2>[\d.]+) (?P<a3>[\d.]+) Sakarya (?P<b1>[\d.]+) - (?P<b3>[\d.]+) "
                                r"Sincan (?P<c1>[\d.]+) (?P<c2>[\d.]+) (?P<c3>[\d.]+) Genel Toplam (?P<t1>[\d.]+) (?P<t2>[\d.]+) (?P<t3>[\d.]+)"))
    v_ = {k: x[0] for k, x in g.items()}
    sut = {"yagsiz_sut_tozu": sayiya(v_["a1"] + v_["b1"] + v_["c1"] - v_["t1"]),
           "krema": sayiya(v_["a2"] + v_["c2"] - v_["t2"]), "tereyagi": sayiya(v_["a3"] + v_["b3"] + v_["c3"] - v_["t3"])}
    e25 = v["olcek"]["esk_2025"]
    yuv = {"tablo_kg_bolu_1000": sayiya(yuvarla(ondalik(e25["yagsiz_sut_tozu_alimi_kg"]["deger"]) / 1000, "1")),
           "metin_ton": e25["metin_sut_tozu_alimi_ton"]["deger"]}
    out.append({"ad": "esk_tablo_27", "aciklama": "ESK 2025 Tablo 27: kombina toplamı − Genel Toplam (kg); metindeki 34.926 t = tablo/1000",
                "sonuc": "tutarlı" if not any(sut.values()) and yuv["tablo_kg_bolu_1000"] == yuv["metin_ton"] else "fark var",
                "farklar": sut, "yuvarlama": yuv, "kanit": alinti_kaniti(ESK25, t27)})
    out.append({"ad": "esk_cig_sut_birimi",
                "aciklama": "ESK 2025: özet cümlede '11.409 ton çiğ süt', tabloda ve metinde '11.408.751 litre' — birim çelişkisi kaynakta.",
                "sonuc": "kaynakta birim çelişkisi",
                "degerler": {"metin_ton": e25["metin_cig_sut_alimi_ton"]["deger"], "tablo_litre": e25["cig_sut_alimi_litre"]["deger"]}})
    _, g37 = alinti_bul(ESK24, r"Yağsız Süt Tozu (?P<a>[\d.]+) kg Sakarya Et Kombinası Müdürlüğü Yağsız Süt Tozu (?P<b>[\d.]+) kg "
                               r"Sincan Et Kombinası Müdürlüğü Yağsız Süt Tozu (?P<c>[\d.]+) kg TOPLAM (?P<t>[\d.]+) kg")
    f37 = sayiya(g37["a"][0] + g37["b"][0] + g37["c"][0] - g37["t"][0])
    out.append({"ad": "esk_tablo_37", "aciklama": "ESK 2024 Tablo 37: kombina toplamı − TOPLAM (kg)",
                "sonuc": "tutarlı" if f37 == 0 else "fark var", "farklar": {"yagsiz_sut_tozu": f37}})
    e24 = v["olcek"]["esk_2024"]
    _, s24t = alinti_bul(ESK24, ESK24_YSST_SATIS_TABLO)
    yi, yd = (ondalik(e24[k]["deger"]) for k in ("ysst_yurtici_satis_kg", "ysst_yurtdisi_satis_kg"))
    out.append({"ad": "esk_ysst_satis_2024",
                "aciklama": "ESK 2024: metindeki yurt içi + yurt dışı e-ihale satışı = Tablo 40 TOPLAM = Denizli + Sincan (kg)",
                "sonuc": "tutarlı" if yi + yd == s24t["t"][0] == s24t["a"][0] + s24t["b"][0] else "fark var",
                "degerler": {"metin_toplami_kg": sayiya(yi + yd), "tablo_toplami_kg": sayiya(s24t["t"][0]),
                             "tablo_satirlari_toplami_kg": sayiya(s24t["a"][0] + s24t["b"][0])}})
    _, p25 = alinti_bul(ESK25, ESK25_PROGRAM)
    alim25_kg = ondalik(e25["yagsiz_sut_tozu_alimi_kg"]["deger"])
    out.append({"ad": "esk_ysst_program_2025",
                "aciklama": "ESK 2025 süt alım programı satırı: gerçekleşen = Tablo 27 Genel Toplam mı; gerçekleşen programın kaç katı",
                "sonuc": "tutarlı" if p25["sg"][0] == alim25_kg else "fark var",
                "degerler": {"program_kg": sayiya(p25["sp"][0]), "gerceklesme_kg": sayiya(p25["sg"][0]),
                             "gerceklesme_programin_kati": sayiya(yuvarla(p25["sg"][0] / p25["sp"][0]))}})
    _, s25t = alinti_bul(ESK25, ESK25_YSST_SATIS_TABLO)
    bin_ = Decimal(1000)
    devir24 = ondalik(e24["ysst_2025e_devreden_kg"]["deger"]) / bin_
    alim25 = alim25_kg / bin_
    satis_tablo = ondalik(e25["ysst_satis_tablosu_kg"]["deger"]) / bin_
    satis_metin = ondalik(e25["ysst_ihrac_kosullu_satis_ton"]["deger"])
    devir25 = ondalik(e25["ysst_2026ya_devreden_ton"]["deger"])
    adaylar = {"devreden_2024_arti_alim_eksi_tablo_satisi_ton": devir24 + alim25 - satis_tablo,
               "alim_eksi_metindeki_ihrac_kosullu_satis_ton": alim25 - satis_metin,
               "devreden_2024_arti_alim_eksi_metindeki_satis_ton": devir24 + alim25 - satis_metin}
    out.append({"ad": "esk_ysst_stok_2025",
                "aciklama": ("ESK yağsız süt tozu stok hesabı (ton): 2024 raporundaki 2025'e devreden + 2025 alımı − 2025 "
                             "satışı, 2025 raporundaki '2026'ya devreden' miktarı veriyor mu?"),
                "sonuc": "kapanıyor" if devir25 in adaylar.values() else "verilen rakamlarla kapanmıyor",
                "girdiler": {"devreden_2024_ton": sayiya(devir24), "alim_2025_ton": sayiya(alim25),
                             "satis_tablosu_2025_ton": sayiya(satis_tablo), "satis_tablosu_satirlari_ton":
                                 sayiya((s25t["a"][0] + s25t["b"][0] + s25t["c"][0]) / bin_),
                             "metindeki_ihrac_kosullu_satis_ton": sayiya(satis_metin),
                             "metindeki_2026ya_devreden_ton": sayiya(devir25)},
                "hesaplar": {k: sayiya(x) for k, x in adaylar.items()}})
    usk = v["seriler"]["usk_cig_sut_tavsiye_fiyati_tl_litre"]["degerler"]
    a26 = alinti_bul(USK_2026, r"1 Ocak 2026 – 21 Ocak 2026 (?P<a>19,60) ± 29 Kuruş 22 Ocak 2026 – 30 Nisan 2026 (?P<b>22,22) "
                               r"± 33 Kuruş 1 Mayıs 2026 – (?P<c>24,30) ± 36 Kuruş (?P<d>1,80) TL/Litre")
    tup = alinti_bul(SUT_TUP, r"1 Mayıs 2026 tarihinden itibaren geçerli olmak üzere %3,6 yağ ve %3,2 protein içeriğine sahip "
                              r"çiğ inek sütü tavsiye satış fiyatı üreticinin eline litre başına net geçecek şekilde \(çiğ "
                              r"süt desteği hariç\) (?P<c>24,30) TL olarak belirlenmiştir\.")
    kars = {"2026-01-01": [usk.get("2026-01-01"), sayiya(a26[1]["a"][0])],
            "2026-01-22": [usk.get("2026-01-22"), sayiya(a26[1]["b"][0])],
            "2026-05-01": [usk.get("2026-05-01"), sayiya(a26[1]["c"][0]), sayiya(tup[1]["c"][0])]}
    out.append({"ad": "usk_2026", "aciklama": "USK tablo 2026 satırları = USK 2026 sayfası = TEPGE Süt TÜP 2026/07 cümlesi",
                "sonuc": "tutarlı" if all(len(set(x)) == 1 for x in kars.values()) else "fark var",
                "degerler": kars, "sogutma_nakliye_ilave_tl_litre": sayiya(a26[1]["d"][0]),
                "kanit": [alinti_kaniti(USK_2026, a26[0]), alinti_kaniti(SUT_TUP, tup[0])]})
    return out


# =================================================================== erişim kaydı
def erisim(v):
    kap = {x["emtia_kodu"]: x for x in v["psd_turkiye_kapsam"]}

    def aralik(kod):
        x = kap[kod]
        return f"{x['ilk_yil']}–{x['son_yil']}" if x["ilk_yil"] else "satır yok"

    zincir = {z["kod"]: z for z in v["mevzuat_zinciri"]}
    olc = {k: (f"{zincir[k]['olcum']['sayfa']} sayfa, toplam {zincir[k]['olcum']['karakter']} karakter, "
               f"40 karakteri aşan sayfa {zincir[k]['olcum']['metinli_sayfa_40_karakter_ustu']}")
           for k in ("2016/26", "CBK 817", "CBK 8760")}
    q1 = alinti_bul(SUT_TUP, r"2026 yılı ilk 3 aylık toplanan inek sütü miktarı 1,1 milyon tondur\.")[0]
    q2 = alinti_bul(SUT_TUP, r"2026 yılı ilk 3 aylık inek sütü miktarı 2,8 bin ton’dur\.")[0]
    return [
        {"kaynak": "USDA FAS PSD toplu CSV (apps.fas.usda.gov/psdonline/downloads)",
         "sonuc": ("AÇIK. psd_livestock_csv.zip ve psd_dairy_csv.zip indirildi. Türkiye (TU) satırları: sığır sayıları "
                   f"{aralik('0011000')}, sığır eti {aralik('0111000')}, içme sütü {aralik('0223000')}, tereyağı "
                   f"{aralik('0230000')}, peynir {aralik('0240000')}, yağsız süt tozu {aralik('0224200')}, yağlı süt tozu "
                   f"{aralik('0224400')}. 2009–2025 için Türkiye PSD verisi YOK; PSD yalnız AB bağlamı için kullanıldı.")},
        {"kaynak": "TÜİK — https://data.tuik.gov.tr/ ve Kategori/GetKategori?p=Tarim-111&dil=1",
         "sonuc": "302 ile https://veriportali.tuik.gov.tr/ adresine yönleniyor; dönen sayfa boş başlıklı React kabuğu, tablo HTML'de yok."},
        {"kaynak": "TÜİK SDMX — https://nsiws.tuik.gov.tr/rest/dataflow/TR/all/latest",
         "sonuc": ("401 {\"status\":401,\"message\":\"Unauthorized\"}. Portalın JS paketinde giris.tuik.gov.tr OIDC token adresi "
                   "ve 'API anahtarı oluşturabilmek için telefon numaranızı doğrulamanız gerekmektedir.' metni var: anahtar "
                   "telefonu doğrulanmış bir kullanıcı hesabı istiyor. Hesap açılmadı, anahtar denenmedi.")},
        {"kaynak": "TÜİK veri portalı iç API — POST https://veriportali.tuik.gov.tr/api/tr/data/search, GET .../api/tr/press",
         "sonuc": ("GÖNDERİLMEDİ: istekler bu oturumun güvenlik sınıflandırıcısı tarafından reddedildi (TÜİK değil). "
                   "Kullanıcı kararı gerekiyor. Yedek olarak TÜİK kaynaklı ulusal seriler TEPGE (Bakanlık) yayınlarındaki "
                   "tablolardan 'ikincil' işaretiyle alındı; TÜİK'ten doğrudan doğrulanmadı.")},
        {"kaynak": "TEPGE — arastirma.tarimorman.gov.tr (Durum-Tahmin 2025: Kırmızı Et, Süt; TÜP 2026 Temmuz: Dana Eti, Süt)",
         "sonuc": ("AÇIK, 4 PDF. 2025 kesim sayısı ve 2025 hayvan varlığı bu belgelerde yok (Ek Tablolar 2024'te bitiyor); "
                   "2025 yağsız süt tozu üretimi TEPGE tahmini. Süt TÜP aynı dönem (2026 ilk 3 ay) için iki ayrı rakam veriyor "
                   "(kanit'teki iki cümle: 1,1 milyon ton ve 2,8 bin ton); ikisi de 2024'te 11,2 milyon ton olan yıllık "
                   "toplanan inek sütü ölçeğiyle bağdaşmıyor, kullanılmadı."),
         "kanit": [alinti_kaniti(SUT_TUP, q1), alinti_kaniti(SUT_TUP, q2)]},
        {"kaynak": "Ulusal Süt Konseyi — ulusalsutkonseyi.org.tr",
         "sonuc": ("AÇIK. Fiyat tablosu (tablepress-27) HTML'de. Sayfa başlık tarihi '12 Ocak 2026' ama tablo 1 Mayıs 2026 "
                   "satırını içeriyor (sonradan güncellenmiş). Üretim istatistikleri sayfası Power BI gömülü; veri HTML'de "
                   "değil, kullanılmadı. 30 Ekim 2026 duyurusundan sonrası kaydedilen sayfalarda yok.")},
        {"kaynak": "Resmî Gazete arşivi — resmigazete.gov.tr/eskiler",
         "sonuc": ("AÇIK. Tebliğler HTML metin. Görüntü PDF (metin katmanı yok, içerik alıntılanamadı): 2016/26 tebliği "
                   f"({olc['2016/26']}), CBK 817 ({olc['CBK 817']}; yalnız üst bilgi okunuyor), CBK 8760 "
                   f"({olc['CBK 8760']}; yalnız üst bilgi okunuyor); adları ve tarihleri fihrist sayfalarından doğrulandı.")},
        {"kaynak": "mevzuat.gov.tr", "sonuc": "Kullanılmadı (Resmî Gazete arşivi yeterli oldu)."},
        {"kaynak": "EUR-Lex — eur-lex.europa.eu",
         "sonuc": ("Bir istek AWS WAF challenge döndü (HTTP 202, boş gövde, x-amzn-waf-action: challenge); atlatılmadı, "
                   "sonraki tek deneme 200 verdi. 7 belge kaydedildi.")},
        {"kaynak": "Avrupa Komisyonu — commission.europa.eu",
         "sonuc": "Bir kez 429 (istek sınırı); bekleyip tek yeniden deneme 200 verdi."},
        {"kaynak": "agriculture.ec.europa.eu",
         "sonuc": "Kullanılmadı (çağıran önceden 429 ölçmüştü); EUR-Lex metinleri ve Komisyon haberleri yeterli oldu."},
        {"kaynak": "FAOSTAT API", "sonuc": "Kullanılmadı: çağıranın ölçümüne göre 401 (anahtar istiyor)."},
        {"kaynak": "HAYGEM 'Besilik Sığır Uygulama Talimatı'",
         "sonuc": ("2025 talimatı kaydedilmedi. HAYGEM Duyuru 244 (2026 talimatı) talimat dosyası değil ESK 17194 sayfasına "
                   "bağlantı veriyor; ESK 17194 şartları anlatıyor. 2027 talimatı diğer oturumun "
                   "kaynak_dosyalari/haygem_2027_besilik_talimat.pdf dosyasında (bu betik kullanmıyor).")},
        {"kaynak": "Ulusal canlı sığır / besilik ithalatı toplamı",
         "sonuc": ("Kaydedilen kaynaklarda yok (TÜİK dış ticaret erişilemedi). 425.751 başın ulusal canlı hayvan "
                   "ithalatındaki payı hesaplanamadı; yerine kesim ve varlığa oranlandı.")},
    ]


def besilik_notu():
    return {
        "haygem_duyuru_244": beyan(HAYGEM_244, r"2026 yılına ilişkin besilik ithalatı başvuru sürecine dair usul ve esasları "
                                               r"içeren talimat yayımlanmıştır\.", "2026 talimatı duyurusu"),
        "esk_17194": beyan(ESK_17194, r"Tarım ve Orman Bakanlığınca yayınlanan “2026 Yılı Besilik Sığır İthalatı Başvuru ve "
                                      r"Değerlendirme Talimatı\" kapsamında;", "ESK'nin 2026 şartları sayfası"),
        "esk_2025_raporundaki_ad": "olcek/esk_2025/besilik_sigir_ithalati_bas/kanit/alinti",
    }


# =================================================================== ana ayıklama
def ayikla():
    seriler = {}
    seriler.update(tepge_serileri())
    seriler["usk_cig_sut_tavsiye_fiyati_tl_litre"] = usk_serisi()
    seriler.update(psd_ab_serileri())
    v = {
        "_dosya": "istatistik.json — ESK Kurum Dosyası Sayı 08 'Piyasanın iki kapısı' bağlam istatistikleri",
        "_yontem": (
            "Ham dosyalar kaynak_dosyalari/ altında; bu oturumun indirdikleri ham_kayit.json'da (adres, bayt, sha256, tarih; "
            "User-Agent research-client/1.0, istekler arası ≥1 sn). Ayıklayıcı ağa çıkmaz; her sayı betik tarafından kayıtlı "
            "dosyadan okunur ve yanında kanıt durur: PDF sayfa+satır (tur=pdf_satir), PSD CSV satır kimliği (tur=psd), "
            "tablepress satırı (tur=tablepress) ya da birebir alıntı + alıntıdaki sayı sırası (tur=alinti). TÜİK doğrudan "
            "okunamadığı için TÜİK kaynaklı ulusal seriler TEPGE (Tarım ve Orman Bakanlığı) yayınlarındaki tablolardan "
            "ikincil aktarım olarak alındı ('aktarim' alanı); TEPGE tahminleri 'tahmin_yillari' ile işaretli. ESK rakamları "
            "diğer oturumun kaydettiği faaliyet raporu metinlerinden (pdf_metin.py çıktısı). Oranlar Decimal + ROUND_HALF_UP, "
            "iki ondalık. Türkçe büyük/küçük harf için kucult(). Öz denetim: ham_kayit sha256/bayt, kanıtların ham dosyada "
            "yeniden bulunması, değerlerin kanıttan yeniden ayrıştırılması, hesapların yeniden yapılması ve çıktının baştan "
            "üretilip birebir karşılaştırılması."),
        "_uretec": "istatistik_ayikla.py",
        "seriler": seriler,
    }
    v["olcek"] = esk_olcek()
    v["olcek"]["oranlar"] = olcek_oranlari(v)
    mevzuat, zincir = mevzuat_ve_zincir()
    v["mevzuat"] = mevzuat
    v["mevzuat_zinciri"] = {"belgeler": zincir, "fiyat_esasi": fiyat_esasi(zincir, mevzuat)}
    v["ab_mudahale"] = ab_mudahale(seriler)
    v["psd_turkiye_kapsam"] = psd_turkiye_kapsam()
    v["besilik_talimati"] = besilik_notu()
    v["capraz_denetimler"] = capraz_denetimler(v)
    e9 = next(c for c in v["capraz_denetimler"] if c["ad"] == "ek_tablo_9_toplam")
    if e9["farklar"]:
        seriler["tr_buyukbas_varligi_bas"]["kaynak_uyarisi"] = {
            "yillar": sorted(e9["farklar"]),
            "aciklama": "Bu yıl(lar)da kaynaktaki Toplam, sütunların toplamına eşit değil; değer kaynaktaki gibi bırakıldı.",
            "ayrinti": "capraz_denetimler/ek_tablo_9_toplam"}
    v["erisim"] = erisim({"psd_turkiye_kapsam": v["psd_turkiye_kapsam"], "mevzuat_zinciri": zincir})
    return v


def json_metni(veri):
    return json.dumps(veri, ensure_ascii=False, indent=2) + "\n"


def yaz(yol, icerik):
    gecici = yol.with_name(yol.name + ".yaziliyor")
    gecici.write_text(icerik, encoding="utf-8")
    gecici.replace(yol)


# =================================================================== ham_kayit / indirme
def sha256(yol):
    h = hashlib.sha256()
    with open(KOK / yol, "rb") as f:
        for parca in iter(lambda: f.read(1 << 20), b""):
            h.update(parca)
    return h.hexdigest()


def kayit_girdisi(yol, adres, tarih):
    return {"yol": yol, "adres": adres, "bayt": (KOK / yol).stat().st_size, "sha256": sha256(yol), "tarih": tarih}


def ham_kayit_yaz(girdiler):
    sirali = sorted(girdiler.values(), key=lambda g: [y for y, _ in KAYNAKLAR].index(g["yol"]))
    yaz(HAM_KAYIT, json_metni({
        "_aciklama": ("Bu oturumun indirdiği ham dosyalar. User-Agent 'research-client/1.0', istekler arası ≥1 sn, "
                      "kişisel veri gönderilmedi. tarih = indirme günü (yerel)."),
        "_uretec": "istatistik_ayikla.py",
        "dosyalar": sirali}))


def kayit_olustur():
    girdiler = {}
    for yol, adres in KAYNAKLAR:
        p = KOK / yol
        if not p.exists():
            raise Hata(f"eksik ham dosya: {yol}")
        tarih = datetime.date.fromtimestamp(p.stat().st_mtime).isoformat()
        girdiler[yol] = kayit_girdisi(yol, adres, tarih)
    ham_kayit_yaz(girdiler)
    print(f"ham_kayit.json: {len(girdiler)} dosya")


def indir(kuru=False, yalniz=None):
    eski = {}
    if HAM_KAYIT.exists():
        eski = {g["yol"]: g for g in json.loads(HAM_KAYIT.read_text(encoding="utf-8"))["dosyalar"]}
    bugun = datetime.date.today().isoformat()
    ilk = True
    for yol, adres in KAYNAKLAR:
        if yalniz and yalniz not in yol:
            continue
        if kuru:
            print(f"[kuru] {adres}\n       -> {yol}")
            continue
        if not ilk:
            time.sleep(BEKLEME_SN)
        ilk = False
        istek = urllib.request.Request(adres, headers={"User-Agent": UA})
        try:
            with urllib.request.urlopen(istek, timeout=180) as yanit:
                veri, durum = yanit.read(), yanit.status
                waf = yanit.headers.get("x-amzn-waf-action")
        except urllib.error.HTTPError as e:
            raise Hata(f"{adres}: HTTP {e.code} — yeniden denemeyi sonraya bırakın") from e
        if durum != 200 or not veri or waf:
            raise Hata(f"{adres}: durum {durum}, {len(veri)} bayt, WAF={waf!r} — atlatma yok, sonra deneyin")
        hedef = KOK / yol
        gecici = hedef.with_name(hedef.name + ".indiriliyor")
        gecici.write_bytes(veri)
        gecici.replace(hedef)
        eski[yol] = kayit_girdisi(yol, adres, bugun)
        print(f"{durum} {len(veri):>10,} {yol}")
    if not kuru:
        ham_kayit_yaz(eski)


# =================================================================== öz denetim
class Denetci:
    def __init__(self):
        self.hatalar, self.sayac = [], 0

    def dogru(self, kosul, mesaj):
        self.sayac += 1
        if not kosul:
            self.hatalar.append(mesaj)


def kanit_degeri(k):
    """Kanıttan değeri ham dosyadan YENİDEN çıkar."""
    tur = k["tur"]
    if tur == "pdf_satir":
        satirlar = pdf_satirlari(k["dosya"], k["sayfa"])
        if not any(k["baslik"] in s for s in satirlar):
            raise Hata(f"başlık sayfada yok: {k['dosya']} s.{k['sayfa']}")
        if k["satir"] not in satirlar:
            raise Hata(f"satır sayfada yok: {k['satir']!r}")
        if k.get("yil_satiri") and k["yil_satiri"] not in satirlar:
            raise Hata(f"yıl satırı sayfada yok: {k['yil_satiri']!r}")
        m = re.fullmatch(re.escape(k["etiket"]) + r" (.+)", k["satir"])
        sayilar = satir_sayilari(m.group(1), k["sutun_sayisi"], k.get("kontrol"))
        if "sutunlar_toplami" in k:
            return sum(sayilar[i] for i in k["sutunlar_toplami"])
        return sayilar[k["sutun"]]
    if tur == "psd":
        return psd_deger(k["dosya"], k["Commodity_Code"], k["Country_Code"], k["Attribute_ID"], k["Market_Year"])[0]
    if tur == "tablepress":
        satirlar = dict(tablepress_satirlari(k["dosya"], k["tablo"]))
        if satirlar.get(k["satir"]) != k["hucreler"]:
            raise Hata(f"tablepress satırı değişmiş: {k['satir']}")
        m = re.fullmatch(r"(\d{4}) YILI\s*\**", satirlar[k["yil_satiri"]][0])
        if not m or int(m.group(1)) != k["yil"]:
            raise Hata(f"tablepress yıl satırı uyuşmuyor: {k['yil_satiri']}")
        return usk_fiyat(k["hucreler"][1])[0]
    if tur == "pdf_satirlari":
        satirlar = pdf_satirlari(k["dosya"], k["sayfa"])
        eksik = [s for s in k["satirlar"] if s not in satirlar]
        if eksik:
            raise Hata(f"satırlar sayfada yok: {k['dosya']} s.{k['sayfa']}: {eksik}")
        return None
    if tur == "alinti":
        if k["alinti"] not in metin(k["dosya"]):
            raise Hata(f"alıntı ham dosyada yok: {k['dosya']}: {k['alinti'][:80]}")
        if "sayi_sirasi" not in k:
            return None
        sayi_re, cevir = BICIM[k["bicim"]]
        d = cevir(list(sayi_re.finditer(k["alinti"]))[k["sayi_sirasi"]].group(0))
        return d * Decimal(str(k["carpan"])) if "carpan" in k else d
    raise Hata(f"bilinmeyen kanıt türü: {tur}")


KANIT_TURLERI = {"pdf_satir", "pdf_satirlari", "psd", "tablepress", "alinti", "hesap"}


def kanit_mi(x):
    return isinstance(x, dict) and x.get("tur") in KANIT_TURLERI


def kanitlari_dolas(x, yol=""):
    """Çıktıdaki HER kanıt nesnesi için (yol, değer, kanıt): seri yılları, olgular,
    alıntılar ve tek başına duran kanıtlar (kaynak satırı, sayfa tarihi, liste kanıtlar)."""
    if kanit_mi(x):
        yield yol, None, x
        return
    if isinstance(x, dict):
        k = x.get("kanit")
        if "degerler" in x and isinstance(k, dict) and not kanit_mi(k):
            if set(k) != set(x["degerler"]):
                yield f"{yol}/kanit", "anahtar", {"tur": "eksik", "eksik": sorted(set(x["degerler"]) ^ set(k))}
            for yil, deger in x["degerler"].items():
                yield f"{yol}/degerler/{yil}", deger, k.get(yil)
            atla = ("degerler", "kanit")
        elif kanit_mi(k):
            yield f"{yol}/kanit", x.get("deger"), k
            atla = ("kanit",)
        else:
            atla = ()
        for kk, v in x.items():
            if kk not in atla:
                yield from kanitlari_dolas(v, f"{yol}/{kk}")
    elif isinstance(x, list):
        for i, v in enumerate(x):
            yield from kanitlari_dolas(v, f"{yol}/{i}")


def denetle():
    d = Denetci()
    # 1) ham_kayit.json
    if not HAM_KAYIT.exists():
        d.dogru(False, "ham_kayit.json yok")
    else:
        kayit = json.loads(HAM_KAYIT.read_text(encoding="utf-8"))["dosyalar"]
        yollar = {g["yol"] for g in kayit}
        for yol, adres in KAYNAKLAR:
            d.dogru(yol in yollar, f"ham_kayit'ta eksik: {yol}")
        for g in kayit:
            p = KOK / g["yol"]
            d.dogru(p.exists(), f"ham dosya yok: {g['yol']}")
            if p.exists():
                d.dogru(p.stat().st_size == g["bayt"], f"bayt uyuşmuyor: {g['yol']}")
                d.dogru(sha256(g["yol"]) == g["sha256"], f"sha256 uyuşmuyor: {g['yol']}")
            d.dogru(ADRES.get(g["yol"]) == g["adres"], f"adres uyuşmuyor: {g['yol']}")
            d.dogru(set(g) == {"yol", "adres", "bayt", "sha256", "tarih"}, f"kayıt alanları eksik/fazla: {g['yol']}")
    for yol, _ in DIS_KAYNAKLAR:
        d.dogru((KOK / yol).exists(), f"diğer oturumun dosyası yok: {yol}")
    # 2) istatistik.json'u diskten oku
    if not CIKTI.exists():
        d.dogru(False, "istatistik.json yok")
        return d
    disk = CIKTI.read_text(encoding="utf-8")
    v = json.loads(disk)
    # 3) her kanıtı ham dosyaya karşı yeniden doğrula
    for yol, deger, k in kanitlari_dolas(v):
        if k is None:
            d.dogru(False, f"kanıtsız değer: {yol}")
            continue
        try:
            if k["tur"] == "eksik":
                d.dogru(False, f"kanıt anahtarları değerlerle uyuşmuyor: {yol}: {k['eksik']}")
                continue
            if k["tur"] == "hesap":
                toplam = sum(ondalik(yol_degeri(v, g)) for g in k["girdiler"])
                d.dogru(toplam == ondalik(deger), f"hesap tutmuyor: {yol}")
                continue
            yeni = kanit_degeri(k)
            if deger is None or yeni is None:
                d.dogru(deger is None and yeni is None,
                        f"değer/kanıt eşleşmesi yok: {yol}: kayıtlı {deger}, hamdan {yeni}")
            else:
                d.dogru(yeni == ondalik(deger), f"değer uyuşmuyor: {yol}: kayıtlı {deger}, hamdan {yeni}")
        except (Hata, KeyError, IndexError, AttributeError, ValueError) as e:
            d.dogru(False, f"kanıt doğrulanamadı: {yol}: {e}")
    # 3b) USK: aralık satırı ve dönem tarihleri hamdan yeniden
    for dn, k in zip(v["seriler"]["usk_cig_sut_tavsiye_fiyati_tl_litre"]["donemler"],
                     v["seriler"]["usk_cig_sut_tavsiye_fiyati_tl_litre"]["kanit"].values()):
        bas, bit = usk_donem(k["hucreler"][0], k["yil"])
        f, ar, yd = usk_fiyat(k["hucreler"][1])
        d.dogru(bas.isoformat() == dn["baslangic"] and (bit.isoformat() if bit else None) == dn["bitis"],
                f"USK dönem tarihi uyuşmuyor: {k['satir']}")
        d.dogru(([sayiya(x) for x in ar] if ar else None) == dn["aralik_tl_litre"], f"USK aralık uyuşmuyor: {k['satir']}")
    # 3c) mevzuat alıntıları ve madde tespitleri
    for g in v["mevzuat"]:
        t = metin(g["kaynak"]["dosya"])
        i = t.find(g["alinti"])
        d.dogru(i >= 0, f"mevzuat alıntısı yok: {g['kod']} {g['alinti'][:60]}")
        if i >= 0:
            d.dogru(madde_bul(t, i, g["alinti"]) == g["madde"], f"madde tespiti uyuşmuyor: {g['kod']} {g['madde']}")
    for z in v["mevzuat_zinciri"]["belgeler"]:
        d.dogru(z["fihrist"]["alinti"] in metin(z["fihrist"]["dosya"]), f"fihrist alıntısı yok: {z['kod']}")
        if "olcum" in z:
            d.dogru(pdf_olcumu(z["dosya"]) == z["olcum"], f"PDF ölçümü uyuşmuyor: {z['kod']}")
            d.dogru(z["olcum"]["metinli_sayfa_40_karakter_ustu"] <= 1, f"görüntü PDF iddiası tutmuyor: {z['kod']}")
        if z["kod"] == "2026/28":
            t = metin(z["dosya"])
            d.dogru(not re.search(r"\bESK\b", t) and "Et ve Süt Kurumu" not in t, "2026/28 ESK'ye dokunuyor görünüyor")
    # 3d) oranlar ve AB hesapları
    for ad, o in v["olcek"]["oranlar"].items():
        try:
            p = ondalik(yol_degeri(v, o["pay"]["yol"]))
            q = ondalik(yol_degeri(v, o["payda"]["yol"]))
            d.dogru(p == ondalik(o["pay"]["deger"]) and q == ondalik(o["payda"]["deger"]), f"oran girdisi uyuşmuyor: {ad}")
            r = yuvarla(p * Decimal(o["pay"].get("carpan", "1")) / (q * Decimal(o["payda"].get("carpan", "1"))) * 100)
            d.dogru(r == ondalik(o["oran_yuzde"]), f"oran yeniden hesapta tutmuyor: {ad}: {r}")
        except Hata as e:
            d.dogru(False, f"oran yolu çözülemedi: {ad}: {e}")
    h = v["ab_mudahale"]["hesaplar"]
    esik = ondalik(yol_degeri(v, h["tereyagi_mudahale_fiyati_eur_100kg"]["girdiler"][0]))
    yz = ondalik(yol_degeri(v, h["tereyagi_mudahale_fiyati_eur_100kg"]["girdiler"][1]))
    d.dogru(yuvarla(esik * yz / 100) == ondalik(h["tereyagi_mudahale_fiyati_eur_100kg"]["deger"]), "tereyağı fiyatı hesabı")
    # 3e) PSD Türkiye kapsamı hamdan yeniden
    d.dogru(psd_turkiye_kapsam() == v["psd_turkiye_kapsam"], "PSD Türkiye kapsamı uyuşmuyor")
    # 3f) iç yol göndermeleri çözülüyor mu
    for ref in referanslar(v):
        try:
            yol_degeri(v, ref)
            d.dogru(True, "")
        except Hata as e:
            d.dogru(False, f"iç gönderme çözülemedi: {e}")
    # 4) baştan üret, birebir karşılaştır (belirlenimcilik)
    try:
        yeni = json_metni(ayikla())
        if yeni != disk:
            a, b = disk.splitlines(), yeni.splitlines()
            ilk = next((i for i, (x, y) in enumerate(zip(a, b)) if x != y), min(len(a), len(b)))
            d.dogru(False, f"yeniden üretim farklı (satır {ilk + 1}): {a[ilk:ilk + 1]} != {b[ilk:ilk + 1]}")
        else:
            d.dogru(True, "")
    except Hata as e:
        d.dogru(False, f"yeniden üretim hatası: {e}")
    return d


def rapor(d):
    if d.hatalar:
        print(f"ÖZ DENETİM BAŞARISIZ: {len(d.hatalar)} / {d.sayac} sınama")
        for h in d.hatalar[:60]:
            print("  -", h)
        return 1
    print(f"öz denetim tamam: {d.sayac} sınama geçti")
    return 0


def main(argv):
    try:
        if "--indir" in argv:
            yalniz = argv[argv.index("--yalniz") + 1] if "--yalniz" in argv else None
            indir(kuru="--kuru" in argv, yalniz=yalniz)
            return 0
        if "--kayit" in argv:
            kayit_olustur()
            return 0
        if "--denetle" not in argv:
            v = ayikla()
            yaz(CIKTI, json_metni(v))
            print(f"istatistik.json yazıldı: {len(v['seriler'])} seri, {len(v['mevzuat'])} mevzuat alıntısı, "
                  f"{len(v['ab_mudahale']['olgular'])} AB olgusu")
    except Hata as e:
        print(f"AYIKLAMA HATASI: {e}", file=sys.stderr)
        return 2
    return rapor(denetle())


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
