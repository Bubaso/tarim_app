import 'package:flutter/material.dart';

export 'il_karari.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/supabase_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dark_mode.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Olay masası — haber hattı Faz 1 · Olay modeli ve masa
// ──────────────────────────────────────────────────────────────────────────
//  Vizyon belgesi (8 Aralık 2026): birim artık haber değil OLAY. Aynı olayın
//  ikinci, üçüncü kaynağı ayrı taslak üretmiyor; kartın kaynak sayısını
//  artırıyor (hat: src/olaylastirma.py). Bu dosya kartın olay tarafını
//  çiziyor ve belgedeki beş eylemden üçünü ekliyor:
//
//    Derle     çok kaynaklı olay tek haberde toplanır, iller ya da açılar
//              ara başlık olur (taslak yerinde yeniden yazılır)
//    Güncelle  yayındaki habere yeni bilgi tarihli ek olarak girer
//    Beklet    kart seçilen saate kadar masadan çekilir
//
//  Yayınla ve Reddet onay kuyruğunda zaten var; Reddet'in çipi artık olayın
//  red hafızasına da yazılıyor (sql/2026-12-08_olay_modeli.sql).
//
//  ERTELİ PAKET: onay_kuyrugu_ekrani.dart bunu `deferred as` ile içe
//  aktarıyor; kod ilk yüke girmiyor (deploy.sh JS_TAVAN, pay 6.038 bayt).
// ══════════════════════════════════════════════════════════════════════════

const _birimler = <String, String>{
  'lira': 'lira', 'dolar': 'dolar', 'avro': 'avro', 'ton': 'ton',
  'dekar': 'dekar', 'hektar': 'hektar', 'kg': 'kg', 'litre': 'litre',
  'firma': 'firma', 'isletme': 'işletme', 'urun': 'ürün', 'kisi': 'kişi',
  'proje': 'proje', 'gun': 'gün', 'hafta': 'hafta', 'ay': 'ay', 'il': 'il',
  'ilce': 'ilçe', 'bas': 'baş', 'adet': 'adet', 'm3': 'm³', 'km': 'km',
};

/// 1.3e12 → "1,3 trilyon"; 1500 → "1.500"; 19.5 → "19,5".
String _sayi(num v) {
  for (final (esik, ad) in const [
    (1e12, 'trilyon'), (1e9, 'milyar'), (1e6, 'milyon')
  ]) {
    if (v.abs() >= esik) return '${_sayi(v / esik)} $ad';
  }
  final yuvarlak = v == v.roundToDouble();
  final s = yuvarlak ? v.round().toString() : v.toStringAsFixed(2);
  var parts = s.split('.');
  final tam = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');
  if (parts.length == 1) return tam;
  final kesir = parts[1].replaceAll(RegExp(r'0+$'), '');
  return kesir.isEmpty ? tam : '$tam,$kesir';
}

/// Hattın ölçüsü ([birim, değer]) okunur metne.
String olcuMetni(List<dynamic> o) {
  final birim = o[0] as String;
  final deger = (o[1] as num);
  if (birim == '%') return '%${_sayi(deger)}';
  final ad = _birimler[birim];
  return ad == null ? _sayi(deger) : '${_sayi(deger)} $ad';
}

const _aylar = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl',
  'Eki', 'Kas', 'Ara'];

String _zaman(String? iso) {
  final z = DateTime.tryParse(iso ?? '')?.toLocal();
  if (z == null) return '';
  final s = '${z.hour.toString().padLeft(2, '0')}.${z.minute.toString().padLeft(2, '0')}';
  return '${z.day} ${_aylar[z.month - 1]} $s';
}

Color get _metin => appIsDark ? Colors.white : Colors.black87;
Color get _soluk => appIsDark ? Colors.grey[400]! : Colors.grey[700]!;

// ── Kartın olay şeridi ────────────────────────────────────────────────────

class OlayEki extends ConsumerStatefulWidget {
  const OlayEki({super.key, required this.articleId, required this.degisti});

  final String articleId;

  /// Beklet ya da Derle'den sonra kuyruğu tazelemek için.
  final VoidCallback degisti;

  @override
  ConsumerState<OlayEki> createState() => _OlayEkiState();
}

class _OlayEkiState extends ConsumerState<OlayEki> {
  late final Future<_OlayVerisi?> _veri = _getir();
  bool _acik = false;
  bool _islemde = false;

  Future<_OlayVerisi?> _getir() async {
    final db = ref.read(supabaseClientProvider);
    try {
      final o = await db
          .from('olaylar')
          .select('id,adet,durum,yeni_bilgi,yeni_bilgi_zamani,red_cipi,dosya_id')
          .eq('article_id', widget.articleId)
          .maybeSingle();
      if (o == null) return null;
      final k = await db
          .from('raw_items')
          .select('url,baslik,kaynak,ilk_gorulme,bag_gerekcesi')
          .eq('olay_id', o['id'] as String)
          .order('ilk_gorulme', ascending: true);
      return _OlayVerisi(Map<String, dynamic>.from(o),
          List<Map<String, dynamic>>.from(k as List));
    } catch (_) {
      return null;
    }
  }

