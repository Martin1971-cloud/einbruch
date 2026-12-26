"""Baut den Zeitungsständer als GLB (eigene Geometrie, Blender): Holzgestell mit drei schrägen Ablagen voller Zeitungen.

Die Vorderseite liegt nach Blender -Y (im Spiel Süden). Holz: vitrine_holz.jpg wie Vitrine und Theke.
Aufruf (aus dem Ordner godot/): blender -b --factory-startup --python tools/zeitung_bauen.py -- assets/objekte/moebel/zeitung.glb
"""
import math
import os
import random
import sys
import bpy

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from holzbau import material, quader  # noqa: E402

ziel = sys.argv[sys.argv.index("--") + 1]
BREITE, TIEFE, HOEHE = 0.8, 0.46, 1.15
NEIGUNG = math.radians(38)


def blatt(name, mitte, masse, m, dreh=0.0):
    o = quader(name, (0, 0, 0), masse, m, fase=0.002)
    o.location = mitte
    o.rotation_euler = (NEIGUNG, 0, dreh)
    return o


def zeitung(x, y, z, papier, druck):
    """Ein Stapel: Papier, darauf Kopfzeile, Bild und zwei Spalten. Die Lage folgt der schrägen Ablage."""
    dreh = random.uniform(-0.05, 0.05)
    hoch, tief = math.cos(NEIGUNG), math.sin(NEIGUNG)

    def auf(dx, entlang, dicke):
        return (x + dx, y + entlang * hoch - dicke * tief, z + entlang * tief + dicke * hoch)

    blatt("Papier", auf(0, 0, 0.012), (0.31, 0.26, 0.024), papier, dreh)
    blatt("Kopf", auf(0, 0.085, 0.026), (0.25, 0.038, 0.002), druck, dreh)
    blatt("Bild", auf(-0.065, 0.005, 0.026), (0.12, 0.09, 0.002), druck, dreh)
    for i in range(5):
        blatt("Zeile", auf(0.065, 0.04 - i * 0.022, 0.026), (0.12, 0.008, 0.002), druck, dreh)
    for i in range(2):
        blatt("Zeile", auf(0, -0.07 - i * 0.025, 0.026), (0.25, 0.008, 0.002), druck, dreh)


def bauen():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(1)
    textur = os.path.join(os.path.dirname(os.path.abspath(ziel)), "..", "einrichtung", "vitrine_holz.jpg")
    holz = material("Holz", (1, 1, 1, 1), 0.35, textur=textur)
    papier = material("Papier", (0.72, 0.68, 0.56, 1), 0.85)
    druck = material("Druck", (0.03, 0.028, 0.025, 1), 0.8)
    for s in (-1, 1):
        x = s * (BREITE - 0.04) / 2
        quader("Pfosten_v", (x, -TIEFE / 2 + 0.03, 0.2), (0.04, 0.05, 0.4), holz)
        quader("Pfosten_h", (x, TIEFE / 2 - 0.03, HOEHE / 2), (0.04, 0.05, HOEHE), holz)
        quader("Fuss", (x, 0, 0.025), (0.06, TIEFE, 0.05), holz)
    for i in range(3):
        y, z = -0.13 + i * 0.13, 0.32 + i * 0.3
        blatt("Ablage", (0, y, z), (BREITE - 0.08, 0.3, 0.022), holz)
        blatt("Leiste", (0, y - 0.125, z - 0.075), (BREITE - 0.08, 0.02, 0.06), holz)
        for x in (-0.175, 0.175):
            zeitung(x, y, z + 0.012, papier, druck)
    quader("Kopfbrett", (0, TIEFE / 2 - 0.03, HOEHE - 0.05), (BREITE - 0.04, 0.035, 0.1), holz, fase=0.008)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.data.objects["Kopfbrett"]
    bpy.ops.object.join()
    bpy.data.objects["Kopfbrett"].name = "Zeitungsstaender"
    bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB", export_apply=True)
    print("GLB_OK", ziel)


bauen()
