#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Türkşeker ve TMO çizim düzeltmeleri için iki hedefli göç yazar (8 Aralık 2026).

Neden hedefli: iki dosya da yayında ya da arşivde. Tam yükleyici
(seed_dossier.mjs) bütün bölümleri silip yeniden yazar ve dosya satırının
status/tarih alanlarına dokunma riski taşır. Burada yalnız düzeltilen bölüm
gövdesi ve düzeltilen grafik değişiyor; status'a dokunulmuyor, arşivdeki satırda
da çalışıyor.

Düzeltilenler (önizlemede görüldü):
- Türkşeker §22 kaynakça ve TMO §3: madde listesi. Gövde çizicisi listeyi
  desteklemiyor; satırlar " - " ile tek paragrafa yapışıyordu. Kalemler ayrı
  paragraf oldu.
- Türkşeker `pancarin_yolu`: `belge` alanı çizilmiyordu, çizilen `cikti`
  alanına taşındı. Notta okura süreç cümlesi vardı, çıktı. Adım açıklamalarını
  artık çizici çiziyor (dossier_chart.dart · AkisAdimi.aciklama).
- TMO `urun_yetkisi_cizelge`: `yil_ek`'e gün-ay yazılmıştı; 62 piksellik yıl
  sütununda "194125 Nisan" diye yapışıyordu. Tarih olay başlığına alındı.

Kaynak metin md ve grafikler.json; gövde dönüşümü yükleyicininkiyle aynı
(bölüm metni kırpılır, sondaki "---" atılır). Değişmemiş hâli canlıdakiyle
birebir tuttuğu sınandı.
"""
import json, pathlib, re

KOK = pathlib.Path(__file__).resolve().parents[3]
D = KOK / "content" / "dossiers"
SON_UYGULANAN = "20261203233000"
ESK_SON = "20261208121000"          # ESK'nin bekleyen devir göçü; ondan sonra gelmeli
GOCLER = [
    # slug, bölüm, grafik, damga, ad
    ("turkseker", 22, "pancarin_yolu", "20261208130000", "turkseker_cizim_duzeltmesi"),
    ("tmo", 3, "urun_yetkisi_cizelge", "20261208131000", "tmo_cizim_duzeltmesi"),
]
LISTE = re.compile(r"(?m)^[ \t]*[-*•][ \t]")


def govde(slug, dil, no):
    t = (D / slug / f"metin_{dil}.md").read_text(encoding="utf-8")
    m = re.search(r"(?ms)^## %d\. [^\n]*\n(.*?)(?=^## |\Z)" % no, t)
    b = re.sub(r"\n+---\s*$", "", m.group(1).strip()).strip()
    if LISTE.search(b):
        raise SystemExit(f"DURDU — {slug} §{no} {dil} hâlâ madde satırı taşıyor")
    return b


def grafik(slug, ad):
    g = json.loads((D / slug / "grafikler.json").read_text(encoding="utf-8"))
    def bul(o):
        if isinstance(o, dict):
            if ad in o:
                return o[ad]
            for v in o.values():
                r = bul(v)
                if r is not None:
                    return r
        elif isinstance(o, list):
            for v in o:
                r = bul(v)
                if r is not None:
                    return r
    c = bul(g)
    if c is None:
        raise SystemExit(f"DURDU — {slug} grafikler.json'da {ad} yok")
    return c


def tirnak(s, etiket):
    if f"${etiket}$" in s:
        raise SystemExit(f"DURDU — metin ${etiket}$ içeriyor")
    return f"${etiket}${s}${etiket}$"


for slug, no, gad, damga, ad in GOCLER:
    assert SON_UYGULANAN < ESK_SON < damga
    tr, en = govde(slug, "tr", no), govde(slug, "en", no)
    c = grafik(slug, gad)
    js = json.dumps(c, ensure_ascii=False)
    if slug == "turkseker":
        assert all("belge" not in a for a in c["adimlar"])
        ozel = (f"  if exists (select 1 from jsonb_array_elements(c->'{gad}'->'adimlar') a where a ? 'belge') then\n"
                f"    raise exception '{gad} hâlâ belge alanı taşıyor';\n  end if;\n"
                f"  if (c->'{gad}'->'not'->>'tr') like '%boş bırakıldı%' then\n"
                f"    raise exception '{gad} notunda süreç cümlesi duruyor';\n  end if;\n")
    else:
        assert all("yil_ek" not in o for o in c["olaylar"])
        ozel = (f"  if exists (select 1 from jsonb_array_elements(c->'{gad}'->'olaylar') o where o ? 'yil_ek') then\n"
                f"    raise exception '{gad} hâlâ yil_ek taşıyor';\n  end if;\n")
    sql = f"""-- {slug.upper()} · çizim düzeltmesi (§{no} ve `{gad}`)
--
-- BU DOSYA supabase/migrations/ ALTINDA DEĞİL. content/dossiers/_ortak/arsiv_cizim_goc.py
-- üretti; elle düzenlemeyin. Onay alındığında: önce `ls supabase/migrations/ | tail`,
-- sonra bu dosyayı supabase/migrations/'a taşıyın ve `supabase db push`.
-- DAMGA: {damga} — migrations/'daki en yeni göçten ({SON_UYGULANAN}) ve ESK'nin bekleyen
-- devir göçünden ({ESK_SON}) sonra; CLI eski damgalı göçü sessizce atlar.
--
-- NE YAPAR: yalnız §{no} gövdesini ve `{gad}` grafiğini yeniler. status, tarih ve öteki
-- bölümlere dokunmaz; arşivdeki satırda da çalışır.

do $goc$
declare n integer;
begin
  update public.dossier_sections
     set body_tr = {tirnak(tr, 'dsr')},
         body_en = {tirnak(en, 'dsr')}
   where dossier_id = (select id from public.country_dossiers where slug = '{slug}')
     and ord = {no};
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception '{slug} §{no}: % satır güncellendi, 1 olmalı', n;
  end if;

  update public.country_dossiers
     set charts = jsonb_set(charts, '{{{gad}}}', {tirnak(js, 'dsj')}::jsonb, false),
         updated_at = now()
   where slug = '{slug}' and charts ? '{gad}';
  get diagnostics n = row_count;
  if n <> 1 then
    raise exception '{slug} {gad}: % satır güncellendi, 1 olmalı', n;
  end if;
end
$goc$;

do $kontrol$
declare c jsonb;
begin
  if exists (select 1 from public.dossier_sections s
              join public.country_dossiers d on d.id = s.dossier_id
             where d.slug = '{slug}' and s.ord = {no}
               and (s.body_tr ~ '(^|\\n)[ \\t]*- ' or s.body_en ~ '(^|\\n)[ \\t]*- ')) then
    raise exception '{slug} §{no} hâlâ madde satırı taşıyor';
  end if;
  select charts into c from public.country_dossiers where slug = '{slug}';
{ozel}end
$kontrol$;
"""
    hedef = D / "_ortak" / "beklemede"
    hedef.mkdir(exist_ok=True)
    p = hedef / f"{damga}_{ad}.sql"
    p.write_text(sql, encoding="utf-8")
    print(f"  {p.relative_to(KOK)} · {len(sql):,} bayt")
