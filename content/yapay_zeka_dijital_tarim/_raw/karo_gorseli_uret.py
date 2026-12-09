"""Merkez sayfanın karo görselleri (estetik turu, 9 Aralık 2026).

karo_gorselleri.json'daki her başlık için gorseller.json'daki görseli 5:2
kırpar, 520 × 208 webp olarak web/yz/karo/<slug>.webp'ye yazar ve
lib/features/yapay_zeka/data/yz_karo_gorselleri.g.dart'ı üretir (adres ve
görselin kaynak satırı; karoda ipucu olarak çıkar).

Pillow ister: ~/tarim_ai_pipeline/venv/bin/python -I _raw/karo_gorseli_uret.py
Durdurduğu hâller: başlık iskelette yok, görsel gorseller.json'da yok, görsel
başka başlığın, dosyası yok. Artık kaydı olmayan karo dosyası silinir.
"""
import json
import sys
from pathlib import Path

from PIL import Image

RAW = Path(__file__).resolve().parent
KOK = RAW.parent.parent.parent
GENISLIK, YUKSEKLIK = 520, 208
CIKTI = KOK / "web" / "yz" / "karo"
DART = KOK / "lib" / "features" / "yapay_zeka" / "data" / "yz_karo_gorselleri.g.dart"


def dart_metni(s: str) -> str:
    return json.dumps(s, ensure_ascii=False).replace("$", "\\$")


def main() -> int:
    karolar = json.loads((RAW / "karo_gorselleri.json").read_text("utf-8"))["karolar"]
    gorseller = json.loads((RAW / "gorseller.json").read_text("utf-8"))["gorseller"]
    iskelet = json.loads((KOK / "content" / "yapay_zeka_dijital_tarim" / "iskelet.json").read_text("utf-8"))
    basliklar = {b["slug"]: b["no"] for b in iskelet["basliklar"]}
    hatalar = []
    for slug, k in karolar.items():
        g = gorseller.get(k["gorsel"])
        if slug not in basliklar:
            hatalar.append(f"{slug}: iskelette böyle bir başlık yok")
        elif g is None:
            hatalar.append(f"{slug}: {k['gorsel']} gorseller.json'da yok")
        elif g.get("baslik_no") != basliklar[slug]:
            hatalar.append(f"{slug}: {k['gorsel']} §{basliklar[slug]}'in değil")
        elif not (KOK / g["dosya"]).exists():
            hatalar.append(f"{slug}: {g['dosya']} yok")
        if not 0 <= k.get("odak", 0.5) <= 1:
            hatalar.append(f"{slug}: odak 0 ile 1 arasında olmalı")
    if hatalar:
        print("\n".join(hatalar), file=sys.stderr)
        return 1

    CIKTI.mkdir(parents=True, exist_ok=True)
    oran = GENISLIK / YUKSEKLIK
    for slug, k in karolar.items():
        g = gorseller[k["gorsel"]]
        im = Image.open(KOK / g["dosya"]).convert("RGB")
        w, h = im.size
        odak = k.get("odak", 0.5)
        if w / h > oran:
            nw = round(h * oran)
            x0 = round((w - nw) * odak)
            im = im.crop((x0, 0, x0 + nw, h))
        else:
            nh = round(w / oran)
            y0 = round((h - nh) * odak)
            im = im.crop((0, y0, w, y0 + nh))
        im = im.resize((GENISLIK, YUKSEKLIK), Image.LANCZOS)
        im.save(CIKTI / f"{slug}.webp", "WEBP", quality=55, method=6)
    for dosya in CIKTI.glob("*.webp"):
        if dosya.stem not in karolar:
            dosya.unlink()
            print(f"silindi: {dosya.relative_to(KOK)}")

    satirlar = [
        "// ÜRETİLMİŞ DOSYA — ELLE DEĞİŞTİRİLMEZ.",
        "// Kaynak: content/yapay_zeka_dijital_tarim/_raw/karo_gorselleri.json (+ gorseller.json)",
        "// Üretici: content/yapay_zeka_dijital_tarim/_raw/karo_gorseli_uret.py",
        "//",
        "// Merkez sayfadaki başlık karolarının görseli (estetik turu, 9 Aralık",
        "// 2026): başlığın kendi görselinden 5:2 kırpılmış 520 × 208 webp. Kaynak",
        "// satırı görselin gorseller.json'daki satırı. YALNIZ erteli paketten içe",
        "// aktarılır (test/yz_erteli_test.dart).",
        "",
        "class YzKaroGorseli {",
        "  const YzKaroGorseli({required this.adres, required this.kaynakTr, required this.kaynakEn});",
        "  final String adres;",
        "  final String kaynakTr, kaynakEn;",
        "  String kaynak(bool en) => en ? kaynakEn : kaynakTr;",
        "}",
        "",
        "const Map<String, YzKaroGorseli> kYzKaroGorselleri = {",
    ]
    for slug, k in karolar.items():
        g = gorseller[k["gorsel"]]
        satirlar.append(f"  {dart_metni(slug)}: YzKaroGorseli(")
        satirlar.append(f"    adres: {dart_metni('/yz/karo/' + slug + '.webp')},")
        satirlar.append(f"    kaynakTr: {dart_metni(g['kaynak']['tr'])},")
        satirlar.append(f"    kaynakEn: {dart_metni(g['kaynak']['en'])},")
        satirlar.append("  ),")
    satirlar.append("};")
    DART.write_text("\n".join(satirlar) + "\n", "utf-8")
    print(f"{len(karolar)} karo görseli → {CIKTI.relative_to(KOK)}, {DART.relative_to(KOK)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
