import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../yakit/data/mazot_sinirlar.dart';
import '../../yakit/providers/mazot_providers.dart' show mazotSinirlariProvider;
import '../data/yz_atlas.g.dart';
import 'yz_yollar.dart';
import 'yz_tasarim.dart';

/// Türkiye Dijital Tarım Atlası'nın haritası — GERÇEK İL SINIRLARI
/// (kullanıcı, 10 Aralık 2026: "atlasın ne olduğu belli olmuyor; mazot
/// fiyatındaki gibi gerçek Türkiye haritası olsun, renk paleti aynı").
///
/// Sınırlar /mazot'un kullandığı varlıktan (`assets/harita/iller.json`,
/// alpers/Turkey-Maps-GeoJSON, Apache-2.0; bkz. `mazot_sinirlar.dart`):
/// `main.dart.js`'e girmiyor, yalnız haritayı açan okur indiriyor. İzdüşüm,
/// yazı yerleşimi ve dokunma kuralı mazot haritasıyla aynı: önce poligonun
/// içi, değilse en yakın ilin merkezi (telefonda küçük iller dokunulabilsin).
///
/// Renk atlasın yeşil ölçeği ([renk]); kayıtsız il soluk. Seçili ilin
/// çevresi mürekkeple. Masaüstünde üzerine gelinen il çerçeveleniyor ve
/// haritanın altında adı ve kayıt sayısı yazıyor.
class YzAtlasHaritasi extends ConsumerStatefulWidget {
  const YzAtlasHaritasi({
    super.key,
    required this.sayilar,
    required this.renk,
    required this.yogunluk,
    required this.telefon,
    this.secili,
    this.onSec,
    this.yedek,
  });

  /// plaka → kayıt sayısı (yalnız kaydı olan iller).
  final Map<int, int> sayilar;
  final Color Function(int n) renk;
  final double Function(int n) yogunluk;
  final bool telefon;
  final int? secili;
  final ValueChanged<int>? onSec;

  /// Sınır varlığı açılamazsa gösterilecek olan (eski ızgara).
  final Widget? yedek;

  @override
  ConsumerState<YzAtlasHaritasi> createState() => _YzAtlasHaritasiState();
}

class _Etiket {
  const _Etiket(this.nokta, this.acik, this.koyu);
  final Offset nokta;
  final TextPainter acik;
  final TextPainter koyu;
}

class _YzAtlasHaritasiState extends ConsumerState<YzAtlasHaritasi> {
  Map<int, Path>? _yollar;
  Map<int, Offset>? _merkezler;
  Map<int, _Etiket>? _etiketler;

  /// Her ilin içindeki nokta (yazının yeri; yoksa köşelerin ortalaması):
  /// erişilebilirlik düğümü ve dokunma hedefi oraya konuyor.
  Map<int, Offset> _capalar = const {};
  Size? _boyut;
  int? _uzerinde;

  static final Map<int, String> _ad = {for (final il in kYzAtlasIller) il.plaka: il.ad};

  void _kur(MazotSinirlar s, Size boyut) {
    if (_boyut == boyut && _yollar != null) return;
    final kos = s.boylamCarpani;
    final olcek = boyut.width / s.enBirim;
    final ust = (boyut.height - s.boyBirim * olcek) / 2;
    Offset yerine(Offset n) => Offset((n.dx - s.bati) * kos * olcek, (s.kuzey - n.dy) * olcek + ust);
    final yollar = <int, Path>{};
    final merkezler = <int, Offset>{};
    s.iller.forEach((plaka, parcalar) {
      final yol = Path();
      var x = 0.0, y = 0.0, say = 0;
      for (final halkalar in parcalar) {
        for (var i = 0; i < halkalar.length; i++) {
          final halka = halkalar[i];
          if (halka.isEmpty) continue;
          final ilk = yerine(halka.first);
          yol.moveTo(ilk.dx, ilk.dy);
          for (final n in halka.skip(1)) {
            final p = yerine(n);
            yol.lineTo(p.dx, p.dy);
            if (i == 0) {
              x += p.dx;
              y += p.dy;
              say++;
            }
          }
          yol.close();
        }
      }
      yol.fillType = PathFillType.evenOdd;
      yollar[plaka] = yol;
      if (say > 0) merkezler[plaka] = Offset(x / say, y / say);
    });
    _yollar = yollar;
    _merkezler = merkezler;
    _boyut = boyut;
    _etiketler = _etiketleriKur(yollar, merkezler, boyut);
    _capalar = {
      for (final g in yollar.entries)
        if (_icNokta(g.value, merkezler[g.key]) case final n?) g.key: n,
    };
  }

