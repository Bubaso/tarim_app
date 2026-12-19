"""Tarım Portalı hikaye üretici.

Yayındaki haberlerden "Instagram story" biçiminde veri kartları çıkarır ve
`portal_stories` tablosuna yazar. Uygulama bu satırları konu başlığına göre
gruplayıp anasayfadaki şeritte gösterir.

Çalıştırma
----------
Ortam değişkenleriyle (CI / sunucu):

    SUPABASE_URL=... SUPABASE_SERVICE_ROLE_KEY=... GEMINI_API_KEY=... \
        python scripts/generate_stories.py

Değişkenler yoksa yerel `tarim_ai_pipeline` kurulumuna düşer (geliştirici
makinesi). Eskiden yalnızca bu ikinci yol vardı; hikayeler ancak geliştiricinin
bilgisayarı çalıştırdığında üretiliyordu — bkz. .github/workflows/generate_stories.yml
"""

import io
import json
import os
import re
import struct
import sys
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone


# ── Kurallar ─────────────────────────────────────────────────────────────────
# İstemci tarafındaki karşılıkları lib/features/stories/data/story_constants.dart
# içindeki StoryRules sınıfındadır; ikisini birlikte güncelleyin.

class StoryRules:
    #: Aynı anda yayında olabilecek en fazla hikaye satırı.
    MAX_ACTIVE = 50

    #: Haberlerin taranacağı zaman penceresi.
    ARTICLE_WINDOW_HOURS = 36

    #: Tek çalıştırmada değerlendirilen en fazla haber.
    ARTICLE_SCAN_LIMIT = 100

    #: Hikâye ömrü KADEMELİ (6 Kasım 2026 denetimi, T3).
    #:
    #: Eskiden herkese sabit 24 saat veriliyordu. Hat her sabah tek seferde
    #: çalıştığı için bütün hikâyeler aynı dakikada doğuyor ve aynı dakikada
    #: ölüyordu: ölçümde 30 aktif hikâyenin 27'si aynı saniyede sona eriyordu.
    #: Şerit 10 konudan 3 konuya bir anda düşüp ertesi sabaha kadar öyle
    #: kalıyordu.
    #:
    #: Artık aynı konudaki her ek hikâye bir öncekinden TTL_ADIM saat kısa
    #: yaşıyor. Üretim anı değişmiyor, şerit gün boyunca incelerek değişiyor.
    TTL_TABAN = 30
    TTL_ADIM = 3
    TTL_EN_AZ = 18

    #: Son dakika daha kısa yaşıyor: 24 saat sonra "son dakika" olan bir şey
    #: yok. Sıralamadaki bonusun kendi penceresi zaten 12 saat.
    BREAKING_TTL_HOURS = 20

    #: Kart gücü eşiği (model 1-10 veriyor).
    #:
    #: Ölçüm: son 36 saatte yayınlanan 48 haberin 29'u hikâyeye çevrilmişti —
    #: %60. "Çarpıcı sayısal veri" ölçütü bu kadar geçirgense ölçüt değil;
    #: şeridin değeri seçiciliğinden geliyor.
    #:
    #: 19 Aralık 2026: 7 → 6. 7, Gemini'nin puanlarına göre seçilmişti; üretici
    #: 13 Aralık'ta Claude'a geçince aynı istem daha cimri puanlandı ve şerit
    #: günde 2-5 karta düştü. Ölçüm (16-19 Aralık, 120 haber): ≥7 alan 15,
    #: tam 6 alan 29 (mazot zammı, mısır fiyatı, IPARD çağrısı, AB fiyat
    #: makası), ≤5 alanlar yerel ve sıradan. 6 ile günde ~11 aday çıkıyor,
    #: tavan 12. Model değişirse bu ölçüm yenilenmeli.
    GUC_ESIGI = 6

    #: Tahmin sorusu için güç eşiği ve aynı anda yayında olabilecek en
    #: fazla soru.
    #:
    #: Kullanıcı 6 Kasım 2026'da sınırı çizdi: "kullanıcı sınava girmiyor,
    #: haber okumaya geliyor — bu çok istisna olmalı." İlk sürümde güç 8
    #: eşiği kartların çoğuna soru koyuyordu.
    #:
    #: İki kat koruma: puan eşiği 9 VE aynı anda yalnız BİR soru yayında.
    #: İkincisi olmazsa model bir gün cömert davranıp on karta birden 9
    #: verdiğinde şerit sınava dönerdi; tavan modelin ruh hâlinden bağımsız.
    TAHMIN_GUC_ESIGI = 9
    TAHMIN_EN_FAZLA_AKTIF = 1

    #: Tek çalıştırmada ve tek günde eklenebilecek en fazla hikâye.
    #:
    #: Hat saatlik çalışıyor; tavan olmadan sabahki yığın tek seferde
    #: içeri giriyordu. Günlük tavan şeridi 12 güçlü karta sabitliyor.
    CALISMA_BASINA = 6
    GUNLUK_EN_FAZLA = 12

    #: Aynı haberden ikinci kez hikaye üretmemek için bakılan geçmiş. Eskiden
    #: tablonun tamamı çekiliyordu; hikayeler en fazla 36 saat yaşadığı için
    #: bir haftalık pencere yeterli ve sorgu sabit maliyetli kalıyor.
    DEDUPE_WINDOW_DAYS = 7

    #: Modele verilen haber metninin uzunluğu. 1500 karakter, tabloların ve
    #: rakamların metnin ortasında kaldığı haberlerde veriyi kaçırıyordu.
    CONTENT_CHARS = 4000

    #: Tam ekran gösterim için kabul edilen en küçük görsel genişliği.
    #: Bunun altındaki görsel telefonda kaçınılmaz olarak bulanık çıkıyor.
    MIN_IMAGE_WIDTH = 1200


