import 'package:flutter/material.dart';
import '../../features/il/secili_il.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

import '../analitik/analitik.dart';
import '../analitik/sayfa_gorunumu.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/commodities/presentation/screens/commodity_detail_screen.dart';
// Panel ERTELİ (13 Aralık 2026): okur paneli hiç açmıyor ama 19 dosyalık
// kodu her ziyaretçinin ilk yüküne giriyordu. Artık yalnız panele giren
// editör indiriyor. Panele geçiş yalnız ADRESLE (`/panel`); sayfa nesnesi
// olarak itilmiyor, bu yüzden `_pathOf`ta da yok.
import '../../features/dashboard/presentation/screens/dashboard_screen.dart'
    deferred as panel_ekran;
import '../../features/dossiers/presentation/screens/country_dossier_screen.dart';
import '../../features/dossiers/presentation/screens/dossier_index_screen.dart';
import '../../features/home/data/models/news_article.dart';
import '../../features/home/data/models/weather_info.dart';
import '../../features/home/presentation/screens/about_screen.dart';
import '../../features/home/presentation/screens/all_columnists_screen.dart';
import '../../features/home/presentation/screens/article_detail_screen.dart';
import '../../features/home/presentation/screens/author_article_detail_screen.dart';
import '../../features/home/presentation/screens/category_articles_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/kisa_kisa_screen.dart';
import '../../features/home/presentation/screens/weather_detail_screen.dart';
import '../../features/tarladan_paylasim/kose_kapisi.dart';
import '../../features/tarladan_paylasim/presentation/tarladan_paylasim_ekrani.dart';
import '../../features/home/presentation/screens/weekly_recap_screen.dart';
import '../../features/home/presentation/screens/yyt_dosyasi_screen.dart';
import '../../features/home/presentation/widgets/ai_columnists.dart';
import '../../features/home/providers/home_providers.dart';
import '../utils/iso_week.dart';
import '../../features/legal/data/legal_documents.dart';
import '../../features/legal/presentation/screens/legal_page_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../utils/erteli_sayfa.dart';
import 'gezinti_derinligi.dart';
import '../../features/stories/presentation/screens/hikaye_arsivi_ekrani.dart';
// Ekranlar ERTELİ: sergi ekranı ve tek kare izleyicisi ilk yükte değil,
// sergiye giren okur indiriyor (bkz. sergi_ekranlar.dart).
import '../../features/sergi/presentation/sergi_ekranlar.dart'
    deferred as sergi_ekranlar;
import '../../features/turkuaz_nexus/presentation/screens/tni_ekrani.dart';
// Ekran ERTELİ: bölümün 322 KB'lık veri katmanı ilk yükte değil, bölüme
// giren okur indiriyor (bkz. uzay_ekrani.dart, uzayEkrani).
import '../../features/uzay_tarimi/presentation/screens/uzay_ekrani.dart'
    deferred as uzay_ekran;
// Bölümün ekranları ERTELİ: metinleri, grafikleri ve kaynak kayıtları ilk
// yükte değil, okur bölüme girince iniyor (bkz. yz_ekranlar.dart).
import '../../features/yapay_zeka/presentation/yz_ekranlar.dart'
    deferred as yz_ekranlar;
import '../../features/yapay_zeka/presentation/yz_erteli.dart';
import '../../features/yapay_zeka/presentation/yz_sekme_basligi.dart';
import '../../features/yapay_zeka/presentation/yz_yollar.dart';
import '../../features/yapay_zeka/data/yz_iskelet.g.dart';
import '../../features/yakit/presentation/screens/mazot_ekrani.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  Uygulama yönlendirmesi (Router API)
//
//  Router API kullanıldığında Flutter web motoru "multi-entry" geçmiş moduna
//  geçer: her sayfa geçişi tarayıcı geçmişine GERÇEK bir kayıt ekler.
//  Bunun iki doğrudan sonucu var:
//    1) iOS'ta kenardan sağa kaydırma hareketi bir önceki sayfaya döner,
//       uygulamadan çıkmaz.
//    2) Geri gitmek belge yeniden yüklemesi tetiklemediği için beyaz ekran
//       oluşmaz.
//  (Eski kurulum MaterialApp(home:) + Navigator.push idi; bu, motoru
//  "single-entry" moduna zorlar ve geçmiş yığını hiç büyümez.)
// ═══════════════════════════════════════════════════════════════════════════

