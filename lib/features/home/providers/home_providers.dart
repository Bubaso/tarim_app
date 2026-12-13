import '../presentation/widgets/ai_columnists.dart';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/supabase_client.dart';
import '../../../core/utils/iso_week.dart';
import '../../../core/utils/localization_helper.dart';
import '../data/ilgili_haber.dart';
import '../data/models/news_article.dart';
import '../data/models/weather_info.dart';
import '../data/models/market_data.dart';
import '../data/repositories/home_repository.dart';
import 'hero_rotation.dart';
import '../../../core/utils/turkce_metin.dart';

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  final supabaseClient = ref.watch(supabaseClientProvider);
  return HomeRepository(supabaseClient);
});

/// [ilgiliHaberlerProvider]'ın anahtarı.
///
/// Sağlayıcı ailesi, parametresini `==` ile karşılaştırıyor; [NewsArticle]
/// eşitlik tanımlamadığı için her `build`de yeni bir aile üyesi açılır ve
/// sorgu baştan koşardı. Eşitlik KİMLİĞE bağlı: aynı haber aynı sorgu.
class IlgiliIstek {
  const IlgiliIstek(this.haber);
  final NewsArticle haber;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is IlgiliIstek && other.haber.id == haber.id);

  @override
  int get hashCode => haber.id.hashCode;
}

/// Haberin altındaki "İlgili haberler" şeridi.
///
/// İki parça: [HomeRepository.ilgiliAdaylar] arşivin tamamından aday
/// topluyor, [ilgiliHaberleriSec] onları puanlayıp altıya indiriyor.
/// Gerekçeler ve ölçümler ilgili_haber.dart başında.
final ilgiliHaberlerProvider =
    FutureProvider.family<List<NewsArticle>, IlgiliIstek>((ref, istek) async {
  final depo = ref.watch(homeRepositoryProvider);
  final sonuc = await Future.wait([
    depo.bagliHaberler(istek.haber),
    depo.ilgiliAdaylar(istek.haber),
  ]);
  // Bağlı haberler (karşıt haber K4) puanlanmadan en başta.
  final bagli = sonuc[0].take(6).toList();
  final bagliKimlik = {for (final b in bagli) b.id};
  final secilen = ilgiliHaberleriSec(
    okunan: istek.haber,
    adaylar: [for (final a in sonuc[1]) if (!bagliKimlik.contains(a.id)) a],
    adet: 6 - bagli.length,
  );
  return [...bagli, ...secilen];
});

final initialReadArticlesProvider = FutureProvider<Set<String>>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final list = prefs.getStringList('read_articles') ?? [];
  return list.toSet();
});

class ReadArticlesNotifier extends Notifier<Set<String>> {
  static const _key = 'read_articles';

  @override
  Set<String> build() {
    // Get initial state from the FutureProvider if available
    final initial = ref.watch(initialReadArticlesProvider).valueOrNull;
    return initial ?? {};
  }

  Future<void> markAsRead(String id) async {
    if (state.contains(id)) return;
    
    final newState = {...state, id};
    state = newState;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, newState.toList());
  }
}

final readArticlesProvider = NotifierProvider<ReadArticlesNotifier, Set<String>>(ReadArticlesNotifier.new);

/// Stream provider for realtime listening to articles from Supabase.
final latestArticlesProvider = StreamProvider<List<NewsArticle>>((ref) {
  final repository = ref.watch(homeRepositoryProvider);
  return repository.watchLatestArticles();
});

/// Yayında ve tam haber mi — kart ızgaralarının ortak süzgeci.
///
/// Kısa haberler ızgaralara girmiyor. Sebep biçimsel değil: iki paragraflık
/// bir metni büyük görsel + spot + "devamını oku" düzeninde göstermek onu
/// BAŞARISIZ bir uzun haber gibi gösteriyor. Oysa kaynağı kısa olan haberin
/// kısa olması kusur değil. Hepsi [briefArticlesProvider] üzerinden tek bir
/// 'Kısa Kısa' bloğunda toplanıyor; orada kısalık kendi biçimi.
bool _yayindaVeTam(NewsArticle a) => a.status == 'published' && !a.isBrief;

/// 'Kısa Kısa' — kaynağı kısa olduğu için kısa yazılmış haberler.
///
/// Ölçüm: 25 beslemeden çekilen 90 ham girdinin 18'i (%20) bu dala düşüyor,
/// yani sayfayı dolduracak günlük hacim var.
///
/// Ayrı bir sorgu değil: [latestArticlesProvider] zaten bütün yayındaki
/// haberleri tarihe göre çekiyor, buradaki iş yalnızca ayıklamak.
final briefArticlesProvider = Provider<List<NewsArticle>>((ref) {
  final articles = ref.watch(latestArticlesProvider).valueOrNull;
  if (articles == null) return const [];
  return articles.where((a) => a.status == 'published' && a.isBrief).toList();
});

/// "Son Okuduklarınız" şeridinde gösterilecek en fazla haber sayısı.
const _recentlyReadLimit = 10;

/// Okuyucunun en son okuduğu haberler — yeniden eskiye.
///
/// Manşetteki okuma cezası okunmuş haberi bilinçli olarak geriye itiyor; bu
/// şerit onun karşılığı: "gördüğüm haberi bir daha bulamıyorum" şikâyetinin
/// asıl cevabı burada. Ceza haberi listeden düşürüyor, şerit onu geri getiriyor.
///
/// Yeni depolama yok: `read_articles` zaten ekleme sırasını koruyan bir liste
/// olarak diskte duruyor, sondan başa okumak "en son okunan" demek.
///
/// Manşetten farklı olarak **canlı** [readArticlesProvider] kullanılıyor —
/// okunan haber şeride hemen düşsün diye. (Manşet oturum başı anlık görüntüyü
/// kullanıyor ki liste okuyucunun gözü önünde yeniden dizilmesin.)
final recentlyReadArticlesProvider = Provider<List<NewsArticle>>((ref) {
  final readIds = ref.watch(readArticlesProvider);
  if (readIds.isEmpty) return const [];

  final articles = ref.watch(latestArticlesProvider).valueOrNull;
  if (articles == null) return const [];

  final byId = {for (final a in articles) a.id: a};

  // Havuzdan düşmüş (silinmiş ya da yayından kaldırılmış) kimlikler eleniyor.
  return readIds.toList().reversed
      .map((id) => byId[id])
      .whereType<NewsArticle>()
      .take(_recentlyReadLimit)
      .toList();
});

