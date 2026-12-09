#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""YENİ KAPI — "Bir Sürü Olsun" (Kasım 2026): ESK'nin temin ettiği gebe etçi düve.

Kaynaklar (kaynak_dosyalari/, çekim 8 Aralık 2026):
  esk_duyuru_bir_suru_olsun.html        ESK duyurusu 17456
  haygem_bir_suru_olsun.html            HAYGEM haber 538 (başvuru duyurusu)
  haygem_bir_suru_olsun_talimat.txt     HAYGEM Başvuru ve Değerlendirme Talimatı (2027), .docx'ten
  haygem_bir_suru_olsun_sonuc.html      HAYGEM haber 553 (1. etap sonuçları, 27.11.2026)

KONTENJAN VE BİRİM BEDEL KAYNAKTA SAYIYLA YOK. Talimat "ESK tarafından
belirlenerek kamuoyuna ilan edilir" diyor; ESK duyurusu bedel için "Kırsalda
Bereket … için belirlenen bedel" diyor. Bu betik o iki sayıyı YAZMIYOR.
"""
import html, json, pathlib, re, sys

KOK = pathlib.Path(__file__).parent
KD = KOK / "kaynak_dosyalari"
hata = []


def duz(s):
    return re.sub(r"\s+", " ", s).strip()


def html_metin(ad):
    s = (KD / ad).read_text(encoding="utf-8", errors="ignore")
    s = re.sub(r"<(script|style)[^>]*>.*?</\1>", " ", s, flags=re.S)
    s = re.sub(r"<[^>]+>", " ", s)
    return duz(html.unescape(s)).replace("​", "")


K = {"esk": html_metin("esk_duyuru_bir_suru_olsun.html"),
     "haygem": html_metin("haygem_bir_suru_olsun.html"),
     "talimat": duz((KD / "haygem_bir_suru_olsun_talimat.txt").read_text(encoding="utf-8")),
     "sonuc": html_metin("haygem_bir_suru_olsun_sonuc.html")}


def dayanak(k, parca):
    if duz(parca) not in K[k] and re.sub(r"\s+", "", parca) not in re.sub(r"\s+", "", K[k]):
        hata.append(f"{k}: bulunamadı → {parca[:90]}")
    return duz(parca)


D = {
    "esk_temin_eder": dayanak("esk", "Kurumumuzca gebe etçi ırk düve ve erkek hayvan temin edilecektir"),
    "grup": dayanak("talimat", "bir grup on beş (15) baş gebe etçi ırk dişi ile bir (1) baş damızlık erkek olmak üzere toplam on altı (15+1) baş hayvandan oluşur"),
    "grup_sayisi": dayanak("talimat", "Başvuru sahibi en az bir (1), en fazla üç (3) grup (paket) talep edebilir"),
    "basvuru": dayanak("haygem", "Başvurular, 04.11.2026 – 13.11.2026 tarihleri arasında işletmenin bulunduğu yerdeki İl/İlçe Tarım ve Orman Müdürlüklerine dilekçe ile yapılacaktır"),
    "kapasite": dayanak("haygem", "TÜRKVET'te kayıtlı işletme kapasitesi en fazla 200 baş olanlar"),
    "kayit_suresi": dayanak("haygem", "İşletmesi en az 1 yıldır kendi adına TÜRKVET'te kayıtlı olanlar"),
    "teminat": dayanak("talimat", "Teminat, başvurulan hayvan başına 3.000 (üç bin) Türk lirasıdır"),
    "puan_kadin_genc": dayanak("talimat", "Kadın olmak veya 30.10.2026 tarihi itibarıyla 41 yaşından gün almamış olmak"),
    "puan_kucuk": dayanak("talimat", "30.10.2026 tarihli TÜRKVET kayıtlarında 1–20 baş büyükbaş hayvan varlığına sahip olması"),
    "sonuc_tarihi_ilan": dayanak("haygem", "Sonuçların (asil ve yedek listelerin) açıklanması: 30 Kasım 2026"),
    "sonuc": dayanak("sonuc", "değerlendirmeler tamamlanarak hak sahipleri listesi oluşturulmuştur. Açıklanan liste kesindir."),
    "bedel": dayanak("esk", "Birim hayvan satış bedeli olarak, Kırsalda Bereket Hayvancılığa Destek Projesi için belirlenen bedel uygulanacaktır"),
    "kontenjan_ilan": dayanak("talimat", "2027 yılı için tahsise ayrılacak toplam grup sayısı (kontenjan) ile birim hayvan bedeli, ESK tarafından belirlenerek kamuoyuna ilan edilir"),
    "ithalat_hali": dayanak("talimat", "Hayvanların yurt dışından temin edilmesi hâlinde ESK"),
}
# Sonuç haberinin tarihi sayfada tek bir tarih olarak duruyor.
tarih = re.findall(r"\b27\.11\.2026\b", (KD / "haygem_bir_suru_olsun_sonuc.html").read_text(encoding="utf-8", errors="ignore"))
if len(tarih) != 1:
    hata.append(f"sonuç haberinin tarihi tek değil: {tarih}")

if hata:
    print("✗ bir_suru_ayikla durdu:")
    for h in hata:
        print("   ·", h)
    sys.exit(1)

d = {
    "_kaynak": "ESK duyurusu 17456; HAYGEM haber 538 ve 553; HAYGEM 'Bir Sürü Olsun Projesi Etçi Irk "
               "Hayvan Tahsisi Başvuru ve Değerlendirme Talimatı (2027)'",
    "_cekim": "2026-12-08",
    "grup_disi_bas": 15, "grup_erkek_bas": 1, "grup_toplam_bas": 16,
    "grup_en_az": 1, "grup_en_fazla": 3,
    "basvuru_baslangic": "2026-11-04", "basvuru_bitis": "2026-11-13",
    "kapasite_en_fazla_bas": 200, "kayit_en_az_yil": 1,
    "teminat_tl_hayvan_basi": 3000,
    "teminat_grup_tl": [48000, 96000, 144000],
    "puan_yas_siniri": 41, "puan_kucuk_isletme_bas": [1, 20],
    "sonuc_aciklandi": "2026-11-27",
    "_dayanak": D,
    "_eksik": "Kontenjan (grup sayısı) ve birim hayvan bedeli kaynakta sayıyla yok — metne sayı girmez.",
}
# Teminat aritmetiği ESK duyurusunun kendi cümlesiyle sınanıyor.
for grup, tl in zip((1, 2, 3), d["teminat_grup_tl"]):
    if grup * 16 * 3000 != tl:
        sys.exit(f"✗ teminat aritmetiği tutmuyor: {grup} grup")
dayanak("esk", "1 grup (16 baş) için 48.000 TL, 2 grup (32 baş) için 96.000 TL ve 3 grup (48 baş) için 144.000 TL")
if hata:
    sys.exit("✗ teminat cümlesi bulunamadı")
(KOK / "bir_suru.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print("✓ bir_suru.json — grup 15+1, 1–3 grup, başvuru 4–13 Kasım 2026, teminat 3.000 TL/hayvan, sonuç 27.11.2026")
