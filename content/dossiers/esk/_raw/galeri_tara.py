#!/usr/bin/env python3
"""Et ve Süt Kurumu dosyası (Sayı 08) — galeri aday havuzu taraması.

KARAR (kullanıcı, 8 Aralık 2026). Wikimedia Commons ve SALT Araştırma'da
kurumun tek görseli yok (ölçüldü; README "GÖRSEL"). Görseller kurumun kendi
sitesinden, esk.gov.tr'den alınır; her kare tam künyeyle; protokol kareleri
elenir.

NE TARANIYOR
  · Haberler        /tr/13378/Haberler/page/N   — görevde adı geçen arşiv
  · Gündem          /tr/10101/Gundem/page/N     — ana sayfadaki İKİNCİ haber
                    akışı; Haberler'in iki katından büyük, ayrı düğümler
  · Foto Galeri     /tr/10276/Foto-Galeri        — 18 albüm
  · Kombinalarımız  /tr/10229/Kombinalarimiz + 14 işyeri sayfası
  · Mağazalarımız   /tr/16031/Magazalarimiz  + satış mağazası sayfaları
  Duyurular (/tr/10731) taranmıyor: 5 sayfa, öğelerde görsel yok (yalnız
  "yeni.gif"). Basın Odası (/tr/11649) yalnız e-posta ve telefon.

KÜNYE, BETİMLEME DEĞİL. Altyazının dayanağı kaynağın kendi söylediği:
haberin başlığı (harfi harfine) ve tarihi, ya da kombina sayfasının başlığı.
Karede ne görüldüğü yazılmaz. Görsele bakılarak verilen karar (protokol mü,
iş mi, kalite) yalnız iç not `gerekce` alanına girer; o alan yayımlanmaz.

EN BÜYÜK BOY. Liste küçük resmi `ad.t1.jpg`, sayfa içi `ad.p1.jpg`, menü
ikonu `ad.72px.jpg`, kombina sayfası `ad.450px.jpg`. Sunucu eksiz `ad.jpg`'yi
(yüklenen asıl dosya) de veriyor; envantere o yazılır. Asıl 404 verirse
sayfada görülen ekli boy denenir ve kayda düşülür.

AĞ KURALLARI. User-Agent `research-client/1.0`; iki istek arası en az
ARALIK saniye; istekte kişisel veri yok. HTML önbelleği DEPO DIŞINDA
(--onbellek). Ham görseller galeri_ham/ altında (jpg/png git dışı,
.gitignore `content/**/_raw/**/*.jpg`). Görsel indirme tavanı ~400.

TÜRKÇE KÜÇÜLTME. Eşleştirmede yalnız kucult(); çıplak lower/upper yok.
"Adana" içinde "dana" var; "Et ve Süt Kurumu" her başlıkta "süt" geçiriyor;
"pazartesi"/"pazarlama" içinde "pazar" var — kalıplar buna göre yazıldı.

ÇALIŞTIRMA (indirilen dosyalar güvenilmez veri; betik -I ile koşar):
  python3 -I galeri_tara.py tara   --onbellek DIZIN
  python3 -I galeri_tara.py indir  --onbellek DIZIN [--tavan 400]
  python3 -I galeri_tara.py pafta  --onbellek DIZIN
  python3 -I galeri_tara.py oneri
Sonuç, sayılar ve tuzaklar: galeri_NOTLAR.md.
"""
from __future__ import annotations

import argparse
import hashlib
import html
import json
import pathlib
import re
import site
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

KOK = pathlib.Path(__file__).resolve().parent
HAM = KOK / "galeri_ham"
ENVANTER = KOK / "gorsel_envanteri.json"
ONERI = KOK / "galeri_aday_onerisi.json"
SITE = "https://www.esk.gov.tr"
UA = "research-client/1.0"
ARALIK = 1.2          # saniye; iki istek arası en az bu kadar
TAVAN = 400           # görsel indirme tavanı (tüm koşular toplamı)

KANALLAR = [
    # (kanal adı, liste kökü)
    ("Haberler", "/tr/13378/Haberler"),
    ("Gündem", "/tr/10101/Gundem"),
]
FOTO_GALERI = "/tr/10276/Foto-Galeri"
DIZINLER = [
    # (tür, dizin sayfası)
    ("kombina", "/tr/10229/Kombinalarimiz"),
    ("magaza", "/tr/16031/Magazalarimiz"),
]


def kucult(s):
    return (s or "").replace("I", "ı").replace("İ", "i").lower()


AYLAR = {"ocak": 1, "şubat": 2, "mart": 3, "nisan": 4, "mayıs": 5,
         "haziran": 6, "temmuz": 7, "ağustos": 8, "eylül": 9, "ekim": 10,
         "kasım": 11, "aralık": 12}


def tarih_iso(ham):
    m = re.match(r"\s*(\d{1,2})\s+(\S+)\s+(\d{4})", ham or "")
    if not m:
        return None
    ay = AYLAR.get(kucult(m.group(2)))
    if not ay:
        return None
    return f"{int(m.group(3)):04d}-{ay:02d}-{int(m.group(1)):02d}"


def duz_metin(parca):
    """Etiketleri at, varlıkları çöz, boşluk dizilerini teke indir.
    Harf büyüklüğüne ve noktalamaya dokunmaz: başlık harfi harfine kalır."""
    t = re.sub(r"<[^>]+>", " ", parca or "")
    t = html.unescape(t).replace("\xa0", " ")
    return re.sub(r"\s+", " ", t).strip()


# ── AĞ ─────────────────────────────────────────────────────────────────────
_son_istek = [0.0]
SAYAC = {"html_istek": 0, "gorsel_istek": 0, "hata": 0}


def guvenli_adres(adres):
    p = urllib.parse.urlsplit(adres)
    yol = urllib.parse.quote(urllib.parse.unquote(p.path), safe="/+-_.~()!$'*,;=:@")
    return urllib.parse.urlunsplit((p.scheme, p.netloc, yol, p.query, ""))


def istek(adres, deneme=3):
    """Tek GET. (kod, içerik türü, gövde, son adres) döner. Kibar: her istekten
    önce ARALIK kadar beklenir; 429/5xx'te geri çekilir."""
    hedef = guvenli_adres(adres)
    for k in range(deneme):
        gecen = time.monotonic() - _son_istek[0]
        if gecen < ARALIK:
            time.sleep(ARALIK - gecen)
        try:
            rq = urllib.request.Request(hedef, headers={"User-Agent": UA})
            with urllib.request.urlopen(rq, timeout=60) as r:
                govde = r.read()
                sonuc = (r.status, r.headers.get("Content-Type", ""), govde, r.geturl())
            _son_istek[0] = time.monotonic()
            return sonuc
        except urllib.error.HTTPError as e:
            _son_istek[0] = time.monotonic()
            if e.code in (429, 500, 502, 503, 504) and k < deneme - 1:
                time.sleep(10 * (k + 1))
                continue
            return (e.code, "", b"", hedef)
        except Exception as e:  # zaman aşımı, bağlantı kopması
            _son_istek[0] = time.monotonic()
            if k < deneme - 1:
                time.sleep(10 * (k + 1))
                continue
            return (None, repr(e), b"", hedef)
    return (None, "deneme bitti", b"", hedef)


def onbellek_adi(adres):
    yol = urllib.parse.urlsplit(adres).path.strip("/") or "kok"
    ad = re.sub(r"[^A-Za-z0-9._-]+", "_", yol)
    if len(ad) > 120:
        ad = ad[:100] + "_" + hashlib.sha1(yol.encode()).hexdigest()[:12]
    return ad + ".html"


def sayfa_getir(adres, onbellek):
    dosya = onbellek / onbellek_adi(adres)
    if dosya.exists():
        return dosya.read_text(encoding="utf-8", errors="replace")
    kod, tur, govde, son = istek(adres)
    SAYAC["html_istek"] += 1
    istenen = urllib.parse.unquote(urllib.parse.urlsplit(adres).path).rstrip("/")
    varilan = urllib.parse.unquote(urllib.parse.urlsplit(son).path).rstrip("/")
    if kod != 200 or not govde or "html" not in tur:
        SAYAC["hata"] += 1
        print(f"  ! {kod} {tur} {adres}", flush=True)
        return None
    if istenen != varilan:            # Türkşeker dersi: başka yere varan istek açık sayılmaz
        SAYAC["hata"] += 1
        print(f"  ! yönlendirme {adres} → {son}", flush=True)
        return None
    metin = govde.decode("utf-8", errors="replace")
    dosya.write_text(metin, encoding="utf-8")
    return metin


# ── AYRIŞTIRMA ─────────────────────────────────────────────────────────────
GORSEL_UZANTI = (".jpg", ".jpeg", ".png", ".gif", ".webp")
BOY_EKI = re.compile(r"\.(?:t\d+|p\d+|\d+px)(?=\.[A-Za-z0-9]+$)")
UPLOAD = re.compile(r'(href|src)="((?:https?://(?:www\.)?esk\.gov\.tr)?/upload/[^"]+)"')
DIS_IMG = re.compile(r'<img[^>]+src="(https?://[^"]+)"')


def mutlak(yol):
    yol = html.unescape(yol)
    if yol.startswith("//"):
        return "https:" + yol
    if yol.startswith("/"):
        return SITE + yol
    if yol.startswith("http://"):
        return "https://" + yol[len("http://"):]
    return yol


