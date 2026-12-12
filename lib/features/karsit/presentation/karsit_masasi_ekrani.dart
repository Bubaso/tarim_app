import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/supabase_client.dart';
import '../../../core/theme/app_dark_mode.dart';
import '../../home/providers/home_providers.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Karşıt masa — karşıt haber hattı K1 (13 Aralık 2026)
// ──────────────────────────────────────────────────────────────────────────
//  Kara listedeki yayının tarım haberlerini tarayan hattın editör yüzü.
//  "Tara" düğmesi `agent_jobs`'a `karsit_tara` işi yazar; Mac'teki
//  dinleyici tarayıcıyı ve şüphe hakemini çalıştırır
//  (tarim_ai_pipeline/src/karsit/). Masada şüpheye göre sıralı en çok 15
//  aday durur; editör her birine "Bakılmalı" ya da "Geç" der. K1'in geçiş
//  ölçütü bu hükümlerle hakemin uyumu (karsit_hakem_uyumu görünümü).
//
//  `karsit_adaylar` sütun bazlı izinli: editör ham metni okuyamaz. Bu yüzden
//  sorgular sütunları ADIYLA ister; `select('*')` izin hatası verir.
//
//  Panel ertelenmiş pakette (app_router `deferred as panel_ekran`); bu
//  dosya ilk yüke girmez.
// ══════════════════════════════════════════════════════════════════════════

const _alanlar = 'id,kanal,adres,instagram_adres,baslik,yayin_zamani,kategori,'
    'vitrinde,son_tarama,iddia_ozeti,suphe,onem,turler,gerekce,masada,durum,'
    'tarim,konu,editor_karari,arastirma';

const _hukumAdi = <String, String>{
  'dogru': 'Doğru',
  'eksik': 'Eksik',
  'carpitilmis': 'Çarpıtılmış',
  'abartili': 'Abartılı',
  'eski': 'Eski',
  'dogrulanamadi': 'Doğrulanamadı',
};

const _genelAdi = <String, String>{
  'carpitma_var': 'Çarpıtma bulundu',
  'eksik': 'Eksik aktarım bulundu',
  'dogru': 'Doğru çıktı',
  'kismen_dogru': 'Kısmen doğrulandı',
  'belirsiz': 'Doğrulanamadı',
};

const _kaynakAdi = <String, String>{
  'birincil': 'Birincil',
  'bagimsiz': 'Bağımsız',
  'bilim': 'Bilim',
  'saha': 'Saha',
};

Color _hukumRengi(String? h) => switch (h) {
      'dogru' => const Color(0xFF2F6B3A),
      'eksik' || 'eski' => const Color(0xFFB7791F),
      'carpitilmis' || 'abartili' => const Color(0xFFC0392B),
      _ => appIsDark ? Colors.grey[500]! : Colors.grey[600]!,
    };

const _turAdi = <String, String>{
  'rakam': 'Rakam',
  'eksik': 'Eksik aktarım',
  'eski': 'Eski haber',
  'tek_tarafli': 'Tek taraflı',
};

const _aylar = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu',
  'Eyl', 'Eki', 'Kas', 'Ara'];

String _zaman(String? iso) {
  final z = DateTime.tryParse(iso ?? '')?.toLocal();
  if (z == null) return '';
  final s = '${z.hour.toString().padLeft(2, '0')}.'
      '${z.minute.toString().padLeft(2, '0')}';
  return '${z.day} ${_aylar[z.month - 1]} $s';
}

Color get _metin => appIsDark ? Colors.white : const Color(0xFF1F2420);
Color get _soluk => appIsDark ? Colors.grey[400]! : Colors.grey[700]!;
Color get _zemin => appIsDark ? const Color(0xFF1E2320) : Colors.white;
Color get _cizgi => appIsDark ? Colors.white12 : const Color(0xFFE3E6E1);

