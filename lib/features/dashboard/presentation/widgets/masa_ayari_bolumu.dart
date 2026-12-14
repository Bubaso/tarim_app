import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/supabase_client.dart';
import '../../../../core/theme/app_colors.dart';
import 'red_gerekcesi.dart';

/// Faz 4 · 4. basamak: haftalık ayar (göç 20261213240000_masa_ayari.sql).
///
/// Masadaki haber yayınlanırken ya da reddedilirken o anki masa puanı
/// kaydediliyor. Bu bölüm puanı editörün kararıyla karşılaştırır: yayınlanan
/// haber reddedilenden yüksek puan almış mı (sıralama isabeti), hangi bileşen
/// kararı ayırt ediyor, hangisi ters çalışıyor. Ağırlıklar bu ölçüme bakılarak
/// elle değiştirilir; makine kendi ağırlığını değiştirmez.
///
/// Son satır red çiplerinin son 7 günlük dağılımı: tek bir çip redlerin
/// yarısından çoğunu topluyorsa, o kapının kuralı makineye devredilmeye adaydır.
class MasaAyariBolumu extends ConsumerStatefulWidget {
  const MasaAyariBolumu({super.key, this.ornek});

  /// Yalnız sınama için: masa_ayari() çıktısı; ağa çıkılmaz.
  final Map<String, dynamic>? ornek;

  @override
  ConsumerState<MasaAyariBolumu> createState() => _MasaAyariBolumuState();
}

/// Ölçümün gösterilmesi için gereken en az karar (yayın + red).
const enAzKarar = 10;

/// Ağırlık kararı için gereken en az değerlendirilebilir red. 14 Aralık'ta
/// 53 yayın / 16 redde en iyi ağırlık düzeni bile %54'te kaldı; bu kadar az
/// redde %43 ile %57 arası yazı turadan ayırt edilemiyor. 30 redde isabetin
/// payı ±5 puana iner.
const enAzRed = 30;

/// Bir çip son 7 günün redlerinin bu payını geçerse kural devrine aday.
const devirPayi = 0.5;
const devirEnAz = 10;

const bilesenAdi = <String, String>{
  'etki': 'Etki',
  'yakinlik': 'Yakınlık',
  'yayilma': 'Yayılma',
  'kaynak_gucu': 'Kaynak gücü',
  'yenilik': 'Yenilik',
  'kapsam': 'Kapsam boşluğu',
  'zamanlama': 'Zamanlama',
};

class _MasaAyariBolumuState extends ConsumerState<MasaAyariBolumu> {
  Map<String, dynamic>? _ayar;
  bool _yukleniyor = true;
  bool _hata = false;

  @override
  void initState() {
    super.initState();
    _getir();
  }

  Future<void> _getir() async {
    if (widget.ornek != null) {
      setState(() {
        _ayar = widget.ornek;
        _yukleniyor = false;
      });
      return;
    }
    try {
      final v = await ref.read(supabaseClientProvider).rpc('masa_ayari', params: {'p_gun': 14});
      if (!mounted) return;
      setState(() {
        _ayar = v == null ? null : Map<String, dynamic>.from(v as Map);
        _yukleniyor = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _yukleniyor = false;
        _hata = true;
      });
    }
  }

  static const _metin = Colors.black87;
  static final _soluk = Colors.grey[700]!;
  static int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
  static double? _sayi(Object? v) => v is num ? v.toDouble() : double.tryParse('$v');
  static String _virgul(double v, [int basamak = 1]) =>
      v.toStringAsFixed(basamak).replaceAll('.', ',');

  TextStyle get _kucuk => GoogleFonts.inter(fontSize: 12.5, color: _soluk, height: 1.45);

