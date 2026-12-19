#!/usr/bin/env python3
"""Holt CC0-Möbelmodelle für das Spiel und schreibt die Lizenznachweise dazu.

Quellen: Poly Haven (Schnittstelle api.polyhaven.com, Dateien dl.polyhaven.org) und Mint.gg
(Katalog mit Lizenzspalte, GLB-Dateien). Nur Einträge mit CC0-Lizenz werden geladen.

Aufruf (aus dem Ordner godot/):  python3 tools/moebel_holen.py
Ziel: assets/moebel/polyhaven/<id>/ und assets/moebel/mint/<slug>.glb, je mit LIZENZ.txt.
"""
import csv
import io
import json
import os
import urllib.error
import urllib.request

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "moebel")
CC0 = "https://creativecommons.org/publicdomain/zero/1.0/"

# Auswahl für den Spielgrundriss: Verkaufstresen, Vitrinen, Schränke, Kasse, Uhren, Teppich
POLYHAVEN = ["vintage_cabinet_01", "Sofa_01", "WoodenTable_01", "CashRegister_01", "mantel_clock_01"]
MINT = ["Checkout Counter", "Wooden Display Cabinet", "Vintage Glass Front Cabinet", "Vintage Grandfather Clock", "Area Rug"]


def laden(url: str) -> bytes:
    try:
        anfrage = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (X11; Linux x86_64)"})
        with urllib.request.urlopen(anfrage, timeout=120) as antwort:
            return antwort.read()
    except urllib.error.HTTPError as fehler:
        raise SystemExit(f"Download fehlgeschlagen ({fehler.code}): {url}")


def slug(name: str) -> str:
    return name.lower().replace(" ", "_")


def polyhaven(asset_id: str) -> None:
    info = json.loads(laden(f"https://api.polyhaven.com/files/{asset_id}"))
    gltf = info["gltf"]["1k"]["gltf"]
    ordner = os.path.join(ZIEL, "polyhaven", asset_id)
    os.makedirs(os.path.join(ordner, "textures"), exist_ok=True)
    # Die .gltf verweist auf .bin und Texturen; alle Teile übernehmen
    for pfad, datei in gltf["include"].items():
        ziel = os.path.join(ordner, pfad)
        os.makedirs(os.path.dirname(ziel), exist_ok=True)
        with open(ziel, "wb") as f:
            f.write(laden(datei["url"]))
    with open(os.path.join(ordner, f"{asset_id}_1k.gltf"), "wb") as f:
        f.write(laden(gltf["url"]))
    with open(os.path.join(ordner, "LIZENZ.txt"), "w", encoding="utf-8") as f:
        f.write(f"{asset_id}: Modell von Poly Haven, Lizenz CC0 1.0 (gemeinfrei).\n")
        f.write(f"Quelle: https://polyhaven.com/a/{asset_id}\n")


def mint(zeile: dict) -> None:
    if CC0 not in zeile["license_url"]:
        raise SystemExit(f"{zeile['model']}: keine CC0-Lizenz, abgebrochen")
    ordner = os.path.join(ZIEL, "mint")
    os.makedirs(ordner, exist_ok=True)
    with open(os.path.join(ordner, slug(zeile["model"]) + ".glb"), "wb") as f:
        f.write(laden(zeile["glb_url"]))
    with open(os.path.join(ordner, "LIZENZ.txt"), "a", encoding="utf-8") as f:
        f.write(f"{slug(zeile['model'])}.glb: Modell von Mint.gg ({zeile['source_page']}), Lizenz CC0 1.0.\n")


def main() -> None:
    for asset_id in POLYHAVEN:
        polyhaven(asset_id)
        print("Poly Haven:", asset_id)
    katalog = list(csv.DictReader(io.StringIO(laden("https://mint.gg/free-3d-models/category/furniture/catalog.csv").decode("utf-8"))))
    for name in MINT:
        zeilen = [z for z in katalog if z["model"] == name]
        if not zeilen:
            raise SystemExit(f"Mint: '{name}' nicht im Katalog gefunden")
        mint(zeilen[0])
        print("Mint:", name)


if __name__ == "__main__":
    main()
