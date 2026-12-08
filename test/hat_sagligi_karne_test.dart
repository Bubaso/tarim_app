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
};

Future<void> _ciz(WidgetTester t, Size boyut, {Map<String, dynamic>? karne}) async {
  t.view.physicalSize = boyut;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: HatSagligiPaneli(ornek: _ornek, ornekKarne: karne),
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
    expect(find.text('İl müdürlükleri · kuru · son 7 gün'), findsOneWidget);
    expect(find.text('Haberli il 55/81'), findsOneWidget);
    expect(find.text('Tam metin %52,7'), findsOneWidget);
    expect(find.textContaining('85 yeni kart · 3 olaya kaynak (1 güncelleme önerisi)'),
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

  testWidgets('karne yoksa not çıkar', (t) async {
    await _ciz(t, const Size(1100, 1600));
    expect(find.textContaining('Kaynak karnesi alınamadı'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('telefonda taşma yok', (t) async {
    await _ciz(t, const Size(380, 2600), karne: _karne);
    expect(find.text('Kaynaklar · son 7 gün'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
