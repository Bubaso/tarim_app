// ══════════════════════════════════════════════════════════════════════════
//  Habere fiyat kartı eşleştirme
// ──────────────────────────────────────────────────────────────────────────
//  Haberin altında o haberin konusu olan ürünün fiyat kartını göstermek için.
//  Kural TEK ÜRÜNE ÖZEL DEĞİL: şeritteki her kart buradan geçiyor.
//
//  NEDEN `category_id` KULLANILMIYOR. Ölçüldü (25 Kas 2026): 1.597 yayındaki
//  haberin 1.596'sında BOŞ. Ona dayanan her koşul sessizce hiç çalışmaz.
//  Eşleştirme `seo_keywords` üzerinden; o alan %96,4 dolu.
//
//  NEDEN GÖVDE TARANMIYOR. Dosya şeridinin dersi: "yalnızca gövdede adı
//  geçmek YETMİYOR" (haber_dosya_seridi.dart). Anahtar kelimeler editoryal
//  olarak seçilmiş; gövdede geçen her "buğday" haberin konusu değil.
//
//  ─ TÜRKÇE TUZAKLARI ─────────────────────────────────────────────────────
//
//  KÜÇÜLTME. `toLowerCase()` 'I' → 'i' çeviriyor; Türkçede 'I' → 'ı'.
//  Burada eşleştirme öncesi açık bir çeviri tablosu kullanılıyor.
//
//  ÖZEL AD VETOSU. "Mısır" hem tahıl hem ÜLKE. Ölçüldü: 'mısır' geçen 49
//  haberin 4'ü ülke Mısır'dı —
//      "Mısır'ın buğday ithalatı ekimde yüzde 42 azaldı"
//      "Ukraynalı üretici Mısır'a doğrudan buğday ihraç etti"
//      "Mısır'da gaz kesintisi gübre üretimini vurdu"
//  Türkçede özel ada gelen ek KESME İŞARETİYLE ayrılıyor: "Mısır'da" ülke,
//  "mısırda" tahıl. Başlıkta `mısır'` görülürse kart gösterilmiyor; bu kural
//  yukarıdaki üçünü de eliyor.
//
//  KALAN BELİRSİZLİK, bilerek: kesme işareti taşımayan ülke cümleleri
//  ("Mısır tarımsal üretim atağıyla…") geçiyor. 49'da 1 — kartın kendisi
//  doğru fiyatı gösterdiği için zarar yanlış çağrışımla sınırlı. Daha sıkı
//  bir kural gerçek mısır haberlerini elemeye başlıyordu.
//
//  GENEL KELİMELER DAR TUTULDU. "şeker" tek başına eşleştirmiyor (soyadı,
//  hastalık, tatlandırıcı); "şeker pancarı", "kristal şeker", "şeker fiyat"
//  gibi nitelikli kalıplar arıyor. "süt" de öyle.
// ══════════════════════════════════════════════════════════════════════════

import '../../../core/utils/turkce_metin.dart';

/// Türkçe küçültme projenin KENDİ yardımcısından geliyor
/// (`core/utils/turkce_metin.dart`). Burada ikinci bir kopya tutulmuyor:
/// bu dönüşümün tuzağı belgelenmiş ve tek yerde durması gereken türden —
/// `'İSTANBUL'.toLowerCase()` iki kod noktalı bir dizge üretiyor ve hiçbir
/// şeyle eşleşmiyor.
String kucultTr(String s) => kucukHarf(s, false);

/// Bir fiyat kartının haberle eşleşmesini sağlayan kalıplar.
class FiyatEslesmesi {
  const FiyatEslesmesi(this.slug, this.kaliplar, {this.ozelAd});

  /// `commodities.slug` ya da mazot kartının slug'ı.
  final String slug;

  /// Anahtar kelimede ARANAN parçalar. Biri geçerse eşleşme sayılıyor.
  final List<String> kaliplar;

  /// Aynı yazılışta bir ÖZEL AD varsa kökü. Başlıkta kesme işaretiyle
  /// görülürse eşleşme iptal.
  final String? ozelAd;
}

const List<FiyatEslesmesi> kFiyatEslesmeleri = [
  FiyatEslesmesi('mazot', ['mazot', 'motorin', 'akaryakıt']),
  FiyatEslesmesi('bugday', ['buğday']),
  FiyatEslesmesi('arpa', ['arpa']),
  FiyatEslesmesi('misir', ['mısır'], ozelAd: 'mısır'),
  FiyatEslesmesi('nohut', ['nohut']),
  FiyatEslesmesi('mercimek-kirmizi', ['kırmızı mercimek']),
  FiyatEslesmesi('mercimek-yesil', ['yeşil mercimek']),
  FiyatEslesmesi('aycicegi-yaglik', ['ayçiçeği', 'ayçiçek']),
  FiyatEslesmesi('kanola', ['kanola']),
  FiyatEslesmesi('cavdar', ['çavdar']),
  FiyatEslesmesi('yulaf', ['yulaf']),
  FiyatEslesmesi('tritikale', ['tritikale']),
  FiyatEslesmesi('kuru-fasulye', ['kuru fasulye']),
  // Nitelikli kalıplar: "şeker" ve "süt" tek başlarına çok geniş.
  FiyatEslesmesi('kristal-seker',
      ['şeker pancarı', 'kristal şeker', 'şeker fiyat', 'şeker üretim', 'şeker sektör', 'pancar']),
  FiyatEslesmesi('cig-sut', ['çiğ süt', 'süt fiyat', 'süt üretim', 'süt sektör']),
  FiyatEslesmesi('pirinc-osmancik', ['pirinç', 'çeltik']),
];

/// En fazla kaç kart gösteriliyor.
///
/// İki: haberin altına üç fiyat kutusu koymak haberin kendisiyle yarışıyor.
const int kEnFazlaFiyatKarti = 2;

/// Habere uyan kart slug'ları, puanı yüksekten düşüğe.
///
/// [anahtarlar] `seo_keywords`, [baslik] haberin başlığı (özel ad vetosu
/// için). İkisi de ham hâliyle verilebilir; küçültme burada yapılıyor.
List<String> haberinFiyatKartlari(
  List<String> anahtarlar,
  String baslik, {
  int enFazla = kEnFazlaFiyatKarti,
}) {
  final ak = anahtarlar.map(kucultTr).toList();
  final bas = kucultTr(baslik);

  final puanlar = <String, int>{};
  for (final e in kFiyatEslesmeleri) {
    // Özel ad vetosu: "mısır'da" ülke, "mısırda" tahıl. Düz ve tipografik
    // apostrofun ikisi de sayılıyor.
    final ozel = e.ozelAd;
    if (ozel != null && (bas.contains("$ozel'") || bas.contains('$ozel’'))) {
      continue;
    }
    var puan = 0;
    for (final k in ak) {
      if (e.kaliplar.any(k.contains)) puan += 2;
    }
    if (puan > 0) puanlar[e.slug] = puan;
  }

  final sirali = puanlar.keys.toList()
    ..sort((a, b) {
      final f = puanlar[b]!.compareTo(puanlar[a]!);
      // Puan eşitse sıra KALIPLARIN sırası — iki haberde aynı giriş aynı
      // kartı versin, `Map` sırası değişse bile.
      if (f != 0) return f;
      return kFiyatEslesmeleri.indexWhere((e) => e.slug == a) -
          kFiyatEslesmeleri.indexWhere((e) => e.slug == b);
    });
  return sirali.take(enFazla).toList();
}