  Offset? _icNokta(Path yol, Offset? merkez) {
    final c = yol.getBounds().center;
    if (yol.contains(c)) return c;
    if (merkez != null && yol.contains(merkez)) return merkez;
    return merkez ?? c;
  }

  /// Önce ad, sığmazsa plaka; adların %70'i sığmıyorsa bütün harita plaka
  /// (mazot haritasındaki kural: yarısı ad yarısı rakam bir harita kararsız
  /// görünüyor).
  Map<int, _Etiket> _etiketleriKur(Map<int, Path> yollar, Map<int, Offset> merkezler, Size boyut) {
    final punto = (boyut.width / 110).clamp(7.0, 10.5);
    TextPainter boya(String m, Color c) => TextPainter(
          text:
              TextSpan(text: m, style: YzYazi.veri(boy: punto, renk: c, kalinlik: FontWeight.w600).copyWith(height: 1)),
          textDirection: TextDirection.ltr,
        )..layout();
    bool sigar(TextPainter o, Rect k) => o.width <= k.width - 4 && o.height <= k.height - 2;
    final capa = <int, Offset>{};
    yollar.forEach((plaka, yol) {
      var n = yol.getBounds().center;
      if (!yol.contains(n)) {
        final m = merkezler[plaka];
        if (m == null || !yol.contains(m)) return;
        n = m;
      }
      capa[plaka] = n;
    });
    var sigan = 0;
    for (final g in capa.entries) {
      if (sigar(boya(_ad[g.key] ?? '', Colors.white), yollar[g.key]!.getBounds())) sigan++;
    }
    final adlar = capa.isNotEmpty && sigan / capa.length >= 0.7;
    final out = <int, _Etiket>{};
    for (final g in capa.entries) {
      final kod = g.key.toString().padLeft(2, '0');
      for (final aday in adlar ? [_ad[g.key] ?? '', kod] : [kod]) {
        if (aday.isEmpty) continue;
        final o = boya(aday, Colors.white);
        if (sigar(o, yollar[g.key]!.getBounds())) {
          out[g.key] = _Etiket(g.value, boya(aday, kYzAtlasHaritaYazisi), o);
          break;
        }
      }
    }
    return out;
  }

  int? _bul(Offset nokta) {
    final y = _yollar;
    if (y == null) return null;
    for (final g in y.entries) {
      if (g.value.contains(nokta)) return g.key;
    }
    final m = _merkezler;
    if (m == null) return null;
    int? enYakin;
    var enKisa = double.infinity;
    for (final g in m.entries) {
      final d = (g.value - nokta).distanceSquared;
      if (d < enKisa) {
        enKisa = d;
        enYakin = g.key;
      }
    }
    return enKisa <= 40 * 40 ? enYakin : null;
  }

