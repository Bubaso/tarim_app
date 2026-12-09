#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""kurbanlik.json — BİRİNCİ KAPININ EN YALIN HÂLİ: bayramda satılamayan kurbanlık.

KAYNAK: ESK haberi "ET VE SÜT KURUMU ÜRETİCİLERİMİZİN KURBANLIKLARINI SATIN
ALACAK", 28 Mayıs 2026 (kaynak_dosyalari/esk_haber_kurbanlik.html).

Fiyat tablosu üç sütunlu: cari fiyat + kurban primi = kurbanlık fiyatı
(TL/karkas kg). Her satırda toplama SINANIR; tutmayan satır betiği durdurur.

AYRI TUTULAN ŞEY: faaliyet raporlarındaki kurum_kurbanlik_alim_bas (2009,
2014-2017) kurumun KENDİ kurbanlık alımı; kizilay_vekaletle_kurban_bas Türk
Kızılay adına alım. İkisi de bu duyurudaki "satılamayan hayvan" alımı değil
ve aynı cümlede birleştirilmez (README, FAALİYET AJANI notu).
"""
import html, json, pathlib, re, sys
from decimal import Decimal, ROUND_HALF_UP

KOK = pathlib.Path(__file__).parent
S = (KOK / "kaynak_dosyalari" / "esk_haber_kurbanlik.html").read_text(encoding="utf-8", errors="replace")
T = re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ",
                                              re.sub(r"<script.*?</script>|<style.*?</style>", "", S, flags=re.S))))
hata = []


def dayanak(parca):
    if parca not in T:
        hata.append(f"kaynakta yok: {parca[:70]}")
    return parca


baslik = re.findall(r"<title>(.*?)</title>", S, re.S)
if not baslik or "KURBANLIKLARINI SATIN ALACAK" not in baslik[0]:
    hata.append(f"sayfa başlığı beklenen haber değil: {baslik[:1]}")

kural = {
    "tarih": dayanak("28 Mayıs 2026 Kurban Bayramı'nda kurban pazarlarına getirilen ancak satılamayan kurbanlık vasfı taşıyan hayvanlar, Kurumumuz tarafından satın alınacaktır."),
    "pencere": dayanak("28 Mayıs - 7 Haziran 2026 tarihleri arasında aşağıda belirtilen evraklarla birlikte kombinalarımızca alımları gerçekleştirilecektir"),
    "belgeler": dayanak("İl ve İlçe Tarım ve Orman Müdürlüklerince kurban satışı için verilen sevk raporları, Kurban Pazar yeri giriş, kira ve nakliye faturaları vb. Belgeleri ile Kurumumuza başvurmaları halinde TÜRKVET sistemi üzerinde gerekli kontroller yapıldıktan sonra"),
    "talimat": dayanak("Kurumumuzun Hayvan Alım Kriterleri ve Uygulama Esasları Talimatları doğrultusunda"),
    "kesim_yeri": dayanak("Üreticilere kolaylık sağlamak için hayvanlar bulundukları yere en yakın kesimhanede kestirilecektir."),
    "fiyat_notu": dayanak("*Fiyatlar; yaş, cinsiyet, randıman ve karkas ağırlığına göre değişiklik gösterebilir."),
}

blok = T[T.find("Hayvan cinsi Cari fiyat"):T.find("*Fiyatlar;")]
CINS = r"(Tosun|Düve|İnek|Kuzu \(Kuyruklu\)|Toklu \(Kuyruklu\)|Koyun \(Kuyruklu\)|Kuzu \(Kuyruksuz\)|" \
       r"Toklu \(Kuyruksuz\)|Koyun \(Kuyruksuz\)|Oğlak|Çepiç|Keçi)"
satirlar = [{"cins": c, "cari_tl_karkas_kg": int(a), "kurban_primi_tl_karkas_kg": int(p),
             "kurbanlik_fiyati_tl_karkas_kg": int(k)}
            for c, a, p, k in re.findall(CINS + r" (\d{2,3}) TL (\d{1,3}) TL (\d{2,3}) TL", blok)]
if len(satirlar) != 12:
    hata.append(f"fiyat tablosunda 12 satır bekleniyordu, {len(satirlar)} okundu")
for r in satirlar:
    if r["cari_tl_karkas_kg"] + r["kurban_primi_tl_karkas_kg"] != r["kurbanlik_fiyati_tl_karkas_kg"]:
        hata.append(f"{r['cins']}: {r['cari_tl_karkas_kg']} + {r['kurban_primi_tl_karkas_kg']} "
                    f"≠ {r['kurbanlik_fiyati_tl_karkas_kg']}")

if hata:
    print("✗ kurbanlik_ayikla durdu:")
    for h in hata:
        print("   ·", h)
    sys.exit(1)

buyukbas = [r for r in satirlar if r["cins"] in ("Tosun", "Düve", "İnek")]
for r in satirlar:
    # round() bankacı yuvarlaması yapar; yayına giden rakam yarıyı yukarı yuvarlar.
    r["prim_payi_yuzde"] = float((Decimal(r["kurban_primi_tl_karkas_kg"]) * 100
                                  / Decimal(r["kurbanlik_fiyati_tl_karkas_kg"])).quantize(Decimal("0.1"), ROUND_HALF_UP))
d = {
    "_kaynak": "ESK haberi, 28 Mayıs 2026 — 'Et ve Süt Kurumu üreticilerimizin kurbanlıklarını satın alacak'",
    "_cekim": "2026-12-08",
    "duyuru_tarihi": "2026-05-28",
    "alim_penceresi": ["2026-05-28", "2026-06-07"],
    "fiyat": satirlar,
    "tosun": next(r for r in satirlar if r["cins"] == "Tosun"),
    "_dayanak": kural,
    "_ayri_seriler": "faaliyet.json: kurum_kurbanlik_alim_bas (kurumun kendi alımı) ve kizilay_vekaletle_kurban_bas "
                     "(Kızılay adına) bu duyurudaki alım DEĞİL.",
}
(KOK / "kurbanlik.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"✓ kurbanlik.json — {len(satirlar)} satır, toplamalar tuttu · pencere 28 Mayıs–7 Haziran 2026")
for r in buyukbas:
    print(f"   {r['cins']:<6} {r['cari_tl_karkas_kg']} + {r['kurban_primi_tl_karkas_kg']} = "
          f"{r['kurbanlik_fiyati_tl_karkas_kg']} TL/karkas kg  (prim %{r['prim_payi_yuzde']})")
