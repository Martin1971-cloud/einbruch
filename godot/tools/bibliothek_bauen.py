"""Baut die Deko-Bibliothek des Editors aus tools/bibliothek.tsv (assets/objekte/bibliothek/*.glb).

Quellen je Teil: Poly Haven (CC0), Objaverse ("ox/", CC BY 4.0 oder CC0), gemeinfreie Gemälde von Wikimedia Commons
("gemaelde/") und eigene Teppichmuster. Jedes Modell wird in daten/moebel.json und daten/katalog.json eingetragen.
Aufruf aus godot/:  blender -b --factory-startup --disable-autoexec --python tools/bibliothek_bauen.py [-- art ...]
"""
import array
import hashlib
import json
import math
import os
import random
import re
import sys
import time
import urllib.error
import urllib.parse

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from laden_bauen import (CACHE, GODOT, REGAL_BOEDEN, WARMES_HOLZ, einlesen, gltf_holen, grenzen, laden,  # noqa: E402
                         leere_szene, stellen, toenen, zusammen)

ZIEL = os.path.join(GODOT, "assets", "objekte", "bibliothek")
LISTE = os.path.join(GODOT, "tools", "bibliothek.tsv")
SUMMEN = os.path.join(GODOT, "tools", "bibliothek_pruefsummen.json")
OBJAVERSE = "https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/"
COMMONS = "https://upload.wikimedia.org/wikipedia/commons/thumb/"
TEXTUR = 256
MAX_DREIECKE, MAX_DREIECKE_PFLANZE = 8000, 24000
LICHTFARBE = (1.0, 0.62, 0.28, 1.0)
FARBEN = {"rot": ((0.33, 0.05, 0.05), (0.18, 0.02, 0.03)), "blau": ((0.06, 0.1, 0.24), (0.03, 0.04, 0.1)),
          "gruen": ((0.07, 0.2, 0.11), (0.03, 0.09, 0.05)), "ocker": ((0.46, 0.28, 0.07), (0.2, 0.11, 0.03)),
          "braun": ((0.22, 0.11, 0.05), (0.09, 0.04, 0.02))}
GOLD = (0.62, 0.48, 0.22)
summen = {}


def holen(url, datei):
    """Einmal laden, danach aus dem Zwischenspeicher; die Prüfsumme muss zur ersten Ladung passen."""
    ziel = os.path.join(CACHE, datei)
    if not os.path.exists(ziel):
        for versuch in range(6):
            try:
                inhalt = laden(url)
                break
            except urllib.error.HTTPError as fehler:
                if fehler.code != 429 or versuch == 5:
                    raise
                time.sleep(20 * (versuch + 1))
        os.makedirs(os.path.dirname(ziel), exist_ok=True)
        with open(ziel, "wb") as f:
            f.write(inhalt)
    with open(ziel, "rb") as f:
        summe = hashlib.sha256(f.read()).hexdigest()
    if summen.setdefault(datei, summe) != summe:
        raise SystemExit("Prüfsumme falsch: " + ziel)
    return ziel


def teil(name, nur_groesstes):
    if name.startswith("ox/"):
        pfad = name[3:]
        datei = holen(OBJAVERSE + pfad + ".glb", os.path.join("objaverse", os.path.basename(pfad) + ".glb"))
    else:
        datei = gltf_holen(name)
    if not nur_groesstes:
        return einlesen(datei)
    # Pflanzensätze enthalten mehrere Stücke nebeneinander: nur das größte behalten
    vorher = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=datei)
    neu = [o for o in bpy.data.objects if o not in vorher]
    netze = [o for o in neu if o.type == "MESH"]
    bpy.context.view_layer.update()
    bestes = max(netze, key=lambda o: o.dimensions.x * o.dimensions.y * o.dimensions.z)
    welt = bestes.matrix_world.copy()
    bestes.parent = None
    bestes.matrix_world = welt
    return zusammen([bestes], [o for o in neu if o is not bestes])


def gedreht(o, grad):
    o.rotation_mode = "XYZ"
    o.rotation_euler = (0, 0, math.radians(grad))
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)


