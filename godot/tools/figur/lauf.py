"""Gehzyklus: Füße nach Bodenkontakt geführt, Beine per Zwei-Knochen-Lösung, Rumpf und Arme dazu.
Aufruf: blender -b $FIGUR_ARBEIT/figur.blend --python-exit-code 1 --python lauf.py -- pruefen|bilder"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Matrix, Vector

from pfade import LAUF

MODUS = sys.argv[-1]  # "pruefen" oder "bilder"
sc = bpy.context.scene
rig = bpy.data.objects["Human.rig"]
ZYKLUS = 1.4      # m je Doppelschritt (SCHRITT_M = 0,7)
STAND = 0.60      # Anteil des Zyklus, in dem ein Fuß den Boden berührt
BILDER = 24
ruhe = {b.name: (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local) for b in rig.data.bones}


def drehe(name, achse, grad):
    pb = rig.pose.bones[name]
    bpy.context.view_layer.update()
    kopf = rig.matrix_world @ pb.head
    m = Matrix.Translation(kopf) @ Matrix.Rotation(math.radians(grad), 4, achse) @ Matrix.Translation(-kopf)
    pb.matrix = rig.matrix_world.inverted() @ m @ rig.matrix_world @ pb.matrix
    bpy.context.view_layer.update()


def richte(name, ziel):
    """Dreht einen Knochen auf kürzestem Weg, bis er in die Zielrichtung zeigt."""
    pb = rig.pose.bones[name]
    bpy.context.view_layer.update()
    kopf = rig.matrix_world @ pb.head
    ist = (rig.matrix_world @ pb.tail - kopf).normalized()
    m = Matrix.Translation(kopf) @ ist.rotation_difference(ziel.normalized()).to_matrix().to_4x4() @ Matrix.Translation(-kopf)
    pb.matrix = rig.matrix_world.inverted() @ m @ rig.matrix_world @ pb.matrix
    bpy.context.view_layer.update()


# Sohle aus dem Schuh: Ferse und Ballen am Boden
schuh = bpy.data.objects["Human.shoes01"]
sohle = [schuh.matrix_world @ v.co for v in schuh.data.vertices if v.co.x > 0]
boden = 0.0
ferse_y = max(c.y for c in sohle if c.z < min(p.z for p in sohle) + 0.02)
ballen_y = ruhe["ball_l"][0].y
knoechel = ruhe["foot_l"][0]
FUSS_X = 0.085  # Spur: Füße beim Gehen dicht an der Mittellinie
AUFSATZ = -0.30  # y der Ferse beim Aufsetzen (vorn ist -y)


def glatt(u):
    u = max(0.0, min(1.0, u))
    return u * u * (3 - 2 * u)


def _schuh_ruhe():
    for pb in rig.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    me = schuh.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    return [p for p in (schuh.matrix_world @ v.co for v in me.vertices) if p.x > 0]


PROFIL = _schuh_ruhe()  # der sichtbare (verfeinerte) Schuh in Ruhe
ZEHEN = ruhe["ball_l"][0]


def sohlentiefe(neig, zehen_flach):
    """Tiefster Schuhpunkt unter dem Knöchel bei dieser Fußneigung."""
    r = Matrix.Rotation(math.radians(-neig), 3, "X")
    ballen = r @ (ZEHEN - knoechel)
    tief = 0.0
    for p in PROFIL:
        rel = ballen + (p - ZEHEN) if zehen_flach and p.y < ZEHEN.y else r @ (p - knoechel)
        tief = min(tief, rel.z)
    return -tief


def stand_fuss(u):
    """Knöchel (y, z) und Fußneigung, u = Anteil der Standzeit. Der Berührpunkt wandert genau mit dem Boden."""
    weg = ZYKLUS * STAND * u
    if u < 0.18:      # Abrollen über die Ferse
        neig, punkt = 16 * (1 - glatt(u / 0.18)), ferse_y
    elif u < 0.55:
        neig, punkt = 0.0, ferse_y
    else:             # Ferse hebt, Drehpunkt Ballen
        neig, punkt = -38 * glatt((u - 0.55) / 0.45) , ballen_y
    punkt_y = AUFSATZ + (punkt - ferse_y) + weg
    rel = Vector((0, knoechel.y - punkt, knoechel.z - boden))
    r = Matrix.Rotation(math.radians(-neig), 3, "X") @ rel
    return punkt_y + r.y, sohlentiefe(neig, True), neig


def fuss(phase):
    """Knöchelziel und Neigung für einen Fuß, phase 0 = Ferse setzt auf."""
    if phase < STAND:
        return stand_fuss(phase / STAND)
    t = (phase - STAND) / (1 - STAND)
    y0, z0, n0 = stand_fuss(1.0); y1, z1, n1 = stand_fuss(0.0)
    m = ZYKLUS * (1 - STAND)  # Tempo an beiden Enden wie der Boden, damit nichts ruckt
    t2, t3 = t * t, t * t * t
    y = (2 * t3 - 3 * t2 + 1) * y0 + (t3 - 2 * t2 + t) * m + (-2 * t3 + 3 * t2) * y1 + (t3 - t2) * m
    z = z0 + (z1 - z0) * glatt(t) + 0.055 * math.sin(math.pi * t) ** 2
    neig = n0 + (n1 - n0) * glatt(min(1.0, t * 1.15))
    return y, max(z, sohlentiefe(neig, False) + 0.004 * math.sin(math.pi * t)), neig


L1 = (ruhe["calf_l"][0] - ruhe["thigh_l"][0]).length
L2 = (ruhe["foot_l"][0] - ruhe["calf_l"][0]).length


def becken_hoehe(phase):
    """Wunschhöhe (tief beim Aufsetzen, hoch in der Mitte), begrenzt durch die Reichweite der Beine."""
    wunsch = -0.030 - 0.018 * math.cos(4 * math.pi * (phase - 0.04))
    for i, s in enumerate("lr"):
        y, z, _n = fuss((phase + 0.5 * i) % 1.0)
        huefte = ruhe["thigh_" + s][0]
        dx = (FUSS_X if s == "l" else -FUSS_X) - huefte.x
        rest = (0.997 * (L1 + L2)) ** 2 - dx * dx - (y - huefte.y) ** 2
        wunsch = min(wunsch, z + math.sqrt(max(0.01, rest)) - huefte.z)
    return wunsch


HOEHEN = [becken_hoehe(i / 96) for i in range(96)]
for _ in range(6):  # weich, aber nie höher als die Beine reichen
    HOEHEN = [min(HOEHEN[i], (HOEHEN[i - 2] + HOEHEN[i - 1] + HOEHEN[i] + HOEHEN[(i + 1) % 96] + HOEHEN[(i + 2) % 96]) / 5) for i in range(96)]


def bein(s, phase):
    y, z, neig = fuss(phase)
    huefte = rig.matrix_world @ rig.pose.bones["thigh_" + s].head
    ziel = Vector((FUSS_X if s == "l" else -FUSS_X, y, z))
    d = ziel - huefte
    lang = min(d.length, 0.9995 * (L1 + L2))
    richtung = d.normalized()
    a = (L1 * L1 - L2 * L2 + lang * lang) / (2 * lang)
    h = math.sqrt(max(0.0, L1 * L1 - a * a))
    vorn = Vector((0, -1, 0)); quer = (vorn - richtung * vorn.dot(richtung)).normalized()
    knie = huefte + richtung * a + quer * h
    richte("thigh_" + s, knie - huefte)
    richte("calf_" + s, ziel - (rig.matrix_world @ rig.pose.bones["calf_" + s].head))
    # Fuß und Zehen ganz ausrichten (auch die Querlage), sonst steht die Sohle schief
    r = Matrix.Rotation(math.radians(-neig), 3, "X")
    stelle("foot_" + s, r)
    stelle("ball_" + s, Matrix.Identity(3) if phase < STAND else r)  # Zehen beim Abdrücken flach


def stelle(name, dreh):
    """Setzt einen Knochen auf seine Ruhelage, um dreh gedreht."""
    pb = rig.pose.bones[name]
    bpy.context.view_layer.update()
    ruhe_rot = (rig.matrix_world @ rig.data.bones[name].matrix_local).to_3x3().normalized()
    ziel = Matrix.LocRotScale(rig.matrix_world @ pb.head, (dreh @ ruhe_rot).to_quaternion(), None)
    pb.matrix = rig.matrix_world.inverted() @ ziel
    bpy.context.view_layer.update()


def arm_richtung(seitlich, grad):
    """Richtung eines hängenden Armteils: grad nach vorn (vorn ist -y), leicht nach außen."""
    w = math.radians(grad)
    return Vector((seitlich, -math.sin(w), -math.cos(w)))


def finger(s):
    """Lockere Hand: Finger nebeneinander und leicht zur Handfläche gekrümmt."""
    hand = ruhe["hand_" + s][0]
    entlang = (ruhe["middle_01_" + s][0] - hand).normalized()
    innen = entlang.cross(ruhe["index_01_" + s][0] - ruhe["pinky_01_" + s][0]).normalized()
    if innen.z > 0:
        innen.negate()
    pb = rig.pose.bones["hand_" + s]
    bpy.context.view_layer.update()
    dreh = (rig.matrix_world @ pb.matrix).to_3x3().normalized() @ (rig.matrix_world @ rig.data.bones["hand_" + s].matrix_local).to_3x3().normalized().inverted()
    for i, name in enumerate(("index", "middle", "ring", "pinky")):
        for k, grad in enumerate((12, 30, 46)):
            w = math.radians(grad + 5 * i)
            richte("%s_0%d_%s" % (name, k + 1, s), dreh @ (entlang * math.cos(w) + innen * math.sin(w)))
    daumen = (ruhe["thumb_01_" + s][1] - ruhe["thumb_01_" + s][0]).normalized()
    for k in range(3):
        richte("thumb_0%d_%s" % (k + 1, s), dreh @ (daumen * 0.45 + entlang * 0.85 + innen * 0.15 * k))


def haltung(phase):
    for pb in rig.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    wippe = HOEHEN[int(round(phase * 96)) % 96]
    seit = 0.016 * math.sin(2 * math.pi * (phase + 0.05))  # Gewicht über das Standbein (links ab 0)
    pb = rig.pose.bones["pelvis"]
    pb.matrix = Matrix.Translation(rig.matrix_world.inverted().to_3x3() @ Vector((seit, 0, wippe))) @ pb.matrix
    bpy.context.view_layer.update()
    dreh = math.cos(2 * math.pi * phase)
    drehe("pelvis", "Z", -4.0 * dreh)
    drehe("spine_01", "X", 2.0)
    drehe("spine_02", "Z", 6.0 * dreh)
    drehe("neck_01", "Z", -2.0 * dreh)
    for s, vz in (("l", 1), ("r", -1)):
        schwung = vz * math.cos(2 * math.pi * (phase - 0.02))  # negativ = Arm vorn, gegengleich zum Bein
        oben = 2 - 19 * schwung
        unten = oben + 9 + 11 * max(0.0, -schwung)  # Ellbogen beugt vorn etwas mehr
        richte("upperarm_" + s, arm_richtung(vz * 0.13, oben))
        richte("lowerarm_" + s, arm_richtung(vz * 0.03, unten))
        finger(s)
    bein("l", phase % 1.0)
    bein("r", (phase + 0.5) % 1.0)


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


def blick(gier, neigung, mitte_z, groesse):
    cam.data.ortho_scale = groesse
    r = Matrix.Rotation(math.radians(gier), 3, "Z") @ Matrix.Rotation(math.radians(90 - neigung), 3, "X")
    cam.rotation_euler = r.to_euler()
    cam.location = Vector((0, 0, mitte_z)) + r @ Vector((0, 0, 5))


def pruefe_stoff():
    """Sichtbare Körperpixel durch die Kleidung, 8 Bilder des Zyklus aus 8 Richtungen."""
    pk = bpy.data.objects["pruefkoerper"]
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
            blick(gier, 0, 0.83, 1.78)
            sonne.rotation_euler = (math.radians(50), 0, math.radians(gier + 25))
            sc.render.filepath = LAUF + "%s_%02d.png" % (name, i)
            bpy.ops.render.render(write_still=True)


if MODUS == "pruefen":
    pruefe_boden()
    pruefe_stoff()
else:
    bilder()
