#!/usr/bin/env python3
"""Türkiye Dijital Tarım Atlası — "Uygulamada" kayıtları (11 Aralık 2026).

    python3 -I content/yapay_zeka_dijital_tarim/_raw/atlas_uygulama_uret.py [--canli]

Atlasın beşinci kayıt türü: illerde sahada çalışan ya da çalışmış somut
dijital tarım uygulamaları (dron, uydu, sensör, erken uyarı istasyonu, akıllı
sulama, elektronik küpe, uygulama merkezi, girişim ...). Her kayıt bir
kaynağa dayanır; kaynakta yazmayan bilgi kayda girmez.

KAYIT — `_raw/atlas_uygulamalar.json` › `kayitlar`:
  * `kimlik`: `uyg-<il>-<konu>` (ascii, tekil).
  * `il`: 81 ilden biri (il ızgarası adıyla).
  * `baslik` / `ozet` {tr, en}: okur içindir — kim, ne, nerede, ne zaman.
  * `kurum`: uygulamayı yürüten.
  * `kaynak` {ad, adres, sayfa_basligi, tarih}: dayanak sayfa; `tarih`
    sayfanın (haberin) tarihi, YYYY-AA-GG.
  * `kaynak_turu`: "birincil" (yürüten ya da kamu kurumu) | "haber".
  * `teknoloji`: bölümün dokuz teknoloji kodundan 1-3'ü.
  * `durum`: "uygulamada" | "tamamlandi" | "pilot".
  * `kanit`: kaynaktan harfi harfine destek cümlesi (okura gitmez;
    `--canli` sayfada arar).
  * `erisim`: kaynağın son okunduğu gün.

Dart sabitini `dart_uret.py` yazar (`lib/features/yapay_zeka/data/
yz_atlas_uygulama.g.dart`, bu betiğin `dart_kaynagi()`ıyla);
`dogrula_bolumler.py` kural 22 alanları sınar ve üretilmiş dosyanın güncel
olduğunu denetler. `--canli`: her kaynağı indirir (yalnız GET, genel tarayıcı
kimliği) ve `kanit`ı sayfa metninde arar; ağ gerektirdiği için kural 22'nin
parçası değil.
"""
from __future__ import annotations

import html
import json
import re
import sys
import unicodedata
import urllib.request
from datetime import date
from pathlib import Path

BURASI = Path(__file__).resolve().parent                  # _raw
KOK = BURASI.parent                                        # content/yapay_zeka_dijital_tarim
DEPO = KOK.parents[1]
KAYIT = BURASI / "atlas_uygulamalar.json"
IZGARA = BURASI / "il_izgarasi.json"
CIKIS = DEPO / "lib/features/yapay_zeka/data/yz_atlas_uygulama.g.dart"

TEKNOLOJILER = ("goruntu", "tahmin", "uzaktan", "robotik", "sensor", "dil", "karar", "veri", "genomik")
DURUMLAR = ("uygulamada", "tamamlandi", "pilot")
KAYNAK_TURLERI = ("birincil", "haber")
UA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36"

# Okur metnine girmeyen süreç dili (karar: yayın metni okur içindir).
SUREC_DILI = ("bu tarama", "taramada", "kaynağa göre", "bulunamadı", "yazıldı", "yazılacak", "this scan",
              "according to the source", "not found")


def kayitlar() -> list[dict]:
    if not KAYIT.exists():
        return []
    return json.loads(KAYIT.read_text(encoding="utf-8"))["kayitlar"]


def plakalar() -> dict[str, int]:
    """İl adı → plaka (atlasın ızgarası)."""
    return {v["ad"]: int(p) for p, v in json.loads(IZGARA.read_text(encoding="utf-8")).items()}


def sirali(k: list[dict]) -> list[dict]:
    """Plaka, sonra en yeni önce, sonra kimlik."""
    p = plakalar()
    return sorted(k, key=lambda r: (p.get(r["il"], 99), -int(r["kaynak"]["tarih"].replace("-", "")), r["kimlik"]))


