import 'mazot_illeri.g.dart';

/// Bir ildeki yürürlükteki motorin pompa fiyatı.
///
/// `yakit_son_fiyatlar` görünümünden okunuyor. Fiyat İLAN fiyatı: yürürlüğe
/// girdiği gün yazılıyor ve bir sonraki ilana kadar geçerli. Ölçüldü (Konya,
/// 2022–2026, 752 nokta): ardışık değişim arası ortanca 2 gün, en uzun
/// boşluk 10 gün. Yani "4 gündür yürürlükte" bayatlık değil, bilgi.
class MazotFiyati {
  const MazotFiyati({
    required this.ilKodu,
    required this.fiyat,
    required this.gecerlilik,
    required this.yurudugu,
    this.kaynakUrl,
    this.birlesik = false,
  });

  /// Plaka kodu; İstanbul Avrupa için OPET'in 934'ü.
  final int ilKodu;

  /// TL/litre, KDV dahil.
  final double fiyat;

  /// Fiyatın yürürlüğe girdiği gün.
  final DateTime gecerlilik;

  /// Kaç gündür yürürlükte (görünüm hesaplıyor).
  final int yurudugu;

  /// Kaynağın o ile ait kendi sayfası — künyedeki bağlantı.
  final String? kaynakUrl;

  /// İki yakası birleştirilmiş İstanbul satırı mı.
  final bool birlesik;

  /// Gösterilecek il adı. Veritabanındaki `il_adi` OPET'in BÜYÜK HARFLİ
  /// yazımı ("AFYONKARAHİSAR"); ekranda uygulamanın kendi doğru yazımı
  /// kullanılıyor.
  MazotIl? get il => kMazotIlPlakaya[ilKodu];

  String get adi => birlesik ? 'İstanbul' : (il?.ad ?? '');

  /// Dokununca açılacak sayfanın slug'ı.
  String get gidilecekSlug => birlesik ? 'istanbul' : (il?.slug ?? '');

  factory MazotFiyati.fromJson(Map<String, dynamic> json) {
    return MazotFiyati(
      ilKodu: (json['il_kodu'] as num).toInt(),
      fiyat: (json['fiyat'] as num).toDouble(),
      gecerlilik: DateTime.parse(json['gecerlilik'] as String),
      yurudugu: (json['yurudugu_gun'] as num?)?.toInt() ?? 0,
      kaynakUrl: json['kaynak_url'] as String?,
    );
  }
}

/// 82 SATIR → 81 İL.
///
/// Türkiye'de 81 il var; veritabanında 82 satır duruyor çünkü OPET
/// İstanbul'un iki yakasını ayrı fiyatlıyor (34 Anadolu, 934 Avrupa).
/// Satırları il saymak İstanbul'u iki kez saymak demekti — 6 Aralık
/// 2026'da canlıda liste "Bütün iller (82)" yazıyor, ortalama da 82
/// satırın ortalamasıydı.
///
/// İstanbul tek satıra iniyor, fiyatı iki yakanın ortalaması — harita
/// zaten aynısını yapıyor, liste ve ortalama artık onunla aynı rakamı
/// söylüyor. İki yakanın kendi rakamları `/mazot/istanbul` sayfasında
/// ayrı ayrı duruyor.
List<MazotFiyati> illereIndirge(List<MazotFiyati> hepsi) {
  final yakalar = hepsi.where((f) => f.ilKodu == 34 || f.ilKodu == 934);
  if (yakalar.length < 2) return hepsi;
  final bas = yakalar.first;
  final ortalama =
      yakalar.map((f) => f.fiyat).reduce((a, b) => a + b) / yakalar.length;
  // Birleşik satır 34'ün YERİNDE duruyor: sorgu plaka sırasına göre
  // geliyor ve 934 listenin en sonuna düşüyordu.
  return [
    for (final f in hepsi)
      if (f.ilKodu == 34)
        MazotFiyati(
          ilKodu: 34,
          fiyat: ortalama,
          gecerlilik: bas.gecerlilik,
          yurudugu: bas.yurudugu,
          kaynakUrl: bas.kaynakUrl,
          birlesik: true,
        )
      else if (f.ilKodu != 934)
        f,
  ];
}

/// Bir ilin fiyat geçmişindeki iki komşu nokta — "ne kadar değişti" için.
class MazotDegisim {
  const MazotDegisim(this.onceki, this.oncekiGun);
  final double onceki;
  final DateTime oncekiGun;
}

/// Ülke geneli özet — anasayfa kartının verisi.
///
/// Ortalama ve ARALIK birlikte taşınıyor; kart ikisini birden gösteriyor.
class MazotUlusal {
  const MazotUlusal({
    required this.ortalama,
    required this.enAz,
    required this.enCok,
    required this.gun,
    required this.ilSayisi,
    this.oncekiOrtalama,
  });

  final double ortalama;
  final double enAz;
  final double enCok;
  final DateTime gun;
  final int ilSayisi;

  /// Bir önceki ilanın ortalaması; eksik gün varsa null.
  final double? oncekiOrtalama;

  double? get degisimYuzde {
    final o = oncekiOrtalama;
    if (o == null || o == 0) return null;
    return (ortalama - o) / o * 100;
  }

  int get yurudugu => DateTime.now().difference(gun).inDays;
}