String articlePath(String id) => '/haber/$id';
String columnistPath(String slug) => '/yazar/$slug';

/// Kategori — `/kategori/hayvancilik`. Slug ASCII: Türkçe karakterli adres
/// paylaşılınca yüzde kodlamasına dönüşüyor. Ekran slug'dan kendi verisini
/// çekebildiği için bu adresler artık paylaşılabilir.
String categoryPath(String slug) => '/kategori/$slug';

/// Haftalık özet — `/hafta/2026-W33`. Haftalık bildirim de bu adrese iniyor
/// (bkz. `functions/index.js`, `weeklyBriefing`).
String weekPath(IsoWeek week) => '/hafta/${week.slug}';

/// Emtia fiyat detayı — `/emtia/bugday`. Slug veritabanındaki ürün anahtarı.
String commodityPath(String slug) => '/emtia/$slug';

/// Mazot (motorin) pompa fiyatı — `/mazot` ve `/mazot/konya`.
///
/// Slug ÜRETİLMİYOR, tabloda duruyor: Dart'ın `toLowerCase()`u 'I' → 'i'
/// çeviriyor ve 'IĞDIR' bozuluyor (bkz. mazot_illeri.g.dart).
String mazotPath([String? ilSlug]) =>
    ilSlug == null ? '/mazot' : '/mazot/$ilSlug';

/// Ülke dosyası — `/ulke/hollanda`.
///
/// Adres ASCII: dosya yirmi sekiz gün boyunca paylaşılmak üzere duruyor ve
/// `/ülke/` yazan bir adres mesajlaşma uygulamalarında yüzde kodlamasına
/// dönüşüp okunmaz hâle geliyor (aynı gerekçe [legalPath] için de geçerli).
String countryPath(String slug) => '/ulke/$slug';

/// Ülke dosyaları arşivi.
const String dossierIndexPath = '/ulkeler';

/// Turkuaz Bağlantısallık Girişimi sayfası.
///
/// Adres ASCII — ötekilerle aynı gerekçe (yüzde kodlaması).
///
/// NEDEN YALNIZ `/turkuaz` DEĞİL — ÖLÇÜLDÜ. Girişimin görselleri
/// `web/turkuaz/` klasöründe duruyor, derlemede `build/web/turkuaz/` oluyor.
/// Yerel SPA sunucusu `/turkuaz` isteğine o klasörün DİZİN LİSTESİNİ
/// döndürdü ve sayfa hiç açılmadı. Firebase Hosting'de istek statik
/// eşleşme bulamayıp yeniden yazma kuralına düşeceği için orada çalışması
/// muhtemeldi — ama bir adresin açılması sunucunun hangi sırayla baktığına
/// bağlı kalmamalı. Klasörü taşımak yerine ADRES değişti: görsellerin
/// yayımlanmış adresleri (`tarimportali.net/turkuaz/...`) veri katmanında
/// sabit ve paylaşım kartı onları kullanıyor.
const String turkuazPath = '/turkuaz-girisimi';

/// Uzayda Tarım alanı.
const String uzayTarimiPath = '/uzayda-tarim';

/// Künye, iletişim ve yasal metinlerin adresi. Slug'lar ASCII tutulur —
/// Türkçe karakterli adresler kopyalanıp yapıştırıldığında ve mesajlaşma
/// uygulamalarında yüzde kodlamasına dönüşüp okunmaz hâle geliyor.
String legalPath(String slug) => '/$slug';

/// [CategoryArticlesScreen] için adres dışında taşınan argümanlar. Uygulama
/// içi gezinmede hazır liste taşınır (yeniden çekim yok); doğrudan URL'de
/// `extra` olmaz ve ekran `slug`'dan kendi verisini çeker.
class CategoryArgs {
  const CategoryArgs(this.slug, this.title, this.articles);
  final String slug;
  final String? title;
  final List<NewsArticle>? articles;
}