  void _bildir(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _beklet(String olayId, int saat) async {
    setState(() => _islemde = true);
    try {
      await ref
          .read(supabaseClientProvider)
          .rpc('olay_beklet', params: {'p_olay': olayId, 'p_saat': saat});
      _bildir('Kart $saat saat masadan çekildi; vakti gelince kendiliğinden döner.');
      widget.degisti();
    } catch (e) {
      _bildir('Bekletilemedi: $e');
    }
    if (mounted) setState(() => _islemde = false);
  }

  /// Yarın 09.00'a kaç saat var (en az 1).
  static int _yarinSabaha() {
    final s = DateTime.now();
    final hedef = DateTime(s.year, s.month, s.day + 1, 9);
    return (hedef.difference(s).inMinutes / 60).ceil().clamp(1, 48);
  }

  Future<void> _derle(_OlayVerisi v) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Derle',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text(
          '${v.kaynaklar.length} kaynak tek haberde toplanacak. Taslak yerinde '
          'yeniden yazılır; iller ya da açılar ara başlık olur. Dinleyici '
          'açıksa birkaç dakika sürer.',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Vazgeç')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Derle')),
        ],
      ),
    );
    if (onay != true) return;
    setState(() => _islemde = true);
    final ok = await isAc(ref, 'derle', v.olay['id'] as String);
    _bildir(ok
        ? 'Derleme sıraya alındı. Hat ekranından izleyebilirsiniz.'
        : 'Derleme işi açılamadı.');
    if (mounted) setState(() => _islemde = false);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_OlayVerisi?>(
      future: _veri,
      builder: (context, d) {
        final v = d.data;
        // Faz 1'den önce düşmüş taslakların olayı yok: şerit çizilmez.
        if (v == null) return const SizedBox.shrink();
        final n = v.kaynaklar.length;
        final yeniBilgi = (v.olay['yeni_bilgi'] as List?) ?? const [];
        final donus = yeniBilgi.isNotEmpty && v.olay['red_cipi'] != null;
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ActionChip(
                    avatar: Icon(
                        _acik ? Icons.expand_less_rounded : Icons.layers_rounded,
                        size: 16),
                    label: Text(n <= 1 ? 'Tek kaynak' : '$n kaynak'),
                    onPressed: n == 0 ? null : () => setState(() => _acik = !_acik),
                  ),
                  if (donus)
                    Chip(
                      avatar: const Icon(Icons.fiber_new_rounded, size: 16),
                      label: Text('Yeni bilgiyle döndü: '
                          '${yeniBilgi.map((o) => olcuMetni(o as List)).join(', ')}'),
                      backgroundColor: AppColors.wheat.withValues(alpha: 0.5),
                    ),
                  PopupMenuButton<int>(
                    enabled: !_islemde,
                    tooltip: 'Kartı bir süre masadan çek',
                    onSelected: (s) => _beklet(v.olay['id'] as String, s),
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 2, child: Text('2 saat')),
                      const PopupMenuItem(value: 6, child: Text('6 saat')),
                      PopupMenuItem(
                          value: _yarinSabaha(),
                          child: const Text('Yarın sabah 09.00')),
                    ],
                    child: const Chip(
                      avatar: Icon(Icons.schedule_rounded, size: 16),
                      label: Text('Beklet'),
                    ),
                  ),
                  if (n >= 2)
                    ActionChip(
                      avatar: const Icon(Icons.merge_type_rounded, size: 16),
                      label: const Text('Derle'),
                      onPressed: _islemde ? null : () => _derle(v),
                    ),
                ],
              ),
              if (_acik) ...[
                const SizedBox(height: 6),
                for (final k in v.kaynaklar)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: '${k['kaynak'] ?? '?'} · ${_zaman(k['ilk_gorulme'] as String?)}  ',
                            style: GoogleFonts.inter(
                                fontSize: 12, fontWeight: FontWeight.w700, color: _soluk)),
                        TextSpan(
                            text: (k['baslik'] as String?) ?? '',
                            style: GoogleFonts.inter(fontSize: 12.5, color: _metin)),
                      ]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _OlayVerisi {
  _OlayVerisi(this.olay, this.kaynaklar);
  final Map<String, dynamic> olay;
  final List<Map<String, dynamic>> kaynaklar;
}

Future<bool> isAc(WidgetRef ref, String tur, String hedef) async {
  try {
    await ref.read(supabaseClientProvider).from('agent_jobs').insert(
        {'status': 'pending', 'job_type': tur, 'hedef': hedef});
    return true;
  } catch (_) {
    return false;
  }
}

