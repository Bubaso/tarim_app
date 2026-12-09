#!/usr/bin/env python3
"""Et ve Süt Kurumu dosyası · tur 1 — hangi kaynak bu ağdan iş görüyor?

Betik Türkşeker dosyasından devralındı; yalnız hedef listesi değişti.

NEDEN BETİK. Irak ve Avustralya dosyalarında kapalı kapılar turun en pahalı
sürprizi oldu. Önce ölçülüyor, sonra plan yapılıyor.

DURUM KODU TEK BAŞINA YALAN SÖYLÜYOR (§2.12.1, İspanya vakası). Üç şey
birlikte okunuyor: kod + content-type + gövde uzunluğu.
  · 200 + text/html, gövde 150 karakter   → kabuk, veri yok
  · 200 + text/html, PDF beklenirken      → yumuşak 404
  · 200 + gövde 2 KB, JS uygulaması       → tarayıcısız okunamaz
  · 302 → Hata.aspx, 200 + 45 KB          → ŞİŞMAN HATA SAYFASI

ŞİŞMAN HATA SAYFASI — TÜRKŞEKER DOSYASINDA ÖLÇÜLDÜ. Bu betiğin ilk hâli
gövde uzunluğuna bakıyordu (html için 2000 bayt eşiği) ve ince kabuğu
yakalıyordu. Türkşeker'in sitesi bilinmeyen yolu 302 ile `Hata.aspx`'e
yönlendiriyor; o sayfa 200 ve 45 KB. Eşik onu asla yakalamaz, çünkü sorun
boyut değil KİMLİK. Ayırt edici işaret SON ADRES: istenen yol ile varılan
yol başka. Artık son adres kaydediliyor ve hata sayfasına varan istek
açık sayılmıyor.
User-Agent nötr: kişisel bilgi ve proje adı yok.
"""
from __future__ import annotations
import json, pathlib, socket, ssl, time, urllib.error, urllib.request

KOK = pathlib.Path(__file__).parent
UA = {'User-Agent': 'research-client/1.0'}

