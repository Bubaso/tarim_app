// ignore_for_file: deprecated_member_use
import '../../../il/secili_il.dart';
import 'package:tarim_app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:tarim_app/core/theme/app_dark_mode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/widgets/section_container.dart';
import '../../../../core/utils/responsive_breakpoints.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/network/supabase_client.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../../commodities/presentation/widgets/commodity_strip.dart';
import '../../../commodities/providers/commodity_providers.dart';
import '../../../dashboard/presentation/screens/dashboard_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../../data/models/news_article.dart';
import '../../data/category_catalog.dart';
import '../../providers/home_providers.dart';
import '../../../../core/services/notification_service.dart';
import '../widgets/agenda_bento_grid.dart';
import '../widgets/hero_fold.dart';
import '../widgets/news_ticker.dart';
import '../widgets/category_nav_bar.dart';
import '../widgets/portal_sections/cop31_section.dart';
import '../widgets/portal_sections/cop31_rapor_seridi.dart';
import '../widgets/portal_sections/science_reports_dossier.dart';
import '../../../turkuaz_nexus/presentation/widgets/tni_anasayfa_seridi.dart';
import '../widgets/portal_sections/turkey_news_grid.dart';
import '../widgets/portal_sections/world_news_row.dart';
import '../../../../core/utils/fade_page_route.dart';
import '../../../../core/utils/image_fallback_helper.dart';
import 'weather_detail_screen.dart';
import '../widgets/news_search_delegate.dart';
import '../widgets/portal_footer.dart';
import '../../../sergi/presentation/widgets/sergi_bandi.dart';
import '../../../tarladan_paylasim/presentation/widgets/tarladan_bandi.dart';
import '../widgets/yyt_dosyasi_section.dart';
import '../widgets/kisa_kisa_section.dart';
import '../widgets/icymi_section.dart';
import '../../../uzay_tarimi/presentation/widgets/uzay_seridi.dart';
import '../widgets/home_skeleton.dart';
import '../widgets/ios_pwa_prompt.dart';
import '../widgets/notification_prompt_strip.dart';
import '../../../dossiers/presentation/widgets/dossier_strip.dart';
import 'article_detail_screen.dart';
import 'category_articles_screen.dart';
import '../../../../core/utils/string_extensions.dart';
import '../../../stories/presentation/widgets/story_avatar_strip.dart';
import '../../../stories/providers/story_providers.dart';
import '../../../videos/presentation/widgets/video_serit.dart';
import '../../providers/font_scale_provider.dart';
import '../widgets/hava_ikonu.dart';
import '../widgets/sektorel_blok.dart';
import '../../../yapay_zeka/presentation/yz_seridi.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();


  // Bildirim izni artık bloke eden bir diyalogla değil, hero'nun altındaki
  // [NotificationPromptStrip] ile isteniyor.

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    final currentLocale = ref.watch(localeProvider);
    final user = ref.watch(currentUserProvider);
    final isDark = appIsDark;
    final rawNewsAsync = ref.watch(latestArticlesProvider);
    final fontScale = ref.watch(fontScaleProvider);

    final bgColor = isDark ? AppColors.darkGreen : AppColors.creamBackground;

    final appBarBgColor =
        isDark ? const Color(0xFF080B0E) : const Color(0xFFF3F2ED);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(36 + kToolbarHeight + 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NewsTicker(),
            _buildAppBar(
              context: context,
              ref: ref,
              theme: theme,
              localizations: localizations,
              currentLocale: currentLocale,
              isDark: isDark,
              bgColor: appBarBgColor,
              user: user,
            ),
            CategoryNavBar(isDark: isDark),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: rawNewsAsync.when(
                data: (_) {
                  // Yazı boyutu tercihi ANA SAYFAYA DA işliyor.
                  //
                  // Okur detay sayfasında puntoyu büyütüp ana sayfaya
                  // döndüğünde her şey eski boyuna düşüyordu: `fontScale`
                  // yalnızca üç ekranda okunuyor, ana sayfanın hiçbir bölümü
                  // almıyordu. Tercih kalıcı olarak saklandığı için okur
                  // ayarı yaptığını sanıyor, sonucunu göremiyordu.
                  //
                  // Ölçek GÖVDEYE veriliyor, üst çubuğa değil: başlık
                  // yüksekliği sabit yazılmış (`36 + kToolbarHeight + 40`) ve
                  // oradaki yazıyı büyütmek çubuğu taşırırdı. Zaten okurun
                  // büyütmek istediği şey haber metni, gezinme değil.
                  return MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(fontScale)),
                    child: _buildBody(
                      context: context,
                      ref: ref,
                      theme: theme,
                      isDark: isDark,
                      localizations: localizations,
                    ),
                  );
                },
                loading: () => HomeSkeletonLoader(isDark: isDark),
                error: (e, _) => _HomeErrorView(
                  isDark: isDark,
                  onRetry: () => ref.invalidate(latestArticlesProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Responsive yönlendirici ───────────────────────────────────────────────
  Widget _buildBody({
    required BuildContext context,
    required WidgetRef ref,
    required ThemeData theme,
    required bool isDark,
    required AppLocalizations localizations,
  }) {
    final width = MediaQuery.of(context).size.width;

    if (width >= ResponsiveBreakpoints.tabletMax) {
      return _DesktopContent(
        theme: theme,
        isDark: isDark,
        localizations: localizations,
        maxWidth: 1200,
        hPad: 24,
        vPad: 20,
      );
    }
    if (width >= ResponsiveBreakpoints.mobileMax) {
      return _TabletContent(
        theme: theme,
        isDark: isDark,
        localizations: localizations,
      );
    }
    return _MobileContent(
      theme: theme,
      isDark: isDark,
      localizations: localizations,
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────
  AppBar _buildAppBar({
    required BuildContext context,
    required WidgetRef ref,
    required ThemeData theme,
    required AppLocalizations localizations,
    required Locale currentLocale,
    required bool isDark,
    required Color bgColor,
    required User? user,
  }) {
    final isDesktop = ResponsiveBreakpoints.isContentWide(context);

    // We removed the _isSearchExpanded state to directly open showSearch
    // when the user clicks the search icon, enabling true instant search.

    return AppBar(
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1.0,
      shadowColor: isDark ? AppColors.wheat : AppColors.wheat,
      titleSpacing: isDesktop ? NavigationToolbar.kMiddleSpacing : 4,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/logo_tp.png',
            height: isDesktop ? 38 : 32,
            errorBuilder: (context, error, stackTrace) => Icon(
                Icons.eco_rounded,
                color: theme.colorScheme.primary,
                size: isDesktop ? 28 : 24),
          ),
          SizedBox(width: isDesktop ? 8 : 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TARIM PORTALI',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w900,
                    fontSize: isDesktop ? 20 : 17,
                    color: isDark
                        ? AppColors.creamBackground
                        : AppColors.earthText,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'TARIMIN DOĞRU ADRESİ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: isDesktop ? 10 : 8,
                    color: theme.colorScheme.primary,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (isDesktop)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: isDark
                    ? theme.colorScheme.primary.withValues(alpha: 0.15)
                    : theme.colorScheme.primary.withValues(alpha: 0.1),
                foregroundColor:
                    isDark ? AppColors.primaryGreen : AppColors.primaryGreen,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              icon: const Icon(Icons.search_rounded, size: 22),
              label: Text(
                currentLocale.languageCode == 'en' ? 'Search' : 'Ara',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  letterSpacing: 0.5,
                ),
              ),
              onPressed: () {
                showSearch(
                  context: context,
                  delegate: NewsSearchDelegate(
                      ref: ref, isEn: currentLocale.languageCode == 'en'),
                );
              },
            ),
          )
        else
          IconButton(
            icon: Icon(Icons.search_rounded,
                color: isDark ? Colors.white : Colors.black87),
            onPressed: () {
              showSearch(
                context: context,
                delegate: NewsSearchDelegate(
                    ref: ref, isEn: currentLocale.languageCode == 'en'),
              );
            },
          ),
        _LanguageToggle(currentLocale: currentLocale, isDark: isDark),
        if (isDesktop) const SizedBox(width: 4),
        _WeatherChip(isDark: isDark),
        if (isDesktop) ...[
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            icon: Icon(
              user == null
                  ? Icons.account_circle_outlined
                  : Icons.admin_panel_settings_rounded,
              color: isDark ? AppColors.creamBackground : AppColors.earthText,
            ),
            tooltip: 'Hesap Menüsü',
            onSelected: (value) async {
              if (value == 'settings') {
                pushScreen(context, const SettingsScreen());
              } else if (value == 'login') {
                pushScreen(
                  context,
                  const LoginScreen(),
                );
              } else if (value == 'dashboard') {
                pushScreen(
                  context,
                  const DashboardScreen(),
                );
              } else if (value == 'logout') {
                await ref.read(supabaseClientProvider).auth.signOut();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Başarıyla çıkış yapıldı.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            itemBuilder: (context) => [
              // Oturumdan bağımsız: ayarlar okuyucunun kendi tercihleri,
              // editör hesabıyla ilgisi yok.
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.notifications_outlined,
                        color: theme.colorScheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                        currentLocale.languageCode == 'en'
                            ? 'Notifications & Language'
                            : 'Bildirimler ve Dil',
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              if (user == null)
                PopupMenuItem(
                  value: 'login',
                  child: Row(
                    children: [
                      Icon(Icons.login_rounded,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                          currentLocale.languageCode == 'en'
                              ? 'Editor Login'
                              : 'Yazar Girişi',
                          style:
                              GoogleFonts.inter(fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              else ...[
                PopupMenuItem(
                  value: 'dashboard',
                  child: Row(
                    children: [
                      Icon(Icons.admin_panel_settings_rounded,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                          currentLocale.languageCode == 'en'
                              ? 'Dashboard'
                              : 'Yönetim Paneli',
                          style:
                              GoogleFonts.inter(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      const Icon(Icons.logout_rounded,
                          color: Colors.redAccent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                          currentLocale.languageCode == 'en'
                              ? 'Logout'
                              : 'Çıkış Yap',
                          style: GoogleFonts.inter(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
        if (isDesktop) const SizedBox(width: 8),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  İÇERİK LAYOUT SINIFLAR (TAM GENİŞLİK VE TEMİZ İSKELET)
// ═══════════════════════════════════════════════════════════════════════════

// ─── Mobil (< 650px) ─────────────────────────────────────────────────────

class _MobileContent extends ConsumerWidget {
  final ThemeData theme;
  final bool isDark;
  final AppLocalizations localizations;

  const _MobileContent({
    required this.theme,
    required this.isDark,
    required this.localizations,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(latestArticlesProvider);
        ref.invalidate(latestCommodityPricesProvider);
        ref.invalidate(storyFeedProvider);
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const SizedBox(height: 12),
          StoryAvatarStrip(isDark: isDark),
          const SizedBox(height: 8),
          _PortalHeroSection(isDark: isDark),
          IosPwaPrompt(isDark: isDark),
          NotificationPromptStrip(isDark: isDark),
          const SizedBox(height: 28),
          // Şerit "en son okuduklarınız"ın ÜSTÜNDE — masaüstündeki sırayla
          // aynı. O bölüm ilk kez gelen okuyucuda hiç çizilmiyor; altına
          // konduğunda fiyatların yeri okuyucudan okuyucuya kayıyordu.
          CommodityStrip(isDark: isDark, spacing: 28),
          _RecentlyReadSection(isDark: isDark, spacing: 28),
          YYTDosyasiSection(isDark: isDark),
          const SizedBox(height: 28),
          _TurkeyNewsSection(isDark: isDark),
          const SizedBox(height: 28),
          // COP31, "Türkiye'den Haberler"in hemen altında. Boşluğu kendi
          // içinde (sonrasında) taşıyor: 25 Kasım'da bölüm çizilmeyi
          // bıraktığında arada iki boşluk üst üste binmesin.
          Cop31Section(isDark: isDark, spacing: 28),
          // COP31 bölümü 25 Kasım'da kalktı; değerlendirme şeridi
          // aynı yeri beş gün tutuyor. Boşluğu bölüm değil ARTIK O
          // taşıyor — ikisi aynı anda çizilmiyor.
          Cop31RaporSeridi(isDark: isDark, spacing: 28),
          DossierStrip(isDark: isDark, spacing: 28),
          VideoSerit(isDark: isDark, spacing: 28),
          _ScienceAndReportsSection(isDark: isDark),
          const SizedBox(height: 28),
          // UZAYDA TARIM ŞERİDİ — Tarım-Bilim ve Raporlar'ın hemen altında.
          // Komşuluk konuya göre: bilim ve rapor okuyan okur zaten burada.
          // Alçak ve geniş duruyor, akışı kesmiyor; boşluğunu kendi taşıyor.
          const UzaySeridi(spacing: 28),
          // YAPAY ZEKA VE DİJİTAL TARIM ŞERİDİ — Uzayda Tarım'ın hemen altında:
          // bilim ve teknoloji okuyan okurun komşuluğu. Açık zeminli, kendi ızgarasıyla.
          const YzSeridi(spacing: 28),
          // Turkuaz şeridi Dünya ile Sektörler ARASINDA: bölge
          // bölümleri biter, konu bölümleri başlar. Şerit tam o
          // eşikte duruyor ve iki akışı birbirine bağlıyor.
          _WorldNewsSection(isDark: isDark),
          const SizedBox(height: 28),
          const TniAnasayfaSeridi(spacing: 28),
          // Sektörler, Dünya'nın hemen peşinde: bölge bölümlerinden sonra
          // gelen ilk konu bölümü.
          SektorelBlok(isDark: isDark),
          const SizedBox(height: 28),
          IcymiSection(isDark: isDark),
          const SizedBox(height: 28),
          // Kısa haber ikincil haberdir; manşetin üstüne çıkmamalı.
          KisaKisaSection(isDark: isDark, spacing: 28),
          const SizedBox(height: 32),
          // Sayfanın bir sonu olsun (A10): arşiv ve bülten daveti.
          // SERGİ BANDI — sayfanın gerçekten sonunda, kapanış bloğundan
          // sonra, altbilgiden önce. Haber duvarı bitti; okur artık
          // okumuyor, bakıyor. Bant kenardan kenara ve koyu: portalın
          // temasını izlemiyor, kendi salonunu kuruyor.
          // TARLADAN ŞERİDİ — sergi bandından hemen önce. Köşenin TEK
          // kapısı bu; `/tarladan` rotası başka hiçbir yerden bağlı
          // değil. Haber duvarı bitti ama okur hâlâ bilgiye bakıyor;
          // saf görsel dinlenme sergi bandında.
          const TarladanBandi(),
          const SergiBandi(),
          PortalFooter(isDark: isDark),
        ],
      ),
    );
  }
}

// ─── Tablet (650–1100px) ──────────────────────────────────────────────────

class _TabletContent extends ConsumerWidget {
  final ThemeData theme;
  final bool isDark;
  final AppLocalizations localizations;

  const _TabletContent({
    required this.theme,
    required this.isDark,
    required this.localizations,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(latestArticlesProvider);
        ref.invalidate(latestCommodityPricesProvider);
        ref.invalidate(storyFeedProvider);
      },
      child: ListView(
        // Tablet için ölçülü genişlik: 1024–1194 px iPad'de kenardan kenara
        // tek sütun satırları gereğinden uzun oluyordu. Masaüstündeki
        // maxWidth: 1200 deseninin tablet karşılığı.
        padding: const EdgeInsets.symmetric(vertical: 24),
        // BÖLÜMLER TEK TEK LİSTE ÇOCUĞU (denetim E7).
        //
        // Eskiden bütün bölümler TEK bir `Center > ConstrainedBox > Column`
        // çocuğunun içindeydi; `ListView` tembel olsa da tek çocuk tek kutu
        // demek ve Flutter hepsini birlikte ölçüyordu. Masaüstündeki aynı
        // kusurun tablet hâli.
        //
        // Sıra ve boşluklar DEĞİŞMEDİ; `maxWidth: 960` ve yatay dolgu her
        // bölüme ayrı ayrı uygulanıyor, görsel sonuç aynı.
        children: [
          for (final bolum in <Widget>[
        const SizedBox(height: 12),
        StoryAvatarStrip(isDark: isDark, maxItems: 10),
        const SizedBox(height: 8),
        _PortalHeroSection(isDark: isDark),
        IosPwaPrompt(isDark: isDark),
        NotificationPromptStrip(isDark: isDark),
        const SizedBox(height: 36),
        CommodityStrip(isDark: isDark, spacing: 36),
        _RecentlyReadSection(isDark: isDark, spacing: 36),
        YYTDosyasiSection(isDark: isDark),
        const SizedBox(height: 36),
        _TurkeyNewsSection(isDark: isDark),
        const SizedBox(height: 36),
        Cop31Section(isDark: isDark, spacing: 36),
        // COP31 bölümü 25 Kasım'da kalktı; değerlendirme şeridi
        // aynı yeri beş gün tutuyor. Boşluğu bölüm değil ARTIK O
        // taşıyor — ikisi aynı anda çizilmiyor.
        Cop31RaporSeridi(isDark: isDark, spacing: 36),
        DossierStrip(isDark: isDark, spacing: 36),
        VideoSerit(isDark: isDark, spacing: 36),
        _ScienceAndReportsSection(isDark: isDark),
        const SizedBox(height: 36),
        // UZAYDA TARIM ŞERİDİ — Tarım-Bilim ve Raporlar'ın hemen altında.
        // Komşuluk konuya göre: bilim ve rapor okuyan okur zaten burada.
        // Alçak ve geniş duruyor, akışı kesmiyor; boşluğunu kendi taşıyor.
        const UzaySeridi(spacing: 36),
        // YAPAY ZEKA VE DİJİTAL TARIM ŞERİDİ — Uzayda Tarım'ın hemen altında:
        // bilim ve teknoloji okuyan okurun komşuluğu. Açık zeminli, kendi ızgarasıyla.
        const YzSeridi(spacing: 36),
        _WorldNewsSection(isDark: isDark),
        const SizedBox(height: 36),
        const TniAnasayfaSeridi(spacing: 36),
        SektorelBlok(isDark: isDark),
        const SizedBox(height: 36),
        IcymiSection(isDark: isDark),
        const SizedBox(height: 36),
        KisaKisaSection(isDark: isDark, spacing: 36),
        const SizedBox(height: 48),
          ])
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: bolum,
                ),
              ),
            ),
          // SERGİ BANDI — sayfanın gerçekten sonunda, kapanış bloğundan
          // sonra, altbilgiden önce. Haber duvarı bitti; okur artık
          // okumuyor, bakıyor. Bant kenardan kenara ve koyu: portalın
          // temasını izlemiyor, kendi salonunu kuruyor.
          // TARLADAN ŞERİDİ — sergi bandından hemen önce. Köşenin TEK
          // kapısı bu; `/tarladan` rotası başka hiçbir yerden bağlı
          // değil. Haber duvarı bitti ama okur hâlâ bilgiye bakıyor;
          // saf görsel dinlenme sergi bandında.
          const TarladanBandi(),
          const SergiBandi(),
          PortalFooter(isDark: isDark),
        ],
      ),
    );
  }
}

// ─── Desktop / LargeScreen (> 1100px) ────────────────────────────────────

class _DesktopContent extends ConsumerWidget {
  final ThemeData theme;
  final bool isDark;
  final AppLocalizations localizations;
  final double maxWidth;
  final double hPad;
  final double vPad;

  const _DesktopContent({
    required this.theme,
    required this.isDark,
    required this.localizations,
    required this.maxWidth,
    required this.hPad,
    required this.vPad,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // BÖLÜMLER TEK TEK SLIVER ÇOCUĞU (denetim E7).
    //
    // Eskiden on yedi bölümün tamamı TEK `SliverToBoxAdapter` içindeki bir
    // `Column`du. Sliver tek kutu olduğu için Flutter hepsini ilk karede
    // ölçüp yerleştiriyordu: yüzlerce kart, CanvasKit'te metin şekillendirme
    // dâhil. Ölçüm (2 Kasım 2026, canlı): liste sorgusu 6,3. saniyede
    // bitiyor ama geri kalan sağlayıcılar 21,7. saniyede başlıyordu — aradaki
    // on beş saniye bu kurulum. Ekrandaki karşılığı, ana sayfanın yirmi
    // saniye boyunca iskelet kalması.
    //
    // `SliverList` yalnızca görünür olanları kuruyor. Sıra DEĞİŞMEDİ; tek
    // fark her bölümün kendi `Center`+`ConstrainedBox`'ını taşıması —
    // eskiden kuşatan `Column` bir kez sarıyordu, görsel sonuç aynı.
    //
    // Yan etki BİLİNÇLİ: aşağıdaki bölümler verilerini ancak görünür olunca
    // istiyor. Vitrinin tamamını ilk karede indirmenin karşılığı yoktu.
    final bolumler = <Widget>[
        const SizedBox(height: 12),
        StoryAvatarStrip(isDark: isDark, maxItems: 10),
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: _PortalHeroSection(isDark: isDark),
        ),
        IosPwaPrompt(isDark: isDark),
        NotificationPromptStrip(isDark: isDark),
        const SizedBox(height: 40),
        // Manşetin hemen altında, "en son okuduklarınız"ın ÜSTÜNDE.
        // O bölüm ilk kez gelen okuyucuda hiç çizilmiyor; altına
        // konsaydı fiyat şeridinin yeri okuyucudan okuyucuya
        // değişirdi.
        CommodityStrip(isDark: isDark, spacing: 40),
        _RecentlyReadSection(isDark: isDark, spacing: 40),
        Padding(
          padding: const EdgeInsets.only(bottom: 40),
          child: YYTDosyasiSection(isDark: isDark),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 40),
          child: _TurkeyNewsSection(isDark: isDark),
        ),
        // Türkiye bölümünün alt boşluğu COP31'in üstündeki aralığı veriyor;
        // COP31 de kendi altındakini taşıyor. Bölüm kapandığında geriye
        // tek bir 40'lık aralık kalıyor.
        Cop31Section(isDark: isDark, spacing: 40),
        // COP31 bölümü 25 Kasım'da kalktı; değerlendirme şeridi
        // aynı yeri beş gün tutuyor. Boşluğu bölüm değil ARTIK O
        // taşıyor — ikisi aynı anda çizilmiyor.
        Cop31RaporSeridi(isDark: isDark, spacing: 40),
        DossierStrip(isDark: isDark, spacing: 40),
        VideoSerit(isDark: isDark, spacing: 40),
        Padding(
          padding: const EdgeInsets.only(bottom: 40),
          child: _ScienceAndReportsSection(isDark: isDark),
        ),
        // UZAYDA TARIM ŞERİDİ — Tarım-Bilim ve Raporlar'ın hemen altında.
        // Komşuluk konuya göre: bilim ve rapor okuyan okur zaten burada.
        // Alçak ve geniş duruyor, akışı kesmiyor; boşluğunu kendi taşıyor.
        const UzaySeridi(spacing: 40),
        // YAPAY ZEKA VE DİJİTAL TARIM ŞERİDİ — Uzayda Tarım'ın hemen altında:
        // bilim ve teknoloji okuyan okurun komşuluğu. Açık zeminli, kendi ızgarasıyla.
        const YzSeridi(spacing: 40),
        Padding(
          padding: const EdgeInsets.only(bottom: 40),
          child: _WorldNewsSection(isDark: isDark),
        ),
        const TniAnasayfaSeridi(spacing: 40),
        // Üç ayrı sektörel bölüm TEK bloğa indi (Ö3): telefonda 2,4 ekran
        // 0,9 ekrana iniyor, içerik azalmıyor. Ayrıntı sektorel_blok.dart.
        // Yeri Dünya'nın peşi: bölge bölümleri biter, konu bölümü başlar.
        Padding(
          padding: const EdgeInsets.only(bottom: 40),
          child: SektorelBlok(isDark: isDark),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 40),
          child: IcymiSection(isDark: isDark),
        ),
        // Boşluğu Padding değil bölümün kendisi yayıyor: kısa haber
        // üretilmemiş bir günde bölüm SizedBox.shrink() dönüyor ve
        // sarmalayan Padding geriye 40 px boşluk bırakırdı.
        KisaKisaSection(isDark: isDark, spacing: 40),
    ];

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
          sliver: SliverList.builder(
            itemCount: bolumler.length,
            itemBuilder: (context, i) => Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: bolumler[i],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
            ),
          ),
        ),
        // SERGİ BANDI — kapanış bloğundan sonra, altbilgiden önce.
        // maxWidth ile sarılmıyor: bant kenardan kenara.
        // TARLADAN ŞERİDİ — sergi bandından hemen önce. Köşenin TEK
        // kapısı bu; `/tarladan` rotası başka hiçbir yerden bağlı değil.
        const SliverToBoxAdapter(child: TarladanBandi()),
        const SliverToBoxAdapter(child: SergiBandi()),
        SliverToBoxAdapter(
          child: PortalFooter(isDark: isDark),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  KÜÇÜK PAYLAŞILAN WIDGET'LAR
// ═══════════════════════════════════════════════════════════════════════════

class _WeatherChip extends ConsumerWidget {
  final bool isDark;

  const _WeatherChip({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weatherAsync = ref.watch(weatherProvider);
    final w = weatherAsync.value;

    if (w != null) {
      // ÇİP ARTIK HAVA DURUMU DEĞİL, TARIMSAL UYARI (Ö7).
      //
      // "9°C" yazmak bir hava durumu sitesinin işi; okur onu zaten başka
      // yerden biliyor. Bir tarım portalında o alanın söylemesi gereken şey
      // don riski, mildiyö ya da tarla işine uygunluk. Veri ZATEN
      // üretiliyordu (`agriculturalWarning`), yalnız anasayfada hiç
      // gösterilmiyordu — yalnızca hava detay ekranına girenler görüyordu.
      //
      // Sıcaklık kaybolmuyor, ikincil bilgi oluyor.
      final uyariVar = w.hasWarning;
      final kisa = w.agriculturalWarningShort.trim();
      final color = uyariVar
          ? (isDark ? const Color(0xFFDDB255) : const Color(0xFF8A6410))
          : (isDark ? const Color(0xFFCCCCCC) : const Color(0xFF444444));

      // Dar ekranda yalnızca ikon + sıcaklık; etiket üst çubuğu taşırırdı.
      final genis = MediaQuery.of(context).size.width >= 1100;

      return InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => pushScreen(
          context,
          WeatherDetailScreen(weather: w),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Emoji DEĞİL ikon: ayrıntı için hava_ikonu.dart (A3).
              Icon(
                uyariVar ? Icons.warning_amber_rounded : havaIkonu(w.iconCode),
                size: 16,
                color: color,
              ),
              const SizedBox(width: 5),
              if (genis && kisa.isNotEmpty) ...[
                Text(
                  kisa,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  width: 3,
                  height: 3,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
              ],
              Text(
                '${w.temperature.toStringAsFixed(0)}°C',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  // Uyarı varken sıcaklık ikincil: asıl bilgi uyarının
                  // kendisi.
                  fontWeight:
                      (genis && kisa.isNotEmpty) ? FontWeight.w500 : FontWeight.w700,
                  color: (genis && kisa.isNotEmpty)
                      ? color.withValues(alpha: 0.78)
                      : color,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  Hata durumu — okura teknik ayrıntı değil, anlaşılır bir mesaj + tekrar dene
// ══════════════════════════════════════════════════════════════════════════════

class _HomeErrorView extends StatelessWidget {
  final bool isDark;
  final VoidCallback onRetry;

  const _HomeErrorView({required this.isDark, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final textColor = isDark ? AppColors.creamBackground : AppColors.earthText;
    final subtleColor = isDark ? AppColors.wheat : const Color(0xFF6B6B6B);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: subtleColor,
            ),
            const SizedBox(height: 16),
            Text(
              isEn ? 'Could not load the news' : 'Haberler yüklenemedi',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isEn
                  ? 'Please check your internet connection and try again.'
                  : 'İnternet bağlantınızı kontrol edip tekrar deneyin.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 14,
                height: 1.45,
                color: subtleColor,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(isEn ? 'Try again' : 'Tekrar dene'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryGreen,
                side: const BorderSide(color: AppColors.primaryGreen),
                // Erişilebilir dokunma alanı (min 44px).
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class _LanguageToggle extends ConsumerWidget {
  final Locale currentLocale;
  final bool isDark;

  const _LanguageToggle({
    required this.currentLocale,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = isDark ? AppColors.wheat : AppColors.earthText;

    return TextButton(
      onPressed: () async {
        ref.read(localeProvider.notifier).toggleLocale();
        // Dil yalnızca arayüzü değil bildirim metnini de belirliyor; cihaz
        // kaydı burada güncellenmezse okuyucu bir sonraki bildirimini eski
        // dilde alırdı (bkz. push_tokens.locale).
        await ref.read(notificationServiceProvider).syncPreferences();
      },
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(2)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.language_rounded, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            currentLocale.languageCode.toUpperCase(),
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  PORTAL SECTIONS (YENİ MİMARİ)
// ═══════════════════════════════════════════════════════════════════════════

class _PortalHeroSection extends ConsumerWidget {
  final bool isDark;
  const _PortalHeroSection({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articles = ref.watch(heroArticlesProvider);
    if (articles.isEmpty) return const SizedBox.shrink();

    // For now we reuse HeroFold but pass only the top hero articles
    return HeroFold(articles: articles);
  }
}

class _TurkeyNewsSection extends ConsumerWidget {
  final bool isDark;
  const _TurkeyNewsSection({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Önizleme: tekilleştirilmiş liste (bkz. homeAllocationProvider).
    // "Daha fazla": tam liste — kategori sayfası eksik haber göstermesin.
    final preview = ref.watch(homeAllocationProvider).turkey;
    if (preview.isEmpty) return const SizedBox.shrink();
    final all = ref.watch(turkeyNewsProvider);

    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final title = isEn ? 'NEWS FROM TURKEY' : 'TÜRKİYE\'DEN HABERLER';

    return Column(
      children: [
        _SectionContainer(
          title: title,
          icon: Icons.location_on_rounded,
          isDark: isDark,
          onSeeAll: all.isNotEmpty
              ? () {
                  pushScreen(
                      context,
                      CategoryArticlesScreen(
                          slug: 'turkiye', title: title, articles: all));
                }
              : null,
          // İL SAYFALARI: seçici bölümün başında; il seçilmişse o ilin son
          // haberleri burada (haber yoksa yalnız "yeni haber yok" satırı).
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IlGirisi(),
              TurkeyNewsGrid(
                articles: preview.take(6).toList(),
                isDark: isDark,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WorldNewsSection extends ConsumerWidget {
  final bool isDark;
  const _WorldNewsSection({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preview = ref.watch(homeAllocationProvider).world;
    if (preview.isEmpty) return const SizedBox.shrink();
    final all = ref.watch(worldNewsProvider);

    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final title = isEn ? 'WORLD NEWS' : 'DÜNYADAN HABERLER';

    return Column(
      children: [
        _SectionContainer(
          title: title,
          icon: Icons.public_rounded,
          isDark: isDark,
          onSeeAll: all.isNotEmpty
              ? () {
                  pushScreen(
                      context,
                      CategoryArticlesScreen(
                          slug: 'dunya', title: title, articles: all));
                }
              : null,
          child: WorldNewsRow(
            articles: preview.take(10).toList(),
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}

class _ScienceAndReportsSection extends ConsumerWidget {
  final bool isDark;
  const _ScienceAndReportsSection({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preview = ref.watch(homeAllocationProvider).science;
    if (preview.isEmpty) return const SizedBox.shrink();
    final all = ref.watch(scienceAndReportsProvider);

    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final title = isEn ? 'SCIENCE & REPORTS' : 'TARIM-BİLİM VE RAPORLAR';

    return Column(
      children: [
        _SectionContainer(
          title: title,
          icon: Icons.science_rounded,
          isDark: isDark,
          onSeeAll: all.isNotEmpty
              ? () {
                  pushScreen(
                      context,
                      CategoryArticlesScreen(
                          slug: 'tarim-bilim', title: title, articles: all));
                }
              : null,
          child: ScienceReportsDossier(
            articles: preview.take(6).toList(),
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}


/// Bölüm başlığı artık `core/widgets/section_container.dart` içinde yaşıyor:
/// emtia şeridi bu dosyanın dışında olduğu halde aynı başlığı kullanıyor.
///
/// Bu dosyada 11 kullanım yeri var; hepsini yeniden adlandırmak, taşımanın
/// görsel bir şey değiştirmediğini kanıtlaması gereken farkı okunmaz hale
/// getirirdi. Takma ad o gürültüyü engelliyor.
typedef _SectionContainer = SectionContainer;

// ═══════════════════════════════════════════════════════════════════════════
//  SON OKUDUKLARINIZ BÖLÜMÜ
// ═══════════════════════════════════════════════════════════════════════════

/// Okuyucunun kendi okuma geçmişi — manşetin hemen altında.
///
/// Şikâyet şuydu: "gördüğüm haberi bir daha bulamıyorum." Manşet sıralaması
/// okunmuş haberi bilinçli olarak geriye itiyor (kendini tekrar etmesin diye);
/// bu şerit o haberin sabit bir adresi oluyor. Sıralama algoritmasına
/// dokunmadan şikâyetin en doğrudan cevabı.
///
/// Manşetin ÜSTÜNE değil ALTINA konuyor: ana sayfanın işi önce yeni haberi
/// göstermek. Geçmiş, aranınca bulunan bir şey.
class _RecentlyReadSection extends ConsumerWidget {
  final bool isDark;

  /// Bölümden sonraki boşluk. Bölümün KENDİSİ yayıyor, yerleştiği liste değil:
  /// hiç okunmuş haber yokken (yeni ziyaretçi) geriye tek bir piksel bile
  /// kalmasın, sayfa eskisiyle birebir aynı görünsün diye.
  final double spacing;

  const _RecentlyReadSection({required this.isDark, required this.spacing});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(localeProvider);
    final articles = ref.watch(recentlyReadArticlesProvider);
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    // BOŞKEN GİZLENMİYOR (A9/Ö9).
    //
    // Eskiden boş liste bölümü tamamen kaldırıyordu. İki sonucu vardı:
    // ilk kez gelen okur bu özelliğin VAR OLDUĞUNU hiç öğrenmiyordu ve
    // ikinci ziyaretinde sayfanın düzeni değişmiş gibi görünüyordu —
    // bölüm aniden belirip altındaki her şeyi aşağı itiyordu.
    //
    // Artık yeri sabit: tek satırlık bir davet duruyor. Kural yalnızca
    // KİŞİSEL bölümler için; içerik bölümleri boşken hâlâ gizleniyor
    // (orada gösterilecek bir şey yok, davet edilecek bir şey de).
    if (articles.isEmpty) {
      return Column(
        children: [
          _SectionContainer(
            title: isEn ? 'RECENTLY READ' : 'SON OKUDUKLARINIZ',
            icon: Icons.auto_stories_rounded,
            isDark: isDark,
            kademe: BolumKademesi.yardimci,
            child: Text(
              isEn
                  ? 'Articles you read will collect here.'
                  : 'Okuduğunuz haberler burada birikir.',
              style: GoogleFonts.inter(
                fontSize: 14.5,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
          ),
          SizedBox(height: spacing),
        ],
      );
    }

    return Column(
      children: [
        _SectionContainer(
          title: isEn ? 'RECENTLY READ' : 'SON OKUDUKLARINIZ',
          icon: Icons.auto_stories_rounded,
          isDark: isDark,
          kademe: BolumKademesi.yardimci,
          child: SizedBox(
            // Diğer şeritlerden bilerek alçak. Bu bölüm keşif değil geri dönüş
            // için: kart tanınacak kadar büyük, dikkat çekecek kadar değil.
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: articles.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) => SizedBox(
                width: 260,
                child: _RecentlyReadCard(article: articles[i], isDark: isDark),
              ),
            ),
          ),
        ),
        SizedBox(height: spacing),
      ],
    );
  }
}

class _RecentlyReadCard extends StatelessWidget {
  final NewsArticle article;
  final bool isDark;

  const _RecentlyReadCard({required this.article, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final a = article;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final title = (isEn && a.titleEn != null && a.titleEn!.isNotEmpty)
        ? a.titleEn!
        : a.title;

    final bgColor = isDark ? AppColors.darkGreen : Colors.white;
    final borderColor = isDark ? AppColors.wheat : const Color(0xFFE5E5E5);
    final titleColor = isDark ? AppColors.creamBackground : AppColors.earthText;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => pushScreen(context, ArticleDetailScreen(article: a)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          // Yatay düzen: okuyucu bu haberi zaten gördü, büyük görsele ihtiyacı
          // yok — küçük bir küçük resim onu hatırlatmaya yetiyor.
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.horizontal(left: Radius.circular(11)),
                child: SizedBox(
                  width: 80,
                  child: NewsArticleImage(
                    imageUrl: a.imageUrl,
                    fit: BoxFit.cover,
                    semanticLabel: title,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
