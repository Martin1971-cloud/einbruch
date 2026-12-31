"""Gehzyklus prüfen und rendern.
Aufruf: blender -b $FIGUR_ARBEIT/figur.blend --python-exit-code 1 --python lauf.py -- pruefen|bilder|spiel"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Matrix, Vector

from pfade import LAUF, AUSSCHNITT_MITTE, AUSSCHNITT_HOEHE
from posen import *

MODUS = sys.argv[-1]


def sohlenpunkte():
    dg = bpy.context.evaluated_depsgraph_get()
    me = schuh.evaluated_get(dg).to_mesh()
    return np.array([schuh.matrix_world @ v.co for v in me.vertices])


def pruefe_boden():
    """Rutschen: der tiefste Punkt je Fuß muss sich genau mit dem Boden bewegen. Außerdem Eindringen und Schweben."""
    proben = 48
    folge = []
    for i in range(proben):
        haltung(i / proben)
        folge.append(sohlenpunkte())
    basis = schuh.data.vertices
    for s, vorz, versatz in (("links", 1, 0.0), ("rechts", -1, 0.5)):
        idx = np.array([v.index for v in basis if v.co.x * vorz > 0])
        rutsch, tief, schweb = [], [], []
        for i in range(proben):
            phase = (i / proben + versatz) % 1.0
            jetzt, nach = folge[i][idx], folge[(i + 1) % proben][idx]
            z = jetzt[:, 2] - boden
            tief.append(z.min())
            if phase + 1 / proben < STAND:
                schweb.append(z.min())
                auf = np.where(z < z.min() + 0.004)[0]
                weg = nach[auf, 1] - jetzt[auf, 1]
                k = auf[np.argmin(np.abs(weg - ZYKLUS / proben))]
                rutsch.append(abs(nach[k, 1] - jetzt[k, 1] - ZYKLUS / proben))
        print("BODEN %s: Rutschen im Mittel %.1f mm, höchstens %.1f mm je Bild (Schritt %.0f mm) | tiefster Punkt %+.0f mm | im Stand höchstens %+.0f mm über Boden"
              % (s, 1000 * np.mean(rutsch), 1000 * max(rutsch), 1000 * ZYKLUS / proben, 1000 * min(tief), 1000 * max(schweb)))


cam = bpy.data.objects["c"]
sc.camera = cam
sonne = bpy.data.objects["s"]
BILDER = 24       # Vorschaubilder je Zyklus
GEH_BILDER = 24   # Gehbilder je Zyklus im Spiel
RICHTUNGEN = (("rechts", -90), ("rechts_vorn", -45), ("vorn", 0), ("links_vorn", 45), ("links", 90),
              ("links_hinten", 135), ("hinten", 180), ("rechts_hinten", -135))


def blick(gier, neigung, mitte_z, groesse):
    cam.data.ortho_scale = groesse
    r = Matrix.Rotation(math.radians(gier), 3, "Z") @ Matrix.Rotation(math.radians(90 - neigung), 3, "X")
    cam.rotation_euler = r.to_euler()
    cam.location = Vector((0, 0, mitte_z)) + r @ Vector((0, 0, 5))


def pruefe_stoff():
    """Sichtbare Körperpixel durch die Kleidung, 8 Bilder des Zyklus aus 8 Richtungen."""
    pk = bpy.data.objects.get("pruefkoerper")
    if pk is None:
        print("STOFF entfällt: fertiges Kleidungsstück, darunter liegt kein Körper")
        return
    pk.hide_render = False
    schwarz = bpy.data.materials["frei"]
    merk = {o: [s.material for s in o.material_slots] for o in sc.objects if o.type == "MESH" and o != pk}
    for o in merk:
        for s in o.material_slots:
            s.link = "OBJECT"; s.material = schwarz
    sc.cycles.samples = 1; sc.cycles.filter_width = 0.01; sc.cycles.use_denoising = False
    sc.render.resolution_x = 700; sc.render.resolution_y = 900; sc.render.film_transparent = True
    sc.view_settings.view_transform = "Raw"
    for i in range(8):
        haltung(i / 8)
        summe, wo = 0, []
        for gier in range(0, 360, 45):
            blick(gier, 0, 0.83, 2.0)
            sc.render.filepath = LAUF + "maske.png"; bpy.ops.render.render(write_still=True)
            b = bpy.data.images.load(sc.render.filepath, check_existing=False)
            a = np.array(b.pixels[:]).reshape(900, 700, 4); bpy.data.images.remove(b)
            m = (a[:, :, 0] > 0.5) & (a[:, :, 2] > 0.5) & (a[:, :, 1] < 0.3) & (a[:, :, 3] > 0.5)
            summe += int(m.sum())
            if m.sum() > 20:
                yy, xx = np.nonzero(m)
                wo.append("%d°: %d px bei Höhe %.2f m" % (gier, m.sum(), 0.83 + (np.median(yy) - 450) * 2.0 / 900))
        print("STOFF Bild %d: sichtbare Körperpixel %d %s" % (i, summe, "; ".join(wo)))


def bilder():
    sc.cycles.samples = 16; sc.cycles.use_denoising = True; sc.cycles.filter_width = 1.5
    sc.render.resolution_x = 420; sc.render.resolution_y = 640; sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    for i in range(BILDER):
        haltung(i / BILDER)
        for name, gier in (("seite", -90), ("schraeg", -35), ("vorn", 0)):
            blick(gier, 0, AUSSCHNITT_MITTE, AUSSCHNITT_HOEHE)
            sonne.rotation_euler = (math.radians(50), 0, math.radians(gier + 25))
            sc.render.filepath = LAUF + "%s_%02d.png" % (name, i)
            bpy.ops.render.render(write_still=True)


def spielbilder():
    """Alle Bilder für das Spiel in dreifacher Auflösung (sprites.py rechnet sie herunter)."""
    sc.cycles.samples = 12; sc.cycles.use_denoising = True; sc.cycles.filter_width = 1.5
    sc.render.use_persistent_data = True  # Szene zwischen den Bildern im Speicher halten
    sc.render.resolution_x = 384; sc.render.resolution_y = 576; sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    haare = bpy.data.objects["frisur"]
    groesse = max((haare.matrix_world @ v.co).z for v in haare.data.vertices) * 96 / 88  # Figur füllt 88 von 96 Zeilen
    stellungen = [("stehen", haltung_stehen), ("arbeiten", haltung_arbeit)]
    stellungen += [("gehen_%d" % (i + 1), lambda i=i: haltung(i / GEH_BILDER)) for i in range(GEH_BILDER)]
    for pose, stelle_ein in stellungen:
        stelle_ein()
        for name, gier in RICHTUNGEN:
            blick(gier, 0, groesse / 2 - groesse / 96, groesse)
            sonne.rotation_euler = (math.radians(50), 0, math.radians(gier + 25))
            sc.render.filepath = LAUF + "spiel/%s_%s.png" % (name, pose)
            bpy.ops.render.render(write_still=True)


if MODUS == "pruefen":
    pruefe_boden()
    pruefe_stoff()
elif MODUS == "spiel":
    spielbilder()
else:
    bilder()
