"""Haltungen der Figur (Gehen, Stehen, Arbeiten). Wird in Blender mit geöffneter figur.blend geladen."""
import math

import bpy
import numpy as np
from mathutils import Matrix, Vector

from figur import ARM_ABSTAND

sc = bpy.context.scene
rig = bpy.data.objects["Human.rig"]
ZYKLUS = 1.4      # m je Doppelschritt (SCHRITT_M = 0,7)
STAND = 0.60      # Anteil des Zyklus, in dem ein Fuß den Boden berührt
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
schuh = bpy.data.objects["schuhe"]
sohle = [schuh.matrix_world @ v.co for v in schuh.data.vertices if v.co.x > 0]
boden = 0.0
ferse_y = max(c.y for c in sohle if c.z < min(p.z for p in sohle) + 0.02)
ballen_y = ruhe["ball_l"][0].y
knoechel = ruhe["foot_l"][0]
FUSS_X = 0.085  # Spur: Füße beim Gehen dicht an der Mittellinie
AUFSATZ = -0.34  # y der Ferse beim Aufsetzen (vorn ist -y)
# Ganganalyse eines Erwachsenen: Beugung in Grad bei 0, 10, ... 90 % des Doppelschritts, ab Aufsetzen der Ferse
KNIE = (5, 18, 12, 6, 6, 14, 40, 62, 46, 14)
HUEFTE = (30, 26, 16, 6, -4, -10, -6, 12, 27, 33)
KIPPUNG = 10  # die Hüftwinkel zählen ab dem leicht nach vorn gekippten Becken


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


_PUNKTE = np.array([(p.y, p.z) for p in PROFIL])
_ZEHE = np.array((ZEHEN.y, ZEHEN.z))
_GELENK = np.array((knoechel.y, knoechel.z))


def sohlentiefe(neig, zehen_flach):
    """Tiefster Schuhpunkt unter dem Knöchel bei dieser Fußneigung."""
    w = math.radians(-neig)
    r = np.array(((math.cos(w), -math.sin(w)), (math.sin(w), math.cos(w))))
    rel = (_PUNKTE - _GELENK) @ r.T
    if zehen_flach:  # vor dem Ballen bleiben die Zehen liegen
        vorn = _PUNKTE[:, 0] < ZEHEN.y
        rel[vorn] = r @ (_ZEHE - _GELENK) + (_PUNKTE[vorn] - _ZEHE)
    return -min(0.0, rel[:, 1].min())


def stand_fuss(u):
    """Knöchel (y, z) und Fußneigung, u = Anteil der Standzeit. Der Berührpunkt wandert genau mit dem Boden."""
    weg = ZYKLUS * STAND * u
    if u < 0.18:      # Abrollen über die Ferse
        neig, punkt = 16 * (1 - glatt(u / 0.18)), ferse_y
    elif u < 0.5:
        neig, punkt = 0.0, ferse_y
    else:             # Ferse hebt, Drehpunkt Ballen
        neig, punkt = -55 * glatt((u - 0.5) / 0.5), ballen_y
    punkt_y = AUFSATZ + (punkt - ferse_y) + weg
    rel = Vector((0, knoechel.y - punkt, knoechel.z - boden))
    r = Matrix.Rotation(math.radians(-neig), 3, "X") @ rel
    return punkt_y + r.y, sohlentiefe(neig, True), neig


L1 = (ruhe["calf_l"][0] - ruhe["thigh_l"][0]).length
L2 = (ruhe["foot_l"][0] - ruhe["calf_l"][0]).length
HUEFT_Y, HUEFT_Z = ruhe["thigh_l"][0].y, ruhe["thigh_l"][0].z


def kurve(werte, phase):
    """Weiche, geschlossene Kurve durch die Messwerte (Catmull-Rom)."""
    x = (phase % 1.0) * len(werte)
    i, t = int(x), x - int(x)
    p0, p1, p2, p3 = [werte[(i + k) % len(werte)] for k in (-1, 0, 1, 2)]
    return 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)


