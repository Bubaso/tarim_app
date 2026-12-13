import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Karşıt haber · pano satırı (K4)
// ──────────────────────────────────────────────────────────────────────────
//  Hat panosunda tek satır: masadaki işin özeti ve K4'ün geçiş ölçütü
//  ("ilk 10 yayın düzeltmesiz"). Düzeltme sayısı haber_duzeltmeleri'nden:
//  karşıt haberine düşülen her tarihli not bir düzeltmedir.
//
//  Ayrı dosya: hat_sagligi_paneli.dart haber hattının (Faz 4) alanı; oraya
//  yalnız bu bileşen ekleniyor.
// ══════════════════════════════════════════════════════════════════════════

class KarsitPanoSatiri extends StatefulWidget {
  const KarsitPanoSatiri({super.key});

  @override
  State<KarsitPanoSatiri> createState() => _KarsitPanoSatiriState();
}

class _Sayilar {
  const _Sayilar(this.karar, this.hazir, this.geri, this.yayinda, this.duzeltilen);
  final int karar, hazir, geri, yayinda, duzeltilen;
}

class _KarsitPanoSatiriState extends State<KarsitPanoSatiri> {
  late final Future<_Sayilar?> _veri = _getir();

  static const _olcut = 10;
  static const _metin = Colors.black87;
  static final _soluk = Colors.grey[700]!;

  Future<_Sayilar?> _getir() async {
    try {
      final db = Supabase.instance.client;
      final karar = await db
          .from('karsit_adaylar')
          .select('id')
          .eq('masada', true)
          .eq('durum', 'yeni')
          .isFilter('editor_karari', null)
          .isFilter('arastirma', null)
          .count(CountOption.exact);
      // Taslaktaki adayların EN SON sürümü sayılır: eski sürüm onaylıyken
      // yeni sürümü geri çevrilmiş aday "hazır" değildir.
      final taslakta = List<Map<String, dynamic>>.from(await db
          .from('karsit_adaylar')
          .select('id')
          .eq('masada', true)
          .eq('durum', 'taslakta'));
      var hazir = 0, geri = 0;
      if (taslakta.isNotEmpty) {
        final son = <String, String>{};
        for (final t in await db
            .from('karsit_taslaklar')
            .select('aday_id,durum,surum')
            .inFilter('aday_id', [for (final a in taslakta) a['id']])
            .order('surum', ascending: false)) {
          son.putIfAbsent(t['aday_id'] as String, () => t['durum'] as String);
        }
        hazir = son.values.where((d) => d == 'onayda').length;
        geri = son.values.where((d) => d == 'geri').length;
      }
      final yayinda = [
        for (final t in await db
            .from('karsit_taslaklar')
            .select('article_id')
            .eq('durum', 'yayinlandi')
            .not('article_id', 'is', null))
          t['article_id'] as String
      ];
      var duzeltilen = 0;
      if (yayinda.isNotEmpty) {
        duzeltilen = {
          for (final d in await db
              .from('haber_duzeltmeleri')
              .select('article_id')
              .inFilter('article_id', yayinda))
            d['article_id']
        }.length;
      }
      return _Sayilar(karar.count, hazir, geri, yayinda.length, duzeltilen);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Sayilar?>(
      future: _veri,
      builder: (context, d) {
        final s = d.data;
        if (s == null) return const SizedBox.shrink();
        final ilk = s.yayinda < _olcut ? s.yayinda : _olcut;
        final olcutYazisi = s.yayinda == 0
            ? 'Henüz yayın yok · K4 ölçütü: ilk $_olcut yayın düzeltmesiz'
            : 'K4 ölçütü: ilk $_olcut yayın düzeltmesiz · $ilk/$_olcut yayında, '
                '${s.duzeltilen} düzeltilen';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Karşıt haber',
                style: GoogleFonts.outfit(
                    fontSize: 17, fontWeight: FontWeight.w800, color: _metin)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 18,
              runSpacing: 6,
              children: [
                _sayi('Karar bekliyor', s.karar),
                _sayi('Yayıma hazır', s.hazir, vurgu: s.hazir > 0),
                _sayi('Düzeltme gerekli', s.geri),
                _sayi('Yayında', s.yayinda),
                _sayi('Düzeltilen', s.duzeltilen, uyari: s.duzeltilen > 0),
              ],
            ),
            const SizedBox(height: 6),
            Text(olcutYazisi,
                style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: s.duzeltilen > 0 ? const Color(0xFFB7791F) : _soluk)),
          ],
        );
      },
    );
  }

  Widget _sayi(String ad, int n, {bool vurgu = false, bool uyari = false}) =>
      Text.rich(
        TextSpan(children: [
          TextSpan(
              text: '$n ',
              style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: uyari
                      ? const Color(0xFFB7791F)
                      : vurgu
                          ? const Color(0xFF2F6B3A)
                          : _metin)),
          TextSpan(text: ad, style: GoogleFonts.inter(fontSize: 13, color: _soluk)),
        ]),
      );
}
