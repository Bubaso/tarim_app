// İL HARİTASI · il bölümünün haritası (ERTELİ paket, il_bolumu.dart ile).
//
// Anasayfanın il davet kartı (13 Aralık 2026). Kullanıcı eski kartı
// "banal, lise ödevi gibi" buldu: yeşil kutu, iğne ikonu, "İl seç" düğmesi.
// Kart artık ne seçtireceğini GÖSTERİYOR: iller, yayımlanmış haber sayısına
// göre koyulaşıyor; üzerine gelince adı ve sayısı, dokununca seçiliyor.
//
// Geometri mazot haritasının varlığı (`assets/harita/iller.json`, Apache-2.0,
// bkz. KAYNAK.md) ve sağlayıcısı: ikinci bir sınır dosyası yok. Varlık
// main.dart.js'e girmiyor.
//
// Haberi olmayan il SEÇİLEMİYOR (kullanıcı kararı, 11 Ara 2026: listede
// yalnız haberi olan iller var). Haritada yine çiziliyor — Türkiye eksik
// görünmesin — ama soluk ve dokunulamaz.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../yakit/data/mazot_sinirlar.dart';
import '../yakit/data/models/mazot_illeri.g.dart';
import '../yakit/providers/mazot_providers.dart';
import 'iller.dart';

/// İl adresinden plaka. Tek fark İstanbul: mazot iki yakayı ayırıyor
/// (istanbul-anadolu 34, istanbul-avrupa 934), il sayfası tek İstanbul.
int? ilPlakasi(String slug) =>
    slug == 'istanbul' ? 34 : kMazotIlSluga[slug]?.plaka;

final Map<int, Il> _plakadanIl = {
  for (final il in kIller)
    if (ilPlakasi(il.slug) != null) ilPlakasi(il.slug)!: il,
};

class IlHaritasi extends ConsumerStatefulWidget {
  const IlHaritasi({
    super.key,
    required this.sayilar,
    this.secili,
    this.onSec,
    this.etkilesimli = true,
  });

  /// il adresi → yayımlanmış haber sayısı (`il_ozeti`).
  final Map<String, int> sayilar;

  /// Vurgulanan il (seçilmiş hâlde küçük harita).
  final String? secili;

  final void Function(Il il)? onSec;

  /// Küçük harita yalnız gösteriyor: üzerine gelme ve dokunma kapalı.
  final bool etkilesimli;

  @override
  ConsumerState<IlHaritasi> createState() => _IlHaritasiState();
}

class _IlHaritasiState extends ConsumerState<IlHaritasi> {
  Map<int, Path>? _yollar;
  Size? _boyut;
  int? _ustte;
  Offset? _imlec;

  void _kur(MazotSinirlar s, Size boyut) {
    if (_boyut == boyut && _yollar != null) return;
    final kos = s.boylamCarpani;
    final olcek = boyut.width / s.enBirim;
    final ustBosluk = (boyut.height - s.boyBirim * olcek) / 2;
    Offset yerine(Offset n) => Offset(
          (n.dx - s.bati) * kos * olcek,
          (s.kuzey - n.dy) * olcek + ustBosluk,
        );
    final yollar = <int, Path>{};
    s.iller.forEach((plaka, parcalar) {
      final yol = Path()..fillType = PathFillType.evenOdd;
      for (final halkalar in parcalar) {
        for (final halka in halkalar) {
          if (halka.isEmpty) continue;
          final ilk = yerine(halka.first);
          yol.moveTo(ilk.dx, ilk.dy);
          for (final n in halka.skip(1)) {
            final p = yerine(n);
            yol.lineTo(p.dx, p.dy);
          }
          yol.close();
        }
      }
      yollar[plaka] = yol;
    });
    _yollar = yollar;
    _boyut = boyut;
  }

  int? _bul(Offset p) {
    final yollar = _yollar;
    if (yollar == null) return null;
    for (final e in yollar.entries) {
      if (e.value.contains(p)) return e.key;
    }
    return null;
  }

