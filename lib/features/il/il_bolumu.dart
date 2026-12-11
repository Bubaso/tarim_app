// İL SAYFALARI · ERTELİ paket.
//
// Anasayfadaki il kartı (seçilmemiş ve seçilmiş hâli), il seçici,
// `/il/<slug>` sayfası ve bildirim düğmesi. İlk yükte yok: `secili_il.dart`
// Türkiye bölümü çizilince indiriyor.
//
// Karar (10 Ara 2026): seçici "Türkiye'den Haberler" bölümünün başında;
// seçince okur anasayfada kalır, ilin son haberleri bölümün başına gelir.
// İl sayfası yalnız haberdir (mazot ve hava ayrı sayfalarda).
//
// Düzeltme (11 Ara 2026, önizleme sonrası): seçici bir metin bağlantısıydı,
// "saklanmış gibi" duruyordu; artık bölümün başında belirgin bir kart. Listede
// yalnız yayımlanmış haberi olan iller var. İl sayfası kategori ekranının
// kopyası değil: kendi başlığı, geri düğmesi, küçük görselli sade liste.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/fade_page_route.dart';
import '../../core/utils/pwa_helper.dart';
import '../../core/utils/responsive_breakpoints.dart';
import '../home/data/models/news_article.dart';
import '../home/presentation/widgets/portal_footer.dart';
import '../home/presentation/widgets/portal_sections/turkey_news_grid.dart';
import '../home/providers/home_providers.dart';
import 'iller.dart';
import 'secili_il.dart';

bool _en(BuildContext c) => Localizations.localeOf(c).languageCode == 'en';

bool _mobil(BuildContext c) =>
    MediaQuery.of(c).size.width < ResponsiveBreakpoints.mobileMax;

String ilSayfasiYolu(String slug) => '/il/$slug';

const _yesil = AppColors.primaryGreen;
const _metin = AppColors.earthText;
final _soluk = AppColors.earthText.withValues(alpha: 0.62);
final _zemin = AppColors.primaryGreen.withValues(alpha: 0.07);
final _cizgi = AppColors.primaryGreen.withValues(alpha: 0.30);

/// Arama için: "IĞDIR", "ığd", "igd" hepsi `igdir` slug'ıyla eşleşsin.
/// `toLowerCase()` Türkçede I → i çeviriyor (ı olmalı); sluga indirgemek
/// iki yazımı da aynı yere götürüyor.
String _sade(String s) {
  const tr = {'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u'};
  final k = s.trim().replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
  return k.split('').map((c) => tr[c] ?? c).join();
}

/// İl başına yayımlanmış haber sayısı. Seçici ve giriş kartı aynı sayıyı
/// okuyor; oturum boyunca bir kez çekiliyor.
final ilOzetiProvider = FutureProvider<Map<String, int>>(
    (ref) => ref.read(homeRepositoryProvider).ilOzeti());

// ─── Ortak parçalar ──────────────────────────────────────────────────────

class _IlRozeti extends StatelessWidget {
  const _IlRozeti({this.boy = 40});
  final double boy;

  @override
  Widget build(BuildContext context) => Container(
        width: boy,
        height: boy,
        decoration: const BoxDecoration(color: _yesil, shape: BoxShape.circle),
        child: Icon(Icons.location_on_rounded,
            color: Colors.white, size: boy * 0.55),
      );
}

// ─── Seçici ──────────────────────────────────────────────────────────────

/// Seçiciyi açar. [secildi] verilirse seçim ona da bildirilir (il sayfası
/// yeni ilin sayfasına geçiyor).
void ilSeciciAc(BuildContext context, {void Function(Il il)? secildi}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => _IlSecici(secildi: secildi),
  );
}

class _IlSecici extends ConsumerStatefulWidget {
  const _IlSecici({this.secildi});
  final void Function(Il il)? secildi;

  @override
  ConsumerState<_IlSecici> createState() => _IlSeciciState();
}

class _IlSeciciState extends ConsumerState<_IlSecici> {
  String _ara = '';

