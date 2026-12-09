#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""KESİMHANEDEN TEZGÂHA — ESK 2025'te ne sattı, kime sattı.

Kaynak: ESK 2025 Yılı Faaliyet Raporu (esk_faaliyet_2025.txt, pdf_metin.py),
Tablo 37 (genel satış), Tablo 39 (kurumlar itibariyle satış), Tablo 40
(canlı hayvan satışı), Tablo 41 (yan ürün), yağsız süt tozu satışı ve
Tablo 43 (süt ürünleri).

OKUMA TUZAĞI (README'de de yazılı): rapordaki "%49,50 … ORDU" pastası
ŞARKÜTERİ grafiğine ait. Bütün et satışında ordunun (MSB + Jandarma) payı
14,3 milyon kg / 97,6 milyon kg; en büyük müşteri SERBEST MÜŞTERİ (71,5
milyon kg). Bu betik toplamları satırlardan yeniden hesaplayıp raporun
kendi toplam satırıyla karşılaştırıyor.
"""
import json, pathlib, re, sys

KOK = pathlib.Path(__file__).parent
M = (KOK / "kaynak_dosyalari" / "esk_faaliyet_2025.txt").read_text(encoding="utf-8")
hata = []


def kg(s):
    return int(s.replace(".", ""))


def blok(bas, son):
    i = M.find(bas, 20000)           # içindekiler listesini atla
    j = M.find(son, i + 1)
    if i < 0 or j < 0:
        sys.exit(f"✗ blok bulunamadı: {bas!r} → {son!r}")
    return M[i:j]


# ── Tablo 37 · genel satış ────────────────────────────────────────────
b37 = blok("Tablo 37: 2025 Yılı Genel Satış Miktarları", "Grafik 2:")
genel = {ad.strip(): kg(m) for ad, m in re.findall(
    r"^(Büyükbaş Gövde Sığır Eti|Büyükbaş Parça Sığır Eti|Küçükbaş \(Gövde \+ Parça\)|"
    r"Beyaz Et \(Gövde \+ Parça\)|Şarküteri|Toplam) ([\d.]+)\s*$", b37, flags=re.M)}
if len(genel) != 6:
    hata.append(f"Tablo 37: 6 satır bekleniyordu, {len(genel)}")
elif sum(v for k, v in genel.items() if k != "Toplam") != genel["Toplam"]:
    hata.append("Tablo 37: satırlar toplamı tutmuyor")

# ── Tablo 39 · kurumlar itibariyle satış ──────────────────────────────
b39 = blok("Tablo 39: Kurumlar İtibariyle Satışlar", "*Şarküteri satışlarına")
SUTUN = ["msb", "jandarma", "kamu", "serbest_musteri", "magaza", "toplam"]
TOLERANS_KG = 2
musteri = {}
for ad, *say in re.findall(r"^(Gövde Sığır|Parça Sığır|Küçükbaş|Beyaz Et|Şarküteri|Toplam\*)\s+"
                           r"([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+)\s*$", b39, flags=re.M):
    musteri[ad.rstrip("*")] = dict(zip(SUTUN, map(kg, say)))
if len(musteri) != 6:
    hata.append(f"Tablo 39: 6 satır bekleniyordu, {len(musteri)}")
else:
    # KAYNAK YUVARLAMASI: raporun kendi tablosu 1–2 kg kayıyor (şarküteri
    # satırı 4.396.142'ye toplanıyor, rapor 4.396.141 yazıyor; genel toplam
    # 97.611.067'ye toplanıyor, rapor 97.611.065). Kilogram altı ondalıklar
    # basılırken atılmış. Tolerans 2 kg — daha büyük fark hata.
    for ad, r in musteri.items():
        if abs(sum(r[k] for k in SUTUN[:-1]) - r["toplam"]) > TOLERANS_KG:
            hata.append(f"Tablo 39 '{ad}': sütunlar toplamı tutmuyor")
    for k in SUTUN:
        if abs(sum(musteri[a][k] for a in musteri if a != "Toplam") - musteri["Toplam"][k]) > TOLERANS_KG:
            hata.append(f"Tablo 39 sütun '{k}': satırlar toplamı tutmuyor")
    if musteri["Toplam"]["toplam"] != genel.get("Toplam"):
        hata.append("Tablo 39 toplamı Tablo 37 toplamına eşit değil")

# ── Tablo 40 · canlı hayvan satışı ────────────────────────────────────
b40 = blok("Tablo 40: 2025 Yılı Canlı Hayvan Satış Adetleri", "Grafik 8:")
canli = {ad.strip(): kg(m) for ad, m in re.findall(
    r"^(Besilik|Damızlık|Kasaplık Hayvanlardan Elde Edilen Ürün|Toplam)\s+([\d.]+)\s*$", b40, flags=re.M)}
if len(canli) != 4 or sum(v for k, v in canli.items() if k != "Toplam") != canli.get("Toplam"):
    hata.append(f"Tablo 40 okunamadı ya da toplam tutmuyor: {canli}")

# ── Tablo 41 · yan ürün ───────────────────────────────────────────────
b41 = blok("Tablo 41: 2025 Yılı Yan Ürünler Satış Miktarları", "Grafik 9:")
yan = {ad.strip(): kg(m) for ad, m in re.findall(
    r"^(Büyükbaş|Kanatlı|Küçükbaş|Toplam)\s+([\d.]+)\s*$", b41, flags=re.M)}
if len(yan) != 4 or sum(v for k, v in yan.items() if k != "Toplam") != yan.get("Toplam"):
    hata.append(f"Tablo 41 okunamadı ya da toplam tutmuyor: {yan}")

# ── Yağsız süt tozu satışı ve süt ürünleri ────────────────────────────
smp_cumle = re.search(r"yağsız süt tozu satışı için (\d+) defa e\s*-\s*ihale yapılmış olup toplam\s+"
                      r"([\d.]+) ton yağsız süt tozu\s*nun ihraç koşullu", M)
smp_kalan = re.search(r"satışı gerçekleştirilmeyen ([\d.]+) ton yağsız süt tozu", M)
smp_kombina = {ad: kg(m) for ad, m in re.findall(
    r"^(Denizli|Sincan|Sakarya) Et Kombinası Müdürlüğü Yağsız Süt Tozu ([\d.]+)\s*$", M, flags=re.M)}
smp_toplam = re.search(r"^Toplam\s+([\d.]+)\s*$", M[M.find("Sakarya Et Kombinası Müdürlüğü Yağsız Süt Tozu"):], flags=re.M)
if not (smp_cumle and smp_kalan and len(smp_kombina) == 3 and smp_toplam):
    hata.append("yağsız süt tozu satışı okunamadı")
elif sum(smp_kombina.values()) != kg(smp_toplam.group(1)):
    hata.append("yağsız süt tozu kombina toplamı tutmuyor")

m43 = re.search(r"Süt Ürünleri Satışları\s+Cinsi Miktar \(Kg\)", M)
b43 = M[m43.start():M.find("Tablo 44: Kurumlar Bazında", m43.start())] if m43 else ""
sut_urun = {ad.strip(): kg(m) for ad, m in re.findall(
    r"^(Beyaz Peynir|Kaşar Peyniri|Tost Peyniri|Lor Peyniri|1 kg’lık Tereyağı|25 kg’lık Dondurulmuş Tereyağ|"
    r"Krema|Peynir Altı Suyu|Toplam)\s+([\d.]+)\s*$", b43, flags=re.M)}
if len(sut_urun) != 9 or sum(v for k, v in sut_urun.items() if k != "Toplam") != sut_urun.get("Toplam"):
    hata.append(f"Tablo 43 süt ürünleri okunamadı ya da toplam tutmuyor: {len(sut_urun)}")

if hata:
    print("✗ satis_ayikla durdu:")
    for h in hata:
        print("   ·", h)
    sys.exit(1)

T = musteri["Toplam"]
ordu = T["msb"] + T["jandarma"]
d = {
    "_kaynak": "ESK 2025 Yılı Faaliyet Raporu — Tablo 37, 39, 40, 41, 43 ve yağsız süt tozu satışı (s. 43–50)",
    "_cekim": "2026-12-08",
    "et_satisi_kg": genel,
    "musteri_kg": musteri,
    "musteri_toplam_ozet": {
        "serbest_musteri": T["serbest_musteri"], "ordu_msb_jandarma": ordu, "magaza": T["magaza"],
        "kamu": T["kamu"], "toplam": T["toplam"],
        "serbest_musteri_pay_yuzde": round(T["serbest_musteri"] / T["toplam"] * 100, 1),
        "ordu_pay_yuzde": round(ordu / T["toplam"] * 100, 1),
        "magaza_pay_yuzde": round(T["magaza"] / T["toplam"] * 100, 1),
        "kamu_pay_yuzde": round(T["kamu"] / T["toplam"] * 100, 1),
    },
    "_musteri_notu": "Ordu = Milli Savunma Bakanlığı + Jandarma Genel Komutanlığı (raporun kendi "
                     "grafiklerinde 'ORDU'). Serbest müşteri = gerçek ve tüzel kişiler.",
    "canli_hayvan_satisi_bas": canli,
    "yan_urun_kg": yan,
    "yagsiz_sut_tozu_satisi": {
        "e_ihale_sayisi": int(smp_cumle.group(1)),
        "ihrac_kosullu_satilan_ton": kg(smp_cumle.group(2)),
        "devreden_ton": kg(smp_kalan.group(1)),
        "kombina_kg": smp_kombina,
        "kombina_toplam_kg": kg(smp_toplam.group(1)),
    },
    "_smp_notu": "Raporun metni 20.092 ton 'satışı tamamlanmıştır' diyor; aynı sayfadaki kombina "
                 "tablosu 21.321.970 kg. İkisi farklı ölçü (ihale ile kesinleşen ↔ yıl içinde "
                 "teslim edilen) olabilir; metne yalnız birinin kendi etiketiyle girer.",
    "sut_urunu_satisi_kg": sut_urun,
}
(KOK / "satis.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
o = d["musteri_toplam_ozet"]
print("✓ satis.json")
print(f"  et ve et ürünü: {o['toplam']:,} kg — serbest müşteri %{o['serbest_musteri_pay_yuzde']} · "
      f"ordu %{o['ordu_pay_yuzde']} · mağaza %{o['magaza_pay_yuzde']} · kamu %{o['kamu_pay_yuzde']}")
print(f"  canlı hayvan: {canli}")
print(f"  yağsız süt tozu: {d['yagsiz_sut_tozu_satisi']}")
