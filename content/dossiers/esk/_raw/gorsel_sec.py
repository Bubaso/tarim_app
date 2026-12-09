#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Bölüm görselleri ve galeri SEÇİMİ → gorseller/ + künye dosyaları.

Kareler esk.gov.tr'den galeri_tara.py ile indirildi (galeri_ham/, envanter
gorsel_envanteri.json, aday listesi galeri_aday_onerisi.json). Bu betik AĞA
ÇIKMAZ: seçilen kareyi galeri_ham/'dan gorseller/'e bayt bayt kopyalar ve
künyeyi aday listesinden yazar. Künye alanlarının hiçbiri elle girilmedi;
elle yazılan tek şey SEÇİM (aşağıdaki iki liste) ve altyazılar
(altyazilar.json, galeri_altyazilar.json — ayrı dosyalar, ayrı gerekçe).

SEÇİM 8 Aralık 2026'da paftalarda gözle yapıldı (59 kare, 3 pafta).
ELENENLER ve sebepleri:
  · 16455 Ramazan haberi (7 kare): metin "Kaynak: (DHA)" ile bitiyor.
  · 15329 Kızılay konserve kareleri (3): dosya öneki ISCI, ESK_ değil;
    ortak Kızılay etkinliği, fotoğrafçı Kızılay tarafından olabilir.
    Ajans ya da başka kurum izi taşıyan kare ESK'ye atfedilmez.
  · 16889_DSC_0503 / DSC_0501: müşteri yüzleri seçiliyor.
  · 10413 Erzurum Yakutiye mağazası: 800 x 600, eşik altı.

