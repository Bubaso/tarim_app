import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/features/dashboard/presentation/widgets/red_gerekcesi.dart';

// Red gerekçesi çipleri (haber hattı Faz 0). Çipe dokunmak reddin kendisi;
// "Başka" not ister; vazgeçmek reddi yapmaz.
void main() {
  RedSecimi? sonuc;
  var kapandi = false;

  Future<void> ac(WidgetTester t, {int adet = 1}) async {
    sonuc = null;
    kapandi = false;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) => TextButton(
            onPressed: () async {
              sonuc = await redGerekcesiSor(c, adet: adet);
              kapandi = true;
            },
            child: const Text('aç'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('aç'));
    await t.pumpAndSettle();
  }

  testWidgets('çipe dokunmak seçimi döndürür', (t) async {
    await ac(t);
    expect(find.text('Neden reddediyorsun?'), findsOneWidget);
    expect(find.byType(ActionChip), findsNWidgets(8));
    await t.tap(find.text('Konu dışı'));
    await t.pumpAndSettle();
    expect(kapandi, isTrue);
    expect(sonuc?.gerekce, RedGerekcesi.konuDisi);
    expect(sonuc?.gerekce.kod, 'konu_disi');
    expect(sonuc?.not, isNull);
  });

  testWidgets('Başka not ister, not yazılınca döner', (t) async {
    await ac(t, adet: 3);
    expect(find.text('3 haberi neden reddediyorsun?'), findsOneWidget);
    await t.tap(find.text('Başka…'));
    await t.pumpAndSettle();
    final dugme = find.widgetWithText(FilledButton, '3 haberi reddet');
    expect(t.widget<FilledButton>(dugme).onPressed, isNull);
    expect(kapandi, isFalse);
    await t.enterText(find.byType(TextField), '  aynı fuarın üçüncü duyurusu ');
    await t.pumpAndSettle();
    await t.tap(dugme);
    await t.pumpAndSettle();
    expect(sonuc?.gerekce, RedGerekcesi.baska);
    expect(sonuc?.not, 'aynı fuarın üçüncü duyurusu');
  });

  testWidgets('vazgeçmek null döndürür (red yapılmaz)', (t) async {
    await ac(t);
    await t.tapAt(const Offset(10, 10)); // pencerenin dışı
    await t.pumpAndSettle();
    expect(kapandi, isTrue);
    expect(sonuc, isNull);
  });

  test('kodlar sabit: geçmiş kararlar bunlarla okunuyor', () {
    expect(RedGerekcesi.values.map((g) => g.kod).toList(), [
      'konu_disi', 'zaten_yayinda', 'eski', 'etkisi_dusuk', 'tanitim',
      'kaynak_zayif', 'yorum', 'baska',
    ]);
    expect(RedGerekcesi.etiketi('gerekcesiz'), 'Gerekçesiz');
    expect(RedGerekcesi.etiketi('tanitim'), 'Tanıtım ya da reklam');
  });
}
