// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:tarim_app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:tarim_app/core/utils/hover.dart';
import 'package:tarim_app/core/theme/app_dark_mode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/news_article.dart';
import '../../../../core/utils/image_fallback_helper.dart';
import '../../../../core/utils/fade_page_route.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/utils/responsive_breakpoints.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/article_timestamp.dart';
import '../screens/article_detail_screen.dart';
import '../screens/author_article_detail_screen.dart';
import '../screens/all_columnists_screen.dart';
import 'ai_columnists.dart';
import 'basak_avatar.dart';
import '../../providers/home_providers.dart';


// ─── Ayrıştırma yardımcıları ──────────────────────────────────────────────
// Köşe yazarı makalesi mi? source_name'e bakarak kontrol eder.
bool _isOpEd(NewsArticle a) {
  return aiColumnists.any((col) => col.name == a.sourceName?.trim());
}

// ─── Renk / stil sabitleri ────────────────────────────────────────────────
// Hero'nun 7:3 satır düzenine geçtiği genişlik. Sayfa kabuğunun kırıldığı
// nokta DEĞİL — bileşen içi düzen eşiği; bkz. ResponsiveBreakpoints.contentWide.
const double _kDesktopBreakpoint = ResponsiveBreakpoints.contentWide;

// ═══════════════════════════════════════════════════════════════════════════
//  HeroFold — anasayfanın en üst "above the fold" bölümü
// ═══════════════════════════════════════════════════════════════════════════
class HeroFold extends ConsumerWidget {
  final List<NewsArticle> articles;

  const HeroFold({super.key, required this.articles});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Yazarlar veritabanından geliyor; burada izlemek hem ilk okumayı
    // tetikliyor hem de liste gelince şeridin yeniden çizilmesini sağlıyor.
    // (aiColumnists önbelleğini okuyan alt widget'lar `ref` görmüyor.)
    ref.watch(columnistsProvider);
    ref.watch(localeProvider); // Rebuild when language changes
    final headlines = articles;

    // Yazar yazılarını tüm yayınlanmış makaleler arasından çek (hero listesinden değil!)
    final allArticlesAsync = ref.watch(latestArticlesProvider);
    final allPublished = allArticlesAsync.valueOrNull ?? [];
    // Yazarın son yazısı KENDİ sorgusundan geliyor (§26.2).
    //
    // Ortak liste en yeni 500 haber; seyrek yazan yazarın yazısı pencerenin
    // dışında kalıyor ve kartta "Yeni yazısı hazırlanıyor…" çıkıyordu — oysa
    // yazı yayında. Ölçüm (2 Kasım 2026): listedeki en eski haber 23 Eylül
    // tarihli; Yörük Kızı 8 Eylül, Batuhan TÜRK 7 Eylül, Namık Altan ATABAY
    // 11 Eylül. Üçünün de yazısı vardı, üçü de boş görünüyordu.
    //
    // Çözüm aşağıdaki üç kart sınıfına dokunmuyor: onlar listeyi ada göre
    // süzüp İLKİNİ alıyor, dolayısıyla kendi sorgumuzdan gelenleri BAŞA
    // koymak yetiyor. Sağlayıcı daha gelmediyse liste eskisi gibi davranıyor,
    // yani ilk kare boşalmıyor.
    final sonYazilar =
        ref.watch(yazarSonYazilariProvider).valueOrNull ??
            const <String, NewsArticle>{};
    final opEds = <NewsArticle>[
      ...sonYazilar.values,
      ...allPublished.where(_isOpEd),
    ];



    final width = MediaQuery.of(context).size.width;