#: Grup başlıkları sabit bir listeden seçiliyor. Serbest metin olduğunda her
#: haber kendi başlığını uyduruyor ve konuya göre gruplama imkânsızlaşıyordu.
CATEGORIES = [
    ("Piyasa", "Markets"),
    ("Hasat", "Harvest"),
    ("Destekleme", "Subsidies"),
    ("İhracat", "Exports"),
    ("Hayvancılık", "Livestock"),
    ("Su & İklim", "Water & Climate"),
    ("Gıda", "Food"),
    ("Teknoloji", "Technology"),
    ("Politika", "Policy"),
    ("Dünya", "World"),
]
FALLBACK_CATEGORY = ("Gündem", "Agenda")


# ── Bağlantılar ──────────────────────────────────────────────────────────────

class _ClaudeYaniti:
    def __init__(self, text):
        self.text = text


class ClaudeModel:
    """Gemini `GenerativeModel` ile aynı `generate_content(prompt).text`
    arayüzü; SDK'sız, düz HTTP. (13 Ara 2026: Gemini ön ödemeli kredisi
    bitti; haber hattı zaten Claude'da — TARIM_LLM_SAGLAYICI=claude.)"""

    ADRES = "https://api.anthropic.com/v1/messages"

    def __init__(self, anahtar, model):
        self.anahtar = anahtar
        self.model = model

    def generate_content(self, prompt):
        govde = json.dumps({
            "model": self.model,
            "max_tokens": 2000,
            "messages": [{"role": "user", "content": prompt}],
        }).encode("utf-8")
        istek = urllib.request.Request(self.ADRES, data=govde, headers={
            "x-api-key": self.anahtar,
            "anthropic-version": "2023-06-01",
            "content-type": "application/json",
        })
        try:
            with urllib.request.urlopen(istek, timeout=120) as yanit:
                veri = json.loads(yanit.read().decode("utf-8"))
        except urllib.error.HTTPError as hata:
            raise RuntimeError(
                f"{hata.code} {hata.read().decode('utf-8', 'replace')[:300]}"
            ) from hata
        return _ClaudeYaniti("".join(
            parca.get("text", "") for parca in veri.get("content", [])
            if parca.get("type") == "text"))


#: Model seçimi: ANTHROPIC_API_KEY varsa Claude, yoksa Gemini.
#: `HIKAYE_MODEL_SAGLAYICI=gemini` ile Gemini'ye zorlanabilir.
CLAUDE_HIKAYE_MODELI = os.environ.get("HIKAYE_CLAUDE_MODELI", "claude-sonnet-5-5")