/// Okunan haberin ardından önerilecek tek haber ("Sonraki haber" kartı).
///
/// Amaç okumayı sürdürmek: önce aynı konudan devam etmeye çalışır, olmazsa
/// gündeme döner. Görseli olmayan haberler elenir — kart 16:9 görselin üstüne
/// kurulu, görselsiz hâli boş bir kutu olurdu.
///
/// Burada [initialReadArticlesProvider] değil **canlı** [readArticlesProvider]
/// kullanılıyor. Ana sayfadaki sıralama providerları bilinçli olarak oturum
/// başı anlık görüntüyü okuyor (liste okuyucunun gözü önünde yeniden
/// dizilmesin diye); burada amaç tam tersi: zincirleme okumada az önce
/// bitirilen haber tekrar önerilmemeli.
final nextArticleProvider =
    Provider.family<NewsArticle?, String>((ref, currentId) {
  final articles = ref.watch(latestArticlesProvider).valueOrNull;
  if (articles == null) return null;

  // Liste yeniden eskiye sıralı; aşağıdaki "ilk eşleşen" aramaları bu sıraya
  // dayanıyor.
  final pool = articles
      .where((a) =>
          _yayindaVeTam(a) &&
          a.imageUrl != null &&
          a.imageUrl!.isNotEmpty)
      .toList();
  if (pool.isEmpty) return null;

  final readIds = ref.watch(readArticlesProvider);
  bool eligible(NewsArticle a) => a.id != currentId && !readIds.contains(a.id);

  final currentIndex = pool.indexWhere((a) => a.id == currentId);

  // Konu anahtarı: pipeline'dan gelen `topic` varsa o, yoksa kategori.
  String? keyOf(NewsArticle a) {
    final t = a.topic?.trim();
    if (t != null && t.isNotEmpty) return t.toLowerCase();
    final c = a.categoryId?.trim();
    if (c != null && c.isNotEmpty) return c;
    return null;
  }

  final currentKey = currentIndex == -1 ? null : keyOf(pool[currentIndex]);

  if (currentKey != null) {
    // 1. Aynı konudan bir sonraki (daha eski) haber — dosyayı takip etmek.
    for (var i = currentIndex + 1; i < pool.length; i++) {
      if (keyOf(pool[i]) == currentKey && eligible(pool[i])) return pool[i];
    }
    // 2. Aynı konudan en yeni okunmamış haber.
    for (final a in pool) {
      if (keyOf(a) == currentKey && eligible(a)) return a;
    }
  }

  // 3. Genel havuzdan en yeni okunmamış haber.
  for (final a in pool) {
    if (eligible(a)) return a;
  }

  // 4. Her şey okunmuşsa kartı gizlemek yerine en yeni habere yönlendir.
  for (final a in pool) {
    if (a.id != currentId) return a;
  }
  return null;
});

/// Bir ISO haftasında yayımlanan haberler (`/hafta/:slug`).
///
/// `family` anahtarı [IsoWeek]; sınıf değer eşitliği taşıdığı için aynı hafta
/// iki kez istendiğinde sorgu tekrarlanmıyor.
///
/// Sıralama bilinçli olarak burada değil sunum katmanında: bu provider yalnızca
/// haftanın penceresini getirir, "öne çıkan hangisi" ayrı bir karar.
final weeklyRecapProvider =
    FutureProvider.family<List<NewsArticle>, IsoWeek>((ref, week) {
  final repository = ref.watch(homeRepositoryProvider);
  return repository.fetchArticlesBetween(week.startUtc, week.endUtc);
});

/// Fetches a single article by id — used for `/haber/:id` deep links.
/// Tek haberin TAM satırı — `select('*')`.
///
/// İki yerde şart:
///
/// 1. `/haber/:id` rotası `extra` olmadan açıldığında (web'de "Önizle"
///    URL'i değiştirdiği için `extra` kaybolur).
/// 2. Onay kuyruğunun İnceleme panelinde. [pendingArticlesProvider]
///    performans için ad ad sütun çekiyor: 300 satırın gövdesini,
///    çevirisini, doğrulama verisini ve alıntı dizilerini indirmek
///    kuyruğu kullanılmaz hâle getiriyordu. Ama panel tam olarak o
///    listede OLMAYAN alanları gösteriyor — `content`, `content_en`,
///    `facts`, `figures`, `quotes`.
///
/// 9 Kasım 2026: kuyruğa 29 haber geldi, hepsi başlık dışında bomboş
/// açıldı. "Önizle" çalışıyordu çünkü 1. yol bu sağlayıcıya uğruyor;
/// panel ise kuyruk nesnesini olduğu gibi kullanıyordu. Sütun listesi
/// KATLANMIŞ kuyruk kartına bakılarak daraltılmış, aynı widget'ın
/// içinde açılan panel atlanmıştı.
///
/// Çözüm listeyi genişletmek değil, açılan TEK haberi tam çekmek.
final articleByIdProvider =
    FutureProvider.family<NewsArticle?, String>((ref, id) {
  final repository = ref.watch(homeRepositoryProvider);
  return repository.fetchArticleById(id);
});

/// Stream provider for realtime listening to pending articles from Supabase.
final pendingArticlesProvider = StreamProvider<List<NewsArticle>>((ref) {
  final repository = ref.watch(homeRepositoryProvider);
  return repository.watchPendingArticles();
});

// ─── KAYNAK / TAKSONOMİ SINIFLANDIRMA ─────────────────────────────────────────
//
// Sınıflandırma artık kaynak adı listelerine değil, pipeline'ın yazdığı
// `topic` ve `region` alanlarına bakarak yapılıyor.

/// Haberin bilim/rapor içeriği olup olmadığını kontrol eder.
bool _articleIsScience(NewsArticle a) {
  final t = kucukHarf(a.topic?.trim() ?? '', false);
  return t == 'tarım-bilim' || t == 'yyt';
}

/// Haberin Türkiye odaklı olup olmadığını kontrol eder.
/// `turkiye_pin` işaretli haberi listenin 2. sırasına (indeks 1) taşır.
void _turkiyeSabitiniYerlestir(List<NewsArticle> liste) {
  if (liste.length < 2) return;
  final i = liste.indexWhere((a) => a.turkiyePin == true);
  if (i <= 1) return; // zaten 1. ya da 2. sırada
  final sabit = liste.removeAt(i);
  liste.insert(1, sabit);
}

bool _articleIsTurkey(NewsArticle a) {
  // Türkçe küçültme: `'TÜRKİYE'.toLowerCase()` birleşen noktalı
  // 'türki̇ye' üretiyor ve hiçbir şeyle eşleşmiyor (§39.5).
  final r = kucukHarf(a.region?.trim() ?? '', false);
  return r == 'türkiye';
}

/// Haberin uluslararası (Dünya) odaklı olup olmadığını kontrol eder.
bool _articleIsWorld(NewsArticle a) {
  final r = kucukHarf(a.region?.trim() ?? '', false);
  return r == 'dünya' || r == 'uluslararası' || r == 'küresel';
}

// ─── PORTAL SECTION PROVIDERS ──────────────────────────────────────────────────

// ─── EDİTÖR İTKİSİ ────────────────────────────────────────────────────────────
//
// Manşete kimin çıkacağına ve hangi sırada duracağına sistem karar veriyor.
// `is_hero` bir kilit değil, skoru çarpan bir itki: editör "şunu öne al" der,
// sistem bunu diğer sinyallerle (tazelik, editör puanı, okuma durumu) birlikte
// tartar ve gerekirse üstüne yazar.
//
// Sabitlemenin sert olduğu hâli denedik ve kırılgan çıktı: işaret elle konuyor,
// kaldırılması unutuluyor; panelde 21 işaretli haber birikmişti, en eskisi 40
// günlüktü. Süresiz kilit demek manşetin ilk sırasında aylık bir haber demekti.
// Raf ömrü koymak da yetmiyordu — ömür dolana kadar sıra yine donuyordu.

// İtki skoru ÇARPMIYOR, haberin YAŞINI geriye alıyor. Çarpan denendi ve
// ölçeklenmedi: taban skor `hero_score/(yaş+1)^0.8` iki büyüklük mertebesine
// yayılıyor (canlı veride medyan 0.131, manşete girme eşiği 1.908), dolayısıyla
// aynı işaret 30 saatlik haberde 3.7x, 143 saatlikte 12.7x gerektiriyordu —
// tek bir sabit ikisine birden hizmet edemez.
//
// Yaşı geriye almak hem editörün kastettiği şey ("bunu bugünün haberi say")
// hem de kendiliğinden ölçekli: çarpan yok, kalibrasyon sabiti yok.

/// İtkinin haberi "az önce yayımlanmış" saydığı süre (`hero_order` = 1 için).
///
/// Bu süre boyunca haber manşetin başında durur, sonra normal yaşlanmaya geçer:
/// 6 saatlik itkiden 24 saat sonra 18 saatlik bir haber gibi davranır, bir gün
/// içinde manşetten düşer. Müdahale "o an" geçerli olur, imtiyaza dönüşmez —
/// unutulan eski işaretler de bu yüzden kendiliğinden zararsızlaşıyor.
///
/// Süre `hero_order` ile 6 saatten 2.4 saate iniyor: editörün 1. sıraya koyduğu
/// haber en uzun, 10. sıraya koyduğu en kısa tutunur.
const _heroPinGrace = 6.0;

