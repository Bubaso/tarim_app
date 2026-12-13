// ignore_for_file: deprecated_member_use
import 'dart:async' show Timer;
import '../../../../core/analitik/analitik.dart';
import '../../../../core/analitik/belge.dart';
import 'dart:ui';
import 'package:tarim_app/core/theme/app_colors.dart';
import 'package:tarim_app/core/theme/brand_icons.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:tarim_app/core/utils/hover.dart';
import 'package:tarim_app/core/theme/app_dark_mode.dart';
// `RenderAbstractViewport` — okuma ilerlemesini makale gövdesinin sonuna göre
// ölçmek için; material.dart bunu dışa aktarmıyor.
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/utils/turkce_metin.dart';
import '../../../commodities/presentation/widgets/haber_fiyat_kartlari.dart';
import '../widgets/govde_gorseli.dart';
import '../widgets/govde_tablosu.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/router/app_router.dart';
import '../../data/models/news_article.dart';
import '../widgets/ai_columnists.dart';
import '../../data/read_receipts.dart';
import '../../../../core/utils/image_fallback_helper.dart';
import '../../../../core/theme/app_typography.dart';
import 'package:flutter_html/flutter_html.dart';
import '../widgets/dynamic_chart_widget.dart';
import '../../../../core/utils/fade_page_route.dart';
import '../../../../core/utils/responsive_breakpoints.dart';
import '../../providers/home_providers.dart';
import '../../../../core/services/notification_service.dart';
import '../../providers/font_scale_provider.dart';
import '../widgets/font_size_control_bar.dart';
import '../../../dossiers/presentation/widgets/haber_dosya_seridi.dart';
import '../../../yapay_zeka/presentation/yz_haber_arka_plan.dart';
import '../widgets/next_article_card.dart';
// Künye ERTELİ pakette: ilk yükün JS payı dolu (deploy.sh, JS_TAVAN).
import '../widgets/haber_kunyesi_karti.dart' deferred as kunye_paketi;
import '../../data/models/haber_kunyesi.dart';
import '../widgets/reading_progress_bar.dart';
import '../../../../core/utils/string_extensions.dart';
import '../../../../core/widgets/ana_sayfa_dugmesi.dart';
import '../widgets/category_nav_bar.dart';
import '../../data/category_catalog.dart';
import 'category_articles_screen.dart';
import '../../../stories/presentation/widgets/haber_hikaye_karti.dart';
import '../widgets/bildirim_daveti_karti.dart';
import '../widgets/portal_footer.dart';

// ─── Renk sabitleri ───────────────────────────────────────────────────────
const Color _kAccent      = AppColors.primaryGreen;
const Color _kAccentDark  = AppColors.primaryGreen;
const Color _kBgLight     = AppColors.creamBackground;
const Color _kBgDark      = AppColors.darkGreen;
const Color _kSurfaceDark = Color(0xFF111721);

// ═══════════════════════════════════════════════════════════════════════════
//  ArticleDetailScreen — tam sayfa makale okuma deneyimi
// ═══════════════════════════════════════════════════════════════════════════

class ArticleDetailScreen extends ConsumerStatefulWidget {
  final NewsArticle article;

  /// Önizleme: yayımlanmamış haber (karşıt haber paneli). Okundu işareti,
  /// okunma sayacı ve ölçüm olayı yazılmaz; künye [onizlemeKunyesi]'nden.
  final bool onizleme;
  final HaberKunyesi? onizlemeKunyesi;

  const ArticleDetailScreen({
    super.key,
    required this.article,
    this.onizleme = false,
    this.onizlemeKunyesi,
  });

  @override
  ConsumerState<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends ConsumerState<ArticleDetailScreen> {
  late final ScrollController _scrollController;
  bool _isScrolled = false;

  /// Okuma ilerlemesi (0.0–1.0). `setState` yerine bir notifier: kaydırmanın
  /// her karesinde bu ekranı yeniden kurmak, gövdedeki `Html` widget'ının da
  /// makale metnini her karede yeniden ayrıştırması demekti.
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);

  /// Gövdenin son öğesi (`_ShareBar`). İlerleme bunun altına gelindiğinde
  /// %100 olmalı — sayfanın en dibinde değil.
  final GlobalKey _bodyEndKey = GlobalKey();

  // ── Okuma sayacı eşiği ───────────────────────────────────────────────────
  // Sayaç eskiden ekran açılır açılmaz artıyordu: adı "okunma" olan ama
  // aslında "açılma" sayan bir metrik. Başlığa tıklayıp yarım saniyede geri
  // dönen kişi, baştan sona okuyan kişiyle aynı ağırlıktaydı.
  //
  // Yeni ölçüt iki koşulun BİRLİKTE sağlanması:
  //   • gövdenin en az yarısı geçilmiş,
  //   • ekranda en az [_readDwell] kadar kalınmış.
  //
  // İkisi de gerekli. Yalnız yüzdeye bakmak kısa haberlerde eski davranışa
  // geri dönerdi: tek ekrana sığan gövdede ilerleme ilk karede %100'dür.
  // Yalnız süreye bakmak da yetmez — sekmeyi açık unutmak okuma değildir.
  //
  // Yüzde zaten okuma çubuğu için hesaplanıyor; eşik yeni bir ölçüm getirmiyor,
  // var olan değeri okuyor.
  static const double _readThreshold = 0.5;
  static const Duration _readDwell = Duration(seconds: 10);

  DateTime? _openedAt;
  Timer? _dwellTimer;
  bool _viewCounted = false;

  @override
  void initState() {
    super.initState();
    _openedAt = DateTime.now();
    _scrollController = ScrollController()..addListener(() {
      final isScrolled = _scrollController.offset > 150;
      if (_isScrolled != isScrolled) {
        setState(() {
          _isScrolled = isScrolled;
        });
      }
      _updateProgress();
      _maybeCountRead();
    });

    // İlk karede doğru değerle başla: kaydırma olmadan da (kısa haber, ya da
    // geri dönülüp konumu korunan bir sayfa) çubuk tutarlı olsun.
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateProgress());

    // Kaydırma gerektirmeyen kısa haberde hiç kaydırma olayı doğmaz; eşik
    // yalnızca bu zamanlayıcı sayesinde yeniden değerlendirilir.
    if (widget.onizleme) return;
    _dwellTimer = Timer(_readDwell, _maybeCountRead);

