#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""İKİNCİ KAPI — ithal besilik sığırın kuralı, fiyatı, kontenjanı.

Kaynaklar (hepsi kaynak_dosyalari/ içinde, çekim 8 Aralık 2026):
  esk_besilik_fiyat_listesi.html            ESK · Aralık 2026 satış fiyat listesi
  esk_karkas_geri_alim_fiyat_listesi.html   ESK · Aralık 2026 karkas geri alım listesi
  esk_besilik_2027_geri_alimsiz.html        ESK duyurusu 17460 · 5 Kasım 2026
  esk_besilik_2027_geri_alimli_200_ustu.html ESK duyurusu 17459 · 5 Kasım 2026
  esk_besilik_2027_geri_alimli_200_alti.html ESK duyurusu 17461 · 5 Kasım 2026
  esk_besilik_2027_fiyat_2025.html          ESK duyurusu 16850 · 28 Ocak 2025
  haygem_2027_besilik_talimat.txt           HAYGEM · 2027 Yılı Besilik Sığır İthalatı
                                            Başvuru ve Değerlendirme Talimatı
  haygem_2027_besilik_basvuru.html          HAYGEM Duyuru 273

YÖNTEM: her değer kaynağın kendi cümlesinden okunuyor ve o cümle kaynakta
aranıyor (boşluklar iki yanda da sadeleştirilerek). Cümle bulunmazsa betik
durur — değer elle yazılmış sayılır.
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
    s = re.sub(r"<br\s*/?>|</p>|</tr>|</li>|</h\d>", "\n", s)
    s = re.sub(r"<[^>]+>", " ", s)
    return duz(html.unescape(s))


KAYNAK = {
    "fiyat": html_metin("esk_besilik_fiyat_listesi.html"),
    "karkas": html_metin("esk_karkas_geri_alim_fiyat_listesi.html"),
    "alimsiz": html_metin("esk_besilik_2027_geri_alimsiz.html"),
    "alimli_ust": html_metin("esk_besilik_2027_geri_alimli_200_ustu.html"),
    "alimli_alt": html_metin("esk_besilik_2027_geri_alimli_200_alti.html"),
    "fiyat_2025": html_metin("esk_besilik_2027_fiyat_2025.html"),
    "talimat": duz((KD / "haygem_2027_besilik_talimat.txt").read_text(encoding="utf-8")),
    "haygem_duyuru": html_metin("haygem_2027_besilik_basvuru.html"),
}


def dayanak(kaynak, parca):
    """Parçanın kaynakta GEÇTİĞİNİ sınar; geçmiyorsa hata listesine yazar.

    PDF TUZAĞI: pypdf sözcüğün ortasına boşluk koyabiliyor ("hayvanını
    t eslim almış"). Boşluk sadeleştirilmiş eşleşme tutmazsa BÜTÜN boşluklar
    atılarak bir kez daha aranıyor — harfler ve sıraları aynı kalıyor."""
    if duz(parca) in KAYNAK[kaynak]:
        return duz(parca)
    bosluksuz = re.sub(r"\s+", "", parca)
    if bosluksuz in re.sub(r"\s+", "", KAYNAK[kaynak]):
        return duz(parca)
    hata.append(f"{kaynak}: bulunamadı → {parca[:90]}")
    return duz(parca)


def tl(s):
    return float(s.replace(".", "").replace(",", "."))


# ── 1 · Aralık 2026 fiyat listesi (geçerli olan) ─────────────────────
F = KAYNAK["fiyat"]
gecerlilik = re.search(r"ARALIK 2026 İTHAL BESİLİK SIĞIR SATIŞ FİYAT LİSTESİ \(Geçerlilik Tarihi "
                       r"(\d{2}\.\d{2}\.\d{4})-(\d{2}\.\d{2}\.\d{4})\)", F)
if not gecerlilik:
    sys.exit("✗ Aralık 2026 fiyat listesinin başlığı bulunamadı")
# Tablo hücreleri metne dönerken boşlukla ayrılıyor; satır hücre sırasıyla okunur.
H = re.findall(r"(Geri alımsız|Geri alımlı \(Sözleşmeli\))\s+(200 baş ve üzeri|200 başın altında)\s+"
               r"(161–300 kg|301–399 kg|Her iki ağırlık grubu)\s+([\d.]+,\d{2})", F)
