import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/turkce_metin.dart';
import '../data/yz_iskelet.g.dart';
import '../data/yz_karo_gorselleri.g.dart';
import '../data/yz_teknoloji.g.dart';
import 'yz_mobil.dart';
import 'yz_okuma.dart';
import 'yz_tasarim.dart';
import 'yz_yollar.dart';
import 'yz_parcalar.dart';

/// Merkez sayfanın başlık haritası: teknoloji çipleri, katmanlara göre
/// başlık karoları ve seçili teknolojinin özeti (yz_parcalar.dart'tan taşındı).

/// Teknoloji etiketi çipi. Seçiliyse çelik mavisiyle dolu.
class YzTeknolojiCipi extends StatelessWidget {
  const YzTeknolojiCipi(
      {super.key,
      required this.kod,
      this.secili = false,
      this.onTap,
      this.genisDokunma = false,
      this.uzerinde});
  final String kod;
  final bool secili;
  final VoidCallback? onTap;

  /// Masaüstünde fare çipin üstüne gelince / çıkınca (merkez sayfada seçimin
  /// önizlemesi, mizansen turu).
  final ValueChanged<bool>? uzerinde;

  /// Telefonda (merkez sayfa çip satırı): görünen çip aynı, dokunma alanı
  /// en az 44 piksel yüksek.
  final bool genisDokunma;

  @override
  Widget build(BuildContext context) {
    final ad = kYzTeknoloji[kod]?[yzIsEn(context) ? 'en' : 'tr'] ?? kod;
    if (_YzCipIzgarasiKapsami.icinde(context)) return _kart(ad);
    final cip = uzerinde == null
        ? _cip(ad)
        : MouseRegion(
            onEnter: (_) => uzerinde!(true),
            onExit: (_) => uzerinde!(false),
            child: _cip(ad),
          );
    if (!genisDokunma) return cip;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Align(widthFactor: 1, heightFactor: 1, child: cip),
      ),
    );
  }

  /// Telefondaki ızgarada (karar 63): hücreyi dolduran kart, ad ortada,
  /// gerekirse iki-üç satır; dokunma alanı en az 44 piksel.
  Widget _kart(String ad) {
    return Semantics(
      button: onTap != null,
      selected: secili,
      child: Material(
        color: secili ? YzRenk.makine : YzRenk.yuzey,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: secili ? YzRenk.makine : YzRenk.cizgi),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
            child: Text(
              ad,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.2,
                color: secili ? Colors.white : YzRenk.makine,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cip(String ad) {
    return Semantics(
      button: onTap != null,
      selected: secili,
      // Seçilebilen bir süzgeç gibi görünsün (mizansen turu): kod etiketi
      // değil, yuvarlak uçlu düğme.
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: secili ? YzRenk.makine : YzRenk.yuzey,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: secili ? YzRenk.makine : YzRenk.makine.withValues(alpha: 0.3)),
          ),
          child: Text(ad,
              style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: secili ? Colors.white : YzRenk.makine)),
        ),
      ),
    );
  }
}

class _YzCipIzgarasiKapsami extends InheritedWidget {
  const _YzCipIzgarasiKapsami({required super.child});

  static bool icinde(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_YzCipIzgarasiKapsami>() !=
      null;

  @override
  bool updateShouldNotify(_YzCipIzgarasiKapsami oldWidget) => false;
}

/// Telefonda teknoloji çipleri: satırda üç kart, yana kayma yok — dokuz
/// teknoloji üç satıra sığıyor (kullanıcı, 18 Kas 2026; karar 63). Aynı
/// satırdaki kartlar eşit boyda.
class YzCipIzgarasi extends StatelessWidget {
  const YzCipIzgarasi(
      {super.key, required this.cipler, this.sutun = 3, this.aralik = 6});
  final List<Widget> cipler;
  final int sutun;
  final double aralik;

  @override
  Widget build(BuildContext context) {
    final satirlar = <Widget>[];
    for (var i = 0; i < cipler.length; i += sutun) {
      final parca = cipler.sublist(i, math.min(i + sutun, cipler.length));
      satirlar.add(Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : aralik),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var j = 0; j < sutun; j++) ...[
              if (j > 0) SizedBox(width: aralik),
              Expanded(
                  child: j < parca.length ? parca[j] : const SizedBox.shrink()),
            ],
          ]),
        ),
      ));
    }
    return _YzCipIzgarasiKapsami(
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: satirlar),
    );
  }
}