/// Verilen ekran widget'ının router karşılığı. Tanımlı değilse `null`.
({String path, Object? extra})? routeFor(Widget page) {
  if (page is ArticleDetailScreen) {
    return (path: articlePath(page.article.id), extra: page.article);
  }
  if (page is AuthorArticleDetailScreen) {
    return (path: columnistPath(page.columnist.slug), extra: page.columnist);
  }
  if (page is CategoryArticlesScreen) {
    final slug = page.slug ?? 'genel';
    return (
      path: categoryPath(slug),
      extra: CategoryArgs(slug, page.title, page.articles),
    );
  }
  if (page is WeatherDetailScreen) {
    return (path: '/hava-durumu', extra: page.weather);
  }
  if (page is WeeklyRecapScreen) {
    return (path: weekPath(page.week), extra: null);
  }
  if (page is CommodityDetailScreen) {
    return (path: commodityPath(page.slug), extra: null);
  }
  if (page is CountryDossierScreen) {
    return (
      path:
          page.tur == 'kurum' ? '/kurum/${page.slug}' : countryPath(page.slug),
      extra: null,
    );
  }
  if (page is DossierIndexScreen) {
    return (
      path: page.tur == 'kurum' ? '/kurumlar' : dossierIndexPath,
      extra: null,
    );
  }
  if (page is AllColumnistsScreen) return (path: '/yazarlar', extra: null);
  if (page is KisaKisaScreen) return (path: '/kisa-kisa', extra: null);
  if (page is HikayeArsiviEkrani) {
    return (path: '/hikaye-arsivi', extra: null);
  }
  if (page is YYTDosyasiScreen) return (path: '/yyt-dosyasi', extra: null);
  if (page is TniEkrani) return (path: turkuazPath, extra: null);
  // Yapay Zeka ve Dijital Tarım burada yok: ekranları erteli pakette
  // (tipleri ilk yükte anılamıyor) ve hiçbir yerde sayfa nesnesi olarak
  // itilmiyor — bölüme her geçiş adresle (`context.push(yzPath)`).
  if (page is AboutScreen) return (path: '/hakkimizda', extra: null);
  if (page is SettingsScreen) return (path: '/ayarlar', extra: null);
  if (page is LegalPageScreen) {
    return (path: legalPath(page.doc.slug), extra: null);
  }
  if (page is LoginScreen) return (path: '/giris', extra: null);
  if (page is HomeScreen) return (path: '/', extra: null);
  return null;
}

// ─── Oturum içi argüman önbelleği ──────────────────────────────────────────
// Tarayıcı geçmişi yalnızca JSON'a çevrilebilen veri saklar; NewsArticle veya
// makale listesi gibi nesneler geri/ileri hareketinde kaybolur. Bu önbellek
// sayesinde aynı oturum içinde geri gidildiğinde sayfa yeniden veri çekmeden
// kurulur. Sekme yenilendiğinde (soğuk açılış) önbellek boştur ve rotalar
// kendi yedek davranışına düşer.
const int _extraCacheLimit = 40;
final Map<String, Object> _extraCache = <String, Object>{};

Object? _resolveExtra(GoRouterState state) {
  final key = state.uri.path;
  final extra = state.extra;
  if (extra != null) {
    if (!_extraCache.containsKey(key) &&
        _extraCache.length >= _extraCacheLimit) {
      _extraCache.remove(_extraCache.keys.first);
    }
    _extraCache[key] = extra;
    return extra;
  }
  return _extraCache[key];
}

AiColumnist? _findColumnist(String slug) {
  for (final c in aiColumnists) {
    if (c.slug == slug) return c;
  }
  return null;
}

CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 100),
    reverseTransitionDuration: const Duration(milliseconds: 100),
    transitionsBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

