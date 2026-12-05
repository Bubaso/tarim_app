import 'package:flutter/material.dart';

import 'screens/sergi_ekrani.dart';
import 'screens/sergi_izleyici.dart';

// ══════════════════════════════════════════════════════════════════════════
//  Sergi ekranlarının erteli kapısı
// ──────────────────────────────────────────────────────────────────────────
//  İKİ EKRAN DA AYRI PAKETTE (6 Aralık 2026). Sergi ekranı ve tek kare
//  izleyicisi birlikte ~56 KB kaynak; ikisi de YALNIZ yönlendiriciden
//  anılıyor ve okurun ezici çoğunluğu sergiye hiç girmiyor. İlk yükün
//  tavanı doldu (bkz. deploy.sh, JS_TAVAN) ve tavan YÜKSELTİLMİYOR —
//  yer, girilmeyen ekranları ilk yükten çıkararak açılıyor.
//
//  ANASAYFA ŞERİDİ ERTELİ DEĞİL: `sergi_bandi.dart` ilk yükte duruyor,
//  yalnız şeritten geçilen ekranlar iniyor.
//
//  TİP DEĞİL İŞLEV: erteli kütüphanenin tipleri çağıran yerde anılamaz
//  (ilk yükte yoklar), bu yüzden kapı ekranı döndüren işlevler veriyor.
// ══════════════════════════════════════════════════════════════════════════

Widget sergiEkrani() => const SergiEkrani();

Widget sergiIzleyici(String kod) => SergiIzleyici(kod: kod);
