import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/supabase_client.dart';
import '../../../../core/theme/app_colors.dart';

/// Faz 4 · 1. basamak: eleme denetimi (göç 20261213200000_eleme_denetimi.sql).
///
/// Makine her gün yüzlerce öğeyi eliyor; bu bölüm son 48 saatin elenenlerinden
/// rastgele 20'sini editöre gösterir. Yanlış elenen "Kurtar"ılır, kalanlar
/// tek düğmeyle "doğru elendi" sayılır. Faz 4 geçiş ölçütü: son 7 günde
/// kurtarılan / denetlenen %2'nin altında.
class ElemeDenetimiBolumu extends ConsumerStatefulWidget {
  const ElemeDenetimiBolumu({super.key, this.ornek, this.ornekOlcum});

  /// Yalnız sınama için: örneklem satırları ve ölçüm; ağa çıkılmaz.
  final List<Map<String, dynamic>>? ornek;
  final Map<String, dynamic>? ornekOlcum;

  @override
  ConsumerState<ElemeDenetimiBolumu> createState() => _ElemeDenetimiBolumuState();
}

/// Neden elendi: editörün okuyacağı dille.
const elemeNedeni = <String, String>{
  'anahtar_kelime': 'Anahtar kelime süzgeci',
  'konu_disi': 'Konu kapısı konu dışı dedi',
  'raf': 'Seçimde rafa kalktı',
  'tarim_disi': 'Hakem tarım dışı dedi',
  'kuru': 'Kuru kaynak',
  'eski': 'Eski (besleme tarihi)',
  'yas_suzgeci': 'Eski (sayfa tarihi)',
  'mnt_kotasi': 'MNT kotası',
  'sinir': 'Koşu sınırı',
};

const hedefOran = 0.02;

class _ElemeDenetimiBolumuState extends ConsumerState<ElemeDenetimiBolumu> {
  List<Map<String, dynamic>>? _satirlar;
  Map<String, dynamic>? _olcum;
  bool _yukleniyor = true;
  bool _hata = false;
  final _bekleyen = <String>{};
  bool _topluBekliyor = false;

  bool get _ornekMi => widget.ornek != null;

  @override
  void initState() {
    super.initState();
    _getir();
  }

  Future<void> _getir() async {
    if (_ornekMi) {
      setState(() {
        _satirlar = [for (final r in widget.ornek!) Map<String, dynamic>.from(r)];
        _olcum = widget.ornekOlcum;
        _yukleniyor = false;
      });
      return;
    }
    final db = ref.read(supabaseClientProvider);
    try {
      final v = await db.rpc('eleme_orneklemi');
      final o = await db.rpc('eleme_olcumu');
      if (!mounted) return;
      setState(() {
        _satirlar = [for (final r in v as List) Map<String, dynamic>.from(r as Map)];
        _olcum = o == null ? null : Map<String, dynamic>.from(o as Map);
        _yukleniyor = false;
        _hata = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _yukleniyor = false;
        _hata = true;
      });
    }
  }

  Future<void> _kararla(Map<String, dynamic> r, String? karar) async {
    final url = '${r['url']}';
    setState(() => _bekleyen.add(url));
    String? sonuc;
    if (_ornekMi) {
      sonuc = karar == 'kurtar' ? (r['akibet'] == 'raf' ? 'masa' : 'hat') : (karar ?? 'geri');
    } else {
      try {
        sonuc = await ref
            .read(supabaseClientProvider)
            .rpc('eleme_kararla', params: {'p_url': url, 'p_karar': karar}) as String?;
      } catch (_) {
        sonuc = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _bekleyen.remove(url);
      if (sonuc == null) {
        r['_hata'] = true;
        return;
      }
      r.remove('_hata');
      if (sonuc == 'hat aldı') {
        r['islendi'] = 'evet';
        return;
      }
      r['karar'] = karar;
      r['sonuc'] = karar == 'kurtar' ? sonuc : null;
    });
    if (!_ornekMi) _olcumuYenile();
  }

  Future<void> _kalanlariDogru() async {
    setState(() => _topluBekliyor = true);
    var tamam = true;
    if (!_ornekMi) {
      try {
        await ref.read(supabaseClientProvider).rpc('eleme_kalanlari_dogru');
      } catch (_) {
        tamam = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _topluBekliyor = false;
      if (tamam) {
        for (final r in _satirlar ?? const <Map<String, dynamic>>[]) {
          r['karar'] ??= 'dogru';
        }
      }
    });
    if (!_ornekMi) _olcumuYenile();
  }

  Future<void> _olcumuYenile() async {
    try {
      final o = await ref.read(supabaseClientProvider).rpc('eleme_olcumu');
      if (mounted && o != null) setState(() => _olcum = Map<String, dynamic>.from(o as Map));
    } catch (_) {}
  }

