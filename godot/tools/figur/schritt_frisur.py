# Frisur direkt aus den vier Vorlagen: Raum, den alle Ansichten als Haar zulassen, mit den Farben der Vorlage.
H_haar = H + HAAR_UEBER
PX = H_haar / 392          # Meter je Bildpunkt der Vorlage
yc = knochen["head"][0].y
V = [dict(np.load(VORLAGE + "ansicht%d.npz" % i)) for i in (1, 2, 3, 4)]
# Bildrechts zeigt je Ansicht auf: vorn +x, rechte Seite -y, hinten -x, linke Seite +y
ACHSE = ((0, 1), (1, -1), (0, -1), (1, 1))
NAH = (np.array((0, -1, 0)), np.array((-1, 0, 0)), np.array((0, 1, 0)), np.array((1, 0, 0)))  # Richtung zur Kamera


def bildpunkt(p, i):
    achse, vz = ACHSE[i]
    off = vz * (p[:, achse] - (yc if achse == 1 else 0.0))
    u = ((off / PX + V[i]["mitte"] - V[i]["x0"]) * 10).astype(int)
    v = ((392 - p[:, 2] / PX) * 10).astype(int)
    return np.clip(u, 0, KOPF_BREITE * 10 - 1), np.clip(v, 0, KOPF_HOCH * 10 - 1)


