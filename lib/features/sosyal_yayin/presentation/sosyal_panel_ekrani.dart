import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/sosyal_modelleri.dart';
import '../sosyal_providers.dart';

// ══════════════════════════════════════════════════════════════════════════
//  SOSYAL YAYIN PANELİ — otomasyonun görünen yüzü
// ──────────────────────────────────────────────────────────────────────────
//  NEDEN BU EKRAN VAR. Gönderimi GitHub Actions yapıyor: panelde oturan
//  kişinin işin yürüdüğüne dair hiçbir kanıtı yok. Teklifte en büyük risk
//  olarak yazılan şey tam buydu — sessizce duran bir otomasyon,
//  çalışmayandan daha kötü, çünkü çalıştığı sanılıyor.
//
//  EKRAN ÜÇ ŞEY GÖSTERİYOR:
//    1. Durum şeridi    → kuyrukta / gitti / hata sayıları
//    2. Son gönderiler  → her satırın başına ne geldiği, hata metniyle
//    3. İşaretsizler    → yayınlanmış ama sosyale hiç girmemiş haberler
//
//  ÜÇÜNCÜSÜ TELAFİ YOLU. Tetikleyici yayın anında BİR KEZ ateşleniyor;
//  işaretlemeyi o an unutan editörün başka şansı yok. Burada iki düğmeyle
//  kuyruğa atılıyor.
//
//  BU EKRAN GÖNDERİM YAPMIYOR. Yalnız kuyruğa yazıyor; Graph'a giden tek
//  yer hattın kendisi. Panelden doğrudan gönderim, iki ayrı gönderici
//  (panel + Actions) demek olurdu ve aynı haber iki kez çıkabilirdi.
// ══════════════════════════════════════════════════════════════════════════

class SosyalPanelEkrani extends ConsumerStatefulWidget {
  const SosyalPanelEkrani({super.key});

  @override
  ConsumerState<SosyalPanelEkrani> createState() => _SosyalPanelEkraniState();
}

class _SosyalPanelEkraniState extends ConsumerState<SosyalPanelEkrani> {
  bool _islemde = false;

  static const _ig = Color(0xFFC13584);
  static const _fb = Color(0xFF1877F2);

  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get _soluk => isDark ? Colors.grey[400]! : Colors.grey[700]!;

  void _tazele() {
    ref.invalidate(sosyalGonderilerProvider);
    ref.invalidate(sosyalDurumSayilariProvider);
    ref.invalidate(sosyalIsaretsizlerProvider);
    if (mounted) setState(() => _islemde = false);
  }

