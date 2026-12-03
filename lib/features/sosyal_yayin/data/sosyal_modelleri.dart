/// Sosyal kuyruğunun panel tarafındaki okuması.
///
/// Tabloyu YAZAN taraf Python hattı (`sosyal_kuyrugu_bosalt.py`); burası
/// yalnız okuyor ve iki düğmeyle müdahale ediyor. Bu yüzden model tam
/// değil: `metin` ve `kare_adresi` panelde gösterilmiyor, çekilmiyor da.
library;

class SosyalGonderi {
  const SosyalGonderi({
    required this.id,
    required this.haberId,
    required this.mecra,
    required this.durum,
    this.disKimlik,
    this.hata,
    this.sayfaSayisi = 1,
    this.planlanan,
    this.gonderildiAt,
    required this.olusturuldu,
    this.haberBasligi,
  });

  final String id;
  final String haberId;
  final String mecra;
  final String durum;
  final String? disKimlik;
  final String? hata;
  final int sayfaSayisi;
  final DateTime? planlanan;
  final DateTime? gonderildiAt;
  final DateTime olusturuldu;

  /// Gömülü `articles(title)` seçiminden geliyor. Haber silinmişse null —
  /// satır da cascade ile gider, yani pratikte dolu.
  final String? haberBasligi;

  bool get instagram => mecra == 'instagram';
  bool get gitti => durum == 'gonderildi';
  bool get bekliyor => durum == 'kuyrukta' || durum == 'gonderiliyor';
  bool get sorunlu => durum == 'hata' || durum == 'iptal';

  /// Mecradaki gönderinin adresi.
  ///
  /// INSTAGRAM'DA KISITLI: Graph API yayımda yalnız medya kimliği
  /// döndürüyor, `permalink` ayrı bir çağrı. O çağrıyı gönderim anında
  /// yapmıyoruz (hız sınırı ölçüldü), bu yüzden panelden doğrudan gönderiye
  /// gidilemiyor — profil açılıyor. Facebook'ta kimlik zaten adresin
  /// kendisi.
  String? get adres {
    final k = disKimlik;
    if (k == null || k.isEmpty) return null;
    if (instagram) return 'https://www.instagram.com/tarimportali/';
    return 'https://www.facebook.com/${k.replaceAll('_', '/posts/')}';
  }

  static DateTime? _t(Object? v) =>
      v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

  factory SosyalGonderi.fromJson(Map<String, dynamic> j) {
    final haber = j['articles'];
    return SosyalGonderi(
      id: j['id'].toString(),
      haberId: j['haber_id'].toString(),
      mecra: j['mecra']?.toString() ?? '',
      durum: j['durum']?.toString() ?? '',
      disKimlik: j['dis_kimlik']?.toString(),
      hata: j['hata']?.toString(),
      sayfaSayisi: (j['sayfa_sayisi'] as num?)?.toInt() ?? 1,
      planlanan: _t(j['planlanan']),
      gonderildiAt: _t(j['gonderildi_at']),
      olusturuldu: _t(j['olusturuldu']) ?? DateTime.now(),
      haberBasligi: haber is Map ? haber['title']?.toString() : null,
    );
  }
}
