import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Düzeltme notu (Faz 3 · düzeltme akışı) — panel
// ──────────────────────────────────────────────────────────────────────────
//  Yayındaki bir haber panelde kaydedilirken sorulur: değişiklik esasa
//  ilişkin bir yanlışı mı düzeltiyor, yoksa yazım/biçim mi? Esas düzeltmede
//  editör okura bir not yazar; not `haber_duzeltmeleri` tablosuna tarihli
//  düşer ve haberin künyesinde "Düzeltme" başlığıyla görünür (göç:
//  20261210200000_duzeltme_akisi.sql). Yayın ilkeleri sayfası da bunu vaat
//  ediyor: "haklı bulunan düzeltmeler haberin üzerine tarih damgasıyla
//  işlenir".
//
//  ERTELİ PAKET: dashboard_screen.dart `deferred as` ile içe aktarıyor; ilk
//  yükün JS payı dolu (deploy.sh, JS_TAVAN).
// ══════════════════════════════════════════════════════════════════════════

/// Kaydetmeden önce sorar. Dönüş: `null` vazgeç, boş dize küçük düzenleme
/// (not yok), dolu dize okura gösterilecek düzeltme notu.
Future<String?> duzeltmeSor(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _DuzeltmeDiyalogu(),
  );
}

/// Notu yazar; İngilizcesi [cevir] ile (çeviri düşerse İngilizce sayfa
/// Türkçe notu gösterir). Hata metni döner, başarıda `null`.
Future<String?> duzeltmeKaydet({
  required String haberId,
  required String aciklama,
  required Future<String?> Function(String) cevir,
}) async {
  String? en;
  try {
    en = await cevir(aciklama);
  } catch (_) {}
  try {
    await Supabase.instance.client.from('haber_duzeltmeleri').insert({
      'article_id': haberId,
      'aciklama': aciklama,
      if ((en ?? '').trim().isNotEmpty) 'aciklama_en': en!.trim(),
    });
    return null;
  } catch (e) {
    return '$e';
  }
}

class _DuzeltmeDiyalogu extends StatefulWidget {
  const _DuzeltmeDiyalogu();

  @override
  State<_DuzeltmeDiyalogu> createState() => _DuzeltmeDiyaloguState();
}

class _DuzeltmeDiyaloguState extends State<_DuzeltmeDiyalogu> {
  final _not = TextEditingController();
  bool _duzeltme = false;

  @override
  void dispose() {
    _not.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final yeterli = _not.text.trim().length >= 10;
    return AlertDialog(
      title: const Text('Yayındaki haber değişiyor'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RadioGroup<bool>(
              groupValue: _duzeltme,
              onChanged: (v) => setState(() => _duzeltme = v ?? false),
              child: const Column(
                children: [
                  RadioListTile<bool>(
                    value: false,
                    title: Text('Küçük düzenleme'),
                    subtitle: Text('Yazım, noktalama, biçim. Okura not düşülmez.'),
                  ),
                  RadioListTile<bool>(
                    value: true,
                    title: Text('Düzeltme'),
                    subtitle: Text(
                        'Bir bilgi yanlıştı: sayı, ad, tarih, yer ya da iddia. '
                        'Okura tarihli bir not gösterilir.'),
                  ),
                ],
              ),
            ),
            if (_duzeltme) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _not,
                autofocus: true,
                maxLines: 4,
                maxLength: 800,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Okura not',
                  hintText: 'Bu haberin ilk sürümünde … yazıyordu; doğrusu … '
                      'olduğu için düzeltildi.',
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: !_duzeltme
              ? () => Navigator.pop(context, '')
              : (yeterli ? () => Navigator.pop(context, _not.text.trim()) : null),
          child: Text(_duzeltme ? 'Kaydet ve notu ekle' : 'Kaydet'),
        ),
      ],
    );
  }
}
