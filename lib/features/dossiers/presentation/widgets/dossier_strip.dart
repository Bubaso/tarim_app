import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/responsive_breakpoints.dart';
import '../../../../core/utils/fade_page_route.dart';
import '../../data/models/country_dossier.dart';
import '../../providers/dossier_providers.dart';
import '../screens/country_dossier_screen.dart';

/// Ana sayfanın künyesinin hemen üstündeki dosya şeridi.
///
/// **Neden [SectionContainer] kullanmıyor.** Ana sayfadaki her bölüm o kabuğu
/// giyiyor: ince çizgi, ikon, Outfit başlık, "daha fazla". Dosya şeridi de
/// onu giyseydi on ikinci bir kategori rafı gibi okunurdu — oysa anlatılan şey
/// bir haber listesi değil, iki hafta yerinde duran tek bir yapıt.
///
/// **Kart dosyanın KAPAĞI (13 Aralık 2026).** Önceki kart beyaz kutuda
/// başlık + yarıda kesilen tanıtım paragrafı + "Dosyayı oku"ydu; kullanıcı
/// "lise ödevi gibi, banal" dedi. Şimdi her kart dosyanın kendi kapak
/// paletinde, iki modda da koyu: büyük sayı numarası, serif ad, dosyanın tek
/// rakamı ([SeritKanca], dosyanın kendi kaynaklı metninden) ve yayın
/// penceresinin geçen kısmı. Kapak paleti koyu zemin için seçildi
/// ([DossierTheme.kapakTemasi]); burada hiçbir renk elde türetilmiyor,
/// yalnız mürekkebin saydamlığı oynuyor.
///
/// Serif, ana sayfadaki Uzayda Tarım şeridinin kullandığı Source Serif 4'ün
/// NORMAL kalınlığı: başka bir kalınlık ikinci bir yazı tipi dosyası indirirdi.
class DossierStrip extends ConsumerWidget {
  const DossierStrip({
    super.key,
    required this.isDark,
    required this.spacing,
  });

  final bool isDark;

  /// Şeritten sonraki boşluk — [KisaKisaSection] ile aynı kural.
  ///
  /// Boşluğu şeridin KENDİSİ yayıyor, yerleştiği liste değil. Yayında dosya
  /// olmayan bir haftada şerit hiç çizilmiyor ve geriye tek piksel kalmıyor.
  final double spacing;

  /// İki kartın yan yana durabildiği en dar genişlik — cihaz sınıfının eşiği.
  static const double _yanYanaEsigi = ResponsiveBreakpoints.mobileMax;

  /// Tek kart bu genişliği aşınca yatay dizilir; dikey kapak 1160 px'te
  /// boş bir tabela gibi kalırdı.
  static const double _yatayEsigi = 820;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // İki dizi ayrı ayrı çekiliyor. Biri yayında biri değilse sayfa yalnızca
    // yayında olanı gösteriyor; eksik olanın yerine boşluk bırakmıyor.
    final ozet = ref.watch(activeDossierProvider).valueOrNull;
    final kurum = ref.watch(activeKurumDossierProvider).valueOrNull;

    // Yükleniyor, hata ve "yayında dosya yok" AYNI davranışa düşüyor: hiçbir
    // şey çizme. İskelet kutu, hiç gelmeyecek bir içeriğin sözünü verirdi.
    if (ozet == null && kurum == null) return const SizedBox.shrink();

    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final dosyalar = [if (ozet != null) ozet, if (kurum != null) kurum];

    return Column(
      children: [
        Padding(
          // 16, SectionContainer'ın yatay boşluğunun aynısı.
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LayoutBuilder(
            builder: (context, kisit) {
              if (dosyalar.length == 1) {
                return _Kart(
                  ozet: dosyalar.first,
                  isEn: isEn,
                  yatay: kisit.maxWidth >= _yatayEsigi,
                  esit: false,
                );
              }
              if (kisit.maxWidth < _yanYanaEsigi) {
                return Column(
                  children: [
                    _Kart(ozet: dosyalar[0], isEn: isEn, esit: false),
                    const SizedBox(height: 16),
                    _Kart(ozet: dosyalar[1], isEn: isEn, esit: false),
                  ],
                );
              }
              // EŞİT YÜKSEKLİK. Eskiden kartın içinde bir LayoutBuilder vardı
              // ve IntrinsicHeight onu ölçemiyordu; kartlar farklı boyda
              // kalıyordu. Kartın içinde artık LayoutBuilder yok.
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                        child:
                            _Kart(ozet: dosyalar[0], isEn: isEn, esit: true)),
                    const SizedBox(width: 16),
                    Expanded(
                        child:
                            _Kart(ozet: dosyalar[1], isEn: isEn, esit: true)),
                  ],
                ),
              );
            },
          ),
        ),
        SizedBox(height: spacing),
      ],
    );
  }
}

