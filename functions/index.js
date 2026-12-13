// ═══════════════════════════════════════════════════════════════════════════
//  Sosyal önizleme (Open Graph) ve sitemap üreticisi
//
//  WhatsApp, X, Facebook, LinkedIn botları JavaScript ÇALIŞTIRMAZ. Flutter web
//  uygulaması tüm içeriği istemcide ürettiği için bu botlar `web/index.html`in
//  ham hâlini görüyor: her haber için aynı jenerik başlık, görsel yok. Paylaşılan
//  bağlantı çıplak URL olarak görünüyor.
//
//  Buradaki `ogRenderer`, Hosting rewrite'ı üzerinden `/haber/**` isteklerini
//  karşılar; haberi Supabase'ten çekip kabuk HTML'in <head>'ine haberin kendi
//  başlığını, açıklamasını ve görselini yazar.
//
//  ── Neden bot tespiti yok ────────────────────────────────────────────────
//  Aynı HTML hem bota hem insana dönüyor. User-Agent'a bakıp farklı içerik
//  sunmak (cloaking) Google tarafından cezalandırılabilir, ayrıca bot listesi
//  sürekli eskir. İnsan tarafında bir kayıp da yok: `flutter_bootstrap.js`
//  yerinde durduğu için uygulama normal açılır, yalnızca <head> zenginleşmiştir.
//
//  ── Neden her hatada 200 ─────────────────────────────────────────────────
//  Supabase erişilemezse, haber bulunamazsa veya beklenmedik bir istisna
//  oluşursa değiştirilmemiş kabuk 200 ile döner. Bu fonksiyon paylaşım kartını
//  zenginleştiren bir katman; çöktüğünde sitenin haber sayfalarını erişilemez
//  hâle getirmemeli.
// ═══════════════════════════════════════════════════════════════════════════