// Sayfa geçişleri GA'ya ve bölüm sayfalarının sekme başlığı yönlendiricinin
// DİNLEYİCİSİNDEN (bkz. lib/core/analitik/sayfa_gorunumu.dart). Gözlemci
// yalnız adı olan rotada `screen_view` yazıyor; bugünkü davranışı
// korunuyor, yalnız ölçüm örneğini paylaşıyor (`send_page_view: false`).
final GoRouter appRouter = sayfaGorunumunuIzle(
    GoRouter(
      initialLocation: '/',
      observers: [
        if (analitikOrnegi() case final analitik?)
          FirebaseAnalyticsObserver(analytics: analitik),
        // Ana sayfa düğmesinin eşiği buradan besleniyor: sayfanın yığındaki
        // yerini yalnızca bir gözlemci görebiliyor.
        GezintiDerinligi(),
      ],
      onException: (context, state, router) => router.go('/'),
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const HomeScreen(),
        ),

        // Haber detayı — paylaşılabilir kalıcı adres.
        GoRoute(
          path: '/haber/:id',
          pageBuilder: (context, state) {
            final cached = _resolveExtra(state);
            // GÖVDE SINANIYOR, nesnenin varlığı değil (§20.2). Liste sorgusu
            // ağır sütunları taşımıyor (`_listeSutunlari`); listeden gelen nesne
            // doğru ama EKSİK. Yalnızca türüne bakılsaydı her haber BOŞ METİNLE
            // çizilirdi — üstelik sessizce, hiçbir hata vermeden.
            if (cached is NewsArticle && cached.content.trim().isNotEmpty) {
              return _fadePage(state, ArticleDetailScreen(article: cached));
            }
            return _fadePage(
                state, _ArticleLoader(id: state.pathParameters['id']!));
          },
        ),

        // Yazar köşesi — yazar listesi kod içinde sabit, adresten doğrudan çözülür.
        GoRoute(
          path: '/yazar/:name',
          redirect: (context, state) =>
              _findColumnist(state.pathParameters['name']!) == null
                  ? '/yazarlar'
                  : null,
          pageBuilder: (context, state) => _fadePage(
            state,
            AuthorArticleDetailScreen(
              columnist: _findColumnist(state.pathParameters['name']!)!,
            ),
          ),
        ),

        // Kategori listesi — slug'dan yeniden kurulabilir: `extra` (uygulama içi
        // hazır liste) yoksa ekran slug'a bakıp veriyi kendi çeker. Paylaşılan
        // `/kategori/hayvancilik` bağlantısı doğrudan açılır.
        // Etiket sayfası — `/etiket/<slug>` (denetim M4).
        //
        // Haber sayfasındaki `seo_keywords` çipleri çiziliyordu ama tıklanmıyordu:
        // ekranda yer kaplayan, hiçbir yere götürmeyen bir süs. Slug ASCII (§2.1);
        // eşleştirmeyi `haberler_etikete_gore` sunucuda yapıyor.
        //
        // Başlık `extra` ile taşınıyor: çipten gelindiğinde etiketin ÖZGÜN hâli
        // ("süt üretimi") elimizde. Adresle doğrudan gelindiğinde slug'dan
        // türetiliyor — Türkçe harfler geri gelmiyor ama boş başlıktan iyi.
        GoRoute(
          path: '/etiket/:slug',
          pageBuilder: (context, state) {
            final slug = state.pathParameters['slug']!;
            final extra = _resolveExtra(state);
            final baslik = extra is String && extra.trim().isNotEmpty
                ? extra
                : slug.replaceAll('-', ' ');
            return _fadePage(
              state,
              CategoryArticlesScreen(tagSlug: slug, title: baslik),
            );
          },
        ),

        GoRoute(
          path: '/kategori/:slug',
          pageBuilder: (context, state) {
            final slug = state.pathParameters['slug']!;
            final args = _resolveExtra(state);
            if (args is CategoryArgs) {
              return _fadePage(
                state,
                CategoryArticlesScreen(
                    slug: args.slug,
                    title: args.title,
                    articles: args.articles),
              );
            }
            return _fadePage(state, CategoryArticlesScreen(slug: slug));
          },
        ),

        // Haftalık özet — kategori listelerinin aksine adresten TAMAMEN yeniden
        // kurulabilir: `2026-W33` haftanın hangi yedi gün olduğunu tek başına
        // söylüyor, ekran veriyi kendi çekiyor. Haftalık bildirim buraya iniyor ve
        // bildirime tıklayan okuyucunun uygulaması kapalı olabilir; önbelleğe bağlı
        // bir rota o durumda ana sayfaya düşerdi.
        GoRoute(
          path: '/hafta/:slug',
          redirect: (context, state) =>
              IsoWeek.parse(state.pathParameters['slug']!) == null ? '/' : null,
          pageBuilder: (context, state) => _fadePage(
            state,
            WeeklyRecapScreen(
                week: IsoWeek.parse(state.pathParameters['slug']!)!),
          ),
        ),

        // Emtia fiyat detayı. Haftalık özet gibi adresten tamamen yeniden
        // kurulabilir: ekran slug ile kendi verisini çekiyor, önbelleğe bağlı
        // değil. Bilinmeyen slug'da ekranın kendisi "ürün bulunamadı" gösteriyor;
        // burada redirect yok çünkü ürün listesi sunucuda, elde değil.
        GoRoute(
          path: '/emtia/:slug',
          pageBuilder: (context, state) => _fadePage(
            state,
            CommodityDetailScreen(slug: state.pathParameters['slug']!),
          ),
        ),

        // Mazot fiyatı — ülke geneli ve il. Sunucu tarafı aynı adresleri
        // `fuelRenderer` ile HTML olarak da veriyor; rota OLMADAN Flutter
        // açılınca sayfa `onException` ile ana sayfaya düşerdi (`/piyasalar`
        // dersi). Tanımsız il slug'ı da aynı yoldan ana sayfaya gidiyor.
        GoRoute(
          path: '/mazot',
          pageBuilder: (context, state) =>
              _fadePage(state, const MazotEkrani()),
        ),
        // İl sayfası. Sunucu aynı adresi `ilRenderer` ile HTML olarak da
        // veriyor (Google ve paylaşım); ekran ERTELİ il paketinde.
        GoRoute(
          path: '/il/:slug',
          pageBuilder: (context, state) => _fadePage(
            state,
            IlSayfasiKapisi(slug: state.pathParameters['slug']!),
          ),
        ),
        GoRoute(
          path: '/mazot/:il',
          pageBuilder: (context, state) => _fadePage(
            state,
            MazotEkrani(ilSlug: state.pathParameters['il']),
          ),
        ),

        // Ülke dosyası. Emtia rotasıyla aynı kurulum ve aynı sebeple: slug tek
        // başına sayfayı yeniden kurmaya yetiyor, ekran veriyi kendi çekiyor.
        // Önbelleğe bağlanamazdı — dosyanın en çok kullanılacak girişi paylaşılan
        // bir bağlantı olacak ve o okuyucu uygulamayı ilk kez açıyor.
        //
        // Bilinmeyen slug'da redirect yok: dosya listesi sunucuda ve ekran
        // "Dosya bulunamadı" durumunu zaten kendi çiziyor. Burada yönlendirme
        // olsaydı yavaş bağlantıda henüz gelmemiş bir dosya "yok" sayılırdı.
        GoRoute(
          path: '/ulke/:slug',
          pageBuilder: (context, state) => _fadePage(
            state,
            CountryDossierScreen(slug: state.pathParameters['slug']!),
          ),
        ),

        // Kurum Dosyası — ayrı adres, AYNI ekran.
        //
        // İki dizi de aynı tabloyu, aynı bölüm yapısını ve aynı grafik tiplerini
        // kullanıyor; ayıran tek şey `tur` ve tema. Ekranı ikiye ayırmak her
        // düzeltmeyi iki yerde yapmak demek olurdu.
        //
        // Adres yine ASCII: mesajlaşma uygulamaları Türkçe karakteri yüzde
        // kodlamasına çeviriyor ve dosya paylaşılmak üzere duruyor.
        GoRoute(
          path: '/kurum/:slug',
          pageBuilder: (context, state) => _fadePage(
            state,
            CountryDossierScreen(
                slug: state.pathParameters['slug']!, tur: 'kurum'),
          ),
        ),
        GoRoute(
          path: '/kurumlar',
          pageBuilder: (context, state) =>
              _fadePage(state, const DossierIndexScreen(tur: 'kurum')),
        ),

        // Arşiv. Şeritten düşen dosyaların tek girişi.
        GoRoute(
          path: dossierIndexPath,
          pageBuilder: (context, state) =>
              _fadePage(state, const DossierIndexScreen()),
        ),

        GoRoute(
          path: '/hava-durumu',
          pageBuilder: (context, state) {
            final cached = _resolveExtra(state);
            if (cached is WeatherInfo) {
              return _fadePage(state, WeatherDetailScreen(weather: cached));
            }
            return _fadePage(state, const _WeatherLoader());
          },
        ),

        GoRoute(
          path: '/yazarlar',
          pageBuilder: (context, state) =>
              _fadePage(state, const AllColumnistsScreen()),
        ),
        // Kısa haberlerin günlük bülteni. Adresten tamamen yeniden kurulabiliyor:
        // ekran hiçbir argüman almıyor, listeyi kendi süzüyor.
        // Hikâye arşivi paylaşılabilir bir adres: "dün ne oldu" sorusunun
        // cevabı bir bağlantıyla verilebilmeli.
        GoRoute(
          path: '/hikaye-arsivi',
          builder: (context, state) => const HikayeArsiviEkrani(),
        ),

        GoRoute(
          path: '/kisa-kisa',
          pageBuilder: (context, state) =>
              _fadePage(state, const KisaKisaScreen()),
        ),
        GoRoute(
          path: '/yyt-dosyasi',
          pageBuilder: (context, state) =>
              _fadePage(state, const YYTDosyasiScreen()),
        ),

        // Turkuaz Bağlantısallık Girişimi. Ekran hiçbir argüman almıyor: gömülü
        // veri katmanı derlemenin içinde, canlı örtü Supabase'den geliyor. Yani
        // adres tek başına sayfayı tam olarak kuruyor ve paylaşılabilir.
        GoRoute(
          path: turkuazPath,
          pageBuilder: (context, state) => _fadePage(state, const TniEkrani()),
        ),

        // Uzayda Tarım. Ekran hiçbir argüman almıyor: veri katmanı derlemede
        // gömülü, yani adres tek başına sayfayı tam kuruyor ve paylaşılabilir.
        //
        // Ekran ERTELİ pakette: rota önce paketi indiriyor, sonra ekranı kuruyor.
        // Bölüme geçiş yalnız ADRESLE (`context.push(uzayTarimiPath)`); sayfa
        // nesnesi olarak hiçbir yere itilmediği için `_pathOf`ta da yok.
        GoRoute(
          path: uzayTarimiPath,
          pageBuilder: (context, state) => _fadePage(
            state,
            ErteliSayfa(
              kimlik: 'uzayda-tarim',
              yukle: () => uzay_ekran.loadLibrary(),
              kur: () => uzay_ekran.uzayEkrani(),
            ),
          ),
        ),

        // Yapay Zeka ve Dijital Tarım — merkez sayfa ve başlık sayfaları
        // (karar 8). Ekranlar argüman almıyor ya da yalnız adresi alıyor:
        // iskelet ve metinler derlemede gömülü, haber akışı veritabanından.
        // Adres tek başına sayfayı kuruyor ve paylaşılabilir.
        //
        // OKURA KAPALI (kYzOkuraAcik, yayin.json): kullanıcı kararı — bölüm 30
        // başlığın TAMAMI yazılınca açılır. Sabit derleme anında `false` olduğu
        // için rotalar kurulmuyor ve okur ekranları pakete girmiyor.
        //
        // OKURA AÇIK (18 Kasım 2026): ekranlar erteli pakette. Rota önce paketi
        // indiriyor (YzErteliSayfa), sonra ekranı kuruyor.
        if (kYzOkuraAcik) ...[
          GoRoute(
            path: yzPath,
            pageBuilder: (context, state) => _fadePage(
                state,
                YzErteliSayfa(
                    yukle: () => yz_ekranlar.loadLibrary(),
                    kur: () => yz_ekranlar.merkezEkrani())),
          ),
          GoRoute(
            path: yzAramaPath,
            pageBuilder: (context, state) => _fadePage(
                state,
                YzErteliSayfa(
                    yukle: () => yz_ekranlar.loadLibrary(),
                    kur: () => yz_ekranlar
                        .aramaEkrani(state.uri.queryParameters['q'] ?? ''))),
          ),
          GoRoute(
            path: '$yzPath/teknoloji/:kod',
            pageBuilder: (context, state) => _fadePage(
                state,
                YzErteliSayfa(
                    yukle: () => yz_ekranlar.loadLibrary(),
                    kur: () => yz_ekranlar
                        .teknolojiEkrani(state.pathParameters['kod'] ?? ''))),
          ),
          // Türkiye Dijital Tarım Atlası — `:slug`'dan ÖNCE (yoksa "atlas" bir
          // başlığın adresi sanılır ve "bulunamadı" açılır).
          GoRoute(
            path: yzAtlasPath,
            pageBuilder: (context, state) => _fadePage(
                state,
                YzErteliSayfa(
                    yukle: () => yz_ekranlar.loadLibrary(),
                    kur: () => yz_ekranlar.atlasEkrani())),
          ),
          // Sahadan galerisi — `:slug`'dan ÖNCE (atlasla aynı gerekçe).
          GoRoute(
            path: yzSahadanPath,
            pageBuilder: (context, state) => _fadePage(
                state,
                YzErteliSayfa(
                    yukle: () => yz_ekranlar.loadLibrary(),
                    kur: () => yz_ekranlar.sahadanEkrani())),
          ),
          GoRoute(
            path: '$yzPath/:slug',
            pageBuilder: (context, state) => _fadePage(
                state,
                YzErteliSayfa(
                    yukle: () => yz_ekranlar.loadLibrary(),
                    kur: () => yz_ekranlar
                        .baslikEkrani(state.pathParameters['slug'] ?? ''))),
          ),
        ],

        // FİNANS TERMİNALİ KALDIRILDI (25 Kasım 2026, kullanıcı kararı).
        // Ekran /piyasalar adresinde duruyordu ama uygulamada ona giden tek bir
        // bağlantı yoktu — ne menüde, ne kartta, ne çipte; yalnız adresi elle
        // yazan ulaşıyordu. Kullanıcı artık kullanmadığını bildirdi.
        //
        // Emtia fiyatları BUNDAN AYRI ve duruyor: anasayfadaki CommodityStrip ve
        // /emtia/<slug> detay sayfası `features/commodities/` altında, terminale
        // hiç bağlı değildi.
        //
        // /piyasalar artık rota değil; `onException` onu ana sayfaya alıyor.
        // Site haritasından da çıkarıldı (functions/index.js), yoksa Google
        // günlük taramaya devam ederdi.
        // Fotoğraf sergisi. Adresten tamamen yeniden kurulabiliyor: ekran
        // hiçbir argüman almıyor, yarışma kodu varsayılandan geliyor. Anasayfa
        // bandındaki "tümünü gör" buraya geliyor.
        // Tarladan Paylaşım — sosyal medyada dönen tarım içeriğinin günlük
        // derlemesi. Sayfa son yedi günü çiziyor; pencere sorguda.
        GoRoute(
          path: '/tarladan',
          // KÖŞE KAPISI. Adres çubuğuna yazan da köşeyi göremiyor; şeride
          // kapı koymak tek başına yetmezdi çünkü rota tanımlı.
          // Gerekçe `features/tarladan_paylasim/kose_kapisi.dart` başında.
          redirect: (context, state) => koseAcik ? null : '/',
          pageBuilder: (context, state) =>
              _fadePage(state, const TarladanPaylasimEkrani()),
        ),

        GoRoute(
          path: '/sergi',
          pageBuilder: (context, state) => _fadePage(
            state,
            ErteliSayfa(
              kimlik: 'sergi',
              yukle: () => sergi_ekranlar.loadLibrary(),
              kur: () => sergi_ekranlar.sergiEkrani(),
            ),
          ),
        ),

        // TEK KARE. Paylaşılabilir adres: /sergi/eser/odul-01
        //
        // ANAHTAR SABİT, `state.pageKey` DEĞİL. İzleyici kareler arasında
        // gezinirken adresi `replace` ile güncelliyor; anahtar adresten
        // türeseydi her kaydırmada sayfa kimliği değişir, PageView yeniden
        // kurulur ve kaydırma animasyonu kopardı. Sabit anahtarla sayfa aynı
        // kalıyor, yalnız `kod` değişiyor.
        GoRoute(
          path: '/sergi/eser/:kod',
          pageBuilder: (context, state) => CustomTransitionPage<void>(
            key: const ValueKey('sergi-izleyici'),
            child: ErteliSayfa(
              kimlik: 'sergi',
              yukle: () => sergi_ekranlar.loadLibrary(),
              kur: () => sergi_ekranlar
                  .sergiIzleyici(state.pathParameters['kod'] ?? ''),
            ),
            transitionDuration: const Duration(milliseconds: 140),
            reverseTransitionDuration: const Duration(milliseconds: 120),
            transitionsBuilder: (_, animation, __, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        ),

        GoRoute(
          path: '/hakkimizda',
          pageBuilder: (context, state) =>
              _fadePage(state, const AboutScreen()),
        ),

        // Bildirim tercihleri ve dil. Adresten tamamen yeniden kurulabiliyor:
        // ekran hiçbir argüman almıyor, durumu diskten okuyor.
        GoRoute(
          path: '/ayarlar',
          pageBuilder: (context, state) =>
              _fadePage(state, const SettingsScreen()),
        ),

        // Künye, iletişim ve yasal metinler. Rotalar içerik haritasından üretilir;
        // yeni bir belge eklemek için yalnızca `legalDocs`'a kayıt eklemek yeterli.
        // Bu sayfalar adresten tamamen yeniden kurulabildiği için (kategori
        // listelerinin aksine) yenilemede kaybolmaz.
        for (final doc in legalDocs.values)
          GoRoute(
            path: legalPath(doc.slug),
            pageBuilder: (context, state) =>
                _fadePage(state, LegalPageScreen(doc: doc)),
          ),

        GoRoute(
          path: '/giris',
          pageBuilder: (context, state) =>
              _fadePage(state, const LoginScreen()),
        ),
        GoRoute(
          path: '/panel',
          redirect: (context, state) =>
              Supabase.instance.client.auth.currentSession == null
                  ? '/giris'
                  : null,
          pageBuilder: (context, state) => _fadePage(
            state,
            ErteliSayfa(
              kimlik: 'panel',
              yukle: () => panel_ekran.loadLibrary(),
              kur: () => panel_ekran.DashboardScreen(),
            ),
          ),
        ),
      ],
    ),
    sekmeAdi: yzSekmeAdi);

/// Doğrudan `/haber/:id` adresiyle açıldığında makaleyi kimliğinden çeker.
class _ArticleLoader extends ConsumerWidget {
  const _ArticleLoader({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(articleByIdProvider(id)).when(
          data: (article) => article == null
              ? const _RouteError(message: 'Haber bulunamadı.')
              : ArticleDetailScreen(article: article),
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => const _RouteError(message: 'Haber yüklenemedi.'),
        );
  }
}

/// Doğrudan `/hava-durumu` adresiyle açıldığında güncel hava verisini bekler.
class _WeatherLoader extends ConsumerWidget {
  const _WeatherLoader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(weatherProvider).when(
          data: (weather) => WeatherDetailScreen(weather: weather),
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) =>
              const _RouteError(message: 'Hava durumu yüklenemedi.'),
        );
  }
}

class _RouteError extends StatelessWidget {
  const _RouteError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => GoRouter.of(context).go('/'),
              child: const Text('Ana sayfaya dön'),
            ),
          ],
        ),
      ),
    );
  }
}
