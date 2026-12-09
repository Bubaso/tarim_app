#!/bin/bash
# Dosyayı sıfırdan üretir — ESK, Kurum Dosyası Sayı 08.
# SIRA ÖNEMLİ: çıkarıcılar → görsel seçimi → veri → üreteçler → denetim.
#
# NEDEN VAR (Türkşeker'den): tek seferlik yamayla bir çıkarımın çıktısına
# eklenen alan, çıkarıcı yeniden koşunca silinir ve build_data düşer. Tek
# tek koşturmak bunu göstermiyor, bütün zincir gösteriyor.
#
# AĞ GEREKTİRENLER BU ZİNCİRDE YOK: galeri_tara.py (esk.gov.tr haber ve işyeri
# taraması), erisim_haritasi.py, olc_anahtar.py ve istatistik_ayikla.py
# --indir ayrı koşuyor. Çıktıları (galeri_ham/, kaynak_dosyalari/,
# ham_kayit.json, erisim.json) diskte duruyor.
#
# HER ADIM ÇIKIŞ KODUYLA SINANIYOR. Türkşeker'in zincirinde çıkarıcılar
# `(...) && echo ✓` içinde koşuyordu; `set -e` bir `&&` zincirinin SOL
# tarafında devreye girmediği için düşen çıkarıcı sessizce atlanıyordu.
# 8 Aralık 2026'da ölçüldü: o zincir ESK klasöründe koşunca yedi çıkarıcı
# "dosya yok" diye düştü ve zincir hiçbirinde durmadı. Burada düşen adım
# zinciri durdurur ve son satırlarını gösterir.
set -euo pipefail
cd "$(dirname "$0")"

adim() {  # adim <etiket> <komut...>
  local etiket="$1"; shift
  printf "  %-20s " "$etiket"
  local cikti
  if cikti=$("$@" 2>&1); then
    echo "✓"
  else
    echo "✗ DÜŞTÜ"
    printf '%s\n' "$cikti" | tail -15 | sed 's/^/      /'
    echo "  ✗ zincir durdu: $etiket"
    exit 1
  fi
}
raw() { (cd _raw && python3 "$@"); }
# İNDİRİLMİŞ DOSYA OKUYANLAR -I İLE: istatistik_ayikla kaydedilmiş ham
# dosyaları (güvenilmeyen veri) ayrıştırıyor; kendi belgesi -I istiyor.
raw_yalitik() { (cd _raw && python3 -I "$@"); }

echo "═══ çıkarıcılar ═══"
# hak_edis_ayikla BESİLİK'TEN ÖNCE: besilik_ayikla hak_edis_2027.json'u okuyor.
for f in faaliyet_ayikla kurum_ayikla isyeri_ayikla ithalat_ayikla sut_ayikla satis_ayikla \
         magaza_ayikla kurbanlik_ayikla hak_edis_ayikla besilik_ayikla bir_suru_ayikla; do
  adim "$f" raw "$f.py"
done
adim istatistik_ayikla raw_yalitik istatistik_ayikla.py

echo "═══ görsel seçimi ═══"
# gorsel_sec KUR_GORSELLER'DEN ve KUR_GALERI'DEN ÖNCE: ikisi de onun yazdığı
# künyeleri (gorseller/kunye.json, galeri_kunye.json, galeri_secim.json) okuyor.
adim gorsel_sec raw gorsel_sec.py

echo "═══ katmanlar ═══"
# kur_galeri BUILD_DATA'DAN ÖNCE: build_data galeri.json'u data.json'a koyuyor.
# Sonra koşsaydı ilk turda data.json galerisiz çıkar, ikinci turda dolardı.
adim kur_galeri raw kur_galeri.py
adim build_data python3 build_data.py
# kur_yayin_gorselleri KUR_HİKÂYE'DEN ÖNCE: hikâye slaytlarının görselleri
# web/dosya/esk/ altında var mı diye bakılıyor; o dizini kur_yayin_gorselleri
# dolduruyor. Türkşeker'de sıra tersti; temiz bir checkout'ta düşerdi.
for f in kur_grafikler kur_tasarim kur_gorseller kur_yayin_gorselleri kur_hikaye; do
  adim "$f" raw "$f.py"
done

echo "═══ yükleyici ve göçler ═══"
# İKİSİ DE AYNI YÜKLEYİCİDEN: seed_dossier.mjs supabase/seed/dossier_esk.sql ile
# web/onizleme/esk.json'u yazıyor (önizleme bu dosyadan okuyor); kur_goc aynı
# yükleyiciyi --stdout ile koşturup beklemede/ altındaki göçe gömüyor.
# Zincirde olmasalardı metin ya da grafik değiştiğinde önizleme ve göç eski
# içerikte kalırdı — 8 Aralık'ta tez cümlesi değişince tam bu oldu.
adim seed_dossier sh -c 'cd ../../.. && node content/dossiers/seed_dossier.mjs esk'
adim kur_goc raw kur_goc.py

echo "═══ denetimler ═══"
dusen=0
for d in dogrula_grafik dogrula_tasarim dogrula_metin dogrula_yayin dogrula_galeri dogrula_goc; do
  printf "  %-20s " "$d"
  if python3 "$d.py" >/dev/null 2>&1; then echo "✓"; else echo "✗ DÜŞTÜ"; dusen=1; fi
done
if [ "$dusen" -ne 0 ]; then
  echo "  ✗ zincir TEMİZ DEĞİL — düşen denetçiyi tek başına koştur"
  exit 1
fi
echo "  ✓ zincir temiz"