/// Aynı anda itki alabilecek en fazla haber sayısı.
///
/// Panel `hero_order`ı 1-10 arası yazdırdığı için editör alışkanlıkla manşetin
/// onunu birden işaretliyor; itkinin hepsine verilmesi rotasyonu öldürüyordu
/// (ölçümde ayrı ziyaretlerde farklı ilk sıra 5/6'dan 2/6'ya düşüyordu). Üçle
/// sınırlamak müdahaleyi "nadir ve küçük" tutuyor: geri kalan işaretler
/// yok sayılmıyor, sadece normal yaşlarıyla yarışıyorlar.
const _heroMaxBoosted = 3;

/// Manşetin kıpırtıya KAPALI tepe bölgesi.
///
/// Kıpırtı (±%15) bu sıraların dışında kalıyor. Amaç okuyucunun şikâyet ettiği
/// şey: gördüğü haberi tekrar aradığında ilk kartların yerinde durması. Taban
/// skor tohumdan bağımsız olduğu için bu üç sıra ziyaretten ziyarete DEĞİŞMEZ;
/// yalnızca haberler yaşlandıkça ya da yeni haber girdikçe değişir.
///
/// Kuyruk (4-10) eskisi gibi karışmaya devam ediyor: rotasyonun asıl işlevi
/// olan "her ziyarette farklı haberler görme" orada korunuyor.
const _heroStableTop = 3;

/// Okunmuş haberin skoruna uygulanan çarpan.
///
/// Önceden 0.1'di ve haberi manşetten tamamen siliyordu; okuduğu bir habere
/// geri dönmek isteyen okuyucunun ana sayfada onu bulmasının hiçbir yolu
/// kalmıyordu. 0.35 aynı işi daha yumuşak yapıyor: okunan haber belirgin
/// biçimde geriye düşüyor ama listeden yok olmuyor.
///
/// Not: geri dönüşün asıl yolu artık ana sayfadaki "Son Okuduklarınız" şeridi.
/// Bu çarpan yalnızca manşetin kendini tekrar etmesini engelliyor.
const _readPenalty = 0.35;

/// İtkinin haberi kaç saat gençleştirdiği.
double _heroPinRejuvenation(NewsArticle a, DateTime now) {
  final sincePin = now.difference(a.heroPinnedAt ?? a.createdAt).inMinutes / 60;
  // Damga ileri tarihliyse (cihaz saati geride) itki tam kabul edilir.
  if (sincePin <= 0) return 0;
  final order = (a.heroOrder ?? 5).clamp(1, 10);
  final grace = _heroPinGrace * (1.0 - 0.6 * (order - 1) / 9.0);
  return math.max(0.0, sincePin - grace);
}

/// İtkiyi hak eden haberlerin kimlikleri.
///
/// Sıralama "itkisi en diri olan" ölçütüne göre: en son yapılan müdahale ve o
/// müdahale içinde editörün öne koyduğu sıra kazanır. Eski, unutulmuş işaretler
/// zaten listenin sonuna düşüyor.
///
/// [NewsArticle.heroPinnedAt] yoksa `createdAt`e düşülüyor: kolonun eklendiği
/// göçten önce işaretlenmiş satırlar için tek makul çıpa o (göç bu satırları
/// `updated_at`ten geriye doldurur).
Set<String> _heroBoostedIds(List<NewsArticle> articles, DateTime now) {
  final flagged = articles.where((a) => a.isHero == true).toList()
    ..sort((a, b) =>
        _heroPinRejuvenation(a, now).compareTo(_heroPinRejuvenation(b, now)));
  return flagged.take(_heroMaxBoosted).map((a) => a.id).toSet();
}

/// İtki yürürlükteyken `hero_order`ın kendi arasındaki sıralaması.
///
/// İtkinin ilk saatlerinde işaretli haberlerin hepsi "sıfır yaşlı" göründüğü
/// için aralarındaki sırayı yaş ayıramaz. Dar bir çarpan (%35) editörün
/// tercihini kendi seçtikleri arasında geçerli kılar; işaretsiz haberlere göre
/// bir avantaj yaratacak kadar büyük değil.
double _heroPinWeight(NewsArticle a) {
  final order = (a.heroOrder ?? 5).clamp(1, 10);
  return 1.0 - 0.35 * (order - 1) / 9.0;
}