def hatalar(k: list[dict] | None = None, bugun: date | None = None) -> list[str]:
    """Kural 22: alanlar, il, teknoloji, durum, tarih, adres, tekillik, süreç dili."""
    k = kayitlar() if k is None else k
    bugun = bugun or date.today()
    p = plakalar()
    h: list[str] = []
    gorulen: set[str] = set()
    ciftler: set[tuple] = set()
    for i, r in enumerate(k):
        ad = r.get("kimlik") or f"#{i}"
        on = f"atlas_uygulamalar.json {ad}"
        for alan in ("kimlik", "il", "baslik", "ozet", "kurum", "kaynak", "kaynak_turu", "teknoloji", "durum", "kanit",
                     "erisim"):
            if not r.get(alan):
                h.append(f"{on}: '{alan}' boş")
        if not re.fullmatch(r"uyg-[a-z0-9]+(-[a-z0-9]+)+", r.get("kimlik", "")):
            h.append(f"{on}: kimlik 'uyg-<il>-<konu>' biçiminde değil")
        if ad in gorulen:
            h.append(f"{on}: kimlik ikinci kez")
        gorulen.add(ad)
        if r.get("il") not in p:
            h.append(f"{on}: il {r.get('il')!r} 81 ilden biri değil")
        for dil in ("tr", "en"):
            for alan in ("baslik", "ozet"):
                metin = (r.get(alan) or {}).get(dil, "")
                if not metin.strip():
                    h.append(f"{on}: {alan}.{dil} boş")
                if metin != metin.strip() or "  " in metin:
                    h.append(f"{on}: {alan}.{dil} fazla boşluk")
                kucuk = metin.casefold()
                for s in SUREC_DILI:
                    if s in kucuk:
                        h.append(f"{on}: {alan}.{dil} süreç dili içeriyor ({s!r})")
            oz = (r.get("ozet") or {}).get(dil, "")
            if oz and not oz.rstrip().endswith((".", "”", '"', ")")):
                h.append(f"{on}: ozet.{dil} noktayla bitmiyor")
        kay = r.get("kaynak") or {}
        for alan in ("ad", "adres", "sayfa_basligi", "tarih"):
            if not kay.get(alan):
                h.append(f"{on}: kaynak.{alan} boş")
        if not str(kay.get("adres", "")).startswith("https://") and not str(kay.get("adres", "")).startswith("http://"):
            h.append(f"{on}: kaynak.adres http(s) değil")
        for alan, deger in (("kaynak.tarih", kay.get("tarih", "")), ("erisim", r.get("erisim", ""))):
            try:
                g = date.fromisoformat(deger)
            except (TypeError, ValueError):
                h.append(f"{on}: {alan} YYYY-AA-GG değil")
                continue
            if g > bugun:
                h.append(f"{on}: {alan} gelecekte")
            if g.year < 2015:
                h.append(f"{on}: {alan} 2015'ten eski")
        # Aynı sayfa iki ayrı uygulamayı anlatabilir; aynı ad ikinci kez olamaz.
        cift = (r.get("il"), kay.get("adres"), (r.get("baslik") or {}).get("tr"))
        if cift in ciftler:
            h.append(f"{on}: aynı il, kaynak ve ad ikinci kez")
        ciftler.add(cift)
        tek = r.get("teknoloji") or []
        if not 1 <= len(tek) <= 3 or len(set(tek)) != len(tek):
            h.append(f"{on}: teknoloji 1-3 farklı kod olmalı")
        for t in tek:
            if t not in TEKNOLOJILER:
                h.append(f"{on}: teknoloji {t!r} dokuz koddan biri değil")
        if r.get("durum") not in DURUMLAR:
            h.append(f"{on}: durum {r.get('durum')!r} ({', '.join(DURUMLAR)}) değil")
        if r.get("kaynak_turu") not in KAYNAK_TURLERI:
            h.append(f"{on}: kaynak_turu {r.get('kaynak_turu')!r} değil")
    return h


def _dizgi(s: str | None) -> str:
    if s is None:
        return "null"
    return json.dumps(s, ensure_ascii=False).replace("$", r"\$")