/// ETKİLEŞİMLİ HARİTA (karar 11) — veri-tarla ızgarasının kendisi.
///
/// Her satır bir grup, her karo bir başlık. Teknoloji çip bandı ve "seç,
/// taşımayanlar sönsün" mantığı kaldırıldı (kullanıcı, 10 Aralık 2026):
/// başlıklar doğrudan Çerçeve'yle başlıyor; teknolojiler Eleştirel bakış'ın
/// altında kendi grubu, karo karo — her karo teknolojinin sayfasını açıyor.
/// Teknolojinin geçtiği yerler, teknoloji sayfasındaki başlık bağlantısıyla
/// (`?teknoloji=`) başlığın içinde işaretli.
///
///   · Her grubun düzeni kendi doğasını gösteriyor: Çerçeve büyük karolar,
///     Tarlanın takvimi oklarla bağlı bir sıra, Anlatı ve başvuru kısa
///     satırlar.
///   · Telefonda her grup yana kaydırılan bir sıra.
///   · Masaüstünde karoda başlığın iskeletteki özeti ([kYzKaroOzeti]).
class YzHarita extends StatefulWidget {
  const YzHarita({super.key});

  @override
  State<YzHarita> createState() => _YzHaritaState();
}

/// Masaüstünde karoda başlığın iskeletteki tek cümlelik özeti (mizansen
/// turu, 28 Kasım 2026; kullanıcı önizlemede karar verecek). Telefonda yok.
const bool kYzKaroOzeti = true;

/// Teknolojiler grubunun anahtarı (iskelette bir katman değil, merkez
/// sayfanın kendi grubu).
const String kYzTeknolojiGrubu = 'teknoloji';

/// Karoların bir gruptaki ortak kurucusu: görsel şeridin boyu verilir.
typedef _KaroKurucu = Widget Function({bool ozet, double? gorselBoyu});

class _YzHaritaState extends State<YzHarita> with SingleTickerProviderStateMixin {
  /// Sayfa açılırken karolar sırayla beliriyor (estetik turu, 9 Aralık 2026);
  /// hareket azaltmada hepsi baştan yerinde.
  late final AnimationController _belirme =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  bool _belirmeBasladi = false;