  int _sayi(int plaka) {
    final il = _plakadanIl[plaka];
    return il == null ? 0 : (widget.sayilar[il.slug] ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final sinir = ref.watch(mazotSinirlariProvider).valueOrNull;
    // Geometri gelene kadar yer tutucu: aynı oranda boş bir alan. Kart
    // zıplamasın diye oran sabit (Türkiye ~2,6:1).
    final oran = sinir?.oran ?? 2.6;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    return AspectRatio(
      aspectRatio: oran,
      child: sinir == null
          ? const SizedBox.expand()
          : LayoutBuilder(builder: (context, kisit) {
              final boyut = Size(kisit.maxWidth, kisit.maxHeight);
              _kur(sinir, boyut);
              final enCok = widget.sayilar.values.fold<int>(0, math.max);
              final secPlaka =
                  widget.secili == null ? null : ilPlakasi(widget.secili!);

              Widget cizim = CustomPaint(
                size: boyut,
                painter: _Cizer(
                  yollar: _yollar!,
                  sayi: _sayi,
                  enCok: enCok,
                  ustte: _ustte,
                  secili: secPlaka,
                  // Küçük harita yalnız "hangi il" sorusunu cevaplıyor:
                  // öteki iller sade, yoksa seçili il yeşillerin içinde
                  // kayboluyor (önizlemede görüldü).
                  sade: !widget.etkilesimli,
                ),
              );
              if (!widget.etkilesimli) return cizim;

              final ustteIl = _ustte == null ? null : _plakadanIl[_ustte!];
              final usttekiSayi = _ustte == null ? 0 : _sayi(_ustte!);
              return MouseRegion(
                cursor: usttekiSayi > 0
                    ? SystemMouseCursors.click
                    : MouseCursor.defer,
                onHover: (e) {
                  final p = _bul(e.localPosition);
                  if (p != _ustte || _imlec != e.localPosition) {
                    setState(() {
                      _ustte = p;
                      _imlec = e.localPosition;
                    });
                  }
                },
                onExit: (_) => setState(() => _ustte = null),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) {
                    final p = _bul(d.localPosition);
                    if (p == null || _sayi(p) == 0) return;
                    final il = _plakadanIl[p];
                    if (il != null) widget.onSec?.call(il);
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      cizim,
                      if (ustteIl != null && _imlec != null)
                        _Ipucu(
                          konum: _imlec!,
                          alan: boyut,
                          metin: usttekiSayi > 0
                              ? (isEn
                                  ? '${ustteIl.ad} · $usttekiSayi news'
                                  : '${ustteIl.ad} · $usttekiSayi haber')
                              : (isEn
                                  ? '${ustteIl.ad} · no news yet'
                                  : '${ustteIl.ad} · henüz haber yok'),
                        ),
                    ],
                  ),
                ),
              );
            }),
    );
  }
}

/// İmlecin üstünde duran küçük etiket. Kartın kenarına gelince içeri kayıyor.
class _Ipucu extends StatelessWidget {
  const _Ipucu({required this.konum, required this.alan, required this.metin});
  final Offset konum;
  final Size alan;
  final String metin;

  @override
  Widget build(BuildContext context) {
    const genislik = 190.0;
    final sol = (konum.dx - genislik / 2).clamp(0.0, alan.width - genislik);
    final ust = konum.dy - 40 < 0 ? konum.dy + 18 : konum.dy - 40;
    return Positioned(
      left: sol,
      top: ust,
      width: genislik,
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.earthText,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              metin,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Cizer extends CustomPainter {
  _Cizer({
    required this.yollar,
    required this.sayi,
    required this.enCok,
    required this.ustte,
    required this.secili,
    this.sade = false,
  });

  final bool sade;
  final Map<int, Path> yollar;
  final int Function(int plaka) sayi;
  final int enCok;
  final int? ustte;
  final int? secili;

  /// Haberi olmayan il: kağıt rengi, haritada var ama sessiz.
  static const _bos = Color(0xFFE8E4D8);
  static const _acik = Color(0xFFCFDDBF);
  static const _koyu = Color(0xFF2F4B2E);

  /// Logaritmik ölçek: bir ilde 40, çoğunda 1-3 haber varken doğrusal ölçek
  /// haritayı tek bir koyu ile soluk bir düzlüğe çevirirdi.
  Color _renk(int n) {
    if (n <= 0 || enCok <= 0) return _bos;
    final t = enCok == 1 ? 1.0 : math.log(n) / math.log(enCok);
    return Color.lerp(_acik, _koyu, t.clamp(0.0, 1.0))!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final dolgu = Paint()..style = PaintingStyle.fill;
    final kenar = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = Colors.white;
    for (final e in yollar.entries) {
      if (e.key == secili) continue;
      dolgu.color = sade ? _bos : _renk(sayi(e.key));
      canvas.drawPath(e.value, dolgu);
      canvas.drawPath(e.value, kenar);
    }
    // Seçili il en üstte, vurgu renginde.
    final s = secili == null ? null : yollar[secili];
    if (s != null) {
      dolgu.color = const Color(0xFFB8541E);
      canvas.drawPath(s, dolgu);
      canvas.drawPath(s, kenar..strokeWidth = 1.2);
    }
    final u = ustte == null ? null : yollar[ustte];
    if (u != null && ustte != secili) {
      canvas.drawPath(
        u,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.earthText,
      );
    }
  }

  @override
  bool shouldRepaint(_Cizer eski) =>
      eski.yollar != yollar ||
      eski.enCok != enCok ||
      eski.ustte != ustte ||
      eski.secili != secili ||
      eski.sade != sade;
}
