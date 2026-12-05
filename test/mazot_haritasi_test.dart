import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/features/yakit/data/models/mazot_fiyati.dart';
import 'package:tarim_app/features/yakit/data/models/mazot_illeri.g.dart';
import 'package:tarim_app/features/yakit/presentation/widgets/mazot_haritasi.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Mazot ısı haritası
// ──────────────────────────────────────────────────────────────────────────
//  Izgara 17 sütun; dar ekranda hücre ~19 piksele düşüyor. Taşma burada
//  sessiz değil GÖRÜNÜR bir hata (sarı-siyah bant) ama ancak o genişlikte
//  çalıştırılırsa ortaya çıkıyor. Sınav üç genişlikte de çiziyor.
//
//  Fiyatlar gerçek ölçümden: 3 Aralık 2026'da 91,22 (İstanbul Anadolu) –
//  94,14 (Bitlis) arasıydı.
// ══════════════════════════════════════════════════════════════════════════

MazotFiyati _f(int plaka, double fiyat) => MazotFiyati(
      ilKodu: plaka,
      fiyat: fiyat,
      gecerlilik: DateTime(2026, 12, 3),
      yurudugu: 2,
    );

/// 82 ilin tamamı, gerçek aralığa yayılmış.
List<MazotFiyati> _tumIller() {
  final iller = kMazotIlleri;
  return [
    for (var i = 0; i < iller.length; i++)
      _f(iller[i].plaka, 91.22 + (94.14 - 91.22) * i / (iller.length - 1)),
  ];
}

Widget _sar(Widget c, double genislik, {bool koyu = false}) => MaterialApp(
      theme: ThemeData(brightness: koyu ? Brightness.dark : Brightness.light),
      home: Scaffold(
        body: SingleChildScrollView(
          child: SizedBox(width: genislik, child: c),
        ),
      ),
    );

void main() {
  group('harita taşmıyor', () {
    for (final g in [320.0, 360.0, 420.0, 700.0, 1280.0]) {
      testWidgets('$g piksel', (t) async {
        t.view.physicalSize = Size(g, 900);
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);

        await t.pumpWidget(_sar(
          MazotHaritasi(
            fiyatlar: _tumIller(),
            isDark: false,
            onSec: (_) {},
          ),
          g,
        ));
        await t.pump();
        expect(tester_hataYok(), isTrue);
      });
    }

    testWidgets('koyu temada da çiziliyor', (t) async {
      await t.pumpWidget(_sar(
        MazotHaritasi(fiyatlar: _tumIller(), isDark: true, onSec: (_) {}),
        420,
      ));
      await t.pump();
      expect(tester_hataYok(), isTrue);
    });
  });

  group('davranış', () {
    testWidgets('veri yoksa hiç çizilmiyor', (t) async {
      await t.pumpWidget(_sar(
        MazotHaritasi(fiyatlar: const [], isDark: false, onSec: (_) {}),
        420,
      ));
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('efsane iki uçta gerçek rakamı yazıyor', (t) async {
      await t.pumpWidget(_sar(
        MazotHaritasi(fiyatlar: _tumIller(), isDark: false, onSec: (_) {}),
        700,
      ));
      await t.pump();
      expect(find.text('91,22 TL/L'), findsOneWidget);
      expect(find.text('94,14 TL/L'), findsOneWidget);
    });

    testWidgets('bir ile dokununca o il bildiriliyor', (t) async {
      MazotIl? secilen;
      await t.pumpWidget(_sar(
        MazotHaritasi(
          fiyatlar: _tumIller(),
          isDark: false,
          onSec: (il) => secilen = il,
        ),
        700,
      ));
      await t.pump();
      await t.tap(find.byType(InkWell).first, warnIfMissed: false);
      expect(secilen, isNotNull);
    });

    testWidgets('fiyatı olmayan il boş çiziliyor, renklenmiyor', (t) async {
      // Yalnız Konya'nın fiyatı var; kalan 80 hücre boş çerçeve olmalı.
      await t.pumpWidget(_sar(
        MazotHaritasi(
          fiyatlar: [_f(42, 93.57)],
          isDark: false,
          onSec: (_) {},
        ),
        700,
      ));
      await t.pump();
      // Dokunulabilir tek hücre: Konya.
      expect(find.byType(InkWell), findsOneWidget);
    });
  });
}

/// Çizim sırasında taşma/çerçeve hatası oluştu mu.
bool tester_hataYok() {
  final h = TestWidgetsFlutterBinding.instance.takeException();
  return h == null;
}
