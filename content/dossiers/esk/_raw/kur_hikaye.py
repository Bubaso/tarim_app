#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""yayin.json → hikaye.slaytlar üreteci — ESK, Kurum Dosyası Sayı 08.

Türkşeker'in üretecinden devralındı. Beş rakamın beşi de data.json'dan
OKUNARAK yazılıyor. Gösterim sınırları sabit ve betik bunları sınıyor:
ust 24, baslik 60, etiket 48, rakam 12 (Mısır'da etiketler 115-147
karakterdi ve ekranda cümle ortasından kesilmişti).

KULLANICI KURALLARI (8 Kasım 2026): başlıklar VURUCU ve DOĞRUDAN — bilmece
yok, soru yok, uzun cümle yok; her slayt AYRI görsel taşır.
"""
import json, pathlib

KOK = pathlib.Path(__file__).parent.parent
D = json.loads((KOK / "data.json").read_text(encoding="utf-8"))
YOL = KOK / "yayin.json"
Y = json.loads(YOL.read_text(encoding="utf-8"))

SINIR = {"ust": 24, "ust_en": 24, "baslik": 60, "baslik_en": 60,
         "etiket": 48, "etiket_en": 48, "rakam": 12, "rakam_en": 12}
KOK_URL = "https://tarimportali.net/dosya/esk"


def tr(x, b=0):
    s = f"{x:,.{b}f}"
    return s.replace(",", "\x00").replace(".", ",").replace("\x00", ".")


def en(x, b=0):
    return f"{x:,.{b}f}"


ap25 = next(p for p in D["alim_payi"] if p["yil"] == "2025")
besilik25 = D["ithalat"]["y2025"]["besilik_bas"]
yerli19 = D["yerli_alim"]["seri_kurbanlik_haric"]["2019"]
smp25 = D["sut"]["smp_seri_milyon_kg"]["2025"]
kat25 = D["sut"]["sut_tozu_program_kati_2025"]
karkas = {k["tl_kg_kdv_haric"] for k in D["besilik"]["fiyat_aralik_2026"]["karkas"]}
assert len(karkas) == 1, "karkas geri alım fiyatı ahır grubuna göre ayrıştı; slayt 4 yeniden yazılmalı"
karkas = karkas.pop()
nsm = D["finans"]["net_satis_milyar_tl"]

slaytlar = [
    {"ust": "İKİNCİ KAPI: İTHALAT", "ust_en": "SECOND DOOR: IMPORTS",
     "baslik": f"ESK'nin alımlarının %{tr(ap25['dis_pay_yuzde'])}'i yurt dışından",
     "baslik_en": f"{en(ap25['dis_pay_yuzde'])}% of ESK's purchases come from abroad",
     "gorsel": f"{KOK_URL}/esk_liman_gemi_2024.jpg",
     "rakam": tr(besilik25), "rakam_en": en(besilik25),
     "etiket": "baş besilik sığır ithal edildi, 2025",
     "etiket_en": "head of feeder cattle imported, 2025"},

    {"ust": "BİRİNCİ KAPI: ÜRETİCİ", "ust_en": "FIRST DOOR: PRODUCERS",
     "baslik": "Fazla olunca hayvanı çiftçiden alıyor",
     "baslik_en": "In a glut it buys the farmer's animals",
     "gorsel": f"{KOK_URL}/esk_deprem_alim_2023.jpg",
     "rakam": tr(yerli19), "rakam_en": en(yerli19),
     "etiket": "baş sığır, 2019'da yurt içinden",
     "etiket_en": "cattle bought at home, 2019"},

    {"ust": "SÜT KAPISI", "ust_en": "THE MILK DOOR",
     "baslik": "Süt fazlasını toz olarak alıyor",
     "baslik_en": "It buys surplus milk as powder",
     "gorsel": f"{KOK_URL}/esk_tereyagi_2021.jpg",
     "rakam": f"{tr(smp25, 1)} milyon", "rakam_en": f"{en(smp25, 1)} million",
     "etiket": f"kg yağsız süt tozu, programın {tr(kat25, 1)} katı",
     "etiket_en": f"kg of skimmed milk powder, {en(kat25, 1)}× plan"},

    {"ust": "İKİ KAPI TEK SÖZLEŞMEDE", "ust_en": "TWO DOORS, ONE CONTRACT",
     "baslik": "Sattığı danayı besiden sonra geri alıyor",
     "baslik_en": "It buys back the calf it sold, once fattened",
     "gorsel": f"{KOK_URL}/esk_teslim_rampa_2024.jpg",
     "rakam": tr(karkas), "rakam_en": en(karkas),
     "etiket": "lira — karkas kilogramının geri alım fiyatı",
     "etiket_en": "lira — buy-back price per kg of carcass"},

    {"ust": "ÜÇ YILDA KATLANDI", "ust_en": "MULTIPLIED IN 3 YEARS",
     "baslik": f"Ciro üç yılda {tr(nsm['2022'], 2)} milyardan {tr(nsm['2025'], 1)} milyara",
     "baslik_en": f"Sales: {en(nsm['2022'], 2)}bn to {en(nsm['2025'], 1)}bn lira in three years",
     "gorsel": f"{KOK_URL}/esk_sincan_kombina.jpg",
     "rakam": f"{tr(nsm['2025'], 1)} milyar", "rakam_en": f"{en(nsm['2025'], 1)} billion",
     "etiket": "lira net satış, 2025",
     "etiket_en": "lira in net sales, 2025"},
]

hata = []
for i, s in enumerate(slaytlar, 1):
    for alan, sinir in SINIR.items():
        if len(s[alan]) > sinir:
            hata.append(f"slayt {i} · {alan} {len(s[alan])} karakter, sınır {sinir}: {s[alan]}")
        if not s[alan].strip():
            hata.append(f"slayt {i} · {alan} boş")
    for alan in ("baslik", "baslik_en"):
        if "?" in s[alan]:
            hata.append(f"slayt {i} · {alan} soru taşıyor — kullanıcı kuralı: soru yok")
gorseller = [s["gorsel"] for s in slaytlar]
if len(set(gorseller)) != len(gorseller):
    hata.append("aynı görsel iki slaytta — kullanıcı kuralı: her slayt ayrı görsel")
kunye = json.loads((KOK / "_raw" / "gorseller" / "kunye.json").read_text(encoding="utf-8"))["gorseller"]
yayin_dizini = KOK.parent.parent.parent / "web" / "dosya" / "esk"
for g in gorseller:
    ad = g.rsplit("/", 1)[-1]
    k = ad.rsplit(".", 1)[0]
    if k not in kunye:
        hata.append(f"slayt görseli künyede yok: {k}")
    if not (yayin_dizini / ad).exists():
        hata.append(f"slayt görseli yayın dizininde yok: web/dosya/esk/{ad}")
if hata:
    raise SystemExit("✗ SLAYT SINAMASI DÜŞTÜ\n  " + "\n  ".join(hata))

Y["hikaye"]["slaytlar"] = slaytlar
Y["hikaye"]["_akis"] = ("Beş kanca eksenin kendi sırası: ikinci kapı (ithalat, bugünün ağırlığı) → "
                        "birinci kapı (üreticiden alım) → süt kapısı → iki kapıyı birleştiren geri "
                        "alımlı sözleşme → kurumun bugünkü ölçeği.")
Y["hikaye"]["_kural"] = (f"Metin ELLE yazıldı, rakamlar data.json'dan OKUNDU: %{tr(ap25['dis_pay_yuzde'])} "
                         f"(2025 dış alım payı) ve {tr(besilik25)} baş besilik (2025); {tr(yerli19)} baş "
                         f"(2019 yurt içi alım); {tr(smp25, 1)} milyon kg süt tozu, programın "
                         f"{tr(kat25, 1)} katı; {tr(karkas)} lira karkas geri alım (Aralık 2026); "
                         f"{tr(nsm['2022'], 2)} → {tr(nsm['2025'], 1)} milyar lira net satış.")
Y["hikaye"].pop("_durum", None)
YOL.write_text(json.dumps(Y, ensure_ascii=False, indent=2), encoding="utf-8")

print(f"  ✓ {len(slaytlar)} slayt · sınırlar geçildi")
for i, s in enumerate(slaytlar, 1):
    print(f"    {i}. {s['ust']:<24} {s['rakam']:>12}  {s['baslik']}")
