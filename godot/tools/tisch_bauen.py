"""Baut die langen Tische als GLB (eigene Geometrie, Blender): Mahagoniplatte, Zarge und vier oder sechs Beine.

Die Länge passt zur Grundfläche im Gebäude (3 oder 2 Felder). Holz: vitrine_holz.jpg wie Vitrine und Theke.
Aufruf (aus dem Ordner godot/):
    blender -b --factory-startup --python tools/tisch_bauen.py -- tisch_lang assets/objekte/moebel/tisch_lang.glb
    blender -b --factory-startup --python tools/tisch_bauen.py -- tisch_breit assets/objekte/moebel/tisch_breit.glb
"""
import os
import sys
import bpy

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from holzbau import material, quader, ring  # noqa: E402

LAENGEN = {"tisch_lang": 2.9, "tisch_breit": 1.9}  # m, etwas kürzer als die Felder
TIEFE, HOEHE, PLATTE_H, BEIN = 0.8, 0.78, 0.045, 0.07


def bauen(art, ziel):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    laenge = LAENGEN[art]
    textur = os.path.join(os.path.dirname(os.path.abspath(ziel)), "..", "einrichtung", "vitrine_holz.jpg")
    holz = material("Holz", (1, 1, 1, 1), 0.32, textur=textur)
    quader("Platte", (0, 0, HOEHE - PLATTE_H / 2), (laenge, TIEFE, PLATTE_H), holz, fase=0.012)
    ring("Zarge", laenge - 0.14, TIEFE - 0.14, HOEHE - PLATTE_H - 0.045, 0.09, 0.025, holz)
    stellen = [-1, 0, 1] if laenge > 2.5 else [-1, 1]
    for s in stellen:
        for t in (-1, 1):
            mitte = (s * (laenge / 2 - 0.11), t * (TIEFE / 2 - 0.11), (HOEHE - PLATTE_H) / 2)
            quader("Bein", mitte, (BEIN, BEIN, HOEHE - PLATTE_H), holz, oben=0.65, fase=0.006)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.data.objects["Platte"]
    bpy.ops.object.join()
    bpy.data.objects["Platte"].name = "Tisch"
    bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB", export_apply=True)
    print("GLB_OK", ziel)


bauen(*sys.argv[sys.argv.index("--") + 1:])
