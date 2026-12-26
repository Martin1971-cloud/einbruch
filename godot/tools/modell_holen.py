#!/usr/bin/env python3
"""Lädt die Möbelmodelle von Poly Haven (CC0), die daten/moebel.json als Quelle nennt, nach assets/objekte/moebel/.

Die Texturen werden auf TEXTUR_PX verkleinert: im Spiel sind die Möbel klein. Selbst gebaute Modelle
("eigen:...") entstehen mit dem genannten Blender-Skript.
Aufruf (aus dem Ordner godot/):
    BLENDER=/pfad/zu/blender python3 tools/modell_holen.py            # alle
    BLENDER=/pfad/zu/blender python3 tools/modell_holen.py kasse      # einzelne Typen
"""
import json
import os
import sys

from deko_holen import HIER, poly_haven

TEXTUR_PX = "512"
GODOT = os.path.join(HIER, "..")


def main() -> None:
    blender = os.environ.get("BLENDER", "blender")
    with open(os.path.join(GODOT, "daten", "moebel.json"), encoding="utf-8") as datei:
        modelle = json.load(datei)["modelle"]
    for typ in sys.argv[1:] or modelle:
        quelle, kennung = modelle[typ]["quelle"].split(":", 1)
        if quelle != "polyhaven":
            continue
        ziel = os.path.join(GODOT, modelle[typ]["pfad"].removeprefix("res://"))
        poly_haven({"id": kennung}, blender, ziel, TEXTUR_PX)
        print(typ, os.path.getsize(ziel))


if __name__ == "__main__":
    main()