def stapeln(teile, pflanze):
    """Teile übereinander: das nächste steht mittig auf dem vorigen, Pflanzen sinken etwas in ihren Topf."""
    x, y, z = 0.0, 0.0, 0.0
    objekte = []
    for nummer, angabe in enumerate(teile):
        felder = angabe.rsplit(":", 2) if angabe.count(":") == 2 else angabe.rsplit(":", 1)
        o = teil(felder[0], pflanze and nummer > 0)
        if len(felder) == 3:
            gedreht(o, float(felder[2]))
        stellen(o, x, y, z, float(felder[1]), 2.4)
        bpy.context.view_layer.update()
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        mi, ma = grenzen(o)
        x, y = (mi.x + ma.x) / 2, (mi.y + ma.y) / 2
        z = ma.z - ((ma.z - mi.z) * 0.08 if pflanze else 0.0)
        objekte.append(o)
    return objekte


def gluehen(oberstes):
    """Eine kleine Glühkugel im oberen Teil der Lampe."""
    mi, ma = grenzen(oberstes)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.035, segments=12, ring_count=8,
                                         location=((mi.x + ma.x) / 2, (mi.y + ma.y) / 2, mi.z + (ma.z - mi.z) * 0.8))
    stoff = bpy.data.materials.new("gluehlicht")
    stoff.use_nodes = True
    bsdf = stoff.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Emission Color"].default_value = LICHTFARBE
    bsdf.inputs["Emission Strength"].default_value = 6.0
    bpy.context.object.data.materials.append(stoff)


def muster_farbe(muster, f, x, y, b, h):
    grund, dunkel = FARBEN[f]
    rand = min(x, y, b - 1 - x, h - 1 - y)
    if muster == "medaillon":
        raute = abs((x - b / 2) / 150.0) + abs((y - h / 2) / 100.0)
        if rand < 40:
            return GOLD if 10 <= rand < 16 or 32 <= rand < 36 else dunkel
        return GOLD if raute < 0.35 or 0.55 < raute < 0.62 or 0.92 < raute < 1.0 else dunkel if raute < 0.55 else grund
    if muster == "streifen":
        if rand < 14:
            return dunkel
        return GOLD if x % 96 < 6 else dunkel if 38 < x % 96 < 58 else grund
    if muster == "karo":
        if rand < 18:
            return dunkel
        return GOLD if x % 64 < 4 or y % 64 < 4 else dunkel if (x // 64 + y // 64) % 2 else grund
    if 24 <= rand < 34 or 56 <= rand < 62:
        return GOLD
    return dunkel if rand < 56 else grund


def flaeche(name, bild, breite, tiefe, dicke):
    """Flacher Quader mit dem Bild auf der Oberseite."""
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    for ecke in o.data.loops:
        co = o.data.vertices[ecke.vertex_index].co
        o.data.uv_layers.active.data[ecke.index].uv = (co.x + 0.5, co.y + 0.5)
    o.scale = (breite, tiefe, dicke)
    bpy.ops.object.transform_apply(location=True, scale=True)
    stoff = bpy.data.materials.new(name)
    stoff.use_nodes = True
    tex = stoff.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bild
    stoff.node_tree.links.new(tex.outputs["Color"], stoff.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    stoff.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
    o.data.materials.append(stoff)
    return o


def teppich(name, angabe):
    muster, f = angabe.split(":")
    breite, tiefe = (3.2, 1.5) if muster == "streifen" else (3.0, 2.25)
    b, h = 512, int(512 * tiefe / breite)
    zufall, punkte = random.Random(name), array.array("f")
    for y in range(h):
        for x in range(b):
            korn = zufall.uniform(0.85, 1.1)
            punkte.extend([k * korn for k in muster_farbe(muster, f, x, y, b, h)] + [1.0])
    bild = bpy.data.images.new(name, b, h)
    bild.pixels = punkte
    bild.pack()
    flaeche(name, bild, breite, tiefe, 0.025)


def gemaelde(name, datei):
    """Gemeinfreies Bild in einem Goldrahmen, aufrecht mit der Vorderseite nach -y."""
    ordner = hashlib.md5(datei.encode()).hexdigest()
    kodiert = urllib.parse.quote(datei)
    url = f"{COMMONS}{ordner[0]}/{ordner[:2]}/{kodiert}/500px-{kodiert}"
    pfad = holen(url, os.path.join("gemaelde", name + ".jpg"))
    bild = bpy.data.images.load(pfad)
    verhaeltnis = bild.size[0] / bild.size[1]
    hoch = 0.7 if verhaeltnis > 1 else 0.85
    breit = hoch * verhaeltnis
    o = flaeche(name, bild, breit, hoch, 0.02)
    gold = bpy.data.materials.new("goldrahmen")
    gold.use_nodes = True
    gold.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*GOLD, 1)
    gold.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.4
    rand = 0.06
    for x, y, b, h in ((0, (hoch + rand) / 2, breit + 2 * rand, rand), (0, -(hoch + rand) / 2, breit + 2 * rand, rand),
                       (-(breit + rand) / 2, 0, rand, hoch), ((breit + rand) / 2, 0, rand, hoch)):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, 0))
        bpy.context.object.scale = (b, h, 0.05)
        bpy.context.object.data.materials.append(gold)
    netze = [x for x in bpy.data.objects if x.type == "MESH"]
    o = zusammen(netze)
    o.rotation_euler = (math.radians(90), 0, 0)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def farbstoff(name, farbe, deckung=1.0):
    stoff = bpy.data.materials.get(name)
    if stoff:
        return stoff
    stoff = bpy.data.materials.new(name)
    stoff.use_nodes = True
    bsdf = stoff.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*farbe, 1)
    bsdf.inputs["Roughness"].default_value = 0.5
    if deckung < 1.0:
        bsdf.inputs["Alpha"].default_value = deckung
        stoff.surface_render_method = "BLENDED"
    return stoff


