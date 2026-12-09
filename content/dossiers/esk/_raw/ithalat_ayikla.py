#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ithalat.json — İKİNCİ KAPI: kurumun kendi cümleleriyle ithalat.

faaliyet.json yıllık seriyi taşıyor; burada metnin dayandığı CÜMLELER ve
seride bulunmayan bileşenler duruyor (TİGEM'e giden 20.772 baş gibi).

ŞERH (metne girmez): 2025 damızlık toplamı 22.758 yazılı, bileşenleri
20.772 + 1985 = 22.757; TÜKETBİR'e teslim aynı raporda bir yerde 1985, bir
yerde 1981. Bu yüzden metin yalnız TİGEM bileşenini sayıyla verir.
"""
import json, pathlib, re, sys

KOK = pathlib.Path(__file__).parent
KD = KOK / "kaynak_dosyalari"
R = {y: re.sub(r"\s+", " ", (KD / f"esk_faaliyet_{y}.txt").read_text(encoding="utf-8"))
     for y in ("2017", "2019", "2025")}
hata = []


def dayanak(yil, parca):
    if parca not in R[yil]:
        hata.append(f"{yil} FR'de yok: {parca[:80]}")
    return parca


c = {
    "amac_2025": dayanak("2025", "Kırmızı et piyasalarında dönemsel olarak yaşanan arz-talep dengesizliği nedeniyle fiyat dalgalanmaları hem üreticiyi hem de tüketiciyi olumsuz etkilemektedir."),
    "et_2025": dayanak("2025", "Kırmızı et arz açığını gidermek ve spekülatif fiyat hareketliliğinin önüne geçmek amacıyla Kurumumuzca Avrupa ülkeleri ve Ukrayna’dan toplam 7.144 ton taze/soğutulmuş kemiksiz sığır eti ve 49.978 ton taze/soğutulmuş çeyrek karkas sığır eti ithalatı gerçekleştirilmiştir."),
    "kesimlik_2025": dayanak("2025", "Güney Amerika ülkelerinden 130.884 baş canlı kesimlik sığır ithalatı gerçekleştirilmiştir."),
    "besilik_2025": dayanak("2025", "“Besilik Sığır Uygulama Talimatı” kapsamında 2025 yılında besici/üreticilere verilmek üzere 425.751 baş besilik sığır ithalatı gerçekleştirilmiştir."),
    "damizlik_2025": dayanak("2025", "Kurumumuz tarafından Tarım İşletmeleri Genel Müdürlüğüne (TİGEM) teslim edilmek üzere 20.772 baş damızlık sığır"),
    "kademeli_son": dayanak("2025", "Ülkemizin canlı hayvan varlığını ve üretimini artırmaya yönelik orta ve uzun vadeli politikalar uygulanarak, canlı hayvan stoku güçlendirilecek ve ithalat kademeli olarak sonlandırılacaktır."),
    "kiralama_2025": dayanak("2025", "2025 yılında Kurumumuz tarafından temin edilen sığırların kesilinceye kadar bakım ve beslemelerinin yapılması için kamu ve özel çiftliklerle kiralama protokol/sözleşmesi yapılmıştır."),
    "tigem_kiralama_2025": dayanak("2025", "Kurumumuz ile TİGEM arasında Kiralama Protokolü ve Büyükbaş ile Küçükbaş Hayvan Alım Sözleşmesi imzalanmıştır."),
    "sozlesmeli_2025": dayanak("2025", "Sözleşmeli Besiciliğin Desteklenmesine İlişkin Cumhurbaşkanı Kararı kapsamında 2025 yılında üreticilerle 9 adet yeni sözleşme imzalanmıştır."),
    "alim_fiyati_2025": dayanak("2025", "ESK besicileri korumak ve hayvancılığın sürdürülebilirliğine katkı sağlamak amacıyla üretim maliyetlerini göz önünde bulundurarak hayvan alım fiyatlarını güncellemektedir."),
    "sut_garantisi_2025": dayanak("2025", "Arz -talep dengesinin bozulduğu dönemlerde uygulanan süt regülasyonu kapsamında üreticilere alım garantisi sunulmakta; bu sayede damızlık hayvan varlığının korunması ve üretim kapasitesinin devamlılığı sağlanmaktadır."),
    "kapilar_2017": dayanak("2017", "Kapıkule Gümrük Müdürlüğü, Bandırma, Derince, İskenderun, Mersin, Samsun, T ekirdağ ve T rabzon Limanları ile Kombinalarımızda ithal edilen hayvanların kabulleri yapılmıştır."),
    "ithalatsiz_2019": dayanak("2019", "2019 yılında ithal canlı hayvan alımının yapılmadığı görülmektedir."),
    "yerli_2019": dayanak("2019", "2018 yılında Kurumumuz yerli alımlarda 157.096 baş sığır alımı yapmış olup 2019 yılında alımlar % 54 artarak 242.049 baş olarak gerçekleşmiştir."),
}
m17 = re.search(r"90\.726 505\.446 193\.794 4\.160 10\.605 8\.817", R["2017"])
if not m17:
    hata.append("2017 ithalat satırı (90.726 505.446 …) bulunamadı")

if hata:
    print("✗ ithalat_ayikla durdu:")
    for h in hata:
        print("   ·", h)
    sys.exit(1)

d = {
    "_kaynak": "ESK faaliyet raporları 2017, 2019, 2025",
    "_cekim": "2026-12-08",
    "y2025": {"besilik_bas": 425_751, "kesimlik_bas": 130_884, "kemiksiz_ton": 7_144,
              "ceyrek_karkas_ton": 49_978, "damizlik_tigem_bas": 20_772, "sozlesmeli_yeni_sozlesme": 9},
    "y2017": {"kesimlik_bas": 90_726, "besilik_bas": 505_446, "koyun_kuzu_bas": 193_794,
              "kemiksiz_ton": 4_160, "don_karkas_ton": 10_605, "taze_karkas_ton": 8_817},
    "kabul_noktasi_2017": ["Kapıkule", "Bandırma", "Derince", "İskenderun", "Mersin", "Samsun",
                           "Tekirdağ", "Trabzon"],
    "kabul_noktasi_sayisi_2017": 8,
    "yerli_2019": {"onceki_yil_bas": 157_096, "bas": 242_049, "artis_yuzde": 54},
    "_damizlik_serhi": "2025 toplamı 22.758 yazılı; bileşenler 20.772 + 1985 = 22.757. TÜKETBİR teslimi "
                       "bir yerde 1985, bir yerde 1981. Metne yalnız TİGEM bileşeni girer.",
    "_dayanak": c,
}
(KOK / "ithalat.json").write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"✓ ithalat.json — {len(c)} cümle kaynakta bulundu")
