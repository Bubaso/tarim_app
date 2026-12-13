-- ══════════════════════════════════════════════════════════════════════════
--  Karşıt haber K3 · konu taraması, yazım, denetim, görsel — 13 Aralık 2026
-- ──────────────────────────────────────────────────────────────────────────
--  Araştırılan her aday için kendi haberimiz yazılır (karar: sınır yok).
--  Kurgu araştırmanın sonucundan gelir; ayrıntı src/karsit/yazar.py
--  (tarim_ai_pipeline).
--
--  karsit_adaylar.konu_dosyasi  yazarın gördüğü TEK malzeme: kaynak
--                               künyeleri + her biri kaynakta birebir
--                               sınanmış alıntıya bağlı bilgiler + arşivimiz.
--  karsit_adaylar.yazim         zincirin durumu {durum: kosuyor|bitti|hata,
--                               asama: konu|yazim|gorsel, taslak, kurgu}.
--  karsit_taslaklar.kurgu       derinlestiren | teyitli | butun_resim |
--                               dogru_rakam | guncel_durum | konu_haberi
--  karsit_taslaklar.gorsel      seçilen kapak {tur: kurum|bagimsiz|arsiv|
--                               commons|veri_karti, url, kredi, altyazi…}
--  karsit_taslaklar.bagli_haber aynı olayı veren kendi haberimiz; yeni haber
--                               ona bağlanır (karar: güncelleme değil).
-- ══════════════════════════════════════════════════════════════════════════

alter table public.karsit_adaylar
  add column if not exists konu_dosyasi jsonb,
  add column if not exists yazim jsonb;

alter table public.karsit_taslaklar
  add column if not exists kurgu text,
  add column if not exists spot text,
  add column if not exists ozet text,
  add column if not exists etiketler text[] not null default '{}',
  add column if not exists topic text,
  add column if not exists gorsel jsonb,
  add column if not exists bagli_haber uuid references public.articles(id) on delete set null,
  add column if not exists model text;

do $$ begin
  alter table public.karsit_taslaklar add constraint karsit_taslaklar_kurgu_check
    check (kurgu is null or kurgu in ('derinlestiren', 'teyitli', 'butun_resim',
                                      'dogru_rakam', 'guncel_durum', 'konu_haberi'));
exception when duplicate_object then null; end $$;

-- karsit_adaylar sütun düzeyinde açılıyor (ham_metin gizli kalsın diye).
grant select (konu_dosyasi, yazim) on public.karsit_adaylar to authenticated;
