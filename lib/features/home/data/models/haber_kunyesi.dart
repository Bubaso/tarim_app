import '../../../../core/utils/birincil_kaynak.dart';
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
//  Haber türleri (Faz 3, 20261210160000_haber_turleri.sql): cevap türü de
//  taşıyor. Derlemede tek bir "kaynak" yok; `digerleri` muhabire giden
//  kaynakların hepsi. Tarihli ek almış haberde `guncellendi` eki anı.
//
//  Düzeltme akışı (Faz 3, 20261210200000_duzeltme_akisi.sql): cevap,
//  habere düşülmüş tarihli düzeltme notlarını da taşıyor (`duzeltmeler`).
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
    this.birincil = false,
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

  /// Bilgiyi üreten kurumun kendi sitesi (bakanlık, il müdürlüğü, TÜİK,
  /// FAO, üniversite, hakemli dergi…): [birincilKaynakMi]. Aktaran yayın
  /// değil.
  final bool birincil;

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
      // `birincil` 13 Ara 2026'dan beri; önceki RPC yalnız `resmi` (.gov.tr)
      // veriyordu, o da birincildir.
      birincil: ham['birincil'] == true || ham['resmi'] == true,
    );
  }
}

/// Yayındaki habere düşülmüş tarihli düzeltme notu.
class KunyeDuzeltmesi {
  const KunyeDuzeltmesi({required this.zaman, required this.aciklama, this.aciklamaEn});

  final DateTime zaman;
  final String aciklama;
  final String? aciklamaEn;

  /// İngilizce sayfada çeviri yoksa Türkçe not gösterilir: notu saklamak,
  /// dilini tutturmaktan önemli.
  String metin({required bool isEn}) =>
      isEn && (aciklamaEn ?? '').trim().isNotEmpty ? aciklamaEn!.trim() : aciklama;

  static KunyeDuzeltmesi? fromJson(Object? ham) {
    if (ham is! Map) return null;
    final z = DateTime.tryParse((ham['zaman'] ?? '').toString())?.toUtc();
    final a = (ham['aciklama'] ?? '').toString().trim();
    if (z == null || a.isEmpty) return null;
    final en = (ham['aciklama_en'] ?? '').toString().trim();
    return KunyeDuzeltmesi(zaman: z, aciklama: a, aciklamaEn: en.isEmpty ? null : en);
  }
}

/// Bir haberin künyesi.
class HaberKunyesi {
  const HaberKunyesi({
    this.kaynak,
    this.digerleri = const [],
    this.derleme = false,
    this.guncellendi,
    this.duzeltmeler = const [],
  });

  final KunyeKaynagi? kaynak;

  /// Düzeltme notları, eskiden yeniye.
  final List<KunyeDuzeltmesi> duzeltmeler;

  /// Aynı olayı veren öteki yayınlar; resmî olanlar başta, sonra saat sırası.
  final List<KunyeKaynagi> digerleri;

  /// Birçok kaynaktan derlenmiş haber: [digerleri] derlenen kaynaklar.
  final bool derleme;

  /// Habere tarihli ek yazıldığı an (UTC); ek yoksa null.
  final DateTime? guncellendi;

  bool get bos => kaynak == null && digerleri.isEmpty;

  static HaberKunyesi fromJson(Object? ham) {
    if (ham is! Map) return const HaberKunyesi();
    final liste = ham['digerleri'];
    final notlar = ham['duzeltmeler'];
    return HaberKunyesi(
      kaynak: KunyeKaynagi.fromJson(ham['kaynak']),
      digerleri: liste is List
          ? liste.map(KunyeKaynagi.fromJson).whereType<KunyeKaynagi>().toList()
          : const [],
      derleme: ham['tur'] == 'derleme',
      guncellendi:
          DateTime.tryParse((ham['guncellendi'] ?? '').toString())?.toUtc(),
      duzeltmeler: notlar is List
          ? notlar.map(KunyeDuzeltmesi.fromJson).whereType<KunyeDuzeltmesi>().toList()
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
    // Derlemenin tek kaynağı yok: satırdaki ad listesi künye yerine geçmez.
    if (kaynak != null || (derleme && digerleri.isNotEmpty)) return this;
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
        birincil: birincilKaynakMi(url),
      ),
      digerleri: digerleri,
      derleme: derleme,
      guncellendi: guncellendi,
      duzeltmeler: duzeltmeler,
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

/// Türkiye saati: sabit UTC+3 (2016'dan beri yaz saati yok). Künye kaynağın
/// saatini okurun cihazına göre değil, kaynağın kendi saatiyle yazar.
DateTime _tsi(DateTime z) => z.toUtc().add(const Duration(hours: 3));

/// "8 Aralık 2026, 22.36" · "December 8, 2026, 22:36". Saat kesin değilse
/// yalnız tarih.
String kunyeZamani(KunyeKaynagi k, {required bool isEn}) {
  final z = k.zaman;
  if (z == null) return '';
  return tarihSaat(z, saatKesin: k.saatKesin, isEn: isEn);
}

/// [kunyeZamani]'nin genel hâli; güncelleme damgası da bununla yazılır.
String tarihSaat(DateTime z, {required bool saatKesin, required bool isEn}) {
  final t = _tsi(z);
  final gun = isEn
      ? DateFormat('MMMM d, y', 'en_US').format(t)
      : DateFormat('d MMMM y', 'tr_TR').format(t);
  if (!saatKesin) return gun;
  final saat = isEn
      ? DateFormat('HH:mm', 'en_US').format(t)
      : DateFormat('HH.mm', 'tr_TR').format(t);
  return '$gun, $saat';
}