/// Manşet haberleri (Hero Section)
/// Tüm yayınlanmış, görseli olan haberler — zaman-ağırlıklı skor ile sıralı.
/// Türkiye haberleri ağırlıklı, dünyadan 1-2, bilim/rapor 1 adet.
///
/// Sıra bir ziyaret boyunca sabittir (bkz. [heroSeedProvider]): sayfalar
/// arasında gezinip geri dönen okuyucu listeyi yerinde bulur. Ziyaret
/// değiştiğinde tohum yenilenir ve sıra tazelenir.
final heroArticlesProvider = Provider<List<NewsArticle>>((ref) {
  final articlesAsync = ref.watch(latestArticlesProvider);

  // Ziyaret tohumu: sıralamayı ziyaret boyunca sabit tutan tek kaynak.
  final seed = ref.watch(heroSeedProvider);

  // Okuma durumunun ziyaret başındaki anlık görüntüsü.
  // Böylece uygulama içindeyken okunan haberler sıralamayı anında DEĞİŞTİRMEZ;
  // liste okuyucunun gözü önünde yeniden dizilmez.
  final initialReadIds = ref.watch(initialReadArticlesProvider).valueOrNull ?? {};

  return articlesAsync.when(
    data: (articles) {
      // Sadece published + görseli olan haberler
      final withImages = articles.where((a) =>
          _yayindaVeTam(a) &&
          a.imageUrl != null &&
          a.imageUrl!.isNotEmpty).toList();

      if (withImages.isEmpty) return [];

      // Skorlar tek seferde hesaplanıyor. Önceden karşılaştırıcının içindeydi:
      // her kıyasta `DateTime.now()` okunuyordu ve saat sınırını geçen bir
      // sıralamada aynı çiftin iki farklı yanıt vermesi mümkündü.
      final now = DateTime.now();
      final boostedIds = _heroBoostedIds(withImages, now);

      // İtkinin tavanı: havuzdaki EN TAZE haberin yaşı. Editörün müdahalesi
      // eski bir haberi "bugünün haberi" saydırabilir, bugünün haberinden daha
      // taze saydıramaz.
      //
      // Tavan olmadan işaretli haber taze havuzun ÜSTÜNE çıkıyordu ve puan
      // farkı kıpırtının (±%15) kapatamayacağı kadar açılıyordu: ölçümde dört
      // ziyaretin dördünde de lider kart aynı haberdi. Yani manşetin ilk sırası
      // yeniden kilitleniyordu — düzeltmeye çalıştığımız sorunun ta kendisi.
      // Hizaya çekilen haber taze partiyle aynı kümede yarışıyor: manşete
      // giriyor ama sırası ziyaretten ziyarete değişiyor.
      final youngest = withImages
          .map((a) => now.difference(a.createdAt).inMinutes / 60)
          .reduce(math.min);

      // ── 1. geçiş: kıpırtısız taban skorlar ────────────────────────────
      // Taban skor TOHUMDAN BAĞIMSIZ. Bu, aşağıdaki sabit tepe bölgesinin
      // ziyaretten ziyarete değişmemesini sağlayan şey.
      final base = <String, double>{};
      for (final a in withImages) {
        // YÖNETİCİ İSTİSNASI: Sabit (Hard) Pin
        // Eğer yönetici is_hero=true ve hero_order<=0 yaparsa, kural tanımaz;
        // sonsuz puan alıp daima en tepede kalır (okunma cezası bile işlemez).
        // Böylece ranked ve _heroStableTop mantığı korunur.
        if (a.isHero == true && a.heroOrder != null && a.heroOrder! <= 0) {
          base[a.id] = double.infinity;
          continue;
        }

        final ageHours = now.difference(a.createdAt).inMinutes / 60;

        // İtki haberi kendi gerçek yaşından DAHA YAŞLI gösteremez: `min` şart.
        final effectiveAge = boostedIds.contains(a.id)
            ? math.min(
                ageHours, math.max(youngest, _heroPinRejuvenation(a, now)))
            : ageHours;

        double s = (a.heroScore ?? 5) / math.pow(effectiveAge + 1, 0.8);
        if (boostedIds.contains(a.id)) s *= _heroPinWeight(a);

        // Okuma cezası itkiden SONRA geliyor: editörün öne aldığı haber
        // okunduysa kendi işaretsiz hâlinin de altına düşer. Kullanıcının
        // davranışı editörün kararını geçersiz kılar.
        if (initialReadIds.contains(a.id)) s *= _readPenalty;

        base[a.id] = s;
      }

      // ── 2. geçiş: kıpırtı YALNIZCA kuyruğa ────────────────────────────
      final ranked = withImages.toList()
        ..sort((a, b) => (base[b.id] ?? 0).compareTo(base[a.id] ?? 0));

      final stableCount = math.min(_heroStableTop, ranked.length);
      final stableIds = ranked.take(stableCount).map((a) => a.id).toSet();

      // Kuyruğun tavanı: sabit bölgenin en düşük skorunun hemen altı. Kıpırtı
      // en fazla 1.15x çarpabildiği için bu tavan olmadan 4. sıradaki haber
      // 3.'yü geçebilir ve "tepe sabit" sözü tutulmazdı.
      final ceiling = stableCount > 0
          ? (base[ranked[stableCount - 1].id] ?? 0) * 0.999
          : double.infinity;

      final scores = <String, double>{};
      for (final a in withImages) {
        final s = base[a.id] ?? 0;
        final ageHours = now.difference(a.createdAt).inMinutes / 60;

        // Sabit bölge, okunmuşlar ve bir haftadan eskiler kıpırdamıyor.
        if (stableIds.contains(a.id) ||
            initialReadIds.contains(a.id) ||
            ageHours >= 24 * 7) {
          scores[a.id] = s;
          continue;
        }

        // Kıpırtı çarpımsal ve dar (±%15). Önceki hâli 0-4.0 arası TOPLAMSAL
        // bir bonustu; ölçülen taban skorlar 0.13-2.43 aralığında olduğu için
        // rastgelelik hem editör puanını hem tazeliği eziyordu — bir haftalık
        // haber üç saatlik haberi düzenli olarak geçebiliyordu. Çarpımsal
        // biçim sıralamayı yalnızca yakın rakipler arasında karıştırır.
        final r = math.Random(seed ^ a.id.hashCode);
        scores[a.id] = math.min(s * (0.85 + 0.30 * r.nextDouble()), ceiling);
      }

      double scoreOf(NewsArticle a) => scores[a.id] ?? 0;

      // Sabitlenmiş haberleri kendi istedikleri pozisyonlarda (0, 1, 2) tutmak için
      final pinnedMap = <int, NewsArticle>{};
      for (final a in withImages) {
        if (a.isHero == true && a.heroOrder != null && a.heroOrder! <= 0) {
          int targetIndex = -(a.heroOrder!);
          pinnedMap[targetIndex] = a;
        }
      }

      const int heroLimit = 10;
      final used = <String>{};
      
      for (final a in pinnedMap.values) {
        used.add(a.id);
      }

      // Kotalar manşetin BİLEŞİMİNİ belirliyor: en az bir bilim, en çok iki
      // dünya haberi gibi. Sıraya karışmıyorlar — liste en sonda skora göre
      // diziliyor. Sabitlenmiş haberler bu kotanın (dynamicList) dışında kalır.
      final remaining = withImages.where((a) => !used.contains(a.id)).toList()
        ..sort((a, b) => scoreOf(b).compareTo(scoreOf(a)));

      final turkeyBucket = <NewsArticle>[];
      final worldBucket = <NewsArticle>[];
      final scienceBucket = <NewsArticle>[];
      final generalBucket = <NewsArticle>[];

      for (final a in remaining) {
        final isScience = _articleIsScience(a);
        final isTurkey = _articleIsTurkey(a);
        final isWorld = _articleIsWorld(a);

        if (isScience) {
          scienceBucket.add(a);
        } else if (isWorld && !isTurkey) {
          worldBucket.add(a);
        } else if (isTurkey) {
          turkeyBucket.add(a);
        } else {
          generalBucket.add(a);
        }
      }

      final dynamicList = <NewsArticle>[];
      void fill(List<NewsArticle> bucket, int quota) {
        for (final a in bucket) {
          if (dynamicList.length >= heroLimit || quota <= 0) return;
          if (!used.add(a.id)) continue;
          dynamicList.add(a);
          quota--;
        }
      }

      fill(scienceBucket, 1);
      fill(worldBucket, 2);
      fill(turkeyBucket, 6);
      fill(generalBucket, heroLimit);
      // Kotalar dolmadıysa (örneğin hiç Türkiye haberi yoksa) kalanlar skor
      // sırasıyla tamamlar.
      fill(remaining, heroLimit);

      // Seçim bittikten sonra sıralama yeniden skora bırakılıyor.
      dynamicList.sort((a, b) => scoreOf(b).compareTo(scoreOf(a)));

      // Son olarak listeyi oluştur: Sabit olanlar tam istenen yere (0, 1, 2)
      // Kalan boşluklara da `dynamicList` elemanları skor sırasıyla.
      final List<NewsArticle> hero = [];
      int dynamicIndex = 0;
      for (int i = 0; i < heroLimit; i++) {
        if (pinnedMap.containsKey(i)) {
          hero.add(pinnedMap[i]!);
        } else if (dynamicIndex < dynamicList.length) {
          hero.add(dynamicList[dynamicIndex]);
          dynamicIndex++;
        }
      }

      return hero;
    },
    loading: () => [],
    error: (e, s) => [],
  );
});

// ─── ÖNE ÇIKARMA BÜTÇESİ ─────────────────────────────────────────────────────
//
// Eskiden her bölüm sağlayıcısı ([turkeyNewsProvider], [worldNewsProvider],
// [scienceAndReportsProvider], [categoryArticlesProvider], [icymiArticlesProvider])
// [latestArticlesProvider]'ı BAĞIMSIZ süzüyordu. Çok okunan bir haber hem
// hero'da hem Türkiye'de hem Hayvancılık'ta büyük kart oluyordu — vitrin
// içeriğin azlığını ve otomatik toplandığını gösteriyordu.
//
// [homeAllocationProvider] dağıtımı tek yerde ve SIRALI yapar: hero'nun
// aldıkları baştan düşülür, sonra her bölüm kendinden öncekilerin almadığından
// seçer. Kapsam dışı (bilerek): "Kısa Kısa" (ayrı havuz — isBrief), "Son
// Okuduklarınız" (okuyucunun kendi geçmişi), emtia/dosya/video şeritleri,
// YYT dosyası.
//
// NOT: Tam listeler ([turkeyNewsProvider] vb.) DEĞİŞMEDEN duruyor — kategori
// "Daha fazla" tam sayfaları onları kullanıyor; yalnızca ANASAYFA ÖNİZLEMESİ
// tekilleştirilmiş listeyi gösteriyor.