  /// Bütün karoların sayısı (başlıklar + teknolojiler): belirme sırası.
  static final int _toplam = kYzBasliklar.length + kYzTeknoloji.length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_belirmeBasladi) return;
    _belirmeBasladi = true;
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _belirme.value = 1;
    } else {
      _belirme.forward();
    }
  }

  @override
  void dispose() {
    _belirme.dispose();
    super.dispose();
  }

  /// Karonun belirişi: hafifçe yukarı kayarak görünür olur.
  Widget _beliris(int sira, Widget child) {
    final bas = sira / _toplam * 0.55;
    final egri = Interval(bas, math.min(1.0, bas + 0.45), curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: _belirme.drive(CurveTween(curve: egri)),
      child: SlideTransition(
        position: _belirme.drive(
            Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).chain(CurveTween(curve: egri))),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final en = yzIsEn(context);
    final katmanlar = <String, List<YzBaslik>>{};
    for (final b in kYzBasliklar) {
      katmanlar.putIfAbsent(b.katman, () => []).add(b);
    }
    final telefon = yzTelefon(context);
    final hareketli = !telefon && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);
    final sira = {for (final (i, b) in kYzBasliklar.indexed) b.no: i};

    Widget baslikGrubu(String katman, List<YzBaslik> basliklar, double genislik) {
      final bicim = switch (katman) {
        'cerceve' => YzKaroBicimi.buyuk,
        'elestiri' => YzKaroBicimi.elestiri,
        'basvuru' => YzKaroBicimi.kompakt,
        _ => YzKaroBicimi.olagan,
      };
      return _grupSatiri(
        ad: kYzKatmanlar[katman]?[en ? 'en' : 'tr'] ?? katman,
        sayi: basliklar.length,
        ton: yzGrupTonu(katman),
        bicim: bicim,
        sirali: katman == 'surec',
        genislik: genislik,
        telefon: telefon,
        en: en,
        karolar: [
          for (final b in basliklar)
            ({bool ozet = false, double? gorselBoyu}) => _beliris(
                  sira[b.no] ?? 0,
                  _YzKaroKalkisi(
                    etkin: hareketli,
                    child: YzBaslikKarosu(baslik: b, bicim: bicim, ozet: ozet, gorselBoyu: gorselBoyu),
                  ),
                ),
        ],
      );
    }

    Widget teknolojiGrubu(double genislik) => _grupSatiri(
          ad: en ? 'Technologies' : 'Teknolojiler',
          sayi: kYzTeknoloji.length,
          ton: yzGrupTonu(kYzTeknolojiGrubu),
          bicim: YzKaroBicimi.olagan,
          sirali: false,
          genislik: genislik,
          telefon: telefon,
          en: en,
          enCokSatir: 3,
          birim: en ? ('technology', 'technologies') : ('teknoloji', 'teknoloji'),
          anahtar: const ValueKey('yz-teknoloji-grubu'),
          karolar: [
            for (final (i, kod) in kYzTeknoloji.keys.indexed)
              ({bool ozet = false, double? gorselBoyu}) => _beliris(
                    kYzBasliklar.length + i,
                    _YzKaroKalkisi(
                      etkin: hareketli,
                      child: YzTeknolojiKarosu(kod: kod, ozet: ozet, gorselBoyu: gorselBoyu),
                    ),
                  ),
          ],
        );

    return LayoutBuilder(builder: (context, kis) {
      final satirlar = <Widget>[];
      for (final k in katmanlar.entries) {
        satirlar.add(baslikGrubu(k.key, k.value, kis.maxWidth));
        // Teknolojiler Eleştirel bakış'ın hemen altında (kullanıcı, 10 Aralık 2026).
        if (k.key == 'elestiri') satirlar.add(teknolojiGrubu(kis.maxWidth));
      }
      if (!katmanlar.containsKey('elestiri')) satirlar.add(teknolojiGrubu(kis.maxWidth));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in satirlar) Padding(padding: EdgeInsets.only(bottom: telefon ? 18 : 16), child: r),
        ],
      );
    });
  }

  /// Grup satırı. Geniş ekranda (≥ 760) grubun adı solda, karolar sağda;
  /// dar ekranda alt alta; telefonda grup yana kaydırılan bir sıra. Dikey
  /// bir Flex içinde Flexible KULLANILMAZ: kaydırılabilir alanın yüksekliği
  /// sınırsız, 360 pikselde test yakaladı.
  ///
  /// Estetik turu (kullanıcı, 9 Aralık 2026): karolar sırayı boydan boya
  /// dolduruyor (aynı satırdakiler eşit boyda), her karonun üstünde bir
  /// görsel şerit, grubun adı grubun tonunda.
  Widget _grupSatiri({
    required String ad,
    required int sayi,
    required YzGrupTonu ton,
    required YzKaroBicimi bicim,
    required bool sirali,
    required double genislik,
    required bool telefon,
    required bool en,
    required List<_KaroKurucu> karolar,
    int? enCokSatir,
    (String, String)? birim,
    Key? anahtar,
  }) {
    final etiket = _YzGrupEtiketi(
      ad: buyukHarf(ad, en),
      sayi: sayi,
      ton: ton,
      en: en,
      yanYana: telefon || genislik < 760,
      birim: birim,
    );

    Widget sonuc(Widget w) => anahtar == null ? w : KeyedSubtree(key: anahtar, child: w);

    if (telefon) {
      final Widget icerik;
      if (bicim == YzKaroBicimi.kompakt) {
        icerik = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, k) in karolar.indexed) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 6), child: k()),
        ]);
      } else {
        // Yana kaydırılan sıra: kartlar sayfanın kenarına kadar görünüyor
        // (kırpma yok), sağda bir sonraki kartın ucu kaydırılabildiğini
        // söylüyor.
        final buyuk = bicim == YzKaroBicimi.buyuk;
        final w = buyuk ? 196.0 : 156.0;
        icerik = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, k) in karolar.indexed) ...[
                if (i > 0) sirali ? const _SiraOku() : const SizedBox(width: 8),
                SizedBox(width: w, child: k(gorselBoyu: buyuk ? 80 : 64)),
              ],
            ]),
          ),
        );
      }
      return sonuc(Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [etiket, const SizedBox(height: 8), icerik],
      ));
    }

    final genis = genislik >= 760;
    final alan = genis ? genislik - 180 : genislik;
    final ozet = kYzKaroOzeti && bicim != YzKaroBicimi.kompakt;
    final Widget izgara;
    if (bicim == YzKaroBicimi.kompakt) {
      final w = genis ? ((alan - 16) / 3).floorToDouble() : alan;
      izgara = Wrap(spacing: 8, runSpacing: 6, children: [
        for (final k in karolar) SizedBox(width: w, child: k()),
      ]);
    } else {
      // Satırlar elle: aynı satırdaki karolar eşit boyda (özetle boyları
      // farklılaşıyor), takvimde karolar arasında ok. Satır en çok [enCok]
      // karo; karolar satırı dolduruyor. Takvimde ok satırın son karosundan
      // sonra da var (sıra alt satırda sürüyor), karolar bütün satırlarda
      // aynı genişlikte.
      final ara = sirali ? _SiraOku.genislik : 10.0;
      final enCok = genis ? (enCokSatir ?? (bicim == YzKaroBicimi.buyuk ? 3 : 4)) : 2;
      final satirlar = <Widget>[];
      for (var i = 0; i < karolar.length; i += enCok) {
        final parca = karolar.sublist(i, math.min(i + enCok, karolar.length));
        final w = sirali
            ? ((alan - enCok * ara) / enCok).floorToDouble()
            : ((alan - (parca.length - 1) * ara) / parca.length).floorToDouble();
        final gorselBoyu = (w * 0.36).clamp(72.0, 124.0).roundToDouble();
        satirlar.add(Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (j, k) in parca.indexed) ...[
                if (j > 0) sirali ? const _SiraOku() : SizedBox(width: ara),
                SizedBox(width: w, child: k(ozet: ozet, gorselBoyu: gorselBoyu)),
              ],
              if (sirali && i + parca.length < karolar.length) const _SiraOku(),
            ]),
          ),
        ));
      }
      izgara = Column(crossAxisAlignment: CrossAxisAlignment.start, children: satirlar);
    }
    if (!genis) {
      return sonuc(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [etiket, const SizedBox(height: 8), izgara],
      ));
    }
    return sonuc(Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 170, child: Padding(padding: const EdgeInsets.only(top: 4), child: etiket)),
        const SizedBox(width: 10),
        Expanded(child: izgara),
      ],
    ));
  }
}