fiyat_aralik = [{"satis_sekli": s, "ahir": a, "agirlik": g, "tl_canli_kg": tl(f)} for s, a, g, f in H]
if len(fiyat_aralik) != 4:
    hata.append(f"Aralık fiyat listesinde 4 satır bekleniyordu, {len(fiyat_aralik)} okundu")

K = KAYNAK["karkas"]
gecerlilik_k = re.search(r"ARALIK 2026 KARKAS GERİ ALIM FİYAT LİSTESİ \(Geçerlilik Tarihi "
                         r"(\d{2}\.\d{2}\.\d{4})-(\d{2}\.\d{2}\.\d{4})\)", K)
KH = re.findall(r"Geri alımlı \(Sözleşmeli\)\s+(200 baş ve üzeri|200 başın altında)\s+"
                r"Her iki ağırlık grubu\s+([\d.]+,\d{2})", K)
karkas_aralik = [{"ahir": a, "tl_kg_kdv_haric": tl(f)} for a, f in KH]
if len(karkas_aralik) != 2 or not gecerlilik_k:
    hata.append(f"karkas listesi okunamadı: {karkas_aralik}")

# ── 2 · 5 Kasım 2026 ilk ilan fiyatları (duyuruların kendi cümlesi) ──
ilk = {
    "geri_alimsiz_161_300": dayanak("alimsiz", "161–300 kg canlı ağırlık grubundaki hayvanlar için 445,00 TL/canlı kg + KDV"),
    "geri_alimsiz_301_399": dayanak("alimsiz", "301–399 kg canlı ağırlık grubundaki hayvanlar için 415,00 TL/canlı kg + KDV"),
    "geri_alimli_200_ustu": dayanak("alimli_ust", "satış fiyatı yayım tarihi itibarıyla 360,00 TL/canlı kg + KDV olarak belirlenmiştir"),
    "geri_alimli_200_alti": dayanak("alimli_alt", "satış fiyatı yayım tarihi itibarıyla 335,00 TL/Canlı Kg + KDV olarak belirlenmiştir"),
    "karkas_baslangic": dayanak("alimli_alt", "başlangıç fiyatı 01/11/2026 tarihi itibari ile 600,00 TL/Kg olarak belirlenmiştir"),
}
ilk_fiyat = {"geri_alimsiz_161_300": 445.0, "geri_alimsiz_301_399": 415.0,
             "geri_alimli_200_ustu": 360.0, "geri_alimli_200_alti": 335.0, "karkas_baslangic": 600.0}

fiyat_2025 = dayanak("fiyat_2025", "satış fiyatı “228,00 TL/Canlı Kg + KDV olarak belirlenmiştir")

