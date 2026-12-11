// İL SAYFASI KARARI · onay kuyruğu kartındaki satır.
//
// ERTELİ: `olay_masasi.dart` bunu dışa veriyor, kuyruk o paketi zaten
// `deferred as` ile yüklüyor. 81 il listesi ve bu satır ilk yüke girmesin
// diye kuyruk ekranının içinde değil (JS payı dar).
//
// Hat TAVSİYE eder: yerel basından ve il müdürlüğünden gelen haber
// "yalnız il sayfası" doğar; ulusal kaynakta muhabir haberin ağırlıklı
// olarak tek ili ilgilendirdiğini söylediyse il yazılır ama haber genelde
// kalır. Kararı editör verir: yalnız il / yalnız genel / ikisi.
//
// "Yalnız il" seçilen haber manşete, kategoriye, son haberlere girmez; il
// sayfasında ve anasayfadaki il kutusunda görünür. Sosyal mecra işaretleri
// bundan BAĞIMSIZ: Instagram ve Facebook çipleri ne diyorsa o.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_dark_mode.dart';
import '../../../home/data/models/news_article.dart';
import '../../../home/providers/home_providers.dart';
import '../../../il/iller.dart';

class IlKarari extends ConsumerStatefulWidget {
  const IlKarari({super.key, required this.article, required this.degisti});
  final NewsArticle article;
  final VoidCallback degisti;

  @override
  ConsumerState<IlKarari> createState() => _IlKarariState();
}

class _IlKarariState extends ConsumerState<IlKarari> {
  bool _islemde = false;

  static const _renk = Color(0xFF00796B);
  static const _secenekler = <(String, String, IconData)>[
    ('il', 'Yalnız il sayfası', Icons.location_on_rounded),
    ('genel', 'Yalnız genel', Icons.public_rounded),
    ('ikisi', 'İkisi', Icons.layers_rounded),
  ];

  Color get _soluk => appIsDark ? Colors.grey[400]! : Colors.grey[700]!;

  Future<void> _yaz(String? il, String gorunum) async {
    final a = widget.article;
    if (il == a.il && gorunum == a.ilGorunum) return;
    setState(() => _islemde = true);
    final depo = ref.read(homeRepositoryProvider);
    final ok = await depo.alanlariGuncelle(a.id, {
      'il': il,
      'il_gorunum': il == null ? 'genel' : gorunum,
    });
    if (!mounted) return;
    setState(() => _islemde = false);
    widget.degisti();
    final ad = ilBul(il)?.ad;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(!ok
          ? 'İl kararı yazılamadı: ${depo.sonYazmaHatasi ?? 'yetki yok'}'
          : il == null
              ? 'İl kaldırıldı; haber genelde görünecek.'
              : switch (gorunum) {
                  'il' => 'Yalnız $ad sayfasında görünecek.',
                  'ikisi' => 'Hem genelde hem $ad sayfasında görünecek.',
                  _ => 'Yalnız genelde görünecek ($ad sayfasına girmez).',
                }),
    ));
  }

  Widget _cip(String deger, String etiket, IconData ikon) {
    final acik = widget.article.ilGorunum == deger;
    return InkWell(
      onTap: _islemde ? null : () => _yaz(widget.article.il, deger),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        constraints: const BoxConstraints(minHeight: 38),
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: acik ? _renk.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: acik
                  ? _renk.withValues(alpha: 0.6)
                  : (appIsDark ? Colors.white24 : Colors.black26)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ikon, size: 16, color: acik ? _renk : _soluk),
          const SizedBox(width: 6),
          Text(etiket,
              style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: acik ? FontWeight.w800 : FontWeight.w600,
                  color: acik ? _renk : _soluk)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.article;
    final il = ilBul(a.il);
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        PopupMenuButton<String>(
          tooltip: 'İli değiştir',
          enabled: !_islemde,
          onSelected: (slug) => _yaz(slug == '' ? null : slug,
              slug == '' ? 'genel' : a.ilGorunum),
          itemBuilder: (_) => [
            const PopupMenuItem(value: '', child: Text('İl yok')),
            for (final i in kIller)
              PopupMenuItem(value: i.slug, child: Text(i.ad)),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.edit_location_alt_outlined,
                  size: 16, color: il == null ? _soluk : _renk),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                    il == null
                        ? 'İl yok · ata'
                        : 'Ağırlıklı olarak ilgilendirdiği il: ${il.ad}',
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: il == null ? _soluk : _renk)),
              ),
            ]),
          ),
        ),
        if (il != null)
          for (final (deger, etiket, ikon) in _secenekler)
            _cip(deger, etiket, ikon),
      ],
    );
  }
}