def build_clients():
    """Supabase istemcisini ve modeli kurar.

    Önce ortam değişkenlerine bakar (sunucuda/CI'da böyle çalışır), yoksa
    geliştirici makinesindeki `tarim_ai_pipeline` kurulumuna düşer.
    """
    url = os.environ.get("SUPABASE_URL")
    key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY") or os.environ.get("SUPABASE_KEY")
    gemini_key = os.environ.get("GEMINI_API_KEY")

    if url and key:
        from supabase import create_client

        supabase = create_client(url, key)
    else:
        local_pipeline = os.environ.get(
            "TARIM_PIPELINE_PATH", "/Users/BURHAN/tarim_ai_pipeline"
        )
        sys.path.append(local_pipeline)
        from src.config import supabase_client  # type: ignore
        from src.config import GEMINI_API_KEY  # type: ignore

        supabase = supabase_client
        gemini_key = gemini_key or GEMINI_API_KEY

    claude_key = os.environ.get("ANTHROPIC_API_KEY")
    saglayici = os.environ.get("HIKAYE_MODEL_SAGLAYICI", "").lower()
    if claude_key and saglayici != "gemini":
        print(f"Model: Claude ({CLAUDE_HIKAYE_MODELI})")
        return supabase, ClaudeModel(claude_key, CLAUDE_HIKAYE_MODELI)

    if not gemini_key:
        raise SystemExit("Ne ANTHROPIC_API_KEY ne GEMINI_API_KEY tanımlı.")

    import google.generativeai as genai

    genai.configure(api_key=gemini_key)
    print("Model: Gemini (gemini-2.5-flash)")
    return supabase, genai.GenerativeModel("gemini-2.5-flash")


def utcnow():
    return datetime.now(timezone.utc)


# ── Görsel çözünürlüğü ───────────────────────────────────────────────────────

def read_image_width(url):
    """Görselin genişliğini başlığından okur; belirlenemezse None döner.

    Dosyanın tamamını indirmiyoruz — ilk 64 KB başlık için fazlasıyla yeter.
    """
    try:
        request = urllib.request.Request(
            url,
            headers={
                "Range": "bytes=0-65535",
                "User-Agent": "tarim-portal-story-bot/1.0",
            },
        )
        with urllib.request.urlopen(request, timeout=15) as response:
            data = response.read(65536)
    except Exception as error:  # ağ hatası hikayeyi engellemesin
        print(f"    ! görsel ölçülemedi ({error})")
        return None

    return _parse_width(data)


def _parse_width(data):
    if len(data) < 16:
        return None

    if data[:8] == b"\x89PNG\r\n\x1a\n" and len(data) >= 24:
        return struct.unpack(">I", data[16:20])[0]

    if data[:6] in (b"GIF87a", b"GIF89a"):
        return struct.unpack("<H", data[6:8])[0]

    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        chunk = data[12:16]
        if chunk == b"VP8X" and len(data) >= 27:
            return int.from_bytes(data[24:27], "little") + 1
        if chunk == b"VP8 " and len(data) >= 28:
            return struct.unpack("<H", data[26:28])[0] & 0x3FFF
        if chunk == b"VP8L" and len(data) >= 25:
            bits = int.from_bytes(data[21:25], "little")
            return (bits & 0x3FFF) + 1
        return None

    if data[:2] == b"\xff\xd8":
        stream = io.BytesIO(data)
        stream.read(2)
        while True:
            head = stream.read(2)
            if len(head) < 2 or head[0] != 0xFF:
                return None
            marker = head[1]
            if marker in (0xD8, 0x01) or 0xD0 <= marker <= 0xD7:
                continue
            length_bytes = stream.read(2)
            if len(length_bytes) < 2:
                return None
            length = struct.unpack(">H", length_bytes)[0]
            # SOF0..SOF15 (DHT/DAC/RST hariç) çerçeve boyutunu taşır.
            if marker in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7,
                          0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF):
                # precision(1) + height(2) + width(2)
                body = stream.read(5)
                if len(body) < 5:
                    return None
                return struct.unpack(">H", body[3:5])[0]
            stream.seek(length - 2, io.SEEK_CUR)

    return None


# ── Ömür ve tekrar denetimi ──────────────────────────────────────────────────

def _omur(kategori, sayac, son_dakika):
    """Hikâyenin kaç saat yaşayacağı — aynı konudaki kaçıncısı olduğuna göre.

    Son dakika bu kademeye GİRMİYOR: onun ömrü haberin niteliğinden geliyor,
    konudaki sırasından değil.
    """
    if son_dakika:
        return StoryRules.BREAKING_TTL_HOURS
    sira = sayac.get(kategori, 0)
    return max(
        StoryRules.TTL_EN_AZ,
        StoryRules.TTL_TABAN - sira * StoryRules.TTL_ADIM,
    )


#: Bir dizgedeki sayı öbekleri. Ayıraçlar dahil: "1.234,5" tek öbek.
_SAYI = re.compile(r"\d[\d.,]*")


