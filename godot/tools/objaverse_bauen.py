"""Baut Ledersessel, Kistenstapel und Lampentisch aus Modellen von Objaverse 1.0 (assets/objekte/moebel/*.glb).

Die Modelle stehen unter CC BY 4.0 (Nachweis: assets/objekte/einrichtung/LIZENZ.txt). Sie werden nach
assets/moebel/deko/_cache/ geladen und gegen die Prüfsumme verglichen. Aufruf aus godot/:
    blender -b --factory-startup --disable-autoexec --python tools/objaverse_bauen.py
"""
import hashlib
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from laden_bauen import CACHE, ZIEL, einlesen, grenzen, laden, leere_szene, matt, speichern, stellen  # noqa: E402

QUELLE = "https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/"
SESSEL = ("000-092/ae47fb3d061045569f1089aaabd840ca", "5fc1b630bf151d4903f4cccb807ec2c1b718be0a1ab56227e4bffeb0a75e29e8")
KISTE = ("000-087/d774928d546144019d0103f9c63f3d19", "c77b6f0d415fc8b92f4438d5192dc6f0efd9e14692a498b2214e4832a55e520e")
LAMPE = ("000-114/a5feb56f36514b8fa9766d75735ff785", "8d16c7147dac5c7dbc9ac3edd145fed4273b3bb5c92bfc216361b99b56a730be")
SCHIRMLICHT = (1.0, 0.62, 0.28, 1.0)


def holen(modell):
    pfad, summe = modell
    datei = os.path.join(CACHE, "objaverse", os.path.basename(pfad) + ".glb")
    if not os.path.exists(datei):
        os.makedirs(os.path.dirname(datei), exist_ok=True)
        with open(datei, "wb") as f:
            f.write(laden(QUELLE + pfad + ".glb"))
    with open(datei, "rb") as f:
        if hashlib.sha256(f.read()).hexdigest() != summe:
            raise SystemExit("Prüfsumme falsch: " + datei)
    return datei


def leuchten(stoff, staerke):
    bsdf = stoff.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Emission Color"].default_value = SCHIRMLICHT
    bsdf.inputs["Emission Strength"].default_value = staerke


def sessel():
    leere_szene()
    stellen(einlesen(holen(SESSEL)), 0, 0, 0, 1.05, 0.95)
    matt()
    speichern("ledersessel")


def kisten():
    """Zwei Kisten nebeneinander, die kleine leicht verdreht obenauf."""
    leere_szene()
    erste = einlesen(holen(KISTE))
    for x, y, z, hoehe, dreh in ((-0.2, 0.0, 0.0, 0.52, 0.0), (0.24, 0.08, 0.0, 0.4, 0.2), (-0.16, 0.02, 0.52, 0.34, -0.35)):
        o = erste.copy()
        bpy.context.collection.objects.link(o)
        o.rotation_mode = "XYZ"
        o.rotation_euler = (0, 0, dreh)
        stellen(o, x, y, z, hoehe)
    bpy.data.objects.remove(erste)
    speichern("kiste_stapel")


def lampentisch():
    leere_szene()
    tisch = einlesen(os.path.join(ZIEL, "rundtisch.glb"))
    stellen(tisch, 0, 0, 0, 0.6, 0.7)
    bpy.context.view_layer.update()
    lampe = einlesen(holen(LAMPE))
    stellen(lampe, 0, 0, tisch.location.z + grenzen(tisch)[1].z * tisch.scale.z, 0.6, 0.45)
    matt()
    for stoff in lampe.data.materials:
        leuchten(stoff, 0.25)
    bpy.context.view_layer.update()
    oben = max((lampe.matrix_world @ v.co).z for v in lampe.data.vertices)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.06, location=(0, 0, oben - 0.2))
    birne = bpy.data.materials.new("gluehbirne")
    birne.use_nodes = True
    leuchten(birne, 6.0)
    bpy.context.object.data.materials.append(birne)
    speichern("lampentisch")


sessel()
kisten()
lampentisch()
print("GEBAUT alles")
