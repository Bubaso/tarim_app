import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tarim_app/features/dossiers/data/models/country_dossier.dart';
import 'package:tarim_app/features/dossiers/presentation/widgets/dossier_strip.dart';
import 'package:tarim_app/features/dossiers/providers/dossier_providers.dart';

import 'support/dossier_fixture.dart';

/// Şeridi ana sayfadaki gibi, ama yalnız kurar.
///
/// [ozet] null verilirse "yayında dosya yok" hâli sınanıyor.
Widget _sarmala(
  DossierSummary? ozet, {
  required bool isDark,
  required bool isEn,
  double spacing = 32,
  DossierSummary? kurum,
}) {
  return ProviderScope(
    overrides: [
      activeDossierProvider.overrideWith((ref) async => ozet),
      // Şerit iki diziyi birden izliyor. Taklit edilmezse kurum sağlayıcısı
      // gerçek isteğe çıkıyor ve ağaç söküldükten sonra bir zamanlayıcı askıda
      // kalıyor — test "Timer is still pending" ile düşüyor.
      activeKurumDossierProvider.overrideWith((ref) async => kurum),
    ],
    child: _iskelet(isDark: isDark, isEn: isEn, spacing: spacing),
  );
}

/// Hiç tamamlanmayan istek — şeridin yükleme anındaki hâli.
Widget _sarmalaBekleyen({required bool isDark}) {
  return ProviderScope(
    overrides: [
      activeDossierProvider
          .overrideWith((ref) => Completer<DossierSummary?>().future),
      activeKurumDossierProvider
          .overrideWith((ref) => Completer<DossierSummary?>().future),
    ],
    child: _iskelet(isDark: isDark, isEn: false, spacing: 32),
  );
}

/// Hata dönen istek.
Widget _sarmalaHatali({required bool isDark}) {
  return ProviderScope(
    overrides: [
      activeDossierProvider.overrideWith(
        (ref) async => throw StateError('ağ yok'),
      ),
      activeKurumDossierProvider.overrideWith(
        (ref) async => throw StateError('ağ yok'),
      ),
    ],
    child: _iskelet(isDark: isDark, isEn: false, spacing: 32),
  );
}

Widget _iskelet({
  required bool isDark,
  required bool isEn,
  required double spacing,
}) {
  return MaterialApp(
    locale: Locale(isEn ? 'en' : 'tr'),
    // Uygulamanın kendi yığını. Türkçe kipte çerçeve metinleri bu delegeler
    // olmadan çöküyor.
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('tr'), Locale('en')],
    home: Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            DossierStrip(isDark: isDark, spacing: spacing),
            // Künyenin yerini tutuyor: şerit kaybolduğunda geriye boşluk
            // kalıp kalmadığı ancak altında bir şey varken ölçülebilir.
            const SizedBox(key: ValueKey('kunye'), height: 10),
          ],
        ),
      ),
    ),
  );
}