  Future<void> _sec(Il? il) async {
    await ref
        .read(seciliIlProvider.notifier)
        .sec(il == null ? null : (slug: il.slug, ad: il.ad));
    if (!mounted) return;
    Navigator.of(context).pop();
    if (il != null) widget.secildi?.call(il);
  }

  @override
  Widget build(BuildContext context) {
    final isEn = _en(context);
    final secili = ref.watch(seciliIlProvider);
    final ozet = ref.watch(ilOzetiProvider);
    final yukseklik = MediaQuery.of(context).size.height * 0.8;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: yukseklik),
      child: ozet.when(
        loading: () => const SizedBox(
            height: 200, child: Center(child: CircularProgressIndicator())),
        error: (_, __) => SizedBox(
          height: 200,
          child: Center(child: Text(isEn ? 'Could not load.' : 'Yüklenemedi.')),
        ),
        data: (sayilar) {
          // YALNIZ haberi olan iller (kullanıcı kararı, 11 Ara 2026).
          final dolu = kIller.where((i) => (sayilar[i.slug] ?? 0) > 0).toList();
          final konum = ref.watch(activeLocationProvider).name;
          final oneri = dolu.where((i) => i.ad == konum).firstOrNull;
          final q = _sade(_ara);
          final liste =
              q.isEmpty ? dolu : dolu.where((i) => i.slug.contains(q)).toList();

          Widget satir(Il il) {
            final n = sayilar[il.slug] ?? 0;
            final bu = secili?.slug == il.slug;
            return InkWell(
              onTap: () => _sec(il),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                color: bu ? _zemin : null,
                child: Row(children: [
                  Icon(bu ? Icons.check_circle_rounded : Icons.place_outlined,
                      color: _yesil, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(il.ad,
                        style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: bu ? FontWeight.w800 : FontWeight.w600,
                            color: _metin)),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: _zemin, borderRadius: BorderRadius.circular(20)),
                    child: Text(isEn ? '$n news' : '$n haber',
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _yesil)),
                  ),
                ]),
              ),
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Text(isEn ? 'Choose a province' : 'İl seç',
                    style: GoogleFonts.outfit(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _metin)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                    isEn
                        ? 'Provinces with published local news.'
                        : 'Yerel haberi yayımlanmış iller.',
                    style: GoogleFonts.inter(fontSize: 14, color: _soluk)),
              ),
              if (dolu.length > 12)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: isEn ? 'Search province' : 'İl ara',
                      isDense: true,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onChanged: (v) => setState(() => _ara = v),
                  ),
                ),
              if (dolu.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                      isEn
                          ? 'No local news published yet.'
                          : 'Henüz yayımlanmış il haberi yok.',
                      style: GoogleFonts.inter(fontSize: 15, color: _soluk)),
                ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (oneri != null && q.isEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                        child: Text(isEn ? 'YOUR LOCATION' : 'KONUMUNUZ',
                            style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                                color: _soluk)),
                      ),
                      satir(oneri),
                      const Divider(height: 1),
                    ],
                    for (final il in liste) satir(il),
                  ],
                ),
              ),
              if (secili != null)
                Center(
                  child: TextButton(
                    onPressed: () => _sec(null),
                    child: Text(isEn ? 'Clear selection' : 'Seçimi kaldır'),
                  ),
                ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
            ],
          );
        },
      ),
    );
  }
}

// ─── Anasayfa: il kartı ──────────────────────────────────────────────────

