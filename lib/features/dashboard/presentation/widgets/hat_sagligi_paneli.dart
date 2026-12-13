import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/supabase_client.dart';
import '../../../../core/theme/app_colors.dart';
import 'eleme_denetimi_bolumu.dart';
import 'masa_ayari_bolumu.dart';
import '../../../karsit/presentation/karsit_pano_satiri.dart';
import 'red_gerekcesi.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Hat sağlığı panosu — haber hattı Faz 0 · Görünürlük (+ Faz 1 olay ölçüleri)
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
  // Faz 2: il müdürlükleri gibi kuru kaynaklar kaydedilir, masaya açılmaz.
  'kuru': 'Kuru kaynak (masaya kapalı)',
  'anahtar_kelime': 'Anahtar kelime yok',
  // Faz 4: anahtar kelime tutmayanı konu kapısı da konu dışı buldu (src/konu_kapisi.py).
  'konu_disi': 'Konu dışı (konu kapısı)',
  'eski': 'Eski (besleme tarihi)',
  'eksik_alan': 'Eksik alan',
  'kabul': 'Yarıda kaldı',
  'yas_suzgeci': 'Eski (sayfa tarihi)',
  'kisa': 'Metin kısa',
  'red_hafizasi': 'Daha önce reddedilmiş',
  'mevcut': 'Zaten var',
  'mnt_kotasi': 'MNT kotası',
  // Faz 2: il müdürlüğü seçimi (hattın src/il_secimi.py).
  'raf': 'Rafa kondu (tören, toplantı)',
  'kopya': 'Kopya',
  'olaya_baglandi': 'Olaya bağlandı',
  'sinir': 'Koşu sınırı',
  'hata': 'Hata',
  'yazilamadi': 'Yazılamadı',
  'tarim_disi': 'Hat eledi (tarım dışı)',
  'onaya_dustu': 'Kuyruğa düştü',
};

/// Olay modelinin bağlama gerekçeleri (src/olaylastirma.py).
const _bagGerekcesi = <String, String>{
  'metin': 'aynı metin',
  'anlam': 'anlam yakın',
  'kanit': 'ortak sayı',
  'hakem': 'hakem',
  'seri': 'aynı program (seri)',
};

const _aylar = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl',
  'Eki', 'Kas', 'Ara'];

class HatSagligiPaneli extends ConsumerStatefulWidget {
  const HatSagligiPaneli(
      {super.key, this.ornek, this.ornekKarne, this.ornekSecim, this.ornekYerel});

  /// Yalnız sınama için: veritabanı yerine bu `hat_sagligi()` cevabı çizilir.
  @visibleForTesting
  final Map<String, dynamic>? ornek;

  /// Yalnız sınama için: `kaynak_karnesi()` cevabı. `ornek` verilmişse
  /// veritabanına hiç gidilmez; bu boşsa karne "alınamadı" diye çizilir.
  @visibleForTesting
  final Map<String, dynamic>? ornekKarne;

  /// Yalnız sınama için: `secim_kararlari` satırları (il müdürlüğü seçimi).
  @visibleForTesting
  final List<Map<String, dynamic>>? ornekSecim;

  /// Yalnız sınama için: yerel basın, `{'ozet': secim_ozeti(), 'raf': [satırlar]}`.
  @visibleForTesting
  final Map<String, dynamic>? ornekYerel;

  @override
  ConsumerState<HatSagligiPaneli> createState() => _HatSagligiPaneliState();
}

class _HatSagligiPaneliState extends ConsumerState<HatSagligiPaneli> {
  late final Future<Map<String, dynamic>?> _veri = _getir();

  Future<Map<String, dynamic>?> _getir() async {
    if (widget.ornek != null) return widget.ornek;
    try {
      final v = await ref.read(supabaseClientProvider).rpc('hat_sagligi');
      return v == null ? null : Map<String, dynamic>.from(v as Map);
    } catch (_) {
      return null;
    }
  }

  /// Faz 2 · kaynak karnesi (hattın sql/2026-12-08_z_kaynak_karnesi.sql).
  late final Future<Map<String, dynamic>?> _karne = _karneGetir();

  Future<Map<String, dynamic>?> _karneGetir() async {
    if (widget.ornek != null) return widget.ornekKarne;
    try {
      final v = await ref
          .read(supabaseClientProvider)
          .rpc('kaynak_karnesi', params: {'p_gun': 7});
      return v == null ? null : Map<String, dynamic>.from(v as Map);
    } catch (_) {
      return null;
    }
  }

