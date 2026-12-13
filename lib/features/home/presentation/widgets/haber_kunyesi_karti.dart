import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../legal/data/legal_documents.dart' show kIletisimEposta;
import '../../data/models/haber_kunyesi.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Haber künyesi — haber sayfasının sonunda kaynak bloğu (Faz 3)
// ──────────────────────────────────────────────────────────────────────────
//  ERTELİ PAKET. article_detail_screen.dart bu dosyayı `deferred as` ile
//  içe aktarıyor: ilk yükün JS payı dolu (deploy.sh, JS_TAVAN), künye ise
//  okurun haberi bitirdiği yerde duruyor — paket o ana kadar iniyor.
//
//  Önce haberin kendi satırındaki kaynakla çiziliyor (adı, adresi, kaynakta
//  yayımlandığı gün); `haber_kunyesi` cevabı gelince kaynağın kendi başlığı,
//  saati ve aynı olayı veren öteki yayınlar ekleniyor. İstek düşerse ilk
//  hâl kalıyor: eski "Orijinal Kaynağa Git" düğmesinin verdiğinden azı yok.
//
//  Düzeltme akışı: habere düşülmüş tarihli düzeltme notları künyenin
//  başında, okurun hata bildireceği adres sonunda.
//
//  Paragrafın soluna dikey çizgi YOK (tasarım kararı); bloğu üstteki ince
//  yatay çizgi ayırıyor.
// ══════════════════════════════════════════════════════════════════════════

/// Erteli paketin girişi. Paketin tipleri ilk yükte anılamadığı için sayfa
/// sınıfı değil bu işlevi çağırıyor.
Widget kunyeKur({
  required String haberId,
  required String? kaynakAdi,
  required String? kaynakUrl,
  required DateTime? kaynaktaYayin,
  required bool isEn,
  required Color accent,
  required Color onBg,
  required Color subtle,
  required Color cizgi,
  HaberKunyesi? onceden,
}) =>
    HaberKunyesiKarti(
      onceden: onceden,
      haberId: haberId,
      kaynakAdi: kaynakAdi,
      kaynakUrl: kaynakUrl,
      kaynaktaYayin: kaynaktaYayin,
      isEn: isEn,
      accent: accent,
      onBg: onBg,
      subtle: subtle,
      cizgi: cizgi,
    );

class HaberKunyesiKarti extends StatefulWidget {
  const HaberKunyesiKarti({
    super.key,
    required this.haberId,
    required this.kaynakAdi,
    required this.kaynakUrl,
    required this.kaynaktaYayin,
    required this.isEn,
    required this.accent,
    required this.onBg,
    required this.subtle,
    required this.cizgi,
    this.onceden,
  });

  /// Önizleme (karşıt haber paneli): künye veritabanına sorulmadan verilir.
  final HaberKunyesi? onceden;

  final String haberId;
  final String? kaynakAdi;
  final String? kaynakUrl;
  final DateTime? kaynaktaYayin;
  final bool isEn;
  final Color accent;
  final Color onBg;
  final Color subtle;
  final Color cizgi;

  /// Haber başına bir istek: sayfa yeniden çizildiğinde ya da okur geri
  /// dönüp aynı habere girdiğinde tekrar sorulmuyor.
  static final Map<String, HaberKunyesi> _onbellek = {};

  @override
  State<HaberKunyesiKarti> createState() => _HaberKunyesiKartiState();
}

class _HaberKunyesiKartiState extends State<HaberKunyesiKarti> {
  HaberKunyesi? _gelen;

  /// Araştırma haberinin kaynakları açık mı (kullanıcı kararı, 14 Ara 2026:
  /// ilk ikisi net, üçüncüsü solarak; "Daha fazla" hepsini açar).
  bool _tumKaynaklar = false;

  @override
  void initState() {
    super.initState();
    _gelen = widget.onceden ?? HaberKunyesiKarti._onbellek[widget.haberId];
    if (_gelen == null) _sor();
  }

