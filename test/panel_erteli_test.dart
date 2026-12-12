import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'yz_erteli_test.dart' show ilkYukKapanisi;

/// Panel ERTELİ pakette (13 Aralık 2026; bkz. app_router.dart, panel_ekran).
/// Okur paneli hiç açmıyor ama 19 dosyalık kodu her ziyaretçinin ilk
/// yüküne giriyordu. Bu test, panelin bir dosyasının ertelenmemiş bir
/// aktarımla ilk yüke geri sızmasını yakalıyor: panele geçiş yalnız ADRESLE
/// (`/panel`), sayfa nesnesi olarak değil.
void main() {
  test('panel dosyalarının hiçbiri ilk yükte değil', () {
    final kapanis = ilkYukKapanisi('lib/main.dart');
    final panel = Directory('lib/features/dashboard')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .map((f) => f.path.replaceFirst('${Directory.current.path}/', ''))
        .toList();
    expect(panel, isNotEmpty);
    final sizan = panel.where(kapanis.contains).toList()..sort();
    expect(sizan, isEmpty,
        reason: 'Panel dosyası ilk yüke sızmış — ertelenmemiş bir '
            'aktarım var: ${sizan.join(', ')}');
  });
}