/// Sektörel bölümlerin konuları. Dağıtım bunları da tüketir ki bir haber hem
/// "Hayvancılık" hem "Dünya"da öne çıkmasın.
const _sektorelKonular = <String>['Hayvancılık', 'Bitkisel Üretim', 'Ekonomi'];

// ─── SÜRELİ ÖZEL BÖLÜM: COP31 ─────────────────────────────────────────────
//
// COP31 iklim zirvesi 9-20 Kasım 2026, Antalya. Bölüm "Türkiye'den
// Haberler"in altında duruyor ve 25 Kasım'da kalkıyor.
//
// BÖLÜMÜN ÖMRÜ BURADA, VERİDE DEĞİL. İşaretli haberlerin `topic`/`region`
// değerleri hiç değişmiyor; `ozel_bolum` yalnızca ÜSTE binen bir işaret.
// [kOzelBolumBitis] geçtiğinde bu dosyadaki kurallar susuyor ve haberler
// kendi konu/bölge bölümlerine kendiliğinden akıyor. 25 Kasım'da betik
// çalıştırmak, sütunu temizlemek ya da dağıtım yapmak GEREKMİYOR —
// "haberler ilgili kategorilerine taşınacak" şartı hiçbir şeyi taşımamakla
// sağlanıyor.
const kOzelBolum = 'cop31';

/// Bölümün anasayfadan kalktığı gün (bu tarihten İTİBAREN görünmüyor).
final kOzelBolumBitis = DateTime(2026, 11, 25);

/// Zirvenin kendi takvimi — başlıktaki durum satırı için. Haberlerin bölüme
/// girmesini SINIRLAMIYOR: zirve hazırlık haberleri de bölümde duruyor.
final kZirveBaslangic = DateTime(2026, 11, 9);
final kZirveBitis = DateTime(2026, 11, 21);

/// Şimdiki zaman, geçersiz kılınabilir hâlde.
///
/// Bölümün 25 Kasım'da kendiliğinden kalkması bu özelliğin EN RİSKLİ yanı:
/// o gün kimse bakmıyor olacak ve yanlışsa bölüm asılı kalır ya da erken
/// düşer. Saati sabit `DateTime.now()` olarak bırakmak o davranışı test
/// edilemez yapıyordu; buradan geçince test 25 Kasım'a gidip ölçebiliyor.
final simdiProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Bölüm şu an anasayfada mı. [simdi] yalnızca testler için.
bool ozelBolumAktif([DateTime? simdi]) =>
    (simdi ?? DateTime.now()).isBefore(kOzelBolumBitis);

/// Haber, AKTİF özel bölüme ait mi.
///
/// Bölümün ömrü dolduktan sonra `false` dönüyor; işaret veritabanında kalsa
/// bile haber artık sıradan bir Türkiye/Dünya haberi gibi davranıyor.
bool ozelBolumeAit(NewsArticle a, [DateTime? simdi]) =>
    a.ozelBolum == kOzelBolum && ozelBolumAktif(simdi);

class HomeAllocation {
  const HomeAllocation({
    this.turkey = const [],
    this.science = const [],
    this.world = const [],
    this.byTopic = const {},
    this.icymi = const [],
  });

  final List<NewsArticle> turkey;
  final List<NewsArticle> science;
  final List<NewsArticle> world;

  /// Anahtar: [_sektorelKonular] öğesi. Değer: o konuya düşen tekil haberler.
  final Map<String, List<NewsArticle>> byTopic;
  final List<NewsArticle> icymi;

  static const empty = HomeAllocation();
}

/// Anasayfa bölümlerine haberlerin BİR KEZ dağıtıldığı yer. Bkz. yukarıdaki not.
///
/// Her `claim` bir ÜST SINIRLA çalışıyor: bölüm önizlemede ~6 kart gösteriyor,
/// dağıtıcının de o kadar + bir tampon ayırması yeterli. Sınır olmasaydı
/// "Türkiye" tüm Türkiye haberlerini alıp sektörel bölümleri boşaltırdı.
/// Kalan haberler bir sonraki bölüme, en sonda ICYMI'ye akıyor.
final homeAllocationProvider = Provider<HomeAllocation>((ref) {
  final all = ref.watch(latestArticlesProvider).valueOrNull;
  if (all == null) return HomeAllocation.empty;

  // Hero'nun aldıkları peşinen "harcanmış" sayılır.
  final spent = <String>{
    for (final a in ref.watch(heroArticlesProvider)) a.id,
  };

  // [latestArticlesProvider] listesi zaten yeniden → eskiye sıralı; claim
  // bu sırayı koruyor (eski bölüm sağlayıcılarıyla aynı davranış).
  // COP31 haberleri HAVUZDAN çıkarılıyor; bölüm bölüm elenmiyorlar. Tek satır
  // Türkiye, Dünya, Bilim, Sektörel ve ICYMI'yi birden kapsıyor — "COP31
  // haricinde başka yere gitmesin" şartı burada karşılanıyor.
  //
  // Manşet ETKİLENMİYOR: hero kendi havuzunu doğrudan
  // [latestArticlesProvider]'dan kuruyor. Yönetici bir COP31 haberini
  // `is_hero` + `hero_order <= 0` ile manşetin tepesine sabitleyebiliyor.
  final ozelBolumSaati = ref.watch(simdiProvider)();
  final pool = all
      .where(_yayindaVeTam)
      .where((a) => !ozelBolumeAit(a, ozelBolumSaati))
      .toList();

  List<NewsArticle> claim(bool Function(NewsArticle) test,
      {required int cap, List<NewsArticle> onceden = const []}) {
    // [onceden]: tazelik payında bu bölüme ayrılmış kartlar. Zaten `spent`
    // içinde oldukları için döngü onları ikinci kez eklemiyor.
    final out = <NewsArticle>[...onceden];
    for (final a in pool) {
      if (out.length >= cap) break;
      if (spent.contains(a.id) || !test(a)) continue;
      spent.add(a.id);
      out.add(a);
    }
    return out;
  }

  // Karşılaştırma TÜRKÇE küçültmeyle. Dart'ın `toLowerCase()`i
  // 'HAYVANCILIK' → 'hayvancilik' üretiyor (I → i, oysa Türkçede ı) ve
  // konu büyük harfle kaydedilmiş tek bir satır sektörel bölümden sessizce
  // düşüyordu. İki taraf da aynı yanlışı yaptığı için bugün tutarlı;
  // yarın bir taraf düzelirse eşleşme kopardı.
  bool topicIs(NewsArticle a, String t) =>
      kucukHarf(a.topic?.trim() ?? '', false) == kucukHarf(t, false);

  // Öncelik sırası (sayfadaki görünme sırası DEĞİL):
  //  1. Bilim/rapor — en küçük ve en ayırt edici kova, ilk seçimi hak ediyor.
  //  2-3. Bölge bölümleri — geniş; Türkiye bayrak bölüm olduğu için daha
  //       yüksek tavan.
  //  4. Sektörel — bölgeden artan konulu haberler.
  //  5. ICYMI — "ana akışa girmemiş, kaçırmış olabileceğiniz", tanımı gereği
  //     artığı alır.
  // ── TAZELİK PAYI ────────────────────────────────────────────────────────
  //
  // SORUN (19 Kasım 2026'da ölçüldü). Öncelik sırası tek yönlü bir kuyruktu:
  // manşet 10, Bilim 8, Türkiye 12, Dünya 10 — yani sektör sekmeleri sıraya
  // ancak 40 haber harcandıktan sonra geliyordu. Günlük arz 15,3 haber
  // olduğu için bu, sektör sekmelerinin KALICI olarak 2,6 gün geride
  // kalması demekti. Ölçülen ilk kart yaşları: Hayvancılık 3,6 gün,
  // Bitkisel Üretim 3,0 gün, Ekonomi 3,1 gün.
  //
  // Daha kötüsü aynı sekmenin arkasında iki farklı liste vardı: önizleme
  // dağıtımdan ARTANI, "Tümünü gör" ise hiç eksiltilmemiş tam listeyi
  // gösteriyordu. Ekonomi sekmesi 3,1 günlük bir haberle açılıyor, dokununca
  // ilk kart bugünün haberi oluyordu. Okur için bu, anasayfanın bayat
  // olduğunu söyleyen bir kanıt.
  //
  // ÇÖZÜM. Kuyruk başlamadan önce her bölüm kendi EN TAZE iki haberini
  // ayırıyor. Tur tur gidiliyor ve DAR kovalar önce geçiyor: sektör konuları
  // (günde 1,5-5,2 haber), sonra Bilim (2,5), Dünya (2,9), en sonda Türkiye
  // (12,1). Türkiye en bol kova olduğu için verdiği iki kartı hissetmiyor;
  // sektör sekmeleri ise o iki kart sayesinde en tazesiyle açılıyor.
  //
  // "Bir haber en fazla bir bölümde" vaadi BOZULMUYOR: ayrılan her haber
  // `spent`e giriyor, aşağıdaki `claim` çağrıları onu bir daha görmüyor.
  //
  // Tazelik payı manşeti AŞMIYOR — manşet havuzdan önce seçiyor. Yani
  // bölümlerin tavanı manşetin bıraktığı en taze haber; ölçümde bu ~1 gün.
  // Amaç da bu: 3,6 günden 1 güne inmek, manşeti boşaltmak değil.
  const tazelikPayi = 2;
  final paylar = <String, bool Function(NewsArticle)>{
    for (final t in _sektorelKonular) t: (a) => topicIs(a, t),
    'bilim': _articleIsScience,
    'dünya': _articleIsWorld,
    'türkiye': _articleIsTurkey,
  };
  final ayrilan = <String, List<NewsArticle>>{
    for (final k in paylar.keys) k: <NewsArticle>[],
  };
  for (var tur = 0; tur < tazelikPayi; tur++) {
    for (final pay in paylar.entries) {
      for (final a in pool) {
        if (spent.contains(a.id) || !pay.value(a)) continue;
        spent.add(a.id);
        ayrilan[pay.key]!.add(a);
        break; // bu turda bu bölüme bir haber yeter
      }
    }
  }

  final science =
      claim(_articleIsScience, cap: 8, onceden: ayrilan['bilim']!);
  final turkey =
      claim(_articleIsTurkey, cap: 12, onceden: ayrilan['türkiye']!);
  // "Türkiye'den haberler"in 2. HABERİ elle seçilebiliyor (articles.turkiye_pin).
  // Birinci sıra en taze habere ait kalıyor; yöneticinin öne çıkarmak
  // istediği haber onun hemen ardına giriyor. İşaretli haber bu listeye
  // girmemişse (havuzun dışında kalacak kadar eskiyse) hiçbir şey yapılmıyor —
  // listeye zorla sokmak, bölümün tazelik düzenini bozardı.
  _turkiyeSabitiniYerlestir(turkey);
  final world = claim(_articleIsWorld, cap: 10, onceden: ayrilan['dünya']!);
  final byTopic = <String, List<NewsArticle>>{
    for (final t in _sektorelKonular)
      t: claim((a) => topicIs(a, t), cap: 10, onceden: ayrilan[t]!),
  };

  final now = DateTime.now();
  final readIds = ref.watch(readArticlesProvider);
  final icymi = pool.where((a) {
    if (spent.contains(a.id)) return false;
    if (a.imageUrl == null || a.imageUrl!.isEmpty) return false;
    if (readIds.contains(a.id)) return false;
    final ageHours = now.difference(a.createdAt).inHours;
    return ageHours > 12 && ageHours < (7 * 24);
  }).toList()
    ..sort((a, b) => (b.heroScore ?? 0).compareTo(a.heroScore ?? 0));

  return HomeAllocation(
    turkey: turkey,
    science: science,
    world: world,
    byTopic: byTopic,
    icymi: icymi.take(6).toList(),
  );
});

