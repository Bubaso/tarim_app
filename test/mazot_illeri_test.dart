import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/features/yakit/data/models/mazot_fiyati.dart';
import 'package:tarim_app/features/yakit/data/models/mazot_illeri.g.dart';
import 'package:tarim_app/features/yapay_zeka/data/yz_atlas.g.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Mazot il tablosu — kaynakla ayrışmasın
// ──────────────────────────────────────────────────────────────────────────
//  `mazot_illeri.g.dart` ÜRETİLMİŞ bir dosya ve aynı tablonun bir kopyası
//  `functions/index.js` içinde `MAZOT_ILLERI` olarak duruyor. İkisi de
//  `kYzAtlasIller`den, aynı kuralla üretildi.
//
//  İki şey yanlış giderse kimse fark etmez:
//    1. Üretilmiş dosya elle düzenlenir ve kaynakla ayrışır.
//    2. Slug bozulur. `/mazot/igdir` adresi hem sitemap'te hem OPET'in kendi
//       künye bağlantısında kullanılıyor; bir harf şaşarsa sayfa 404 vermez,
//       SESSİZCE ana sayfaya düşer (`onException`).
//
//  Slug kuralı haber sluglarıyla aynı (`src/agents/reporter.py:slugify`) ve
//  82 ilin 82'sinde OPET'in kendi sayfa adresleriyle birebir uyuştuğu
//  28 Kasım 2026'da ölçüldü.
// ══════════════════════════════════════════════════════════════════════════

void main() {
  group('mazot il tablosu', () {
    test('82 satır: 81 il + İstanbul\'un iki yakası', () {
      expect(kMazotIlleri.length, 82);
      expect(kYzAtlasIller.length, 81);
    });

    test('her slug benzersiz', () {
      final sluglar = kMazotIlleri.map((i) => i.slug).toSet();
      expect(sluglar.length, kMazotIlleri.length);
    });

    test('her plaka benzersiz', () {
      final plakalar = kMazotIlleri.map((i) => i.plaka).toSet();
      expect(plakalar.length, kMazotIlleri.length);
    });

    test('plaka kodları atlasla örtüşüyor', () {
      final atlas = kYzAtlasIller.map((i) => i.plaka).toSet();
      final mazot = kMazotIlleri.map((i) => i.plaka).toSet();
      // 934 OPET'in İstanbul Avrupa kodu; resmî plaka değil, fazlalık odur.
      expect(mazot.difference(atlas), {934});
      expect(atlas.difference(mazot), isEmpty);
    });

    test('il adları atlastan geliyor (İstanbul hariç)', () {
      final atlas = {for (final i in kYzAtlasIller) i.plaka: i.ad};
      for (final il in kMazotIlleri) {
        if (il.plaka == 34 || il.plaka == 934) continue;
        expect(il.ad, atlas[il.plaka], reason: '${il.plaka} adı ayrışmış');
      }
    });

    test('slug yalnız ASCII küçük harf, rakam ve tire', () {
      final kalip = RegExp(r'^[a-z0-9-]+$');
      for (final il in kMazotIlleri) {
        expect(kalip.hasMatch(il.slug), isTrue,
            reason: '${il.ad} → ${il.slug} bozuk');
      }
    });

    test('Türkçe tuzakları doğru çözülmüş', () {
      // 'I' ve 'İ' ayrımı: toLowerCase() bunları bozuyor.
      const beklenen = {
        76: 'igdir', // IĞDIR
        32: 'isparta', // ISPARTA
        73: 'sirnak', // ŞIRNAK
        3: 'afyonkarahisar',
        46: 'kahramanmaras',
        29: 'gumushane',
        34: 'istanbul-anadolu',
        934: 'istanbul-avrupa',
      };
      for (final giris in beklenen.entries) {
        expect(kMazotIlPlakaya[giris.key]?.slug, giris.value);
      }
    });

    test('iki yön haritası da eksiksiz', () {
      expect(kMazotIlPlakaya.length, 82);
      expect(kMazotIlSluga.length, 82);
      expect(kMazotIlSluga['konya']?.plaka, 42);
      expect(kMazotIlPlakaya[42]?.ad, 'Konya');
    });
  });

  // ── 82 satır → 81 il ────────────────────────────────────────────────
  //
  // Tabloda 82 giriş var ÇÜNKÜ İstanbul iki yaka. Ekranda il sayısı 81
  // olmalı: canlıda "Bütün iller (82)" yazıyordu ve Türkiye'de 81 il var.
  group('illereIndirge', () {
    MazotFiyati f(int kod, double fiyat) => MazotFiyati(
          ilKodu: kod,
          fiyat: fiyat,
          gecerlilik: DateTime(2026, 12, 3),
          yurudugu: 2,
        );

    test('İstanbul tek satıra iniyor, ortalamasıyla', () {
      final out = illereIndirge([f(34, 91.22), f(42, 93.57), f(934, 91.34)]);
      expect(out.length, 2);
      final ist = out.firstWhere((e) => e.ilKodu == 34);
      expect(ist.birlesik, isTrue);
      expect(ist.fiyat, closeTo(91.28, 0.0001));
      expect(ist.adi, 'İstanbul');
      expect(ist.gidilecekSlug, 'istanbul');
    });

    test('birleşik satır 34in yerinde kalıyor', () {
      final out = illereIndirge([f(33, 1), f(34, 2), f(35, 3), f(934, 4)]);
      expect(out.map((e) => e.ilKodu).toList(), [33, 34, 35]);
    });

    test('tek yaka varsa liste bozulmuyor', () {
      final giris = [f(34, 91.22), f(42, 93.57)];
      expect(illereIndirge(giris), same(giris));
    });

    test('82 satır 81 ile iniyor', () {
      final satirlar = [
        for (final p in kMazotIlPlakaya.keys) f(p, 90 + p % 5),
      ];
      expect(satirlar.length, 82);
      expect(illereIndirge(satirlar).length, 81);
    });
  });
}
