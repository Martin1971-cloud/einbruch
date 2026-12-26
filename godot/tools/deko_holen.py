#!/usr/bin/env python3
"""Lädt die Dekoobjekte aus assets/moebel/deko_auswahl.tsv als GLB nach assets/moebel/deko/.

Im Repository liegt nur die Auswahl. Die GLB-Dateien stehen in assets/moebel/deko/ und sind von git ausgeschlossen.
Quellen: Mint.gg (GLB direkt), Poly Haven (gltf, Umwandlung mit Blender), Poly Haven Lite (blend, Blender 5.3 oder neuer).
Vorhandene Dateien werden übersprungen. Jede Datei wird gegen die Prüfsumme (sha256) aus der Auswahl geprüft.
Fehler bei einem Modell brechen die anderen nicht ab.

Aufruf (aus dem Ordner godot/):
    BLENDER=/pfad/zu/blender python3 tools/deko_holen.py              # alle
    BLENDER=/pfad/zu/blender python3 tools/deko_holen.py "Anubis Statue" chess_set
"""
import csv
import hashlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import urllib.request

HIER = os.path.dirname(os.path.abspath(__file__))
AUSWAHL = os.path.join(HIER, "..", "assets", "moebel", "deko_auswahl.tsv")
ZIEL = os.path.join(HIER, "..", "assets", "moebel", "deko")
GLTF_UMWANDLUNG = os.path.join(HIER, "gltf_zu_glb.py")
BLEND_UMWANDLUNG = os.path.join(HIER, "blend_zu_glb.py")
BLENDER_CDN = "https://cdn.extensions.blender.org/asset-libraries/poly-haven/"
AGENT = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64)"}


def laden(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=600) as antwort:
        return antwort.read()


def dateiname(zeile: dict) -> str:
    # Die Quelle gehört in den Namen, sonst gibt es gleiche Namen bei verschiedenen Anbietern
    quelle = "mint" if zeile["quelle"] == "Mint.gg" else "polyhaven_lite" if zeile["quelle"].startswith("Poly Haven Lite") else "polyhaven"
    return quelle + "_" + re.sub(r"[^a-z0-9]+", "_", zeile["id"].lower()).strip("_") + ".glb"


def mint_katalog() -> dict:
    # Die Modelle verteilen sich über alle Kategorien von Mint.gg, daher alle Kataloge zusammen lesen
    seite = laden("https://mint.gg/free-3d-models").decode("utf-8", "replace")
    karte = {}
    for kategorie in sorted(set(re.findall(r"category/([a-z-]+)", seite))):
        text = laden(f"https://mint.gg/free-3d-models/category/{kategorie}/catalog.csv").decode("utf-8")
        for zeile in csv.DictReader(io.StringIO(text)):
            karte.setdefault(zeile["model"], zeile)
    return karte


def pruefe_summe(pfad: str, erwartet: str) -> None:
    # Ohne Eintrag in der Auswahl gibt es nichts zu vergleichen
    if not erwartet:
        return
    with open(pfad, "rb") as datei:
        tatsaechlich = hashlib.sha256(datei.read()).hexdigest()
    if tatsaechlich != erwartet:
        raise SystemExit(f"Prüfsumme stimmt nicht ({os.path.basename(pfad)}). Datei prüfen oder löschen und neu laden.")


def blender_version(blender: str) -> tuple:
    ausgabe = subprocess.run([blender, "--version"], capture_output=True, text=True).stdout
    treffer = re.search(r"Blender (\d+)\.(\d+)", ausgabe)
    return (int(treffer.group(1)), int(treffer.group(2))) if treffer else (0, 0)


def umwandeln(blender: str, skript: str, *argumente: str) -> None:
    subprocess.run([blender, "-b", "--factory-startup", "--python", skript, "--", *argumente],
                   check=True, stdout=subprocess.DEVNULL)


def mint(zeile: dict, karte: dict, ziel: str) -> None:
    eintrag = karte.get(zeile["name"])
    if eintrag is None:
        raise SystemExit(f"'{zeile['name']}' nicht im Mint-Katalog")
    if "publicdomain/zero" not in eintrag["license_url"]:
        raise SystemExit(f"'{zeile['name']}': keine CC0-Lizenz")
    with open(ziel, "wb") as datei:
        datei.write(laden(eintrag["glb_url"]))


