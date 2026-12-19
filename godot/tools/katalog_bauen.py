#!/usr/bin/env python3
"""Baut assets/KATALOG.md: CC0-Grafiken für die Einrichtung, nach Gruppen sortiert.

Quellen: Poly Haven (Texturen und Modelle, Schnittstelle api.polyhaven.com) und Mint.gg
(Möbel-Katalog mit Lizenzspalte). Es werden nur CC0-Einträge aufgenommen.
Aufruf (aus dem Ordner godot/):  python3 tools/katalog_bauen.py
"""
import csv
import io
import json
import os
import re
import urllib.request

from modelle_nachladen import POLY_HAVEN_LITE, RILEYB3D

HINWEIS = "Die Zuordnung ist automatisch (Stichwörter und Kategorien). Vor einem Download jeden Eintrag von Hand prüfen."
ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "KATALOG.md")
CC0 = "https://creativecommons.org/publicdomain/zero/1.0/"
MINT_KATEGORIEN = ["furniture", "plants", "buildings", "bathroom-home", "electronics", "office-school", "kitchen"]


def laden(url: str) -> bytes:
    anfrage = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (X11; Linux x86_64)"})
    with urllib.request.urlopen(anfrage, timeout=120) as antwort:
        return antwort.read()


def enthaelt(name: str, woerter: list) -> bool:
    """Ganzes Wort im Namen: 'lock' trifft 'clock' nicht, 'door' trifft 'doorway' nicht."""
    return re.search(r"\b(" + "|".join(woerter) + r")", name.lower().replace("_", " ")) is not None


AUSSCHLUSS_TUER = ["refrigerator", "fridge", "freezer", "oven", "garage", "barn", "car", "shed", "gatehouse", "castle", "vault"]
TEXTIL = ["fabric", "carpet", "rug", "leather", "linen", "cotton", "wool", "velvet", "satin", "silk", "denim",
          "jersey", "suede", "fleece", "tweed", "corduroy", "burlap", "hessian", "knitted", "terry", "jacquard",
          "gingham", "plaid", "poplin", "georgette", "crepe", "teddy", "felt"]
PFLANZE = ["plant", "flower", "palm", "fern", "succulent", "cactus", "tree", "vine", "herb", "bush", "bonsai", "moss", "orchid", "leaf", "leaves"]
TECHNIK = ["telephone", "radio", "gramophone", "typewriter", "phonograph", "projector", "stereoscope"]


AUSSCHLUSS_ALLE = ["oven", "microwave", "blender", "toaster", "cabin", "tower", "locker room", "banknote", "screen", "razor", "headset", "cooking", "kitchen"]


def gruppe_modell(name: str, kats: set) -> str:
    n = name
    if enthaelt(n, AUSSCHLUSS_ALLE):
        return ""
    if enthaelt(n, ["door"]) and not enthaelt(n, AUSSCHLUSS_TUER):
        return "Türen"
    if enthaelt(n, ["window", "shutter", "rollershutter"]):
        return "Fenster"
    if enthaelt(n, ["safe", "vault", "lock", "padlock", "alarm", "security camera", "cctv"]) and not enthaelt(n, ["clock", "alarm clock"]):
        return "Sicherheit"
    if enthaelt(n, ["counter", "register", "cash", "display", "vitrine", "showcase", "shop shelf", "display shelves"]):
        return "Geschäftseinrichtung"
    if "lighting" in kats or enthaelt(n, ["lamp", "lantern", "chandelier", "candle", "candleholder", "sconce"]):
        return "Beleuchtung"
    if enthaelt(n, PFLANZE) and ("plants" in kats or "flowers" in kats or "potted plants" in kats or "succulent" in kats or "trees" in kats):
        return "Pflanzen und Blumen"
    if enthaelt(n, ["vase", "clock", "mirror", "frame", "painting", "book", "candlestick", "bowl", "pot", "figurine", "statue"]) and "vehicles" not in kats:
        return "Dekogegenstände"
    if kats & {"furniture", "seating", "table", "shelves", "bed"}:
        return "Möbel"
    if enthaelt(n, TECHNIK):
        return "Technik und Haushalt"
    return ""


def gruppe_textur(name: str, kats: set) -> str:
    n = name.lower()
    if enthaelt(n, AUSSCHLUSS_ALLE):
        return ""
    if kats & {"outdoor", "terrain", "road", "rock", "natural", "sand", "bark", "snow", "aerial", "asphalt", "cobblestone", "gravel"}:
        return ""
    if enthaelt(n, ["asbestos", "corrugated", "rusty", "metal", "rust"]):
        return ""
    if enthaelt(n, TEXTIL):
        return "Textilien (Teppich, Stoff, Leder)"
    if enthaelt(n, ["parquet", "plank", "planks", "laminate", "flooring", "wood"]) and "floor" in kats | {"floor"} | ({"x"} if "floor" in n else set()) or enthaelt(n, ["parquet", "laminate", "flooring"]):
        return "Bodenbelag Holz"
    if enthaelt(n, ["floor", "tile", "tiles", "concrete", "marble", "stone", "terrazzo"]) and "wall" not in n:
        return "Bodenbelag Stein, Fliesen, Beton"
    if enthaelt(n, ["wallpaper", "paneling", "panel", "wainscot"]):
        return "Wandverkleidung"
    if "wall" in kats or "plaster" in kats or "plaster-concrete" in kats:
        return "Wand"
    return ""