import { readFileSync } from 'node:fs';
import { onRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { initializeApp } from 'firebase-admin/app';
import { getMessaging } from 'firebase-admin/messaging';

// Başlatma BİLEREK modül tepesinde değil.
//
// `initializeApp()` kimlik bilgisi arar; makinede kimlik yoksa GCP metadata
// sunucusuna uzanır ve orada asılı kalır. Firebase CLI dağıtım öncesi bu
// modülü YEREL makinede yükleyip dışa verilenleri okuduğu için, o asılı soket
// dağıtımı da asıyordu: "Cannot determine backend specification. Timeout after
// 120000". Ölçtük — modül 13 sn'de yükleniyor ve geriye 2 açık soket bırakıyordu.
//
// Tembel başlatmayla yükleme yan etkisiz oluyor; bağlantı yalnızca bildirim
// gönderilirken, yani Google altyapısında kurulanıyor.
let _app = null;

function mesajlasma() {
  if (!_app) _app = initializeApp();
  return getMessaging(_app);
}

import {
  FALLBACK_IMAGE,
  INDEXNOW_KEY,
  REGION,
  SITE_NAME,
  SITE_ORIGIN,
  SUPABASE_ANON_KEY,
  SUPABASE_TIMEOUT_MS,
  SUPABASE_URL,
} from './config.js';

// ─── Kabuk HTML ────────────────────────────────────────────────────────────
/// `web/index.html` içindeki bu iki işaret arasındaki her şey değiştirilir.
/// Düzenli ifadeyle `<head>` içinde etiket avlamak yerine açık bir sınır
/// kullanmak, index.html değiştiğinde sessizce bozulmayı önler.
const MARKER_START = '<!-- SOCIAL_META_START -->';

/// İL SAYFALARI · vitrin süzgeci. `il_gorunum = 'il'` olan haber yalnız il
/// sayfasında görünür: kategori, hafta, RSS ve özet bildirimlerine girmez.
/// Sitemap ve IndexNow süzülmüyor — haber sayfasının kendisi aranabilir.
const VITRIN = '&il_gorunum=neq.il';
const MARKER_END = '<!-- SOCIAL_META_END -->';

/// `web/index.html` GÖVDESİNDEKİ ikinci işaret çifti (§19.2). Meta işaretleri
/// `<head>` içinde; bunlar `<body>` içinde ve aralarına haberin TAM METNİ
/// yazılıyor. İkisi ayrı olmak zorunda: CanvasKit metni tuvale piksel olarak
/// çiziyor, DOM'da sıfır karakter kalıyor (§19.1) — arama motoru ve ekran
/// okuyucu yalnızca buradan okuyor.
const SSR_START = '<!-- SSR_CONTENT_START -->';
const SSR_END = '<!-- SSR_CONTENT_END -->';

const MONTHS_EN = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Okunur tarih. TR "2 Kasım 2026", EN "November 2, 2026".
///
/// Saat dilimi +03:00'e çekiliyor: UTC 21:30'da yayımlanan bir haber ham
/// UTC'den okunursa Türkiye'de ertesi gün olmasına rağmen bir önceki günün
/// tarihini gösterirdi.
function tarihEtiketi(iso, isEn) {
  if (!iso) return '';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '';
  const y = new Date(d.getTime() + ISO_TZ_MS);
  const gun = y.getUTCDate();
  const ay = y.getUTCMonth();
  const yil = y.getUTCFullYear();
  return isEn
    ? `${MONTHS_EN[ay]} ${gun}, ${yil}`
    : `${gun} ${MONTHS_TR[ay]} ${yil}`;
}

/// Künyedeki bir yayının adresi: yalnız http(s). Değilse null — bağlantı
/// hiç yazılmıyor.
function kunyeAdresi(raw) {
  try {
    const u = new URL(String(raw ?? '').trim());
    return u.protocol === 'http:' || u.protocol === 'https:' ? u.toString() : null;
  } catch {
    return null;
  }
}

/// "8 Aralık 2026, 22.36" — kaynağın saati Türkiye saatiyle. `saat_kesin`
/// false ise (il müdürlükleri yalnız günü veriyor) yalnız tarih.
function kunyeZamani(k, isEn) {
  const gun = tarihEtiketi(k.zaman, isEn);
  if (!gun || !k.saat_kesin) return gun;
  const y = new Date(new Date(k.zaman).getTime() + ISO_TZ_MS);
  const ss = String(y.getUTCHours()).padStart(2, '0');
  const dd = String(y.getUTCMinutes()).padStart(2, '0');
  return isEn ? `${gun}, ${ss}:${dd}` : `${gun}, ${ss}.${dd}`;
}

/// Haber künyesi (Faz 3): kaynak ve aynı haberi veren öteki yayınlar.
///
/// Veri `haber_kunyesi(p_id)` işlevinden (supabase/migrations/
/// 20261210120000_haber_kunyesi.sql). Kaynak kaydı 8 Aralık 2026'da başladı;
/// daha eski haberde işlev kaynak döndürmüyor ve künye haberin kendi
/// satırından kuruluyor — uygulamadaki `HaberKunyesi.yedekle` ile aynı kural.
/// İşleve ulaşılamazsa da aynı yedek: künye eksik çıkar, sayfa düşmez.
///
/// Düzeltme akışı (Faz 3, 20261210200000_duzeltme_akisi.sql): habere
/// düşülmüş tarihli düzeltme notları künyenin başında, okurun hata
/// bildireceği adres sonunda. Uygulamadaki künye kartıyla aynı düzen.
const ILETISIM_EPOSTA = 'iletisim@tarimportali.net';

function kunyeBloku(kunye, article, isEn) {
  const notlar = (kunye && Array.isArray(kunye.duzeltmeler) ? kunye.duzeltmeler : [])
    .map((d) => {
      if (!d || !d.zaman) return null;
      const metin = String((isEn && d.aciklama_en) || d.aciklama || '').trim();
      return metin ? { zaman: d.zaman, metin } : null;
    })
    .filter(Boolean);
  const duzeltme = notlar.length
    ? `<h2>${isEn ? 'Correction' : 'Düzeltme'}</h2>` +
      notlar
        .map(
          (d) =>
            `<p><time datetime="${escapeHtml(d.zaman)}">` +
            `${escapeHtml(kunyeZamani({ zaman: d.zaman, saat_kesin: true }, isEn))}</time>` +
            ` · ${escapeHtml(d.metin)}</p>`,
        )
        .join('')
    : '';
  const icerik = kaynakKunyesi(kunye, article, isEn);
  if (!duzeltme && !icerik) return '';
  const adres = `${SITE_ORIGIN}/haber/${article.id}`;
  const posta =
    `mailto:${ILETISIM_EPOSTA}?subject=${encodeURIComponent(isEn ? 'Correction request' : 'Düzeltme talebi')}` +
    `&body=${encodeURIComponent(`${isEn ? 'Article' : 'Haber'}: ${adres}\n\n`)}`;
  const bildir =
    `<p>${isEn ? 'Spotted an error in this article? Write to' : 'Bu haberde bir hata gördüyseniz yazın:'} ` +
    `<a href="${escapeHtml(posta)}">${ILETISIM_EPOSTA}</a></p>`;
  return `<section class="kunye">${duzeltme}${icerik}${bildir}</section>`;
}

// Birincil kaynak işareti (Faz 3, 13 Ara 2026). Kuralın asıl yeri
// veritabanı: kaynak_birincil_mi (20261213190000_birincil_kaynak.sql); bu
// kopya raw_items'ı olmayan eski haberin künyesi için. Uygulamadaki kopya
// lib/core/utils/birincil_kaynak.dart; üçü test/veri/birincil_vektorleri.json
// ile sınanıyor.
const BIRINCIL_ALAN = new RegExp(
  '((^|\\.)gov(\\.[a-z]{2})?|\\.gob\\.[a-z]{2}|\\.gouv\\.[a-z]{2}|\\.gc\\.ca|\\.go\\.[a-z]{2}' +
  '|\\.bel\\.tr|\\.edu(\\.[a-z]{2})?|\\.ac\\.[a-z]{2}|\\.int|(^|\\.)europa\\.eu' +
  '|(^|\\.)(un|fao|wfp|ifad|oecd|worldbank|imf|wto|cgiar|ifpri|unep|undp|wmo|iea|amis-outlook)\\.org' +
  '|(^|\\.)(tzob|tobb|zmo|tarimkredi)\\.org\\.tr|(^|\\.)[a-z]{1,6}tb\\.org\\.tr|(^|\\.)[a-z]+borsasi\\.org\\.tr' +
  '|(^|\\.)(turib|pankobirlik)\\.com\\.tr' +
  '|(^|\\.)(nature\\.com|science\\.org|sciencedirect\\.com|cell\\.com|pnas\\.org|frontiersin\\.org' +
  '|mdpi\\.com|springer\\.com|wiley\\.com|plos\\.org|tandfonline\\.com|oup\\.com|biorxiv\\.org))$',
);

function birincilKaynakMi(url) {
  const m = /^https?:\/\/(?:www\.)?([^/:?#]+)/i.exec(String(url || ''));
  return m ? BIRINCIL_ALAN.test(m[1].toLowerCase()) : false;
}

/// Künyenin kaynak kısmı (bölüm sarmalı olmadan).
function kaynakKunyesi(kunye, article, isEn) {
  const satir = (k) => {
    const url = kunyeAdresi(k.url);
    const ad = String(k.ad ?? '').trim();
    if (!url || !ad) return null;
    const birincil = k.birincil === true || k.resmi === true;
    const ek = [kunyeZamani(k, isEn), birincil ? (isEn ? 'primary source' : 'birincil kaynak') : '']
      .filter(Boolean)
      .map(escapeHtml)
      .join(' · ');
    const baslik = String(k.baslik ?? '').trim();
    return { url, ad, ek, baslik };
  };

  const digerleri = (kunye && Array.isArray(kunye.digerleri) ? kunye.digerleri : [])
    .map(satir)
    .filter(Boolean);
  const liste = () =>
    '<ul>' +
    digerleri
      .map(
        (d) =>
          `<li><a href="${escapeHtml(d.url)}" rel="noopener">${escapeHtml(d.ad)}</a>` +
          `${d.ek ? ` · ${d.ek}` : ''}${d.baslik ? `: ${escapeHtml(d.baslik)}` : ''}</li>`,
      )
      .join('') +
    '</ul>';

  // Haber türleri (Faz 3, 20261210160000_haber_turleri.sql): tarihli ek
  // almış haberde güncelleme anı; derlemede tek kaynak yok, derlenen
  // kaynakların hepsi listelenir.
  const guncelleme = kunye && kunye.guncellendi
    ? `<p>${isEn ? 'Updated' : 'Güncellendi'}: <time datetime="${escapeHtml(kunye.guncellendi)}">` +
      `${escapeHtml(kunyeZamani({ zaman: kunye.guncellendi, saat_kesin: true }, isEn))}</time></p>`
    : '';
  if (kunye && kunye.tur === 'derleme' && !kunye.kaynak && digerleri.length) {
    return (
      guncelleme +
      `<h2>${isEn ? 'Compiled from' : 'Derlenen kaynaklar'}</h2>` +
      `<p>${isEn
        ? `This roundup brings together reports from ${digerleri.length} outlets.`
        : `Bu haber ${digerleri.length} yayının haberlerinden derlendi.`}</p>` +
      liste()
    );
  }

  let ana = kunye && kunye.kaynak ? satir(kunye.kaynak) : null;
  if (!ana) {
    const url = kunyeAdresi(article.source_url);
    if (!url) return '';
    const ad = (article.source_name ?? '').trim() || new URL(url).hostname.replace(/^www\./, '');
    ana = satir({
      ad,
      url,
      zaman: article.published_at ? `${article.published_at}T09:00:00Z` : null,
      saat_kesin: false,
      birincil: birincilKaynakMi(url),
    });
  }
  if (!ana) return '';

  const parcalar = [guncelleme, `<h2>${isEn ? 'Source' : 'Kaynak'}</h2>`];
  const anaBaglanti = escapeHtml(
    ana.baslik || (isEn ? 'Read the original' : 'Haberi kaynağında oku'),
  );
  parcalar.push(
    `<p><strong>${escapeHtml(ana.ad)}</strong>${ana.ek ? ` · ${ana.ek}` : ''}<br>` +
      `<a href="${escapeHtml(ana.url)}" rel="noopener">${anaBaglanti}</a></p>`,
  );

  if (digerleri.length) {
    parcalar.push(`<h3>${isEn ? 'Also reported by' : 'Aynı haberi verenler'}</h3>`);
    parcalar.push(liste());
  }
  return parcalar.join('');
}

/// Bir öznitelik değeri çalıştırılabilir şema taşıyor mu?
///
/// Değer, TARAYICININ gördüğü hâle getiriliyor: sayısal entity'ler çözülüyor
/// ve bütün boşluk/denetim karakterleri atılıyor. `java&#09;script:` ile
/// `  javascript:` bu geçişten sonra aynı dizeye iniyor.
const TEHLIKELI_SEMA = /^(?:javascript|vbscript|data):/i;

function semaTehlikeli(deger) {
  const cozulmus = String(deger)
    .replace(/&#x([0-9a-f]+);?/gi, (_, h) => String.fromCharCode(parseInt(h, 16)))
    .replace(/&#(\d+);?/g, (_, d) => String.fromCharCode(parseInt(d, 10)))
    .replace(/&(?:tab|newline|NewLine);/gi, ' ')
    .replace(/[\s\u0000-\u0020]/g, '');
  return TEHLIKELI_SEMA.test(cozulmus);
}

/// Gövde HTML'i sunucudan, KABUĞUN İÇİNE gömülü gidiyor; oraya sızacak bir
/// `<script>` sitenin kendi kökeninde çalışırdı (§19.4). Metin Supabase'ten
/// geliyor ve hat bir dil modeli içeriyor — "bizim verimiz, güvenlidir"
/// varsayımı burada geçerli değil.
///
/// Beyaz liste DEĞİL kara liste: beyaz liste `<table>`, `<figure>`,
/// `<blockquote>`, `.dsy-*` sınıfları (§39.1) gibi meşru yapıyı da düşürürdü
/// ve gövde arama motoruna yoksullaşmış giderdi. Tehlikeli olan kümesi
/// kapalı ve küçük.
function sanitizeHtml(html) {
  if (!html) return '';
  let s = String(html);

  // 1) Tehlikeli bloklar İÇERİĞİYLE BİRLİKTE gider. Yalnızca etiketi silmek
  //    `<script>alert(1)</script>` girdisinde gövdeye "alert(1)" metnini
  //    bırakırdı.
  s = s.replace(
    /<(script|style|iframe|object|embed|form|noscript|template|svg|math)\b[^>]*>[\s\S]*?<\/\1\s*>/gi,
    '',
  );
  // Kapanışı olmayan açılış da gider; aksi hâlde `<script src=…>` kalırdı.
  s = s.replace(
    /<\/?(script|style|iframe|object|embed|form|noscript|template|svg|math|base|link|meta)\b[^>]*>/gi,
    '',
  );

  // 2) Olay öznitelikleri. Üç tırnaklama biçimi de var: "…", '…' ve tırnaksız.
  s = s.replace(/\son[a-z]+\s*=\s*"[^"]*"/gi, '')
       .replace(/\son[a-z]+\s*=\s*'[^']*'/gi, '')
       .replace(/\son[a-z]+\s*=\s*[^\s>]+/gi, '');

  // 3) Çalıştırılabilir hedefler. Desenle aramak YETMİYOR: entity şema
  //    adının ORTASINDA olabiliyor (`java&#09;script:`) ve tarayıcı onu
  //    çözüp `javascript:` olarak okuyor. İlk sürüm yalnızca şemanın ÖNÜNDEKİ
  //    boşluk ve entity'leri atıyordu; sınama tam bu vektörü yakaladı.
  //    Bu yüzden önce değer ÇÖZÜLÜYOR, sonra şema sınanıyor.
  s = s.replace(
    /\s(?:href|src|xlink:href|action|data)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))/gi,
    (tam, q2, q1, nq) => (semaTehlikeli(q2 ?? q1 ?? nq ?? '') ? '' : tam),
  );

  // 4) `srcdoc` ve `formaction` şemasız hâlleriyle de tehlikeli.
  s = s.replace(/\s(?:srcdoc|formaction)\s*=\s*("[^"]*"|'[^']*'|[^\s>]+)/gi, '');

  return s;
}

/// Tarayıcı botu için bağlantı iskeleti. §19.1'in teşhisi yalnızca metin
/// değildi: "hiç link olmadığı için tarayıcı siteye girip hiçbir yere
/// gidemiyordu". Bu blok her SSR sayfasının sonunda duruyor.
///
/// Etiketler Türkçe yol adından türetiliyor ve İKİ DİLDE DE aynı: bu bir
/// okuma metni değil, tarayıcıya verilen bir yol haritası.
const NAV_KATEGORILER = [
  'turkiye', 'dunya', 'tarim-bilim', 'hayvancilik', 'bitkisel-uretim', 'ekonomi',
];

function navBloku() {
  const yollar = [
    ...STATIC_ROUTES.map((r) => r.path),
    ...NAV_KATEGORILER.map((s) => `/kategori/${s}`),
  ];
  const ogeler = yollar.map((p) => {
    const etiket = p === '/' ? 'Ana sayfa' : p.slice(1).replaceAll('-', ' ');
    return `<li><a href="${escapeHtml(SITE_ORIGIN + p)}">${escapeHtml(etiket)}</a></li>`;
  });
  return `<nav aria-label="Site haritası"><ul>${ogeler.join('')}</ul></nav>`;
}

/// Gövde işaretlerinin arasını doldurur. İşaret yoksa kabuk olduğu gibi
/// döner — `inject` ile aynı gerekçe: bozuk HTML üretmektense
/// zenginleştirmeden vazgeçmek yeğdir.
///
/// Okuyucu bunu GÖRMÜYOR: `web/index.html` içindeki `hide()` bloğu Flutter
/// ilk kareyi çizer çizmez `#ssr-content` düğümünü DOM'dan siliyor (§19.3).
/// Silme şart — bırakılırsa ekran okuyucu aynı haberi iki kez okur.
function injectSsr(shell, body) {
  const start = shell.indexOf(SSR_START);
  const end = shell.indexOf(SSR_END);
  if (start === -1 || end === -1 || end < start) return shell;
  return shell.slice(0, start) + SSR_START + body + SSR_END + shell.slice(end + SSR_END.length);
}

/// `shell.html` bulunamazsa kullanılan asgari kabuk. Flutter'ın açılması için
/// gereken tek şey `<base>` ve `flutter_bootstrap.js`; ikisi de burada.
///
/// Bu yedek olmasaydı `readFileSync` modül yüklenirken istisna fırlatır ve
/// TÜM haber sayfaları 500 dönerdi. `deploy.sh` kullanılmadan yapılan bir
/// dağıtımın bedeli, jenerik paylaşım kartı olmalı; site kesintisi değil.
const MINIMAL_SHELL = `<!DOCTYPE html>
<html>
<head>
  <base href="/">
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  ${MARKER_START}
  <title>${SITE_NAME}</title>
  ${MARKER_END}
  <link rel="manifest" href="manifest.json">
</head>
<body>
${SSR_START}${SSR_END}
<script src="flutter_bootstrap.js" async></script></body>
</html>
`;

// `deploy.sh` bunu `build/web/index.html`den kopyalar; yani Flutter'ın ürettiği
// gerçek bootstrap etiketleriyle (sürüm damgalı script yolu dâhil) birebir aynı.
// Modül seviyesinde bir kez okunur: aynı örneğe gelen sonraki isteklerde disk
// erişimi olmaz.
const SHELL = (() => {
  try {
    return readFileSync(new URL('./shell.html', import.meta.url), 'utf8');
  } catch (err) {
    console.error('shell.html okunamadı — asgari kabuğa düşüldü.', err);
    return MINIMAL_SHELL;
  }
})();

/// Haber sayfası: tarayıcıda 5 dk, CDN'de 1 saat. `stale-while-revalidate`
/// sayesinde süre dolduğunda okuyucu beklemez; CDN eski kopyayı verip arka
/// planda yeniler. Soğuk başlatma böylece haber başına yalnızca ilk isteği
/// etkiler.
const ARTICLE_CACHE = 'public, max-age=300, s-maxage=3600, stale-while-revalidate=86400';

// ─── Yardımcılar ───────────────────────────────────────────────────────────

/// Meta `content` niteliğine girecek her metin buradan geçmek ZORUNDA.
/// Supabase'teki bir başlık `"><script>` içeriyorsa kaçış yapılmadan
/// yazıldığında sayfaya betik enjekte edilebilir.
function escapeHtml(value) {
  return String(value ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

/// HTML gövdesinden düz metin çıkarır: etiketler atılır, varlıklar çözülür,
/// ardışık boşluklar tek boşluğa iner. Açıklama alanı `summary` boşsa
/// `content`ten üretiliyor ve `content` HTML içeriyor.
function toPlainText(html) {
  return String(html ?? '')
    .replace(/<script[\s\S]*?<\/script>/gi, ' ')
    .replace(/<style[\s\S]*?<\/style>/gi, ' ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&lt;/gi, '<')
    .replace(/&gt;/gi, '>')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;/gi, "'")
    .replace(/\s+/g, ' ')
    .trim();
}

/// Kelimenin ortasından kesmez: sınırı aşan metin son tam kelimeden sonra
/// kırpılıp "…" ile biter.
function truncate(text, limit) {
  const clean = String(text ?? '').trim();
  if (clean.length <= limit) return clean;

  const cut = clean.slice(0, limit);
  const lastSpace = cut.lastIndexOf(' ');
  // Boşluk yoksa (tek uzun kelime) sert kesim tek seçenek.
  const base = lastSpace > limit * 0.6 ? cut.slice(0, lastSpace) : cut;
  return `${base.replace(/[.,;:\-–—\s]+$/, '')}…`;
}

/// `og:image` mutlak bir http(s) adresi olmak zorunda; göreli yol veya bozuk
/// bir değer verildiğinde botlar kartı görselsiz gösterir. Geçersizse yedek
/// görsele düşmek, kırık bir bağlantı yollamaktan iyi.
function safeImageUrl(raw) {
  const value = String(raw ?? '').trim();
  if (!value) return FALLBACK_IMAGE;
  try {
    const parsed = new URL(value);
    if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') return FALLBACK_IMAGE;
    return parsed.toString();
  } catch {
    return FALLBACK_IMAGE;
  }
}

// ─── Paylaşım görseli hakkında ─────────────────────────────────────────────
//
// Burada görsele hiçbir şey YAPMIYORUZ; `image_url` ne ise `og:image` o.
// Kasıtlı: ölçü işi hattın yükleme adımında, depodaki dosyanın kendisinde
// hallediliyor (`src/utils/image_storage.py::normalize_for_social`). Her dosya
// 1200×630 JPEG ve 300 KB altında duruyor.
//
// Bir ara bunu okuma anında, Supabase'in dönüştürme uçnoktasıyla
// (`/storage/v1/render/image/...`) çözmüştük. Geri aldık, iki yerden sızıyordu:
//
//   1. İçerik pazarlığı yapıyor. `Accept: image/webp` gönderen bir bota aynı
//      adresten WebP dönüyor — WhatsApp'ta desteği istikrarsız olan, kaçmaya
//      çalıştığımız formatın ta kendisi.
//   2. Formatı zorlayamıyoruz. `format=jpeg` 400 veriyor, `format=origin` ise
//      PNG kaynakta 1 MB döndürüyor; Meta'nın 600 KB sınırının üstü.
//
// Ölçü depoda sabitlenince önizlemenin ne bota, ne başlığa, ne de ücretli bir
// özelliğin faturada durmasına bağlı kalıyor.

/// Supabase'teki `id` sütunu uuid. Biçime uymayan bir değerle sorgu atmak
/// PostgREST'ten 400 döndürür — boşuna gidiş dönüş yapmadan eleriz.
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

// ─── ISO hafta ─────────────────────────────────────────────────────────────
//
// `lib/core/utils/iso_week.dart` ile BİREBİR aynı kuralı uygular. İki taraf
// aynı yedi günü göstermek zorunda: haftalık bildirim burada bir slug üretiyor,
// uygulama onu çözüp veriyi kendisi çekiyor. Bir gün kayma, bildirimin işaret
// ettiği haberin sayfada HİÇ olmaması demek.
//
// Hafta sınırları İstanbul duvar saatinde (Pazartesi 00:00) çizilir; ofset
// sabit +03:00 — Türkiye 2016'dan beri yaz saati uygulamıyor. Değişirse iki
// dosya birlikte güncellenmeli.
const ISO_TZ_MS = 3 * 3600 * 1000;
const DAY_MS = 86400000;

/// Verilen anın ait olduğu ISO haftası: `{ year, week }`.
///
/// Kural: bir tarihin haftası, o haftanın PERŞEMBESİNİN düştüğü yılın
/// haftasıdır. Yıl sınırındaki tuhaflıkları tek başına bu çözer.
function isoWeekOf(instant) {
  const local = new Date(instant.getTime() + ISO_TZ_MS);
  const day = Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate());
  // getUTCDay(): Pazar 0 … Cumartesi 6. ISO'da Pazartesi 1 … Pazar 7.
  const weekday = new Date(day).getUTCDay() || 7;
  const thursday = new Date(day + (4 - weekday) * DAY_MS);
  const jan1 = Date.UTC(thursday.getUTCFullYear(), 0, 1);
  return {
    year: thursday.getUTCFullYear(),
    week: Math.floor((thursday.getTime() - jan1) / (7 * DAY_MS)) + 1,
  };
}

/// Haftanın başladığı ve bittiği an (UTC `Date`). Bitiş bir SONRAKİ Pazartesi
/// 00:00 — sorgularda `<` ile kullanılır.
///
/// 4 Ocak her zaman 1. haftadadır; yılın ilk Pazartesi'si oradan geriye
/// sayılarak bulunur.
function isoWeekRange({ year, week }) {
  const jan4 = Date.UTC(year, 0, 4);
  const jan4Weekday = new Date(jan4).getUTCDay() || 7;
  const firstMonday = jan4 - (jan4Weekday - 1) * DAY_MS;
  const start = firstMonday + (week - 1) * 7 * DAY_MS - ISO_TZ_MS;
  return { start: new Date(start), end: new Date(start + 7 * DAY_MS) };
}

/// `2026-W33`.
function isoWeekSlug({ year, week }) {
  return `${year}-W${String(week).padStart(2, '0')}`;
}

/// `2026-W33` → `{ year, week }`. Geçersizse `null`.
///
/// Hafta numarasının o yıl için gerçekten var olduğu da doğrulanıyor: 28 Aralık
/// her zaman yılın son haftasına düşer, üst sınır oradan okunuyor.
function parseIsoWeekSlug(raw) {
  const match = /^(\d{4})-W(\d{1,2})$/.exec(String(raw ?? '').trim().toUpperCase());
  if (!match) return null;
  const year = Number(match[1]);
  const week = Number(match[2]);
  if (year < 2000 || year > 2999 || week < 1) return null;
  const lastWeek = isoWeekOf(new Date(Date.UTC(year, 11, 28, 12))).week;
  if (week > lastWeek) return null;
  return { year, week };
}

const MONTHS_TR = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];

/// "10 – 16 Ağustos 2026" / "28 Aralık 2026 – 3 Ocak 2027".
/// Türkçe biçim; sayfanın kendisi iki dilli ama paylaşım kartı `og:locale`
/// gereği tek dil olmak zorunda ve o dil tr_TR.
function isoWeekLabel(week) {
  const { start } = isoWeekRange(week);
  const a = new Date(start.getTime() + ISO_TZ_MS);
  const b = new Date(a.getTime() + 6 * DAY_MS);

  const sameYear = a.getUTCFullYear() === b.getUTCFullYear();
  const sameMonth = sameYear && a.getUTCMonth() === b.getUTCMonth();

  const first = sameMonth
    ? `${a.getUTCDate()}`
    : `${a.getUTCDate()} ${MONTHS_TR[a.getUTCMonth()]}` +
      (sameYear ? '' : ` ${a.getUTCFullYear()}`);

  return `${first} – ${b.getUTCDate()} ${MONTHS_TR[b.getUTCMonth()]} ${b.getUTCFullYear()}`;
}

/// Supabase REST çağrısı. Zaman aşımı `AbortController` ile; aşılırsa istisna
/// fırlar ve çağıran taraf etiketsiz kabuğa düşer.
async function supabaseGet(query, timeoutMs = SUPABASE_TIMEOUT_MS) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const res = await fetch(`${SUPABASE_URL}/rest/v1/${query}`, {
      headers: {
        apikey: SUPABASE_ANON_KEY,
        Authorization: `Bearer ${SUPABASE_ANON_KEY}`,
        Accept: 'application/json',
      },
      signal: controller.signal,
    });
    if (!res.ok) throw new Error(`Supabase ${res.status}`);
    return await res.json();
  } finally {
    clearTimeout(timer);
  }
}

/// Supabase'e ulaşılamadığında verilen cevap.
///
/// NEDEN 200 DEĞİL. Hata yolunda 200 dönmek tarayıcı botuna "bu adresin
/// içeriği budur" demek: haberin yerine jenerik kabuk indeksleniyor, sosyal
/// platformlar da jenerik `og:` etiketlerini adres başına önbelleğe alıyor.
/// 10 Kasım 2026'da Supabase projesi kota aşımından kısıtlandı (REST, Auth,
/// Storage — her uç 402) ve portal her haber adresine 200 + jenerik kabuk
/// döndürdü. Ölçüldü: `og:title` "Tarım Portalı - Tarımın Doğru Adresi",
/// `og:image` genel sosyal önizleme.
///
/// 503 + `Retry-After` "geçici olarak erişilemiyor" demek: Google indeksteki
/// doğru hâli KORUYOR ve sonra tekrar geliyor. Geçici yokluk geri
/// dönülebilir; indeksin yanlış içerikle üzerine yazılması daha zor
/// toparlanıyor.
///
/// GÖVDE AYNEN GÖNDERİLİYOR. Durum kodu tarayıcının gövdeyi çizmesini
/// engellemiyor: Flutter normal açılıyor, siteye giren insan için hiçbir şey
/// değişmiyor. Değişen tek şey botlara verilen cevap. Bu yüzden
/// User-Agent'a bakıp bota ayrı içerik sunmaya da gerek yok (o cloaking
/// sınırına girerdi).
///
/// `no-store` ŞART. Hata yolu, işleyicinin başındaki `Cache-Control`
/// başlığını miras alıyordu (`s-maxage=3600, stale-while-revalidate=86400`)
/// ve canlıda `x-cache: HIT` ölçüldü — yani jenerik sayfa adres başına bir
/// saat önbellekte tutuluyor, bir güne kadar bayat servis ediliyordu.
/// Onsuz CDN 503'ü de önbelleğe alır ve Supabase döndükten sonra bir saat
/// daha kapalıymış gibi davranırdı; düzeltme işi daha kötü yapardı.
function kesinti(res, govde) {
  res.set('Cache-Control', 'no-store');
  res.set('Retry-After', '3600');
  res.status(503).send(govde);
}

/// Supabase RPC (POST /rest/v1/rpc/<ad>). Yazma gerektiren işler buradan
/// geçiyor: anon rolüne tablo üzerinde UPDATE yetkisi vermek yerine
/// SECURITY DEFINER fonksiyonu çağırıyoruz.
async function supabaseRpc(name, args = {}, timeoutMs = SUPABASE_TIMEOUT_MS) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const res = await fetch(`${SUPABASE_URL}/rest/v1/rpc/${name}`, {
      method: 'POST',
      headers: {
        apikey: SUPABASE_ANON_KEY,
        Authorization: `Bearer ${SUPABASE_ANON_KEY}`,
        Accept: 'application/json',
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(args),
      signal: controller.signal,
    });
    if (!res.ok) throw new Error(`Supabase RPC ${name} ${res.status}`);
    return await res.json();
  } finally {
    clearTimeout(timer);
  }
}

// ─── Meta blok üretimi ─────────────────────────────────────────────────────

/// `documentTitle` sekmede ve arama sonucunda görünen başlık — marka adını
/// içerir. `title` ise paylaşım kartındaki başlık ve marka adı İÇERMEZ:
/// `og:site_name` zaten ayrı bir alan, ikisini birleştirmek kartta markanın
/// iki kez okunmasına yol açar.
// ── Grafik ve tablo (§19.8) ─────────────────────────────────────────────────
//
// **Sorun.** Haber grafikleri yalnızca TUVALE çiziliyordu. Flutter Web
// CanvasKit'te metin bir DOM düğümü değil, boyanmış piksel; SSR çıktısında
// `chart_data`dan tek karakter geçmiyordu. Ölçüm: 417 tablonun bütün
// hücreleri ve 265 büyük rakam arama motoruna görünmez, ekran okuyucuya
// okunmaz, kopyalanamaz durumdaydı. Haberin en özgün kısmı — başka hiçbir
// yerde olmayan derlenmiş veri — dizine hiç girmiyordu.
//
// **Çözüm.** Aynı veri `<table>` ve `<dl>` olarak SSR gövdesine de yazılıyor.
// Uygulama kabuğu yüklenince Flutter bu düğümleri değiştiriyor; tarayıcı
// botu ise JavaScript çalıştırmadan okuyor.

/// Rakamı Türkçe/İngilizce yazar. Dart tarafındaki `sayiYaz` ile AYNI kuralı
/// uyguluyor; ayrışırlarsa aynı haber iki yerde iki farklı sayı gösterir.
function sayiYaz(deger, isEn) {
  const sayi = typeof deger === 'number' ? deger : Number(String(deger).trim());
  if (!Number.isFinite(sayi)) return String(deger ?? '').trim();
  return new Intl.NumberFormat(isEn ? 'en-US' : 'tr-TR', {
    maximumFractionDigits: 1,
  }).format(sayi);
}

/// Rakam + birim. Yüzde işareti Türkçede ÖNDE (`%45`), İngilizcede arkada.
function birimliYaz(ham, birim, isEn) {
  const govde = sayiYaz(ham, isEn);
  const b = String(birim ?? '').trim();
  if (!govde || !b) return govde;
  if (b === '%') return isEn ? `${govde}%` : `%${govde}`;
  // Bölünmez boşluk (U+00A0) — Dart tarafındaki `birimliYaz` ile AYNI
  // karakter. Biri normal boşluk kullanırsa aynı rakam iki yerde iki
  // farklı dizge oluyor ve karşılaştırmalı sınama sessizce ayrışıyor.
  return `${govde}\u00A0${b}`;
}

/// `figures` dizisinden kaynak/dönem künyesi — Dart'taki `grafikKunyesi`nin
/// eşi. 1039 grafiğin 348'inde `subtitle` boş, 316'sında kaynak bu dizide.
function grafikKunyesi(figures, isEn) {
  if (!Array.isArray(figures) || figures.length === 0) return '';
  const kaynaklar = [];
  const donemler = [];
  for (const ham of figures) {
    if (!ham || typeof ham !== 'object') continue;
    const k = String(ham.source ?? '').trim();
    const d = String(ham.period ?? '').trim();
    if (k && !kaynaklar.includes(k)) kaynaklar.push(k);
    if (d && !donemler.includes(d)) donemler.push(d);
  }
  const parcalar = [];
  if (kaynaklar.length) {
    parcalar.push(`${isEn ? 'Source' : 'Kaynak'}: ${kaynaklar.join(', ')}`);
  }
  if (donemler.length === 1) {
    parcalar.push(`${isEn ? 'Period' : 'Dönem'}: ${donemler[0]}`);
  }
  return parcalar.join(' · ');
}

/// Tablonun sütunları — BÜTÜN satırların birleşimi, ilk görülme sırasında.
function sutunlariTopla(satirlar) {
  const s = [];
  for (const satir of satirlar) {
    if (!satir || typeof satir !== 'object') continue;
    for (const k of Object.keys(satir)) if (!s.includes(k)) s.push(k);
  }
  return s;
}

/// `chart_data`yı SSR gövdesine HTML olarak yazar.
///
/// `table` türü gerçek bir `<table>` oluyor — Google'ın tablo veri
/// anlayışının beklediği yapı. Diğer sekiz tür bir açıklama listesine
/// (`<dl>`) iniyor: etiket/değer çiftleri bir çubuk grafikte de aynı şey ve
/// `<dl>` bu ilişkiyi yapısal olarak söylüyor.
///
/// Dönen değer `{ html, metin }`: `metin` JSON-LD'deki `articleBody`ye
/// ekleniyor, yoksa yapılandırılmış veri gövdenin yarısını eksik bildiriyor.
function grafikBloku(chartData, figures, isEn) {
  if (!chartData || typeof chartData !== 'object') return { html: '', metin: '' };
  const satirlar = Array.isArray(chartData.data) ? chartData.data : [];
  if (satirlar.length === 0) return { html: '', metin: '' };

  const tur = String(chartData.type ?? 'bar');
  const baslik = String(chartData.title ?? '').trim();
  const altHam = String(chartData.subtitle ?? '').trim();
  const alt = altHam || grafikKunyesi(figures, isEn);
  const birim = String(chartData.unit ?? '');

  const metinler = [];
  if (baslik) metinler.push(baslik);
  if (alt) metinler.push(alt);

  let govde = '';
  if (tur === 'table') {
    const basliklar = sutunlariTopla(satirlar);
    if (basliklar.length === 0) return { html: '', metin: '' };
    const bas = basliklar
      .map((h) => `<th scope="col">${escapeHtml(h)}</th>`)
      .join('');
    const govdeSatirlari = satirlar
      .map((satir) => {
        const hucreler = basliklar.map((h) => {
          const deger = satir && typeof satir === 'object' ? satir[h] : undefined;
          return `<td>${escapeHtml(String(deger ?? ''))}</td>`;
        });
        metinler.push(
          basliklar
            .map((h) => {
              const d = satir && typeof satir === 'object' ? satir[h] : undefined;
              return `${h}: ${String(d ?? '')}`;
            })
            .join(', '),
        );
        return `<tr>${hucreler.join('')}</tr>`;
      })
      .join('');
    // `<caption>` başlığı tabloya BAĞLIYOR. Üstünde duran bir `<h3>` aynı
    // işi görmüyor: tarayıcı ikisi arasında ilişki kurmuyor.
    const kapsam = baslik
      ? `<caption>${escapeHtml(baslik)}${alt ? ` — ${escapeHtml(alt)}` : ''}</caption>`
      : '';
    govde = `<table>${kapsam}<thead><tr>${bas}</tr></thead><tbody>${govdeSatirlari}</tbody></table>`;
  } else {
    const ogeler = satirlar
      .map((item) => {
        if (!item || typeof item !== 'object') return '';
        const etiket = String(item.label ?? '').trim();
        const deger = birimliYaz(item.value, birim, isEn);
        const degisim = String(item.change ?? '').trim();
        if (!etiket && !deger) return '';
        metinler.push(
          `${etiket ? `${etiket}: ` : ''}${deger}${degisim ? ` (${degisim})` : ''}`,
        );
        return (
          `<dt>${escapeHtml(etiket)}</dt>` +
          `<dd>${escapeHtml(deger)}${degisim ? ` <span>${escapeHtml(degisim)}</span>` : ''}</dd>`
        );
      })
      .filter(Boolean)
      .join('');
    if (!ogeler) return { html: '', metin: '' };
    govde =
      (baslik ? `<h3>${escapeHtml(baslik)}</h3>` : '') +
      (alt ? `<p>${escapeHtml(alt)}</p>` : '') +
      `<dl>${ogeler}</dl>`;
  }

  // Künye tabloda `<caption>`a girdi; grafikte `<p>` olarak yazıldı. İki
  // yolda da bir kez yazılıyor.
  return {
    html: `<figure>${govde}</figure>`,
    metin: metinler.join('. '),
  };
}

function metaTags({
  title, documentTitle, description, image, url, publishedAt, type,
  // Varsayılanlar GERİYE DÖNÜK: weekRenderer ve dossierRenderer bu fonksiyonu
  // eski imzasıyla çağırıyor ve davranışları hiç değişmiyor.
  isEn = false,
  altTr = null,
  altEn = null,
}) {
  const lines = [
    MARKER_START,
    `  <title>${escapeHtml(documentTitle)}</title>`,
    `  <meta name="description" content="${escapeHtml(description)}">`,
    `  <link rel="canonical" href="${escapeHtml(url)}">`,
    // hreflang KARŞILIKLI olmak zorunda: tek yönlü bildirim Google tarafından
    // sessizce yok sayılıyor (§19.7). Üç satır İKİ sayfada da birebir aynı
    // basılıyor. `x-default` Türkçeye gidiyor.
    ...(altTr && altEn
      ? [
          `  <link rel="alternate" hreflang="tr" href="${escapeHtml(altTr)}">`,
          `  <link rel="alternate" hreflang="en" href="${escapeHtml(altEn)}">`,
          `  <link rel="alternate" hreflang="x-default" href="${escapeHtml(altTr)}">`,
        ]
      : []),
    '',
    `  <meta property="og:type" content="${type}">`,
    `  <meta property="og:site_name" content="${escapeHtml(SITE_NAME)}">`,
    `  <meta property="og:locale" content="${isEn ? 'en_US' : 'tr_TR'}">`,
    `  <meta property="og:title" content="${escapeHtml(title)}">`,
    `  <meta property="og:description" content="${escapeHtml(description)}">`,
    `  <meta property="og:url" content="${escapeHtml(url)}">`,
    `  <meta property="og:image" content="${escapeHtml(image)}">`,
    // Ölçüleri bildirmek bota görseli indirip incelemeden karar verme imkânı
    // veriyor; Facebook ve LinkedIn kartı ilk denemede büyük çiziyor.
    //
    // Sabit yazılabilmesinin tek dayanağı hattaki normalizasyon: her görsel
    // depoya 1200×630 JPEG olarak giriyor (`image_storage.normalize_for_social`),
    // görselsiz haberlere de aynı ölçüdeki `FALLBACK_IMAGE` veriliyor. O adım
    // kaldırılırsa buradaki üç satır yalan söylemeye başlar.
    `  <meta property="og:image:width" content="1200">`,
    `  <meta property="og:image:height" content="630">`,
    `  <meta property="og:image:type" content="image/jpeg">`,
    `  <meta property="og:image:alt" content="${escapeHtml(title)}">`,
  ];

  if (publishedAt) {
    lines.push(`  <meta property="article:published_time" content="${escapeHtml(publishedAt)}">`);
  }

  lines.push(
    '',
    '  <meta name="twitter:card" content="summary_large_image">',
    `  <meta name="twitter:title" content="${escapeHtml(title)}">`,
    `  <meta name="twitter:description" content="${escapeHtml(description)}">`,
    `  <meta name="twitter:image" content="${escapeHtml(image)}">`,
    MARKER_END,
  );

  return lines.join('\n');
}

/// Google'ın haber sonuçlarında başlık, tarih ve görseli doğru eşlemesi için
/// yapılandırılmış veri. `JSON.stringify` tırnak ve ters bölü kaçışını yapar;
/// `</script>` dizisini ayrıca kırmak gerekir, aksi hâlde betik bloğu erken
/// kapanır.
function jsonLd(article, url, title, description, image, isEn = false, bodyText = '') {
  const data = {
    '@context': 'https://schema.org',
    '@type': 'NewsArticle',
    headline: truncate(title, 110),
    description,
    image: [image],
    inLanguage: isEn ? 'en' : 'tr',
    // Gövdenin DÜZ METNİ. `<article>` zaten sayfada duruyor ama Google
    // yapılandırılmış veriyi ayrıca okuyor ve alıntı/öne çıkan sonuçlarda onu
    // kullanıyor. Boşsa alan HİÇ yazılmıyor: boş bir `articleBody`
    // "bu haberin metni yok" demek olurdu.
    articleBody: bodyText || undefined,
    datePublished: article.created_at ?? undefined,
    // Tarihli ek ya da düzeltme notu almış haberde en son anı (Faz 3;
    // künye işlevinden gelir, `article.guncellendi` olarak iliştirilir).
    dateModified: article.guncellendi ?? article.created_at ?? undefined,
    mainEntityOfPage: { '@type': 'WebPage', '@id': url },
    publisher: {
      '@type': 'Organization',
      name: SITE_NAME,
      logo: { '@type': 'ImageObject', url: FALLBACK_IMAGE },
    },
    author: {
      '@type': 'Organization',
      name: article.source_name?.trim() || SITE_NAME,
    },
  };
  // Haberin dayandığı yayın (künye). Yalnız http(s) adres; yoksa alan yok.
  const dayanak = kunyeAdresi(article.source_url);
  if (dayanak) data.isBasedOn = dayanak;

  // Ekmek kırıntısı AYRI bir blok. Tek diziye koymak da geçerli ama ayrı
  // tutmak, birinin bozulmasının ötekini düşürmesini engelliyor.
  const breadcrumb = {
    '@context': 'https://schema.org',
    '@type': 'BreadcrumbList',
    itemListElement: [
      {
        '@type': 'ListItem',
        position: 1,
        name: SITE_NAME,
        item: isEn ? `${SITE_ORIGIN}/en` : `${SITE_ORIGIN}/`,
      },
      { '@type': 'ListItem', position: 2, name: title, item: url },
    ],
  };

  const yaz = (o) => JSON.stringify(o).replaceAll('</', '<\\/');
  return (
    `<script type="application/ld+json">${yaz(data)}</script>` +
    `\n  <script type="application/ld+json">${yaz(breadcrumb)}</script>`
  );
}

/// İşaretli bloğu yenisiyle değiştirir. İşaretler bulunamazsa (birisi
/// `web/index.html`den silmişse) kabuk olduğu gibi döner — bozuk HTML
/// üretmektense zenginleştirmeden vazgeçmek yeğdir.
function inject(shell, block, extraHead = '') {
  const start = shell.indexOf(MARKER_START);
  const end = shell.indexOf(MARKER_END);
  if (start === -1 || end === -1 || end < start) return shell;

  return (
    shell.slice(0, start) +
    block +
    (extraHead ? `\n  ${extraHead}` : '') +
    shell.slice(end + MARKER_END.length)
  );
}

// ─── /haber/** ─────────────────────────────────────────────────────────────

export const ogRenderer = onRequest(
  { region: REGION, memory: '256MiB', maxInstances: 10, invoker: 'public' },
  async (req, res) => {
    res.set('Content-Type', 'text/html; charset=utf-8');
    res.set('Cache-Control', ARTICLE_CACHE);

    try {
      // Aynı fonksiyon İKİ DİLİ birden karşılıyor; ayrımı yol yapıyor
      // (`firebase.json` hem `/haber/**` hem `/en/haber/**` adresini buraya
      // yönlendiriyor). Desen `/enerji/...` gibi adreslere YANLIŞ eşleşmiyor:
      // `en`den sonra ya eğik çizgi ya yolun sonu aranıyor (§19.7).
      const isEn = /^\/en(\/|$)/.test(req.path);

      const id = req.path.split('/').filter(Boolean).pop() ?? '';
      if (!UUID_RE.test(id)) {
        res.status(200).send(SHELL);
        return;
      }

      // Künye haberle EŞZAMANLI soruluyor: sayfaya bekleme eklemiyor. İşlev
      // yalnız yayımlanmış haberin künyesini veriyor; düşerse `null` ve
      // künye haberin kendi satırından kuruluyor (`kunyeBloku`).
      const [rows, kunyeVerisi] = await Promise.all([
        supabaseGet(
          `articles?id=eq.${id}&select=id,title,title_en,summary,summary_en,spot,spot_en,` +
            // `status` ŞART. Aşağıdaki denetim buna bakıyor; sütun
            // çekilmezse denetim her haberi "yayında" sayar.
            `content,content_en,image_url,created_at,source_name,status,` +
            // Künye (Faz 3): kaynak kaydı olmayan eski haberde künye bu
            // ikisinden kuruluyor.
            `source_url,published_at,` +
            // Grafik kolonları §19.8 ile eklendi: bunlar gelmezse `grafikBloku`
            // her haberde boş döner ve tablo/rakam yine görünmez kalır.
            `chart_data,chart_data_en,figures&limit=1`,
        ),
        supabaseGet(`rpc/haber_kunyesi?p_id=${id}`).catch(() => null),
      ]);
      const article = Array.isArray(rows) ? rows[0] : null;
      // Son değişiklik anı: tarihli ek ya da düzeltme notu, hangisi sonsa.
      if (article && kunyeVerisi) {
        const anlar = [
          kunyeVerisi.guncellendi,
          ...(Array.isArray(kunyeVerisi.duzeltmeler)
            ? kunyeVerisi.duzeltmeler.map((d) => d && d.zaman)
            : []),
        ].filter((z) => z && !Number.isNaN(Date.parse(z)));
        if (anlar.length) {
          article.guncellendi = anlar.reduce((a, b) => (Date.parse(b) > Date.parse(a) ? b : a));
        }
      }

      // ── Yayında olmayan haber ────────────────────────────────────────
      //
      // İKİ ayrı sorun tek yerde kapanıyor.
      //
      // 1. YAYINDA OLMAYAN İÇERİK SUNULUYORDU. Sorgu `status` süzmüyordu;
      //    reddedilmiş ya da taslak bir haber `/haber/<id>` adresinde tam
      //    başlığı, özeti ve gövdesiyle sunuluyordu. Moderatörün elediği
      //    metin, adresi bilen herkese açıktı.
      //
      // 2. YUMUŞAK 404. Kaydı olmayan ya da yayından çekilmiş adres 200 ve
      //    ana sayfanın jenerik meta'sıyla dönüyordu. Ana sayfaya gömülü
      //    link listesi derleme anında donuyor; dağıtımdan SONRA yayından
      //    çekilen haberin adresi orada kalıyor ve tarayıcı onu "içeriği
      //    olmayan ama 200 dönen sayfa" diye görüyor.
      //
      // Kabuk YİNE gönderiliyor, yalnız 404 ile: Flutter normal açılıyor ve
      // kendi "bulunamadı" ekranını gösterebiliyor, tarayıcı ise doğru kodu
      // alıyor. Boş gövdeyle 404 dönmek uygulamayı hiç açmazdı.
      if (!article || article.status !== 'published') {
        res.status(404).send(SHELL);
        return;
      }

      const trUrl = `${SITE_ORIGIN}/haber/${article.id}`;
      const enUrl = `${SITE_ORIGIN}/en/haber/${article.id}`;
      const url = isEn ? enUrl : trUrl;

      // Çeviri eksikse TÜRKÇEYE düşülüyor: yarım çevrilmiş bir sayfa, hiç
      // açılmayan bir adresten iyi. Çeviri hattı başarısızlıkta bu alanları
      // NULL bırakıyor, yani bu yedek gerçekten devreye giriyor (§19.7).
      const sec = (en, tr) => (isEn ? ((en ?? '').trim() || tr) : tr);
      const hamBaslik = sec(article.title_en, article.title);
      const hamOzet =
        sec(article.summary_en, article.summary) || sec(article.spot_en, article.spot);
      const hamGovde = sec(article.content_en, article.content);

      // 90 karakter: Facebook ve X başlığı bu civarda kesiyor. Kendi sınırımızı
      // koyup kelime sınırında kırpmak, ortasından kesilmiş bir başlıktan iyi.
      const title = truncate(toPlainText(hamBaslik) || SITE_NAME, 90);
      const description =
        truncate(toPlainText(hamOzet) || toPlainText(hamGovde), 160) ||
        (isEn
          ? 'Agriculture, livestock and economy news from Türkiye.'
          : 'Türkiye tarım, hayvancılık ve ekonomi haberleri.');
      const image = safeImageUrl(article.image_url);

      const block = metaTags({
        title,
        documentTitle: `${title} | ${SITE_NAME}`,
        description,
        image,
        url,
        publishedAt: article.created_at,
        type: 'article',
        isEn,
        altTr: trUrl,
        altEn: enUrl,
      });

      // ── Gövde (§19.2) ────────────────────────────────────────────────────
      // Buraya kadar olan kısım yalnızca `<head>`i dolduruyordu ve haber başına
      // ~250 karakter ediyordu; haberler 2.000–8.000 karakter. Asıl metin
      // aşağıda, `<article>` olarak gidiyor.
      const govde = sanitizeHtml(hamGovde);
      const duzMetin = toPlainText(hamGovde);
      const tarih = tarihEtiketi(article.created_at, isEn);
      const kaynak = (article.source_name ?? '').trim();
      const ozet = toPlainText(hamOzet);

      const parcalar = [`<h1>${escapeHtml(title)}</h1>`];

      // Künye satırı: makine okunur `datetime` + insan okunur etiket. İkisi
      // ayrı olmak zorunda — Google tarihi `datetime` özniteliğinden alıyor.
      const kunye = [
        article.created_at
          ? `<time datetime="${escapeHtml(article.created_at)}">${escapeHtml(tarih)}</time>`
          : '',
        kaynak ? escapeHtml(kaynak) : '',
      ]
        .filter(Boolean)
        .join(' · ');
      if (kunye) parcalar.push(`<p>${kunye}</p>`);

      if (image) {
        // Ölçüler sabit yazılabiliyor çünkü her görsel depoya 1200×630 olarak
        // giriyor (`image_storage.normalize_for_social`) — og etiketleriyle
        // aynı dayanak.
        parcalar.push(
          `<img src="${escapeHtml(image)}" alt="${escapeHtml(title)}" width="1200" height="630">`,
        );
      }
      if (ozet) parcalar.push(`<p><strong>${escapeHtml(ozet)}</strong></p>`);
      if (govde) parcalar.push(govde);

      // Çeviri eksikse Türkçe grafiğe düşülüyor — gövdedeki `sec` ile aynı
      // kural. Yarım çevrilmiş bir tablo, hiç olmayandan iyi.
      const hamGrafik =
        (isEn && article.chart_data_en && Object.keys(article.chart_data_en).length
          ? article.chart_data_en
          : article.chart_data) ?? null;
      const grafik = grafikBloku(hamGrafik, article.figures, isEn);
      if (grafik.html) parcalar.push(grafik.html);

      const kunyeHtml = kunyeBloku(kunyeVerisi, article, isEn);
      if (kunyeHtml) parcalar.push(kunyeHtml);

      // Öteki dile GÖRÜNÜR bağlantı. `hreflang` etiketleri `<head>`te zaten
      // var ama onlar bir bildirim; tarayıcının izleyebileceği bir bağlantı
      // değil. §19.1'in teşhisi buydu: "hiç link olmadığı için tarayıcı
      // siteye girip hiçbir yere gidemiyordu".
      parcalar.push(
        `<p><a href="${escapeHtml(isEn ? trUrl : enUrl)}" ` +
          `hreflang="${isEn ? 'tr' : 'en'}">${isEn ? 'Türkçe' : 'English'}</a></p>`,
      );

      const ssr =
        `<div id="ssr-content" lang="${isEn ? 'en' : 'tr'}">` +
        `<article>${parcalar.join('')}</article>` +
        navBloku() +
        `</div>`;

      const kabuk = inject(
        SHELL,
        block,
        // `articleBody`ye grafiğin düz metni de giriyor: tablo gövdenin
        // yarısını taşıyan haberlerde yapılandırılmış veri aksi halde eksik
        // bildiriyor.
        jsonLd(
          article,
          url,
          title,
          description,
          image,
          isEn,
          [duzMetin, grafik.metin].filter(Boolean).join('\n\n'),
        ),
      );
      res.status(200).send(injectSsr(kabuk, ssr));
    } catch (err) {
      // Zaman aşımı, ağ hatası, beklenmedik yanıt biçimi… hepsi aynı sonuca
      // çıkar: okuyucu haberi görebilmeli.
      console.error('ogRenderer', err);
      // Kabuk YİNE gönderiliyor, yalnız 503 ile — bkz. kesinti().
      kesinti(res, SHELL);
    }
  },
);

// ─── /kategori/** ──────────────────────────────────────────────────────────

/// Kategori sayfaları `robots.txt`te açık (§19.8) ve `firebase.json` onları
/// BU fonksiyona yönlendiriyor. Fonksiyon yoksa yönlendirme boşa düşer ve
/// kategori sayfaları 404 verir — §2.5'te `dossierRenderer` ile bir kez
/// yaşandı.
///
/// Süzgeçler İSTEMCİDEKİYLE BİREBİR olmak zorunda
/// (`home_providers.dart` → `_articleIsTurkey`/`_articleIsWorld`/
/// `_articleIsScience`, `category_catalog.dart`). Ayrışırlarsa kategori
/// sayfası arama sonucunda uygulamadakinden başka haberler vaat eder.
///
/// Değerler veritabanından ÖLÇÜLDÜ (2 Kas 2026, yayındaki 1.000 haber):
/// region ∈ {Türkiye, Dünya} · topic ∈ {Ekonomi, Bitkisel Üretim, Hayvancılık,
/// Genel, Tarım-Bilim, YYT}. Büyük/küçük harf kayması yok, bu yüzden eşitlik
/// süzgeci güvenli — istemcinin yaptığı `toLowerCase()` burada TEKRARLANMIYOR:
/// JavaScript'te `'Tarım-Bilim'.toLowerCase()` noktalı i'yi birleşik karaktere
/// çeviriyor ve eşleşmeyi sessizce düşürürdü (§39.5).
const KATEGORILER = {
  turkiye: {
    tr: 'Türkiye\'den Haberler',
    en: 'News From Turkey',
    filtre: `region=eq.${encodeURIComponent('Türkiye')}`,
  },
  dunya: {
    tr: 'Dünyadan Haberler',
    en: 'World News',
    // `or=` yapısının virgülleri AYIRAÇ; yalnızca değerler kodlanıyor.
    // Tümünü `encodeURIComponent`ten geçirmek virgülleri de kodlar ve
    // PostgREST ifadeyi tek bir değer sanar.
    filtre:
      `or=(region.eq.${encodeURIComponent('Dünya')},` +
      `region.eq.${encodeURIComponent('Uluslararası')},` +
      `region.eq.${encodeURIComponent('Küresel')})`,
  },
  'tarim-bilim': {
    tr: 'Tarım-Bilim ve Raporlar',
    en: 'Science & Reports',
    filtre:
      `or=(topic.eq.${encodeURIComponent('Tarım-Bilim')},` +
      `topic.eq.${encodeURIComponent('YYT')})`,
  },
  hayvancilik: {
    tr: 'Hayvancılık',
    en: 'Livestock',
    filtre: `topic=eq.${encodeURIComponent('Hayvancılık')}`,
  },
  'bitkisel-uretim': {
    tr: 'Bitkisel Üretim',
    en: 'Crop Production',
    filtre: `topic=eq.${encodeURIComponent('Bitkisel Üretim')}`,
  },
  ekonomi: {
    tr: 'Ekonomi',
    en: 'Ekonomi',
    filtre: `topic=eq.${encodeURIComponent('Ekonomi')}`,
  },
};

const KATEGORI_SLUG_RE = /^[a-z-]{1,32}$/;

export const categoryRenderer = onRequest(
  { region: REGION, memory: '256MiB', maxInstances: 10, invoker: 'public' },
  async (req, res) => {
    res.set('Content-Type', 'text/html; charset=utf-8');
    res.set('Cache-Control', ARTICLE_CACHE);

    try {
      const slug = req.path.split('/').filter(Boolean).pop() ?? '';
      const kat = KATEGORI_SLUG_RE.test(slug) ? KATEGORILER[slug] : null;
      if (!kat) {
        // Tanımsız slug: kabuk 200 ile dönüyor, uygulama kendi 404'ünü çiziyor.
        res.status(200).send(SHELL);
        return;
      }

      const url = `${SITE_ORIGIN}/kategori/${slug}`;
      const title = kat.tr;
      const description = `${title} — ${SITE_NAME}'nda güncel haberler, analizler ve veriler.`;

      const block = metaTags({
        title,
        documentTitle: `${title} | ${SITE_NAME}`,
        description,
        image: FALLBACK_IMAGE,
        url,
        type: 'website',
      });

      // 60 haber: altı kategori × 60 = 360 iç bağlantı. Daha fazlası tarama
      // bütçesini arşivin derinine değil aynı sayfaya harcatır; sitemap zaten
      // arşivin tamamını taşıyor.
      let liste = '';
      let listeDustu = false;
      try {
        const rows = await supabaseGet(
          `articles?status=eq.published${VITRIN}&${kat.filtre}` +
            `&select=id,title&order=created_at.desc&limit=60`,
        );
        liste = (Array.isArray(rows) ? rows : [])
          .filter((r) => r?.id && r?.title)
          .map(
            (r) =>
              `<li><a href="${escapeHtml(`${SITE_ORIGIN}/haber/${r.id}`)}">` +
              `${escapeHtml(toPlainText(r.title))}</a></li>`,
          )
          .join('');
      } catch (err) {
        // Liste çekilemezse başlık ve açıklama yine de gitsin — ama 200 ile
        // DEĞİL: boş bir kategori sayfası, Google'a "bu kategoride haber
        // yok" demek. Gövde aynen gidiyor, durum kodu 503 oluyor.
        console.error('categoryRenderer liste', err);
        listeDustu = true;
      }

      const ssr =
        `<div id="ssr-content">` +
        `<h1>${escapeHtml(title)}</h1>` +
        `<p>${escapeHtml(description)}</p>` +
        (liste ? `<ul>${liste}</ul>` : '') +
        navBloku() +
        `</div>`;

      const cevap = injectSsr(inject(SHELL, block), ssr);
      if (listeDustu) kesinti(res, cevap);
      else res.status(200).send(cevap);
    } catch (err) {
      console.error('categoryRenderer', err);
      kesinti(res, SHELL);
    }
  },
);

// ─── /il ───────────────────────────────────────────────────────────────────

/// İl sayfası: o ili ağırlıklı olarak ilgilendiren haberler ('il' ve 'ikisi').
///
/// GOOGLE KAPISI. Yayımlanmış haberi olmayan il sayfası `noindex` taşıyor ve
/// sitemap'te yok: yüzlerce boş sayfa Google'a "ince içerik" sinyali verirdi.
/// İlk haber yayımlandığı anda kapı kendiliğinden açılıyor; ayrı bir iş yok.
///
/// Ad tablosu mazot listesinden türüyor, tek fark İstanbul (mazot iki yakayı
/// ayırıyor, il sayfası tek İstanbul). Slug `articles.il` ile aynı.
/// (`IL_ADLARI` aşağıda, `MAZOT_ILLERI`nin hemen ardında tanımlı.)

export const ilRenderer = onRequest(
  { region: REGION, memory: '256MiB', maxInstances: 10, invoker: 'public' },
  async (req, res) => {
    res.set('Content-Type', 'text/html; charset=utf-8');
    res.set('Cache-Control', ARTICLE_CACHE);

    try {
      const slug = req.path.split('/').filter(Boolean).pop() ?? '';
      const ad = /^[a-z]{3,20}$/.test(slug) ? IL_ADLARI[slug] : null;
      if (!ad) {
        res.status(200).send(SHELL);
        return;
      }

      const url = `${SITE_ORIGIN}/il/${slug}`;
      const title = `${ad} tarım haberleri`;
      const description =
        `${ad} ilinden tarım, hayvancılık ve gıda haberleri — ${SITE_NAME}.`;

      let rows = [];
      let listeDustu = false;
      try {
        const r = await supabaseGet(
          `articles?status=eq.published&il=eq.${slug}` +
            '&il_gorunum=in.(il,ikisi)' +
            '&select=id,title&order=created_at.desc&limit=60',
        );
        rows = (Array.isArray(r) ? r : []).filter((x) => x?.id && x?.title);
      } catch (err) {
        console.error('ilRenderer liste', err);
        listeDustu = true;
      }

      let block = metaTags({
        title,
        documentTitle: `${title} | ${SITE_NAME}`,
        description,
        image: FALLBACK_IMAGE,
        url,
        type: 'website',
      });
      if (!listeDustu && rows.length === 0) {
        block = block.replace(
          MARKER_START,
          `${MARKER_START}\n  <meta name="robots" content="noindex">`,
        );
      }

      const liste = rows
        .map(
          (r) =>
            `<li><a href="${escapeHtml(`${SITE_ORIGIN}/haber/${r.id}`)}">` +
            `${escapeHtml(toPlainText(r.title))}</a></li>`,
        )
        .join('');
      const ssr =
        `<div id="ssr-content">` +
        `<h1>${escapeHtml(title)}</h1>` +
        `<p>${escapeHtml(description)}</p>` +
        (liste
          ? `<ul>${liste}</ul>`
          : `<p>${escapeHtml(`${ad} için henüz yayımlanmış haber yok.`)}</p>`) +
        navBloku() +
        `</div>`;

      const cevap = injectSsr(inject(SHELL, block), ssr);
      if (listeDustu) kesinti(res, cevap);
      else res.status(200).send(cevap);
    } catch (err) {
      console.error('ilRenderer', err);
      kesinti(res, SHELL);
    }
  },
);

// ─── /mazot ────────────────────────────────────────────────────────────────

/// Motorin (mazot) pompa fiyatı sayfası — ülke geneli ve il bazında.
///
/// NEDEN RENDERER, UYGULAMA İÇİ ROTA DEĞİL. Bu sayfanın bütün amacı ARAMADA
/// bulunmak: "mazot fiyatı" ve "<il> mazot fiyatı" çiftçinin en çok aradığı
/// kelimeler. Uygulama içi bir rota olsaydı CanvasKit yüzünden hiç
/// indekslenmezdi.
///
/// SAYFA FLUTTER AÇILMADAN TAM CEVAP VERİYOR. Tek bir rakam için 1,8 MB JS
/// indirmeyi bekleyen okur geri gider; rakam `<h1>`de ve `#ssr-content`te.
///
/// İL ADLARI ÖNCEDEN HESAPLANMIŞ TABLODA, çalışma anında Türkçe küçültme
/// YAPILMIYOR. JavaScript'in `toLowerCase()`u 'I' → 'i' çeviriyor; 'IĞDIR'
/// doğru slug olan 'igdir' yerine 'ığdır' üzerinden bozuk bir sonuç verirdi.
/// Tablo `lib/features/yapay_zeka/data/yz_atlas.g.dart`teki doğrulanmış 81
/// ilden üretildi (plaka kodları OPET'in `provinceCode` alanıyla 81/81
/// uyuştu), slug kuralı haber sluglarıyla aynı — 82/82 doğrulandı.
///
/// İSTANBUL İKİ SATIR. OPET Anadolu (34) ve Avrupa (934) yakasını ayrı
/// fiyatlıyor; ikisi ayrı sayfa, `/mazot/istanbul` ikisini birden gösteriyor.
///
/// FİYAT İLAN FİYATI, BORSA FİYATI DEĞİL: yürürlüğe girdiği gün yazılıyor ve
/// bir sonraki ilana kadar geçerli. "2 gündür yürürlükte" bayatlık değil,
/// bilginin kendisi. Ölçüldü (Konya, 2022–2026, 752 nokta): ardışık değişim
/// arası ortanca 2 gün, en uzun boşluk 10 gün.
///
/// RAKAM TEK DAĞITICIDAN, KÜNYELİ. Ölçüldü: iller arası fark 2,92 TL/L,
/// OPET ile Petrol Ofisi arası 0,054 TL/L — il, dağıtıcıdan ~50 kat önemli.
/// Birden çok dağıtıcının ortalamasını almak kimsenin ödemediği bir rakam
/// üretirdi; sayfa OPET'in ilan fiyatını adıyla, saatiyle ve kendi
/// sayfasına bağlantısıyla veriyor.

const MAZOT_ILLERI = {
  1: { ad: "Adana", slug: 'adana' },
  2: { ad: "Adıyaman", slug: 'adiyaman' },
  3: { ad: "Afyonkarahisar", slug: 'afyonkarahisar' },
  4: { ad: "Ağrı", slug: 'agri' },
  5: { ad: "Amasya", slug: 'amasya' },
  6: { ad: "Ankara", slug: 'ankara' },
  7: { ad: "Antalya", slug: 'antalya' },
  8: { ad: "Artvin", slug: 'artvin' },
  9: { ad: "Aydın", slug: 'aydin' },
  10: { ad: "Balıkesir", slug: 'balikesir' },
  11: { ad: "Bilecik", slug: 'bilecik' },
  12: { ad: "Bingöl", slug: 'bingol' },
  13: { ad: "Bitlis", slug: 'bitlis' },
  14: { ad: "Bolu", slug: 'bolu' },
  15: { ad: "Burdur", slug: 'burdur' },
  16: { ad: "Bursa", slug: 'bursa' },
  17: { ad: "Çanakkale", slug: 'canakkale' },
  18: { ad: "Çankırı", slug: 'cankiri' },
  19: { ad: "Çorum", slug: 'corum' },
  20: { ad: "Denizli", slug: 'denizli' },
  21: { ad: "Diyarbakır", slug: 'diyarbakir' },
  22: { ad: "Edirne", slug: 'edirne' },
  23: { ad: "Elazığ", slug: 'elazig' },
  24: { ad: "Erzincan", slug: 'erzincan' },
  25: { ad: "Erzurum", slug: 'erzurum' },
  26: { ad: "Eskişehir", slug: 'eskisehir' },
  27: { ad: "Gaziantep", slug: 'gaziantep' },
  28: { ad: "Giresun", slug: 'giresun' },
  29: { ad: "Gümüşhane", slug: 'gumushane' },
  30: { ad: "Hakkari", slug: 'hakkari' },
  31: { ad: "Hatay", slug: 'hatay' },
  32: { ad: "Isparta", slug: 'isparta' },
  33: { ad: "Mersin", slug: 'mersin' },
  34: { ad: "İstanbul (Anadolu)", slug: 'istanbul-anadolu' },
  934: { ad: "İstanbul (Avrupa)", slug: 'istanbul-avrupa' },
  35: { ad: "İzmir", slug: 'izmir' },
  36: { ad: "Kars", slug: 'kars' },
  37: { ad: "Kastamonu", slug: 'kastamonu' },
  38: { ad: "Kayseri", slug: 'kayseri' },
  39: { ad: "Kırklareli", slug: 'kirklareli' },
  40: { ad: "Kırşehir", slug: 'kirsehir' },
  41: { ad: "Kocaeli", slug: 'kocaeli' },
  42: { ad: "Konya", slug: 'konya' },
  43: { ad: "Kütahya", slug: 'kutahya' },
  44: { ad: "Malatya", slug: 'malatya' },
  45: { ad: "Manisa", slug: 'manisa' },
  46: { ad: "Kahramanmaraş", slug: 'kahramanmaras' },
  47: { ad: "Mardin", slug: 'mardin' },
  48: { ad: "Muğla", slug: 'mugla' },
  49: { ad: "Muş", slug: 'mus' },
  50: { ad: "Nevşehir", slug: 'nevsehir' },
  51: { ad: "Niğde", slug: 'nigde' },
  52: { ad: "Ordu", slug: 'ordu' },
  53: { ad: "Rize", slug: 'rize' },
  54: { ad: "Sakarya", slug: 'sakarya' },
  55: { ad: "Samsun", slug: 'samsun' },
  56: { ad: "Siirt", slug: 'siirt' },
  57: { ad: "Sinop", slug: 'sinop' },
  58: { ad: "Sivas", slug: 'sivas' },
  59: { ad: "Tekirdağ", slug: 'tekirdag' },
  60: { ad: "Tokat", slug: 'tokat' },
  61: { ad: "Trabzon", slug: 'trabzon' },
  62: { ad: "Tunceli", slug: 'tunceli' },
  63: { ad: "Şanlıurfa", slug: 'sanliurfa' },
  64: { ad: "Uşak", slug: 'usak' },
  65: { ad: "Van", slug: 'van' },
  66: { ad: "Yozgat", slug: 'yozgat' },
  67: { ad: "Zonguldak", slug: 'zonguldak' },
  68: { ad: "Aksaray", slug: 'aksaray' },
  69: { ad: "Bayburt", slug: 'bayburt' },
  70: { ad: "Karaman", slug: 'karaman' },
  71: { ad: "Kırıkkale", slug: 'kirikkale' },
  72: { ad: "Batman", slug: 'batman' },
  73: { ad: "Şırnak", slug: 'sirnak' },
  74: { ad: "Bartın", slug: 'bartin' },
  75: { ad: "Ardahan", slug: 'ardahan' },
  76: { ad: "Iğdır", slug: 'igdir' },
  77: { ad: "Yalova", slug: 'yalova' },
  78: { ad: "Karabük", slug: 'karabuk' },
  79: { ad: "Kilis", slug: 'kilis' },
  80: { ad: "Osmaniye", slug: 'osmaniye' },
  81: { ad: "Düzce", slug: 'duzce' },
};

/// İl sayfalarının ad tablosu: slug → ad. 81 il; İstanbul tek.
const IL_ADLARI = Object.fromEntries(
  Object.entries(MAZOT_ILLERI)
    .filter(([kod]) => Number(kod) <= 81)
    .map(([kod, il]) => (Number(kod) === 34 ? ['istanbul', 'İstanbul'] : [il.slug, il.ad])),
);

const MAZOT_KAYNAK = 'opet';
const MAZOT_KAYNAK_ADI = 'OPET';
const MAZOT_URUN = 'motorin';

/// Fiyatın kaç gün yürürlükte kaldığı bundan fazlaysa sayfa rakamı
/// göstermiyor. 14 gün ölçülmüş bir eşik: beş yılda en uzun boşluk 10 gündü,
/// aşılması hattın durduğu anlamına gelir. Yanlış fiyat göstermektense hiç
/// göstermemek doğru.
const MAZOT_EN_FAZLA_GUN = 14;

function tlYaz(n) {
  return Number(n).toFixed(2).replace('.', ',');
}

/// `91,22 TL/L` — birim metinde sabit, veriden gelmiyor; tablo yalnızca
/// motorin tutuyor.
function mazotFiyatYaz(n) {
  return `${tlYaz(n)} TL/L`;
}

function mazotIlBul(slug) {
  for (const [kod, il] of Object.entries(MAZOT_ILLERI)) {
    if (il.slug === slug) return { kod: Number(kod), ...il };
  }
  return null;
}

/// Buğday paritesi: bir ton buğday kaç litre mazot alıyor.
///
/// İki GERÇEK kaynaktan türetiliyor — buğday Polatlı Ticaret Borsası
/// (`commodity_latest_prices`), mazot OPET ilanı. Uydurma değil hesap, ve
/// iki kaynak da künyede görünüyor. Buğday verisi yoksa blok hiç
/// çizilmiyor: eksik bir paritenin yerine tahmin konmuyor.
async function mazotParitesi(fiyat) {
  try {
    const satir = await supabaseGet(
      'commodity_latest_prices?slug=eq.bugday&select=avg_price,price_date,source_label,staleness_days&limit=1',
    );
    const b = Array.isArray(satir) ? satir[0] : null;
    if (!b?.avg_price || Number(b.staleness_days) > 14) return '';
    const litre = Math.round((Number(b.avg_price) * 1000) / Number(fiyat));
    return (
      `<p>Bir ton buğday <strong>${litre} litre</strong> mazot alıyor ` +
      `(buğday ${tlYaz(b.avg_price)} TL/kg, ${escapeHtml(b.source_label ?? '')}).</p>`
    );
  } catch (err) {
    console.error('mazotParitesi', err);
    return '';
  }
}

function mazotKunye(satir) {
  const gun = Number(satir.yurudugu_gun);
  const sure =
    gun <= 0 ? 'bugün yürürlüğe girdi' : `${gun} gündür yürürlükte`;
  const bag = satir.kaynak_url
    ? ` <a href="${escapeHtml(satir.kaynak_url)}" rel="nofollow noopener">${escapeHtml(MAZOT_KAYNAK_ADI)} sayfası</a>`
    : '';
  return (
    `<p>Kaynak: ${escapeHtml(MAZOT_KAYNAK_ADI)} ilan fiyatı, ` +
    `${escapeHtml(String(satir.gecerlilik))} tarihinden beri ${sure} (il merkezi).${bag}</p>`
  );
}

function mazotIlListesi(satirlar) {
  const ogeler = satirlar
    .map((s) => {
      const il = MAZOT_ILLERI[s.il_kodu];
      if (!il) return '';
      return (
        `<li><a href="${escapeHtml(`${SITE_ORIGIN}/mazot/${il.slug}`)}">` +
        `${escapeHtml(il.ad)}</a> — ${escapeHtml(mazotFiyatYaz(s.fiyat))}</li>`
      );
    })
    .filter(Boolean)
    .join('');
  return ogeler ? `<ul>${ogeler}</ul>` : '';
}

export const fuelRenderer = onRequest(
  { region: REGION, memory: '256MiB', maxInstances: 10, invoker: 'public' },
  async (req, res) => {
    res.set('Content-Type', 'text/html; charset=utf-8');
    res.set('Cache-Control', ARTICLE_CACHE);

    try {
      const parcalar = req.path.split('/').filter(Boolean); // ['mazot'] | ['mazot','konya']
      const slug = parcalar.length > 1 ? parcalar[1] : '';

      let satirlar;
      try {
        satirlar = await supabaseGet(
          `yakit_son_fiyatlar?dagitici=eq.${MAZOT_KAYNAK}&urun=eq.${MAZOT_URUN}` +
            `&select=il_kodu,il_adi,fiyat,gecerlilik,kaynak_url,yurudugu_gun` +
            `&order=il_kodu.asc`,
        );
      } catch (err) {
        // Fiyat okunamadıysa 200 ile boş bir sayfa vermek, Google'a "bu
        // adreste fiyat yok" demek olurdu. Kabuk gidiyor, durum 503.
        console.error('fuelRenderer veri', err);
        kesinti(res, SHELL);
        return;
      }

      const taze = (Array.isArray(satirlar) ? satirlar : []).filter(
        (s) => s?.fiyat && Number(s.yurudugu_gun) <= MAZOT_EN_FAZLA_GUN,
      );
      if (!taze.length) {
        console.error('fuelRenderer: taze fiyat yok');
        kesinti(res, SHELL);
        return;
      }

      // ── Tek il ──────────────────────────────────────────────────────
      if (slug) {
        // `/mazot/istanbul` iki yakayı birden gösteriyor.
        const istanbul = slug === 'istanbul';
        const il = istanbul ? null : mazotIlBul(slug);
        if (!il && !istanbul) {
          // Tanımsız slug: kabuk 200 ile dönüyor, uygulama kendi 404'ünü çiziyor.
          res.status(200).send(SHELL);
          return;
        }

        const secili = istanbul
          ? taze.filter((s) => s.il_kodu === 34 || s.il_kodu === 934)
          : taze.filter((s) => s.il_kodu === il.kod);
        if (!secili.length) {
          res.status(200).send(SHELL);
          return;
        }

        const ad = istanbul ? 'İstanbul' : il.ad;
        const bas = secili[0];
        const baslik = istanbul
          ? `İstanbul mazot fiyatı: ${mazotFiyatYaz(bas.fiyat)}`
          : `${ad} mazot fiyatı: ${mazotFiyatYaz(bas.fiyat)}`;
        const aciklama =
          `${ad} motorin (mazot) pompa fiyatı ${mazotFiyatYaz(bas.fiyat)}. ` +
          `${MAZOT_KAYNAK_ADI} ilan fiyatı, ${bas.gecerlilik} tarihinden beri yürürlükte.`;
        const url = `${SITE_ORIGIN}/mazot/${istanbul ? 'istanbul' : il.slug}`;

        const block = metaTags({
          title: baslik,
          documentTitle: `${baslik} | ${SITE_NAME}`,
          description: aciklama,
          image: FALLBACK_IMAGE,
          url,
          type: 'website',
        });

        const yakalar = istanbul
          ? `<ul>${secili
              .map(
                (s) =>
                  `<li>${escapeHtml(MAZOT_ILLERI[s.il_kodu]?.ad ?? '')}: ` +
                  `${escapeHtml(mazotFiyatYaz(s.fiyat))}</li>`,
              )
              .join('')}</ul>`
          : '';

        const parite = await mazotParitesi(bas.fiyat);
        const digerleri = taze.filter((s) => !secili.includes(s)).slice(0, 81);

        const ssr =
          `<div id="ssr-content">` +
          `<h1>${escapeHtml(baslik)}</h1>` +
          yakalar +
          `<p>${escapeHtml(aciklama)}</p>` +
          mazotKunye(bas) +
          parite +
          `<h2>Diğer illerde mazot fiyatı</h2>` +
          mazotIlListesi(digerleri) +
          navBloku() +
          `</div>`;

        res.status(200).send(injectSsr(inject(SHELL, block), ssr));
        return;
      }

      // ── Ülke geneli ─────────────────────────────────────────────────
      const sirali = [...taze].sort((a, b) => Number(a.fiyat) - Number(b.fiyat));
      const ucuz = sirali[0];
      const pahali = sirali[sirali.length - 1];
      const ucuzAd = MAZOT_ILLERI[ucuz.il_kodu]?.ad ?? '';
      const pahaliAd = MAZOT_ILLERI[pahali.il_kodu]?.ad ?? '';

      const baslik = 'Mazot fiyatları — il il motorin fiyatı';
      const aciklama =
        `Türkiye'de motorin (mazot) pompa fiyatı ${mazotFiyatYaz(ucuz.fiyat)} ile ` +
        `${mazotFiyatYaz(pahali.fiyat)} arasında. En ucuz ${ucuzAd}, en pahalı ${pahaliAd}. ` +
        `${MAZOT_KAYNAK_ADI} ilan fiyatı, ${ucuz.gecerlilik} tarihinden beri yürürlükte.`;
      const url = `${SITE_ORIGIN}/mazot`;

      const block = metaTags({
        title: baslik,
        documentTitle: `${baslik} | ${SITE_NAME}`,
        description: aciklama,
        image: FALLBACK_IMAGE,
        url,
        type: 'website',
      });

      const parite = await mazotParitesi(ucuz.fiyat);
      const ssr =
        `<div id="ssr-content">` +
        `<h1>${escapeHtml(baslik)}</h1>` +
        `<p>${escapeHtml(aciklama)}</p>` +
        mazotKunye(ucuz) +
        parite +
        `<h2>İllere göre mazot fiyatı</h2>` +
        mazotIlListesi(taze) +
        navBloku() +
        `</div>`;

      res.status(200).send(injectSsr(inject(SHELL, block), ssr));
    } catch (err) {
      console.error('fuelRenderer', err);
      kesinti(res, SHELL);
    }
  },
);

// ─── /tarladan ─────────────────────────────────────────────────────────────

/// Tarladan Paylaşım köşesinin paylaşım kartı ve sekme başlığı.
///
/// NEDEN AYRI FONKSİYON. `firebase.json` yalnız `/haber/**`, `/hafta/**`,
/// `/kategori/**` ve iki XML'i fonksiyona yönlendiriyor; geri kalan her şey
/// statik `index.html`e düşüyor. Yani köşe bağlantısı paylaşıldığında
/// sitenin genel yedek görseli ve genel başlığı çıkıyordu.
///
/// GÖRSEL SABİT, METİN GÜNLÜK. Kart (`/paylasim/tarladan.jpg`) depoda duruyor
/// ve köşenin kimliğini taşıyor; günün bilgisi — tarih ve paylaşım sayısı —
/// burada veritabanından CANLI okunuyor. Gerekçe
/// `content/tarladan/paylasim_karti.mjs` başında: köşe derlemesi her gün
/// değiştiği için kartı depoya koymak her gün bir dağıtım demek olurdu.
///
/// BOŞ KÖŞE DE DÜRÜST BİR CEVAP. Yayında derleme yoksa başlık günü değil
/// yalnız köşenin adını taşıyor. "0 paylaşım" yazmak okura bozuk bir sayfa
/// vaat etmek olurdu.
///
/// HER HATA YOLUNDA KABUK 200 İLE DÖNÜYOR: meta üretilemese de uygulama
/// açılıp sayfayı kendisi kuruyor. Köşe bir bildirim hedefi değil, ama
/// aynı ilke geçerli — etiket eksikliği sayfayı düşürmemeli.
///
/// İNGİLİZCE YOL BİLEREK BAĞLANMADI. Fonksiyon `/en/tarladan`'ı karşılamaya
/// hazır ama `firebase.json`'da kuralı YOK. Sebebi ölçüldü: uygulamanın
/// yönlendiricisinde hiç `/en/` rotası yok ve bilinmeyen yol `onException`
/// ile ana sayfaya atılıyor. Kuralı eklemek, tarayıcı robotuna ince bir
/// sayfa, okura ana sayfaya yönlendirme vermek olurdu. Köşenin İngilizce
/// rotası açıldığında kural tek satır.
export const tarladanRenderer = onRequest(
  { region: REGION, memory: '256MiB', maxInstances: 10, invoker: 'public' },
  async (req, res) => {
    res.set('Content-Type', 'text/html; charset=utf-8');
    res.set('Cache-Control', ARTICLE_CACHE);

    const isEn = req.path.startsWith('/en/');
    const url = `${SITE_ORIGIN}${isEn ? '/en' : ''}/tarladan`;
    const title = isEn ? 'From the Field' : 'Tarladan Paylaşım';
    const kart = `${SITE_ORIGIN}/paylasim/tarladan.jpg`;

    try {
      let gunEki = '';
      let sayiEki = '';
      try {
        // Son yayındaki derleme ve onun yayındaki birim sayısı. Taslak
        // görünmüyor: RLS zaten gizliyor, sorgu da aynı şeyi söylüyor.
        const derlemeler = await supabaseGet(
          'paylasim_derlemeleri?durum=eq.yayinda' +
            '&select=id,tarih&order=tarih.desc&limit=1',
        );
        const d = Array.isArray(derlemeler) ? derlemeler[0] : null;
        if (d?.id) {
          const birimler = await supabaseGet(
            `paylasim_birimleri?durum=eq.yayinda&derleme_id=eq.${d.id}` +
              '&select=id',
          );
          const n = Array.isArray(birimler) ? birimler.length : 0;
          if (n > 0) {
            gunEki = ` · ${tarihEtiketi(d.tarih, isEn)}`;
            sayiEki = isEn
              ? ` ${n} post${n === 1 ? '' : 's'}.`
              : ` ${n} paylaşım.`;
          }
        }
      } catch (err) {
        // Sayı çekilemezse başlık köşenin adıyla gider. Kartın kendisi
        // zaten statik; paylaşım yine de doğru görünür.
        console.error('tarladanRenderer derleme', err);
      }

      const description = isEn
        ? `Agricultural posts circulating on social media, compiled daily.${sayiEki}`
        : `Sosyal medyada dönen tarım içeriğinin günlük derlemesi.${sayiEki}`;

      const block = metaTags({
        title: `${title}${gunEki}`,
        documentTitle: `${title} | ${SITE_NAME}`,
        description,
        image: kart,
        url,
        type: 'website',
        isEn,
      });

      const ssr =
        `<div id="ssr-content">` +
        `<h1>${escapeHtml(title)}</h1>` +
        `<p>${escapeHtml(description)}</p>` +
        navBloku() +
        `</div>`;

      res.status(200).send(injectSsr(inject(SHELL, block), ssr));
    } catch (err) {
      console.error('tarladanRenderer', err);
      res.status(200).send(SHELL);
    }
  },
);

// ─── /hafta/** ─────────────────────────────────────────────────────────────

/// Haftalık özet sayfasının paylaşım kartı ve sekme başlığı.
///
/// Bu adres HAFTALIK BİLDİRİMİN indiği yer. Bildirime tıklayan okuyucunun
/// uygulaması kapalıysa tarayıcı doğrudan burayı ister; yani bu fonksiyon
/// yalnızca WhatsApp önizlemesi için değil, bildirimin işe yaraması için de
/// çalışmak zorunda. Bu yüzden HER hata yolunda kabuk (`SHELL`) 200 ile
/// dönüyor: meta üretilemese bile uygulama açılıp sayfayı kendisi kuruyor.
export const weekRenderer = onRequest(
  { region: REGION, memory: '256MiB', maxInstances: 10, invoker: 'public' },
  async (req, res) => {
    res.set('Content-Type', 'text/html; charset=utf-8');
    res.set('Cache-Control', ARTICLE_CACHE);

    try {
      const slug = req.path.split('/').filter(Boolean).pop() ?? '';
      const week = parseIsoWeekSlug(slug);
      if (!week) {
        res.status(200).send(SHELL);
        return;
      }

      const { start, end } = isoWeekRange(week);
      // Sıralama uygulamadaki `_rank` ile aynı: editöryel önem, eşitlikte yeni
      // olan önde. Karttaki "öne çıkan" ile sayfayı açınca görülen ilk haber
      // aynı olmalı.
      const rows = await supabaseGet(
        `articles?status=eq.published${VITRIN}` +
          `&created_at=gte.${encodeURIComponent(start.toISOString())}` +
          `&created_at=lt.${encodeURIComponent(end.toISOString())}` +
          '&select=id,title,image_url' +
          '&order=hero_score.desc.nullslast,created_at.desc&limit=400',
      );
      const articles = Array.isArray(rows) ? rows : [];
      const top = articles[0] ?? null;

      const label = isoWeekLabel(week);
      const url = `${SITE_ORIGIN}/hafta/${isoWeekSlug(week)}`;
      const title = `Haftanın Özeti · ${label}`;
      const headline = top ? toPlainText(top.title) : '';
      const description = top
        ? truncate(
            `Bu hafta ${articles.length} haber yayımlandı. Öne çıkan: ${headline}`,
            160,
          )
        : `${label} haftasında yayımlanan haberler.`;

      const block = metaTags({
        title,
        documentTitle: `${title} | ${SITE_NAME}`,
        description,
        image: safeImageUrl(top?.image_url),
        url,
        // `article:published_time` YOK: bu bir haber değil, derleme sayfası.
        type: 'website',
      });

      res.status(200).send(inject(SHELL, block));
    } catch (err) {
      console.error('weekRenderer', err);
      // Kabuk YİNE gönderiliyor, yalnız 503 ile — bkz. kesinti().
      kesinti(res, SHELL);
    }
  },
);

// ─── /ulke/** ──────────────────────────────────────────────────────────────

/// Ülke dosyası slug'ı. Doğrudan REST sorgusuna gömüldüğü için kalıp DAR:
/// yalnızca küçük harf, rakam ve tire. `eq.` filtresine kaçışsız bir metin
/// koymak, `slug=eq.x&select=*` gibi bir değerle sorgunun geri kalanını
/// yeniden yazma imkânı verirdi.
const DOSSIER_SLUG_RE = /^[a-z0-9-]{1,64}$/;

/// Ülke dosyasının yapılandırılmış verisi.
///
/// `NewsArticle` DEĞİL: dosya günün haberi değil, yirmi sekiz gün yayında
/// duran bir inceleme. Haber olarak işaretlenseydi Google Haberler'e günlük
/// akışın içinde girer ve her yenilemede "eski haber" muamelesi görürdü.
/// `Article` + `about: Country` doğru olan: sayfanın neyi konu aldığı da
/// böylece makinece okunabiliyor.
function dossierJsonLd(row, url, title, description, image) {
  const data = {
    '@context': 'https://schema.org',
    '@type': 'Article',
    headline: truncate(title, 110),
    description,
    image: [image],
    datePublished: row.published_at ?? row.starts_at ?? undefined,
    dateModified: row.updated_at ?? row.published_at ?? undefined,
    inLanguage: 'tr-TR',
    isPartOf: {
      '@type': 'CreativeWorkSeries',
      name: 'Ülke Dosyası',
      url: `${SITE_ORIGIN}/ulkeler`,
    },
    about: {
      '@type': 'Country',
      name: row.name_tr || row.name_en || '',
      identifier: row.iso3 || undefined,
    },
    mainEntityOfPage: { '@type': 'WebPage', '@id': url },
    publisher: {
      '@type': 'Organization',
      name: SITE_NAME,
      logo: { '@type': 'ImageObject', url: FALLBACK_IMAGE },
    },
    author: { '@type': 'Organization', name: SITE_NAME },
  };

  const json = JSON.stringify(data).replaceAll('</', '<\\/');
  return `<script type="application/ld+json">${json}</script>`;
}

/// Ülke dosyası sayfasının paylaşım kartı ve sekme başlığı.
///
/// Haber sayfasıyla aynı hata felsefesi: her yolda kabuk 200 ile dönüyor.
/// Dosya paylaşılmak üzere yazıldı — bağlantıyı açan kişi meta üretilemese
/// bile sayfayı görebilmeli.
export const dossierRenderer = onRequest(
  { region: REGION, memory: '256MiB', maxInstances: 10, invoker: 'public' },
  async (req, res) => {
    res.set('Content-Type', 'text/html; charset=utf-8');
    res.set('Cache-Control', ARTICLE_CACHE);

    try {
      const slug = req.path.split('/').filter(Boolean).pop() ?? '';
      if (!DOSSIER_SLUG_RE.test(slug)) {
        res.status(200).send(SHELL);
        return;
      }

      // Taslak dosya DIŞARIDA: bir sonraki ülke yazılırken yarısı bitmiş
      // metnin paylaşım kartı üretilmemeli. Aynı kural RLS'te de var; burada
      // tekrarlanması, fonksiyonun anon anahtarla değil de başka bir yetkiyle
      // çalıştığı bir gelecekte de doğru kalması için.
      const rows = await supabaseGet(
        `country_dossiers?slug=eq.${slug}&status=in.(published,archived)` +
          '&select=slug,name_tr,name_en,iso3,thesis_tr,cover_url,published_at,starts_at,updated_at&limit=1',
      );
      const row = Array.isArray(rows) ? rows[0] : null;
      if (!row) {
        res.status(200).send(SHELL);
        return;
      }

      const url = `${SITE_ORIGIN}/ulke/${row.slug}`;
      const ad = toPlainText(row.name_tr) || toPlainText(row.name_en) || '';
      // Paylaşım başlığı seriyi de söylüyor: bağlantıyı gören kişi bunun tek
      // bir haber değil, bir dosya olduğunu kartta anlamalı.
      const title = truncate(ad ? `Ülke Dosyası: ${ad}` : SITE_NAME, 90);
      const description =
        truncate(toPlainText(row.thesis_tr), 160) ||
        `${ad} tarımı: veriler, kurumlar ve ürünler.`;
      // Kapak görseli yoksa dosyanın KENDİ paylaşım kartına düşülür, sitenin
      // genel yedek görseline değil. Dosya 28 gün boyunca paylaşılmak üzere
      // duruyor; bağlantıyı gören kişiye sıradan bir haber kartı göstermek,
      // dizinin en çok görülen yüzünü kimliksiz bırakmak demekti.
      //
      // Kart depoda duruyor ve hosting statik dosya olarak sunuyor:
      // `node content/dossiers/_ortak/paylasim_karti.mjs <slug>`. Dosya yoksa
      // safeImageUrl zaten FALLBACK_IMAGE'a düşer — kırık bağlantı çıkmaz.
      const image = safeImageUrl(
        row.cover_url ?? `${SITE_ORIGIN}/paylasim/${row.slug}.jpg`,
      );

      const block = metaTags({
        title,
        documentTitle: `${title} | ${SITE_NAME}`,
        description,
        image,
        url,
        publishedAt: row.published_at ?? row.starts_at,
        type: 'article',
      });

      res
        .status(200)
        .send(inject(SHELL, block, dossierJsonLd(row, url, title, description, image)));
    } catch (err) {
      console.error('dossierRenderer', err);
      // Kabuk YİNE gönderiliyor, yalnız 503 ile — bkz. kesinti().
      kesinti(res, SHELL);
    }
  },
);

// ─── /sitemap.xml ──────────────────────────────────────────────────────────

/// Adresten tamamen yeniden kurulabilen sayfalar. `/kategori/:title` burada
/// yok: başlıklar slug değil, yenilemede ana sayfaya düşüyorlar — indekslenmesi
/// istenmeyen adresler. `/panel` ve `/giris` de robots.txt'te kapalı.
const STATIC_ROUTES = [
  { path: '/', priority: '1.0', changefreq: 'hourly' },
  { path: '/yazarlar', priority: '0.7', changefreq: 'weekly' },
  { path: '/yyt-dosyasi', priority: '0.7', changefreq: 'weekly' },
  // Arşiv 28 günde bir büyüyor; aylık tarama yeni dosyayı ortalama iki hafta
  // geç görürdü.
  { path: '/ulkeler', priority: '0.7', changefreq: 'weekly' },
  // Fiyat günde bir değişebiliyor (ölçüldü: ardışık değişim arası
  // ortanca 2 gün), üstelik aranma hacmi yüksek.
  { path: '/mazot', priority: '0.9', changefreq: 'daily' },
  { path: '/hakkimizda', priority: '0.5', changefreq: 'monthly' },
  { path: '/kunye', priority: '0.4', changefreq: 'yearly' },
  { path: '/iletisim', priority: '0.4', changefreq: 'yearly' },
  { path: '/kullanim-kosullari', priority: '0.3', changefreq: 'yearly' },
  { path: '/gizlilik', priority: '0.3', changefreq: 'yearly' },
  { path: '/cerezler', priority: '0.3', changefreq: 'yearly' },
];

function urlEntry({ loc, lastmod, changefreq, priority, alternates = null }) {
  const parts = [`    <loc>${escapeHtml(loc)}</loc>`];
  // Alternatifi yalnızca `xhtml:link` ile bildirmek YETMİYOR: alternatif
  // taranır ama bağımsız bir giriş sayılmaz ve indeksleme gecikir (§19.7).
  // Bu yüzden her haber sitemap'e İKİ KEZ giriyor; bu satırlar ikisini
  // birbirine bağlıyor.
  for (const a of alternates ?? []) {
    parts.push(
      `    <xhtml:link rel="alternate" hreflang="${a.hreflang}" href="${escapeHtml(a.href)}"/>`,
    );
  }
  if (lastmod) parts.push(`    <lastmod>${escapeHtml(lastmod)}</lastmod>`);
  if (changefreq) parts.push(`    <changefreq>${changefreq}</changefreq>`);
  if (priority) parts.push(`    <priority>${priority}</priority>`);
  return `  <url>\n${parts.join('\n')}\n  </url>`;
}

// ═══════════════════════════════════════════════════════════════════════════
//  RSS akışı — /rss.xml
// ───────────────────────────────────────────────────────────────────────────
//  8 Kasım 2026 ölçümü: ayda 281 haber üretiliyor, push kanalından ayda ~16
//  tıklanma geliyor. Üretim ile dağıtım arasında yüz kat fark var ve sitenin
//  DIŞARIYA açılan tek makine-okunur ucu `sitemap.xml`di — o da yalnızca
//  arama motoru için.
//
//  Bir akış, bizim yazmadığımız dağıtımı mümkün kılıyor: Telegram botları,
//  haber toplayıcılar, Feedly/Inoreader okurları, IFTTT/Zapier kuran
//  kullanıcılar ve içerik ortaklığı yapacak siteler hepsi bu tek adrese
//  bakıyor. Yazması bir fonksiyon, bakımı sıfır.
//
//  Neden `description` içine TAM METİN konmuyor: akışın işi okuru siteye
//  getirmek. Tam metin veren akışlar okuyucuyu okuyucu uygulamasında tutuyor
//  ve tıklanma getirmiyor — tam da kaçınmak istediğimiz şey.
//
//  `source` parametresi UTM ekliyor: /rss.xml?source=telegram ile çekilen
//  akıştaki bağlantılar utm_source=telegram taşıyor. Hangi kanalın gerçekten
//  tıklanma getirdiğini bu olmadan ölçemeyiz.
// ═══════════════════════════════════════════════════════════════════════════

const RSS_KANAL_LIMIT = 40;

/// İzin verilen kaynak adları. Serbest metin alınsaydı akış adresi açık bir
/// yönlendirme/enjeksiyon yüzeyi olurdu; ayrıca ölçümde `telegram`,
/// `Telegram` ve `telegram ` üç ayrı kanal gibi görünürdü.
const RSS_KAYNAKLAR = new Set([
  'telegram', 'x', 'bluesky', 'facebook', 'linkedin',
  'instagram', 'whatsapp', 'rss', 'feedly',
]);

function rssTarih(deger) {
  const d = deger ? new Date(deger) : new Date();
  return Number.isNaN(d.getTime()) ? new Date().toUTCString() : d.toUTCString();
}

/// CDATA içine konacak metni güvene alır.
///
/// `]]>` dizgesi CDATA bloğunu erken kapatır ve akışın tamamını bozar. Haber
/// gövdesi makineden geliyor ve bir gün bu üç karakteri yan yana getirebilir.
function cdata(metin) {
  return `<![CDATA[${String(metin ?? '').replace(/\]\]>/g, ']]&gt;')}]]>`;
}

export const rss = onRequest(
  { region: REGION, memory: '256MiB', maxInstances: 3, invoker: 'public' },
  async (req, res) => {
    const ham = String(req.query.source ?? '').toLowerCase().trim();
    const kaynak = RSS_KAYNAKLAR.has(ham) ? ham : null;
    const utm = kaynak
      ? `?utm_source=${kaynak}&utm_medium=feed&utm_campaign=rss`
      : '';

    let rows = [];
    let akisDustu = false;
    try {
      rows = await supabaseGet(
        `articles?status=eq.published${VITRIN}&select=id,title,summary,created_at,topic,image_url` +
          `&order=created_at.desc&limit=${RSS_KANAL_LIMIT}`,
        15000,
      );
    } catch (err) {
      // Boş akış 200 ile gönderilemez: okuyucu uygulamaları ve haber
      // toplayıcıları "bu beslemede haber yok" diye kaydediyor. 500 de
      // doğru değil — eski yorumun haklı kaygısı buydu, birkaç 500'den
      // sonra abonelikten düşürüyorlar. 503 + `Retry-After` ikisinin
      // arasında: "şu an yok, belirtilen süre sonra tekrar gel".
      console.error('rss', err);
      rows = [];
      akisDustu = true;
    }

    const items = (Array.isArray(rows) ? rows : [])
      .filter((r) => r?.id && r?.title)
      .map((r) => {
        const link = `${SITE_ORIGIN}/haber/${r.id}${utm}`;
        const ozet = (r.summary ?? '').trim();
        const gorsel = r.image_url
          ? `\n      <enclosure url="${escapeHtml(r.image_url)}" type="image/jpeg" />`
          : '';
        const konu = r.topic
          ? `\n      <category>${cdata(r.topic)}</category>`
          : '';
        return (
          `    <item>\n` +
          `      <title>${cdata(r.title)}</title>\n` +
          `      <link>${escapeHtml(link)}</link>\n` +
          // guid UTM'siz ve kalıcı: adres kaynağa göre değişiyor ama haberin
          // kimliği değişmiyor. UTM'li guid, aynı haberi her kanalda yeni
          // haber gibi gösterir ve aboneye tekrar tekrar bildirim attırırdı.
          `      <guid isPermaLink="false">${SITE_ORIGIN}/haber/${r.id}</guid>\n` +
          `      <pubDate>${rssTarih(r.created_at)}</pubDate>\n` +
          `      <description>${cdata(ozet)}</description>${konu}${gorsel}\n` +
          `    </item>`
        );
      });

    const sonTarih = rows?.[0]?.created_at;
    res.set('Content-Type', 'application/rss+xml; charset=utf-8');
    res.set('Cache-Control', 'public, max-age=300, s-maxage=900');
    (akisDustu ? kesinti : (r, g) => r.status(200).send(g))(res,
      `<?xml version="1.0" encoding="UTF-8"?>\n` +
        `<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">\n` +
        `  <channel>\n` +
        `    <title>Tarım Portalı</title>\n` +
        `    <link>${SITE_ORIGIN}/</link>\n` +
        `    <description>Türkiye'nin güncel tarım, hayvancılık ve tarım ekonomisi haberleri.</description>\n` +
        `    <language>tr</language>\n` +
        `    <lastBuildDate>${rssTarih(sonTarih)}</lastBuildDate>\n` +
        `    <atom:link href="${SITE_ORIGIN}/rss.xml" rel="self" type="application/rss+xml" />\n` +
        `${items.join('\n')}\n` +
        `  </channel>\n` +
        `</rss>\n`,
    );
  },
);

export const sitemap = onRequest(
  { region: REGION, memory: '256MiB', maxInstances: 3, invoker: 'public' },
  async (req, res) => {
    let haberlerDustu = false;
    const entries = STATIC_ROUTES.map((r) =>
      urlEntry({
        loc: `${SITE_ORIGIN}${r.path}`,
        changefreq: r.changefreq,
        priority: r.priority,
      }),
    );

    // Kategori sayfaları `robots.txt`te açık ve kendi içeriklerini sunucudan
    // veriyorlar (`categoryRenderer`); sitemap'te yoklarsa tarayıcı onları
    // yalnızca iç bağlantıdan bulur.
    for (const slug of NAV_KATEGORILER) {
      entries.push(
        urlEntry({
          loc: `${SITE_ORIGIN}/kategori/${slug}`,
          changefreq: 'daily',
          priority: '0.8',
        }),
      );
    }

    // İl bazlı mazot sayfaları. Uzun kuyruğun tamamı burada: "konya mazot
    // fiyatı" gibi aramalar jenerik "mazot fiyatı"ndan çok daha az rekabetli
    // ve arayan kişi tartışmasız çiftçi. 82 giriş (81 il + İstanbul'un iki
    // yakası; OPET iki yakayı ayrı fiyatlıyor).
    //
    // `/mazot/istanbul` BİLEREK YOK: o adres iki yakayı birden gösteren bir
    // takma ad, sitemap'e konsaydı aynı içerik üç adreste bildirilirdi.
    for (const il of Object.values(MAZOT_ILLERI)) {
      entries.push(
        urlEntry({
          loc: `${SITE_ORIGIN}/mazot/${il.slug}`,
          changefreq: 'daily',
          priority: '0.7',
        }),
      );
    }

    // İl sayfaları: YALNIZ yayımlanmış il haberi olanlar. Haberi olmayan il
    // sayfası `noindex` taşıyor; sitemap'e konsaydı Google'a çelişen iki
    // işaret gitmiş olurdu. İlk haber gelince kendiliğinden buraya girer.
    try {
      const ozet = await supabaseRpc('il_ozeti', {}, 10000);
      for (const r of Array.isArray(ozet) ? ozet : []) {
        if (!IL_ADLARI[r.il] || !(Number(r.sayi) > 0)) continue;
        entries.push(
          urlEntry({
            loc: `${SITE_ORIGIN}/il/${r.il}`,
            changefreq: 'daily',
            priority: '0.6',
          }),
        );
      }
    } catch (err) {
      console.error('sitemap il özeti', err);
    }

    // Son 12 haftanın özet sayfaları. Daha eskisine gerek yok: haftalık
    // derlemenin değeri güncelliğinde ve haberlerin kendisi zaten aşağıda
    // tek tek listeleniyor. Hafta hesabı ileri sarmak yerine imleci yedişer
    // gün geriye alarak yapılıyor; böylece yıl sonu ve 53 haftalık yıllar için
    // ayrı bir kural gerekmiyor.
    let cursor = new Date();
    for (let i = 0; i < 12; i++) {
      entries.push(
        urlEntry({
          loc: `${SITE_ORIGIN}/hafta/${isoWeekSlug(isoWeekOf(cursor))}`,
          changefreq: i === 0 ? 'daily' : 'monthly',
          priority: i === 0 ? '0.8' : '0.5',
        }),
      );
      cursor = new Date(cursor.getTime() - 7 * DAY_MS);
    }

    try {
      // 5000: sitemap protokolünün üst sınırı 50.000, ama tek dosyada bu kadarı
      // hem yanıt boyutu hem bellek açısından gereksiz. Arşiv bu sayıyı aşarsa
      // sitemap index'e bölmek gerekir.
      // Haber sayfasının aksine burada bekleyen bir okuyucu yok; isteği atan
      // tarama botu. Zaman aşımına uğrarsak Google yalnızca 10 statik adres
      // görür ve tüm arşiv sessizce indeksten düşer — bu, birkaç saniye
      // beklemekten çok daha pahalı. Onun için ayrı ve geniş bir bütçe.
      // SAYFA SAYFA: PostgREST 1.000 satırda SESSİZCE kesiyor.
      //
      // Buradaki istek `limit=5000` diyordu ve kimse itiraz etmiyordu —
      // ne hata, ne uyarı. 21 Kasım 2026'da ölçüldü: sitemap'te 1.000 tekil
      // haber vardı, veritabanında 1.546 yayındaki haber. Yani 546 haber
      // (arşivin %35'i) Google'a HİÇ bildirilmiyordu. Aynı tuzağa bu depoda
      // daha önce de düşülmüştü; sunucunun `db-max-rows` ayarı istemciden
      // gelen `limit`i sessizce eziyor.
      //
      // Sıralamaya `id` eklendi: `created_at` eşit olan satırlarda sıra
      // belirsiz kalıyor ve sayfa sınırında bir haber iki kez gelip bir
      // başkası hiç gelmeyebiliyor.
      const SAYFA_BOYU = 1000;
      // 20.000 haber = 40.000 adres; sitemap protokolünün tek dosya sınırı
      // 50.000. Arşiv buraya yaklaşırsa sitemap index'e bölmek gerekir.
      const TAVAN = 20000;
      const rows = [];
      for (let offset = 0; offset < TAVAN; offset += SAYFA_BOYU) {
        const parca = await supabaseGet(
          'articles?status=eq.published&select=id,created_at' +
            `&order=created_at.desc,id.desc&limit=${SAYFA_BOYU}&offset=${offset}`,
          20000,
        );
        const liste = Array.isArray(parca) ? parca : [];
        rows.push(...liste);
        if (liste.length < SAYFA_BOYU) break;
      }
      for (const row of rows) {
        if (!row?.id) continue;
        const trLoc = `${SITE_ORIGIN}/haber/${row.id}`;
        const enLoc = `${SITE_ORIGIN}/en/haber/${row.id}`;
        const lastmod = row.created_at ? String(row.created_at).slice(0, 10) : null;
        // Üçü de İKİ girişte de birebir aynı; hreflang karşılıklı olmazsa
        // Google bildirimi sessizce yok sayıyor.
        const alternates = [
          { hreflang: 'tr', href: trLoc },
          { hreflang: 'en', href: enLoc },
          { hreflang: 'x-default', href: trLoc },
        ];
        entries.push(
          urlEntry({ loc: trLoc, lastmod, changefreq: 'weekly', priority: '0.9', alternates }),
        );
        // İngilizcenin önceliği bir kademe aşağıda: çeviri Türkçeden türetiliyor
        // ve bir çakışmada kanonik olan Türkçe olmalı (`x-default` de oraya
        // gidiyor).
        entries.push(
          urlEntry({ loc: enLoc, lastmod, changefreq: 'weekly', priority: '0.7', alternates }),
        );
      }
    } catch (err) {
      // Haberler çekilemezse statik sayfalarla dönüyoruz ama 200 İLE
      // DEĞİL: yalnız statik sayfaları listeleyen bir sitemap, Google'a
      // "benim bütün adreslerim bunlar" demek ve haber adreslerini
      // indeksten düşürmeye davet eder. Gövde aynen gidiyor, kod 503.
      console.error('sitemap', err);
      haberlerDustu = true;
    }

    // Ülke dosyaları AYRI bir try içinde: haber sorgusu zaman aşımına
    // uğradığında dosyaların da düşmesi için bir sebep yok. Tek blokta
    // olsalardı beş bin haberi çekemeyen bir istek, on iki dosyayı da
    // indeksten düşürürdü.
    try {
      const rows = await supabaseGet(
        'country_dossier_index?select=slug,published_at&order=edition.desc&limit=200',
      );
      for (const row of Array.isArray(rows) ? rows : []) {
        if (!row?.slug) continue;
        entries.push(
          urlEntry({
            loc: `${SITE_ORIGIN}/ulke/${row.slug}`,
            lastmod: row.published_at
              ? String(row.published_at).slice(0, 10)
              : null,
            // Dosya yayımlandıktan sonra değişmiyor; haftalık tarama
            // gereksiz yere bütçe harcardı. Öncelik haberden yüksek:
            // tek bir dosya on üç bölüm ve ~4.800 kelime.
            changefreq: 'monthly',
            priority: '0.9',
          }),
        );
      }
    } catch (err) {
      console.error('sitemap dossiers', err);
    }

    res.set('Content-Type', 'application/xml; charset=utf-8');
    res.set('Cache-Control', 'public, max-age=600, s-maxage=3600');
    (haberlerDustu ? kesinti : (r, g) => r.status(200).send(g))(res,
      `<?xml version="1.0" encoding="UTF-8"?>\n` +
        // `xmlns:xhtml` ZORUNLU: tanımsız önek sitemap'in TAMAMINI
        // geçersiz kılar, yalnızca o satırları değil (§19.7).
        `<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"\n` +
        `        xmlns:xhtml="http://www.w3.org/1999/xhtml">\n` +
        `${entries.join('\n')}\n` +
        `</urlset>\n`,
    );
  },
);

// ═══════════════════════════════════════════════════════════════════════════
//  Bildirim İÇERİĞİ — yardımcılar
//
//  Bu bölüm yalnızca iki soruyu yanıtlar: HANGİ haber ve HANGİ metin.
//  Gönderim mekanizmasına — salt veri payload'ı, `webpush` başlıkları,
//  `sendEachForMulticast` çağrısı, service worker'daki gösterim ve tıklama
//  işleyicisi — dokunulmuyor. O kurulum çalışıyor ve buradaki hiçbir değişiklik
//  onu değiştirmiyor.
// ═══════════════════════════════════════════════════════════════════════════

/// Zamanlanmış işler bir okuyucunun isteğini bekletmiyor. Sayfa üretimi için
/// konan 2.5 saniyelik sınır (`SUPABASE_TIMEOUT_MS`) burada yalnızca gönderim
/// kaçırtır.
const NOTIFY_TIMEOUT_MS = 15000;

function hoursAgoIso(hours) {
  return new Date(Date.now() - hours * 3600 * 1000).toISOString();
}

/// Manşet sıralamasının aynısı: `hero_score / (yaş+1)^0.8`.
///
/// Bildirimin işaret ettiği haber, okuyucu uygulamaya girdiğinde manşetin
/// başında GÖRECEĞİ haber olmalı. Salt `created_at desc` bunu vermiyordu:
/// gecenin üçünde çekilmiş sıradan bir haber, sabaha karşı yayımlanmış önemli
/// bir gelişmenin önüne geçebiliyordu. İki yerde iki farklı "en önemli" tanımı
/// olması okuyucuya tutarsızlık olarak geri döner.
function freshnessScore(article) {
  const ageHours = Math.max(
    0,
    (Date.now() - new Date(article.created_at).getTime()) / 3600000,
  );
  return (article.hero_score ?? 5) / Math.pow(ageHours + 1, 0.8);
}

/// Son [hours] saatte bildirimi gönderilmiş haber kimlikleri.
///
/// Defter okunamazsa BOŞ küme döner. Tekrar koruması olmadan göndermek, hiç
/// göndermemekten iyi: defterin işi bildirimi engellemek değil, tekrarını
/// engellemek.
async function recentlyNotifiedIds(hours) {
  try {
    const rows = await supabaseGet(
      'notification_log?select=article_id&article_id=not.is.null' +
        `&sent_at=gte.${encodeURIComponent(hoursAgoIso(hours))}`,
      NOTIFY_TIMEOUT_MS,
    );
    return new Set((rows || []).map((r) => r.article_id));
  } catch (err) {
    console.error('Bildirim defteri okunamadı; tekrar koruması atlandı.', err);
    return new Set();
  }
}

/// Bir türün en son ne zaman gönderildiği (epoch ms). Kayıt yoksa 0.
async function lastSentAt(kind) {
  try {
    const rows = await supabaseGet(
      `notification_log?select=sent_at&kind=eq.${kind}` +
        '&order=sent_at.desc&limit=1',
      NOTIFY_TIMEOUT_MS,
    );
    if (!Array.isArray(rows) || rows.length === 0) return 0;
    return new Date(rows[0].sent_at).getTime();
  } catch (err) {
    console.error('Bildirim defteri okunamadı; sıklık sınırı atlandı.', err);
    return 0;
  }
}

/// Deftere yaz. Çağıranı HİÇBİR koşulda etkilemez — gönderim çoktan yapıldı,
/// defterin tutulamaması bildirimin gitmediği anlamına gelmez.
async function logNotification({ kind, path, title, articleId, success, failure }) {
  try {
    await supabaseRpc(
      'log_notification',
      {
        p_kind: kind,
        p_path: path,
        p_title: title ?? null,
        p_article: articleId ?? null,
        p_success: success ?? 0,
        p_failure: failure ?? 0,
      },
      NOTIFY_TIMEOUT_MS,
    );
  } catch (err) {
    console.error('Bildirim defterine yazılamadı:', err);
  }
}

/// Teslim edilemeyeceği KESİN olan token'ların hata kodları.
///
/// `messaging/invalid-argument` bilerek listede yok: bu kod bozuk bir payload
/// için de dönüyor ve o durumda TÜM token'lar için dönerdi. Listeye alınsaydı
/// tek bir payload hatası bütün aboneleri silerdi.
const DEAD_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

/// FCM tek çağrıda en fazla 500 token kabul ediyor.
const FCM_BATCH = 500;

/// Kayıtlı bütün cihazlar — tercihleriyle birlikte.
///
/// Eski kod `limit=500` ile tek sayfa çekiyordu; abone sayısı 500'ü geçtiğinde
/// sonraki cihazlar sessizce hiç bildirim almazdı. Sayfalama savunmacı: ek
/// sayfalarda bir hata olursa o ana kadar toplananlarla devam edilir, yani bu
/// değişiklik hiçbir koşulda eski davranıştan AZ token döndüremez.
///
/// `kinds` ve `locale` sütunları bir migration ile geliyor. Sütunlar HENÜZ
/// yokken bunları seçmek PostgREST'ten 400 aldırır; ilk sayfa hata verdiğinde
/// gönderilecek bir şey kalmadığı için bu, fonksiyonlar migration'dan önce
/// dağıtılırsa TÜM bildirimleri durdururdu. Bu yüzden sorgu bir kez de sütunsuz
/// biçimiyle deneniyor: o hâlde her cihaz "tercih belirtmemiş" sayılır ve
/// davranış bugünküyle birebir aynı olur.
async function fetchTokenRows() {
  const byToken = new Map();
  // Kademeli: önce il takibiyle, sütun yoksa onsuz, o da olmazsa sade.
  // `iller` okunamazsa il bildirimi kimseye gitmez ama öteki türler
  // tercihlere göre gitmeye devam eder.
  const kademeler = ['token,kinds,locale,iller', 'token,kinds,locale', 'token'];
  let columns = kademeler[0];

  const page = (sel, offset) =>
    supabaseGet(
      `push_tokens?select=${sel}&order=updated_at.desc` +
        `&limit=${FCM_BATCH}&offset=${offset}`,
      NOTIFY_TIMEOUT_MS,
    );

  for (let offset = 0; ; offset += FCM_BATCH) {
    let rows;
    try {
      rows = await page(columns, offset);
    } catch (err) {
      if (columns !== 'token') {
        // Neredeyse kesinlikle "sütun yok" hatası. Bir kademe sade sorguyla.
        console.error('Tercih sütunları okunamadı; sade sorguya düşülüyor.', err);
        columns = kademeler[kademeler.indexOf(columns) + 1];
        offset -= FCM_BATCH; // Aynı sayfayı tekrar dene.
        continue;
      }
      if (offset === 0) throw err; // İlk sayfa alınamadıysa gönderilecek bir şey yok.
      console.error('Token sayfalaması yarıda kesildi; eldekiyle devam.', err);
      break;
    }
    if (!Array.isArray(rows) || rows.length === 0) break;
    // `order=updated_at.desc` sayesinde bir token birden fazla sayfada
    // görünürse en güncel satırı kazanır.
    for (const r of rows) {
      if (r.token && !byToken.has(r.token)) byToken.set(r.token, r);
    }
    if (rows.length < FCM_BATCH) break;
  }

  return [...byToken.values()];
}

/// Cihaz bu türü istiyor mu?
///
/// `kinds` bir dizi DEĞİLSE (NULL, ya da sütun hiç okunamadı) kullanıcı bir
/// seçim yapmamıştır ve her şeyi alır — yani varsayılan her zaman "gönder"dir.
/// Dizi ise birebir uygulanır; boş dizi "hiçbirini istemiyorum" demektir ve
/// öyle davranılır (bkz. push_tokens migration'ındaki NULL/boş ayrımı).
function wantsKind(row, kind) {
  return Array.isArray(row.kinds) ? row.kinds.includes(kind) : true;
}

/// Kayıtlı bütün cihazlara gönderir.
///
/// Payload biçimi, `webpush` başlıkları ve `sendEachForMulticast` çağrısı dört
/// göndericide birebir aynıydı — dört kopya tek kopyaya indi. Gönderim
/// DAVRANIŞI aynen korundu; bu bir düzenleme, kurulum değişikliği değil.
///
/// Sıra kritik: gönderimden ÖNCE yalnızca token listesi okunur. Defter yazımı
/// ve ölü token temizliği gönderimden SONRA, kendi hata kalkanları içinde
/// çalışır. Bu iki yenilikten hiçbiri bir bildirimi engelleyemez.
async function sendToAll({ kind, title, body, titleEn, bodyEn, path, articleId, secici }) {
  const all = await fetchTokenRows();
  // `secici` verilmişse tür tercihi yerine o uygulanır (il bildirimi: yalnız
  // o ili AÇIKÇA takip eden cihazlar).
  const rows = all.filter((r) => (secici ? secici(r) : wantsKind(r, kind)));
  if (rows.length === 0) {
    console.log(
      `${kind}: gönderilecek cihaz yok (kayıtlı: ${all.length}).`,
    );
    return null;
  }

  // SALT VERİ (data-only) gönderiliyor — `notification` alanı BİLİNÇLİ olarak
  // yok. Payload'da `notification` bulunduğunda Firebase JS SDK'sı service
  // worker içinde şunları yapıyor:
  //   1. Bildirimi kendisi gösteriyor,
  //   2. ARDINDAN bizim onBackgroundMessage handler'ımızı da çağırıyor
  //      → aynı bildirim iki kez görünüyor,
  //   3. Kendi `notificationclick` işleyicisini devreye sokup
  //      `stopImmediatePropagation()` çağırıyor → bizim yönlendirme kodumuz hiç
  //      çalışmıyor ve tıklama ana sayfayı açıyor.
  // Salt veri gönderince gösterimin ve tıklamanın tek sahibi
  // web/firebase-messaging-sw.js oluyor.
  //
  // Salt veri gönderiminde FCM varsayılan olarak "normal" aciliyet uyguluyor.
  // Android'de cihaz Doze (derin uyku) modundayken normal aciliyetli push'lar
  // cihaz uyanana kadar bekletilebiliyor; haber bildirimi için bu kabul
  // edilemez bir gecikme. TTL bir gün: bir günden eski bir haber bildirimi
  // kuyrukta beklemesin.
  const messaging = mesajlasma();
  let successCount = 0;
  let failureCount = 0;
  const dead = [];

  // Metin dile göre ayrılıyor. İngilizce karşılık VERİLMEMİŞSE (ya da boşsa)
  // İngilizce seçmiş cihaz da Türkçe metni alır: yarım çevrilmiş bir bildirim
  // yerine anlaşılır bir bildirim. Adres iki grupta da aynı — sayfa zaten
  // okuyucunun kendi dilinde açılıyor.
  const filled = (s) => typeof s === 'string' && s.trim().length > 0;
  const hasEn = filled(titleEn) && filled(bodyEn);

  const trTokens = [];
  const enTokens = [];
  for (const r of rows) {
    if (hasEn && r.locale === 'en') enTokens.push(r.token);
    else trTokens.push(r.token);
  }

  // `kind` payload'a giriyor: service worker onu bildirimin verisinde saklıyor
  // ve tıklandığında uygulamaya geri veriyor (tıklama ölçümü). Gösterim ya da
  // yönlendirme bu alana BAĞLI DEĞİL — eski bir service worker'a ulaşan yeni
  // bir bildirim alanı yok sayar ve bugünkü gibi çalışır.
  const groups = [
    { tokens: trTokens, data: { title, body, path, kind } },
    { tokens: enTokens, data: { title: titleEn, body: bodyEn, path, kind } },
  ];

  for (const group of groups) {
    for (let i = 0; i < group.tokens.length; i += FCM_BATCH) {
      const batch = group.tokens.slice(i, i + FCM_BATCH);
      const response = await messaging.sendEachForMulticast({
        data: group.data,
        webpush: { headers: { Urgency: 'high', TTL: '86400' } },
        tokens: batch,
      });
      successCount += response.successCount;
      failureCount += response.failureCount;
      response.responses.forEach((r, idx) => {
        if (!r.success && DEAD_TOKEN_CODES.has(r.error?.code)) dead.push(batch[idx]);
      });
    }
  }

  console.log(
    `${kind} — başarılı: ${successCount}, başarısız: ${failureCount},` +
      ` cihaz: ${rows.length} (tr: ${trTokens.length}, en: ${enTokens.length},` +
      ` kapatan: ${all.length - rows.length})`,
  );

  // ─── Buradan sonrası teslimatı ETKİLEMEZ ────────────────────────────────
  await logNotification({
    kind,
    path,
    title,
    articleId,
    success: successCount,
    failure: failureCount,
  });

  // Ölü kayıt temizliği. `dead.length < rows.length` koşulu güvenlik kemeri:
  // beklenmedik bir sebeple HER token hata döndürürse hiçbir şey silinmez —
  // tek bir kötü gönderim abone listesini boşaltamaz.
  if (dead.length > 0 && dead.length < rows.length) {
    try {
      const removed = await supabaseRpc(
        'prune_push_tokens',
        { p_tokens: dead },
        NOTIFY_TIMEOUT_MS,
      );
      console.log(`${kind}: ${removed} ölü token kayıttan düşürüldü.`);
    } catch (err) {
      console.error('Ölü token temizliği başarısız:', err);
    }
  }

  return { successCount, failureCount };
}

// ─── Günün Gündemi (Her Gün 07:00) ─────────────────────────────────────────
//
// Saat 09:30'dan 07:00'a çekildi. Hedef kitle — üretici, tüccar, ziraat
// mühendisi — iş gününe erken başlıyor ve fiyat/piyasa içeriği iş gününden
// ÖNCE değerli. 09:30 hem geç kalıyor hem de günün en yoğun saatiyle yarışıyordu.
export const morningBriefing = onSchedule(
  {
    schedule: '0 7 * * *',
    timeZone: 'Europe/Istanbul',
    region: REGION,
    retryCount: 3,
  },
  async (event) => {
    try {
      // 1. SON 24 SAATTE yayımlananlar.
      //
      // Eski sorguda zaman penceresi HİÇ YOKTU: `order=created_at.desc&limit=1`.
      // Yayın akışında üç haftalık bir boşluk gerçekten yaşandı
      // (2026-07-14 → 08-06) ve o üç hafta boyunca her sabah üç hafta önceki
      // haber "Sabah Özeti 🌅" başlığıyla gönderildi. Bir haber uygulamasının
      // güvenilirliğine en çok zarar veren şey budur.
      const rows = await supabaseGet(
        `articles?status=eq.published${VITRIN}` +
          `&created_at=gte.${encodeURIComponent(hoursAgoIso(24))}` +
          '&select=id,title,title_en,image_url,hero_score,created_at,breaking_notified_at' +
          '&order=created_at.desc&limit=200',
        NOTIFY_TIMEOUT_MS,
      );

      // Dün hiç haber yayımlanmadıysa duyurulacak gündem de yok. Sessizlik
      // bayat haberden iyi.
      if (!Array.isArray(rows) || rows.length === 0) {
        console.log('Günün gündemi: son 24 saatte yayımlanmış haber yok, gönderilmedi.');
        return;
      }

      // 2. Zaten duyurulmuş olanları ele. Gece son dakika olarak giden haber
      //    sabah ikinci kez gitmemeli.
      //
      //    Defter yeni; ondan eski olan `breaking_notified_at` damgası da ayrıca
      //    kontrol ediliyor. İkisi de aynı soruyu soruyor, biri geçmişi biliyor.
      const alreadySent = await recentlyNotifiedIds(24);
      const breakingCutoff = Date.now() - 24 * 3600 * 1000;
      const fresh = rows.filter(
        (a) =>
          !alreadySent.has(a.id) &&
          !(
            a.breaking_notified_at &&
            new Date(a.breaking_notified_at).getTime() >= breakingCutoff
          ),
      );

      if (fresh.length === 0) {
        console.log('Günün gündemi: son 24 saatteki her haber zaten duyurulmuş.');
        return;
      }

      // 3. Manşetin kendi kuralıyla seç — okuyucu uygulamaya girdiğinde
      //    bildirimdeki haberi manşetin başında bulsun.
      const article = fresh.reduce(
        (best, a) => (freshnessScore(a) > freshnessScore(best) ? a : best),
      );

      // 4. Metin.
      //
      // BAŞLIK = haberin manşeti. Eskiden 'Tarım Portalı - Sabah Özeti 🌅'
      // yazıyordu; işletim sistemi bildirimin üstünde zaten "Tarım Portalı"
      // gösteriyor, yani ilk 14 karakter her gün tekrarlanan ölü metindi. Her
      // gün aynı olan bir başlık okuyucuya "bunu görmezden gel" refleksi
      // öğretir ve manşeti ikinci satıra, yani göz gezdirilmeyen alana iter.
      //
      // GÖVDE = teşvik + ölçek. Okuyucu, dokunuşun arkasında tek haber değil
      // bir gündem olduğunu bilmeli: eski bildirim 51 haberin yayımlandığı bir
      // günde tek haberden söz ediyor ve kendine "özet" diyordu.
      const title = truncate(toPlainText(article.title), 140) || 'Günün gündemi';
      const body =
        rows.length > 1
          ? `🌅 Günün gündeminde ${rows.length} haber var — güne buradan başlayın.`
          : '🌅 Bugünün gündemi — güne buradan başlayın.';
      const path = `/haber/${article.id}`;

      // İngilizce karşılık. `title_en` boşsa `titleEn` de boş kalır ve
      // `sendToAll` o cihazları Türkçe gruba düşürür — yarı çevrilmiş bir
      // bildirim (İngilizce gövde + Türkçe manşet) göndermek istemiyoruz.
      const titleEn = truncate(toPlainText(article.title_en), 140);
      const bodyEn =
        rows.length > 1
          ? `🌅 ${rows.length} stories on today's agenda — start your day here.`
          : "🌅 Today's agenda — start your day here.";

      // 5. Gönder. Deftere yazma da `sendToAll` içinde: yarın sabah aynı haber
      //    ikinci kez seçilmesin.
      await sendToAll({
        kind: 'morning',
        title,
        body,
        titleEn,
        bodyEn,
        path,
        articleId: article.id,
      });
    } catch (err) {
      console.error('Günün gündemi gönderilirken hata oluştu:', err);
    }
  }
);

// ─── Haftanın Öne Çıkanı (Pazar 19:00) ─────────────────────────────────────
//
// Pazartesi 10:00'dan Pazar 19:00'a alındı: geriye dönük özet, okuyucunun vakti
// olduğu saatte okunur. Pazartesi sabahı haftanın en yoğun anıyla yarışıyordu.
//
// ── "En çok okunan" neden yazmıyor ───────────────────────────────────────
// Eski sorgu `order=view_count.desc` idi ve bildirimin adı "Haftanın Öne
// Çıkanı"ydı. Sayaç çalışıyor (`increment_view_count` RPC'si var), ama ölçek
// yok: 374 haberde toplam 533 okuma, medyan 1, 153 haber sıfır. Yedi günlük
// pencerede satırların çoğu 0 veya 1'de berabere kalıyor ve PostgREST
// beraberlikte KEYFİ bir satır döndürüyor — yani "haftanın en çok okunanı"
// pratikte kura çekiyordu.
//
// Ölçemediğimiz bir metriği iddia etmek, iddia etmemekten kötü. Sıralama şimdilik
// editöryel önem puanı (`hero_score`) ile yapılıyor ve metin "öne çıkan" diyor.
// Okuma sayacı güvenilir hâle geldiğinde (cihaz başına tekilleştirme + okuma
// eşiği) buradaki ölçüt gerçek okunmaya çevrilecek.
//
// Tazelik çarpanı burada BİLEREK yok: haftalık özette yaşa bölmek her hafta
// Pazar günkü haberi seçerdi, oysa soru "bu haftanın en önemlisi".
export const weeklyBriefing = onSchedule(
  {
    schedule: '0 19 * * 0', // Her Pazar 19:00
    timeZone: 'Europe/Istanbul',
    region: REGION,
    retryCount: 3,
  },
  async (event) => {
    try {
      // Pencere TAKVİM HAFTASI, "son 168 saat" değil.
      //
      // `hoursAgoIso(7 * 24)` Pazar 19:00'da GEÇEN Pazar 19:00'a kadar
      // uzanıyordu: iki ayrı takvim haftasının parçalarını karıştıran, hiçbir
      // adrese karşılık gelmeyen ve her çalıştırmada başka bir sonuç veren bir
      // aralık. Artık pencere ile bildirimin götürdüğü SAYFA aynı yedi günü
      // gösteriyor — aynı ISO hafta aritmetiğinin iki ayrı uygulaması
      // olduğu için (bkz. lib/core/utils/iso_week.dart) ikisi 2020-2035
      // arasındaki her hafta için birebir aynı sonucu veriyor.
      //
      // Pazar 19:00'da içinde bulunulan ISO hafta, birkaç saat sonra kapanacak
      // olan haftadır; yani özetlenecek hafta budur.
      const week = isoWeekOf(new Date());
      const { start, end } = isoWeekRange(week);

      const rows = await supabaseGet(
        `articles?status=eq.published${VITRIN}` +
          `&created_at=gte.${encodeURIComponent(start.toISOString())}` +
          `&created_at=lt.${encodeURIComponent(end.toISOString())}` +
          '&select=id,title,title_en,hero_score,created_at' +
          '&order=hero_score.desc.nullslast,created_at.desc&limit=300',
        NOTIFY_TIMEOUT_MS,
      );

      // Boş hafta = gönderilecek özet yok.
      if (!Array.isArray(rows) || rows.length === 0) {
        console.log(`Haftalık özet: ${isoWeekSlug(week)} haftasında haber yok, gönderilmedi.`);
        return;
      }

      // Başlık bir SORU, gövde somut kanca.
      //
      // Manşetin kendisini başlığa koymak yanlış olurdu: okuyucu başlığa
      // dokununca o haberin açılmasını bekler, oysa adres haftalık özet
      // sayfası. Bildirim ne vaat ediyorsa oraya gitmeli.
      const top = rows[0];
      const headline = truncate(toPlainText(top.title), 90);
      const title = `📅 Bu Hafta Neler Oldu?`;
      const body = truncate(
        `${rows.length} haber yayımlandı. Öne çıkan: ${headline}`,
        160,
      );

      // İngilizce gövde yalnızca manşetin İngilizcesi varsa kuruluyor; yoksa
      // `bodyEn` boş kalır ve bu bildirim İngilizce cihazlara da Türkçe gider.
      const headlineEn = truncate(toPlainText(top.title_en), 90);
      const titleEn = '📅 Your Week in Review';
      const bodyEn = headlineEn
        ? truncate(
            `${rows.length} stories published. Top story: ${headlineEn}`,
            160,
          )
        : '';

      await sendToAll({
        kind: 'weekly',
        title,
        body,
        titleEn,
        bodyEn,
        path: `/hafta/${isoWeekSlug(week)}`,
        // `articleId` BİLEREK boş: bu bildirim bir habere değil derleme
        // sayfasına gidiyor. Manşeti "duyurulmuş" saymak, yarın sabahki
        // gündemin o habere DOĞRUDAN bağlanmasını engellerdi
        // (bkz. `recentlyNotifiedIds`).
        articleId: null,
      });
    } catch (err) {
      console.error('Haftalık özet gönderilirken hata oluştu:', err);
    }
  }
);

// ─── Yazar Bülteni (18:00 kontrolü, en fazla 72 saatte bir) ────────────────
//
// ── Eski filtre neden yanlıştı ────────────────────────────────────────────
// Ölçüt "kaynak adı doluysa ve içinde 'tarım' geçmiyorsa bu bir yazardır" idi.
// Son 8 yayın günü bu kuralla simüle edildiğinde 3 gün ajansı yazar ilan
// ediyordu: "Yeni Yazar Analizi: Dünya Gazetesi ✍️", "... TMO ✍️",
// "... Nature Food ✍️". Üstelik `toLowerCase()` Türkçe'de güvenilir değil ve
// `limit=10` günde 51 haber yayımlanan bir akışta köşe yazısını pencerenin
// dışında bırakıyordu.
//
// Veritabanında bu sorunun doğru cevabı zaten var: `content_type`. 374 haberin
// 38'i 'Köşe Yazısı'. Tahmin etmek yerine alanı soruyoruz.
//
// ── Neden seyreltildi ─────────────────────────────────────────────────────
// Ölçüme göre köşe yazısı 8 günün 5'inde yayımlanıyor; günlük gönderim haftada
// ~5 bildirim demekti ve bunlar sabah gündemine EKLENİYORDU. 72 saatlik sınır
// bunu haftada ~2'ye indiriyor. Sınır cron'a değil koda konuyor: yazılar
// takvime göre çıkmıyor, o yüzden "her gün bak, ama 72 saatte birden fazla
// gönderme" doğru davranış — sabit günlere bağlansaydı yeni bir yazı üç gün
// boyunca duyurulmadan bekleyebilirdi.
export const authorBulletin = onSchedule(
  {
    schedule: '0 18 * * *',
    timeZone: 'Europe/Istanbul',
    region: REGION,
    retryCount: 3,
  },
  async (event) => {
    try {
      // 1. Sıklık sınırı — gönderimden ÖNCE, boşuna sorgu atmamak için.
      const since = await lastSentAt('author');
      if (since > 0 && Date.now() - since < 72 * 3600 * 1000) {
        console.log('Yazar bülteni: son 72 saatte gönderildi, atlandı.');
        return;
      }

      // 2. Son 24 saatin köşe yazıları. `limit` 10'dan 50'ye çıktı: filtre artık
      //    sorguda olduğu için 50 satır zaten yalnızca köşe yazısı.
      const rows = await supabaseGet(
        `articles?status=eq.published${VITRIN}` +
          `&created_at=gte.${encodeURIComponent(hoursAgoIso(24))}` +
          `&content_type=eq.${encodeURIComponent('Köşe Yazısı')}` +
          '&select=id,title,title_en,source_name,hero_score,created_at' +
          '&order=created_at.desc&limit=50',
        NOTIFY_TIMEOUT_MS,
      );
      if (!Array.isArray(rows) || rows.length === 0) {
        console.log('Yazar bülteni: son 24 saatte köşe yazısı yok.');
        return;
      }

      // 3. Zaten duyurulmuş olanı tekrarlama; kalanların en önemlisini seç.
      const alreadySent = await recentlyNotifiedIds(72);
      const fresh = rows.filter((a) => !alreadySent.has(a.id));
      if (fresh.length === 0) {
        console.log('Yazar bülteni: bekleyen yazıların hepsi duyurulmuş.');
        return;
      }
      const article = fresh.reduce(
        (best, a) => ((a.hero_score ?? 0) > (best.hero_score ?? 0) ? a : best),
      );

      // 4. Metin. BAŞLIK yazının kendi başlığı; yazar adı gövdede.
      //
      // Eskiden tam tersiydi: başlıkta yazar adı, gövdede yazının başlığı. Ama
      // okuyucu bildirimde önce başlığa bakıyor ve "Yeni Yazar Analizi: X ✍️"
      // hiçbir şey anlatmıyor — yazının NE dediği ikinci satırda kalıyordu.
      //
      // "Köşe yazısı — Ad" tire ile yazıldı; "Ad'ın köşe yazısı" biçimi Türkçe
      // ek uyumu gerektiriyor ve kaynak adı veriden geldiği için (Zeynep Aksoy,
      // TMO, Food Chemistry Journal) doğru eki kod içinde üretmek mümkün değil.
      const title =
        truncate(toPlainText(article.title), 140) || 'Yeni köşe yazısı';
      const author = (article.source_name || '').trim();
      const body = author
        ? `✍️ Köşe yazısı — ${author}`
        : '✍️ Günün köşe yazısı yayımlandı.';
      const path = `/haber/${article.id}`;

      // İngilizcede ek uyumu sorunu yok, ama kaynak adı veriden geldiği için
      // gövde yine aynı tire biçimini kullanıyor.
      const titleEn = truncate(toPlainText(article.title_en), 140);
      const bodyEn = author
        ? `✍️ Column — ${author}`
        : '✍️ Today’s column is out.';

      await sendToAll({
        kind: 'author',
        title,
        body,
        titleEn,
        bodyEn,
        path,
        articleId: article.id,
      });
    } catch (err) {
      console.error('Yazar bülteni gönderilirken hata oluştu:', err);
    }
  }
);

// ─── Son Dakika / Kırılım Haberleri (Her 30 Dakikada Bir Kontrol) ────────
// ─── İl bildirimleri ───────────────────────────────────────────────────────
//
// Yeni bir il haberi ('il' ya da 'ikisi') yayımlanınca o ili takip eden
// cihazlara gider. Ayrı bir zamanlayıcı AÇILMADI: son dakika denetimiyle
// aynı yarım saatlik koşuda çalışıyor. Bir ilde aynı koşuda birden çok
// haber varsa tek bildirim, il sayfasına.
async function ilBildirimleri() {
  const rows = await supabaseRpc('il_bildirimlerini_sahiplen', {}, NOTIFY_TIMEOUT_MS);
  if (!Array.isArray(rows) || rows.length === 0) return;
  const gruplar = new Map();
  for (const r of rows) {
    if (!r?.il || !IL_ADLARI[r.il]) continue;
    if (!gruplar.has(r.il)) gruplar.set(r.il, []);
    gruplar.get(r.il).push(r);
  }
  for (const [il, haberler] of gruplar) {
    const ad = IL_ADLARI[il];
    const tek = haberler.length === 1 ? haberler[0] : null;
    const enBaslik = tek ? toPlainText(tek.title_en ?? '') : '';
    try {
      await sendToAll({
        kind: 'il',
        secici: (t) => Array.isArray(t.iller) && t.iller.includes(il),
        title: `📍 ${ad}`,
        body: tek
          ? truncate(toPlainText(tek.title), 160)
          : `${ad}: ${haberler.length} yeni haber`,
        titleEn: `📍 ${ad}`,
        bodyEn: tek
          ? truncate(enBaslik, 160)
          : `${ad}: ${haberler.length} new stories`,
        path: tek ? `/haber/${tek.id}` : `/il/${il}`,
        articleId: tek ? tek.id : null,
      });
    } catch (err) {
      console.error(`İl bildirimi (${il}) gönderilemedi:`, err);
    }
  }
}

export const breakingNewsCheck = onSchedule(
  {
    schedule: '*/30 * * * *', // Her 30 dakikada bir
    timeZone: 'Europe/Istanbul',
    region: REGION,
  },
  async (event) => {
    // İl bildirimleri ÖNCE ve kendi kalkanıyla: aşağıdaki son dakika
    // akışı aday yoksa erken dönüyor.
    try {
      await ilBildirimleri();
    } catch (err) {
      console.error('İl bildirimleri:', err);
    }
    try {
      // Aday haberi veritabanından "sahiplen": seçme ve damgalama tek atomik
      // ifadede yapılıyor (bkz. 20260811120000_breaking_news_claim.sql).
      //
      // Eskiden burada `created_at >= now() - 30dk` filtresi vardı ve bu,
      // yayında duran ESKİ bir haberin sonradan son dakika işaretlenmesini hiç
      // görmüyordu; haber ne kadar önemli olursa olsun bildirim çıkmıyordu.
      // Artık ölçüt haberin yaşı değil, "bu haber için daha önce bildirim
      // gönderildi mi" sorusu. Elle tetiklenen çalıştırmalar da bu sayede
      // beklendiği gibi gönderim yapıyor.
      const rows = await supabaseRpc('claim_breaking_article');
      const article = Array.isArray(rows) && rows.length > 0 ? rows[0] : null;

      if (!article) return; // Bildirilmemiş son dakika haberi yok.

      // İngilizce başlık ayrı bir sorguyla alınıyor: `claim_breaking_article()`
      // yalnızca `(id, title)` döndürüyor ve dönüş tipini değiştirmek
      // fonksiyonu DROP etmeyi gerektirirdi — çalışan tek atomik sahiplenme
      // yolunu bunun için riske atmaya değmez.
      //
      // Sorgu tamamen korumalı: başarısız olursa `titleEn` boş kalır, cihazlar
      // Türkçe metni alır. Yani bu ek adım hiçbir koşulda bildirimi engellemez.
      let titleEnRaw = '';
      try {
        const enRows = await supabaseGet(
          `articles?id=eq.${encodeURIComponent(article.id)}&select=title_en&limit=1`,
          NOTIFY_TIMEOUT_MS,
        );
        if (Array.isArray(enRows) && enRows.length > 0) {
          titleEnRaw = enRows[0].title_en ?? '';
        }
      } catch (err) {
        console.error('Son dakika: İngilizce başlık okunamadı, Türkçe gidiyor.', err);
      }
      const bodyEn = truncate(toPlainText(titleEnRaw), 160);

      // Türkçe metin AYNEN korundu — bu bildirim doğru çalışıyor. Değişiklikler
      // gönderimin ortak yoldan geçmesi (defter + sabah tekrarının önlenmesi) ve
      // İngilizce seçen cihazlara İngilizce metin gitmesi.
      await sendToAll({
        kind: 'breaking',
        title: '🚨 Son Dakika Gelişmesi',
        body: toPlainText(article.title) || 'Son dakika gelişmesi yayımlandı.',
        titleEn: '🚨 Breaking News',
        bodyEn,
        path: `/haber/${article.id}`,
        articleId: article.id,
      });
    } catch (err) {
      console.error('Son dakika haberi kontrol edilirken hata oluştu:', err);
    }
  }
);

// ─── Zamanlanmış yayın (denetim maddesi 20) ────────────────────────────────
//
// Panelde "yarın 09:00'da çıksın" denen haber `scheduled_at` dolu ve
// `status='reviewing'` olarak bekliyor. Bu fonksiyon beş dakikada bir bakıp
// vakti gelenleri yayına alıyor.
//
// İŞİN TAMAMI VERİTABANINDA: `zamanlanmislari_yayinla()` seçmeyi ve yazmayı
// TEK ifadede yapıyor. Burada seçip sonra ayrı bir istekle güncellemek,
// iki çağrı arasında aynı haberi iki kez yayınlama ihtimali açardı.
//
// Beş dakika neden yeterli: yayın saati dakika hassasiyetinde bir söz değil.
// Daha sık koşmak, boş geçen çağrıların sayısını on iki katına çıkarırdı.
export const zamanlanmisYayin = onSchedule(
  {
    schedule: '*/5 * * * *',
    timeZone: 'Europe/Istanbul',
    region: REGION,
  },
  async () => {
    try {
      const sonuc = await supabaseRpc('zamanlanmislari_yayinla');
      const sayi = typeof sonuc === 'number' ? sonuc : Number(sonuc) || 0;
      if (sayi > 0) {
        console.log(`[zamanlanmisYayin] ${sayi} haber yayına alındı.`);
      }
    } catch (hata) {
      // Koşu düşse bile haberler kaybolmuyor: `scheduled_at` yerinde duruyor,
      // bir sonraki koşu aynı haberleri yine bulur. O yüzden burada yeniden
      // denemeye gerek yok.
      console.error('[zamanlanmisYayin] hata:', hata);
    }
  },
);

// ─── IndexNow — yeni haberi dakikalar içinde bildir ────────────────────────
//
// Bing, Yandex ve Seznam IndexNow'u destekliyor: bir adres bildirildiğinde
// taramayı beklemeden kuyruğa alıyorlar. Google KATILMIYOR; oraya haber
// sitemap'teki `lastmod` üzerinden gidiyor, bu fonksiyon Google'ı
// etkilemiyor (CLAUDE.md §19.9).
//
// 15 KASIM 2026'DA DEPOYA YAZILDI. Fonksiyon canlıda çalışıyordu ama kaynağı
// ne bu depoda ne de makinede vardı — yalnız Google'ın derleme kovasında.
// Böyle bir fonksiyon değiştirilemez, denetlenemez ve bir kaza onu geri
// getirilemez şekilde yok edebilir. Yeniden yazıldı; anahtar da yenilendi
// (eskisi yalnız dağıtılmış pakette duruyordu).
//
// PENCERE BİLEREK ÖRTÜŞÜYOR: koşu her 30 dakikada, pencere son 45 dakika.
// Bir koşu hata alırsa haber kaybolmasın diye. Aynı adresin iki kez
// gönderilmesi IndexNow'da hata değil.
export const indexNowPing = onSchedule(
  {
    schedule: '*/30 * * * *',
    timeZone: 'Europe/Istanbul',
    region: REGION,
  },
  async () => {
    try {
      const esik = new Date(Date.now() - 45 * 60 * 1000).toISOString();
      const satirlar = await supabaseGet(
        `articles?select=id,slug&status=eq.published` +
          `&created_at=gte.${encodeURIComponent(esik)}` +
          `&order=created_at.desc&limit=100`,
        10000,
      );

      if (!Array.isArray(satirlar) || satirlar.length === 0) {
        console.log('indexNow: bildirilecek yeni haber yok.');
        return;
      }

      // Adresler uygulamanın yönlendirmesiyle AYNI biçimde kurulmalı:
      // `/haber/:id`. Slug'a göre bir adres yok; yanlış adres bildirmek
      // dizine 404 sokmak demek.
      const urlList = satirlar.map((x) => `${SITE_ORIGIN}/haber/${x.id}`);

      const yanit = await fetch('https://api.indexnow.org/indexnow', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=utf-8' },
        body: JSON.stringify({
          host: new URL(SITE_ORIGIN).host,
          key: INDEXNOW_KEY,
          keyLocation: `${SITE_ORIGIN}/${INDEXNOW_KEY}.txt`,
          urlList,
        }),
      });

      // 200 ve 202 başarı. 403 neredeyse her zaman tek bir şey demek:
      // anahtar dosyası site kökünde yok ya da içeriği anahtarla
      // uyuşmuyor. Sessiz geçilmemeli, yoksa aylarca hiçbir şey dizine
      // girmez ve kimse fark etmez.
      if (yanit.status === 403) {
        console.error(
          `indexNow: 403 — anahtar dosyası doğrulanamadı. ` +
            `${SITE_ORIGIN}/${INDEXNOW_KEY}.txt yayında mı?`,
        );
        return;
      }
      if (!yanit.ok && yanit.status !== 202) {
        console.error(`indexNow: beklenmeyen yanıt ${yanit.status}`);
        return;
      }
      console.log(`indexNow: ${urlList.length} adres bildirildi (${yanit.status}).`);
    } catch (hata) {
      // Kaybolan bir şey yok: bir sonraki koşunun penceresi örtüşüyor.
      console.error('indexNow hatası:', hata);
    }
  },
);

