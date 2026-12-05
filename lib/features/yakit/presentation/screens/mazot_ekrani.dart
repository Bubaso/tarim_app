import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/turkce_metin.dart';
import '../../../commodities/providers/commodity_providers.dart';
import '../../data/models/mazot_fiyati.dart';
import '../../data/models/mazot_illeri.g.dart';
import '../../providers/mazot_providers.dart';
import '../widgets/mazot_haritasi.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Mazot fiyatı — ülke geneli (`/mazot`) ve il (`/mazot/konya`)
// ──────────────────────────────────────────────────────────────────────────
//  BU EKRANIN OKURU ARAMADAN GELİYOR. "Mazot fiyatı" ve "<il> mazot fiyatı"
//  çiftçinin en çok aradığı kelimeler; sunucu tarafı
//  (`functions/index.js: fuelRenderer`) aynı rakamı HTML olarak da veriyor.
//
//  EKRAN ROTASIZ OLAMAZ. `onException` bilinmeyen her yolu ana sayfaya
//  atıyor; rota olmadan sunucunun çizdiği sayfa Flutter açılır açılmaz
//  kaybolurdu (`/piyasalar` dersi).
//
//  SIRALAMA: önce aranan rakam, sonra harita, en sonda liste. 82 ili düz
//  liste olarak açmak okuru kaydırmaya mahkûm ediyordu; harita bir bakışta
//  "benim bölgem pahalı mı" sorusunu yanıtlıyor. Liste KAPALI geliyor ve
//  kendi arama kutusunu taşıyor — ili bilen yazıp buluyor, bilmeyen
//  haritaya bakıyor.
//
//  FİYAT İLAN FİYATI. Yürürlüğe girdiği gün yazılıyor, bir sonraki ilana
//  kadar geçerli. "4 gündür yürürlükte" bayatlık değil bilgi — ölçüldü,
//  ardışık değişim arası ortanca 2 gün (Konya, 2022–2026, 752 nokta).
//
//  İL MERKEZİ, İL DEĞİL. İlçeler arasında fark var (Hakkâri Çukurca 87,48 /
//  Merkez 87,43 — 26 Kasım 2026). Künye bunu saklamıyor.
// ══════════════════════════════════════════════════════════════════════════

class MazotEkrani extends ConsumerStatefulWidget {
  const MazotEkrani({super.key, this.ilSlug});

  /// null → ülke geneli. Tanımsız slug ana sayfaya atılıyor (router).
  final String? ilSlug;

  @override
  ConsumerState<MazotEkrani> createState() => _MazotEkraniState();
}

class _MazotEkraniState extends ConsumerState<MazotEkrani> {
  static final _tl = NumberFormat('#,##0.00', 'tr_TR');
  static final _tarih = DateFormat('d MMMM y', 'tr_TR');

  static String fiyatYaz(double n) => '${_tl.format(n)} TL/L';

  /// Liste KAPALI başlıyor: harita zaten cevap veriyor, 82 satır açılışta
  /// sayfayı boğardı.
  bool _listeAcik = false;
  final _aramaKtrl = TextEditingController();
  String _arama = '';

  @override
  void dispose() {
    _aramaKtrl.dispose();
    super.dispose();
  }

  void _git(String slug) => context.go('/mazot/$slug');

  /// Haritadan seçim. İstanbul ızgarada tek hücre; iki yakayı birden
  /// gösteren sayfaya gidiyor.
  void _haritadanSec(MazotIl il) => _git(il.plaka == 34 ? 'istanbul' : il.slug);

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final koyu = tema.brightness == Brightness.dark;
    final hepsiAsync = ref.watch(mazotFiyatlariProvider);

    final il = widget.ilSlug == null ? null : kMazotIlSluga[widget.ilSlug];
    final istanbul = widget.ilSlug == 'istanbul';
    final baslik = il?.ad ?? (istanbul ? 'İstanbul' : 'Mazot fiyatları');

