import 'package:intl/intl.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Haber künyesi (Faz 3) — veri ve yazım
// ──────────────────────────────────────────────────────────────────────────
//  Veritabanındaki `haber_kunyesi(p_id)` işlevinin cevabı. İşlev haberin
//  kaynağını (adı, bağlantısı, kaynağın kendi başlığı, yayın saati) ve aynı
//  olayı veren öteki yayınları döndürüyor; ayrıntı ve ölçüm göçün başında
//  (supabase/migrations/20261210120000_haber_kunyesi.sql).
//
//  Kaynak kaydı 8 Aralık 2026'da başladı. Daha eski haberde işlev kaynak
//  döndürmüyor; künye o zaman haberin kendi satırındaki kaynak adı, adresi
//  ve kaynakta yayımlandığı günle kuruluyor (`yedekle`). Okur iki durumda da
//  haberin nereden geldiğini görüyor.
//
//  Bu dosyayı yalnız erteli künye paketi içe aktarıyor; ilk yüke girmiyor.
// ══════════════════════════════════════════════════════════════════════════

/// Künyedeki tek bir yayın.
class KunyeKaynagi {
  const KunyeKaynagi({
    required this.ad,
    required this.url,
    this.baslik,
    this.zaman,
    this.saatKesin = false,
    this.resmi = false,
  });

  final String ad;
  final String url;

  /// Kaynağın KENDİ başlığı. Eski haberlerde yok.
  final String? baslik;

  /// Kaynağın yayın anı (UTC).
  final DateTime? zaman;

  /// `false` ise kaynak yalnız günü veriyor (il müdürlükleri gibi): saat
  /// yazılmaz, çünkü elimizdeki saat kaynağın değil hattın.
  final bool saatKesin;

  /// Alan adı `.gov.tr` — bakanlık, il müdürlüğü, TÜİK.
  final bool resmi;

  static KunyeKaynagi? fromJson(Object? ham) {
    if (ham is! Map) return null;
    final ad = (ham['ad'] ?? '').toString().trim();
    final url = (ham['url'] ?? '').toString().trim();
    if (ad.isEmpty || !_webAdresi(url)) return null;
    final baslik = (ham['baslik'] ?? '').toString().trim();
    return KunyeKaynagi(
      ad: ad,
      url: url,
      baslik: baslik.isEmpty ? null : baslik,
      zaman: DateTime.tryParse((ham['zaman'] ?? '').toString())?.toUtc(),
      saatKesin: ham['saat_kesin'] == true,
      resmi: ham['resmi'] == true,
    );
  }
}

/// Bir haberin künyesi.
class HaberKunyesi {
  const HaberKunyesi({this.kaynak, this.digerleri = const []});

  final KunyeKaynagi? kaynak;

  /// Aynı olayı veren öteki yayınlar; resmî olanlar başta, sonra saat sırası.
  final List<KunyeKaynagi> digerleri;

  bool get bos => kaynak == null && digerleri.isEmpty;

  static HaberKunyesi fromJson(Object? ham) {
    if (ham is! Map) return const HaberKunyesi();
    final liste = ham['digerleri'];
    return HaberKunyesi(
      kaynak: KunyeKaynagi.fromJson(ham['kaynak']),
      digerleri: liste is List
          ? liste.map(KunyeKaynagi.fromJson).whereType<KunyeKaynagi>().toList()
          : const [],
    );
  }

  /// Kaynak kaydı olmayan (eski) haber için künye: haberin kendi satırından.
  ///
  /// [kaynaktaYayin] haberin KAYNAKTA yayımlandığı GÜN (`published_at`,
  /// tarih sütunu) — saati yok, bu yüzden yalnız tarih yazılır.
  HaberKunyesi yedekle({
    required String? kaynakAdi,
    required String? kaynakUrl,
    DateTime? kaynaktaYayin,
  }) {
    if (kaynak != null) return this;
    final ad = (kaynakAdi ?? '').trim();
    final url = (kaynakUrl ?? '').trim();
    if (!_webAdresi(url)) return this;
    return HaberKunyesi(
      kaynak: KunyeKaynagi(
        ad: ad.isEmpty ? _alanAdi(url) : ad,
        url: url,
        zaman: kaynaktaYayin == null
            ? null
            : DateTime.utc(
                kaynaktaYayin.year, kaynaktaYayin.month, kaynaktaYayin.day, 9),
        saatKesin: false,
        resmi: _resmiMi(url),
      ),
      digerleri: digerleri,
    );
  }
}

bool _webAdresi(String url) {
  final u = Uri.tryParse(url);
  return u != null && (u.scheme == 'http' || u.scheme == 'https') && u.host.isNotEmpty;
}

String _alanAdi(String url) {
  final h = Uri.tryParse(url)?.host ?? url;
  return h.startsWith('www.') ? h.substring(4) : h;
}

bool _resmiMi(String url) =>
    (Uri.tryParse(url)?.host ?? '').toLowerCase().endsWith('.gov.tr');

/// Türkiye saati: sabit UTC+3 (2016'dan beri yaz saati yok). Künye kaynağın
/// saatini okurun cihazına göre değil, kaynağın kendi saatiyle yazar.
DateTime _tsi(DateTime z) => z.toUtc().add(const Duration(hours: 3));

/// "8 Aralık 2026, 22.36" · "December 8, 2026, 22:36". Saat kesin değilse
/// yalnız tarih.
String kunyeZamani(KunyeKaynagi k, {required bool isEn}) {
  final z = k.zaman;
  if (z == null) return '';
  final t = _tsi(z);
  final gun = isEn
      ? DateFormat('MMMM d, y', 'en_US').format(t)
      : DateFormat('d MMMM y', 'tr_TR').format(t);
  if (!k.saatKesin) return gun;
  final saat = isEn
      ? DateFormat('HH:mm', 'en_US').format(t)
      : DateFormat('HH.mm', 'tr_TR').format(t);
  return '$gun, $saat';
}