/// Şüphe puanının anlamsal rengi: yüksek kırmızımsı, orta kehribar, düşük gri.
Color _supheRengi(int? p) {
  if (p == null) return Colors.grey;
  if (p >= 60) return const Color(0xFFC0392B);
  if (p >= 40) return const Color(0xFFC98A1B);
  return appIsDark ? Colors.grey[500]! : Colors.grey[600]!;
}

class KarsitMasasiEkrani extends ConsumerStatefulWidget {
  const KarsitMasasiEkrani({super.key});

  @override
  ConsumerState<KarsitMasasiEkrani> createState() => _KarsitMasasiEkraniState();
}

class _Veri {
  _Veri(this.masa, this.disarida, this.tarama, this.uyum, this.deliller);
  final List<Map<String, dynamic>> masa;
  /// aday_id → iddia satırları (sıralı).
  final Map<String, List<Map<String, dynamic>>> deliller;
  final List<Map<String, dynamic>> disarida;
  final Map<String, dynamic>? tarama;
  final Map<String, dynamic>? uyum;
}

class _KarsitMasasiEkraniState extends ConsumerState<KarsitMasasiEkrani> {
  late Future<_Veri> _veri = _getir();
  String? _isKimligi;
  String? _isDurumu;
  Timer? _yoklama;
  Timer? _arastirmaYoklama;
  final Set<String> _islemde = <String>{};
  /// İşi açılmış ama henüz `arastirma` alanı dolmamış adaylar.
  final Set<String> _arastirmaBekleyen = <String>{};

  @override
  void dispose() {
    _yoklama?.cancel();
    _arastirmaYoklama?.cancel();
    super.dispose();
  }

  Future<_Veri> _getir() async {
    final db = ref.read(supabaseClientProvider);
    final masa = List<Map<String, dynamic>>.from(await db
        .from('karsit_adaylar')
        .select(_alanlar)
        .eq('masada', true)
        .inFilter('durum', ['yeni', 'arastirmada'])
        .order('suphe', ascending: false, nullsFirst: false)
        .order('onem', ascending: false, nullsFirst: false));
    final taramalar = List<Map<String, dynamic>>.from(await db
        .from('karsit_taramalar')
        .select('id,baslangic,bitis,durum,ozet,hata')
        .order('baslangic', ascending: false)
        .limit(1));
    final tarama = taramalar.isEmpty ? null : taramalar.first;
    var disarida = <Map<String, dynamic>>[];
    if (tarama != null) {
      disarida = List<Map<String, dynamic>>.from(await db
          .from('karsit_adaylar')
          .select(_alanlar)
          .eq('son_tarama', tarama['id'] as String)
          .or('masada.eq.false,durum.eq.elendi')
          .order('suphe', ascending: false, nullsFirst: false));
    }
    final uyum = await db.from('karsit_hakem_uyumu').select().maybeSingle();
    final deliller = <String, List<Map<String, dynamic>>>{};
    final arastirilan = [
      for (final a in masa)
        if (a['arastirma'] != null) a['id'] as String
    ];
    if (arastirilan.isNotEmpty) {
      final satirlar = List<Map<String, dynamic>>.from(await db
          .from('karsit_deliller')
          .select('aday_id,sira,iddia,tur,hukum,gerekce,dogrusu,deliller,tur_sayisi')
          .inFilter('aday_id', arastirilan)
          // PostgREST'te order() varsayılanı AZALAN; iddialar 1, 2, 3 diye akmalı.
          .order('sira', ascending: true));
      for (final r in satirlar) {
        (deliller[r['aday_id'] as String] ??= []).add(r);
      }
    }
    // Araştırması süren kart varsa masa 10 saniyede bir kendini tazeler.
    final suruyor = masa.any((a) =>
        (a['arastirma'] as Map?)?['durum'] == 'kosuyor' ||
        _arastirmaBekleyen.contains(a['id']));
    _arastirmaYoklama?.cancel();
    if (suruyor) {
      _arastirmaYoklama = Timer(const Duration(seconds: 10), () {
        if (mounted) _tazele();
      });
    }
    _arastirmaBekleyen.removeWhere((id) => masa.any((a) =>
        a['id'] == id && (a['arastirma'] as Map?)?['durum'] != null));
    return _Veri(masa, disarida, tarama, uyum, deliller);
  }