def quader(x, y, z, b, t, h, stoff):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + h / 2))
    bpy.context.object.scale = (b, t, h)
    bpy.ops.object.transform_apply(location=False, scale=True)
    bpy.context.object.data.materials.append(stoff)


def warenregal(name):
    """Das Ladenregal, Boden für Boden in Blöcken bestückt, ohne Markennamen: nur Zigarettenschachteln (Tabakregal)
    oder gemischte Ware aus Flaschen, Dosen, Gläsern und Schachteln."""
    einlesen(os.path.join(GODOT, "assets", "objekte", "moebel", "regal.glb"))
    toenen(WARMES_HOLZ)
    zufall = random.Random(name)
    tabak = "tabak" in name
    for z in REGAL_BOEDEN[1:5]:
        x = -0.46
        while x < 0.4:
            sorte = zufall.choice(sorted(FARBEN))
            stoff = farbstoff("packung_" + sorte, tuple(min(1.0, k * 1.8) for k in FARBEN[sorte][0]))
            form = "schachtel" if tabak else zufall.choice(("flasche", "dose", "karton"))
            for _ in range(zufall.randint(2, 3)):
                x += ware(form, x, z, stoff)
            x += 0.03


def ware(form, x, z, stoff, y=-0.17):
    """Eine Packung an die Stelle setzen; liefert die Breite, die sie im Regal braucht."""
    weiss = farbstoff("packung_weiss", (0.8, 0.78, 0.72))
    if form == "schachtel":
        quader(x, -0.17, z, 0.07, 0.06, 0.14, stoff)
        quader(x, -0.201, z + 0.05, 0.068, 0.002, 0.03, weiss)
        return 0.078
    if form == "karton":
        quader(x, -0.17, z, 0.1, 0.08, 0.19, stoff)
        quader(x, -0.211, z + 0.06, 0.08, 0.002, 0.07, weiss)
        return 0.11
    radius, hoehe = (0.035, 0.17) if form == "flasche" else (0.045, 0.11)
    walze(x, y, z, radius, hoehe, stoff)
    walze(x, y, z + hoehe * 0.35, radius + 0.002, hoehe * 0.3, weiss)
    if form == "flasche":
        walze(x, y, z + hoehe, 0.014, 0.07, stoff)
    return radius * 2 + 0.012