/// ICYMI (In Case You Missed It) / Gözden Kaçanlar — anasayfa önizlemesi.
/// Dağıtımdan gelir (bkz. [homeAllocationProvider]); "Daha fazla" ekranı yok.
final icymiArticlesProvider = Provider<List<NewsArticle>>(
  (ref) => ref.watch(homeAllocationProvider).icymi,
);

/// COP31 bölümünün ham akışı — ortak listeyi SÜZMEYEN kendi sorgusu.
///
/// Ortak liste en yeni 500 haber; bölüme tarih sınırı konulmadığı için
/// Eylül'deki zirve hazırlık haberleri de giriyor ve onlar o pencerenin
/// dışında kalıyor (köşe yazarı şeridinin §26.2'de çarptığı duvar).
///
/// Süre dolduysa sorgu hiç yapılmıyor: kapalı bir bölüm için ağ isteği
/// harcamanın anlamı yok.
final ozelBolumAkisiProvider = StreamProvider<List<NewsArticle>>((ref) {
  if (!ozelBolumAktif(ref.watch(simdiProvider)())) {
    return Stream.value(const <NewsArticle>[]);
  }
  return ref.watch(homeRepositoryProvider).ozelBolumuIzle(kOzelBolum);
});

/// COP31 bölümünde gösterilecek haberler.
///
/// Manşete giren haber buradan DÜŞÜYOR: yönetici önemli bir COP31 haberini
/// manşetin ilk sıralarına sabitlediğinde aynı kart sayfada iki kez
/// görünmesin diye. Yayın kararı "hero (tercihen)".
final cop31ArticlesProvider = Provider<List<NewsArticle>>((ref) {
  if (!ozelBolumAktif(ref.watch(simdiProvider)())) return const [];
  final liste = ref.watch(ozelBolumAkisiProvider).valueOrNull ?? const [];
  final mansettekiler = <String>{
    for (final a in ref.watch(heroArticlesProvider)) a.id,
  };
  final kalan =
      liste.where((a) => !mansettekiler.contains(a.id)).toList(growable: false);
  return _bakaniOneAl(
      kalan, ref.watch(heroSeedProvider), ref.watch(simdiProvider)());
});

/// Bölümün büyük kartında geçmesi gereken ad.
///
/// Küçük harfle yazılı: karşılaştırma [kucukHarf] ile yapılıyor ve Türkçede
/// `'YUMAKLI'.toLowerCase()` 'yumakli' üretip eşleşmeyi kaçırıyor (§39.5).
const _kBakanAdi = 'yumaklı';

bool _bakanGeciyor(NewsArticle a) => kucukHarf(
      '${a.title} ${a.summary ?? ''} ${a.spot ?? ''}',
      false,
    ).contains(_kBakanAdi);

// ─── COP31 DEĞERLENDİRME RAPORU ────────────────────────────────────────────
//
// Bölüm 25 Kasım'da kendiliğinden kalktı ve anasayfada bir boşluk bıraktı.
// O boşluğa bir değerlendirme sayfası giriyor: zirvenin kararları,
// rakamları ve portalın iki aylık izleği tek sayfada.
//
// AYRI BİR TARİH KAPISI var ve bilerek: bölümün kapısı (`ozelBolumAktif`)
// 25 Kasım'da kapandı, raporunki tam o gün açılıyor. Tek kapı olsaydı ya
// bölüm fazladan açık kalırdı ya rapor hiç açılmazdı.
//
// 30 Kasım → 5 ARALIK (kullanıcı, 25 Kasım 2026).
//
// BU KAPI YALNIZ ANASAYFA KARTINI KAPATIYOR, sayfayı değil. 5 Aralık'ta
// kart akıştan çekiliyor ama rapor üst çubuktaki COP31 düğmesinden
// açılmaya devam ediyor (bkz. category_nav_bar.dart). Kapı sayfayı da
// kapatsaydı düğme boşluğa tıklardı.
final kRaporBitis = DateTime(2026, 12, 5);