for v_ in V:
    r_ = 22  # Bildpunkte des vergrößerten Ausschnitts, rund 1 cm
    gross = v_["koerper"].astype(bool)
    for dx_, dy_ in ((r_, 0), (-r_, 0), (0, r_ // 2), (0, -r_ // 2), (r_ * 2 // 3, r_ * 2 // 3), (-r_ * 2 // 3, r_ * 2 // 3)):
        gross = gross | np.roll(v_["koerper"].astype(bool), (dy_, dx_), (0, 1))
    v_["rand"] = gross

D_V = 0.002
halb_x = max(0.16, KOPF_BREITE * PX / 2 + 0.01)
xs = np.arange(-halb_x, halb_x, D_V); ys = np.arange(yc - 0.21, yc + 0.17, D_V); zs = np.arange(H_haar - max(0.27, KOPF_HOCH * PX + 0.01), H_haar + 0.004, D_V)
G = np.stack(np.meshgrid(xs, ys, zs, indexing="ij"), -1).reshape(-1, 3)
voll = np.ones(len(G), bool)
for i in range(4):
    u, v = bildpunkt(G, i)
    haar, koerper = V[i]["haar"][v, u] > 0, V[i]["koerper"][v, u] > 0
    voll &= V[i]["rand"][v, u] > 0
    if i != 2:  # wo die Vorlage Haut zeigt, darf auf der Kameraseite kein Haar liegen
        nah = (G - (0, yc, 0)) @ NAH[i] > -0.012
        voll &= haar | ~nah

FOTO = dict(np.load(VORLAGE + "portrait.npz"))
ZUR_KAMERA = drehung(*KAMERA[:3])[:, 2]


def fotopunkt(p):
    px = bild(KAMERA, p)
    return np.clip(px[:, 0].astype(int), 0, 886), np.clip(px[:, 1].astype(int), 0, 886)


fu, fv = fotopunkt(G)
foto_haar = FOTO["haar"][fv, fu]
PERSON = dict(np.load(VORLAGE + "person.npz"))
voll &= PERSON["person"][fv, fu]  # nichts vor dem Hintergrund des Porträts
kopf_bvh = BVHTree.FromPolygons([v.co.copy() for v in netz.vertices], [list(f.vertices) for f in netz.polygons])
weg_von_kamera = Vector(-ZUR_KAMERA)
for i in np.nonzero(voll & ~PERSON["haar"][fv, fu])[0]:
    if kopf_bvh.ray_cast(Vector(G[i]), weg_von_kamera)[0] is not None:  # läge im Porträt vor Haut
        voll[i] = False

# Querschnitt rund statt kastig: je Höhe eine Superellipse in den Umriss, über die Höhe geglättet
nz = len(zs)
grenzen = np.full((nz, 4), np.nan)
ebene = np.round((G[:, 2] - zs[0]) / D_V).astype(int)
for iz in range(nz):
    p = G[(ebene == iz) & voll]
    if len(p):
        grenzen[iz] = p[:, 0].min(), p[:, 0].max(), p[:, 1].min(), p[:, 1].max()
da = np.nonzero(~np.isnan(grenzen[:, 0]))[0]
for j in range(4):
    reihe = np.interp(np.arange(nz), da, grenzen[da, j])
    grenzen[:, j] = np.convolve(np.pad(reihe, 4, mode="edge"), np.ones(9) / 9, "valid")
g = grenzen[ebene]
cx, cy = (g[:, 0] + g[:, 1]) / 2, (g[:, 2] + g[:, 3]) / 2
a, b = (g[:, 1] - g[:, 0]) / 2 + 2 * D_V, (g[:, 3] - g[:, 2]) / 2 + 2 * D_V
voll &= (np.abs(G[:, 0] - cx) / a) ** 2.4 + (np.abs(G[:, 1] - cy) / b) ** 2.4 <= 1.0

# Kopf aussparen; wo eine Ansicht Haar zeigt, liegt aber eine dünne Schicht auf dem Kopf
bvh = BVHTree.FromPolygons([v.co.copy() for v in netz.vertices], [list(f.vertices) for f in netz.polygons])
nahbei = (np.abs(G[:, 0]) < 0.105) & (np.abs(G[:, 1] - yc) < 0.135) & (G[:, 2] > H - 0.2)
bildhaar = [V[i]["haar"][bildpunkt(G, i)[1], bildpunkt(G, i)[0]] > 0 for i in range(4)]
schicht = 0
kappe = np.zeros(len(G), bool)
for i in np.nonzero(nahbei)[0]:
    p = Vector(G[i])
    n0, normale, _f, abstand = bvh.find_nearest(p)
    if abstand > 0.04:
        continue
    hoehe = (p - n0).dot(normale)
    if hoehe < 0.0025:
        voll[i] = False
    elif hoehe < 0.0095:
        sieht = [k for k in range(4) if normale.dot(Vector(NAH[k])) > 0.3]  # jede Ansicht, die die Stelle sieht, muss Haar zeigen
        kamera = bool(sieht) and all(bildhaar[k][i] for k in sieht)
        scheitel = normale.z > 0.55 and p.z > H - 0.05 and (bildhaar[0][i] or bildhaar[2][i])
        kappe[i] = scheitel
        foto = normale.dot(Vector(ZUR_KAMERA)) > 0.3
        if foto:
            kamera = bool(foto_haar[i])
        kamera = kamera and hoehe < 0.0075
        kappe[i] |= HAAR_KURZ and kamera  # kurzes Haar ist nur diese Schicht, das Glätten darf sie nicht abtragen
        if (kamera or scheitel) and not voll[i]:
            voll[i] = True; schicht += 1
print("HUELLE Deckschicht Voxel:", schicht)

feld = voll.reshape(len(xs), len(ys), len(zs))


def weich(f, achse, sigma):
    r = int(3 * sigma) + 1
    kern = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2); kern /= kern.sum()
    return sum(w_ * np.roll(f, s_, axis=achse) for s_, w_ in zip(range(-r, r + 1), kern))


# Fetzen und Stufen weg: Feld weichzeichnen (in der Höhe stärker) und neu abschneiden
glatt = feld.astype(np.float32)
for achse, sigma in ((0, 1.1), (1, 1.1), (2, 2.0)):
    glatt = weich(glatt, achse, sigma)
feld = (glatt > 0.46) | kappe.reshape(len(xs), len(ys), len(zs))  # der Scheitel bleibt geschlossen
feld = np.pad(feld, 1)
# Das Gesicht bleibt frei, aus jedem Winkel: unterhalb der Brauen liegt vorn kein Haar
AUGE_Z = max(v.co.z for v in augen.data.vertices) - 0.016
X_, Y_, Z_ = np.meshgrid(xs, ys, zs, indexing="ij")
f0, f1, f2 = GESICHT_FREI
gesichtsraum = ((Y_ < yc - 0.040) & (Z_ < AUGE_Z + f0) & (np.abs(X_) < 0.085)) | ((Y_ < yc - 0.055) & (Z_ < AUGE_Z + f1)) | ((Y_ < yc - 0.055) & (Z_ < AUGE_Z + f2) & (np.abs(X_) < 0.045))
feld[1:-1, 1:-1, 1:-1] &= ~gesichtsraum
# Hinten nicht weiter abstehen als in den beiden Seitenvorlagen
tiefe = np.full(len(zs), -1.0)
for k, z in enumerate(zs):
    zeile = int((392 - z / PX) * 10)
    werte = []
    for i, rand in ((1, 0), (3, -1)):
        spalten = np.nonzero(V[i]["haar"][max(0, zeile - 5):zeile + 5].any(axis=0))[0]
        if len(spalten):
            werte.append(abs(spalten[rand] / 10 + float(V[i]["x0"]) - float(V[i]["mitte"])) * PX)
    if werte:
        tiefe[k] = sum(werte) / len(werte) + 0.002
feld[1:-1, 1:-1, 1:-1] &= (Y_ - yc) <= tiefe[None, None, :]
# Seitlich ebenso: Breite je Höhe und Seite aus Vorder- und Rückansicht (hinten ist gespiegelt)
breite = np.full((2, len(zs)), -1.0)
for k, z in enumerate(zs):
    zeile = int((392 - z / PX) * 10)
    for seite_ in (0, 1):  # 0 = +x, 1 = -x
        werte = []
        for i, rand in ((0, (-1, 0)[seite_]), (2, (0, -1)[seite_])):
            spalten = np.nonzero(V[i]["haar"][max(0, zeile - 5):zeile + 5].any(axis=0))[0]
            if len(spalten):
                werte.append(abs(spalten[rand] / 10 + float(V[i]["x0"]) - float(V[i]["mitte"])) * PX)
        if werte:
            breite[seite_, k] = sum(werte) / len(werte) + 0.002
feld[1:-1, 1:-1, 1:-1] &= (X_ <= breite[0][None, None, :]) & (-X_ <= breite[1][None, None, :])
# nur der zusammenhängende Haarkörper bleibt, keine schwebenden Stücke
teil = np.zeros_like(feld)
saat = np.argwhere(feld)
teil[tuple(saat[saat[:, 2].argmax()])] = True
while True:
    neu = teil.copy()
    for achse in range(3):
        neu |= np.roll(teil, 1, achse) | np.roll(teil, -1, achse)
    neu &= feld
    if neu.sum() == teil.sum():
        break
    teil = neu
print("HUELLE schwebende Voxel entfernt:", int(feld.sum() - teil.sum()))
feld = teil

ecken, flaechen, nummer = [], [], {}
for achse in range(3):
    for vz in (1, -1):
        rand = feld & ~np.roll(feld, -vz, axis=achse)
        a1, a2 = [a for a in range(3) if a != achse]
        for zelle in np.argwhere(rand):
            f = []
            for d1, d2 in ((0, 0), (1, 0), (1, 1), (0, 1)):
                e = [zelle[0], zelle[1], zelle[2]]
                e[achse] += 1 if vz > 0 else 0; e[a1] += d1; e[a2] += d2
                e = tuple(e)
                if e not in nummer:
                    nummer[e] = len(ecken); ecken.append(e)
                f.append(nummer[e])
            aussen = 1 if achse != 1 else -1
            flaechen.append(f if vz * aussen > 0 else f[::-1])
ecken = (np.array(ecken) - 1.5) * D_V + (xs[0], ys[0], zs[0])
bm = bmesh.new()
bv = [bm.verts.new(e) for e in ecken]
for f in flaechen:
    bm.faces.new([bv[j] for j in f])
for _ in range(26):
    bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.55, use_axis_x=True, use_axis_y=True, use_axis_z=True)


