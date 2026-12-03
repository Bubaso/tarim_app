import 'package:supabase_flutter/supabase_flutter.dart';

import 'sosyal_modelleri.dart';

/// Sosyal kuyruğunun panel sorguları.
///
/// NEDEN BU DEPO VAR. Gönderimi GitHub Actions yapıyor, yani panelde
/// oturan kişi işin yürüdüğünü hiçbir yerden göremez. Teklifte en büyük
/// risk olarak yazılan şey buydu: sessizce duran bir otomasyon,
/// çalışmayan bir otomasyondan daha kötü — çünkü çalıştığı sanılıyor.
/// Bu ekran o boşluğu kapatıyor.
class SosyalDeposu {
  SosyalDeposu(this._db);

  final SupabaseClient _db;

  static const _alanlar = 'id,haber_id,mecra,durum,dis_kimlik,hata,'
      'sayfa_sayisi,planlanan,gonderildi_at,olusturuldu,articles(title)';

  /// Son gönderiler — en yeni önce.
  ///
  /// `.order(ascending: false)` AÇIKÇA yazılıyor. PostgREST'in varsayılanı
  /// azalan olsa da bu depoda bir kez ters akan bir liste yaşandı; niyetin
  /// koda yazılması ucuz.
  Future<List<SosyalGonderi>> sonGonderiler({int limit = 60}) async {
    final d = await _db
        .from('sosyal_gonderiler')
        .select(_alanlar)
        .order('olusturuldu', ascending: false)
        .limit(limit);
    return (d as List)
        .map((e) => SosyalGonderi.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Durum başına sayı — ekranın üst şeridi.
  ///
  /// Beş küçük `count` sorgusu, tek büyük sorgudan ucuz: satırları
  /// indirmiyor. `head: true` ile gövde hiç gelmiyor.
  Future<Map<String, int>> durumSayilari() async {
    const durumlar = [
      'kuyrukta',
      'gonderiliyor',
      'gonderildi',
      'hata',
      'iptal'
    ];
    final sonuc = <String, int>{};
    for (final d in durumlar) {
      sonuc[d] = await _db
          .from('sosyal_gonderiler')
          .count(CountOption.exact)
          .eq('durum', d);
    }
    return sonuc;
  }

  /// Yayınlanmış ama sosyale HİÇ girmemiş haberler.
  ///
  /// NEDEN LAZIM. Tetikleyici yayın anında bir kez ateşleniyor. İşaretlemeyi
  /// o an unutan editör için tek telafi yolu bu liste. Yedi günle
  /// sınırlanıyor: daha eskisini sosyale atmak haber değil arşiv paylaşmak
  /// olur.
  ///
  /// Künye şartı burada da var; tetikleyicide ve RPC'de de var. Üç yerde
  /// aynı şart durması tekrar değil, üç ayrı kapının her birinin kendi
  /// başına doğru olması.
  Future<List<Map<String, dynamic>>> isaretsizYayinlar() async {
    final esik = DateTime.now()
        .toUtc()
        .subtract(const Duration(days: 7))
        .toIso8601String();
    final haberler = await _db
        .from('articles')
        .select('id,title,published_at,image_url,image_credit,hero_score')
        .eq('status', 'published')
        .gte('published_at', esik)
        .not('image_url', 'is', null)
        .not('image_credit', 'is', null)
        .order('published_at', ascending: false)
        .limit(120);

    final liste = (haberler as List).cast<Map<String, dynamic>>();
    if (liste.isEmpty) return const [];

    // Hangilerinin satırı var — tek sorguda.
    final kimlikler = liste.map((h) => h['id'].toString()).toList();
    final satirlar = await _db
        .from('sosyal_gonderiler')
        .select('haber_id,mecra')
        .inFilter('haber_id', kimlikler);

    final varOlan = <String>{};
    for (final s in (satirlar as List)) {
      varOlan.add('${s['haber_id']}|${s['mecra']}');
    }

    return liste
        .where((h) =>
            !varOlan.contains('${h['id']}|instagram') ||
            !varOlan.contains('${h['id']}|facebook'))
        .map((h) => {
              ...h,
              'instagram_var': varOlan.contains('${h['id']}|instagram'),
              'facebook_var': varOlan.contains('${h['id']}|facebook'),
            })
        .toList(growable: false);
  }

  /// `sosyale_gonder` RPC'si — yayınlanmış haberi elle kuyruğa atar.
  ///
  /// Dönen metin veritabanının kararı: `kuyruga_alindi`, `zaten_gonderildi`,
  /// `zaten_kuyrukta`, `yayinda_degil`, `gorsel_ya_da_kunye_yok`,
  /// `haber_yok`, `gecersiz_mecra`. Panel bunu kullanıcı diline çeviriyor.
  Future<String> kuyrugaAt(String haberId, String mecra) async {
    final d = await _db.rpc('sosyale_gonder',
        params: {'p_haber': haberId, 'p_mecra': mecra});
    return d?.toString() ?? 'bilinmiyor';
  }

  /// Hatalı satırı tekrar kuyruğa alır.
  ///
  /// Aynı RPC'yi çağırıyor: `hata` ve `iptal` satırlarını o da yeniden
  /// kuyruğa alıyor, `gonderildi` olanlara dokunmuyor. İkinci bir yazma
  /// yolu açmak, "gönderilmiş satır yeniden gitti" kazasının kapısı olurdu.
  Future<String> yenidenDene(SosyalGonderi g) => kuyrugaAt(g.haberId, g.mecra);

  /// Satırı iptal eder — kuyrukta bekleyen gönderiyi durdurmanın panel yolu.
  ///
  /// `gonderiliyor` olana dokunulmuyor: o an Graph'a istek gitmiş olabilir
  /// ve "iptal" yazmak gitmiş bir gönderiyi gitmemiş gösterirdi.
  Future<bool> iptalEt(SosyalGonderi g) async {
    if (g.durum != 'kuyrukta') return false;
    try {
      await _db
          .from('sosyal_gonderiler')
          .update({'durum': 'iptal', 'hata': 'panelden iptal edildi'})
          .eq('id', g.id)
          .eq('durum', 'kuyrukta');
      return true;
    } catch (_) {
      return false;
    }
  }
}