def blend_umwandeln(blender: str, zeile: dict, url: str, ziel: str, textur_px: str = "1024") -> None:
    cache = os.path.join(ZIEL, "_cache")
    os.makedirs(cache, exist_ok=True)
    blend = os.path.join(cache, zeile["id"] + ".blend")
    with open(blend, "wb") as f:
        f.write(laden(url))
    umwandeln(blender, BLEND_UMWANDLUNG, blend, ziel, textur_px)
    os.remove(blend)


def poly_haven(zeile: dict, blender: str, ziel: str, textur_px: str = "1024") -> None:
    info = json.loads(laden(f"https://api.polyhaven.com/files/{zeile['id']}"))
    if "gltf" not in info:
        # Manche Modelle gibt es bei Poly Haven nur als .blend
        blend_umwandeln(blender, zeile, info["blend"]["1k"]["blend"]["url"], ziel, textur_px)
        return
    gltf = info["gltf"]["1k"]["gltf"]
    cache = os.path.join(ZIEL, "_cache", zeile["id"])
    os.makedirs(cache, exist_ok=True)
    # Die .gltf verweist auf eine .bin und Texturen, alle Teile werden neben die Datei gelegt
    for pfad, datei in gltf["include"].items():
        teil = os.path.join(cache, pfad)
        os.makedirs(os.path.dirname(teil), exist_ok=True)
        with open(teil, "wb") as f:
            f.write(laden(datei["url"]))
    quelle = os.path.join(cache, zeile["id"] + "_1k.gltf")
    with open(quelle, "wb") as f:
        f.write(laden(gltf["url"]))
    umwandeln(blender, GLTF_UMWANDLUNG, quelle, ziel, textur_px)


def poly_haven_lite(zeile: dict, blender: str, ziel: str) -> None:
    if blender_version(blender) < (5, 3):
        raise SystemExit("Poly Haven Lite braucht Blender 5.3 oder neuer (BLENDER zeigt auf eine ältere Version)")
    blend_umwandeln(blender, zeile, BLENDER_CDN + zeile["id"] + ".blend", ziel)


def main() -> None:
    blender = os.environ.get("BLENDER", "blender")
    gewaehlt = set(sys.argv[1:])
    eintraege = []
    with open(AUSWAHL, encoding="utf-8") as f:
        for zeile in csv.DictReader(f, delimiter="\t"):
            if not gewaehlt or zeile["name"] in gewaehlt or zeile["id"] in gewaehlt:
                eintraege.append(zeile)
    dateien = [dateiname(z) for z in eintraege]
    if len(set(dateien)) != len(dateien):
        raise SystemExit("Zwei Einträge ergeben dieselbe Datei. Die Auswahl ist fehlerhaft.")
    os.makedirs(ZIEL, exist_ok=True)
    karte = None
    fehler = 0
    for zeile, datei in zip(eintraege, dateien):
        ziel = os.path.join(ZIEL, datei)
        try:
            if os.path.exists(ziel):
                print("vorhanden:", datei)
            else:
                if zeile["quelle"] == "Mint.gg":
                    karte = karte or mint_katalog()
                    mint(zeile, karte, ziel)
                elif zeile["quelle"] == "Poly Haven":
                    poly_haven(zeile, blender, ziel)
                elif zeile["quelle"].startswith("Poly Haven Lite"):
                    poly_haven_lite(zeile, blender, ziel)
                else:
                    raise SystemExit(f"Quelle '{zeile['quelle']}' wird nicht geladen")
                print("fertig:", datei)
            pruefe_summe(ziel, zeile["sha256"])
        except SystemExit as stopp:
            fehler += 1
            print("FEHLER:", zeile["name"], "-", stopp)
        except Exception as ausnahme:
            fehler += 1
            print("FEHLER:", zeile["name"], "-", ausnahme)
    cache = os.path.join(ZIEL, "_cache")
    if os.path.isdir(cache):
        shutil.rmtree(cache)
    print("Fehler:", fehler)
    sys.exit(1 if fehler else 0)


if __name__ == "__main__":
    main()
