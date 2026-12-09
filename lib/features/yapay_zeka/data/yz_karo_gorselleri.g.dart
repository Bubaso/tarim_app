// ÜRETİLMİŞ DOSYA — ELLE DEĞİŞTİRİLMEZ.
// Kaynak: content/yapay_zeka_dijital_tarim/_raw/karo_gorselleri.json (+ gorseller.json)
// Üretici: content/yapay_zeka_dijital_tarim/_raw/karo_gorseli_uret.py
//
// Merkez sayfadaki başlık karolarının görseli (estetik turu, 9 Aralık
// 2026): başlığın kendi görselinden 5:2 kırpılmış 520 × 208 webp. Kaynak
// satırı görselin gorseller.json'daki satırı. YALNIZ erteli paketten içe
// aktarılır (test/yz_erteli_test.dart).

class YzKaroGorseli {
  const YzKaroGorseli({required this.adres, required this.kaynakTr, required this.kaynakEn});
  final String adres;
  final String kaynakTr, kaynakEn;
  String kaynak(bool en) => en ? kaynakEn : kaynakTr;
}

const Map<String, YzKaroGorseli> kYzKaroGorselleri = {
  "bugun-nerede-duruyoruz": YzKaroGorseli(
    adres: "/yz/karo/bugun-nerede-duruyoruz.webp",
    kaynakTr: "Fotoğraf: Kayseri İl Tarım ve Orman Müdürlüğü",
    kaynakEn: "Photo: Kayseri Provincial Directorate of Agriculture and Forestry",
  ),
  "kavramlar": YzKaroGorseli(
    adres: "/yz/karo/kavramlar.webp",
    kaynakTr: "Fotoğraf: Wikimedia Commons / bdk (CC BY-SA 3.0)",
    kaynakEn: "Photo: Wikimedia Commons / bdk (CC BY-SA 3.0)",
  ),
  "tarihce": YzKaroGorseli(
    adres: "/yz/karo/tarihce.webp",
    kaynakTr: "Fotoğraf: NASA (kamu malı)",
    kaynakEn: "Photo: NASA (public domain)",
  ),
  "toprak-ve-arazi": YzKaroGorseli(
    adres: "/yz/karo/toprak-ve-arazi.webp",
    kaynakTr: "Fotoğraf: Balıkesir İl Tarım ve Orman Müdürlüğü",
    kaynakEn: "Photo: Balıkesir Provincial Directorate of Agriculture and Forestry",
  ),
  "tohum-islah-genetik": YzKaroGorseli(
    adres: "/yz/karo/tohum-islah-genetik.webp",
    kaynakTr: "Fotoğraf: John Innes Centre (basın bülteni görseli)",
    kaynakEn: "Photo: John Innes Centre (press release image)",
  ),
  "ekim-ve-degisken-oran": YzKaroGorseli(
    adres: "/yz/karo/ekim-ve-degisken-oran.webp",
    kaynakTr: "Fotoğraf: University of Nebraska–Lincoln, CropWatch",
    kaynakEn: "Photo: University of Nebraska–Lincoln, CropWatch",
  ),
  "sulama-ve-su": YzKaroGorseli(
    adres: "/yz/karo/sulama-ve-su.webp",
    kaynakTr: "Fotoğraf: Atatürk Toprak, Su ve Tarımsal Meteoroloji Araştırma Enstitüsü Müdürlüğü",
    kaynakEn: "Photo: Atatürk Soil, Water and Agricultural Meteorology Research Institute",
  ),
  "goruntu-isleme-ve-hedefli-ilaclama": YzKaroGorseli(
    adres: "/yz/karo/goruntu-isleme-ve-hedefli-ilaclama.webp",
    kaynakTr: "Fotoğraf: John Deere / AEM basın odası (newsroom.aem.org)",
    kaynakEn: "Photo: John Deere / AEM press room (newsroom.aem.org)",
  ),
  "urun-izleme-ve-verim-tahmini": YzKaroGorseli(
    adres: "/yz/karo/urun-izleme-ve-verim-tahmini.webp",
    kaynakTr: "Görsel: Şimşek 2023, Türk Uzaktan Algılama ve CBS Dergisi 4(2) (CC BY-NC-ND 4.0)",
    kaynakEn: "Image: Şimşek 2023, Türk Uzaktan Algılama ve CBS Dergisi 4(2) (CC BY-NC-ND 4.0)",
  ),
  "hasat-ve-robotik": YzKaroGorseli(
    adres: "/yz/karo/hasat-ve-robotik.webp",
    kaynakTr: "Fotoğraf: FHI (Federatie van technologiebranches) haberi",
    kaynakEn: "Photo: FHI (Federatie van technologiebranches) news item",
  ),
  "hasat-sonrasi": YzKaroGorseli(
    adres: "/yz/karo/hasat-sonrasi.webp",
    kaynakTr: "Görsel: TOMRA Food (ürün görseli)",
    kaynakEn: "Image: TOMRA Food (product image)",
  ),
  "hayvancilik": YzKaroGorseli(
    adres: "/yz/karo/hayvancilik.webp",
    kaynakTr: "Fotoğraf: Wikimedia Commons / Anoek2012 (CC BY-SA 3.0)",
    kaynakEn: "Photo: Wikimedia Commons / Anoek2012 (CC BY-SA 3.0)",
  ),
  "sera-ve-kontrollu-ortam": YzKaroGorseli(
    adres: "/yz/karo/sera-ve-kontrollu-ortam.webp",
    kaynakTr: "Fotoğraf: Kayseri İl Tarım ve Orman Müdürlüğü",
    kaynakEn: "Photo: Kayseri Provincial Directorate of Agriculture and Forestry",
  ),
  "su-urunleri": YzKaroGorseli(
    adres: "/yz/karo/su-urunleri.webp",
    kaynakTr: "Fotoğraf: David Broad / Wikimedia Commons (CC BY 3.0)",
    kaynakEn: "Photo: David Broad / Wikimedia Commons (CC BY 3.0)",
  ),
  "ormancilik": YzKaroGorseli(
    adres: "/yz/karo/ormancilik.webp",
    kaynakTr: "Görüntü: European Union, Copernicus Sentinel-2 imagery",
    kaynakEn: "Image: European Union, Copernicus Sentinel-2 imagery",
  ),
  "pazar-fiyat-tedarik": YzKaroGorseli(
    adres: "/yz/karo/pazar-fiyat-tedarik.webp",
    kaynakTr: "Fotoğraf: Professor Phisigma / Wikimedia Commons (CC BY-SA 3.0)",
    kaynakEn: "Photo: Professor Phisigma / Wikimedia Commons (CC BY-SA 3.0)",
  ),
  "iklim-risk-sigorta": YzKaroGorseli(
    adres: "/yz/karo/iklim-risk-sigorta.webp",
    kaynakTr: "Harita: NASA Earth Observatory / Lauren Dauphin, GRACE-FO verisi (National Drought Mitigation Center)",
    kaynakEn: "Map: NASA Earth Observatory / Lauren Dauphin, GRACE-FO data (National Drought Mitigation Center)",
  ),
  "danismanlik-ve-dil-modelleri": YzKaroGorseli(
    adres: "/yz/karo/danismanlik-ve-dil-modelleri.webp",
    kaynakTr: "Fotoğraf: AfricaRice",
    kaynakEn: "Photo: AfricaRice",
  ),
  "uydu-ve-uzaktan-algilama": YzKaroGorseli(
    adres: "/yz/karo/uydu-ve-uzaktan-algilama.webp",
    kaynakTr: "Fotoğraf: TÜBİTAK UZAY",
    kaynakEn: "Photo: TÜBİTAK UZAY",
  ),
  "sensorler-ve-iot": YzKaroGorseli(
    adres: "/yz/karo/sensorler-ve-iot.webp",
    kaynakTr: "Görsel: Civelek 2022, Journal of Agricultural Sciences (Tarım Bilimleri Dergisi) 28(3), Şekil 3 (CC BY 4.0)",
    kaynakEn: "Image: Civelek 2022, Journal of Agricultural Sciences (Tarım Bilimleri Dergisi) 28(3), Fig. 3 (CC BY 4.0)",
  ),
  "veri-sahiplik-platform": YzKaroGorseli(
    adres: "/yz/karo/veri-sahiplik-platform.webp",
    kaynakTr: "Fotoğraf: Isparta İl Tarım ve Orman Müdürlüğü",
    kaynakEn: "Photo: Isparta Provincial Directorate of Agriculture and Forestry",
  ),
  "dunyada-durum": YzKaroGorseli(
    adres: "/yz/karo/dunyada-durum.webp",
    kaynakTr: "Fotoğraf: PIB / News On AIR (Akashvani)",
    kaynakEn: "Photo: PIB / News On AIR (Akashvani)",
  ),
  "turkiyede-durum": YzKaroGorseli(
    adres: "/yz/karo/turkiyede-durum.webp",
    kaynakTr: "Fotoğraf: Tekirdağ İl Tarım ve Orman Müdürlüğü",
    kaynakEn: "Photo: Tekirdağ Provincial Directorate of Agriculture and Forestry",
  ),
  "mevzuat-ve-politika": YzKaroGorseli(
    adres: "/yz/karo/mevzuat-ve-politika.webp",
    kaynakTr: "Fotoğraf: MarcelX42 / Wikimedia Commons (CC BY-SA 4.0)",
    kaynakEn: "Photo: MarcelX42 / Wikimedia Commons (CC BY-SA 4.0)",
  ),
  "turkiye-dizini": YzKaroGorseli(
    adres: "/yz/karo/turkiye-dizini.webp",
    kaynakTr: "Görsel: AgCurate (şirket sitesindeki ürün ekran görüntüsü)",
    kaynakEn: "Image: AgCurate (product screenshot from the company website)",
  ),
  "riskler-ve-sinirlar": YzKaroGorseli(
    adres: "/yz/karo/riskler-ve-sinirlar.webp",
    kaynakTr: "Görsel: Ramcharan ve ark. 2019, Frontiers in Plant Science, Şekil 3 (CC BY)",
    kaynakEn: "Image: Ramcharan et al. 2019, Frontiers in Plant Science, Fig. 3 (CC BY)",
  ),
  "basarisizliklar-ve-abartilar": YzKaroGorseli(
    adres: "/yz/karo/basarisizliklar-ve-abartilar.webp",
    kaynakTr: "Fotoğraf: AppHarvest (tanıtım görseli)",
    kaynakEn: "Photo: AppHarvest (promotional image)",
  ),
};
