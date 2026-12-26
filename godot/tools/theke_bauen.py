"""Baut die Ladentheke im Stil der Vitrine (Mahagoni, profilierter Sockel, vertiefte Felder, überstehende Platte) als GLB.

Eigene Geometrie. Das Holz ist vitrine_holz.jpg aus dem Ordner der Vitrine.
Aufruf (aus dem Ordner godot/): blender -b --factory-startup --python tools/theke_bauen.py -- assets/objekte/moebel/theke.glb
"""
import os
import sys
import bpy

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from holzbau import material, quader, ring  # noqa: E402

ziel = sys.argv[sys.argv.index("--") + 1]
LAENGE, TIEFE, HOEHE = 2.0, 0.62, 1.15  # zwei Felder lang, Höhe wie OBJEKT_HOEHE.H
FELDER = 4
SOCKEL_H, PLATTE_H = 0.10, 0.05
KOERPER_L, KOERPER_T = LAENGE - 0.08, TIEFE - 0.08


def koerper(holz, dunkel):
    z0, z1 = SOCKEL_H, HOEHE - PLATTE_H
    mitte, hoch = (z0 + z1) / 2, z1 - z0
    quader("Koerper", (0, 0, mitte), (KOERPER_L - 0.04, KOERPER_T - 0.04, hoch), dunkel)
    # vorstehende Leisten: so liegen die Felder dazwischen vertieft
    ring("Fries_oben", KOERPER_L, KOERPER_T, z1 - 0.05, 0.10, 0.03, holz)
    ring("Fries_unten", KOERPER_L, KOERPER_T, z0 + 0.06, 0.12, 0.03, holz)
    for i in range(FELDER + 1):
        x = -KOERPER_L / 2 + 0.045 + i * (KOERPER_L - 0.09) / FELDER
        for s in (-1, 1):
            quader("Lisene", (x, s * (KOERPER_T / 2 - 0.015), mitte), (0.09, 0.03, hoch), holz)
    for s in (-1, 1):
        for t in (-1, 1):
            quader("Lisene_Seite", (s * (KOERPER_L / 2 - 0.016), t * (KOERPER_T / 2 - 0.07), mitte), (0.03, 0.08, hoch), holz)


def bauen():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    textur = os.path.join(os.path.dirname(os.path.abspath(ziel)), "..", "einrichtung", "vitrine_holz.jpg")
    holz = material("Holz", (1, 1, 1, 1), 0.32, textur=textur)
    dunkel = material("Holz_Feld", (0.11, 0.028, 0.016, 1), 0.35)
    quader("Sockel", (0, 0, SOCKEL_H / 2), (LAENGE - 0.05, TIEFE - 0.05, SOCKEL_H), holz, fase=0.008)
    koerper(holz, dunkel)
    quader("Platte_Sims", (0, 0, HOEHE - PLATTE_H - 0.01), (LAENGE - 0.04, TIEFE - 0.04, 0.02), holz, fase=0.006)
    quader("Platte", (0, 0, HOEHE - PLATTE_H / 2), (LAENGE, TIEFE, PLATTE_H), holz, fase=0.012)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.data.objects["Platte"]
    bpy.ops.object.join()
    bpy.data.objects["Platte"].name = "Theke"
    bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB")
    print("GLB_OK", ziel)


bauen()