def dart_kaynagi(k: list[dict] | None = None) -> str:
    """`yz_atlas_uygulama.g.dart`ın içeriği (dart_uret.py yazar; kural 22 karşılaştırır)."""
    k = sirali(kayitlar() if k is None else k)
    p = plakalar()
    d = [
        "// ÜRETİLMİŞ DOSYA — ELLE DEĞİŞTİRİLMEZ.",
        "// Kaynak: content/yapay_zeka_dijital_tarim/_raw/atlas_uygulamalar.json",
        "// Üretici: content/yapay_zeka_dijital_tarim/dart_uret.py (_raw/atlas_uygulama_uret.py)",
        "//",
        "// Türkiye Dijital Tarım Atlası, \"Uygulamada\" kayıtları (11 Aralık 2026):",
        "// illerde sahada çalışan ya da çalışmış dijital tarım uygulamaları, her",
        "// biri kaynağıyla. YALNIZ erteli paketten içe aktarılır",
        "// (test/yz_erteli_test.dart).",
        "",
        "class YzAtlasUygulama {",
        "  const YzAtlasUygulama({",
        "    required this.kimlik,",
        "    required this.il,",
        "    required this.baslikTr,",
        "    required this.baslikEn,",
        "    required this.ozetTr,",
        "    required this.ozetEn,",
        "    required this.kurum,",
        "    required this.kaynakAd,",
        "    required this.adres,",
        "    required this.tarih,",
        "    required this.teknoloji,",
        "    required this.durum,",
        "  });",
        "",
        "  final String kimlik;",
        "",
        "  /// Plaka.",
        "  final int il;",
        "  final String baslikTr, baslikEn;",
        "  final String ozetTr, ozetEn;",
        "",
        "  /// Uygulamayı yürüten kurum ya da şirket.",
        "  final String kurum;",
        "",
        "  /// Dayanak sayfanın yayımcısı ve adresi.",
        "  final String kaynakAd;",
        "  final String adres;",
        "",
        "  /// Kaynak sayfanın tarihi (YYYY-AA-GG).",
        "  final String tarih;",
        "",
        "  /// Bölümün teknoloji kodları (1-3).",
        "  final List<String> teknoloji;",
        "",
        "  /// 'uygulamada' | 'tamamlandi' | 'pilot'.",
        "  final String durum;",
        "",
        "  String baslik(bool en) => en ? baslikEn : baslikTr;",
        "  String ozet(bool en) => en ? ozetEn : ozetTr;",
        "}",
        "",
        "/// Plaka sırasıyla, ilin içinde en yeni önce.",
        "const List<YzAtlasUygulama> kYzAtlasUygulama = [",
    ]
    for r in k:
        d += [
            "  YzAtlasUygulama(",
            f"    kimlik: {_dizgi(r['kimlik'])},",
            f"    il: {p[r['il']]},",
            f"    baslikTr: {_dizgi(r['baslik']['tr'])},",
            f"    baslikEn: {_dizgi(r['baslik']['en'])},",
            f"    ozetTr: {_dizgi(r['ozet']['tr'])},",
            f"    ozetEn: {_dizgi(r['ozet']['en'])},",
            f"    kurum: {_dizgi(r['kurum'])},",
            f"    kaynakAd: {_dizgi(r['kaynak']['ad'])},",
            f"    adres: {_dizgi(r['kaynak']['adres'])},",
            f"    tarih: {_dizgi(r['kaynak']['tarih'])},",
            f"    teknoloji: [{', '.join(_dizgi(t) for t in r['teknoloji'])}],",
            f"    durum: {_dizgi(r['durum'])},",
            "  ),",
        ]
    d += ["];", ""]
    return "\n".join(d)


# ── Canlı sınama: kanıt cümlesi sayfada mı? ──────────────────────────────

def _duz(s: str) -> str:
    """Karşılaştırma için: HTML çözülmüş, NFC, tırnak/tire birleşik, boşluk tek, küçük harf."""
    s = unicodedata.normalize("NFC", html.unescape(s))
    for a, b in (("’", "'"), ("‘", "'"), ("“", '"'), ("”", '"'), ("–", "-"), ("—", "-"), (" ", " "),
                 ("​", "")):
        s = s.replace(a, b)
    return re.sub(r"\s+", " ", s).strip().casefold()


