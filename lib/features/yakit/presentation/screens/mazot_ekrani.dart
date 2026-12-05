import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../commodities/providers/commodity_providers.dart';
import '../../data/models/mazot_fiyati.dart';
import '../../data/models/mazot_illeri.g.dart';
import '../../providers/mazot_providers.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Mazot fiyatı — ülke geneli (`/mazot`) ve il (`/mazot/konya`)
// ──────────────────────────────────────────────────────────────────────────
//  BU EKRANIN OKURU ARAMADAN GELİYOR. "Mazot fiyatı" ve "<il> mazot fiyatı"
//  çiftçinin en çok aradığı kelimeler; sayfanın sunucu tarafı
//  (`functions/index.js: fuelRenderer`) aynı rakamı HTML olarak da veriyor.
//  Ekran o okurun ikinci karesi: rakam en üstte, tek bakışta.
//
//  EKRAN ROTASIZ OLAMAZ. `onException` bilinmeyen her yolu ana sayfaya
//  atıyor; `/mazot` rotası olmadan sunucunun çizdiği sayfa Flutter açılır
//  açılmaz kaybolurdu. Aynı hata daha önce `/piyasalar`da yaşandı ve adres
//  site haritasından çıkarılmak zorunda kalındı.
//
//  FİYAT İLAN FİYATI. Yürürlüğe girdiği gün yazılıyor, bir sonraki ilana
//  kadar geçerli. "4 gündür yürürlükte" bayatlık değil bilgi — ölçüldü,
//  ardışık değişim arası ortanca 2 gün (Konya, 2022–2026, 752 nokta).
//
//  RAKAM TEK DAĞITICIDAN, KÜNYELİ. Ölçüldü: iller arası fark 2,92 TL/L,
//  OPET ile Petrol Ofisi arası 0,054 TL/L. Birden çok dağıtıcının
//  ortalamasını almak kimsenin ödemediği bir rakam üretirdi.
//
//  İL MERKEZİ, İL DEĞİL. İlçeler arasında fark var (Hakkâri Çukurca 87,48 /
//  Merkez 87,43 — 26 Kasım 2026). Künye bunu saklamıyor.
// ══════════════════════════════════════════════════════════════════════════

class MazotEkrani extends ConsumerWidget {
  const MazotEkrani({super.key, this.ilSlug});

  /// null → ülke geneli. Tanımsız slug ana sayfaya atılıyor (router).
  final String? ilSlug;

  static final _tl = NumberFormat('#,##0.00', 'tr_TR');
  static final _tarih = DateFormat('d MMMM y', 'tr_TR');

  static String fiyatYaz(double n) => '${_tl.format(n)} TL/L';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final koyu = tema.brightness == Brightness.dark;
    final hepsiAsync = ref.watch(mazotFiyatlariProvider);

    final il = ilSlug == null ? null : kMazotIlSluga[ilSlug];
    final istanbul = ilSlug == 'istanbul';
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
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 56),
              children: [
                if (secili.isNotEmpty)
                  ..._ilBolumu(context, ref, tema, koyu, baslik, secili)
                else
                  ..._ulkeBolumu(context, tema, koyu, hepsi),
                const SizedBox(height: 28),
                _parite(ref, tema, (secili.isNotEmpty ? secili : hepsi).first.fiyat),
                const SizedBox(height: 28),
                _listeBasligi(tema, secili.isEmpty ? 'İllere göre' : 'Diğer iller'),
                const SizedBox(height: 8),
                ...hepsi
                    .where((f) => !secili.contains(f))
                    .map((f) => _ilSatiri(context, tema, koyu, f)),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Ülke geneli ────────────────────────────────────────────────────────
  List<Widget> _ulkeBolumu(
      BuildContext context, ThemeData tema, bool koyu, List<MazotFiyati> hepsi) {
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
    return Container(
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
    );
  }

  // ── Tek il ─────────────────────────────────────────────────────────────
  List<Widget> _ilBolumu(BuildContext context, WidgetRef ref, ThemeData tema,
      bool koyu, String baslik, List<MazotFiyati> secili) {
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
      _degisim(ref, tema, bas),
      const SizedBox(height: 12),
      _kunye(tema, bas),
    ];
  }

  Widget _degisim(WidgetRef ref, ThemeData tema, MazotFiyati f) {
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
      style: tema.textTheme.bodySmall
          ?.copyWith(color: artti ? AppColors.alertRed : AppColors.primaryGreen),
    );
  }

  // ── Ortak parçalar ─────────────────────────────────────────────────────

  /// Künye. Kaynağın adı, fiyatın yürürlük günü ve kaynağın kendi sayfası.
  /// Rakamın nereden geldiğini saklamak, rakamı yayımlamamakla eş değer.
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
  /// Buğday verisi yoksa ya da bayatsa blok hiç çizilmiyor; eksik bir
  /// paritenin yerine tahmin konmuyor.
  Widget _parite(WidgetRef ref, ThemeData tema, double mazot) {
    final bugday = ref.watch(commodityBySlugProvider('bugday'));
    if (bugday == null || bugday.stalenessDays > 14 || mazot <= 0) {
      return const SizedBox.shrink();
    }
    final litre = (bugday.avgPrice * 1000 / mazot).round();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Buğday paritesi',
          style: tema.textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700)),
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

  Widget _listeBasligi(ThemeData tema, String metin) => Text(
        metin,
        style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      );

  Widget _ilSatiri(
      BuildContext context, ThemeData tema, bool koyu, MazotFiyati f) {
    final il = f.il;
    if (il == null) return const SizedBox.shrink();
    return InkWell(
      onTap: () => context.go('/mazot/${il.slug}'),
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
