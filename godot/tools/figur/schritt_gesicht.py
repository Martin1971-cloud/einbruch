# Gesicht nach dem Porträt: Kamera bestimmen, Kopf an die gemessenen Punkte ziehen, Porträt aufbringen.
M_ = 0.00025
vorn = lambda u, v: ((u - 520) * M_, ZM - (v - 520) * M_)
def baum(o):
    return BVHTree.FromPolygons([o.matrix_world @ v.co for v in o.data.vertices], [list(f.vertices) for f in o.data.polygons])


kopf_baum = BVHTree.FromPolygons([v.co.copy() for v in netz.vertices], [list(f.vertices) for f in netz.polygons])
augen_baum = baum(augen)


def tiefe(x, z):
    treffer = [b.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0)))[0] for b in (kopf_baum, augen_baum)]
    return min(t.y for t in treffer if t is not None)


namen, P, q, gew = [], [], [], []
for n, (bild, ziel, g) in PAARE.items():
    x, z = vorn(*bild)
    namen.append(n); P.append((x, tiefe(x, z), z)); q.append(ziel); gew.append(g)
for n, ((x, u, v), ziel) in OHR.items():
    namen.append(n); P.append((x, (u - 520) * M_, ZM - (v - 520) * M_)); q.append(ziel); gew.append(.3)
P, q, gew = np.array(P), np.array(q, float), np.array(gew)


def drehung(yaw, neig, roll):
    return np.array(Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(math.radians(90) - neig, 3, "X") @ Matrix.Rotation(roll, 3, "Z"))


def bild(param, punkte):
    yaw, neig, roll, s, cx, cy = param
    R = drehung(yaw, neig, roll)
    return np.stack((cx + s * (punkte @ R[:, 0]), cy - s * (punkte @ R[:, 1])), 1)


param = np.array((math.radians(KAMERA_DREHUNG), 0.0, 0.0, 1800.0, 400.0, 3100.0))
for schritt in range(60):
    r = ((bild(param, P) - q) * gew[:, None]).ravel()
    J = np.empty((len(r), 6))
    for j, h in enumerate((1e-4, 1e-4, 1e-4, 1.0, 0.5, 0.5)):
        d = param.copy(); d[j] += h
        J[:, j] = (((bild(d, P) - q) * gew[:, None]).ravel() - r) / h
    param -= np.linalg.solve(J.T @ J + 1e-6 * np.eye(6), J.T @ r)
KAMERA = param
rest = np.linalg.norm(bild(param, P) - q, axis=1)
print("GESICHT Kamera: Drehung %.1f°, Neigung %.1f°, Kippung %.1f°" % tuple(np.degrees(param[:3])))
print("GESICHT vor dem Verformen: mittlere Abweichung %.1f Bildpunkte, größte %.1f (%s)" % (rest.mean(), rest.max(), namen[rest.argmax()]))

# Abweichung in Verschiebungen am Kopf umrechnen, links und rechts gleich
R = drehung(*param[:3]); d2 = q - bild(param, P)
delta = (d2[:, :1] * R[:, 0] - d2[:, 1:] * R[:, 1]) / param[3] * np.minimum(1.0, gew + 0.2)[:, None]
spiegel = np.array((-1, 1, 1))
alle_p, alle_d = [], []
for i, n in enumerate(namen):
    partner = n[:-1] + {"r": "l", "l": "r"}[n[-1]] if n[-2:] in ("_r", "_l") else None
    if partner in namen:
        d = (delta[i] + delta[namen.index(partner)] * spiegel) / 2
        alle_p.append(P[i]); alle_d.append(d)
    else:
        d = delta[i] * (0, 1, 1)
        alle_p.append(P[i]); alle_d.append(d)
        if n.startswith("ohr"):
            alle_p.append(P[i] * spiegel); alle_d.append(d * spiegel)
ym = knochen["head"][0].y
# Festpunkte (x, y ab Kopfachse, z ab Gesichtsmitte), damit Schädel und Hals stehen bleiben
for x, y, z in ((0, .10, .02), (.07, .05, .06), (-.07, .05, .06), (0, .06, -.07), (.05, 0, -.11), (-.05, 0, -.11),
                (0, -.05, -.12), (.06, -.05, .08), (-.06, -.05, .08), (0, -.08, .09)):
    alle_p.append(np.array((x, ym + y, ZM + z))); alle_d.append(np.zeros(3))
alle_p.append(np.array((0, ym, H))); alle_d.append(np.zeros(3))
alle_p, alle_d = np.array(alle_p), np.array(alle_d)
K = np.linalg.norm(alle_p[:, None] - alle_p[None], axis=2)
gewichte = np.linalg.solve(K + 0.004 * np.eye(len(K)), alle_d)


