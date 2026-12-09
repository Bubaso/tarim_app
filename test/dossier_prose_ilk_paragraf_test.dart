import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tarim_app/features/dossiers/data/models/dossier_theme.dart';
import 'package:tarim_app/features/dossiers/presentation/widgets/dossier_prose.dart';

/// Bölümün ilk paragrafı süs harfiyle (deck) çiziliyor. Paragraf kalın
/// işaretle açılıyorsa süs harfi yıldızın kendisi oluyordu ve kalan
/// işaretleme bozuluyordu: kaynakçanın ilk kalemi büyük yeşil bir "*" ile
/// başlıyor, kalın başlık italiğe dönüyordu (8 Aralık 2026, ESK önizlemesi;
/// TMO, TİGEM ve DSİ kaynakçaları da kalın başlıkla açılıyor).
Widget _sarmala(String govde) {
  const tema = DossierTheme.yedek;
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: DossierProse(govde: govde, tema: tema, isEn: false),
      ),
    ),
  );
}

/// Ekrandaki zengin metinlerin düz hâlleri.
List<String> _metinler(WidgetTester tester) => tester
    .widgetList<RichText>(find.byType(RichText))
    .map((r) => r.text.toPlainText())
    .toList();

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('kalın başlıkla açılan ilk paragrafta yıldız görünmüyor',
      (tester) async {
    await tester.pumpWidget(_sarmala(
        '**Et ve Süt Kurumu — Faaliyet Raporları, 2009–2025.** Kurumun '
        'yıllık raporları.\n\n'
        '**3780 sayılı Milli Korunma Kanunu.** 18 Ocak 1940.'));

    final metinler = _metinler(tester);
    expect(metinler, isNotEmpty);
    for (final m in metinler) {
      expect(m.contains('*'), isFalse, reason: 'işaretleme sızdı: "$m"');
    }
    expect(metinler.first, startsWith('Et ve Süt Kurumu'));
  });

  testWidgets('kalın başlık kalın kalıyor', (tester) async {
    await tester.pumpWidget(_sarmala('**Başlık.** Açıklama.'));

    final kok = tester.widget<RichText>(find.byType(RichText).first).text
        as TextSpan;
    final kalin = <String>[];
    kok.visitChildren((s) {
      if (s is TextSpan &&
          s.text != null &&
          (s.style?.fontWeight ?? FontWeight.normal).value >=
              FontWeight.w600.value) {
        kalin.add(s.text!);
      }
      return true;
    });
    expect(kalin.join(), contains('Başlık.'));
  });

  testWidgets('düz paragraf süs harfini koruyor', (tester) async {
    await tester.pumpWidget(_sarmala('Kurumun dayanağı 1940 tarihli kanun.'));

    // Süs harfi ayrı bir parça: ilk harf tek başına, kalanı ondan sonra.
    // Text.rich verilen ağacı varsayılan biçimli bir kök parçaya sarıyor;
    // o yüzden metin taşıyan İLK yaprak aranıyor.
    final kok = tester.widget<RichText>(find.byType(RichText).first).text
        as TextSpan;
    String? ilk;
    kok.visitChildren((s) {
      if (s is TextSpan && s.text != null && s.text!.isNotEmpty) {
        ilk = s.text;
        return false;
      }
      return true;
    });
    expect(ilk, 'K');
    expect(kok.toPlainText(), 'Kurumun dayanağı 1940 tarihli kanun.');
  });
}