Kullanım: python3 gorsel_sec.py   (kur_gorseller / kur_galeri'den ÖNCE)
"""
import hashlib, json, pathlib, shutil

RAW = pathlib.Path(__file__).parent
HAM = RAW / "galeri_ham"
HEDEF = RAW / "gorseller"
ADAY = json.loads((RAW / "galeri_aday_onerisi.json").read_text(encoding="utf-8"))
ADAYLAR = {k["kimlik"]: k for k in ADAY["kareler"] + ADAY["kucuk_ama_iyi"]}

ATIF = "Et ve Süt Kurumu"
LISANS = "Et ve Süt Kurumu — kurumun kendi yayını"

# bölüm → (dosya kimliği, aday kimliği)
BOLUM = {
    "1": ("esk_liman_gemi_2024", "galeri_ithalat_ureticilere_besilik_danalar_teslim_01"),
    "2": ("esk_diyarbakir_kombina", "galeri_kombina_diyarbakir_kombinasi_01"),
    "3": ("esk_adana_kombina", "galeri_kombina_adana_kombinasi_01"),
    "4": ("esk_sut_urunleri_balgat_2025", "galeri_sut_satis_noktalarini_artiriyor_01"),
    "5": ("esk_deprem_alim_2023", "galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_03"),
    "6": ("esk_kurban_mesaisi_2022", "galeri_kurban_kurumunda_kurban_bayrami_mesaisi_03"),
    "7": ("esk_tereyagi_2021", "galeri_sut_tereyagi_satisina_basladi_01"),
    "8": ("esk_yozgat_kombina", "galeri_kombina_yozgat_kombinasi_01"),
    "9": ("esk_mersin_liman_2017", "galeri_ithalat_ureticilere_2_ayda_185_01"),
    "10": ("esk_liman_gece_2024", "galeri_ithalat_ureticilere_besilik_danalar_teslim_04"),
    "11": ("esk_teslim_belge_2024", "galeri_teslim_ureticilere_besilik_danalar_teslim_03"),
    "12": ("esk_teslim_rampa_2024", "galeri_ithalat_ureticilere_besilik_danalar_teslim_02"),
    "13": ("esk_sivas_kombina", "galeri_kombina_sivas_kombinasi_01"),
    "14": ("esk_liman_tirlar_2024", "galeri_ithalat_ureticilere_besilik_danalar_teslim_03"),
    "15": ("esk_erzurum_kombina", "galeri_kombina_erzurum_kombinasi_01"),
    "16": ("esk_sincan_parcalama_2021", "galeri_kesimhane_yenilenen_sincan_kombinamizda_uretim_01"),
    "17": ("esk_van_kombina", "galeri_kombina_van_kombinasi_01"),
    "18": ("esk_sincan_kombina", "galeri_kombina_sincan_kombinasi_01"),
}

# Galeri: bölüm görsellerinin DIŞINDAKİ kareler, galeri akışı sırasıyla.
GALERI = [
    "galeri_ithalat_ureticilere_besilik_danalar_teslim_05",
    "galeri_teslim_ureticilere_besilik_danalar_teslim_01",
    "galeri_teslim_ureticilere_besilik_danalar_teslim_02",
    "galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_01",
    "galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_02",
    "galeri_alim_deprem_bolgelerindeki_ureticilerimizin_yanindayiz_04",
    "galeri_kurban_kurumunda_kurban_bayrami_mesaisi_01",
    "galeri_kurban_kurumunda_kurban_bayrami_mesaisi_02",
    "galeri_kesimhane_deprem_bolgesinde_calismalarini_araliksiz_01",
    "galeri_kesimhane_kurumunda_kurban_bayrami_mesaisi_01",
    "galeri_isleme_yenilenen_sincan_kombinamizda_uretim_01",
    "galeri_isleme_yenilenen_sincan_kombinamizda_uretim_02",
    "galeri_soguk_depo_deprem_bolgesinde_calismalarini_araliksiz_01",
    "galeri_sevkiyat_deprem_bolgesinde_calismalarini_araliksiz_01",
    "galeri_magaza_yeni_satis_noktalari_hizmetinizde_01",
    "galeri_magaza_yeni_satis_noktalari_hizmetinizde_02",
    "galeri_magaza_yeni_satis_noktalari_hizmetinizde_03",
    "galeri_magaza_urunleri_trabzon_tuketici_bulusuyor_01",
    "galeri_magaza_urunleri_trabzon_tuketici_bulusuyor_02",
    "galeri_magaza_izmir_satis_magazamiz_hizmete_01",
    "galeri_magaza_aydin_incirliova_satis_magazasi_01",
    "galeri_magaza_van_ipekyolu_magazasi_01",
    "galeri_magaza_diyarbakir_kayapinar_satis_magazasi_01",
    "galeri_magaza_bingol_kombinasi_mudurlugu_satis_01",
    "galeri_magaza_adana_kombinasi_mudurlugu_satis_01",
    "galeri_kombina_trabzon_kombinasi_01",
    "galeri_kombina_erzincan_tavuk_kombinasi_01",
    "galeri_kombina_istanbul_isletme_mudurlugu_01",
    "galeri_kombina_sakarya_kombinasi_01",
    "galeri_kombina_denizli_kombinasi_01",
    "galeri_kombina_bingol_kombinasi_01",
    "galeri_kombina_agri_kombinasi_01",
]


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def kopyala(aday, ad):
    k, h = HAM / aday["dosya"], HEDEF / ad
    if not k.exists():
        raise SystemExit(f"✗ galeri_ham'da yok: {aday['dosya']}")
    if not h.exists() or sha(h) != sha(k):
        shutil.copy2(k, h)
    return h.stat().st_size


def kunye(aday, ad, bayt):
    statik = aday["tarih"] is None
    return {
        "ad": aday["adres"].rsplit("/", 1)[-1],
        "nesne_adi": aday["kaynak_baslik"],
        "aciklama": (f"Kurumun '{aday['kaynak_baslik']}' sayfasındaki fotoğraf." if statik else
                     f"Kurumun '{aday['kaynak_baslik']}' başlıklı haberindeki fotoğraf."),
        "tarih": aday["tarih"],
        "atif": ATIF,
        "kredi": "esk.gov.tr — " + ("işyeri sayfası" if statik else "haber"),
        "lisans": LISANS,
        "lisans_adresi": None,
        "sayfa": aday["kaynak_sayfa"],
        "dosya": ad,
        "bayt": bayt,
        "indirilen_adres": aday["adres"],
    }


def main():
    HEDEF.mkdir(exist_ok=True)
    kullanilan = [a for _, a in BOLUM.values()] + GALERI
    tekrar = {a for a in kullanilan if kullanilan.count(a) > 1}
    if tekrar:
        raise SystemExit(f"✗ aynı kare iki kez: {sorted(tekrar)}")
    yok = [a for a in kullanilan if a not in ADAYLAR]
    if yok:
        raise SystemExit(f"✗ aday listesinde yok: {yok}")
    # Aynı fotoğraf iki adla (albüm kopyası) girmesin: içerik özeti tekil.
    ozetler = {}
    for a in kullanilan:
        o = sha(HAM / ADAYLAR[a]["dosya"])
        if o in ozetler:
            raise SystemExit(f"✗ aynı dosya iki kimlikte: {a} = {ozetler[o]}")
        ozetler[o] = a

    bolum_kunye = {}
    for b, (ad, a) in BOLUM.items():
        dosya = ad + ".jpg"
        k = kunye(ADAYLAR[a], dosya, kopyala(ADAYLAR[a], dosya))
        bolum_kunye[ad] = {"bolum": b, **k, "_aday": a}

    galeri_kunye, secim = {}, []
    for a in GALERI:
        aday = ADAYLAR[a]
        dosya = a + ".jpg"
        k = kunye(aday, dosya, kopyala(aday, dosya))
        galeri_kunye[a] = {
            "adres": aday["adres"], "asil": aday["adres"], "sayfa": aday["kaynak_sayfa"],
            "mime": "image/jpeg",
            **{x: k[x] for x in ("nesne_adi", "aciklama", "tarih", "atif", "kredi",
                                 "lisans", "lisans_adresi", "ad", "dosya", "bayt")},
            "kaynak_turu": "kurum", "obek": aday["obek"],
        }
        secim.append({"kimlik": a, "kaynak": "kurum", "dosya": aday["dosya"],
                      "obek": aday["obek"], "adres": aday["adres"], "parti": 1})

    kural = ("Künye alanları galeri_aday_onerisi.json'dan (galeri_tara.py envanteri) "
             "betikle yazıldı; elle girilmedi. Kaynak esk.gov.tr; kullanıcı kararı 8 Ara 2026.")
    (HEDEF / "kunye.json").write_text(json.dumps(
        {"_kural": kural, "_genislik": None, "gorseller": bolum_kunye},
        ensure_ascii=False, indent=1), encoding="utf-8")
    (HEDEF / "galeri_kunye.json").write_text(json.dumps(
        {"_kural": kural, "_genislik": None, "kareler": galeri_kunye},
        ensure_ascii=False, indent=1), encoding="utf-8")
    (RAW / "galeri_secim.json").write_text(json.dumps({
        "_dosya": "ESK — galeri seçimi (gorsel_sec.py yazar)",
        "_amac": "Bölüm görsellerinin dışındaki esk.gov.tr kareleri.",
        "_eleme": __doc__.split("ELENENLER ve sebepleri:")[1].split("Kullanım:")[0].strip(),
        "kareler": secim,
    }, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"  ✓ {len(bolum_kunye)} bölüm görseli · {len(galeri_kunye)} galeri karesi · "
          f"{len(ozetler)} tekil dosya")


main()