/// FutureProvider'ın çözülmesini bekler.
Future<void> _coz(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  final ozet = DossierFixture.hollanda().summary;

  group('yeni dosya vurgusu', () {
    // İstek "kart yanıp sönsün" idi; yanıp sönme §7'nin animasyon ölçüsünü
    // ve erişilebilirliği bozuyor. Yapılan: üç nefeslik vurgu halkası +
    // "YENİ" kelimesi. Kelime ŞART — renk ve hareket tek başına anlam
    // taşımaz (§3.2) ve hareketi kapatmış okuyucu için tek taşıyıcı o.
    DateTime gunOnce(int n) =>
        DateTime.now().toUtc().subtract(Duration(days: n));

    test('penceresi yeni açılmış dosya YENİ işaretleniyor', () {
      expect(_pencere(ozet, baslangic: gunOnce(2)).yeniMi, isTrue);
    });

    test('beş günü geçmiş dosya YENİ değil', () {
      expect(_pencere(ozet, baslangic: gunOnce(6)).yeniMi, isFalse);
    });

    test('penceresi kapanmış dosya YENİ değil — tarihi yeni olsa bile', () {
      // Ölçü `endsAt`: ana sayfa şeridini besleyen görünümde `is_active`
      // sütunu YOK, dolayısıyla yalnızca ona bakan bir kural canlıda hiç
      // tutmuyordu.
      expect(
        _pencere(ozet,
                baslangic: gunOnce(1),
                bitis: DateTime.now().toUtc().subtract(const Duration(days: 1)),
                aktif: false)
            .yeniMi,
        isFalse,
      );
    });

    test('penceresi açık dosya, is_active boş olsa da YENİ', () {
      expect(
        _pencere(ozet,
                baslangic: gunOnce(1),
                bitis: DateTime.now().toUtc().add(const Duration(days: 20)),
                aktif: false)
            .yeniMi,
        isTrue,
      );
    });

    test('başlangıcı olmayan dosya YENİ değil', () {
      expect(_pencere(ozet, baslangic: null).yeniMi, isFalse);
    });

    testWidgets('YENİ kelimesi kartta görünüyor', (tester) async {
      await tester.pumpWidget(_sarmala(
          _pencere(ozet, baslangic: gunOnce(1)),
          isDark: false,
          isEn: false));
      await _coz(tester);
      expect(find.textContaining('YENİ'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('vurgu halkası gerçekten kalınlaşıp ışıyor', (tester) async {
      // Vurgunun "fark edilmediği" bildirildi ve güçlendirildi. Bu test
      // güçlendirmenin GERÇEKTEN çizime yansıdığını ölçüyor: tarayıcıda
      // gözle bakmak mümkün olmadığında tek güvence bu.
      await tester.pumpWidget(_sarmala(
          _pencere(ozet, baslangic: gunOnce(1)),
          isDark: false,
          isEn: false));
      await _coz(tester);

      double enKalin = 0;
      double enIsik = 0;
      // Nefsin bir turu 1,3 sn; 150 ms'lik adımlarla tepe noktası yakalanıyor.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 150));
        for (final kutu in tester.widgetList<DecoratedBox>(
            find.byType(DecoratedBox, skipOffstage: false))) {
          final d = kutu.decoration;
          if (d is! BoxDecoration) continue;
          final k = d.border?.top.width ?? 0;
          if (k > enKalin) enKalin = k;
          final g = d.boxShadow?.isNotEmpty == true
              ? d.boxShadow!.first.blurRadius
              : 0.0;
          if (g > enIsik) enIsik = g;
        }
      }
      expect(enKalin, greaterThan(2.0),
          reason: 'kenarlık nefes tepesinde kalınlaşmalı');
      expect(enIsik, greaterThan(12.0), reason: 'dışarı ışıma olmalı');
    });

    testWidgets('eski dosyada YENİ yazmıyor', (tester) async {
      await tester.pumpWidget(_sarmala(
          _pencere(ozet, baslangic: gunOnce(20)),
          isDark: false,
          isEn: false));
      await _coz(tester);
      expect(find.textContaining('YENİ'), findsNothing);
    });
  });

  group('yayında dosya yokken', () {
    testWidgets('tek piksel bile bırakmıyor', (tester) async {
      // Şeridin en önemli davranışı bu. Yirmi sekiz günlük pencerelerin
      // arasında dosya olmayan bir hafta olabilir; o hafta ana sayfanın
      // künyeden önce açıklanamayan bir boşluğu olmamalı.
      await tester.pumpWidget(_sarmala(null, isDark: false, isEn: false));
      await _coz(tester);

      expect(tester.getSize(find.byType(DossierStrip)).height, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('yüklenirken de iskelet göstermiyor', (tester) async {
      // İskelet kutu, gelmeyebilecek bir içeriğin sözünü verir; dosya
      // yoksa sonra çöker ve künye zıplar.
      await tester.pumpWidget(_sarmalaBekleyen(isDark: false));
      await _coz(tester);

      expect(tester.getSize(find.byType(DossierStrip)).height, 0);
    });

    testWidgets('istek hata verdiğinde de sessiz', (tester) async {
      await tester.pumpWidget(_sarmalaHatali(isDark: false));
      await _coz(tester);

      expect(tester.getSize(find.byType(DossierStrip)).height, 0);
      expect(tester.takeException(), isNull);
    });
  });

  for (final genislik in [360.0, 768.0, 1200.0]) {
    for (final isDark in [false, true]) {
      for (final isEn in [false, true]) {
        testWidgets(
            'şerit ${genislik.toInt()}px '
            '${isDark ? 'koyu' : 'açık'} '
            '${isEn ? 'en' : 'tr'} taşmadan çiziliyor', (tester) async {
          tester.view.physicalSize = Size(genislik, 1200);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            _sarmala(ozet, isDark: isDark, isEn: isEn),
          );
          await _coz(tester);

          expect(tester.takeException(), isNull);
          expect(find.text(ozet.name(isEn)), findsOneWidget);
          expect(find.text(ozet.thesis(isEn)), findsOneWidget);
        });
      }
    }
  }

  testWidgets('kart iki modda da kapak paletinde', (tester) async {
    // 13 Aralık 2026: kart dosyanın KAPAĞI — iki modda da koyu kapak
    // zemini ve kapağın vurgusu. Kapak paleti koyu zemin için seçildi
    // (sodyum turuncusu koyu zeminde 9,10:1); açık modda bile vurgu açık bir
    // zemine düşmüyor. Bu test kırılırsa kart, vurgusu için seçilmemiş bir
    // zemine geçmiş demektir.
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final kapak = ozet.theme.kapakTemasi;
    for (final isDark in [false, true]) {
      await tester.pumpWidget(_sarmala(ozet, isDark: isDark, isEn: false));
      await _coz(tester);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_forward_rounded)).color,
        kapak.vurgu,
      );
      final zemin = tester
          .widgetList<Material>(find.descendant(
              of: find.byType(DossierStrip), matching: find.byType(Material)))
          .map((m) => m.color)
          .toList();
      expect(zemin, contains(kapak.zemin));
    }
  });

  testWidgets('geniş ekranda iki sütuna geçiyor', (tester) async {
    // Dar ekranda tez ülke adının ALTINDA, geniş ekranda SAĞINDA.
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Future<(Offset ad, Offset tez)> yerler(double genislik) async {
      tester.view.physicalSize = Size(genislik, 1200);
      await tester.pumpWidget(_sarmala(ozet, isDark: false, isEn: false));
      await _coz(tester);
      return (
        tester.getTopLeft(find.text(ozet.nameTr)),
        tester.getTopLeft(find.text(ozet.thesisTr)),
      );
    }

    final dar = await yerler(360);
    expect(dar.$2.dy, greaterThan(dar.$1.dy), reason: 'darda tez altta değil');
    expect(dar.$2.dx, closeTo(dar.$1.dx, 1), reason: 'darda hizalar ayrışmış');

    final genis = await yerler(1200);
    expect(genis.$2.dx, greaterThan(genis.$1.dx),
        reason: 'genişte tez sağ sütuna geçmemiş');
  });

  testWidgets('bölüm sayısı ve kalan gün yazılı', (tester) async {
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_sarmala(ozet, isDark: false, isEn: false));
    await _coz(tester);

    expect(find.text('13 bölüm · 21 gün kaldı'), findsOneWidget);
  });

  testWidgets('süresiz dosyada gün sayacı hiç yazılmıyor', (tester) async {
    // daysRemaining null ya da 0 iken "0 gün kaldı" yazmak hem yanlış hem
    // caydırıcı olurdu; dosya hâlâ yayında.
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final kalan in [null, 0]) {
      await tester.pumpWidget(
        _sarmala(_kalanGun(ozet, kalan), isDark: false, isEn: false),
      );
      await _coz(tester);

      expect(find.textContaining('gün kaldı'), findsNothing,
          reason: 'kalan=$kalan iken sayaç yazılmış');
      expect(find.text('13 bölüm'), findsOneWidget);
    }
  });

  testWidgets('kartın rakamı varsa tanıtım cümlesinin yerini alıyor',
      (tester) async {
    // Rakam dosyanın kendi metninden (theme.serit_kanca). Türkçe sayfada
    // Türkçe yazımı, İngilizce sayfada kendi yazımı; tez cümlesi çizilmiyor.
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final rakamli = DossierSummary(
      slug: ozet.slug,
      nameTr: ozet.nameTr,
      nameEn: ozet.nameEn,
      iso3: ozet.iso3,
      edition: ozet.edition,
      thesisTr: ozet.thesisTr,
      thesisEn: ozet.thesisEn,
      theme: ozet.theme,
      kanca: SeritKanca.fromJson(const {
        'rakam': '%96,9',
        'rakam_en': '96.9%',
        'etiket_tr': 'suyun dışarıdan gelen payı',
        'etiket_en': 'share of water from abroad',
      }),
    );

    await tester.pumpWidget(_sarmala(rakamli, isDark: false, isEn: false));
    await _coz(tester);
    expect(find.text('%96,9'), findsOneWidget);
    expect(find.text('suyun dışarıdan gelen payı'), findsOneWidget);
    expect(find.text(ozet.thesisTr), findsNothing);

    await tester.pumpWidget(_sarmala(rakamli, isDark: false, isEn: true));
    await _coz(tester);
    expect(find.text('96.9%'), findsOneWidget);
    expect(find.text('share of water from abroad'), findsOneWidget);
  });

  test('eksik rakam kaydı karta düşmüyor', () {
    expect(SeritKanca.fromJson(null), isNull);
    expect(SeritKanca.fromJson(const {'rakam': '%5'}), isNull);
    expect(SeritKanca.fromJson(const {'etiket_tr': 'x'}), isNull);
  });

  testWidgets('İngilizce şeritte Türkçe metin kalmıyor', (tester) async {
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_sarmala(ozet, isDark: false, isEn: true));
    await _coz(tester);

    expect(find.text('COUNTRY DOSSIER'), findsOneWidget);
    expect(find.text('Open the dossier'), findsOneWidget);
    expect(find.text('13 sections · 21 days left'), findsOneWidget);
    expect(find.textContaining('bölüm'), findsNothing);
    expect(find.textContaining('Dosyayı'), findsNothing);
  });

  testWidgets('şeridin tamamı tek dokunma hedefi', (tester) async {
    // Okuyucu karta nereye dokunursa dokunsun dosya açılmalı; ülke adının
    // üstündeki bir bağlantıyı aramak zorunda kalmamalı.
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_sarmala(ozet, isDark: false, isEn: false));
    await _coz(tester);

    final tiklanabilir = find.descendant(
      of: find.byType(DossierStrip),
      matching: find.byType(InkWell),
    );
    expect(tiklanabilir, findsOneWidget);

    // Kartın kendisi kadar geniş: iç kısımda ayrı bir küçük düğme yok.
    final kart = tester.getSize(find.byType(InkWell));
    expect(kart.width, greaterThan(300));
  });

  testWidgets('masaüstünde iki dosya yan yana duruyor', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _sarmala(ozet, isDark: false, isEn: false, kurum: _kurumOzeti(ozet)),
    );
    await tester.pump();

    expect(find.text('Hollanda'), findsOneWidget);
    expect(find.text('Toprak Mahsulleri Ofisi'), findsOneWidget);

    final sol = tester.getTopLeft(find.byType(InkWell).first);
    final sag = tester.getTopLeft(find.byType(InkWell).last);
    expect(sol.dy, sag.dy, reason: 'kartlar aynı hizada başlamalı');
    expect(sag.dx, greaterThan(sol.dx), reason: 'ikinci kart sağda olmalı');
  });

  testWidgets('tablette de yan yana duruyor', (tester) async {
    // Kullanıcı kararı: telefonda alt alta, TABLET ve masaüstünde yan yana.
    // Eşik ResponsiveBreakpoints.mobileMax; 768 onun üstünde.
    tester.view.physicalSize = const Size(768, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _sarmala(ozet, isDark: false, isEn: false, kurum: _kurumOzeti(ozet)),
    );
    await tester.pump();

    final sol = tester.getTopLeft(find.byType(InkWell).first);
    final sag = tester.getTopLeft(find.byType(InkWell).last);
    expect(sag.dx, greaterThan(sol.dx));
  });

  testWidgets('telefonda alt alta diziliyor', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _sarmala(ozet, isDark: false, isEn: false, kurum: _kurumOzeti(ozet)),
    );
    await tester.pump();

    final ust = tester.getTopLeft(find.byType(InkWell).first);
    final alt = tester.getTopLeft(find.byType(InkWell).last);
    expect(alt.dy, greaterThan(ust.dy), reason: 'ikinci kart altta olmalı');
    expect(ust.dx, alt.dx, reason: 'iki kart da aynı kenardan başlamalı');
  });

  testWidgets('tek dosya yayındayken yerleşim değişmiyor', (tester) async {
    await tester.pumpWidget(_sarmala(ozet, isDark: false, isEn: false));
    await tester.pump();
    expect(find.byType(InkWell), findsOneWidget);
  });
}

