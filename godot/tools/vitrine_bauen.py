"""Baut die Glasvitrine (konische Füße, profilierter Holzsockel, Eckpfosten, Glas mit Metallkanten, Glasdeckel im Holzrahmen) als GLB.

Eigene Geometrie. Die Maße sind perspektivisch aus einer Vorlage in Schrägansicht berechnet (Länge = 1), Boden bei z=0.
Das Holz ist die Textur vitrine_holz.jpg neben dem Ziel. Der Deckel heißt "Glasdeckel" und verschwindet beim Öffnen.
Aufruf (aus dem Ordner godot/): blender -b --factory-startup --python tools/vitrine_bauen.py -- assets/objekte/einrichtung/vitrine_modell.glb
Lange Vitrine: dieselbe Zeile mit dem Ziel vitrine_lang_modell.glb und der Länge 4.75 dahinter.
"""
import os
import sys
import bmesh
import bpy

argumente = sys.argv[sys.argv.index("--") + 1:]
ziel = argumente[0]
LAENGE = float(argumente[1]) if len(argumente) > 1 else 1.0
FELDER = max(1, round(LAENGE))  # je Längeneinheit ein Glasfeld mit eigenen Pfosten und Füßen
MASSSTAB = 1.05                 # Längeneinheit der Vorlage in Metern

# Maße aus der Vorlage (Anteile der Länge eines Feldes)
TIEFE, HOEHE = 0.507, 0.732
FUSS_H, SOCKEL_OBEN = 0.106, 0.264
RAHMEN_H, RAHMEN_B = 0.042, 0.036
PFOSTEN = 0.030
SIMS_L, SIMS_T = LAENGE + 0.040, TIEFE + 0.016
KOERPER_L, KOERPER_T = LAENGE + 0.000, TIEFE - 0.017
GLAS, KANTE = 0.006, 0.009


