// İL SAYFALARI · 81 il.
//
// Kaynak: hattın `src/utils/iller.py` listesi; o da sunucudaki
// `MAZOT_ILLERI`den (tek fark İstanbul: mazot iki yakayı ayırıyor, il
// sayfası tek İstanbul). Slug veritabanındaki `articles.il` ile ve
// `/il/<slug>` adresiyle aynı. Ad, Türkçe yazımıyla; büyütme/küçültme
// burada YAPILMIYOR (Iğdır → IĞDIR tuzağı).

class Il {
  const Il(this.slug, this.ad);
  final String slug;
  final String ad;
}

/// Türkçe abece sırasıyla.
const List<Il> kIller = [
  Il('adana', 'Adana'),
  Il('adiyaman', 'Adıyaman'),
  Il('afyonkarahisar', 'Afyonkarahisar'),
  Il('agri', 'Ağrı'),
  Il('aksaray', 'Aksaray'),
  Il('amasya', 'Amasya'),
  Il('ankara', 'Ankara'),
  Il('antalya', 'Antalya'),
  Il('ardahan', 'Ardahan'),
  Il('artvin', 'Artvin'),
  Il('aydin', 'Aydın'),
  Il('balikesir', 'Balıkesir'),
  Il('bartin', 'Bartın'),
  Il('batman', 'Batman'),
  Il('bayburt', 'Bayburt'),
  Il('bilecik', 'Bilecik'),
  Il('bingol', 'Bingöl'),
  Il('bitlis', 'Bitlis'),
  Il('bolu', 'Bolu'),
  Il('burdur', 'Burdur'),
  Il('bursa', 'Bursa'),
  Il('canakkale', 'Çanakkale'),
  Il('cankiri', 'Çankırı'),
  Il('corum', 'Çorum'),
  Il('denizli', 'Denizli'),
  Il('diyarbakir', 'Diyarbakır'),
  Il('duzce', 'Düzce'),
  Il('edirne', 'Edirne'),
  Il('elazig', 'Elazığ'),
  Il('erzincan', 'Erzincan'),
  Il('erzurum', 'Erzurum'),
  Il('eskisehir', 'Eskişehir'),
  Il('gaziantep', 'Gaziantep'),
  Il('giresun', 'Giresun'),
  Il('gumushane', 'Gümüşhane'),
  Il('hakkari', 'Hakkari'),
  Il('hatay', 'Hatay'),
  Il('igdir', 'Iğdır'),
  Il('isparta', 'Isparta'),
  Il('istanbul', 'İstanbul'),
  Il('izmir', 'İzmir'),
  Il('kahramanmaras', 'Kahramanmaraş'),
  Il('karabuk', 'Karabük'),
  Il('karaman', 'Karaman'),
  Il('kars', 'Kars'),
  Il('kastamonu', 'Kastamonu'),
  Il('kayseri', 'Kayseri'),
  Il('kirikkale', 'Kırıkkale'),
  Il('kirklareli', 'Kırklareli'),
  Il('kirsehir', 'Kırşehir'),
  Il('kilis', 'Kilis'),
  Il('kocaeli', 'Kocaeli'),
  Il('konya', 'Konya'),
  Il('kutahya', 'Kütahya'),
  Il('malatya', 'Malatya'),
  Il('manisa', 'Manisa'),
  Il('mardin', 'Mardin'),
  Il('mersin', 'Mersin'),
  Il('mugla', 'Muğla'),
  Il('mus', 'Muş'),
  Il('nevsehir', 'Nevşehir'),
  Il('nigde', 'Niğde'),
  Il('ordu', 'Ordu'),
  Il('osmaniye', 'Osmaniye'),
  Il('rize', 'Rize'),
  Il('sakarya', 'Sakarya'),
  Il('samsun', 'Samsun'),
  Il('siirt', 'Siirt'),
  Il('sinop', 'Sinop'),
  Il('sivas', 'Sivas'),
  Il('sanliurfa', 'Şanlıurfa'),
  Il('sirnak', 'Şırnak'),
  Il('tekirdag', 'Tekirdağ'),
  Il('tokat', 'Tokat'),
  Il('trabzon', 'Trabzon'),
  Il('tunceli', 'Tunceli'),
  Il('usak', 'Uşak'),
  Il('van', 'Van'),
  Il('yalova', 'Yalova'),
  Il('yozgat', 'Yozgat'),
  Il('zonguldak', 'Zonguldak'),
];

Il? ilBul(String? slug) {
  if (slug == null) return null;
  for (final il in kIller) {
    if (il.slug == slug) return il;
  }
  return null;
}