    // "Gördüm" işareti sayaçtan AYRI ve açılışta konuyor. Okuyucu başlığa
    // tıkladığı anda o haber onun için tüketilmiştir; yarısını okumadan çıksa
    // bile manşetin başında durmaya devam etmemeli.
    Future.microtask(() {
      ref.read(readArticlesProvider.notifier).markAsRead(widget.article.id);
      ref.read(notificationServiceProvider).incrementArticleReadCount();
    });
  }

  /// Okuma eşiği aşıldıysa sayacı bir kez artırır.
  void _maybeCountRead() {
    if (_viewCounted || widget.onizleme) return;
    if (_progress.value < _readThreshold) return;
    final openedAt = _openedAt;
    if (openedAt == null) return;
    if (DateTime.now().difference(openedAt) < _readDwell) return;

    // Panelden bakan editör kendi haberinin sayacını şişirmesin. Oturumu açık
    // tek kullanıcı sınıfı yönetim; okuyucu tarafı tamamen anonim.
    if (Supabase.instance.client.auth.currentSession != null) return;

    // Bayrak beklemeden kalkıyor: aşağıdaki asenkron adım sürerken yeni
    // kaydırma olayları gelir ve aynı istek birden çok kez yola çıkardı.
    _viewCounted = true;

    // ── ÖLÇÜM ────────────────────────────────────────────────────────────
    // "Haber okundu" olayı TAM BURADAN çıkıyor: açılıştan değil, yukarıdaki
    // iki koşul birlikte sağlandıktan sonra. Yani Google Ads'in göreceği
    // dönüşüm, portalın kendi okuma tanımıyla birebir aynı — iki ayrı eşik
    // tutmuyoruz.
    //
    // NEDEN UYGULAMADAN. Etiket Yöneticisi bu sitede okumayı kendi başına
    // göremiyor: Flutter/CanvasKit'te belge hiç kaydırılmıyor, uygulama içi
    // gezinme adresi değiştirmiyor ve tutunacak DOM öğesi yok. Ölçüldü
    // (26 Kasım 2026): GTM'in kaydırma, geçmiş ve tıklama tetikleyicilerinin
    // hiçbiri ateşlenmiyor. Sinyali ancak uygulama verebilir.
    //
    // Oturum açmış editör yukarıda zaten elendi; reklam dönüşümü de onun
    // kendi okumasıyla şişmiyor.
    analitikOlay('haber_okundu', {'haber_id': widget.article.id});
    dataLayerOlayi('haber_okundu');

    // `ref` senkron okunuyor — ekran kapandıktan sonra `ref.read` çağrılamaz.
    final repository = ref.read(homeRepositoryProvider);
    ReadReceipts.claim(widget.article.id).then((firstTime) {
      if (firstTime) repository.incrementArticleViewCount(widget.article.id);
    });
  }

  /// İlerlemeyi makale gövdesinin sonuna göre hesaplar.
  ///
  /// `pixels / maxScrollExtent` yanlış olurdu: gövdeden sonra İlgili Haberler
  /// şeridi ve alt boşluk var. Son cümleyi okuyan kişi çubuğu ~%70'te görür,
  /// yani haberin bittiğini anlayamazdı.
  ///
  /// `getOffsetToReveal(box, 1.0)` "hedefin alt kenarı görüş alanının altına
  /// hizalandığında kaydırma kaç piksel olur" değerini verir — tam olarak
  /// "makale bitti" anı. Yazı boyutu değiştikçe gövde uzayıp kısaldığı için
  /// değer önbelleğe alınmıyor, her olayda yeniden hesaplanıyor.
  void _updateProgress() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;

    final renderObject = _bodyEndKey.currentContext?.findRenderObject();
    double end = position.maxScrollExtent;
    if (renderObject is RenderBox && renderObject.hasSize) {
      final viewport = RenderAbstractViewport.maybeOf(renderObject);
      if (viewport != null) {
        end = viewport.getOffsetToReveal(renderObject, 1.0).offset;
      }
    }

    // Gövde tek ekrana sığıyorsa kaydırılacak bir şey yok; çubuğu dolu göster
    // ki kısa haberlerde yarım kalmış izlenimi vermesin.
    if (end <= 0) {
      _progress.value = 1;
      return;
    }
    _progress.value = (position.pixels / end).clamp(0.0, 1.0);
  }

  // ── Tarayıcı sekmesi başlığı ─────────────────────────────────────────────
  // `/haber/<id>` adresine doğrudan girildiğinde başlığı Cloud Function
  // (`functions/index.js`) yazıyor. Ancak uygulama içinden bir habere
  // tıklandığında belge yeniden yüklenmediği için sekme "Tarım Portalı -
  // Tarımın Doğru Adresi"de kalıyordu: on sekme açan okuyucu hangisinin ne
  // olduğunu ayırt edemiyor, yer imi de anlamsız bir adla kaydediliyordu.
  //
  // `initState` yerine burada: `Localizations.localeOf` bir InheritedWidget
  // okur ve dil değiştiğinde bu metot yeniden çalışıp başlığı da çevirir.

  static const String _defaultLabel = 'Tarım Portalı - Tarımın Doğru Adresi';

  /// Marka rengi (`web/index.html` ve `manifest.json` ile aynı).
  static const int _brandColor = 0xFF174E38;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final title = (isEn && widget.article.titleEn != null && widget.article.titleEn!.isNotEmpty)
        ? widget.article.titleEn!
        : widget.article.title;
    _setTabTitle(title);
  }

  @override
  void dispose() {
    // Geri dönüldüğünde ana sayfa kendi başlığını ayarlamıyor; sıfırlamazsak
    // okunmuş haberin başlığı sekmede asılı kalır.
    _setTabTitle(_defaultLabel);
    _dwellTimer?.cancel();
    _scrollController.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _setTabTitle(String label) {
    SystemChrome.setApplicationSwitcherDescription(
      ApplicationSwitcherDescription(label: label, primaryColor: _brandColor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    final isEn   = Localizations.localeOf(context).languageCode == 'en';
    final isDark = appIsDark;
    final fontScale = ref.watch(fontScaleProvider);

    final displayTitle = (isEn && article.titleEn != null && article.titleEn!.isNotEmpty)
        ? article.titleEn!
        : article.title;

    final displayContent = (isEn && article.contentEn != null && article.contentEn!.isNotEmpty)
        ? article.contentEn!
        : article.content;

    // Grafik/tablo verisi de dile göre seçiliyor. İngilizcesi yoksa Türkçesi
    // gösteriliyor: çeviri hattı rakam doğrulamasından geçmeyen grafiği
    // bilerek üretmiyor ve boş bir grafik kutusu, Türkçe bir grafikten kötü.
    final displayChart = (isEn && article.chartDataEn != null && article.chartDataEn!.isNotEmpty)
        ? article.chartDataEn
        : article.chartData;

    // Köşe yazısında ALT BAŞLIK YOK: başlık, sonra doğrudan gövde.
    // Spot bu yazılarda gövdenin ilk paragrafından türetiliyor (§26.3) ve
    // çizilince okur aynı cümleyi iki kez okuyor. Hat tarafında bir tekrar
    // denetimi var (§26.4) ama o yalnızca BİREBİR örtüşmeyi yakalıyor;
    // çeviri ya da kısaltma araya girdiğinde kaçırıyor. Karar ekranda:
    // yazar yazılarında spot hiç çizilmiyor.
    final spotGizli = koseYazisiMi(article.sourceName);
    final displaySpot = spotGizli
        ? ''
        : (isEn && article.spotEn != null && article.spotEn!.isNotEmpty)
            ? article.spotEn!
            : (article.spot ?? article.summary ?? '');

    final displayTakeaways = (isEn && article.keyTakeawaysEn != null && article.keyTakeawaysEn!.isNotEmpty)
        ? article.keyTakeawaysEn!
        : (article.keyTakeaways ?? []);

        
    // ══════════════════════════════════════════════════════════════════
    //  MOBİLYA KURALI — 2 Kasım 2026 denetimi
    // ──────────────────────────────────────────────────────────────────
    //  Kısa haberin sorunu kısa olması değil, UZUN HABERİN KOSTÜMÜNÜ
    //  giymesi. Ölçüm: yayındaki 1.141 haberin 394'ü 150 kelimenin altında
    //  ama 234'ü "tam" olarak sunuluyordu — grafik, "Öne Çıkanlar" ve
    //  "Uzman Görüşü" kutularıyla. 150 kelimelik bir metne üç maddelik
    //  özet kutusu koymak, metni ikinci kez yazmaktır.
    //
    //  Eşik ETİKETE DEĞİL METNE bakıyor: `article_format` null ya da yanlış
    //  olsa bile gövdenin kendi uzunluğu karar veriyor. Etiket 234 kayıtta
    //  düzeltildi ama tek dayanak olmamalı.
    //
    //  Görsel bandına DOKUNULMUYOR: kısa haberde zaten 21:9 çiziliyor ve o
    //  ayrı bir karar.
    // ══════════════════════════════════════════════════════════════════
    final govdeKelime = _kelimeSay(displayContent);
    final kisaHaber = article.isBrief || govdeKelime < 150;

    // "Uzman Görüşü" / "ne anlama geliyor" kutusu HİÇBİR HABERDE
    // ÇİZİLMİYOR (kullanıcı kararı, 2 Kasım 2026). Eşik meselesi değil, kutu
    // tamamen kaldırıldı. Veri (`expert_insight`) veritabanında duruyor;
    // yalnızca gösterilmiyor, yani karar geri alınabilir.
    //
    // "Öne Çıkanlar" gövdenin SONUNA taşındı: okur önce haberi okuyor, özeti
    // sonra görüyor. Başta dururken metni okumadan önce özetliyordu.
    final ozetKutusuGorunsun = !kisaHaber && displayTakeaways.isNotEmpty;
    final grafikGorunsun = !kisaHaber && displayChart != null;

    // GÖVDE İKİYE BÖLÜNÜYOR, GRAFİK ARAYA GİRİYOR (kullanıcı kararı,
    // 2 Kasım 2026: "her türlü grafik haberin içinde dağılsın").
    //
    // Grafik eskiden gövdeden ÖNCE, sabit bir yerdeydi: rakamı tartışan
    // paragraf üç ekran aşağıdayken grafik en üstte duruyordu ve okur ikisini
    // birbirine bağlayamıyordu.
    //
    // Bölme ARA BAŞLIKTAN yapılıyor, yoksa paragraf sınırından; ikisi de
    // yoksa gövde bölünmüyor ve grafik metnin sonuna düşüyor. Rastgele bir
    // karakterden kesmek cümleyi ikiye bölerdi.
    Widget govdeYaz(String h) => Html(
                            data: h,
                            style: {
                              "body": Style(
                                margin: Margins.zero,
                                padding: HtmlPaddings.zero,
                                fontSize: FontSize(AppTypography.bodyBaseFontSize(context) * fontScale),
                                fontFamily: GoogleFonts.lora().fontFamily,
                                color: isDark ? const Color(0xFFCFD8DC) : const Color(0xFF2C2C2A),
                                lineHeight: const LineHeight(1.70),
                              ),
                              "p": Style(
                                margin: Margins.only(bottom: 16),
                              ),
                              "h2": Style(
                                margin: Margins.only(top: 24, bottom: 16),
                                fontFamily: GoogleFonts.outfit().fontFamily,
                                fontSize: FontSize(AppTypography.h2BaseFontSize(context) * fontScale),
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                              // ALINTIDA DİKEY ÇİZGİ YOK (kullanıcı kararı,
                              // 2 Kasım 2026). Ayrımı eğik yazı ve boşluk
                              // taşıyor; sol kenardaki kalın çubuk metni blog
                              // görünümüne sokuyordu.
                              "blockquote": Style(
                                margin: Margins.symmetric(vertical: 16),
                                padding: HtmlPaddings.zero,
                                fontStyle: FontStyle.italic,
                                color: isDark ? AppColors.wheat : AppColors.earthText,
                              ),
                              "table": Style(
                                margin: Margins.symmetric(vertical: 24),
                                width: Width(100, Unit.percent),
                                border: Border.all(color: isDark ? const Color(0xFF2C394B) : const Color(0xFFEEEEEE)),
                              ),
                              "th": Style(
                                padding: HtmlPaddings.all(12),
                                backgroundColor: isDark ? const Color(0xFF1B232E) : const Color(0xFFF8F9FA),
                                fontWeight: FontWeight.bold,
                                border: Border.all(color: isDark ? const Color(0xFF2C394B) : const Color(0xFFEEEEEE)),
                              ),
                              "td": Style(
                                padding: HtmlPaddings.all(12),
                                border: Border.all(color: isDark ? const Color(0xFF2C394B) : const Color(0xFFEEEEEE)),
                              ),
                            },
                            extensions: [
                              // `<img>` DEVRALINIYOR (§31.3). Kullanıcı
                              // eklentileri yerleşiklerden önce deneniyor,
                              // yani `ImageBuiltIn` hiç çalışmıyor. Yerleşik
                              // olan stilin BİRİMİNİ okumuyordu ve gövde
                              // görsellerini 100×0 pikselde çiziyordu —
                              // yani hiç. `"img"` stil girdisi de kaldırıldı;
                              // eklenti varken hiçbir işe yaramaz.
                              // Kapak görseli gövdede de geçiyorsa
                              // ÇİZİLMİYOR — aynı fotoğraf iki kez.
                              GovdeGorseli(kapakUrl: article.imageUrl),
                              // `<table>` DEVRALINIYOR: flutter_html 3 tabloyu
                              // kendisi çizmiyor (govde_tablosu.dart).
                              GovdeTablosu(
                                isDark: isDark,
                                fontSize: AppTypography.bodyBaseFontSize(context) * fontScale,
                                fontFamily: GoogleFonts.lora().fontFamily,
                              ),
                            ],
                          );

    final govdeParcalari = grafikGorunsun
        ? _govdeyiBol(displayContent)
        : <String>[displayContent];

    final formattedDate = DateFormat.yMMMd(isEn ? 'en_US' : 'tr_TR')
        .add_Hm()
        .format(article.createdAt);

    final wordCount = displayContent
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    final readMins = (wordCount / 200).ceil().clamp(1, 99);
    // Kısa haberde okuma süresi yerine biçim etiketi. "1 dk okuma" teknik
    // olarak yanlış değil ama hiçbir şey söylemiyor: 90 kelimelik haber de
    // 200 kelimelik haber de aynı etiketi alıyor. Okuyucunun burada bilmek
    // istediği süre değil, sayfanın neden bu kadar kısa olduğu — kaynağın
    // kendisi kısa, eksik yazılmış bir haber değil.
    final readLabel = article.isBrief
        ? (isEn ? 'in brief' : 'kısa haber')
        : (isEn ? '$readMins min read' : '$readMins dk okuma');

    final hasSource = article.sourceName != null &&
        article.sourceName!.trim().isNotEmpty;

    final bg     = isDark ? _kBgDark  : _kBgLight;
    final onBg   = isDark ? AppColors.creamBackground : AppColors.earthText;
    // Meta bilgisi (tarih, okuma süresi) gövde metninin altında bir katman.
    // Aynı rengi kullanırsa hiyerarşi kaybolur; kısılmış opaklık hem görsel
    // olarak geri çekiyor hem de krem zeminde ~4.8:1 ile WCAG AA'yı geçiyor.
    final subtle = isDark
        ? AppColors.wheat
        : AppColors.earthText.withValues(alpha: 0.70);
    final accent = isDark ? _kAccentDark : _kAccent;

    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop   = screenWidth >= ResponsiveBreakpoints.contentWide;

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ── 16:9 Hero Görseli (Sayfanın en üstünde) ─────────────────
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isDesktop ? 900 : double.infinity,
                    ),
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: isDesktop ? 24 : 0,
                        left: isDesktop ? 24 : 0,
                        right: isDesktop ? 24 : 0,
                      ),
                      child: ClipRRect(
                        borderRadius: isDesktop
                            ? BorderRadius.circular(12)
                            : BorderRadius.zero,
                        child: AspectRatio(
                          // Kısa haberde daha alçak bir bant. 16:9 görsel
                          // telefonda ekranın yarısını kaplıyor; altında iki
                          // paragraf olduğunda sayfa habere değil resme
                          // ayrılmış gibi duruyor. 21:9 aynı görseli kullanır,
                          // yalnızca daha az dikey yer ister.
                          aspectRatio: article.isBrief ? 21 / 9 : 16 / 9,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Tek Görsel: Kutuyu tam dolduran, yüksek kaliteli (cover)
                              NewsArticleImage(
                                imageUrl: article.imageUrl,
                                fit: BoxFit.cover,
                                isHighQuality: true,
                                semanticLabel: displayTitle,
                              ),
                              // Alt gradient — başlık alanına geçişi yumuşatır
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    stops: [0.55, 1.0],
                                    colors: [Color(0x00000000), Color(0x55000000)],
                                  ),
                                ),
                              ),
                              // GÖRSEL KÜNYESİ — §8.3: atıfsız görsel
                              // yayımlanmaz. Dosya dizisinde bu kural zaten
                              // uygulanıyordu; haber tarafında sütun bile
                              // yoktu (2 Kasım 2026 denetimi).
                              //
                              // Künye GÖRSELİN ÜSTÜNDE, sağ altta: gazetede
                              // alışılmış yer ve orada zaten bir degrade var,
                              // yani okunurluk için ek bir katman gerekmiyor.
                              // Alan boşsa satır HİÇ çizilmiyor — boş bir
                              // "Fotoğraf:" satırı, hiç satır olmamasından
                              // kötü.
                              if ((article.imageCredit ?? '').trim().isNotEmpty)
                                Positioned(
                                  right: 10,
                                  bottom: 8,
                                  child: Text(
                                    '${isEn ? 'Photo' : 'Fotoğraf'}: '
                                    '${article.imageCredit!.trim()}',
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      height: 1.2,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white.withValues(alpha: 0.82),
                                      shadows: const [
                                        Shadow(blurRadius: 3, color: Colors.black54),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ── Makale içeriği ────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 24 : 20,
                        vertical: 36,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Kategori künyesi ────────────────────────────
                          // Okur haberi bitirip "bu kategoride başka ne var"
                          // diyemiyordu: `topic` modelde doluydu,
                          // `categoryTopicSlug` slug'a çeviriyordu, rota da
                          // hazırdı — yalnızca bağlantı yoktu.
                          if ((article.topic ?? '').trim().isNotEmpty) ...[
                            _KategoriKunyesi(
                              topic: article.topic!.trim(),
                              accent: accent,
                              isDark: isDark,
                            ),
                            const SizedBox(height: 14),
                          ],

                          // ── Meta: kaynak + tarih + okuma süresi ──────────
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: _MetaRow(
                                  hasSource:    hasSource,
                                  // Derlemede kaynak adları künyede; burada
                                  // altı yayının adı yan yana dizilmez.
                                  sourceName:   article.isDerleme
                                      ? (isEn ? 'Roundup' : 'Derleme')
                                      : article.sourceName ?? '',
                                  formattedDate: formattedDate,
                                  readLabel:    readLabel,
                                  accent:       accent,
                                  subtle:       subtle,
                                  viewCount:    article.viewCount,
                                ),
                              ),
                              FontSizeControlBar(isDark: isDark),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // ── Başlık (Libre Franklin, H1) ─────────────────────
                          Text(
                            displayTitle,
                            style: AppTypography.headlineDetail(context, color: onBg, scale: fontScale),
                          ),
                          const SizedBox(height: 24),

                          // ── Özet (Spot) ─────────────────────────────
                          if (displaySpot.isNotEmpty) ...[
                            Text(
                              displaySpot,
                              style: AppTypography.deck(
                                context,
                                scale: fontScale,
                                color: isDark
                                    ? const Color(0xFFB0BEC5)
                                    : const Color(0xFF424242),
                              ),
                            ),
                            const SizedBox(height: 28),
                          ],
                          

                          // ── Bölme çizgisi ─────────────────────────────────
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: isDark
                                ? AppColors.wheat
                                : AppColors.wheat,
                          ),
                          const SizedBox(height: 28),


                          // ── Gövde metni (Html) ─────
                          // ── Gövde + grafik ─────────────────────────
                          govdeYaz(govdeParcalari.first),
                          if (grafikGorunsun) ...[
                            const SizedBox(height: 28),
                            DynamicChartWidget(
                                chartData: displayChart,
                                isDark: isDark,
                                accent: accent,
                                isEn: isEn,
                                olcek: fontScale,
                                // Grafiğin kendi kaynağı varsa o (karşıt
                                // haberlerde grafik, haberin rakamlarından
                                // farklı bir kaynağa dayanabiliyor).
                                kunye: (displayChart['source'] is String &&
                                        (displayChart['source'] as String)
                                            .trim()
                                            .isNotEmpty)
                                    ? '${isEn ? 'Source' : 'Kaynak'}: ${displayChart['source']}'
                                    : grafikKunyesi(article.figures, isEn)),
                            const SizedBox(height: 28),
                            if (govdeParcalari.length > 1)
                              govdeYaz(govdeParcalari[1]),
                          ],
                          // ── Öne Çıkanlar — GÖVDENİN SONUNDA ────────
                          if (ozetKutusuGorunsun) ...[
                            const SizedBox(height: 36),
                            _KeyTakeawaysBox(
                                takeaways: displayTakeaways,
                                isEn: isEn,
                                isDark: isDark,
                                accent: accent),
                          ],
                          

                          // ── Künye: kaynak ve aynı haberi verenler (Faz 3) ──
                          // Eski "Orijinal Kaynağa Git" düğmesinin yerinde;
                          // okurun haberi bitirdiği yer.
                          // Kaynağı olmayan haber de künyeye gidiyor: kendi
                          // araştırma haberimizin kaynakçası oradan geliyor
                          // (karşıt haber K4). Künyesi boş olan kart kendini
                          // gizliyor.
                          ...[
                            const SizedBox(height: 40),
                            _KunyeYeri(
                              onceden: widget.onizlemeKunyesi,
                              haberId: article.id,
                              kaynakAdi: article.sourceName,
                              kaynakUrl: article.sourceUrl,
                              kaynaktaYayin: article.publishedAt,
                              isEn: isEn,
                              accent: accent,
                              onBg: onBg,
                              subtle: subtle,
                            ),
                          ],

                          // ── Etiketler ─────────────────────────────────────
                          if (article.seoKeywords != null &&
                              article.seoKeywords!.isNotEmpty) ...[
                            const SizedBox(height: 36),
                            _KeywordsRow(
                              keywords: article.seoKeywords!,
                              accent: accent,
                              isDark: isDark,
                            ),
                          ],

                          // ── Hikâyelere kapı (T9) ───────────────────────
                          // Bu haberden üretilmiş bir slayt varsa kart
                          // çiziliyor; yoksa widget kendini hiç çizmiyor.
                          const SizedBox(height: 28),
                          HaberHikayeKarti(
                              articleId: article.id, isDark: isDark),

                          // ── Bölümler arası geçiş ───────────────────────
                          //
                          // Şerit haberin BAŞINA değil SONUNA konuldu: üstte
                          // kahraman görselin üzerine binip okumanın önüne
                          // geçerdi. Burada ise okur metni bitirmiş ve
                          // "şimdi nereye" sorusunu soruyor — şeridin
                          // gerçekten işe yaradığı an.
                          const SizedBox(height: 36),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CategoryNavBar(
                              isDark: isDark,
                              aktifSlug: (article.topic ?? '').trim().isEmpty
                                  ? null
                                  : categoryTopicSlug(article.topic!.trim()),
                            ),
                          ),

                          const SizedBox(height: 48),
                          _ShareBar(
                            key: _bodyEndKey,
                            article: article,
                            isDark: isDark,
                            isEn: isEn,
                            accent: accent,
                          ),

                          const SizedBox(height: 56),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // ── Bildirim daveti ───────────────────────────────────────────
              // Gövdenin hemen altı: okuyucu haberi bitirdi, konudan memnun
              // ve "bundan daha var mı" diye bakıyor. Abonelik teklifinin
              // karşılık bulacağı tek an bu. Koşullar tutmuyorsa (iki haber
              // okunmamış, izin zaten sorulmuş, davet hakkı dolmuş) hiç
              // çizilmiyor — bkz. NotificationService.shouldShowSoftPrompt.
              SliverToBoxAdapter(
                child: BildirimDavetiKarti(isDark: isDark, isEn: isEn),
              ),

              // ── Bu haberdeki fiyatlar ────────────────────────────────────
              // Okur "buğday yükseldi" haberini okuyor ama rakamı görmek
              // için ana sayfaya dönmek zorunda kalıyordu. Kart o rakamı
              // haberin yanına getiriyor.
              //
              // HER ÜRÜN İÇİN, mazota özel değil: eşleştirme ortak kuraldan
              // geçiyor (`haber_fiyat_eslestirme.dart`). Ek sorgu YOK —
              // kartların verisi zaten şeridin sağlayıcılarında.
              //
              // Eşleşme yoksa hiç çizilmiyor. Ölçüldü: yayındaki 1.791
              // haberin 289'unda (%16) kart çıkıyor.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: HaberFiyatKartlari(
                    anahtarlar: article.seoKeywords,
                    baslik: article.title,
                    isDark: isDark,
                    isEn: isEn,
                  ),
                ),
              ),

              // ── Dosya şeridi ──────────────────────────────────────────────
              // Gövde bitti; okurun ilgisi hâlâ konuda. Elimizde o konuda 28
              // gün emek verilmiş bir dosya varsa en güçlü çağrı budur —
              // "sonraki haber"den de önce geliyor.
              //
              // Eşleşme yoksa hiç çizilmiyor ve düzen hiç değişmiyor.
              SliverToBoxAdapter(
                child: HaberDosyaSeridi(articleId: article.id, isEn: isEn),
              ),

              // ── Yapay Zeka ve Dijital Tarım: haberin arka planı ──────────
              // Haber bölümde bir başlığa bağlıysa o başlığa tek davet. Dosya
              // şeridi çizildiyse bu kart çizilmiyor (tek davet).
              SliverToBoxAdapter(
                child: YzHaberArkaPlanKarti(articleId: article.id, isEn: isEn),
              ),

              // ── Sonraki haber ─────────────────────────────────────────────
              // Gövdeden hemen sonra, İlgili Haberler'den önce: önce tek güçlü
              // çağrı, ardından göz gezdirme şeridi.
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isDesktop ? 24 : 20,
                        0,
                        isDesktop ? 24 : 20,
                        48,
                      ),
                      child: NextArticleCard(
                        currentArticle: article,
                        isEn: isEn,
                        isDark: isDark,
                      ),
                    ),
                  ),
                ),
              ),

              // ── İlgili Haberler bölümü ────────────────────────────────────
              SliverToBoxAdapter(
                child: _RelatedSection(
                  currentArticle: article,
                  isEn:      isEn,
                  isDark:    isDark,
                ),
              ),

              // ── Alt bilgi ─────────────────────────────────────────────────
              // PortalFooter ana sayfa, haftalık özet ve kategori ekranında
              // vardı; haber detayında YOKTU. Oysa arama motorundan gelen
              // okuyucu siteye ana sayfadan değil doğrudan /haber/:id'den
              // iniyor — yani sitenin künyesine, iletişimine, yasal
              // sayfalarına ve bildirim ayarlarına ulaşabileceği tek yüzey
              // tam da burada eksikti. Okur haberi bitirip aşağı indiğinde
              // sayfanın sonu geliyordu ve gidecek yer kalmıyordu.
              //
              // Alttaki 48 px boşluk kaldırıldı: alt bilgi kendi iç
              // boşluğunu taşıyor, ikisi üst üste gelince bant gereksiz
              // uzuyordu.
              SliverToBoxAdapter(child: PortalFooter(isDark: isDark)),
            ],
          ),
          
          // ── Modern Dinamik AppBar ─────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top,
                left: 8,
                right: 16,
              ),
              height: MediaQuery.of(context).padding.top + kToolbarHeight,
              decoration: BoxDecoration(
                color: _isScrolled ? bg.withValues(alpha: 0.98) : Colors.transparent,
                boxShadow: _isScrolled
                    ? [
                        BoxShadow(
                          color: isDark ? Colors.black45 : Colors.black12,
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        )
                      ]
                    : [],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Geri Butonu
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.only(left: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isScrolled
                          ? Colors.transparent
                          : (isDark ? const Color(0xAA0C1015) : const Color(0xAAFAF9F6)),
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 19,
                        color: _isScrolled
                            ? onBg
                            : (isDark ? Colors.white : AppColors.earthText),
                      ),
                      onPressed: () => popScreen(context),
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    ),
                  ),
                  // Ana sayfa — yalnızca 2. basamaktan itibaren. Haberden
                  // habere ya da kategoriden habere gelen okur için geri
                  // tuşu artık ana sayfaya götürmüyor.
                  AnaSayfaIkonu(
                    esigiSina: true,
                    renk: _isScrolled
                        ? onBg
                        : (isDark ? Colors.white : AppColors.earthText),
                  ),
                  const SizedBox(width: 12),
                  // Dinamik Başlık
                  Expanded(
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      offset: _isScrolled ? Offset.zero : const Offset(0, 0.5),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        opacity: _isScrolled ? 1.0 : 0.0,
                        child: Text(
                          displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headlineCard(context, color: onBg),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),

          // ── Okuma ilerleme çizgisi ────────────────────────────────────────
          // AppBar'ın alt kenarına oturur; Stack'te ondan sonra geldiği için
          // gölgenin üstünde kalır.
          Positioned(
            top: MediaQuery.of(context).padding.top +
                kToolbarHeight -
                ReadingProgressBar.height,
            left: 0,
            right: 0,
            child: ReadingProgressBar(
              progress: _progress,
              accent: AppColors.wheat,
              visible: _isScrolled,
            ),
          ),
        ],
      ),
    );
  }
}


