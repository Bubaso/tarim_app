import 'package:tarim_app/core/constants/sosyal_hesaplar.dart';
import 'package:tarim_app/core/theme/app_colors.dart';
import 'package:tarim_app/core/theme/brand_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/notification_prefs.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/utils/responsive_breakpoints.dart';
import '../screens/about_screen.dart';
import '../../../../core/utils/fade_page_route.dart';
import '../../../legal/data/legal_documents.dart';
import '../../../legal/presentation/screens/legal_page_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/category_catalog.dart';
import '../screens/category_articles_screen.dart';
import '../screens/weekly_recap_screen.dart';
import '../../../../core/utils/iso_week.dart';

/// Footer'daki bir bağlantı: görünen etiket ve gideceği ekran.
///
/// Eskiden buraya yalnızca `List<String>` geçiliyordu ve altı bağlantının
/// hepsi [AboutScreen]'e gidiyordu. Etiket ile hedefi aynı yerde tutmak,
/// bir bağlantının sessizce yanlış sayfaya gitmesini imkânsız kılar.
typedef _FooterLink = ({String label, Widget target});

_FooterLink _link(String label, Widget target) => (label: label, target: target);

/// Slug'ı bilinen bir yasal belgeye giden bağlantı.
_FooterLink _legalLink(String slug, bool isEn) {
  final doc = legalDocs[slug]!;
  return _link(doc.title(isEn), LegalPageScreen(doc: doc));
}

class PortalFooter extends StatelessWidget {
  final bool isDark;

  const PortalFooter({super.key, required this.isDark});

  List<_FooterLink> _corporateLinks(bool isEn) => [
        _link(isEn ? 'About Us' : 'Hakkımızda', const AboutScreen()),
        _legalLink('kunye', isEn),
        _legalLink('iletisim', isEn),
        // Ayarların ASIL giriş noktası burası. AppBar'daki hesap menüsü
        // yalnızca masaüstünde çıkıyor, oysa kayıtlı cihazların tamamı
        // tarayıcı ve çoğu telefon. Footer üç ekranda birden (ana sayfa,
        // haftalık özet, kategori) ve her ekran boyutunda görünüyor.
        _link(isEn ? 'Notifications & Language' : 'Bildirimler ve Dil',
            const SettingsScreen()),
      ];

  /// Kategori sütunu — alt bilgideki tek GEZİNME sütunu.
  ///
  /// [homeCategorySlugs] zaten üst gezinme çubuğunu besliyordu; alt bilgide
  /// karşılığı yoktu. Oysa arama motorundan bir haber sayfasına inen okur
  /// sayfanın sonuna geldiğinde "başka ne var" diye bakıyor ve orada yalnızca
  /// kurumsal/yasal bağlantılar buluyordu — yani siteden çıkış yolu vardı,
  /// içine gitme yolu yoktu.
  List<_FooterLink> _categoryLinks(bool isEn) => [
        for (final slug in homeCategorySlugs)
          if (categoryBySlug(slug) case final k?)
            _link(k.title(isEn), CategoryArticlesScreen(slug: slug, title: k.title(isEn))),
      ];

  List<_FooterLink> _legalLinks(bool isEn) => [
        _legalLink('kullanim-kosullari', isEn),
        _legalLink('gizlilik', isEn),
        _legalLink('cerezler', isEn),
      ];

  /// Bu haftanın özet sayfası.
  ///
  /// [WeeklyRecapScreen] yazılmış ve `/hafta/<slug>` rotası çalışıyor ama
  /// arayüzde ona giden TEK bağlantı bildirim derin bağlantısıydı: push
  /// aboneliği olmayan okur ekranın varlığından haberdar bile olmuyordu.
  /// 18 abone düşünülürse pratikte kimse göremiyordu.
  _FooterLink _weeklyLink(bool isEn) => _link(
        isEn ? "This Week's Recap" : 'Bu Haftanın Özeti',
        WeeklyRecapScreen(week: IsoWeek.of(DateTime.now())),
      );

