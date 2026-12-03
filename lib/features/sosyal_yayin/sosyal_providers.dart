import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/sosyal_deposu.dart';
import 'data/sosyal_modelleri.dart';

final sosyalDeposuProvider =
    Provider<SosyalDeposu>((ref) => SosyalDeposu(Supabase.instance.client));

final sosyalGonderilerProvider = FutureProvider<List<SosyalGonderi>>(
  (ref) => ref.read(sosyalDeposuProvider).sonGonderiler(),
);

final sosyalDurumSayilariProvider = FutureProvider<Map<String, int>>(
  (ref) => ref.read(sosyalDeposuProvider).durumSayilari(),
);

final sosyalIsaretsizlerProvider =
    FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.read(sosyalDeposuProvider).isaretsizYayinlar(),
);

/// Sekme rozeti: bekleyen + hatalı.
///
/// NEDEN HATA DA SAYILIYOR. Bekleyen satır kendiliğinden gidiyor, hatalı
/// satır gitmiyor — panele girenin görmesi gereken sayı ikisinin toplamı.
/// Yalnız "kuyrukta"yı saymak, on beş dakikada bir sıfırlanan ve hiçbir şey
/// anlatmayan bir rozet olurdu.
final sosyalIlgiSayisiProvider = FutureProvider<int>((ref) async {
  final s = await ref.watch(sosyalDurumSayilariProvider.future);
  return (s['kuyrukta'] ?? 0) + (s['gonderiliyor'] ?? 0) + (s['hata'] ?? 0);
});

/// Hikâye hattının anahtarları (`sosyal_ayarlar`).
///
/// Tablo yoksa boş harita dönüyor; ekran da eksik anahtarı AÇIK sayıyor —
/// veritabanındaki `sosyal_ayar()` ile aynı varsayım. Üç yerde aynı
/// varsayımın durması tekrar değil, üçünün birbirine yalan söylememesi.
final sosyalAyarlarProvider = FutureProvider<Map<String, bool>>(
  (ref) => ref.read(sosyalDeposuProvider).ayarlar(),
);