def nackenhaar(bm):
    """Kurzes Haar am Hinterkopf: die Kopffläche, auf der die Rückansicht Haar zeigt, liegt knapp über der Haut."""
    kopf = bmesh.new(); kopf.from_mesh(netz)
    bmesh.ops.subdivide_edges(kopf, edges=[e for e in kopf.edges if e.verts[0].co.z > H - 0.25], cuts=3, use_grid_fill=True)
    kopf.normal_update(); kopf.verts.ensure_lookup_table(); kopf.verts.index_update()
    co = np.array([v.co for v in kopf.verts])
    u, v = bildpunkt(co, 2)
    # nur hinter der Kopfachse und zwischen den Ohren: sonst träfen auch Mundraum und Ohren
    hat = (V[2]["haar"][v, u] > 0) & (co[:, 2] > H - 0.25) & (co[:, 1] > yc + 0.012) & (np.abs(co[:, 0]) < 0.068)
    neu = {}
    for f in kopf.faces:
        if f.normal.y > 0.2 and all(hat[p.index] for p in f.verts):
            ecken_ = [neu.get(p.index) or neu.setdefault(p.index, bm.verts.new(p.co + p.normal * 0.0035)) for p in f.verts]
            bm.faces.new(ecken_)
    kopf.free()


if HAAR_KURZ:
    nackenhaar(bm)
