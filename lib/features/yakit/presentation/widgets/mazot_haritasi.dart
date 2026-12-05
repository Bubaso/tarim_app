
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mazot_sinirlar.dart';
import '../../data/models/mazot_fiyati.dart';
import '../../data/models/mazot_illeri.g.dart';
import '../../providers/mazot_providers.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Mazot ısı haritası — gerçek il sınırları
// ──────────────────────────────────────────────────────────────────────────
//  GERÇEK SINIR, KARE IZGARA DEĞİL (5 Aralık 2026). Önceki sürüm 17×7'lik
//  bir karo haritaydı; okunuyordu ama harita gibi durmuyordu.
//
//  TAVAN SORUNU VARLIKLA ÇÖZÜLDÜ. Sınır verisi 96 KB ve dağıtımın JS tavanı
//  dar (pay ~25 KB). Geometri `assets/harita/iller.json` olarak duruyor,
//  `main.dart.js` içine GİRMİYOR; yalnız bu sayfayı açan okur indiriyor
//  (gzip ~28 KB). Pakete yalnız bu çizici giriyor.
//
//  İZDÜŞÜM: düz enlem/boylam, boylamı ortalama enlemin kosinüsüyle daraltarak.
//  39. paralelde bir boylam derecesi bir enlem derecesinden ~%22 kısa;
//  düzeltmesiz çizim ülkeyi yatay eziyor. Ülke ölçeğinde Mercator'a gerek
//  yok, fark gözle görünmüyor.
//
//  RENK TEK HUE, AÇIKTAN KOYUYA: en ucuz en açık, en pahalı en koyu kırmızı.
//  İki uçlu bir ölçek (yeşil–kırmızı) "iyi/kötü" diye okunurdu; oysa pahalı
//  olan her il için aynı şey.
//
//  ÖLÇEK HAM LİSTEDEN. İstanbul'un iki yakası haritada tek il olduğu için
//  ortalanıyor; ölçeği o ortalamadan çıkarmak efsanenin ucunu sayfanın
//  başlığından ayırıyordu (efsane 91,28 derken başlık 91,22 diyordu).
//
//  FİYATI GELMEYEN İL BOŞ, uydurma renge boyanmıyor.
//
//  DOKUNMA: önce poligonun içinde mi diye bakılıyor; değilse EN YAKIN ilin
//  merkezine düşülüyor. Telefonda İstanbul ya da Yalova birkaç piksel;
//  tam isabet beklemek o illeri dokunulamaz yapardı. Listenin arama kutusu
//  da bu yüzden duruyor.
// ══════════════════════════════════════════════════════════════════════════

class MazotHaritasi extends ConsumerStatefulWidget {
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

  @override
  ConsumerState<MazotHaritasi> createState() => _MazotHaritasiState();
}

class _MazotHaritasiState extends ConsumerState<MazotHaritasi> {
  Map<int, Path>? _yollar;
  Map<int, Offset>? _merkezler;
  Size? _yolBoyutu;
  int? _uzerinde;

