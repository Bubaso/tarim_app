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

  /// Gösterilecek il adı. Veritabanındaki `il_adi` OPET'in BÜYÜK HARFLİ
  /// yazımı ("AFYONKARAHİSAR"); ekranda uygulamanın kendi doğru yazımı
  /// kullanılıyor.
  MazotIl? get il => kMazotIlPlakaya[ilKodu];

  String get adi => il?.ad ?? '';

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
