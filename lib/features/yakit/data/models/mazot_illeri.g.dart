// ÜRETİLMİŞ DOSYA — elle düzenlemeyin.
//
// Kaynak: `lib/features/yapay_zeka/data/yz_atlas.g.dart` içindeki
// `kYzAtlasIller` (81 il, doğrulanmış Türkçe yazım) artı İstanbul'un ikinci
// yakası. Slug kısmı `functions/index.js` içinde `MAZOT_ILLERI` olarak da
// duruyor; ikisi aynı kaynaktan, aynı kuralla.
//
// NEDEN KOPYALANDI, YZ'DEN IMPORT EDİLMEDİ. Yapay Zeka bölümünün ekranları
// ERTELİ pakette; oradan veri çekmek o paketi ilk yüke sokma riski taşıyor
// ve dağıtımın JS tavanı dar.
//
// NEDEN ÖNCEDEN HESAPLANMIŞ SLUG. Dart'ın `toLowerCase()`u 'I' → 'i'
// çeviriyor; Türkçede 'ı' olmalı ve 'IĞDIR' bozuluyor. Slug kuralı haber
// sluglarıyla aynı; 82 ilin 82'sinde OPET'in kendi sayfa adresleriyle
// birebir uyuştuğu doğrulandı.
//
// IZGARA ALANLARI KALDIRILDI (5 Ara 2026): harita artık kare ızgara değil,
// gerçek il sınırları (`assets/harita/iller.json`). Sınır verisi plaka
// koduyla birleşiyor, ızgara yerine ihtiyaç kalmadı.

class MazotIl {
  const MazotIl(this.plaka, this.ad, this.slug);

  /// Plaka kodu; İstanbul Avrupa için OPET'in 934'ü. Sınır verisi 1–81
  /// taşıyor, 934 haritada ayrı çizilmiyor — İstanbul tek il.
  final int plaka;
  final String ad;
  final String slug;
}

const List<MazotIl> kMazotIlleri = [
  MazotIl(1, "Adana", 'adana'),
  MazotIl(2, "Adıyaman", 'adiyaman'),
  MazotIl(3, "Afyonkarahisar", 'afyonkarahisar'),
  MazotIl(4, "Ağrı", 'agri'),
  MazotIl(5, "Amasya", 'amasya'),
  MazotIl(6, "Ankara", 'ankara'),
  MazotIl(7, "Antalya", 'antalya'),
  MazotIl(8, "Artvin", 'artvin'),
  MazotIl(9, "Aydın", 'aydin'),
  MazotIl(10, "Balıkesir", 'balikesir'),
  MazotIl(11, "Bilecik", 'bilecik'),
  MazotIl(12, "Bingöl", 'bingol'),
  MazotIl(13, "Bitlis", 'bitlis'),
  MazotIl(14, "Bolu", 'bolu'),
  MazotIl(15, "Burdur", 'burdur'),
  MazotIl(16, "Bursa", 'bursa'),
  MazotIl(17, "Çanakkale", 'canakkale'),
  MazotIl(18, "Çankırı", 'cankiri'),
  MazotIl(19, "Çorum", 'corum'),
  MazotIl(20, "Denizli", 'denizli'),
  MazotIl(21, "Diyarbakır", 'diyarbakir'),
  MazotIl(22, "Edirne", 'edirne'),
  MazotIl(23, "Elazığ", 'elazig'),
  MazotIl(24, "Erzincan", 'erzincan'),
  MazotIl(25, "Erzurum", 'erzurum'),
  MazotIl(26, "Eskişehir", 'eskisehir'),
  MazotIl(27, "Gaziantep", 'gaziantep'),
  MazotIl(28, "Giresun", 'giresun'),
  MazotIl(29, "Gümüşhane", 'gumushane'),
  MazotIl(30, "Hakkari", 'hakkari'),
  MazotIl(31, "Hatay", 'hatay'),
  MazotIl(32, "Isparta", 'isparta'),
  MazotIl(33, "Mersin", 'mersin'),
  MazotIl(34, "İstanbul (Anadolu)", 'istanbul-anadolu'),
  MazotIl(934, "İstanbul (Avrupa)", 'istanbul-avrupa'),
  MazotIl(35, "İzmir", 'izmir'),
  MazotIl(36, "Kars", 'kars'),
  MazotIl(37, "Kastamonu", 'kastamonu'),
  MazotIl(38, "Kayseri", 'kayseri'),
  MazotIl(39, "Kırklareli", 'kirklareli'),
  MazotIl(40, "Kırşehir", 'kirsehir'),
  MazotIl(41, "Kocaeli", 'kocaeli'),
  MazotIl(42, "Konya", 'konya'),
  MazotIl(43, "Kütahya", 'kutahya'),
  MazotIl(44, "Malatya", 'malatya'),
  MazotIl(45, "Manisa", 'manisa'),
  MazotIl(46, "Kahramanmaraş", 'kahramanmaras'),
  MazotIl(47, "Mardin", 'mardin'),
  MazotIl(48, "Muğla", 'mugla'),
  MazotIl(49, "Muş", 'mus'),
  MazotIl(50, "Nevşehir", 'nevsehir'),
  MazotIl(51, "Niğde", 'nigde'),
  MazotIl(52, "Ordu", 'ordu'),
  MazotIl(53, "Rize", 'rize'),
  MazotIl(54, "Sakarya", 'sakarya'),
  MazotIl(55, "Samsun", 'samsun'),
  MazotIl(56, "Siirt", 'siirt'),
  MazotIl(57, "Sinop", 'sinop'),
  MazotIl(58, "Sivas", 'sivas'),
  MazotIl(59, "Tekirdağ", 'tekirdag'),
  MazotIl(60, "Tokat", 'tokat'),
  MazotIl(61, "Trabzon", 'trabzon'),
  MazotIl(62, "Tunceli", 'tunceli'),
  MazotIl(63, "Şanlıurfa", 'sanliurfa'),
  MazotIl(64, "Uşak", 'usak'),
  MazotIl(65, "Van", 'van'),
  MazotIl(66, "Yozgat", 'yozgat'),
  MazotIl(67, "Zonguldak", 'zonguldak'),
  MazotIl(68, "Aksaray", 'aksaray'),
  MazotIl(69, "Bayburt", 'bayburt'),
  MazotIl(70, "Karaman", 'karaman'),
  MazotIl(71, "Kırıkkale", 'kirikkale'),
  MazotIl(72, "Batman", 'batman'),
  MazotIl(73, "Şırnak", 'sirnak'),
  MazotIl(74, "Bartın", 'bartin'),
  MazotIl(75, "Ardahan", 'ardahan'),
  MazotIl(76, "Iğdır", 'igdir'),
  MazotIl(77, "Yalova", 'yalova'),
  MazotIl(78, "Karabük", 'karabuk'),
  MazotIl(79, "Kilis", 'kilis'),
  MazotIl(80, "Osmaniye", 'osmaniye'),
  MazotIl(81, "Düzce", 'duzce'),
];

/// Plaka kodundan il. Veritabanı `il_kodu` taşıyor, ekran adı buradan alıyor.
final Map<int, MazotIl> kMazotIlPlakaya = {
  for (final il in kMazotIlleri) il.plaka: il,
};

/// Adresten il. `/mazot/konya`.
final Map<String, MazotIl> kMazotIlSluga = {
  for (final il in kMazotIlleri) il.slug: il,
};