HEDEFLER = [
    # (ad, adres, sınıf, ne beklendiği)
    # ── KURUMUN KENDİSİ ───────────────────────────────────────────────────
    ("ESK", "https://www.esk.gov.tr/", "BİRİNCİL", "html"),
    ("ESK — tarihçe ve genel bilgiler", "https://www.esk.gov.tr/tr/10097/ESK-Tarihce-ve-Genel-Bilgiler", "BİRİNCİL", "html"),
    ("ESK — geçmişten günümüze genel müdürler", "https://www.esk.gov.tr/tr/10100/Gecmisten-Gunumuze-Genel-Mudurlerimiz", "BİRİNCİL", "html"),
    ("ESK — kombinalar", "https://www.esk.gov.tr/tr/10229/Kombinalarimiz", "BİRİNCİL", "html"),
    ("ESK — faaliyet raporları", "https://www.esk.gov.tr/tr/10256/Faaliyet-Raporlari", "BİRİNCİL", "html"),
    ("ESK — 2025 faaliyet raporu", "https://www.esk.gov.tr/upload/Node/10256/files/2025_Yili_Faaliyet_Raporu+2.pdf", "BİRİNCİL", "pdf"),
    ("ESK — 2009 faaliyet raporu (en eski)", "https://www.esk.gov.tr/upload/Node/16534/files/2009_Yili_Faaliyet_Raporu.pdf", "BİRİNCİL", "pdf"),
    ("ESK — sektör raporları", "https://www.esk.gov.tr/tr/10255/Sektor-Degerlendirme-Raporlari", "BİRİNCİL", "html"),
    ("ESK — 2023 sektör raporu", "https://www.esk.gov.tr/upload/Node/10255/files/ESK_2023_Yili_Sektor_Raporu_.pdf", "BİRİNCİL", "pdf"),
    ("ESK — 2024-2028 stratejik plan", "https://www.esk.gov.tr/upload/Node/12352/files/Et_ve_Su_t_Kurumu_Stratejik_Plani_Guncellenmis_versiyon_.pdf", "BİRİNCİL", "pdf"),
    ("ESK — haber arşivi", "https://www.esk.gov.tr/tr/13378/Haberler", "BİRİNCİL", "html"),
    ("ESK — ithal besilik sığır fiyat listesi", "https://www.esk.gov.tr/tr/17474/Ithal-Besilik-Sigir-Satis-Fiyat-Listesi", "BİRİNCİL", "html"),
    ("ESK — karkas geri alım fiyat listesi", "https://www.esk.gov.tr/tr/17489/Karkas-Geri-Alim-Fiyat-Listesi", "BİRİNCİL", "html"),
    ("Akademik ESK Dergisi (DergiPark)", "https://dergipark.org.tr/tr/pub/aeskd", "BİRİNCİL", "html"),
    # ── MEVZUAT ───────────────────────────────────────────────────────────
    ("Mevzuat — ESK ana statüsü", "https://www.mevzuat.gov.tr/MevzuatMetin/yonetmelik/7.5.20070.pdf", "BİRİNCİL", "pdf"),
    ("Mevzuat — 233 sayılı KHK", "https://www.mevzuat.gov.tr/MevzuatMetin/4.5.233.pdf", "BİRİNCİL", "pdf"),
    ("Mevzuat — 3780 Milli Korunma Kanunu", "https://www.mevzuat.gov.tr/MevzuatMetin/1.3.3780.pdf", "BİRİNCİL", "pdf"),
    ("Resmî Gazete — 27.04.2013 (ad değişikliği)", "https://www.resmigazete.gov.tr/eskiler/2013/04/20130427.htm", "BİRİNCİL", "html"),
    ("Resmî Gazete — 06.10.2005 (Bakanlık bağı)", "https://www.resmigazete.gov.tr/eskiler/2005/10/20051006.htm", "BİRİNCİL", "html"),
    ("Resmî Gazete — 22.02.2025 (çiğ süt tebliği)", "https://www.resmigazete.gov.tr/eskiler/2025/02/20250222.htm", "BİRİNCİL", "html"),
    # ── SAHİPLİK VE ÖZELLEŞTİRME ─────────────────────────────────────────
    ("Özelleştirme İdaresi", "https://www.oib.gov.tr/", "BİRİNCİL", "html"),
    ("Tarım ve Orman Bakanlığı", "https://www.tarimorman.gov.tr/", "BİRİNCİL", "html"),
    # ── İSTATİSTİK ───────────────────────────────────────────────────────
    ("TÜİK hayvansal üretim", "https://data.tuik.gov.tr/Kategori/GetKategori?p=tarim-111", "BAĞIMSIZ", "html"),
    ("Ulusal Süt Konseyi", "https://www.ulusalsutkonseyi.org.tr/", "BAĞIMSIZ", "html"),
    ("USDA PSD — hayvancılık toplu CSV", "https://apps.fas.usda.gov/psdonline/downloads/psd_livestock_csv.zip", "BAĞIMSIZ", "zip"),
    ("USDA PSD — süt toplu CSV", "https://apps.fas.usda.gov/psdonline/downloads/psd_dairy_csv.zip", "BAĞIMSIZ", "zip"),
    ("FAOSTAT API", "https://faostatservices.fao.org/api/v1/en/definitions/domain/QCL/area", "BAĞIMSIZ", "json"),
    ("AB — kamu müdahale alımı (süt tozu, tereyağı)", "https://agriculture.ec.europa.eu/farming/market-measures/market-measures-explained_en", "BAĞIMSIZ", "html"),
    # ── ARŞİV VE GÖRSEL ──────────────────────────────────────────────────
    ("SALT Araştırma — arama", "https://archives.saltresearch.org/discover?query=%22Et+ve+Bal%C4%B1k+Kurumu%22", "BAĞIMSIZ", "html"),
    ("Wikimedia Commons API", "https://commons.wikimedia.org/w/api.php?action=query&format=json&list=search&srnamespace=6&srsearch=%22Et+ve+Bal%C4%B1k+Kurumu%22", "BAĞIMSIZ", "json"),
    ("Cumhuriyet Arşivi (Devlet Arşivleri)", "https://www.devletarsivleri.gov.tr/", "BİRİNCİL", "html"),
    ("TBMM tutanak arşivi", "https://www.tbmm.gov.tr/tutanaklar/TUTANAK_SD.php", "BİRİNCİL", "html"),
]