  @override
  Widget build(BuildContext context) {
    final govde = <Widget>[
      Text('Masa ayarı · son 14 gün',
          style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w800, color: _metin)),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(
            'Masa puanı editörün kararını ne kadar önceden gördü: yayınlanan haber '
            'reddedilenden yüksek puan almış mı?',
            style: _kucuk),
      ),
    ];
    if (_yukleniyor) {
      govde.add(const LinearProgressIndicator(minHeight: 2));
    } else if (_hata || _ayar == null) {
      govde.add(Text('Ölçüm alınamadı.', style: _kucuk));
    } else {
      govde.addAll(_icerik(_ayar!));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: govde);
  }

  List<Widget> _icerik(Map<String, dynamic> a) {
    final yayin = _int(a['yayin']);
    final red = _int(a['red']);
    final out = <Widget>[];
    if (yayin + red < enAzKarar || yayin == 0 || red == 0) {
      out.add(Text(
          'Karar anındaki puan 13 Aralık\'tan beri kaydediliyor. Ölçüm hem yayın hem '
          'red içeren $enAzKarar karar birikince başlar; şimdi $yayin yayın, $red red.',
          style: _kucuk));
    } else {
      final isabet = _sayi(a['isabet']) ?? 0;
      final yeterli = red >= enAzRed;
      final zayif = isabet < 0.6;
      out.add(Text(
          'Sıralama isabeti %${_virgul(isabet * 100, 0)} · yayınlanan ort. '
          '${_virgul(_sayi(a['yayin_ort']) ?? 0)}, reddedilen ort. '
          '${_virgul(_sayi(a['red_ort']) ?? 0)} ($yayin yayın, $red red)',
          style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: !yeterli
                  ? _metin
                  : zayif
                      ? Colors.red.shade700
                      : AppColors.primaryGreen)));
      out.add(Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(
            yeterli
                ? '%50 yazı tura demek; %100 her yayınlanan her reddedilenin üstündeydi.'
                : '%50 yazı tura demek. Henüz $red red var; ağırlıklar $enAzRed red '
                    'birikince bu ölçüme göre ayarlanır, o zamana dek değişmez.',
            style: GoogleFonts.inter(fontSize: 11.5, color: _soluk)),
      ));
      if (yeterli) {
        for (final b in (a['bilesenler'] as List? ?? const [])) {
          out.add(_bilesenSatiri(Map<String, dynamic>.from(b as Map)));
        }
      }
    }
    final ayiklanan = [
      if (_int(a['kopya']) > 0) 'kopya diye reddedilen ${_int(a['kopya'])} haber',
      if (_int(a['elle']) > 0) 'panelde elle yazılan ${_int(a['elle'])} haber',
    ];
    if (ayiklanan.isNotEmpty) {
      out.add(Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
            'Sayılmadı: ${ayiklanan.join(' ve ')}. Puan haberin değerini ölçer; '
            'kopyayı ayıklamak kopya denetiminin işi.',
            style: GoogleFonts.inter(fontSize: 11.5, color: _soluk)),
      ));
    }
    final cipler = [
      for (final c in (a['cipler_7_gun'] as List? ?? const []))
        Map<String, dynamic>.from(c as Map)
    ];
    if (cipler.isNotEmpty) {
      out.add(const SizedBox(height: 8));
      out.add(Text('Red çipleri · son 7 gün',
          style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: _metin)));
      out.add(Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(cipler.map(_cipYazisi).join(' · '), style: _kucuk),
      ));
      final aday = cipler.where(_devirAdayi).toList();
      if (aday.isNotEmpty) {
        out.add(Text(
            '${aday.map((c) => RedGerekcesi.etiketi('${c['cip']}')).join(', ')}: redlerin '
            'yarısından çoğu; bu kapının kuralı makineye devredilmeye aday.',
            style: GoogleFonts.inter(
                fontSize: 12, fontWeight: FontWeight.w600, color: Colors.orange.shade900)));
      }
    }
    return out;
  }

  static bool _devirAdayi(Map<String, dynamic> c) =>
      (_sayi(c['pay']) ?? 0) > devirPayi && _int(c['n']) >= devirEnAz;

  static String _cipYazisi(Map<String, dynamic> c) {
    final pay = _sayi(c['pay']) ?? 0;
    return '${RedGerekcesi.etiketi('${c['cip']}')} ${_int(c['n'])} (%${_virgul(pay * 100, 0)})';
  }

  Widget _bilesenSatiri(Map<String, dynamic> b) {
    final ad = bilesenAdi[b['ad']] ?? '${b['ad']}';
    final y = _sayi(b['yayin']) ?? 0;
    final r = _sayi(b['red']) ?? 0;
    final tavan = _sayi(b['tavan']) ?? 0;
    // Tavanın onda biri kadar fark: bileşen kararı ayırt ediyor.
    final esik = tavan / 10;
    final durum = y - r >= esik
        ? 'ayırt ediyor'
        : r - y >= esik
            ? 'ters çalışıyor'
            : 'fark yok';
    final renk = durum == 'ters çalışıyor'
        ? Colors.red.shade700
        : durum == 'ayırt ediyor'
            ? AppColors.primaryGreen
            : _soluk;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: '$ad ', style: const TextStyle(fontWeight: FontWeight.w600)),
          TextSpan(
              text: 'yayın ${_virgul(y)} · red ${_virgul(r)} / ${tavan.toInt()} · '),
          TextSpan(text: durum, style: TextStyle(color: renk, fontWeight: FontWeight.w600)),
        ]),
        style: GoogleFonts.inter(fontSize: 12, color: _metin, height: 1.4),
      ),
    );
  }
}
