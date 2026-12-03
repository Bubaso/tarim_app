// Facebook Sayfası kapak görseli — 1640×856 JPEG.
//
// NEDEN ÜRETİLİYOR. Depodaki `web/icons/og-fallback.jpg` 1200×630 ve
// ortasında küçük bir logo var; paylaşım kartı olarak doğru, kapak olarak
// zayıf — Facebook kapağı daha geniş ve farklı kırpılıyor.
//
// NEDEN 1640×856. Facebook'un yüklemeyi önerdiği ölçü. Masaüstünde
// 820×312'ye, telefonda 640×360'a kırpılıyor ve KIRPMA MERKEZDEN DEĞİL:
// telefonda kenarlar kesiliyor. Bu yüzden yazı ve logo ortada, kenarlarda
// yalnız motif var.
//
// NEDEN TİPOGRAFİK. Dosya kartının gerekçesiyle aynı: portalın kimliği
// zaten logo + marka yazısı + slogan. Fotoğraf aramak, telif çözmek ve
// depoya megabaytlar koymak gereksiz.
//
// Kullanım:  node content/sosyal/facebook_kapak.mjs
// Çıktı:     web/paylasim/facebook-kapak.jpg

import { readFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const BURASI = dirname(fileURLToPath(import.meta.url));
const KOK = join(BURASI, '..', '..');

const require = createRequire(join(KOK, 'puppeteer_test', 'package.json'));
const puppeteer = require('puppeteer');

// Yazı tipleri base64 gömülü — ağdan çekilirse Chromium takılıyor, daha
// kötüsü sessizce sistem fontuna düşüyor ve fark ancak yayınlandıktan
// sonra görülüyor.
const FONT_DIZIN = join(KOK, 'content', 'dossiers', '_ortak', 'fontlar');
const font64 = (ad) => readFileSync(join(FONT_DIZIN, ad)).toString('base64');
const FRANKLIN = font64('LibreFranklin-latin.woff2');
const FRANKLIN_EXT = font64('LibreFranklin-latin-ext.woff2');
const SERIF = font64('SourceSerif4-latin.woff2');
const SERIF_EXT = font64('SourceSerif4-latin-ext.woff2');

// Logo da gömülüyor: dosya yolu verilirse Chromium'un dosya erişimi
// gerekiyor ve ekran görüntüsü logosuz çıkabiliyor.
const logo64 = readFileSync(join(KOK, 'web', 'icons', 'Icon-512.png'))
  .toString('base64');

// Portalın paleti — `og-fallback.jpg`'nin krem zemini ve logonun yeşilleri.
const KREM = '#F2EFE6';
const KOYU_YESIL = '#2F5233';
const YESIL = '#6B9A5B';
const TOPRAK = '#4A3728';
const MUREKKEP = '#241F18';

// Tarla sırası motifi: düzensiz aralıklı, hafif eğimli yatay şeritler.
const siralar = [];
let y = -40;
while (y < 900) {
  siralar.push(`<i style="top:${y}px;height:${3 + ((y * 7) % 6)}px"></i>`);
  y += 26 + ((y * 13) % 17);
}

const html = `<!doctype html>
<html lang="tr"><head><meta charset="utf-8">
<style>
  @font-face{font-family:'Source Serif 4';font-style:normal;font-weight:200 900;
    src:url(data:font/woff2;base64,${SERIF_EXT}) format('woff2');
    unicode-range:U+0100-02BA,U+02BD-02C5,U+02C7-02CC,U+02CE-02D7,U+02DD-02FF,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2020,U+20A0-20AB,U+20AD-20C0,U+2113,U+2C60-2C7F,U+A720-A7FF;}
  @font-face{font-family:'Source Serif 4';font-style:normal;font-weight:200 900;
    src:url(data:font/woff2;base64,${SERIF}) format('woff2');
    unicode-range:U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD;}
  @font-face{font-family:'Libre Franklin';font-style:normal;font-weight:100 900;
    src:url(data:font/woff2;base64,${FRANKLIN_EXT}) format('woff2');
    unicode-range:U+0100-02BA,U+02BD-02C5,U+02C7-02CC,U+02CE-02D7,U+02DD-02FF,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2020,U+20A0-20AB,U+20AD-20C0,U+2113,U+2C60-2C7F,U+A720-A7FF;}
  @font-face{font-family:'Libre Franklin';font-style:normal;font-weight:100 900;
    src:url(data:font/woff2;base64,${FRANKLIN}) format('woff2');
    unicode-range:U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD;}
  *{margin:0;padding:0;box-sizing:border-box}
  body{width:1640px;height:856px;background:${KREM};
       font-family:'Libre Franklin',sans-serif;color:${MUREKKEP};
       position:relative;overflow:hidden;
       display:flex;align-items:center;justify-content:center}

  .motif{position:absolute;inset:0;opacity:.07;pointer-events:none}
  .motif i{position:absolute;left:-60px;right:-60px;background:${YESIL};
           transform:skewY(-1.1deg)}

  /* GÜVENLİ ALAN: telefonda kenarlardan ~500px kırpılıyor, bu yüzden
     bütün içerik ortadaki 640px'lik şeride sığdırılıyor. */
  .orta{position:relative;display:flex;align-items:center;gap:52px;
        max-width:1100px}
  .logo{width:236px;height:236px;flex:0 0 auto}
  .yazi{display:flex;flex-direction:column;gap:14px}
  .ad{font-family:'Source Serif 4',Georgia,serif;font-size:96px;
      font-weight:700;letter-spacing:-.02em;line-height:1;
      color:${KOYU_YESIL}}
  .slogan{font-size:34px;font-weight:500;letter-spacing:.01em;
          color:${TOPRAK}}
  .cizgi{width:92px;height:5px;background:${YESIL};margin:6px 0 2px}
  .site{font-size:25px;font-weight:700;letter-spacing:.07em;
        color:${YESIL}}
</style></head><body>
  <div class="motif">${siralar.join('')}</div>
  <div class="orta">
    <img class="logo" src="data:image/png;base64,${logo64}" alt="">
    <div class="yazi">
      <div class="ad">Tarım Portalı</div>
      <div class="cizgi"></div>
      <div class="slogan">Tarımın Doğru Adresi</div>
      <div class="site">tarimportali.net</div>
    </div>
  </div>
</body></html>`;

const tarayici = await puppeteer.launch({
  headless: true,
  args: ['--no-sandbox', '--disable-dev-shm-usage'],
});
const sayfa = await tarayici.newPage();
await sayfa.setViewport({ width: 1640, height: 856, deviceScaleFactor: 1 });
await sayfa.setContent(html, { waitUntil: 'domcontentloaded' });
await sayfa.evaluateHandle('document.fonts.ready');

const cikti = join(KOK, 'web', 'paylasim');
mkdirSync(cikti, { recursive: true });
const hedef = join(cikti, 'facebook-kapak.jpg');
await sayfa.screenshot({ path: hedef, type: 'jpeg', quality: 92 });
await tarayici.close();

console.log('✓ web/paylasim/facebook-kapak.jpg — 1640×856');