// ═══════════════════════════════════════════════════════════════════════════
//  SOSYAL KUYRUK TETİĞİ — zamanlamayı GitHub'dan Cloud Scheduler'a taşıyan
//  köprü
// ───────────────────────────────────────────────────────────────────────────
//  NEDEN VAR. Sosyal kuyruğunu boşaltan iş `tarim_ai_pipeline` deposunda,
//  GitHub Actions'ta koşuyor — Python, Pillow, gömülü font ve Graph kapısı
//  orada. Sorun o iş değil, onu BAŞLATAN şey.
//
//  GitHub'ın `schedule:` tetiği bu depoda güvenilir değil. ÖLÇÜLDÜ:
//
//    `haber-cekimi` cron'u 2 Eylül 2026'da `45 4 * * *` (04:45 UTC) olarak
//    eklendi. İlk zamanlanmış koşu 3 KASIM'da geldi — iki ay sonra. Sonraki
//    yedi gün koştu; gerçekleşen saatler 11:21, 12:23, 12:35, 12:45 ve
//    13:24 UTC, yani 6,5–8,6 saat gecikmeli. Her gün.
//
//  `sosyal_yayin` iş akışı 3 Aralık 2026'da `7,22,37,52 * * * *` ile
//  eklendi ve iki buçuk saatte TEK bir zamanlanmış koşu vermedi; aynı
//  dakikada elle tetiklendiğinde anında koştu. Gecikip düşen şey yalnız
//  `schedule:`; `workflow_dispatch` o kuyruğa hiç girmiyor.
//
//  Bu fonksiyon bu yüzden var ve TEK İŞİ tetiği çekmek. Ağır işin yeri
//  değişmiyor.
//
//  NEDEN ÖNCE "İŞ VAR MI" DİYE SORUYOR. Her 15 dakikada koşu tetiklemek
//  günde 96 Actions koşusu demek; özel depoda ayda ~2880 dakika, ücretsiz
//  kota 2000. Gerçek hacim günde ~20-30 satır — yani koşuların çoğu boşa
//  giderdi. Kapı `sosyal_kuyrukta_is_var()`: tek boolean, içerik sızdırmaz
//  (anon anahtarı `sosyal_gonderiler`i okuyamıyor, ölçüldü).
//
//  TAVANA TAKILAN SATIR KAPIYI AÇIK TUTMUYOR. Gönderici günlük tavana
//  takıldığında o mecranın kuyruktaki satırlarının `planlanan` zamanını
//  pencerenin serbest kalacağı ana atıyor; kapı `planlanan <= now()`
//  bakıyor. Yoksa tavanı dolmuş tek bir Instagram satırı gün boyu boşuna
//  koşu tetiklerdi.
//
//  BELİRTEÇ SECRET MANAGER'DA, `config.js`TE DEĞİL. `tarim_app` HERKESE
//  AÇIK bir depo; oraya yazılan bir GitHub belirteci yayımlanmış sayılır.
//  Yetki en dar hâliyle yeter: yalnız `tarim_ai_pipeline` üzerinde
//  "Actions: Read and write".
//
//  İŞ AKIŞINDAKİ `schedule:` KALDIRILMADI — bedava yedek. Saatler sonra da
//  olsa ateşlenirse kuyruğu boşaltır; iş akışının `concurrency` grubu iki
//  koşunun üst üste binmesini zaten engelliyor.
// ═══════════════════════════════════════════════════════════════════════════