# ── 3 · Sözleşme kuralları — geri alımlı (iki kapı tek sözleşmede) ───
kural = {
    "hesap_agirligi": dayanak("alimli_alt", "161–300 kg aralığındaki hayvanlar için 300 kg, 301–399 kg aralığındaki hayvanlar için 399 kg esas alınarak hesaplama yapılır"),
    "besi_suresi": dayanak("alimli_alt", "en az 4 ay (120 gün) besledikten sonra, teslim tarihini izleyen 121–270. günler arasında (en geç 9. ayın sonunda)"),
    "karkas_alt_siniri": dayanak("alimli_alt", "Kesime getirilen her bir sığırın karkas ağırlığı en az 280 (ikiyüzseksen) kilogram olacaktır"),
    "cezali_aralik": dayanak("alimli_alt", "260 kg (dâhil) – 280 kg (hariç) aralığındaki karkaslar cezalı kabul edilir"),
    "alinmayan": dayanak("alimli_alt", "260 kg’ın altındaki karkaslar teslim alınmaz"),
    "fire": dayanak("alimli_alt", "%10’a kadar fire tolere edilir"),
    "randevu": dayanak("alimli_alt", "kesim tarihinden en az 30 (otuz) gün önce ESK’ye yazılı başvuruda bulunarak kesim randevusu almak zorundadır"),
    "odeme_suresi": dayanak("alimli_alt", "en geç 7 (yedi) gün içerisinde besicinin banka hesabına ödenir"),
    "kontrol_alt": dayanak("alimli_alt", "her 90 (doksan) günde bir TÜKETBİR’e kontrol ettirmekle yükümlüdür"),
    "kontrol_ust": dayanak("alimli_ust", "her 90 (doksan) günde bir ESK’ye kontrol ettirmekle yükümlüdür"),
    "satis_yasagi": dayanak("alimli_alt", "Hayvanların satışı ile kendi adına dahi olsa başka bir işletmeye nakli veya devri yasaktır"),
    "teslim_yeri": dayanak("alimli_alt", "İthal besilik sığırlar, Türkiye Gümrük Noktasındaki tartımdan sonra besiciye teslim edilir"),
    "fiyat_guncelleme": dayanak("alimli_alt", "Yİ-ÜFE aylık değişim oranı ile 0,85 katsayısının çarpımı"),
    "tuketbir": dayanak("alimli_alt", "Süreç, Türkiye Kırmızı Et Üreticileri Merkez Birliği (TÜKETBİR) koordinasyonunda yürütülecektir"),
    "amac": dayanak("alimli_alt", "Kırmızı et fiyatlarının dengelenmesi, piyasada arz güvenliğinin sağlanması, canlı hayvan varlığının artırılması ve küçük/orta ölçekli besi işletmelerinin atıl kapasitelerinin ekonomiye kazandırılması amacıyla"),
    "kontenjan_dayanagi": dayanak("alimli_alt", "Cumhurbaşkanlığı Kararı ile Kurumumuza tahsis edilen tarife kontenjanları kapsamında"),
}
# AĞIRLIK GRUPLARI KAYNAK CÜMLEDEN OKUNUYOR. Metin "161–300 kilogramlık
# hayvanda" diye yazıyor; 161 ve 301 data.json'da sayı olarak durmazsa
# metin denetimi onları izlenemeyen ölçüm sayar.
agirlik_gruplari = [{"alt_kg": int(a), "ust_kg": int(u), "hesap_kg": int(h)}
                    for a, u, h in re.findall(r"(\d{3})–(\d{3}) kg aralığındaki hayvanlar için (\d{3}) kg",
                                              kural["hesap_agirligi"])]
if agirlik_gruplari != [{"alt_kg": 161, "ust_kg": 300, "hesap_kg": 300},
                        {"alt_kg": 301, "ust_kg": 399, "hesap_kg": 399}]:
    hata.append(f"ağırlık grupları okunamadı: {agirlik_gruplari}")

sayisal_kural = {"hesap_kg_hafif": 300, "hesap_kg_agir": 399, "en_az_gun": 120,
                 "geri_alim_gun_ilk": 121, "geri_alim_gun_son": 270, "karkas_en_az_kg": 280,
                 "karkas_cezali_alt_kg": 260, "fire_yuzde": 10, "randevu_gun": 30,
                 "odeme_gun": 7, "kontrol_gun": 90, "karkas_katsayi": 0.85}

