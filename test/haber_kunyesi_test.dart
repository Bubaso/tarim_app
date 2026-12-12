import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tarim_app/features/home/data/models/haber_kunyesi.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
    await initializeDateFormatting('en_US');
  });

  // `haber_kunyesi` işlevinin canlıdaki gerçek cevabından (narenciye haberi,
  // 10 Ara 2026), kısaltılarak.
  final cevap = {
    'kaynak': {
      'ad': 'İmece Gazetesi',
      'url': 'https://www.imecegazetesi.com/haber/29301689/ali-bozan',
      'baslik': 'Ali Bozan’dan Bakanlıklara Çağrı: 500 TIR Dolusu Narenciye Sınırda Çürüyor!',
      'zaman': '2026-12-08T19:36:00+00:00',
      'saat_kesin': true,
      'resmi': false,
    },
    'digerleri': [
      {
        'ad': 'Adıyaman İl Tarım ve Orman Müdürlüğü',
        'url': 'https://adiyaman.tarimorman.gov.tr/Haber/1050/x',
        'baslik': 'İl Müdürümüz…',
        'zaman': '2026-12-09T09:00:00+00:00',
        'saat_kesin': false,
        'resmi': true,
      },
      {
        'ad': 'Habere Güven',
        'url': 'https://www.habereguven.com/narenciye',
        'baslik': 'Narenciye ihracatında dozvola krizi: 500 TIR sınırda bekliyor',
        'zaman': '2026-12-09T05:35:00+00:00',
        'saat_kesin': true,
        'resmi': false,
      },
      {'ad': 'Bozuk', 'url': 'javascript:alert(1)'},
      {'ad': '', 'url': 'https://ornek.com/a'},
    ],
  };

  group('haber künyesi', () {
    test('cevap okunuyor; bozuk ya da adsız kaynak atılıyor', () {
      final k = HaberKunyesi.fromJson(cevap);
      expect(k.kaynak!.ad, 'İmece Gazetesi');
      expect(k.kaynak!.baslik, startsWith('Ali Bozan'));
      expect(k.digerleri.map((d) => d.ad),
          ['Adıyaman İl Tarım ve Orman Müdürlüğü', 'Habere Güven']);
      expect(k.digerleri.first.birincil, isTrue);
    });

    test('saat Türkiye saatiyle yazılıyor (UTC+3)', () {
      final k = HaberKunyesi.fromJson(cevap);
      expect(kunyeZamani(k.kaynak!, isEn: false), '8 Aralık 2026, 22.36');
      expect(kunyeZamani(k.kaynak!, isEn: true), 'December 8, 2026, 22:36');
    });

    test('kesin olmayan saat yazılmıyor, yalnız gün', () {
      final k = HaberKunyesi.fromJson(cevap);
      expect(kunyeZamani(k.digerleri.first, isEn: false), '9 Aralık 2026');
    });

    test('kaynak kaydı olmayan eski haber kendi satırıyla kuruluyor', () {
      final k = HaberKunyesi.fromJson({'kaynak': null, 'digerleri': []})
          .yedekle(
        kaynakAdi: 'Anadolu Ajansı',
        kaynakUrl: 'https://www.aa.com.tr/tr/ekonomi/x/123',
        kaynaktaYayin: DateTime(2026, 11, 3),
      );
      expect(k.kaynak!.ad, 'Anadolu Ajansı');
      expect(k.kaynak!.baslik, isNull);
      expect(kunyeZamani(k.kaynak!, isEn: false), '3 Kasım 2026');
    });

    test('istek düştüğünde de kaynak görünüyor; adres yoksa künye yok', () {
      final yedek = const HaberKunyesi().yedekle(
          kaynakAdi: null, kaynakUrl: 'https://www.tarimorman.gov.tr/Haber/1');
      expect(yedek.kaynak!.ad, 'tarimorman.gov.tr');
      expect(yedek.kaynak!.birincil, isTrue);
      expect(kunyeZamani(yedek.kaynak!, isEn: false), '');

      final yok = const HaberKunyesi()
          .yedekle(kaynakAdi: 'Ali Kemal ASLAN', kaynakUrl: null);
      expect(yok.bos, isTrue);
    });

    test('işlevden gelen kaynak yedeğe ezdirilmiyor', () {
      final k = HaberKunyesi.fromJson(cevap).yedekle(
          kaynakAdi: 'Başka', kaynakUrl: 'https://baska.com/x');
      expect(k.kaynak!.ad, 'İmece Gazetesi');
    });
  });

  group('haber türleri', () {
    final derleme = HaberKunyesi.fromJson({
      'tur': 'derleme',
      'guncellendi': '2026-12-10T00:40:27.852586+00:00',
      'kaynak': null,
      'digerleri': [
        {'ad': 'Muğla Gazetesi', 'url': 'https://mugla.example/a', 'zaman': '2026-12-08T09:20:58+00:00', 'saat_kesin': true},
        {'ad': 'Aba Medya', 'url': 'https://aba.example/b'},
      ],
    });

    test('derleme: tek kaynak yok, satırdaki ad listesi künyeye girmez', () {
      expect(derleme.derleme, isTrue);
      expect(derleme.digerleri.length, 2);
      final y = derleme.yedekle(
          kaynakAdi: 'Aba Medya, Muğla Gazetesi', kaynakUrl: 'https://aba.example/b');
      expect(y.kaynak, isNull);
      expect(y.derleme, isTrue);
      expect(y.guncellendi, isNotNull);
    });

    test('güncelleme damgası TSİ ile yazılır', () {
      expect(tarihSaat(derleme.guncellendi!, saatKesin: true, isEn: false),
          '10 Aralık 2026, 03.40');
    });

    test('tür alanı yoksa düz haber', () {
      final h = HaberKunyesi.fromJson({'kaynak': null, 'digerleri': []});
      expect(h.derleme, isFalse);
      expect(h.guncellendi, isNull);
    });
  });

  group('düzeltme akışı', () {
    test('notlar okunur, bozuk olan atlanır, yedekte korunur', () {
      final k = HaberKunyesi.fromJson({
        'tur': 'haber',
        'duzeltmeler': [
          {'zaman': '2026-12-10T12:00:00Z', 'aciklama': 'İlk sürümde tarih yanlıştı.', 'aciklama_en': 'The date was wrong.'},
          {'zaman': 'bozuk', 'aciklama': 'x'},
          {'zaman': '2026-12-10T13:00:00Z', 'aciklama': '  '},
        ],
      });
      expect(k.duzeltmeler, hasLength(1));
      expect(k.duzeltmeler.single.metin(isEn: false), 'İlk sürümde tarih yanlıştı.');
      expect(k.duzeltmeler.single.metin(isEn: true), 'The date was wrong.');
      final y = k.yedekle(kaynakAdi: 'Örnek', kaynakUrl: 'https://ornek.com/a');
      expect(y.kaynak, isNotNull);
      expect(y.duzeltmeler, hasLength(1));
    });

    test('İngilizcesi yoksa Türkçe not gösterilir', () {
      final k = HaberKunyesi.fromJson({
        'duzeltmeler': [
          {'zaman': '2026-12-10T12:00:00Z', 'aciklama': 'İlk sürümde ad yanlıştı.'},
        ],
      });
      expect(k.duzeltmeler.single.metin(isEn: true), 'İlk sürümde ad yanlıştı.');
    });
  });
}