def _sayilar(metin):
    """Metindeki sayıları karşılaştırılabilir biçimde döndürür.

    Ayıraçlar atılıyor: başlıkta "1.234", vurucu değerde "1234" yazıyorsa
    bu yine aynı sayıdır.
    """
    return {
        s.strip(".,").replace(".", "").replace(",", "")
        for s in _SAYI.findall(metin or "")
        if s.strip(".,")
    }


def baslik_rakami_tekrarliyor(baslik, vurucu):
    """Başlık, dev punto ile yazılan sayıyı AYNEN tekrar ediyor mu?

    6 Kasım 2026 denetimi (T4): üç alan birbirinden bağımsız dolduruluyor ve
    üçü de aynı bilgiyi taşıyordu. Okur dev bir rakam, onu tekrar eden bir
    etiket ve onu bir kez daha tekrar eden bir başlık okuyup tek bir şey
    öğreniyordu.

        big_stat_value : %30
        stat_label     : Yeni Pazar Kotası
        headline       : Hal Kanunu Taslağı ile Üreticiye %30 Pazar Kotası

    Kural: rakam "ne kadar"ı söylüyorsa başlık "ne olacak"ı söylemeli.
    """
    v = _sayilar(vurucu)
    if not v:
        return False
    return bool(v & _sayilar(baslik))


# ── Model çağrısı ────────────────────────────────────────────────────────────

PROMPT = """Sen Tarım Portalı için profesyonel bir sosyal medya içerik yöneticisisin.
Aşağıdaki haberi oku. Haberde sayısal bir veri, yüzdelik bir artış/düşüş, net bir fiyat
veya çok çarpıcı bir gelişme varsa bundan bir "Instagram Story" veri kartı çıkar.
Haber sadece yorum, siyasi söylem veya genel bir bilgi içeriyorsa is_story_worthy false olsun.

ÖNEMLİ KURALLAR:
1. group_title MUTLAKA şu listeden BİRE BİR seçilecek: {categories}
   group_title_en de o kategorinin İngilizce karşılığı olacak: {categories_en}
2. big_stat_value MUTLAKA rakam içermeli ve en fazla 12 karakter olmalı (örn: +%4.2, 9.25₺, 12 bin ton).
   Rakam yoksa is_story_worthy false döndür.
3. Uygulamanın İngilizce sürümü de var; her alanın "_en" karşılığını gazetecilik diline uygun doldur.
4. headline, big_stat_value'daki SAYIYI TEKRAR ETMEYECEK. Dev punto ile yazılan
   rakam zaten ekranda duruyor; başlık aynı sayıyı bir daha yazarsa okur üç
   satır okuyup tek şey öğrenir. Rakam "ne kadar"ı söyler, başlık "ne olacak"ı:
   big_stat_value "%30" ise headline "Aracı payı yarıya iniyor" gibi olmalı,
   "Üreticiye %30 Pazar Kotası" gibi DEĞİL.
5. guc alanına 1-10 arası bir puan ver: bu kart bir haber şeridinde kendi
   başına durmayı ne kadar hak ediyor? 10 = okurun durup bakacağı çarpıcı
   bir rakam. 5 = doğru ama sıradan. Cömert davranma.
6. guc 9 veya 10 ise bir TAHMİN sorusu hazırla; değilse tahmin alanlarını boş
   bırak. Soru NADİR olmalı — okur sınava girmiyor, haber okumaya geliyor. Soru, okurun rakamı görmeden tahmin etmesini isteyen tek bir cümle
   olmalı (max 70 harf, örn: "Mazot maliyeti bu yıl ne kadar arttı?").
   tahmin_secenekler ÜÇ şık içerecek: biri big_stat_value'nun AYNISI, ikisi
   makul ama yanlış. Şıklar aynı biçimde yazılacak (hepsi yüzdeyse hepsi
   yüzde, hepsi tonsa hepsi ton) ve birbirine çok yakın OLMAYACAK — okur
   gerçekten seçim yapabilmeli. tahmin_dogru, doğru şıkkın 0 tabanlı sırası.

ÇIKTIYI SADECE JSON olarak ver, başka hiçbir açıklama yazma:
{{
    "is_story_worthy": true veya false,
    "guc": 1-10 arası tam sayı,
    "tahmin_soru": "Tahmin sorusu ya da boş dize",
    "tahmin_secenekler": ["şık 1", "şık 2", "şık 3"],
    "tahmin_dogru": 0,
    "group_title": "Listeden seçilen kategori",
    "group_title_en": "Kategorinin İngilizcesi",
    "super_title": "KISA ETİKET (Max 20 harf)",
    "super_title_en": "SHORT LABEL (Max 20 chars)",
    "headline": "Haberi anlatan çarpıcı başlık (Max 60 harf)",
    "headline_en": "English headline (Max 60 chars)",
    "big_stat_value": "Vurucu sayısal değer",
    "big_stat_value_en": "Numeric value in English form",
    "stat_label": "Bu sayının ne olduğunu açıklayan kısa etiket",
    "stat_label_en": "Short English label"
}}

Haber Başlığı: {title}
Haber Metni: {content}
"""


