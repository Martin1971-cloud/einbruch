"""Baut die Einrichtung für Läden: gefüllte Regale, Standuhr, Figuren auf Säulen, Tische mit Stücken, Teppiche (assets/objekte/moebel/*.glb).

Die Einzelstücke stammen von Poly Haven (CC0) und werden nach assets/moebel/deko/_cache/ geladen, die Säule kommt aus
Archimesh (tools/README.md). Aufruf aus godot/: BLENDER_USER_RESOURCES=<mit Archimesh> blender -b --python tools/laden_bauen.py
"""
import array
import json
import os
import random
import urllib.request

import addon_utils
import bpy
from mathutils import Vector

GODOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(GODOT, "assets", "moebel", "deko", "_cache")
ZIEL = os.path.join(GODOT, "assets", "objekte", "moebel")
REGAL_BOEDEN = (0.11, 0.39, 0.67, 0.96, 1.28, 1.66, 2.06)  # Oberkanten der Böden und des Deckels in regal.glb
WARMES_HOLZ = (0.72, 0.46, 0.28)  # Tönung des verwitterten Regalholzes
# Bestückung je Regal: verschiedene Warengruppen, damit nicht zwei Regale gleich aussehen
REGALE = {
    "regal_keramik": ("ceramic_vase_01", "antique_ceramic_vase_01", "tea_set_01", "jug_01", "ceramic_vase_02",
                      "wooden_bowl_01", "ceramic_vase_03", "ceramic_vase_04", "carved_wooden_plate"),
    "regal_messing": ("brass_vase_01", "brass_candleholders", "vintage_oil_lamp", "mantel_clock_01", "brass_vase_02",
                      "Lantern_01", "brass_vase_04", "alarm_clock_01", "seadogs_compass", "brass_pot_01"),
    "regal_buecher": ("book_encyclopedia_set_01", "vintage_binocular", "book_encyclopedia_set_01", "carved_wooden_elephant",
                      "vintage_microscope", "Camera_01", "wicker_basket_01", "horse_head"),
}
TEXTUR, TEXTUR_KLEIN = 512, 256  # Kleinteile im Regal brauchen weniger


def laden(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "einbruch-deko/1.0"}), timeout=300).read()


def gltf_holen(name):
    ordner = os.path.join(CACHE, name)
    datei = os.path.join(ordner, name + "_1k.gltf")
    if not os.path.exists(datei):
        eintrag = json.loads(laden("https://api.polyhaven.com/files/" + name))["gltf"]["1k"]["gltf"]
        for ziel, url in [(name + "_1k.gltf", eintrag["url"])] + [(k, v["url"]) for k, v in eintrag["include"].items()]:
            pfad = os.path.join(ordner, ziel)
            os.makedirs(os.path.dirname(pfad), exist_ok=True)
            with open(pfad, "wb") as f:
                f.write(laden(url))
    return datei


def leere_szene():
    bpy.ops.wm.read_homefile(use_empty=True)


def einlesen(datei):
    """Modell einlesen und zu einem Körper ohne Eltern zusammenfassen."""
    vorher = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=datei)
    neu = [o for o in bpy.data.objects if o not in vorher]
    netze = [o for o in neu if o.type == "MESH"]
    for o in netze:
        welt = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = welt
    return zusammen(netze, [o for o in neu if o.type != "MESH"])


def zusammen(netze, weg=()):
    for o in weg:
        bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in netze:
        o.select_set(True)
    bpy.context.view_layer.objects.active = netze[0]
    if len(netze) > 1:
        bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return netze[0]


def grenzen(o):
    ecken = [Vector(c) for c in o.bound_box]
    return Vector(map(min, zip(*ecken))), Vector(map(max, zip(*ecken)))


def stellen(o, x, y, z, hoehe, breite=9.0):
    """Auf die Höhe (höchstens die Breite) bringen und mit der Unterseite auf (x, y, z) stellen."""
    mi, ma = grenzen(o)
    s = min(hoehe / (ma.z - mi.z), breite / (ma.x - mi.x))
    o.scale = (s, s, s)
    o.location = (x - s * (mi.x + ma.x) / 2, y - s * (mi.y + ma.y) / 2, z - s * mi.z)


def speichern(name, groesse=TEXTUR):
    for bild in bpy.data.images:
        if bild.size[0] > groesse:
            bild.scale(groesse, int(groesse * bild.size[1] / bild.size[0]))
    bpy.ops.export_scene.gltf(filepath=os.path.join(ZIEL, name + ".glb"), export_format="GLB", export_yup=True,
                              export_image_format="JPEG", export_apply=True)


