import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
      final s = g({'mecra': 'instagram', 'dis_kimlik': '178000111'});
      expect(s.adres, 'https://www.instagram.com/tarimportali/');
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
}
