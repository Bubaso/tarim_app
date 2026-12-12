#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""tasarim.json üreteci — Et ve Süt Kurumu, Kurum Dosyası Sayı 08.

PALET ÜRETİLMİYOR, DEVRALINIYOR. §8.4: vurgu kuruma değil KÜMEYE ait.
Et ve Süt Kurumu, TİGEM'in kurduğu dokuzuncu kümeye (Üretim) giriyor ve bunu
TİGEM'in kendi tasarım dosyası iki sayı önceden yazmış:

  "Rotasyonun 7. sırasındaki Türkşeker ve 8. sırasındaki Et ve Süt Kurumu
   da aynı kümeye girer — üçü de devletin kendi tesisinde üretim yapan KİT'i."

Renkler aynı olduğu için kontrast sayıları da aynı çıkacak. Yine de
KOPYALANMIYOR, yeniden ÖLÇÜLÜYOR: kopyalanan sayı kaynağından koptuğu an
sessizce yanlışlanabilir. dogrula_tasarim.py hepsini bir kez daha ölçüyor.
"""
import importlib.util, json, pathlib

KOK = pathlib.Path(__file__).parent.parent
ORTAK = KOK.parent / "_ortak" / "kontrast.py"

# _ortak/kontrast.py bir BETİK (içe aktarılınca ölçümlerini basıyor).
# Yalnız fonksiyonları lazım; çıktısı yutuluyor.
import io, contextlib
_spec = importlib.util.spec_from_file_location("ortak_kontrast", ORTAK)
_mod = importlib.util.module_from_spec(_spec)
with contextlib.redirect_stdout(io.StringIO()):
    _spec.loader.exec_module(_mod)
cr = _mod.cr

# ── Küme · DEVRALINDI ────────────────────────────────────────────────
KUME_AD, KAGIT_VURGU, KAPAK_VURGU = "Üretim", "#1F5626", "#4CC756"
KUME_SIRA = 9

KAGIT, YUZEY = "#E3E7E5", "#F0F2F0"
MUREKKEP, SESSIZ = "#15191A", "#575F61"
RAY, KURAL = "#C0C6C3", "#767E7C"
KZEMIN, KYUZEY, KMUREKKEP, KSESSIZ = "#131718", "#1D2325", "#F0F2F0", "#98A1A2"
APP_KREM = "#F6F1E7"
APP_YAPISAL_YESIL = "#2F4B2E"


def o(x, b=2):
    return round(x, b)


d = {
    "_dosya": "Et ve Süt Kurumu — Kurum Dosyası Sayı 08 · tasarım künyesi",
    "_amac": "Evrak görsel dilinin bu dosyadaki uygulaması. DossierTheme bu dosyadan üretilir.",
    "_kural": ("Buradaki hiçbir kontrast sayısı elle yazılmadı. Hepsi _ortak/kontrast.py'nin "
               "ölçü fonksiyonuyla ÖLÇÜLDÜ ve bu dosya _raw/kur_tasarim.py'den üretildi; "
               "dogrula_tasarim.py her sayıyı yeniden ölçüp karşılaştırıyor."),
    "_uretec": "content/dossiers/esk/_raw/kur_tasarim.py",

    "serit_kanca": {
        # Ana sayfa kartının tek rakamı. METİNDEN BİREBİR: metin_tr.md "Bu hacim
        # kurumun hesaplarında da görülüyor" paragrafı (2025 faaliyet raporu,
        # hammadde ve malzeme alımları). Yeni rakam üretilmez.
        "rakam": "%85",
        "rakam_en": "85%",
        "etiket_tr": "hammadde ve malzeme alımlarının dış alım payı, 2025",
        "etiket_en": "share of imports in raw material and supply purchases, 2025",
    },

    "tez_cumlesi": {
        "tr": ("Piyasanın iki kapısı: arz fazlasında üreticiden alan, arz açığında ithal eden kurum."),
        # METNİN TANITIM CÜMLESİYLE BİREBİR (metin_tr.md ve metin_en.md başı). İlk
        # yazım eksen seçilmeden önceydi ve kapakta metinden ayrı bir cümle çıkıyordu.
        "en": ("The market's two doors: the institution that buys from producers in a glut and imports in a shortfall."),
        "_not": ("§8.2 — tez cümlesi İDDİA KURMAZ, tanıtır. Dizinin bir kez durdurulma "
                 "sebebi iddianame tonuydu."),
    },

    "kume": {
        "ad": KUME_AD, "sira": KUME_SIRA,
        "kagit_vurgu": KAGIT_VURGU, "kapak_vurgu": KAPAK_VURGU,
        "_devralindi": ("Küme TİGEM dosyasında (Sayı 06) kuruldu; Türkşeker (Sayı 07) ve Et ve "
                        "Süt Kurumu orada ADIYLA anıldı. Yeni küme açılmadı, yeni renk üretilmedi."),
        "gerekce": ("Devletin BİZZAT ÜRETİCİ olması. ESK on dört işyerinde hayvan kesiyor, "
                    "eti parçalıyor, şarküteri ve süt ürünü üretiyor; yalnız kural koyan "
                    "düzenleyici değil, kendi tesisinde üreten KİT."),
    },

    "palet": {
        "ad": "Evrak — kağıt gövde",
        "kaynak_fikir": ("Kurumun manzarası yok; maddi karşılığı kağıttır. Bu dosyada kağıt "
                         "ayrıca konunun kendisi: kurum 1952'de bir kanun maddesiyle (3780 "
                         "sayılı Milli Korunma Kanunu, md. 6) doğdu; besicinin ithal danası "
                         "bir sözleşmeyle, kurbanlığı bir sevk raporuyla, süt üreticisinin "
                         "tozu bir birlik sözleşmesiyle kuruma geliyor."),
        "mod": "KOYU KAPAK → KAĞIT GÖVDE. Dosya sayfası sistem açık/koyu tercihini izlemez.",
        "mod_gerekcesi": "Fiziksel dosyanın kendisi: dışı mukavva kapak, içi kağıt.",
        "sayfa": {
            "zemin": {"hex": KAGIT, "rol": "Sayfa zemini — arşiv kağıdı",
                      "kontrast_app_krem": o(cr(KAGIT, APP_KREM), 3)},
            "yuzey": {"hex": YUZEY, "rol": "Kart, tablo, kayıt bloğu",
                      "kontrast_zemin": o(cr(YUZEY, KAGIT))},
            "murekkep": {"hex": MUREKKEP, "rol": "Gövde metni",
                         "kontrast_zemin": o(cr(MUREKKEP, KAGIT)),
                         "kontrast_yuzey": o(cr(MUREKKEP, YUZEY))},
            "sessiz": {"hex": SESSIZ, "rol": "Meta, kaynak satırı, altyazı",
                       "kontrast_zemin": o(cr(SESSIZ, KAGIT)),
                       "kontrast_yuzey": o(cr(SESSIZ, YUZEY))},
            "vurgu": {"hex": KAGIT_VURGU,
                      "rol": "Üretim — rakamlar, başlık vurguları, ülke serisi",
                      "kontrast_zemin": o(cr(KAGIT_VURGU, KAGIT)),
                      "kontrast_yuzey": o(cr(KAGIT_VURGU, YUZEY))},
            "ikincil": {"hex": SESSIZ,
                        "rol": "Karşılaştırmanın ikinci ölçüsü — ithal/yerli ayrımında ikinci kapı",
                        "kontrast_zemin": o(cr(SESSIZ, KAGIT)),
                        "kontrast_yuzey": o(cr(SESSIZ, YUZEY)),
                        "_not": ("Kasıtlı olarak NÖTR, TİGEM'deki kararın aynısı. Bu dosyada "
                                 "ikinci seri iki kapının öteki yüzü (yerli ↔ ithal) — "
                                 "başka bir KURUM TÜRÜ değil, aynı kurumun öbür eli. "
                                 "Başka kümenin rengi ödünç alınsaydı okur orada bir kurum "
                                 "türü arardı.")},
            "cizgi": {"hex": RAY, "rol": "Marj rayı, tablo kuralı",
                      "kontrast_zemin": o(cr(RAY, KAGIT))},
            "cizgiVurgu": {"hex": KURAL, "rol": "Bölüm ayırıcı, motif",
                           "kontrast_zemin": o(cr(KURAL, KAGIT))},
        },
        "kapak": {
            "zemin": {"hex": KZEMIN, "rol": "Kapak zemini — mukavva"},
            "yuzey": {"hex": KYUZEY, "rol": "Kapak üstü blok",
                      "kontrast_zemin": o(cr(KYUZEY, KZEMIN))},
            "murekkep": {"hex": KMUREKKEP, "rol": "Kapak başlığı",
                         "kontrast_zemin": o(cr(KMUREKKEP, KZEMIN))},
            "sessiz": {"hex": KSESSIZ, "rol": "Seri etiketi, belge satırı",
                       "kontrast_zemin": o(cr(KSESSIZ, KZEMIN))},
            "vurgu": {"hex": KAPAK_VURGU, "rol": "Üretim, kapak karşılığı",
                      "kontrast_zemin": o(cr(KAPAK_VURGU, KZEMIN))},
        },
        "serit": {
            "_amac": "Ana sayfadaki dosya şeridi sayfanın içinde yaşıyor; krem zemin.",
            "murekkep": {"hex": MUREKKEP, "kontrast_krem": o(cr(MUREKKEP, APP_KREM))},
            "vurguKoyu": {"hex": KAGIT_VURGU, "rol": "Üretim'in krem zemindeki karşılığı",
                          "kontrast_krem": o(cr(KAGIT_VURGU, APP_KREM))},
            "ikincilKoyu": {"hex": SESSIZ, "kontrast_krem": o(cr(SESSIZ, APP_KREM))},
            "_ayrisma": {
                "uygulamanin_yapisal_yesili": APP_YAPISAL_YESIL,
                "oran": o(cr(KAGIT_VURGU, APP_YAPISAL_YESIL)),
                "_not": ("Aynı risk TİGEM'de ölçülmüştü ve bu dosyada aynen duruyor: kümenin "
                         "rengi yeşil, uygulamanın yapısal yeşili #2F4B2E. Kart kendi "
                         "zemininden parlaklıkla değil, krem zemin üzerindeki konumuyla "
                         "ayrışıyor. Dizinin en dar aralığı."),
            },
        },
    },

    "motif": {
        "ad": "Cetvel çizgisi",
        "tanim": "Defter ve resmî evrak kağıdının marj rayı: solda dikey ray, aralarda ince yatay kural çizgileri.",
        "gerekce": "Kuruma göre DEĞİŞMEZ, dizi kimliğidir (§8.4). Değişen renktir.",
        "uygulama": {
            "opaklik": "%8",
            "renk": f"cizgiVurgu {KURAL} üzerine opaklık",
            "bicim": "Vektör (CustomPainter) — telif yok, ölçeklenir",
            "yerlesim": "Bölüm ayırıcılarında ve kapak altı geçiş bandında. Gövde metninin ARKASINDA kullanılmaz.",
            "aralik_notu": "Izgara aralığı 24 px'in altına inmeyecek (moiré).",
        },
    },

    "kapak": {
        "yon": "Kuruluş belgesinden kurulan tipografik kapak",
        "gerekce": ("Fotoğraf kapak yine reddedildi (§8.8). Bu dosyada ayrıca bir sebep daha "
                    "var: kurumun kuruluş karesi YOK. Wikimedia Commons'ta da Salt "
                    "Araştırma'da da Et ve Balık Kurumu'na ait tek kare bulunmuyor (ölçüldü, "
                    "8 Aralık 2026)."),
        "sinir": ("Kapak bir belgeyi ALINTILAR, TAKLİT ETMEZ. Resmî Gazete anteti, mühür, arma "
                  "veya kurum logosu yeniden üretilmez. Kapakta her zaman seri etiketi ve sayı "
                  "numarası bulunur."),
        "tipografi_katmani": {
            "ust_satir": "KURUM DOSYASI · 08 · ÜRETİM",
            "baslik": "ET VE SÜT KURUMU",
            "_baslik_notu": ("Büyük harfler ELLE yazıldı. Türkçede upper() 'i' harfini 'I' "
                             "yapıyor; dizide aynı hata iki kez yaşandı (§8.5, _Kartlar ve "
                             "yaka başlığı). Bu başlıkta i yok ama kural harf harf değil, "
                             "yöntem olarak uygulanıyor."),
            "belge_satiri": ("Et ve Balık Kurumu · 1 Ekim 1952 — "
                             "3780 sayılı Milli Korunma Kanunu, madde 6"),
            "_iki_ad_notu": ("Kurum 1952'de Et ve Balık Kurumu adıyla kuruldu; adı 27 Nisan "
                             "2013'te Et ve Süt Kurumu oldu (BKK 2013/4553, RG 28630). Kapak "
                             "bugünkü adı başlıkta, doğduğu adı belge satırında taşıyor."),
        },
    },

    "_yasak": [
        "Kurum logosu, arma, mühür, Resmî Gazete anteti — yeniden üretilmez.",
        "Kapakta fotoğraf (§8.8).",
        "Stok 'mutlu çiftçi' fotoğrafı ve dekoratif ikon seti.",
        ("Tabakta pişmiş et, mangal, kasap vitrininde süslü sunum: 'et' kelimesinin en yıpranmış "
         "stok karesi ve dosyanın anlattığı şey sofra değil, PİYASA."),
        ("Bardağa dökülen süt, süt sıçraması: 'süt' kelimesinin stok klişesi. Kurumun süt işi "
         "çiğ sütün toza, kremaya, tereyağına çevrilip piyasadan çekilmesi."),
        ("Çayırda otlayan tek inek, gün batımında sürü: 'hayvancılık' klişesi. Kurumun hayvanı "
         "kantarda, gemide, kesimhanede ve besicinin ahırında."),
        "Grafikte rengi tek ayırt edici işaret yapmak (bkz. renk_korlugu).",
    ],
}

# ── Renk körlüğü · küme ayrışması ────────────────────────────────────
# Ölçüm TİGEM'de yapıldı ve küme aynı olduğu için sonuç da aynı. Karar
# kopyalanmıyor, SEBEBİYLE birlikte taşınıyor: renk tek başına anlam
# taşımaz, bu dosyada da taşımayacak.
d["renk_korlugu"] = {
    "_olcum": "TİGEM · _raw/kontrast.py · Viénot-Mollon benzetimi + CIE76 ΔE",
    "_ayni_kume": ("Küme TİGEM ile aynı olduğu için ayrışma ölçümü de aynı; yeniden "
                   "ölçülmedi, kararı devralındı."),
    "KARAR": ("RENK TEK BAŞINA HİÇBİR YERDE ANLAM TAŞIMAZ. Üretim kümesinin kağıt vurgusu "
              "deuteranopi altında Kamu gücü'ne ΔE 3,6 mesafede; dizinin mevcut tabanı zaten "
              "2,0. Her grafikte rol BİÇİMLE de ayrışıyor (etiket, tarama, konum)."),
}

(KOK / "tasarim.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")

s = d["palet"]["sayfa"]
print(f"  küme: {KUME_AD} (#{KUME_SIRA}) · kağıt {KAGIT_VURGU} · kapak {KAPAK_VURGU}  [devralındı]")
print("\n  kağıt gövde:")
for ad in ("murekkep", "sessiz", "vurgu", "ikincil", "cizgi", "cizgiVurgu"):
    v = s[ad]
    print(f"    {ad:<11} {v['hex']}  zemin {v['kontrast_zemin']:>5}")
k = d["palet"]["kapak"]
print("\n  koyu kapak:")
for ad in ("murekkep", "sessiz", "vurgu"):
    print(f"    {ad:<11} {k[ad]['hex']}  zemin {k[ad]['kontrast_zemin']:>5}")
print(f"\n  şerit ayrışması (uygulamanın yeşili): "
      f"{d['palet']['serit']['_ayrisma']['oran']}")
