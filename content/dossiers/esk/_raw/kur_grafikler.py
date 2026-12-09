#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""grafikler.json üreteci — ESK, Kurum Dosyası Sayı 08.

Türkşeker'in üretecinden devralındı. İki kural aynen geçerli:

  1. NOTLARDAKİ RAKAMLAR data.json'DAN OKUNUYOR. Elle yazılan notta
     yuvarlama hatası doğuyordu (Mısır: 281,9 ↔ 282,0).
  2. ŞEKİL ÇİZİCİDEN OKUNDU. Alan adları lib/features/dossiers/data/models/
     dossier_chart.dart'taki _coz yöntemlerinden alındı. İşlem akışı adımı
     YALNIZ aktor · baslik · sure · cikti · secenekler okuyor; 'aciklama'
     yazılırsa sessizce düşüyor (Türkşeker'in pancarin_yolu adımlarında
     öyle oldu). Bu yüzden burada adım metni başlığa ve seçeneklere sığdırıldı.
"""
import json, pathlib
from decimal import Decimal, ROUND_HALF_UP

KOK = pathlib.Path(__file__).parent.parent
D = json.loads((KOK / "data.json").read_text(encoding="utf-8"))
T = D["turetilmis"]


def yuv(x, b=1):
    return float(Decimal(str(x)).quantize(Decimal(1).scaleb(-b), rounding=ROUND_HALF_UP))


def tr_sayi(x, b=0):
    """1023820 → 1.023.820 · 36.08 → 36,08"""
    s = f"{yuv(x, b):,.{b}f}"
    return s.replace(",", "\x00").replace(".", ",").replace("\x00", ".")


def en_sayi(x, b=0):
    return f"{yuv(x, b):,.{b}f}"


def ikidil(tr, en):
    return {"tr": tr, "en": en}


def il_adi(buyuk):
    """KAHRAMANMARAŞ → Kahramanmaraş. Çıplak lower() I'yı i yapar (KIRŞEHİR →
    Kirşehir); önce Türkçe eşleri yerine konuyor."""
    return buyuk[0] + buyuk[1:].replace("I", "ı").replace("İ", "i").lower()


# İşaret düzeni: TR'de yüzde işareti ÖNDE, EN'de ARKADA.
YUZDE = {"onek": {"tr": "%", "en": ""}, "sonek": {"tr": "", "en": "%"}}

ap = {int(p["yil"]): p for p in D["alim_payi"]}
yerli = D["yerli_alim"]["seri_kurbanlik_haric"]
sut, ith, bes = D["sut"], D["ithalat"], D["besilik"]
kon, izin = bes["kontenjan_2027"], bes["izin_listesi_2027"]
fiyat, kural = bes["fiyat_aralik_2026"], bes["kural"]
kurban = {f["cins"]: f for f in D["kurbanlik_2026"]["fiyat"]}
kir, bs = D["kirilma_2024"], D["bir_suru"]
fin, ab = D["finans"], D["istatistik"]["ab_mudahale"]
tur = D["istatistik"]["turkiye"]
smp_milyon = sut["smp_seri_milyon_kg"]

g = {}

# ── §1 · iki kapı · çizgi ────────────────────────────────────────────
g["dis_alimin_payi"] = {
    "tur": "cizgi", "ondalik": 1, **YUZDE,
    "baslik": ikidil(f"Dış alımın payı: 2019'da %{tr_sayi(ap[2019]['dis_pay_yuzde'], 1)}, "
                     f"2024'te %{tr_sayi(ap[2024]['dis_pay_yuzde'], 1)}",
                     f"Imports' share: {en_sayi(ap[2019]['dis_pay_yuzde'], 1)}% in 2019, "
                     f"{en_sayi(ap[2024]['dis_pay_yuzde'], 1)}% in 2024"),
    "birim": ikidil("dış alımın toplam alım tutarındaki payı",
                    "imports as a share of total purchases, by value"),
    "kaynak": "Et ve Süt Kurumu · Faaliyet Raporları 2017–2025, hammadde ve malzeme alımları",
    "not": ikidil(
        f"Pay alım tutarı üzerinden. 2025'te {tr_sayi(ap[2025]['dis_milyar_tl'], 1)} milyar liralık "
        f"dış alıma karşılık iç alım {tr_sayi(ap[2025]['ic_milyar_tl'], 1)} milyar liraydı. 2019'da "
        f"kurum ithal canlı hayvan almadı.",
        f"The share is by purchase value. In 2025 imports came to {en_sayi(ap[2025]['dis_milyar_tl'], 1)} "
        f"billion lira against {en_sayi(ap[2025]['ic_milyar_tl'], 1)} billion lira of domestic purchases. "
        f"In 2019 the institution bought no imported live animals."),
    "seriler": [{"ad": ikidil("Dış alım", "Imports"), "rol": "vurgu",
                 "noktalar": {"liste": "@turetilmis.dis_alim_payi_kayitlari", "x": "yil", "y": "dis"}}],
}

# ── §4 · kesim kapasitesi · sıralama ─────────────────────────────────
KISA = {"Yozgat Et ve Süt Kombinası": ("Yozgat (et ve süt)", "Yozgat (meat and milk)")}


def kombina_adi(ad):
    if ad in KISA:
        return ikidil(*KISA[ad])
    kisa = ad.replace(" Et Kombinası", "")
    return ikidil(kisa, kisa)


kap = T["kesim_kapasitesi"]
enb = kap[0]["bas"]
g["kesim_kapasitesi"] = {
    "tur": "siralama", "ondalik": 0,
    "baslik": ikidil(f"Günde {tr_sayi(D['isyeri']['buyukbas_kesim_toplam_gun_bas'])} baş "
                     f"büyükbaş kesim kapasitesi",
                     f"Capacity to slaughter {en_sayi(D['isyeri']['buyukbas_kesim_toplam_gun_bas'])} "
                     f"cattle a day"),
    "birim": ikidil("baş/gün · büyükbaş kesim kapasitesi", "head per day · cattle slaughter capacity"),
    "kaynak": "Et ve Süt Kurumu · 2025 Faaliyet Raporu, Tablo 2: Kombinalar ve Kapasiteleri",
    "not": ikidil(
        f"Adana, Diyarbakır ve Erzurum günde {enb}'er başla en büyükleri; Sincan ve Trabzon "
        f"{kap[-1]['bas']}'ar baş. Sakarya Et Kombinası Aralık 2025'te deprem riski nedeniyle "
        f"faaliyetine ara verdi.",
        f"Adana, Diyarbakır and Erzurum are the largest at {enb} head a day each; Sincan and "
        f"Trabzon handle {kap[-1]['bas']} each. The Sakarya meat plant suspended operations in "
        f"December 2025 because of earthquake risk."),
    "satirlar": [
        {"etiket": kombina_adi(k["ad"]), "deger": f"@turetilmis.kesim_kapasitesi.{i}.bas",
         "rol": "vurgu" if k["bas"] == enb else "sessiz"}
        for i, k in enumerate(kap)],
}

# ── §5 · yerli alım · çizgi ──────────────────────────────────────────
zirve_yil = max(yerli, key=lambda y: yerli[y])
g["yerli_alim"] = {
    "tur": "cizgi", "bolen": 1000, "ondalik": 1,
    "baslik": ikidil("Birinci kapıdan geçen hayvan azaldı", "Fewer animals through the first door"),
    "birim": ikidil("bin baş · yurt içinden alınan büyükbaş", "thousand head · cattle bought at home"),
    "kaynak": "Et ve Süt Kurumu · Faaliyet Raporları 2018–2025, yurt içi alımlar",
    "not": ikidil(
        f"Kurumun yurt içinden aldığı büyükbaş hayvanlar; Türk Kızılay adına alınan kurbanlıklar "
        f"hariç. {zirve_yil}'daki {tr_sayi(yerli[zirve_yil])} baş serinin zirvesi; 2025'te sayı "
        f"{tr_sayi(yerli['2025'])}.",
        f"Cattle the institution bought at home, excluding sacrificial animals bought on behalf of "
        f"the Turkish Red Crescent. The {zirve_yil} figure of {en_sayi(yerli[zirve_yil])} head is the "
        f"series peak; in 2025 it was {en_sayi(yerli['2025'])}."),
    "seriler": [{"ad": ikidil("Yurt içi alım", "Domestic purchases"), "rol": "vurgu",
                 "noktalar": {"liste": "@turetilmis.yerli_alim_kayitlari", "x": "yil", "y": "bas"}}],
}

# ── §6 · kurban primi · yığın ────────────────────────────────────────
CINS = [("Tosun", "Young bull"), ("Düve", "Heifer"), ("İnek", "Cow"),
        ("Kuzu (Kuyruksuz)", "Lamb (thin-tailed)"), ("Kuzu (Kuyruklu)", "Lamb (fat-tailed)")]
CINS_TR = {"Kuzu (Kuyruksuz)": "Kuzu (kuyruksuz)", "Kuzu (Kuyruklu)": "Kuzu (kuyruklu)"}
SIRA = {f["cins"]: i for i, f in enumerate(D["kurbanlik_2026"]["fiyat"])}
tosun = kurban["Tosun"]
g["kurban_primi"] = {
    "tur": "yigin",
    "baslik": ikidil(f"Tosunda fiyatın %{tr_sayi(tosun['prim_payi_yuzde'], 1)}'i kurban primi",
                     f"Sacrifice premium: {en_sayi(tosun['prim_payi_yuzde'], 1)}% of the young bull price"),
    "kaynak": "Et ve Süt Kurumu · Kurbanlık hayvan alım duyurusu, 28 Mayıs 2026",
    "not": ikidil(
        f"Karkas kilogramı başına lira. Kurbanlık fiyatı cari fiyat ile kurban priminin toplamı; "
        f"tosunda {tosun['cari_tl_karkas_kg']} liralık cari fiyata {tosun['kurban_primi_tl_karkas_kg']} "
        f"lira prim ekleniyor.",
        f"Lira per kilogram of carcass. The sacrificial price is the current price plus the "
        f"sacrifice premium; for a young bull a premium of {tosun['kurban_primi_tl_karkas_kg']} lira "
        f"is added to a current price of {tosun['cari_tl_karkas_kg']} lira."),
    "cubuklar": [
        {"etiket": ikidil(f"{CINS_TR.get(c, c)} · {kurban[c]['kurbanlik_fiyati_tl_karkas_kg']} lira",
                          f"{en} · {kurban[c]['kurbanlik_fiyati_tl_karkas_kg']} lira"),
         "dilimler": [
             {"ad": ikidil("Cari fiyat", "Current price"), "rol": "ikincil",
              "deger": f"@kurbanlik_2026.fiyat.{SIRA[c]}.cari_tl_karkas_kg"},
             {"ad": ikidil("Kurban primi", "Sacrifice premium"), "rol": "vurgu",
              "deger": f"@kurbanlik_2026.fiyat.{SIRA[c]}.kurban_primi_tl_karkas_kg"}]}
        for c, en in CINS],
}

# ── §7 · süt tozu · çizgi ────────────────────────────────────────────
sifir = [y for y, v in sut["smp_seri_kg"].items() if v == 0]
g["sut_tozu_alimi"] = {
    "tur": "cizgi", "bolen": 1_000_000, "ondalik": 1,
    "baslik": ikidil("Süt tozu alımı 2017 ve 2025'te tepe yaptı",
                     "Milk powder purchases peaked in 2017 and 2025"),
    "birim": ikidil("milyon kg · yağsız süt tozu alımı", "million kg · skimmed milk powder bought"),
    "kaynak": "Et ve Süt Kurumu · Faaliyet Raporları 2016–2025, süt regülasyonu alımları",
    "not": ikidil(
        f"Kurum süt piyasasına Mart 2016'da girdi. 2017'de {tr_sayi(smp_milyon['2017'], 1)}, 2025'te "
        f"{tr_sayi(smp_milyon['2025'], 1)} milyon kilogram toz alındı; {sifir[0]} ve {sifir[1]}'de alım "
        f"yapılmadı. 2025'te gerçekleşen, programın {tr_sayi(sut['sut_tozu_program_kati_2025'], 1)} katı.",
        f"The institution entered the milk market in March 2016. It bought "
        f"{en_sayi(smp_milyon['2017'], 1)} million kilograms of powder in 2017 and "
        f"{en_sayi(smp_milyon['2025'], 1)} million in 2025; there were no purchases in {sifir[0]} and "
        f"{sifir[1]}. The 2025 figure was {en_sayi(sut['sut_tozu_program_kati_2025'], 1)} times the "
        f"programme."),
    "seriler": [{"ad": ikidil("Yağsız süt tozu", "Skimmed milk powder"), "rol": "vurgu",
                 "noktalar": {"liste": "@turetilmis.sut_tozu_kayitlari", "x": "yil", "y": "kg"}}],
}

# ── §9 · ikinci kapı 2025 · kartlar ──────────────────────────────────
y25 = ith["y2025"]
prog = D["yerli_alim"]["program_2025"]
g["ithalat_2025"] = {
    "tur": "kartlar",
    "baslik": ikidil("2025'te ikinci kapıdan geçenler", "Through the second door in 2025"),
    "kaynak": "Et ve Süt Kurumu · 2025 Faaliyet Raporu",
    "not": ikidil(
        f"Aynı yıl yurt içinden {tr_sayi(yerli['2025'])} baş büyükbaş alındı. İthal canlı besilik "
        f"alımı programın %{tr_sayi(prog['ithal_canli_besilik']['gerceklesme_yuzde'])}'sine ulaştı.",
        f"In the same year {en_sayi(yerli['2025'])} cattle were bought at home. Purchases of imported "
        f"live feeder cattle reached {en_sayi(prog['ithal_canli_besilik']['gerceklesme_yuzde'])}% of "
        f"the programme."),
    "kartlar": [
        {"ust": ikidil("Besilik sığır", "Feeder cattle"),
         "baslik": ikidil("Besiciye verilmek üzere", "For fatteners"),
         "govde": ikidil("Besilik Sığır Uygulama Talimatı kapsamında besici ve üreticilere.",
                         "To fatteners and producers under the Feeder Cattle Implementation Instruction."),
         "rakam": {"deger": "@ithalat.y2025.besilik_bas", "ondalik": 0,
                   "etiket": ikidil("baş", "head")}},
        {"ust": ikidil("Kesimlik sığır", "Slaughter cattle"),
         "baslik": ikidil("Güney Amerika'dan", "From South America"),
         "govde": ikidil("Güney Amerika ülkelerinden canlı kesimlik sığır.",
                         "Live slaughter cattle from South American countries."),
         "rakam": {"deger": "@ithalat.y2025.kesimlik_bas", "ondalik": 0,
                   "etiket": ikidil("baş", "head")}},
        {"ust": ikidil("Sığır eti", "Beef"),
         "baslik": ikidil("Avrupa ve Ukrayna'dan", "From Europe and Ukraine"),
         "govde": ikidil(f"Taze ya da soğutulmuş: çeyrek karkasın yanında {tr_sayi(y25['kemiksiz_ton'])} "
                         f"ton kemiksiz et.",
                         f"Fresh or chilled: alongside the quarter carcasses, {en_sayi(y25['kemiksiz_ton'])} "
                         f"tonnes of boneless meat."),
         "rakam": {"deger": "@ithalat.y2025.ceyrek_karkas_ton", "ondalik": 0,
                   "etiket": ikidil("ton çeyrek karkas", "tonnes of quarter carcasses")}},
        {"ust": ikidil("Damızlık", "Breeding stock"),
         "baslik": ikidil("TİGEM'e teslim için", "For delivery to TİGEM"),
         "govde": ikidil("Tarım İşletmeleri Genel Müdürlüğü'ne teslim edilmek üzere damızlık sığır.",
                         "Breeding cattle for delivery to the General Directorate of Agricultural "
                         "Enterprises."),
         "rakam": {"deger": "@ithalat.y2025.damizlik_tigem_bas", "ondalik": 0,
                   "etiket": ikidil("baş", "head")}},
    ],
}

# ── §11 · dağıtım oranı · sıralama ───────────────────────────────────
do = kon["dagitim_orani"]


def kademe(k):
    if k["ust_bas"] is None:
        return ikidil(f"{tr_sayi(k['alt_bas'])} baş ve üzeri", f"{en_sayi(k['alt_bas'])} head or more")
    return ikidil(f"{tr_sayi(k['alt_bas'])}–{tr_sayi(k['ust_bas'])} baş",
                  f"{en_sayi(k['alt_bas'])}–{en_sayi(k['ust_bas'])} head")


g["dagitim_orani"] = {
    "tur": "siralama", "ondalik": 0, **YUZDE,
    "baslik": ikidil("Ahır büyüdükçe pay küçülüyor", "The bigger the barn, the smaller the share"),
    "birim": ikidil("kapasitenin yüzdesi · 200 baş ve üzeri ahırlar",
                    "share of capacity · barns of 200 head or more"),
    "kaynak": "HAYGEM · 2027 Yılı Besilik Sığır İthalatı Başvuru ve Değerlendirme Talimatı",
    "not": ikidil(
        f"Kapasitesi {do[0]['alt_bas']}–{do[0]['ust_bas']} baş olan ahır kapasitesinin "
        f"%{do[0]['oran_yuzde']}'si, {tr_sayi(do[-1]['alt_bas'])} baş ve üzeri olan %{do[-1]['oran_yuzde']}'ü "
        f"kadar hayvan alabiliyor. 2026'da hayvan teslim alan işletmenin kapasitesi "
        f"{tr_sayi(kon['carpan'], 1)} katsayısıyla büyütülüyor; dağıtım "
        f"{tr_sayi(kon['ahir_200_ve_ustu_bas'])} başı aşmıyor.",
        f"A barn with a capacity of {do[0]['alt_bas']}–{do[0]['ust_bas']} head may take animals equal "
        f"to {do[0]['oran_yuzde']}% of its capacity; one of {en_sayi(do[-1]['alt_bas'])} head or more, "
        f"{do[-1]['oran_yuzde']}%. For holdings that received animals in 2026 the capacity is multiplied "
        f"by {en_sayi(kon['carpan'], 1)}; distribution never exceeds "
        f"{en_sayi(kon['ahir_200_ve_ustu_bas'])} head."),
    "satirlar": [
        {"etiket": kademe(k), "deger": f"@besilik.kontenjan_2027.dagitim_orani.{i}.oran_yuzde",
         "rol": "vurgu" if i == 0 else ("ikincil" if i == len(do) - 1 else "sessiz")}
        for i, k in enumerate(do)],
}

# ── §11 · izin listesi · yığın ───────────────────────────────────────
ust, alt, asil = izin["ahir_200_ve_ustu"]["asil"], izin["ahir_200_alti"]["asil"], izin["asil_toplam"]
IZ = "@besilik.izin_listesi_2027"
g["izin_listesi"] = {
    "tur": "yigin",
    "baslik": ikidil(f"Küçük ahır: işletmelerin %{tr_sayi(T['izin_200_alti_isletme_pay_yuzde'], 1)}'ü, "
                     f"hayvanların %{tr_sayi(T['izin_200_alti_bas_pay_yuzde'], 1)}'i",
                     f"Small barns: {en_sayi(T['izin_200_alti_isletme_pay_yuzde'], 1)}% of holdings, "
                     f"{en_sayi(T['izin_200_alti_bas_pay_yuzde'], 1)}% of animals"),
    "kaynak": "HAYGEM · 2027 Yılı Besilik Sığır İthalatı izin listeleri, asil sıra",
    "not": ikidil(
        f"2027 izin listelerinin asil sırası. 200 baş ve üzeri ahırlarda {tr_sayi(ust['isletme'])} "
        f"işletme {tr_sayi(ust['bas'])} baş, 200 başın altında {tr_sayi(alt['isletme'])} işletme "
        f"{tr_sayi(alt['bas'])} baş alıyor.",
        f"Main lists of the 2027 permits. Barns of 200 head or more: {en_sayi(ust['isletme'])} "
        f"holdings, {en_sayi(ust['bas'])} head; barns under 200: {en_sayi(alt['isletme'])} holdings, "
        f"{en_sayi(alt['bas'])} head."),
    "cubuklar": [
        {"etiket": ikidil(f"İşletme · {tr_sayi(asil['isletme'])}", f"Holdings · {en_sayi(asil['isletme'])}"),
         "dilimler": [
             {"ad": ikidil("200 baş ve üzeri ahır", "Barns of 200+ head"), "rol": "ikincil",
              "deger": f"{IZ}.ahir_200_ve_ustu.asil.isletme"},
             {"ad": ikidil("200 başın altındaki ahır", "Barns under 200 head"), "rol": "vurgu",
              "deger": f"{IZ}.ahir_200_alti.asil.isletme"}]},
        {"etiket": ikidil(f"Hayvan · {tr_sayi(asil['bas'])} baş", f"Animals · {en_sayi(asil['bas'])} head"),
         "dilimler": [
             {"ad": ikidil("200 baş ve üzeri ahır", "Barns of 200+ head"), "rol": "ikincil",
              "deger": f"{IZ}.ahir_200_ve_ustu.asil.bas"},
             {"ad": ikidil("200 başın altındaki ahır", "Barns under 200 head"), "rol": "vurgu",
              "deger": f"{IZ}.ahir_200_alti.asil.bas"}]},
    ],
}

# ── §12 · besilik dananın yolu · işlem akışı ─────────────────────────
b1, b2 = kon["basvuru"]


def gun_ay(iso, en=False):
    AY_TR = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos",
             "Eylül", "Ekim", "Kasım", "Aralık"]
    AY_EN = ["January", "February", "March", "April", "May", "June", "July", "August",
             "September", "October", "November", "December"]
    y, a, gn = iso.split("-")
    return int(gn), (AY_EN if en else AY_TR)[int(a) - 1], y


(g1, ay_tr, yil1), (g2, _, _) = gun_ay(b1), gun_ay(b2)
ay_en = gun_ay(b1, en=True)[1]
g["besilik_yolu"] = {
    "tur": "islem_akisi",
    "baslik": ikidil("Başvurudan teslime yedi adım", "Seven steps from application to delivery"),
    "kaynak": "HAYGEM · 2027 Besilik Sığır Talimatı · Et ve Süt Kurumu duyuruları ve sözleşme davetleri",
    "not": ikidil(
        "Davet duyuruları tebliğ hükmünde; süresinde imzalanmayan talep iptal ediliyor. Besici, "
        "besi süresince hayvanı satamıyor ve kendi adına bile olsa başka bir işletmeye götüremiyor.",
        "Invitation notices count as formal notification; a request not signed in time is cancelled. "
        "During fattening the fattener may not sell the animal or move it to another holding, even one "
        "in their own name."),
    "adimlar": [
        {"aktor": ikidil("Besici", "Fattener"),
         "baslik": ikidil("Başvuru il ya da ilçe müdürlüğüne", "Application to the provincial or district directorate"),
         "sure": ikidil(f"2027 için {g1}–{g2} {ay_tr} {yil1}", f"For 2027: {g1}–{g2} {ay_en} {yil1}")},
        {"aktor": ikidil("HAYGEM", "HAYGEM"),
         "baslik": ikidil("Kapasite TÜRKVET'ten sınanır, izin listesi yayımlanır",
                          "Capacity is checked in TÜRKVET; the permit list is published")},
        {"aktor": ikidil("ESK", "ESK"),
         "baslik": ikidil("Davet listesi kurumun sitesinde ilan edilir",
                          "The invitation list is posted on the institution's website")},
        {"aktor": ikidil("Besici ya da noter onaylı vekili", "Fattener or notarised proxy"),
         "baslik": ikidil("Sözleşme listede yazılı kombinada imzalanır",
                          "The contract is signed at the plant named on the list"),
         "sure": ikidil("2027_8 ve 2027_9 listeleri: 4–14 Aralık 2026",
                        "Lists 2027_8 and 2027_9: 4–14 December 2026"),
         "cikti": ikidil("Noter onaylı taahhütname", "Notarised undertaking")},
        {"aktor": ikidil("Besici", "Fattener"),
         "baslik": ikidil("Bedel peşin ödenir", "The price is paid in advance"),
         "sure": ikidil("4–28 Aralık 2026", "4–28 December 2026")},
        {"aktor": ikidil("ESK ve besici", "ESK and fattener"),
         "baslik": ikidil("Teslimle sorumluluk besiciye geçer",
                          "On delivery, responsibility passes to the fattener"),
         "cikti": ikidil("Teslim-tesellüm tutanağı", "Delivery and receipt record")},
        {"aktor": ikidil("Besici", "Fattener"),
         "baslik": ikidil("Hayvan en az dört ay beslenir", "The animal is fattened for at least four months"),
         "secenekler": [
             ikidil("Geri alımsız: besi Bakanlık onaylı bir kesimhanede biter",
                    "Without buy-back: fattening ends at a ministry-approved slaughterhouse"),
             ikidil("Geri alımlı: hayvan kesim için ESK'ye döner",
                    "With buy-back: the animal returns to ESK for slaughter")]},
    ],
}

# ── §13 · dört fiyat · sıralama ──────────────────────────────────────
SATIS_ETIKET = [
    ("Geri alımsız · 161–300 kg", "No buy-back · 161–300 kg", "sessiz"),
    ("Geri alımsız · 301–399 kg", "No buy-back · 301–399 kg", "sessiz"),
    ("Geri alımlı · 200 baş ve üzeri ahır", "Buy-back · barns of 200+ head", "ikincil"),
    ("Geri alımlı · 200 başın altındaki ahır", "Buy-back · barns under 200 head", "vurgu"),
]
karkas = {k["tl_kg_kdv_haric"] for k in fiyat["karkas"]}
assert len(karkas) == 1, "karkas geri alım fiyatı ahır grubuna göre ayrışıyor; not yeniden yazılmalı"
karkas = karkas.pop()
g["besilik_fiyatlari"] = {
    "tur": "siralama", "ondalik": 0,
    "baslik": ikidil("Besilik danaya dört fiyat", "Four prices for a feeder calf"),
    "birim": ikidil("lira · canlı kilogram, KDV hariç", "lira · per kg live weight, excl. VAT"),
    "kaynak": "Et ve Süt Kurumu · Aralık 2026 besilik sığır satış ve karkas geri alım fiyatları",
    "not": ikidil(
        f"Aralık 2026 fiyat listesi. Bedel hafif grupta {kural['hesap_kg_hafif']}, ağır grupta "
        f"{kural['hesap_kg_agir']} kilogram üzerinden hesaplanıyor. Aralık 2026 karkas geri alım fiyat "
        f"listesinde karkasın kilogramı {tr_sayi(karkas)} lira (KDV hariç).",
        f"December 2026 price list. The price is calculated on {kural['hesap_kg_hafif']} kg for the "
        f"light group and {kural['hesap_kg_agir']} kg for the heavy group. On the December 2026 carcass "
        f"buy-back price list a kilogram of carcass is {en_sayi(karkas)} lira (excluding VAT)."),
    "satirlar": [
        {"etiket": ikidil(tr, en), "deger": f"@besilik.fiyat_aralik_2026.satis.{i}.tl_canli_kg", "rol": rol}
        for i, (tr, en, rol) in enumerate(SATIS_ETIKET)],
}
# Etiket sırası fiyat listesinin sırasına bağlı: sıra değişirse etiketler
# yanlış fiyata yapışır. Listedeki satış şekli ve ahır alanı sınanıyor.
for (tr, _, _), s in zip(SATIS_ETIKET, fiyat["satis"]):
    sekil = "Geri alımlı" if s["satis_sekli"].startswith("Geri alımlı") else "Geri alımsız"
    assert tr.startswith(sekil), f"fiyat satırı sırası değişmiş: {tr} ↔ {s}"
    if sekil == "Geri alımsız":
        assert s["agirlik"] in tr, f"ağırlık grubu tutmuyor: {tr} ↔ {s['agirlik']}"
    else:
        assert ("altında" in s["ahir"]) == ("altındaki" in tr), f"ahır grubu tutmuyor: {tr} ↔ {s['ahir']}"

# ── §14 · il ilk on · sıralama ───────────────────────────────────────
ilk_on = izin["il_ilk_on"]
g["il_ilk_on"] = {
    "tur": "siralama", "ondalik": 0,
    "baslik": ikidil(f"İthal danada Ankara önde: {tr_sayi(ilk_on[0]['bas'])} baş",
                     f"Ankara leads: {en_sayi(ilk_on[0]['bas'])} head"),
    "birim": ikidil("baş · 2027 izinleri, asil sıra", "head · 2027 permits, main list"),
    "kaynak": "HAYGEM · 2027 Yılı Besilik Sığır İthalatı izin listeleri, il toplamları",
    "not": ikidil(
        f"İlk on il, asil sıradaki {tr_sayi(asil['bas'])} başın %{tr_sayi(T['il_ilk_on_pay_yuzde'], 1)}'unu "
        f"alıyor; Ankara'nın payı %{tr_sayi(T['ankara_pay_yuzde'], 1)}. İzinler {asil['il_sayisi']} ile "
        f"yayılıyor.",
        f"The top ten provinces take {en_sayi(T['il_ilk_on_pay_yuzde'], 1)}% of the {en_sayi(asil['bas'])} "
        f"head on the main lists; Ankara's share is {en_sayi(T['ankara_pay_yuzde'], 1)}%. Permits are "
        f"spread across {asil['il_sayisi']} provinces."),
    "satirlar": [
        {"etiket": ikidil(il_adi(r["il"]), il_adi(r["il"])),
         "deger": f"@besilik.izin_listesi_2027.il_ilk_on.{i}.bas",
         "rol": "vurgu" if i == 0 else "sessiz"}
        for i, r in enumerate(ilk_on)],
}

# ── §15 · ahıra ve stoka · kartlar ───────────────────────────────────
g["damizlik_ve_stok"] = {
    "tur": "kartlar",
    "baslik": ikidil("Kesime değil, ahıra ve stoka", "For herds and stock, not slaughter"),
    "kaynak": "Et ve Süt Kurumu · 2024 Faaliyet Raporu · HAYGEM Bir Sürü Olsun Talimatı (2027)",
    "not": ikidil(
        f"Bir Sürü Olsun'a TÜRKVET'te kapasitesi en fazla {bs['kapasite_en_fazla_bas']} baş olan "
        f"işletmeler başvurabildi; başvuran, istediği her hayvan için {tr_sayi(bs['teminat_tl_hayvan_basi'])} "
        f"lira teminat yatırdı.",
        f"Only holdings registered in TÜRKVET with a capacity of up to {bs['kapasite_en_fazla_bas']} head "
        f"could apply to Bir Sürü Olsun; applicants lodged a deposit of "
        f"{en_sayi(bs['teminat_tl_hayvan_basi'])} lira for each animal requested."),
    "kartlar": [
        {"ust": ikidil("Damızlık düve", "Breeding heifers"),
         "baslik": ikidil("TİGEM işletmelerine", "To TİGEM farms"),
         "govde": ikidil("Damızlık Düve Temini İşbirliği Protokolü kapsamında teslim edildi.",
                         "Delivered under the Breeding Heifer Supply Cooperation Protocol."),
         "rakam": {"deger": "@kirilma_2024.tigem_damizlik_bas", "ondalik": 0,
                   "etiket": ikidil("baş · 2024", "head · 2024")}},
        {"ust": ikidil("Tampon stok", "Buffer stock"),
         "baslik": ikidil("Piyasaya müdahale için", "For market intervention"),
         "govde": ikidil("Besilik Sığır Temini İşbirliği Protokolü kapsamında TİGEM işletmelerine "
                         "teslim edildi.",
                         "Delivered to TİGEM farms under the Feeder Cattle Supply Cooperation Protocol."),
         "rakam": {"deger": "@kirilma_2024.tigem_besilik_stok_bas", "ondalik": 0,
                   "etiket": ikidil("baş · 2024", "head · 2024")}},
        {"ust": ikidil("Bir Sürü Olsun", "Bir Sürü Olsun"),
         "baslik": ikidil(f"{bs['grup_disi_bas']} gebe dişi, {bs['grup_erkek_bas']} erkek",
                          f"{bs['grup_disi_bas']} pregnant females, {bs['grup_erkek_bas']} male"),
         "govde": ikidil("Etçi ırk hayvanlar gruplar hâlinde yetiştiricilere veriliyor; her başvuru "
                         "sahibi önce bir grup alıyor.",
                         "Beef-breed animals go to breeders in groups (the project's name means "
                         "'Let There Be a Herd'); each applicant first receives one group."),
         "rakam": {"deger": "@bir_suru.grup_toplam_bas", "ondalik": 0,
                   "etiket": ikidil("baş · bir grup", "head · one group")}},
    ],
}

# ── §16 · müşteri payı · sıralama ────────────────────────────────────
MUSTERI = [("serbest_musteri", "Serbest müşteri", "Private buyers", "vurgu"),
           ("ordu_msb_jandarma", "Milli Savunma Bakanlığı ve Jandarma",
            "Ministry of National Defence and Gendarmerie", "ikincil"),
           ("magaza", "Kurumun mağazaları", "The institution's own stores", "sessiz"),
           ("kamu", "Öteki kamu kurumları", "Other public bodies", "sessiz")]
mp = D["satis"]["musteri_pay_yuzde"]
g["musteri_payi"] = {
    "tur": "siralama", "ondalik": 1, **YUZDE,
    "baslik": ikidil(f"Etin %{tr_sayi(mp['serbest_musteri'], 1)}'ü serbest müşteriye",
                     f"{en_sayi(mp['serbest_musteri'], 1)}% of the meat goes to private buyers"),
    "birim": ikidil("pay · satılan et ve et ürünü, kilogram", "share · meat and meat products sold, by weight"),
    "kaynak": "Et ve Süt Kurumu · 2025 Faaliyet Raporu, et satışlarının müşteriye göre dağılımı",
    "not": ikidil(
        "2025'te satılan et ve et ürünlerinin müşteriye göre dağılımı. Serbest müşteri gerçek ve "
        "tüzel kişiler; gövde etin neredeyse tamamı onlara gitti.",
        "Meat and meat products sold in 2025, by buyer. Private buyers are individuals and companies; "
        "almost all carcass meat went to them."),
    "satirlar": [
        {"etiket": ikidil(tr, en), "deger": f"@satis.musteri_pay_yuzde.{k}", "rol": rol}
        for k, tr, en, rol in MUSTERI],
}

# ── §17 · AB müdahale alımı · zaman çizelgesi ────────────────────────
smp25_tr = tr_sayi(smp_milyon["2025"], 1)
g["ab_mudahale"] = {
    "tur": "zaman_cizelgesi",
    "baslik": ikidil("Avrupa'da süt tozu: alım, stok, satış", "Milk powder in the EU: buy, store, sell"),
    "kaynak": ("AB Tüzükleri 1308/2013 ve 1370/2013 · Avrupa Komisyonu · TEPGE Süt Durum ve Tahmin 2025 · "
               "Et ve Süt Kurumu 2025 Faaliyet Raporu"),
    "not": ikidil(
        f"Kamu müdahalesi her yıl Şubat–Eylül arasında açık. Yağsız süt tozunda sabit alım fiyatı "
        f"100 kilogram için {tr_sayi(ab['ysst_referans_esigi_eur_100kg'], 2)} avro; tereyağında "
        f"{tr_sayi(ab['tereyagi_mudahale_fiyati_eur_100kg'], 2)} avro.",
        f"Public intervention is open every year from February to September. The fixed buying-in "
        f"price for skimmed milk powder is {en_sayi(ab['ysst_referans_esigi_eur_100kg'], 2)} euros per "
        f"100 kilograms; for butter, {en_sayi(ab['tereyagi_mudahale_fiyati_eur_100kg'], 2)} euros."),
    # AY ADI BAŞLIKTA, yil_ek'TE DEĞİL. Çizicinin yıl sütunu 62 piksel ve
    # yil_ek "1940–45" gibi bir aralığın ikinci yarısı için var; yıla boşluksuz
    # ekleniyor. 8 Aralık önizlemesinde ay adları sütuna sığmadı ve kelimenin
    # ortasından bölündü ("2016Ma / rt"). dogrula_grafik kural 14 bunu tutuyor.
    "olaylar": [
        {"yil": 2016,
         "baslik": ikidil("Mart: tavan doldu", "March: the ceiling is reached"),
         "aciklama": ikidil(
             f"Yağsız süt tozunda {tr_sayi(ab['ysst_sabit_fiyat_tavani_ton'])} tonluk sabit fiyat tavanı "
             f"doldu. Konsey tavanı aynı yıl önce {tr_sayi(ab['ysst_tavani_2016_ilk_ton'])}, sonra "
             f"{tr_sayi(ab['ysst_tavani_2016_son_ton'])} tona çıkardı.",
             f"The {en_sayi(ab['ysst_sabit_fiyat_tavani_ton'])}-tonne fixed-price ceiling for skimmed milk "
             f"powder is reached. The Council raises it that year first to "
             f"{en_sayi(ab['ysst_tavani_2016_ilk_ton'])} and then to {en_sayi(ab['ysst_tavani_2016_son_ton'])} "
             f"tonnes.")},
        {"yil": 2016,
         "baslik": ikidil(f"Kasım: depoda {tr_sayi(ab['kamu_stoku_kasim_2016_ton'])} ton",
                          f"November: {en_sayi(ab['kamu_stoku_kasim_2016_ton'])} tonnes in store"),
         "aciklama": ikidil(
             f"Komisyon, Eylül 2014'ten bu yana depolanan tozun {tr_sayi(ab['kamu_stoku_kasim_2016_ton'])} "
             f"tona ulaştığını açıkladı; stoktan ilk satış ihalesi {tr_sayi(ab['ilk_satis_ihalesi_ton'])} "
             f"tonla açıldı.",
             f"The Commission announces that powder stored since September 2014 has reached "
             f"{en_sayi(ab['kamu_stoku_kasim_2016_ton'])} tonnes; the first sale tender from the stock "
             f"opens with {en_sayi(ab['ilk_satis_ihalesi_ton'])} tonnes.")},
        {"yil": 2018,
         "baslik": ikidil("Sabit fiyata sıfır tavan", "A zero ceiling at fixed price"),
         "aciklama": ikidil(
             "Konsey 2018 ve 2019 için yağsız süt tozunda sabit fiyatlı alım tavanını sıfıra indirdi; "
             "müdahale alımı yalnız ihaleyle yapılır oldu.",
             "The Council sets the fixed-price ceiling for skimmed milk powder at zero for 2018 and "
             "2019; intervention buying continues by tender only.")},
        {"yil": 2019,
         "baslik": ikidil("Haziran: stok boşaldı", "June: the stock is cleared"),
         "aciklama": ikidil(
             f"2015–2017'de alınan {tr_sayi(ab['toplam_alim_2015_2017_ton'])} tonun son "
             f"{ab['son_satis_ton']} tonu satıldı. Komisyona göre süt fiyatı 2016 yazında kilogram "
             f"başına {ab['sut_fiyati_yaz_2016_sent_kg']} sentti, Mayıs 2019'da "
             f"{ab['sut_fiyati_mayis_2019_sent_kg']} sent.",
             f"The last {ab['son_satis_ton']} tonnes of the {en_sayi(ab['toplam_alim_2015_2017_ton'])} "
             f"tonnes bought in 2015–2017 are sold. According to the Commission, milk fetched "
             f"{ab['sut_fiyati_yaz_2016_sent_kg']} cents a kilogram in summer 2016 and "
             f"{ab['sut_fiyati_mayis_2019_sent_kg']} cents in May 2019.")},
        {"yil": 2025,
         "baslik": ikidil(f"ESK: {smp25_tr} milyon kilogram",
                          f"ESK: {en_sayi(smp_milyon['2025'], 1)} million kilograms"),
         "aciklama": ikidil(
             f"Et ve Süt Kurumu yağsız süt tozu aldı: TEPGE'nin tahminine göre Türkiye üretiminin "
             f"%{tr_sayi(tur['esk_ysst_alim_uretim_payi_2025_yuzde'], 1)}'ü. Toz beş e-ihaleyle, ihraç "
             f"koşuluyla satıldı.",
             f"The Meat and Milk Board buys skimmed milk powder: by TEPGE's estimate, "
             f"{en_sayi(tur['esk_ysst_alim_uretim_payi_2025_yuzde'], 1)}% of Türkiye's output. The powder is "
             f"sold in five e-tenders, on condition of export.")},
    ],
}
assert D["satis"]["yagsiz_sut_tozu_satisi"]["e_ihale_sayisi"] == 5, "e-ihale sayısı değişti; olay metni yeniden yazılmalı"

# ── §18 · künye ve net satışlar ──────────────────────────────────────
g["kunye_esk"] = {
    "tur": "kunye",
    "baslik": ikidil("Rakamlarla ESK 2025", "ESK in figures, 2025"),
    "kaynak": "Et ve Süt Kurumu · 2025 Faaliyet Raporu ve esk.gov.tr",
    "not": ikidil(
        "Sermayenin tamamı devlete ait. Kurum 2018'den 2022'ye her yıl faaliyet zararı verdi; 2023'ten "
        "bu yana kârda.",
        "The entire capital belongs to the state. The institution made an operating loss every year "
        "from 2018 to 2022; it has been in profit since 2023."),
    "kalemler": [
        {"deger": "@isyeri.isyeri_sayisi", "ondalik": 0,
         "etiket": ikidil("işyeri", "sites"), "alt": ikidil("2025 sonu", "end of 2025")},
        {"deger": "@isyeri.buyukbas_kesim_toplam_gun_bas", "ondalik": 0,
         "etiket": ikidil("baş/gün büyükbaş kesim", "cattle a day, slaughter capacity"),
         "alt": ikidil(f"{len(kap)} kombina", f"{len(kap)} plants")},
        {"deger": "@magaza.magaza_sayisi", "ondalik": 0,
         "etiket": ikidil("satış mağazası", "stores"),
         "alt": ikidil(f"{D['magaza']['magaza_il_sayisi']} ilde",
                       f"in {D['magaza']['magaza_il_sayisi']} provinces")},
        {"deger": "@finans.net_satis_tl.2025", "bolen": 1_000_000_000, "ondalik": 1,
         "etiket": ikidil("milyar lira net satış", "billion lira net sales"), "alt": ikidil("2025", "2025")},
        {"deger": "@finans.donem_net_kar_zarar_tl.2025", "bolen": 1_000_000_000, "ondalik": 2,
         "etiket": ikidil("milyar lira dönem net kârı", "billion lira net profit"),
         "alt": ikidil("2025", "2025")},
        {"deger": "@finans.sermaye_kayitli_tl", "bolen": 1_000_000_000, "ondalik": 3,
         "etiket": ikidil("milyar lira kayıtlı sermaye", "billion lira registered capital"),
         "alt": ikidil(f"{tr_sayi(fin['sermaye_odenmis_tl'] / 1e9, 3)} milyarı ödenmiş",
                       f"{en_sayi(fin['sermaye_odenmis_tl'] / 1e9, 3)} billion paid in")},
    ],
}

nsm = fin["net_satis_milyar_tl"]
g["net_satislar"] = {
    "tur": "cizgi", "bolen": 1_000_000_000, "ondalik": 1,
    "baslik": ikidil("Net satışlar 2023'ten bu yana katlandı", "Net sales have multiplied since 2023"),
    "birim": ikidil("milyar lira · net satışlar, cari fiyatlarla", "billion lira · net sales, current prices"),
    "kaynak": "Et ve Süt Kurumu · Faaliyet Raporları 2009–2025, gelir tabloları",
    "not": ikidil(
        f"Cari lira; enflasyondan arındırılmamış. Net satışlar 2022'de {tr_sayi(nsm['2022'], 2)} milyar, "
        f"2025'te {tr_sayi(nsm['2025'], 1)} milyar lira. 2025 satışlarının "
        f"{tr_sayi(fin['canli_sigir_satis_milyar_tl']['2025'], 1)} milyar lirası canlı sığır satışından.",
        f"Current lira, not adjusted for inflation. Net sales were {en_sayi(nsm['2022'], 2)} billion lira "
        f"in 2022 and {en_sayi(nsm['2025'], 1)} billion in 2025. Of 2025 sales, "
        f"{en_sayi(fin['canli_sigir_satis_milyar_tl']['2025'], 1)} billion lira came from selling live "
        f"cattle."),
    "seriler": [{"ad": ikidil("Net satışlar", "Net sales"), "rol": "vurgu",
                 "noktalar": {"liste": "@turetilmis.net_satis_kayitlari", "x": "yil", "y": "tl"}}],
}

cikti = {
    "_dosya": "ESK — Kurum Dosyası Sayı 08 · grafikler",
    "_kural": ("ELLE DÜZENLENMEZ. _raw/kur_grafikler.py üretir; notlardaki rakamlar "
               "data.json'dan okunur. Değişiklik betikte yapılır."),
    "_roller": "vurgu · ikincil · sessiz. Yığın tipleri sessiz KULLANMAZ (yalnız ikincil taranır).",
    "_isaret_duzeni": "Yüzde işareti TR'de önde, EN'de arkada.",
    "grafikler": g,
}
(KOK / "grafikler.json").write_text(json.dumps(cikti, ensure_ascii=False, indent=2), encoding="utf-8")

print(f"  ✓ {len(g)} grafik yazıldı")
for k, v in g.items():
    print(f"    {v['tur']:<17} {k}")