  void _bildir(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m, style: GoogleFonts.inter())));
  }

  /// RPC'nin döndürdüğü kodu editör diline çeviriyor.
  ///
  /// Kodları olduğu gibi göstermek ("gorsel_ya_da_kunye_yok") panelde
  /// veritabanı iç dilini okutmak olurdu.
  static String _cevir(String kod) => switch (kod) {
        'kuyruga_alindi' => 'Kuyruğa alındı. İlk koşuda gidecek.',
        'zaten_kuyrukta' => 'Zaten kuyrukta bekliyor.',
        'zaten_gonderildi' => 'Bu haber o mecraya zaten gitmiş.',
        'yayinda_degil' => 'Haber yayında değil.',
        'gorsel_ya_da_kunye_yok' => 'Görseli ya da künyesi yok — çıkmaz.',
        'haber_yok' => 'Haber bulunamadı.',
        'gecersiz_mecra' => 'Geçersiz mecra.',
        _ => 'Sonuç bilinmiyor: $kod',
      };

  Future<void> _kuyrugaAt(String haberId, String mecra) async {
    setState(() => _islemde = true);
    try {
      final kod =
          await ref.read(sosyalDeposuProvider).kuyrugaAt(haberId, mecra);
      _bildir(_cevir(kod));
    } catch (e) {
      _bildir('Yazılamadı: $e');
    }
    _tazele();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _tazele(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          _DurumSeridi(soluk: _soluk),
          if (_islemde) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(minHeight: 2),
          ],
          const SizedBox(height: 22),
          _baslik('Hikâye hattı'),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: Text(
              'Portala düşen her hikâye, onay beklemeden iki mecraya da '
              'Story olarak gidiyor. Anahtar kapanınca yeni hikâye '
              'kuyruğa GİRMİYOR; kuyrukta bekleyen varsa onu aşağıdan '
              'tek tek çıkarmak gerekiyor.',
              style: GoogleFonts.inter(fontSize: 12, color: _soluk),
            ),
          ),
          _hikayeAnahtarlari(),
          const SizedBox(height: 28),
          _baslik('Son gönderiler'),
          const SizedBox(height: 10),
          _sonGonderiler(),
          const SizedBox(height: 28),
          _baslik('İşaretlenmeden yayına girenler'),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: Text(
              'Son yedi günün yayınları. Tetikleyici yayın anında bir kez '
              'çalışıyor; sonradan işaretlemek için buradan kuyruğa at.',
              style: GoogleFonts.inter(fontSize: 12, color: _soluk),
            ),
          ),
          _isaretsizler(),
        ],
      ),
    );
  }

  // ─── hikâye anahtarları ───────────────────────────────────────────────
  Widget _hikayeAnahtarlari() {
    final akis = ref.watch(sosyalAyarlarProvider);
    return akis.when(
      loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: LinearProgressIndicator(minHeight: 2)),
      error: (e, _) => _uyari('Anahtarlar okunamadı.\n\n$e'),
      data: (ayar) => Column(
        children: [
          _anahtar('hikaye_instagram', 'Instagram Story', _ig,
              ayar['hikaye_instagram'] ?? true),
          const SizedBox(height: 8),
          _anahtar('hikaye_facebook', 'Facebook Story', _fb,
              ayar['hikaye_facebook'] ?? true),
        ],
      ),
    );
  }

  Widget _anahtar(String kod, String ad, Color renk, bool acik) => Container(
        padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isDark
                  ? Colors.white12
                  : Colors.black.withValues(alpha: .1)),
        ),
        child: Row(
          children: [
            Icon(Icons.amp_stories_rounded, size: 18, color: renk),
            const SizedBox(width: 10),
            Expanded(
              child: Text(ad,
                  style: GoogleFonts.inter(
                      fontSize: 13.5, fontWeight: FontWeight.w600)),
            ),
            Text(acik ? 'açık' : 'kapalı',
                style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: acik ? Colors.green.shade600 : _soluk)),
            Switch(
              value: acik,
              activeThumbColor: renk,
              onChanged: _islemde
                  ? null
                  : (y) async {
                      setState(() => _islemde = true);
                      final ok = await ref
                          .read(sosyalDeposuProvider)
                          .ayarDegistir(kod, y);
                      _bildir(ok
                          ? (y
                              ? '$ad açıldı. Bundan sonraki hikâyeler gider.'
                              : '$ad kapandı. Yeni hikâye kuyruğa girmez.')
                          : 'Anahtar yazılamadı.');
                      ref.invalidate(sosyalAyarlarProvider);
                      _tazele();
                    },
            ),
          ],
        ),
      );

  Widget _baslik(String s) => Text(s,
      style: GoogleFonts.outfit(fontSize: 17, fontWeight: FontWeight.w800));

  // ─── son gönderiler ───────────────────────────────────────────────────
  Widget _sonGonderiler() {
    final akis = ref.watch(sosyalGonderilerProvider);
    return akis.when(
      loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator())),
      error: (e, _) => _uyari(
          'Kuyruk okunamadı. Tablolar henüz açılmamış olabilir.\n\n$e'),
      data: (liste) {
        if (liste.isEmpty) {
          return _bos('Henüz gönderi yok. Bir haber Instagram ya da '
              'Facebook işaretiyle yayına girdiğinde burada görünür.');
        }
        return Column(
          children: [for (final g in liste) _satir(g)],
        );
      },
    );
  }

  /// Hatalı satırı yeniden dener.
  ///
  /// Haber satırı RPC'den, Story satırı doğrudan güncellemeden geçiyor
  /// (bkz. `SosyalDeposu.yenidenDene`); panel ikisini ayırt etmiyor.
  Future<void> _yeniden(SosyalGonderi g) async {
    setState(() => _islemde = true);
    final sonuc = await ref.read(sosyalDeposuProvider).yenidenDene(g);
    _bildir(_cevir(sonuc));
    _tazele();
  }

  Widget _satir(SosyalGonderi g) {
    final (renk, ikon, etiket) = switch (g.durum) {
      'gonderildi' => (Colors.green.shade600, Icons.check_circle_rounded,
          'gitti'),
      'kuyrukta' => (Colors.blue.shade600, Icons.schedule_rounded, 'kuyrukta'),
      'gonderiliyor' => (Colors.blue.shade600, Icons.sync_rounded,
          'gönderiliyor'),
      'hata' => (Colors.red.shade600, Icons.error_rounded, 'hata'),
      _ => (_soluk, Icons.block_rounded, 'iptal'),
    };
    final mecraRenk = g.instagram ? _ig : _fb;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: isDark ? Colors.white12 : Colors.black.withValues(alpha: .1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
              g.hikaye
                  ? Icons.amp_stories_rounded
                  : (g.instagram
                      ? Icons.camera_alt_rounded
                      : Icons.public_rounded),
              size: 18,
              color: mecraRenk),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(g.etiket,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        fontSize: 13.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(ikon, size: 13, color: renk),
                      const SizedBox(width: 3),
                      Text(etiket,
                          style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: renk)),
                    ]),
                    // Mecra adı yazıyla da duruyor: simge rengi Story ile
                    // akış gönderisini ayırmaya yetmiyor, ikisi de aynı
                    // mecranın rengini taşıyor.
                    Text(g.mecraAdi,
                        style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: mecraRenk)),
                    if (g.sayfaSayisi > 1)
                      Text('${g.sayfaSayisi} sayfa',
                          style:
                              GoogleFonts.inter(fontSize: 11, color: _soluk)),
                    Text(_an(g),
                        style: GoogleFonts.inter(fontSize: 11, color: _soluk)),
                  ],
                ),
                if (g.hata != null && g.hata!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(g.hata!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.robotoMono(
                            fontSize: 10.5, color: Colors.red.shade400)),
                  ),
              ],
            ),
          ),
          if (g.gitti && g.adres != null)
            IconButton(
              tooltip: g.instagram ? 'Profili aç' : 'Gönderiyi aç',
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              onPressed: () => launchUrl(Uri.parse(g.adres!),
                  mode: LaunchMode.externalApplication),
            ),
          if (g.sorunlu)
            IconButton(
              tooltip: 'Yeniden kuyruğa al',
              icon: const Icon(Icons.replay_rounded, size: 19),
              onPressed: _islemde ? null : () => _yeniden(g),
            ),
          if (g.durum == 'kuyrukta')
            IconButton(
              tooltip: 'Kuyruktan çıkar',
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: _islemde
                  ? null
                  : () async {
                      setState(() => _islemde = true);
                      final ok =
                          await ref.read(sosyalDeposuProvider).iptalEt(g);
                      _bildir(ok
                          ? 'Kuyruktan çıkarıldı.'
                          : 'Çıkarılamadı — satır artık kuyrukta değil.');
                      _tazele();
                    },
            ),
        ],
      ),
    );
  }

  /// Satırın anlamlı anı: gittiyse gittiği an, değilse açıldığı an.
  String _an(SosyalGonderi g) {
    final t = g.gonderildiAt ?? g.olusturuldu;
    String iki(int n) => n.toString().padLeft(2, '0');
    return '${iki(t.day)}.${iki(t.month)} ${iki(t.hour)}:${iki(t.minute)}';
  }

  // ─── işaretsiz yayınlar ───────────────────────────────────────────────
  Widget _isaretsizler() {
    final akis = ref.watch(sosyalIsaretsizlerProvider);
    return akis.when(
      loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator())),
      error: (e, _) => _uyari('Liste okunamadı.\n\n$e'),
      data: (liste) {
        if (liste.isEmpty) {
          return _bos('Son yedi günün bütün yayınları iki mecraya da '
              'girmiş. Yapılacak bir şey yok.');
        }
        return Column(children: [for (final h in liste) _isaretsizSatir(h)]);
      },
    );
  }

  Widget _isaretsizSatir(Map<String, dynamic> h) {
    final id = h['id'].toString();
    final igVar = h['instagram_var'] == true;
    final fbVar = h['facebook_var'] == true;
    final skor = (h['hero_score'] as num?)?.toInt() ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: isDark ? Colors.white12 : Colors.black.withValues(alpha: .1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(h['title']?.toString() ?? '(başlık yok)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        fontSize: 13.5, fontWeight: FontWeight.w600)),
                if (skor >= 8)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text('skor $skor',
                        style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _ig)),
                  ),
              ],
            ),
          ),
          if (!igVar)
            IconButton(
              tooltip: "Instagram'a gönder",
              icon: const Icon(Icons.camera_alt_rounded, size: 19, color: _ig),
              onPressed: _islemde ? null : () => _kuyrugaAt(id, 'instagram'),
            ),
          if (!fbVar)
            IconButton(
              tooltip: "Facebook'a gönder",
              icon: const Icon(Icons.public_rounded, size: 19, color: _fb),
              onPressed: _islemde ? null : () => _kuyrugaAt(id, 'facebook'),
            ),
        ],
      ),
    );
  }

  Widget _bos(String s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text(s, style: GoogleFonts.inter(fontSize: 12.5, color: _soluk)),
      );

  Widget _uyari(String s) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.orange.withValues(alpha: .4)),
        ),
        child: Text(s,
            style: GoogleFonts.inter(
                fontSize: 12, color: Colors.orange.shade900)),
      );
}

/// Durum şeridi — beş sayı.
class _DurumSeridi extends ConsumerWidget {
  const _DurumSeridi({required this.soluk});

  final Color soluk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final akis = ref.watch(sosyalDurumSayilariProvider);
    return akis.when(
      loading: () => const SizedBox(height: 56),
      error: (_, __) => const SizedBox.shrink(),
      data: (s) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _kutu('Kuyrukta', (s['kuyrukta'] ?? 0) + (s['gonderiliyor'] ?? 0),
              Colors.blue.shade600),
          _kutu('Gitti', s['gonderildi'] ?? 0, Colors.green.shade600),
          _kutu('Hata', s['hata'] ?? 0, Colors.red.shade600),
          _kutu('İptal', s['iptal'] ?? 0, soluk),
        ],
      ),
    );
  }

  Widget _kutu(String ad, int sayi, Color renk) => Container(
        width: 112,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: renk.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: renk.withValues(alpha: .34)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$sayi',
                style: GoogleFonts.outfit(
                    fontSize: 24, fontWeight: FontWeight.w800, color: renk)),
            Text(ad,
                style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: renk)),
          ],
        ),
      );
}