/// Grubun adı: tonunun küçük karesi, adı ve kaç başlık olduğu. Geniş
/// ekranda sol sütunda alt alta, dar ekranda tek satır.
class _YzGrupEtiketi extends StatelessWidget {
  const _YzGrupEtiketi(
      {required this.ad, required this.sayi, required this.ton, required this.en, required this.yanYana, this.birim});
  final String ad;

  /// Sayının birimi (tekil, çoğul); verilmezse "başlık".
  final (String, String)? birim;
  final int sayi;
  final YzGrupTonu ton;
  final bool en;
  final bool yanYana;

  @override
  Widget build(BuildContext context) {
    final kare = Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(color: ton.kenar, borderRadius: BorderRadius.circular(2)),
    );
    final adYazisi = Text(ad, style: YzYazi.ustEtiket(renk: ton.yazi));
    final (tekil, cogul) = birim ?? (en ? ('heading', 'headings') : ('başlık', 'başlık'));
    final sayiYazisi = Text('$sayi ${sayi == 1 ? tekil : cogul}',
        style: YzYazi.veri(boy: 11, renk: YzRenk.soluk));
    if (yanYana) {
      return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        kare,
        const SizedBox(width: 8),
        Flexible(child: adYazisi),
        const SizedBox(width: 10),
        sayiYazisi,
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        kare,
        const SizedBox(width: 8),
        Expanded(child: adYazisi),
      ]),
      const SizedBox(height: 4),
      Padding(padding: const EdgeInsets.only(left: 17), child: sayiYazisi),
    ]);
  }
}

