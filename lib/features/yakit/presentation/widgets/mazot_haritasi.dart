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

/// Bir ilin haritadaki yazısı.
///
/// İKİ RENKTE ÖNCEDEN HAZIR. Yazının rengi ilin dolgusuna göre seçiliyor
/// (koyu dolguda beyaz, açıkta koyu) ama dolgu fiyata bağlı ve fare
/// gezindikçe yeniden çiziliyor. Her çizimde 81 yazıyı yeniden ölçmek
/// takılmaya yol açıyordu; ikisi bir kez hazırlanıp çizimde yalnızca
/// seçiliyor.
class _Etiket {
  const _Etiket(this.nokta, this.acikZemin, this.koyuZemin);
  final Offset nokta;
  final TextPainter acikZemin;
  final TextPainter koyuZemin;
}

class _MazotHaritasiState extends ConsumerState<MazotHaritasi> {
  Map<int, Path>? _yollar;
  Map<int, Offset>? _merkezler;
  Map<int, _Etiket>? _etiketler;
  Size? _yolBoyutu;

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
    _etiketler = _etiketleriKur(yollar, merkezler);
  }

  /// İl yazılarını hazırlar: ÖNCE AD, sığmazsa PLAKA, o da sığmazsa yazı yok.
  ///
  /// Sığma ölçüsü ilin kendi sınır kutusu: yazı kutunun içine 4 piksel payla
  /// giriyorsa yazılıyor. Böylece masaüstünde "Konya", "Sivas", "Van" adıyla
  /// çıkıyor; "Afyonkarahisar" gibi uzun adlar ve telefondaki dar kutular
  /// plakaya düşüyor. Sabit bir kırılım noktası yok — ölçü yazının kendisi.
  Map<int, _Etiket> _etiketleriKur(
      Map<int, Path> yollar, Map<int, Offset> merkezler) {
    const enKucukPunto = 7.0;
    final punto = (_yolBoyutu!.width / 110).clamp(enKucukPunto, 11.0);

    TextPainter boya(String metin, Color renk) => TextPainter(
          text: TextSpan(
            text: metin,
            style: TextStyle(
              fontSize: punto,
              fontWeight: FontWeight.w600,
              color: renk,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

    /// Yazı ilin sınır kutusuna sığıyor mu.
    ///
    /// Dört köşenin de poligon İÇİNDE olmasını aramak denendi ve fazla
    /// sert çıktı: 900 pikselde sığan ad 81'den 40'a düşüyor, 17 il yazısız
    /// kalıyordu. Kutu ölçüsü 81'in 81'ini sığdırıyor. Gözle görülen tek
    /// taşma "İstanbul (Anadolu)" idi; onu adın kendisi çözdü.
    bool sigar(TextPainter o, Rect kutu) =>
        o.width <= kutu.width - 4 && o.height <= kutu.height - 2;

    // Çapalar ve kutular bir kez hesaplanıyor.
    final capa = <int, Offset>{};
    yollar.forEach((plaka, yol) {
      final kutu = yol.getBounds();
      // Yazının yeri: sınır kutusunun ortası — ama o nokta ilin DIŞINA
      // düşüyorsa (Hatay, Muğla gibi girintili iller) köşe noktalarının
      // ortalamasına geri dönülüyor.
      var nokta = kutu.center;
      if (!yol.contains(nokta)) {
        final yedek = merkezler[plaka];
        if (yedek == null || !yol.contains(yedek)) return;
        nokta = yedek;
      }
      capa[plaka] = nokta;
    });

    // AD MI PLAKA MI — HARİTANIN TAMAMI İÇİN TEK KARAR.
    //
    // Ölçüldü: harita 900 piksel genişken 81 adın 81'i sığıyor, 700'de 75'i,
    // 343'te (telefon) yalnız 39'u. Telefonda yarısı ad yarısı rakam bir
    // harita, kararsız görünüyor — hangi ilin neden rakam olduğu okura
    // anlamsız. Bu yüzden eşik: adların %70'i sığmıyorsa harita TAMAMEN
    // plakaya geçiyor. Masaüstünde adlar, telefonda numaralar; arada kalan
    // birkaç küçük il (Yalova, Kırıkkale) plakaya düşüyor.
    /// Haritadaki ad. İstanbul veritabanında iki yaka ama haritada TEK il;
    /// orada "İstanbul (Anadolu)" yazmak yanlış olurdu.
    String haritaAdi(int plaka) =>
        plaka == 34 ? 'İstanbul' : (kMazotIlPlakaya[plaka]?.ad ?? '');

    var sigan = 0;
    for (final g in capa.entries) {
      if (sigar(
          boya(haritaAdi(g.key), Colors.white), yollar[g.key]!.getBounds())) {
        sigan++;
      }
    }
    final adlarKullanilsin = capa.isNotEmpty && sigan / capa.length >= 0.70;

    final out = <int, _Etiket>{};
    for (final g in capa.entries) {
      final plaka = g.key;
      final yol = yollar[plaka]!;
      // Plaka İKİ HANELİ yazılıyor: Türkiye'de kural bu — 06 Ankara,
      // 34 İstanbul. Tek hane "6" yazmak plaka gibi okunmuyor.
      final kod = plaka.toString().padLeft(2, '0');
      final adaylar = adlarKullanilsin ? [haritaAdi(plaka), kod] : [kod];
      for (final aday in adaylar) {
        if (aday.isEmpty) continue;
        final o = boya(aday, Colors.white);
        if (sigar(o, yol.getBounds())) {
          out[plaka] = _Etiket(g.value, boya(aday, const Color(0xFF3B1A12)), o);
          break;
        }
      }
    }
    return out;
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

    // ÖLÇEK HARİTADA ÇİZİLEN RAKAMLARDAN. Önce ham satırlardan alınıyordu
    // ve uçtaki değer (91,22 İstanbul Anadolu) hiçbir ilin rengine denk
    // gelmiyordu: İstanbul haritada iki yakanın ortalamasıyla (91,28)
    // boyanıyor, nokta da ölçeğin ucuna hiç ulaşamıyordu.
    final ham = fiyat.values.toList()..sort();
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
            // Fare-üstü vurgusu KALDIRILDI: il adları artık haritanın
            // üstünde yazıyor, üstüne gelince çerçevelemenin söyleyeceği
            // yeni bir şey kalmadı. Telefonda zaten fare yok.
            return GestureDetector(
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
                    etiketler: _etiketler ?? const {},
                    fiyat: fiyat,
                    enAz: enAz,
                    aralik: aralik,
                    renk: _renk,
                    zemin: tema.scaffoldBackgroundColor,
                    bosRenk: widget.isDark
                        ? const Color(0xFF2A2A26)
                        : const Color(0xFFEDE7DA),
                    secili: widget.seciliPlaka == 934 ? 34 : widget.seciliPlaka,
                    vurgu:
                        widget.isDark ? Colors.white : const Color(0xFF253B24),
                  ),
                ),
              ),
            );
          }),
        ),
        SizedBox(height: MediaQuery.of(context).size.width < 420 ? 10 : 14),
        _efsane(tema, enAz, enCok, fiyat),
        // Fare-üstü yazısı KALDIRILDI: adlar artık haritanın üstünde
        // duruyor, altta ikinci kez yazmak gereksizdi. Telefonda zaten
        // fare yok. Üzerine gelince ilin çerçevelenmesi duruyor.
      ],
    );
  }

  /// Efsane iki UÇTA GERÇEK RAKAM yazıyor: ölçek dar bir aralığa geriliyor
  /// (iller arası fark ~3 TL), renk tek başına "ne kadar pahalı" sorusunu
  /// yanıtlamıyor.
  ///
  /// BİR İL SEÇİLİYSE ÖLÇEKTE NOKTA OLARAK İŞARETLENİYOR, adı da altında.
  /// Rengin hangi tona denk geldiğini gözle kestirmek zor; nokta "bu il
  /// ucuz tarafta mı pahalı tarafta mı" sorusunu tek bakışta yanıtlıyor.
  Widget _efsane(
      ThemeData tema, double enAz, double enCok, Map<int, double> fiyat) {
    String yaz(double n) => '${n.toStringAsFixed(2).replaceAll('.', ',')} TL/L';
    final stil = tema.textTheme.labelSmall?.copyWith(color: tema.hintColor);

    final secili = widget.seciliPlaka == 934 ? 34 : widget.seciliPlaka;
    final seciliFiyat = secili == null ? null : fiyat[secili];
    final aralik = enCok - enAz;
    final oran = (seciliFiyat == null || aralik <= 0)
        ? null
        : ((seciliFiyat - enAz) / aralik).clamp(0.0, 1.0);
    final seciliAd = secili == null
        ? ''
        : (secili == 34 ? 'İstanbul' : (kMazotIlPlakaya[secili]?.ad ?? ''));
    final murekkep = widget.isDark ? Colors.white : const Color(0xFF253B24);

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Text(yaz(enAz), style: stil)),
      const SizedBox(width: 8),
      Expanded(
        child: LayoutBuilder(builder: (context, kis) {
          final en = kis.maxWidth;
          return Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: 10,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 1,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: LinearGradient(colors: [_renk(0), _renk(1)]),
                    ),
                  ),
                ),
                if (oran != null)
                  Positioned(
                    left: (oran * en - 5).clamp(0.0, en - 10),
                    top: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _renk(oran),
                        border: Border.all(color: murekkep, width: 1.6),
                      ),
                    ),
                  ),
              ]),
            ),
            if (oran != null && seciliAd.isNotEmpty) ...[
              const SizedBox(height: 3),
              SizedBox(
                height: 28,
                child: Stack(clipBehavior: Clip.none, children: [
                  // Ad noktanın altında ama ekranın dışına taşmıyor:
                  // uçlardaki illerde (İstanbul, Hakkâri) hizalama kayıyor.
                  //
                  // ADIN ALTINDA FİYATI DA VAR: nokta "ucuz tarafta mı"
                  // sorusunu yanıtlıyor, ama "ne kadar" sorusunun karşılığı
                  // yalnız uçlarda yazıyordu ve okur aradaki ilin rakamını
                  // gözle kestiremiyordu.
                  Positioned(
                    left: (oran * en - 44).clamp(0.0, (en - 88).clamp(0.0, en)),
                    width: 88,
                    child: Column(children: [
                      Text(
                        seciliAd,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.labelSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        yaz(seciliFiyat!),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: tema.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: murekkep,
                            fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ]),
                  ),
                ]),
              ),
            ],
          ]);
        }),
      ),
      const SizedBox(width: 8),
      Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Text(yaz(enCok), style: stil)),
    ]);
  }
}

