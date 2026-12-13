import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  Gövde tablosu — `<table>` etiketi DEVRALINIYOR (14 Aralık 2026)
// ──────────────────────────────────────────────────────────────────────────────
//  `flutter_html` 3.0.0 tabloyu kendisi çizmiyor; tablo ayrı bir pakette
//  (`flutter_html_table`). Paket kurulu değilken gövdedeki `<table>` sayfada
//  HİÇ görünmüyordu: içerik veritabanında, SSR sayfasında var, uygulamada yok.
//  Paketi eklemek yerine (JS payı sınırlı) satır ve hücreler burada düz bir
//  Flutter `Table`'ına çevriliyor. İç biçim (kalın, bağlantı) korunmuyor;
//  hücre düz metin, başlık hücresi kalın.
// ══════════════════════════════════════════════════════════════════════════════

class GovdeTablosu extends TagExtension {
  GovdeTablosu({
    required bool isDark,
    required double fontSize,
    String? fontFamily,
  }) : super(
          tagsToExtend: const {'table'},
          builder: (ctx) => _tablo(ctx, isDark, fontSize, fontFamily),
        );

  static Widget _tablo(
      ExtensionContext ctx, bool isDark, double fontSize, String? fontFamily) {
    final el = ctx.element;
    if (el == null) return const SizedBox.shrink();

    final satirlar = <List<String>>[];
    final baslikSatiri = <bool>[];
    for (final tr in el.querySelectorAll('tr')) {
      final hucreler = tr.children
          .where((c) => c.localName == 'td' || c.localName == 'th')
          .toList();
      if (hucreler.isEmpty) continue;
      satirlar.add([
        for (final h in hucreler) h.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
      ]);
      baslikSatiri.add(hucreler.every((h) => h.localName == 'th') ||
          tr.parent?.localName == 'thead');
    }
    if (satirlar.isEmpty) return const SizedBox.shrink();

    final sutun = satirlar.map((s) => s.length).reduce((a, b) => a > b ? a : b);
    final boyut = fontSize * 0.82;
    // Yaklaşık karakter genişliği: sütun en azından en uzun KELİMESİNİ
    // sığdırmalı, yoksa "Bölüm" harf harf kırılıyor (14 Ara 2026, canlıda
    // görüldü). Üstü, en uzun hücrenin kareköküyle paylaştırılıyor.
    final harf = boyut * 0.62;
    final enAz = <double>[];
    final pay = <double>[];
    for (var i = 0; i < sutun; i++) {
      var kelime = 1, hucre = 1;
      for (final s in satirlar) {
        if (i >= s.length) continue;
        if (s[i].length > hucre) hucre = s[i].length;
        for (final k in s[i].split(' ')) {
          if (k.length > kelime) kelime = k.length;
        }
      }
      enAz.add(kelime * harf + 22);
      pay.add(math.sqrt(hucre.toDouble()));
    }
    final enAzToplam = enAz.fold<double>(0, (a, b) => a + b);
    final cizgi = isDark ? const Color(0xFF2C394B) : const Color(0xFFE4E7EA);
    final baslikZemin =
        isDark ? const Color(0xFF1B232E) : const Color(0xFFF4F6F7);
    final metin = isDark ? const Color(0xFFCFD8DC) : const Color(0xFF2C2C2A);

    final tablo = Table(
      border: TableBorder.all(color: cizgi),
      columnWidths: {
        for (var i = 0; i < sutun; i++)
          i: MaxColumnWidth(FixedColumnWidth(enAz[i]), FlexColumnWidth(pay[i])),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        for (var r = 0; r < satirlar.length; r++)
          TableRow(
            decoration:
                baslikSatiri[r] ? BoxDecoration(color: baslikZemin) : null,
            children: [
              for (var i = 0; i < sutun; i++)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Text(
                    i < satirlar[r].length ? satirlar[r][i] : '',
                    style: TextStyle(
                      fontSize: boyut,
                      height: 1.4,
                      color: metin,
                      fontFamily: fontFamily,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontWeight:
                          baslikSatiri[r] ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
    // Dar ekranda (sütunların en az genişliği sığmıyorsa) tablo yatay
    // kaydırılır; sayfa gövdesi yana kaymaz.
    final ekran = ctx.buildContext != null
        ? MediaQuery.sizeOf(ctx.buildContext!).width - 40
        : double.infinity;
    final genislik = enAzToplam * 1.5;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: enAzToplam * 1.2 > ekran
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: genislik, child: tablo),
            )
          : tablo,
    );
  }
}
