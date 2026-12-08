import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/features/dashboard/presentation/widgets/hat_sagligi_paneli.dart';

// Faz 2 · Hat sağlığı panosunda kuru kaynak ve kaynak karnesi. Veri
// `hat_sagligi()` ve `kaynak_karnesi(7)` cevaplarının biçiminde (hattın
// sql/2026-12-08_y_faz2_kuru_kaynak.sql ve sql/2026-12-08_z_kaynak_karnesi.sql).
final _ornek = <String, dynamic>{
  'son_kosu': {
    'basladi': '2026-12-08T13:01:02Z',
    'durum': 'bitti',
    'tetik': 'panel',
    'huni': {'gorulen_tekil': 528, 'kuru': 95, 'anahtar_kelime': 306, 'onaya_dustu': 2},
  },
  'cipler_7g': <String, dynamic>{},
  'huni_7g': {'onaya_dustu': 2},
  'denetim': null,
  'ham_boyut': '1 MB',
  'olay_olcumu': null,
  'olaylar_7g': null,
  'son_baglar': const [],
};

Map<String, dynamic> _kaynak(String ad, String katman,
        {int tekil = 0, int kuyruk = 0, int yayin = 0, num? oran,
        bool alarm = false, int cok = 0, int ilk = 0, String durum = 'canli',
        String? hata}) =>
    {
      'kaynak': ad, 'katman': katman, 'tekil': tekil, 'kuyruk': kuyruk,
      'yayin': yayin, 'metin_orani': oran, 'metin_alarmi': alarm,
      'cok_kaynakli': cok, 'ilk_veren': ilk, 'durum': durum, 'son_hata': hata,
    };

final _karne = <String, dynamic>{
  'pencere_gun': 7,
  'olusturuldu': '2026-12-08T13:30:00Z',
  'kaynaklar': [
    _kaynak('Dünya Gazetesi', 'ulusal', tekil: 82, kuyruk: 3, yayin: 3, oran: 0.83, cok: 1),
    _kaynak('Tarım ve Orman Bakanlığı', 'kurum', tekil: 5, kuyruk: 1, yayin: 1, oran: 0.4, alarm: true),
    _kaynak('ScienceDaily Beslenme', 'dunya', tekil: 60, kuyruk: 1, yayin: 1, oran: 1.0),
    _kaynak('Tarım Pusulası', 'ulusal', durum: 'hata', hata: 'HTTPError: 403 Client Error'),
  ],
  'il_mudurlugu': {
    'il': 81, 'haberli_il': 55, 'hatali_il': 1, 'hatalilar': ['Kars İl Tarım ve Orman Müdürlüğü'],
    'tekil': 98, 'tam': 59, 'kisa': 53, 'kuru_karar': 98, 'kuru_yeni_kart': 85,
    'kuru_olaya': 3, 'kuru_guncelleme': 1, 'kuru_birbirine': 10, 'kuru_onde': 2,
  },
  'yerel_basin': {'yayin_sayisi': 380, 'tekil': 150, 'yayin': 12, 'ilk_veren': 3},
};

// Yerel basın: secim_ozeti(7) ve raf satırları (sql/2026-12-08_zzz_yerel_basin.sql).
final _yerel = <String, dynamic>{
  'ozet': {
    'pencere_gun': 7,
    'katmanlar': {
      'yerel_basin': {
        'toplam': 2001, 'masa': 98, 'raf': 420, 'ulusal': 101, 'disi': 1289,
        'tavan': 35, 'onem3': 40, 'seri': 52, 'elle': 1, 'kaynak': 412, 'il': 79,
      },
    },
    'seriler': const [],
  },
  'raf': [
    {
      'url': 'https://yerel.example/1', 'il': 'Muş', 'kaynak': 'Muş Ekspres',
      'baslik': 'Pancar tarlada kaldı', 'karar': 'raf', 'elle': false,
      'gerekce': 'Günlük yerel tavanı (10) doldu. Yağış hasadı durdurdu.',
    },
    {
      'url': 'https://yerel.example/2', 'il': 'Amasya', 'kaynak': 'Objektif Amasya',
      'baslik': 'Ziraat Odası delege seçimi tamamlandı', 'karar': 'raf', 'elle': false,
      'gerekce': 'Oda seçimi; somut bilgi yok.',
    },
  ],
};

// İl müdürlüğü seçimi: `secim_kararlari` satırları (sql/2026-12-08_zz_il_secimi.sql).
Map<String, dynamic> _secimSatiri(String il, String baslik, String karar,
        {String? program, String? gerekce, bool elle = false}) =>
    {
      'url': 'https://${il.toLowerCase()}.tarimorman.gov.tr/Haber/${baslik.hashCode}',
      'il': il, 'baslik': baslik, 'karar': karar, 'program': program,
      'gerekce': gerekce, 'elle': elle, 'zaman': '2026-12-09T09:00:00Z',
    };

final _secim = <Map<String, dynamic>>[
  _secimSatiri('Kilis', 'Kırsal Kalkınmaya 124,5 Milyon TL Yatırım', 'masa'),
  _secimSatiri('Ağrı', 'KASIM AYI İL KOORDİNASYON TOPLANTISI YAPILDI', 'raf',
      gerekce: 'Rutin koordinasyon toplantısı; somut bir karar veya veri yok.'),
  _secimSatiri('Iğdır', 'Sözleşmeli personele oryantasyon eğitimi', 'masa',
      gerekce: 'Personele yönelik kurum içi eğitim.', elle: true),
  for (final il in ['Bursa', 'Muğla', 'Konya'])
    _secimSatiri(il, '$il\'da Lider Çocuk Tarım Kampı', 'seri',
        program: 'Lider Çocuk Tarım Kampı'),
  for (var i = 0; i < 9; i++)
    _secimSatiri('Tekirdağ', 'Ziyaret haberi $i', 'raf', gerekce: 'Ziyaret.'),
];

