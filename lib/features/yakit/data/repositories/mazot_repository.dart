import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/mazot_fiyati.dart';

/// Pompa fiyatlarını kendi veritabanımızdan okur.
///
/// Emtia hattıyla aynı ilke: dış API'ye TARAYICIDAN gidilmiyor. Fiyatı
/// Python hattı topluyor ve doğruluyor (OPET birincil, Petrol Ofisi çapraz
/// denetim); uygulamanın tek yaptığı hazır görünümü okumak. Veri gelmezse
/// ekran rakam göstermiyor — yanlış fiyat göstermektense hiç göstermemek
/// doğru.
class MazotRepository {
  MazotRepository(this._supabase);

  final SupabaseClient _supabase;

  static const _dagitici = 'opet';
  static const _urun = 'motorin';

  /// Bütün illerin yürürlükteki fiyatı — TEK sorgu.
  ///
  /// `ascending: true` AÇIKÇA yazılı: PostgREST istemcisinde `.order()`
  /// varsayılanı AZALAN ve bu depoda daha önce sergi bandını ters akıtmıştı.
  Future<List<MazotFiyati>> sonFiyatlar() async {
    try {
      final yanit = await _supabase
          .from('yakit_son_fiyatlar')
          .select('il_kodu, fiyat, gecerlilik, kaynak_url, yurudugu_gun')
          .eq('dagitici', _dagitici)
          .eq('urun', _urun)
          .order('il_kodu', ascending: true);

      return (yanit as List)
          .map((s) => MazotFiyati.fromJson(s as Map<String, dynamic>))
          .toList();
    } catch (e) {
      if (kDebugMode) print('sonFiyatlar error: $e');
      return [];
    }
  }

  /// Bir ilin bir önceki ilan fiyatı — "ne kadar değişti" için.
  ///
  /// İki satır çekilip ikincisi alınıyor: görünüm yalnız sonuncuyu veriyor.
  Future<MazotDegisim?> oncekiFiyat(int ilKodu) async {
    try {
      final yanit = await _supabase
          .from('yakit_fiyatlari')
          .select('fiyat, gecerlilik')
          .eq('dagitici', _dagitici)
          .eq('urun', _urun)
          .eq('il_kodu', ilKodu)
          .order('gecerlilik', ascending: false)
          .limit(2);

      final satirlar = yanit as List;
      if (satirlar.length < 2) return null;
      final onceki = satirlar[1] as Map<String, dynamic>;
      return MazotDegisim(
        (onceki['fiyat'] as num).toDouble(),
        DateTime.parse(onceki['gecerlilik'] as String),
      );
    } catch (e) {
      if (kDebugMode) print('oncekiFiyat error: $e');
      return null;
    }
  }

  /// Ülke geneli özet — anasayfa kartı için.
  ///
  /// ORTALAMA TEK BAŞINA YAYIMLANMIYOR, aralıkla birlikte veriliyor. 81 ilin
  /// ortalaması kimsenin pompada ödediği rakam değil; kart bunu saklarsa
  /// okur tek bir ulusal fiyat olduğunu sanır. Ölçüldü: iller arası fark
  /// 2,92 TL/L — yani aralık ortalamadan daha çok şey söylüyor.
  ///
  /// SAYIM İL BAZINDA: tablo İstanbul'u iki yaka olarak tutuyor, günde 82
  /// satır geliyor ama Türkiye'de 81 il var. İki yaka tek ile indiriliyor,
  /// yoksa kart "82 il ortalaması" yazıyor ve İstanbul iki kez sayılıyordu.
  ///
  /// TEK SORGU: son 200 satır (82 il × ~2,4 gün) çekilip güne göre
  /// gruplanıyor. İki ayrı sorgu yerine bir tane, çünkü "bir önceki ilan"
  /// tarihi önceden bilinmiyor.
  Future<MazotUlusal?> ulusal() async {
    try {
      final yanit = await _supabase
          .from('yakit_fiyatlari')
          .select('il_kodu, fiyat, gecerlilik')
          .eq('dagitici', _dagitici)
          .eq('urun', _urun)
          .order('gecerlilik', ascending: false)
          .limit(200);

      final gruplar = <String, Map<int, List<double>>>{};
      for (final ham in (yanit as List)) {
        final s = ham as Map<String, dynamic>;
        final kod = (s['il_kodu'] as num).toInt();
        gruplar
            .putIfAbsent(s['gecerlilik'] as String, () => <int, List<double>>{})
            .putIfAbsent(kod == 934 ? 34 : kod, () => <double>[])
            .add((s['fiyat'] as num).toDouble());
      }
      if (gruplar.isEmpty) return null;

      List<double> iller(Map<int, List<double>> g) => [
            for (final l in g.values) l.reduce((a, b) => a + b) / l.length,
          ];

      final gunler = gruplar.keys.toList()..sort((a, b) => b.compareTo(a));
      final bugun = iller(gruplar[gunler.first]!);
      double ort(List<double> l) => l.reduce((a, b) => a + b) / l.length;

      // Önceki gün YALNIZCA tam gelmişse kullanılıyor: 200 satırlık pencerenin
      // kenarında yarım kalan bir gün, ortalamayı eksik illerle hesaplatır ve
      // değişim yüzdesi uydurma çıkar.
      double? onceki;
      if (gunler.length > 1) {
        final oncekiGun = iller(gruplar[gunler[1]]!);
        if (oncekiGun.length >= bugun.length) onceki = ort(oncekiGun);
      }

      return MazotUlusal(
        ortalama: ort(bugun),
        enAz: bugun.reduce((a, b) => a < b ? a : b),
        enCok: bugun.reduce((a, b) => a > b ? a : b),
        gun: DateTime.parse(gunler.first),
        oncekiOrtalama: onceki,
        ilSayisi: bugun.length,
      );
    } catch (e) {
      if (kDebugMode) print('ulusal error: $e');
      return null;
    }
  }
}