# ── Model erişimi: SESSİZ DÜŞMESİN (13 Ara 2026) ───────────────────────────
# Gemini ön ödemeli kredisi bitince her çağrı 402 döndü; hata haber başına
# "atlanıyor" diye yutuldu, koşu YEŞİL bitti ve hikâye şeridi bir gün boyunca
# boş kaldı — kimse fark etmedi. Artık:
#   · kalıcı hata (kredi/fatura, anahtar, yetki) → koşu hemen KIRMIZI biter;
#   · geçici hata (ör. 429, ağ) sayılır; o koşuda hiç hikâye çıkmadıysa
#     ve model en az bir kez hata verdiyse koşu yine KIRMIZI biter.
class ModelErisilemez(RuntimeError):
    pass


KALICI_MODEL_HATASI = (
    "402", "prepayment", "credits are depleted", "billing",
    "credit balance is too low", "authentication_error", "invalid x-api-key",
    "api key not valid", "api_key_invalid", "permission_denied", "403",
    "401", "unauthenticated",
)
MODEL_HATASI = {"sayi": 0, "son": ""}


def json_oku(metin):
    """Cevaptaki ilk JSON nesnesi. Model bazen nesnenin ardına açıklama
    ekliyor ya da onu ``` içine alıyor; ikisi de haberi düşürmemeli."""
    bas = metin.find("{")
    if bas < 0:
        raise ValueError("cevapta JSON yok")
    return json.JSONDecoder().raw_decode(metin[bas:])[0]


def generate_story_for_article(model, article):
    """Haberden story verisi üretir; uygun değilse None döner."""
    return haberi_degerlendir(model, article)[1]


def haberi_degerlendir(model, article):
    """(karar, kart): karar False ise model cevap veremedi, haber sonra
    yeniden sorulmalı. True ve kart None ise haber hikâyeye uygun değil."""
    content = article.get("content", "") or ""
    title = article.get("title", "") or ""

    if len(content) < 200:
        return True, None

    prompt = PROMPT.format(
        categories=", ".join(tr for tr, _ in CATEGORIES),
        categories_en=", ".join(en for _, en in CATEGORIES),
        title=title,
        content=content[: StoryRules.CONTENT_CHARS],
    )

    try:
        response = model.generate_content(prompt)
    except Exception as error:
        metin = str(error)
        if any(iz in metin.lower() for iz in KALICI_MODEL_HATASI):
            raise ModelErisilemez(metin[:400]) from error
        MODEL_HATASI["sayi"] += 1
        MODEL_HATASI["son"] = metin[:300]
        print(f"    ! model hatası: {metin[:300]}")
        return False, None

    try:
        data = json_oku(response.text)
    except Exception as error:
        print(f"    ! model çıktısı ayrıştırılamadı: {error}")
        return False, None

    if data.get("is_story_worthy") is not True:
        return True, None

    return True, validate(data)