bm.normal_update()
bm.verts.index_update()

# Farbe je Punkt aus den Ansichten, gewichtet nach Blickrichtung
def farbe_aus_vorlage(P, N):
    summe, gewicht = np.zeros((len(P), 3)), np.zeros(len(P))
    for i in range(4):
        u, v = bildpunkt(P, i)
        w = np.clip(N @ NAH[i], 0, 1) ** 4 + 1e-4
        w *= np.where(V[i]["haar"][v, u] > 0, 1.0, 0.02)
        summe += V[i]["farbe"][v, u] * w[:, None]; gewicht += w
    f4 = summe / gewicht[:, None]
    hell = lambda c: c @ (0.3, 0.6, 0.1)
    u, v = fotopunkt(P)
    w = np.clip((N @ ZUR_KAMERA - 0.15) / 0.4, 0, 1) * FOTO["haar"][v, u]
    if not FARBABGLEICH:  # mehrfarbig (Mütze und Haar): Farben der Ansichten behalten
        f = f4 * (1 - w[:, None]) + FOTO["farbe"][v, u] * w[:, None]
        oben = np.clip((N[:, 2] - 0.25) / 0.4, 0, 1)[:, None]  # von oben sieht keine Ansicht: eine ruhige Farbe
        f = f * (1 - oben) + np.median(f[oben[:, 0] == 0][P[oben[:, 0] == 0, 2] > H - 0.02], axis=0) * oben
        return (np.clip(f * HAAR_HELL, 0, 255) / 255.0) ** 2.2
    ziel = FOTO["farbe"][FOTO["haar"]].astype(float)
    ziel = ziel[np.argsort(hell(ziel))]
    stufen = np.array([t.mean(0) for t in np.array_split(ziel, 64)])
    quelle = np.sort(hell(np.concatenate([v_["farbe"][v_["haar"] > 0] for v_ in V]).astype(float)))
    rang = np.searchsorted(quelle, hell(f4)) / len(quelle)
    f4 = stufen[np.clip((0.15 + 0.7 * rang) * 64, 0, 63).astype(int)]
    f = f4 * (1 - w[:, None]) + FOTO["farbe"][v, u] * w[:, None]
    return (np.clip(f * HAAR_HELL, 0, 255) / 255.0) ** 2.2


P = np.array([v.co for v in bm.verts])
farben = farbe_aus_vorlage(P, np.array([v.normal for v in bm.verts])) * HAAR_UNTERGRUND
kanten = np.array([[v.index for v in e.verts] for e in bm.edges])


def fuellen(gut):
    """Stellen außerhalb von gut übernehmen die Farbe von den Nachbarn, Ring für Ring."""
    while not gut.all():
        summe, zahl = np.zeros_like(farben), np.zeros(len(P))
        for a_, b_ in ((0, 1), (1, 0)):
            aus = gut[kanten[:, b_]]
            np.add.at(summe, kanten[aus, a_], farben[kanten[aus, b_]]); np.add.at(zahl, kanten[aus, a_], 1)
        neu = ~gut & (zahl > 0)
        if not neu.any():
            break
        farben[neu] = summe[neu] / zahl[neu, None]
        gut = gut | neu