def asil_adres(adres):
    """Boy ekini at: ad.t1.jpg / ad.p1.jpg / ad.72px.jpg → ad.jpg."""
    adres = mutlak(adres).split("#")[0].split("?")[0]
    p = urllib.parse.urlsplit(adres)
    klasor, _, ad = p.path.rpartition("/")
    return urllib.parse.urlunsplit((p.scheme, p.netloc, klasor + "/" + BOY_EKI.sub("", ad), "", ""))


def gorsel_mi(adres):
    return kucult(urllib.parse.urlsplit(adres).path).endswith(GORSEL_UZANTI)


def dugum(adres):
    m = re.search(r"/tr/(\d+)(?:/|$)", adres)
    return m.group(1) if m else None


def gorselleri_topla(bolge):
    """Bölgedeki /upload/ görsellerini sırayla, asıl boya çevrilmiş ve
    tekilleştirilmiş olarak döndürür. Her kayıt nereden geldiğini taşır."""
    cikti, gorulen = [], {}
    for m in UPLOAD.finditer(bolge):
        nitelik, ham = m.group(1), m.group(2)
        if not gorsel_mi(ham):
            continue
        asil = asil_adres(ham)
        # <a href=... rel="lightbox"> mı? Etiketin kendisine bak.
        bas = bolge.rfind("<", 0, m.start())
        etiket = bolge[bas:bolge.find(">", m.end()) + 1]
        nereden = "lightbox" if (nitelik == "href" and "lightbox" in etiket) else (
            "baglanti" if nitelik == "href" else "govde")
        ekli = urllib.parse.urlsplit(mutlak(ham).split("?")[0]).path
        if asil in gorulen:
            kayit = gorulen[asil]
            if ekli not in kayit["gorulen_boylar"]:
                kayit["gorulen_boylar"].append(ekli)
            if nereden == "lightbox":
                kayit["nereden"] = "lightbox"
            continue
        kayit = {"adres": asil, "nereden": nereden, "gorulen_boylar": [ekli]}
        gorulen[asil] = kayit
        cikti.append(kayit)
    return cikti


def bolge_kes(metin, bas_isaret, son_isaretler):
    i = metin.find(bas_isaret)
    if i < 0:
        return ""
    j = len(metin)
    for s in son_isaretler:
        k = metin.find(s, i + len(bas_isaret))
        if 0 <= k < j:
            j = k
    return metin[i:j]


def liste_coz(metin):
    ogeler = []
    for blok in re.findall(r'<div class="box01e">(.*?)<div class="clear_b">', metin, re.S):
        m = re.search(r'<h5>\s*<a href="([^"]+)"[^>]*>(.*?)</a>\s*<span class="date">(.*?)</span>', blok, re.S)
        if not m:
            continue
        k = re.search(r'<img src="([^"]+)" class="thumb"', blok)
        ogeler.append({"adres": mutlak(m.group(1)), "baslik_liste": duz_metin(m.group(2)),
                       "tarih_ham": duz_metin(m.group(3)),
                       "liste_resmi": mutlak(k.group(1)) if k else None})
    return ogeler


def haber_coz(metin):
    bolge = bolge_kes(metin, '<div class="page-haber">', ['<div class="page-prev-next">', 'class="share-box"'])
    if not bolge:
        return None
    h1 = re.search(r"<h1>(.*?)</h1>", bolge, re.S)
    baslik, tarih_ham = None, None
    if h1:
        d = re.search(r'<span class="date">(.*?)</span>', h1.group(1), re.S)
        tarih_ham = duz_metin(d.group(1)) if d else None
        baslik = duz_metin(re.sub(r'<span class="date">.*?</span>', "", h1.group(1), flags=re.S))
    return {"baslik": baslik, "tarih_ham": tarih_ham,
            "gorseller": gorselleri_topla(bolge),
            "dis_gorseller": sorted(set(u for u in DIS_IMG.findall(bolge) if "esk.gov.tr" not in u)),
            "video": len(re.findall(r"youtube\.com/embed|youtu\.be/|<video", bolge)),
            "metin_kaynak_izi": metin_izi(duz_metin(bolge))}


METIN_IZLERI = [
    # (desen — kucult edilmiş metinde, işaret)
    (r"\baa muhabir|\(aa\)|anadolu ajansı", "anadolu_ajansi"),
    (r"\bihlas haber|\(iha\)|\biha muhabir", "iha"),
    (r"\bdemirören haber|\(dha\)|\bdha muhabir", "dha"),
    (r"tarım ve orman bakanlığı basın|basın ve halkla ilişkiler müşavirliği", "bakanlik_basin"),
    (r"\bkaynak\s*:|\bfoto(?:ğraf)?\s*:", "kaynak_satiri"),
]


def metin_izi(metin):
    k = kucult(metin)
    return [ad for desen, ad in METIN_IZLERI if re.search(desen, k)]


def album_coz(metin):
    bolge = bolge_kes(metin, '<div class="galeri-album">', ['class="share-box"'])
    if not bolge:
        return None
    b = re.search(r'<h1 class="page-title">(.*?)</h1>', bolge, re.S)
    t = re.search(r'<div class="tarih">(.*?)</div>', bolge, re.S)
    return {"baslik": duz_metin(b.group(1)) if b else None,
            "tarih_ham": duz_metin(t.group(1)) if t else None,
            "gorseller": gorselleri_topla(bolge), "dis_gorseller": [], "video": 0}


def duragan_coz(metin):
    bolge = bolge_kes(metin, 'id="mainContent"', ['class="share-box"'])
    b = re.search(r'<h1 class="page-title">(.*?)</h1>', bolge, re.S)
    return {"baslik": duz_metin(b.group(1)) if b else None, "tarih_ham": None,
            "gorseller": gorselleri_topla(bolge),
            "dis_gorseller": sorted(set(u for u in DIS_IMG.findall(bolge) if "esk.gov.tr" not in u)),
            "video": len(re.findall(r"youtube\.com/embed|youtu\.be/|<video", bolge))}


def dizin_coz(metin):
    bolge = bolge_kes(metin, 'id="mainContent"', ['class="share-box"'])
    ogeler = []
    for m in re.finditer(r'<li class="box">\s*<a href="([^"]+)">(.*?)</a>', bolge, re.S):
        ic = m.group(2)
        ikon = re.search(r'<img src="([^"]+)"', ic)
        ad = re.search(r'<span class="title">(.*?)</span>', ic, re.S)
        ogeler.append({"adres": mutlak(m.group(1)), "baslik_liste": duz_metin(ad.group(1)) if ad else None,
                       "ikon": mutlak(ikon.group(1)) if ikon else None})
    return ogeler


def album_dizini_coz(metin):
    bolge = bolge_kes(metin, 'id="mainContent"', ['class="share-box"'])
    ogeler = []
    for m in re.finditer(r'<li class="album">\s*<a href="([^"]+)">.*?<div class="title">(.*?)<div class="extra">(.*?)</div>', bolge, re.S):
        ekstra = duz_metin(re.sub(r"<br\s*/?>", " | ", m.group(3)))
        sayi = re.search(r"(\d+)\s+Fotoğraf", ekstra)
        ogeler.append({"adres": mutlak(m.group(1)), "baslik_liste": duz_metin(m.group(2)),
                       "tarih_ham": ekstra.split("|")[0].strip(),
                       "album_foto_sayisi": int(sayi.group(1)) if sayi else None})
    return ogeler


# ── TARA ───────────────────────────────────────────────────────────────────
def liste_tara(kanal, kok_yol, onbellek):
    n, son_sayfa, ogeler = 1, 1, []
    while n <= son_sayfa:
        adres = SITE + kok_yol + ("" if n == 1 else f"/page/{n}")
        metin = sayfa_getir(adres, onbellek)
        if metin is None:
            print(f"  ! {kanal} sayfa {n} alınamadı", flush=True)
            n += 1
            continue
        for s in re.findall(re.escape(kok_yol) + r"/page/(\d+)", metin):
            son_sayfa = max(son_sayfa, int(s))
        parca = liste_coz(metin)
        for o in parca:
            o["liste_sayfasi"] = n
        ogeler.extend(parca)
        print(f"  {kanal} sayfa {n}/{son_sayfa}: {len(parca)} öğe", flush=True)
        n += 1
    return son_sayfa, ogeler


