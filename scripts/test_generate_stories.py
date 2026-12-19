"""Hikâye üretici testleri: python3 -m unittest scripts/test_generate_stories.py"""
import contextlib
import io
import json
import os
import sys
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_stories as g  # noqa: E402


def kart(guc=7, vurucu="%30", konu="Piyasa", **k):
    return {"is_story_worthy": True, "guc": guc, "group_title": konu, "headline": "Başlık",
            "stat_label": "etiket", "big_stat_value": vurucu, **k}


class Sorgu:
    def __init__(self, db, tablo):
        self.db, self.tablo, self.ekle = db, tablo, None

    def __getattr__(self, ad):
        return lambda *a, **k: self

    @property
    def not_(self):
        return self

    def insert(self, satir):
        self.ekle = satir
        return self

    def execute(self):
        if self.ekle is not None:
            self.db.eklenen.setdefault(self.tablo, []).append(self.ekle)
            if self.tablo == "agent_logs":
                self.db.veri["agent_logs"].append(self.ekle)
            return mock.Mock(data=[self.ekle])
        return mock.Mock(data=list(self.db.veri.get(self.tablo, [])))


class Db:
    def __init__(self, haberler, hikayeler=()):
        self.veri = {"articles": haberler, "portal_stories": list(hikayeler), "agent_logs": []}
        self.eklenen = {}

    def from_(self, tablo):
        return Sorgu(self, tablo)


def haber(no):
    return {"id": f"h{no}", "title": f"t{no}", "content": "m" * 300, "image_url": "https://x/y.jpg"}


class Kosu(unittest.TestCase):
    def kos(self, db, cevaplar):
        self.sorulan = []

        def uret(istem):
            no = istem.split("Haber Başlığı: t")[1].split("\n")[0]
            self.sorulan.append(no)
            c = cevaplar[int(no)]
            if isinstance(c, Exception):
                raise c
            return mock.Mock(text=c if isinstance(c, str) else json.dumps(c))

        g.MODEL_HATASI.update(sayi=0, son="")
        with mock.patch.object(g, "build_clients", return_value=(db, mock.Mock(generate_content=uret))), \
             mock.patch.object(g, "read_image_width", return_value=1200), \
             contextlib.redirect_stdout(io.StringIO()):
            g.run_story_pipeline()
        return [s["article_id"] for s in db.eklenen.get("portal_stories", [])]

    def test_guclu_kart_once_esik_alti_hic(self):
        db = Db([haber(i) for i in range(4)])
        self.assertEqual(self.kos(db, [kart(6, "%1"), kart(5, "%2"), kart(9, "%3"), kart(7, "%4")]),
                         ["h2", "h3", "h0"])

    def test_elenen_haber_ikinci_kosuda_sorulmaz(self):
        db = Db([haber(0)])
        self.kos(db, [{"is_story_worthy": False}])
        self.assertEqual(self.sorulan, ["0"])
        self.kos(db, [{"is_story_worthy": False}])
        self.assertEqual(self.sorulan, [])

    def test_kosuya_sigmayan_kart_sonraki_kosuda_sorulmadan_cikar(self):
        db = Db([haber(i) for i in range(8)])
        self.assertEqual(len(self.kos(db, [kart(8, f"%{i}") for i in range(8)])), g.StoryRules.CALISMA_BASINA)
        db.veri["portal_stories"] = [dict(s, id=i) for i, s in enumerate(db.eklenen["portal_stories"])]
        self.assertEqual(len(self.kos(db, [])), 8)
        self.assertEqual(self.sorulan, [])

    def test_model_hatasi_hafizaya_yazilmaz(self):
        db = Db([haber(0), haber(1)])
        self.assertEqual(self.kos(db, [RuntimeError("zaman aşımı"), kart()]), ["h1"])
        self.kos(db, [kart(8, "%9"), kart()])
        self.assertEqual(self.sorulan, ["0"])

    def test_hic_hikaye_yoksa_ve_model_hataliysa_kosu_kirmizi(self):
        with self.assertRaises(SystemExit):
            self.kos(Db([haber(0)]), [RuntimeError("zaman aşımı")])

    def test_ayni_rakam_ayni_konu_bir_kez(self):
        db = Db([haber(i) for i in range(3)])
        self.assertEqual(self.kos(db, [kart(7, "52 milyon €"), kart(6, "52 Milyon €"),
                                       kart(6, "52 milyon €", konu="İhracat")]), ["h0", "h2"])

    def test_dar_gorsel_hafizaya_yazilmaz(self):
        db = Db([haber(0)])
        with mock.patch.object(g, "build_clients", return_value=(db, mock.Mock())), \
             mock.patch.object(g, "read_image_width", return_value=800), \
             contextlib.redirect_stdout(io.StringIO()):
            g.run_story_pipeline()
        self.assertEqual(db.eklenen, {})


class Json(unittest.TestCase):
    def test_kod_blogu_ve_sonrasinda_aciklama(self):
        self.assertEqual(g.json_oku('```json\n{"a": {"b": 1}}\n```\nAçıklama {x}'), {"a": {"b": 1}})

    def test_json_yoksa_hata(self):
        with self.assertRaises(ValueError):
            g.json_oku("olmadı")


if __name__ == "__main__":
    unittest.main()