  @override
  Widget build(BuildContext context) {
    final en = yzIsEn(context);
    final sinir = ref.watch(mazotSinirlariProvider);
    return sinir.when(
      loading: () => const AspectRatio(aspectRatio: 2.37, child: SizedBox.shrink()),
      error: (_, __) => widget.yedek ?? const SizedBox.shrink(),
      data: (s) => LayoutBuilder(builder: (context, kis) {
        final boyut = Size(kis.maxWidth, kis.maxWidth / s.oran);
        _kur(s, boyut);
        final uzerinde = _uzerinde;
        final dokunur = widget.onSec;
        void dokun(Offset p) {
          final plaka = _bul(p);
          if (plaka != null && (widget.sayilar[plaka] ?? 0) > 0) dokunur?.call(plaka);
        }

        final n = uzerinde == null ? 0 : (widget.sayilar[uzerinde] ?? 0);
        String sayiMetni(int k) =>
            k == 0 ? (en ? 'no entries' : 'kayıt yok') : (en ? (k == 1 ? '1 entry' : '$k entries') : '$k kayıt');
        // İl başına küçük, görünmez bir düğüm: ekran okuyucu ilin adını ve
        // kayıt sayısını okuyor, dokunma (ve masaüstünde ipucu) oradan da
        // çalışıyor. Haritanın kendisine dokunuş poligondan buluyor.
        const hedef = 14.0;
        final dugumler = <Widget>[
          for (final g in _capalar.entries)
            Positioned(
              left: g.value.dx - hedef / 2,
              top: g.value.dy - hedef / 2,
              width: hedef,
              height: hedef,
              child: Builder(builder: (context) {
                final k = widget.sayilar[g.key] ?? 0;
                final etiket = '${_ad[g.key] ?? ''} · ${sayiMetni(k)}';
                Widget d = Semantics(
                  button: k > 0,
                  selected: widget.secili == g.key,
                  label: '${_ad[g.key] ?? ''}, ${sayiMetni(k)}',
                  onTap: k > 0 && dokunur != null ? () => dokunur(g.key) : null,
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: ValueKey('yz-atlas-hucre-${g.key}'),
                    behavior: HitTestBehavior.translucent,
                    onTap: k > 0 && dokunur != null ? () => dokunur(g.key) : null,
                    child: const SizedBox.expand(),
                  ),
                );
                if (!widget.telefon) {
                  d = Tooltip(message: etiket, waitDuration: const Duration(milliseconds: 250), child: d);
                }
                return d;
              }),
            ),
        ];
        return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Semantics(
            container: true,
            label: en ? 'Map of Türkiye’s provinces' : 'Türkiye illeri haritası',
            child: MouseRegion(
              cursor: uzerinde != null && (widget.sayilar[uzerinde] ?? 0) > 0
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onHover: widget.telefon
                  ? null
                  : (e) {
                      final p = _bul(e.localPosition);
                      if (p != _uzerinde) setState(() => _uzerinde = p);
                    },
              onExit: widget.telefon ? null : (_) => setState(() => _uzerinde = null),
              child: GestureDetector(
                key: const ValueKey('yz-atlas-harita'),
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => dokun(d.localPosition),
                child: SizedBox(
                  width: boyut.width,
                  height: boyut.height,
                  child: Stack(children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _Cizer(
                          yollar: _yollar!,
                          etiketler: _etiketler ?? const {},
                          sayilar: widget.sayilar,
                          renk: widget.renk,
                          yogunluk: widget.yogunluk,
                          secili: widget.secili,
                          uzerinde: uzerinde,
                        ),
                      ),
                    ),
                    ...dugumler,
                  ]),
                ),
              ),
            ),
          ),
          if (!widget.telefon)
            SizedBox(
              height: 26,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: uzerinde == null
                    ? null
                    : Text(
                        '${_ad[uzerinde] ?? ''} · ${sayiMetni(n)}',
                        style: YzYazi.veri(boy: 13, renk: YzRenk.murekkep, kalinlik: FontWeight.w600),
                      ),
              ),
            ),
        ]);
      }),
    );
  }
}

/// Açık dolgudaki il yazısının rengi: koyu yaprak.
const Color kYzAtlasHaritaYazisi = Color(0xFF2F5F2B);

class _Cizer extends CustomPainter {
  _Cizer({
    required this.yollar,
    required this.etiketler,
    required this.sayilar,
    required this.renk,
    required this.yogunluk,
    this.secili,
    this.uzerinde,
  });

  final Map<int, Path> yollar;
  final Map<int, _Etiket> etiketler;
  final Map<int, int> sayilar;
  final Color Function(int) renk;
  final double Function(int) yogunluk;
  final int? secili;
  final int? uzerinde;

  @override
  void paint(Canvas canvas, Size size) {
    // Sınır çizgisi zeminin renginde: iller arası ayrım boşluk gibi okunuyor.
    final cizgi = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width > 600 ? 0.9 : 0.6
      ..color = const Color(0xFFE7EDE3);
    final dolgu = Paint()..style = PaintingStyle.fill;
    for (final g in yollar.entries) {
      final n = sayilar[g.key] ?? 0;
      dolgu.color = n == 0 ? const Color(0xFFF7F8F5) : renk(n);
      canvas.drawPath(g.value, dolgu);
      canvas.drawPath(g.value, cizgi);
    }
    for (final g in etiketler.entries) {
      final n = sayilar[g.key] ?? 0;
      final yazi = n > 0 && yogunluk(n) > 0.55 ? g.value.koyu : g.value.acik;
      if (n == 0) {
        canvas.saveLayer(null, Paint()..color = const Color(0x8C000000));
        yazi.paint(canvas, g.value.nokta - Offset(yazi.width / 2, yazi.height / 2));
        canvas.restore();
      } else {
        yazi.paint(canvas, g.value.nokta - Offset(yazi.width / 2, yazi.height / 2));
      }
    }
    for (final (plaka, kalinlik) in [(uzerinde, 1.5), (secili, 2.4)]) {
      final y = plaka == null ? null : yollar[plaka];
      if (y == null) continue;
      canvas.drawPath(
          y,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = kalinlik
            ..color = YzRenk.murekkep);
    }
  }

  @override
  bool shouldRepaint(_Cizer e) =>
      e.yollar != yollar ||
      e.etiketler != etiketler ||
      e.sayilar != sayilar ||
      e.secili != secili ||
      e.uzerinde != uzerinde;
}
