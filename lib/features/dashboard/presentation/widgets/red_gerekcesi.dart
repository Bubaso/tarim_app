import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Red gerekçesi çipleri — haber hattı Faz 0 · Görünürlük
// ──────────────────────────────────────────────────────────────────────────
//  Vizyon belgesi (8 Aralık 2026): "Her red bir gerekçe çipi bırakır ve
//  makineyi eğitir." Bugüne kadar 1.834 reddin hiçbiri gerekçe taşımıyordu;
//  editörün neyi neden elediği bilinmiyordu.
//
//  "Reddet"e basınca çipler açılır ve ÇİPE DOKUNMAK REDDİN KENDİSİDİR, ayrı
//  bir onay adımı yok. Toplu redde eskiden bir onay penceresi vardı; çipler
//  onun yerini alıyor ve seçilen çip bütün seçime uygulanıyor.
//
//  Çipler makinenin dilidir: "Konu dışı" konu kapısını, "Eski" tazelik
//  kapısını, "Zaten yayında" yayımlanmış kapısını eğitecek (Faz 4). Kodlar
//  veritabanına (`decisions.gerekce`) yazılıyor; DEĞİŞTİRİLMEZ, yoksa geçmiş
//  kararlar okunamaz. Etiket değişebilir, kod değişmez.
// ══════════════════════════════════════════════════════════════════════════

enum RedGerekcesi {
  konuDisi('konu_disi', 'Konu dışı'),
  zatenYayinda('zaten_yayinda', 'Zaten yayında'),
  eski('eski', 'Eski'),
  etkisiDusuk('etkisi_dusuk', 'Etkisi düşük'),
  tanitim('tanitim', 'Tanıtım ya da reklam'),
  kaynakZayif('kaynak_zayif', 'Kaynak zayıf'),
  yorum('yorum', 'Yorum, haber değil'),
  baska('baska', 'Başka');

  const RedGerekcesi(this.kod, this.etiket);
  final String kod;
  final String etiket;

  /// Veritabanındaki koddan etikete; bilinmeyen kod olduğu gibi döner.
  static String etiketi(String kod) {
    for (final g in values) {
      if (g.kod == kod) return g.etiket;
    }
    // 'kopya': masa_ayari() "Başka · kopya…" notlu redleri ayrı sayar.
    return switch (kod) { 'gerekcesiz' => 'Gerekçesiz', 'kopya' => 'Kopya', _ => kod };
  }
}

class RedSecimi {
  const RedSecimi(this.gerekce, [this.not]);
  final RedGerekcesi gerekce;

  /// Yalnız "Başka" çipinde dolu: editörün kısa notu.
  final String? not;
}

/// Gerekçe çiplerini açar. Vazgeçilirse `null` döner ve red yapılmaz.
Future<RedSecimi?> redGerekcesiSor(BuildContext context, {int adet = 1}) {
  return showModalBottomSheet<RedSecimi>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _RedGerekcesiSayfasi(adet: adet),
  );
}

class _RedGerekcesiSayfasi extends StatefulWidget {
  const _RedGerekcesiSayfasi({required this.adet});
  final int adet;

  @override
  State<_RedGerekcesiSayfasi> createState() => _RedGerekcesiSayfasiState();
}

class _RedGerekcesiSayfasiState extends State<_RedGerekcesiSayfasi> {
  bool _notAcik = false;
  final _not = TextEditingController();

  @override
  void dispose() {
    _not.dispose();
    super.dispose();
  }

  void _baskaGonder() {
    final not = _not.text.trim();
    if (not.isEmpty) return;
    Navigator.of(context).pop(RedSecimi(RedGerekcesi.baska, not));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tek = widget.adet == 1;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tek
                ? 'Neden reddediyorsun?'
                : '${widget.adet} haberi neden reddediyorsun?',
            style: GoogleFonts.outfit(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            tek
                ? 'Çipe dokununca haber kalıcı olarak silinir; adresi kaydedilir, '
                    'hat bir daha getirmez.'
                : 'Seçtiğin çip ${widget.adet} habere birden uygulanır. Hepsi '
                    'kalıcı olarak silinir; hat bir daha getirmez.',
            style: tema.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in RedGerekcesi.values)
                ActionChip(
                  label: Text(g == RedGerekcesi.baska ? 'Başka…' : g.etiket),
                  onPressed: () {
                    if (g == RedGerekcesi.baska) {
                      setState(() => _notAcik = true);
                    } else {
                      Navigator.of(context).pop(RedSecimi(g));
                    }
                  },
                ),
            ],
          ),
          // Faz 1 · olayın red hafızası (kullanıcı kararı, 8 Ara 2026).
          const SizedBox(height: 10),
          Text(
            'Eski, Etkisi düşük, Kaynak zayıf: aynı olaya yeni bilgi gelirse '
            'kart masaya döner. Ötekiler olayı kalıcı kapatır.',
            style: tema.textTheme.bodySmall,
          ),
          if (_notAcik) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _not,
              autofocus: true,
              maxLength: 120,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _baskaGonder(),
              decoration: const InputDecoration(
                hintText: 'Kısa not: neden?',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _not,
                builder: (_, deger, __) => FilledButton(
                  onPressed: deger.text.trim().isEmpty ? null : _baskaGonder,
                  style: FilledButton.styleFrom(
                      backgroundColor: Colors.red.shade700),
                  child: Text(tek ? 'Reddet' : '${widget.adet} haberi reddet'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
