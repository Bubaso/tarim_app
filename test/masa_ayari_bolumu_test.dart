import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tarim_app/features/dashboard/presentation/widgets/masa_ayari_bolumu.dart';

Future<void> _kur(WidgetTester t, Map<String, dynamic> ornek, {double en = 340}) async {
  t.view.physicalSize = Size(en, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    child: MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: MasaAyariBolumu(ornek: ornek))),
    ),
  ));
  await t.pump();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('az kararda ölçüm beklenir', (t) async {
    await _kur(t, {'yayin': 3, 'red': 1, 'bilesenler': [], 'cipler_7_gun': []});
    expect(find.textContaining('3 yayın, 1 red'), findsOneWidget);
    expect(find.textContaining('Sıralama isabeti'), findsNothing);
  });

  testWidgets('isabet, bileşenler ve devir adayı', (t) async {
    await _kur(t, {
      'yayin': 52,
      'red': 31,
      'isabet': 0.734,
      'yayin_ort': 61.2,
      'red_ort': 44.5,
      'bilesenler': [
        {'ad': 'etki', 'yayin': 18.0, 'red': 9.0, 'tavan': 25},
        {'ad': 'kapsam', 'yayin': 3.0, 'red': 6.0, 'tavan': 10},
        {'ad': 'zamanlama', 'yayin': 1.0, 'red': 1.0, 'tavan': 10},
      ],
      'cipler_7_gun': [
        {'cip': 'eski', 'n': 14, 'pay': 0.56},
        {'cip': 'baska', 'n': 11, 'pay': 0.44},
      ],
    });
    expect(find.textContaining('Sıralama isabeti %73'), findsOneWidget);
    expect(find.textContaining('ayırt ediyor', findRichText: true), findsOneWidget);
    expect(find.textContaining('ters çalışıyor', findRichText: true), findsOneWidget);
    expect(find.textContaining('fark yok', findRichText: true), findsOneWidget);
    expect(find.textContaining('Eski 14 (%56)'), findsOneWidget);
    expect(find.textContaining('makineye devredilmeye aday'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('30 redden azda bileşen hükmü yok, ayıklananlar yazılır', (t) async {
    await _kur(t, {
      'yayin': 53,
      'red': 16,
      'kopya': 17,
      'elle': 10,
      'isabet': 0.441,
      'yayin_ort': 43.4,
      'red_ort': 44.8,
      'bilesenler': [
        {'ad': 'etki', 'yayin': 10.3, 'red': 11.4, 'tavan': 25},
      ],
      'cipler_7_gun': [
        {'cip': 'kopya', 'n': 17, 'pay': 0.515},
        {'cip': 'etkisi_dusuk', 'n': 9, 'pay': 0.273},
      ],
    });
    expect(find.textContaining('Sıralama isabeti %44'), findsOneWidget);
    expect(find.textContaining('Henüz 16 red var'), findsOneWidget);
    expect(find.textContaining('ters çalışıyor', findRichText: true), findsNothing);
    expect(find.textContaining('kopya diye reddedilen 17 haber'), findsOneWidget);
    expect(find.textContaining('elle yazılan 10 haber'), findsOneWidget);
    expect(find.textContaining('Kopya 17 (%52)'), findsOneWidget);
    expect(find.textContaining('makineye devredilmeye aday'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('az redde devir adayı çıkmaz', (t) async {
    await _kur(t, {
      'yayin': 0,
      'red': 0,
      'bilesenler': [],
      'cipler_7_gun': [
        {'cip': 'eski', 'n': 4, 'pay': 0.8},
      ],
    });
    expect(find.textContaining('makineye devredilmeye aday'), findsNothing);
  });
}