PHASEN = np.arange(96) / 96


def wellen(phasen, ordnung, schritt=1):
    """Sinus- und Kosinuswellen bis zur Ordnung: jede Summe daraus ist glatt und schließt sich."""
    spalten = [np.ones_like(phasen)]
    for k in range(schritt, ordnung + 1, schritt):
        spalten += [np.cos(2 * math.pi * k * phasen), np.sin(2 * math.pi * k * phasen)]
    return np.stack(spalten, 1)


def fussneigung(phase):
    if phase < STAND:
        return stand_fuss(phase / STAND)[2]
    t = (phase - STAND) / (1 - STAND)
    return stand_fuss(1.0)[2] + (stand_fuss(0.0)[2] - stand_fuss(1.0)[2]) * glatt(min(1.0, t * 1.15))


def gang_anpassen():
    """Hüfte, Knie und Becken als glatte Wellen: nah an den gemessenen Winkeln, der Standfuß fest am Boden."""
    w_gelenk, w_becken = wellen(PHASEN, 6), wellen(PHASEN, 4, 2)  # das Becken wiederholt sich je Schritt
    n, m = w_gelenk.shape[1], w_becken.shape[1]
    soll_h = np.array([kurve(HUEFTE, p) - KIPPUNG for p in PHASEN])
    soll_k = np.array([kurve(KNIE, p) for p in PHASEN])
    stand = PHASEN < STAND
    boden_ = np.array([stand_fuss(p / STAND)[:2] if p < STAND else (0.0, 0.0) for p in PHASEN])
    tief = np.array([sohlentiefe(fussneigung(p), p < STAND) + (0.0 if p < STAND else 0.012 * math.sin(math.pi * (p - STAND) / (1 - STAND))) for p in PHASEN])
    fest = np.where(PHASEN < 0.5, 1.0, 0.25) * stand  # beim Abstoßen darf der Fuß etwas nachgeben

    def lage(x):
        h, k = np.radians(w_gelenk @ x[:n]), np.radians(w_gelenk @ x[n:2 * n])
        y = HUEFT_Y + w_becken @ x[2 * n:2 * n + m] - L1 * np.sin(h) - L2 * np.sin(h - k)
        z = HUEFT_Z + w_becken @ x[2 * n + m:] - L1 * np.cos(h) - L2 * np.cos(h - k)
        return y, z

    def fehler(x):
        y, z = lage(x)
        return np.concatenate((0.8 * (w_gelenk @ x[:n] - soll_h), 1.3 * (w_gelenk @ x[n:2 * n] - soll_k),
                               2200 * fest * (y - boden_[:, 0]), 2500 * fest * (z - boden_[:, 1]),
                               1500 * np.maximum(0.0, tief - z), 2000 * x[2 * n + 1:2 * n + m], 0.3 * x[1:n] * np.repeat(np.arange(1, 7), 2)[:n - 1] ** 1.5 / 6))

    x = np.zeros(2 * n + 2 * m)
    x[0], x[n] = soll_h.mean(), soll_k.mean()
    for _ in range(40):
        r = fehler(x)
        j = np.stack([(fehler(x + 1e-5 * e) - r) / 1e-5 for e in np.eye(len(x))], 1)
        x -= np.linalg.solve(j.T @ j + 1e-3 * np.eye(len(x)), j.T @ r)
    return x[:n], x[n:2 * n], x[2 * n:2 * n + m], x[2 * n + m:]


HUEFT_WELLEN, KNIE_WELLEN, BECKEN_Y, BECKEN_Z = gang_anpassen()


def becken_bei(phase):
    w = wellen(np.array((phase % 1.0,)), 4, 2)[0]
    return float(w @ BECKEN_Y), float(w @ BECKEN_Z)


