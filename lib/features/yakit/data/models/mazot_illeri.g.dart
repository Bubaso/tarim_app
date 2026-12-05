// ÜRETİLMİŞ DOSYA — elle düzenlemeyin.
//
// Kaynak: `lib/features/yapay_zeka/data/yz_atlas.g.dart` içindeki
// `kYzAtlasIller` (81 il: doğrulanmış Türkçe yazım + ızgara yeri) artı
// İstanbul'un ikinci yakası. Aynı tablonun slug kısmı
// `functions/index.js` içinde `MAZOT_ILLERI` olarak da duruyor.
//
// NEDEN KOPYALANDI, YZ'DEN IMPORT EDİLMEDİ. Yapay Zeka bölümünün ekranları
// ERTELİ pakette; oradan veri çekmek o paketi ilk yüke sokma riski taşıyor
// ve dağıtımın JS tavanı var. 82 satırlık durağan bir tabloyu kopyalamak,
// paket sınırını zorlamaktan ucuz.
//
// NEDEN ÖNCEDEN HESAPLANMIŞ SLUG. Dart'ın `toLowerCase()`u 'I' → 'i'
// çeviriyor; Türkçede 'ı' olmalı ve 'IĞDIR' bozuluyor. Slug kuralı haber
// sluglarıyla aynı; 82 ilin 82'sinde OPET'in kendi sayfa adresleriyle
// birebir uyuştuğu doğrulandı.
//
// IZGARA: sütun batıdan doğuya, satır kuzeyden güneye (0'dan). İstanbul
// ızgarada TEK hücre — iki yaka ayrı fiyatlanıyor ama haritada bir kare;
// Avrupa yakası bu yüzden (-1, -1) taşıyor, yani haritada çizilmiyor.

class MazotIl {
  const MazotIl(this.plaka, this.ad, this.slug, this.sutun, this.satir);

  /// Plaka kodu; İstanbul Avrupa için OPET'in 934'ü.
  final int plaka;
  final String ad;
  final String slug;

  /// Harita ızgarasındaki yeri. -1 ise haritada çizilmiyor.
  final int sutun;
  final int satir;

  bool get haritada => sutun >= 0 && satir >= 0;
}

const int kMazotIzgaraSutun = 17;
const int kMazotIzgaraSatir = 7;

