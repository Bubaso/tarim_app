import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tarim_app/core/constants/sosyal_hesaplar.dart';
import 'package:tarim_app/features/home/data/models/news_article.dart';
import 'package:tarim_app/features/sosyal_yayin/data/sosyal_modelleri.dart';

// ══════════════════════════════════════════════════════════════════════════
//  SOSYAL YAYIN OTOMASYONU
// ──────────────────────────────────────────────────────────────────────────
//  Bu otomasyonun kırılma biçimi SESSİZ: hiçbir ekran kararmıyor, hiçbir
//  istek düşmüyor, yalnız gönderi gitmiyor. Editör işaretler, haberi
//  onaylar, "gitti" sanır. Bu yüzden sınamalar görünüm değil ZİNCİR
//  denetliyor — işaretin okunduğu yerden tetikleyiciye kadar.
//
//  Zincirin dört halkası var ve her biri ayrı bir dosyada:
//    1. sütun listesi   → işaret panele gelmezse çip hep kapalı görünür
//    2. model           → null'ı yanlış okumak varsayılanı tersine çevirir
//    3. tetikleyici     → yanlış `when` koşulu üç yayın kapısından ikisini
//                         kaçırır
//    4. iş akışı        → sırlar eksikse koşu sessizce hiçbir şey yapmaz
//
//  SQL VE YAML METİN OLARAK OKUNUYOR. Göç uygulanmadan çalışan bir
//  veritabanı yok; alternatif, kuralı hiç sınamamak olurdu. Dosyayı okumak
//  zayıf bir sınama ama bu dört hatanın hepsi metinde görünür.
// ══════════════════════════════════════════════════════════════════════════

// `expect` grup gövdesinde (test DIŞINDA) çağrılamıyor — bir kez denendi
// ve dosya hiç yüklenmedi. Eksik dosya burada doğrudan fırlıyor.
String _oku(String yol) {
  final d = File(yol);
  if (!d.existsSync()) throw StateError('$yol bulunamadı');
  return d.readAsStringSync();
}

NewsArticle _haber(Map<String, dynamic> ek) => NewsArticle.fromJson({
      'id': 'h1',
      'title': 'Başlık',
      'status': 'published',
      ...ek,
    });

