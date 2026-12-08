// Olay masası (haber hattı Faz 1): hattın ölçüleri editöre okunur yazılır.
// Hat sayıları [birim, değer] olarak yazıyor (src/utils/varlik.py); kart
// "1,3 trilyon lira" demeli, "1300000000000.0 lira" değil.
import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/features/dashboard/presentation/widgets/olay_masasi.dart';

void main() {
  test('ölçek sözcükleri ve Türkçe ondalık', () {
    expect(olcuMetni(['lira', 1.3e12]), '1,3 trilyon lira');
    expect(olcuMetni(['lira', 485e6]), '485 milyon lira');
    expect(olcuMetni(['dolar', 1.2e6]), '1,2 milyon dolar');
    expect(olcuMetni(['ton', 1500]), '1.500 ton');
    expect(olcuMetni(['%', 32.36]), '%32,36');
  });

  test('bilinmeyen birimde yalnız sayı', () {
    expect(olcuMetni(['perso', 406]), '406');
    expect(olcuMetni(['urun', 93]), '93 ürün');
  });
}
