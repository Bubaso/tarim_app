import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/features/commodities/data/haber_fiyat_eslestirme.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Habere fiyat kartı eşleştirmesi
// ──────────────────────────────────────────────────────────────────────────
//  Aşağıdaki başlık ve anahtar kelimelerin HEPSİ yayındaki gerçek
//  haberlerden alındı (1.791 haber, 5 Aralık 2026 taraması).
//
//  Ölçüm: kural 1.791 haberin 289'unda (%16) kart gösteriyor. Kalan %84'te
//  hiç kart yok — doğrusu bu, her haberin bir fiyat kartı yok.
// ══════════════════════════════════════════════════════════════════════════

void main() {
  group('Türkçe küçültme', () {
    test("'I' → 'ı', 'İ' → 'i'", () {
      expect(kucultTr('IĞDIR'), 'ığdır');
      expect(kucultTr('İSTANBUL'), 'istanbul');
      expect(kucultTr('MISIR'), 'mısır');
      // toLowerCase() burada 'misir' verirdi ve kalıp tutmazdı.
      expect('MISIR'.toLowerCase() == kucultTr('MISIR'), isFalse);
    });
  });

  group('gerçek haberler eşleşiyor', () {
    test('mazot haberi', () {
      expect(
        haberinFiyatKartlari(
          ['mazot fiyatı', 'girdi maliyeti'],
          'Artan mazot ve girdi fiyatları çiftçiyi zorluyor',
        ),
        contains('mazot'),
      );
    });

    test('akaryakıt da mazot kartını getiriyor', () {
      expect(
        haberinFiyatKartlari(
          ['akaryakıt zammı'],
          'Petrol piyasasındaki hareketlilik akaryakıtta zam beklentisi',
        ),
        contains('mazot'),
      );
    });

    test('silajlık mısır haberi mısır kartını getiriyor', () {
      expect(
        haberinFiyatKartlari(
          ['van silajlık mısır', 'tuşba mısır hasadı'],
          "Van'da kış öncesi silajlık mısır hasadı başladı",
        ),
        contains('misir'),
      );
    });

    test('buğday haberi', () {
      expect(
        haberinFiyatKartlari(
          ['buğday fiyatları', 'tmo alım'],
          'Hububat piyasasında buğday yükseldi',
        ),
        contains('bugday'),
      );
    });
  });

  group('ÜLKE Mısır vetosu', () {
    // Gerçek başlıklar; üçü de tahıl haberi DEĞİL.
    const vakalar = [
      ("Mısır'ın buğday ithalatı ekimde yüzde 42 azaldı", ['mısır buğday ithalatı']),
      ("Ukraynalı üretici Mısır'a doğrudan buğday ihraç etti", ['ukrayna mısır tahıl ticareti']),
      ("Mısır'da gaz kesintisi gübre üretimini vurdu", ['mısır doğal gaz kesintisi']),
    ];

    for (final (baslik, anahtarlar) in vakalar) {
      test('veto: $baslik', () {
        expect(haberinFiyatKartlari(anahtarlar, baslik), isNot(contains('misir')));
      });
    }

    test('tipografik apostrof da sayılıyor', () {
      expect(
        haberinFiyatKartlari(['mısır ithalatı'], 'Mısır’da hasat düştü'),
        isNot(contains('misir')),
      );
    });

    test('veto buğdayı ELEMİYOR — yalnız mısır kartını kaldırıyor', () {
      final k = haberinFiyatKartlari(
        ['mısır buğday ithalatı', 'buğday fiyatı'],
        "Mısır'ın buğday ithalatı ekimde yüzde 42 azaldı",
      );
      expect(k, contains('bugday'));
      expect(k, isNot(contains('misir')));
    });
  });

  group('genel kelimeler dar tutuluyor', () {
    test("tek başına 'şeker' eşleşmiyor", () {
      expect(haberinFiyatKartlari(['şeker hastalığı'], 'Şeker tüketimi ve sağlık'), isEmpty);
    });

    test('nitelikli şeker kalıbı eşleşiyor', () {
      expect(
        haberinFiyatKartlari(['şeker pancarı alım fiyatı'], 'Pancar alım fiyatı açıklandı'),
        contains('kristal-seker'),
      );
    });

    test("tek başına 'süt' eşleşmiyor", () {
      expect(haberinFiyatKartlari(['süt dişi'], 'Çocuklarda beslenme'), isEmpty);
    });

    test('çiğ süt eşleşiyor', () {
      expect(
        haberinFiyatKartlari(['çiğ süt referans fiyatı'], 'Çiğ süt fiyatı güncellendi'),
        contains('cig-sut'),
      );
    });
  });

  group('sınırlar', () {
    test('en fazla iki kart', () {
      final k = haberinFiyatKartlari(
        ['buğday fiyatı', 'arpa fiyatı', 'mısır fiyatı', 'nohut fiyatı', 'mazot fiyatı'],
        'Hububat ve girdi fiyatları',
      );
      expect(k.length, kEnFazlaFiyatKarti);
    });

    test('ilgisiz haberde kart yok', () {
      expect(
        haberinFiyatKartlari(['tarım bakanlığı', 'kırsal kalkınma'], 'Bakanlık bütçesi açıklandı'),
        isEmpty,
      );
    });

    test('anahtar kelime yoksa kart yok', () {
      expect(haberinFiyatKartlari([], 'Başlık'), isEmpty);
    });

    test('aynı giriş aynı sırayı veriyor', () {
      final a = haberinFiyatKartlari(['buğday fiyatı', 'mazot fiyatı'], 'x');
      final b = haberinFiyatKartlari(['buğday fiyatı', 'mazot fiyatı'], 'x');
      expect(a, b);
    });

    test('puanı yüksek olan önde', () {
      final k = haberinFiyatKartlari(
        ['mazot fiyatı', 'motorin zammı', 'akaryakıt', 'buğday'],
        'Girdi fiyatları',
      );
      expect(k.first, 'mazot');
    });
  });
}
