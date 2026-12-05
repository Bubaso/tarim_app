/// Sosyal kuyruğunun panel tarafındaki okuması.
///
/// Tabloyu YAZAN taraf Python hattı (`sosyal_kuyrugu_bosalt.py`); burası
/// yalnız okuyor ve iki düğmeyle müdahale ediyor. Bu yüzden model tam
/// değil: `metin` ve `kare_adresi` panelde gösterilmiyor, çekilmiyor da.
///
/// SATIRIN İKİ CİNSİ VAR (3 Aralık 2026). Bir satır ya bir HABERE bağlı
/// (akış gönderisi) ya bir HİKÂYEYE (Story). Şemada `haber_id` ve
/// `hikaye_id` kolonlarından tam olarak biri dolu; model de o yüzden
/// ikisini de nullable tutuyor. Eski hâlinde `haber_id` zorunluydu ve
/// `j['haber_id'].toString()` null'da patlamıyor, `"null"` DİZESİ
/// üretiyordu — sessiz ve bulunması zor bir hata; nullable yapmanın asıl
/// gerekçesi bu.
library;

import 'package:tarim_app/core/constants/sosyal_hesaplar.dart';

class SosyalGonderi {
  const SosyalGonderi({
    required this.id,
    this.haberId,
    this.hikayeId,
    this.sira = 0,
    required this.mecra,
    required this.durum,
    this.disKimlik,
    this.hata,
    this.sayfaSayisi = 1,
    this.planlanan,
    this.gonderildiAt,
    required this.olusturuldu,
    this.haberBasligi,
    this.hikayeGrubu,
  });

  final String id;

  /// Akış gönderisiyse dolu. Story satırında null.
  final String? haberId;

  /// Story satırıysa dolu. Akış gönderisinde null.
  final String? hikayeId;

  /// `portal_stories.items` dizisindeki kart sırası (0 tabanlı).
  final int sira;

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

  /// Gömülü `portal_stories(group_title)` seçiminden.
  ///
  /// NEDEN KART BAŞLIĞI DEĞİL. Kartın kendi manşeti `items` dizisinin
  /// içinde; onu çekmek 60 satırın jsonb gövdesini indirmek demek. Grup
  /// adı satırı tanımaya yetiyor (ölçüm: hikâye başına ortalama 1,09 kart,
  /// yani çoğu satırda zaten tek kart var).
  final String? hikayeGrubu;

  /// Story satırı mı.
  bool get hikaye => mecra.endsWith('_story');

  bool get instagram => mecra.startsWith('instagram');
  bool get gitti => durum == 'gonderildi';
  bool get bekliyor => durum == 'kuyrukta' || durum == 'gonderiliyor';
  bool get sorunlu => durum == 'hata' || durum == 'iptal';

  /// Listede görünen ad.
  String get etiket {
    if (hikaye) {
      final g = (hikayeGrubu ?? '').trim();
      final ad = g.isEmpty ? 'Hikâye' : g;
      return sira == 0 ? ad : '$ad · ${sira + 1}. kart';
    }
    return haberBasligi ?? '(başlık yok)';
  }

  /// Mecra adının okunur hâli.
  String get mecraAdi => switch (mecra) {
        'instagram' => 'Instagram',
        'facebook' => 'Facebook',
        'instagram_story' => 'Instagram Story',
        'facebook_story' => 'Facebook Story',
        _ => mecra,
      };

  /// Mecradaki gönderinin adresi.
  ///
  /// INSTAGRAM'DA KISITLI: Graph API yayımda yalnız medya kimliği
  /// döndürüyor, `permalink` ayrı bir çağrı. O çağrıyı gönderim anında
  /// yapmıyoruz (hız sınırı ölçüldü), bu yüzden panelden doğrudan gönderiye
  /// gidilemiyor — profil açılıyor. Facebook'ta kimlik zaten adresin
  /// kendisi.
  ///
  /// STORY'DE HİÇ YOK: Story'nin kalıcı bir genel adresi yok, 24 saat sonra
  /// siliniyor. Her iki mecrada da profil/sayfa açılıyor.
  ///
  /// ADRESLER [SosyalHesaplar]'DAN GELİYOR. 5 Aralık 2026'ya kadar burada
  /// `instagram.com/tarimportali` ve `facebook.com/tarimportali` yazıyordu;
  /// ikisi de yanlıştı — bizim Instagram kullanıcı adımız `tarimportali_net`
  /// ve o ad başkasına ait, Facebook sayfasının ise kullanıcı adı hiç yok,
  /// `facebook.com/tarimportali` de bir başka sayfaya gidiyor. Panelden
  /// "gönderiyi gör"e basan yabancı hesaplara düşüyordu.
  String? get adres {
    final k = disKimlik;
    if (k == null || k.isEmpty) return null;
    if (instagram) return SosyalHesaplar.instagram;
    if (hikaye) return SosyalHesaplar.facebook;
    return 'https://www.facebook.com/${k.replaceAll('_', '/posts/')}';
  }

  static DateTime? _t(Object? v) =>
      v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

  static String? _m(Object? v) {
    final s = v?.toString();
    return (s == null || s.isEmpty || s == 'null') ? null : s;
  }

  factory SosyalGonderi.fromJson(Map<String, dynamic> j) {
    final haber = j['articles'];
    final hik = j['portal_stories'];
    return SosyalGonderi(
      id: j['id'].toString(),
      haberId: _m(j['haber_id']),
      hikayeId: _m(j['hikaye_id']),
      sira: (j['sira'] as num?)?.toInt() ?? 0,
      mecra: j['mecra']?.toString() ?? '',
      durum: j['durum']?.toString() ?? '',
      disKimlik: _m(j['dis_kimlik']),
      hata: _m(j['hata']),
      sayfaSayisi: (j['sayfa_sayisi'] as num?)?.toInt() ?? 1,
      planlanan: _t(j['planlanan']),
      gonderildiAt: _t(j['gonderildi_at']),
      olusturuldu: _t(j['olusturuldu']) ?? DateTime.now(),
      haberBasligi: haber is Map ? _m(haber['title']) : null,
      hikayeGrubu: hik is Map ? _m(hik['group_title']) : null,
    );
  }
}