def dene(adres: str, beklenen: str):
    istek = urllib.request.Request(adres, headers=UA)
    try:
        with urllib.request.urlopen(istek, timeout=25) as r:
            son_adres = r.geturl()
            govde = r.read(60000)
            ct = (r.headers.get('content-type') or '').split(';')[0]
            n = len(govde)
            tam = r.headers.get('content-length')
            kod = r.status
    except urllib.error.HTTPError as e:
        return {'kod': e.code, 'tur': None, 'bayt': None, 'teshis': f'HTTP {e.code}'}
    except (urllib.error.URLError, socket.timeout, ssl.SSLError, ConnectionError) as e:
        s = str(getattr(e, 'reason', e))[:50]
        return {'kod': 0, 'tur': None, 'bayt': None, 'teshis': f'bağlantı yok — {s}'}
    except Exception as e:
        return {'kod': None, 'tur': None, 'bayt': None, 'teshis': type(e).__name__}

    teshis = 'açık'
    # SON ADRES İLK SINANIYOR: şişman hata sayfası boyuttan anlaşılmıyor.
    if son_adres and son_adres != adres:
        dusuk = son_adres.lower()
        if any(k in dusuk for k in ('hata', 'error', '404', 'notfound', 'not-found')):
            return {'kod': kod, 'tur': ct, 'bayt': n,
                    'son_adres': son_adres,
                    'teshis': f'HATA SAYFASINA YÖNLENDİ — {son_adres[:70]}'}
    if beklenen == 'pdf' and ct != 'application/pdf':
        teshis = f'YUMUŞAK 404 — pdf beklenirken {ct}'
    elif beklenen == 'zip' and 'zip' not in ct and 'octet' not in ct:
        teshis = f'beklenmeyen tür: {ct}'
    elif beklenen == 'json' and 'json' not in ct:
        teshis = f'beklenmeyen tür: {ct}'
    elif beklenen == 'html' and n < 2000:
        teshis = f'KABUK — gövde {n} bayt'
    return {'kod': kod, 'tur': ct, 'bayt': int(tam) if tam and tam.isdigit() else n,
            'son_adres': son_adres if son_adres != adres else None,
            'teshis': teshis}


def main():
    sonuc = {'_ne': 'Et ve Süt Kurumu dosyası tur 1 erişim haritası',
             '_yontem': 'kod + content-type + gövde birlikte okunuyor (§2.12.1)',
             '_tarih': time.strftime('%Y-%m-%d'), 'kaynaklar': []}
    print(f"{'kaynak':42} {'sınıf':10} {'kod':>4}  teşhis")
    print('─' * 108)
    for ad, adres, sinif, bek in HEDEFLER:
        r = dene(adres, bek)
        r.update({'ad': ad, 'adres': adres, 'sinif': sinif, 'beklenen': bek})
        sonuc['kaynaklar'].append(r)
        isaret = '✓' if r['teshis'] == 'açık' else '✗'
        print(f"{isaret} {ad:40} {sinif:10} {str(r['kod']):>4}  {r['teshis']}")
        time.sleep(1.2)
    (KOK / 'erisim.json').write_text(json.dumps(sonuc, ensure_ascii=False, indent=1),
                                     encoding='utf-8')
    acik = sum(1 for k in sonuc['kaynaklar'] if k['teshis'] == 'açık')
    print(f"\n{acik}/{len(HEDEFLER)} açık → erisim.json")


if __name__ == '__main__':
    main()