def tara(onbellek):
    onbellek.mkdir(parents=True, exist_ok=True)
    kayitlar = {}      # düğüm → öğe
    arsiv = {}

    # 1) Haber akışları
    for kanal, kok_yol in KANALLAR:
        print(f"[{kanal}]", flush=True)
        son_sayfa, ogeler = liste_tara(kanal, kok_yol, onbellek)
        tarihler = sorted(filter(None, (tarih_iso(o["tarih_ham"]) for o in ogeler)))
        arsiv[kanal] = {"adres": SITE + kok_yol, "sayfalama": kok_yol + "/page/N",
                        "sayfa_sayisi": son_sayfa, "oge_sayisi": len(ogeler),
                        "en_eski": tarihler[0] if tarihler else None,
                        "en_yeni": tarihler[-1] if tarihler else None}
        for o in ogeler:
            d = dugum(o["adres"]) or o["adres"]
            if d in kayitlar:
                kayitlar[d]["kanallar"].append(kanal)
                continue
            o.update({"kimlik": d, "tur": "haber", "kanallar": [kanal]})
            kayitlar[d] = o

    # 2) Foto Galeri
    print("[Foto Galeri]", flush=True)
    metin = sayfa_getir(SITE + FOTO_GALERI, onbellek)
    albumler = album_dizini_coz(metin or "")
    tarihler = sorted(filter(None, (tarih_iso(a["tarih_ham"]) for a in albumler)))
    arsiv["Foto Galeri"] = {"adres": SITE + FOTO_GALERI, "sayfa_sayisi": 1, "oge_sayisi": len(albumler),
                            "fotograf_sayisi_beyan": sum(a["album_foto_sayisi"] or 0 for a in albumler),
                            "en_eski": tarihler[0] if tarihler else None,
                            "en_yeni": tarihler[-1] if tarihler else None}
    for a in albumler:
        d = dugum(a["adres"])
        a.update({"kimlik": d, "tur": "album", "kanallar": ["Foto Galeri"], "liste_resmi": None})
        if d in kayitlar:
            kayitlar[d]["kanallar"].append("Foto Galeri")
        else:
            kayitlar[d] = a

    # 3) Kombina ve mağaza dizinleri
    for tur, yol in DIZINLER:
        print(f"[{tur}]", flush=True)
        metin = sayfa_getir(SITE + yol, onbellek)
        ogeler = dizin_coz(metin or "")
        arsiv[tur] = {"adres": SITE + yol, "oge_sayisi": len(ogeler)}
        for o in ogeler:
            d = dugum(o["adres"])
            o.update({"kimlik": d, "tur": tur, "kanallar": [yol.split("/")[-1]], "tarih_ham": None,
                      "liste_resmi": o.pop("ikon", None)})
            kayitlar.setdefault(d, o)

    # 4) Öğe sayfaları
    hepsi = list(kayitlar.values())
    print(f"[öğe sayfaları] {len(hepsi)}", flush=True)
    for i, o in enumerate(hepsi, 1):
        metin = sayfa_getir(o["adres"], onbellek)
        if metin is None:
            o["durum"] = "alınamadı"
            continue
        if o["tur"] == "haber":
            c = haber_coz(metin) or duragan_coz(metin)
        elif o["tur"] == "album":
            c = album_coz(metin)
        else:
            c = duragan_coz(metin)
        if not c:
            o["durum"] = "ayrıştırılamadı"
            continue
        o["baslik"] = c["baslik"] or o.get("baslik_liste")
        if o.get("baslik_liste") and o["baslik_liste"] == o["baslik"]:
            o.pop("baslik_liste")
        o["tarih_ham"] = c["tarih_ham"] or o.get("tarih_ham")
        o["tarih"] = tarih_iso(o["tarih_ham"])
        o["gorseller"] = c["gorseller"]
        # Dizin ikonu / liste küçük resmi sayfada yoksa ayrıca kaydedilir.
        if o.get("liste_resmi") and gorsel_mi(o["liste_resmi"]):
            asil = asil_adres(o["liste_resmi"])
            if all(g["adres"] != asil for g in o["gorseller"]):
                o["gorseller"].append({"adres": asil, "nereden": "liste_ikonu",
                                       "gorulen_boylar": [urllib.parse.urlsplit(o["liste_resmi"]).path]})
        for g in o["gorseller"]:
            iz = kaynak_izi(g["adres"])
            if iz:
                g["kaynak_izi"] = iz
        o["dis_gorseller"] = c["dis_gorseller"]
        o["video"] = c["video"]
        if c.get("metin_kaynak_izi"):
            o["metin_kaynak_izi"] = c["metin_kaynak_izi"]
        o["durum"] = "tarandı"
        if i % 25 == 0:
            print(f"  {i}/{len(hepsi)}", flush=True)

    # Albümün sayfadan sayılan foto sayısı
    for o in hepsi:
        if o["tur"] == "album":
            o["album_foto_sayisi_sayilan"] = len(o.get("gorseller", []))

    for kanal in list(arsiv):
        ilgili = [o for o in hepsi if kanal in o["kanallar"] or (kanal in ("kombina", "magaza") and o["tur"] == kanal)]
        arsiv[kanal]["gorsel_sayisi"] = sum(len(o.get("gorseller", [])) for o in ilgili)

    eski = json.loads(ENVANTER.read_text(encoding="utf-8")) if ENVANTER.exists() else {}
    eski_gorsel = {g["adres"]: g for o in eski.get("ogeler", []) for g in o.get("gorseller", [])}
    for o in hepsi:                 # önceki indirme ölçümlerini koru
        for g in o.get("gorseller", []):
            for k in ("dosya", "g", "y", "bayt", "exif", "fark_ozeti", "indirme", "indirilen_adres"):
                if k in eski_gorsel.get(g["adres"], {}):
                    g[k] = eski_gorsel[g["adres"]][k]

    tum_tarih = sorted(filter(None, (o.get("tarih") for o in hepsi)))
    veri = {
        "_dosya": "ESK (Sayı 08) — esk.gov.tr görsel envanteri",
        "_tarih": time.strftime("%Y-%m-%d"),
        "_yontem": ("galeri_tara.py tara: liste sayfaları → öğe sayfaları; her öğede başlık sayfanın "
                    "h1'inden harfi harfine (boşluklar teke indirildi), tarih sayfadaki tarih alanından; "
                    "görsel adresleri boy eki atılmış asıl dosya (ad.jpg). İndirilenlerde piksel ve bayt ölçüldü."),
        "_ag": {"user_agent": UA, "aralik_sn": ARALIK},
        "arsiv": arsiv,
        "ozet": {"oge": len(hepsi),
                 "gorsel": sum(len(o.get("gorseller", [])) for o in hepsi),
                 "en_eski": tum_tarih[0] if tum_tarih else None,
                 "en_yeni": tum_tarih[-1] if tum_tarih else None,
                 "html_istek_toplam": eski.get("ozet", {}).get("html_istek_toplam", 0) + SAYAC["html_istek"],
                 "gorsel_istek_toplam": eski.get("ozet", {}).get("gorsel_istek_toplam", 0),
                 "indirilen": sum(1 for o in hepsi for g in o.get("gorseller", []) if g.get("dosya"))},
        "ogeler": sorted(hepsi, key=lambda o: (o.get("tarih") or "0000", o["kimlik"]), reverse=True),
    }
    ENVANTER.write_text(json.dumps(veri, ensure_ascii=False, indent=1), encoding="utf-8")
    print(json.dumps(veri["arsiv"], ensure_ascii=False, indent=1))
    print(json.dumps(veri["ozet"], ensure_ascii=False))


# ── BAŞLIKTAN EKSEN PUANI ──────────────────────────────────────────────────
# Kısa liste yalnız İNDİRME önceliği için: kareyi seçen göz, başlık değil.
# Kalıplar kucult() edilmiş başlığa uygulanır; kurumun adı önce silinir,
# yoksa her başlık "süt" ve "et" içerir.
KURUM_ADI = re.compile(r"et ve (?:süt|balık) kurum\S*|et ve balık ürünleri\S*|\besk\b")
EKSEN = {
    "ithalat": r"\bithal|\bgemi|\bliman|karantina|güney amerika|brezilya|uruguay|kolombiya|macaristan|avrupa'?dan",
    "teslim": r"teslim|dağıt|üreticilere|üreticiye|besicilere|besiciye|çiftçilere|çiftçiye|ulaştırıl|verilmeye",
    "hayvan": r"besilik|\bbesi\b|besici|damızlık|\bdana|sığır|buzağı|\btosun|\bdüve|\bkoyun|\bkuzu|küçükbaş|büyükbaş|\bhayvan(?!cılık)",
    "kurbanlik": r"\bkurban|satılamayan",
    "sut": r"\bsüt|tereyağ|\bkrema|peynir|yoğurt|\bayran",
    "kesimhane": r"\bkesim|mezbaha|parçala|kasap|karkas|et işleme|kırmızı et",
    "soguk_depo": r"soğuk|\bdepo|dondur|donuk",
    "magaza": r"mağaza|satış noktas|\bmarket|indirim|tüketici|vatandaş|ramazan|kıyma|kuşbaşı|fiyat|uygun|ucuz|\bsatış|\bsatışa",
    "pazar": r"hayvan pazar|\bpazar(?!tesi|lama)|\bborsa",
    "ciftci": r"üretici|besici|çiftçi|sözleşme|gelir garantili|\bproje|\balım|satın al|kooperatif|\bbirlik",
    "kombina": r"kombina|\btesis|fabrika|hizmete|üretime başla|açılış|açıldı|temel|\bişletme",
}
PROTOKOL = (r"ziyaret|toplantı|\bkurul|tören|bayramlaş|kutla|kutlu olsun|tebrik|\banma|başsağlığı|vefat|taziye|"
            r"turnuva|futbol|voleybol|basketbol|\bmaç|şampiyon|eğitim|seminer|sempozyum|çalıştay|konferans|"
            r"\bpanel|kariyer|\bfuar|protokol|ödül|plaket|iftar|yemeğ|personel|emekli|komisyon|tbmm|kongre|zirve|"
            r"\bbakan|\bvali|büyükelçi|heyet|\batama|hayırlı olsun|mesaj|kandil|bayramınız|anıyoruz|"
            r"\bgün(?:ü)?\b|haftası|kampanya|bağış|fidan|sertifika|belge|denetim|açıklama|röportaj|programı")
GUCLU = {"ithalat", "teslim", "kurbanlik", "sut", "kesimhane", "soguk_depo", "magaza", "pazar"}


def eksen_puani(baslik):
    t = KURUM_ADI.sub(" ", kucult(baslik))
    etiket = [k for k, desen in EKSEN.items() if re.search(desen, t)]
    protokol = sorted(set(m.group(0).strip() for m in re.finditer(PROTOKOL, t)))
    puan = sum(2 if k in GUCLU else 1 for k in etiket) - (2 if protokol else 0)
    return etiket, protokol, puan


