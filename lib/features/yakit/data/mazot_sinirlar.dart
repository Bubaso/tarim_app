import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flutter/services.dart' show rootBundle;

/// İl sınırları — `assets/harita/iller.json`.
///
/// NEDEN VARLIK, PAKETE GÖMÜLÜ DEĞİL. Dosya 96 KB ve dağıtımın JS tavanı
/// dar (`deploy.sh: JS_TAVAN`, pay ~25 KB). Varlık `main.dart.js` içine
/// girmiyor; yalnız /mazot sayfasını açan okur indiriyor (gzip ~28 KB).
///
/// KAYNAK VE LİSANS: `assets/harita/KAYNAK.md` — alpers/Turkey-Maps-GeoJSON,
/// Apache-2.0. Koordinatlar 3 ondalığa yuvarlandı (≈111 m); harita ~900
/// piksel genişken piksel başına ~1,8 km düşüyor, yani kayıp görünmüyor.
///
/// BİRLEŞTİRME PLAKA KODUYLA. Kaynak il adını da veriyor ama yazımı
/// uygulamanınkinden farklı ("Afyon" / "Afyonkarahisar"); iki ad listesi
/// tutmak ayrışma demekti. Ad `mazot_illeri.g.dart`ten geliyor.
class MazotSinirlar {
  const MazotSinirlar({
    required this.iller,
    required this.bati,
    required this.guney,
    required this.dogu,
    required this.kuzey,
  });

  /// plaka → parçalar → halkalar → noktalar. Nokta `Offset(boylam, enlem)`.
  final Map<int, List<List<List<Offset>>>> iller;

  final double bati, guney, dogu, kuzey;

  /// Boylamı enlemde daraltma çarpanı.
  ///
  /// Düz bir enlem/boylam çizimi Türkiye'yi yatay olarak şişirir: 39.
  /// paralelde bir boylam derecesi bir enlem derecesinden ~%22 kısa.
  /// Ortalama enlemin kosinüsüyle çarpmak bu oranı düzeltiyor —
  /// ülke ölçeğinde Mercator'a gerek yok.
  double get boylamCarpani => math.cos(((guney + kuzey) / 2) * math.pi / 180);

  double get enBirim => (dogu - bati) * boylamCarpani;
  double get boyBirim => kuzey - guney;

  /// Haritanın doğal en/boy oranı — kutu bu oranda kurulmalı, yoksa
  /// ülke eziliyor.
  double get oran => boyBirim == 0 ? 1 : enBirim / boyBirim;

  static MazotSinirlar coz(String ham) {
    final k = jsonDecode(ham) as Map<String, dynamic>;
    final s = (k['s'] as List).map((e) => (e as num).toDouble()).toList();
    final iller = <int, List<List<List<Offset>>>>{};
    (k['i'] as Map<String, dynamic>).forEach((kod, parcalar) {
      iller[int.parse(kod)] = [
        for (final p in parcalar as List)
          [
            for (final halka in p as List)
              [
                for (final n in halka as List)
                  Offset((n[0] as num).toDouble(), (n[1] as num).toDouble()),
              ],
          ],
      ];
    });
    return MazotSinirlar(
      iller: iller,
      bati: s[0],
      guney: s[1],
      dogu: s[2],
      kuzey: s[3],
    );
  }
}

/// Varlığı bir kez okuyup çözüyor. Çağıran taraf sonucu önbelleğe alıyor
/// (sağlayıcı), burada ikinci bir önbellek yok.
Future<MazotSinirlar> mazotSinirlariniYukle() async {
  final ham = await rootBundle.loadString('assets/harita/iller.json');
  return MazotSinirlar.coz(ham);
}