/// Rapor kartı şu an ANASAYFADA mı. Sayfanın kendisi bundan bağımsız
/// olarak erişilebilir kalıyor. [simdi] yalnızca testler için.
bool raporAktif([DateTime? simdi]) =>
    (simdi ?? DateTime.now()).isBefore(kRaporBitis);

/// Raporun haber kaynağı — TARİH KAPISI YOK.
///
/// [ozelBolumAkisiProvider] bölüm kapandığı için artık boş dönüyor; rapor
/// ise tam da kapandıktan SONRA o arşivi gösteriyor. Aynı sağlayıcıyı
/// kullansaydı sayfa boş açılırdı — raporun varlık sebebi o arşiv.
///
/// Sınır 200: işaretli haber 56, ama sayfa kalıcı ve sonradan işaretlenen
/// haber olursa listeden düşmesin.
///
/// 6 ARALIK 2026 DÜZELTMESİ: burada `raporAktif` kapısı vardı ve 5 Aralık'ta
/// kapanınca SAYFA BOŞALDI — başlıklar çiziliyor, altlarındaki her satır
/// `bul(haberId) != null` koşuluna takılıp düşüyordu. Kapı yalnız anasayfa
/// kartına ait ve o kart kendi kapısını zaten taşıyor
/// (`cop31_rapor_seridi.dart`). BURAYA KAPI KONULMAZ: üst çubuktaki COP31
/// düğmesinin tarih sınırı yok, sayfa her zaman açılabilir olmalı.
final cop31RaporAkisiProvider = StreamProvider<List<NewsArticle>>((ref) {
  return ref
      .watch(homeRepositoryProvider)
      .ozelBolumuIzle(kOzelBolum, limit: 200);
});

/// Raporun "portalın izleği" bloğundaki sayılar.
///
/// Zirvenin kendi istatistikleri DEĞİL — onlar haberlere dayanıyor ve
/// `cop31_rapor_verisi.dart` içinde duruyor. Buradakiler bizim yayın
/// kaydımızdan hesaplanıyor, yani her an doğrulanabilir. İkisinin
/// karıştırılmaması sayfanın en önemli kuralı.
final cop31RaporSayilariProvider = Provider<Map<String, Object>>((ref) {
  final l = ref.watch(cop31RaporAkisiProvider).valueOrNull ?? const [];
  if (l.isEmpty) return const {};
  final konu = <String, int>{};
  for (final a in l) {
    final k = (a.topic ?? '—').trim();
    konu[k] = (konu[k] ?? 0) + 1;
  }
  // KELİME SAYISI YOK — ve bilerek.
  //
  // Önizlemede "0 kelime" yazıyordu: liste sorgusu (`_listeSutunlari`)
  // başarım için `content` sütununu çekmiyor, dolayısıyla gövde burada
  // her zaman boş. Sayıyı kurtarmak için 56 haberin tam HTML'ini listeye
  // eklemek, bir süs rakamı uğruna anasayfa sorgusunu şişirmek olurdu.
  // Hesaplanamayan sayı gösterilmiyor; kalanların hepsi elimizdeki
  // veriden doğrulanabiliyor.
  final t = l.map((a) => DateTime(a.createdAt.year, a.createdAt.month,
      a.createdAt.day)).toList()
    ..sort();
  return {
    'haber': l.length,
    'ilk': t.first,
    'son': t.last,
    'konu': konu,
  };
});

/// Bölümün BÜYÜK kartı her zaman Bakan Yumaklı'nın geçtiği bir haber olur.
///
/// Yayın kararı (12 Kasım 2026): zirvenin Türkiye'deki yüzü bakan; bölümün
/// açılış kartı da onu göstermeli. Sıradaki haberler bundan etkilenmiyor,
/// yalnızca ilk sıra garanti altına alınıyor.
///
/// Kart DÖNÜYOR ama rastgele değil: en taze beş aday arasından ziyaret
/// tohumuyla seçiliyor. Böylece bölüm ziyaretten ziyarete değişiyor, ziyaret
/// boyunca yerinde duruyor (manşetin [heroSeedProvider] kuralının aynısı) ve
/// aylık eski bir haber taze olanın önüne geçemiyor.
///
/// Aday yoksa liste OLDUĞU GİBİ kalıyor: bölümü boş bırakmaktansa en taze
/// haberle açmak yeğ.
/// Büyük karta aday olabilmek için bir Yumaklı haberinin en çok kaç saatlik
/// olabileceği.
///
/// 19 Kasım 2026'da ölçüldü: bölümde 18 Yumaklı haberi vardı, dönüşüme giren
/// en taze beşinin yaşı 2,0-7,0 gün, oysa bölümün en taze haberi 1,0 günlük.
/// Yani "en taze beş aday" kuralı yalnızca ADAYLAR arasında tazeydi; bölümün
/// kendi tazeliğine karşı bir tavanı yoktu ve büyük kart bir haftalık bir
/// haber olabiliyordu.
///
/// 48 saat, bakan garantisini koruyacak kadar geniş (zirve boyunca bakanın
/// geçtiği haber neredeyse her gün var), bayatlığı engelleyecek kadar dar.
const _kBakanTazelikSaati = 48.0;

List<NewsArticle> _bakaniOneAl(
    List<NewsArticle> liste, int tohum, DateTime simdi) {
  if (liste.length < 2) return liste;
  final adaylar = liste
      .where(_bakanGeciyor)
      .where((a) =>
          simdi.difference(a.createdAt).inMinutes / 60 <= _kBakanTazelikSaati)
      .toList(growable: false);
  // Pencerede bakan haberi yoksa bölüm en taze haberiyle açılıyor: bayat bir
  // bakan kartı, bakansız taze bir karttan kötü.
  if (adaylar.isEmpty) return liste;
  final secilen = adaylar[tohum.abs() % math.min(adaylar.length, 5)];
  return [secilen, ...liste.where((a) => a.id != secilen.id)];
}

/// Türkiye'den Haberler
/// Sadece region (bölge) alanının Türkiye olup olmadığına bakar.
final turkeyNewsProvider = Provider<List<NewsArticle>>((ref) {
  final articlesAsync = ref.watch(latestArticlesProvider);
  return articlesAsync.when(
    data: (articles) {
      return articles.where((a) {
        if (!_yayindaVeTam(a)) return false;
        return _articleIsTurkey(a);
      }).toList();
    },
    loading: () => [],
    error: (e, s) => [],
  );
});

/// Seçtiğimiz Makaleler (Özel Kürasyon - MNT)
final curatedArticlesProvider = Provider<List<NewsArticle>>((ref) {
  final articlesAsync = ref.watch(latestArticlesProvider);
  return articlesAsync.when(
    data: (articles) {
      return articles.where((a) {
        if (!_yayindaVeTam(a)) return false;
        return a.sourceName?.toLowerCase() == 'medical news today';
      }).toList();
    },
    loading: () => [],
    error: (e, s) => [],
  );
});

/// Dünyadan Haberler (Türkiye dışı)
/// Sadece region (bölge) alanının Dünya olup olmadığına bakar.
final worldNewsProvider = Provider<List<NewsArticle>>((ref) {
  final articlesAsync = ref.watch(latestArticlesProvider);
  return articlesAsync.when(
    data: (articles) {
      return articles.where((a) {
        if (!_yayindaVeTam(a)) return false;
        return _articleIsWorld(a);
      }).toList();
    },
    loading: () => [],
    error: (e, s) => [],
  );
});