# ── İNDİR ──────────────────────────────────────────────────────────────────
# Görsel olmayan dosyalar adından: belge, logo, afiş. Eleme kaydı tutulur.
# "erzincan_SERTIFAKA.jpg" (yazım hatası) ve "NISSERT_page-0001.jpg" (belgelendirme
# kuruluşunun adı) "sertifika" kalıbından kaçtı — ikisi de belge taraması.
BELGE_ADI = re.compile(r"iso|tse|sertifika|sertifaka|nissert|page-\d|belge|helal|logo|afis|banner|kapak|ilan|"
                       r"duyuru|tablo|liste|infografik|ekran_goruntusu|screenshot|qr|kunye|plaket")
# Başka kurum/ajans izi taşıyan dosya adları — künye ESK olamaz, ayrı işaretlenir.
# "anadolu" TEK BAŞINA ajans değildir: "dogu-anadolu-kirmizisi" (sığır ırkı) ve
# "ANADOLU_KOYUNU" yanlış alarm verdi (ölçüldü). AA yalnız kendi ad kalıplarıyla.
STOK_ADI = re.compile(r"shutterstock|istock|gettyimages|getty_|depositphotos|dreamstime|adobestock|123rf|alamy|"
                      r"freepik|pexels|unsplash|pixabay")