class _Cizer extends CustomPainter {
  _Cizer({
    required this.yollar,
    required this.etiketler,
    required this.fiyat,
    required this.enAz,
    required this.aralik,
    required this.renk,
    required this.zemin,
    required this.bosRenk,
    required this.vurgu,
    this.secili,
  });

  final Map<int, Path> yollar;
  final Map<int, _Etiket> etiketler;
  final Map<int, double> fiyat;
  final double enAz, aralik;
  final Color Function(double) renk;
  final Color zemin, bosRenk, vurgu;
  final int? secili;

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
      dolgu.color =
          f == null ? bosRenk : renk(aralik == 0 ? 0.5 : (f - enAz) / aralik);
      canvas.drawPath(g.value, dolgu);
      canvas.drawPath(g.value, cizgi);
    }

    // Yazılar dolguların ÜSTÜNE, çerçevelerin ALTINA: seçili ilin kalın
    // çerçevesi yazıyı kesmesin.
    for (final g in etiketler.entries) {
      final f = fiyat[g.key];
      final t = f == null ? 0.0 : (aralik == 0 ? 0.5 : (f - enAz) / aralik);
      // Koyu dolguda beyaz, açıkta koyu. Eşik ölçeğin ortası.
      final yazi = f == null
          ? g.value.acikZemin
          : (t > 0.5 ? g.value.koyuZemin : g.value.acikZemin);
      yazi.paint(
        canvas,
        g.value.nokta - Offset(yazi.width / 2, yazi.height / 2),
      );
    }

    for (final plaka in [secili]) {
      if (plaka == null) continue;
      final y = yollar[plaka];
      if (y == null) continue;
      canvas.drawPath(
        y,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = vurgu,
      );
    }
  }

  @override
  bool shouldRepaint(_Cizer eski) =>
      eski.yollar != yollar ||
      eski.etiketler != etiketler ||
      eski.fiyat != fiyat ||
      eski.secili != secili ||
      eski.zemin != zemin;
}