void main() {
  group('model işaretleri', () {
    test('Instagram varsayılanı KAPALI, Facebook varsayılanı AÇIK', () {
      // Sütunlar gelmeyen eski bir satırda ikisi de null. null'ı kapalı
      // saymak Facebook'u sessizce kapatır, açık saymak Instagram'ı
      // sessizce açar — ikisi de yayına çıkan bir hata.
      final a = _haber({});
      expect(a.sosyalInstagram, isNull);
      expect(a.sosyalFacebook, isNull);

      // Panelin okuma kuralı: Instagram `== true`, Facebook `!= false`.
      expect(a.sosyalInstagram == true, isFalse,
          reason: 'işaretlenmemiş haber Instagram\'a gitmemeli');
      expect(a.sosyalFacebook != false, isTrue,
          reason: 'işaret yoksa Facebook varsayılan açık olmalı');
    });

    test('işaretler okunuyor', () {
      final a = _haber({'sosyal_instagram': true, 'sosyal_facebook': false});
      expect(a.sosyalInstagram, isTrue);
      expect(a.sosyalFacebook, isFalse);
    });

    test('toJson işaretleri TAŞIMIYOR', () {
      // Yazar formu `toJson()` ile insert atıyor. Bu iki sütun oraya
      // girerse göç uygulanmadan önce o insert KOMPLE düşer ve yazar
      // haberini hiç gönderemez. Yazan tek yol `alanlariGuncelle`.
      final j = _haber({'sosyal_instagram': true}).toJson();
      expect(j.containsKey('sosyal_instagram'), isFalse);
      expect(j.containsKey('sosyal_facebook'), isFalse);
    });
  });

  group('kuyruk satırı', () {
    SosyalGonderi g(Map<String, dynamic> ek) => SosyalGonderi.fromJson({
          'id': 's1',
          'haber_id': 'h1',
          'mecra': 'facebook',
          'durum': 'gonderildi',
          'olusturuldu': '2026-12-03T10:00:00Z',
          ...ek,
        });

    test('gömülü başlık okunuyor', () {
      expect(g({'articles': {'title': 'Buğday rekoltesi'}}).haberBasligi,
          'Buğday rekoltesi');
      expect(g({}).haberBasligi, isNull);
    });

    test('Facebook kimliği gönderi adresine çevriliyor', () {
      final s = g({'dis_kimlik': '1549242331599266_123456'});
      expect(s.adres,
          'https://www.facebook.com/1549242331599266/posts/123456');
    });

    test('Instagram gönderi adresi vermiyor, profili veriyor', () {
      // Graph yayımda yalnız medya kimliği döndürüyor; `permalink` ayrı bir
      // çağrı ve gönderim anında hız sınırına yakın çalışıyoruz. Uydurma
      // bir /p/ adresi üretmek 404'e götürürdü.
      //
      // ADRES SABİT YAZILMIYOR (6 Aralık 2026). Bu sınama eskiden
      // `instagram.com/tarimportali` bekliyordu — yani HATAYI sabitliyordu;
      // o ad bizim değil, başkasının. Beklenen değer artık tek kaynaktan,
      // `SosyalHesaplar`dan okunuyor: kullanıcı adı değişirse sınama
      // kendiliğinden doğru kalır, yanlış bir adresi de onaylamaz.
      final s = g({'mecra': 'instagram', 'dis_kimlik': '178000111'});
      expect(s.adres, SosyalHesaplar.instagram);
      expect(s.adres, contains('tarimportali_net'));
    });

    test('kimlik yoksa adres yok', () {
      expect(g({}).adres, isNull);
      expect(g({'dis_kimlik': ''}).adres, isNull);
    });

    test('durum kümeleri', () {
      expect(g({'durum': 'gonderildi'}).gitti, isTrue);
      expect(g({'durum': 'kuyrukta'}).bekliyor, isTrue);
      expect(g({'durum': 'gonderiliyor'}).bekliyor, isTrue);
      expect(g({'durum': 'hata'}).sorunlu, isTrue);
      expect(g({'durum': 'iptal'}).sorunlu, isTrue);
      expect(g({'durum': 'gonderildi'}).sorunlu, isFalse);
    });
  });

  group('sütun listesi', () {
    final depo = _oku(
        'lib/features/home/data/repositories/home_repository.dart');

    test('kuyruk sorgusu işaretleri çekiyor', () {
      // Çekilmezse çipler HER haberde kapalı görünür ve editör işaretlediği
      // haberi işaretsiz sanıp bir daha işaretler.
      final blok = RegExp(r"_kuyrukSutunlari\s*=\s*((?:\s*'[^']*'\s*)+);")
          .firstMatch(depo);
      expect(blok, isNotNull, reason: '_kuyrukSutunlari okunamadı');
      expect(blok!.group(1)!, contains('sosyal_instagram'));
      expect(blok.group(1)!, contains('sosyal_facebook'));
    });

    test('çipin okuduğu HER sütun kuyrukta çekiliyor', () {
      // 3 Aralık 2026: çip `image_credit`e bakıyordu ama sorgu onu
      // çekmiyordu. Model null görüyor, çip "künye yok" diyip kendini
      // kapatıyordu — künyesi OLAN haberlerde bile. Hata ekranda
      // görünüyordu ama yanlış sebebi gösteriyordu; onay kuyruğundaki
      // iki haberin de künyesi vardı.
      final k = _oku('lib/features/home/data/repositories/'
          'home_repository.dart');
      final blok = RegExp(r"_kuyrukSutunlari\s*=\s*((?:\s*'[^']*'\s*)+);")
          .firstMatch(k);
      expect(blok, isNotNull);
      for (final a in [
        'image_url',
        'image_credit',
        'sosyal_instagram',
        'sosyal_facebook',
      ]) {
        expect(blok!.group(1)!, contains(a),
            reason: '_sosyalKararlari bu sütunu okuyor ama sorgu çekmiyor');
      }
    });

    test('ANA SAYFA listesi işaretleri ÇEKMİYOR', () {
      // Okura ait bir bilgi değil. 500 satırda iki sütun taşımak bedava
      // değil ve kart bunları hiç okumuyor.
      final blok = depo
          .split('static const String _listeSutunlari')[1]
          .split(';')[0];
      expect(blok.contains('sosyal_instagram'), isFalse);
      expect(blok.contains('sosyal_facebook'), isFalse);
    });
  });

  group('tetikleyici', () {
    final sql = _oku(
        'supabase/migrations/20261203173000_sosyal_isaretler.sql');

    test('ÜÇ yayın kapısını da yakalıyor', () {
      // Zamanlanmış yayın tamamen Postgres içinde oluyor; o an istemcide
      // çalışan hiçbir kod yok. `after update of status` üçünü de görüyor.
      expect(sql, contains('after update of status on public.articles'));
      expect(sql, contains("new.status = 'published'"));
      expect(sql, contains("old.status is distinct from 'published'"));
    });

    test('aynı yayın iki kez kuyruğa girmiyor', () {
      // `old.status is distinct from` olmadan haberin her güncellemesi
      // yeniden satır açmaya çalışırdı; `on conflict` ikinci duvar.
      expect(sql, contains('on conflict (haber_id, mecra) do nothing'));
    });

    test('künyesiz haber kuyruğa HİÇ girmiyor', () {
      expect(sql, contains('btrim(new.image_url)'));
      expect(sql, contains('btrim(new.image_credit)'));
      expect(sql, contains('btrim(new.title)'));
    });

    test('varsayılanlar şemada: Instagram false, Facebook true', () {
      expect(sql, contains('sosyal_instagram boolean not null default false'));
      expect(sql, contains('sosyal_facebook  boolean not null default true'));
    });

    test('elle kuyruğa atma gönderilmiş satıra DOKUNMUYOR', () {
      // Kazara ikinci gönderi, eksik gönderiden pahalı: Instagram'da
      // mükerrer kare ızgarada kalıcı.
      expect(sql, contains("if mevcut = 'gonderildi' then"));
      expect(sql, contains("return 'zaten_gonderildi'"));
    });
  });

  group('iş akışı', () {
    // Hat ayrı depoda (gizli). Dosya yoksa sınama ATLANIYOR, kırmızı
    // olmuyor: bu depo tek başına da klonlanıyor.
    final yol = '${Platform.environment['HOME']}'
        '/tarim_ai_pipeline/.github/workflows/sosyal_yayin.yml';

    test('zamanlama ve sırlar yerinde', () {
      if (!File(yol).existsSync()) {
        markTestSkipped('hat deposu bu makinede yok');
        return;
      }
      final y = File(yol).readAsStringSync();
      expect(y, contains('schedule:'),
          reason: 'zamanlama yoksa hiçbir gönderi kendiliğinden gitmez');
      expect(y, contains('workflow_dispatch'),
          reason: 'elle tetikleme olmadan hata ayıklanamaz');
      for (final s in [
        'SUPABASE_URL',
        'SUPABASE_KEY',
        'META_SISTEM_BELIRTECI',
        'META_SAYFA_KIMLIGI',
        'META_INSTAGRAM_KIMLIGI',
      ]) {
        expect(y, contains(s), reason: '$s iş akışında yok');
      }
      expect(y, contains('Eksik depo sırrı'),
          reason: 'sır eksikse koşu SESSİZCE hiçbir şey yapmamalı, '
              'gürültüyle düşmeli');
    });
  });

  // ════════════════════════════════════════════════════════════════════════
  //  HİKÂYE → STORY (3 Aralık 2026)
  // ────────────────────────────────────────────────────────────────────────
  //  Bu halkanın haber zincirinden ayrı sınanmasının sebebi: Story
  //  gönderimi ONAYSIZ. Haber yanlış giderse editör işareti koymamıştır,
  //  yani bir insan hata yapmıştır ve farkındadır. Story yanlış giderse
  //  kimse farkında değildir — hat üretir, tetikleyici atar, gönderici
  //  yayınlar. Hatanın görüleceği tek yer burası.
  // ════════════════════════════════════════════════════════════════════════

  group('Story satırı', () {
    SosyalGonderi h(Map<String, dynamic> ek) => SosyalGonderi.fromJson({
          'id': 's9',
          'haber_id': null,
          'hikaye_id': 'hk1',
          'sira': 0,
          'mecra': 'instagram_story',
          'durum': 'kuyrukta',
          'olusturuldu': '2026-12-03T10:00:00Z',
          ...ek,
        });

    test('null haber_id "null" DİZESİNE dönmüyor', () {
      // Dart'ta `null.toString()` patlamıyor, `"null"` üretiyor. Model
      // `haber_id`yi zorunlu tutarken Story satırında tam olarak bu
      // oluyordu: kimliği "null" olan bir haber aranıyor, bulunamıyor,
      // satır sessizce iptale düşüyordu.
      final s = h({});
      expect(s.haberId, isNull);
      expect(s.hikayeId, 'hk1');
    });

    test('Story mecraları tanınıyor', () {
      expect(h({'mecra': 'instagram_story'}).hikaye, isTrue);
      expect(h({'mecra': 'facebook_story'}).hikaye, isTrue);
      expect(h({'mecra': 'instagram'}).hikaye, isFalse);
      expect(h({'mecra': 'facebook'}).hikaye, isFalse);
    });

    test('instagram ayrımı Story\'de de çalışıyor', () {
      // Renk ve simge bu gettera bakıyor. `== "instagram"` kalsaydı
      // Instagram Story satırı Facebook mavisiyle görünürdü.
      expect(h({'mecra': 'instagram_story'}).instagram, isTrue);
      expect(h({'mecra': 'facebook_story'}).instagram, isFalse);
    });

    test('etiket grup adından, çok kartlıda sıra görünüyor', () {
      expect(
          h({'portal_stories': {'group_title': 'Destekleme'}}).etiket,
          'Destekleme');
      expect(
          h({'sira': 2, 'portal_stories': {'group_title': 'Destekleme'}})
              .etiket,
          'Destekleme · 3. kart');
      expect(h({}).etiket, 'Hikâye');
    });

    test('Story gönderi adresi vermiyor', () {
      // Story'nin kalıcı genel adresi YOK; 24 saat sonra siliniyor.
      // Facebook akış gönderisinde kullanılan `_` → `/posts/` çevirisini
      // Story kimliğine uygulamak 404'e götürürdü.
      final f = h({'mecra': 'facebook_story', 'dis_kimlik': '123_456'});
      expect(f.adres, SosyalHesaplar.facebook);
      final i = h({'mecra': 'instagram_story', 'dis_kimlik': '178000111'});
      expect(i.adres, SosyalHesaplar.instagram);
    });

    test('mecra adları okunur', () {
      expect(h({'mecra': 'instagram_story'}).mecraAdi, 'Instagram Story');
      expect(h({'mecra': 'facebook_story'}).mecraAdi, 'Facebook Story');
      expect(h({'mecra': 'facebook'}).mecraAdi, 'Facebook');
    });
  });

  group('hikâye göçü', () {
    const yol =
        'supabase/migrations/20261203220000_sosyal_hikayeler.sql';
    late final String sql = _oku(yol);

    test('satır ya habere YA hikâyeye bağlı', () {
      // `<>` mantıksal XOR. `or` yazılsaydı ikisi birden dolu satır
      // geçerdi ve gönderici hangisini göndereceğini bilemezdi.
      expect(sql, contains('(haber_id is not null) <> (hikaye_id is not null)'),
          reason: 'tam olarak biri dolu şartı yok');
      expect(sql, contains('alter column haber_id drop not null'),
          reason: 'haber_id zorunlu kalırsa hikâye satırı hiç açılamaz');
    });

    test('dört mecra da kısıtta', () {
      for (final m in [
        "'instagram'",
        "'facebook'",
        "'instagram_story'",
        "'facebook_story'",
      ]) {
        expect(sql, contains(m), reason: '$m mecra kısıtında yok');
      }
    });

    test('tekillik DÜZ kısıt, kısmi indeks DEĞİL', () {
      // Postgres kısmi bir indeksi ancak `on conflict (kolonlar) where
      // yüklem` yazıldığında seçiyor; PostgREST'in `on_conflict`
      // parametresi yüklem taşıyamıyor. Kısmi indekse geçilseydi
      // göndericinin upsert'ü "no unique or exclusion constraint
      // matching" ile düşerdi — hem Story hem HABER tarafında.
      expect(sql, contains('add constraint sosyal_gonderiler_hikaye_benzersiz'));
      expect(sql, contains('unique (hikaye_id, mecra, sira)'));
      // Yalnız KOMUTLARA bakılıyor: gerekçe yorumunda "create unique
      // index" sözü geçiyor ve ham metin araması ona takılıyordu.
      final komut = sql
          .split('\n')
          .where((l) => !l.trimLeft().startsWith('--'))
          .join('\n');
      expect(komut, isNot(contains('create unique index')),
          reason: 'kısmi indeks PostgREST upsert\'ünü bozar');
      expect(sql, contains('on conflict (hikaye_id, mecra, sira) do nothing'));

      // Eski haber kısıtına DOKUNULMUYOR: haber_id artık null olabildiği
      // için hikâye satırları ona takılmıyor (iki NULL eşit sayılmaz).
      expect(sql,
          isNot(contains('drop constraint if exists '
              'sosyal_gonderiler_haber_id_mecra_key')),
          reason: 'çalışan haber tekilliği düşürülmemeli');
    });

    test('tetikleyici portal_stories INSERT\'inde', () {
      // Hikâyenin onayı yok: UPDATE beklemek, hiç ateşlenmemek demek.
      expect(sql, contains('after insert on public.portal_stories'));
      expect(sql, contains('sosyal_hikayeyi_kuyruga_ekle'));
    });

    test('her kart için ayrı satır', () {
      expect(sql, contains('jsonb_array_length(new.items)'));
      expect(sql, contains('for i in 0 .. kart_sayisi - 1 loop'),
          reason: 'yalnız ilk kart gönderilirse çok kartlı hikâyenin '
              'gerisi sessizce kaybolur');
    });

    test('görselsiz ya da künyesiz hikâye kuyruğa GİRMİYOR', () {
      expect(sql, contains('if gorsel is null or kunye is null then'));
    });

    test('anahtar eksikse AÇIK sayılıyor', () {
      // Ters varsayım daha kötü: eksik bir satır yüzünden hat sessizce
      // durur ve kimse fark etmez.
      expect(sql, contains('where anahtar = p_anahtar), true)'));
      expect(sql, contains("sosyal_ayar('hikaye_instagram')"));
      expect(sql, contains("sosyal_ayar('hikaye_facebook')"));
    });
  });

  group('Story sütun listesi', () {
    test('panel sorgusu hikâye alanlarını çekiyor', () {
      final k = _oku('lib/features/sosyal_yayin/data/sosyal_deposu.dart');
      final blok = RegExp(r"_alanlar = ((?:\s*'[^']*'\s*)+);").firstMatch(k);
      expect(blok, isNotNull, reason: '_alanlar bildirimi bulunamadı');
      for (final a in [
        'hikaye_id',
        'sira',
        'portal_stories(group_title)',
        'articles(title)',
      ]) {
        expect(blok!.group(1)!, contains(a), reason: '$a çekilmiyor');
      }
    });
  });

  group('gönderici hattı', () {
    const yol = '/Users/BURHAN/tarim_ai_pipeline/sosyal_kuyrugu_bosalt.py';

    test('Story mecraları kuyruktan okunuyor', () {
      if (!File(yol).existsSync()) {
        markTestSkipped('hat deposu bu makinede yok');
        return;
      }
      final py = File(yol).readAsStringSync();
      expect(py, contains('HIKAYE_MECRALARI'));
      expect(py, contains('instagram_story'));
      expect(py, contains('facebook_story'));
      // GÖÇ SIRASI: betik `hikaye_id` sorguluyor, göç uygulanmadan `main`'e
      // giderse HABER kuyruğu da düşer. Gerekçe dosyada dursun.
      expect(py, contains('GÖÇ SIRASI ZORUNLU'),
          reason: 'göç sırası kısıtı belgelenmemiş');
      expect(py, contains('süresi geçmiş'),
          reason: 'portalda görünmeyen hikâye Story\'ye çıkmamalı');
    });
  });

  // ════════════════════════════════════════════════════════════════════════
  //  ZAMANLAMA KÖPRÜSÜ
  // ────────────────────────────────────────────────────────────────────────
  //  GitHub'ın `schedule:` tetiği bu depoda ölçülerek güvenilmez bulundu:
  //  `haber-cekimi` cron'u iki ay hiç ateşlenmedi, sonra yedi gün boyunca
  //  6,5–8,6 saat gecikmeli koştu. Zamanlama Cloud Scheduler'a taşındı.
  //
  //  Bu köprünün kırılma biçimi de SESSİZ: tetik çekilmezse hiçbir ekran
  //  kararmaz, yalnız gönderi gitmez.
  // ════════════════════════════════════════════════════════════════════════

  group('zamanlama köprüsü', () {
    late final String js = _oku('functions/index.js');

    test('köprü var ve 15 dakikada bir koşuyor', () {
      expect(js, contains('sosyalKuyrukTetigi'));
      expect(js, contains("schedule: '7,22,37,52 * * * *'"));
    });

    test('belirteç SECRET MANAGER\'da, kaynakta değil', () {
      // `tarim_app` HERKESE AÇIK bir depo. Buraya yazılan bir GitHub
      // belirteci yayımlanmış sayılır.
      expect(js, contains("secrets: ['GITHUB_ACTIONS_BELIRTECI']"));
      expect(js, contains('process.env.GITHUB_ACTIONS_BELIRTECI'));
      final cfg = _oku('functions/config.js');
      expect(cfg, isNot(contains('GITHUB')),
          reason: 'belirteç açık depodaki config.js\'e yazılmamalı');
      // Kaynakta gerçek bir GitHub belirtecinin izi olmamalı.
      expect(RegExp(r'gh[pousr]_[A-Za-z0-9]{20,}').hasMatch(js), isFalse,
          reason: 'kaynakta çıplak GitHub belirteci var');
      expect(RegExp(r'github_pat_[A-Za-z0-9_]{20,}').hasMatch(js), isFalse,
          reason: 'kaynakta çıplak GitHub belirteci var');
    });

    test('`workflow_dispatch` ucu, `schedule` değil', () {
      // Gecikip düşen şey yalnız `schedule:`; elle tetikleme anında koşuyor.
      expect(js, contains('/dispatches'));
      expect(js, contains("JSON.stringify({ ref: 'main' })"),
          reason: 'zamanlama yalnız varsayılan daldan anlamlı');
    });

    test('belirteç yoksa GÜRÜLTÜYLE düşüyor', () {
      expect(js, contains('GITHUB_ACTIONS_BELIRTECI sırrı yok'),
          reason: 'sır eksikse sessizce hiçbir şey yapmamalı');
    });

    test('kapı okunamazsa yine tetikliyor', () {
      // Yanılmanın iki yönü eşit değil: boşuna koşu bir dakika Actions
      // süresi, kaçırılan koşu gitmeyen bir gönderi.
      expect(js, contains('kapı okunamadı, yine de tetikleniyor'));
    });

    test('204 başarı sayılıyor', () {
      // GitHub başarıda 204 döndürüyor, gövde YOK. `res.ok` kontrolü
      // doğru çalışır ama 200 beklemek bu ucu her seferinde hata sayardı.
      expect(js, contains('yanit.status === 204'));
    });
  });

  group('kuyruk kapısı', () {
    late final String sql =
        _oku('supabase/migrations/20261203233000_sosyal_kuyruk_tetigi.sql');

    test('tek boolean döndürüyor, içerik sızdırmıyor', () {
      expect(sql, contains('returns boolean'));
      expect(sql, contains('security definer'));
      expect(sql, contains('select exists ('));
      expect(sql, isNot(contains('returns setof')),
          reason: 'kapı satır döndürmemeli');
    });

    test('anon çağırabiliyor', () {
      // Köprü Cloud Function; elinde yalnız anon anahtarı var ve
      // `sosyal_gonderiler` ona kapalı (ölçüldü).
      expect(sql, contains('grant execute on function '
          'public.sosyal_kuyrukta_is_var() to anon'));
    });

    test('tavana takılan satır kapıyı AÇIK tutmuyor', () {
      expect(sql, contains('planlanan <= now()'),
          reason: 'bu filtre olmadan tavanı dolmuş tek satır gün boyu '
              'boşuna koşu tetikler');
    });
  });

  group('tavan ertelemesi', () {
    const yol = '/Users/BURHAN/tarim_ai_pipeline/sosyal_kuyrugu_bosalt.py';

    test('tavan dolunca satır ERTELENİYOR, iptal edilmiyor', () {
      if (!File(yol).existsSync()) {
        markTestSkipped('hat deposu bu makinede yok');
        return;
      }
      final py = File(yol).readAsStringSync();
      expect(py, contains('def tavan_bosalma_ani'));
      expect(py, contains('def tavani_ertele'));
      // Tavan KAYAN 24 saat; "yarın sabah" yanlış cevap.
      expect(py, contains('timedelta(hours=24)'));
      // PostgREST'in varsayılanı AZALAN: en eskiyi isterken açıkça yazmak
      // şart, yoksa erteleme 24 saat ileriye kayar.
      expect(py, contains('.order("gonderildi_at", desc=False)'));
      // İleride planlanmış satırı geri çekmemeli.
      expect(py, contains('.lt("planlanan", an)'));
    });
  });
}
