import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tarim_app/features/yapay_zeka/data/yz_deposu.dart';
import 'package:tarim_app/features/yapay_zeka/data/yz_iskelet.g.dart';
import 'package:tarim_app/features/yapay_zeka/data/yz_karo_gorselleri.g.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_atlas_ekrani.dart' show yzAtlasRengi, kYzAtlasAcik;
import 'package:tarim_app/features/yapay_zeka/presentation/yz_atlas_veri.dart' show yzAtlasHaberleriProvider;
import 'package:tarim_app/features/yapay_zeka/presentation/yz_harita.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_merkez_ekrani.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_tasarim.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_uzaydan_bugun.dart';
import 'package:tarim_app/features/yapay_zeka/presentation/yz_yollar.dart';
import 'package:tarim_app/features/yapay_zeka/yz_providers.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Estetik turu (kullanıcı, 9 Aralık 2026) — merkez sayfanın görünüşü
// ──────────────────────────────────────────────────────────────────────────
//  Kapakta uydudan bugün (yüklenemezse hiç çizilmiyor), karolarda başlığın
//  kendi görseli, grup başına ton ve dolu satırlar, atlas bandı ve yeşil
//  ölçeği, sırayla beliren karolar (hareket azaltmada baştan yerinde).
// ══════════════════════════════════════════════════════════════════════════

late ui.Image _resim;

class _SahteDoseme extends ImageProvider<_SahteDoseme> {
  _SahteDoseme();

  @override
  Future<_SahteDoseme> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_SahteDoseme key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(SynchronousFuture(ImageInfo(image: _resim.clone())));
}

List<Override> get _sahte => [
      yzBolumHaberleriProvider.overrideWith((ref, no) async => const <YzHaber>[]),
      yzDizinEklenenlerProvider.overrideWith((ref) async => const <YzDizinKaydi>[]),
      yzAtlasHaberleriProvider.overrideWith((ref) async => const <YzHaber>[]),
    ];

GoRouter _yonlendirici() => GoRouter(initialLocation: yzPath, routes: [
      GoRoute(
        path: yzPath,
        builder: (c, s) => const YzMerkezEkrani(),
        routes: [GoRoute(path: ':slug', builder: (c, s) => Scaffold(body: Text('hedef ${s.uri}')))],
      ),
    ]);

