import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/supabase_client.dart';
import '../../../../core/theme/app_colors.dart';
import 'red_gerekcesi.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Hat sağlığı panosu — haber hattı Faz 0 · Görünürlük
// ──────────────────────────────────────────────────────────────────────────
//  Vizyon belgesi (8 Aralık 2026): "Pano her sabah tek ekranda üç soruyu
//  cevaplar: neyi kaçırdık, neyi iki kez verdik, hat çalışıyor mu."
//  Özetteki hedefler panonun ilk satırları; her faz kendi ölçüsünü ekleyecek.
//
//  ERTELİ PAKET. hat_ekrani.dart bu dosyayı `deferred as` ile içe aktarıyor:
//  kod ilk yüke girmiyor (deploy.sh JS_TAVAN, pay 7.400 bayttı). Sayılar
//  veritabanında `hat_sagligi()` içinde hesaplanıyor; burada yalnız çiziliyor.
// ══════════════════════════════════════════════════════════════════════════

/// Hunideki aşamalar akış sırasıyla. Kaynağı src/utils/ham_kayit.py'deki
/// AKIBET_SIRASI; burada yalnız gösterim için.
const _asamalar = <String, String>{
  'kara_liste': 'Kara liste',
  'anahtar_kelime': 'Anahtar kelime yok',
  'eski': 'Eski (besleme tarihi)',
  'eksik_alan': 'Eksik alan',
  'kabul': 'Yarıda kaldı',
  'yas_suzgeci': 'Eski (sayfa tarihi)',
  'kisa': 'Metin kısa',
  'red_hafizasi': 'Daha önce reddedilmiş',
  'mevcut': 'Zaten var',
  'mnt_kotasi': 'MNT kotası',
  'kopya': 'Kopya',
  'olaya_baglandi': 'Olaya bağlandı',
  'sinir': 'Koşu sınırı',
  'hata': 'Hata',
  'yazilamadi': 'Yazılamadı',
  'tarim_disi': 'Hat eledi (tarım dışı)',
  'onaya_dustu': 'Kuyruğa düştü',
};

const _aylar = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl',
  'Eki', 'Kas', 'Ara'];

class HatSagligiPaneli extends ConsumerStatefulWidget {
  const HatSagligiPaneli({super.key});

  @override
  ConsumerState<HatSagligiPaneli> createState() => _HatSagligiPaneliState();
}

class _HatSagligiPaneliState extends ConsumerState<HatSagligiPaneli> {
  late final Future<Map<String, dynamic>?> _veri = _getir();

  Future<Map<String, dynamic>?> _getir() async {
    try {
      final v = await ref.read(supabaseClientProvider).rpc('hat_sagligi');
      return v == null ? null : Map<String, dynamic>.from(v as Map);
    } catch (_) {
      return null;
    }
  }

