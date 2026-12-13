import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/features/dashboard/domain/masa_puani.dart';

Map<String, dynamic> _satir(int puan, Map<String, dynamic> b) => {'puan': puan, 'bilesenler': b};

Map<String, dynamic> _b({
  double etki = 15,
  int kaynak = 1,
  double kaynakGucu = 3,
  String? il,
  int ilYayin = 0,
  double kapsam = 2,
  double zamanlama = 0,
  bool guncelleme = false,
  double yakinlik = 15,
}) =>
    {
      'etki': {'pay': etki, 'tavan': 25},
      'yakinlik': {'pay': yakinlik, 'tavan': 15},
      'yayilma': {'pay': (kaynak - 1) / 4 * 20, 'tavan': 20, 'kaynak': kaynak},
      'kaynak_gucu': {'pay': kaynakGucu, 'tavan': 10},
      'yenilik': {'pay': guncelleme ? 4 : 10, 'tavan': 10, 'guncelleme': guncelleme},
      'kapsam': {'pay': kapsam, 'tavan': 10, 'il': il, 'il_yayin': ilYayin},
      'zamanlama': {'pay': zamanlama, 'tavan': 10},
    };

void main() {
  test('puan yoksa null', () {
    expect(MasaPuani.oku(null), isNull);
    expect(MasaPuani.oku({'puan': null}), isNull);
  });

  test('il kapsamı il adıyla, en güçlü üç gerekçe', () {
    final p = MasaPuani.oku(_satir(75,
        _b(etki: 20.8, kaynak: 5, il: 'mus', ilYayin: 0, kapsam: 10, kaynakGucu: 10)))!;
    expect(p.puan, 75);
    expect(p.gerekceler, ['Yayılma: 5 kaynak', 'Birincil kaynak', 'Kapsam: Muş 7 gündür haber almadı']);
  });

  test('taban paylar gerekçe olmaz', () {
    final p = MasaPuani.oku(_satir(40, _b()))!;
    expect(p.gerekceler, ['Etki orta']);
  });

  test('süreli başvuru, güncelleme ve dünya haberi yazılır', () {
    final p = MasaPuani.oku(
        _satir(50, _b(etki: 8, zamanlama: 10, guncelleme: true, yakinlik: 4.5)))!;
    expect(p.gerekceler, ['Süreli başvuru', 'Yayındaki olaya güncelleme', 'Etki düşük']);
  });

  test('il adı bilinmiyorsa kısaltma kalır', () {
    expect(ilAdi('mus'), 'Muş');
    expect(ilAdi('yok'), 'yok');
  });
}