/// [ozet]'in pencere başlangıcı ve etkinliği değiştirilmiş kopyası.
DossierSummary _pencere(DossierSummary ozet,
    {required DateTime? baslangic, DateTime? bitis, bool aktif = true}) {
  return DossierSummary(
    slug: ozet.slug,
    nameTr: ozet.nameTr,
    nameEn: ozet.nameEn,
    iso3: ozet.iso3,
    tur: ozet.tur,
    edition: ozet.edition,
    thesisTr: ozet.thesisTr,
    thesisEn: ozet.thesisEn,
    theme: ozet.theme,
    coverUrl: ozet.coverUrl,
    startsAt: baslangic,
    endsAt: bitis ?? ozet.endsAt,
    daysRemaining: ozet.daysRemaining,
    sectionCount: ozet.sectionCount,
    isActive: aktif,
  );
}

/// [ozet]'ten türetilmiş sahte bir KURUM dosyası özeti.
DossierSummary _kurumOzeti(DossierSummary ozet) {
  return DossierSummary(
    slug: 'tmo',
    nameTr: 'Toprak Mahsulleri Ofisi',
    nameEn: 'Turkish Grain Board',
    iso3: '',
    tur: 'kurum',
    kurulusBelgesi: '3491 sayılı Kanun · RG 13.07.1938',
    edition: 1,
    thesisTr: ozet.thesisTr,
    thesisEn: ozet.thesisEn,
    theme: ozet.theme,
    daysRemaining: 9,
    sectionCount: 11,
  );
}

/// [ozet]'in kalan gün sayısı değiştirilmiş kopyası.
DossierSummary _kalanGun(DossierSummary ozet, int? kalan) {
  return DossierSummary(
    slug: ozet.slug,
    nameTr: ozet.nameTr,
    nameEn: ozet.nameEn,
    iso3: ozet.iso3,
    edition: ozet.edition,
    thesisTr: ozet.thesisTr,
    thesisEn: ozet.thesisEn,
    theme: ozet.theme,
    coverUrl: ozet.coverUrl,
    daysRemaining: kalan,
    sectionCount: ozet.sectionCount,
  );
}