/// Masaüstünde fare üstüne gelince karo hafifçe kalkıyor ve gölgesi
/// beliriyor (estetik turu); telefonda ve hareket azaltmada yok.
class _YzKaroKalkisi extends StatefulWidget {
  const _YzKaroKalkisi({required this.child, required this.etkin});
  final Widget child;
  final bool etkin;

  @override
  State<_YzKaroKalkisi> createState() => _YzKaroKalkisiState();
}

class _YzKaroKalkisiState extends State<_YzKaroKalkisi> {
  bool _ustunde = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.etkin) return widget.child;
    return MouseRegion(
      onEnter: (_) => setState(() => _ustunde = true),
      onExit: (_) => setState(() => _ustunde = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _ustunde ? -3 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          boxShadow: _ustunde
              ? const [BoxShadow(color: Color(0x1F1D2321), blurRadius: 18, offset: Offset(0, 7))]
              : const [],
        ),
        child: widget.child,
      ),
    );
  }
}

/// Tarlanın takviminde karolar arasındaki ok: başlıklar tarım yılının
/// sırasıyla (topraktan hasat sonrasına).
class _SiraOku extends StatelessWidget {
  const _SiraOku();
  static const double genislik = 22;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: genislik,
        child: Center(
          child: ExcludeSemantics(
            child: Icon(Icons.arrow_forward_rounded, size: 16, color: YzRenk.bitki.withValues(alpha: 0.75)),
          ),
        ),
      );
}

/// Grubun tonu (estetik turu, kullanıcı 9 Aralık 2026): konunun kendisinden
/// ve tek aileden — topraktan, yapraktan, buğdaydan, gökten, denizden,
/// kiremitten. [zemin] karonun yüzeyi, [kenar] karo kenarı ve grubun küçük
/// karesi, [yazi] grubun adı (sayfa zemininde 4,5:1'in üstünde).
class YzGrupTonu {
  const YzGrupTonu(this.zemin, this.kenar, this.yazi);
  final Color zemin;
  final Color kenar;
  final Color yazi;
}

const Map<String, YzGrupTonu> kYzGrupTonlari = {
  // Çerçeve: dosyaya giriş — kâğıt beyazı, grafit.
  'cerceve': YzGrupTonu(Color(0xFFFFFFFF), Color(0xFF7D8783), Color(0xFF1D2321)),
  // Tarlanın takvimi: toprak.
  'surec': YzGrupTonu(Color(0xFFF6F0E7), Color(0xFFA27B4F), Color(0xFF6E4D2B)),
  // Üretim alanları: yaprak.
  'alan': YzGrupTonu(Color(0xFFEAF2E6), Color(0xFF4F8A4A), Color(0xFF2F6A2B)),
  // Zincirin öteki ucu: buğday.
  'zincir': YzGrupTonu(Color(0xFFF6F2E0), Color(0xFFA8913F), Color(0xFF6A5A1C)),
  // Altyapı: gök.
  'altyapi': YzGrupTonu(Color(0xFFE8EEF5), Color(0xFF5B7FA3), Color(0xFF34507A)),
  // Dünya ve Türkiye: deniz.
  'cografya': YzGrupTonu(Color(0xFFE5F1EF), Color(0xFF3F8580), Color(0xFF235E59)),
  // Eleştirel bakış: kiremit (karşı görüş).
  'elestiri': YzGrupTonu(Color(0xFFF7EAE4), Color(0xFFB45A47), Color(0xFF8E3324)),
  // Teknolojiler: mürdüm — yöntemin kendisi, grupların hepsini kesiyor.
  'teknoloji': YzGrupTonu(Color(0xFFF0EDF7), Color(0xFF6E5FA6), Color(0xFF4B3E85)),
  // Anlatı ve başvuru: soluk beyaz satırlardı (kullanıcı, 10 Aralık 2026:
  // "çok soluk, renk gelsin"); erik.
  'basvuru': YzGrupTonu(Color(0xFFF6EBF1), Color(0xFFA0567E), Color(0xFF7A3560)),
};

