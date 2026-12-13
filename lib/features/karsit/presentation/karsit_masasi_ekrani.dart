import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/supabase_client.dart';
import '../../../core/theme/app_dark_mode.dart';
import '../../dashboard/presentation/widgets/duzeltme_notu.dart'
    deferred as duzeltme_notu;
import '../../home/data/models/haber_kunyesi.dart';
import '../../home/data/models/news_article.dart';
import '../../home/presentation/screens/article_detail_screen.dart';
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
    'tarim,konu,editor_karari,arastirma,yazim';

const _taslakAlanlari = 'id,aday_id,surum,kurgu,durum,baslik,spot,ozet,govde,'
    'rakamlar,kaynakca,etiketler,topic,gorsel,bagli_haber,denetim,article_id,created_at';

const _kurguAdi = <String, String>{
  'derinlestiren': 'Derinleştiren haber',
  'teyitli': 'Teyitli haber',
  'butun_resim': 'Bütün resim',
  'dogru_rakam': 'Doğru rakam',
  'guncel_durum': 'Güncel durum',
  'konu_haberi': 'Konu haberi',
};

const _gorselAdi = <String, String>{
  'kurum': 'Kurum görseli',
  'bagimsiz': 'Haber sitesi görseli',
  'arsiv': 'Arşivimizden',
  'commons': 'Wikimedia Commons',
  'veri_karti': 'Veri kartı (fotoğraf bulunamadı)',
};

const _sorunAdi = <String, String>{
  'dayanaksiz': 'Dayanaksız',
  'yanlis_atif': 'Yanlış atıf',
  'carpitma': 'Abartılmış',
  'muhatap': 'Muhatap iması',
  'ton': 'Ton',
  'baslik': 'Başlık',
  'yasak_dil': 'Yasak dil',
  'isaretsiz': 'Kaynaksız cümle',
  'rakam': 'Rakam kaynakta yok',
  'alinti': 'Alıntı kaynakta yok',
  'uzunluk': 'Uzunluk',
  'ozet': 'Özet',
  'malzeme': 'Malzeme yetersiz',
  'guncellik': 'Güncellik',
  'taraf': 'Taraf seçimi',
};

/// Masa süzgecinin aşamaları, gösterim sırasıyla.
const _asamaAdi = <String, String>{
  'hazir': 'Yayıma hazır',
  'geri': 'Düzeltme gerekli',
  'calisiyor': 'Çalışıyor',
  'karar': 'Karar bekliyor',
  'yayinda': 'Yayında',
  'diger': 'Diğer',
};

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

