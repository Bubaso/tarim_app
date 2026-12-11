// İL SAYFALARI · ilk yükteki parça.
//
// Burada YALNIZ şunlar var: okurun seçtiği il (cihazda), anasayfadaki
// "İlini seç" düğmesi ve `/il/<slug>` rotasının kapısı. Seçici, il kutusu ve
// il sayfası ERTELİ pakette (`il_bolumu.dart`): ilk yükün JS payı dar, il
// seçmemiş okur o kodu hiç indirmez.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'il_bolumu.dart' deferred as il_bolumu;

typedef SeciliIl = ({String slug, String ad});

/// Okurun seçtiği il. Hesap ya da kişisel veri yok; cihazda `mersin|Mersin`.
class SeciliIlNotifier extends Notifier<SeciliIl?> {
  static const _anahtar = 'secili_il';

  @override
  SeciliIl? build() {
    _oku();
    return null;
  }

  Future<void> _oku() async {
    final prefs = await SharedPreferences.getInstance();
    final p = prefs.getString(_anahtar)?.split('|');
    if (p != null && p.length == 2) state = (slug: p[0], ad: p[1]);
  }

  Future<void> sec(SeciliIl? il) async {
    state = il;
    final prefs = await SharedPreferences.getInstance();
    if (il == null) {
      await prefs.remove(_anahtar);
    } else {
      await prefs.setString(_anahtar, '${il.slug}|${il.ad}');
    }
  }
}

final seciliIlProvider =
    NotifierProvider<SeciliIlNotifier, SeciliIl?>(SeciliIlNotifier.new);

Future<void>? _paket;
Future<void> _yukle() => _paket ??= il_bolumu.loadLibrary();

/// "Türkiye'den Haberler" bölümünün başı. Kartın kendisi (seçilmemişse
/// davet, seçilmişse ilin haberleri) ERTELİ pakette; burada yalnız kapı.
/// Paket bölüm çizilince iner, ilk yüke girmez.
class IlGirisi extends StatelessWidget {
  const IlGirisi({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: _yukle(),
        builder: (context, s) => s.connectionState == ConnectionState.done
            ? il_bolumu.IlKarti()
            : const SizedBox.shrink(),
      );
}

/// `/il/<slug>` rotası.
class IlSayfasiKapisi extends StatelessWidget {
  const IlSayfasiKapisi({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: _yukle(),
        builder: (context, s) => s.connectionState == ConnectionState.done
            ? il_bolumu.IlSayfasi(slug: slug)
            : const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
}