// ── Güncelleme önerileri ──────────────────────────────────────────────────
//
// Yayındaki bir olaya yeni bilgi (olayda olmayan bir sayı) taşıyan kaynak
// bağlanınca hat `guncelleme_adayi`nı açıyor. Kuyruğun tepesinde durur;
// öneri yoksa hiçbir şey çizilmez. Belgedeki geçiş ölçütü: "aynı olay
// ikinci kez yalnız güncelleme olarak çıkıyor".

class GuncellemeOnerileri extends ConsumerStatefulWidget {
  const GuncellemeOnerileri({super.key});

  @override
  ConsumerState<GuncellemeOnerileri> createState() => _GuncellemeOnerileriState();
}

class _GuncellemeOnerileriState extends ConsumerState<GuncellemeOnerileri> {
  late Future<List<Map<String, dynamic>>> _veri = _getir();
  final Set<String> _islemde = <String>{};

  Future<List<Map<String, dynamic>>> _getir() async {
    final db = ref.read(supabaseClientProvider);
    try {
      final o = List<Map<String, dynamic>>.from(await db
          .from('olaylar')
          .select('id,article_id,adet,yeni_bilgi,yeni_bilgi_zamani,yayin_zamani,son_guncelleme')
          .eq('guncelleme_adayi', true)
          .eq('durum', 'yayinda')
          .order('yeni_bilgi_zamani', ascending: false)
          .limit(20) as List);
      if (o.isEmpty) return o;
      final ids = [for (final x in o) x['article_id'] as String];
      final a = await db.from('articles').select('id,title').inFilter('id', ids);
      final basliklar = {
        for (final r in a as List) r['id'] as String: r['title'] as String? ?? ''
      };
      for (final x in o) {
        x['title'] = basliklar[x['article_id']] ?? '';
        final esik = (x['son_guncelleme'] ?? x['yayin_zamani']) as String?;
        var q = db.from('raw_items').select('kaynak,baslik,ilk_gorulme')
            .eq('olay_id', x['id'] as String);
        if (esik != null) q = q.gt('ilk_gorulme', esik);
        x['yeni_kaynaklar'] = List<Map<String, dynamic>>.from(
            await q.order('ilk_gorulme', ascending: true) as List);
      }
      return o;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _guncelle(Map<String, dynamic> x) async {
    final id = x['id'] as String;
    setState(() => _islemde.add(id));
    final ok = await isAc(ref, 'guncelle', id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ok
              ? 'Güncelleme sıraya alındı: habere tarihli ek yazılacak.'
              : 'Güncelleme işi açılamadı.')));
    }
  }

  Future<void> _kapat(Map<String, dynamic> x) async {
    final id = x['id'] as String;
    setState(() => _islemde.add(id));
    try {
      await ref
          .read(supabaseClientProvider)
          .rpc('olay_guncelleme_kapat', params: {'p_olay': id});
    } catch (_) {}
    if (mounted) setState(() => _veri = _getir());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _veri,
      builder: (context, d) {
        final liste = d.data ?? const [];
        if (liste.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Güncelleme önerileri · ${liste.length}',
                  style: GoogleFonts.inter(
                      fontSize: 14, fontWeight: FontWeight.w800, color: _metin)),
              const SizedBox(height: 4),
              Text('Yayındaki habere yeni bilgi taşıyan kaynak geldi.',
                  style: GoogleFonts.inter(fontSize: 12.5, color: _soluk)),
              for (final x in liste) _oneri(x),
            ],
          ),
        );
      },
    );
  }

  Widget _oneri(Map<String, dynamic> x) {
    final yeni = (x['yeni_bilgi'] as List?) ?? const [];
    final kaynaklar = (x['yeni_kaynaklar'] as List?) ?? const [];
    final islemde = _islemde.contains(x['id']);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appIsDark ? AppColors.darkGreen : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.wheat),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(x['title'] as String? ?? '',
              style: GoogleFonts.inter(
                  fontSize: 15, fontWeight: FontWeight.bold, color: _metin)),
          if (yeni.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Yeni bilgi: ${yeni.map((o) => olcuMetni(o as List)).join(', ')}',
                style: GoogleFonts.inter(
                    fontSize: 13, fontWeight: FontWeight.w600, color: _metin)),
          ],
          for (final k in kaynaklar.take(4))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${k['kaynak'] ?? '?'} · ${k['baslik'] ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 12.5, color: _soluk)),
            ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            FilledButton.icon(
              onPressed: islemde ? null : () => _guncelle(x),
              icon: const Icon(Icons.update_rounded, size: 18),
              label: const Text('Güncelle'),
            ),
            TextButton(
              onPressed: islemde ? null : () => _kapat(x),
              child: const Text('Gerek yok'),
            ),
          ]),
        ],
      ),
    );
  }
}