  void _tazele() => setState(() => _veri = _getir());

  /// Editör "Bakılmalı" dediğinde araştırma işi açılır.
  Future<void> _arastir(String id) async {
    try {
      await ref.read(supabaseClientProvider).from('agent_jobs').insert(
          {'status': 'pending', 'job_type': 'karsit_arastir', 'hedef': id});
      _arastirmaBekleyen.add(id);
    } catch (e) {
      _bildir('Araştırma başlatılamadı: $e');
    }
  }

  void _bildir(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _tara() async {
    final db = ref.read(supabaseClientProvider);
    try {
      final satir = await db
          .from('agent_jobs')
          .insert({'status': 'pending', 'job_type': 'karsit_tara'})
          .select('id')
          .single();
      setState(() {
        _isKimligi = satir['id'] as String;
        _isDurumu = 'pending';
      });
      _yoklama?.cancel();
      _yoklama = Timer.periodic(const Duration(seconds: 4), (_) => _isiYokla());
    } catch (e) {
      _bildir('Tarama başlatılamadı: $e');
    }
  }

  Future<void> _isiYokla() async {
    final id = _isKimligi;
    if (id == null) return;
    try {
      final s = await ref
          .read(supabaseClientProvider)
          .from('agent_jobs')
          .select('status,hata')
          .eq('id', id)
          .single();
      final durum = s['status'] as String?;
      if (!mounted) return;
      setState(() => _isDurumu = durum);
      if (durum == 'completed' || durum == 'failed') {
        _yoklama?.cancel();
        _isKimligi = null;
        if (durum == 'failed') _bildir('Tarama düştü: ${s['hata'] ?? ''}');
        _tazele();
      }
    } catch (_) {}
  }

  Future<void> _hukum(Map<String, dynamic> a, String karar) async {
    final id = a['id'] as String;
    final ayni = a['editor_karari'] == karar;
    setState(() => _islemde.add(id));
    try {
      await ref.read(supabaseClientProvider).from('karsit_adaylar').update({
        'editor_karari': ayni ? null : karar,
        'editor_karar_zamani':
            ayni ? null : DateTime.now().toUtc().toIso8601String(),
        'durum': (!ayni && karar == 'gec')
            ? 'elendi'
            : a['arastirma'] != null
                ? 'arastirmada'
                : 'yeni',
      }).eq('id', id);
      // Bakılmalı → araştırma kendiliğinden başlar (daha önce yapılmadıysa).
      if (!ayni && karar == 'bak' && a['arastirma'] == null) {
        await _arastir(id);
      }
      _tazele();
    } catch (e) {
      _bildir('Kaydedilemedi: $e');
    } finally {
      if (mounted) setState(() => _islemde.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final acik = ref.watch(dinleyiciAcikProvider).valueOrNull ?? false;
    final calisiyor = _isKimligi != null;
    return FutureBuilder<_Veri>(
      future: _veri,
      builder: (context, snap) {
        final v = snap.data;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 60),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ust(v, acik, calisiyor),
                    const SizedBox(height: 18),
                    if (snap.hasError)
                      Text('Masa okunamadı: ${snap.error}',
                          style: TextStyle(color: _soluk))
                    else if (v == null)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      if (v.masa.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 30),
                          child: Text(
                              'Masada aday yok. "Tara" anasayfayı ve '
                              'Instagram\'ın son 48 saatini okur.',
                              style: TextStyle(color: _soluk)),
                        ),
                      for (final a in v.masa)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _AdayKarti(
                            aday: a,
                            deliller: v.deliller[a['id']] ?? const [],
                            bekliyor: _arastirmaBekleyen.contains(a['id']),
                            islemde: _islemde.contains(a['id']),
                            hukum: (k) => _hukum(a, k),
                            yenidenArastir: () async {
                              await _arastir(a['id'] as String);
                              _tazele();
                            },
                          ),
                        ),
                      if (v.disarida.isNotEmpty) _disarida(v.disarida),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _ust(_Veri? v, bool acik, bool calisiyor) {
    final t = v?.tarama;
    final ozet = (t?['ozet'] as Map?) ?? const {};
    final uyum = v?.uyum;
    final karar = (uyum?['karar'] as num?)?.toInt() ?? 0;
    String taramaSatiri = 'Henüz tarama yok.';
    if (t != null) {
      final durum = t['durum'] == 'hata'
          ? 'düştü'
          : t['durum'] == 'kosuyor'
              ? 'sürüyor'
              : '${ozet['site_aday'] ?? 0} site, '
                  '${ozet['instagram_aday'] ?? 0} yalnız Instagram adayı';
      taramaSatiri = 'Son tarama ${_zaman(t['baslangic'] as String?)} · $durum';
    }
    String? isSatiri;
    if (calisiyor) {
      isSatiri = _isDurumu == 'running'
          ? 'Taranıyor; hakem her adayı okuyor (birkaç dakika sürer).'
          : acik
              ? 'Sırada; dinleyici birazdan alacak.'
              : 'Dinleyici kapalı: tarama, dinleyici açılınca başlar.';
    }
    return Wrap(
      spacing: 18,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Karşıt masa',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: _metin)),
              const SizedBox(height: 4),
              Text(taramaSatiri,
                  style: TextStyle(fontSize: 13, color: _soluk)),
              if (karar > 0) ...[
                const SizedBox(height: 2),
                Text(
                    'Hakemle uyum: ${uyum?['uyusan']}/$karar '
                    '(%${(uyum?['yuzde'] as num?)?.toStringAsFixed(0) ?? '-'})'
                    ' · hedef %80',
                    style: TextStyle(fontSize: 13, color: _soluk)),
              ],
              if (isSatiri != null) ...[
                const SizedBox(height: 6),
                Text(isSatiri,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: acik ? _metin : const Color(0xFFC0392B))),
              ],
            ],
          ),
        ),
        Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: _tazele,
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
          const SizedBox(width: 6),
          FilledButton.icon(
            onPressed: calisiyor ? null : _tara,
            icon: calisiyor
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.travel_explore_rounded, size: 18),
            label: Text(calisiyor ? 'Taranıyor' : 'Tara'),
          ),
        ]),
      ],
    );
  }

  Widget _disarida(List<Map<String, dynamic>> l) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text('Masaya girmeyenler (${l.length})',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, color: _soluk)),
        children: [
          for (final a in l)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 44,
                    child: Text('${a['suphe'] ?? '–'}',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: _supheRengi(a['suphe'] as int?))),
                  ),
                  Expanded(
                    child: Text(
                        '${a['baslik'] ?? ''}'
                        '${a['tarim'] == false ? '  · tarım dışı' : ''}'
                        '${a['durum'] == 'elendi' ? '  · geçildi' : ''}',
                        style: TextStyle(fontSize: 13, color: _soluk)),
                  ),
                  if (a['durum'] == 'elendi')
                    TextButton(
                      onPressed: _islemde.contains(a['id'])
                          ? null
                          : () => _hukum(a, 'gec'),
                      child: const Text('Geri al'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AdayKarti extends StatefulWidget {
  const _AdayKarti({
    required this.aday,
    required this.deliller,
    required this.bekliyor,
    required this.islemde,
    required this.hukum,
    required this.yenidenArastir,
  });

  final Map<String, dynamic> aday;
  final List<Map<String, dynamic>> deliller;
  final bool bekliyor;
  final bool islemde;
  final ValueChanged<String> hukum;
  final VoidCallback yenidenArastir;

  @override
  State<_AdayKarti> createState() => _AdayKartiState();
}

class _AdayKartiState extends State<_AdayKarti> {
  bool _acik = false;

  Widget _puan(String ad, int? p, Color renk) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(ad.toUpperCase(),
              style: TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w700,
                  color: _soluk)),
          const SizedBox(width: 5),
          Text(p?.toString() ?? '–',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: renk)),
        ],
      );

  Widget _cip(String s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: appIsDark ? Colors.white10 : const Color(0xFFF1F3EF),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(s,
            style: TextStyle(
                fontSize: 11.5, fontWeight: FontWeight.w600, color: _metin)),
      );

  Widget _arastirmaBolumu() {
    final ar = widget.aday['arastirma'] as Map?;
    final durum = ar?['durum'] as String?;
    if (ar == null && !widget.bekliyor) return const SizedBox.shrink();
    if (ar == null || durum == 'kosuyor') {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
                ar == null
                    ? 'Araştırma sırada; dinleyici birazdan alacak.'
                    : 'Araştırılıyor: her iddia için kaynaklar aranıp okunuyor '
                        '(birkaç dakika sürer).',
                style: TextStyle(fontSize: 13, color: _soluk)),
          ),
        ]),
      );
    }
    if (durum == 'hata') {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            Text('Araştırma düştü: ${ar['hata'] ?? ''}',
                style: const TextStyle(fontSize: 13, color: Color(0xFFC0392B))),
            TextButton(
                onPressed: widget.yenidenArastir,
                child: const Text('Yeniden araştır')),
          ],
        ),
      );
    }
    final genel = ar['genel'] as String?;
    final renk = switch (genel) {
      'carpitma_var' => const Color(0xFFC0392B),
      'eksik' => const Color(0xFFB7791F),
      'dogru' || 'kismen_dogru' => const Color(0xFF2F6B3A),
      _ => _soluk,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('ARAŞTIRMA',
                style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    color: _soluk)),
            const SizedBox(width: 10),
            Text(_genelAdi[genel] ?? 'Bitti',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w800, color: renk)),
            const Spacer(),
            TextButton(
                onPressed: widget.yenidenArastir,
                child: const Text('Yeniden araştır')),
          ]),
          for (final d in widget.deliller) _IddiaSatiri(satir: d, ac: _ac),
        ],
      ),
    );
  }

  Future<void> _ac(String? url) async {
    final u = Uri.tryParse(url ?? '');
    if (u != null) await launchUrl(u, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.aday;
    final suphe = a['suphe'] as int?;
    final turler = List<String>.from((a['turler'] as List?) ?? const []);
    final iddialar = List<Map<String, dynamic>>.from(
        ((a['iddia_ozeti'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m)));
    final karar = a['editor_karari'] as String?;
    final ig = a['kanal'] == 'instagram';

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
      decoration: BoxDecoration(
        color: _zemin,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _cizgi),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _puan('Şüphe', suphe, _supheRengi(suphe)),
              _puan('Önem', a['onem'] as int?, _metin),
              for (final t in turler) _cip(_turAdi[t] ?? t),
              Text(
                  [
                    ig ? 'Instagram' : 'Site',
                    if (a['vitrinde'] == true) 'anasayfada',
                    _zaman(a['yayin_zamani'] as String?),
                    if ((a['kategori'] as String?)?.isNotEmpty == true && !ig)
                      a['kategori'] as String,
                  ].join(' · '),
                  style: TextStyle(fontSize: 12, color: _soluk)),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => _ac(a['adres'] as String?),
            child: Text(a['baslik'] as String? ?? '(başlıksız)',
                style: TextStyle(
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: _metin)),
          ),
          if ((a['gerekce'] as String?)?.isNotEmpty == true) ...[
            const SizedBox(height: 6),
            Text(a['gerekce'] as String,
                style: TextStyle(fontSize: 13.5, height: 1.45, color: _soluk)),
          ],
          if (iddialar.isNotEmpty) ...[
            const SizedBox(height: 6),
            InkWell(
              onTap: () => setState(() => _acik = !_acik),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                    _acik
                        ? 'Sınanacak iddiaları gizle'
                        : 'Sınanacak iddialar (${iddialar.length})',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.primary)),
              ),
            ),
            if (_acik)
              for (final (i, d) in iddialar.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 22,
                        child: Text('${i + 1}.',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _soluk)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d['iddia'] as String? ?? '',
                                style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.4,
                                    color: _metin)),
                            const SizedBox(height: 2),
                            Text(
                                [
                                  if (d['tur'] != null)
                                    _turAdi[d['tur']] ?? d['tur'],
                                  if (d['nerede'] != null)
                                    'Sınanacağı yer: ${d['nerede']}',
                                ].join(' · '),
                                style:
                                    TextStyle(fontSize: 12, color: _soluk)),
                            if (d['neden'] != null)
                              Text(d['neden'] as String,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      color: _soluk)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
          ],
          _arastirmaBolumu(),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _HukumDugmesi(
                ad: 'Bakılmalı',
                secili: karar == 'bak',
                renk: const Color(0xFF2F6B3A),
                etkin: !widget.islemde,
                onTap: () => widget.hukum('bak'),
              ),
              _HukumDugmesi(
                ad: 'Geç',
                secili: karar == 'gec',
                renk: Colors.grey[700]!,
                etkin: !widget.islemde,
                onTap: () => widget.hukum('gec'),
              ),
              if (a['instagram_adres'] != null && !ig)
                TextButton.icon(
                  onPressed: () => _ac(a['instagram_adres'] as String?),
                  icon: const Icon(Icons.photo_camera_outlined, size: 16),
                  label: const Text('Instagram paylaşımı'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HukumDugmesi extends StatelessWidget {
  const _HukumDugmesi({
    required this.ad,
    required this.secili,
    required this.renk,
    required this.etkin,
    required this.onTap,
  });

  final String ad;
  final bool secili;
  final Color renk;
  final bool etkin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: etkin ? onTap : null,
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        foregroundColor: secili ? Colors.white : renk,
        backgroundColor: secili ? renk : Colors.transparent,
        side: BorderSide(color: renk.withValues(alpha: secili ? 1 : 0.5)),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ),
      child: Text(ad, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}


/// Araştırmacının tek iddia için hükmü, doğrusu ve delil zinciri.
class _IddiaSatiri extends StatelessWidget {
  const _IddiaSatiri({required this.satir, required this.ac});

  final Map<String, dynamic> satir;
  final Future<void> Function(String?) ac;

  @override
  Widget build(BuildContext context) {
    final hukum = satir['hukum'] as String?;
    final renk = _hukumRengi(hukum);
    final deliller = List<Map<String, dynamic>>.from(
        ((satir['deliller'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m)));
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: appIsDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF7F8F6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: renk.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(_hukumAdi[hukum] ?? hukum ?? '',
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: renk)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(satir['iddia'] as String? ?? '',
                    style: TextStyle(
                        fontSize: 13.5, height: 1.4, color: _metin)),
              ),
            ]),
            if ((satir['dogrusu'] as String?)?.isNotEmpty == true) ...[
              const SizedBox(height: 6),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: 'Doğrusu: ',
                    style: TextStyle(fontWeight: FontWeight.w800, color: _metin)),
                TextSpan(
                    text: satir['dogrusu'] as String,
                    style: TextStyle(color: _metin)),
              ]), style: const TextStyle(fontSize: 13.5, height: 1.4)),
            ],
            if ((satir['gerekce'] as String?)?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(satir['gerekce'] as String,
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: _soluk)),
            ],
            for (final d in deliller)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: InkWell(
                  onTap: () => ac(d['url'] as String?),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          [
                            d['dogrulandi'] == true
                                ? '✓ alıntı kaynakta'
                                : '✗ alıntı bulunamadı',
                            _kaynakAdi[d['tur']] ?? d['tur'] ?? '',
                            d['kurum'] ?? '',
                            if ((d['tarih'] as String?)?.isNotEmpty == true)
                              d['tarih'],
                          ].join(' · '),
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: d['dogrulandi'] == true
                                  ? const Color(0xFF2F6B3A)
                                  : const Color(0xFFC0392B))),
                      Text('“${d['alinti'] ?? ''}”',
                          style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              fontStyle: FontStyle.italic,
                              color: _soluk)),
                      Text(d['url'] as String? ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11.5,
                              color: Theme.of(context).colorScheme.primary)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