Widget _uygulama({String dil = 'tr', bool hareketsiz = false, GoRouter? yonlendirici}) => ProviderScope(
      overrides: _sahte,
      child: MaterialApp.router(
        locale: Locale(dil),
        supportedLocales: const [Locale('tr'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: yonlendirici ?? _yonlendirici(),
        builder: (c, cocuk) => MediaQuery(
          data: MediaQuery.of(c).copyWith(disableAnimations: hareketsiz),
          child: cocuk!,
        ),
      ),
    );

void _boyut(WidgetTester t, double g, double y) {
  t.view.physicalSize = Size(g, y);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// Sahte GIBS: her döşeme 4 × 4'lük bir resim; "şimdi" sabit.
void _sahteGibs() {
  final eskiSaglayici = YzUzaydanBugun.saglayici;
  final eskiSaat = YzUzaydanBugun.saat;
  YzUzaydanBugun.saglayici = (_) => _SahteDoseme();
  YzUzaydanBugun.saat = () => DateTime.utc(2026, 12, 9, 12);
  addTearDown(() {
    YzUzaydanBugun.saglayici = eskiSaglayici;
    YzUzaydanBugun.saat = eskiSaat;
  });
}

double _parlaklik(Color c) {
  double k(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * k(c.r) + 0.7152 * k(c.g) + 0.0722 * k(c.b);
}

double _karsitlik(Color a, Color b) {
  final x = _parlaklik(a), y = _parlaklik(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

Color _karoZemini(WidgetTester t, String ad) => t
    .widget<Material>(
        find.descendant(of: find.widgetWithText(YzBaslikKarosu, ad), matching: find.byType(Material)).first)
    .color!;

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    _resim = await createTestImage(width: 4, height: 4);
  });

  group('karo görselleri', () {
    test('başvuru dışındaki her başlığın görseli var, dosyası web/yz/karo altında, artık dosya yok', () {
      final basliklar = {for (final b in kYzBasliklar) b.slug: b};
      for (final b in kYzBasliklar) {
        if (b.katman == 'basvuru') continue;
        expect(kYzKaroGorselleri.containsKey(b.slug), isTrue, reason: '${b.slug}: karo görseli yok');
      }
      for (final e in kYzKaroGorselleri.entries) {
        expect(basliklar.containsKey(e.key), isTrue, reason: '${e.key}: iskelette yok');
        expect(e.value.adres, '/yz/karo/${e.key}.webp');
        expect(File('web${e.value.adres}').existsSync(), isTrue, reason: '${e.value.adres} yok');
        expect(e.value.kaynakTr, isNotEmpty);
        expect(e.value.kaynakEn, isNotEmpty);
      }
      final dosyalar = Directory('web/yz/karo').listSync().whereType<File>().map((f) => f.uri.pathSegments.last);
      expect(dosyalar.toSet(), {for (final s in kYzKaroGorselleri.keys) '$s.webp'});
    });

    test('grup tonları: her katmanın tonu var; grubun adı sayfa zemininde ve karonun zemininde okunur', () {
      for (final k in kYzKatmanlar.keys) {
        expect(kYzGrupTonlari.containsKey(k), isTrue, reason: k);
        final ton = kYzGrupTonlari[k]!;
        expect(_karsitlik(ton.yazi, YzRenk.zemin), greaterThanOrEqualTo(4.5), reason: '$k · sayfa zemini');
        expect(_karsitlik(ton.yazi, ton.zemin), greaterThanOrEqualTo(4.5), reason: '$k · karo zemini');
        // Karonun yazısı (mürekkep ve soluk) karonun zemininde okunur.
        expect(_karsitlik(YzRenk.murekkep, ton.zemin), greaterThanOrEqualTo(7), reason: k);
        expect(_karsitlik(YzRenk.soluk, ton.zemin), greaterThanOrEqualTo(4.5), reason: k);
      }
    });

    test('atlas yeşil ölçekte: kayıtsız beyaz, en çok kayıtlı en koyu', () {
      expect(yzAtlasRengi(0, 15), YzRenk.yuzey);
      expect(_parlaklik(yzAtlasRengi(15, 15)), lessThan(_parlaklik(yzAtlasRengi(1, 15))));
      final g = yzAtlasRengi(15, 15);
      expect(g.g, greaterThan(g.b), reason: 'yeşil, mavi değil');
      expect(kYzAtlasAcik.g, greaterThan(kYzAtlasAcik.b));
    });
  });

  group('merkez sayfa', () {
    for (final (g, y) in const [(1440.0, 900.0), (1024.0, 768.0), (375.0, 812.0)]) {
      testWidgets('${g.toInt()} px · karolarda görsel şerit, gruplar kendi tonunda, taşma yok', (t) async {
        _boyut(t, g, y);
        await t.pumpWidget(_uygulama());
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final gorselli = find.descendant(of: find.byType(YzBaslikKarosu), matching: find.byType(Image));
        expect(gorselli, findsNWidgets(kYzKaroGorselleri.length));
        expect(_karoZemini(t, 'Toprak ve arazi'), kYzGrupTonlari['surec']!.zemin);
        expect(_karoZemini(t, 'Hayvancılık'), kYzGrupTonlari['alan']!.zemin);
        expect(_karoZemini(t, 'Riskler ve sınırlar'), kYzGrupTonlari['elestiri']!.zemin);
        expect(_karoZemini(t, 'Sözlük'), YzRenk.yuzey);
        // Grubun adı ve kaç başlık olduğu.
        final takvim = kYzBasliklar.where((b) => b.katman == 'surec').length;
        expect(find.text('$takvim başlık'), findsOneWidget);
        // Atlas bandı sayfanın tam genişliğinde.
        expect(t.getRect(find.byKey(const ValueKey('yz-merkez-atlas-bandi'))).width, g);
      });
    }

    testWidgets('masaüstü: Eleştirel bakışın iki karosu satırı paylaşıyor, aynı boyda', (t) async {
      _boyut(t, 1440, 900);
      await t.pumpWidget(_uygulama());
      await t.pumpAndSettle();
      final a = t.getRect(find.widgetWithText(YzBaslikKarosu, 'Riskler ve sınırlar'));
      final b = t.getRect(find.widgetWithText(YzBaslikKarosu, 'Başarısız örnekler ve abartılar'));
      expect(a.top, b.top);
      expect(a.height, b.height);
      expect(a.width, b.width);
      final toprak = t.getRect(find.widgetWithText(YzBaslikKarosu, 'Toprak ve arazi'));
      expect(a.width, greaterThan(toprak.width * 1.8), reason: 'iki karo satırı dolduruyor');
    });

    testWidgets('karolar sırayla beliriyor; hareket azaltmada ilk karede yerinde', (t) async {
      _boyut(t, 1440, 900);
      double saydamlik(String ad) => t
          .widget<FadeTransition>(
              find.ancestor(of: find.widgetWithText(YzBaslikKarosu, ad), matching: find.byType(FadeTransition)).first)
          .opacity
          .value;
      await t.pumpWidget(_uygulama());
      await t.pump(const Duration(milliseconds: 200));
      expect(saydamlik('Ormancılık'), lessThan(1));
      expect(saydamlik('Bugün nerede duruyoruz'), greaterThan(saydamlik('Ormancılık')));
      await t.pumpAndSettle();
      expect(saydamlik('Ormancılık'), 1);

      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_uygulama(hareketsiz: true));
      await t.pump();
      expect(saydamlik('Ormancılık'), 1);
      expect(saydamlik('Başarısız örnekler ve abartılar'), 1);
      await t.pumpAndSettle();
    });

    testWidgets('kapak yüklenemezse (testte gerçek ağ 400) hiçbir şey çizmiyor', (t) async {
      _boyut(t, 1440, 900);
      await t.pumpWidget(_uygulama());
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('yz-uzaydan-kapak')), findsNothing);
      expect(t.takeException(), isNull);
    });

    for (final dil in const ['tr', 'en']) {
      testWidgets('kapak · $dil · masaüstünde başlığın sağında, künye ve kaynak; dokununca §19 Ne yapıyor', (t) async {
        _boyut(t, 1440, 900);
        _sahteGibs();
        final r = _yonlendirici();
        await t.pumpWidget(_uygulama(dil: dil, yonlendirici: r));
        await t.pumpAndSettle();
        final kapak = find.byKey(const ValueKey('yz-uzaydan-kapak'));
        expect(kapak, findsOneWidget);
        final en = dil == 'en';
        expect(find.text(yzUzaydanKaynagi(en)), findsOneWidget);
        expect(find.textContaining(en ? 'MODIS (Terra) vegetation index' : 'MODIS (Terra) bitki örtüsü endeksi'),
            findsOneWidget);
        final baslik = t.getRect(find.text(en ? kYzAdEn : kYzAdTr));
        final k = t.getRect(kapak);
        expect(k.left, greaterThan(baslik.left + 500), reason: 'yazının sağında');
        expect(k.top, lessThan(baslik.bottom + 200));
        await t.tap(find.text(en ? 'Slide through the last 12 months' : 'Son 12 ayı kaydırarak inceleyin'));
        await t.pumpAndSettle();
        expect(find.text('hedef ${yzKapakHaritaAdresi(en)}'), findsOneWidget);
        expect(yzKapakHaritaAdresi(en),
            '/yapay-zeka-dijital-tarim/uydu-ve-uzaktan-algilama?bolum=${en ? 'what-it-does' : 'ne-yapiyor'}');
      });
    }

    testWidgets('kapak · telefonda giriş yazısının altında, taşmadan', (t) async {
      _boyut(t, 375, 812);
      _sahteGibs();
      await t.pumpWidget(_uygulama());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final kapak = t.getRect(find.byKey(const ValueKey('yz-uzaydan-kapak')));
      final baslik = t.getRect(find.text(kYzAdTr));
      expect(kapak.top, greaterThan(baslik.bottom));
      expect(kapak.left, 16);
      expect(kapak.right, lessThanOrEqualTo(375 - 16 + 0.01));
    });
  });
}