# ── 4 · HAYGEM 2027 talimatı — kontenjan ve dağıtım ──────────────────
T = KAYNAK["talimat"]
talimat = {
    "esk_ithal_eder": dayanak("talimat", "Besilik erkek sığırların fiili ithalatı, bu talimatta belirtilen kurallara göre Et ve Süt Kurumu Genel Müdürlüğü (ESK) tarafından gerçekleştirilir. İthal edilecek besilik sığırların satış fiyatını da ESK belirler."),
    "toplam": dayanak("talimat", "2027 yılı için planlanan besilik sığır ithalatı miktarı, 480.000 (Dörtyüzseksenbin) baştır."),
    "bolusum": dayanak("talimat", "Besi hayvanı ahırı kapasitesi 200 baş ve üzerinde olan işletmelere 380.000 (Üçyüzseksenbin) baş, besi hayvanı ahırı kapasitesi 200 başın altında olan işletmelere ise 100.000 (Yüzbin) baş besilik ithalat izni verilir."),
    "basvuru": dayanak("talimat", "yılda bir defaya mahsus olmak üzere, 05/10/2026 – 16/10/2026 tarihleri arasında"),
    "kucuk_geri_alim_zorunlu": dayanak("talimat", "Besi hayvanı ahırı kapasitesi 200 başın altında olan işletmeler ESK tarafından yapılan sözleşmede belirtilen süre sonunda hayvanları ESK’ya kestirmeyi peşinen kabul ederler."),
    "buyuk_geri_alim_istege_bagli": dayanak("talimat", "Besi hayvanı ahırı kapasitesi 200 baş ve üstünde olan işletmeler, talep etmeleri hâlinde, ESK tarafından belirlenen şartlara göre yapılan sözleşmede belirtilen süre sonunda hayvanlarını ESK’ya kestirebilirler."),
    "kucuk_izin": dayanak("talimat", "kapasitesi 40 (dahil) ve üzerinde olanlar için 40 baş, kapasitesi 39 (dahil) ile 30 (dahil) arasında olanlar ise 30 baş"),
    "kucuk_alt_sinir": dayanak("talimat", "Kapasitesi 30 baş altında (30 baş hariç) yer alan kişilerin başvuruları değerlendirmeye alınmayacaktır."),
    "carpan": dayanak("talimat", "2026 yılında hayvanını teslim almış grubun işletme başına izni, listede yer almayan grubun 1,5 katıdır."),
}
# Dağıtım oranı tablosu — md. B.3. Satır satır okunur; on sekiz kademe.
blok = T[T.find("Kapasite aralığı Dağıtım Oranı (%)"):T.find("4- İzin miktarı hesaplanmadan önce")]
kademe = [{"aralik": duz(a), "oran_yuzde": int(o)}
          for a, o in re.findall(r"((?:\d{1,2}\.)?\d{3}-(?:\d{1,2}\.)?\d{3} baş|50\.000 baş ve üzeri) (\d{1,2})\b", blok)]
if len(kademe) != 18 or kademe[0] != {"aralik": "200-299 baş", "oran_yuzde": 20} \
        or kademe[-1] != {"aralik": "50.000 baş ve üzeri", "oran_yuzde": 3}:
    hata.append(f"dağıtım oranı tablosu 18 kademe değil ya da uçlar tutmuyor: {kademe[:2]} … {kademe[-2:]}")
if any(kademe[i]["oran_yuzde"] <= kademe[i + 1]["oran_yuzde"] for i in range(len(kademe) - 1)):
    hata.append("dağıtım oranı kademe boyunca kesintisiz azalmıyor")


def sinir(aralik):
    """'1.000-1.999 baş' → (1000, 1999) · '50.000 baş ve üzeri' → (50000, None)"""
    s = [int(x.replace(".", "")) for x in re.findall(r"(?:\d{1,2}\.)?\d{3}", aralik)]
    return (s[0], s[1]) if len(s) == 2 else (s[0], None)


for k in kademe:
    k["alt_bas"], k["ust_bas"] = sinir(k["aralik"])
# Kademeler boşluksuz ve bindirmesiz dizilmeli: her alt sınır bir öncekinin
# üst sınırının bir fazlası. Okuma kayarsa (ör. bir satır atlanırsa) burada durur.
for i in range(len(kademe) - 1):
    if kademe[i]["ust_bas"] is None or kademe[i + 1]["alt_bas"] != kademe[i]["ust_bas"] + 1:
        hata.append(f"kademe sınırı kopuk: {kademe[i]['aralik']} → {kademe[i + 1]['aralik']}")
# Metin "oran her kademede bir puan düşüyor" diyor; bu cümle buradan sınanır.
if any(kademe[i]["oran_yuzde"] - kademe[i + 1]["oran_yuzde"] != 1 for i in range(len(kademe) - 1)):
    hata.append("oran her kademede tam bir puan düşmüyor — metindeki cümle düzeltilmeli")
if kademe and (kademe[0]["alt_bas"] != 200 or kademe[-1]["ust_bas"] is not None):
    hata.append("kademe uçları 200 ile açılıp '50.000 ve üzeri' ile kapanmıyor")

donemler = re.findall(r"([1-4])\. Dönem (Ocak-Şubat-Mart|Nisan-Mayıs-Haziran|Temmuz-Ağustos-Eylül|Ekim-Kasım-Aralık)", T)
if len(donemler) != 4:
    hata.append(f"dört teslim dönemi okunamadı: {donemler}")