  @override
  Widget build(BuildContext context) {
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    
    final bgColor = isDark ? AppColors.darkGreen : const Color(0xFFF0F0F0);
    final textColor = isDark ? AppColors.wheat : const Color(0xFF555555);
    final linkColor = isDark ? const Color(0xFFE6EDF3) : AppColors.earthText;
    final dividerColor = isDark ? AppColors.wheat : const Color(0xFFD0D0D0);

    final isDesktop = ResponsiveBreakpoints.isDesktopOrLarger(context);

    return Container(
      width: double.infinity,
      color: bgColor,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 64 : 24,
        vertical: 48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              // Bülten kaydı BURADAN TAŞINDI (A10): artık sayfanın
              // kapanış bloğunda, altbilginin hemen üstünde. Sekiz ekran
              // kaydıran okura "bitti" diyen bir yer gerekiyordu ve
              // bülten daveti oraya ait. İki yerde göstermek davetin
              // kendisini değersizleştirirdi.
              const SizedBox(height: 8),
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: _buildBrand(linkColor, textColor),
                    ),
                    const SizedBox(width: 48),
                    Expanded(
                      flex: 1,
                      child: _buildLinks(context, isEn ? 'Sections' : 'Bölümler', _categoryLinks(isEn), linkColor, textColor),
                    ),
                    Expanded(
                      flex: 1,
                      child: _buildLinks(context, isEn ? 'Corporate' : 'Kurumsal',
                          [..._corporateLinks(isEn), _weeklyLink(isEn)], linkColor, textColor),
                    ),
                    Expanded(
                      flex: 1,
                      child: _buildLinks(context, isEn ? 'Legal' : 'Yasal', _legalLinks(isEn), linkColor, textColor),
                    ),
                    Expanded(
                      flex: 1,
                      child: _buildSocials(isEn, linkColor, textColor,
                          bultenAltta: true),
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBrand(linkColor, textColor),
                    const SizedBox(height: 32),
                    // Dar ekranda kategori sütunu ÜSTTE ve tek başına:
                    // altı kategori iki sütunlu bir satıra sıkıştırıldığında
                    // etiketler ("Bitkisel Üretim") iki satıra kırılıyor.
                    _buildLinks(context, isEn ? 'Sections' : 'Bölümler',
                        _categoryLinks(isEn), linkColor, textColor),
                    const SizedBox(height: 32),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildLinks(context, isEn ? 'Corporate' : 'Kurumsal',
                            [..._corporateLinks(isEn), _weeklyLink(isEn)], linkColor, textColor)),
                        Expanded(child: _buildLinks(context, isEn ? 'Legal' : 'Yasal', _legalLinks(isEn), linkColor, textColor)),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSocials(isEn, linkColor, textColor),
                        const SizedBox(width: 24),
                        Expanded(child: HaftalikBultenKaydi(isDark: isDark)),
                      ],
                    ),
                  ],
                ),
              const SizedBox(height: 48),
              Divider(color: dividerColor),
              const SizedBox(height: 24),
              Text(
                isEn 
                  ? '© 2026 Tarım Portalı — All rights reserved. This site operates in accordance with Turkish media law.'
                  : '© 2026 Tarım Portalı — Tüm hakları saklıdır. Bu site Türkiye medya hukukuna uygun olarak yayın yapmaktadır.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrand(Color titleColor, Color descColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Image.asset(
              'assets/images/logo_tp.png',
              height: 48,
              errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.eco_rounded, color: Colors.green, size: 32),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TARIM PORTALI',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    color: titleColor,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'TARIMIN DOĞRU ADRESİ',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: AppColors.primaryGreen,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Builder(
          builder: (context) {
            final isEn = Localizations.localeOf(context).languageCode == 'en';
            return Text(
              isEn 
                ? 'Turkey\'s most up-to-date and reliable agriculture, livestock, and economy news source. Be the first to learn about industry innovations.'
                : 'Türkiye\'nin en güncel ve güvenilir tarım, hayvancılık ve ekonomi haber kaynağı. Sektördeki yenilikleri ilk siz öğrenin.',
              style: GoogleFonts.inter(
                fontSize: 14,
                height: 1.5,
                color: descColor,
              ),
            );
          }
        ),
      ],
    );
  }

  Widget _buildLinks(BuildContext context, String title, List<_FooterLink> links, Color titleColor, Color linkColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 8),
        ...links.map((link) => InkWell(
              onTap: () => pushScreen(context, link.target),
              // 44 px: dokunma hedefi minimumu. 14 px metin + 12 px boşluk
              // yaklaşık 29 px ediyordu ve telefonda ıskalanıyordu.
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.centerLeft,
                child: Text(
                  link.label,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: linkColor,
                  ),
                ),
              ),
            )),
      ],
    );
  }

  /// Sosyal hesaplar ve — masaüstünde — altındaki bülten daveti.
  ///
  /// BÜLTEN ALTBİLGİYE GERİ DÖNDÜ (kullanıcı, 12 Kasım 2026). 6 Kasım'da
  /// buradan "Günün sonu" bloğuna taşınmıştı; o blok kaldırıldığı için davet
  /// yeniden künyeye ait. Yeri rastgele değil: takip etmeye en yakın duran
  /// okur, haftalık özeti de isteyen okur.
  ///
  /// Masaüstünde logoların ALTINDA, telefonda SAĞINDA — iki yerleşimin
  /// sebebi aynı: dar ekranda alt alta dizilen altbilgi zaten uzun, davet de
  /// alta eklenirse kimse oraya varmıyor; geniş ekranda ise sütun dar, yan
  /// yana sıkışıyorlar.
  Widget _buildSocials(bool isEn, Color titleColor, Color iconColor,
      {bool bultenAltta = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEn ? 'Follow Us' : 'Bizi Takip Edin',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 16),
        // ADRESLER [SosyalHesaplar]'DAN GELİYOR, BURAYA YAZILMIYOR.
        // 5 Aralık 2026'ya kadar burada `https://facebook.com` ve
        // `https://instagram.com` yazıyordu — yani platformların ANA
        // SAYFALARI. Portalın en ucuz takipçi kaynağı, okuru yabancı bir
        // giriş ekranına göndererek kapalı duruyordu.
        //
        // X İKONU KALDIRILDI: hesabımız yok, ikon `x.com` ana sayfasına
        // gidiyordu. Hesap açılınca [SosyalHesaplar.x] doldurulur ve ikon
        // buraya geri eklenir.
        Row(
          children: [
            _SocialIcon(
              icon: BrandIcons.facebook,
              label: 'Facebook',
              color: iconColor,
              url: SosyalHesaplar.facebook,
            ),
            const SizedBox(width: 8),
            _SocialIcon(
              icon: BrandIcons.instagram,
              label: 'Instagram',
              color: iconColor,
              url: SosyalHesaplar.instagram,
            ),
          ],
        ),
        if (bultenAltta) ...[
          const SizedBox(height: 28),
          HaftalikBultenKaydi(isDark: isDark),
        ],
      ],
    );
  }
}