    if (width >= _kDesktopBreakpoint) {
      // ≥ contentWide: 7:3 satır (karusel | yazar sütunu).
      return _DesktopHeroFold(headlines: headlines, opEds: opEds);
    }
    // < mobileMax: tam en karusel + yatay yazar şeridi.
    // Arada (tablet): tam en karusel + 2 sütunlu yazar ızgarası (şerit yok).
    final isTablet = width >= ResponsiveBreakpoints.mobileMax;
    return _MobileHeroFold(
      headlines: headlines,
      opEds: opEds,
      tablet: isTablet,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Masaüstü: 7:3 Row — Carousel | Op-Ed Sütunu
// ═══════════════════════════════════════════════════════════════════════════
class _DesktopHeroFold extends ConsumerWidget {
  final List<NewsArticle> headlines;
  final List<NewsArticle> opEds;

  const _DesktopHeroFold({required this.headlines, required this.opEds});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(localeProvider); // Rebuild when language changes
    final isDark = appIsDark;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        // IntrinsicHeight + stretch YOK: yazar sütununu karüsel boyuna
        // gerdirip altında boşluk bırakıyordu. Üstten hizalı; kutu içeriğine
        // oturuyor, satır yüksekliğini (hep daha uzun olan) karüsel belirliyor.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sol %70 — Manşet Galerisi
            Expanded(
              flex: 7,
              child: headlines.isEmpty
                  ? _EmptySlot(isDark: isDark)
                  : _HeadlineCarousel(headlines: headlines),
            ),
            const SizedBox(width: 28),
            // Sağ %30 — Köşe Yazıları / Yazarlarımız
            Expanded(
              flex: 3,
              child: _OpEdColumn(opEds: opEds, isDark: isDark),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Mobil: Column — Carousel, ardından Op-Ed Listesi
// ═══════════════════════════════════════════════════════════════════════════
class _MobileHeroFold extends ConsumerWidget {
  final List<NewsArticle> headlines;
  final List<NewsArticle> opEds;

  /// true iken yazar listesi yatay şerit değil 2 sütunlu ızgara (tablet).
  final bool tablet;

  const _MobileHeroFold({
    required this.headlines,
    required this.opEds,
    this.tablet = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(localeProvider); // Rebuild when language changes
    final isDark = appIsDark;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Üst — Manşet Galerisi (Edge-to-edge on mobile)
        if (headlines.isNotEmpty) _HeadlineCarousel(headlines: headlines),
        const SizedBox(height: 28),

        // "Yazarlarımız" Bölüm Başlığı (16px Padding ile)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEn ? 'OUR COLUMNISTS' : 'YAZARLARIMIZ',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color:
                      isDark ? AppColors.creamBackground : AppColors.earthText,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 40,
                height: 3,
                color: isDark ? AppColors.primaryGreen : AppColors.earthText,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (tablet)
          _ColumnistGrid(opEds: opEds, isDark: isDark)
        else
          _MobileOpEdHorizontalList(opEds: opEds, isDark: isDark),
      ],
    );
  }
}

/// Tablet hero'sunda yazar kartları — yatay şerit yerine 2 sütun.
class _ColumnistGrid extends StatelessWidget {
  final List<NewsArticle> opEds;
  final bool isDark;

  const _ColumnistGrid({required this.opEds, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, c) {
          const gap = 12.0;
          final w = ((c.maxWidth - gap) / 2).floorToDouble();
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final col in aiColumnists)
                SizedBox(
                  width: w,
                  child: _MobileRealWriterCard(
                    columnist: col,
                    article: opEds
                        .where((a) => a.sourceName?.trim() == col.name)
                        .firstOrNull,
                    isDark: isDark,
                    width: null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MobileOpEdHorizontalList extends StatelessWidget {
  final List<NewsArticle> opEds;
  final bool isDark;

  const _MobileOpEdHorizontalList({required this.opEds, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // Kart içeriği ~150; gerçek cihaz yazı tiplerinde birkaç piksel sapıp
      // "bottom overflowed by 3px" veriyordu. Payı açtık.
      height: 170,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        itemCount: aiColumnists.length,
        itemBuilder: (context, index) {
          final col = aiColumnists[index];
          // Find if this columnist has an article
          final article = opEds
              .where((a) => a.sourceName?.trim() == col.name)
              .firstOrNull;
          return Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: _MobileRealWriterCard(
                columnist: col, article: article, isDark: isDark),
          );
        },
      ),
    );
  }
}

/// Köşe yazarı avatarı — ağ görseli gelene kadar (ya da hiç gelmezse) baş
/// harfli bir daire gösterir. Eskiden `Image.network` yüklenene kadar kart
/// boş görünüyordu.
class _ColumnistAvatar extends StatelessWidget {
  final AiColumnist columnist;
  final double size;
  final bool isDark;

  const _ColumnistAvatar({
    required this.columnist,
    required this.size,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    // Fotoğrafı olmayan yazarda BAŞ HARF DEĞİL başak (§32). Baş harfler bir
    // kez denenip bırakılmıştı: kimlik işareti gibi değil, eksik bir veri
    // gibi duruyordu. 8 yazarın 4'ünde avatar_url boş.
    if (columnist.avatarUrl.isEmpty) {
      return BasakAvatar(size: size, isDark: isDark);
    }

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Fotoğraf inerken ya da adres ölürse altta başak kalıyor —
            // boş gri daire değil.
            BasakAvatar(size: size, isDark: isDark),
            Image.network(
              columnist.avatarUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              frameBuilder: (_, child, frame, wasSync) =>
                  frame == null ? const SizedBox.shrink() : child,
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileRealWriterCard extends StatefulWidget {
  final AiColumnist columnist;
  final NewsArticle? article;
  final bool isDark;

  /// Yatay şeritte sabit (210); tablet ızgarasında `Expanded` içinde null.
  final double? width;

  const _MobileRealWriterCard({
    required this.columnist,
    this.article,
    required this.isDark,
    this.width = 210,
  });

  @override
  State<_MobileRealWriterCard> createState() => _MobileRealWriterCardState();
}

class _MobileRealWriterCardState extends State<_MobileRealWriterCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final article = widget.article;
    final col = widget.columnist;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    final title = article != null
        ? ((isEn && article.titleEn != null && article.titleEn!.isNotEmpty)
            ? article.titleEn!
            : article.title)
        : (isEn ? 'New column in progress…' : 'Yeni yazısı hazırlanıyor…');
    final role = isEn ? col.titleEn : col.titleTr;

    final cardBg = isDark ? const Color(0xFF1E242B) : const Color(0xFFF9F7F1);
    final borderColor = isDark
        ? AppColors.wheat.withValues(alpha: 0.3)
        : const Color(0xFFE5DCC5);
    final nameColor = isDark ? AppColors.primaryGreen : const Color(0xFF1B3B36);
    final roleColor =
        isDark ? AppColors.wheat : AppColors.earthText.withValues(alpha: 0.6);
    final titleColor =
        isDark ? AppColors.creamBackground : const Color(0xFF2C2C2A);

    return MouseRegion(
      onEnter: (_) { if (hoverPointerLikely) setState(() => _hovered = true); },
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            pushScreen(context, AuthorArticleDetailScreen(columnist: col)),
        child: AnimatedScale(
          scale: _hovered ? 1.02 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: Container(
            width: widget.width,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _hovered
                    ? Theme.of(context).colorScheme.primary
                    : borderColor,
                width: _hovered ? 1.5 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Künye satırı: avatar + ad + rol.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _ColumnistAvatar(columnist: col, size: 40, isDark: isDark),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            col.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: nameColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            role,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: roleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // 3 satır (13 × 1.3 ≈ 17) sabit — yatay şeritte kartlar aynı
                // boyda kalsın diye.
                SizedBox(
                  height: 51,
                  child: Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight:
                          article != null ? FontWeight.w700 : FontWeight.w400,
                      fontStyle:
                          article != null ? FontStyle.normal : FontStyle.italic,
                      color: titleColor,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  article != null
                      ? (isEn ? 'Read column →' : 'Yazıyı oku →')
                      : (isEn ? 'View profile →' : 'Profili gör →'),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: roleColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeadlineCarousel extends StatefulWidget {
  final List<NewsArticle> headlines;

  const _HeadlineCarousel({required this.headlines});

  @override
  State<_HeadlineCarousel> createState() => _HeadlineCarouselState();
}

/// Otomatik geçiş aralığı.
///
/// 6 saniyeydi: on kartlık manşet bir dakikada tam tur atıyordu. Okuyucular
/// "hero'da gördüğüm haberi bir daha bulamıyorum" diye şikâyet etti — sebebi
/// sıralama değil, buydu. 9 saniye başlığı okuyup karar vermeye yetiyor.
const _kAdvanceInterval = Duration(seconds: 9);

class _HeadlineCarouselState extends State<_HeadlineCarousel>
    with SingleTickerProviderStateMixin {
  late final PageController _pc;
  Timer? _timer;

  /// Etkin noktanın dolma payı (Ö10).
  ///
  /// Noktalar "kaç manşet var" diyordu ama "bu ne kadar kalacak" demiyordu;
  /// okur karuselin döndüğünü ancak bir haberi kaçırdığında fark ediyordu.
  /// Hikâye görüntüleyicide çalışan mekanizmanın aynısı.
  ///
  /// Kendiliğinden ilerleme DURDUĞUNDA (bir tam tur sonrası) denetleyici de
  /// duruyor ve nokta dolu kalıyor — "artık dönmüyor" bunu söylüyor.
  late final AnimationController _ilerleme;
  int _current = 0;
  bool _isHovered = false;

  /// Kaç kez kendiliğinden ilerledi. Bir tam turdan sonra duruyor.
  int _advances = 0;

  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _pc = PageController();
    _ilerleme = AnimationController(vsync: this, duration: _kAdvanceInterval);
    _startTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Öncelikli yükleme: hero görseli sayfanın en görünür öğesi. İlk iki
    // slaytı önden yükle ki manşet boyanırken görsel hazır olsun.
    if (_precached) return;
    _precached = true;
    for (final a in widget.headlines.take(2)) {
      final p = NewsArticleImage.providerFor(a.imageUrl);
      if (p != null) precacheImage(p, context);
    }
  }

  /// Manşet şu anda ekranda mı?
  ///
  /// Kart görünmüyorken ilerlemek, okuyucu aşağıdaki bölümlere bakarken
  /// manşetin arkasından dönmesi demekti; yukarı döndüğünde gördüğü haber
  /// gitmiş oluyordu. Sayaç dönmeye devam ediyor, yalnızca ilerletmiyor.
  bool _isOnScreen() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return false;

    final top = box.localToGlobal(Offset.zero).dy;
    final height = box.size.height;
    if (height <= 0) return false;

    final screenHeight = MediaQuery.of(context).size.height;
    final visible = math.min(top + height, screenHeight) - math.max(top, 0.0);
    // Yarısından fazlası görünüyorsa "okuyucunun gözü önünde" sayılıyor.
    return visible >= height * 0.5;
  }

  void _startTimer() {
    _timer?.cancel();
    _advances = 0;
    _ilerleme
      ..reset()
      ..forward();
    _timer = Timer.periodic(_kAdvanceInterval, (_) {
      if (!mounted) return;
      if (!_isOnScreen()) return;

      final total = widget.headlines.length;
      if (total <= 1) {
        _stopTimer();
        return;
      }

      final next = (_current + 1) % total;
      _pc.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
      _ilerleme
        ..reset()
        ..forward();

      // Bir tam turdan sonra duruyor. Manşet sonsuza kadar dönen bir pano
      // değil; her başlığı bir kez gösterip ilk karta dönerek duruyor, en
      // güçlü haber ekranda kalıyor. Okuyucu isterse oklarla/kaydırarak
      // kendisi geziyor.
      _advances++;
      if (_advances >= total) _stopTimer();
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    // Dolu bırakılıyor: yarım bir çubuk "birazdan geçecek" der, oysa
    // geçmeyecek.
    _ilerleme.value = 1.0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ilerleme.dispose();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.headlines.length;
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < _kDesktopBreakpoint;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AspectRatio(
            aspectRatio: 1.44, // 16/9'dan daha uzun, %25 uzatılmış
            child: ClipRRect(
              borderRadius: isMobile ? BorderRadius.zero : BorderRadius.circular(4),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // ── PageView ────────────────────────────────────────────────
                  NotificationListener<UserScrollNotification>(
                    onNotification: (notification) {
                      _stopTimer();
                      return false; // Let the scroll propagate
                    },
                    child: Listener(
                      onPointerDown: (_) => _stopTimer(),
                      child: ScrollConfiguration(
                        behavior: AppScrollBehavior(),
                        child: PageView.builder(
                          controller: _pc,
                          itemCount: total,
                          onPageChanged: (i) => setState(() => _current = i),
                          itemBuilder: (context, index) {
                            final article = widget.headlines[index];
                            return _HeadlineSlide(article: article, dar: isMobile);
                          },
                        ),
                      ),
                    ),
                  ),

                  // ── Sol / Sağ Manuel Oklar ──────────────────────────────
                  if (!isMobile && total > 1) ...[
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 250),
                      left: _isHovered ? 16 : -50,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _CarouselArrowButton(
                          icon: Icons.chevron_left,
                          onTap: () {
                            _stopTimer();
                            final prev = (_current - 1 + total) % total;
                            _pc.animateToPage(
                              prev,
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                            );
                          },
                        ),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 250),
                      right: _isHovered ? 16 : -50,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _CarouselArrowButton(
                          icon: Icons.chevron_right,
                          onTap: () {
                            _stopTimer();
                            final next = (_current + 1) % total;
                            _pc.animateToPage(
                              next,
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Nokta göstergeleri
          if (total > 1)
            _PageDotsIndicator(
              current: _current,
              total: total,
              ilerleme: _ilerleme,
              onDotTapped: (index) {
                _stopTimer();
                _pc.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                );
              },
            ),
        ],
      ),
    );
  }
}

// ─── Tek bir manşet slaytı ────────────────────────────────────────────────
class _HeadlineSlide extends StatelessWidget {
  final NewsArticle article;

  /// Dar ekran (< contentWide). Yalnız burada [NewsArticle.mobilBaslik]
  /// (İngilizcede [NewsArticle.mobilBaslikEn]) doluysa uzun başlığın yerine
  /// geçer; masaüstü hep tam başlığı gösterir.
  final bool dar;

  const _HeadlineSlide({required this.article, this.dar = false});

  @override
  Widget build(BuildContext context) {
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final kisa = (isEn ? article.mobilBaslikEn : article.mobilBaslik)?.trim();
    final tam = (isEn && article.titleEn != null && article.titleEn!.isNotEmpty)
        ? article.titleEn!
        : article.title;
    final title = (dar && kisa != null && kisa.isNotEmpty) ? kisa : tam;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: MergeSemantics(
        child: GestureDetector(
          onTap: () => pushScreen(context, ArticleDetailScreen(article: article),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Tek Görsel: Kutuyu tam dolduran, yüksek kaliteli (cover)
              NewsArticleImage(
                imageUrl: article.imageUrl,
                fit: BoxFit.cover,
                isHighQuality: true,
                semanticLabel: title,
              ),

            // Alttan yukarı siyah gradient karartma
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.25, 0.65, 1.0],
                  colors: [
                    Colors.transparent,
                    Color(0x7F000000),
                    Color(0xDD000000),
                  ],
                ),
              ),
            ),

            // Kaynak rozeti + Başlık (Outfit)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.headlineHome(context, color: Colors.white).copyWith(
                      shadows: const [
                        Shadow(
                          color: Color(0x88000000),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Görsel üzerinde: kısılmış beyaz, gövdeden geri planda ama
                  // koyu degradede hâlâ okunur.
                  ArticleTimestamp(
                    published: article.createdAt,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ));
  }
}



// ─── Boş durum (headline yoksa) ───────────────────────────────────────────
class _EmptySlot extends StatelessWidget {
  final bool isDark;

  const _EmptySlot({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkGreen : const Color(0xFFEBEAE6),
          borderRadius: BorderRadius.circular(4),
        ),
        alignment: Alignment.center,
        child: Text(
          'Henüz manşet haberi yok',
          style: GoogleFonts.inter(
            color: isDark ? AppColors.wheat : const Color(0xFF888888),
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Yazarlarımız Sütunu (Op-Ed & Mock)
// ═══════════════════════════════════════════════════════════════════════════
class _OpEdColumn extends StatelessWidget {
  final List<NewsArticle> opEds;
  final bool isDark;

  const _OpEdColumn({required this.opEds, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // "Yazarlarımız" başlığı
        Text(
          isEn ? 'OUR COLUMNISTS' : 'YAZARLARIMIZ',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
            color: isDark ? AppColors.creamBackground : AppColors.earthText,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 40,
          height: 3,
          color: isDark ? AppColors.primaryGreen : AppColors.earthText,
        ),
        const SizedBox(height: 16),
        
        // Yazar Listesi — kutu içeriğine oturur (Expanded değil Container):
        // sütun artık karüsel boyuna gerdirilmiyor.
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF161B22) : const Color(0xFFF9F7F1),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isDark ? AppColors.wheat.withOpacity(0.1) : const Color(0xFFEAE3CD),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int index = 0; index < (aiColumnists.length > 3 ? 3 : aiColumnists.length); index++) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: isDark ? AppColors.wheat.withOpacity(0.1) : const Color(0xFFEAE3CD),
                    indent: 16,
                    endIndent: 16,
                  ),
                Builder(builder: (context) {
                  final col = aiColumnists[index];
                  final article = opEds.where((a) => a.sourceName?.trim() == col.name).firstOrNull;
                  return _OpEdCard(columnist: col, article: article, isDark: isDark);
                }),
              ],
              if (aiColumnists.length > 3) ...[
                Divider(
                  height: 1,
                  thickness: 1,
                  color: isDark ? AppColors.wheat.withOpacity(0.1) : const Color(0xFFEAE3CD),
                ),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => pushScreen(context, const AllColumnistsScreen()),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.01),
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(4)),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isEn ? 'View All Columnists' : 'Tüm Yazarları Gör',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark ? AppColors.wheat : AppColors.earthText,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: isDark ? AppColors.wheat : AppColors.earthText,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _OpEdCard extends StatefulWidget {
  final AiColumnist columnist;
  final NewsArticle? article;
  final bool isDark;

  const _OpEdCard({required this.columnist, this.article, required this.isDark});

  @override
  State<_OpEdCard> createState() => _OpEdCardState();
}

class _OpEdCardState extends State<_OpEdCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final col = widget.columnist;
    final article = widget.article;
    final isDark = widget.isDark;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    
    final title = article != null
        ? ((isEn && article.titleEn != null && article.titleEn!.isNotEmpty) ? article.titleEn! : article.title)
        : (isEn ? 'New column in progress…' : 'Yeni yazısı hazırlanıyor…');
    final role = isEn ? col.titleEn : col.titleTr;

    final hoverBgColor = isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.02);
    final nameColor = isDark ? AppColors.primaryGreen : const Color(0xFF1B3B36);
    final roleColor =
        isDark ? AppColors.wheat : AppColors.earthText.withValues(alpha: 0.6);

    return MouseRegion(
      onEnter: (_) { if (hoverPointerLikely) setState(() => _hovered = true); },
      onExit:  (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
            pushScreen(context, AuthorArticleDetailScreen(columnist: col));
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          color: _hovered ? hoverBgColor : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ColumnistAvatar(columnist: col, size: 48, isDark: isDark),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      col.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: nameColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      role,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: roleColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: article != null ? FontWeight.w700 : FontWeight.w400,
                        fontStyle: article != null ? FontStyle.normal : FontStyle.italic,
                        color: isDark ? AppColors.creamBackground : const Color(0xFF2C2C2A),
                        height: 1.3,
                      ),
                    ),
                    if (article != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        isEn ? 'Read article →' : 'Yazıyı oku →',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.wheat : const Color(0xFF888888),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ─── Desktop Drag-to-Scroll Desteği ──────────────────────────────────────
class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}

// ─── Carousel Sol/Sağ Ok Butonu ──────────────────────────────────────────
class _CarouselArrowButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CarouselArrowButton({required this.icon, required this.onTap});

  @override
  State<_CarouselArrowButton> createState() => _CarouselArrowButtonState();
}

class _CarouselArrowButtonState extends State<_CarouselArrowButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _isHovered
                ? Colors.black.withOpacity(0.85)
                : Colors.black.withOpacity(0.5),
            border: Border.all(
              color: Colors.white.withOpacity(_isHovered ? 0.8 : 0.4),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            widget.icon,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }
}

// ─── Carousel Nokta Göstergeleri ──────────────────────────────────────────
class _PageDotsIndicator extends StatelessWidget {
  final int current;
  final int total;
  final ValueChanged<int> onDotTapped;

  /// Etkin noktanın dolma payı — 0 ile 1 arası (Ö10).
  final Animation<double> ilerleme;

  const _PageDotsIndicator({
    required this.current,
    required this.total,
    required this.onDotTapped,
    required this.ilerleme,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = appIsDark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (index) {
        final isActive = index == current;
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => onDotTapped(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: isActive ? 24.0 : 8.0,
              height: 8.0,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: isDark ? Colors.white24 : Colors.black12,
              ),
              // Etkin nokta bir OLUK; içindeki dolgu süreyi gösteriyor.
              // Pasif noktalar eskisi gibi düz.
              child: !isActive
                  ? null
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: AnimatedBuilder(
                        animation: ilerleme,
                        builder: (context, _) => Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            // En az %18: yeni geçilen noktada dolgu sıfırsa
                            // etkin nokta pasiflerden ayırt edilemiyor.
                            widthFactor:
                                0.18 + 0.82 * ilerleme.value.clamp(0.0, 1.0),
                            // heightFactor OLMADAN dolgu görünmüyordu:
                            // FractionallySizedBox çocuğa gevşek yükseklik
                            // veriyor, çocuk da boş bir ColoredBox olduğu
                            // için sıfır piksel yüksekliğe çöküyordu.
                            // Çubuk vardı, yalnızca 0 px yüksekliğindeydi.
                            heightFactor: 1.0,
                            child: const ColoredBox(
                                color: AppColors.primaryGreen),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        );
      }),
    );
  }
}