# ── 5 · HAYGEM izin listeleri (hak_edis_ayikla.py çıktısı) ───────────
H27 = json.loads((KOK / "hak_edis_2027.json").read_text(encoding="utf-8"))
ust = H27["listeler"]["200_ve_ustu"]["asil"]
alt = H27["listeler"]["200_alti"]["asil"]
if ust["bas"] > 380_000:
    hata.append(f"200 üstü asil izin 380.000'i aşıyor: {ust['bas']}")
if alt["bas"] > 100_000:
    hata.append(f"200 altı asil izin 100.000'i aşıyor: {alt['bas']}")
izin_degerleri = set(H27["listeler"]["200_alti"]["izin_miktari_dagilimi_asil"])
if not izin_degerleri <= {"30", "40"}:
    hata.append(f"200 altı listede 30/40 dışında izin var: {sorted(izin_degerleri)}")

if hata:
    print("✗ besilik_ayikla durdu:")
    for h in hata:
        print("   ·", h)
    sys.exit(1)

d = {
    "_kaynak": "ESK duyuruları 17459/17460/17461 (5 Kasım 2026), Aralık 2026 fiyat listeleri; "
               "HAYGEM 2027 Yılı Besilik Sığır İthalatı Başvuru ve Değerlendirme Talimatı ve izin listeleri",
    "_cekim": "2026-12-08",
    "fiyat_aralik_2026": {"gecerlilik": list(gecerlilik.groups()), "satis": fiyat_aralik,
                          "karkas_gecerlilik": list(gecerlilik_k.groups()), "karkas": karkas_aralik},
    "fiyat_ilk_ilan_2026_11_05": ilk_fiyat,
    "_fiyat_ilk_ilan_dayanak": ilk,
    "fiyat_2025_tl_canli_kg": 228.0,
    "_fiyat_2025_dayanak": fiyat_2025,
    "kural": sayisal_kural,
    "agirlik_gruplari": agirlik_gruplari,
    "_kural_dayanak": kural,
    "kontenjan_2027": {"toplam_bas": 480_000, "ahir_200_ve_ustu_bas": 380_000, "ahir_200_alti_bas": 100_000,
                       "ahir_siniri_bas": 200,
                       "kucuk_izin_bas": [30, 40], "kucuk_alt_sinir_kapasite": 30, "carpan": 1.5,
                       "kucuk_izin_kapasite_esigi": {"kirk_bas_icin_en_az": 40, "otuz_bas_icin": [30, 39]},
                       "basvuru": ["2026-10-05", "2026-10-16"],
                       "teslim_donemleri": [{"donem": int(n), "aylar": a} for n, a in donemler],
                       "dagitim_orani": kademe},
    "_talimat_dayanak": talimat,
    "izin_listesi_2027": {
        "ahir_200_ve_ustu": {"asil": ust, "yedek": H27["listeler"]["200_ve_ustu"]["yedek"]},
        "ahir_200_alti": {"asil": alt, "yedek": H27["listeler"]["200_alti"]["yedek"]},
        "asil_toplam": H27["iki_liste_asil_toplam"],
        "il_ilk_on": H27["iki_liste_asil_il"][:10],
    },
}
(KOK / "besilik.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print("✓ besilik.json")
print(f"  Aralık 2026 ({gecerlilik.group(1)}–{gecerlilik.group(2)}):")
for r in fiyat_aralik:
    print(f"    {r['satis_sekli']:<26} {r['ahir']:<18} {r['agirlik']:<22} {r['tl_canli_kg']:>7.2f}")
for r in karkas_aralik:
    print(f"    karkas geri alım           {r['ahir']:<18} {r['tl_kg_kdv_haric']:>7.2f}")
print(f"  dağıtım oranı: {len(kademe)} kademe, %{kademe[0]['oran_yuzde']} → %{kademe[-1]['oran_yuzde']}")
print(f"  2027 izin: asil {d['izin_listesi_2027']['asil_toplam']['bas']:,} baş, "
      f"{d['izin_listesi_2027']['asil_toplam']['isletme']:,} işletme, {d['izin_listesi_2027']['asil_toplam']['il_sayisi']} il")