/// Özel Dosya: Tarım & Bilim (Raporlar, Analizler, Bilim Haberleri)
final scienceAndReportsProvider = Provider<List<NewsArticle>>((ref) {
  final articlesAsync = ref.watch(latestArticlesProvider);
  return articlesAsync.when(
    data: (articles) {
      return articles.where((a) {
        if (!_yayindaVeTam(a)) return false;
        return _articleIsScience(a);
      }).toList();
    },
    loading: () => [],
    error: (e, s) => [],
  );
});

/// Sektörel / Kategori Bazlı Haberler
/// topic alanı (pipeline'dan gelen taxonomy) önce kontrol edilir.
/// topic boşsa başlık + özet üzerinden kesin anahtar kelime eşleşmesi yapılır.
/// Her haber yalnızca ilk eşleşen kategoriye girer — çakışma olmaz.
final categoryArticlesProvider = Provider.family<List<NewsArticle>, String>((ref, topic) {
  final articlesAsync = ref.watch(latestArticlesProvider);
  return articlesAsync.when(
    data: (articles) {
      final searchTopic = topic.toLowerCase().trim();

      return articles.where((a) {
        if (!_yayindaVeTam(a)) return false;
        final articleTopic = a.topic?.toLowerCase().trim() ?? '';
        return articleTopic == searchTopic;
      }).toList();
    },
    loading: () => [],
    error: (e, s) => [],
  );
});

class LocationData {
  final String name;
  final double latitude;
  final double longitude;

  const LocationData({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
}

class ActiveLocationNotifier extends Notifier<LocationData> {
  /// ══ KONUM AÇILIŞTA SORULMUYOR ═══════════════════════════════════════
  /// Burada `build()` içinden otomatik bir konum tespiti çalışıyordu ve o
  /// tespit `Geolocator.requestPermission()` çağırıyordu. Tarayıcıda bunun
  /// karşılığı şu: site her açıldığında konum izni kutusu çıkıyordu —
  /// okur haber okumaya gelmişken, istemediği bir şey için.
  ///
  /// İzin artık yalnız okur AÇIKÇA isteyince soruluyor: hava durumu
  /// ekranındaki "GPS Kullan (Tarlamın Konumu)" düğmesi. O akış konumu
  /// alıp bu sağlayıcıyı `update()` ile güncelliyor, yani kaybedilen bir
  /// yetenek yok — kaybedilen tek şey davetsiz soru.
  ///
  /// Varsayılan konum aşağıda duruyor ve okur düğmeye basana kadar o
  /// kalıyor.
  @override
  LocationData build() {
    return const LocationData(
      name: 'Polatlı, Ankara',
      latitude: 39.58,
      longitude: 32.14,
    );
  }

  void update(LocationData value) {
    state = value;
  }

}

/// State provider for tracking active weather location. Defaults to Polatlı, Ankara.
final activeLocationProvider = NotifierProvider<ActiveLocationNotifier, LocationData>(
  ActiveLocationNotifier.new,
);

/// Future provider for fetching agricultural weather info, reacting to locale & location changes.
final weatherProvider = FutureProvider<WeatherInfo>((ref) {
  final repository = ref.watch(homeRepositoryProvider);
  final locale = ref.watch(localeProvider);
  final location = ref.watch(activeLocationProvider);
  return repository.fetchAgricultureWeather(
    locale.languageCode,
    latitude: location.latitude,
    longitude: location.longitude,
    cityName: location.name,
  );
});

/// Future provider for fetching market commodity prices, reacting to locale changes.
final marketProvider = FutureProvider<MarketResult>((ref) {
  final repository = ref.watch(homeRepositoryProvider);
  final locale = ref.watch(localeProvider);
  return repository.fetchMarketPrices(locale.languageCode);
});

/// Future provider for fetching pending AI suggestions.
/// Future provider for searching articles by query
final searchArticlesProvider = FutureProvider.family<List<NewsArticle>, String>((ref, query) {
  if (query.isEmpty) return Future.value([]);
  final repository = ref.watch(homeRepositoryProvider);
  return repository.searchArticles(query);
});

/// Stream provider for top trending articles
final trendingArticlesProvider = StreamProvider<List<NewsArticle>>((ref) {
  final repository = ref.watch(homeRepositoryProvider);
  return repository.watchTrendingArticles();
});

/// Stream provider for top 50 read articles (Live data for admin dashboard)
/// Bir yazarın TÜM yazıları — ortak listeden süzerek DEĞİL, kendi sorgusuyla.
///
/// Kural (§26.2): "bir varlığın TÜM kayıtları" isteyen hiçbir ekran, tarihe
/// göre sınırlanmış ortak listeyi süzerek çalışmaz.
final columnistArticlesProvider =
    FutureProvider.family<List<NewsArticle>, String>((ref, sourceName) async {
  final repository = ref.watch(homeRepositoryProvider);
  return repository.fetchArticlesBySourceName(sourceName);
});

// ── PANEL ALTYAPISI ────────────────────────────────────────────────────────

/// Panelin bütün sayaçları (madde 8, 17, 22). Veritabanında hesaplanıyor.
final panelSayaclariProvider = FutureProvider<Map<String, dynamic>>((ref) {
  return ref.watch(homeRepositoryProvider).panelSayaclari();
});

/// Mac'teki dinleyici açık mı — "Haber çek" düğmesi buna bakıyor.
final dinleyiciAcikProvider = FutureProvider<bool>((ref) {
  return ref.watch(homeRepositoryProvider).dinleyiciAcikMi();
});

/// Son hat koşuları.
final hatIsleriProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(homeRepositoryProvider).hatIsleri();
});

/// Bir koşunun canlı günlüğü.
final hatGunluguProvider =
    StreamProvider.family<List<String>, String>((ref, jobId) {
  return ref.watch(homeRepositoryProvider).hatGunlugu(jobId);
});

/// Programlanmış haberler (madde 20).
final zamanlanmisHaberlerProvider = FutureProvider<List<NewsArticle>>((ref) {
  return ref.watch(homeRepositoryProvider).zamanlanmisHaberler();
});

/// Panel araması. Sorgu boşsa istek atılmıyor.
final panelAramaProvider =
    FutureProvider.family<List<NewsArticle>, String>((ref, sorgu) {
  if (sorgu.trim().length < 2) return Future.value(const []);
  return ref.watch(homeRepositoryProvider).panelAramasi(sorgu);
});

final adminTopReadArticlesProvider = StreamProvider<List<NewsArticle>>((ref) {
  final repository = ref.watch(homeRepositoryProvider);
  return repository.watchTopReadArticles(50);
});

/// Stream provider for YYT (Yüksek Yoğunluklu Tatlandırıcılar) category articles
final yytArticlesProvider = StreamProvider<List<NewsArticle>>((ref) {
  final repository = ref.watch(homeRepositoryProvider);
  return repository.watchYYTArticles();
});

/// Köşe yazarlarının son yazıları — ada göre, KENDİ sorgusuyla.
///
/// Ortak listeyi süzmek yetmiyor: o liste en yeni 500 haber ve seyrek yazan
/// yazarın yazısı pencerenin dışında kalıyor (§26.2). Şerit bu sağlayıcıyı
/// ortak listeye TERCİH ediyor; sağlayıcı daha gelmediyse ortak listeden
/// bulunan yazı gösteriliyor, yani ilk kare boş kalmıyor.
final yazarSonYazilariProvider =
    FutureProvider<Map<String, NewsArticle>>((ref) async {
  final yazarlar = await ref.watch(columnistsProvider.future);
  final adlar = (yazarlar)
      .map((c) => c.name.trim())
      .where((a) => a.isNotEmpty)
      .toList(growable: false);
  return ref.read(homeRepositoryProvider).fetchYazarSonYazilari(adlar);
});