YzGrupTonu yzGrupTonu(String katman) => kYzGrupTonlari[katman] ?? kYzGrupTonlari['alan']!;

/// Karonun biçimi: grubun doğası (mizansen turu, 28 Kasım 2026).
enum YzKaroBicimi {
  /// Okuma süresi, başlık ve (masaüstünde) özet.
  olagan,

  /// Çerçeve: dosyaya giriş; daha büyük başlık.
  buyuk,

  /// Eleştirel bakış: karşı görüş; kiremit tonunda.
  elestiri,

  /// Anlatı ve başvuru: kısa satır, simgeli; sözlük ve kaynakçada süre yok.
  kompakt,
}

/// Başvuru sayfaları: okunacak metin değil, bakılacak dizin; süre yazılmıyor.
const Set<String> _basvuruSayfalari = {'sozluk', 'kaynakca'};

IconData _kompaktSimge(String slug) => switch (slug) {
      'sozluk' => Icons.menu_book_outlined,
      'kaynakca' => Icons.format_list_numbered_rounded,
      _ => Icons.auto_stories_outlined,
    };

class YzBaslikKarosu extends ConsumerWidget {
  const YzBaslikKarosu(
      {super.key,
      required this.baslik,
      this.sonuk = false,
      this.teknoloji,
      this.ana = false,
      this.bicim = YzKaroBicimi.olagan,
      this.ozet = false,
      this.gorselBoyu});
  final YzBaslik baslik;
  final bool sonuk;

  /// Merkez sayfada seçili teknoloji (karar 57). Karo o teknolojiyi
  /// taşıyorsa geçtiği yer sayısını gösteriyor ve dokununca başlık sayfası
  /// o teknolojinin geçtiği yerler işaretli açılıyor.
  final String? teknoloji;

  /// Teknolojinin asıl konu olduğu başlık.
  final bool ana;

  final YzKaroBicimi bicim;

  /// Başlığın iskeletteki tek cümlelik özeti başlığın altında (masaüstü).
  final bool ozet;

