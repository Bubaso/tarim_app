#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""HAYGEM 2027 besilik sığır ithalatı izin (hak ediş) listelerini İL düzeyinde toplar.

Kaynak: tarimorman.gov.tr/HAYGEM → İthalat → Besilik İthalat → 2027 YILI →
"2026 Yılı Kasım Ayı" klasöründeki iki PDF (200 baş altı, 200 baş ve üstü).
Metin pdf_metin.py ile çıkarıldı (kaynak_dosyalari/haygem_2027_yayim_*.txt).

KİŞİSEL VERİ: Listelerde işletme numarası maskeli (TR01******8474). Bu betik
işletme numarasını HİÇ saklamıyor; yalnız il toplamı, dönem toplamı ve
asil/yedek sayımı çıkarıyor. Yayına kişi/işletme düzeyinde hiçbir şey girmez.

Satır biçimi:  İL İLÇE… TR##******####  N. Dönem PUAN Asil|Yedek SIRA İZİN

TUZAK: uzun ilçe adı işletme numarasına yapışabiliyor
("MUSTAFAKEMALPAŞATR16******1820") — ilçe ile TR arasındaki boşluk isteğe bağlı.
"""
import json, re, pathlib, sys
from collections import defaultdict

KOK = pathlib.Path(__file__).parent / "kaynak_dosyalari"
DOSYALAR = {"200_alti": "haygem_2027_yayim_200_alti.txt",
            "200_ve_ustu": "haygem_2027_yayim_200_ustu.txt"}
SATIR = re.compile(r"^(?P<il>[A-ZÇĞİÖŞÜ]+)\s+(?P<ilce>.+?)\s*TR\d{2}\*+\d+\s+"
                   r"(?P<donem>[1-4])\.\s*Dönem\s+(?P<puan>\d+)\s+(?P<durum>Asil|Yedek)\s+"
                   r"(?P<sira>\d+)\s+(?P<izin>\d+)\s*$")
# Bakanlığın 81 il adı (büyük harf, Türkçe). Ayrıştırmanın il yakalamasını sınar.
ILLER = set("""ADANA ADIYAMAN AFYONKARAHİSAR AĞRI AMASYA ANKARA ANTALYA ARTVİN AYDIN BALIKESİR
BİLECİK BİNGÖL BİTLİS BOLU BURDUR BURSA ÇANAKKALE ÇANKIRI ÇORUM DENİZLİ DİYARBAKIR EDİRNE
ELAZIĞ ERZİNCAN ERZURUM ESKİŞEHİR GAZİANTEP GİRESUN GÜMÜŞHANE HAKKARİ HATAY ISPARTA MERSİN
İSTANBUL İZMİR KARS KASTAMONU KAYSERİ KIRKLARELİ KIRŞEHİR KOCAELİ KONYA KÜTAHYA MALATYA MANİSA
KAHRAMANMARAŞ MARDİN MUĞLA MUŞ NEVŞEHİR NİĞDE ORDU RİZE SAKARYA SAMSUN SİİRT SİNOP SİVAS
TEKİRDAĞ TOKAT TRABZON TUNCELİ ŞANLIURFA UŞAK VAN YOZGAT ZONGULDAK AKSARAY BAYBURT KARAMAN
KIRIKKALE BATMAN ŞIRNAK BARTIN ARDAHAN IĞDIR YALOVA KARABÜK KİLİS OSMANİYE DÜZCE""".split())
assert len(ILLER) == 81, len(ILLER)

sonuc = {"_kaynak": "HAYGEM, 2027 Yılı Besilik Sığır İthalatı Hak Ediş Listeleri "
                    "(Duyuru 277; belgeler: Besilik_Ithalat/2027 YILI/2026 Yılı Kasım Ayı)",
         "_kural": "İşletme düzeyi saklanmaz; il ve dönem toplamları.", "listeler": {}}
for ad, dosya in DOSYALAR.items():
    metin = (KOK / dosya).read_text(encoding="utf-8")
    il_asil = defaultdict(lambda: {"isletme": 0, "bas": 0})
    donem_asil = defaultdict(lambda: {"isletme": 0, "bas": 0})
    sayim = {"Asil": {"isletme": 0, "bas": 0}, "Yedek": {"isletme": 0, "bas": 0}}
    izin_dagilimi = defaultdict(int)
    tanınmayan = 0
    aday_satir = 0
    for satir in metin.splitlines():
        satir = satir.strip()
        if "Dönem" in satir and re.search(r"TR\d{2}\*", satir):
            aday_satir += 1
        m = SATIR.match(satir)
        if not m:
            continue
        if m["il"] not in ILLER:
            tanınmayan += 1
            continue
        izin = int(m["izin"])
        d = m["durum"]
        sayim[d]["isletme"] += 1
        sayim[d]["bas"] += izin
        if d == "Asil":
            il_asil[m["il"]]["isletme"] += 1
            il_asil[m["il"]]["bas"] += izin
            donem_asil[m["donem"]]["isletme"] += 1
            donem_asil[m["donem"]]["bas"] += izin
            izin_dagilimi[izin] += 1
    ayrisan = sayim["Asil"]["isletme"] + sayim["Yedek"]["isletme"]
    print(f"  {ad}: aday satır {aday_satir} · ayrışan {ayrisan} · tanınmayan il {tanınmayan}")
    print(f"     asil {sayim['Asil']['isletme']:,} işletme / {sayim['Asil']['bas']:,} baş · "
          f"yedek {sayim['Yedek']['isletme']:,} işletme / {sayim['Yedek']['bas']:,} baş")
    if ayrisan != aday_satir or tanınmayan:
        sys.exit(f"✗ {ad}: satırların bir kısmı ayrışmadı — sayfa kırılmasını incele")
    il_sirali = sorted(il_asil.items(), key=lambda kv: -kv[1]["bas"])
    sonuc["listeler"][ad] = {
        "asil": sayim["Asil"], "yedek": sayim["Yedek"],
        "il_sayisi_asil": len(il_asil),
        "il_asil": [{"il": il, **v} for il, v in il_sirali],
        "donem_asil": {k: donem_asil[k] for k in sorted(donem_asil)},
        "izin_miktari_dagilimi_asil": {str(k): v for k, v in sorted(izin_dagilimi.items())},
    }

# Toplam: iki listenin asil il toplamı
toplam = defaultdict(lambda: {"isletme": 0, "bas": 0})
for ad in DOSYALAR:
    for r in sonuc["listeler"][ad]["il_asil"]:
        toplam[r["il"]]["isletme"] += r["isletme"]
        toplam[r["il"]]["bas"] += r["bas"]
sonuc["iki_liste_asil_il"] = [{"il": il, **v} for il, v in sorted(toplam.items(), key=lambda kv: -kv[1]["bas"])]
sonuc["iki_liste_asil_toplam"] = {
    "isletme": sum(v["isletme"] for v in toplam.values()),
    "bas": sum(v["bas"] for v in toplam.values()),
    "il_sayisi": len(toplam)}
(pathlib.Path(__file__).parent / "hak_edis_2027.json").write_text(
    json.dumps(sonuc, ensure_ascii=False, indent=2), encoding="utf-8")
t = sonuc["iki_liste_asil_toplam"]
print(f"\n  iki liste asil: {t['isletme']:,} işletme · {t['bas']:,} baş · {t['il_sayisi']} il")
print("  ilk on il (asil baş):")
for r in sonuc["iki_liste_asil_il"][:10]:
    print(f"     {r['il']:<16} {r['bas']:>8,} baş  {r['isletme']:>5,} işletme")