def walze(x, y, z, radius, hoehe, stoff):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=hoehe, location=(x, y, z + hoehe / 2))
    bpy.context.object.data.materials.append(stoff)


def bonbontisch(name):
    """Drei Vorratsgläser mit Deckel, gefüllt mit bunten Bonbons, auf einem kleinen Tisch."""
    tisch = teil("small_wooden_table_01", False)
    stellen(tisch, 0, 0, 0, 0.8, 0.9)
    bpy.context.view_layer.update()
    oben = max((tisch.matrix_world @ Vector(c)).z for c in tisch.bound_box)
    zufall = random.Random(name)
    glas = farbstoff("glas", (0.75, 0.85, 0.9), 0.25)
    deckel = farbstoff("deckel", GOLD)
    sorten = ((0.7, 0.04, 0.05), (0.05, 0.4, 0.1), (0.9, 0.6, 0.03))
    for x, farbe in zip((-0.24, 0.0, 0.24), sorten):
        stoff = farbstoff("bonbon_%d" % int(farbe[1] * 100), farbe)
        for _ in range(38):
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.028,
                location=(x + zufall.uniform(-0.06, 0.06), zufall.uniform(-0.06, 0.06), oben + zufall.uniform(0.03, 0.19)))
            bpy.context.object.data.materials.append(stoff)
        for radius, hoehe, z, mat in ((0.1, 0.25, 0.125, glas), (0.075, 0.04, 0.27, deckel)):
            bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=radius, depth=hoehe, location=(x, 0, oben + z))
            bpy.context.object.data.materials.append(mat)


def text_auf(inhalt, groesse, x, y, z, stoff):
    """Aufrechte Beschriftung, Vorderseite nach -y."""
    bpy.ops.object.text_add(location=(x, y, z), rotation=(math.radians(90), 0, 0))
    o = bpy.context.object
    o.data.body, o.data.size, o.data.extrude = inhalt, groesse, 0.004
    o.data.align_x, o.data.align_y = "CENTER", "CENTER"
    bpy.ops.object.convert(target="MESH")
    bpy.context.object.data.materials.append(stoff)


def blechschild(angabe):
    inhalt, f = angabe.split(":")
    creme = farbstoff("schild_creme", (0.85, 0.8, 0.65))
    grund = farbstoff("schild_" + f, tuple(min(1.0, k * 1.6) for k in FARBEN[f][0]))
    quader(0, 0, 0, 0.86, 0.02, 0.5, creme)
    quader(0, -0.008, 0.035, 0.79, 0.02, 0.43, grund)
    text_auf(inhalt, min(0.26, 1.1 / len(inhalt)), 0, -0.023, 0.25, creme)


def kuehltheke(name):
    """Offene Getränkekühlung mit Glasdeckel, zwei Böden voller Flaschen und Dosen ohne Markennamen."""
    gehaeuse = farbstoff("kuehl_holz", (0.16, 0.06, 0.025))
    innen = farbstoff("kuehl_innen", (0.09, 0.05, 0.03))
    messing = farbstoff("messing", GOLD)
    quader(0, 0, 0, 1.9, 0.62, 0.28, gehaeuse)
    quader(0, 0.29, 0.28, 1.9, 0.04, 0.72, innen)
    for x in (-0.93, 0.93):
        quader(x, 0, 0.28, 0.04, 0.62, 0.72, gehaeuse)
    quader(0, 0.02, 0.62, 1.82, 0.5, 0.025, gehaeuse)
    for z in (0.25, 0.97):  # Messingleisten wie an Tresor und Kasse
        quader(0, -0.305, z, 1.9, 0.015, 0.03, messing)
    zufall = random.Random(name)
    for z, y in ((0.28, -0.14), (0.645, 0.06)):
        x = -0.85
        while x < 0.84:
            sorte = zufall.choice(sorted(FARBEN))
            stoff = farbstoff("getraenk_" + sorte, tuple(min(1.0, k * 2.4) for k in FARBEN[sorte][0]))
            form = zufall.choice(("flasche", "dose"))
            for _ in range(3):
                if x < 0.84:
                    ware(form, x, z, stoff, y)
                    x += 0.085
            x += 0.025
    quader(0, -0.3, 0.28, 1.86, 0.015, 0.3, farbstoff("glas", (0.75, 0.85, 0.9), 0.18))
    quader(0, 0, 1.0, 1.9, 0.62, 0.03, farbstoff("glas", (0.75, 0.85, 0.9), 0.18))