def validate(data):
    """Modelin çıktısını kabul edilebilir hâle getirir; olmuyorsa None döner.

    Doğrulama olmadan şu kartlar ekrana çıkabiliyordu: dev punto ile yazılmış
    ama içinde hiç rakam olmayan bir "big_stat_value", ya da boş bir başlık.
    """
    headline = (data.get("headline") or "").strip()
    stat_label = (data.get("stat_label") or "").strip()
    big_stat = (data.get("big_stat_value") or "").strip()

    if not headline or not stat_label or not big_stat:
        print("    ! zorunlu alan boş, atlanıyor")
        return None

    if not any(ch.isdigit() for ch in big_stat):
        print(f"    ! vurucu değer rakam içermiyor ('{big_stat}'), atlanıyor")
        return None

    if len(big_stat) > 12:
        print(f"    ! vurucu değer çok uzun ('{big_stat}'), atlanıyor")
        return None

    # T4 — başlık dev rakamı tekrar edemez. İstemde yazılı ama model
    # kuralı her zaman tutmuyor; doğrulayıcı son söz.
    if baslik_rakami_tekrarliyor(headline, big_stat):
        print(f"    ! başlık vurucu rakamı tekrarlıyor ('{big_stat}'), atlanıyor")
        return None

    # T8 — güç eşiği. Model vermezse 0 sayılıyor: puansız kart geçemez,
    # yoksa eşik ilk model güncellemesinde sessizce devre dışı kalırdı.
    try:
        guc = int(data.get("guc") or 0)
    except (TypeError, ValueError):
        guc = 0
    if guc < StoryRules.GUC_ESIGI:
        print(f"    ! güç {guc} < {StoryRules.GUC_ESIGI}, atlanıyor")
        return None
    data["guc"] = guc

    # ── Tahmin slaytı (Ö5) ────────────────────────────────────────────────
    #
    # Geçersizse ATILIYOR, kart düşmüyor: tahmin bir süs, kartın kendisi
    # değil. Üç şık, doğru şık big_stat_value ile birebir, sıra 0-2 —
    # üçünden biri tutmazsa soru hiç sorulmuyor.
    soru = (data.get("tahmin_soru") or "").strip()
    sikler = data.get("tahmin_secenekler")
    try:
        dogru_sira = int(data.get("tahmin_dogru"))
    except (TypeError, ValueError):
        dogru_sira = -1

    gecerli = (
        guc >= StoryRules.TAHMIN_GUC_ESIGI
        and bool(soru)
        and len(soru) <= 90
        and isinstance(sikler, list)
        and len(sikler) == 3
        and all(isinstance(s, str) and s.strip() for s in sikler)
        and 0 <= dogru_sira < 3
        and sikler[dogru_sira].strip() == big_stat
        # Şıklar birbirinden farklı olmalı; aynı iki şık soruyu anlamsız
        # kılıyor ve modelin arada yaptığı bir hata.
        and len({s.strip() for s in sikler}) == 3
    )
    if gecerli:
        data["tahmin_soru"] = soru
        data["tahmin_secenekler"] = [s.strip() for s in sikler]
        data["tahmin_dogru"] = dogru_sira
    else:
        if soru:
            print("    · tahmin şıkları geçersiz, soru atlandı")
        data["tahmin_soru"] = ""
        data["tahmin_secenekler"] = []
        data["tahmin_dogru"] = -1

    # Kategori listeye oturmuyorsa serbest metne izin vermek yerine yedeğe
    # düşüyoruz; gruplamanın çalışması buna bağlı.
    raw_category = (data.get("group_title") or "").strip().casefold()
    category = FALLBACK_CATEGORY
    for tr, en in CATEGORIES:
        if raw_category == tr.casefold():
            category = (tr, en)
            break
    data["group_title"], data["group_title_en"] = category

    return data


# ── Değerlendirme hafızası (19 Aralık 2026) ──────────────────────────────────
# Eskiden elenen haber 36 saat boyunca HER koşuda modele yeniden soruluyordu:
# koşu başına ~40 boş çağrı. Sonuç artık `agent_logs`'a bir satır yazılıyor
# (agent_name='hikaye'); kart da orada durduğu için bir koşuya sığmayan güçlü
# haber sonraki koşuda yeniden sorulmadan çıkıyor. Satır yazılamazsa tek
# bedel, haberin sonraki koşuda bir kez daha sorulması.
HAFIZA_ADI = "hikaye"


def hafizayi_oku(supabase, kimlikler):
    """{haber kimliği: kart ya da None} — daha önce değerlendirilenler."""
    hafiza = {}
    for i in range(0, len(kimlikler), 50):
        for satir in (
            supabase.from_("agent_logs")
            .select("article_id, raw_ai_output")
            .eq("agent_name", HAFIZA_ADI)
            .in_("article_id", kimlikler[i:i + 50])
            .execute()
        ).data or []:
            ham = satir.get("raw_ai_output")
            try:
                veri = json.loads(ham) if isinstance(ham, str) else (ham or {})
            except ValueError:
                continue
            hafiza[satir["article_id"]] = veri.get("kart")
    return hafiza


def hafizaya_yaz(supabase, haber_id, kart):
    try:
        supabase.from_("agent_logs").insert({
            "article_id": haber_id,
            "agent_name": HAFIZA_ADI,
            "action_taken": "kart" if kart else "uygun_degil",
            "raw_ai_output": json.dumps({"kart": kart}, ensure_ascii=False),
        }).execute()
    except Exception as hata:
        print(f"    ! değerlendirme kaydedilemedi: {str(hata)[:200]}")


