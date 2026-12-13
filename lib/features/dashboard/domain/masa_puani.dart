import '../../il/iller.dart';

/// Faz 4 · 2. basamak: masanın sırası (göç 20261213210000_masa_puani.sql).
///
/// Veritabanı her kuyruk haberine 0–100 puan ve yedi bileşenin payını verir.
/// Bu sınıf payları editörün okuyacağı kısa gerekçelere çevirir: kart
/// "neden üstte?" sorusunu en güçlü üç gerekçeyle yanıtlar.
class MasaPuani {
  const MasaPuani(this.puan, this.gerekceler);

  final int puan;

  /// Gösterilecek gerekçeler, güçlüden zayıfa; en çok üç.
  final List<String> gerekceler;

  static MasaPuani? oku(Map<String, dynamic>? satir) {
    if (satir == null || satir['puan'] == null) return null;
    final b = Map<String, dynamic>.from(satir['bilesenler'] as Map? ?? const {});
    double pay(String ad) => ((b[ad] as Map?)?['pay'] as num?)?.toDouble() ?? 0;
    Map bilesen(String ad) => (b[ad] as Map?) ?? const {};

    // (gerekçe, güç). Güç = payın tavana oranı; yalnız AYIRT EDEN durumlar
    // yazılır: her habere verilen taban paylar ("yeni olay", tek kaynak)
    // kartta gürültü olur.
    final aday = <(String, double)>[];

    final etki = pay('etki');
    aday.add((
      etki >= 20
          ? 'Etki yüksek'
          : etki >= 12
              ? 'Etki orta'
              : 'Etki düşük',
      etki / 25
    ));

    final kaynak = (bilesen('yayilma')['kaynak'] as num?)?.toInt() ?? 1;
    if (kaynak >= 2) aday.add(('Yayılma: $kaynak kaynak', pay('yayilma') / 20));

    if (pay('kaynak_gucu') >= 10) aday.add(('Birincil kaynak', 1));

    final k = bilesen('kapsam');
    final il = k['il'] as String?;
    if (il != null) {
      final n = (k['il_yayin'] as num?)?.toInt() ?? 0;
      final ad = ilAdi(il);
      if (n == 0) {
        aday.add(('Kapsam: $ad 7 gündür haber almadı', 1));
      } else if (n <= 2) {
        aday.add(('Kapsam: $ad 7 günde $n haber', 0.6));
      }
    } else if (pay('kapsam') >= 6) {
      aday.add(('Kapsam: konu bu hafta az işlendi', pay('kapsam') / 10));
    }

    if (pay('zamanlama') >= 10) aday.add(('Süreli başvuru', 1));
    if (bilesen('yenilik')['guncelleme'] == true) {
      aday.add(('Yayındaki olaya güncelleme', 0.4));
    }
    if (pay('yakinlik') < 6) aday.add(('Dünya haberi', 0.3));

    // Kararlı sıra: aynı güçte ilk eklenen önde.
    final sirali = [for (var i = 0; i < aday.length; i++) (i, aday[i])]
      ..sort((x, y) {
        final f = y.$2.$2.compareTo(x.$2.$2);
        return f != 0 ? f : x.$1.compareTo(y.$1);
      });
    return MasaPuani(
      (satir['puan'] as num).toInt(),
      [for (final s in sirali.take(3)) s.$2.$1],
    );
  }
}

String ilAdi(String slug) {
  for (final i in kIller) {
    if (i.slug == slug) return i.ad;
  }
  return slug;
}