const _aylar = [
  'Oca',
  'Şub',
  'Mar',
  'Nis',
  'May',
  'Haz',
  'Tem',
  'Ağu',
  'Eyl',
  'Eki',
  'Kas',
  'Ara'
];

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
  _Veri(this.masa, this.disarida, this.tarama, this.uyum, this.deliller,
      this.taslaklar, this.bagliHaberler, this.arsiv);
  final List<Map<String, dynamic>> masa;

  /// Kendi haberi yayımlanmış adaylar, yeniden eskiye (en çok 30).
  final List<Map<String, dynamic>> arsiv;

  /// aday_id → son taslak.
  final Map<String, Map<String, dynamic>> taslaklar;

  /// article id → {title, slug}.
  final Map<String, Map<String, dynamic>> bagliHaberler;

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

  /// Masanın süzgeci: 'hepsi' ya da [_asamaAdi] anahtarlarından biri.
  String _suzgec = 'hepsi';

  /// Kartın bulunduğu aşama: editörün sıradaki işi ne?
  String _asama(Map<String, dynamic> a, Map<String, dynamic>? t) {
    final ar = a['arastirma'] as Map?;
    final y = a['yazim'] as Map?;
    if (a['durum'] == 'yayinlandi' || t?['durum'] == 'yayinlandi') {
      return 'yayinda';
    }
    if (_arastirmaBekleyen.contains(a['id']) ||
        ar?['durum'] == 'kosuyor' ||
        y?['durum'] == 'kosuyor') {
      return 'calisiyor';
    }
    if (t?['durum'] == 'onayda') return 'hazir';
    if (t?['durum'] == 'geri' ||
        y?['durum'] == 'hata' ||
        ar?['durum'] == 'hata') {
      return 'geri';
    }
    if (a['editor_karari'] == null && ar == null) return 'karar';
    return 'diger';
  }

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
        // Yayımlanan aday masadan HEMEN iner, araştırması ve taslağıyla
        // arşive geçer (kullanıcı kararı, 14 Ara 2026): yeni taramanın
        // adayları eskilerle karışmasın. Arşiv `durum` üzerinden; yeniden
        // tarama `masada`yı açabilir ama durumu değiştirmez.
        .inFilter('durum', ['yeni', 'arastirmada', 'taslakta'])
        .order('suphe', ascending: false, nullsFirst: false)
        .order('onem', ascending: false, nullsFirst: false));
    final arsiv = List<Map<String, dynamic>>.from(await db
        .from('karsit_adaylar')
        .select(_alanlar)
        .eq('durum', 'yayinlandi')
        .order('updated_at', ascending: false)
        .limit(30));
    final tum = [...masa, ...arsiv];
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
      for (final a in tum)
        if (a['arastirma'] != null) a['id'] as String
    ];
    if (arastirilan.isNotEmpty) {
      final satirlar = List<Map<String, dynamic>>.from(await db
          .from('karsit_deliller')
          .select(
              'aday_id,sira,iddia,tur,hukum,gerekce,dogrusu,deliller,tur_sayisi')
          .inFilter('aday_id', arastirilan)
          // PostgREST'te order() varsayılanı AZALAN; iddialar 1, 2, 3 diye akmalı.
          .order('sira', ascending: true));
      for (final r in satirlar) {
        (deliller[r['aday_id'] as String] ??= []).add(r);
      }
    }
    final taslaklar = <String, Map<String, dynamic>>{};
    final bagliHaberler = <String, Map<String, dynamic>>{};
    final yazilan = [
      for (final a in tum)
        if (a['yazim'] != null) a['id'] as String
    ];
    if (yazilan.isNotEmpty) {
      final satirlar = List<Map<String, dynamic>>.from(await db
          .from('karsit_taslaklar')
          .select(_taslakAlanlari)
          .inFilter('aday_id', yazilan)
          .order('surum', ascending: false));
      for (final t in satirlar) {
        taslaklar.putIfAbsent(t['aday_id'] as String, () => t);
      }
      // Yayındaki haberlerimize düşülmüş düzeltme notları (K4 ölçütü:
      // ilk 10 yayın düzeltmesiz).
      final yayinda = [
        for (final t in taslaklar.values)
          if (t['durum'] == 'yayinlandi' && t['article_id'] != null)
            t['article_id'] as String
      ];
      if (yayinda.isNotEmpty) {
        final sayi = <String, int>{};
        for (final d in await db
            .from('haber_duzeltmeleri')
            .select('article_id')
            .inFilter('article_id', yayinda)) {
          sayi[d['article_id'] as String] = (sayi[d['article_id']] ?? 0) + 1;
        }
        for (final t in taslaklar.values) {
          t['_duzeltme'] = sayi[t['article_id']] ?? 0;
        }
      }
      final bagli = {
        for (final t in taslaklar.values)
          if (t['bagli_haber'] != null) t['bagli_haber'] as String
      };
      if (bagli.isNotEmpty) {
        for (final h in await db
            .from('articles')
            .select('id,title,slug')
            .inFilter('id', bagli.toList())) {
          bagliHaberler[h['id'] as String] = h;
        }
      }
    }
    // Araştırması ya da yazımı süren kart varsa masa 10 saniyede bir
    // kendini tazeler.
    final suruyor = masa.any((a) =>
        (a['arastirma'] as Map?)?['durum'] == 'kosuyor' ||
        (a['yazim'] as Map?)?['durum'] == 'kosuyor' ||
        _arastirmaBekleyen.contains(a['id']));
    _arastirmaYoklama?.cancel();
    if (suruyor) {
      _arastirmaYoklama = Timer(const Duration(seconds: 10), () {
        if (mounted) _tazele();
      });
    }
    _arastirmaBekleyen.removeWhere((id) => masa.any(
        (a) => a['id'] == id && (a['arastirma'] as Map?)?['durum'] != null));
    return _Veri(masa, disarida, tarama, uyum, deliller, taslaklar,
        bagliHaberler, arsiv);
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

  /// Araştırmaya dokunmadan konuyu yeniden tarayıp yeniden yazar.
  Future<void> _yaz(String id) async {
    try {
      await ref
          .read(supabaseClientProvider)
          .from('agent_jobs')
          .insert({'status': 'pending', 'job_type': 'karsit_yaz', 'hedef': id});
      _arastirmaBekleyen.add(id);
      _tazele();
    } catch (e) {
      _bildir('Yazım başlatılamadı: $e');
    }
  }

  /// Denetimden geçen taslağı yayımlar: görsel depoya, haber yayına,
  /// seçilen mecralar sosyal kuyruğa (işi Python işçisi yapar).
  Future<void> _yayimla(Map<String, dynamic> t, Set<String> sosyal) async {
    try {
      await ref.read(supabaseClientProvider).from('agent_jobs').insert({
        'status': 'pending',
        'job_type': 'karsit_yayinla',
        'hedef': jsonEncode({'taslak': t['id'], 'sosyal': sosyal.toList()}),
      });
      _arastirmaBekleyen.add(t['aday_id'] as String);
      _bildir('Yayımlama başladı.');
      _tazele();
    } catch (e) {
      _bildir('Yayımlama başlatılamadı: $e');
    }
  }

  /// Yayındaki karşıt haberimize tarihli düzeltme notu (Faz 3 düzeltme
  /// akışı): künyede "Düzeltme" başlığıyla görünür.
  Future<void> _duzelt(Map<String, dynamic> t) async {
    final kutu = TextEditingController();
    final aciklama = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, yenile) => AlertDialog(
          title: const Text('Düzeltme notu'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    'Not haberin künyesinde tarihle ve "Düzeltme" başlığıyla '
                    'görünür. Metindeki yanlışın kendisini Gönderilen '
                    'Makalelerim\'den düzeltin.',
                    style: TextStyle(fontSize: 13, color: _soluk)),
                const SizedBox(height: 12),
                TextField(
                  controller: kutu,
                  maxLines: 4,
                  autofocus: true,
                  onChanged: (_) => yenile(() {}),
                  decoration: const InputDecoration(
                      hintText:
                          'Örn. Haberde 13 bin ton yazan miktar 1.300 ton olarak düzeltildi.',
                      border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Vazgeç')),
            FilledButton(
              onPressed: kutu.text.trim().length < 10
                  ? null
                  : () => Navigator.pop(ctx, kutu.text.trim()),
              child: const Text('Notu yayımla'),
            ),
          ],
        ),
      ),
    );
    kutu.dispose();
    if (aciklama == null) return;
    await duzeltme_notu.loadLibrary();
    final hata = await duzeltme_notu.duzeltmeKaydet(
      haberId: t['article_id'] as String,
      aciklama: aciklama,
      cevir: ref.read(homeRepositoryProvider).translateTextToEnglish,
    );
    _bildir(
        hata == null ? 'Düzeltme notu yayımlandı.' : 'Not yazılamadı: $hata');
    _tazele();
  }

  Future<void> _reddet(Map<String, dynamic> t) async {
    try {
      await ref
          .read(supabaseClientProvider)
          .from('karsit_taslaklar')
          .update({'durum': 'reddedildi'}).eq('id', t['id'] as String);
      _tazele();
    } catch (e) {
      _bildir('Reddedilemedi: $e');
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
            : (a['yazim'] as Map?)?['taslak'] != null
                ? 'taslakta'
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
                      if (v.masa.isNotEmpty) _suzgecSeridi(v),
                      if (v.masa.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 30),
                          child: Text(
                              'Masada aday yok. "Tara" anasayfayı ve '
                              'Instagram\'ın son 24 saatini okur; daha önce '
                              'görülen haber ve konular atlanır.',
                              style: TextStyle(color: _soluk)),
                        ),
                      for (final a in _sirala(v))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _kart(v, a),
                        ),
                      if (v.disarida.isNotEmpty) _disarida(v.disarida),
                      if (v.arsiv.isNotEmpty) _arsivBolumu(v),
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

  Widget _kart(_Veri v, Map<String, dynamic> a, {bool arsivde = false}) =>
      _AdayKarti(
        aday: a,
        arsivde: arsivde,
        deliller: v.deliller[a['id']] ?? const [],
        bekliyor: _arastirmaBekleyen.contains(a['id']),
        islemde: _islemde.contains(a['id']),
        hukum: (k) => _hukum(a, k),
        yenidenArastir: () async {
          await _arastir(a['id'] as String);
          _tazele();
        },
        taslak: v.taslaklar[a['id']],
        bagliHaber: v.bagliHaberler[v.taslaklar[a['id']]?['bagli_haber']],
        yenidenYaz: () => _yaz(a['id'] as String),
        yayimla: (sosyal) => _yayimla(v.taslaklar[a['id']]!, sosyal),
        reddet: () => _reddet(v.taslaklar[a['id']]!),
        duzelt: () => _duzelt(v.taslaklar[a['id']]!),
      );

  bool _arsivAcik = false;

  /// Yayımlanmış haberlerimiz, araştırmalarıyla birlikte (katlı).
  Widget _arsivBolumu(_Veri v) {
    final duzeltilen = v.arsiv
        .where((a) => (v.taslaklar[a['id']]?['_duzeltme'] as int? ?? 0) > 0)
        .length;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _arsivAcik = !_arsivAcik),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Icon(_arsivAcik ? Icons.expand_less : Icons.expand_more,
                    size: 20, color: _soluk),
                const SizedBox(width: 6),
                Text('Arşiv · yayımlanan haberlerimiz (${v.arsiv.length})',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _metin)),
                const SizedBox(width: 10),
                Text(
                    duzeltilen == 0 ? 'düzeltme yok' : '$duzeltilen düzeltilen',
                    style: TextStyle(fontSize: 12.5, color: _soluk)),
              ]),
            ),
          ),
          if (_arsivAcik)
            for (final a in v.arsiv)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _kart(v, a, arsivde: true),
              ),
        ],
      ),
    );
  }

  /// Süzgece uyan kartlar, aşama sırasıyla (yayıma hazır olan en üstte).
  List<Map<String, dynamic>> _sirala(_Veri v) {
    final sira = _asamaAdi.keys.toList();
    final l = [
      for (final a in v.masa)
        if (_suzgec == 'hepsi' || _asama(a, v.taslaklar[a['id']]) == _suzgec) a
    ];
    final konum = {for (final (i, a) in v.masa.indexed) a['id']: i};
    l.sort((x, y) {
      final f = sira.indexOf(_asama(x, v.taslaklar[x['id']])) -
          sira.indexOf(_asama(y, v.taslaklar[y['id']]));
      return f != 0 ? f : konum[x['id']]! - konum[y['id']]!;
    });
    return l;
  }

  Widget _suzgecSeridi(_Veri v) {
    final sayi = <String, int>{};
    for (final a in v.masa) {
      final k = _asama(a, v.taslaklar[a['id']]);
      sayi[k] = (sayi[k] ?? 0) + 1;
    }
    Widget cip(String k, String ad, int n) => ChoiceChip(
          label: Text('$ad  $n',
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: _suzgec == k ? FontWeight.w800 : FontWeight.w500,
                  color: _metin)),
          selected: _suzgec == k,
          showCheckmark: false,
          selectedColor: const Color(0xFF2F6B3A).withValues(alpha: 0.14),
          backgroundColor: Colors.transparent,
          side: BorderSide(
              color: _suzgec == k ? const Color(0xFF2F6B3A) : _cizgi),
          onSelected: (_) => setState(() => _suzgec = k),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          cip('hepsi', 'Hepsi', v.masa.length),
          for (final e in _asamaAdi.entries)
            if ((sayi[e.key] ?? 0) > 0) cip(e.key, e.value, sayi[e.key]!),
        ],
      ),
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
              Text(taramaSatiri, style: TextStyle(fontSize: 13, color: _soluk)),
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
    this.arsivde = false,
    required this.deliller,
    required this.bekliyor,
    required this.islemde,
    required this.hukum,
    required this.yenidenArastir,
    required this.taslak,
    required this.bagliHaber,
    required this.yenidenYaz,
    required this.yayimla,
    required this.reddet,
    required this.duzelt,
  });

  final Map<String, dynamic> aday;

  /// Arşivdeki kartta hüküm düğmeleri yok; iş bitmiş.
  final bool arsivde;
  final List<Map<String, dynamic>> deliller;
  final bool bekliyor;
  final bool islemde;
  final ValueChanged<String> hukum;
  final VoidCallback yenidenArastir;
  final Map<String, dynamic>? taslak;
  final Map<String, dynamic>? bagliHaber;
  final VoidCallback yenidenYaz;
  final ValueChanged<Set<String>> yayimla;
  final VoidCallback reddet;
  final VoidCallback duzelt;

  @override
  State<_AdayKarti> createState() => _AdayKartiState();
}