  Future<void> _sor() async {
    try {
      final ham = await Supabase.instance.client
          .rpc('haber_kunyesi', params: {'p_id': widget.haberId})
          .timeout(const Duration(seconds: 8));
      final k = HaberKunyesi.fromJson(ham);
      HaberKunyesiKarti._onbellek[widget.haberId] = k;
      if (mounted) setState(() => _gelen = k);
    } catch (_) {
      // Haberin kendi satırındaki kaynak zaten çizili; okura hata göstermek
      // bir şey kazandırmıyor.
    }
  }

  Future<void> _ac(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  TextStyle _etiket() => GoogleFonts.inter(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: widget.accent,
      );

  @override
  Widget build(BuildContext context) {
    final k = (_gelen ?? const HaberKunyesi()).yedekle(
      kaynakAdi: widget.kaynakAdi,
      kaynakUrl: widget.kaynakUrl,
      kaynaktaYayin: widget.kaynaktaYayin,
    );
    final ana = k.kaynak;
    final derleme = k.derleme && ana == null && k.digerleri.isNotEmpty;
    // Kendi araştırma haberimiz (karşıt haber K4): ana kaynak yok, liste
    // haberin kaynakçası (articles.kaynakca). Eskiden kart burada kendini
    // gizliyordu; kaynakça sayfada hiç görünmezdi.
    final arastirma = !derleme && ana == null && k.digerleri.isNotEmpty;
    if (ana == null && !derleme && !arastirma && k.duzeltmeler.isEmpty) {
      return const SizedBox.shrink();
    }
    final isEn = widget.isEn;
    final guncellendi = k.guncellendi;
    final not = GoogleFonts.inter(fontSize: 13, height: 1.45, color: widget.subtle);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, thickness: 1, color: widget.cizgi),
        const SizedBox(height: 22),
        if (k.duzeltmeler.isNotEmpty) ...[
          Text(isEn ? 'CORRECTION' : 'DÜZELTME', style: _etiket()),
          const SizedBox(height: 8),
          for (final d in k.duzeltmeler) ...[
            Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: '${tarihSaat(d.zaman, saatKesin: true, isEn: isEn)}  ·  ',
                  style: GoogleFonts.inter(
                      fontSize: 13, fontWeight: FontWeight.w700, color: widget.onBg),
                ),
                TextSpan(text: d.metin(isEn: isEn)),
              ]),
              style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: widget.onBg),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 18),
        ],
        if (guncellendi != null) ...[
          // Ekin kendisi gövdenin sonunda, tarihli ara başlıkla duruyor.
          Text(
            '${isEn ? 'Updated' : 'Güncellendi'}: '
            '${tarihSaat(guncellendi, saatKesin: true, isEn: isEn)}',
            style: not,
          ),
          const SizedBox(height: 18),
        ],
        if (derleme) ...[
          Text(isEn ? 'COMPILED FROM' : 'DERLENEN KAYNAKLAR', style: _etiket()),
          const SizedBox(height: 8),
          Text(
            isEn
                ? 'This roundup brings together reports from '
                    '${k.digerleri.length} outlets.'
                : 'Bu haber ${k.digerleri.length} yayının haberlerinden '
                    'derlendi.',
            style: not,
          ),
          const SizedBox(height: 4),
          for (final d in k.digerleri) _otekiSatir(d),
        ] else if (arastirma) ...[
          Text(isEn ? 'SOURCES' : 'KAYNAKLAR', style: _etiket()),
          const SizedBox(height: 4),
          if (_tumKaynaklar || k.digerleri.length <= 3)
            for (final d in k.digerleri) _otekiSatir(d)
          else ...[
            // Üçüncü kaynak aşağı doğru solar: listenin devam ettiğini
            // gösterir, okuru boğmaz.
            ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black, Colors.black, Colors.transparent],
                stops: [0, 0.6, 1],
              ).createShader(r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final d in k.digerleri.take(3)) _otekiSatir(d)],
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => setState(() => _tumKaynaklar = true),
              child: Text(
                isEn
                    ? 'Show all sources (+${k.digerleri.length - 2})'
                    : 'Daha fazla kaynak (+${k.digerleri.length - 2})',
                style: GoogleFonts.inter(
                    fontSize: 13, fontWeight: FontWeight.w700, color: widget.accent),
              ),
            ),
          ],
        ] else if (ana != null) ...[
          Text(isEn ? 'SOURCE' : 'KAYNAK', style: _etiket()),
          const SizedBox(height: 10),
          _anaSatir(ana),
        ],
        if (!derleme && !arastirma && k.digerleri.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text(isEn ? 'ALSO REPORTED BY' : 'AYNI HABERİ VERENLER',
              style: _etiket()),
          const SizedBox(height: 6),
          for (final d in k.digerleri) _otekiSatir(d),
        ],
        const SizedBox(height: 22),
        _bildir(),
      ],
    );
  }

  /// Okurun hata bildirme yolu: haberin adresiyle hazır bir e-posta.
  Widget _bildir() {
    final isEn = widget.isEn;
    final adres = 'https://tarimportali.net/haber/${widget.haberId}';
    final posta = Uri(
      scheme: 'mailto',
      path: kIletisimEposta,
      query: 'subject=${Uri.encodeComponent(isEn ? 'Correction request' : 'Düzeltme talebi')}'
          '&body=${Uri.encodeComponent('${isEn ? 'Article' : 'Haber'}: $adres\n\n')}',
    ).toString();
    return Semantics(
      link: true,
      child: InkWell(
        onTap: () => _ac(posta),
        borderRadius: BorderRadius.circular(2),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: isEn
                      ? 'Spotted an error in this article? Write to '
                      : 'Bu haberde bir hata gördüyseniz yazın: '),
              TextSpan(
                text: kIletisimEposta,
                style: TextStyle(
                  color: widget.accent,
                  decoration: TextDecoration.underline,
                  decorationColor: widget.accent.withValues(alpha: 0.6),
                ),
              ),
            ]),
            style: GoogleFonts.inter(fontSize: 13, height: 1.45, color: widget.subtle),
          ),
        ),
      ),
    );
  }

  /// "Aydın İl Tarım ve Orman Müdürlüğü · 8 Aralık 2026 · birincil kaynak"
  Widget _ustSatir(KunyeKaynagi k, {required double boy}) {
    final zaman = kunyeZamani(k, isEn: widget.isEn);
    final ek = [
      if (zaman.isNotEmpty) zaman,
      if (k.birincil) widget.isEn ? 'primary source' : 'birincil kaynak',
    ];
    return Text.rich(
      TextSpan(children: [
        TextSpan(
          text: k.ad,
          style: GoogleFonts.inter(
              fontSize: boy, fontWeight: FontWeight.w700, color: widget.onBg),
        ),
        if (ek.isNotEmpty)
          TextSpan(
            text: '  ·  ${ek.join('  ·  ')}',
            style: GoogleFonts.inter(fontSize: 13, color: widget.subtle),
          ),
      ]),
    );
  }

  Widget _anaSatir(KunyeKaynagi k) {
    final baglanti = k.baslik ??
        (widget.isEn ? 'Read the original' : 'Haberi kaynağında oku');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ustSatir(k, boy: 15),
        const SizedBox(height: 6),
        Semantics(
          link: true,
          child: InkWell(
            onTap: () => _ac(k.url),
            borderRadius: BorderRadius.circular(2),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                '$baglanti ↗',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  height: 1.45,
                  fontWeight:
                      k.baslik == null ? FontWeight.w700 : FontWeight.w500,
                  color: k.baslik == null ? widget.accent : widget.onBg,
                  decoration: TextDecoration.underline,
                  decorationColor: widget.accent.withValues(alpha: 0.6),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _otekiSatir(KunyeKaynagi k) {
    return Semantics(
      link: true,
      child: InkWell(
        onTap: () => _ac(k.url),
        borderRadius: BorderRadius.circular(2),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ustSatir(k, boy: 14),
              if (k.baslik != null) ...[
                const SizedBox(height: 3),
                Text(
                  '${k.baslik!} ↗',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    height: 1.4,
                    color: widget.subtle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
