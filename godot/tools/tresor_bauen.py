"""Baut den Tresor und den Wertschrank als GLB (eigene Geometrie, Blender).

Beide tragen die Tür zweimal als eigenes Teil: "Zu" (geschlossen) und "Offen" (aufgeschwenkt). Das Spiel zeigt
je nach Zustand eines davon. Die Vorderseite liegt nach Blender -Y (im Spiel Süden).
Aufruf (aus dem Ordner godot/):
    blender -b --factory-startup --python tools/tresor_bauen.py -- tresor assets/objekte/moebel/tresor.glb
    blender -b --factory-startup --python tools/tresor_bauen.py -- wertschrank assets/objekte/moebel/wertschrank.glb
"""
import math
import os
import sys
import bpy
import numpy

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from holzbau import material, quader  # noqa: E402

# Breite, Tiefe, Höhe in m
MASSE = {"tresor": (0.78, 0.66, 1.1), "wertschrank": (0.8, 0.62, 1.7)}
WAND, FUSS = 0.07, 0.09


def gebuerstet(farbe):
    """Stahl mit feinen waagerechten Schleifspuren (selbst erzeugte Textur, fester Zufall)."""
    zufall = numpy.random.default_rng(7)
    zeilen = zufall.normal(0.0, 0.09, (256, 1))
    feld = 1.0 + zeilen + zufall.normal(0.0, 0.025, (256, 256))
    rgba = numpy.ones((256, 256, 4), dtype=numpy.float32)
    rgba[..., :3] = numpy.clip(feld[..., None] * numpy.array(farbe), 0.0, 1.0)
    bild = bpy.data.images.new("stahl", 256, 256)
    bild.pixels.foreach_set(rgba.ravel())
    bild.pack()
    m = material("Stahl", (1, 1, 1, 1), 0.38, 0.45)
    knoten = m.node_tree.nodes.new("ShaderNodeTexImage")
    knoten.image = bild
    m.node_tree.links.new(knoten.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    return m


def reif(name, mitte, radius, staerke, m):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=staerke, major_segments=32, minor_segments=8,
                                     location=mitte, rotation=(math.pi / 2, 0, 0))
    o = bpy.context.object
    o.name = name
    o.data.materials.append(m)
    return o


def zylinder(name, mitte, radius, dicke, m, kippen=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=radius, depth=dicke, location=mitte,
                                        rotation=(math.pi / 2 if kippen else 0, 0, 0))
    o = bpy.context.object
    o.name = name
    o.data.materials.append(m)
    return o


def verbinden(teile, name, ursprung=(0, 0, 0)):
    bpy.ops.object.select_all(action="DESELECT")
    for t in teile:
        t.select_set(True)
    bpy.context.view_layer.objects.active = teile[0]
    bpy.ops.object.join()
    teile[0].name = name
    bpy.context.scene.cursor.location = ursprung
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return teile[0]


def korpus(b, t, h, stahl, innen, gold):
    z = FUSS + h / 2
    teile = [quader("Rueck", (0, t / 2 - WAND / 2, z), (b, WAND, h), stahl, fase=0.012)]
    for s in (-1, 1):
        teile.append(quader("Seite", (s * (b - WAND) / 2, 0, z), (WAND, t, h), stahl, fase=0.012))
        teile.append(quader("Deckel", (0, 0, z + s * (h - WAND) / 2), (b, t, WAND), stahl, fase=0.012))
        for u in (-1, 1):
            teile.append(quader("Fuss", (s * (b / 2 - 0.09), u * (t / 2 - 0.09), FUSS / 2), (0.11, 0.11, FUSS), stahl, oben=0.75, fase=0.01))
    teile.append(quader("Innen", (0, t / 2 - WAND - 0.006, z), (b - 2 * WAND, 0.012, h - 2 * WAND), innen, fase=0))
    for i in range(1, 3):
        hoehe = FUSS + i * h / 3
        teile.append(quader("Fach", (0, 0.02, hoehe), (b - 2 * WAND, t - 2 * WAND, 0.025), innen, fase=0))
        teile.append(quader("Barren", (-0.12 + 0.08 * i, -0.06, hoehe + 0.042), (0.2, 0.1, 0.055), gold, oben=1.2, fase=0.006))
    verbinden(teile, "Korpus")


def tuer(name, b, t, h, stahl, messing):
    """Türblatt mit Zahlenschloss, Drehkreuz und Bändern; Ursprung an der linken Vorderkante (Drehachse)."""
    z, vorn = FUSS + h / 2, -t / 2 - 0.03
    breite, hoch = b - 2 * WAND + 0.045, h - 2 * WAND + 0.045  # überdeckt die Öffnung, kein Spalt
    teile = [quader("Blatt", (0, vorn, z), (breite, 0.06, hoch), stahl, fase=0.014),
             quader("Spiegel", (0, vorn - 0.034, z), (breite - 0.1, 0.012, hoch - 0.1), stahl, fase=0.005)]
    y = vorn - 0.052
    teile.append(zylinder("Schloss", (0, y, z + hoch * 0.27), 0.065, 0.035, messing))
    teile.append(zylinder("Knopf", (0, y - 0.03, z + hoch * 0.27), 0.03, 0.03, stahl))
    rad_z, rad = z - hoch * 0.1, breite * 0.29
    teile.append(reif("Handrad", (0, y - 0.035, rad_z), rad, 0.024, messing))
    teile.append(zylinder("Nabe", (0, y - 0.015, rad_z), 0.05, 0.08, messing))
    for i in range(3):
        speiche = quader("Speiche", (0, y - 0.035, rad_z), (2 * rad, 0.022, 0.026), messing, fase=0.008)
        speiche.rotation_euler.y = math.pi / 2 + i * math.pi / 3
        teile.append(speiche)
    for s in (-1, 1):
        for u in (-1, 0, 1):
            teile.append(zylinder("Niete", (s * (breite / 2 - 0.028), vorn - 0.045, z + u * (hoch / 2 - 0.035)), 0.016, 0.024, messing))
    for s in (-1, 1):
        teile.append(quader("Band", (-breite / 2 + 0.01, vorn - 0.035, z + s * hoch * 0.32), (0.05, 0.035, 0.12), messing, fase=0.008))
    return verbinden(teile, name, (-breite / 2, vorn, z))


def bauen(art, ziel):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    b, t, h = MASSE[art]
    stahl = gebuerstet((0.45, 0.5, 0.56))
    innen = material("Innen", (0.12, 0.028, 0.022, 1), 0.7)
    messing = material("Messing", (0.9, 0.66, 0.2, 1), 0.3, 0.45)
    gold = material("Gold", (0.85, 0.6, 0.12, 1), 0.3, 0.9)
    korpus(b, t, h, stahl, innen, gold)
    tuer("Zu", b, t, h, stahl, messing)
    tuer("Offen", b, t, h, stahl, messing).rotation_euler.z = math.radians(-105)
    bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB", export_apply=True)
    print("GLB_OK", ziel)


bauen(*sys.argv[sys.argv.index("--") + 1:])
