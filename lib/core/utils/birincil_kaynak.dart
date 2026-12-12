/// Birincil kaynak işareti (Faz 3, 13 Aralık 2026).
///
/// Bilgiyi ÜRETEN kurumun kendi sitesi birincildir: devlet, uluslararası
/// kuruluş, üniversite, hakemli dergi, kendi adına konuşan meslek kuruluşu.
/// Haber siteleri, ajanslar ve bilim haberi siteleri aktarandır.
///
/// Kuralın asıl yeri veritabanı: `public.kaynak_birincil_mi`
/// (supabase/migrations/20261213190000_birincil_kaynak.sql). Bu kopya
/// raw_items'ı olmayan eski haberlerin künyesi için; SSR'daki
/// (functions/index.js) de aynı deseni taşır. Üçü aynı test vektörleriyle
/// sınanır: test/birincil_kaynak_test.dart.
library;

final RegExp _birincilAlan = RegExp(
  r'((^|\.)gov(\.[a-z]{2})?|\.gob\.[a-z]{2}|\.gouv\.[a-z]{2}|\.gc\.ca|\.go\.[a-z]{2}'
  r'|\.bel\.tr|\.edu(\.[a-z]{2})?|\.ac\.[a-z]{2}|\.int|(^|\.)europa\.eu'
  r'|(^|\.)(un|fao|wfp|ifad|oecd|worldbank|imf|wto|cgiar|ifpri|unep|undp|wmo|iea|amis-outlook)\.org'
  r'|(^|\.)(tzob|tobb|zmo|tarimkredi)\.org\.tr|(^|\.)[a-z]{1,6}tb\.org\.tr|(^|\.)[a-z]+borsasi\.org\.tr'
  r'|(^|\.)(turib|pankobirlik)\.com\.tr'
  r'|(^|\.)(nature\.com|science\.org|sciencedirect\.com|cell\.com|pnas\.org|frontiersin\.org'
  r'|mdpi\.com|springer\.com|wiley\.com|plos\.org|tandfonline\.com|oup\.com|biorxiv\.org))$',
);

final RegExp _alanDeseni = RegExp(r'^https?://(?:www\.)?([^/:?#]+)', caseSensitive: false);

/// Adres bilgiyi üreten kurumun kendisine mi ait.
bool birincilKaynakMi(String? url) {
  final m = _alanDeseni.firstMatch(url ?? '');
  if (m == null) return false;
  return _birincilAlan.hasMatch(m.group(1)!.toLowerCase());
}