def lottostand(name):
    """Stehpult der Lottoannahme mit Bildschirm, Kartenleser und Spielscheinen."""
    holz = farbstoff("pult_holz", (0.2, 0.09, 0.04))
    gelb = farbstoff("lotto_gelb", (0.9, 0.62, 0.02))
    schwarz = farbstoff("geraet", (0.03, 0.03, 0.035))
    weiss = farbstoff("packung_weiss", (0.8, 0.78, 0.72))
    quader(0, 0, 0, 0.72, 0.44, 0.9, holz)
    quader(0, 0, 0.9, 0.82, 0.52, 0.04, holz)
    quader(0, -0.225, 0.45, 0.6, 0.012, 0.3, gelb)
    text_auf("LOTTO", 0.16, 0, -0.237, 0.6, schwarz)
    quader(-0.2, 0.08, 0.94, 0.26, 0.04, 0.2, schwarz)
    quader(-0.2, 0.057, 0.96, 0.22, 0.004, 0.16, farbstoff("bildschirm", (0.1, 0.45, 0.65)))
    quader(-0.2, -0.1, 0.94, 0.24, 0.14, 0.025, schwarz)
    quader(0.12, -0.08, 0.94, 0.09, 0.15, 0.045, schwarz)
    quader(0.12, -0.045, 0.985, 0.07, 0.05, 0.004, farbstoff("bildschirm", (0.1, 0.45, 0.65)))
    for reihe in range(3):
        for spalte in range(3):
            quader(0.097 + spalte * 0.023, -0.135 + reihe * 0.022, 0.985, 0.016, 0.014, 0.006, weiss)
    for i, x in enumerate((0.27, 0.285, 0.26)):
        quader(x, 0.08, 0.94 + i * 0.008, 0.16, 0.22, 0.008, weiss if i < 2 else gelb)


def zeitung(name):
    """Ein Stapel Tageszeitungen: leicht versetzte Bögen, obenauf Titelkopf, Bild und Spalten."""
    papier = farbstoff("zeitung_papier", (0.55, 0.45, 0.28))
    kante = farbstoff("zeitung_kante", (0.3, 0.23, 0.13))
    druck = farbstoff("zeitung_druck", (0.04, 0.04, 0.045))
    grau = farbstoff("zeitung_spalte", (0.25, 0.25, 0.24))
    zufall = random.Random(name)
    z = 0.0
    for i in range(9):
        dx, dy = zufall.uniform(-0.012, 0.012), zufall.uniform(-0.012, 0.012)
        quader(dx, dy, z, 0.34, 0.46, 0.009, papier)
        quader(dx, dy, z + 0.009, 0.34, 0.46, 0.002, kante if i < 8 else papier)
        z += 0.011
    oben = z + 0.001
    bpy.ops.object.text_add(location=(dx, dy + 0.17, oben))
    kopf = bpy.context.object
    kopf.data.body, kopf.data.size, kopf.data.extrude = "KURIER", 0.075, 0.001
    kopf.data.align_x, kopf.data.align_y = "CENTER", "CENTER"
    bpy.ops.object.convert(target="MESH")
    bpy.context.object.data.materials.append(druck)
    quader(dx, dy + 0.11, oben, 0.3, 0.008, 0.001, druck)
    quader(dx - 0.075, dy + 0.02, oben, 0.14, 0.13, 0.001, grau)
    for reihe in range(13):
        y = dy + 0.08 - reihe * 0.022
        quader(dx + 0.078, y, oben, 0.14, 0.008, 0.001, grau)
        if reihe > 5:
            quader(dx - 0.075, y, oben, 0.14, 0.008, 0.001, grau)


