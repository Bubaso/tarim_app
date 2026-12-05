import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/supabase_client.dart';
import '../data/models/mazot_fiyati.dart';
import '../data/repositories/mazot_repository.dart';

final mazotRepositoryProvider = Provider<MazotRepository>((ref) {
  return MazotRepository(ref.watch(supabaseClientProvider));
});

/// Bütün illerin yürürlükteki fiyatı.
///
/// Realtime abonelik bilerek yok: ilan fiyatı ortalama iki günde bir
/// değişiyor, açık bir soket gün boyu gelmeyecek bir güncellemeyi bekler.
final mazotFiyatlariProvider = FutureProvider<List<MazotFiyati>>((ref) {
  return ref.watch(mazotRepositoryProvider).sonFiyatlar();
});

/// Tek ilin fiyatı — listeden okunuyor, ayrı sorgu atılmıyor.
final mazotIlFiyatiProvider =
    Provider.family<MazotFiyati?, int>((ref, plaka) {
  final hepsi = ref.watch(mazotFiyatlariProvider).valueOrNull;
  if (hepsi == null) return null;
  for (final f in hepsi) {
    if (f.ilKodu == plaka) return f;
  }
  return null;
});

/// Bir önceki ilan fiyatı — yalnız il sayfasında isteniyor.
final mazotDegisimProvider =
    FutureProvider.family<MazotDegisim?, int>((ref, plaka) {
  return ref.watch(mazotRepositoryProvider).oncekiFiyat(plaka);
});
