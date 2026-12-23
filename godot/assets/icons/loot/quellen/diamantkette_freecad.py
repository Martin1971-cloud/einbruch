# Diamantkette in FreeCAD (Part-API): Gliederkette, Krappe mit Krallen, Brillant.
import math
import Part, Mesh
import FreeCAD
from FreeCAD import Vector, Placement, Rotation

K = 1.3          # Skalierung wie im Icon-Entwurf
R = 40 * K
BAIL_R = 2.0 * K
N = 21                      # ungerade: ein Glied liegt genau unten in der Mitte
D = 0.9 * K

def oval(rx, ry):
    m = FreeCAD.Matrix()
    m.scale(rx, ry, 1)
    return Part.Face(Part.Wire(Part.makeCircle(1.0)).transformGeometry(m))

def glied():
    aussen = oval(2.6 * K, 4.4 * K)
    innen = oval(1.8 * K, 3.6 * K)
    ring = aussen.cut(innen)
    return ring.extrude(Vector(0, 0, D)).translate(Vector(0, 0, -D / 2))

def kette():
    basis = glied()
    teile = []
    for i in range(N):
        a = math.radians(180 + i * 180 / (N - 1))
        pos = Vector(R * math.cos(a), R * math.sin(a), 0)
        s = basis.copy()
        if i % 2 == 1:
            # um die lange Achse (Y) drehen: Die Glied-Ebene steht senkrecht zur Kette und Tangente bleibt lang
            s.rotate(Vector(0, 0, 0), Vector(0, 1, 0), 90)
        s.rotate(Vector(0, 0, 0), Vector(0, 0, 1), math.degrees(a))
        s.translate(pos)
        teile.append(s)
    return teile

def brillant():
    def ring(n, radien, z):
        pts = []
        for i in range(n):
            w = 2 * math.pi * i / n
            r = radien[i % len(radien)] * K
            pts.append(Vector(r * math.cos(w), r * math.sin(w), z * K))
        pts.append(pts[0])
        return Part.Wire(Part.makePolygon(pts))
    krone = Part.makeLoft([ring(16, [3.4], 0), ring(16, [2.9, 3.4], 1.0), ring(16, [2.0], 1.45)], True, True)
    pavillon = Part.makeLoft([ring(16, [3.4], 0), ring(16, [2.6, 3.0], -1.5), ring(16, [0.05], -3.8)], True, True)
    return krone.fuse(pavillon).removeSplitter()

def fassung():
    f = Part.makeTorus(3.6 * K, 0.35 * K)
    for k in range(4):
        a = math.radians(90 * k + 45)
        start = Vector(3.6 * K * math.cos(a), 3.6 * K * math.sin(a), 0)
        ende = Vector(2.2 * K * math.cos(a), 2.2 * K * math.sin(a), 2.6 * K)
        richtung = ende - start
        f = f.fuse(Part.makeCylinder(0.3 * K, richtung.Length, start, richtung.normalize()))
    oese = Part.makeTorus(BAIL_R, 0.45 * K)
    oese.rotate(Vector(0, 0, 0), Vector(0, 1, 0), 90)   # Ringebene YZ, senkrecht zur Kette
    oese.translate(Vector(0, BAIL_R + 3.6 * K, 0))      # Unterkante trifft die Krappe oben
    return f.fuse(oese).removeSplitter()

k = kette()
alle = Part.makeCompound(k)
draht_y = -R - 2.2 * K                       # Drahtmitte des untersten Gliedes
pendant_y = draht_y - BAIL_R - 3.6 * K       # Krappenmitte, so dass die Öse am Draht hängt
fa = fassung(); fa.translate(Vector(0, pendant_y, 0))
br = brillant(); br.translate(Vector(0, pendant_y, 0))
oese_mitte = Vector(0, draht_y, 0)
ergebnis = Part.makeCompound([alle, fa, br])
ergebnis.exportStep("fc_kette.step")
for name, form in [("kette", alle), ("fassung", fa), ("brillant", br)]:
    punkte, dreiecke = form.tessellate(0.05)
    netz = Mesh.Mesh()
    netz.addFacets([(punkte[a], punkte[b], punkte[c]) for a, b, c in dreiecke])
    netz.write("fc_%s.stl" % name)