  static const _metin = Colors.black87;
  static final _soluk = Colors.grey[700]!;
  static const _cizgi = Colors.black12;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _veri,
      builder: (context, d) {
        final govde = <Widget>[
          Text('Hat sağlığı',
              style: GoogleFonts.outfit(
                  fontSize: 22, fontWeight: FontWeight.w900, color: _metin)),
          const SizedBox(height: 4),
          Text('Neyi kaçırdık, neyi iki kez verdik, hat çalışıyor mu.',
              style: GoogleFonts.inter(fontSize: 13, color: _soluk)),
          const SizedBox(height: 14),
        ];
        if (d.connectionState != ConnectionState.done) {
          govde.add(const LinearProgressIndicator(minHeight: 2));
        } else if (d.data == null) {
          govde.add(_not('Pano verisi alınamadı. Veritabanı göçü '
              '(sql/2026-12-08_hat_gorunurlugu.sql) uygulanmamış olabilir.'));
        } else {
          govde.addAll(_icerik(d.data!, MediaQuery.of(context).size.width < 600));
        }
        return Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: govde);
      },
    );
  }

  List<Widget> _icerik(Map<String, dynamic> v, bool dar) {
    final denetim = _harita(v['denetim']);
    final kosu = _harita(v['son_kosu']);
    final cipler = _harita(v['cipler_7g']) ?? const {};
    final redToplam = cipler.values.fold<int>(0, (t, n) => t + _int(n));
    final gerekcesiz = _int(cipler['gerekcesiz']);

    final kutular = <Widget>[
      _oranKutusu('Ulusal yakalama', denetim, 'ulusal_yakalanan', 'ulusal_toplam',
          hedef: 'hedef %90', alarm: 0.8),
      _oranKutusu('Yerel yakalama', denetim, 'yerel_yakalanan', 'yerel_toplam',
          hedef: 'hedef %60', alarm: 0.4),
      _kutu(
        'Kopya (30 gün)',
        denetim == null || _int(denetim['kuyruk_toplam']) == 0
            ? '—'
            : _yuzde(_int(denetim['kuyruk_kopya']), _int(denetim['kuyruk_toplam'])),
        'hedef %5 altı',
        uyari: denetim != null &&
            _int(denetim['kuyruk_toplam']) > 0 &&
            _int(denetim['kuyruk_kopya']) / _int(denetim['kuyruk_toplam']) > 0.05,
      ),
      _kutu(
        'Gerekçeli red (7 gün)',
        redToplam == 0 ? '—' : _yuzde(redToplam - gerekcesiz, redToplam),
        redToplam == 0 ? 'henüz red yok' : '$redToplam red',
        uyari: gerekcesiz > 0,
      ),
    ];

    return [
      GridView.count(
        crossAxisCount: dar ? 2 : 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: dar ? 1.6 : 1.7,
        children: kutular,
      ),
      if (denetim == null)
        _not('Henüz yakalama denetimi yok. Hattın klasöründe '
            '`python -m src.yakalama_denetimi` ile çalışır.')
      else
        _altSatir('Son denetim ${_tarih(denetim['olusturuldu'])} · pencere '
            '${_tarih(denetim['pencere_basi'], saat: false)} – '
            '${_tarih(denetim['pencere_sonu'], saat: false)}'
            '${_int(denetim['elle_bakilacak']) > 0 ? ' · ${denetim['elle_bakilacak']} olay elle bakılacak' : ''}'),
      const SizedBox(height: 20),
      _baslik('Son koşu'),
      if (kosu == null)
        _not('Henüz koşu kaydı yok; ilk çekimden sonra dolacak.')
      else
        ..._kosu(kosu),
      const SizedBox(height: 20),
      _baslik('Red çipleri · son 7 gün'),
      if (redToplam == 0)
        _not('Son 7 günde kuyruktan red yok.')
      else
        ..._cipler(cipler, redToplam),
      if (denetim != null) ...[
        const SizedBox(height: 20),
        _baslik('Kaçan olaylar · son denetim'),
        ..._kacanlar(denetim['kacanlar']),
      ],
      const SizedBox(height: 14),
      _altSatir('Ham öğe kaydı: son 7 günde '
          '${_sayi((_harita(v['huni_7g']) ?? const {}).values.fold<int>(0, (t, n) => t + _int(n)))} '
          'tekil öğe · tablo ${v['ham_boyut'] ?? '—'}'),
    ];
  }

  List<Widget> _kosu(Map<String, dynamic> k) {
    final huni = _harita(k['huni']) ?? const {};
    final sira = _asamalar.keys.toList();
    int enAz(String asama) {
      final i = sira.indexOf(asama);
      var t = 0;
      for (final e in huni.entries) {
        final j = sira.indexOf(e.key);
        if (j >= i && j >= 0) t += _int(e.value);
      }
      return t;
    }

    final coktu = k['durum'] == 'coktu';
    final basamaklar = [
      ('Görülen', _int(huni['gorulen_tekil'])),
      ('Çekimden geçen', enAz('kabul')),
      ('Yeni', enAz('mnt_kotasi')),
      ('İşlenen', enAz('hata')),
      ('Kuyruğa düşen', _int(huni['onaya_dustu'])),
    ];
    final dusenler = [
      for (final a in sira)
        if (a != 'onaya_dustu' && _int(huni[a]) > 0) '${_asamalar[a]} ${_sayi(_int(huni[a]))}',
    ];
    return [
      _altSatir('${_tarih(k['basladi'])} · ${k['tetik'] ?? '—'} · '
          '${coktu ? 'ÇÖKTÜ' : k['durum'] == 'bitti' ? 'bitti' : 'sürüyor'}'
          '${_int(k['hatali_kaynak']) > 0 ? ' · ${k['hatali_kaynak']} kaynak okunamadı' : ''}',
          renk: coktu ? Colors.red.shade700 : null),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < basamaklar.length; i++) ...[
            if (i > 0) Icon(Icons.chevron_right_rounded, size: 16, color: _soluk),
            Text('${basamaklar[i].$1} ',
                style: GoogleFonts.inter(fontSize: 12.5, color: _soluk)),
            Text(_sayi(basamaklar[i].$2),
                style: GoogleFonts.outfit(
                    fontSize: 16, fontWeight: FontWeight.w800, color: _metin)),
          ],
        ],
      ),
      if (dusenler.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text('Düşenler: ${dusenler.join(' · ')}',
            style: GoogleFonts.inter(fontSize: 12, color: _soluk, height: 1.45)),
      ],
      if (coktu && k['hata'] != null) ...[
        const SizedBox(height: 6),
        Text('${k['hata']}',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 12, color: Colors.red.shade700)),
      ],
    ];
  }

  List<Widget> _cipler(Map<String, dynamic> cipler, int toplam) {
    final sirali = cipler.entries.toList()
      ..sort((a, b) => _int(b.value).compareTo(_int(a.value)));
    final ilk = sirali.first;
    return [
      for (final e in sirali)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            SizedBox(
              width: 150,
              child: Text(RedGerekcesi.etiketi(e.key),
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 12.5, color: _metin)),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: _int(e.value) / toplam,
                  minHeight: 8,
                  backgroundColor: _cizgi,
                  color: e.key == 'gerekcesiz'
                      ? Colors.grey.shade500
                      : AppColors.primaryGreen,
                ),
              ),
            ),
            SizedBox(
              width: 70,
              child: Text('${_int(e.value)} · ${_yuzde(_int(e.value), toplam)}',
                  textAlign: TextAlign.right,
                  style: GoogleFonts.inter(fontSize: 12, color: _soluk)),
            ),
          ]),
        ),
      if (ilk.key != 'gerekcesiz' && _int(ilk.value) * 2 > toplam && toplam >= 10)
        _altSatir('«${RedGerekcesi.etiketi(ilk.key)}» redlerin yarısından fazlası: '
            'bu kapının kuralı makineye devredilmeye aday.',
            renk: Colors.orange.shade800),
    ];
  }

  List<Widget> _kacanlar(dynamic liste) {
    final olaylar = (liste is List) ? liste : const [];
    if (olaylar.isEmpty) return [_not('Son denetimde kaçan olay yok.')];
    return [
      for (final o in olaylar.whereType<Map>())
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: o['kapsam'] == 'yerel' ? 'YEREL  ' : 'ULUSAL  ',
                  style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: _soluk,
                      letterSpacing: 0.6)),
              TextSpan(
                  text: '${o['baslik']}',
                  style: GoogleFonts.inter(
                      fontSize: 13, fontWeight: FontWeight.w600, color: _metin)),
              TextSpan(
                  text: ' — ${o['kaynak_sayisi']} yayın organı · ilk: ${o['ilk_veren']}'
                      ' · ${o['nerede'] == 'elendi' ? 'bizde elendi: ${_asamalar[o['akibet']] ?? o['akibet']}' : 'bizde görülmedi'}',
                  style: GoogleFonts.inter(fontSize: 12, color: _soluk)),
            ]),
          ),
        ),
    ];
  }

  // ── Yapı taşları ─────────────────────────────────────────────────────────

  Widget _oranKutusu(String baslik, Map<String, dynamic>? d, String pay,
      String payda, {required String hedef, required double alarm}) {
    if (d == null || _int(d[payda]) == 0) return _kutu(baslik, '—', hedef);
    final y = _int(d[pay]), t = _int(d[payda]);
    return _kutu(baslik, '$y/$t · ${_yuzde(y, t)}', hedef, uyari: y / t < alarm);
  }

  Widget _kutu(String baslik, String deger, String alt, {bool uyari = false}) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: uyari ? Colors.orange.shade400 : _cizgi,
              width: uyari ? 1.4 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(baslik,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                    fontSize: 11.5, fontWeight: FontWeight.w600, color: _soluk)),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(deger,
                  style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      color: _metin)),
            ),
            const SizedBox(height: 3),
            Text(alt,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(fontSize: 11, color: _soluk)),
          ],
        ),
      );

  Widget _baslik(String metin) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(metin,
            style: GoogleFonts.outfit(
                fontSize: 16, fontWeight: FontWeight.w800, color: _metin)),
      );

  Widget _not(String metin) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(metin,
            style: GoogleFonts.inter(fontSize: 12.5, color: _soluk, height: 1.45)),
      );

  Widget _altSatir(String metin, {Color? renk}) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(metin,
            style: GoogleFonts.inter(
                fontSize: 12, color: renk ?? _soluk, height: 1.4,
                fontWeight: renk != null ? FontWeight.w600 : FontWeight.w400)),
      );

  // ── Biçim ────────────────────────────────────────────────────────────────

  static Map<String, dynamic>? _harita(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : null;

  static int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  /// 3210 → "3.210"
  static String _sayi(int n) {
    final s = n.abs().toString();
    final b = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }

  /// 342/1021 → "%33,5"; tam sayıysa kesirsiz.
  static String _yuzde(int pay, int payda) {
    if (payda == 0) return '—';
    final o = 100 * pay / payda;
    final s = o == o.roundToDouble() ? o.toStringAsFixed(0) : o.toStringAsFixed(1);
    return '%${s.replaceAll('.', ',')}';
  }

  static String _tarih(dynamic iso, {bool saat = true}) {
    final z = DateTime.tryParse('$iso')?.toLocal();
    if (z == null) return '—';
    final gun = '${z.day} ${_aylar[z.month - 1]}';
    if (!saat) return gun;
    return '$gun ${z.hour.toString().padLeft(2, '0')}:${z.minute.toString().padLeft(2, '0')}';
  }
}
