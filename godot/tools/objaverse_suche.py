"""Sucht in Objaverse 1.0 nach Modellen mit Lizenz CC0 oder CC BY und lädt die besten Treffer.

Aufruf (aus godot/):  python3 tools/objaverse_suche.py <Arbeitsordner> <Kategorie> [<Kategorie> ...]
Kategorien sind die englischen Namen aus lvis-annotations, zum Beispiel armchair, crate, table_lamp, globe, typewriter.
Fehlt eine passende Kategorie, sucht --namen in Namen und Schlagwörtern aller Modelle:
    python3 tools/objaverse_suche.py <Arbeitsordner> --namen tools/ausstattung_suche.json
Die Datei ordnet je Stück einem regulären Ausdruck zu. Ergebnis: <Arbeitsordner>/treffer.json und die GLB-Dateien in <Arbeitsordner>/glb/. Der Ordner gehört nicht ins Repository.
"""
import gzip
import concurrent.futures
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

BASIS = "https://huggingface.co/datasets/allenai/objaverse/resolve/main/"
JE_KATEGORIE = 12
MAX_FLAECHEN = 60000
BLOECKE = 160


def laden(pfad, versuche=5):
    for versuch in range(versuche):
        try:
            with urllib.request.urlopen(BASIS + pfad, timeout=300) as antwort:
                return antwort.read()
        except urllib.error.HTTPError as fehler:
            if fehler.code != 429 or versuch == versuche - 1:
                raise
            time.sleep(60)


def verzeichnis(pfad):
    return json.loads(gzip.decompress(laden(pfad)))


def treffer(kategorien):
    lvis, pfade = verzeichnis("lvis-annotations.json.gz"), verzeichnis("object-paths.json.gz")
    gesucht = {uid: k for k in kategorien for uid in lvis[k]}
    bloecke = {}
    for uid in gesucht:
        bloecke.setdefault(pfade[uid].split("/")[1], []).append(uid)
    for block, uids in sorted(bloecke.items()):
        angaben = verzeichnis(f"metadata/{block}.json.gz")
        for uid in uids:
            x = angaben[uid]
            if brauchbar(x):
                yield angabe(uid, gesucht[uid], x, pfade[uid])


def brauchbar(x):
    return x.get("license") in ("cc0", "by") and x.get("faceCount", 0) < MAX_FLAECHEN and not x.get("animationCount")


def angabe(uid, kategorie, x, pfad):
    return {"uid": uid, "kategorie": kategorie, "name": x["name"], "lizenz": x["license"],
            "autor": x["user"]["displayName"], "likes": x.get("likeCount", 0), "pfad": pfad}


def nach_namen(muster):
    """Alle Blöcke der Beschreibungen durchsehen; muster: Stück -> regulärer Ausdruck."""
    pfade = verzeichnis("object-paths.json.gz")
    regeln = {stueck: re.compile(ausdruck, re.IGNORECASE) for stueck, ausdruck in muster.items()}

    def block(nummer):
        funde = []
        for uid, x in verzeichnis(f"metadata/000-{nummer:03d}.json.gz").items():
            if brauchbar(x):
                worte = " ".join([x["name"]] + [t["name"] for t in x.get("tags", [])])
                funde += [angabe(uid, stueck, x, pfade[uid]) for stueck, r in regeln.items() if r.search(worte)]
        return funde

    with concurrent.futures.ThreadPoolExecutor(4) as gruppe:
        for funde in gruppe.map(block, range(BLOECKE)):
            yield from funde


def main():
    ordner, kategorien = sys.argv[1], sys.argv[2:]
    if kategorien[0] == "--namen":
        with open(kategorien[1], encoding="utf-8") as f:
            muster = json.load(f)
        kategorien, alle = list(muster), list(nach_namen(muster))
    else:
        alle = list(treffer(kategorien))
    beste = []
    for kategorie in kategorien:
        beste += sorted((x for x in alle if x["kategorie"] == kategorie), key=lambda x: -x["likes"])[:JE_KATEGORIE]
    os.makedirs(os.path.join(ordner, "glb"), exist_ok=True)
    for x in beste:
        with open(os.path.join(ordner, "glb", x["uid"] + ".glb"), "wb") as f:
            f.write(laden(x["pfad"]))
        print(x["kategorie"], x["lizenz"], x["name"], "von", x["autor"])
    with open(os.path.join(ordner, "treffer.json"), "w", encoding="utf-8") as f:
        json.dump(beste, f, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
