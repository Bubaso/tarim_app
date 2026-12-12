import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/core/utils/birincil_kaynak.dart';

/// Vektörler ortak: aynı dosya SSR (functions/birincil_kaynak.test.js) ve
/// veritabanı işlevi (kaynak_birincil_mi) için de kullanılıyor.
void main() {
  final v = jsonDecode(File('test/veri/birincil_vektorleri.json').readAsStringSync())
      as Map<String, dynamic>;

  test('kurumun kendi sitesi birincil', () {
    for (final u in (v['birincil'] as List).cast<String>()) {
      expect(birincilKaynakMi(u), isTrue, reason: u);
    }
  });

  test('haber siteleri ve ajanslar aktaran', () {
    for (final u in (v['aktaran'] as List).cast<String>()) {
      expect(birincilKaynakMi(u), isFalse, reason: u);
    }
  });
}