/// Kapağın renkleri — yalnız [DossierTheme.kapakTemasi]'ndan.
class _Renkler {
  _Renkler(DossierSummary ozet)
      : zemin = ozet.theme.kapakTemasi.zemin,
        murekkep = ozet.theme.kapakTemasi.murekkep,
        sessiz = ozet.theme.kapakTemasi.sessiz,
        vurgu = ozet.theme.kapakTemasi.vurgu;

  final Color zemin, murekkep, sessiz, vurgu;

  /// Kılçizgi ve iz rengi: mürekkebin saydamı, zeminin üstünde.
  Color get kil => murekkep.withValues(alpha: 0.14);
}

TextStyle _serif({required double boy, required Color renk, double? satir}) =>
    GoogleFonts.sourceSerif4(
      fontSize: boy,
      height: satir,
      fontWeight: FontWeight.w400,
      letterSpacing: boy >= 40 ? boy * -0.02 : boy * -0.01,
      color: renk,
    );

class _Kart extends StatefulWidget {
  const _Kart({
    required this.ozet,
    required this.isEn,
    required this.esit,
    this.yatay = false,
  });

  final DossierSummary ozet;
  final bool isEn;

  /// Kart bir eşit-yükseklik satırında mı: öyleyse alt satır kartın dibine
  /// itiliyor (Spacer); değilse sabit boşluk — sınırsız yükseklikte Spacer
  /// çizilemez.
  final bool esit;

  /// Tek dosya, geniş ekran: ad solda, rakam ortada, pencere sağda.
  final bool yatay;

  @override
  State<_Kart> createState() => _KartState();
}

class _KartState extends State<_Kart> {
  bool _ustte = false;

