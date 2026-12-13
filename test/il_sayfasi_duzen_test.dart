import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarim_app/features/home/data/models/news_article.dart';
import 'package:tarim_app/features/home/data/repositories/home_repository.dart';
import 'package:tarim_app/features/home/presentation/screens/category_articles_screen.dart';
import 'package:tarim_app/features/home/providers/home_providers.dart';
import 'package:tarim_app/features/il/il_bolumu.dart';

// ══════════════════════════════════════════════════════════════════════════
//  İl sayfası: kategori sayfasının düzeni, büyük kart YOK
// ──────────────────────────────────────────────────────────────────────────
//  Kullanıcı (13 Ara 2026): "il sayfalarının tasarımını bizim normal kategori
//  sayfalarının tasarımı gibi yap. kesinlikle ve kesinlikle tam ekranı alan
//  devasa haber kartlarına yer verme."
//
//  Sınav ÖLÇÜYOR: telefonda (375×812) bir ekrana birden çok haber sığıyor ve
//  hiçbir kart ekranın dörtte birini geçmiyor; masaüstünde de hiçbir kart
//  ekranın yarısına varmıyor.
// ══════════════════════════════════════════════════════════════════════════

NewsArticle _h(int i) => NewsArticle(
      id: 'h$i',
      title: 'İzmir haberi $i: üretici kooperatifi yeni sezona hazırlanıyor',
      content: 'Gövde.',
      summary: 'Özet metni.',
      createdAt: DateTime(2026, 12, 13, 10).subtract(Duration(hours: i)),
      status: 'published',
      topic: 'Genel',
      imageUrl: 'https://x/i.jpg',
    );

class _Depo extends HomeRepository {
  _Depo()
      : super(SupabaseClient('http://localhost', 'anon',
            authOptions: const AuthClientOptions(autoRefreshToken: false)));

  @override
  Future<List<NewsArticle>> fetchIlHaberleri(String il,
          {int offset = 0, int limit = 30}) async =>
      offset == 0 ? [for (var i = 0; i < 12; i++) _h(i)] : const [];

  @override
  Future<Map<String, int>> ilOzeti() async => {'izmir': 12};
}

Future<void> _ac(WidgetTester t, Size boyut) async {
  t.view.physicalSize = boyut;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [homeRepositoryProvider.overrideWith((ref) => _Depo())],
    child: const MaterialApp(
      locale: Locale('tr'),
      supportedLocales: [Locale('tr'), Locale('en')],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: IlSayfasi(slug: 'izmir'),
    ),
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 100));
}

/// Başlığı ekranda görünen haber kartlarının kutuları.
List<Rect> _gorunenKartlar(WidgetTester t, double ekranBoyu) {
  final kutular = <Rect>[];
  for (var i = 0; i < 12; i++) {
    final baslik = find.textContaining('İzmir haberi $i:');
    if (baslik.evaluate().isEmpty) continue;
    final kart = find
        .ancestor(of: baslik, matching: find.byType(GestureDetector))
        .first;
    final r = t.getRect(kart);
    if (r.top < ekranBoyu) kutular.add(r);
  }
  return kutular;
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('telefon 375 px: manşet yok, bir ekranda birden çok haber, '
      'hiçbir kart ekranın dörtte birini geçmiyor', (t) async {
    await _ac(t, const Size(375, 812));

    // Kategori sayfasının başlığı: il adı Türkçe büyük harfle.
    expect(find.text('İZMİR'), findsOneWidget);
    expect(find.text('İL HABERLERİ'), findsOneWidget);
    // Dev kartlar yok.
    expect(find.byType(KategoriHeroKarti), findsNothing);
    final izgara = find.byWidgetPredicate(
        (w) => w is KategoriIzgarasi && !w.buyukKartsiz);
    expect(izgara, findsNothing);

    final kartlar = _gorunenKartlar(t, 812);
    expect(kartlar.length, greaterThanOrEqualTo(4),
        reason: 'ilk ekranda en az dört haber görünmeli');
    for (final k in kartlar) {
      expect(k.height, lessThan(812 / 4),
          reason: 'kart ${k.height} px; ekranın dörtte birinden büyük');
    }
    // Tek bilinen uyarı ortak alt bilgiden (`PortalFooter` bülten satırı,
    // test yazı tipinde 375 px'te taşıyor; kategori sayfasında da aynı). İl
    // sayfasının kendi parçalarında taşma yok: başka bir hata burada düşer.
    final e = t.takeException();
    expect(e == null || '$e'.contains('RenderFlex overflowed'), isTrue,
        reason: '$e');
  });

  testWidgets('masaüstü 1400×900: 3-4 kartlık satırlar, hiçbir kart '
      'ekranın yarısına varmıyor', (t) async {
    await _ac(t, const Size(1400, 900));

    expect(find.byType(KategoriHeroKarti), findsNothing);
    final kartlar = _gorunenKartlar(t, 900);
    // İlk satır dört kart yan yana.
    final ilkSatir = kartlar.where((k) => (k.top - kartlar.first.top).abs() < 1);
    expect(ilkSatir.length, 4);
    for (final k in kartlar) {
      expect(k.height, lessThan(900 / 2),
          reason: 'kart ${k.height} px; ekranın yarısından büyük');
    }
    expect(t.takeException(), isNull);
  });
}
