import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tarim_app/features/dashboard/presentation/widgets/eleme_denetimi_bolumu.dart';

Map<String, dynamic> _satir(String url, String akibet, {String? gerekce}) => {
      'url': url,
      'akibet': akibet,
      'kaynak': 'Kaynak',
      'baslik': 'Başlık $url',
      'gerekce': gerekce,
      'karar': null,
    };

Future<void> _kur(WidgetTester t, List<Map<String, dynamic>> satirlar,
    {Map<String, dynamic>? olcum, double genislik = 390}) async {
  t.view.physicalSize = Size(genislik, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ElemeDenetimiBolumu(ornek: satirlar, ornekOlcum: olcum),
        ),
      ),
    ),
  ));
  await t.pump();
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('neden ve gerekçe okunur dille görünür', (t) async {
    await _kur(t, [
      _satir('https://a.com/1', 'raf', gerekce: 'Günlük yerel tavanı (10) doldu.'),
      _satir('https://a.com/2', 'anahtar_kelime'),
    ]);
    expect(find.text('Seçimde rafa kalktı · Günlük yerel tavanı (10) doldu.'), findsOneWidget);
    expect(find.text('Anahtar kelime süzgeci'), findsOneWidget);
    expect(find.text('2 öğe bekliyor'), findsOneWidget);
  });

  testWidgets('kurtar: raftaki masaya, ötekisi sonraki çekime; geri alınır', (t) async {
    await _kur(t, [_satir('https://a.com/1', 'raf'), _satir('https://a.com/2', 'tarim_disi')]);
    await t.tap(find.text('Kurtar').first);
    await t.pump();
    expect(find.text('Kurtarıldı · masaya'), findsOneWidget);
    await t.tap(find.text('Kurtar'));
    await t.pump();
    expect(find.text('Kurtarıldı · sonraki çekimde'), findsOneWidget);
    await t.tap(find.text('Geri al').first);
    await t.pump();
    expect(find.text('Kurtarıldı · masaya'), findsNothing);
  });

  testWidgets('kalanlar doğru: örneklem biter', (t) async {
    await _kur(t, [_satir('https://a.com/1', 'raf'), _satir('https://a.com/2', 'eski')]);
    await t.tap(find.text('Kalanlar doğru elenmiş'));
    await t.pump();
    expect(find.text('Bugünün örneklemi bitti.'), findsOneWidget);
    expect(find.text('Kalanlar doğru elenmiş'), findsNothing);
  });

  testWidgets('ölçüm: hedef aşılınca kırmızı', (t) async {
    await _kur(t, [_satir('https://a.com/1', 'raf')],
        olcum: {'denetlenen': 40, 'kurtarilan': 3});
    final yazi = t.widget<Text>(find.textContaining('Yanlış eleme'));
    expect(yazi.data, contains('3 / 40 · %7,5'));
    expect(yazi.style!.color, Colors.red.shade700);
  });

  testWidgets('dar ekranda taşma yok', (t) async {
    await _kur(t, [
      for (var i = 0; i < 20; i++)
        _satir('https://a.com/$i', 'raf',
            gerekce: 'Günlük yerel tavanı (10) doldu. Uzun bir gerekçe metni burada.')
    ], genislik: 340);
    expect(t.takeException(), isNull);
  });
}