  static const _metin = Colors.black87;
  static final _soluk = Colors.grey[700]!;

  static int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  @override
  Widget build(BuildContext context) {
    final govde = <Widget>[
      Text('Eleme denetimi · bugün',
          style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w800, color: _metin)),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(
            'Makinenin son 48 saatte elediklerinden rastgele 20 öğe. Yanlış eleneni '
            'kurtarın; kalanlar doğru elenmiş sayılır.',
            style: GoogleFonts.inter(fontSize: 12.5, color: _soluk, height: 1.45)),
      ),
    ];
    if (_yukleniyor) {
      govde.add(const LinearProgressIndicator(minHeight: 2));
    } else if (_hata || _satirlar == null) {
      govde.add(Text(
          'Örneklem alınamadı. Göç 20261213200000_eleme_denetimi.sql uygulanmamış olabilir.',
          style: GoogleFonts.inter(fontSize: 12.5, color: _soluk)));
    } else {
      govde.add(_olcumSatiri());
      if (_satirlar!.isEmpty) {
        govde.add(Text('Son 48 saatte makinenin elediği öğe yok; hat çalışınca dolacak.',
            style: GoogleFonts.inter(fontSize: 12.5, color: _soluk)));
      } else {
        govde.addAll(_satirlar!.map(_satir));
        final kalan = _satirlar!.where((r) => r['karar'] == null).length;
        govde.add(Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(kalan == 0 ? 'Bugünün örneklemi bitti.' : '$kalan öğe bekliyor',
                    style: GoogleFonts.inter(fontSize: 12, color: _soluk)),
                if (kalan > 0)
                  OutlinedButton(
                    onPressed: _topluBekliyor ? null : _kalanlariDogru,
                    child: Text(_topluBekliyor ? '…' : 'Kalanlar doğru elenmiş'),
                  ),
              ]),
        ));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: govde);
  }

  Widget _olcumSatiri() {
    final d = _int(_olcum?['denetlenen']);
    final k = _int(_olcum?['kurtarilan']);
    final oran = d == 0 ? 0.0 : k / d;
    final asim = d > 0 && oran >= hedefOran;
    final yuzde = d == 0 ? '—' : '%${(oran * 100).toStringAsFixed(1).replaceAll('.', ',')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        d == 0
            ? 'Yanlış eleme · son 7 gün: henüz denetim yok · Faz 4 hedefi %2 altı'
            : 'Yanlış eleme · son 7 gün: $k / $d · $yuzde · Faz 4 hedefi %2 altı',
        style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: asim ? Colors.red.shade700 : AppColors.primaryGreen),
      ),
    );
  }

  Widget _satir(Map<String, dynamic> r) {
    final url = '${r['url']}';
    final karar = r['karar'] as String?;
    final bekliyor = _bekleyen.contains(url);
    final dogru = karar == 'dogru';
    final gerekce = '${r['gerekce'] ?? ''}'.trim();
    final neden = elemeNedeni[r['akibet']] ?? '${r['akibet']}';
    return Opacity(
      opacity: dogru ? 0.5 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration:
            const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0x0F000000)))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: '${r['kaynak'] ?? ''} · ',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        TextSpan(text: '${r['baslik'] ?? ''}'),
                      ]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 12.5, color: _metin, height: 1.35),
                    ),
                  ),
                  Text(gerekce.isEmpty ? neden : '$neden · $gerekce',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 11.5, color: _soluk, height: 1.35)),
                  if (r['_hata'] == true)
                    Text('Kaydedilemedi; yeniden deneyin.',
                        style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _eylem(r, karar, bekliyor),
          ],
        ),
      ),
    );
  }

  Widget _eylem(Map<String, dynamic> r, String? karar, bool bekliyor) {
    final kucuk = TextButton.styleFrom(
        visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8));
    if (bekliyor) {
      return const Padding(
          padding: EdgeInsets.all(8),
          child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)));
    }
    if (karar == 'kurtar') {
      final yazi = r['islendi'] != null && r['sonuc'] == 'hat'
          ? 'Kurtarıldı · hat aldı'
          : r['sonuc'] == 'masa'
              ? 'Kurtarıldı · masaya'
              : 'Kurtarıldı · sonraki çekimde';
      return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(yazi,
              style: GoogleFonts.inter(
                  fontSize: 12, color: AppColors.primaryGreen, fontWeight: FontWeight.w700)),
        ),
        if (!(r['islendi'] != null && r['sonuc'] == 'hat'))
          TextButton(
              style: kucuk, onPressed: () => _kararla(r, null), child: const Text('Geri al')),
      ]);
    }
    return TextButton(
        style: kucuk, onPressed: () => _kararla(r, 'kurtar'), child: const Text('Kurtar'));
  }
}