class _AdayKartiState extends State<_AdayKarti> {
  bool _acik = false;
  bool _sorunAcik = false;
  bool _arastirmaAcik = false;
  Set<String>? _sosyal;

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
    final katli = widget.taslak != null;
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
            // Haberimiz yazıldıktan sonra araştırma katlı durur: kart kısa
            // kalsın, takip taslak şeridinden yapılsın.
            if (katli)
              TextButton(
                  onPressed: () =>
                      setState(() => _arastirmaAcik = !_arastirmaAcik),
                  child: Text(_arastirmaAcik
                      ? 'İddiaları gizle'
                      : 'İddialar ve deliller (${widget.deliller.length})')),
            if (!katli || _arastirmaAcik)
              TextButton(
                  onPressed: widget.yenidenArastir,
                  child: const Text('Yeniden araştır')),
          ]),
          if (!katli || _arastirmaAcik)
            for (final d in widget.deliller) _IddiaSatiri(satir: d, ac: _ac),
        ],
      ),
    );
  }

  Widget _etiket(String s) => Text(s.toUpperCase(),
      style: TextStyle(
          fontSize: 10.5,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w700,
          color: _soluk));

  Widget _yazimBolumu() {
    final y = widget.aday['yazim'] as Map?;
    final durum = y?['durum'] as String?;
    if (y == null) return const SizedBox.shrink();
    if (durum == 'kosuyor') {
      final asama = switch (y['asama']) {
        'konu' =>
          'konu taranıyor: birincil belge, rakamlar, taraflar, arşivimiz',
        'yazim' => 'haber yazılıyor ve denetleniyor',
        'gorsel' => 'kapak görseli seçiliyor',
        'yayin' => 'yayımlanıyor: görsel depoya, çeviri, sosyal kuyruk',
        _ => 'hazırlanıyor',
      };
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(children: [
          const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 10),
          Expanded(
              child: Text('Kendi haberimiz: $asama.',
                  style: TextStyle(fontSize: 13, color: _soluk))),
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
            Text(
                '${y['asama'] == 'yayin' ? 'Yayımlama' : 'Yazım'} düştü: ${y['hata'] ?? ''}',
                style: const TextStyle(fontSize: 13, color: Color(0xFFC0392B))),
            TextButton(
                onPressed: widget.yenidenYaz, child: const Text('Yeniden yaz')),
          ],
        ),
      );
    }
    final t = widget.taslak;
    if (t == null) return const SizedBox.shrink();
    final gecti = t['durum'] == 'onayda';
    final yayinda = t['durum'] == 'yayinlandi';
    final reddedildi = t['durum'] == 'reddedildi';
    final sorunlar = ((t['denetim'] as Map?)?['sorunlar'] as List?) ?? const [];
    final gorsel = t['gorsel'] as Map?;
    final depo = gorsel?['depo'] as Map?;
    final kucukGorsel = (depo?['thumb_image_url'] ??
        depo?['image_url'] ??
        gorsel?['url']) as String?;
    final bagli = widget.bagliHaber;
    // Veri kartı sosyalde başlıkla üst üste biner; varsayılanı kapalı.
    final sosyal = _sosyal ??=
        gorsel?['tur'] == 'veri_karti' ? <String>{} : {'instagram', 'facebook'};
    const yesil = Color(0xFF2F6B3A);
    const kehribar = Color(0xFFB7791F);
    final durumYazisi = yayinda
        ? 'Yayında'
        : reddedildi
            ? 'Reddedildi'
            : gecti
                ? 'Denetimden geçti'
                : 'Denetçi geri çevirdi (${sorunlar.length})';
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: appIsDark
              ? Colors.white.withValues(alpha: 0.03)
              : const Color(0xFFF7F8F5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _cizgi),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    width: 128,
                    height: 72,
                    child: kucukGorsel != null
                        ? Image.network(kucukGorsel,
                            fit: BoxFit.cover,
                            // Dış sitenin görseli CORS izni vermeyebilir;
                            // <img> öğesi olarak çizilince izin gerekmez.
                            webHtmlElementStrategy:
                                WebHtmlElementStrategy.prefer,
                            errorBuilder: (_, __, ___) =>
                                Container(color: _cizgi))
                        : Container(
                            color: const Color(0xFF1F2420),
                            alignment: Alignment.center,
                            child: const Text('VERİ\nKARTI',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF4C8C4A)))),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _etiket('Kendi haberimiz · sürüm ${t['surum']}'),
                          _cip(_kurguAdi[t['kurgu']] ??
                              (t['kurgu'] ?? '').toString()),
                          Text(durumYazisi,
                              style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: yayinda || gecti ? yesil : kehribar)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(t['baslik'] as String? ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 15,
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                              color: _metin)),
                      if (bagli != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                              'Eski haberimize bağlanacak: ${bagli['title'] ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: _soluk)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _onizle(context, t),
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('Önizle'),
                ),
                if (gecti) ...[
                  for (final m in const ['instagram', 'facebook'])
                    FilterChip(
                      label: Text(m == 'instagram' ? 'Instagram' : 'Facebook',
                          style: TextStyle(fontSize: 12.5, color: _metin)),
                      selected: sosyal.contains(m),
                      selectedColor: yesil.withValues(alpha: 0.14),
                      backgroundColor: Colors.transparent,
                      checkmarkColor: yesil,
                      side: BorderSide(color: _cizgi),
                      onSelected: (s) => setState(() {
                        s ? sosyal.add(m) : sosyal.remove(m);
                      }),
                    ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: yesil),
                    onPressed: widget.bekliyor
                        ? null
                        : () => widget.yayimla({...sosyal}),
                    child: const Text('Yayımla'),
                  ),
                  TextButton(
                      onPressed: widget.bekliyor ? null : widget.reddet,
                      child: const Text('Reddet')),
                ],
                if (yayinda && t['article_id'] != null) ...[
                  TextButton(
                      onPressed: () => _ac(
                          'https://tarimportali.net/haber/${t['article_id']}'),
                      child: const Text('Haberi aç')),
                  TextButton(
                      onPressed: widget.duzelt,
                      child: Text((t['_duzeltme'] as int? ?? 0) > 0
                          ? 'Düzeltme notu (${t['_duzeltme']} yazıldı)'
                          : 'Düzeltme notu')),
                ],
                if (!yayinda)
                  TextButton(
                      onPressed: widget.yenidenYaz,
                      child: const Text('Yeniden yaz')),
                if (sorunlar.isNotEmpty && !yayinda)
                  TextButton(
                      onPressed: () => setState(() => _sorunAcik = !_sorunAcik),
                      child: Text(_sorunAcik
                          ? 'Denetçi notlarını gizle'
                          : 'Denetçi notları (${sorunlar.length})')),
              ],
            ),
            if (_sorunAcik && sorunlar.isNotEmpty && !yayinda) ...[
              const SizedBox(height: 4),
              for (final s in sorunlar.take(10))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: '${_sorunAdi[s['tur']] ?? s['tur']}: ',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, color: kehribar)),
                        TextSpan(text: '${s['aciklama'] ?? ''}'),
                        if ((s['cumle'] ?? '').toString().isNotEmpty)
                          TextSpan(
                              text: ' — “${s['cumle']}”',
                              style: TextStyle(
                                  fontStyle: FontStyle.italic, color: _soluk)),
                      ]),
                      style: TextStyle(
                          fontSize: 12.5, color: _metin, height: 1.35)),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// Haberimizi yayındaki haber sayfasının kendisiyle açar: aynı yerleşim,
  /// aynı yazı, künyede kaynakça. Veritabanına hiçbir şey yazılmaz.
  void _onizle(BuildContext context, Map<String, dynamic> t) {
    final g = t['gorsel'] as Map?;
    // Taslak yazılırken depoya alınan kapak; yoksa (eski taslak) dış adres.
    final depo = g?['depo'] as Map?;
    final kaynakca = (t['kaynakca'] as List?) ?? const [];
    // Grafik ve "Öne Çıkanlar": yayın adımı denetim.yayin_eki'den habere
    // taşıyor (14 Ara 2026); önizleme de aynısını gösterir.
    final ek = (t['denetim'] as Map?)?['yayin_eki'] as Map?;
    final rakamlar = (t['rakamlar'] as List?) ?? const [];
    final haber = NewsArticle(
      // Taslağın kimliği: geçerli uuid, ama o kimlikte haber yok; sayfanın
      // kimlikle yaptığı sorgular (bağlı haber, künye) boş döner, 400 vermez.
      id: t['id'] as String,
      title: t['baslik'] as String? ?? '',
      content: t['govde'] as String? ?? '',
      summary: t['ozet'] as String?,
      spot: t['spot'] as String?,
      imageUrl: (depo?['image_url'] ?? g?['url']) as String?,
      imageCredit: (depo?['image_credit'] ?? g?['kredi']) as String?,
      thumbImageUrl: depo?['thumb_image_url'] as String?,
      storyImageUrl: depo?['story_image_url'] as String?,
      imageLqip: depo?['image_lqip'] as String?,
      seoKeywords: List<String>.from((t['etiketler'] as List?) ?? const []),
      sourceName: 'Tarım Portalı',
      createdAt: DateTime.now(),
      publishedAt: DateTime.now(),
      status: 'published',
      contentType: 'Haber',
      topic: t['topic'] as String?,
      region: 'Türkiye',
      haberTuru: 'haber',
      chartData: (ek?['chart_data'] as Map?)?.cast<String, dynamic>(),
      keyTakeaways:
          List<String>.from((ek?['key_takeaways'] as List?) ?? const []),
      figures: [
        for (final r in rakamlar)
          if (r is Map && r['deger'] != null)
            {
              'label': r['etiket'],
              'value': r['deger'],
              'unit': r['birim'] ?? '',
              'period': r['donem'] ?? '',
              'source': r['kaynak'] ?? '',
            },
      ],
    );
    final kunye = HaberKunyesi.fromJson({
      'tur': 'haber',
      'digerleri': [
        for (final k in kaynakca)
          if (k is Map)
            {
              'ad': k['ad'],
              'url': k['url'],
              'baslik': k['baslik'],
              'zaman': k['tarih'],
              'saat_kesin': false,
              'resmi': Uri.tryParse('${k['url']}')?.host.endsWith('.gov.tr') ??
                  false,
              'birincil': k['birincil'] == true,
            },
      ],
    });
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (ctx) => Material(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: const Color(0xFF1F2420),
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(children: [
                Expanded(
                  child: Text(
                    'ÖNİZLEME · yayında değil · ${_kurguAdi[t['kurgu']] ?? ''}, sürüm ${t['surum']}'
                    ' · kapak: ${_gorselAdi[g?['tur']] ?? '-'}'
                    '${g?['tur'] == 'veri_karti' && depo == null ? ', yayımlanırken çizilecek' : ''}',
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close, size: 18, color: Colors.white),
                  label: const Text('Kapat',
                      style: TextStyle(color: Colors.white)),
                ),
              ]),
            ),
            Expanded(
              child: ArticleDetailScreen(
                  article: haber, onizleme: true, onizlemeKunyesi: kunye),
            ),
          ],
        ),
      ),
    ));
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
                                style: TextStyle(fontSize: 12, color: _soluk)),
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
          _yazimBolumu(),
          if (!widget.arsivde) ...[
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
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
          color: appIsDark
              ? Colors.white.withValues(alpha: 0.04)
              : const Color(0xFFF7F8F6),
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
                    style:
                        TextStyle(fontSize: 13.5, height: 1.4, color: _metin)),
              ),
            ]),
            if ((satir['dogrusu'] as String?)?.isNotEmpty == true) ...[
              const SizedBox(height: 6),
              Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: 'Doğrusu: ',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, color: _metin)),
                    TextSpan(
                        text: satir['dogrusu'] as String,
                        style: TextStyle(color: _metin)),
                  ]),
                  style: const TextStyle(fontSize: 13.5, height: 1.4)),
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