def rakam_izi(kategori, vurucu):
    """Aynı konuda aynı sayı: aynı olayın ikinci haberi (ör. tek IPARD
    çağrısının iki haberi de '52 milyon €')."""
    deger = re.sub(r"[\s+~]", "", (vurucu or "").casefold())
    return (kategori, deger) if deger else None


# ── Boru hattı ───────────────────────────────────────────────────────────────

def run_story_pipeline():
    print("=== TARIM HİKAYELERİ (STORY PIPELINE) BAŞLATILDI ===")
    supabase, model = build_clients()

    now = utcnow()

    active = (
        supabase.from_("portal_stories")
        .select("id, group_title, items")
        .gt("expires_at", now.isoformat())
        .execute()
    )
    active_count = len(active.data or [])
    print(f"Yayındaki hikaye sayısı: {active_count} (Limit: {StoryRules.MAX_ACTIVE})")

    if active_count >= StoryRules.MAX_ACTIVE:
        print("Hikaye kapasitesi dolu. İşlem sonlandırılıyor.")
        return

    window_start = now - timedelta(hours=StoryRules.ARTICLE_WINDOW_HOURS)
    articles_resp = (
        supabase.from_("articles")
        .select("id, title, content, image_url, is_breaking")
        .eq("status", "published")
        .not_.is_("image_url", "null")
        .gt("created_at", window_start.isoformat())
        .order("is_breaking", desc=True)
        .order("created_at", desc=True)
        .limit(StoryRules.ARTICLE_SCAN_LIMIT)
        .execute()
    )
    articles = articles_resp.data or []

    dedupe_start = now - timedelta(days=StoryRules.DEDUPE_WINDOW_DAYS)
    recent_stories = (
        supabase.from_("portal_stories")
        .select("article_id")
        .gt("created_at", dedupe_start.isoformat())
        .execute()
    )
    already_used = {row["article_id"] for row in (recent_stories.data or [])}

    # Günlük tavan (T8). Gün sınırı Türkiye saatiyle: hat sabah 07:45'te
    # çalışıyor ve UTC gün sınırı o yığını ikiye bölerdi.
    gun_basi = (now + timedelta(hours=3)).replace(
        hour=0, minute=0, second=0, microsecond=0
    ) - timedelta(hours=3)
    bugunku = (
        supabase.from_("portal_stories")
        .select("id, group_title")
        .gt("created_at", gun_basi.isoformat())
        .execute()
    ).data or []
    print(
        f"Bugün eklenen: {len(bugunku)} "
        f"(günlük tavan: {StoryRules.GUNLUK_EN_FAZLA})"
    )
    if len(bugunku) >= StoryRules.GUNLUK_EN_FAZLA:
        print("Günlük tavana ulaşıldı. İşlem sonlandırılıyor.")
        return

    # Kademeli ömür, konudaki SIRAYA bakıyor; bugün o konudan kaç hikâye
    # çıktığını saymazsak her çalıştırma sayacı sıfırlar ve kademe oluşmaz.
    konu_sayaci = {}
    for satir in bugunku:
        ad = satir.get("group_title") or ""
        konu_sayaci[ad] = konu_sayaci.get(ad, 0) + 1

    # ── Adaylar: önce hepsi değerlendirilir, sonra güçlüden zayıfa yayımlanır ──
    # Eskiden sıra tazelikti; tavan dolunca güçlü kart zayıfın arkasında kalıyordu.
    adaylar = [
        a for a in articles
        if a["id"] not in already_used and len((a.get("image_url") or "").strip()) >= 6
    ]
    hafiza = hafizayi_oku(supabase, [a["id"] for a in adaylar])
    yeni = [a for a in adaylar if a["id"] not in hafiza]
    print(f"Aday haber: {len(adaylar)} · yeni değerlendirilecek: {len(yeni)}")

    def degerlendir(article):
        width = read_image_width(article["image_url"].strip())
        if width is not None and width < StoryRules.MIN_IMAGE_WIDTH:
            # Hafızaya yazılmıyor: editör kapağı değiştirebilir, ölçüm ucuz.
            return article, False, None, f"görsel {width}px, tam ekranda bulanık"
        karar, kart = haberi_degerlendir(model, article)
        return article, karar, kart, None

    with ThreadPoolExecutor(4) as havuz:
        for article, karar, kart, neden in havuz.map(degerlendir, yeni):
            if karar:
                hafizaya_yaz(supabase, article["id"], kart)
                hafiza[article["id"]] = kart
            print(f"{'+' if kart else '-'} {article['title'][:80]}"
                  + (f" — güç {kart['guc']}" if kart else f" — {neden or 'uygun değil'}"))

    # sorted kararlı: aynı güçte son dakika ve taze haber önde kalıyor.
    hazir = sorted((a for a in adaylar if hafiza.get(a["id"])),
                   key=lambda a: -hafiza[a["id"]]["guc"])
    izler = {
        rakam_izi(s.get("group_title"), it.get("big_stat_value"))
        for s in (active.data or []) for it in (s.get("items") or [])
    }

    added = 0
    for article in hazir:
        if active_count + added >= StoryRules.MAX_ACTIVE:
            print(f"Limit {StoryRules.MAX_ACTIVE}'a ulaşıldı.")
            break
        if added >= StoryRules.CALISMA_BASINA:
            print(f"Çalıştırma tavanı ({StoryRules.CALISMA_BASINA}) doldu.")
            break
        if len(bugunku) + added >= StoryRules.GUNLUK_EN_FAZLA:
            print(f"Günlük tavan ({StoryRules.GUNLUK_EN_FAZLA}) doldu.")
            break

        story = hafiza[article["id"]]
        iz = rakam_izi(story.get("group_title"), story.get("big_stat_value"))
        if iz and iz in izler:
            print(f"· {article['title'][:80]} — aynı rakam zaten yayında, atlandı")
            continue
        izler.add(iz)

        is_breaking = bool(article.get("is_breaking"))
        kategori = story.get("group_title", "")
        ttl = _omur(kategori, konu_sayaci, is_breaking)
        konu_sayaci[kategori] = konu_sayaci.get(kategori, 0) + 1
        expires = now + timedelta(hours=ttl)

        # Yayındaki soru sayısı TAVANDAYSA bu kartın sorusu düşüyor.
        # Puan eşiği modelin ruh hâline bağlı; bu sayım değil.
        if story.get("tahmin_soru"):
            aktif_soru = sum(
                1
                for s in (
                    supabase.from_("portal_stories")
                    .select("items")
                    .gt("expires_at", now.isoformat())
                    .execute()
                ).data
                or []
                for it in (s.get("items") or [])
                if (it.get("tahmin_soru") or "").strip()
            )
            if aktif_soru >= StoryRules.TAHMIN_EN_FAZLA_AKTIF:
                print(f"    · yayında {aktif_soru} soru var, bu kartınki atlandı")
                story["tahmin_soru"] = ""
                story["tahmin_secenekler"] = []
                story["tahmin_dogru"] = -1

        items = [{
            "super_title": story.get("super_title", ""),
            "super_title_en": story.get("super_title_en", ""),
            "headline": story.get("headline", ""),
            "headline_en": story.get("headline_en", ""),
            "big_stat_value": story.get("big_stat_value", ""),
            "big_stat_value_en": story.get("big_stat_value_en", ""),
            "stat_label": story.get("stat_label", ""),
            "stat_label_en": story.get("stat_label_en", ""),
            # Avatar başlığının İngilizcesi burada saklanıyor.
            "group_title_en": story.get("group_title_en", ""),
            # Tahmin slaytı — boşsa istemci soruyu hiç çizmiyor.
            "tahmin_soru": story.get("tahmin_soru", ""),
            "tahmin_secenekler": story.get("tahmin_secenekler", []),
            "tahmin_dogru": story.get("tahmin_dogru", -1),
        }]

        supabase.from_("portal_stories").insert({
            "article_id": article["id"],
            "group_title": story.get("group_title", ""),
            "is_breaking": is_breaking,
            "items": items,
            "expires_at": expires.isoformat(),
        }).execute()

        print(
            f" -> [{story.get('group_title')}] {story.get('big_stat_value')}"
            f" — {story.get('stat_label')} (güç {story.get('guc')}, {ttl} saat)"
        )
        added += 1

    print(f"\n=== TAMAMLANDI. Üretilen yeni hikaye: {added} ===")
    if added == 0 and MODEL_HATASI["sayi"] > 0:
        print(f"HATA: model {MODEL_HATASI['sayi']} kez hata verdi ve hiç hikâye "
              f"üretilemedi. Son hata: {MODEL_HATASI['son']}")
        sys.exit(1)


if __name__ == "__main__":
    try:
        run_story_pipeline()
    except ModelErisilemez as hata:
        print(f"\nHATA: model erişilemez — koşu durduruldu, hiçbir haber "
              f"denenmedi.\n  {hata}\n"
              "Gemini kredisi/faturası ya da GEMINI_API_KEY sırrı kontrol edilmeli.")
        sys.exit(1)