const List<MazotIl> kMazotIlleri = [
  MazotIl(1, "Adana", 'adana', 8, 5),
  MazotIl(2, "Adıyaman", 'adiyaman', 10, 4),
  MazotIl(3, "Afyonkarahisar", 'afyonkarahisar', 4, 3),
  MazotIl(4, "Ağrı", 'agri', 15, 2),
  MazotIl(5, "Amasya", 'amasya', 8, 1),
  MazotIl(6, "Ankara", 'ankara', 6, 2),
  MazotIl(7, "Antalya", 'antalya', 4, 5),
  MazotIl(8, "Artvin", 'artvin', 14, 1),
  MazotIl(9, "Aydın", 'aydin', 2, 4),
  MazotIl(10, "Balıkesir", 'balikesir', 1, 2),
  MazotIl(11, "Bilecik", 'bilecik', 3, 2),
  MazotIl(12, "Bingöl", 'bingol', 13, 3),
  MazotIl(13, "Bitlis", 'bitlis', 15, 4),
  MazotIl(14, "Bolu", 'bolu', 5, 2),
  MazotIl(15, "Burdur", 'burdur', 4, 4),
  MazotIl(16, "Bursa", 'bursa', 2, 2),
  MazotIl(17, "Çanakkale", 'canakkale', 0, 2),
  MazotIl(18, "Çankırı", 'cankiri', 6, 1),
  MazotIl(19, "Çorum", 'corum', 7, 1),
  MazotIl(20, "Denizli", 'denizli', 3, 5),
  MazotIl(21, "Diyarbakır", 'diyarbakir', 12, 4),
  MazotIl(22, "Edirne", 'edirne', 0, 0),
  MazotIl(23, "Elazığ", 'elazig', 11, 3),
  MazotIl(24, "Erzincan", 'erzincan', 12, 2),
  MazotIl(25, "Erzurum", 'erzurum', 14, 2),
  MazotIl(26, "Eskişehir", 'eskisehir', 4, 2),
  MazotIl(27, "Gaziantep", 'gaziantep', 10, 5),
  MazotIl(28, "Giresun", 'giresun', 11, 1),
  MazotIl(29, "Gümüşhane", 'gumushane', 11, 2),
  MazotIl(30, "Hakkari", 'hakkari', 16, 5),
  MazotIl(31, "Hatay", 'hatay', 9, 6),
  MazotIl(32, "Isparta", 'isparta', 5, 4),
  MazotIl(33, "Mersin", 'mersin', 7, 5),
  MazotIl(34, "İstanbul (Anadolu)", 'istanbul-anadolu', 2, 1),
  MazotIl(934, "İstanbul (Avrupa)", 'istanbul-avrupa', -1, -1),
  MazotIl(35, "İzmir", 'izmir', 1, 4),
  MazotIl(36, "Kars", 'kars', 16, 1),
  MazotIl(37, "Kastamonu", 'kastamonu', 7, 0),
  MazotIl(38, "Kayseri", 'kayseri', 9, 3),
  MazotIl(39, "Kırklareli", 'kirklareli', 1, 0),
  MazotIl(40, "Kırşehir", 'kirsehir', 7, 3),
  MazotIl(41, "Kocaeli", 'kocaeli', 3, 0),
  MazotIl(42, "Konya", 'konya', 6, 4),
  MazotIl(43, "Kütahya", 'kutahya', 3, 3),
  MazotIl(44, "Malatya", 'malatya', 11, 4),
  MazotIl(45, "Manisa", 'manisa', 1, 3),
  MazotIl(46, "Kahramanmaraş", 'kahramanmaras', 9, 4),
  MazotIl(47, "Mardin", 'mardin', 13, 5),
  MazotIl(48, "Muğla", 'mugla', 2, 5),
  MazotIl(49, "Muş", 'mus', 14, 3),
  MazotIl(50, "Nevşehir", 'nevsehir', 8, 3),
  MazotIl(51, "Niğde", 'nigde', 8, 4),
  MazotIl(52, "Ordu", 'ordu', 10, 1),
  MazotIl(53, "Rize", 'rize', 13, 1),
  MazotIl(54, "Sakarya", 'sakarya', 4, 1),
  MazotIl(55, "Samsun", 'samsun', 9, 1),
  MazotIl(56, "Siirt", 'siirt', 14, 4),
  MazotIl(57, "Sinop", 'sinop', 8, 0),
  MazotIl(58, "Sivas", 'sivas', 10, 2),
  MazotIl(59, "Tekirdağ", 'tekirdag', 1, 1),
  MazotIl(60, "Tokat", 'tokat', 9, 2),
  MazotIl(61, "Trabzon", 'trabzon', 12, 1),
  MazotIl(62, "Tunceli", 'tunceli', 12, 3),
  MazotIl(63, "Şanlıurfa", 'sanliurfa', 11, 5),
  MazotIl(64, "Uşak", 'usak', 3, 4),
  MazotIl(65, "Van", 'van', 16, 4),
  MazotIl(66, "Yozgat", 'yozgat', 8, 2),
  MazotIl(67, "Zonguldak", 'zonguldak', 4, 0),
  MazotIl(68, "Aksaray", 'aksaray', 7, 4),
  MazotIl(69, "Bayburt", 'bayburt', 13, 2),
  MazotIl(70, "Karaman", 'karaman', 6, 5),
  MazotIl(71, "Kırıkkale", 'kirikkale', 7, 2),
  MazotIl(72, "Batman", 'batman', 13, 4),
  MazotIl(73, "Şırnak", 'sirnak', 15, 5),
  MazotIl(74, "Bartın", 'bartin', 5, 0),
  MazotIl(75, "Ardahan", 'ardahan', 15, 1),
  MazotIl(76, "Iğdır", 'igdir', 16, 2),
  MazotIl(77, "Yalova", 'yalova', 3, 1),
  MazotIl(78, "Karabük", 'karabuk', 6, 0),
  MazotIl(79, "Kilis", 'kilis', 10, 6),
  MazotIl(80, "Osmaniye", 'osmaniye', 9, 5),
  MazotIl(81, "Düzce", 'duzce', 5, 1),
];

/// Plaka kodundan il. Veritabanı `il_kodu` taşıyor, ekran adı buradan alıyor.
final Map<int, MazotIl> kMazotIlPlakaya = {
  for (final il in kMazotIlleri) il.plaka: il,
};

/// Adresten il. `/mazot/konya`.
final Map<String, MazotIl> kMazotIlSluga = {
  for (final il in kMazotIlleri) il.slug: il,
};

/// Izgara yerinden il — harita bu haritadan çiziliyor.
final Map<(int, int), MazotIl> kMazotIzgara = {
  for (final il in kMazotIlleri)
    if (il.haritada) (il.sutun, il.satir): il,
};
