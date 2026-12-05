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
}
