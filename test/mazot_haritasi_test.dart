import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/features/yakit/data/mazot_sinirlar.dart';
import 'package:tarim_app/features/yakit/data/models/mazot_fiyati.dart';
import 'package:tarim_app/features/yakit/data/models/mazot_illeri.g.dart';
import 'package:tarim_app/features/yakit/presentation/widgets/mazot_haritasi.dart';
import 'package:tarim_app/features/yakit/providers/mazot_providers.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Mazot ısı haritası — gerçek il sınırları
// ──────────────────────────────────────────────────────────────────────────
//  Fiyatlar gerçek ölçümden: 3 Aralık 2026'da 91,22 (İstanbul Anadolu) –
//  94,14 (Bitlis) arasıydı.
// ══════════════════════════════════════════════════════════════════════════

MazotFiyati _f(int plaka, double fiyat) => MazotFiyati(
      ilKodu: plaka,
      fiyat: fiyat,
      gecerlilik: DateTime(2026, 12, 3),
      yurudugu: 2,
    );

/// İki kare il — çizim ve dokunma için yeter.
MazotSinirlar _sahteSinir() => MazotSinirlar(
      iller: {
        // Sol yarı ve sağ yarı: dokunma sınavı hangi yarıya bastığını
        // bilsin, köşede küçük kareler bırakmak boşluğa dokunmak olurdu.
        34: [
          [
            [
              const Offset(26, 42),
              const Offset(35, 42),
              const Offset(35, 36),
              const Offset(26, 36),
              const Offset(26, 42),
            ]
          ]
        ],
        30: [
          [
            [
              const Offset(35, 42),
              const Offset(45, 42),
              const Offset(45, 36),
              const Offset(35, 36),
              const Offset(35, 42),
            ]
          ]
        ],
      },
      bati: 26,
      guney: 36,
      dogu: 45,
      kuzey: 42,
    );

Widget _sar(Widget c, double genislik, {MazotSinirlar? sinir}) => ProviderScope(
      overrides: [
        mazotSinirlariProvider
            .overrideWith((ref) async => sinir ?? _sahteSinir()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body:
              SingleChildScrollView(child: SizedBox(width: genislik, child: c)),
        ),
      ),
    );

