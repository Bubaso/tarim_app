import '../../home/data/models/news_article.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Yayın denetimi — onay ekranının kural motoru
// ──────────────────────────────────────────────────────────────────────────
//  Bir haber yayına girmeden önce ölçülebilir ne varsa burada ölçülüyor.
//
//  YAPAY ZEKÂ YOK. Buradaki her kural bir sayıya ya da bir dizge sınavına
//  dayanıyor: başlık kaç karakter, kapak adresi dolu mu, gövde kapanmamış
//  etiketle mi bitiyor. Sebebi basit — yöneticinin güvenebilmesi için
//  uyarının NEDEN çıktığı tek cümlede anlaşılmalı. "Model öyle dedi"
//  denetlenemez bir gerekçedir.
//
//  EKRANDAN BAĞIMSIZ. Saf veri alıp saf sonuç döndürüyor; Flutter'a,
//  ağa, veritabanına bağlı değil. Bu yüzden kurallar tek tek sınanabiliyor
//  (`test/yayin_denetimi_test.dart`) ve ekran değişse de kurallar yerinde
//  kalıyor.
//
//  İKİ AĞIRLIK:
//    · uyari — görünür, engellemez. Karar yöneticinin.
//    · agir  — yayınlamadan önce bir kez "yine de?" diye sorulur.
//  Üçüncü bir "engelle" basamağı bilerek YOK: ekran yöneticinin yerine
//  karar vermiyor, gördüğünü söylüyor.
// ══════════════════════════════════════════════════════════════════════════

enum DenetimAgirligi { uyari, agir }

/// Denetimin tek bir bulgusu.
class DenetimBulgusu {
  const DenetimBulgusu({
    required this.anahtar,
    required this.baslik,
    required this.aciklama,
    required this.agirlik,
    this.alan,
  });

  /// Kuralın kimliği — sınavlar ve ekran bunu kullanıyor, metni değil.
  final String anahtar;

  /// Tek satırda ne olduğu.
  final String baslik;

  /// Sonucu: bu hâliyle yayınlanırsa ne olur.
  final String aciklama;

  final DenetimAgirligi agirlik;

  /// Hangi alanla ilgili — ekran o bölümü kendiliğinden açıyor.
  /// `baslik` · `ozet` · `govde` · `gorsel` · `ingilizce` · `mukerrer`
  final String? alan;

  bool get agir => agirlik == DenetimAgirligi.agir;
}

/// Başlık sınırları.
///
/// Üst sınır 110: paylaşım kartı ve arama sonucu bundan uzağını kesiyor.
/// Alt sınır 25: altı kelimeden kısa başlık haberi anlatmıyor; ölçüm değil
/// yargı gibi görünebilir ama kaynaklardan gelen "Açıklama yapıldı" türü
/// başlıkları tam olarak bu eşik yakalıyor.
const int kBaslikEnCok = 110;
const int kBaslikEnAz = 25;

/// Gövdenin anlamlı sayılacağı en az karakter (etiketler hariç).
const int kGovdeEnAz = 280;

/// Özetin en çok uzunluğu — kartta iki satıra sığması gereken yer.
const int kOzetEnCok = 400;

final RegExp _etiket = RegExp(r'<[^>]+>');
final RegExp _pAc = RegExp(r'<p[\s>]', caseSensitive: false);
final RegExp _pKapa = RegExp(r'</p>', caseSensitive: false);
final RegExp _img = RegExp(r'<img[^>]*>', caseSensitive: false);

/// Başlıkta herhangi bir sayı: rakam ya da yazıyla çarpan/oran.
final RegExp _sayiVar =
    RegExp(r'\d|\b(yüzde|bin|milyon|milyar|yarı|iki katı)\b', caseSensitive: false);

/// Spotta öne çıkan sayı: birimli ya da oranlı. Yıl, çıplak gün ve küçük
/// sayılar ("2 il", "3 gün") sayılmaz.
final RegExp _birimliSayi = RegExp(
    r'(?:yüzde\s*|%\s*)\d+(?:[.,]\d+)?'
    r'|\d+(?:[.,]\d+)*(?:\s*(?:bin|milyon|milyar))?\s*'
    // Birim ek alabilir: "tona", "liralık", "dekarlık". "baş" + "kan" birim değil.
    r'(?:ton|lira|TL|dekar|hektar|kilogram|kg|litre|avro|euro|dolar|baş(?!kan)|adet|derece|metreküp)'
    r'[a-zçğıöşü]{0,5}(?![a-zçğıöşü])',
    caseSensitive: false);

String? _anlamliSayi(String metin) => _birimliSayi.firstMatch(metin)?.group(0)?.trim();

