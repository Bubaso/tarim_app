import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/features/dashboard/presentation/widgets/hat_sagligi_paneli.dart';

// Faz 1 · Hat sağlığı panosunun olay ölçüleri: kopya ve çifte yayın kutuları,
// olay hunisi, kopya kümeleri, son bağlananlar. Veri `hat_sagligi()` cevabının
// biçiminde (sql/2026-12-08_olay_olcumu.sql).
final _ornek = <String, dynamic>{
  'son_kosu': null,
  'cipler_7g': {'yorum': 1, 'eski': 1},
  'huni_7g': {'onaya_dustu': 11},
  'denetim': null,
  'ham_boyut': '1 MB',
  'olay_olcumu': {
    'olusturuldu': '2026-12-08T09:00:00Z',
    'pencere_basi': '2026-12-08T05:58:00Z',
    'karar_toplam': 11,
    'kopya': 1,
    'yayin_toplam': 7,
    'cifte_yayin': 0,
    'yayin_sonrasi_kopya': 1,
    'kumeler': [
      {
        'tur': 'kume',
        'kartlar': [
          {'baslik': 'Tarımdaki yüzde 19 büyüme çiftçinin gelirine yansımadı', 'durum': 'red', 'cip': 'yorum', 'zaman': '2026-12-08T06:10:00Z', 'kenar': 'denetçi'},
          {'baslik': 'Tarım sektörü üçüncü çeyrekte yüzde 19 büyüdü', 'durum': 'yayin', 'zaman': '2026-12-08T06:12:00Z', 'kenar': 'denetçi'},
        ],
      },
    ],
  },
  'olaylar_7g': {
    'yeni': 24, 'tarim_disi': 12, 'baglanan': 3, 'yayina_baglanan': 1,
    'guncelleme_bekleyen': 1, 'guncellenen': 0, 'donen': 0, 'bekletilen': 0,
  },
  'son_baglar': [
    {'baslik': 'Tarım 3. çeyrekte yüzde 19 büyüdü', 'kaynak': 'AA', 'bag_gerekcesi': 'hakem',
     'benzerlik': 0.871, 'zaman': '2026-12-08T10:00:00Z', 'olay': 'Tarım ekonominin en hızlı büyüyen sektörü oldu', 'durum': 'yayinda', 'adet': 2},
  ],
};

Future<void> _ciz(WidgetTester t, Size boyut) async {
  t.view.physicalSize = boyut;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: HatSagligiPaneli(ornek: _ornek),
        ),
      ),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('geniş ekranda Faz 1 kutuları ve olay bölümü', (t) async {
    await _ciz(t, const Size(1100, 1600));
    expect(find.text('Kopya · Faz 1'), findsOneWidget);
    expect(find.text('1/11 · %9,1'), findsOneWidget);
    expect(find.text('Çifte yayın'), findsOneWidget);
    expect(find.text('7 yayında · hedef 0'), findsOneWidget);
    expect(find.text('Olaylar · son 7 gün'), findsOneWidget);
    expect(find.textContaining('Yeni olay 24'), findsOneWidget);
    expect(find.textContaining('sonradan düşen ikinci kart: 1'), findsOneWidget);
    expect(find.text('Kopyalar'), findsOneWidget);
    expect(find.text('Son bağlananlar'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('telefonda taşma yok', (t) async {
    await _ciz(t, const Size(380, 2400));
    expect(find.text('Kopya · Faz 1'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