  /// İstanbul ızgarada değil veritabanında iki satır: iki yaka ayrı
  /// fiyatlanıyor, haritada tek il. Ortalama alınıyor.
  Map<int, double> _plakayaFiyat() {
    final out = <int, double>{};
    final istanbul = <double>[];
    for (final f in widget.fiyatlar) {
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
    final acik =
        widget.isDark ? const Color(0xFF4A251D) : const Color(0xFFFBEDE8);
    final koyu =
        widget.isDark ? const Color(0xFFE2614A) : const Color(0xFF7E2D1C);
    return Color.lerp(acik, koyu, t.clamp(0.0, 1.0))!;
  }

  void _yollariKur(MazotSinirlar s, Size boyut) {
    if (_yolBoyutu == boyut && _yollar != null) return;
    final kos = s.boylamCarpani;
    final olcek = (boyut.width / s.enBirim).clamp(0.0, double.infinity);
    final yk = s.boyBirim * olcek;
    final ustBosluk = (boyut.height - yk) / 2;

    Offset yerine(Offset n) => Offset(
          (n.dx - s.bati) * kos * olcek,
          (s.kuzey - n.dy) * olcek + ustBosluk,
        );

    final yollar = <int, Path>{};
    final merkezler = <int, Offset>{};
    s.iller.forEach((plaka, parcalar) {
      final yol = Path();
      var toplamX = 0.0, toplamY = 0.0, say = 0;
      for (final halkalar in parcalar) {
        for (var i = 0; i < halkalar.length; i++) {
          final halka = halkalar[i];
          if (halka.isEmpty) continue;
          final ilk = yerine(halka.first);
          yol.moveTo(ilk.dx, ilk.dy);
          for (final n in halka.skip(1)) {
            final p = yerine(n);
            yol.lineTo(p.dx, p.dy);
            // Merkez yalnız DIŞ halkadan: iç boşluklar (enklav) merkezi
            // kaydırırdı.
            if (i == 0) {
              toplamX += p.dx;
              toplamY += p.dy;
              say++;
            }
          }
          yol.close();
        }
      }
      yol.fillType = PathFillType.evenOdd;
      yollar[plaka] = yol;
      if (say > 0) merkezler[plaka] = Offset(toplamX / say, toplamY / say);
    });
    _yollar = yollar;
    _merkezler = merkezler;
    _yolBoyutu = boyut;
  }

  int? _plakaBul(Offset nokta) {
    final y = _yollar;
    if (y == null) return null;
    for (final g in y.entries) {
      if (g.value.contains(nokta)) return g.key;
    }
    // Poligonun dışına düştüyse en yakın ilin merkezine. Telefonda küçük
    // iller aksi hâlde dokunulamaz kalıyor.
    final m = _merkezler;
    if (m == null || m.isEmpty) return null;
    int? enYakin;
    var enKisa = double.infinity;
    for (final g in m.entries) {
      final d = (g.value - nokta).distanceSquared;
      if (d < enKisa) {
        enKisa = d;
        enYakin = g.key;
      }
    }
    // Çok uzaksa (haritanın dışı) seçim yapılmıyor.
    return enKisa <= 60 * 60 ? enYakin : null;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final sinirAsync = ref.watch(mazotSinirlariProvider);
    final fiyat = _plakayaFiyat();
    if (fiyat.isEmpty) return const SizedBox.shrink();

    final ham = widget.fiyatlar.map((f) => f.fiyat).toList()..sort();
    final enAz = ham.first;
    final enCok = ham.last;
    final aralik = enCok - enAz;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        sinirAsync.when(
          loading: () => AspectRatio(
            aspectRatio: 2.37,
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: tema.hintColor,
                ),
              ),
            ),
          ),
          // Harita açılamazsa sayfa çökmüyor: altındaki liste zaten aynı
          // bilgiyi taşıyor.
          error: (_, __) => const SizedBox.shrink(),
          data: (s) => LayoutBuilder(builder: (context, kis) {
            final en = kis.maxWidth;
            final boy = en / s.oran;
            final boyut = Size(en, boy);
            _yollariKur(s, boyut);
            return MouseRegion(
              onHover: (o) {
                final p = _plakaBul(o.localPosition);
                if (p != _uzerinde) setState(() => _uzerinde = p);
              },
              onExit: (_) => setState(() => _uzerinde = null),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) {
                  final p = _plakaBul(d.localPosition);
                  final il = p == null ? null : kMazotIlPlakaya[p];
                  if (il != null) widget.onSec(il);
                },
                child: SizedBox(
                  // Sınav bu anahtarla haritanın dikdörtgenini bulup
                  // içine dokunuyor; CustomPaint'i türle aramak Flutter'ın
                  // kendi iç çizimlerine denk geliyordu.
                  key: const ValueKey('mazot-harita'),
                  width: en,
                  height: boy,
                  child: CustomPaint(
                    painter: _Cizer(
                      yollar: _yollar!,
                      fiyat: fiyat,
                      enAz: enAz,
                      aralik: aralik,
                      renk: _renk,
                      zemin: tema.scaffoldBackgroundColor,
                      bosRenk: widget.isDark
                          ? const Color(0xFF2A2A26)
                          : const Color(0xFFEDE7DA),
                      secili: widget.seciliPlaka == 934
                          ? 34
                          : widget.seciliPlaka,
                      uzerinde: _uzerinde,
                      vurgu: widget.isDark
                          ? Colors.white
                          : const Color(0xFF253B24),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        SizedBox(height: MediaQuery.of(context).size.width < 420 ? 10 : 14),
        _efsane(tema, enAz, enCok),
        if (_uzerinde != null) ...[
          const SizedBox(height: 6),
          Text(
            '${kMazotIlPlakaya[_uzerinde]?.ad ?? ''} · '
            '${(fiyat[_uzerinde] ?? 0).toStringAsFixed(2).replaceAll('.', ',')} TL/L',
            style: tema.textTheme.bodySmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }

  /// Efsane iki UÇTA GERÇEK RAKAM yazıyor: ölçek dar bir aralığa geriliyor
  /// (iller arası fark ~3 TL), renk tek başına "ne kadar pahalı" sorusunu
  /// yanıtlamıyor.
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

class _Cizer extends CustomPainter {
  _Cizer({
    required this.yollar,
    required this.fiyat,
    required this.enAz,
    required this.aralik,
    required this.renk,
    required this.zemin,
    required this.bosRenk,
    required this.vurgu,
    this.secili,
    this.uzerinde,
  });

  final Map<int, Path> yollar;
  final Map<int, double> fiyat;
  final double enAz, aralik;
  final Color Function(double) renk;
  final Color zemin, bosRenk, vurgu;
  final int? secili, uzerinde;

  @override
  void paint(Canvas canvas, Size size) {
    // Sınır çizgisi SAYFANIN ZEMİN RENGİNDE: iller arasındaki ayrım ayrı bir
    // renk eklemeden, boşluk gibi okunuyor. Beyaz bir çizgi krem zeminde
    // fazladan bir öge olurdu.
    final cizgi = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width > 600 ? 0.9 : 0.6
      ..color = zemin;

    final dolgu = Paint()..style = PaintingStyle.fill;

    for (final g in yollar.entries) {
      final f = fiyat[g.key];
      dolgu.color = f == null
          ? bosRenk
          : renk(aralik == 0 ? 0.5 : (f - enAz) / aralik);
      canvas.drawPath(g.value, dolgu);
      canvas.drawPath(g.value, cizgi);
    }

    for (final plaka in [uzerinde, secili]) {
      if (plaka == null) continue;
      final y = yollar[plaka];
      if (y == null) continue;
      canvas.drawPath(
        y,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = plaka == secili ? 2.2 : 1.6
          ..color = vurgu,
      );
    }
  }

  @override
  bool shouldRepaint(_Cizer eski) =>
      eski.yollar != yollar ||
      eski.fiyat != fiyat ||
      eski.secili != secili ||
      eski.uzerinde != uzerinde ||
      eski.zemin != zemin;
}