  /// Faz 2 · il müdürlüğü seçimi (hattın sql/2026-12-08_zz_il_secimi.sql):
  /// son 7 günün kararları. Rafa kalkanlar buradan masaya alınır.
  late final Future<List<Map<String, dynamic>>?> _secim = _secimGetir();
  final _alinan = <String>{};
  final _alinamayan = <String>{};
  final _bekleyen = <String>{};
  bool _tumRaf = false;

  Future<List<Map<String, dynamic>>?> _secimGetir() async {
    if (widget.ornek != null) return widget.ornekSecim;
    try {
      final v = await ref
          .read(supabaseClientProvider)
          .from('secim_kararlari')
          .select('url,il,baslik,karar,program,gerekce,elle,zaman')
          .eq('katman', 'il_mudurlugu')
          .gte('zaman',
              DateTime.now().toUtc().subtract(const Duration(days: 7)).toIso8601String())
          .order('zaman', ascending: false)
          .limit(1000);
      return [for (final r in v) Map<String, dynamic>.from(r)];
    } catch (_) {
      return null;
    }
  }

  /// Faz 2 · 3. basamak, yerel basın (hattın sql/2026-12-08_zzz_yerel_basin.sql).
  /// Haftada ~2.000 karar: sayılar secim_ozeti()'nden, raf listesi en yeni 60.
  late final Future<(Map<String, dynamic>?, List<Map<String, dynamic>>?)> _yerel =
      _yerelGetir();
  bool _tumYerelRaf = false;

  Future<(Map<String, dynamic>?, List<Map<String, dynamic>>?)> _yerelGetir() async {
    if (widget.ornek != null) {
      final o = widget.ornekYerel;
      return (
        _harita(o?['ozet']),
        (o?['raf'] as List?)?.map((r) => Map<String, dynamic>.from(r as Map)).toList(),
      );
    }
    final db = ref.read(supabaseClientProvider);
    Map<String, dynamic>? ozet;
    List<Map<String, dynamic>>? raf;
    try {
      ozet = _harita(await db.rpc('secim_ozeti', params: {'p_gun': 7}));
    } catch (_) {}
    try {
      final v = await db
          .from('secim_kararlari')
          .select('url,il,kaynak,baslik,karar,gerekce,elle,zaman')
          .eq('katman', 'yerel_basin')
          .inFilter('tur', ['haber', 'toren'])
          .or('karar.eq.raf,elle.eq.true')
          .gte('zaman',
              DateTime.now().toUtc().subtract(const Duration(days: 7)).toIso8601String())
          .order('zaman', ascending: false)
          .limit(60);
      raf = [for (final r in v) Map<String, dynamic>.from(r)];
    } catch (_) {}
    return (ozet, raf);
  }