if HAAR_SATT:  # Kopfschmuck ist grauer als das Haar und wird eigens gebaut: seine Stellen aus dem Haar ringsum füllen
    fuellen(1 - farben.min(1) / np.maximum(1e-6, farben.max(1)) >= HAAR_SATT)
for _ in range(HAAR_GLAETTEN):  # ohne Strähnen: Farbflecken zwischen den Ansichten verlaufen lassen
    summe, zahl = farben.copy(), np.ones(len(P))
    for a_, b_ in ((0, 1), (1, 0)):
        np.add.at(summe, kanten[:, a_], farben[kanten[:, b_]]); np.add.at(zahl, kanten[:, a_], 1)
    farben = summe / zahl[:, None]
if KAPPE:  # Mütze einfarbig über ihrer schrägen Unterkante; dunkle Ausläufer darunter gehören nicht ins Haar
    zeile0, je_x, je_vorn = KAPPE
    kante = zeile0 + je_x * P[:, 0] / PX - je_vorn * (P[:, 1] - knochen["head"][0].y) / PX
    zeile = (H_haar - P[:, 2]) / PX
    muetze = zeile < kante
    hell_ = farben.sum(1)
    fuellen(~((zeile >= kante) & (zeile < kante + 14) & (hell_ < 0.55 * np.median(hell_[~muetze]))))
    farben[muetze] = np.median(farben[muetze], axis=0)
me = bpy.data.meshes.new("frisur"); bm.to_mesh(me); bm.free()
attr = me.color_attributes.new("vorlage", "FLOAT_COLOR", "POINT")
attr.data.foreach_set("color", np.c_[farben, np.ones(len(P))].astype(np.float32).ravel())
for f in me.polygons:
    f.use_smooth = True
m = bpy.data.materials.new("frisur"); m.use_nodes = True
nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]
bsdf.inputs["Roughness"].default_value = 0.5; bsdf.inputs["Specular IOR Level"].default_value = 0.2
a = nt.nodes.new("ShaderNodeAttribute"); a.attribute_name = "vorlage"
ko = nt.nodes.new("ShaderNodeTexCoord"); ab = nt.nodes.new("ShaderNodeMapping"); ra = nt.nodes.new("ShaderNodeTexNoise")
ab.inputs["Scale"].default_value = HAAR_KOERNUNG; ra.inputs["Scale"].default_value = 1.0
nt.links.new(ko.outputs["Object"], ab.inputs["Vector"]); nt.links.new(ab.outputs[0], ra.inputs["Vector"])
hub = nt.nodes.new("ShaderNodeMapRange")
hub.inputs["From Min"].default_value = 0.35; hub.inputs["From Max"].default_value = 0.65
hub.inputs["To Min"].default_value = 0.93; hub.inputs["To Max"].default_value = 1.07
nt.links.new(ra.outputs["Fac"], hub.inputs["Value"])
mal = nt.nodes.new("ShaderNodeVectorMath"); mal.operation = "SCALE"
nt.links.new(a.outputs["Color"], mal.inputs[0]); nt.links.new(hub.outputs[0], mal.inputs["Scale"])
halb = nt.nodes.new("ShaderNodeVectorMath"); halb.operation = "SCALE"; halb.inputs["Scale"].default_value = 0.35
nt.links.new(mal.outputs[0], halb.inputs[0])
nt.links.new(halb.outputs[0], bsdf.inputs["Base Color"])
nt.links.new(mal.outputs[0], bsdf.inputs["Emission Color"]); bsdf.inputs["Emission Strength"].default_value = 0.62
me.materials.append(m)
frisur = bpy.data.objects.new("frisur", me); bpy.context.scene.collection.objects.link(frisur)
print("HUELLE Voxel %d, Flächen %d" % (int(voll.sum()), len(me.polygons)))
HAARTEILE = [frisur]
