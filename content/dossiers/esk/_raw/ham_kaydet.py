#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ESK'nin ikili ham kaynaklarını _ortak/ham_kaynaklar.json'a işler.

PDF, ZIP, DOCX ve fotoğraflar .gitignore ile depodan dışarıda (bkz.
.gitignore §"Dosya ham kaynakları"). Diskte duruyorlar; kaydı ortak dosya
tutuyor. Her kalem yolu, boyutu, sha256'sı ve bulunabildiği adresle yazılıyor
ki bir yıl sonra dosyanın aynı dosya olduğu sınanabilsin. Türkşeker'in
ham_kaydet.py'sinden uyarlandı (8 Aralık 2026).

ADRES NEREDEN:
- ham_kayit.json — istatistik ajanının indirdiği dosyalar, indirme adresiyle.
- ADRESLER — öteki ajanların indirdikleri. Adresleri kaydedilmemiş; ad ve yıl
  erisim_haritasi.py'deki kalemle birebir tutanlara o adres, tutmayan faaliyet
  ve sektör raporlarına dosyanın bulunduğu liste sayfası yazıldı. Eşleştirme
  ADLA yapıldı, sha256 ile değil: adres dosyanın indirildiği adres olmayabilir,
  sınamak için dosyayı o sayfadan yeniden indirip sha256'yı karşılaştır.
  Bulunduğu yer bilinmeyen kalemin adresi boş (null) bırakıldı, uydurulmadı.

