/// Portalın sosyal hesap adresleri — TEK KAYNAK.
///
/// NEDEN AYRI DOSYA. 5 Aralık 2026'da ölçüldü: altbilgideki "Bizi Takip
/// Edin" düğmeleri `https://facebook.com` ve `https://instagram.com`
/// adreslerine, yani platformların ANA SAYFALARINA gidiyordu. Okur
/// düğmeye basıyor, Instagram'ın giriş ekranına düşüyordu. Aynı gün
/// `sosyal_yayin/data/sosyal_modelleri.dart` içinde de yanlış kullanıcı
/// adı (`tarimportali`) bulundu. İki yerde iki farklı yanlış adres
/// olmasının sebebi adresin iki yerde ayrı ayrı yazılmış olması.
/// Bundan sonra adres yalnız burada duruyor.
///
/// INSTAGRAM KULLANICI ADI `tarimportali_net`, `tarimportali` DEĞİL.
/// `instagram.com/tarimportali` başkasına ait (0 gönderi, 19 takipçi,
/// görünen adı tam bizimki). Karıştırmak okuru yabancı bir hesaba
/// gönderir.
class SosyalHesaplar {
  const SosyalHesaplar._();

  /// Instagram kullanıcı adı. Graph kimliği: 17841479753717545.
  static const String instagramKullanici = 'tarimportali_net';

  static const String instagram =
      'https://www.instagram.com/$instagramKullanici/';

  /// Facebook sayfası. Sayfanın kullanıcı adı (vanity URL) verildiğinde
  /// buradaki sayısal adres onunla değiştirilmeli; sayısal adres çalışır
  /// ama paylaşılabilir değil.
  static const String facebookSayfaKimligi = '61597305114602';

  static const String facebook =
      'https://www.facebook.com/profile.php?id=$facebookSayfaKimligi';

  /// X/Twitter hesabı YOK. Altbilgideki ikon bu yüzden kaldırıldı —
  /// `x.com` ana sayfasına giden bir ikon, ikon olmamasından kötü.
  /// Hesap açılırsa adresi buraya yaz ve altbilgiye ikonu geri ekle.
  static const String? x = null;

  /// Threads hesabı henüz açılmadı. Açıldığında kullanıcı adı Instagram
  /// ile aynı olur (Threads hesabı IG hesabından türüyor).
  static const String? threads = null;
}