def stehlampe(_name):
    """Stehlampe mit Messingfuß und leuchtendem Stoffschirm."""
    messing = farbstoff("messing", GOLD)
    walze(0, 0, 0, 0.17, 0.035, messing)
    walze(0, 0, 0.035, 0.018, 1.36, messing)
    schirm = farbstoff("schirm_stoff", (0.5, 0.24, 0.07))
    bsdf = schirm.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Emission Color"].default_value = LICHTFARBE
    bsdf.inputs["Emission Strength"].default_value = 0.12
    bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=0.25, radius2=0.15, depth=0.3, location=(0, 0, 1.5))
    bpy.context.object.data.materials.append(schirm)


def verschlanken(grenze):
    """Nur die Farbtextur (klein) und eine begrenzte Zahl Dreiecke: im Spiel sieht man die Stücke aus einigen Metern."""
    for stoff in bpy.data.materials:
        bsdf = stoff.node_tree.nodes.get("Principled BSDF") if stoff.use_nodes else None
        if not bsdf:
            continue
        for eingang in ("Normal", "Roughness", "Metallic"):
            for verbindung in list(bsdf.inputs[eingang].links):
                stoff.node_tree.links.remove(verbindung)
        bsdf.inputs["Metallic"].default_value = min(bsdf.inputs["Metallic"].default_value, 0.25)
        bsdf.inputs["Roughness"].default_value = max(bsdf.inputs["Roughness"].default_value, 0.5)
    for bild in bpy.data.images:
        if max(bild.size) > TEXTUR and not bild.name.startswith(("teppich", "bild_")):
            f = TEXTUR / max(bild.size)
            bild.scale(max(1, int(bild.size[0] * f)), max(1, int(bild.size[1] * f)))
    netze = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    dreiecke = sum(len(p.vertices) - 2 for o in netze for p in o.data.polygons)
    if dreiecke > grenze:
        for o in netze:
            if o.data.users > 1:
                o.data = o.data.copy()
            mod = o.modifiers.new("weniger", "DECIMATE")
            mod.ratio = grenze / dreiecke


def bauen(art, bau, teile):
    leere_szene()
    art_bau, _, hoehe_ueber_boden = bau.partition(":")
    if art_bau == "teppich":
        teppich(art, teile[0])
    elif art_bau == "bild":
        gemaelde(art, teile[0].partition("/")[2])
    elif art_bau in ("warenregal", "reihenregal"):
        warenregal(art)
    elif art_bau == "bonbontisch":
        bonbontisch(art)
    elif art_bau == "kuehltheke":
        kuehltheke(art)
    elif art_bau == "lottostand":
        lottostand(art)
    elif art_bau == "zeitung":
        zeitung(art)
    elif art_bau == "stehlampe":
        stehlampe(art)
    elif art_bau == "schild":
        blechschild(teile[0])
    else:
        objekte = stapeln(teile, art_bau == "topf" or "potted" in teile[-1])
        if art.startswith(("lampe", "laterne", "leuchter")):
            gluehen(objekte[-1])
    verschlanken(MAX_DREIECKE_PFLANZE if art.startswith("pflanze") else MAX_DREIECKE)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ZIEL, art + ".glb"), export_format="GLB", export_yup=True,
                              export_image_format="AUTO", export_apply=True)
    bpy.context.view_layer.update()
    ecken = [o.matrix_world @ Vector(c) for o in bpy.context.scene.objects if o.type == "MESH" for c in o.bound_box]
    return [max(e[i] for e in ecken) - min(e[i] for e in ecken) for i in range(3)]


def zeilen():
    with open(LISTE, encoding="utf-8") as f:
        for zeile in f:
            if zeile.strip() and not zeile.startswith("#"):
                yield zeile.rstrip("\n").split("\t")


def katalog_text(gruppen):
    """Die Dekoliste des Katalogs in seiner Schreibweise: ein Stück je Zeile."""
    teile = []
    for g in gruppen:
        stuecke = ",\n".join("      " + json.dumps(e, ensure_ascii=False) for e in g["eintraege"])
        teile.append(f'    {{"gruppe": "{g["gruppe"]}", "eintraege": [\n{stuecke}\n    ]}}')
    return '"stuecke": [\n' + ",\n".join(teile) + "\n  ]\n}\n"