KAYDA GİRMEYEN: _raw/galeri_ham/ (galeri_tara.py'nin 400 karelik aday
havuzu). Dosyaya giren kareler _raw/gorseller/'de ve burada kayıtlı; havuzun
her karesinin adresi depodaki gorsel_envanteri.json'da.
"""
import hashlib, json, pathlib

KOK = pathlib.Path(__file__).resolve().parents[4]          # ~/Developer/tarim_app (_raw→esk→dossiers→content→kök)
RAW = pathlib.Path(__file__).parent
KAYIT = KOK / "content" / "dossiers" / "_ortak" / "ham_kaynaklar.json"
IKILI = {".pdf", ".zip", ".docx", ".doc", ".xlsx", ".xls", ".csv"}

ESK = ("Et ve Süt Kurumu", "Kamu kurumu yayını")
MEVZUAT = ("Mevzuat Bilgi Sistemi", "Mevzuat")
HAYGEM = ("T.C. Tarım ve Orman Bakanlığı — Hayvancılık Genel Müdürlüğü", "Kamu kurumu yayını")
FAALIYET = "https://www.esk.gov.tr/tr/10256/Faaliyet-Raporlari"
SEKTOR = "https://www.esk.gov.tr/tr/10255/Sektor-Degerlendirme-Raporlari"

# Dosya → (adres, (atıf, lisans)). Birebir adresler erisim_haritasi.py'den.
ADRESLER = {
    "esk_faaliyet_2025.pdf": ("https://www.esk.gov.tr/upload/Node/10256/files/2025_Yili_Faaliyet_Raporu+2.pdf", ESK),
    "esk_faaliyet_2009.pdf": ("https://www.esk.gov.tr/upload/Node/16534/files/2009_Yili_Faaliyet_Raporu.pdf", ESK),
    "esk_sektor_2023.pdf": ("https://www.esk.gov.tr/upload/Node/10255/files/ESK_2023_Yili_Sektor_Raporu_.pdf", ESK),
    "esk_stratejik_plan_2024_2028.pdf": ("https://www.esk.gov.tr/upload/Node/12352/files/Et_ve_Su_t_Kurumu_Stratejik_Plani_Guncellenmis_versiyon_.pdf", ESK),
    "ana_statu_7.5.20070.pdf": ("https://www.mevzuat.gov.tr/MevzuatMetin/yonetmelik/7.5.20070.pdf", MEVZUAT),
    "mevzuat_3780_milli_korunma.pdf": ("https://www.mevzuat.gov.tr/MevzuatMetin/1.3.3780.pdf", MEVZUAT),
}
for yil in range(2010, 2025):
    ADRESLER.setdefault(f"esk_faaliyet_{yil}.pdf", (FAALIYET, ESK))
for yil in range(2013, 2023):
    ADRESLER.setdefault(f"esk_sektor_{yil}.pdf", (SEKTOR, ESK))
for ad in ("esk_besilik_Dilekce_Ornegi.pdf", "esk_besilik_Taahhutname_Ornegi.pdf",
           "esk_besilik_davet_2027_9.pdf"):
    ADRESLER[ad] = (None, ESK)
for ad in ("haygem_2027_besilik_talimat.pdf", "haygem_2027_yayim_200_alti.pdf",
           "haygem_2027_yayim_200_ustu.pdf", "haygem_bir_suru_olsun_talimat.docx"):
    ADRESLER[ad] = (None, HAYGEM)

# ham_kayit.json'daki kalemlerin atfı alan adından; tanınmayan alan adı durur.
ALAN_ADI = {
    "www.resmigazete.gov.tr": ("T.C. Resmî Gazete", "Mevzuat"),
    "eur-lex.europa.eu": ("Avrupa Birliği — EUR-Lex", "Avrupa Birliği resmî yayını"),
    "commission.europa.eu": ("Avrupa Komisyonu", "Avrupa Birliği resmî yayını"),
    "poland.representation.ec.europa.eu": ("Avrupa Komisyonu — Polonya Temsilciliği", "Avrupa Birliği resmî yayını"),
    "arastirma.tarimorman.gov.tr": ("TEPGE (Tarımsal Ekonomi ve Politika Geliştirme Enstitüsü)", "Kamu kurumu yayını"),
    "www.tarimorman.gov.tr": ("T.C. Tarım ve Orman Bakanlığı", "Kamu kurumu yayını"),
    "ulusalsutkonseyi.org.tr": ("Ulusal Süt Konseyi", "Kurumun kendi yayını"),
    "apps.fas.usda.gov": ("USDA Foreign Agricultural Service", "Kamu malı (ABD federal kurumu)"),
    "www.esk.gov.tr": ESK,
}

def kayit_yaz(d, disk, adres, atif, lisans, lisans_adresi, eklenen, atlanan):
    yol = str(disk.relative_to(KOK))
    ham = disk.read_bytes()
    kayit = {"yol": yol, "bayt": len(ham),
             "sha256": hashlib.sha256(ham).hexdigest(),
             "kaynak": {"adres": adres, "atif": atif, "lisans": lisans,
                        "lisans_adresi": lisans_adresi}}
    # ÜZERİNE YAZILIYOR, ATLANMIYOR (Türkşeker'de öğrenildi): yanlış kayıt
    # "zaten var" diye atlanırsa düzeltme bir daha giremez.
    eski = next((x for x in d["dosyalar"] if x["yol"] == yol), None)
    if eski is None:
        d["dosyalar"].append(kayit)
        eklenen.append((disk.name, len(ham), adres, "yeni"))
    elif eski != kayit:
        d["dosyalar"][d["dosyalar"].index(eski)] = kayit
        eklenen.append((disk.name, len(ham), adres, "güncellendi"))
    else:
        atlanan.append(f"{disk.name} — kayıt zaten doğru")

d = json.loads(KAYIT.read_text(encoding="utf-8"))
eklenen, atlanan = [], []

# ── Kaynak dosyaları ────────────────────────────────────────────────
hk = {x["yol"]: x for x in json.loads((RAW / "ham_kayit.json").read_text(encoding="utf-8"))["dosyalar"]}
ikili = sorted(p for p in (RAW / "kaynak_dosyalari").rglob("*")
               if p.is_file() and p.suffix.lower() in IKILI)
tanimsiz = []
for disk in ikili:
    goreli = str(disk.relative_to(RAW))
    if goreli in hk:
        adres = hk[goreli]["adres"]
        alan = adres.split("/")[2]
        if alan not in ALAN_ADI:
            tanimsiz.append(f"{goreli} — alan adı tanınmıyor: {alan}")
            continue
        atif, lisans = ALAN_ADI[alan]
    elif disk.name in ADRESLER:
        adres, (atif, lisans) = ADRESLER[disk.name]
    else:
        tanimsiz.append(f"{goreli} — ne ham_kayit.json'da ne ADRESLER'de")
        continue
    kayit_yaz(d, disk, adres, atif, lisans, None, eklenen, atlanan)
if tanimsiz:
    raise SystemExit("DURDU — kaynağı tanımlanmamış ikili dosya var, kayıt yazılmadı:\n  "
                     + "\n  ".join(tanimsiz))

# ── Görseller ───────────────────────────────────────────────────────
# Künye alanları galeri_tara.py envanterinden betikle yazıldı (kunye.json,
# galeri_kunye.json); burada yalnız okunuyor.
for ku, alan in ((RAW / "gorseller" / "kunye.json", "gorseller"),
                 (RAW / "gorseller" / "galeri_kunye.json", "kareler")):
    for g in json.loads(ku.read_text(encoding="utf-8"))[alan].values():
        disk = RAW / "gorseller" / g["dosya"]
        if not disk.exists():
            raise SystemExit(f"DURDU — künyedeki görsel diskte yok: {g['dosya']}")
        kayit_yaz(d, disk, g["sayfa"], g["atif"], g["lisans"],
                  g.get("lisans_adresi") or None, eklenen, atlanan)

d["dosyalar"].sort(key=lambda x: x["yol"])
d["dosya_sayisi"] = len(d["dosyalar"])
d["toplam_bayt"] = sum(x["bayt"] for x in d["dosyalar"])
# Alanların anlamı Türkşeker betiğindeki gibi: biri kaynak NESNESİ olmayanı,
# öteki nesnesi olup adresi boş olanı sayıyor.
d["kaynak_adresi_olmayan"] = sum(1 for x in d["dosyalar"] if not x.get("kaynak"))
d["kaynak_nesnesi_var_adresi_yok"] = sum(
    1 for x in d["dosyalar"] if x.get("kaynak") and not x["kaynak"].get("adres"))
d["_tarih"] = "2026-12-08"
# GİRİNTİ 1 BOŞLUK: dosya böyle yazılmış, başka girinti binlerce satır fark üretir.
KAYIT.write_text(json.dumps(d, ensure_ascii=False, indent=1), encoding="utf-8")

yeni = sum(1 for e in eklenen if e[3] == "yeni")
adressiz = sum(1 for e in eklenen if not e[2])
print(f"  {yeni} yeni · {len(eklenen) - yeni} güncellendi · {len(atlanan)} zaten doğru"
      f" · {adressiz} kalemin adresi boş")
print(f"  ESK: {len(ikili)} kaynak dosyası + {len(eklenen) + len(atlanan) - len(ikili)} görsel")
print(f"  kayıt: {d['dosya_sayisi']} dosya · {d['toplam_bayt']/1e9:.2f} GB"
      f" · kaynaksız {d['kaynak_adresi_olmayan']}"
      f" · kaynak var adres yok {d['kaynak_nesnesi_var_adresi_yok']}")