    return Scaffold(
      appBar: AppBar(
        title: Text(il != null || istanbul ? '$baslik mazot fiyatı' : baslik),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Container(height: 3, color: AppColors.wheat),
        ),
      ),
      body: hepsiAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _bos(tema),
        data: (hepsi) {
          if (hepsi.isEmpty) return _bos(tema);
          final secili = istanbul
              ? hepsi.where((f) => f.ilKodu == 34 || f.ilKodu == 934).toList()
              : il == null
                  ? const <MazotFiyati>[]
                  : hepsi.where((f) => f.ilKodu == il.plaka).toList();

          if ((il != null || istanbul) && secili.isEmpty) return _bos(tema);

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(mazotFiyatlariProvider),
            // İÇERİK SÜTUNU SINIRLI AMA LİSTE TAM GENİŞLİK.
            //
            // Önce `Center(ConstrainedBox(maxWidth: 900, child: ListView))`
            // yazılmıştı ve masaüstünde SAYFA YALNIZ ORTA SÜTUNDAN
            // kaydırılıyordu: ListView 900 piksele daralınca kenarlardaki
            // boşluk kaydırılabilir alanın dışında kalıyor, tekerlek orada
            // hiçbir şey yapmıyordu (5 Aralık 2026'da canlıda görüldü).
            //
            // Doğrusu: liste tam genişlikte kalıyor, sütunu DOLGU
            // daraltıyor. Böylece kaydırma ekranın her yerinden çalışıyor,
            // içerik yine 900'de ortalı duruyor.
            child: LayoutBuilder(builder: (context, kis) {
              final yan =
                  ((kis.maxWidth - 900) / 2).clamp(16.0, double.infinity);
              return ListView(
                padding: EdgeInsets.fromLTRB(yan, 16, yan, 56),
                children: [
                  if (secili.isNotEmpty)
                    ..._ilBolumu(tema, baslik, secili)
                  else
                    ..._ulkeBolumu(tema, koyu, hepsi),
                  const SizedBox(height: 28),
                  _parite(
                      tema, (secili.isNotEmpty ? secili : hepsi).first.fiyat),
                  const SizedBox(height: 28),
                  _baslik(tema, 'İllere göre mazot fiyatı'),
                  const SizedBox(height: 4),
                  Text(
                    'Koyulaştıkça pahalı. Bir ile dokun, o ilin sayfası açılsın.',
                    style: tema.textTheme.bodySmall
                        ?.copyWith(color: tema.hintColor),
                  ),
                  const SizedBox(height: 12),
                  MazotHaritasi(
                    fiyatlar: hepsi,
                    isDark: koyu,
                    seciliPlaka: secili.isNotEmpty ? secili.first.ilKodu : null,
                    onSec: _haritadanSec,
                  ),
                  const SizedBox(height: 24),
                  _katlanirListe(tema, koyu, hepsi, secili),
                ],
              );
            }),
          );
        },
      ),
    );
  }

  // ── Ülke geneli ────────────────────────────────────────────────────────
  List<Widget> _ulkeBolumu(ThemeData tema, bool koyu, List<MazotFiyati> hepsi) {
    final sirali = [...hepsi]..sort((a, b) => a.fiyat.compareTo(b.fiyat));
    final ucuz = sirali.first;
    final pahali = sirali.last;
    return [
      Text(
        'Motorin ${fiyatYaz(ucuz.fiyat)} ile ${fiyatYaz(pahali.fiyat)} arasında',
        style: tema.textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w600, height: 1.2),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _uc(tema, koyu, 'En ucuz', ucuz)),
        const SizedBox(width: 12),
        Expanded(child: _uc(tema, koyu, 'En pahalı', pahali)),
      ]),
      const SizedBox(height: 16),
      _kunye(tema, ucuz),
    ];
  }

  Widget _uc(ThemeData tema, bool koyu, String etiket, MazotFiyati f) {
    return InkWell(
      onTap: () => _git(f.il?.slug ?? ''),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: koyu ? Colors.white10 : AppColors.creamBackground,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(etiket,
              style: tema.textTheme.labelSmall
                  ?.copyWith(letterSpacing: .8, color: tema.hintColor)),
          const SizedBox(height: 4),
          Text(f.adi, style: tema.textTheme.titleSmall),
          Text(fiyatYaz(f.fiyat),
              style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
      ),
    );
  }

  // ── Tek il ─────────────────────────────────────────────────────────────
  List<Widget> _ilBolumu(
      ThemeData tema, String baslik, List<MazotFiyati> secili) {
    final bas = secili.first;
    return [
      Text(fiyatYaz(bas.fiyat),
          style: tema.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.05,
              fontFeatures: const [FontFeature.tabularFigures()])),
      const SizedBox(height: 4),
      Text('$baslik · motorin, il merkezi', style: tema.textTheme.bodyMedium),
      if (secili.length > 1) ...[
        const SizedBox(height: 12),
        ...secili.map((f) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('${f.adi}: ${fiyatYaz(f.fiyat)}',
                  style: tema.textTheme.bodyMedium),
            )),
      ],
      const SizedBox(height: 10),
      _degisim(tema, bas),
      const SizedBox(height: 12),
      _kunye(tema, bas),
    ];
  }

  Widget _degisim(ThemeData tema, MazotFiyati f) {
    final onceki = ref.watch(mazotDegisimProvider(f.ilKodu)).valueOrNull;
    if (onceki == null) return const SizedBox.shrink();
    final fark = f.fiyat - onceki.onceki;
    if (fark.abs() < 0.005) {
      return Text('Bir önceki ilana göre değişmedi.',
          style: tema.textTheme.bodySmall?.copyWith(color: tema.hintColor));
    }
    final artti = fark > 0;
    return Text(
      'Bir önceki ilana göre ${_tl.format(fark.abs())} TL '
      '${artti ? 'arttı' : 'azaldı'} (${_tarih.format(onceki.oncekiGun)}: '
      '${fiyatYaz(onceki.onceki)}).',
      style: tema.textTheme.bodySmall?.copyWith(
          color: artti ? AppColors.alertRed : AppColors.primaryGreen),
    );
  }

  // ── Katlanır il listesi + arama ────────────────────────────────────────

  /// Liste kapalı geliyor; açınca arama kutusuyla birlikte.
  ///
  /// ARAMA İKİ YOLDAN EŞLEŞİYOR: Türkçe küçültmeyle ("ığdır") ve ASCII
  /// slug'la ("igdir"). Okurun klavyesinde Türkçe harf olmayabilir ya da
  /// olsa da yazmayabilir; ikisi de bulmalı. Küçültme projenin kendi
  /// yardımcısından: `'İSTANBUL'.toLowerCase()` iki kod noktalı bir dizge
  /// üretiyor ve hiçbir şeyle eşleşmiyor.
  Widget _katlanirListe(ThemeData tema, bool koyu, List<MazotFiyati> hepsi,
      List<MazotFiyati> secili) {
    final digerleri = hepsi.where((f) => !secili.contains(f)).toList();
    if (digerleri.isEmpty) return const SizedBox.shrink();

    final sorgu = _arama.trim();
    final suzulmus = sorgu.isEmpty
        ? digerleri
        : digerleri.where((f) {
            final ad = f.adi;
            if (ad.isEmpty) return false;
            return kucukHarf(ad, false).contains(kucukHarf(sorgu, false)) ||
                etiketSlug(ad).contains(etiketSlug(sorgu));
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _listeAcik = !_listeAcik),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              Expanded(
                child: Text('Bütün iller (${digerleri.length})',
                    style: tema.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              Icon(
                _listeAcik
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                color: tema.hintColor,
              ),
            ]),
          ),
        ),
        if (_listeAcik) ...[
          const SizedBox(height: 4),
          TextField(
            controller: _aramaKtrl,
            onChanged: (d) => setState(() => _arama = d),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'İl ara — örneğin Konya',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _arama.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      tooltip: 'Aramayı temizle',
                      onPressed: () {
                        _aramaKtrl.clear();
                        setState(() => _arama = '');
                      },
                    ),
              isDense: true,
              filled: true,
              fillColor: koyu ? Colors.white10 : AppColors.creamBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 4),
          if (suzulmus.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('"$sorgu" ile eşleşen il yok.',
                  style: tema.textTheme.bodyMedium
                      ?.copyWith(color: tema.hintColor)),
            )
          else
            ...suzulmus.map((f) => _ilSatiri(tema, f)),
        ],
      ],
    );
  }

  Widget _ilSatiri(ThemeData tema, MazotFiyati f) {
    final il = f.il;
    if (il == null) return const SizedBox.shrink();
    return InkWell(
      onTap: () => _git(il.slug),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Expanded(child: Text(il.ad, style: tema.textTheme.bodyMedium)),
          Text(fiyatYaz(f.fiyat),
              style: tema.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
      ),
    );
  }

  // ── Ortak parçalar ─────────────────────────────────────────────────────

  /// Künye. Rakamın nereden geldiğini saklamak, rakamı yayımlamamakla eş.
  Widget _kunye(ThemeData tema, MazotFiyati f) {
    final sure = f.yurudugu <= 0
        ? 'bugün yürürlüğe girdi'
        : '${f.yurudugu} gündür yürürlükte';
    return Text(
      'Kaynak: OPET ilan fiyatı · ${_tarih.format(f.gecerlilik)} · $sure',
      style: tema.textTheme.bodySmall?.copyWith(color: tema.hintColor),
    );
  }

  /// Mazot/buğday paritesi — iki GERÇEK kaynaktan türetilmiş hesap.
  /// Buğday verisi yoksa ya da bayatsa blok hiç çizilmiyor.
  Widget _parite(ThemeData tema, double mazot) {
    final bugday = ref.watch(commodityBySlugProvider('bugday'));
    if (bugday == null || bugday.stalenessDays > 14 || mazot <= 0) {
      return const SizedBox.shrink();
    }
    final litre = (bugday.avgPrice * 1000 / mazot).round();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _baslik(tema, 'Buğday paritesi'),
      const SizedBox(height: 4),
      Text('Bir ton buğday $litre litre mazot alıyor.',
          style: tema.textTheme.bodyMedium),
      const SizedBox(height: 2),
      Text(
        'Buğday ${_tl.format(bugday.avgPrice)} TL/kg · ${bugday.sourceLabel}',
        style: tema.textTheme.bodySmall?.copyWith(color: tema.hintColor),
      ),
    ]);
  }

  Widget _baslik(ThemeData tema, String metin) => Text(
        metin,
        style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      );

  Widget _bos(ThemeData tema) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Fiyat şu an okunamıyor.',
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(color: tema.hintColor),
          ),
        ),
      );
}
