#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""BUGÜN ON DÖRT İŞYERİ — ESK 2025 Faaliyet Raporu, Tablo 2 (s. 9).

Tablo üç parçalı: on üç et kombinası/işletmesi (kesim ve depo kapasitesi),
Yozgat'ın süt işleme satırı ve Erzincan Tavuk Kombinası (kanatlı kesim).
On üç + bir = on dört işyeri; Yozgat Et ve Süt Kombinası tek işyeri
(20.08.2024 birleşmesi, README).

Sakarya satırı tire taşıyor: "Makamın 26.12.2025 tarihli Olurları gereği,
Sakarya Et Kombinasının faaliyetlerine deprem riski nedeniyle ara
verilmiştir." İşyeri sayısında DURUYOR, kapasite toplamına GİRMİYOR.
"""
import json, pathlib, re, sys

KOK = pathlib.Path(__file__).parent
M = (KOK / "kaynak_dosyalari" / "esk_faaliyet_2025.txt").read_text(encoding="utf-8")
i = M.find("Tablo 2: Kombinalar ve Kapasiteleri", 20000)
b = M[i:M.find("4. TEKNOLOJİ VE BİLİŞİM", i)]
t = M[i:M.find("Erzincan Tavuk Kombinası", i) + 200]


def n(s):
    return None if s == "-" else int(s.replace(".", ""))


et = []
for ad, bb, kb, depo in re.findall(r"^\*?([A-ZÇĞİÖŞÜ][a-zçğıöşü]+(?: Et ve Süt)? Et (?:Kombinası|İşletmesi)|"
                                   r"Yozgat Et ve Süt Kombinası)\s+(\d+|-)\s+([\d.]+|-)\s+([\d.]+|-)\s*$", b, flags=re.M):
    et.append({"ad": ad, "buyukbas_kesim_gun_bas": n(bb), "kucukbas_kesim_gun_bas": n(kb), "depo_ton": n(depo)})
tavuk = re.search(r"Erzincan Tavuk Kombinası ([\d.]+) ([\d.]+)", t)
sut = re.search(r"Yozgat Et ve Süt Kombinası (\d+) (\d+)\s*\n", b[b.find("Fiili Çiğ Süt"):])
ara = "Makamın 26.12.2025 tarihli Olurları gereği, Sakarya Et Kombinasının faaliyetlerine deprem riski nedeniyle ara verilmiştir."

# ── AÇILIŞ YILLARI — "Fiziki Yapıya İlişkin Bilgiler" tablosu ─────────
# Aynı tablo 2018 ve 2020-2025 raporlarında var. Dipnotun anlamı 2024
# raporunda yazılı: "*Yeni Kombina **Kombinaya Süt İşletmesi eklendi".
# BİR YIL ANCAK BÜTÜN RAPORLAR AYNI ŞEYİ SÖYLÜYORSA KESİNDİR. Denizli
# 2018'de 2013, sonra 2014; Trabzon 2024'te 2022, 2025'te 2023 — ikisi
# şerh olarak kalır, metne yıl girmez.
KOMBINA = ["Adana", "Ağrı", "Sincan", "Bingöl", "Denizli", "Diyarbakır", "Erzincan",
           "Erzurum", "Sakarya", "Sivas", "Van", "Yozgat", "Trabzon"]
ACILIS = re.compile(r"\b(" + "|".join(KOMBINA) + r")\b[^0-9]{0,60}?((?:19|20)\d{2})"
                    r"(?:\s*/\s*((?:19|20)\d{2})\*)?(?:\s+((?:19|20)\d{2})\**)?")
acilis_rapor, dipnot = {}, None
for yil in ("2018", "2020", "2021", "2022", "2023", "2024", "2025"):
    R = re.sub(r"\s+", " ", (KOK / "kaynak_dosyalari" / f"esk_faaliyet_{yil}.txt").read_text(encoding="utf-8"))
    j = R.find("Açılış Yılı")
    if j < 0:
        hata_on = f"{yil} raporunda açılış tablosu yok"
        continue
    seg = R[j:R.find("Yenimahalle", j)] if "Yenimahalle" in R[j:j + 4000] else R[j:j + 2600]
    # pypdf TUZAĞI: 2018 metni "Y ozgat", "T rabzon" diye bölüyor. Bölünen ad
    # eşleşmezse çapraz sınama o kombinayı SESSİZCE atlıyordu (Yozgat atlandı).
    seg = re.sub(r"\b([A-ZÇĞİÖŞÜ]) (?=[a-zçğıöşü]{3,})", r"\1", seg)
    satir = {}
    for m in ACILIS.finditer(seg):
        satir.setdefault(m.group(1), {"ilk": int(m.group(2)),
                                      "yeni_kombina": int(m.group(3)) if m.group(3) else None,
                                      "sut_eklendi": int(m.group(4)) if m.group(4) else None})
    acilis_rapor[yil] = satir
    if yil == "2024":
        dm = re.search(r"\*Yeni Kombina \*\*Kombinaya Süt İşletmesi eklendi", R)
        dipnot = dm.group(0) if dm else None

# 2018 TABLOSU BAŞKA ŞEMADA VE HAKEM OLAMAZ. Sütunu tek yılla dolduruyor ve
# on iki kombinanın üçünde hiçbir kaynakla örtüşmeyen yıl veriyor: Erzurum'a
# 1953 yerine 2017, Van'a 1980/2020 yerine 2018, Yozgat'a 2011 yerine 2017,
# Denizli'ye 2014 yerine 2013. İlk denemede veto hakkı verilmişti ve dört
# kombinayı yanlış şerhe düşürdü. Ölçü aynı şemayı ve dipnotu taşıyan
# 2020-2025 tabloları; 2018'in değerleri ayrıca kayıtta duruyor.
acilis, acilis_serh = {}, {}
for k in KOMBINA:
    gor = {y: r[k] for y, r in acilis_rapor.items() if k in r and y != "2018"}
    ilkler = {v["ilk"] for v in gor.values()}
    yeniler = {v["yeni_kombina"] for v in gor.values() if v["yeni_kombina"]}
    if len(ilkler) == 1 and len(yeniler) <= 1:
        acilis[k] = {"ilk": ilkler.pop(), "yeni_kombina": (yeniler.pop() if yeniler else None)}
    else:
        acilis_serh[k] = {y: (f'{r["ilk"]}/{r["yeni_kombina"]}' if r["yeni_kombina"] else r["ilk"])
                          for y, r in gor.items()}
acilis_2018 = {k: v["ilk"] for k, v in acilis_rapor.get("2018", {}).items()}
# Yozgat'ın süt işletmesi yılı yalnız 2022 sonrası raporlarda var.
yoz_sut = {r["Yozgat"]["sut_eklendi"] for y, r in acilis_rapor.items() if "Yozgat" in r and r["Yozgat"]["sut_eklendi"]}

hata = []
for y, r in acilis_rapor.items():
    eksik = [k for k in KOMBINA if k not in r and not (k == "Trabzon" and y < "2024")]
    if eksik:
        hata.append(f"{y} açılış tablosunda okunmayan kombina: {eksik}")
if not dipnot:
    hata.append("2024 raporunda açılış tablosunun dipnotu bulunamadı")
if set(acilis_serh) != {"Trabzon"}:
    hata.append(f"açılış yılı şerhleri beklenenden farklı: {sorted(acilis_serh)} — README'yi güncelle")
if acilis.get("Erzurum") != {"ilk": 1953, "yeni_kombina": 2017}:
    hata.append(f"Erzurum açılışı okunamadı: {acilis.get('Erzurum')}")
if yoz_sut != {2022}:
    hata.append(f"Yozgat süt işletmesi yılı okunamadı: {yoz_sut}")
if len(et) != 13:
    hata.append(f"et kombinası satırı 13 değil: {len(et)} — {[e['ad'] for e in et]}")
if not tavuk:
    hata.append("Erzincan Tavuk Kombinası satırı yok")
if not sut:
    hata.append("Yozgat süt işleme satırı yok")
if ara not in re.sub(r"\s+", " ", b):
    hata.append("Sakarya ara verme notu bulunamadı")
if hata:
    print("✗ isyeri_ayikla durdu:")
    for h in hata:
        print("   ·", h)
    sys.exit(1)

kesim_toplam = sum(e["buyukbas_kesim_gun_bas"] or 0 for e in et)
d = {
    "_kaynak": "ESK 2025 Yılı Faaliyet Raporu, Tablo 2: Kombinalar ve Kapasiteleri (s. 9)",
    "_cekim": "2026-12-08",
    "isyeri_sayisi": len(et) + 1,
    "et_kombinalari": et,
    "erzincan_tavuk": {"kanatli_kesim_saat_adet": n(tavuk.group(1)), "depo_ton": n(tavuk.group(2))},
    "yozgat_sut": {"cig_sut_isleme_ton": int(sut.group(1)), "depo_ton": int(sut.group(2))},
    "sakarya_ara": {"tarih": "2025-12-26", "_cumle": ara},
    "acilis_yili": acilis,
    "yozgat_sut_isletmesi_eklendi": 2022,
    "_acilis_dipnot": dipnot,
    "_acilis_serh": acilis_serh,
    "_acilis_2018_eski_sema": acilis_2018,
    "_acilis_notu": "Fiziki Yapı tablosu, 2020-2025 raporları (aynı şema, aynı dipnot). Altı raporun aynı "
                    "yılı verdiği kombinalar acilis_yili'nda; ayrışan Trabzon _acilis_serh'te, metne yıl girmez. "
                    "2018 tablosu başka şemada (kayıtta, hakem değil).",
    "buyukbas_kesim_toplam_gun_bas": kesim_toplam,
    "_kesim_toplam_notu": "Raporun basılı bir toplamı yok; tablo satırlarının toplamı. İstanbul Et "
                          "İşletmesi ve Sakarya tire taşıyor, toplama girmiyor.",
}
(KOK / "isyeri.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"✓ isyeri.json — {d['isyeri_sayisi']} işyeri · büyükbaş kesim toplamı {kesim_toplam:,} baş/gün")
for e in et:
    print(f"   {e['ad']:<28} {str(e['buyukbas_kesim_gun_bas']):>4}  {str(e['depo_ton']):>6}")