def modell_eintrag(art, gruppe, bau, mass):
    art_bau, _, ueber = bau.partition(":")
    modell = {"front": "sued", "pfad": f"res://assets/objekte/bibliothek/{art}.glb", "quelle": "eigen:tools/bibliothek_bauen.py"}
    if art_bau == "teppich":
        modell["flach"] = True
    if art_bau in ("wand", "bild", "warenregal", "reihenregal", "kuehltheke", "schild", "lottostand") or gruppe == "wandstuecke":
        modell["wand"] = True
    if art_bau == "zeitung":
        modell["auflage"] = True
    if art_bau == "reihenregal":  # steht auf dem Regalzeichen der Karte und folgt dessen Länge
        modell["strecken"] = True
    if ueber or art_bau == "bild":
        modell["haengt"] = float(ueber or 0.9)
    if art.startswith(("lampe", "laterne", "leuchter")):
        modell["licht"] = {"energie": 1.3, "hoehe": round(modell.get("haengt", 0.0) + mass[2] * 0.85, 2), "reichweite": 3.5}
    return modell


def eintragen(gebaut):
    """Modelle und Palettenkacheln in die Daten schreiben; schon vorhandene Einträge werden ersetzt."""
    moebel_pfad, katalog_pfad = os.path.join(GODOT, "daten", "moebel.json"), os.path.join(GODOT, "daten", "katalog.json")
    with open(moebel_pfad, encoding="utf-8") as f:
        moebel = f.read()
    with open(katalog_pfad, encoding="utf-8") as f:
        katalog = f.read()
    gruppen = json.loads(katalog)["stuecke"]
    zeilen_neu = ""
    for art, gruppe, bau, mass in gebaut:
        if re.search(rf'^    "{art}": {{(?!.*bibliothek)', moebel, re.MULTILINE):
            raise SystemExit("Name schon an ein anderes Modell vergeben: " + art)
        moebel = "".join(z for z in moebel.splitlines(True) if not z.startswith(f'    "{art}": {{"front"'))
        zeilen_neu += f'    "{art}": {json.dumps(modell_eintrag(art, gruppe, bau, mass), ensure_ascii=False)},\n'
        stueck = {"art": art, "breite": max(1, min(3, math.ceil(mass[0] - 0.2))), "tiefe": max(1, min(3, math.ceil(mass[1] - 0.2)))}
        ziel = next((g for g in gruppen if g["gruppe"] == gruppe), None)
        if ziel is None:
            ziel = {"gruppe": gruppe, "eintraege": []}
            gruppen.append(ziel)
        stellen_ = [i for i, e in enumerate(ziel["eintraege"]) if e["art"] == art]
        if stellen_:
            ziel["eintraege"][stellen_[0]] = stueck
        else:
            ziel["eintraege"].append(stueck)
    anfang = '  "modelle": {\n'
    with open(moebel_pfad, "w", encoding="utf-8") as f:
        f.write(moebel.replace(anfang, anfang + zeilen_neu))
    with open(katalog_pfad, "w", encoding="utf-8") as f:
        f.write(katalog[:katalog.index('"stuecke": [')] + katalog_text(gruppen))


def main():
    nur = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    os.makedirs(ZIEL, exist_ok=True)
    if os.path.exists(SUMMEN):
        with open(SUMMEN, encoding="utf-8") as f:
            summen.update(json.load(f))
    gebaut, fehler = [], []
    for art, gruppe, bau, teile, _de, _en in zeilen():
        if nur and art not in nur:
            continue
        try:
            mass = bauen(art, bau, teile.split(" "))
            gebaut.append((art, gruppe, bau, mass))
            print("STUECK", art, [round(m, 2) for m in mass], flush=True)
        except Exception as e:  # ein defektes Teil soll die übrigen nicht aufhalten
            fehler.append(art)
            print("FEHLT", art, repr(e), flush=True)
        with open(SUMMEN, "w", encoding="utf-8") as f:
            json.dump(summen, f, indent=1, sort_keys=True)
    eintragen(gebaut)
    print("GEBAUT", len(gebaut), "FEHLT", len(fehler), " ".join(fehler))


if __name__ == "__main__":
    main()