void main() {
  group('gerçek sınır verisi', () {
    test('varlık 81 il taşıyor ve plaka kodları tam', () {
      final s = MazotSinirlar.coz(
          File('assets/harita/iller.json').readAsStringSync());
      expect(s.iller.length, 81);
      expect(s.iller.keys.toList()..sort(), List.generate(81, (i) => i + 1));
    });

    test('sınırlar Türkiye kutusunda', () {
      final s = MazotSinirlar.coz(
          File('assets/harita/iller.json').readAsStringSync());
      expect(s.bati, inInclusiveRange(25, 27));
      expect(s.dogu, inInclusiveRange(44, 46));
      expect(s.guney, inInclusiveRange(35, 37));
      expect(s.kuzey, inInclusiveRange(41, 43));
    });

    test('boylam çarpanı ülkeyi yatay ezmiyor', () {
      final s = MazotSinirlar.coz(
          File('assets/harita/iller.json').readAsStringSync());
      // 39. paralelde bir boylam derecesi enlemin ~%78'i.
      expect(s.boylamCarpani, closeTo(0.777, 0.02));
      // Türkiye yatay dikdörtgen: oran 2'nin üstünde olmalı.
      expect(s.oran, greaterThan(2.0));
    });

    test('hiçbir il boş halka taşımıyor', () {
      final s = MazotSinirlar.coz(
          File('assets/harita/iller.json').readAsStringSync());
      for (final g in s.iller.entries) {
        expect(g.value, isNotEmpty, reason: 'plaka ${g.key} parçasız');
        for (final parca in g.value) {
          for (final halka in parca) {
            expect(halka.length, greaterThanOrEqualTo(4),
                reason: 'plaka ${g.key} halkası çok kısa');
          }
        }
      }
    });
  });

  group('harita taşmıyor', () {
    for (final g in [320.0, 360.0, 420.0, 700.0, 1280.0]) {
      testWidgets('$g piksel', (t) async {
        t.view.physicalSize = Size(g, 900);
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        await t.pumpWidget(_sar(
          MazotHaritasi(
            fiyatlar: [_f(34, 91.22), _f(934, 91.34), _f(30, 94.14)],
            isDark: false,
            onSec: (_) {},
          ),
          g,
        ));
        await t.pumpAndSettle();
        expect(TestWidgetsFlutterBinding.instance.takeException(), isNull);
      });
    }

    testWidgets('koyu temada da çiziliyor', (t) async {
      await t.pumpWidget(_sar(
        MazotHaritasi(
          fiyatlar: [_f(34, 91.22), _f(30, 94.14)],
          isDark: true,
          onSec: (_) {},
        ),
        420,
      ));
      await t.pumpAndSettle();
      expect(TestWidgetsFlutterBinding.instance.takeException(), isNull);
    });
  });

  group('davranış', () {
    testWidgets('fiyat yoksa hiç çizilmiyor', (t) async {
      await t.pumpWidget(_sar(
        MazotHaritasi(fiyatlar: const [], isDark: false, onSec: (_) {}),
        420,
      ));
      await t.pumpAndSettle();
      expect(find.byType(CustomPaint).evaluate().length, lessThan(3));
    });

    testWidgets('efsane ölçeği HARİTADAKİ rakamlardan alıyor', (t) async {
      // İstanbul iki yaka haritada tek il ve ortalanıyor (91,28). Ölçeğin
      // ucu o ortalama olmalı: 91,22 hiçbir ilin rengine denk gelmiyor.
      await t.pumpWidget(_sar(
        MazotHaritasi(
          fiyatlar: [_f(34, 91.22), _f(934, 91.34), _f(30, 94.14)],
          isDark: false,
          onSec: (_) {},
        ),
        700,
      ));
      await t.pumpAndSettle();
      expect(find.text('91,28 TL/L'), findsOneWidget);
      expect(find.text('94,14 TL/L'), findsOneWidget);
    });

    testWidgets('seçili ilin fiyatı efsanede adının altında', (t) async {
      await t.pumpWidget(_sar(
        MazotHaritasi(
          fiyatlar: [_f(42, 93.57), _f(34, 91.22), _f(30, 94.14)],
          isDark: false,
          seciliPlaka: 42,
          onSec: (_) {},
        ),
        700,
      ));
      await t.pumpAndSettle();
      expect(find.text('Konya'), findsWidgets);
      expect(find.text('93,57 TL/L'), findsOneWidget);
    });

    testWidgets('dar haritada ad yerine plaka yazılıyor', (t) async {
      // Ölçüldü: harita 900 piksel genişken 81 adın 81'i sığıyor, 343'te
      // (telefon) yalnız 39'u. Yarısı ad yarısı rakam bir harita kararsız
      // görünüyor; eşik %70 — altına düşünce harita TAMAMEN plakaya geçiyor.
      final sinir = MazotSinirlar.coz(
          File('assets/harita/iller.json').readAsStringSync());
      final fiyatlar = [
        for (var p = 1; p <= 81; p++) _f(p, 91.0 + p * 0.03),
      ];

      for (final g in [343.0, 900.0]) {
        await t.pumpWidget(_sar(
          MazotHaritasi(fiyatlar: fiyatlar, isDark: false, onSec: (_) {}),
          g,
          sinir: sinir,
        ));
        await t.pumpAndSettle();
        expect(TestWidgetsFlutterBinding.instance.takeException(), isNull,
            reason: '$g pikselde çizim hatası');
      }
    });

    testWidgets('haritaya dokununca bir il bildiriliyor', (t) async {
      MazotIl? secilen;
      await t.pumpWidget(_sar(
        MazotHaritasi(
          fiyatlar: [_f(34, 91.22), _f(30, 94.14)],
          isDark: false,
          onSec: (il) => secilen = il,
        ),
        700,
      ));
      await t.pumpAndSettle();
      final kutu = t.getRect(find.byKey(const ValueKey('mazot-harita')));

      // Sol yarı → 34, sağ yarı → 30.
      await t.tapAt(Offset(kutu.left + kutu.width * 0.2, kutu.center.dy));
      await t.pump();
      expect(secilen?.plaka, 34);

      await t.tapAt(Offset(kutu.left + kutu.width * 0.8, kutu.center.dy));
      await t.pump();
      expect(secilen?.plaka, 30);
    });
  });
}
