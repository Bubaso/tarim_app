#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""magaza.json — ESK'nin satış mağazaları ve ürünlerinin satıldığı ortak noktalar.

KAYNAK: esk.gov.tr menüsü "Mağazalarımız" (/tr/16031) ve "Et ve Süt Kurumu
Ürünleri Market Satış Noktaları" sayfası (/tr/16030), 8 Aralık 2026 çekimi.

Mağaza sayısı MENÜDEN sayılıyor; menünün son kalemi bir mağaza değil, ortak
satış noktalarının sayfası — o kalem sayıma girmez. Sayı bir ölçüm değil,
sitenin o günkü hâli: metne "kurumun sitesinde listelenen" diye girer.
"""
import html, json, pathlib, re, sys

KOK = pathlib.Path(__file__).parent
KD = KOK / "kaynak_dosyalari"


def oku(ad):
    return (KD / ad).read_text(encoding="utf-8", errors="replace")


hata = []
S = oku("esk_duyuru_bir_suru_olsun.html")
i = S.find('/tr/16031/Magazalarimiz')
blok = S[i:S.find("</ul>", i)]
kalem = [re.sub(r"\s+", " ", html.unescape(x)).strip() for x in re.findall(r"<span>([^<]+)</span>", blok)]
if not kalem or kalem[0] != "Mağazalarımız":
    hata.append(f"menü bloğu 'Mağazalarımız' ile açılmıyor: {kalem[:2]}")
kalem = kalem[1:]
ortak_sayfa = [k for k in kalem if "Market Satış Noktaları" in k]
magazalar = [k for k in kalem if k not in ortak_sayfa]
if len(ortak_sayfa) != 1:
    hata.append(f"ortak satış noktaları kalemi bir değil: {ortak_sayfa}")
if any("Mağaza" not in m for m in magazalar):
    hata.append(f"mağaza olmayan kalem sayıma girdi: {[m for m in magazalar if 'Mağaza' not in m]}")

IL = ["Adana", "Ağrı", "Ankara", "Aydın", "Bingöl", "Denizli", "Diyarbakır", "Erzincan",
      "Erzurum", "Sakarya", "Sivas", "Van", "Yozgat"]
il_of = {}
for m in magazalar:
    il = [x for x in IL if m.startswith(x)]
    if len(il) != 1:
        hata.append(f"mağazanın ili okunamadı: {m}")
        continue
    il_of[m] = il[0]

M = oku("esk_market_satis_noktalari.html")
govde = M[M.find('class="gri-kutu"'):]
ORTAK = {
    "Türk Tarım A.Ş. Satış Noktaları": "turktarim.com.tr",
    "Tarım Kredi Kooperatif Market Satış Noktaları": "tkkoop.com.tr",
    "Türk Şeker A.Ş. Satış Noktaları": "maps.app.goo.gl",
}
for ad, adres in ORTAK.items():
    if ad not in re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", govde)):
        hata.append(f"ortak satış noktası sayfada yok: {ad}")
    if adres not in govde:
        hata.append(f"ortak satış noktasının bağlantısı sayfada yok: {adres}")

if hata:
    print("✗ magaza_ayikla durdu:")
    for h in hata:
        print("   ·", h)
    sys.exit(1)

d = {
    "_kaynak": "esk.gov.tr — Mağazalarımız menüsü (/tr/16031) ve Market Satış Noktaları sayfası (/tr/16030)",
    "_cekim": "2026-12-08",
    "magaza_sayisi": len(magazalar),
    "magaza_il_sayisi": len(set(il_of.values())),
    "magazalar": [{"ad": m, "il": il_of[m]} for m in magazalar],
    "ortak_satis_noktalari": list(ORTAK),
    "_notu": "Sayı sitenin 8 Aralık 2026 hâli. Ortak noktalar ESK'nin kendi sayfasında sayılan üç zincir; "
             "nokta sayıları ortakların sitelerinde, burada değil.",
}
(KOK / "magaza.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"✓ magaza.json — {d['magaza_sayisi']} satış mağazası, {d['magaza_il_sayisi']} il; "
      f"ortak: {', '.join(d['ortak_satis_noktalari'])}")
