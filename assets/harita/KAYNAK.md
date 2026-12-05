# İl sınırları — kaynak ve lisans

`iller.json` **alpers/Turkey-Maps-GeoJSON** deposundan türetildi.

- Kaynak: https://github.com/alpers/Turkey-Maps-GeoJSON (`tr-cities.json`)
- Lisans: **Apache License 2.0**
- Alındığı tarih: 5 Aralık 2026

## Ne değişti

1. Koordinatlar **3 ondalığa** yuvarlandı (≈111 m). Harita ~900 piksel
   genişken Türkiye ~1.600 km, yani piksel başına ~1,8 km — bu hassasiyet
   kaybı çizimde görünmüyor. Nokta sayısı pratikte aynı kaldı (5.990 → 5.978);
   kazanç yalnız rakam uzunluğundan: 241 KB → 96 KB (gzip 28 KB).
2. Yuvarlamadan sonra ard arda aynı düşen noktalar atıldı.
3. `name` alanı ATILDI: il adları uygulamanın kendi doğrulanmış tablosundan
   geliyor (`mazot_illeri.g.dart`). Kaynaktaki adlar farklı yazılıyor
   ("Afyon" / "Afyonkarahisar") ve iki ad listesi tutmak ayrışma demekti.
   Birleştirme **plaka koduyla** yapılıyor; kaynak onu `number` alanında
   zaten veriyor.
4. Biçim sadeleşti: `{"s":[batı,güney,doğu,kuzey],"i":{"<plaka>":[[halka…]…]}}`
   — her il çok parçalı (MultiPolygon) gibi saklanıyor, tek biçim.

## Neden paket değil varlık

Dağıtımın JS tavanı var (`deploy.sh: JS_TAVAN`) ve payı dar. Varlık olarak
konan dosya `main.dart.js` içine girmiyor, yalnız sayfayı açan okur indiriyor.
