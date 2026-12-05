import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/mazot_fiyati.dart';
import '../../data/models/mazot_illeri.g.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Mazot ısı haritası — il il motorin fiyatı
// ──────────────────────────────────────────────────────────────────────────
//  KARE HARİTA, GERÇEK SINIR DEĞİL. İllerin gerçek poligonları ~100 KB'lık
//  yol verisi demek ve dağıtımın JS tavanı var. Izgara
//  (`kMazotIzgara`, 17×7) uygulamada zaten kurulu ve doğrulanmış: sütun
//  batıdan doğuya, satır kuzeyden güneye. Okur Türkiye'yi tanıyor —
//  Trakya solda, Hakkâri sağ altta.
//
//  RENK TEK HUE, AÇIKTAN KOYUYA. En ucuz il en açık, en pahalı en koyu
//  kırmızı. Tek renk ailesi kullanılıyor çünkü ölçülen şey TEK boyutlu;
//  iki uçlu (yeşil–kırmızı) bir ölçek burada "iyi/kötü" diye okunurdu,
//  oysa her il için pahalı olan aynı şey.
//
//  KOYU TEMADA YÖN KORUNUYOR, TON DEĞİŞİYOR. Koyu zeminde "koyu kırmızı"
//  görünmez olurdu; orada ölçek sönükten canlıya gidiyor. İkisinde de
//  kural aynı: RENK KOYULAŞTIKÇA/CANLANDIKÇA fiyat artıyor.
//
//  ARALIK DAR OLABİLİR. İller arası fark ölçüldü: 2,92 TL/L. Ölçek bu dar
//  aralığa GERİLİYOR, yani harita mutlak pahalılığı değil İLLER ARASI
//  SIRALAMAYI gösteriyor. Efsane bunu gizlemiyor: iki uçta gerçek rakam
//  yazıyor.
// ══════════════════════════════════════════════════════════════════════════

class MazotHaritasi extends StatelessWidget {
  const MazotHaritasi({
    super.key,
    required this.fiyatlar,
    required this.isDark,
    required this.onSec,
    this.seciliPlaka,
  });

  final List<MazotFiyati> fiyatlar;
  final bool isDark;
  final void Function(MazotIl il) onSec;
  final int? seciliPlaka;

  /// İstanbul ızgarada tek hücre ama iki yaka ayrı fiyatlanıyor; harita
  /// ikisinin ortalamasını gösteriyor, dokunulunca iki yakayı birden
  /// gösteren sayfaya gidiyor.
  Map<int, double> _plakayaFiyat() {
    final out = <int, double>{};
    final istanbul = <double>[];
    for (final f in fiyatlar) {
      if (f.ilKodu == 34 || f.ilKodu == 934) {
        istanbul.add(f.fiyat);
      } else {
        out[f.ilKodu] = f.fiyat;
      }
    }
    if (istanbul.isNotEmpty) {
      out[34] = istanbul.reduce((a, b) => a + b) / istanbul.length;
    }
    return out;
  }