const GITHUB_DEPO = 'Bubaso/tarim_ai_pipeline';
const GITHUB_IS_AKISI = 'sosyal_yayin.yml';

export const sosyalKuyrukTetigi = onSchedule(
  {
    schedule: '7,22,37,52 * * * *',
    timeZone: 'Europe/Istanbul',
    region: REGION,
    secrets: ['GITHUB_ACTIONS_BELIRTECI'],
  },
  async () => {
    const belirtec = process.env.GITHUB_ACTIONS_BELIRTECI;
    if (!belirtec) {
      // SESSİZ GEÇİLMEMELİ. Belirteç yoksa hiçbir gönderi gitmez ve bu
      // hiçbir ekranda görünmez — panelde satırlar "kuyrukta" takılı kalır,
      // sebebi burada yazar.
      console.error(
        'sosyalKuyrukTetigi: GITHUB_ACTIONS_BELIRTECI sırrı yok — ' +
          'kuyruk boşaltılamıyor.',
      );
      return;
    }

    let isVar;
    try {
      isVar = await supabaseRpc('sosyal_kuyrukta_is_var');
    } catch (hata) {
      // Kapı okunamadıysa TETİKLE. Yanılmanın iki yönü eşit değil:
      // boşuna koşu bir dakika Actions süresi, kaçırılan koşu ise
      // gitmeyen bir gönderi.
      console.warn('sosyalKuyrukTetigi: kapı okunamadı, yine de tetikleniyor:', hata);
      isVar = true;
    }
    if (isVar !== true) return;

    try {
      const yanit = await fetch(
        `https://api.github.com/repos/${GITHUB_DEPO}/actions/workflows/` +
          `${GITHUB_IS_AKISI}/dispatches`,
        {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${belirtec}`,
            Accept: 'application/vnd.github+json',
            'X-GitHub-Api-Version': '2022-11-28',
            'Content-Type': 'application/json',
            'User-Agent': 'tarim-portali-kuyruk-tetigi',
          },
          body: JSON.stringify({ ref: 'main' }),
        },
      );

      // Başarıda GitHub 204 döndürüyor, gövde YOK.
      if (yanit.status === 204) {
        console.log('sosyalKuyrukTetigi: koşu tetiklendi.');
        return;
      }
      if (yanit.status === 401 || yanit.status === 403) {
        console.error(
          `sosyalKuyrukTetigi: ${yanit.status} — belirteç süresi dolmuş ya ` +
            'da "Actions: Read and write" yetkisi yok.',
        );
        return;
      }
      if (yanit.status === 404) {
        // 404 yetkisiz belirteçte de dönüyor: GitHub özel depoyu YOK gibi
        // gösteriyor. Yani bu satır "iş akışı silinmiş" demek zorunda değil.
        console.error(
          'sosyalKuyrukTetigi: 404 — iş akışı bulunamadı ya da belirtecin ' +
            `${GITHUB_DEPO} deposuna erişimi yok.`,
        );
        return;
      }
      console.error(
        `sosyalKuyrukTetigi: beklenmeyen yanıt ${yanit.status} ` +
          `${(await yanit.text()).slice(0, 200)}`,
      );
    } catch (hata) {
      // Kaybolan bir şey yok: satırlar kuyrukta duruyor, 15 dakika sonraki
      // koşu aynı satırları yine bulur.
      console.error('sosyalKuyrukTetigi hatası:', hata);
    }
  },
);

// ─── Hikâye üretici tetiği (13 Ara 2026) ────────────────────────────────────
// `tarim_app` deposundaki "Hikaye üretici" iş akışının `schedule:` satırı
// saat başı diyor, ama GitHub saatlik cron'u kısıyor: gerçekte günde 1-2 kez
// koşuyordu (12 Ara 14:35, 13 Ara 06:29) ve şerit gün içinde boş kalıyordu.
// Sosyal kuyruktaki çözümün aynısı: zamanı Cloud Scheduler tutuyor, iş
// akışını `workflow_dispatch` ile çağırıyor. İş akışının kendi cron'u yedek
// olarak duruyor; iki koşu çakışırsa iş akışındaki `concurrency` ikincisini
// bekletiyor, hikâye tekrarını betiğin 7 günlük tekillik kontrolü önlüyor.
const HIKAYE_DEPO = 'Bubaso/tarim_app';
const HIKAYE_IS_AKISI = 'generate_stories.yml';

export const hikayeUreticiTetigi = onSchedule(
  {
    schedule: '5 * * * *',
    timeZone: 'Europe/Istanbul',
    region: REGION,
    secrets: ['GITHUB_ACTIONS_BELIRTECI'],
  },
  async () => {
    const belirtec = process.env.GITHUB_ACTIONS_BELIRTECI;
    if (!belirtec) {
      console.error('hikayeUreticiTetigi: GITHUB_ACTIONS_BELIRTECI sırrı yok.');
      return;
    }
    try {
      const yanit = await fetch(
        `https://api.github.com/repos/${HIKAYE_DEPO}/actions/workflows/` +
          `${HIKAYE_IS_AKISI}/dispatches`,
        {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${belirtec}`,
            Accept: 'application/vnd.github+json',
            'X-GitHub-Api-Version': '2022-11-28',
            'Content-Type': 'application/json',
            'User-Agent': 'tarim-portali-hikaye-tetigi',
          },
          body: JSON.stringify({ ref: 'main' }),
        },
      );
      if (yanit.status === 204) {
        console.log('hikayeUreticiTetigi: koşu tetiklendi.');
        return;
      }
      // 404 yetkisiz belirteçte de dönüyor: belirteç yalnız hat deposuna
      // tanımlıysa burası 404 verir — çözüm belirtece tarim_app deposunu
      // "Actions: Read and write" ile eklemek.
      console.error(
        `hikayeUreticiTetigi: ${yanit.status} — ` +
          `${(await yanit.text()).slice(0, 200)} ` +
          `(belirtecin ${HIKAYE_DEPO} deposunda Actions yazma yetkisi var mı?)`,
      );
    } catch (hata) {
      console.error('hikayeUreticiTetigi hatası:', hata);
    }
  },
);