// ═══════════════════════════════════════════════════════════════════════════
//  Meta satırı: Kaynak etiketi + tarih + okuma süresi
// ═══════════════════════════════════════════════════════════════════════════

class _MetaRow extends StatelessWidget {
  final bool hasSource;
  final String sourceName;
  final String formattedDate;
  final String readLabel;
  final Color accent;
  final Color subtle;
  final int viewCount;

  const _MetaRow({
    required this.hasSource,
    required this.sourceName,
    required this.formattedDate,
    required this.readLabel,
    required this.accent,
    required this.subtle,
    this.viewCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (hasSource)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Text(
              sourceName.toTurkishUpperCase(),
              style: GoogleFonts.inter(
                color: accent,
                fontWeight: FontWeight.w800,
                fontSize: AppTypography.minLabelSize,
                letterSpacing: 0.8,
              ),
            ),
          ),
        Text(
          '$formattedDate  •  $readLabel',
          style: GoogleFonts.inter(
            color: subtle,
            fontSize: 11,
          ),
        ),
        if (viewCount > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Okunma sayacı ayrı bir vurgu rengi hak etmiyor; meta satırının
              // geri kalanıyla aynı katmanda.
              Icon(Icons.local_fire_department_rounded, color: accent, size: 14),
              const SizedBox(width: 4),
              Text(
                '$viewCount',
                style: GoogleFonts.inter(
                  color: accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  SEO Etiketleri
// ═══════════════════════════════════════════════════════════════════════════

class _KeywordsRow extends StatelessWidget {
  final List<String> keywords;
  final Color accent;
  final bool isDark;

  const _KeywordsRow({
    required this.keywords,
    required this.accent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final chipBg = isDark ? AppColors.wheat : const Color(0xFFEBE3D5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          // Başlık ne yapılacağını SÖYLÜYOR. "ETİKETLER" bir ad; okur
          // bunun tıklanabilir olduğunu çıkaramıyordu (kullanıcı gözlemi).
          Localizations.localeOf(context).languageCode == 'en'
              ? 'SEARCH THE ARCHIVE BY TAG'
              : 'ETİKETE TIKLAYIN, ARŞİVİ TARAYIN',
          style: GoogleFonts.inter(
            fontSize: AppTypography.minLabelSize,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: isDark ? AppColors.wheat : const Color(0xFF888888),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: keywords.map((kw) {
            // ÇİPLER ARTIK TIKLANIYOR (denetim M4/E4).
            //
            // Eskiden düz `Container` + `Text`ti: ne `onTap` ne `InkWell`.
            // `seo_keywords` 1.000 haberin 984'ünde dolu ve ekranda yer
            // kaplıyordu ama hiçbir yere götürmüyordu — ölü süs, boş süsten
            // kötü.
            //
            // Slug istemcide `etiketSlug` ile, eşleştirme sunucuda
            // `etiket_slug` ile yapılıyor; ikisi birebir aynı olmak zorunda.
            // Etiketin özgün hâli `extra` ile taşınıyor: adresten gelen slug
            // Türkçe harfleri geri veremez.
            final slug = etiketSlug(kw);
            // Çipin TIKLANABİLİR GÖRÜNMESİ gerekiyor; eski hâli düz zemin
            // üstünde metindi ve okur onu rozet sanıyordu. Üç işaret
            // birlikte: belirgin kenarlık, '#' öneki ve sonda ok. Hiçbiri
            // tek başına yeterli sayılmadı — renk zaten tek başına anlam
            // taşımıyor (§3.2).
            final cip = Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: chipBg,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(
                  color: accent.withValues(alpha: isDark ? 0.55 : 0.45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '#$kw',
                    style: GoogleFonts.inter(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(Icons.arrow_forward_rounded,
                      size: 11, color: accent.withValues(alpha: 0.75)),
                ],
              ),
            );
            if (slug.isEmpty) return cip;
            return Semantics(
              button: true,
              label: kw,
              child: InkWell(
                onTap: () => context.push('/etiket/$slug', extra: kw),
                borderRadius: BorderRadius.circular(2),
                child: cip,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Künye yeri — erteli künye paketini indirip çizer
// ═══════════════════════════════════════════════════════════════════════════

class _KunyeYeri extends StatefulWidget {
  final HaberKunyesi? onceden;
  final String haberId;
  final String? kaynakAdi;
  final String? kaynakUrl;
  final DateTime? kaynaktaYayin;
  final bool isEn;
  final Color accent;
  final Color onBg;
  final Color subtle;

  const _KunyeYeri({
    this.onceden,
    required this.haberId,
    required this.kaynakAdi,
    required this.kaynakUrl,
    required this.kaynaktaYayin,
    required this.isEn,
    required this.accent,
    required this.onBg,
    required this.subtle,
  });

  @override
  State<_KunyeYeri> createState() => _KunyeYeriState();
}

class _KunyeYeriState extends State<_KunyeYeri> {
  /// Paket bir kez iner; düşerse sonraki haberde yeniden denenir.
  static Future<void>? _paket;
  late final Future<void> _yuk = _paket ??= kunye_paketi.loadLibrary();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _yuk,
      builder: (context, durum) {
        if (durum.hasError) _paket = null;
        if (durum.connectionState != ConnectionState.done || durum.hasError) {
          return const SizedBox.shrink();
        }
        return kunye_paketi.kunyeKur(
          haberId: widget.haberId,
          kaynakAdi: widget.kaynakAdi,
          kaynakUrl: widget.kaynakUrl,
          kaynaktaYayin: widget.kaynaktaYayin,
          isEn: widget.isEn,
          accent: widget.accent,
          onBg: widget.onBg,
          subtle: widget.subtle,
          cizgi: AppColors.wheat,
          onceden: widget.onceden,
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Sosyal Paylaşım Çubuğu (ShareBar)
// ═══════════════════════════════════════════════════════════════════════════

class _ShareBar extends StatelessWidget {
  final NewsArticle article;
  final bool isDark;
  final bool isEn;
  final Color accent;

  const _ShareBar({
    super.key,
    required this.article,
    required this.isDark,
    required this.isEn,
    required this.accent,
  });

  /// Uygulama web'de yayında değilken (mobil derleme) kullanılacak kök adres.
  static const String _productionOrigin = 'https://tarim-app-2026.web.app';

  String _buildShareUrl() {
    // Web'de sayfanın gerçekten servis edildiği kökü kullanıyoruz; böylece
    // özel alan adı, Firebase önizleme kanalı ve localhost'ta da doğru adres
    // üretilir. Yolu router'ın kendi yardımcısı üretiyor: paylaşılan adres ile
    // tanımlı rota birbirinden ayrışamaz.
    final origin = kIsWeb ? Uri.base.origin : _productionOrigin;
    return '$origin${articlePath(article.id)}';
  }

  void _shareNative(BuildContext context) {
    final url = _buildShareUrl();
    // Marka adı metnin İÇİNDE. WhatsApp'ta iletilen mesajlarda bağlantı
    // önizlemesi çoğu zaman oluşmuyor; önizleme yoksa okuyucuya ulaşan tek
    // şey başlık ile çıplak bir adres oluyor ve kaynağın adı kayboluyor.
    final text = isEn
        ? '${article.title}\n$url\n— Tarım Portalı'
        : '${article.title}\n$url\n— Tarım Portalı';
        
    final box = context.findRenderObject() as RenderBox?;
    try {
      Share.share(
        text,
        sharePositionOrigin: box != null ? box.localToGlobal(Offset.zero) & box.size : null,
      );
    } catch (e) {
      // Fallback if native share is unavailable (e.g., unsupported Web environment)
      _copyToClipboard(context);
    }
  }

  void _copyToClipboard(BuildContext context) {
    final url = _buildShareUrl();
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isEn ? 'Link copied to clipboard!' : 'Bağlantı panoya kopyalandı!'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _shareToWhatsApp() async {
    final url = _buildShareUrl();
    final text = isEn 
        ? '${article.title} - $url' 
        : '${article.title} - $url';
        
    final whatsappAppUrl = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(text)}');
    final whatsappWebUrl = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(text)}');
    
    try {
      if (await canLaunchUrl(whatsappAppUrl)) {
        await launchUrl(whatsappAppUrl);
      } else {
        await launchUrl(whatsappWebUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  void _shareToTwitter() async {
    final url = _buildShareUrl();
    final text = article.title;
    final twitterUrl = Uri.parse('https://twitter.com/intent/tweet?text=${Uri.encodeComponent(text)}&url=${Uri.encodeComponent(url)}');
    try {
      if (await canLaunchUrl(twitterUrl)) {
        await launchUrl(twitterUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  void _shareToLinkedIn() async {
    final url = _buildShareUrl();
    final linkedInUrl = Uri.parse('https://www.linkedin.com/sharing/share-offsite/?url=${Uri.encodeComponent(url)}');
    try {
      if (await canLaunchUrl(linkedInUrl)) {
        await launchUrl(linkedInUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final label = isEn ? 'SHARE THIS ARTICLE' : 'BU HABERİ PAYLAŞ';
    final headerColor = isDark ? AppColors.creamBackground : AppColors.earthText;
    final iconColor = isDark ? Colors.white70 : Colors.black87;
    final bgColor = isDark ? AppColors.darkGreen : const Color(0xFFF5F5F5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: headerColor,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            // Sistem eylemleri — Material ikonları burada doğru dil.
            _ShareButton(
              icon: Icon(Icons.share_rounded, size: 22, color: iconColor),
              bgColor: bgColor,
              onTap: () => _shareNative(context),
              tooltip: isEn ? 'Share' : 'Paylaş',
            ),
            _ShareButton(
              icon: Icon(Icons.copy_rounded, size: 22, color: iconColor),
              bgColor: bgColor,
              onTap: () => _copyToClipboard(context),
              tooltip: isEn ? 'Copy Link' : 'Kopyala',
            ),
            // Platform butonları — gerçek marka işaretleri.
            _ShareButton(
              icon: const Icon(
                BrandIcons.whatsapp,
                size: 22,
                color: Color(0xFF25D366),
              ),
              bgColor: bgColor,
              onTap: _shareToWhatsApp,
              tooltip: 'WhatsApp',
            ),
            _ShareButton(
              icon: Icon(
                BrandIcons.x,
                size: 20,
                color: isDark ? Colors.white : Colors.black,
              ),
              bgColor: bgColor,
              onTap: _shareToTwitter,
              tooltip: 'X (Twitter)',
            ),
            _ShareButton(
              icon: const Icon(
                BrandIcons.linkedIn,
                size: 20,
                color: Color(0xFF0A66C2),
              ),
              bgColor: bgColor,
              onTap: _shareToLinkedIn,
              tooltip: 'LinkedIn',
            ),
          ],
        ),
      ],
    );
  }
}

class _ShareButton extends StatelessWidget {
  /// Hazır bir ikon widget'ı; rengi ve boyutu çağıran taraf belirler
  /// (marka işaretlerinin optik boyutu Material ikonlardan farklı).
  final Widget icon;
  final Color bgColor;
  final VoidCallback onTap;
  final String tooltip;

  const _ShareButton({
    required this.icon,
    required this.bgColor,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          // 44x44 → erişilebilir dokunma alanı.
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          // Genişliği değişen marka glifleri butonu esnetmesin.
          child: SizedBox(
            width: 24,
            height: 24,
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  İlgili Haberler — yatay kaydırmalı kart şeridi
// ═══════════════════════════════════════════════════════════════════════════

class _RelatedSection extends ConsumerWidget {
  final NewsArticle currentArticle;
  final bool isEn;
  final bool isDark;

  const _RelatedSection({
    required this.currentArticle,
    required this.isEn,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ŞERİT ARTIK PUANLANIYOR, KARIŞTIRILMIYOR (25 Kasım 2026).
    //
    // Eski hâli üç kovaydı ve üçü de karıştırılıyordu: aynı KAYNAKTAN 2
    // haber, aynı KATEGORİDEN 3, kalanı en yeni 20'den rastgele. Kategori
    // dalı hiç çalışmıyordu — `category_id` 1.597 haberin 1.596'sında boş.
    // Ölçüldüğünde önerilerin yalnız %13'ü okunan haberle bir anahtar
    // kelime paylaşıyordu; rastgele seçim beklentisi ~%23'tü.
    //
    // Gerekçeler, ölçümler ve puanlama ilgili_haber.dart başında. Aday
    // havuzu artık en yeni 500 haber değil, arşivin tamamı.
    return ref.watch(ilgiliHaberlerProvider(IlgiliIstek(currentArticle))).when(
      data: (related) {
        if (related.isEmpty) return const SizedBox.shrink();

        final dividerColor =
            isDark ? AppColors.creamBackground : AppColors.earthText;
        final headerColor =
            isDark ? AppColors.creamBackground : AppColors.earthText;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kalın siyah bölme çizgisi
            Container(height: 3, color: dividerColor),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: Text(
                isEn ? 'RELATED STORIES' : 'İLGİLİ HABERLER',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                  color: headerColor,
                ),
              ),
            ),

            // Yatay kaydırmalı kart şeridi
            SizedBox(
              height: 240,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: related.length,
                itemBuilder: (context, i) => Padding(
                  padding: EdgeInsets.only(
                    right: i < related.length - 1 ? 16 : 0,
                  ),
                  child: _RelatedCard(
                    article: related[i],
                    isEn: isEn,
                    isDark: isDark,
                  ),
                ),
              ),
            ),
          ],
        );
      },
      loading: () => _RelatedShimmer(isDark: isDark),
      error: (error, _) => const SizedBox.shrink(),
    );
  }
}

// ─── İlgili haberler yükleme iskeleti ─────────────────────────────────────

class _RelatedShimmer extends StatelessWidget {
  final bool isDark;

  const _RelatedShimmer({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final dividerColor =
        isDark ? AppColors.creamBackground : AppColors.earthText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: 3, color: dividerColor),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: ShimmerPlaceholder(width: 180, height: 22),
        ),
        SizedBox(
          height: 240,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: 4,
            itemBuilder: (_, i) => Padding(
              padding: EdgeInsets.only(right: i < 3 ? 16 : 0),
              child: RelatedCardSkeleton(isDark: isDark),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Tek bir ilgili haber kartı (yatay şerit içinde) ─────────────────────

class _RelatedCard extends StatefulWidget {
  final NewsArticle article;
  final bool isEn;
  final bool isDark;

  const _RelatedCard({
    required this.article,
    required this.isEn,
    required this.isDark,
  });

  @override
  State<_RelatedCard> createState() => _RelatedCardState();
}

class _RelatedCardState extends State<_RelatedCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.article;
    final isEn = widget.isEn;
    final isDark = widget.isDark;

    final title = (isEn && a.titleEn != null && a.titleEn!.isNotEmpty)
        ? a.titleEn!
        : a.title;
    final date = DateFormat.yMMMd(isEn ? 'en_US' : 'tr_TR')
        .format(a.createdAt);

    final cardBg = isDark ? _kSurfaceDark : Colors.white;
    final borderColor = isDark ? AppColors.wheat : AppColors.wheat;
    final accent = isDark ? _kAccentDark : _kAccent;

    return MouseRegion(
      onEnter: (_) { if (hoverPointerLikely) setState(() => _hovered = true); },
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => pushScreen(context, ArticleDetailScreen(article: a),
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 220,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: _hovered ? accent : borderColor,
              width: _hovered ? 1.5 : 1.0,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Görsel (16:9)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: NewsArticleImage(
                  imageUrl: a.imageUrl,
                  fit: BoxFit.cover,
                ),
              ),

              // Metin
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Kaynak etiketi
                      if (a.sourceName != null && a.sourceName!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            a.sourceName!.toTurkishUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: AppTypography.minLabelSize,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: accent,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                      // Başlık
                      Text(
                        title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _hovered
                              ? accent
                              : (isDark
                                  ? AppColors.creamBackground
                                  : AppColors.earthText),
                          height: 1.25,
                        ),
                      ),

                      const Spacer(),

                      // Tarih
                      Text(
                        date,
                        style: GoogleFonts.inter(
                          fontSize: AppTypography.minLabelSize,
                          color: isDark
                              ? AppColors.wheat
                              : const Color(0xFF888888),
                        ),
                      ),
                    ],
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

// ═══════════════════════════════════════════════════════════════════════════
//  Editoryal Bileşenler
// ═══════════════════════════════════════════════════════════════════════════

/// Gövdeyi grafiğin gireceği yerden İKİYE böler.
///
/// Öncelik ara başlık (`<h2>`): bölüm sınırı okurun zaten durduğu yer.
/// Yoksa ortaya en yakın paragraf sınırı. Hiçbiri yoksa tek parça döner ve
/// çağıran grafiği metnin sonuna koyar.
///
/// Kesme noktası HTML ETİKET SINIRINDA: metnin ortasından kesmek açık bir
/// etiketi yarıda bırakır ve `flutter_html` kalan gövdeyi çizemez.
List<String> _govdeyiBol(String html) {
  if (html.trim().isEmpty) return <String>[html];

  final basliklar = RegExp(r'<h2[\s>]', caseSensitive: false)
      .allMatches(html)
      .map((m) => m.start)
      .toList();
  // İlk başlık gövdenin en başındaysa bölme anlamsız — grafik yine en üste
  // düşerdi. İkinciden itibaren bakılıyor.
  for (final k in basliklar) {
    if (k > html.length ~/ 4) {
      return <String>[html.substring(0, k), html.substring(k)];
    }
  }

  final paragraflar = RegExp(r'</p>', caseSensitive: false)
      .allMatches(html)
      .map((m) => m.end)
      .toList();
  if (paragraflar.length >= 2) {
    final orta = paragraflar[(paragraflar.length / 2).floor()];
    return <String>[html.substring(0, orta), html.substring(orta)];
  }
  return <String>[html];
}

/// HTML gövdesindeki kelime sayısı. Mobilya eşikleri bunu kullanıyor.
int _kelimeSay(String html) {
  if (html.isEmpty) return 0;
  final duz = html
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return duz.isEmpty ? 0 : duz.split(' ').length;
}

class _KeyTakeawaysBox extends StatelessWidget {
  final List<String> takeaways;
  final bool isEn;
  final bool isDark;
  final Color accent;

  const _KeyTakeawaysBox({
    required this.takeaways,
    required this.isEn,
    required this.isDark,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? const Color(0xFF161F2C) : const Color(0xFFF9F6F0);
    final borderColor = isDark ? const Color(0xFF2C394B) : const Color(0xFFE5E0D8);
    final textColor = isDark ? AppColors.creamBackground : AppColors.earthText;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.format_list_bulleted_rounded, color: accent, size: 20),
              const SizedBox(width: 8),
              Text(
                isEn ? 'KEY TAKEAWAYS' : 'ÖNE ÇIKANLAR',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...takeaways.map((takeaway) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 7),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        takeaway,
                        style: GoogleFonts.lora(
                          fontSize: 16,
                          height: 1.5,
                          color: textColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

// NOT: "Uzman Görüşü" kutusu 2 Kasım 2026'da KALDIRILDI (kullanıcı kararı:
// "ne anlama geliyor kutusu kesinlikle olmasın hiçbir metinde"). Çizici sınıf
// da silindi; veri `expert_insight` sütununda duruyor, yani karar geri
// alınırsa yalnızca çizici yeniden yazılır.



/// Haberin kategorisine götüren künye satırı.
///
/// Çip değil DÜZ BAĞLANTI biçiminde: hemen altındaki etiket çipleriyle aynı
/// görünseydi okur ikisini aynı şey sanırdı. Etiketler arşivi tarıyor, bu
/// bağlantı bölüme götürüyor.
class _KategoriKunyesi extends StatelessWidget {
  final String topic;
  final Color accent;
  final bool isDark;

  const _KategoriKunyesi({
    required this.topic,
    required this.accent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final slug = categoryTopicSlug(topic);
    final def = categoryBySlug(slug);
    if (def == null) return const SizedBox.shrink();

    return InkWell(
      onTap: () => pushScreen(
        context,
        CategoryArticlesScreen(slug: slug, title: def.title(isEn)),
      ),
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 3,
              height: 13,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              // Ham `toUpperCase()` DEĞİL — "Hayvancılık" → "HAYVANCILIK"
              // ama noktasız I ile bozulurdu (§39.5).
              buyukHarf(topic, isEn),
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: accent,
              ),
            ),
            const SizedBox(width: 5),
            Icon(Icons.chevron_right_rounded, size: 15, color: accent),
          ],
        ),
      ),
    );
  }
}