def fuss(phase, versatz):
    """Knöchelziel und Neigung für einen Fuß, phase 0 = Ferse setzt auf, versatz = 0 linkes, 0.5 rechtes Bein."""
    w = wellen(np.array((phase % 1.0,)), 6)[0]
    h = math.radians(float(w @ HUEFT_WELLEN))
    u = h - math.radians(float(w @ KNIE_WELLEN))
    by, bz = becken_bei(phase - versatz)
    y = HUEFT_Y + by - L1 * math.sin(h) - L2 * math.sin(u)
    z = HUEFT_Z + bz - L1 * math.cos(h) - L2 * math.cos(u)
    neig = fussneigung(phase)
    return y, max(z, sohlentiefe(neig, phase < STAND)), neig


def bein(s, x, y, z, neig, zehen_flach):
    """Zwei-Knochen-Lösung: Knöchel auf (x, y, z), Knie nach vorn, Fuß in der Neigung neig."""
    huefte = rig.matrix_world @ rig.pose.bones["thigh_" + s].head
    ziel = Vector((x, y, z))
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
    stelle("ball_" + s, Matrix.Identity(3) if zehen_flach else r)  # Zehen beim Abdrücken flach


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
    return Vector((seitlich + math.copysign(ARM_ABSTAND, seitlich), -math.sin(w), -math.cos(w)))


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


def zuruecksetzen():
    for pb in rig.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


def becken(seit, vor, hoch):
    """Verschiebt das Becken (vorn ist -y)."""
    pb = rig.pose.bones["pelvis"]
    pb.matrix = Matrix.Translation(rig.matrix_world.inverted().to_3x3() @ Vector((seit, -vor, hoch))) @ pb.matrix
    bpy.context.view_layer.update()


def haltung(phase):
    """Gehstellung, phase 0 bis 1: ein Doppelschritt, bei 0 setzt die linke Ferse auf."""
    zuruecksetzen()
    vor_y, wippe = becken_bei(phase)
    seit = 0.016 * math.sin(2 * math.pi * (phase + 0.05))  # Gewicht über das Standbein (links ab 0)
    becken(seit, -vor_y, wippe)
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
    for s, vz, p in (("l", 1, phase % 1.0), ("r", -1, (phase + 0.5) % 1.0)):
        y, z, neig = fuss(p, 0.0 if s == "l" else 0.5)
        bein(s, vz * FUSS_X, y, z, neig, p < STAND)


def haltung_stehen():
    zuruecksetzen()
    # Beine durchgedrückt: das Becken so hoch, wie die Beine über den Schuhsohlen reichen
    h = ruhe["thigh_l"][0]
    weit = (0.999 * (L1 + L2)) ** 2 - (0.09 - h.x) ** 2 - (knoechel.y - h.y) ** 2
    becken(0.0, 0.0, sohlentiefe(0.0, True) + math.sqrt(weit) - h.z)
    for s, vz in (("l", 1), ("r", -1)):
        richte("upperarm_" + s, arm_richtung(vz * 0.16, 1))
        richte("lowerarm_" + s, arm_richtung(vz * 0.07, 9))
        finger(s)
        bein(s, vz * 0.09, knoechel.y, sohlentiefe(0.0, True), 0.0, True)


def haltung_arbeit():
    """Vorgebeugt an einem Schloss oder einer Vitrine: Knie leicht gebeugt, beide Hände vor dem Körper."""
    zuruecksetzen()
    becken(0.0, -0.07, -0.085)
    drehe("spine_01", "X", 13.0)
    drehe("spine_02", "X", 12.0)
    drehe("neck_01", "X", -9.0)
    for s, vz, schritt in (("l", 1, -0.12), ("r", -1, 0.09)):
        richte("upperarm_" + s, arm_richtung(vz * 0.10, 27))
        richte("lowerarm_" + s, arm_richtung(-vz * 0.22, 78))
        finger(s)
        bein(s, vz * 0.10, knoechel.y + schritt, sohlentiefe(0.0, True), 0.0, True)