  /// Rafdaki haberi masaya geri gönderir; hat sonraki çekimde getirir.
  Future<void> _masayaAl(String url) async {
    setState(() => _bekleyen.add(url));
    var tamam = true;
    if (widget.ornek == null) {
      try {
        await ref.read(supabaseClientProvider).rpc('rafdan_al', params: {'p_url': url});
      } catch (_) {
        tamam = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _bekleyen.remove(url);
      if (tamam) {
        _alinan.add(url);
        _alinamayan.remove(url);
      } else {
        _alinamayan.add(url);
      }
    });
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

    final olcum = _harita(v['olay_olcumu']);
    final kararlar = _int(olcum?['karar_toplam']);
    final kopya = _int(olcum?['kopya']);
    final cifte = _int(olcum?['cifte_yayin']);

    final kutular = <Widget>[
      _oranKutusu('Ulusal yakalama', denetim, 'ulusal_yakalanan', 'ulusal_toplam',
          hedef: 'hedef %90', alarm: 0.8),
      _oranKutusu('Yerel yakalama', denetim, 'yerel_yakalanan', 'yerel_toplam',
          hedef: 'hedef %60', alarm: 0.4),
      // Faz 1 geçiş ölçütü. Hat hesaplıyor (src/olay_olcumu.py): taban
      // ölçüt + bağımsız denetçi + editörün "Zaten yayında" çipi.
      _kutu(
        'Kopya · Faz 1',
        kararlar == 0 ? '—' : '$kopya/$kararlar · ${_yuzde(kopya, kararlar)}',
        'hedef %5 altı',
        uyari: kararlar > 0 && kopya / kararlar > 0.05,
      ),
      _kutu(
        'Çifte yayın',
        olcum == null ? '—' : _sayi(cifte),
        olcum == null ? 'hedef 0' : '${_sayi(_int(olcum['yayin_toplam']))} yayında · hedef 0',
        uyari: cifte > 0,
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
        crossAxisCount: dar ? 2 : 5,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: dar ? 1.6 : 1.5,
        children: kutular,
      ),
      if (denetim == null)
        _not('Henüz yakalama denetimi yok. Hattın klasöründe '
            '`python -m src.yakalama_denetimi` ile çalışır.')
      else
        _altSatir('Son denetim ${_tarih(denetim['olusturuldu'])} · pencere '
            '${_tarih(denetim['pencere_basi'], saat: false)} – '
            '${_tarih(denetim['pencere_sonu'], saat: false)}'
            '${_int(denetim['elle_bakilacak']) > 0 ? ' · ${denetim['elle_bakilacak']} olay elle bakılacak' : ''}'
            '${_int(denetim['kuyruk_toplam']) > 0 ? ' · taban ölçütle 30 günlük kopya ${_yuzde(_int(denetim['kuyruk_kopya']), _int(denetim['kuyruk_toplam']))}' : ''}'),
      const SizedBox(height: 20),
      // Faz 4 · 1. basamak: editörün günlük işi, bu yüzden ölçümlerin üstünde.
      ElemeDenetimiBolumu(ornek: widget.ornek != null ? const [] : null),
      const SizedBox(height: 20),
      // Faz 4 · 4. basamak: masa puanı editörün kararıyla karşılaştırılır.
      MasaAyariBolumu(ornek: widget.ornek != null ? const {} : null),
      const SizedBox(height: 20),
      // Karşıt haber K4: masanın özeti ve geçiş ölçütü (ayrı dosya).
      if (widget.ornek == null) ...[
        const KarsitPanoSatiri(),
        const SizedBox(height: 20),
      ],
      _baslik('Son koşu'),
      if (kosu == null)
        _not('Henüz koşu kaydı yok; ilk çekimden sonra dolacak.')
      else
        ..._kosu(kosu),
      const SizedBox(height: 20),
      _baslik('Olaylar · son 7 gün'),
      ..._olaylar(_harita(v['olaylar_7g']), olcum, v['son_baglar']),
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
      const SizedBox(height: 20),
      _karneBolumu(),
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

  /// Faz 1 · olay modeli: huni, kopya kümeleri, son bağlananlar.
  List<Widget> _olaylar(
      Map<String, dynamic>? o, Map<String, dynamic>? olcum, dynamic baglar) {
    if (o == null) {
      return [_not('Olay verisi yok. Göç (sql/2026-12-08_olay_olcumu.sql) '
          'uygulanmamış olabilir.')];
    }
    final parcalar = [
      ('Yeni olay', _int(o['yeni'])),
      ('tarım dışı kapanan', _int(o['tarim_disi'])),
      ('olaya bağlanan kaynak', _int(o['baglanan'])),
      ('yayındaki olaya bağlanan', _int(o['yayina_baglanan'])),
      ('güncelleme bekleyen', _int(o['guncelleme_bekleyen'])),
      ('güncellenen', _int(o['guncellenen'])),
      ('yeni bilgiyle dönen', _int(o['donen'])),
      ('bekletilen', _int(o['bekletilen'])),
    ];
    final sonrasi = _int(olcum?['yayin_sonrasi_kopya']);
    final kumeler = (olcum?['kumeler'] is List) ? olcum!['kumeler'] as List : const [];
    final bagListe = (baglar is List) ? baglar : const [];
    return [
      Text(parcalar.map((p) => '${p.$1} ${_sayi(p.$2)}').join(' · '),
          style: GoogleFonts.inter(fontSize: 12.5, color: _metin, height: 1.5)),
      if (olcum == null)
        _not('Henüz Faz 1 ölçümü yok. Hat her koşunun başında, dinleyici açıkken '
            'saatte bir ölçer; elle: `python -m src.olay_olcumu`.')
      else ...[
        _altSatir('Son ölçüm ${_tarih(olcum['olusturuldu'])} · '
            '${_tarih(olcum['pencere_basi'], saat: false)} tarihinden bu yana karar gören '
            '${_sayi(_int(olcum['karar_toplam']))} kart'),
        if (sonrasi > 0)
          _altSatir('Yayındaki olaya sonradan düşen ikinci kart: $sonrasi. '
              'Bu olaylar güncelleme olarak gelmeliydi.',
              renk: Colors.orange.shade800),
      ],
      if (kumeler.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('Kopyalar',
            style: GoogleFonts.inter(
                fontSize: 12.5, fontWeight: FontWeight.w700, color: _metin)),
        const SizedBox(height: 4),
        for (final k in kumeler.whereType<Map>()) _kopyaKumesi(k),
      ],
      if (bagListe.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('Son bağlananlar',
            style: GoogleFonts.inter(
                fontSize: 12.5, fontWeight: FontWeight.w700, color: _metin)),
        const SizedBox(height: 2),
        Text('Yanlış bağlama burada görünür: başka bir haber, başka bir olayın '
            'kaynağı olmuşsa ayrı kart açmadı demektir.',
            style: GoogleFonts.inter(fontSize: 11.5, color: _soluk, height: 1.4)),
        const SizedBox(height: 6),
        for (final b in bagListe.whereType<Map>()) _bag(b),
      ],
    ];
  }

  Widget _kopyaKumesi(Map k) {
    final kartlar = (k['kartlar'] is List) ? (k['kartlar'] as List).whereType<Map>() : const <Map>[];
    String durum(Map x) => x['durum'] == 'yayin'
        ? 'yayında'
        : 'red${x['cip'] != null ? ': ${RedGerekcesi.etiketi('${x['cip']}')}' : ''}';
    final kenar = kartlar.map((x) => x['kenar']).whereType<String>().toSet().join(', ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text.rich(TextSpan(children: [
        for (final (i, x) in kartlar.indexed) ...[
          if (i > 0)
            TextSpan(text: '  ⟷  ', style: GoogleFonts.inter(fontSize: 12, color: _soluk)),
          TextSpan(
              text: '${x['baslik']}',
              style: GoogleFonts.inter(
                  fontSize: 12.5, fontWeight: FontWeight.w600, color: _metin)),
          TextSpan(
              text: ' (${durum(x)})',
              style: GoogleFonts.inter(fontSize: 12, color: _soluk)),
        ],
        if (kenar.isNotEmpty)
          TextSpan(
              text: ' · $kenar',
              style: GoogleFonts.inter(fontSize: 11.5, color: _soluk)),
      ])),
    );
  }

  Widget _bag(Map b) {
    final benzerlik = b['benzerlik'] is num
        ? ' ${(b['benzerlik'] as num).toStringAsFixed(2).replaceAll('.', ',')}'
        : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(TextSpan(children: [
        TextSpan(
            text: '${b['baslik']}',
            style: GoogleFonts.inter(
                fontSize: 12.5, fontWeight: FontWeight.w600, color: _metin)),
        TextSpan(
            text: ' — ${b['kaynak'] ?? '?'}  →  ',
            style: GoogleFonts.inter(fontSize: 12, color: _soluk)),
        TextSpan(
            text: '${b['olay']}',
            style: GoogleFonts.inter(fontSize: 12.5, color: _metin)),
        TextSpan(
            text: ' · ${_bagGerekcesi[b['bag_gerekcesi']] ?? b['bag_gerekcesi'] ?? '?'}$benzerlik'
                ' · ${_tarih(b['zaman'])}',
            style: GoogleFonts.inter(fontSize: 11.5, color: _soluk)),
      ])),
    );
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

  // ── Faz 2 · kaynak karnesi ──────────────────────────────────────────────

  Widget _karneBolumu() => FutureBuilder<Map<String, dynamic>?>(
        future: _karne,
        builder: (context, d) {
          if (d.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator(minHeight: 2);
          }
          final k = d.data;
          if (k == null) {
            return _not('Kaynak karnesi alınamadı. Göç '
                '(sql/2026-12-08_z_kaynak_karnesi.sql) uygulanmamış olabilir.');
          }
          final gun = _int(k['pencere_gun']);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _baslik('İl müdürlükleri · son $gun gün'),
              ..._ilMudurlukleri(_harita(k['il_mudurlugu'])),
              _secimBolumu(),
              const SizedBox(height: 20),
              _baslik('Yerel basın · son $gun gün'),
              _yerelBolumu(_harita(k['yerel_basin'])),
              const SizedBox(height: 20),
              _baslik('Kaynaklar · son $gun gün'),
              ..._kaynaklar(k['kaynaklar']),
            ],
          );
        },
      );

  List<Widget> _ilMudurlukleri(Map<String, dynamic>? m) {
    if (m == null || (_int(m['tekil']) == 0 && _int(m['kuru_karar']) == 0)) {
      return [_not('Bu pencerede il müdürlüklerinden haber yok.')];
    }
    final hatalilar = (m['hatalilar'] is List)
        ? [
            for (final h in m['hatalilar'] as List)
              '$h'.replaceAll(' İl Tarım ve Orman Müdürlüğü', '')
          ]
        : const <String>[];
    final guncelleme = _int(m['kuru_guncelleme']);
    final onde = _int(m['kuru_onde']);
    final rakamlar = [
      ('Haberli il', '${_int(m['haberli_il'])}/${_int(m['il'])}'),
      ('Haber', _sayi(_int(m['tekil']))),
      ('Tam metin', _yuzde(_int(m['tam']), _int(m['tam']) + _int(m['kisa']))),
    ];
    return [
      Text('Haberler masaya açık. Makine tören, toplantı, ziyaret ve eğitim '
          'haberlerini rafa kaldırır; aynı programın en az üç ildeki haberleri '
          'masada tek kart olur. Rafta haber görürseniz "Masaya al" deyin, '
          'sonraki çekimde gelir.',
          style: GoogleFonts.inter(fontSize: 11.5, color: _soluk, height: 1.4)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 16,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final r in rakamlar)
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: '${r.$1} ',
                  style: GoogleFonts.inter(fontSize: 12.5, color: _soluk)),
              TextSpan(
                  text: r.$2,
                  style: GoogleFonts.outfit(
                      fontSize: 16, fontWeight: FontWeight.w800, color: _metin)),
            ])),
        ],
      ),
      if (_int(m['kuru_karar']) > 0)
        _altSatir('Açılmadan önceki kuru dönem: ${_sayi(_int(m['kuru_yeni_kart']))} yeni kart · '
            '${_sayi(_int(m['kuru_olaya']))} olaya kaynak'
            '${guncelleme > 0 ? ' ($guncelleme güncelleme önerisi)' : ''} · '
            '${_sayi(_int(m['kuru_birbirine']))} kendi aralarında bağlanırdı'),
      if (onde > 0)
        _altSatir('$onde olayda ulusal kaynaklarımızdan önce yayımladı.'),
      if (hatalilar.isNotEmpty)
        _altSatir('Okunamayan: ${hatalilar.join(', ')}',
            renk: Colors.red.shade700),
    ];
  }

  Widget _secimBolumu() => FutureBuilder<List<Map<String, dynamic>>?>(
        future: _secim,
        builder: (context, d) {
          if (d.connectionState != ConnectionState.done) return const SizedBox.shrink();
          final satirlar = d.data;
          if (satirlar == null) {
            return _not('Seçim kararları alınamadı. Göç '
                '(sql/2026-12-08_zz_il_secimi.sql) uygulanmamış olabilir.');
          }
          if (satirlar.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _secim7g(satirlar),
          );
        },
      );

  static const _rafIlk = 8;

  List<Widget> _secim7g(List<Map<String, dynamic>> satirlar) {
    int say(String k) => satirlar.where((r) => r['karar'] == k).length;
    final seriIl = <String, Set<String>>{};
    for (final r in satirlar) {
      if (r['karar'] == 'seri' && r['program'] != null) {
        seriIl.putIfAbsent('${r['program']}', () => <String>{}).add('${r['il']}');
      }
    }
    final seriler = seriIl.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    final raf = [
      for (final r in satirlar)
        if (r['karar'] == 'raf' || r['elle'] == true) r,
    ];

    return [
      const SizedBox(height: 10),
      Text.rich(TextSpan(children: [
        for (final (ad, k) in [('Masaya', 'masa'), ('Rafa', 'raf'), ('Seride', 'seri')]) ...[
          TextSpan(
              text: '$ad ',
              style: GoogleFonts.inter(fontSize: 12.5, color: _soluk)),
          TextSpan(
              text: '${_sayi(say(k))}   ',
              style: GoogleFonts.outfit(
                  fontSize: 16, fontWeight: FontWeight.w800, color: _metin)),
        ],
      ])),
      if (seriler.isNotEmpty)
        _altSatir('Seriler (masada tek kart): ${[
          for (final e in seriler) '${e.key} · ${e.value.length} il'
        ].join('; ')}'),
      if (raf.isNotEmpty)
        ..._rafListesi('Rafta', raf, _tumRaf, () => setState(() => _tumRaf = !_tumRaf)),
    ];
  }

  List<Widget> _rafListesi(
          String baslik, List<Map<String, dynamic>> raf, bool tum, VoidCallback degistir) =>
      [
        const SizedBox(height: 12),
        Text(baslik,
            style: GoogleFonts.inter(
                fontSize: 13, fontWeight: FontWeight.w700, color: _metin)),
        for (final r in tum ? raf : raf.take(_rafIlk)) _rafSatiri(r),
        if (raf.length > _rafIlk)
          TextButton(
            onPressed: degistir,
            child: Text(tum ? 'Daha az göster' : 'Tümünü göster (${raf.length})'),
          ),
      ];

  Widget _yerelBolumu(Map<String, dynamic>? karne) =>
      FutureBuilder<(Map<String, dynamic>?, List<Map<String, dynamic>>?)>(
        future: _yerel,
        builder: (context, d) {
          if (d.connectionState != ConnectionState.done) return const SizedBox.shrink();
          final (ozet, raf) = d.data ?? (null, null);
          if (ozet == null) {
            return _not('Yerel basın özeti alınamadı. Göç '
                '(sql/2026-12-08_zzz_yerel_basin.sql) uygulanmamış olabilir.');
          }
          final y = _harita(_harita(ozet['katmanlar'])?['yerel_basin']);
          if (y == null || _int(y['toplam']) == 0) {
            return _not('Bu pencerede yerel basından haber yok.');
          }
          final rakamlar = [
            ('Yayın', _sayi(_int(y['kaynak']))),
            ('İl', '${_int(y['il'])}'),
            ('Masaya', _sayi(_int(y['masa']))),
            ('Seride', _sayi(_int(y['seri']))),
            if (karne != null) ('Yayımlanan', _sayi(_int(karne['yayin']))),
          ];
          final tavan = _int(y['tavan']);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Yaklaşık 640 il gazetesi ve yerel haber sitesi. Makine yalnız o '
                  'ilde olan haberi masaya gönderir: üreticiyi bugün vuran olay her '
                  'zaman, öteki somut yerel haberler günde 10\'a kadar. Ülke çapı '
                  'haberin yerel kopyası, tören ve tarım dışı rafa kalkar.',
                  style: GoogleFonts.inter(fontSize: 11.5, color: _soluk, height: 1.4)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  for (final r in rakamlar)
                    Text.rich(TextSpan(children: [
                      TextSpan(
                          text: '${r.$1} ',
                          style: GoogleFonts.inter(fontSize: 12.5, color: _soluk)),
                      TextSpan(
                          text: r.$2,
                          style: GoogleFonts.outfit(
                              fontSize: 16, fontWeight: FontWeight.w800, color: _metin)),
                    ])),
                ],
              ),
              _altSatir('Rafta ${_sayi(_int(y['raf']))}'
                  '${tavan > 0 ? ' (${_sayi(tavan)} günlük tavandan)' : ''} · '
                  'ulusal kopya ${_sayi(_int(y['ulusal']))} · '
                  'tarım dışı ${_sayi(_int(y['disi']))}'),
              if (raf != null && raf.isNotEmpty)
                ..._rafListesi('Rafta · en yeni', raf, _tumYerelRaf,
                    () => setState(() => _tumYerelRaf = !_tumYerelRaf)),
            ],
          );
        },
      );

  Widget _rafSatiri(Map<String, dynamic> r) {
    final url = '${r['url']}';
    final alindi = r['elle'] == true || _alinan.contains(url);
    final bekliyor = _bekleyen.contains(url);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0x0F000000)))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: '${r['il'] ?? ''}'
                            '${r['kaynak'] != null ? ' · ${r['kaynak']}' : ''} · ',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: '${r['baslik'] ?? ''}'),
                  ]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 12.5, color: _metin, height: 1.35),
                ),
                if ((r['gerekce'] ?? '').toString().isNotEmpty)
                  Text('${r['gerekce']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 11.5, color: _soluk, height: 1.35)),
                if (_alinamayan.contains(url))
                  Text('Masaya alınamadı; yeniden deneyin.',
                      style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          alindi
              ? Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('Masaya alındı',
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.primaryGreen,
                          fontWeight: FontWeight.w700)),
                )
              : TextButton(
                  onPressed: bekliyor ? null : () => _masayaAl(url),
                  style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8)),
                  child: Text(bekliyor ? '…' : 'Masaya al'),
                ),
        ],
      ),
    );
  }

  static const _sutunlar = [
    ('Kaynak', 210.0),
    ('Yeni öğe', 72.0),
    ('Kuyruk', 64.0),
    ('Yayın', 56.0),
    ('Tam metin', 80.0),
    ('Öncü', 56.0),
    ('Durum', 96.0),
  ];

  static const _katmanAdi = {'kurum': 'KURUM', 'dunya': 'DÜNYA'};

  List<Widget> _kaynaklar(dynamic liste) {
    final satirlar = (liste is List) ? liste.whereType<Map>().toList() : const <Map>[];
    if (satirlar.isEmpty) return [_not('Bu pencerede kaynak kaydı yok.')];

    Widget hucre(String metin,
            {bool sag = true, Color? renk, FontWeight agirlik = FontWeight.w400}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
          child: Text(metin,
              textAlign: sag ? TextAlign.right : TextAlign.left,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                  fontSize: 12, color: renk ?? _metin, fontWeight: agirlik)),
        );

    final sorunlar = <String>[];
    final tablo = Table(
      columnWidths: {
        for (var i = 0; i < _sutunlar.length; i++)
          i: FixedColumnWidth(_sutunlar[i].$2),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _cizgi))),
          children: [
            for (final (i, s) in _sutunlar.indexed)
              hucre(s.$1, sag: i > 0, renk: _soluk, agirlik: FontWeight.w600),
          ],
        ),
        for (final s in satirlar)
          () {
            final durum = '${s['durum']}';
            final oran = s['metin_orani'];
            final alarm = s['metin_alarmi'] == true;
            final cok = _int(s['cok_kaynakli']);
            if (durum == 'hata') {
              sorunlar.add('${s['kaynak']}: ${s['son_hata'] ?? 'okunamadı'}');
            }
            final katman = _katmanAdi[s['katman']];
            return TableRow(
              decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0x0F000000)))),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${s['kaynak']}'),
                      if (katman != null)
                        TextSpan(
                            text: '  $katman',
                            style: GoogleFonts.inter(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: _soluk,
                                letterSpacing: 0.5)),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(fontSize: 12, color: _metin),
                  ),
                ),
                hucre(_sayi(_int(s['tekil']))),
                hucre(_sayi(_int(s['kuyruk']))),
                hucre(_sayi(_int(s['yayin']))),
                hucre(
                    oran is num ? _yuzde((oran * 100).round(), 100) : '—',
                    renk: alarm ? Colors.orange.shade800 : null,
                    agirlik: alarm ? FontWeight.w700 : FontWeight.w400),
                hucre(cok > 0 ? '${_int(s['ilk_veren'])}/$cok' : '—'),
                hucre(
                    durum == 'hata'
                        ? 'okunamıyor'
                        : durum == 'sessiz'
                            ? '3 gündür boş'
                            : 'çalışıyor',
                    renk: durum == 'hata'
                        ? Colors.red.shade700
                        : durum == 'sessiz'
                            ? Colors.orange.shade800
                            : _soluk,
                    agirlik: durum == 'canli' ? FontWeight.w400 : FontWeight.w700),
              ],
            );
          }(),
      ],
    );

    return [
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: tablo),
      _altSatir('Yeni öğe: pencerede ilk kez görülen haber. Öncü: birden çok '
          'kaynağın verdiği olaylardan kaçını ilk bu kaynak getirdi. Tam metin: '
          'sayfasından tam metni alınabilen haberlerin payı; turuncu ise bir '
          'önceki haftaya göre 40 puandan fazla düştü.'),
      for (final s in sorunlar) _altSatir(s, renk: Colors.red.shade700),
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