AJANS_ADI = re.compile(r"(?:^|[_\-\s])(?:iha|dha|ajans|reuters|afp)(?:[_\-\s\d]|$)")
UUID = re.compile(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")


def dosya_kucult(ad):
    """CMS dosya adları ASCII'ye çevrilmiş (Ağrı → Agri). Türkçe küçültme
    burada TERS tuzak: kucult("ADANA_ISO9001") = "adana_ıso9001" ve "iso"
    kalıbı tutmaz. Önce kucult, sonra ı → i (ASCII adda noktasız ı yok)."""
    return kucult(ad).replace("ı", "i")


def kaynak_izi(adres):
    """Dosya ADINDAN başka bir yayın kaynağının izi. Kesin hüküm değil, bayrak:
    künyeyi ESK'ye bağlamadan önce kareye bakılır, gerekirse elenir.
      · X/Twitter medya kimliği (15 karakter, E/F/G/H ile başlar, 10. sırada "A":
        G-32YDTWkAAPB1C, G-jw2HGW4AE_O27)
      · Facebook/Instagram CDN adı (605116313_1302345538382942_..._n.jpg)
      · Anadolu Ajansı abone adı (AA-20260212-40530091-...), aa.com.tr web adı
        (thumbs_b_c_<md5>.jpg) ve haber sitesi kalıbı (...-aa-1808575_2.jpg)
      · DHA/İHA web adı (..._5665_dhaphoto9.jpg)
      · İHA abone kod biçimi OLASI (AW644733_01.jpg: "AW" + 6 hane + _sıra; tarih
        öneki silinmiş olabilir). Doğrulanmadı; 15294 Yozgat süt haberinin 9 karesi
        ve metni ajans dilinde — bayrak, kesin hüküm değil
      · stok ajansı (shutterstock_63293239.jpg)
      · haber sitesi bağlantı adı (tire ile en az 5 kelime + _sayı)
      · başka sitenin yükleme adı: slug + "-GG-AA-YYYY-" + 8 hane
        (a_0008_2021-kurban-kampanyasi-fotograf-secki-90-20-07-2021-34466614.jpg:
        14676'daki 800 px kareler Kızılay kampanya seçkisinden indirilmiş görünüyor)
      · 32/40 haneli karma ad; ekran görüntüsü
    UUID adlar (iPhone/WhatsApp paylaşımı) bayrak DEĞİL."""
    ad = urllib.parse.unquote(adres.rsplit("/", 1)[-1])
    kok = re.sub(r"(?:\+\d+)?\.[A-Za-z0-9]+$", "", ad)
    k = dosya_kucult(kok)
    if UUID.match(k) or re.match(r"\d{4}-\d{2}-\d{2}-photo-\d+", k):
        return None                      # telefon/WhatsApp dışa aktarım adı
    if re.fullmatch(r"[EFGH][A-Za-z0-9_-]{8}A[AEIMQUYcgkosw048][A-Za-z0-9_-]{4}", kok):
        return "x_twitter_medya_kimligi"
    if re.fullmatch(r"\d{6,}_\d{6,}_\d{6,}_[no]", kok):
        return "facebook_instagram_cdn"
    if re.match(r"AA-\d{8}-", ad):
        return "anadolu_ajansi_abone_dosyasi"
    if re.fullmatch(r"thumbs_[a-z]_c_[0-9a-f]{32}", k) or re.search(r"-aa-\d{5,}", k):
        return "anadolu_ajansi_web_adi"
    if re.fullmatch(r"(?:19|20)\d{6}_2_\d{6,}_\d{6,}", k):
        return "anadolu_ajansi_eski_ad"     # 20161106_2_19969300_15746022.jpg
    if re.search(r"dhaphoto|ihaphoto", k):
        return "dha_iha_web_adi"
    if re.fullmatch(r"(?:(?:19|20)\d{6})?AW\d{6}_\d{2}", kok):
        return "iha_kod_bicimi_olasi"
    if STOK_ADI.search(k):
        return "stok_ajansi"
    if re.search(r"ekran_goruntusu|screenshot|screen_shot", k):
        return "ekran_goruntusu"
    if AJANS_ADI.search(k):
        return "ajans_adi"
    if re.fullmatch(r"[0-9a-f]{32}|[0-9a-f]{40}", k):
        return "karma_ad_haber_sitesi_olasi"
    if re.search(r"-\d{2}-\d{2}-(?:19|20)\d{2}-\d{8}(?:_\d+)?$", k):
        return "baska_site_yukleme_adi"
    if re.fullmatch(r"[a-z]+(?:-[a-z]+){4,}(?:-?\d+)?(?:_\d+)*", k):
        return "haber_sitesi_baglanti_adi"
    return None


def guvenli_dosya_adi(adres, cakisan=frozenset()):
    """galeri_ham/ adı: <düğüm>_<ad>. Aynı düğümde aynı ad başka klasörde de
    varsa (pics/ + icons/, xpics/ + pics/) ve bu adres xpics/ değilse klasör
    adı araya girer: <düğüm>_<klasör>_<ad>. İlk koşuda bu ayrım yoktu; 8 dosya
    üzerine yazıldı ve yeniden indirildi (galeri_NOTLAR.md)."""
    p = urllib.parse.urlsplit(adres)
    parcalar = urllib.parse.unquote(p.path).split("/")
    node = parcalar[3] if len(parcalar) > 3 else "x"
    klasor = parcalar[4] if len(parcalar) > 5 else ""
    ad = re.sub(r"[^A-Za-z0-9._-]+", "_", parcalar[-1])
    if (node, ad) in cakisan and klasor != "xpics":
        return f"{node}_{klasor}_{ad}"
    return f"{node}_{ad}"


def cakisan_adlar(veri):
    sayac = {}
    for o in veri["ogeler"]:
        for g in o.get("gorseller", []):
            parcalar = urllib.parse.unquote(urllib.parse.urlsplit(g["adres"]).path).split("/")
            if len(parcalar) > 5:
                anahtar = (parcalar[3], re.sub(r"[^A-Za-z0-9._-]+", "_", parcalar[-1]))
                sayac.setdefault(anahtar, set()).add(g["adres"])
    return frozenset(k for k, v in sayac.items() if len(v) > 1)


def _pil():
    try:
        from PIL import Image  # noqa: F401
    except ImportError:          # -I ile kullanıcı site-packages kapalı; yalnız onu ekle
        sys.path.append(site.getusersitepackages())
    from PIL import Image, IptcImagePlugin
    return Image, IptcImagePlugin


def olc(dosya):
    """Piksel, bayt, EXIF/IPTC/XMP künye alanları ve fark özeti (dHash)."""
    Image, IptcImagePlugin = _pil()
    ham = dosya.read_bytes()
    sonuc = {"bayt": len(ham)}
    with Image.open(dosya) as im:
        sonuc["g"], sonuc["y"] = im.size
        exif = {}
        try:
            e = im.getexif()
            for etiket, ad in ((271, "marka"), (272, "model"), (305, "yazilim"), (306, "tarih"),
                               (315, "sanatci"), (33432, "telif"), (270, "aciklama")):
                if e.get(etiket):
                    exif[ad] = str(e.get(etiket)).strip("\x00 ").strip()[:200]
            ifd = e.get_ifd(0x8769)
            if ifd.get(36867):
                exif["cekim"] = str(ifd.get(36867))
        except Exception:
            pass
        try:
            iptc = IptcImagePlugin.getiptcinfo(im) or {}
            for (a, b), ad in (((2, 80), "iptc_yazar"), ((2, 110), "iptc_kredi"), ((2, 115), "iptc_kaynak"),
                               ((2, 116), "iptc_telif"), ((2, 120), "iptc_aciklama")):
                v = iptc.get((a, b))
                if v:
                    v = v[0] if isinstance(v, list) else v
                    exif[ad] = v.decode("utf-8", "replace")[:200]
        except Exception:
            pass
        xmp = re.findall(rb"<(photoshop:Credit|photoshop:Source|dc:creator|dc:rights|xmpRights:WebStatement)[^>]*>(.*?)</\1>",
                         ham[:300000], re.S)
        for ad, deger in xmp:
            metin = re.sub(r"<[^>]+>", " ", deger.decode("utf-8", "replace"))
            metin = re.sub(r"\s+", " ", metin).strip()
            if metin:
                exif["xmp_" + ad.decode().split(":")[1]] = metin[:200]
        if exif:
            sonuc["exif"] = exif
        k = im.convert("L").resize((9, 8))
        px = list(k.getdata())
        bit = "".join("1" if px[r * 9 + c] > px[r * 9 + c + 1] else "0" for r in range(8) for c in range(8))
        sonuc["fark_ozeti"] = f"{int(bit, 2):016x}"
    return sonuc


def indirilecekler(veri):
    """İndirme sırası. Kombina ve mağaza sayfaları her zaman önce; sonra tek
    bir puan sırası: başlık eksen puanı, elle eklenene +3, albüme +1.
    Kısa listeye giriş: kombina/mağaza, elle eklenen, puanı >=1 albüm,
    puanı >=2 haber. Elle çıkarılan hiç girmez."""
    sira = []
    for o in veri["ogeler"]:
        if o.get("durum") != "tarandı":
            continue
        etiket, protokol, puan = eksen_puani(o.get("baslik"))
        o["eksen"], o["protokol_isareti"], o["eksen_puani"] = etiket, protokol, puan
        if o["kimlik"] in INDIRME_CIKAR:
            continue
        ek = o["kimlik"] in INDIRME_EK
        if o["tur"] in ("kombina", "magaza"):
            oncelik = 100
        elif ek or (o["tur"] == "album" and puan >= 1) or puan >= 2:
            oncelik = puan + (3 if ek else 0) + (1 if o["tur"] == "album" else 0)
        else:
            continue
        tarih = int((o.get("tarih") or "0000-00-00").replace("-", ""))
        sira.append((-oncelik, -tarih, o))
    sira.sort(key=lambda x: x[:2])
    return [x[2] for x in sira]


# Kısa listeyi elle düzeltmek için (düğüm kimlikleri). Başlıklar okunarak
# dolduruldu; gerekçe yanında.
INDIRME_EK = {
    "14973",   # Yenilenen Sincan Kombinamızda Üretim Hızla Devam Ediyor — üretim içi
    "12795",   # Sivas Kombinası Hizmete Açıldı
    "12585",   # (albüm) Sivas Et Entegre Tesisi Törenle Devredildi — tesis görünür mü
    "12072",   # (albüm, 84 kare) Denizli Et Kombinası Açılış Töreni — örneklem
    "15540",   # Koyun etinden şarküteri üretimine başladı — üretim hattı
    "16372",   # Beyaz et ihracatı — Erzincan tavuk, sevkiyat
    "15989",   # Deprem bölgesinde çalışmalar — depremzede hayvan alımı
    "15983",   # Deprem bölgelerindeki üreticilerimizin yanındayız
    "16234",   # Genel Müdür Brezilya'da — ihracatçı tesis/hayvan olabilir
    "14243",   # Erzurum'da Canlı Hayvan Pazarı Kuruldu — pazar (ajans olabilir)
    "15339",   # Kurban Bayramı Mesaisi — kombinalarda kurban kesimi (öne alındı)
    "14235",   # Kızılay vekaletle kurban, ESK iş birliği — kesim (öne alındı)
}
INDIRME_CIKAR = {
    # Bakan/Bakanlık açıklamaları: kare Bakanlık basınının, konu ESK'nin işi değil
    "12970", "13027", "13572", "14420", "15529", "16060", "15497", "15198",
    "14161", "16649", "17065",
    # Genel sektör hikâyesi (Haberler akışı, ajans fotoğrafı): ESK'nin işi değil
    "14288", "14207", "14242", "14297", "14488", "14993", "15095", "15093", "15373",
    "14994",   # Van'da selde hayvanları ölen çiftçilere küçükbaş — DHA kareleri (dhaphoto)
    "13825",   # Süt üretimi istatistiği — sektör haberi
    # Kutlama/dilek; albümü ayrıca taranan haber (aynı kareler)
    "13030", "15543",
    "15303",   # albüm = 15294 haberinin aynı dosyaları (AW644733_0N.jpg)
}
OGE_BASINA = 14          # tek öğeden en çok bu kadar görsel (eşit aralıklı örnek)
OGE_TAVAN = {"12585": 8, "11652": 8, "12917": 6, "16784": 12, "15643": 12,
             "16789": 4,   # albüm 16789 = 16469 haberinin yeniden adlandırılmış kopyası olabilir; 4 kare yoklama
             "15325": 5,   # haber 15325 ile albüm 15329 kısmen aynı kareler
             "14243": 6,   # sektör haberi; ajans karesi olabilir
             "15866": 4, "15860": 3, "15556": 3}   # sözleşmeli besicilik anlatım toplantıları: protokol ağırlıklı


def ornekle(liste, n):
    if len(liste) <= n:
        return liste
    adim = (len(liste) - 1) / (n - 1)
    return [liste[round(i * adim)] for i in range(n)]


def indir(onbellek, tavan):
    veri = json.loads(ENVANTER.read_text(encoding="utf-8"))
    HAM.mkdir(exist_ok=True)
    zaten = sum(1 for o in veri["ogeler"] for g in o.get("gorseller", [])
                if (g.get("indirme") or "").startswith(("indirildi", "hata")))
    kalan = tavan - zaten
    cakisan = cakisan_adlar(veri)
    print(f"önceki indirme denemesi: {zaten}; kalan tavan: {kalan}", flush=True)
    for o in indirilecekler(veri):
        adaylar = []
        for g in o.get("gorseller", []):
            ad = dosya_kucult(urllib.parse.unquote(g["adres"].rsplit("/", 1)[-1]))
            if BELGE_ADI.search(ad):
                g["indirme"] = g.get("indirme") or "atlandı: adı belge/logo/afiş diyor"
                continue
            adaylar.append(g)
        for g in ornekle(adaylar, OGE_TAVAN.get(o["kimlik"], OGE_BASINA)):
            if g.get("dosya") or (g.get("indirme") or "").startswith(("indirildi", "hata")):
                continue
            if kalan <= 0:
                break
            hedef = HAM / guvenli_dosya_adi(g["adres"], cakisan)
            denenecek = [g["adres"]] + [mutlak(b) for b in sorted(
                g.get("gorulen_boylar", []), key=lambda b: (".p" not in b, ".t" in b)) if mutlak(b) != g["adres"]]
            for adres in denenecek:
                kod, tur, govde, son = istek(adres)
                SAYAC["gorsel_istek"] += 1
                kalan -= 1
                if kod == 200 and tur.startswith("image/") and govde:
                    hedef.write_bytes(govde)
                    g["dosya"] = hedef.name
                    g["indirilen_adres"] = adres
                    g["indirme"] = "indirildi" if adres == g["adres"] else "indirildi: asıl yok, ekli boy"
                    try:
                        g.update(olc(hedef))
                    except Exception as e:
                        g["indirme"] += f" (ölçülemedi: {e!r})"
                    break
                g["indirme"] = f"hata {kod} {tur[:40]}"
                if kalan <= 0:
                    break
            print(f"  {o['kimlik']} {g.get('indirme')} {g.get('g')}x{g.get('y')} {hedef.name}", flush=True)
        if kalan <= 0:
            print("tavan doldu", flush=True)
            break
    veri["ozet"]["indirilen"] = sum(1 for o in veri["ogeler"] for g in o.get("gorseller", []) if g.get("dosya"))
    veri["ozet"]["gorsel_istek_toplam"] = veri["ozet"].get("gorsel_istek_toplam", 0) + SAYAC["gorsel_istek"]
    veri["ozet"].pop("istek_indir", None)
    ENVANTER.write_text(json.dumps(veri, ensure_ascii=False, indent=1), encoding="utf-8")
    print(json.dumps(veri["ozet"], ensure_ascii=False), flush=True)


# ── PAFTA (yalnız bakış için; depo dışına yazılır) ─────────────────────────
def _yazi_tipi(boy):
    from PIL import ImageFont
    for yol in ("/System/Library/Fonts/Supplemental/Arial.ttf", "/Library/Fonts/Arial Unicode.ttf",
                "/System/Library/Fonts/Supplemental/Arial Unicode.ttf"):
        try:
            return ImageFont.truetype(yol, boy)
        except Exception:
            continue
    return ImageFont.load_default()


def hamming(a, b):
    return bin(int(a, 16) ^ int(b, 16)).count("1")


def pafta(onbellek, sutun=4, satir=4, kenar=360):
    """Temas paftası: 4×4 kare, altında etiket, düğüm, piksel, tarih, başlık.
    Fark özeti (dHash) 6 bitten az ayrışan kare önceki eşinin etiketiyle
    kırmızı işaretlenir — aynı sahnenin yinelenmesini görmek için."""
    Image, _ = _pil()
    from PIL import ImageDraw
    veri = json.loads(ENVANTER.read_text(encoding="utf-8"))
    hedef = onbellek.parent / "paftalar"
    hedef.mkdir(parents=True, exist_ok=True)
    kareler = [(o, g) for o in veri["ogeler"] for g in o.get("gorseller", []) if g.get("dosya")]
    f1, f2 = _yazi_tipi(17), _yazi_tipi(14)
    harita, n, gorulen = {}, sutun * satir, []
    for p in range(0, len(kareler), n):
        no = p // n + 1
        tuval = Image.new("RGB", (sutun * kenar, satir * (kenar + 44)), "white")
        ciz = ImageDraw.Draw(tuval)
        for i, (o, g) in enumerate(kareler[p:p + n]):
            etiket = f"P{no:02d}-{i + 1:02d}"
            es = None
            if g.get("fark_ozeti"):
                for onceki_etiket, onceki_ozet in gorulen:
                    if hamming(onceki_ozet, g["fark_ozeti"]) <= 6:
                        es = onceki_etiket
                        break
                gorulen.append((etiket, g["fark_ozeti"]))
            harita[etiket] = {"dosya": g["dosya"], "oge": o["kimlik"], "baslik": o.get("baslik"),
                              "tarih": o.get("tarih"), "g": g.get("g"), "y": g.get("y"),
                              "kaynak_izi": g.get("kaynak_izi"), "es": es}
            x, y = (i % sutun) * kenar, (i // sutun) * (kenar + 44)
            try:
                with Image.open(HAM / g["dosya"]) as im:
                    im = im.convert("RGB")
                    im.thumbnail((kenar - 6, kenar - 6))
                    tuval.paste(im, (x + 3 + (kenar - 6 - im.width) // 2, y + 3 + (kenar - 6 - im.height) // 2))
            except Exception:
                pass
            ust = f"{etiket} {o['kimlik']} {g.get('g')}x{g.get('y')}" + (f" ≈{es}" if es else "") + \
                  (f" !{g['kaynak_izi'][:12]}" if g.get("kaynak_izi") else "")
            ciz.text((x + 4, y + kenar), ust, fill="red" if (es or g.get("kaynak_izi")) else "black", font=f1)
            ciz.text((x + 4, y + kenar + 21), ((o.get("tarih") or "") + " " + (o.get("baslik") or ""))[:46],
                     fill="black", font=f2)
        tuval.save(hedef / f"P{no:02d}.jpg", quality=85)
    (hedef / "pafta_haritasi.json").write_text(json.dumps(harita, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{len(kareler)} kare, {(len(kareler) + n - 1) // n} pafta → {hedef}")


# ── ÖNERİ ──────────────────────────────────────────────────────────────────
# Seçim GÖZLE yapıldı (paftalar + tek tek açılan kareler). Künye alanları
# (başlık, tarih, sayfa, adres) burada YAZILMAZ; envanterden okunur.
# (dosya, öbek, gerekçe — iç not, yayımlanmaz)
SECIM = [
    ('16469_Basliksiz-1.jpg', 'ithalat', 'limanda hayvan taşıma gemisi, rıhtımda tırlar; gündüz, insansız; dosya adı "Başlıksız-1" (düzenlenmiş kare)'),
    ('16469_ESK_9396.jpg', 'ithalat', 'gemi rampasından tıra yüklenen danalar, işçi; rıhtım'),
    ('16469_1bbcb369-01c7-4ae6-a8a6-8f4df5eb7e19.jpg', 'ithalat', 'gece, ışıklı hayvan gemisi önünde tır dizisi ve görevliler; geniş kadraj'),
    ('16469_ESK_9356.jpg', 'ithalat', 'gece, ışıklı gemi önünde tır ve görevliler'),
    ('16469_ESK_9409.jpg', 'ithalat', 'danalar gemi koridorundan/rampadan iniyor, görevli; dikey 959x1440 — en güçlü'),
    ('13045_IMG-20170603-WA0008.jpg', 'ithalat', 'limanda hayvan gemisi önünde kamyonlar; WhatsApp karesi (IMG-20170603-WA0008), 1280x720'),
    ('16469_ESK_9402.jpg', 'teslim', 'tır kasasında ithal besilik danalar (Hereford tipi) yukarıdan; dikey 961x1440'),
    ('16469_fee02215-1abe-4313-b93f-50eef4ef5dfa.jpg', 'teslim', 'tır kasasında danalar, mavi kasa 1440x699'),
    ('16469_ESK_9412.jpg', 'teslim', 'yeşil ESK yelekli görevli belge kontrol ediyor, arkada danalı tır; liman'),
    ('15983_6a9b30af-5a2d-418b-b7ba-57b60b463328.jpg', 'alim', 'gece, deprem bölgesinde koyunlar rampadan tıra yükleniyor, görevli; dikey telefon karesi'),
    ('15983_b8313f67-0bfc-4d3a-9876-fc46e0b20ca7.jpg', 'alim', 'deprem bölgesinde üretici ağılında koyunlar, insansız'),
    ('15983_de691eae-1aea-48f5-a713-21a4d19e4e81.jpg', 'alim', "ahırda sığırlar arasında telefonla kayıt tutan görevliler (deprem bölgesinde üreticiden alım); P07-03'ün X adı taşımayan büyük hâli"),
    ('15983_5f6084a7-f92a-4b8a-8f0a-cb04116b0a4a.jpg', 'alim', 'gece, battaniyeli sığır tıra yükleniyor, köylüler ve görevliler'),
    ('15339_2b600af5-26de-448d-b322-406564b460f1.jpg', 'kurban', 'parçalama hattı, bant, karkaslar, bone takmış işçiler'),
    ('15339_8fbc2058-2836-46d3-a830-1e219623a0fa.jpg', 'kurban', 'kesimhanede asılı karkas sırası, boneli görevliler'),
    ('15339_bff5a082-ff11-42cf-9c3b-c042ac7b655b.jpg', 'kurban', 'parçalama masalarında yeşil önlüklü işçiler, önde kurban payı kutuları'),
    ('15329_ISCI1415.jpg', 'kurban', 'konserve hattında iki işçi kadın kuşbaşı dolduruyor; dosya öneki ISCI (ESK_ değil) — ortak Kızılay etkinliği, fotoğrafçı Kızılay tarafından olabilir'),
    ('15329_ISCI1494.jpg', 'kurban', '"Kurban payı" konserve kutuları yakın plan; dosya öneki ISCI (ESK_ değil) — ortak Kızılay etkinliği, fotoğrafçı Kızılay tarafından olabilir'),
    ('15329_ISCI1564.jpg', 'kurban', 'konserve salonu geniş, masalarda işçiler; dosya öneki ISCI (ESK_ değil) — ortak Kızılay etkinliği, fotoğrafçı Kızılay tarafından olabilir'),
    ('14676_933a1dfc-afca-4c97-95f6-a1831eec2162.jpg', 'kurban', 'açık padokta sığırlar, dağ fonu; kurban haberi'),
    ('14973_ESK_6323.jpg', 'kesimhane', 'parçalama salonunda kasap masada et ayırıyor'),
    ('14973_ESK_6281.jpg', 'isleme', 'kıyma kapları bantta, arkada işçiler; dikey, protokol yok'),
    ('14973_ESK_6244.jpg', 'isleme', 'yenilenen Sincan işleme salonu, paslanmaz makineler, insansız'),
    ('15989_2ecaeaeb-5e69-4aa2-bec7-79ecf54b5a0a.jpg', 'soguk_depo', 'işçi transpalet ile ESK kolileri taşıyor, depo/sevkiyat alanı; dikey'),
    ('15989_f6277d80-3669-416f-ba95-2fd7ddd674c3.jpg', 'sevkiyat', 'ESK logolu frigorifik kamyona koli yükleyen işçiler (deprem bölgesine sevkiyat)'),
    ('16889_DSC_0269.jpg', 'sut', 'rafta tereyağı/peynir/ayran — ESK süt ürünleri satışta'),
    ('14911_TEREYAG1.jpg', 'sut', 'ESK tereyağı ürün fotoğrafı (stüdyo)'),
    ('16890_ESK_4814.jpg', 'magaza', 'KOOP markette ESK logolu soğutmalı reyon, raf dolu; insansız'),
    ('16890_WhatsApp_Image_2025-02-28_at_11_34_40.jpg', 'magaza', 'rafta "Dana kuşbaşı 399 TL" fiyat etiketiyle paketli et; dikey 1084x1440 (P02-05 ile aynı kare)'),
    ('16890_WhatsApp_Image_2025-02-28_at_11_34_41.jpg', 'magaza', 'rafta "Dana kıyma 379 TL" etiketli paket kıyma; dikey'),
    ('16889_DSC_0503.jpg', 'magaza', 'yaşlı erkek müşteri sepetle, genç kadın rafta — tüketiciye satış; yüzler kısmen'),
    ('16889_DSC_0501.jpg', 'magaza', 'genç kadın müşteri paketli et rafında, sepetle; "Dana kuşbaşı 399" etiketi'),
    ('16793_WhatsApp_Image_2024-11-14_at_08_54_38.jpg', 'magaza', 'dondurucuda paketli tavuk (Erzincan ürünleri) Trabzon satış noktası; dikey'),
    ('16455_0b79b557-e58f-4c68-a21b-a25c21967203.jpg', 'magaza', 'ESK satış mağazası içi, müşteriler, kırmızı-beyaz reyonlar "Şarküteri"; haber metni "Kaynak: (DHA)" ile bitiyor — kareler UUID adlı telefon paylaşımı ve farklı illerden, ESK’nin kendi kareleri olası; yayından önce teyit'),
    ('16455_9cfe5336-4e09-4994-9c1d-d13839d0f0d1.jpg', 'magaza', 'kasap önlüklü personel tezgâhta paket et veriyor, müşteriler; duvarda ESK yazısı; dikey; haber metni "Kaynak: (DHA)" ile bitiyor — kareler UUID adlı telefon paylaşımı ve farklı illerden, ESK’nin kendi kareleri olası; yayından önce teyit'),
    ('16455_d1a0c3e1-18ab-4e79-a8ad-643f1ce547a4.jpg', 'magaza', 'gece ESK Denizli mağazası cephesi, tabela; haber metni "Kaynak: (DHA)" ile bitiyor — kareler UUID adlı telefon paylaşımı ve farklı illerden, ESK’nin kendi kareleri olası; yayından önce teyit'),
    ('16455_e773a57a-6e61-49c7-b3fa-3c1946799518.jpg', 'magaza', 'et reyonu paketli etle dolu, müşteriler ve tezgâh arkasında personel; haber metni "Kaynak: (DHA)" ile bitiyor — kareler UUID adlı telefon paylaşımı ve farklı illerden, ESK’nin kendi kareleri olası; yayından önce teyit'),
    ('16455_eae4af24-87ba-4bb9-9da1-3d9f7ae7987b.jpg', 'magaza', 'Ramazan kalabalığı mağaza içinde; dikey; haber metni "Kaynak: (DHA)" ile bitiyor — kareler UUID adlı telefon paylaşımı ve farklı illerden, ESK’nin kendi kareleri olası; yayından önce teyit'),
    ('16455_eb3df32c-fd1e-494d-b66c-5542434af98e.jpg', 'magaza', 'yağmurlu gece ESK Sakarya satış kulübesi/kiosk, tabela; haber metni "Kaynak: (DHA)" ile bitiyor — kareler UUID adlı telefon paylaşımı ve farklı illerden, ESK’nin kendi kareleri olası; yayından önce teyit'),
    ('16455_efd1701b-2824-4762-8830-f521f71df61d.jpg', 'magaza', 'et tezgâhı önünde sıra, bariyer; müşteriler; haber metni "Kaynak: (DHA)" ile bitiyor — kareler UUID adlı telefon paylaşımı ve farklı illerden, ESK’nin kendi kareleri olası; yayından önce teyit'),
    ('13782_islem.jpg', 'magaza', '"Et ve Süt Kurumu İzmir Mağazası" cephesi, bayraklar'),
    ('17048_IPEKYOLU_MAGAZA.jpg', 'magaza', '"Et ve Süt Kurumu İncirliova" mağaza cephesi, açılış balonları'),
    ('17047_WhatsApp_Image_2025-07-30_at_14_34_48.jpg', 'magaza', '"Et ve Süt Kurumu İpekyolu Mağazası" cephesi, kırmızı halı'),
    ('16076_DIYARBAKIR_KAYAPINAR_MAGAZA.jpg', 'magaza', '"Kayapınar Satış Mağazası" cephesi (Diyarbakır)'),
    ('10406_Bingol_Magaza.jpg', 'magaza', '"Et ve Süt Kurumu Bingöl Satış Mağazası" kemerli cephe'),
    ('10379_ESK_6075.jpg', 'magaza', 'Adana satış mağazası, tenteli küçük bina'),
    ('15035_Trabzon_Kombina.jpg', 'kombina', 'Trabzon Et Kombinası, ormanlı vadide tesis genel görünüm'),
    ('12758_pics_Sivas_Kombinasi.jpg', 'kombina', '"Et ve Süt Kurumu Sivas Kombina Müdürlüğü" kapısı ve danışma'),
    ('12756_pics_Erzincan_Kombinasi.jpg', 'kombina', 'Erzincan Tavuk Kombinası havadan, kapı ve tesis'),
    ('10240_DJI_0083.jpg', 'kombina', "İstanbul Et İşletme Müdürlüğü havadan (sayfa başlığıyla uyumlu; P16-08'in yazısız hâli)"),
    ('10239_yozgat_sut_isletmesi.jpg', 'kombina', 'Yozgat kapısı, "Yozgat Et Kombinası Müdürlüğü / Yozgat Süt İşletme Müdürlüğü" tabelası, bulutlu gök'),
    ('10238_Van_Et_Kombinasi-3.jpg', 'kombina', 'Van Et Kombinası havadan'),
    ('10237_Sincan_Kombinasi.jpg', 'kombina', 'Sincan Et Kombinası ve satış mağazası havadan (kombina sayfası)'),
    ('10236_pics_Sakarya_Kombinasi.jpg', 'kombina', '"Sakarya Kombina Müdürlüğü" kapısı (kombina sayfası) — 14 işyerinin her biri bir kare'),
    ('10235_Erzurum_Kombinasi.jpg', 'kombina', 'Erzurum Et Kombinası havadan, yayla fonu (kombina sayfası; P23-05 ile aynı kare)'),
    ('10234_pics_Diyarbakir_Kombinasi.jpg', 'kombina', '"Diyarbakır Kombina Müdürlüğü" kapısı'),
    ('10233_pics_Denizli_Kombinasi.jpg', 'kombina', '"Et ve Süt Kurumu Denizli Kombinası" kapısı ve yükleme rampaları'),
    ('10232_Bingol_Kombinasi.jpg', 'kombina', '"Bingöl Kombina Müdürlüğü" kapısı'),
    ('10231_Agri_Kombinasi.jpg', 'kombina', '"Ağrı Kombina Müdürlüğü" kapısı, karlı'),
    ('10230_pics_Adana_Kombinasi.jpg', 'kombina', 'Adana kombinası kapısı, palmiyeler'),
]
KUCUK_AMA_IYI = [
    ('14676_67161e2f-f086-4e40-9b08-1cdfc17bad1f.jpg', 'kurban', 'gölgelikli padokta sığırlar (1024x504)'),
    ('15989_89ecc669-d00b-4bc4-ba1d-1e7357c6008d.jpg', 'kesimhane', 'parçalama salonunda şerit testerede et kesen önlüklü işçi; 1024x768'),
    ('15339_WhatsApp_Image_2022-07-12_at_13_50_14.jpg', 'kesimhane', 'parçalama salonunda masalarda çalışan işçiler (1024x768)'),
    ('14676_WhatsApp_Image_2021-08-03_at_12_08_15_2_.jpg', 'soguk_depo', 'soğuk odada asılı karkas sıraları, beyaz önlüklü görevli (1024x768)'),
    ('16793_WhatsApp_Image_2024-11-14_at_08_54_38_3_.jpg', 'magaza', 'Trabzon: soğutucu dolap süt ürünleri; 1199x1068 (eşik altı)'),
    ('10413_febb96.jpg', 'magaza', 'Erzurum Yakutiye mağazası içi, tezgâh arkasında satış personeli (800x600)'),
]
# (dosya ya da adres, sebep) — örnek; tam eleme listesi pafta notlarında
ELENENLER = [
    ('17209_AA-20260212-40530091-40530089-KOOP_MARKET_VE_ESKNIN_DONUK_KIYMAYA_YONELIK_ISBIRLIGI_YIL_BOYUNCA_DEVAM_EDECEK.jpg', 'AA abone dosyası (AA-20260212-...): kıyma paketleri — künye AA, ESK değil'),
    ('16459_thumbs_b_c_f5537b84f9ef8b2396e038c3e8bea916.jpg', 'aa.com.tr web adı (thumbs_b_c_): eldivenli elde kıyma — künye AA'),
    ('16001_thumbs_b_c_29aec5855a476d365f456fd896abb98a.jpg', 'aa.com.tr web adı: battaniyeler arasında buzağı (deprem) — künye AA'),
    ('15030_20220113_2_51705986_72482760.jpg', "Anadolu Ajansı adı (Yozgat kombina kapısı) — ESK'ye künyelenemez"),
    ('15030_20220113_2_51705986_72482758.jpg', 'Anadolu Ajansı'),
    ('14235_ESK_0708.jpg', '14235: aynı çekimin öteki kareleri Anadolu Ajansı adı taşıyor, künye şüpheli'),
    ('15335_1273_dhaphoto2.jpg', 'DHA/İHA web adı, 650x370'),
    ('14369_et-ve-sut-kurumu-istanbuldaki-ilk-magazasini-acti_2381_dhaphoto2.jpg', "DHA/İHA web adı: tezgâhta müşteriler — ESK'ye künyelenemez"),
    ('14369_et-ve-sut-kurumu-istanbuldaki-ilk-magazasini-acti_2381_dhaphoto5.jpg', 'DHA/İHA web adı: reyonda etiketli et'),
    ('14243_avrupanin-en-buyuk-ve-modern-canli-hayvan-pazari-erzurumda-kuruldu_4479_dhaphoto1.jpg', 'DHA/İHA web adı: Erzurum canlı hayvan pazarı (tek pazar karesi, künye sorunlu)'),
    ('15294_AW644733_01.jpg', '15294 dosya adları İHA abone kod biçiminde (AW644733_NN), metin ajans dilinde — ESK künyesi şüpheli; görsel olarak en iyi süt tesisi karesi'),
    ('15294_AW644733_02.jpg', '15294 İHA kod biçimi olası (AW644733_02) — künye şüpheli; kaşar hamuru karesi güçlü'),
    ('15983_FowuJuhXgAEzRcu.jpg', 'X/Twitter medya kimliği: karlı yolda yürütülen sığırlar — künye şüpheli'),
    ('15556_Ff0fjvHX0AEk3fq.jpg', 'X adı + borsa önünde toplu poz'),
    ('16978_ESK_6734.jpg', 'ahırda yemliğe dizilmiş siyah besi sığırları, insansız; ANCAK Bakanlık projesi etkinliği (Kırsalda Bereket) — kare Bakanlık basınının olabilir, ESK künyesi şüpheli'),
    ('14369_74f8faf9-5bd8-403d-b402-bec4f01500e3.jpg', '14369 haber metni DHA kaynaklı; bu kare DHA adı taşımasa da künye belirsiz'),
    ('15201_shutterstock_63293239.jpg', 'stok ajansı adı (et+domates)'),
    ('12521_shutterstock_49687903.jpg', 'stok ajansı adı: süt sıçraması'),
    ('17192_WhatsApp_Image_2026-01-23_at_10_20_34.jpg', 'stok görünümlü yemek fotoğrafı (tahtada kuşbaşı/kıyma/tereyağı, stüdyo ışığı); PERDER haberi'),
    ('13738_sogutulms_sut.jpg', 'süt sürahisi + inek kolajı, stok görünümlü'),
    ('14219_ESK_0381.jpg', 'mangal, eksen dışı, stok görünümlü'),
    ('13831_kurbanlik.jpg', 'seçilmedi (yedek): kurbanlık koç yakın plan; 13831_kurbanlik.jpg genel ad, ajans görünümlü, köken belirsiz — künye şüpheli'),
    ('15313_1_216_.jpg', 'seçilmedi (yedek): uzun ahırda yemlikte Simental sığırlar, insansız; haber karkas alım fiyatı duyurusu, kare temsilî, köken belirsiz'),
    ('15828_c890bba2-a38b-4bce-839d-2913cf71da28.jpg', 'afiş "Karkas alım fiyatları güncellendi"'),
    ('15459_tarim_kredi-6.jpg', 'afiş "Tarım Kredi marketlerde"'),
    ('13998_ESK_dan_Tuketiciye_Rekor_Et_Satisi_3_Ocak_2020_v2.jpg', 'infografik'),
    ('14137_bb.jpg', 'asılı karkas, köşede ESK logosu bindirilmiş sosyal medya grafiği (14137_bb), kökeni belirsiz'),
    ('12756_erzincan_SERTIFAKA.jpg', 'sertifika (NISSERT)'),
    ('17283_2026-F_2.jpg', 'afiş: "Satılamayan kurbanlıkları ESK alacak" yazılı tasarım'),
    ('10240_Sakarya_Kombinasi.jpg', 'İstanbul sayfasında Sakarya kapısı — yanlış yere konmuş kare'),
    ('10238_01.jpg', 'Van sayfasında Erzurum kapısı — yanlış yere konmuş, küçük'),
    ('10390_Sincan_Kombinasi.jpg', "Sincan havadan görünüm Lodumlu sayfasında (yanlış yerde); aynı kare 10388'de"),
    ('15866_c8a6a9f0-cc87-4149-aa36-d095f4c31b8a.jpg', 'kürsü'),
    ('15643_Sozlesmeli_Besicilik_24_.jpg', 'sahnede sözleşme belgesi takdimi — tören'),
    ('15540_IMG-20221022-WA0010_1_.jpg', 'ürün tanıtım töreni (Bakan heyeti)'),
    ('12795_DSC_9424_2__2.jpg', 'kurdele töreni (Sivas)'),
    ('12795_DSC_8928_2_.jpg', 'tören kalabalığı, besiciler seyirci'),
    ('15116_98086139-a508-4a33-b5d9-a70a9695bf3d.jpg', 'olgunlaştırma odasında gezi grubu (eğitim)'),
    ('11652_20140531_20654_1.jpg', 'yarışma jüri masası'),
    ('15339_WhatsApp_Image_2022-07-12_at_12_57_51.jpg', 'kesimhanede toplu poz (personel+Kızılay)'),
    ('14312_SAYIN_OSMAN_UZUN.jpg', 'makam portresi'),
    ('15603_WhatsApp_Image_2022-10-26_at_11_30_10.jpg', 'TV stüdyosu'),
    ('12758_icons_Sivas_Kombinasi.jpg', 'P22-10 ile aynı kare (pics/icons)'),
    ('14369_istanbul_600px.jpg', 'mağaza cephesi, çok küçük (600x375)'),
    ('12072_EDR_7450.jpg', 'seçilmedi (yedek): açılış günü: kameraman ve heyet kareye giriyor'),
    ('https://www.esk.gov.tr/upload/Node/16789/xpics/Ureticilere_Besilik_Danalar_Teslim_Edilmeye_Basladi_1.jpg', 'albüm kopyası: 16469 haberinin kareleri yeniden adlandırılmış (aynı baytlar) — asıl haber seçildi'),
    ('https://www.esk.gov.tr/upload/Node/15303/xpics/AW644733_04.jpg', 'albüm kopyası: 15294 Yozgat süt haberinin 9 karesi (AW644733_NN, İHA kod biçimi olası)'),
    ('14676_a_0008_2021-kurban-kampanyasi-fotograf-secki-90-20-07-2021-34466614.jpg', 'başka sitenin yükleme adı (Kızılay 2021 kurban kampanyası fotoğraf seçkisi, -GG-AA-YYYY-8 hane eki); 800 px — künye Kızılay olabilir'),
    ('14676_a_0007_2021-kurban-kampanyasi-fotograf-secki-91-20-07-2021-19096033.jpg', 'başka sitenin yükleme adı (Kızılay kampanya seçkisi): Yozgat kombina kapısından çıkan tır, 800 px — künye Kızılay olabilir'),
]

ASCII = str.maketrans("çğıöşüâîûÇĞİÖŞÜÂÎÛ", "cgiosuaiuCGIOSUAIU")
DURAK = {"ve", "et", "süt", "kurumu", "kurumumuz", "ile", "için", "bir", "da", "de", "ın", "in", "nin", "nın",
         "esk", "balık", "the", "olarak", "tarafından", "kurumumuzun", "kurumunun"}


def kimlik_yap(obek, baslik, kullanilan):
    kelimeler = [w for w in re.findall(r"[0-9a-zçğıöşüâîû]+", kucult(baslik or "")) if w not in DURAK][:4]
    taban = "galeri_" + obek + "_" + "_".join(w.translate(ASCII) for w in kelimeler)
    taban = re.sub(r"_+", "_", taban).strip("_")
    n = 1
    while f"{taban}_{n:02d}" in kullanilan:
        n += 1
    kullanilan.add(f"{taban}_{n:02d}")
    return f"{taban}_{n:02d}"


def oneri():
    veri = json.loads(ENVANTER.read_text(encoding="utf-8"))
    dizin = {g["dosya"]: (o, g) for o in veri["ogeler"] for g in o.get("gorseller", []) if g.get("dosya")}
    adres_dizin = {g["adres"]: (o, g) for o in veri["ogeler"] for g in o.get("gorseller", [])}
    kullanilan = set()

    def kayit(dosya, obek, gerekce):
        o, g = dizin[dosya]
        return {"kimlik": kimlik_yap(obek, o.get("baslik"), kullanilan), "obek": obek, "dosya": dosya,
                "adres": g["adres"] if g.get("indirme") == "indirildi" else g.get("indirilen_adres", g["adres"]),
                "kaynak_sayfa": o["adres"], "kaynak_baslik": o.get("baslik"), "tarih": o.get("tarih"),
                "g": g.get("g"), "y": g.get("y"), "bayt": g.get("bayt"), "gerekce": gerekce}

    kareler = [kayit(*s) for s in SECIM]
    kucukler = [kayit(*s) for s in KUCUK_AMA_IYI]
    elenen = []
    for anahtar, sebep in ELENENLER:
        o, g = dizin.get(anahtar) or adres_dizin.get(anahtar) or (None, None)
        elenen.append({"adres": g["adres"] if g else anahtar,
                       "kaynak_baslik": o.get("baslik") if o else None, "sebep": sebep})
    obekler = {}
    for k in kareler:
        obekler[k["obek"]] = obekler.get(k["obek"], 0) + 1
    cikti = {
        "_dosya": "ESK (Sayı 08) — galeri aday önerisi; kaynak esk.gov.tr",
        "_yontem": ("galeri_tara.py: Haberler + Gündem + Foto Galeri + kombina/mağaza sayfaları tarandı "
                    "(gorsel_envanteri.json). Başlıktan eksen puanıyla kısa liste; görseller indirildi, "
                    "paftalarda ve tek tek GÖZLE bakıldı; protokol, logo/afiş, küçük ve yinelenen kareler elendi. "
                    "Künye alanları envanterden okunur, elle yazılmaz. Öbek sayıları: "
                    + ", ".join(f"{k} {v}" for k, v in sorted(obekler.items()))),
        "_kaynak_kurali": ("Altyazı künyedir: kaynak_baslik (haberin/albümün/sayfanın kendi başlığı, harfi "
                           "harfine) + tarih + 'Et ve Süt Kurumu (esk.gov.tr)'. Karede ne görüldüğü yazılmaz. "
                           "gerekce alanı iç nottur, yayımlanmaz. Ajans/başka kurum izi taşıyan kare ESK'ye "
                           "atfedilmez."),
        "kareler": kareler,
        "kucuk_ama_iyi": kucukler,
        "elenenler_ornek": elenen,
    }
    ONERI.write_text(json.dumps(cikti, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{len(kareler)} aday, {len(kucukler)} küçük-ama-iyi, {len(elenen)} elenen örnek; öbekler {obekler}")


def aday_listesi():
    """Başlık puanını göster (indirme öncesi gözden geçirme için)."""
    veri = json.loads(ENVANTER.read_text(encoding="utf-8"))
    for o in indirilecekler(veri):
        print(f"{o['tur'][:6]:6} {o['kimlik']:>6} {o.get('tarih') or '----------'} p{o['eksen_puani']:+d} "
              f"g{len(o.get('gorseller', [])):>3} {','.join(o['eksen'])} | {','.join(o['protokol_isareti'])} | "
              f"{o.get('baslik')}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("komut", choices=["tara", "aday", "indir", "pafta", "oneri"])
    ap.add_argument("--onbellek", type=pathlib.Path,
                    default=pathlib.Path(tempfile.gettempdir()) / "esk_galeri_onbellek")
    ap.add_argument("--tavan", type=int, default=TAVAN)
    a = ap.parse_args()
    if a.komut == "tara":
        tara(a.onbellek)
    elif a.komut == "aday":
        aday_listesi()
    elif a.komut == "indir":
        indir(a.onbellek, a.tavan)
    elif a.komut == "pafta":
        pafta(a.onbellek)
    else:
        oneri()


if __name__ == "__main__":
    main()