def verformen(punkte):
    w_ = np.clip((punkte[:, 2] - (ZM - 0.115)) / 0.035, 0, 1)[:, None]
    return punkte + w_ * (np.linalg.norm(punkte[:, None] - alle_p[None], axis=2) @ gewichte)


for me_ in {o.data for o in bpy.context.scene.objects if o.type == "MESH" and o not in KLEIDUNG} | {netz}:
    co = np.array([v.co for v in me_.vertices])
    if len(co) and co[:, 2].max() > ZM - 0.09:
        for v, neu in zip(me_.vertices, verformen(co)):
            v.co = neu
rest = np.linalg.norm(bild(param, verformen(P)) - q, axis=1)
print("GESICHT nach dem Verformen: mittlere Abweichung %.1f Bildpunkte, größte %.1f (%s)" % (rest.mean(), rest.max(), namen[rest.argmax()]))

# Porträt auf Haut und Augen: direkt, wo die Porträtkamera hinsieht, sonst gespiegelt
foto = bpy.data.images.load(VORLAGE + "haut_portrait.png")
zur_kamera = R[:, 2]


def foto_material(name_m, bild_, grund, leucht):
    """Eine Beleuchtung für alles, was aus dem Porträt kommt: Grundfarbe plus Eigenlicht."""
    mat = bpy.data.materials.new(name_m); mat.use_nodes = True
    nt = mat.node_tree; bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.6; bsdf.inputs["Specular IOR Level"].default_value = 0.2
    tex = []
    for name in ("direkt", "gespiegelt"):
        um = nt.nodes.new("ShaderNodeUVMap"); um.uv_map = name
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bild_; t.extension = "MIRROR"
        nt.links.new(um.outputs[0], t.inputs["Vector"]); tex.append(t)
    anteil = nt.nodes.new("ShaderNodeAttribute"); anteil.attribute_name = "direkt_anteil"
    misch = nt.nodes.new("ShaderNodeMix"); misch.data_type = "RGBA"
    nt.links.new(anteil.outputs["Fac"], misch.inputs["Factor"])
    nt.links.new(tex[1].outputs["Color"], misch.inputs["A"]); nt.links.new(tex[0].outputs["Color"], misch.inputs["B"])
    halb = nt.nodes.new("ShaderNodeVectorMath"); halb.operation = "SCALE"; halb.inputs["Scale"].default_value = grund
    nt.links.new(misch.outputs["Result"], halb.inputs[0])
    nt.links.new(halb.outputs[0], bsdf.inputs["Base Color"])
    nt.links.new(misch.outputs["Result"], bsdf.inputs["Emission Color"]); bsdf.inputs["Emission Strength"].default_value = leucht
    return mat


def aufbringen(o):
    me = o.data
    me.update()
    co = np.array([v.co for v in me.vertices]); nor = np.array([v.normal for v in me.vertices])
    baum_ = baum(o)
    gewicht_direkt = np.zeros(len(co))
    for k, (p, n) in enumerate(zip(co, nor)):
        seite = float(n @ zur_kamera)
        spiegelseite = float((n * spiegel) @ zur_kamera)
        frei = baum_.ray_cast(Vector(p) + Vector(zur_kamera) * 0.002, Vector(zur_kamera))[0] is None
        a_, b_ = max(0.0, seite) ** 3 * (1.0 if frei else 0.05), max(0.0, spiegelseite) ** 3
        gewicht_direkt[k] = 1.0 if o != haut else (a_ + 1e-6) / (a_ + b_ + 2e-6)
        if p[0] > 0:  # ihre linke Seite zeigt das Porträt selbst
            gewicht_direkt[k] = max(gewicht_direkt[k], min(1.0, p[0] / 0.02))
    for name, punkte in (("direkt", co), ("gespiegelt", co * spiegel)):
        uv = me.uv_layers.new(name=name)
        pix = bild(param, punkte) / 887.0
        werte = np.empty((len(me.loops), 2), np.float32)
        for l in me.loops:
            werte[l.index] = (pix[l.vertex_index, 0], 1.0 - pix[l.vertex_index, 1])
        uv.data.foreach_set("uv", werte.ravel())
    me.attributes.new("direkt_anteil", "FLOAT", "POINT").data.foreach_set("value", gewicht_direkt.astype(np.float32))
    mat = foto_material("portrait", foto, 0.35, 0.62)
    alt = me.materials[0] if me.materials else None
    me.materials.clear(); me.materials.append(mat)
    haende = o == haut and alt is not None
    if haende:
        me.materials.append(alt)
    for f in me.polygons:
        f.material_index = 1 if haende and f.center.z < ZM - 0.24 else 0


toenen(haut, HAUT)
aufbringen(haut); aufbringen(augen)
