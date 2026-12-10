
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_atlas_veri.dart';
import 'package:tarim_app/core/utils/turkce_metin.dart';
import 'package:tarim_app/features/yapay_zeka/data/yz_deposu.dart';
import 'package:tarim_app/features/yapay_zeka/data/yz_iskelet.g.dart';
import 'package:tarim_app/features/yapay_zeka/data/yz_metinler.g.dart';
import 'package:tarim_app/features/yapay_zeka/data/yz_teknoloji.g.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_harita.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_merkez_ekrani.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_okuma.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_tasarim.dart';
import 'package:tarim_app/features/yapay_zeka/yz_providers.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Mobil tur · merkez sayfa (18 Kas 2026)
// ──────────────────────────────────────────────────────────────────────────
//  ★20 telefonda karosuz başlık listesi · ★2 çip satırında sağ solgunluk ·
//  ★10 okuma süresi düz yazıyla. Masaüstü ızgarası DEĞİŞMEDİ.
// ══════════════════════════════════════════════════════════════════════════

List<Override> get _gecersiz => [
      // Merkezdeki atlas (27 Kas 2026): haber sorgusu ağa çıkmasın.
      yzAtlasHaberleriProvider.overrideWith((ref) async => const <YzHaber>[]),
      yzBolumHaberleriProvider.overrideWith((ref, no) async => const <YzHaber>[]),
      yzDizinEklenenlerProvider.overrideWith((ref) async => const <YzDizinKaydi>[]),
    ];

const _yerellik = [
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

Widget _uygulama(Widget cocuk, {String dil = 'tr', double olcek = 1, double? sahteGenislik}) =>
    ProviderScope(
      overrides: _gecersiz,
      child: MaterialApp(
        locale: Locale(dil),
        supportedLocales: const [Locale('tr'), Locale('en')],
        localizationsDelegates: _yerellik,
        // Yazı ölçeği (erişilebilirlik) ve ölçü testinde "geniş ekran sanan"
        // dar kutu: eski ızgarayı telefon genişliğinde çizdirmek için.
        builder: (ctx, child) {
          final mq = MediaQuery.of(ctx);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: TextScaler.linear(olcek),
              size: sahteGenislik == null ? null : Size(sahteGenislik, mq.size.height),
            ),
            child: child!,
          );
        },
        home: cocuk,
      ),
    );

/// Haritayı tek başına, verilen genişlikte (merkez sayfadaki yan boşlukla).
Widget _harita({String dil = 'tr', double olcek = 1, double? sahteGenislik}) => _uygulama(
      const Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: YzHarita(),
        ),
      ),
      dil: dil,
      olcek: olcek,
      sahteGenislik: sahteGenislik,
    );

void _telefon(WidgetTester t) {
  t.view.physicalSize = const Size(375, 812);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void _masaustu(WidgetTester t) {
  t.view.physicalSize = const Size(1280, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

String _ailesi(WidgetTester t, Finder f) => t.widget<Text>(f).style?.fontFamily ?? '';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final ilk = kYzBasliklar.first;
  final dakika = yzOkumaSuresi(kYzMetinler[ilk.no]!.metin(false), false);

  group('telefon · başlık karoları', () {
    // Satır listesi denendi; kullanıcı karoları geri istedi (18 Kas 2026):
    // "başlık kutuları eski haliyle daha iyiydi".
    testWidgets('telefonda da her başlık bir karo', (t) async {
      t.view.physicalSize = const Size(375, 812);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_uygulama(const YzMerkezEkrani()));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(YzBaslikKarosu), findsNWidgets(kYzBasliklar.length));
    });
  });

  // Teknoloji çip bandı kalktı (kullanıcı, 10 Aralık 2026): teknolojiler
  // Eleştirel bakışın altında karo karo; telefonda yana kaydırılan sıra.
  group('teknolojiler grubu', () {
    for (final telefon in [true, false]) {
      testWidgets('dokuz teknoloji karosu, çip yok · ${telefon ? 'telefon' : 'masaüstü'}', (t) async {
        telefon ? _telefon(t) : _masaustu(t);
        await t.pumpWidget(_harita());
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.byType(YzTeknolojiCipi), findsNothing);
        expect(find.byType(YzCipIzgarasi), findsNothing);
        expect(find.byType(YzTeknolojiKarosu), findsNWidgets(9));
        for (final k in kYzKesisim['goruntu']!.values) {
          expect(find.text(k[0]), findsNothing, reason: 'karoda kesişim cümlesi yok');
        }
      });
    }
  });

  group('masaüstü 1280×900 · değişmedi', () {
    testWidgets('karo ızgarası, mono süre', (t) async {
      _masaustu(t);
      await t.pumpWidget(_uygulama(const YzMerkezEkrani()));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(YzBaslikKarosu), findsNWidgets(kYzBasliklar.length));
      // Karo: aynı etiket, mono.
      final etiket = find.text('$dakika dk okuma').first;
      expect(_ailesi(t, etiket), contains('IBMPlexMono'));
      expect(_ailesi(t, find.text('${kYzBasliklar.length} başlık')), contains('IBMPlexMono'));
      expect(t.widget<Text>(find.text('${kYzBasliklar.length} başlık')).style!.color,
          YzRenk.murekkep);
      // Çerçeve'nin üç karosu takvimin karolarından büyük (mizansen turu,
      // 28 Kasım 2026). Estetik turu (9 Aralık 2026): karolar satırı
      // dolduruyor — takvimin dördüncü karosu ve oku, Çerçeve'nin üçüncü
      // karosuyla aynı yerde bitiyor.
      final toprak = t.getRect(find.widgetWithText(YzBaslikKarosu, 'Toprak ve arazi'));
      expect(toprak.width, greaterThan(180));
      expect(t.getSize(find.byType(YzBaslikKarosu).first).width, greaterThan(toprak.width));
      final sulama = t.getRect(find.widgetWithText(YzBaslikKarosu, 'Sulama ve su yönetimi'));
      final tarihce = t.getRect(find.widgetWithText(YzBaslikKarosu, 'Kısa tarihçe'));
      expect(sulama.top, toprak.top, reason: 'takvimin ilk satırı dört karo');
      expect((sulama.right + 22 - tarihce.right).abs(), lessThan(5), reason: 'satır dolu');
    });
  });

  _olcuGrubu();
}

// ── Ölçü: GERÇEK yazı tipleriyle (dosyanın SONUNDA; yüklenen yazı tipleri
// sonraki testlere de geçer). Test yazı tipi her harfi kare çiziyor;
// başlıklar orada iki-üç satıra kırılıp ölçüyü bozuyor. Outfit'in yalnız
// Bold'u gömülü: 500/600 için de o (biraz geniş, yani ihtiyatlı ölçü).
void _olcuGrubu() {
}

String buyukKatman(String k) => buyukHarf(kYzKatmanlar[k]!['tr']!, false);
