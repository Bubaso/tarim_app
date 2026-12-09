#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""sut.json — süt kapısı ve 2025 alım programı.

KAYNAKLAR (hepsi kurumun kendi faaliyet raporu):
  2017 FR — süt tozu satışı (yurt içi / yurt dışı)
  2018 FR — müdahalenin başlangıcı (24.03.2016) ve şartı
  2022 FR — Yozgat Süt İşletmesi: yapım 2018, üretim 19.01.2022, ilk ürünler
  2025 FR — amaç cümlesi, RG 32821 tebliği, Tablo 13 (program/gerçekleşme),
            Tablo 27 (kombina bazında süt tozu, krema, tereyağı), çiğ süt alımı

Her sayı kaynak cümlesinde aranır; tablolar satır toplamıyla sınanır.
"""
import json, pathlib, re, sys

KOK = pathlib.Path(__file__).parent
KD = KOK / "kaynak_dosyalari"
hata = []


def metin(yil):
    return re.sub(r"\s+", " ", (KD / f"esk_faaliyet_{yil}.txt").read_text(encoding="utf-8"))


R = {y: metin(y) for y in ("2017", "2018", "2022", "2025")}


def dayanak(yil, parca):
    if parca not in R[yil]:
        hata.append(f"{yil} FR'de yok: {parca[:80]}")
    return parca


def sayi(s):
    return int(s.replace(".", ""))


# ── 1 · Süt tozu satışı, 2017 ────────────────────────────────────────
m17 = re.search(r"2017 YILI SÜT TOZU SATIŞLARI .*?Yurtiçi Satış ([\d.]+) [\d,]+ [\d.]+ Yurtdışı Satış ([\d.]+)", R["2017"])
if not m17:
    hata.append("2017 süt tozu satış satırı okunamadı")

# ── 2 · Başlangıç ve şart, 2018 FR ───────────────────────────────────
baslangic = {
    "amac": dayanak("2018", "Piyasadaki süt fiyatlarının Ulusal Süt Konseyi tarafından belirlenen referans fiyatın altına inmesini engellemeyi amaçlayan Et ve Süt Kurumu, tarihinde ilk defa süt arzındaki fazlalıktan dolayı fiyatları regüle etmek ve damızlık sığırların kesime sevkini engellemek için süt piyasasına müdahale alımlarını başlatmıştır."),
    "tarih": dayanak("2018", "İlk resmi müdahale alımlarını 24.03.2016 tarihinde başlatan Et ve Süt Kurumu"),
    "sart": dayanak("2018", "sütte müdahale alımlarını sözleşme kapsamında birlikler/kooperatifler aracılığı ile Ulusal Süt Konseyinin ilan ettiği referans çiğ süt fiyatını uygulamak şartıyla yağsız süt tozu alımı olarak gerçekleştirmiştir."),
}

# ── 3 · Yozgat Süt İşletmesi, 2022 FR ────────────────────────────────
yozgat = {
    "yapim": dayanak("2022", "2018 yılında yapımına başlanılan Yozgat Süt İşletme Müdürlüğünün 2022 yılı içerisinde faaliyet geçmesi ile birlikte"),
    "uretim": dayanak("2022", "19.01.2022 tarihinde Yozgat Süt İşletme Müdürlüğü süt ürünleri üretim faaliyetlerine başlamış olup, serbest ve sözleşmeli olarak çiğ süt alımları yapılmıştır."),
    "ilk_urunler": dayanak("2022", "İlk aşamada 1 kg’lık tereyağı üretimi yapılmıştır. Daha sonra sırasıyla 1 kg’lık kaşar peyniri, 500 gr’lık lor peyniri, 1 kg’lık beyaz peynir ve 2 kg’lık tost peyniri üretilmeye başlanmıştır."),
    "urunler": dayanak("2022", "İşletmede kaşar peyniri, beyaz peynir, tereyağı, lor peyniri ve pastörize krema üretimi yapılmaktadır."),
    "tedarikci_2025": dayanak("2025", "Yıl içerisinde 13 farklı tedarikçiden çiğ süt alımı yapılmıştır."),
    "alim_2025": dayanak("2025", "2025 yılında çiğ süt alım miktarında 2024 yılına göre % 3,81 artış sağlanarak toplamda 11.408.751 litre çiğ süt alınmıştır."),
}

# ── 4 · 2025: amaç, görev, Tablo 27 ──────────────────────────────────
gorev = {
    "amac_2025": dayanak("2025", "süt üreticilerimizi korumak, çiğ süt fiyatlarının Ulusal Süt Konseyi tarafından belirlenen tavsiye fiyatın altına inmesini engellemek, istikrarı sağlamak, damızlık sığırların kesime sevkini önlemek için sektörde oluşan arz fazlası sütü Ulusal Süt Konseyinin belirlediği referans fiyattan alarak süt piyasasını 2016 yılından bu yana regüle etmektedir."),
    "arz_fazlasi_2025": dayanak("2025", "2025 yılında da arz fazlası oluşan dönemde ihtiyaç olan illerde süt piyasası müdahale alımları gerçekleştirilmiştir."),
    "teblig": dayanak("2025", "Tarım ve Orman Bakanlığı tarafından 22 Şubat 2025 tarihli 32821 sayılı Resmi Gazete’de yayımlanan Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği doğrultusunda 2025 yılında süt piyasaları regülasyonu görevi Et ve Süt Kurumuna verilmiştir."),
    "kota": dayanak("2025", "Tarım ve Orman Bakanlığının talimatıyla belirlenen kota ve süreler doğrultusunda çiğ süt regülasyonu kapsamında birlik/kooperatiflerle sözleşme imzalanmış"),
}
t27 = re.search(r"Denizli ([\d.]+) ([\d.]+) ([\d.]+) Sakarya ([\d.]+) - ([\d.]+) Sincan ([\d.]+) ([\d.]+) ([\d.]+) "
                r"Genel Toplam ([\d.]+) ([\d.]+) ([\d.]+)", R["2025"])
kombina_smp = {}
if not t27:
    hata.append("2025 Tablo 27 okunamadı")
else:
    g = [sayi(x) for x in t27.groups()]
    kombina_smp = {
        "Denizli": {"yagsiz_sut_tozu_kg": g[0], "krema_kg": g[1], "tereyag_kg": g[2]},
        "Sakarya": {"yagsiz_sut_tozu_kg": g[3], "krema_kg": 0, "tereyag_kg": g[4]},
        "Sincan": {"yagsiz_sut_tozu_kg": g[5], "krema_kg": g[6], "tereyag_kg": g[7]},
    }
    top = {"yagsiz_sut_tozu_kg": g[8], "krema_kg": g[9], "tereyag_kg": g[10]}
    for alan, t in top.items():
        if sum(k[alan] for k in kombina_smp.values()) != t:
            hata.append(f"Tablo 27 {alan} satırları toplama eşit değil")

# ── 5 · 2025 Tablo 13 — programlanan ve gerçekleşen alım (kg) ────────
PROG = {
    "Gövde Büyükbaş": "govde_buyukbas", "Gövde Küçükbaş": "govde_kucukbas", "Gövde Tavuk": "govde_tavuk",
    "Gövde Büyükbaş İthal (Mezbuh Alım)": "ithal_mezbuh", "İthal Canlı Sığır (Besilik)": "ithal_canli_besilik",
    "Çiğ Süt": "cig_sut", "Süt Tozu (Regülasyon)": "sut_tozu", "Krema (Regülasyon)": "krema",
}
# İÇİNDEKİLER TUZAĞI: "Tablo 13: Programlanan Alımlar" önce içindekiler
# listesinde geçiyor. Gövdedeki tablo başlığın devamıyla bulunur.
_b = R["2025"].find("Tablo 13: Programlanan Alımlar 2025 Yılı Hayvan Alım Faaliyetleri")
blok = R["2025"][_b:R["2025"].find("Tablo 14: Programlanan Üretimler 2025", _b)] if _b > 0 else ""
program = {}
for ad, anahtar in PROG.items():
    m = re.search(re.escape(ad) + r" ([\d.]+) ([\d.]+)", blok)
    if not m:
        hata.append(f"Tablo 13 satırı yok: {ad}")
        continue
    program[anahtar] = {"program_kg": sayi(m.group(1)), "gerceklesme_kg": sayi(m.group(2))}
if program.get("sut_tozu", {}).get("gerceklesme_kg") != (top["yagsiz_sut_tozu_kg"] if t27 else None):
    hata.append("Tablo 13 süt tozu gerçekleşmesi Tablo 27 toplamıyla tutmuyor")
if program.get("cig_sut", {}).get("gerceklesme_kg") != 11_408_751:
    hata.append("Tablo 13 çiğ süt gerçekleşmesi metindeki 11.408.751 ile tutmuyor")

if hata:
    print("✗ sut_ayikla durdu:")
    for h in hata:
        print("   ·", h)
    sys.exit(1)

from decimal import Decimal, ROUND_HALF_UP


def oran(a, b, bas=1):
    return float((Decimal(a) * 100 / Decimal(b)).quantize(Decimal(1).scaleb(-bas), ROUND_HALF_UP))


for v in program.values():
    v["gerceklesme_yuzde"] = oran(v["gerceklesme_kg"], v["program_kg"])
d = {
    "_kaynak": "ESK faaliyet raporları 2017, 2018, 2022, 2025",
    "_cekim": "2026-12-08",
    "mudahale_baslangic": "2016-03-24",
    "sut_tozu_satisi_2017_kg": {"yurt_ici": sayi(m17.group(1)), "yurt_disi": sayi(m17.group(2))},
    "sut_regulasyonu_2025_kombina": kombina_smp,
    "sut_regulasyonu_2025_toplam": top,
    "alim_programi_2025": program,
    "sut_tozu_program_kati_2025": float((Decimal(program["sut_tozu"]["gerceklesme_kg"])
                                         / Decimal(program["sut_tozu"]["program_kg"])).quantize(Decimal("0.1"), ROUND_HALF_UP)),
    "yozgat": {"yapim_baslangic_yil": 2018, "uretim_baslangic": "2022-01-19", "tedarikci_2025": 13,
               "cig_sut_2025_litre": 11_408_751, "cig_sut_artis_2025_yuzde": 3.81,
               "ilk_urun": "1 kg'lık tereyağı"},
    "teblig_2025": {"rg_tarih": "2025-02-22", "rg_sayi": 32821,
                    "ad": "Çiğ Süt Desteği ve Süt Piyasasının Düzenlenmesi Uygulama Tebliği"},
    "_dayanak": {"baslangic": baslangic, "yozgat": yozgat, "gorev": gorev},
}
(KOK / "sut.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print("✓ sut.json")
print(f"  2025 süt tozu: {top['yagsiz_sut_tozu_kg']:,} kg · program {program['sut_tozu']['program_kg']:,} → "
      f"{d['sut_tozu_program_kati_2025']} kat")
for k, v in program.items():
    print(f"   {k:<22} program {v['program_kg']:>12,}  gerçekleşme {v['gerceklesme_kg']:>12,}  %{v['gerceklesme_yuzde']}")