class _SocialIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final String url;

  const _SocialIcon({
    required this.icon,
    required this.label,
    required this.color,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri);
          }
        },
        // 44x44 → erişilebilir dokunma alanı.
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Icon(icon, color: color, size: 20, semanticLabel: label),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  Haftalık bülten kaydı
//
//  E-posta değil, PUSH tabanlı ve YALNIZ haftalık: düğme tarayıcı izni ister ve
//  cihazın `push_tokens.kinds`'ini `['weekly']` yapar. Sabah bülteni ayrı bir
//  kanal (functions/index.js `morningBriefing`) ve izin veren herkese gitmeye
//  devam eder — yalnız-haftalık abone sabahı almaz (kullanıcı kararı).
// ══════════════════════════════════════════════════════════════════════════════

/// Haftalık özet bülteni kaydı.
///
/// Altbilgiden kapanış bloğuna taşındı (A10) ve herkese açık
/// hâle getirildi — iki yerde ayrı kopya tutmak yerine tek sınıf.
class HaftalikBultenKaydi extends ConsumerStatefulWidget {
  final bool isDark;
  const HaftalikBultenKaydi({super.key, required this.isDark});

  @override
  ConsumerState<HaftalikBultenKaydi> createState() => _HaftalikBultenKaydiState();
}

class _HaftalikBultenKaydiState extends ConsumerState<HaftalikBultenKaydi> {
  bool _busy = false;
  String? _result; // null · 'ok' · 'denied'

  Future<void> _subscribe() async {
    if (_busy) return;
    setState(() => _busy = true);
    // Önce diske: `_saveTokenToSupabase` kinds'i diskten okuyor.
    await ref
        .read(notificationPrefsProvider.notifier)
        .setKinds({NotificationKind.weekly});
    final granted =
        await ref.read(notificationServiceProvider).requestPermission();
    if (mounted) {
      setState(() {
        _busy = false;
        _result = granted ? 'ok' : 'denied';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final isDark = widget.isDark;
    final titleColor = isDark ? const Color(0xFFE6EDF3) : AppColors.earthText;
    final bodyColor = isDark ? AppColors.wheat : const Color(0xFF555555);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEn ? 'Weekly Digest' : 'Haftalık Özet Bülteni',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w900,
            fontSize: 18,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isEn
              ? 'The week in agriculture — prices, policy and the stories that mattered — once a week, straight to your device.'
              : 'Haftanın tarımı — fiyatlar, düzenlemeler ve öne çıkan haberler — haftada bir, cihazına.',
          style: GoogleFonts.inter(fontSize: 13, height: 1.5, color: bodyColor),
        ),
        const SizedBox(height: 16),
        if (_result == 'ok')
          Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  size: 18, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Text(
                isEn
                    ? 'Subscribed — the digest arrives every week.'
                    : 'Kaydınız alındı — özet her hafta gelecek.',
                style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: titleColor),
              ),
            ],
          )
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: _busy ? null : _subscribe,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6)),
                ),
                child: Text(
                  isEn ? 'Get the digest' : 'Bülteni Al',
                  style: GoogleFonts.inter(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              if (_result == 'denied') ...[
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    isEn
                        ? 'Permission was blocked — enable notifications in your browser to subscribe.'
                        : 'İzin verilmedi — kaydolmak için tarayıcı bildirimlerine izin verin.',
                    style: GoogleFonts.inter(
                        fontSize: 12, color: AppColors.alertRed),
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}