  /// Karonun üstündeki görsel şeridin boyu (merkez sayfa, estetik turu):
  /// başlığın kendi görselinden kırpılmış kare ([kYzKaroGorselleri]).
  /// null ya da kompakt karo: görselsiz.
  final double? gorselBoyu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = yzIsEn(context);
    final secili = teknoloji != null && !sonuk;
    // Teknoloji seçilince karo BÜYÜMEZ, altına metin gelmez (kullanıcı,
    // 18 Kas 2026: "kartlar olduğu gibi kalsın. sadece başlık ismi"; karar
    // 63). Seçimi kenar rengi ve taşımayanların sönükleşmesi gösteriyor;
    // dokununca başlık o teknolojinin geçtiği yerler işaretli açılıyor.
    // Okuma izi (karar 60): okunan başlık işaretli; yalnız okurun tarayıcısında.
    // Karo yalnız KENDİ okundu durumunu izliyor (madde 31): okur başka bir
    // başlığı okurken iz güncellendikçe merkezdeki 30 karo yeniden kurulmuyor.
    final yol = yzBaslikPath(baslik.slug);
    final okundu = ref.watch(yzOkumaIziProvider.select((iz) => iz.okunan.contains(yol)));
    // Süre önceden hesaplanmış (dart_uret.py): metin taranmıyor.
    final dakika = _basvuruSayfalari.contains(baslik.slug) ? null : yzBaslikDakikasi(baslik.no, en);
    final durum = dakika == null
        ? (okundu ? (en ? '✓ read' : '✓ okundu') : null)
        : (en
            ? '$dakika min${okundu ? ' · ✓ read' : ''}'
            : '$dakika dk okuma${okundu ? ' · ✓ okundu' : ''}');
    final adres = secili
        ? Uri(
            path: yzBaslikPath(baslik.slug),
            queryParameters: {'teknoloji': teknoloji!}).toString()
        : yzBaslikPath(baslik.slug);
    final kompakt = bicim == YzKaroBicimi.kompakt;
    final buyuk = bicim == YzKaroBicimi.buyuk;
    final ton = yzGrupTonu(baslik.katman);
    final zemin = secili && ana ? YzRenk.makineAcik : ton.zemin;
    final kenar = secili ? YzRenk.makine : ton.kenar.withValues(alpha: kompakt ? 0.7 : 0.55);
    final gorsel = kompakt || gorselBoyu == null ? null : kYzKaroGorselleri[baslik.slug];
    final Widget icerik;
    if (kompakt) {
      icerik = Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(children: [
          Icon(_kompaktSimge(baslik.slug), size: 20, color: ton.kenar),
          const SizedBox(width: 10),
          Expanded(
            child: Text(baslik.ad(en),
                style: YzYazi.baslik(15, renk: ton.yazi).copyWith(height: 1.25),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ),
          if (durum != null) ...[
            const SizedBox(width: 8),
            Text(durum, style: YzYazi.veri(boy: 10.5, renk: YzRenk.soluk)),
          ],
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, size: 18, color: ton.kenar),
        ]),
      );
    } else {
      icerik = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (gorsel != null) _YzKaroGorseli(gorsel: gorsel, boy: gorselBoyu!, en: en, ton: ton),
          Padding(
            padding: EdgeInsets.fromLTRB(buyuk ? 14 : 12, buyuk ? 12 : 10, buyuk ? 14 : 12, buyuk ? 14 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Karoda numara yok: okur başlığı adıyla tanıyor.
                if (durum != null) ...[
                  Text(
                    durum,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YzYazi.veri(boy: 10.5, renk: YzRenk.soluk),
                  ),
                  const SizedBox(height: 5),
                ],
                Text(baslik.ad(en),
                    style: YzYazi.baslik(buyuk ? 18.5 : 15).copyWith(height: 1.25),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis),
                if (ozet && baslik.ozet(en).isNotEmpty) ...[
                  SizedBox(height: buyuk ? 8 : 6),
                  Text(baslik.ozet(en),
                      style: YzYazi.govde(boy: buyuk ? 14.5 : 13.5, renk: YzRenk.soluk).copyWith(height: 1.4)),
                ],
              ],
            ),
          ),
        ],
      );
    }
    final kose = BorderRadius.circular(6);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: sonuk ? 0.32 : 1,
      child: Material(
        color: zemin,
        clipBehavior: Clip.antiAlias,
        // Kalınlık sabit: kalın kenar karoyu büyütüyordu (karar 63).
        shape: RoundedRectangleBorder(borderRadius: kose, side: BorderSide(color: kenar, width: 1)),
        child: InkWell(
          onTap: () {
            YzGiris.isaretle('merkez');
            context.push(adres);
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: kompakt ? 52 : (buyuk ? 96 : 76)),
            child: icerik,
          ),
        ),
      ),
    );
  }
}

/// Teknolojinin merkezdeki karosu (kullanıcı, 10 Aralık 2026: teknolojiler
/// başlıklar gibi kart kart). Dokununca teknolojinin sayfası; teknoloji
/// sayfasındaki başlık bağlantıları başlığı o teknolojinin geçtiği yerler
/// işaretli açıyor. Görsel: teknolojinin asıl konu olduğu başlığın karo
/// görseli (yoksa en çok geçtiği başlığınki); özet: sayfanın giriş
/// paragrafının ilk cümlesi, harfi harfine.
class YzTeknolojiKarosu extends StatelessWidget {
  const YzTeknolojiKarosu({super.key, required this.kod, this.ozet = false, this.gorselBoyu});
  final String kod;
  final bool ozet;
  final double? gorselBoyu;