def material(name, farbe, rauheit, metall=0.0, textur=None, leuchten=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = farbe
    b.inputs["Roughness"].default_value = rauheit
    b.inputs["Metallic"].default_value = metall
    b.inputs["Emission Color"].default_value = farbe
    b.inputs["Emission Strength"].default_value = leuchten
    if textur:
        bild = m.node_tree.nodes.new("ShaderNodeTexImage")
        bild.image = bpy.data.images.load(textur)
        m.node_tree.links.new(bild.outputs["Color"], b.inputs["Base Color"])
        if leuchten:
            m.node_tree.links.new(bild.outputs["Color"], b.inputs["Emission Color"])
    return m


def uv_entlang(netz, masse):
    """Faserrichtung: die Textur läuft mit ihrer Hochachse entlang der längsten Kante des Bauteils."""
    lang = max(range(3), key=lambda i: masse[i])
    uv = netz.uv_layers.new(name="UVMap")
    for flaeche in netz.polygons:
        n = max(range(3), key=lambda i: abs(flaeche.normal[i]))
        a, b = [i for i in range(3) if i != n]
        if a == lang:
            a, b = b, a
        for li in flaeche.loop_indices:
            p = netz.vertices[netz.loops[li].vertex_index].co
            uv.data[li].uv = (p[a] * 2.2 + 0.13 * n, p[b] * 0.9)


def quader(name, mitte, masse, m, oben=1.0, fase=0.0025):
    """Quader um mitte; oben < 1 verjüngt die Unterseite (Füße)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        f = oben if v.co.z < 0 else 1.0
        v.co = (v.co.x * masse[0] * f, v.co.y * masse[1] * f, v.co.z * masse[2])
    if fase:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=fase, segments=1, affect="EDGES", profile=0.5)
    netz = bpy.data.meshes.new(name)
    bm.to_mesh(netz)
    bm.free()
    uv_entlang(netz, masse)
    netz.materials.append(m)
    o = bpy.data.objects.new(name, netz)
    o.location = mitte
    bpy.context.collection.objects.link(o)
    return o


def ring(name, l, t, z, hoehe, breite, m):
    """Rechteckiger Rahmen aus vier Leisten, Außenmaß l × t."""
    return [quader(name, (0, s * (t - breite) / 2, z), (l, breite, hoehe), m) for s in (-1, 1)] + \
        [quader(name, (s * (l - breite) / 2, 0, z), (breite, t - 2 * breite, hoehe), m) for s in (-1, 1)]


def stellen(l, breite):
    """x-Lagen der Pfosten: an beiden Enden und zwischen den Glasfeldern."""
    return [-l / 2 + breite / 2 + i * (l - breite) / FELDER for i in range(FELDER + 1)]


def fuesse(holz):
    for x in stellen(KOERPER_L - 0.012, 0.064):
        for s in (-1, 1):
            y = s * (KOERPER_T / 2 - 0.038)
            quader("Fussklotz", (x, y, FUSS_H - 0.012), (0.066, 0.066, 0.024), holz)
            quader("Fuss", (x, y, (FUSS_H - 0.024) / 2), (0.060, 0.060, FUSS_H - 0.024), holz, oben=0.64)


def sockel(holz, dunkel):
    z0, z1 = FUSS_H, SOCKEL_OBEN - 0.034
    mitte, hoch = (z0 + z1) / 2, z1 - z0
    quader("Koerper", (0, 0, mitte), (KOERPER_L - 0.016, KOERPER_T - 0.016, hoch), dunkel)
    # vorstehende Rahmenleisten: so liegt das Feld dazwischen vertieft
    ring("Fries_oben", KOERPER_L - 0.003, KOERPER_T - 0.003, z1 - 0.016, 0.032, 0.014, holz)
    ring("Fries_unten", KOERPER_L - 0.003, KOERPER_T - 0.003, z0 + 0.019, 0.038, 0.014, holz)
    for x in stellen(KOERPER_L, 0.052):
        for s in (-1, 1):
            quader("Lisene", (x, s * (KOERPER_T / 2 - 0.007), mitte), (0.052, 0.014, hoch), holz)
    for s in (-1, 1):
        for t in (-1, 1):
            quader("Lisene_Seite", (s * (KOERPER_L / 2 - 0.0082), t * (KOERPER_T / 2 - 0.040), mitte), (0.014, 0.050, hoch), holz)
    ring("Perlleiste", KOERPER_L + 0.012, KOERPER_T + 0.012, z0 + 0.004, 0.012, 0.016, holz)
    # Gesims in zwei Stufen
    quader("Sims_unten", (0, 0, z1 + 0.008), (SIMS_L - 0.018, SIMS_T - 0.018, 0.016), holz, fase=0.005)
    quader("Sims_oben", (0, 0, z1 + 0.025), (SIMS_L, SIMS_T, 0.018), holz, fase=0.006)


def kasten(holz, boden, metall, glas):
    z0, z1 = SOCKEL_OBEN, HOEHE - RAHMEN_H
    mitte, hoch = (z0 + z1) / 2, z1 - z0
    innen_l, innen_t = LAENGE - 0.006, TIEFE - 0.020
    quader("Innenboden", (0, 0, z0 + 0.002), (innen_l - 0.03, innen_t - 0.03, 0.006), boden, fase=0)
    for x in stellen(innen_l, PFOSTEN):
        for s in (-1, 1):
            y = s * (innen_t - PFOSTEN) / 2
            quader("Pfosten", (x, y, mitte), (PFOSTEN, PFOSTEN, hoch), holz)
            quader("Kante_senkrecht", (x, y - s * (PFOSTEN + KANTE) / 2, mitte), (KANTE, KANTE, hoch), metall, fase=0)
    for s in (-1, 1):
        quader("Glas_Sued" if s < 0 else "Glas_Nord", (0, s * (innen_t / 2 - 0.012), mitte), (innen_l - 2 * PFOSTEN, GLAS, hoch), glas, fase=0)
        quader("Glas_West" if s < 0 else "Glas_Ost", (s * (innen_l / 2 - 0.012), 0, mitte), (GLAS, innen_t - 2 * PFOSTEN, hoch), glas, fase=0)
    ring("Kante_unten", innen_l - 0.028, innen_t - 0.028, z0 + 0.010, KANTE, KANTE, metall)
    ring("Rahmen", LAENGE + 0.012, TIEFE, HOEHE - RAHMEN_H / 2, RAHMEN_H, RAHMEN_B, holz)


def deckel(metall, glas):
    """Glas und seine Metallkante bilden ein Objekt, damit beim Öffnen beides verschwindet."""
    l, t = LAENGE + 0.012 - 2 * RAHMEN_B, TIEFE - 2 * RAHMEN_B
    z = HOEHE - 0.010
    teile = [quader("Glasdeckel", (0, 0, z), (l, t, GLAS), glas, fase=0)]
    teile += ring("Deckelkante", l, t, z + 0.004, 0.005, KANTE, metall)
    verbinden(teile, "Glasdeckel")


def verbinden(teile, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in teile:
        o.select_set(True)
    bpy.context.view_layer.objects.active = teile[0]
    bpy.ops.object.join()
    teile[0].name = name


def bauen():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    textur = os.path.join(os.path.dirname(os.path.abspath(ziel)), "vitrine_holz.jpg")
    holz = material("Holz", (1, 1, 1, 1), 0.32, textur=textur)
    dunkel = material("Holz_Feld", (0.11, 0.028, 0.016, 1), 0.35)
    boden = material("Innenboden", (1, 1, 1, 1), 0.45, textur=textur, leuchten=0.16)  # Licht in der Vitrine
    metall = material("Metallkante", (0.72, 0.78, 0.82, 1), 0.25, metall=0.25, leuchten=0.12)
    glas = material("Glas", (0.85, 0.93, 0.96, 1), 0.03)
    b = glas.node_tree.nodes["Principled BSDF"]
    b.inputs["Transmission Weight"].default_value = 1.0
    b.inputs["IOR"].default_value = 1.5
    fuesse(holz)
    sockel(holz, dunkel)
    kasten(holz, boden, metall, glas)
    deckel(metall, glas)
    verbinden([o for o in bpy.data.objects if not o.name.startswith("Glas")], "Holz")
    for o in bpy.data.objects:
        o.location *= MASSSTAB
        o.data.transform(__import__("mathutils").Matrix.Scale(MASSSTAB, 4))
    bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB")
    print("GLB_OK", ziel, [round(v, 3) for v in bpy.data.objects["Holz"].dimensions])


bauen()