  @override
  Widget build(BuildContext context) {
    final ozet = widget.ozet;
    final r = _Renkler(ozet);
    final hareketKapali =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final sure =
        hareketKapali ? Duration.zero : const Duration(milliseconds: 220);
    final mobil =
        MediaQuery.of(context).size.width < ResponsiveBreakpoints.mobileMax;

    final icerik = widget.yatay
        ? _Yatay(ozet: ozet, isEn: widget.isEn, r: r, ustte: _ustte, sure: sure)
        : _Dikey(
            ozet: ozet,
            isEn: widget.isEn,
            r: r,
            esit: widget.esit,
            mobil: mobil,
            ustte: _ustte,
            sure: sure,
          );

    return MouseRegion(
      onEnter: (_) => setState(() => _ustte = true),
      onExit: (_) => setState(() => _ustte = false),
      child: AnimatedSlide(
        duration: sure,
        curve: Curves.easeOutCubic,
        // Üzerine gelince kart 3 px yükseliyor; komşusunu itmeden (boyama).
        offset: Offset(0, _ustte ? -0.012 : 0),
        child: _YeniVurgusu(
          yeni: ozet.yeniMi,
          vurgu: r.vurgu,
          kenar: _ustte ? r.murekkep.withValues(alpha: 0.30) : r.kil,
          child: Material(
            color: r.zemin,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => pushScreen(
                context,
                CountryDossierScreen(slug: ozet.slug, tur: ozet.tur),
              ),
              splashColor: r.vurgu.withValues(alpha: 0.10),
              highlightColor: r.murekkep.withValues(alpha: 0.04),
              child: Stack(
                children: [
                  // Sayı numarası: kapaktaki "· 08"in büyütülmüş, gölge hâli.
                  // Kartın sağ üstünden taşıyor; kırpma Material'de.
                  Positioned(
                    top: mobil ? -14 : -22,
                    right: mobil ? 10 : 14,
                    child: AnimatedDefaultTextStyle(
                      duration: sure,
                      style: _serif(
                        boy: mobil ? 104 : 132,
                        satir: 1,
                        renk:
                            r.murekkep.withValues(alpha: _ustte ? 0.11 : 0.065),
                      ),
                      child: ExcludeSemantics(child: Text(ozet.editionLabel)),
                    ),
                  ),
                  icerik,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dizi adı — kartın üst satırı. Sol çizgi YOK (vurguda sol çizgi kuralı).
class _Dizi extends StatelessWidget {
  const _Dizi({required this.ozet, required this.isEn, required this.r});
  final DossierSummary ozet;
  final bool isEn;
  final _Renkler r;

  @override
  Widget build(BuildContext context) => Text(
        ozet.diziAdi(isEn),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.meta(context, color: r.sessiz).copyWith(
          fontSize: AppTypography.minLabelSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.6,
        ),
      );
}

/// Kartın tek rakamı ya da — rakamı olmayan eski dosyada — tanıtım cümlesi.
class _Kanca extends StatelessWidget {
  const _Kanca({
    required this.ozet,
    required this.isEn,
    required this.r,
    required this.mobil,
  });
  final DossierSummary ozet;
  final bool isEn;
  final _Renkler r;
  final bool mobil;

  @override
  Widget build(BuildContext context) {
    final k = ozet.kanca;
    if (k == null) {
      return Text(
        ozet.thesis(isEn),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: _serif(boy: mobil ? 17 : 18, satir: 1.4, renk: r.murekkep)
            .copyWith(fontStyle: FontStyle.italic),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          k.rakamFor(isEn),
          maxLines: 1,
          style: _serif(boy: mobil ? 44 : 52, satir: 1, renk: r.vurgu),
        ),
        const SizedBox(height: 8),
        Text(
          k.etiket(isEn),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.meta(context, color: r.sessiz)
              .copyWith(height: 1.4),
        ),
      ],
    );
  }
}

/// Pencere çubuğu + "20 bölüm · 11 gün kaldı" + "Dosyayı aç →".
class _Alt extends StatelessWidget {
  const _Alt({
    required this.ozet,
    required this.isEn,
    required this.r,
    required this.ustte,
    required this.sure,
  });
  final DossierSummary ozet;
  final bool isEn;
  final _Renkler r;
  final bool ustte;
  final Duration sure;

  String? get _rozet {
    final parcalar = <String>[
      if (ozet.sectionCount > 0)
        isEn ? '${ozet.sectionCount} sections' : '${ozet.sectionCount} bölüm',
    ];
    // Süresiz yayında ya da pencere dolmuşken sayaç yazılmıyor: "0 gün
    // kaldı" hem yanlış hem okuru caydırır; dosya hâlâ orada.
    final kalan = ozet.daysRemaining;
    if (kalan != null && kalan > 0) {
      parcalar.add(isEn
          ? '$kalan ${kalan == 1 ? 'day' : 'days'} left'
          : '$kalan gün kaldı');
    }
    return parcalar.isEmpty ? null : parcalar.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final ilerleme = ozet.pencereIlerleme;
    final rozet = _rozet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ilerleme != null) ...[
          // Yayın penceresinin geçen kısmı. Anlamı yanındaki "N gün kaldı";
          // çubuk tek başına bilgi taşımıyor (renk ve şekil tek taşıyıcı
          // olmaz), o yüzden okuyucu için gizli.
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: SizedBox(
                height: 3,
                child: Stack(
                  children: [
                    Positioned.fill(child: ColoredBox(color: r.kil)),
                    FractionallySizedBox(
                      widthFactor: ilerleme,
                      heightFactor: 1,
                      child: ColoredBox(color: r.vurgu),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: rozet == null
                  ? const SizedBox.shrink()
                  : Text(
                      rozet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.meta(context, color: r.sessiz),
                    ),
            ),
            const SizedBox(width: 12),
            Text(
              isEn ? 'Open the dossier' : 'Dosyayı aç',
              style: AppTypography.meta(context, color: r.murekkep)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 6),
            AnimatedSlide(
              duration: sure,
              curve: Curves.easeOutCubic,
              offset: Offset(ustte ? 0.3 : 0, 0),
              child:
                  Icon(Icons.arrow_forward_rounded, size: 16, color: r.vurgu),
            ),
          ],
        ),
      ],
    );
  }
}

class _Dikey extends StatelessWidget {
  const _Dikey({
    required this.ozet,
    required this.isEn,
    required this.r,
    required this.esit,
    required this.mobil,
    required this.ustte,
    required this.sure,
  });
  final DossierSummary ozet;
  final bool isEn;
  final _Renkler r;
  final bool esit;
  final bool mobil;
  final bool ustte;
  final Duration sure;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(mobil ? 20 : 24, 22, mobil ? 20 : 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Dizi(ozet: ozet, isEn: isEn, r: r),
          const SizedBox(height: 10),
          Padding(
            // Ad, sağ üstteki sayı numarasının altına girmesin.
            padding: EdgeInsets.only(right: mobil ? 84 : 110),
            child: Text(
              ozet.name(isEn),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  _serif(boy: mobil ? 27 : 31, satir: 1.12, renk: r.murekkep),
            ),
          ),
          SizedBox(height: mobil ? 22 : 28),
          _Kanca(ozet: ozet, isEn: isEn, r: r, mobil: mobil),
          if (esit) const Spacer() else const SizedBox(height: 4),
          const SizedBox(height: 24),
          _Alt(ozet: ozet, isEn: isEn, r: r, ustte: ustte, sure: sure),
        ],
      ),
    );
  }
}

class _Yatay extends StatelessWidget {
  const _Yatay({
    required this.ozet,
    required this.isEn,
    required this.r,
    required this.ustte,
    required this.sure,
  });
  final DossierSummary ozet;
  final bool isEn;
  final _Renkler r;
  final bool ustte;
  final Duration sure;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 26, 28, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Dizi(ozet: ozet, isEn: isEn, r: r),
                    const SizedBox(height: 10),
                    Text(
                      ozet.name(isEn),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _serif(boy: 38, satir: 1.1, renk: r.murekkep),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 32),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.only(right: 120),
                  child: _Kanca(ozet: ozet, isEn: isEn, r: r, mobil: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          _Alt(ozet: ozet, isEn: isEn, r: r, ustte: ustte, sure: sure),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  Yeni dosya vurgusu — NEFES ALAN HALKA, yanıp sönme DEĞİL
// ──────────────────────────────────────────────────────────────────────────────
//  İstek "kart yanıp sönsün" idi. Yanıp sönme bu dizide iki kuralı bozuyor:
//
//  §7 — "Animasyonda ölçü: sayfanın karakteri sakin ve ciddi. Yumuşak beliriş
//  uygun, kayan/zıplayan öğe dosyanın tonunu bozar." Dosya 28 gün yayında
//  kalan ciddi bir belge; kırpışan kart onu reklam bandına çevirir.
//
//  Erişilebilirlik — saniyede üçten hızlı kırpışma nöbet tetikleyebiliyor,
//  dikkat bozukluğunda da metni okunmaz kılıyor.
//
//  Yapılan: 2,6 saniyede dolup boşalan bir vurgu halkası. Göz yakalıyor,
//  okuma engellenmiyor. KALINLIK DEĞİŞMİYOR, yalnızca rengin opaklığı ve
//  gölge; kalınlık oynasaydı kart her nefeste birkaç piksel büyüyüp küçülür
//  ve komşu kartı iterdi.
//
//  Hareket azaltma tercihinde halka SABİT duruyor — kaldırılmıyor. Kaldırmak
//  o okuyucudan "bu dosya yeni" bilgisini saklardı; kelime rozeti zaten var
//  ama görsel ayrım da kalsın.
// ══════════════════════════════════════════════════════════════════════════════

class _YeniVurgusu extends StatefulWidget {
  const _YeniVurgusu({
    required this.yeni,
    required this.vurgu,
    required this.kenar,
    required this.child,
  });

  final bool yeni;
  final Color vurgu;
  final Color kenar;
  final Widget child;

  @override
  State<_YeniVurgusu> createState() => _YeniVurgusuState();
}

class _YeniVurgusuState extends State<_YeniVurgusu>
    with SingleTickerProviderStateMixin {
  // `late final` DEĞİL: alan `late` olsaydı, `yeni` false olan kartlarda
  // denetleyici hiç kurulmaz, `dispose()` ona dokununca da SÖKÜM ANINDA
  // kurulurdu. Ticker o anda `TickerMode`u arıyor ve element artık etkin
  // olmadığı için "Looking up a deactivated widget's ancestor is unsafe"
  // hatası çıkıyordu — 22 dosya testi birden düşüyordu. Denetleyici artık
  // her zaman initState'te kuruluyor.
  late final AnimationController _c;

  /// Nefes SÜREKLİ (kullanıcı kararı, 3 Kasım 2026).
  ///
  /// Önce üç turla sınırlıydı; §7'nin "sakin ve ciddi" ölçüsü gerekçesiyle.
  /// Kullanıcı kararını tekrarladı: pencere boyunca sürsün. Not olarak
  /// duruyor — geri alınacaksa `repeat` yerine sayılı tur yeter.
  ///
  /// Sonsuz animasyonun testleri asmadığı doğrulandı: bu dosyanın koşumu
  /// `pumpAndSettle` değil iki `pump()` kullanıyor. Asıl tuzak sonsuzluk
  /// değildi — denetleyicinin `late final` olmasıydı (bkz. aşağıdaki not).
  ///
  /// Hareket azaltma tercihinde halka SABİT, bu değerde duruyor.
  static const double _dinlenme = 0.80;

  bool _hareketKapali = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
    if (widget.yeni) _nefesAl();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tercih BURADA okunuyor, `build` içinde değil: build teardown sırasında
    // da çalışabiliyor ve orada InheritedWidget aramak güvenli değil.
    _hareketKapali = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  void _nefesAl() {
    if (_hareketKapali) {
      _c.value = _dinlenme;
      return;
    }
    _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _YeniVurgusu eski) {
    super.didUpdateWidget(eski);
    // Devirde kart yerinde kalıp "yeni" durumu değişebiliyor.
    if (widget.yeni && !eski.yeni) {
      _nefesAl();
    } else if (!widget.yeni && eski.yeni) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.stop();
    _c.dispose();
    super.dispose();
  }

  /// Vurgu BELİRGİN olmak zorunda — ilk sürümde fark edilmiyordu.
  ///
  /// Üç şey birden oynuyor: kenarlık kalınlığı 1 → 3,2 px, rengi kartın
  /// sessiz kenarından tam vurguya, ve dışarı doğru bir ışıma. Kalınlığı
  /// oynatmak burada GÜVENLİ: `DecoratedBox` yalnızca boyuyor, çocuğun
  /// yerleşimine dokunmuyor — `Container` olsaydı her nefeste kart büyüyüp
  /// küçülür ve komşusunu iterdi.
  BoxDecoration _kabuk(double t) => BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: widget.yeni
              ? Color.lerp(widget.kenar, widget.vurgu, t)!
              : widget.kenar,
          width: widget.yeni ? 1 + 2.2 * t : 1,
        ),
        boxShadow: widget.yeni && t > 0
            ? [
                BoxShadow(
                  color: widget.vurgu.withValues(alpha: 0.55 * t),
                  blurRadius: 26 * t,
                  spreadRadius: 3.5 * t,
                ),
              ]
            : null,
      );

  /// Sağ üst köşedeki "YENİ" etiketi.
  ///
  /// Hareketten BAĞIMSIZ: animasyonu göremeyen ya da kapatmış okuyucu için
  /// tek taşıyıcı bu (§3.2 — renk ve hareket tek başına anlam taşımaz).
  /// Metin rengi zeminin parlaklığından hesaplanıyor; vurgu açık modda koyu
  /// pas, koyu modda sodyum turuncusu ve ikisinde sabit bir renk okunmazdı.
  Widget _koseRozeti(bool isEn) {
    final yazi =
        ThemeData.estimateBrightnessForColor(widget.vurgu) == Brightness.dark
            ? Colors.white
            : const Color(0xFF14110D);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: widget.vurgu,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(13),
          bottomLeft: Radius.circular(10),
        ),
      ),
      child: Text(
        isEn ? 'NEW' : 'YENİ',
        style: TextStyle(
          color: yazi,
          fontSize: 10.5,
          height: 1.1,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.yeni) {
      return DecoratedBox(decoration: _kabuk(0), child: widget.child);
    }
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    Widget govde(double t) => Stack(
          children: [
            DecoratedBox(decoration: _kabuk(t), child: widget.child),
            // Rozet kartın köşesine OTURUYOR: üst-sağ yarıçapı kartınkiyle
            // aynı (13 ≈ 14 eksi kenarlık), böylece dışarı taşmış bir etiket
            // gibi değil kartın parçası gibi duruyor.
            Positioned(top: 0, right: 0, child: _koseRozeti(isEn)),
          ],
        );

    // Hareket azaltma açıksa halka SABİT duruyor — kaldırılmıyor. Kaldırmak
    // o okuyucudan "bu dosya yeni" bilgisini saklardı.
    if (_hareketKapali) return govde(_dinlenme);

    return AnimatedBuilder(
      animation: _c,
      // Curves.easeInOut: doğrusal salınım makine gibi sayıyor; yavaşlayarak
      // dönen bir nefes daha az yoruyor.
      builder: (context, _) => govde(Curves.easeInOut.transform(_c.value)),
    );
  }
}
