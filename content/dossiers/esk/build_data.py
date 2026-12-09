#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ESK — Kurum Dosyası Sayı 08 · kilitli veri katmanı.

_raw/ altındaki çıkarımları tek data.json'da topluyor. Her çıkarım kendi
doğrulamasını geçti; burada ARALARINDAKİ tutarlılık sınanıyor. Bir sınama
düşerse data.json YAZILMAZ — yarım veri yayına sızmasın.

ŞERH KURALI: kaynakları birbirini tutmayan değerler data.json'a "_" ile
başlayan anahtar altında girer. dogrula_metin "_" anahtarlarını taramadığı
için metin bu değerleri izleyemez; yanlışlıkla yayına çıkamazlar.
"""
import html, json, pathlib, re
from decimal import Decimal, ROUND_HALF_UP

KOK = pathlib.Path(__file__).parent
RAW = KOK / "_raw"
KAY = RAW / "kaynak_dosyalari"


def oku(ad):
    return json.loads((RAW / ad).read_text(encoding="utf-8"))


def metin(ad):
    return re.sub(r"\s+", " ", (KAY / ad).read_text(encoding="utf-8"))


def yuvarla(x, basamak=1):
    """round() bankacı yuvarlaması yapıyor; yayın rakamı yukarı yuvarlanır."""
    q = Decimal(1).scaleb(-basamak)
    return float(Decimal(str(x)).quantize(q, rounding=ROUND_HALF_UP))


def pay(a, b, basamak=1):
    return yuvarla(Decimal(str(a)) / Decimal(str(b)) * 100, basamak)


def temiz(o):
    return {k: v for k, v in o.items() if not k.startswith("_")}


kurum, besilik, hak = oku("kurum.json"), oku("besilik.json"), oku("hak_edis_2027.json")
satis, isyeri, bir_suru = oku("satis.json"), oku("isyeri.json"), oku("bir_suru.json")
magaza, kurbanlik, sut = oku("magaza.json"), oku("kurbanlik.json"), oku("sut.json")
ithalat, faaliyet = oku("ithalat.json"), oku("faaliyet.json")
S = faaliyet["seriler"]


def seri(ad, yillar=None):
    dg = S[ad]["degerler"]
    return {y: dg[y]["deger"] for y in sorted(dg) if yillar is None or y in yillar}


h = []  # düşen sınamalar

# ── ZİRVE: 29 et kombinası · iki raporun kendi cümlesinden ─────────────
# 2009 FR ilk DÖRT kombinayı sayıp "müteakip yıllarda açılan 25" diyor;
# 2024 FR yalnız Erzurum'u sayıp "müteakip yıllarda açılan 28" diyor.
# İkisi de 29 et kombinasına varıyor. Faaliyet ajanı bunu çelişki saydı
# (25 ≠ 28); başvuru noktaları farklı, toplam aynı.
_z09 = re.search(r"İlk Et Kombinası 1953 yılında Erzurum[’'] ?da hizmete açılmış bunu 1955 "
                 r"yılında Ankara, 1956 yılında Konya ve Zeytinburnu Kombinaları takip etmişt ?ir\. "
                 r"Müteakip yıllarda açılan (\d+) et kombinası", metin("esk_faaliyet_2009.txt"))
_z24 = re.search(r"İlk et kombinası 1953 yılında Erzurum[’']da hizmete açılmış ve müteakip "
                 r"yıllarda açılan (\d+) et kombinası", metin("esk_faaliyet_2024.txt"))
if not (_z09 and _z24):
    h.append("zirve cümlesi raporlarda bulunamadı")
    zirve = None
else:
    zirve = (4 + int(_z09.group(1)), 1 + int(_z24.group(1)))
    if zirve[0] != zirve[1]:
        h.append(f"zirve et kombinası iki raporda farklı: {zirve}")

# ── YERLİ ALIM · Kızılay kurbanlıkları hariç seri ─────────────────────
# 2020 tablosunda yıldız 34.178'in üstünde: "*Kurbanlık alımlar dahil
# edilmiştir". 2021 tablosu aynı düzende ve aynı dipnotu taşıyor (yıldızın
# yeri basılı sayfada da yok). 2022–2024'te kurbanlık AYRI satır, dipnot
# yok; 2018, 2019 ve 2025 tablolarında kurbanlık satırı yok. Kıyaslanabilir
# seri için 2020 ve 2021'den kurbanlık satırı düşülüyor.
_yerli = seri("yurtici_buyukbas_alim_bas")
_kiz = seri("kizilay_vekaletle_kurban_bas")
yerli_seri = {}
for y in [str(x) for x in range(2018, 2026)]:
    v = _yerli[y]
    if y in ("2020", "2021"):
        v = v - _kiz[y]
    yerli_seri[y] = v

# ── DIŞ ALIM PAYI · her raporun kendi yılı sütunu ─────────────────────
_ic, _dis = seri("ic_alim_tutari_tl"), seri("dis_alim_tutari_tl")
alim_payi = []
for y in [str(x) for x in range(2017, 2026)]:
    alim_payi.append({
        "yil": y,
        "dis_pay_yuzde": pay(_dis[y], _ic[y] + _dis[y]),
        "ic_pay_yuzde": pay(_ic[y], _ic[y] + _dis[y]),
        "dis_milyar_tl": yuvarla(_dis[y] / 1e9, 3),
        "ic_milyar_tl": yuvarla(_ic[y] / 1e9, 3),
    })
_beklenen_pay = [79.8, 64.7, 3.1, 30.5, 7.0, 2.0, 85.1, 93.5, 85.0]
if [p["dis_pay_yuzde"] for p in alim_payi] != _beklenen_pay:
    h.append(f"dış alım payları README'deki elle sınanmış listeyle tutmuyor: "
             f"{[p['dis_pay_yuzde'] for p in alim_payi]}")
for p in alim_payi:
    if abs(p["dis_pay_yuzde"] + p["ic_pay_yuzde"] - 100) > 0.11:
        h.append(f"{p['yil']} iç + dış payı 100 değil")

# ── SATIŞ PAYLARI · 2025 ─────────────────────────────────────────────
_ozet = satis["musteri_toplam_ozet"]
_kalem = {k: v for k, v in satis["et_satisi_kg"].items() if k != "Toplam"}
if abs(sum(_kalem.values()) - satis["et_satisi_kg"]["Toplam"]) > 2:
    h.append("et satışı kalemleri toplamı tutmuyor")
if abs(_ozet["toplam"] - satis["et_satisi_kg"]["Toplam"]) > 2:
    h.append(f"et satışı toplamı müşteri tablosuyla tutmuyor: {_ozet['toplam']}")
_MUSTERI = {"serbest_musteri": "serbest_musteri_pay_yuzde", "ordu_msb_jandarma": "ordu_pay_yuzde",
            "magaza": "magaza_pay_yuzde", "kamu": "kamu_pay_yuzde"}
satis_pay = {k: pay(_ozet[k], _ozet["toplam"]) for k in _MUSTERI}
if abs(sum(satis_pay.values()) - 100) > 0.15:
    h.append(f"satış payları toplamı 100 değil: {sum(satis_pay.values())}")
for k, pk in _MUSTERI.items():
    if satis_pay[k] != _ozet[pk]:
        h.append(f"satış payı çıkarımdakiyle farklı: {k} {satis_pay[k]} / {_ozet[pk]}")

# ── KIZILAY KONSERVESİ · 2022 FR ─────────────────────────────────────
_kz = re.search(r"Kızılay adına ([\d.]+) kg konserve, ([\d.]+) kg et suyu üretimi",
                metin("esk_faaliyet_2022.txt"))
if not _kz:
    h.append("2022 Kızılay konserve cümlesi bulunamadı")
kizilay_konserve = ({"konserve_kg": int(_kz.group(1).replace(".", "")),
                     "et_suyu_kg": int(_kz.group(2).replace(".", ""))} if _kz else {})

# ── SÖZLEŞMELİ BESİCİLİK · 2018 FR s. 11 + 2023 FR + 2025 FR ─────────
_t18 = metin("esk_faaliyet_2018.txt")
_te = re.search(r"2006 yılında TAR- ?ET adıyla sözleşmeli besi projesi uygulamaya konulmuştur\. "
                r"(\d+) ilde uygulamaya konulan", _t18)
if not _te:
    h.append("TAR-ET cümlesi bulunamadı")
for parca in ("2011 yılında büyükbaş hayvan alımlarında sözleşmeli besicilik projesini",
              "2015 yılında küçükbaş hayvancılık da ilk kez sözleşmeli besicilik"):
    if parca not in _t18:
        h.append(f"sözleşmeli besicilik cümlesi yok: {parca[:40]}")
if "Sözleşmeli Besicilik Projesi 2022 yılında hayata geçirilmiştir" not in metin("esk_faaliyet_2023.txt"):
    h.append("2022 Cumhurbaşkanı Kararı cümlesi 2023 FR'de yok")

# ── SİNAMALAR · çıkarımlar arası ─────────────────────────────────────
y25 = ithalat["y2025"]
for ad, deger in [("ithal_besilik_sigir_bas", y25["besilik_bas"]),
                  ("ithal_kesimlik_sigir_bas", y25["kesimlik_bas"]),
                  ("ithal_kemiksiz_sigir_eti_ton", y25["kemiksiz_ton"]),
                  ("ithal_karkas_sigir_eti_ton", y25["ceyrek_karkas_ton"])]:
    if S[ad]["degerler"]["2025"]["deger"] != deger:
        h.append(f"{ad} 2025: faaliyet ajanı ile ithalat çıkarımı farklı")
if S["sut_regulasyon_yagsiz_sut_tozu_kg"]["degerler"]["2025"]["deger"] != \
        sut["sut_regulasyonu_2025_toplam"]["yagsiz_sut_tozu_kg"]:
    h.append("2025 yağsız süt tozu iki çıkarımda farklı")
if S["cig_sut_alim_litre"]["degerler"]["2025"]["deger"] != sut["yozgat"]["cig_sut_2025_litre"]:
    h.append("2025 çiğ süt iki çıkarımda farklı")
_artis = (S["cig_sut_alim_litre"]["degerler"]["2025"]["deger"]
          / S["cig_sut_alim_litre"]["degerler"]["2024"]["deger"] - 1) * 100
if abs(_artis - sut["yozgat"]["cig_sut_artis_2025_yuzde"]) > 0.01:
    h.append(f"çiğ süt artışı FR'nin %3,81'iyle tutmuyor: {_artis:.3f}")
for k in ("yagsiz_sut_tozu_kg", "krema_kg", "tereyag_kg"):
    if sum(v[k] for v in sut["sut_regulasyonu_2025_kombina"].values()) != sut["sut_regulasyonu_2025_toplam"][k]:
        h.append(f"süt regülasyonu kombina toplamı tutmuyor: {k}")
if yuvarla(sut["alim_programi_2025"]["sut_tozu"]["gerceklesme_kg"]
           / sut["alim_programi_2025"]["sut_tozu"]["program_kg"]) != sut["sut_tozu_program_kati_2025"]:
    h.append("süt tozu program katı tutmuyor")
if pay(ithalat["yerli_2019"]["bas"] - ithalat["yerli_2019"]["onceki_yil_bas"],
       ithalat["yerli_2019"]["onceki_yil_bas"], 0) != ithalat["yerli_2019"]["artis_yuzde"]:
    h.append("2019 yerli alım artışı FR'nin %54'üyle tutmuyor")
if (ithalat["yerli_2019"]["bas"], ithalat["yerli_2019"]["onceki_yil_bas"]) != (_yerli["2019"], _yerli["2018"]):
    h.append("2018/2019 yerli alım iki çıkarımda farklı")
for f in kurbanlik["fiyat"]:
    if f["cari_tl_karkas_kg"] + f["kurban_primi_tl_karkas_kg"] != f["kurbanlik_fiyati_tl_karkas_kg"]:
        h.append(f"kurbanlık fiyatı tutmuyor: {f['cins']}")
if magaza["magaza_sayisi"] != len(magaza["magazalar"]) or \
        magaza["magaza_il_sayisi"] != len({m["il"] for m in magaza["magazalar"]}):
    h.append("mağaza sayısı ya da il sayısı listeyle tutmuyor")
if isyeri["isyeri_sayisi"] != S["isyeri_sayisi"]["degerler"]["2025"]["deger"]:
    h.append("işyeri sayısı iki çıkarımda farklı")
_fk = seri("faaliyet_kar_zarar_tl")
if any(_fk[str(y)] >= 0 for y in range(2018, 2023)) or any(_fk[str(y)] <= 0 for y in range(2023, 2026)):
    h.append("faaliyet kâr/zarar işareti beklenen düzende değil")
if seri("canli_sigir_satis_tutari_tl")["2025"] >= seri("net_satislar_tl")["2025"]:
    h.append("canlı sığır satışı net satışı aşıyor")
if set(_kiz) != {"2020", "2021", "2022", "2023", "2024"}:
    h.append(f"Kızılay serisi yılları beklenenden farklı: {sorted(_kiz)}")

# ── KATMAN ───────────────────────────────────────────────────────────
_oz = kurum["ozellestirme"]
_net = seri("net_satislar_tl")
d = {
    "_dosya": "ESK — Kurum Dosyası Sayı 08",
    "_kural": ("KİLİTLİ KATMAN. Metindeki her rakam buradan okunur; metne elle rakam "
               "yazılmaz. Kaynaklar _raw/ altındaki çıkarımlar; onlar da kurumun kendi "
               "belgelerine (faaliyet raporları, ana statü, duyurular, HAYGEM talimatı) bağlı."),
    "_uretim": "build_data.py · 2026-12-08",

    "kimlik": {
        "milli_korunma": kurum["milli_korunma"],
        "kurulus": kurum["kurulus"],
        "karkas_beyani_kg": kurum["karkas_beyani_kg"],
        "genel_mudur": kurum["genel_mudur"],
        "ad_degisikligi": kurum["ad_degisikligi"],
        "et_kombinasi_zirve": zirve[0] if zirve else None,
        "_zirve_dayanak": ("2009 FR: ilk dört kombina (Erzurum 1953, Ankara 1955, Konya ve "
                           "Zeytinburnu 1956) + 'müteakip yıllarda açılan 25 et kombinası' = 29. "
                           "2024 FR: Erzurum + 'müteakip yıllarda açılan 28 et kombinası' = 29."),
        "_isyeri_toplami_serhi": ("Toplam işyeri: 2009 FR, 2024 FR ve site 35; 2016 FR aynı kalıpla "
                                  "37. Metne toplam girmez."),
    },

    "ozellestirme": {
        "kapsama_alinma": _oz["kapsama_alinma"],
        "as_donusum": _oz["as_donusum"],
        "sure_yil": _oz["sure_yil"],
        "_sayim_serhi": ("Satılan işletme: 12 raporda 19, 2016 FR'de 18, sitede 20; 2009 "
                         "tarihçesinin kendi listesi 18/4/3, 2014 Tablo 1 19 satış + 8 devir. "
                         "Ankara: 2009 'Haziran 1996 kapatıldı', 2014 ve site '03.07.1995 satıldı'. "
                         "Metne sayım ve Ankara'nın akıbeti girmez."),
        "_ham": {k: v for k, v in _oz.items() if k not in ("kapsama_alinma", "as_donusum", "sure_yil")},
    },

    "isyeri": temiz(isyeri),

    "yerli_alim": {
        "seri_kurbanlik_haric": yerli_seri,
        "artis_2019": temiz(ithalat["yerli_2019"]),
        "kucukbas_2025_bas": seri("yurtici_kucukbas_alim_bas")["2025"],
        "kanatli_2025_adet": seri("yurtici_kanatli_alim_adet")["2025"],
        "program_2025": sut["alim_programi_2025"],
        "sozlesmeli": {
            "tar_et_yil": 2006,
            "tar_et_il_sayisi": int(_te.group(1)) if _te else None,
            "buyukbas_baslangic": 2011,
            "kucukbas_baslangic": 2015,
            "cumhurbaskani_karari_yil": 2022,
            "yeni_sozlesme_2025": y25["sozlesmeli_yeni_sozlesme"],
        },
        "_seri_hesabi": ("2018, 2019, 2022–2025: tablodaki 'Kurum büyükbaş' satırı. 2020 ve 2021: "
                         "aynı satırdan Kızılay kurbanlık satırı düşüldü (34.178 − 6.925; "
                         "32.511 − 7.500); iki tablonun dipnotu 'Kurbanlık alımlar dahil edilmiştir'. "
                         "2019 yalnız sığır (manda 505 baş ayrı satırda); FR 2018 ile 2019'u kendi "
                         "cümlesinde bu hâliyle kıyaslıyor."),
        "_ham_seri": _yerli,
    },

    "kurbanlik_2026": temiz(kurbanlik),
    "kizilay": {"kurbanlik_bas": _kiz, "konserve_2022": kizilay_konserve},

    "sut": {
        **temiz(sut),
        "smp_seri_kg": seri("sut_regulasyon_yagsiz_sut_tozu_kg"),
        "smp_seri_milyon_kg": {y: yuvarla(v / 1e6, 2)
                               for y, v in seri("sut_regulasyon_yagsiz_sut_tozu_kg").items()},
        "cig_sut_seri_litre": seri("cig_sut_alim_litre"),
    },

    "ithalat": {
        **temiz(ithalat),
        "kesimlik_seri_bas": seri("ithal_kesimlik_sigir_bas"),
        "besilik_seri_bas": {y: v for y, v in seri("ithal_besilik_sigir_bas").items() if y != "2024"},
        "_besilik_2024_serhi": "ESK 'yaklaşık 545 bin baş tedarik'; AA 'fiilî ithalat 479.803'. Metne ESK'nin cümlesi 'yaklaşık' ile girer (kirilma_2024).",
        "kemiksiz_seri_ton": seri("ithal_kemiksiz_sigir_eti_ton"),
        "karkas_seri_ton": seri("ithal_karkas_sigir_eti_ton"),
    },

    "alim_payi": alim_payi,
    "kirilma_2024": kurum["kirilma_2024"],
    "besilik": temiz(besilik),
    "hak_edis_2027": temiz(hak),
    "bir_suru": temiz(bir_suru),

    "satis": {
        **temiz(satis),
        "musteri_pay_yuzde": satis_pay,
        "sut_urunu_satisi_ton": {k: yuvarla(v / 1000, 0) for k, v in satis["sut_urunu_satisi_kg"].items()},
    },
    "magaza": temiz(magaza),

    "finans": {
        "net_satis_tl": _net,
        "net_satis_milyar_tl": {y: yuvarla(v / 1e9, 3) for y, v in _net.items() if int(y) >= 2017},
        "faaliyet_kar_zarar_tl": _fk,
        "donem_net_kar_zarar_tl": seri("donem_net_kar_zarar_tl"),
        "canli_sigir_satis_tl": seri("canli_sigir_satis_tutari_tl"),
        "canli_sigir_satis_milyar_tl": {y: yuvarla(v / 1e9, 3)
                                        for y, v in seri("canli_sigir_satis_tutari_tl").items()},
        "sermaye_kayitli_tl": seri("sermaye_kayitli_tl")["2025"],
        "sermaye_odenmis_tl": seri("sermaye_odenmis_tl")["2025"],
        "_sermaye_dayanak": "2025 FR Tablo 6: 'Sermayesinin tamamı Devlete aittir.' 4.385.000.000 / 2.785.000.000",
    },
}

if (RAW / "istatistik.json").exists():
    # YALNIZ KULLANILAN DEĞERLER. istatistik.json 256 KB; kanıt izleriyle
    # (PDF satırı, sayfa no, sütun no) birlikte kilitli veri sayfasına
    # girerse hem sayfa gürültüye boğulur hem de dogrula_metin'in sayı izi
    # gevşer: sayfa ve sütun numaraları metindeki rastgele bir rakamı
    # "izlenmiş" gösterebilir. Kanıt _raw/istatistik.json'da kalıyor.
    ist = oku("istatistik.json")
    ab = ist["ab_mudahale"]["olgular"]
    abd = lambda k: ab[k]["deger"]
    e25 = ist["olcek"]["esk_2025"]
    ysst_uretim = ist["seriler"]["tr_yagsiz_sut_tozu_uretimi_ton"]

    # Sığır eti müdahale eşiği: istatistik.json'da olgu olarak yok;
    # konsolide 1308/2013 md. 13(1)(c)'den burada okunuyor.
    _ab_html = (KAY / "eurlex_02013R1308-20260818.html").read_text(encoding="utf-8")
    _ab_metin = re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", _ab_html)))
    m = re.search(r"may be opened for the beef and veal sector by the Commission.{0,700}?"
                  r"is below (\d+) % of the reference threshold laid down in point \(d\) of Article 7\(1\)",
                  _ab_metin)
    sigir_esik = int(m.group(1)) if m else None
    if sigir_esik is None:
        h.append("1308/2013 md. 13(1)(c) sığır eti eşiği okunamadı")
    m = re.search(r"\(e\) butter and skimmed milk powder, from (\d+) (\w+) to (\d+) (\w+)[;.]", _ab_metin)
    if not m or m.groups() != ("1", "February", "30", "September"):
        h.append(f"1308/2013 md. 12(e) dönemi beklenenden farklı: {m.groups() if m else None}")

    # Sınamalar: istatistik katmanının ESK rakamları bu katmanın kendi
    # çıkarımlarıyla aynı mı (iki ayrı ajan, iki ayrı okuma).
    _smp25 = seri("sut_regulasyon_yagsiz_sut_tozu_kg")["2025"]
    if e25["yagsiz_sut_tozu_alimi_kg"]["deger"] != _smp25:
        h.append(f"YSST 2025: istatistik {e25['yagsiz_sut_tozu_alimi_kg']['deger']} ≠ faaliyet {_smp25}")
    for _ik, _ek in (("besilik_bas", "besilik_sigir_ithalati_bas"),
                     ("kesimlik_bas", "kesimlik_canli_sigir_ithalati_bas"),
                     ("kemiksiz_ton", "kemiksiz_sigir_eti_ithalati_ton"),
                     ("ceyrek_karkas_ton", "ceyrek_karkas_sigir_eti_ithalati_ton")):
        if ithalat["y2025"][_ik] != e25[_ek]["deger"]:
            h.append(f"ithalat 2025 {_ik}: ithalat.json {ithalat['y2025'][_ik]} ≠ istatistik {e25[_ek]['deger']}")
    _tm = abd("tereyagi_referans_esigi_eur_100kg") * abd("tereyagi_fiyati_esigin_yuzdesi") / 100
    if yuvarla(_tm, 2) != ist["ab_mudahale"]["hesaplar"]["tereyagi_mudahale_fiyati_eur_100kg"]["deger"]:
        h.append("tereyağı müdahale fiyatı hesabı tutmuyor")
    if "2025" not in ysst_uretim["degerler"]:
        h.append("TEPGE 2025 YSST üretim tahmini yok")

    d["istatistik"] = {
        "_kaynak": "_raw/istatistik.json (istatistik_ayikla.py, 817 öz sınama; bağımsız denetim "
                   "45 dosya özeti + 70 alıntı + 167 PDF satırı + 43 USK hücresi + 14 PSD satırı). "
                   "Burada yalnız metnin kullandığı değerler var; kanıt izleri orada.",
        "ab_mudahale": {
            "_belgeler": "1308/2013 md. 7(1)(e), 12(e), 13(1)(a)-(c); 1370/2013 md. 2-3; 2016/591; "
                         "2016/1042 gerekçe (5); 2018/147 gerekçe (1),(7); 2018/1554; Komisyon 23.11.2016; "
                         "Komisyon Polonya temsilciliği 21.06.2019",
            "donem": "1 Şubat – 30 Eylül",
            "tereyagi_referans_esigi_eur_100kg": abd("tereyagi_referans_esigi_eur_100kg"),
            "ysst_referans_esigi_eur_100kg": abd("ysst_referans_esigi_eur_100kg"),
            "tereyagi_esik_yuzdesi": abd("tereyagi_fiyati_esigin_yuzdesi"),
            "tereyagi_mudahale_fiyati_eur_100kg": yuvarla(_tm, 2),
            "tereyagi_sabit_fiyat_tavani_ton": abd("tereyagi_sabit_fiyat_tavani_ton"),
            "ysst_sabit_fiyat_tavani_ton": abd("ysst_sabit_fiyat_tavani_ton"),
            "ysst_tavan_doldugu_gun": "2016-03-31",
            "ysst_tavani_2016_ilk_ton": abd("ysst_tavani_2016_ilk_ton"),
            "ysst_tavani_2016_son_ton": abd("ysst_tavani_2016_son_ton"),
            "tereyagi_tavani_2016_ton": abd("tereyagi_tavani_2016_son_ton"),
            "kamu_stoku_kasim_2016_ton": abd("kamu_stoku_kasim_2016_ton"),
            "ilk_satis_ihalesi_ton": abd("ilk_satis_ihalesi_ton"),
            "ilk_satis_ihalesi_gunu": "2016-11-25",
            "kamu_stoku_temmuz_2017_ton": abd("kamu_stoku_temmuz_2017_ton"),
            "ysst_tavani_2018_ton": abd("ysst_tavani_2018_ton"),
            "ysst_tavani_2019_ton": abd("ysst_tavani_2019_ton"),
            "toplam_alim_2015_2017_ton": abd("toplam_alim_2015_2017_ton"),
            "son_satis_ton": abd("son_satis_ton"),
            "son_satis_gunu": "2019-06-21",
            "stok_tutan_uye_devlet": abd("stok_tutan_uye_devlet"),
            "sut_fiyati_yaz_2016_sent_kg": abd("sut_fiyati_yaz_2016_sent_kg"),
            "sut_fiyati_mayis_2019_sent_kg": abd("sut_fiyati_mayis_2019_sent_kg"),
            "sigir_eti_mudahale_esigi_yuzde": sigir_esik,
        },
        "turkiye": {
            "ysst_uretimi_ton": dict(ysst_uretim["degerler"]),
            "_ysst_uretimi_kaynak": ysst_uretim["kaynak"] + " · 2025 TEPGE tahmini",
            "esk_ysst_alimi_2025_ton": yuvarla(_smp25 / 1000, 0),
            "esk_ysst_alim_uretim_payi_2025_yuzde": pay(Decimal(_smp25) / 1000,
                                                        ysst_uretim["degerler"]["2025"], 1),
        },
    }
if (RAW / "galeri.json").exists():
    d["galeri"] = oku("galeri.json")

# ── TÜRETİLMİŞ · grafiklerin okuduğu kayıtlar ─────────────────────────
# Çizgi grafiği nokta listesi istiyor: her kayıtta TAMSAYI yıl ve değer.
# Değerler yukarıdaki katmandan KOPYA, yeniden hesaplanmıyor; yalnız il ve
# izin payları burada bölünüyor (paylar hep burada hesaplanır, özetten
# alınmaz).
_izin = d["besilik"]["izin_listesi_2027"]
_asil, _ust, _alt = _izin["asil_toplam"], _izin["ahir_200_ve_ustu"]["asil"], _izin["ahir_200_alti"]["asil"]
_ilk_on = _izin["il_ilk_on"]
_ilk_on_bas = sum(r["bas"] for r in _ilk_on)
_kap = sorted((k for k in d["isyeri"]["et_kombinalari"] if k["buyukbas_kesim_gun_bas"]),
              key=lambda k: (-k["buyukbas_kesim_gun_bas"], k["ad"]))


def _kayit(sozluk, alan):
    return [{"yil": int(y), alan: sozluk[y]} for y in sorted(sozluk, key=int)]


d["turetilmis"] = {
    "_amac": "Grafik kayıtları. Değerler katmandan kopya; il ve izin payları burada hesaplanır.",
    "dis_alim_payi_kayitlari": [{"yil": int(p["yil"]), "dis": p["dis_pay_yuzde"], "ic": p["ic_pay_yuzde"]}
                                for p in d["alim_payi"]],
    "yerli_alim_kayitlari": _kayit(d["yerli_alim"]["seri_kurbanlik_haric"], "bas"),
    "sut_tozu_kayitlari": _kayit(d["sut"]["smp_seri_kg"], "kg"),
    "net_satis_kayitlari": _kayit(d["finans"]["net_satis_tl"], "tl"),
    "kesim_kapasitesi": [{"ad": k["ad"], "bas": k["buyukbas_kesim_gun_bas"]} for k in _kap],
    "il_ilk_on_toplam_bas": _ilk_on_bas,
    "il_ilk_on_pay_yuzde": pay(_ilk_on_bas, _asil["bas"]),
    "ankara_pay_yuzde": pay(_ilk_on[0]["bas"], _asil["bas"]),
    "izin_200_alti_isletme_pay_yuzde": pay(_alt["isletme"], _asil["isletme"]),
    "izin_200_alti_bas_pay_yuzde": pay(_alt["bas"], _asil["bas"]),
}

# Türetilmiş kayıtların sınamaları
if sum(k["buyukbas_kesim_gun_bas"] for k in _kap) != d["isyeri"]["buyukbas_kesim_toplam_gun_bas"]:
    h.append("kesim kapasitesi kalemleri toplamı tutmuyor")
if len(_kap) != 11:
    h.append(f"kesim kapasitesi olan kombina sayısı {len(_kap)}, beklenen 11")
for _a in ("isletme", "bas"):
    if _ust[_a] + _alt[_a] != _asil[_a]:
        h.append(f"izin listesi asil {_a}: kalemler toplamı tutmuyor")
if [r["bas"] for r in _ilk_on] != sorted((r["bas"] for r in _ilk_on), reverse=True):
    h.append("il ilk on büyükten küçüğe sıralı değil")
if any(yuvarla(p["dis_pay_yuzde"] + p["ic_pay_yuzde"], 1) != 100.0 for p in d["alim_payi"]):
    h.append("dış + iç alım payı 100 etmiyor")
for _f in d["kurbanlik_2026"]["fiyat"]:
    if _f["cari_tl_karkas_kg"] + _f["kurban_primi_tl_karkas_kg"] != _f["kurbanlik_fiyati_tl_karkas_kg"]:
        h.append(f"kurbanlık fiyatı cari + prim tutmuyor: {_f['cins']}")

if h:
    raise SystemExit("✗ SINAMA DÜŞTÜ · data.json YAZILMADI\n  " + "\n  ".join(h))

(KOK / "data.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"  ✓ sınamalar geçti · {len(json.dumps(d)):,} bayt"
      + (" · istatistik var" if "istatistik" in d else " · istatistik YOK")
      + (f" · galeri {len(d['galeri']['kareler'])} kare" if "galeri" in d else " · galeri YOK"))
print(f"  zirve et kombinası  {zirve}")
print(f"  yerli alım (kurbanlık hariç)  {yerli_seri}")
print(f"  dış alım payı  {[(p['yil'], p['dis_pay_yuzde']) for p in alim_payi]}")
print(f"  satış payı  {satis_pay}")
