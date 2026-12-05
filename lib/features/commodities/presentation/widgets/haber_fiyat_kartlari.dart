import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/fade_page_route.dart';
import '../../../yakit/providers/mazot_providers.dart';
import '../../data/haber_fiyat_eslestirme.dart';
import '../../data/models/commodity_price.dart';
import '../../providers/commodity_providers.dart';
import '../screens/commodity_detail_screen.dart';
import 'commodity_card.dart';

/// Haberin altındaki fiyat kartı — "bu haberin ürünü şu fiyatta".
///
/// NEDEN VAR. Okur "buğday yükseldi" haberini okuyor ama rakamı görmek için
/// ana sayfaya dönmek zorunda. Kart o rakamı haberin yanına getiriyor.
///
/// HER KART İÇİN GEÇERLİ, mazota özel değil: eşleştirme
/// `haber_fiyat_eslestirme.dart`taki ortak kuraldan geçiyor ve şeritteki
/// bütün ürünler (artı mazot) aday.
///
/// EK SORGU YOK. Kartların verisi zaten şeridin sağlayıcılarında; bu widget
/// onları okuyor. Haber sayfası bu yüzden tek bir istek bile eklemiyor.
///
/// EŞLEŞME YOKSA HİÇ ÇİZİLMİYOR — dosya şeridiyle aynı ilke. Ölçüldü:
/// 1.791 yayındaki haberin 289'unda (%16) kart çıkıyor; kalan %84'te hiçbir
/// şey yok, doğrusu da bu.
class HaberFiyatKartlari extends ConsumerWidget {
  const HaberFiyatKartlari({
    super.key,
    required this.anahtarlar,
    required this.baslik,
    required this.isDark,
    this.isEn = false,
  });

  /// Haberin `seo_keywords` alanı.
  final List<String>? anahtarlar;

  /// Özel ad vetosu için başlık ("Mısır'da…" ülke, "mısırda…" tahıl).
  final String baslik;

  final bool isDark;
  final bool isEn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ak = anahtarlar;
    if (ak == null || ak.isEmpty) return const SizedBox.shrink();

    final sluglar = haberinFiyatKartlari(ak, baslik);
    if (sluglar.isEmpty) return const SizedBox.shrink();

    final emtia =
        ref.watch(latestCommodityPricesProvider).valueOrNull ?? const [];
    final mazot = ref.watch(mazotKartiProvider).valueOrNull;
    final egriler = ref.watch(commoditySparkProvider).valueOrNull ?? const {};

    final kartlar = <CommodityPrice>[];
    for (final s in sluglar) {
      if (s == kMazotKartSlug) {
        if (mazot != null) kartlar.add(mazot);
        continue;
      }
      for (final p in emtia) {
        if (p.slug == s) {
          kartlar.add(p);
          break;
        }
      }
    }
    // Eşleşme vardı ama fiyat gelmediyse (hat çalışmamış, ürün pasif)
    // bölüm hiç olmamış gibi davranıyor.
    if (kartlar.isEmpty) return const SizedBox.shrink();

    final tema = Theme.of(context);
    final dar = MediaQuery.of(context).size.width < 520;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEn ? 'PRICES IN THIS STORY' : 'BU HABERDEKİ FİYATLAR',
          style: tema.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            color: tema.hintColor,
          ),
        ),
        const SizedBox(height: 10),
        // Kartlar AÇIK geliyor: şeritte kapalı kart "biraz daha kaydır"
        // daveti, burada öyle bir bağlam yok — okur tek bir rakam için
        // dokunmak zorunda kalmamalı.
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final p in kartlar)
              SizedBox(
                width: dar ? double.infinity : 300,
                child: CommodityCard(
                  price: p,
                  egri: egriler[p.slug] ?? const [],
                  isDark: isDark,
                  isExpanded: true,
                  isCompact: dar,
                  onTap: () => _ac(context, p.slug),
                  onOpenDetail: () => _ac(context, p.slug),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _ac(BuildContext context, String slug) {
    // `push`, `go` DEĞİL: `go` yığını sıfırlayıp altındaki sayfayı yok
    // ediyor ve geri dönen okur başa düşüyor.
    // Mazotun ayrıntısı emtia detayı değil: asıl içeriği 82 illik kırılım.
    if (slug == kMazotKartSlug) {
      context.push('/mazot');
      return;
    }
    pushScreen(context, CommodityDetailScreen(slug: slug));
  }
}
