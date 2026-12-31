# Pullover mit Bündchen und Rippen und eine hoch sitzende Hose, beides aus der Körperfläche geschnitten.
z_bund = BUND * H
# Gesäß etwas flacher, wie in der Vorlage
ym = sum(v.co.y for v in urbild.verts if 0.48 * H < v.co.z < 0.62 * H) / max(1, sum(1 for v in urbild.verts if 0.48 * H < v.co.z < 0.62 * H))
for v in urbild.verts:
    w = max(0.0, 1.0 - abs(v.co.z - 0.53 * H) / (0.09 * H))
    if v.co.y > ym and abs(v.co.x) < 0.2:
        v.co.y -= (v.co.y - ym) * 0.22 * w
# Strick zeichnet keine Körperdetails nach: die Vorderseite des Brustkorbs vorab glätten
brust = [v for v in urbild.verts if 0.66 * H < v.co.z < 0.78 * H and v.co.y < -0.04 and abs(v.co.x) < 0.17]
for _ in range(12):
    bmesh.ops.smooth_vert(urbild, verts=brust, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
urbild.normal_update()
haut_bvh = BVHTree.FromBMesh(urbild)


# ---------------- Pullover (in die Hose gesteckt) mit Rollkragen, Bündchen und Rippen
schnitte = [((0, 0, z_bund - 0.035), (0, 0, 1)), ((0, 0, z_kragen), (0, 0, 1))]
for s in "lr":
    a, b = knochen["lowerarm_" + s][0], knochen["hand_" + s][0]
    r = (b - a).normalized()
    schnitte.append((b - r * 0.008, r))


def pulli_wahl(c, teile):
    if teile & {"arm"} or (abs(c.x) > schulter_x and c.z > z_bund):
        return abs(c.x) < schulter_x + 0.02 or arm_lage(c)[0] > 0.008
    if teile <= {"hand"}:
        return arm_lage(c)[0] > 0.008
    return z_bund - 0.035 < c.z < z_kragen and not teile & {"bein", "fuss"}


bm = stueck("pulli", pulli_wahl, schnitte, 3)
glaetten(bm, 14)
rippe = bm.verts.layers.float.new("rippe")
ziel = {}
for v in bm.verts:
    am_arm = abs(v.co.x) > schulter_x + 0.015
    if am_arm:
        rest, achse, r = arm_lage(v.co)
        quer = r.orthogonal().normalized()
        d = v.co - achse
        winkel = math.atan2(d.dot(r.cross(quer)), d.dot(quer)); zahl = 22
    else:
        rest = 1.0
        winkel = math.atan2(v.co.x / 0.16, -(v.co.y - knochen["spine_02"][0].y) / 0.10); zahl = 58
    welle = math.sin(winkel * zahl)
    hals = knochen["neck_01"][0].z + 0.02
    weite = 0.0075
    if v.co.z > hals:  # umgeschlagener Rollkragen
        weite = 0.013 if v.co.z > hals + 0.016 else 0.010
    if rest < 0.055:   # umgeschlagenes Bündchen
        weite = 0.0125
    if v.co.z < z_bund + 0.01:  # steckt unter dem Hosenbund
        weite = 0.0055
    ziel[v] = (weite, welle)
for v, (weite, welle) in ziel.items():
    v[rippe] = welle
abstand_halten(bm, 0.004)
for v, (weite, welle) in ziel.items():
    p, n, _i, _d = haut_bvh.find_nearest(v.co)
    v.co += v.normal * (weite - 0.004 + 0.0014 * welle)
abstand_halten(bm, 0.0045)
pulli = als_objekt("pulli", bm, stoff("strick", PULLI, rippen=True), 0.0015)

# ---------------- Hose mit hohem Bund, gerade fallend, Bügelfalte und Umschlag
schnitte = [((0, 0, z_bund), (0, 0, 1)), ((0, 0, z_saum), (0, 0, 1))]


def hose_wahl(c, teile):
    return z_saum < c.z < z_bund and not teile & {"arm", "hand"} and abs(c.x) < 0.27


def bein_soll(z):
    f = z / H
    for (f0, b0, t0), (f1, b1, t1) in zip(BEIN, BEIN[1:]):
        if f <= f1:
            u = max(0.0, (f - f0) / (f1 - f0))
            return (b0 + (b1 - b0) * u) * H / 2, (t0 + (t1 - t0) * u) * H / 2
    return BEIN[-1][1] * H / 2, BEIN[-1][2] * H / 2


def hose_formen(bm, extra):
    schritt = knochen["thigh_l"][0].z - 0.11
    for v in bm.verts:
        if v.co.z < schritt:  # unter dem Schritt: Hosenbein in der Form der Vorlage, nicht am Bein anliegend
            achse = bein_achse(v.co)
            d = Vector((v.co.x - achse.x, v.co.y - achse.y, 0))
            a, b = bein_soll(v.co.z)
            richtung = d.normalized()
            soll = 1.0 / math.sqrt((richtung.x / a) ** 2 + (richtung.y / b) ** 2)
            misch = max(0.0, min(1.0, (schritt - v.co.z) / 0.10))
            v.co += richtung * (soll - d.length) * misch
            falte = max(0.0, 1.0 - abs(richtung.x * soll) / 0.012)
            v.co.y += (-0.006 if richtung.y < 0 else 0.004) * falte * misch
    bm.normal_update()
    for v in bm.verts:
        um = 0.004 if v.co.z < z_saum + 0.055 else 0.0
        bund = 0.003 if v.co.z > z_bund - 0.038 else 0.0
        oben = max(0.0, min(1.0, (v.co.z - schritt) / 0.06))
        v.co += v.normal * (extra * oben + um + bund)


bm = stueck("hose", hose_wahl, schnitte, 2)
glaetten(bm, 8)
hose_formen(bm, 0.009)
abstand_halten(bm, 0.007)
glaetten(bm, 3, 0.4)
abstand_halten(bm, 0.007)
for f in bm.faces:
    c = f.calc_center_median()
    f.material_index = 1 if c.z > z_bund - 0.038 else 0
me_slots = [f.material_index for f in bm.faces]
hose = als_objekt("hose", bm, stoff("wolle", HOSE), 0.002)
hose.data.materials.append(stoff("gurt", GURT, 0.6))
for f, i in zip(hose.data.polygons, me_slots):
    f.material_index = i
schnalle_y = min((v.co.y for v in hose.data.vertices if abs(v.co.x) < 0.03 and abs(v.co.z - (z_bund - 0.019)) < 0.015))
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, schnalle_y - 0.002, z_bund - 0.019))
schnalle = bpy.context.object; schnalle.scale = (0.045, 0.006, 0.032)
schnalle.data.materials.append(stoff("metall", (170, 150, 110), 0.35))
schnalle.parent = rig; schnalle.parent_type = "BONE"; schnalle.parent_bone = "pelvis"
schnalle.matrix_world = Matrix.LocRotScale(Vector((0, schnalle_y - 0.002, z_bund - 0.019)), None, Vector((0.045, 0.006, 0.032)))
KLEIDUNG = [bpy.data.objects["pulli"], hose]
