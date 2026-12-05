import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/supabase_client.dart';
import '../../commodities/data/models/commodity_price.dart';
import '../data/mazot_sinirlar.dart';
import '../data/models/mazot_fiyati.dart';
import '../data/repositories/mazot_repository.dart';

final mazotRepositoryProvider = Provider<MazotRepository>((ref) {
  return MazotRepository(ref.watch(supabaseClientProvider));
});

/// Bütün illerin yürürlükteki fiyatı.
///
/// Realtime abonelik bilerek yok: ilan fiyatı ortalama iki günde bir
/// değişiyor, açık bir soket gün boyu gelmeyecek bir güncellemeyi bekler.
final mazotFiyatlariProvider = FutureProvider<List<MazotFiyati>>((ref) {
  return ref.watch(mazotRepositoryProvider).sonFiyatlar();
});

/// Tek ilin fiyatı — listeden okunuyor, ayrı sorgu atılmıyor.
final mazotIlFiyatiProvider =
    Provider.family<MazotFiyati?, int>((ref, plaka) {
  final hepsi = ref.watch(mazotFiyatlariProvider).valueOrNull;
  if (hepsi == null) return null;
  for (final f in hepsi) {
    if (f.ilKodu == plaka) return f;
  }
  return null;
});

/// Bir önceki ilan fiyatı — yalnız il sayfasında isteniyor.
final mazotDegisimProvider =
    FutureProvider.family<MazotDegisim?, int>((ref, plaka) {
  return ref.watch(mazotRepositoryProvider).oncekiFiyat(plaka);
});

/// Anasayfa şeridindeki mazot kartının slug'ı. Gerçek bir emtia değil;
/// şerit ve detay yönlendirmesi bu değere bakıyor.
const String kMazotKartSlug = 'mazot';

/// Mazotu anasayfa şeridine kart olarak sokan kayıt.
///
/// NEDEN `commodities` TABLOSUNA EKLENMEDİ. Mazotun değeri İL KIRILIMINDA;
/// tek bir ulusal satır o değeri atar ve emtia detay ekranı il listesini
/// gösteremez. Bu yüzden veri yerinde duruyor, yalnız şeridin beklediği
/// biçime çevriliyor — ve karta dokunulduğunda emtia detayına değil
/// `/mazot`a gidiliyor.
///
/// ORTALAMA ARALIKLA BİRLİKTE. Kart `minPrice`–`maxPrice` bandını da
/// çiziyor; 81 ilin ortalaması tek başına kimsenin ödediği rakam değil.
final mazotKartiProvider = FutureProvider<CommodityPrice?>((ref) async {
  final u = await ref.watch(mazotRepositoryProvider).ulusal();
  if (u == null) return null;
  return CommodityPrice(
    slug: kMazotKartSlug,
    nameTr: 'Mazot',
    nameEn: 'Diesel',
    category: 'girdi',
    unit: 'TL/L',
    avgPrice: u.ortalama,
    minPrice: u.enAz,
    maxPrice: u.enCok,
    priceDate: u.gun,
    changePct: u.degisimYuzde,
    source: 'opet',
    sourceLabel: 'OPET · ${u.ilSayisi} il ortalaması',
    sourceScope: 'Türkiye ortalaması',
    stalenessDays: u.yurudugu,
    // İlan fiyatı: yürürlüğe girdiği gün yazılıyor, bir sonraki ilana kadar
    // geçerli. `traded` olsaydı kart iki gün sonra "bayat" rozeti takardı.
    priceKind: 'administered',
  );
});

/// İl sınırları. Varlık bir kez okunup bellekte tutuluyor; sayfa her
/// açıldığında yeniden çözülmüyor.
///
/// `keepAlive` YOK: Riverpod sağlayıcıyı dinleyen kalmayınca atıyor ve
/// 96 KB'lık çözülmüş geometri bellekte asılı kalmasın. Sayfaya dönüşte
/// varlık tarayıcı önbelleğinden geliyor.
final mazotSinirlariProvider = FutureProvider<MazotSinirlar>((ref) {
  return mazotSinirlariniYukle();
});