  Color _renk(double t) {
    // t: 0 en ucuz, 1 en pahalı.
    final acik = isDark ? const Color(0xFF4A251D) : const Color(0xFFF7E4DE);
    final koyu = isDark ? const Color(0xFFE2614A) : const Color(0xFF7E2D1C);
    return Color.lerp(acik, koyu, t.clamp(0.0, 1.0))!;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final fiyat = _plakayaFiyat();
    if (fiyat.isEmpty) return const SizedBox.shrink();

    final degerler = fiyat.values.toList()..sort();
    final enAz = degerler.first;
    final enCok = degerler.last;
    final aralik = enCok - enAz;

    return LayoutBuilder(builder: (context, kis) {
      final bosluk = kis.maxWidth < 420 ? 1.5 : 3.0;
      final hucre = ((kis.maxWidth - (kMazotIzgaraSutun - 1) * bosluk) /
              kMazotIzgaraSutun)
          .floorToDouble();
      final etiketVar = hucre >= 34;
      final kose = BorderRadius.circular(hucre < 24 ? 2 : 4);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            label: 'Türkiye illeri mazot fiyatı haritası',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var r = 0; r < kMazotIzgaraSatir; r++) ...[
                  if (r > 0) SizedBox(height: bosluk),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var c = 0; c < kMazotIzgaraSutun; c++) ...[
                      if (c > 0) SizedBox(width: bosluk),
                      if (kMazotIzgara[(c, r)] case final il?)
                        _hucre(context, il, fiyat[il.plaka], hucre, kose,
                            aralik == 0 ? 0.5 : null, enAz, aralik, etiketVar)
                      else
                        SizedBox(width: hucre, height: hucre),
                    ],
                  ]),
                ],
              ],
            ),
          ),
          SizedBox(height: kis.maxWidth < 420 ? 10 : 14),
          _efsane(tema, enAz, enCok),
        ],
      );
    });
  }

  Widget _hucre(
    BuildContext context,
    MazotIl il,
    double? fiyat,
    double boy,
    BorderRadius kose,
    double? sabitT,
    double enAz,
    double aralik,
    bool etiketVar,
  ) {
    // Fiyatı gelmeyen il BOŞ çiziliyor, uydurma bir renge boyanmıyor.
    if (fiyat == null) {
      return SizedBox(
        width: boy,
        height: boy,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: kose,
            border: Border.all(
              color: isDark ? Colors.white24 : Colors.black12,
              width: 0.8,
            ),
          ),
        ),
      );
    }

    final t = sabitT ?? ((fiyat - enAz) / aralik);
    final secili = seciliPlaka == il.plaka ||
        (il.plaka == 34 && seciliPlaka == 934);
    // Koyu temada ölçek sönükten canlıya gidiyor; yazı her iki uçta da
    // okunur kalsın diye eşik ayrı.
    final yaziRengi = isDark
        ? Colors.white
        : (t > 0.5 ? Colors.white : const Color(0xFF3B1A12));

    Widget kutu = Container(
      width: boy,
      height: boy,
      decoration: BoxDecoration(color: _renk(t), borderRadius: kose),
      alignment: Alignment.center,
      child: etiketVar
          ? Text(
              il.plaka > 81 ? '' : '${il.plaka}',
              style: TextStyle(
                fontSize: math.min(11, boy * 0.3),
                fontWeight: FontWeight.w600,
                color: yaziRengi,
                height: 1,
              ),
            )
          : null,
    );

    if (secili) {
      kutu = Stack(children: [
        kutu,
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: kose,
                border: Border.all(
                  color: isDark ? Colors.white : const Color(0xFF253B24),
                  width: 2,
                ),
              ),
            ),
          ),
        ),
      ]);
    }

    final ipucu = '${il.plaka == 34 ? 'İstanbul' : il.ad} · '
        '${fiyat.toStringAsFixed(2).replaceAll('.', ',')} TL/L';

    return Tooltip(
      message: ipucu,
      waitDuration: const Duration(milliseconds: 300),
      child: Semantics(
        button: true,
        label: ipucu,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: kose,
            onTap: () => onSec(il),
            child: kutu,
          ),
        ),
      ),
    );
  }

  /// Efsane iki UÇTA GERÇEK RAKAM yazıyor: ölçek dar bir aralığa gerildiği
  /// için renk tek başına "ne kadar pahalı" sorusunu yanıtlamıyor.
  Widget _efsane(ThemeData tema, double enAz, double enCok) {
    String yaz(double n) => '${n.toStringAsFixed(2).replaceAll('.', ',')} TL/L';
    final stil = tema.textTheme.labelSmall?.copyWith(color: tema.hintColor);
    return Row(children: [
      Text(yaz(enAz), style: stil),
      const SizedBox(width: 8),
      Expanded(
        child: Container(
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: LinearGradient(colors: [_renk(0), _renk(1)]),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Text(yaz(enCok), style: stil),
    ]);
  }
}