def toenen(farbe):
    """Alle bisher geladenen Farbtexturen einfärben."""
    for bild in bpy.data.images:
        if "_diff_" in bild.name:
            punkte = array.array("f", bild.pixels)
            for kanal, faktor in enumerate(farbe):
                punkte[kanal::4] = array.array("f", (p * faktor for p in punkte[kanal::4]))
            bild.pixels = punkte
            bild.pack()


def spiegelglas():
    """Das Spiegelglas ist in der Farbtextur fast weiß: ohne Spiegelung sähe es wie eine leere Fläche aus."""
    for bild in bpy.data.images:
        if "_diff_" in bild.name:
            punkte = array.array("f", bild.pixels)
            for i in range(0, len(punkte), 4):
                farbe = punkte[i:i + 3]
                if min(farbe) > 0.55 and max(farbe) - min(farbe) < 0.1:
                    punkte[i:i + 3] = array.array("f", (0.16, 0.2, 0.26))
            bild.pixels = punkte
            bild.pack()


def matt():
    """Messing ohne Spiegelung: im Spiel gibt es keine Umgebung, die sich spiegeln könnte, Metall wirkt sonst schwarz."""
    for stoff in bpy.data.materials:
        bsdf = stoff.node_tree.nodes.get("Principled BSDF")
        for verbindung in list(bsdf.inputs["Metallic"].links):
            stoff.node_tree.links.remove(verbindung)
        bsdf.inputs["Metallic"].default_value = 0.25


def regal(name, waren):
    leere_szene()
    einlesen(os.path.join(ZIEL, "regal.glb"))
    toenen(WARMES_HOLZ)
    zufall = random.Random(name)
    vorrat = {}
    nummer = 0
    for z in REGAL_BOEDEN:
        plaetze = zufall.choice(((-0.42, 0.0, 0.42), (-0.33, 0.3), (-0.46, -0.12, 0.2, 0.47)))
        for x in plaetze:
            ware = waren[nummer % len(waren)]
            nummer += 1
            if ware in vorrat:
                o = vorrat[ware].copy()
                bpy.context.collection.objects.link(o)
            else:
                o = vorrat[ware] = einlesen(gltf_holen(ware))
            o.rotation_mode = "XYZ"
            o.rotation_euler = (0, 0, 0)
            stellen(o, x + zufall.uniform(-0.04, 0.04), zufall.uniform(-0.2, -0.14), z, zufall.uniform(0.2, 0.27), 0.36)
    matt()
    speichern(name, TEXTUR_KLEIN)


def standuhr():
    leere_szene()
    stellen(einlesen(gltf_holen("vintage_grandfather_clock_01")), 0, 0, 0, 2.0)
    speichern("standuhr")


def auf_saeule(name, figur, hoehe, breite):
    leere_szene()
    addon_utils.enable("bl_ext.user_default.archimesh", default_set=True)
    vorher = set(bpy.data.objects)
    bpy.ops.mesh.archimesh_column()
    saeule = zusammen([o for o in bpy.data.objects if o not in vorher and o.type == "MESH"])
    stein = bpy.data.materials.new("sockelstein")
    stein.use_nodes = True
    stein.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.09, 0.05, 0.035, 1)
    stein.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.35
    saeule.data.materials.clear()
    saeule.data.materials.append(stein)
    for f in saeule.data.polygons:
        f.material_index = 0
    mi, ma = grenzen(saeule)
    dick = 0.42 / (ma.x - mi.x)
    saeule.scale = (dick, dick, 0.9 / (ma.z - mi.z))
    saeule.location = (-dick * (mi.x + ma.x) / 2, -dick * (mi.y + ma.y) / 2, -mi.z * saeule.scale.z)
    stellen(einlesen(gltf_holen(figur)), 0, 0, 0.9, hoehe, breite)
    matt()
    speichern(name)


def tisch_mit(name, stueck, hoehe, breite):
    leere_szene()
    tisch = einlesen(os.path.join(ZIEL, "tisch.glb"))
    mi, ma = grenzen(tisch)
    stellen(einlesen(gltf_holen(stueck)), (mi.x + ma.x) / 2, (mi.y + ma.y) / 2, ma.z, hoehe, breite)
    matt()
    speichern(name)


def gruppe(name, stuecke, nacharbeit=None):
    """Mehrere Stücke nebeneinander oder übereinander: (Modell, x, y, z, Höhe, Breite, Drehung um die Hochachse)."""
    leere_szene()
    for stueck, x, y, z, hoehe, breite, dreh in stuecke:
        o = einlesen(gltf_holen(stueck))
        o.rotation_mode = "XYZ"
        o.rotation_euler = (0, 0, dreh)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        stellen(o, x, y, z, hoehe, breite)
    if nacharbeit:
        nacharbeit()
    matt()
    speichern(name)