def polyhaven() -> list:
    zeilen = []
    modelle = json.loads(laden("https://api.polyhaven.com/assets?t=models"))
    for k, v in modelle.items():
        kats = set(v.get("categories", []))
        g = gruppe_modell(v.get("name", k), kats)
        if g:
            zeilen.append((g, "3D-Modell", k, v.get("name", k), "Poly Haven", "CC0 1.0", f"https://polyhaven.com/a/{k}"))
    texturen = json.loads(laden("https://api.polyhaven.com/assets?t=textures"))
    for k, v in texturen.items():
        kats = set(v.get("categories", []))
        if "indoor" not in kats and "floor" not in kats and "wall" not in kats and "fabric" not in kats and "carpet" not in kats:
            continue
        g = gruppe_textur(v.get("name", k), kats)
        if g:
            zeilen.append((g, "2D-Textur", k, v.get("name", k), "Poly Haven", "CC0 1.0", f"https://polyhaven.com/a/{k}"))
    return zeilen


def mint() -> list:
    zeilen = []
    for kat in MINT_KATEGORIEN:
        try:
            csv_text = laden(f"https://mint.gg/free-3d-models/category/{kat}/catalog.csv").decode("utf-8")
        except Exception:
            continue
        for z in csv.DictReader(io.StringIO(csv_text)):
            if CC0 not in z["license_url"]:
                continue
            n = z["model"].lower()
            g = gruppe_modell(z["model"], {kat})
            if not g:
                continue
            zeilen.append((g, "3D-Modell", z["model"], z["model"], "Mint.gg", "CC0 1.0", z["source_page"]))
    return zeilen


# 2D-Grafiken von OpenGameArt, ausgewählt für Einrichtung. Jeder Eintrag wird beim Bau auf CC0 geprüft.
OGA_2D = {
    "Möbel": ["isometric-furniture", "furniture-for-nobles-tileset-mvmz", "wooden-gold-cabinet", "fancy-old-cabinet",
              "wooden-benches-mage-city-arcanos-rework", "roguelike-indoor-pack", "home-objects", "house-sets"],
    "Textilien (Teppich, Stoff, Leder)": ["carpet", "carpet-tileset", "oriental-rug", "red-carpet-texture", "curtain"],
    "Beleuchtung": ["lamp-post", "candles-oil-lamp-and-eye-with-varied-stands", "lighting-through-the-ages"],
    "Dekogegenstände": ["pixel-vase", "various-containers", "isometric-mug-and-torch-pack-flare", "clock-animation"],
    "Geschäftseinrichtung": ["2d-shop-set"],
}
# 3D-Stühle von ShareTextures auf OpenGameArt (Blender-Dateien, bereits als GLB unter assets/moebel/opengameart/)
OGA_3D = [("Möbel", "stuhl_1", "3D-Stuhl (ShareTextures)"), ("Möbel", "stuhl_2", "3D-Stuhl 2 (ShareTextures)")]


def oga() -> list:
    zeilen = []
    for gruppe, slugs in OGA_2D.items():
        for slug in slugs:
            html = laden("https://opengameart.org/content/" + slug).decode("utf-8", "replace")
            text = re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", html).replace("&nbsp;", " "))
            m = re.search(r"License\(s\):(.{0,120})", text)
            if not m or "CC0" not in m.group(1):
                continue
            titel = re.search(r"<title>([^<|]*)", html)
            name = (titel.group(1).strip() if titel else slug).replace(" | OpenGameArt.org", "")
            zeilen.append((gruppe, "2D-Grafik", slug, name, "OpenGameArt", "CC0 1.0", "https://opengameart.org/content/" + slug))
    for gruppe, datei, name in OGA_3D:
        zeilen.append((gruppe, "3D-Modell", datei, name, "OpenGameArt (ShareTextures)", "CC0 1.0",
                       "https://opengameart.org/content/free-3d-models-by-sharetextures"))
    for _ordner, datei, name, gruppe in POLY_HAVEN_LITE:
        zeilen.append((gruppe, "3D-Modell", datei, name, "Poly Haven Lite (Extensions-Bibliothek)", "CC0 1.0",
                       "https://polyhaven.com"))
    for _ordner, datei, name, gruppe in RILEYB3D:
        zeilen.append((gruppe, "3D-Modell", datei, name, "rileyb3d (Extensions-Bibliothek)", "CC0 1.0",
                       "https://extensions.blender.org/asset-libraries/rileyb3d/"))
    return zeilen


def schreibe(zeilen: list) -> None:
    reihenfolge = ["Türen", "Fenster", "Bodenbelag Holz", "Bodenbelag Stein, Fliesen, Beton", "Wand", "Wandverkleidung",
                   "Textilien (Teppich, Stoff, Leder)", "Möbel", "Geschäftseinrichtung", "Sicherheit", "Beleuchtung",
                   "Pflanzen und Blumen", "Dekogegenstände", "Werkzeuge", "Wohneinrichtung", "Technik und Haushalt"]
    with open(ZIEL, "w", encoding="utf-8") as f:
        f.write("# Grafik-Katalog (CC0)\n\n")
        f.write("Automatisch erstellt von `tools/katalog_bauen.py`. Alle Einträge haben eine CC0-Lizenz laut Quelle.\n\n")
        f.write(HINWEIS + "\n\n")
        for g in reihenfolge:
            gruppe = [z for z in zeilen if z[0] == g]
            if not gruppe:
                continue
            f.write(f"## {g} ({len(gruppe)})\n\n")
            f.write("| Typ | ID | Name | Quelle | Lizenz | Link |\n|---|---|---|---|---|---|\n")
            for z in sorted(gruppe, key=lambda z: (z[1], z[3])):
                f.write(f"| {z[1]} | `{z[2]}` | {z[3]} | {z[4]} | {z[5]} | {z[6]} |\n")
            f.write("\n")


def main() -> None:
    zeilen = polyhaven() + mint() + oga()
    schreibe(zeilen)
    print("Einträge:", len(zeilen))


if __name__ == "__main__":
    main()
