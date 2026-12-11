// İL SAYFALARI · sızıntı bekçisi.
//
// "Yalnız il sayfası" seçilen haber manşete, kategoriye, son haberlere
// girmemeli. Süzgeç tek yerde (`VitrinSuzgeci.vitrin()` ve sunucuda
// `VITRIN`), ama her yayın sorgusunun onu ÇAĞIRMASI gerekiyor. Yeni bir
// sorgu süzgeçsiz eklenirse bu test düşer; bilerek süzgeçsiz kalan
// sorgular aşağıda adıyla ve sebebiyle yazılı.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Süzgeçsiz kalması BİLİNÇLİ olan yöntemler.
const _uygulamaIstisnalari = {
  // Kaynak profili: o kaynağın bütün haberleri (yerel gazete sayfası boş
  // kalmasın).
  'fetchArticlesBySourceName',
  // Panel: en çok okunanlar.
  'watchTopReadArticles',
  // İl sayfasının kendisi.
  'fetchIlHaberleri',
};

void main() {
  test('okura bakan her yayın sorgusu vitrin süzgecinden geçiyor', () {
    final kaynak = File('lib/features/home/data/repositories/home_repository.dart')
        .readAsLinesSync();
    final yontem = RegExp(r'^\s{2}(?:Future|Stream)<[^(]*?\s(\w+)\(');
    String? simdiki;
    final eksik = <String>[];
    for (var i = 0; i < kaynak.length; i++) {
      final m = yontem.firstMatch(kaynak[i]);
      if (m != null) simdiki = m.group(1);
      if (!kaynak[i].contains("eq('status', 'published')")) continue;
      if (_uygulamaIstisnalari.contains(simdiki)) continue;
      final sonraki = kaynak.skip(i).take(3).join('\n');
      if (!sonraki.contains('.vitrin()')) eksik.add('$simdiki (satır ${i + 1})');
    }
    expect(eksik, isEmpty,
        reason: 'Süzgeçsiz yayın sorgusu: yalnız il haberi vitrine sızar.');
  });

  test('sunucudaki yayın sorguları vitrin süzgecinden geçiyor', () {
    final satirlar = File('functions/index.js').readAsLinesSync();
    final eksik = <String>[];
    for (var i = 0; i < satirlar.length; i++) {
      final s = satirlar[i];
      if (!s.contains('articles?') || !s.contains('status=eq.published')) {
        continue;
      }
      if (s.contains(r'${VITRIN}')) continue;
      // Bilinçli istisnalar: il sayfasının kendisi, sitemap (haber sayfası
      // aranabilir), IndexNow (aynı sebep).
      if (s.contains('il=eq.') ||
          s.contains("select=id,created_at'") ||
          s.contains('select=id,slug&status=eq.published')) {
        continue;
      }
      eksik.add('satır ${i + 1}: ${s.trim()}');
    }
    expect(eksik, isEmpty);
  });

  test('il listesi 81 il, slug veritabanı kısıtına uyuyor', () {
    final s = File('lib/features/il/iller.dart').readAsStringSync();
    final sluglar = RegExp(r"Il\('([a-z]+)', ").allMatches(s).map((m) => m[1]!);
    expect(sluglar.length, 81);
    expect(sluglar.toSet().length, 81);
    for (final x in sluglar) {
      expect(RegExp(r'^[a-z]{3,20}$').hasMatch(x), isTrue, reason: x);
    }
  });
}