  @override
  Widget build(BuildContext context) {
    final en = yzIsEn(context);
    final ad = kYzTeknoloji[kod]?[en ? 'en' : 'tr'] ?? kod;
    final sayi = kYzBasliklar.where((b) => b.teknoloji.contains(kod)).length;
    final ton = yzGrupTonu(kYzTeknolojiGrubu);
    final slug = yzTeknolojiGorselBasligi(kod);
    final gorsel = gorselBoyu == null || slug == null ? null : kYzKaroGorselleri[slug];
    final giris = ozet ? yzTeknolojiGirisCumlesi(kod, en) : null;
    final kose = BorderRadius.circular(6);
    return Semantics(
      button: true,
      label: ad,
      excludeSemantics: false,
      child: Material(
        key: ValueKey('yz-teknoloji-karo-$kod'),
        color: ton.zemin,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: kose, side: BorderSide(color: ton.kenar.withValues(alpha: 0.55))),
        child: InkWell(
          onTap: () {
            YzGiris.isaretle('merkez');
            context.push(yzTeknolojiPath(kod));
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 76),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (gorsel != null) _YzKaroGorseli(gorsel: gorsel, boy: gorselBoyu!, en: en, ton: ton),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(en ? 'in $sayi headings' : '$sayi başlıkta geçiyor',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: YzYazi.veri(boy: 10.5, renk: YzRenk.soluk)),
                  const SizedBox(height: 5),
                  Text(ad,
                      style: YzYazi.baslik(15).copyWith(height: 1.25),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis),
                  if (giris != null && giris.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(giris,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: YzYazi.govde(boy: 13.5, renk: YzRenk.soluk).copyWith(height: 1.4)),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Teknoloji karosunun görselini veren başlık: asıl konu olduğu ilk başlık,
/// yoksa geçtiği yer sayısı en çok olan başlık.
String? yzTeknolojiGorselBasligi(String kod) {
  final ana = kYzTeknolojiAna[kod] ?? const <int>[];
  for (final no in ana) {
    final b = yzBaslik(no);
    if (b != null && kYzKaroGorselleri.containsKey(b.slug)) return b.slug;
  }
  YzBaslik? enCok;
  var n = 0;
  for (final b in kYzBasliklar) {
    final m = kYzTeknolojiIzi[b.no]?[kod]?[0] ?? 0;
    if (m > n && kYzKaroGorselleri.containsKey(b.slug)) {
      n = m;
      enCok = b;
    }
  }
  return enCok?.slug;
}

/// Teknoloji sayfasının giriş paragrafının ilk cümlesi (kalın işaretleri
/// atılmış). Sayfanın metni değişmiyor; karo yalnız alıntılıyor.
String yzTeknolojiGirisCumlesi(String kod, bool en) {
  final metin = kYzTeknolojiMetinleri[kod]?.metin(en) ?? '';
  final paragraflar = metin.split(RegExp(r'\n\s*\n')).map((p) => p.trim()).where((p) => p.isNotEmpty && !p.startsWith('#'));
  if (paragraflar.isEmpty) return '';
  final p = paragraflar.first.replaceAll('**', '');
  final m = RegExp(r'^.*?[.!?](?=\s|$)', dotAll: true).firstMatch(p);
  return (m?.group(0) ?? p).trim();
}

/// Karonun görsel şeridi: başlığın kendi görselinden kırpılmış kare;
/// kaynağı ipucunda (künyesi ve kaynağı başlıkta, görselin altında).
/// Yüklenirken ve yüklenemezse grubun tonunda düz bir şerit.
class _YzKaroGorseli extends StatelessWidget {
  const _YzKaroGorseli({required this.gorsel, required this.boy, required this.en, required this.ton});
  final YzKaroGorseli gorsel;
  final double boy;
  final bool en;
  final YzGrupTonu ton;

  @override
  Widget build(BuildContext context) {
    final hareketsiz = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return SizedBox(
      height: boy,
      child: Tooltip(
        message: gorsel.kaynak(en),
        waitDuration: const Duration(milliseconds: 400),
        child: ColoredBox(
          color: ton.kenar.withValues(alpha: 0.14),
          child: Image.network(
            gorsel.adres,
            fit: BoxFit.cover,
            width: double.infinity,
            height: boy,
            excludeFromSemantics: true,
            errorBuilder: (c, h, y) => const SizedBox.shrink(),
            frameBuilder: (c, child, kare, esZamanli) => esZamanli || hareketsiz
                ? child
                : AnimatedOpacity(
                    opacity: kare == null ? 0 : 1,
                    duration: const Duration(milliseconds: 280),
                    child: child,
                  ),
          ),
        ),
      ),
    );
  }
}