/// Türkiye bölümünün başı. İl seçilmemişse davet kartı; seçilmişse o ilin
/// son iki haberi (fazlası "Tüm X haberleri"nde). Hiçbir ilde haber yoksa hiçbir şey çizilmez.
class IlKarti extends ConsumerWidget {
  const IlKarti({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final il = ref.watch(seciliIlProvider);
    final ozet = ref.watch(ilOzetiProvider).valueOrNull;
    if (il != null) return _IlKutusu(il: il);
    if (ozet == null || ozet.values.every((n) => n == 0)) {
      return const SizedBox.shrink();
    }
    return _Davet();
  }
}

class _Davet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isEn = _en(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          _mobil(context) ? 16 : 0, 4, _mobil(context) ? 16 : 0, 24),
      child: Material(
        color: _zemin,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: _cizgi)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => ilSeciciAc(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const _IlRozeti(boy: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isEn ? 'News from your province' : 'İlinin haberleri',
                        style: GoogleFonts.outfit(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: _metin)),
                    const SizedBox(height: 2),
                    Text(
                        isEn
                            ? 'Pick a province to see its local news here.'
                            : 'İlini seç, oradan gelen haberler burada görünsün.',
                        style: GoogleFonts.inter(
                            fontSize: 14, height: 1.35, color: _soluk)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                    color: _yesil, borderRadius: BorderRadius.circular(24)),
                child: Text(isEn ? 'Choose' : 'İl seç',
                    style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _IlKutusu extends ConsumerStatefulWidget {
  const _IlKutusu({required this.il});
  final SeciliIl il;

  @override
  ConsumerState<_IlKutusu> createState() => _IlKutusuState();
}

class _IlKutusuState extends ConsumerState<_IlKutusu> {
  late Future<List<NewsArticle>> _haberler;

  @override
  void initState() {
    super.initState();
    _cek();
  }

  @override
  void didUpdateWidget(_IlKutusu eski) {
    super.didUpdateWidget(eski);
    if (eski.il.slug != widget.il.slug) _cek();
  }

  void _cek() => _haberler = ref
      .read(homeRepositoryProvider)
      .fetchIlHaberleri(widget.il.slug, limit: 2);

  @override
  Widget build(BuildContext context) {
    final isEn = _en(context);
    final n = ref.watch(ilOzetiProvider).valueOrNull?[widget.il.slug];

    final yan = _mobil(context) ? 16.0 : 0.0;
    return FutureBuilder<List<NewsArticle>>(
      future: _haberler,
      builder: (context, s) {
        final liste = s.data ?? const <NewsArticle>[];
        final bitti = s.connectionState == ConnectionState.done;
        return Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Başlık şeridi: ilin adı ve AÇIKÇA bir düğme olan "Değiştir".
              Padding(
                padding: EdgeInsets.symmetric(horizontal: yan),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                  decoration: BoxDecoration(
                    color: _zemin,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _cizgi),
                  ),
                  child: Row(children: [
                    const _IlRozeti(boy: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.il.ad,
                              style: GoogleFonts.outfit(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: _metin)),
                          Text(
                              bitti && liste.isEmpty
                                  ? (isEn ? 'No new stories' : 'Yeni haber yok')
                                  : (isEn ? 'Local news' : 'İl haberleri'),
                              style: GoogleFonts.inter(
                                  fontSize: 13, color: _soluk)),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => ilSeciciAc(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _yesil,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: _yesil),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: Text(isEn ? 'Change' : 'Değiştir',
                          style:
                              GoogleFonts.inter(fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
              ),
              if (!bitti)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (liste.isNotEmpty) ...[
                const SizedBox(height: 20),
                // Kart DEĞİŞTİRİLMEDİ: Türkiye bölümünün kendi ızgarası.
                TurkeyNewsGrid(articles: liste, isDark: false),
                const SizedBox(height: 8),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: yan),
                  child: OutlinedButton(
                    onPressed: () => GoRouter.of(context)
                        .push(ilSayfasiYolu(widget.il.slug)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _yesil,
                      side: BorderSide(color: _cizgi),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                        isEn
                            ? 'All ${widget.il.ad} news${n != null ? ' ($n)' : ''} →'
                            : 'Tüm ${widget.il.ad} haberleri${n != null ? ' ($n)' : ''} →',
                        style: GoogleFonts.inter(
                            fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: yan),
                  child: Divider(height: 1, color: _cizgi),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ─── İl sayfası ──────────────────────────────────────────────────────────

class IlSayfasi extends ConsumerStatefulWidget {
  const IlSayfasi({super.key, required this.slug});
  final String slug;

  @override
  ConsumerState<IlSayfasi> createState() => _IlSayfasiState();
}

class _IlSayfasiState extends ConsumerState<IlSayfasi> {
  static const _sayfaBoyu = 30;
  final _liste = <NewsArticle>[];
  bool _yukleniyor = false;
  bool _ilk = true;
  bool _dahaVar = true;
  bool _hata = false;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  @override
  void didUpdateWidget(IlSayfasi eski) {
    super.didUpdateWidget(eski);
    if (eski.slug != widget.slug) {
      _liste.clear();
      _ilk = true;
      _dahaVar = true;
      _yukle();
    }
  }

  Future<void> _yukle() async {
    if (_yukleniyor || !_dahaVar) return;
    setState(() {
      _yukleniyor = true;
      _hata = false;
    });
    try {
      final gelen = await ref.read(homeRepositoryProvider).fetchIlHaberleri(
          widget.slug,
          offset: _liste.length,
          limit: _sayfaBoyu);
      if (!mounted) return;
      setState(() {
        _liste.addAll(gelen);
        _dahaVar = gelen.length >= _sayfaBoyu;
      });
    } catch (_) {
      if (mounted) setState(() => _hata = true);
    } finally {
      if (mounted) {
        setState(() {
          _yukleniyor = false;
          _ilk = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = _en(context);
    final il = ilBul(widget.slug);
    final n = ref.watch(ilOzetiProvider).valueOrNull?[widget.slug];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          tooltip: isEn ? 'Back' : 'Geri',
          icon: const Icon(Icons.arrow_back_rounded, color: _metin),
          onPressed: () => popScreen(context),
        ),
        titleSpacing: 0,
        title: Text(isEn ? 'Local news' : 'İl haberleri',
            style: GoogleFonts.inter(
                fontSize: 16, fontWeight: FontWeight.w700, color: _metin)),
      ),
      body: il == null
          ? Center(
              child: TextButton(
                onPressed: () => GoRouter.of(context).go('/'),
                child: Text(isEn
                    ? 'Province not found · Home'
                    : 'İl bulunamadı · Anasayfa'),
              ),
            )
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _ortala(_ust(il, n, isEn))),
                if (_ilk)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                else if (_liste.isEmpty)
                  SliverToBoxAdapter(child: _ortala(_bos(il, isEn)))
                else
                  // Kartlar DEĞİŞTİRİLMEDİ: anasayfadaki Türkiye ızgarası,
                  // altışar haberlik gruplar hâlinde.
                  SliverList.builder(
                    itemCount: (_liste.length + 5) ~/ 6,
                    itemBuilder: (context, i) => _ortala(Padding(
                      padding: EdgeInsets.fromLTRB(_mobil(context) ? 0 : 24,
                          i == 0 ? 8 : 0, _mobil(context) ? 0 : 24, 40),
                      child: TurkeyNewsGrid(
                          articles: _liste.skip(i * 6).take(6).toList(),
                          isDark: false),
                    )),
                  ),
                if (!_ilk && (_dahaVar || _hata) && _liste.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: _yukleniyor
                            ? const CircularProgressIndicator()
                            : OutlinedButton(
                                onPressed: _yukle,
                                child: Text(_hata
                                    ? (isEn ? 'Try again' : 'Tekrar dene')
                                    : (isEn ? 'More' : 'Daha fazla')),
                              ),
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: PortalFooter(isDark: false)),
              ],
            ),
    );
  }

  Widget _ortala(Widget c) => Center(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200), child: c),
      );

  Widget _ust(Il il, int? n, bool isEn) {
    final yan = _mobil(context) ? 16.0 : 24.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(yan, 24, yan, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const _IlRozeti(boy: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(il.ad,
                      style: GoogleFonts.outfit(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                          color: _metin)),
                  const SizedBox(height: 2),
                  Text(
                      n == null
                          ? (isEn ? 'Local news' : 'İl haberleri')
                          : (isEn ? '$n stories' : '$n haber'),
                      style: GoogleFonts.inter(fontSize: 15, color: _soluk)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => ilSeciciAc(context,
                    secildi: (yeni) => GoRouter.of(context)
                        .pushReplacement(ilSayfasiYolu(yeni.slug))),
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(isEn ? 'Change province' : 'İl değiştir'),
              ),
              IlBildirDugmesi(il: il),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bos(Il il, bool isEn) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          Icon(Icons.article_outlined, size: 40, color: _soluk),
          const SizedBox(height: 12),
          Text(
              isEn
                  ? 'No stories from ${il.ad} yet.'
                  : '${il.ad} için henüz yayımlanmış haber yok.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 16, color: _metin)),
        ]),
      );
}

// ─── Bildirim düğmesi ────────────────────────────────────────────────────
//
// iPhone ve iPad'de web bildirimi YALNIZ ana ekrana eklenmiş uygulamada
// çalışıyor; tarayıcı sekmesinde izin istemi hiç çıkmıyor. Orada düğme
// bildirim vaat etmez, önce ana ekrana eklemeyi anlatır. Android ve
// masaüstünde yükleme gerekmiyor.

class IlBildirDugmesi extends ConsumerStatefulWidget {
  const IlBildirDugmesi({super.key, required this.il});
  final Il il;

  @override
  ConsumerState<IlBildirDugmesi> createState() => _IlBildirDugmesiState();
}

class _IlBildirDugmesiState extends ConsumerState<IlBildirDugmesi> {
  bool? _takipte;
  bool _islemde = false;

  bool get _iosSekme =>
      kIsWeb && defaultTargetPlatform == TargetPlatform.iOS && !isStandalone();

  @override
  void initState() {
    super.initState();
    NotificationService.takipEdilenIller().then((l) {
      if (mounted) setState(() => _takipte = l.contains(widget.il.slug));
    });
  }

  @override
  void didUpdateWidget(IlBildirDugmesi eski) {
    super.didUpdateWidget(eski);
    if (eski.il.slug != widget.il.slug) {
      NotificationService.takipEdilenIller().then((l) {
        if (mounted) setState(() => _takipte = l.contains(widget.il.slug));
      });
    }
  }

  Future<void> _degistir() async {
    final isEn = _en(context);
    final ac = _takipte != true;
    setState(() => _islemde = true);
    final ok = await ref
        .read(notificationServiceProvider)
        .ilTakibi(widget.il.slug, ac);
    if (!mounted) return;
    setState(() {
      _islemde = false;
      if (ok) _takipte = ac;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(!ok
          ? (isEn
              ? 'Notification permission was not granted.'
              : 'Bildirim izni verilmedi.')
          : ac
              ? (isEn
                  ? 'You will be notified of new stories from ${widget.il.ad}.'
                  : '${widget.il.ad} haberleri gelince bildirim alacaksınız.')
              : (isEn ? 'Notifications off.' : 'Bildirim kapatıldı.')),
    ));
  }

  void _anaEkranRehberi() {
    final isEn = _en(context);
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(isEn ? 'Add to Home Screen' : 'Ana ekrana ekleyin'),
        content: Text(isEn
            ? 'On iPhone and iPad, notifications only work in the app added '
                'to the Home Screen. In Safari tap Share, then "Add to Home '
                'Screen". Open Tarım Portalı from the Home Screen and tap this '
                'button again.'
            : 'iPhone ve iPad\'de bildirim yalnız ana ekrana eklenmiş '
                'uygulamada çalışır. Safari\'de Paylaş düğmesine, ardından '
                '"Ana Ekrana Ekle"ye dokunun. Tarım Portalı\'nı ana ekrandan '
                'açıp bu düğmeye yeniden dokunun.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(c).pop(),
              child: Text(isEn ? 'OK' : 'Tamam')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = _en(context);
    if (_iosSekme) {
      return OutlinedButton.icon(
        onPressed: _anaEkranRehberi,
        icon: const Icon(Icons.notifications_none_rounded, size: 18),
        label: Text(isEn ? 'Get notifications' : 'Bildirim al'),
      );
    }
    if (_takipte == null) return const SizedBox.shrink();
    return OutlinedButton.icon(
      onPressed: _islemde ? null : _degistir,
      icon: Icon(
          _takipte!
              ? Icons.notifications_active_rounded
              : Icons.notifications_none_rounded,
          size: 18),
      label: Text(_takipte!
          ? (isEn ? 'Notifications on' : 'Bildirim açık')
          : (isEn ? 'Notify me' : 'Haber gelince bildir')),
    );
  }
}