Future<void> _ciz(WidgetTester t, Size boyut,
    {Map<String, dynamic>? karne,
    List<Map<String, dynamic>>? secim,
    Map<String, dynamic>? yerel}) async {
  t.view.physicalSize = boyut;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: HatSagligiPaneli(
              ornek: _ornek, ornekKarne: karne, ornekSecim: secim, ornekYerel: yerel),
        ),
      ),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('son koşunun düşenlerinde kuru kaynak görünür', (t) async {
    await _ciz(t, const Size(1100, 2000), karne: _karne);
    expect(find.textContaining('Kuru kaynak (masaya kapalı) 95'), findsOneWidget);
    expect(find.text('528'), findsOneWidget);
  });

  testWidgets('il müdürlükleri ve kaynak tablosu', (t) async {
    await _ciz(t, const Size(1100, 2000), karne: _karne);
    expect(find.text('İl müdürlükleri · son 7 gün'), findsOneWidget);
    expect(find.text('Haberli il 55/81'), findsOneWidget);
    expect(find.text('Tam metin %52,7'), findsOneWidget);
    expect(find.textContaining('Açılmadan önceki kuru dönem: 85 yeni kart · 3 olaya kaynak (1 güncelleme önerisi)'),
        findsOneWidget);
    expect(find.textContaining('2 olayda ulusal kaynaklarımızdan önce'), findsOneWidget);
    expect(find.text('Okunamayan: Kars'), findsOneWidget);

    expect(find.text('Kaynaklar · son 7 gün'), findsOneWidget);
    expect(find.text('%83'), findsOneWidget);
    expect(find.text('0/1'), findsOneWidget);
    expect(find.text('okunamıyor'), findsOneWidget);
    expect(find.text('Tarım Pusulası: HTTPError: 403 Client Error'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('il seçimi: sayılar, seriler, raf listesi ve masaya alma', (t) async {
    await _ciz(t, const Size(1100, 3000), karne: _karne, secim: _secim);
    expect(find.text('Masaya 2   Rafa 10   Seride 3   '), findsOneWidget);
    expect(find.text('Seriler (masada tek kart): Lider Çocuk Tarım Kampı · 3 il'),
        findsOneWidget);
    expect(find.textContaining('KASIM AYI İL KOORDİNASYON'), findsOneWidget);
    expect(find.text('Rutin koordinasyon toplantısı; somut bir karar veya veri yok.'),
        findsOneWidget);
    // Iğdır'ı editör önceden almış; 8 satır görünür, kalan düğmenin ardında.
    expect(find.text('Masaya alındı'), findsOneWidget);
    expect(find.text('Masaya al'), findsNWidgets(7));
    expect(find.text('Tümünü göster (11)'), findsOneWidget);

    await t.tap(find.text('Masaya al').first);
    await t.pumpAndSettle();
    expect(find.text('Masaya alındı'), findsNWidgets(2));

    await t.ensureVisible(find.text('Tümünü göster (11)'));
    await t.tap(find.text('Tümünü göster (11)'));
    await t.pumpAndSettle();
    expect(find.text('Masaya al'), findsNWidgets(9));
    expect(find.text('Daha az göster'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('il seçimi tablosu yoksa not çıkar', (t) async {
    await _ciz(t, const Size(1100, 2400), karne: _karne);
    expect(find.textContaining('Seçim kararları alınamadı'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('karne yoksa not çıkar', (t) async {
    await _ciz(t, const Size(1100, 1600));
    expect(find.textContaining('Kaynak karnesi alınamadı'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('yerel basın: sayılar, raf ve masaya alma', (t) async {
    await _ciz(t, const Size(1100, 3000), karne: _karne, yerel: _yerel);
    expect(find.text('Yerel basın · son 7 gün'), findsOneWidget);
    expect(find.text('Yayın 412'), findsOneWidget);
    expect(find.text('İl 79'), findsOneWidget);
    expect(find.text('Masaya 98'), findsOneWidget);
    expect(find.text('Seride 52'), findsOneWidget);
    expect(find.text('Yayımlanan 12'), findsOneWidget);
    expect(find.text('Rafta 420 (35 günlük tavandan) · ulusal kopya 101 · tarım dışı 1.289'),
        findsOneWidget);
    expect(find.text('Muş · Muş Ekspres · Pancar tarlada kaldı'), findsOneWidget);
    expect(find.text('Masaya al'), findsNWidgets(2));

    await t.tap(find.text('Masaya al').first);
    await t.pumpAndSettle();
    expect(find.text('Masaya alındı'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('yerel basın özeti yoksa not çıkar', (t) async {
    await _ciz(t, const Size(1100, 2400), karne: _karne);
    expect(find.textContaining('Yerel basın özeti alınamadı'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('telefonda taşma yok', (t) async {
    await _ciz(t, const Size(380, 5000), karne: _karne, secim: _secim, yerel: _yerel);
    expect(find.text('Kaynaklar · son 7 gün'), findsOneWidget);
    expect(find.text('Rafta'), findsOneWidget);
    expect(find.text('Rafta · en yeni'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