def muster_medaillon(x, y, b, h, zufall):
    """Dunkelrotes Feld, Bordüren in Gold und Blau, Rauten in der Mitte."""
    rot, gold, blau, dunkel = (0.33, 0.05, 0.05), (0.62, 0.45, 0.17), (0.07, 0.1, 0.2), (0.18, 0.02, 0.03)
    rand = min(x, y, b - 1 - x, h - 1 - y)
    if rand < 44:
        if 14 <= rand < 40 and ((x // 13) + (y // 13)) % 2 == 0 and abs(x % 13 - 6) + abs(y % 13 - 6) < 6:
            return gold
        return dunkel if rand < 8 else gold if rand < 14 or rand >= 40 else blau
    raute = abs((x - b / 2) / 150.0) + abs((y - h / 2) / 100.0)
    if raute < 0.35 or 0.55 < raute < 0.62 or 0.92 < raute < 1.0:
        return gold
    if raute < 0.55:
        return blau
    return dunkel if (x % 34 - 17) ** 2 + (y % 34 - 17) ** 2 < 12 else rot


def muster_streifen(x, y, b, h, zufall):
    """Blaugrüner Läufer mit hellen Querstreifen und Zickzack."""
    grund, hell_, gruen, dunkel = (0.06, 0.13, 0.17), (0.55, 0.5, 0.36), (0.1, 0.24, 0.18), (0.03, 0.05, 0.08)
    if min(x, y, b - 1 - x, h - 1 - y) < 16:
        return dunkel
    if x % 96 < 6:
        return hell_
    if 38 < x % 96 < 58:
        return hell_ if abs((y % 24) - 12) == abs(x % 96 - 48) or abs((y % 24) - 12) == abs(x % 96 - 48) + 1 else gruen
    return grund


def teppich(name, muster, breite, tiefe):
    leere_szene()
    b, h = 512, int(512 * tiefe / breite)
    zufall, punkte = random.Random(name), array.array("f")
    for y in range(h):
        for x in range(b):
            korn = zufall.uniform(0.85, 1.1)
            punkte.extend([k * korn for k in muster(x, y, b, h, zufall)] + [1.0])
    bild = bpy.data.images.new(name, b, h)
    bild.pixels = punkte
    bild.pack()
    bpy.ops.mesh.primitive_cube_add(size=1)  # etwas Dicke, sonst flimmert er im Boden
    o = bpy.context.object
    for ecke in o.data.loops:  # Muster von oben auf den ganzen Teppich legen
        co = o.data.vertices[ecke.vertex_index].co
        o.data.uv_layers.active.data[ecke.index].uv = (co.x + 0.5, co.y + 0.5)
    o.scale = (breite, tiefe, 0.025)
    bpy.ops.object.transform_apply(location=True, scale=True)
    stoff = bpy.data.materials.new(name)
    stoff.use_nodes = True
    tex = stoff.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bild
    stoff.node_tree.links.new(tex.outputs["Color"], stoff.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    stoff.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
    o.data.materials.append(stoff)
    speichern(name)


def main():
    for name, waren in REGALE.items():
        regal(name, waren)
    standuhr()
    auf_saeule("buestensockel", "marble_bust_01", 0.55, 9.0)
    auf_saeule("pferdesockel", "horse_statue_01", 0.5, 0.75)
    tisch_mit("schachtisch", "chess_set", 0.16, 0.6)
    tisch_mit("schiffstisch", "dutch_ship_medium", 0.75, 0.95)
    gruppe("koffer", (("vintage_suitcase", 0, 0, 0, 0.34, 0.9, 0.0), ("vintage_suitcase", 0.06, 0, 0.34, 0.27, 0.72, 0.25),
                      ("Ukulele_01", 0.5, -0.05, 0, 0.7, 0.4, -0.3)))
    gruppe("spiegel", (("ornate_mirror_01", 0, 0, 0, 1.7, 1.0, 0.0),), spiegelglas)
    gruppe("fass", (("wine_barrel_01", -0.15, 0, 0, 0.9, 0.7, 0.0), ("wicker_basket_02", 0.4, -0.1, 0, 0.45, 0.45, 0.4)))
    teppich("teppich", muster_medaillon, 3.0, 2.25)
    teppich("teppich_laeufer", muster_streifen, 3.2, 1.5)
    print("GEBAUT alles")


if __name__ == "__main__":
    main()