def sayfa_metni(adres: str, zaman: float = 25) -> str:
    # Kurumun sitesinden bağlanan Google Drive görüntüleyicisi: okur görüntüleyiciyi
    # açar, sınama aynı dosyanın kendisini indirir.
    drive = re.match(r"https://drive\.google\.com/file/d/([\w-]+)", adres)
    if drive:
        adres = f"https://drive.google.com/uc?export=download&id={drive.group(1)}"
    istek = urllib.request.Request(adres, headers={"User-Agent": UA, "Accept-Language": "tr,en;q=0.8"})
    with urllib.request.urlopen(istek, timeout=zaman) as y:
        ham = y.read(40_000_000)
        kod = y.headers.get_content_charset() or "utf-8"
    if ham[:2] == b"PK" and adres.lower().endswith(".docx"):
        # Faaliyet raporu Word belgesi: word/document.xml'in yazısı (paragraf başına boşluk).
        import io
        import zipfile
        with zipfile.ZipFile(io.BytesIO(ham)) as z:
            x = z.read("word/document.xml").decode("utf-8", errors="replace")
        x = re.sub(r"</w:p>", " ", x)
        return _duz(re.sub(r"(?s)<[^>]+>", "", x))
    if ham[:5] == b"%PDF-":
        # Faaliyet raporları PDF: metni pypdf ile (tarim_ai_pipeline venv'inde var).
        import io
        from pypdf import PdfReader
        return _duz(" ".join((s.extract_text() or "") for s in PdfReader(io.BytesIO(ham)).pages))
    metin = ham.decode(kod, errors="replace")
    metin = re.sub(r"(?is)<(script|style)[^>]*>.*?</\1>", " ", metin)
    metin = re.sub(r"(?s)<[^>]+>", " ", metin)
    return _duz(metin)


def kanit_var(sayfa: str, kanit: str) -> bool:
    """Kanıt sayfada mı: önce bütünü, olmazsa 8 kelimelik parçaların çoğu."""
    k = _duz(kanit)
    if k in sayfa:
        return True
    kel = k.split()
    if len(kel) < 8:
        return False
    parca = [" ".join(kel[i:i + 8]) for i in range(0, len(kel) - 7, 4)]
    return sum(1 for x in parca if x in sayfa) >= max(1, int(len(parca) * 0.6))


def canli(k: list[dict] | None = None) -> dict[str, list[str]]:
    from concurrent.futures import ThreadPoolExecutor
    k = kayitlar() if k is None else k
    sonuc: dict[str, list[str]] = {"var": [], "yok": [], "erisilemedi": []}

    def sina(r: dict) -> tuple[str, str]:
        try:
            s = sayfa_metni(r["kaynak"]["adres"])
        except Exception as e:  # noqa: BLE001 — rapor için
            return "erisilemedi", f"{r['kimlik']}: {type(e).__name__} {str(e)[:80]}"
        return ("var" if kanit_var(s, r["kanit"]) else "yok"), r["kimlik"]

    with ThreadPoolExecutor(8) as h:
        for tur, satir in h.map(sina, k):
            sonuc[tur].append(satir)
    return sonuc


def rapor(k: list[dict] | None = None) -> None:
    k = kayitlar() if k is None else k
    p = plakalar()
    il: dict[str, int] = {}
    tek: dict[str, int] = {}
    yil: dict[str, int] = {}
    for r in k:
        il[r["il"]] = il.get(r["il"], 0) + 1
        for t in r["teknoloji"]:
            tek[t] = tek.get(t, 0) + 1
        yil[r["kaynak"]["tarih"][:4]] = yil.get(r["kaynak"]["tarih"][:4], 0) + 1
    print(f"{len(k)} kayıt · {len(il)} il · kaynak yılı: "
          + ", ".join(f"{y} {n}" for y, n in sorted(yil.items(), reverse=True)))
    print("teknoloji: " + ", ".join(f"{t} {n}" for t, n in sorted(tek.items(), key=lambda x: -x[1])))
    bos = sorted(set(p) - set(il), key=lambda a: p[a])
    print(f"kaydı olmayan il ({len(bos)}): " + ", ".join(bos))


def main() -> int:
    rapor()
    h = hatalar()
    for x in h:
        print(f"✗ {x}")
    if "--canli" in sys.argv:
        s = canli()
        print(f"kanıt sayfada: {len(s['var'])} · bulunmadı: {len(s['yok'])} · erişilemedi: {len(s['erisilemedi'])}")
        for x in s["yok"]:
            print(f"  ? kanıt yok: {x}")
        for x in s["erisilemedi"]:
            print(f"  ! erişilemedi: {x}")
    return 1 if h else 0


if __name__ == "__main__":
    sys.exit(main())