final RegExp _icDil = RegExp(
    r'bu taramada|yazım notu|editör notu|kaynak metinde|kaynakta (?:yer )?almıyor'
    r'|kaynakta belirtilmemiş|\[(?:not|kaynak|todo|editör)[^\]]*\]',
    caseSensitive: false);

String duzMetin(String? html) {
  if (html == null) return '';
  return html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
      .replaceAll(_etiket, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Bir haberi denetler. Dönen liste ağırlığa göre sıralı: ağırlar önce.
///
/// [yayindakiBasliklar] mükerrer denetimi için: yayındaki haberlerin
/// başlıkları. Boş verilirse o kural atlanır — "bilmiyorum" ile "temiz"
/// aynı şey değil, bilmediğimizde uyarı üretmiyoruz.
List<DenetimBulgusu> haberiDenetle(
  NewsArticle a, {
  Iterable<String> yayindakiBasliklar = const [],
  Set<String> yayindakiAdresler = const {},
  bool govdeDenetle = true,
}) {
  final bulgular = <DenetimBulgusu>[];

  void ekle(String anahtar, String baslik, String aciklama,
      DenetimAgirligi agirlik, String alan) {
    bulgular.add(DenetimBulgusu(
        anahtar: anahtar,
        baslik: baslik,
        aciklama: aciklama,
        agirlik: agirlik,
        alan: alan));
  }

  // ── Başlık ───────────────────────────────────────────────────────────
  final baslik = a.title.trim();
  if (baslik.length > kBaslikEnCok) {
    ekle(
        'baslik_uzun',
        'Başlık çok uzun (${baslik.length} karakter)',
        'Paylaşım kartında ve arama sonucunda sonu kesilir. '
            'En çok $kBaslikEnCok karakter.',
        DenetimAgirligi.uyari,
        'baslik');
  } else if (baslik.length < kBaslikEnAz) {
    ekle(
        'baslik_kisa',
        'Başlık çok kısa (${baslik.length} karakter)',
        'Haberin ne olduğu başlıktan anlaşılmıyor.',
        DenetimAgirligi.uyari,
        'baslik');
  }

  // ── Özet ─────────────────────────────────────────────────────────────
  final ozet = (a.summary ?? '').trim();
  if (ozet.isEmpty) {
    ekle(
        'ozet_yok',
        'Özet boş',
        'Kartlarda ve haberin tepesinde gösterilecek metin yok.',
        DenetimAgirligi.agir,
        'ozet');
  } else if (ozet.length > kOzetEnCok) {
    ekle(
        'ozet_uzun',
        'Özet çok uzun (${ozet.length} karakter)',
        'Kartta iki satıra sığmıyor, ortadan kesilir.',
        DenetimAgirligi.uyari,
        'ozet');
  }

  // ── Yazım kuralları (Faz 3, vizyon belgesi) ──────────────────────────
  // "Başlık bilgi taşır; haberde sayı varsa sayı başlıktadır." Spotta
  // birimli bir sayı olup başlıkta hiç sayı yoksa sarı uyarı. 13 Aralık
  // ölçümü: spotunda böyle bir sayı olan 80 haberin 25'inde başlık sayısızdı
  // ("Malezya'da palm yağı stokları tarihi zirveye çıktı" ↔ 3,6 milyon ton).
  // Engellemez: bazı haberde sayı ikincil kalır, kararı editör verir.
  final spotSayisi = _anlamliSayi(duzMetin(a.spot ?? a.summary));
  if (spotSayisi != null && !_sayiVar.hasMatch(baslik)) {
    ekle(
        'baslik_sayisiz',
        'Başlıkta sayı yok (spotta: $spotSayisi)',
        'Yazım kuralı: haberde öne çıkan bir sayı varsa başlıkta yer alır.',
        DenetimAgirligi.uyari,
        'baslik');
  }

  // "Yayın metni okur içindir": yazım notu, gerekçe ve "bu taramada
  // bulunamadı" gibi iç dil metne girmez. Desenler dar tutuldu; 13 Aralık
  // ölçümünde son 144 haberde hiç rastlanmadı, yani bu bir korkuluk.
  final okurMetni = [
    baslik,
    a.spot ?? '',
    ozet,
    if (govdeDenetle) duzMetin(a.content),
  ].join('\n');
  final icDil = _icDil.firstMatch(okurMetni);
  if (icDil != null) {
    ekle(
        'ic_dil',
        'Metne iç not karışmış: "${icDil.group(0)}"',
        'Yazım notu ve denetim dili okura gösterilmez; cümleyi çıkar.',
        DenetimAgirligi.agir,
        'govde');
  }

  // ── Gövde ────────────────────────────────────────────────────────────
  //
  // GÖVDESİZ ÇAĞRI: kuyruk listesi haberleri dar bir sütun kümesiyle
  // çekiyor ve `content` o kümede yok. Gövdesi olmayan bir kaydı "gövdesi
  // kısa" diye işaretlemek YANLIŞ bir uyarı olurdu — üstelik her haberde
  // çıkardı ve bir süre sonra bütün uyarılar görmezden gelinirdi.
  if (govdeDenetle) {
    final govde = a.content;
    final govdeDuz = duzMetin(govde);
    if (govdeDuz.length < kGovdeEnAz) {
      ekle('govde_kisa', 'Gövde çok kısa (${govdeDuz.length} karakter)',
          'Haber sayfası neredeyse boş açılır.', DenetimAgirligi.agir, 'govde');
    }
    // Kapanmamış etiket: çevirmen ajanı bunu bir kez üretti ve gövdenin
    // tamamı tek bir kapanmamış <p> içinde kaldı.
    final ac = _pAc.allMatches(govde).length;
    final kapa = _pKapa.allMatches(govde).length;
    if (ac != kapa) {
      ekle(
          'govde_etiket',
          'Gövdede kapanmamış paragraf etiketi',
          '$ac açılmış, $kapa kapanmış. Sayfa düzeni bozulabilir.',
          DenetimAgirligi.uyari,
          'govde');
    }
    // Yarım cümle: gövde noktalama olmadan bitiyorsa metin kesilmiş olabilir.
    if (govdeDuz.length >= kGovdeEnAz) {
      final son = govdeDuz.substring(govdeDuz.length - 1);
      if (!'.!?:»"\''.contains(son)) {
        ekle(
            'govde_yarim',
            'Gövde yarım bitiyor gibi',
            'Son karakter noktalama değil ("$son"). Metin kesilmiş olabilir.',
            DenetimAgirligi.uyari,
            'govde');
      }
    }
  }

  // ── Görsel ───────────────────────────────────────────────────────────
  final kapak = (a.imageUrl ?? '').trim();
  if (kapak.isEmpty) {
    ekle(
        'kapak_yok',
        'Kapak görseli yok',
        'Haber manşete giremez ve paylaşım kartı görselsiz çıkar.',
        DenetimAgirligi.agir,
        'gorsel');
  } else {
    if ((a.thumbImageUrl ?? '').trim().isEmpty) {
      ekle(
          'kare_yok',
          'Kare türev yok',
          'Baloncuklarda ve küçük kartlarda görünmez.',
          DenetimAgirligi.uyari,
          'gorsel');
    }
    if ((a.storyImageUrl ?? '').trim().isEmpty) {
      ekle('hikaye_yok', 'Hikâye türevi yok', 'Hikâye şeridine giremez.',
          DenetimAgirligi.uyari, 'gorsel');
    }
  }

  // ── İngilizce ────────────────────────────────────────────────────────
  // Kullanıcı kararı: İngilizceyi tek tek denetlemiyor, yalnız UYARI
  // istiyor. O yüzden burada karşılaştırma değil, varlık sınavı var.
  final enBaslik = (a.titleEn ?? '').trim();
  final enGovde = duzMetin(a.contentEn);
  final enGovdeEksik = govdeDenetle && enGovde.length < kGovdeEnAz ~/ 2;
  if (enBaslik.isEmpty || enGovdeEksik) {
    ekle(
        'ingilizce_eksik',
        'İngilizce sürüm eksik',
        'İngilizce sayfada okur Türkçe metni görür.',
        DenetimAgirligi.uyari,
        'ingilizce');
  } else if (enBaslik == baslik) {
    // Çevrilmemiş: başlık birebir aynıysa çeviri adımı atlanmış demektir.
    ekle('ingilizce_cevrilmemis', 'İngilizce başlık Türkçesiyle aynı',
        'Çeviri yapılmamış olabilir.', DenetimAgirligi.uyari, 'ingilizce');
  }

  // ── Kaynağa sadakat (Faz 3) ──────────────────────────────────────────
  // Kuralı hat koyuyor (src/sadakat.py): metindeki sayı, tarih ve adlar
  // kaynakta aranıyor, kaynaksız kısım siliniyor. Burada yalnız sonucu
  // gösteriyoruz. Gövde elle düzenlendiyse bulgular eski metne ait:
  // ağırlıkları düşüyor ama görünür kalıyor.
  final sd = a.sadakat;
  if (sd != null) {
    final elle = sd['elle_duzenlendi'] != null;
    final w = elle ? DenetimAgirligi.uyari : DenetimAgirligi.agir;
    final not = elle ? ' (gövde sonradan elle düzenlendi)' : '';
    final yok = (sd['bulunamayan'] as List?) ?? const [];
    final cumle = (sd['isaretli_cumle'] as List?) ?? const [];
    final duz = (sd['duzeltilen'] as List?) ?? const [];
    // Kısmi: adın bir parçası kaynakta var ("Chicago Ticaret Borsası" ↔
    // "Chicago"). Uydurma değil, ayrıntı eklenmiş; sarı gösterilir ve toplu
    // onayı kilitlemez (kullanıcı, 13 Ara 2026). Hat bayrağı sürüm 2'den
    // beri yazıyor; eski kayıtlarda bayrak yok, hepsi tam sayılır.
    final tam = yok.where((o) => (o as Map)['kismi'] != true).toList();
    final kismi = yok.where((o) => (o as Map)['kismi'] == true).toList();
    String adlar(List l) =>
        l.map((o) => (o as Map)['ham']).toSet().take(6).join(', ');
    if (tam.isNotEmpty) {
      ekle('sadakat_oge', 'Kaynakta bulunamadı: ${adlar(tam)}$not',
          'Kaynakta karşılığı yoksa metinden çıkar.', w, 'govde');
    }
    if (kismi.isNotEmpty) {
      ekle(
          'sadakat_kismi',
          'Kaynakta kısmen var: ${adlar(kismi)}',
          'Adın bir parçası kaynakta geçiyor; eklenen kısım doğru mu bak.',
          DenetimAgirligi.uyari,
          'govde');
    }
    if (cumle.isNotEmpty) {
      ekle(
          'sadakat_cumle',
          'Kaynakta olmayan cümle (${cumle.length})$not',
          cumle.take(3).map((c) => '"${(c as Map)['cumle']}"').join('\n'),
          w,
          'govde');
    }
    if (duz.isNotEmpty) {
      ekle(
          'sadakat_duzeltildi',
          '${duz.length} cümle kaynağa göre kısaltıldı',
          duz.take(3).map((d) {
            final m = d as Map;
            final y = '${m['sonra'] ?? ''}';
            return y.isEmpty ? 'Çıkarıldı: "${m['once']}"' : '"${m['once']}" → "$y"';
          }).join('\n'),
          DenetimAgirligi.uyari,
          'govde');
    }
    if ('${sd['model_hatasi'] ?? ''}'.isNotEmpty) {
      ekle('sadakat_eksik', 'Kaynak denetimi yarım kaldı',
          'Model cevap vermedi; çeviri adlar bulunamadı görünebilir.',
          DenetimAgirligi.uyari, 'govde');
    }
  }

  // ── Mükerrer ─────────────────────────────────────────────────────────
  final adres = (a.sourceUrl ?? '').trim();
  if (adres.isNotEmpty && yayindakiAdresler.contains(adres)) {
    ekle(
        'mukerrer_adres',
        'Bu kaynak adresi zaten yayında',
        'Aynı haber iki kez yayınlanmış olur.',
        DenetimAgirligi.agir,
        'mukerrer');
  } else if (yayindakiBasliklar.isNotEmpty) {
    final imza = _basligiSadelestir(baslik);
    if (imza.length >= 12) {
      for (final b in yayindakiBasliklar) {
        if (_basligiSadelestir(b) == imza) {
          ekle('mukerrer_baslik', 'Aynı başlıkla bir haber yayında', '"$b"',
              DenetimAgirligi.agir, 'mukerrer');
          break;
        }
      }
    }
  }

  // Ağırlar önce: ekran listenin başından okuyor.
  bulgular.sort((x, y) => (y.agir ? 1 : 0).compareTo(x.agir ? 1 : 0));
  return bulgular;
}

/// Başlık imzası — noktalama ve büyük/küçük farkı silinmiş hâli.
///
/// Türkçe küçültme DOĞRUDAN çağrılmıyor: `'I'.toLowerCase()` 'i' veriyor ve
/// "IĞDIR" ile "Iğdır" farklı imza üretirdi. Harfler elle eşleniyor.
String _basligiSadelestir(String s) {
  const harita = {
    'İ': 'i',
    'I': 'ı',
    'Ş': 'ş',
    'Ğ': 'ğ',
    'Ü': 'ü',
    'Ö': 'ö',
    'Ç': 'ç',
    'Â': 'a',
    'Î': 'i',
    'Û': 'u',
  };
  final sb = StringBuffer();
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    sb.write(harita[ch] ?? ch.toLowerCase());
  }
  return sb
      .toString()
      .replaceAll(RegExp(r'[^\wğüşıöç ]', unicode: true), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Gövdedeki görsellerin adresleri — kapak seçimi için.
List<String> govdeGorselleri(String? html) {
  if (html == null || html.isEmpty) return const [];
  final out = <String>[];
  for (final m in _img.allMatches(html)) {
    final src = RegExp(r'src="([^"]+)"').firstMatch(m.group(0)!);
    if (src != null) out.add(src.group(1)!);
  }
  return out;
}
