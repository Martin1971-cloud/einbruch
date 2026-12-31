# Grundkörper (MPFB), Kleidung aus der Körperfläche, Haut nur noch an Kopf, Hals und Händen.
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
mac = TargetService.get_default_macro_info_dict()
mac.update(gender=0.0, age=0.5, height=0.55, weight=0.34, muscle=0.42, cupsize=0.42, proportions=0.8)
mac["race"] = {"asian": 0.0, "caucasian": 1.0, "african": 0.0}
koerper = HumanService.create_human(feet_on_ground=True, scale=0.1, macro_detail_dict=mac)
rig = HumanService.add_builtin_rig(koerper, "game_engine")
HumanService.set_character_skin(D + "skins/young_caucasian_female/young_caucasian_female.mhmat", koerper, skin_type="MAKESKIN")


def asset(ordner, name, art):
    return HumanService.add_mhclo_asset(D + ordner + "/" + name + "/" + name + ".mhclo", koerper, asset_type=art,
                                        material_type="MAKESKIN", subdiv_levels=1)


augen = asset("eyes", "high-poly", "Eyes")
schuhe = asset("clothes", "shoes01", "Clothes")


def toenen(obj, rgb):
    """Textur behalten (Struktur), aber in der Zielfarbe: Helligkeit mal Farbe."""
    for m in obj.data.materials:
        nt = m.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        ein = bsdf.inputs["Base Color"]
        if not ein.is_linked:
            ein.default_value = [(c / 255) ** 2.2 for c in rgb] + [1]
            continue
        quelle = ein.links[0].from_socket
        grau = nt.nodes.new("ShaderNodeRGBToBW")
        mal = nt.nodes.new("ShaderNodeVectorMath"); mal.operation = "SCALE"
        nt.links.new(quelle, grau.inputs[0])
        mal.inputs[0].default_value = [(c / 255) ** 2.2 * 3.2 for c in rgb]
        nt.links.new(grau.outputs[0], mal.inputs["Scale"])
        nt.links.new(mal.outputs[0], ein)


toenen(schuhe, SCHUH)

# ---------------- Körper in Ruhehaltung als Arbeitsnetz (ohne Hilfsgeometrie)
for m in koerper.modifiers:
    if m.type == "MASK" and "helper" not in m.name.lower():
        m.show_viewport = False
arm_mod = [m for m in koerper.modifiers if m.type == "ARMATURE"]
for m in arm_mod:
    m.show_viewport = False
dg = bpy.context.evaluated_depsgraph_get()
netz = bpy.data.meshes.new_from_object(koerper.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
gruppen = [g.name for g in koerper.vertex_groups]
knochen = {b.name: (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local) for b in rig.data.bones}
H = max(v.co.z for v in netz.vertices)
z_bund, z_saum = BUND * H, SAUM * H
vorn_kopf = [v.co for v in netz.vertices if v.co.z > knochen["head"][0].z - 0.06 and abs(v.co.x) < 0.012]
nase_y = min(c.y for c in vorn_kopf)
KINN_Z = min(c.z for c in vorn_kopf if c.y < nase_y + 0.040)
z_kragen = min(KRAGEN * H, KINN_Z - 0.012)  # der Rollkragen endet unter dem Kinn
urbild = bmesh.new(); urbild.from_mesh(netz); urbild.normal_update()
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


def bereich(v, lagen):
    """Körperteil eines Punktes nach dem stärksten Knochengewicht."""
    w = {gruppen[i]: g for i, g in v[lagen].items() if gruppen[i] in knochen}
    if not w:
        return "rumpf"
    n = max(w, key=w.get)
    if n.startswith(("hand", "thumb", "index", "middle", "ring", "pinky")):
        return "hand"
    if n.startswith(("upperarm", "lowerarm")):
        return "arm"
    if n.startswith(("foot", "ball")):
        return "fuss"
    if n.startswith(("thigh", "calf")):
        return "bein"
    if n == "head":
        return "kopf"
    return "rumpf"


def seite(co):
    return "l" if co.x > 0 else "r"


def arm_lage(co):
    """Weg entlang des Arms bis zum Handgelenk: (Abstand zum Gelenk in m, Achsenpunkt, Richtung)."""
    s = seite(co)
    a, b = knochen["lowerarm_" + s][0], knochen["hand_" + s][0]
    r = (b - a).normalized()
    t = (co - a).dot(r)
    if t < 0:
        a2 = knochen["upperarm_" + s][0]
        r2 = (a - a2).normalized()
        return (b - a).length - t, a2 + r2 * (co - a2).dot(r2), r2
    return (b - a).length - t, a + r * t, r


def bein_achse(co):
    s = seite(co)
    huefte, knie, knoechel = knochen["thigh_" + s][0], knochen["calf_" + s][0], knochen["foot_" + s][0]
    a, b = (knie, knoechel) if co.z < knie.z else (huefte, knie)
    t = (co.z - a.z) / (b.z - a.z)
    return a.lerp(b, max(-0.2, min(1.2, t)))


def stueck(name, behalten, schnitte, teilungen):
    """Schneidet ein Teil der Körperfläche aus: erst saubere Schnittkanten, dann die Punktwahl, dann verfeinern."""
    bm = urbild.copy()
    lagen = bm.verts.layers.deform.verify()
    for ort, normale in schnitte:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=ort, plane_no=normale)
    weg = [f for f in bm.faces if not behalten(f.calc_center_median(), {bereich(v, lagen) for v in f.verts})]
    bmesh.ops.delete(bm, geom=weg, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    if teilungen:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=teilungen, use_grid_fill=True, smooth=0.6)
    bm.normal_update()
    return bm


def glaetten(bm, runden, faktor=0.5):
    innen = [v for v in bm.verts if not v.is_boundary]
    for _ in range(runden):
        bmesh.ops.smooth_vert(bm, verts=innen, factor=faktor, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()


def abstand_halten(bm, mindest):
    """Garantie gegen Durchscheinen: jeder Stoffpunkt liegt mindestens so weit außen über der Haut."""
    for v in bm.verts:
        p, n, _i, _d = haut_bvh.find_nearest(v.co)
        hoehe = (v.co - p).dot(n)
        if hoehe < mindest:
            v.co += n * (mindest - hoehe)
    bm.normal_update()


def als_objekt(name, bm, mat, dicke):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    obj = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(obj)
    for g in gruppen:
        obj.vertex_groups.new(name=g)
    me.materials.clear(); me.materials.append(mat)
    for f in me.polygons:
        f.material_index = 0; f.use_smooth = True
    mod = obj.modifiers.new("skelett", "ARMATURE"); mod.object = rig
    if dicke:
        so = obj.modifiers.new("stoffdicke", "SOLIDIFY"); so.thickness = dicke; so.offset = 1.0
    obj.parent = rig
    return obj


def stoff(name, rgb, rau=0.95, rippen=False):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rau
    bsdf.inputs["Specular IOR Level"].default_value = 0.15
    farbe = [(c / 255) ** 2.2 for c in rgb]
    rausch = nt.nodes.new("ShaderNodeTexNoise"); rausch.inputs["Scale"].default_value = 260
    koord = nt.nodes.new("ShaderNodeTexCoord")
    nt.links.new(koord.outputs["Object"], rausch.inputs["Vector"])
    hub = nt.nodes.new("ShaderNodeMapRange")
    hub.inputs["From Min"].default_value = 0.3; hub.inputs["From Max"].default_value = 0.7
    hub.inputs["To Min"].default_value = 0.82; hub.inputs["To Max"].default_value = 1.18
    nt.links.new(rausch.outputs["Fac"], hub.inputs["Value"])
    mal = nt.nodes.new("ShaderNodeVectorMath"); mal.operation = "SCALE"
    mal.inputs[0].default_value = farbe
    nt.links.new(hub.outputs[0], mal.inputs["Scale"])
    aus = mal.outputs[0]
    if rippen:  # Rippen auch als Farbe, damit sie aus der Spielentfernung lesbar bleiben
        attr = nt.nodes.new("ShaderNodeAttribute"); attr.attribute_name = "rippe"
        h2 = nt.nodes.new("ShaderNodeMapRange")
        h2.inputs["From Min"].default_value = -1; h2.inputs["From Max"].default_value = 1
        h2.inputs["To Min"].default_value = 0.72; h2.inputs["To Max"].default_value = 1.12
        nt.links.new(attr.outputs["Fac"], h2.inputs["Value"])
        m2 = nt.nodes.new("ShaderNodeVectorMath"); m2.operation = "SCALE"
        nt.links.new(aus, m2.inputs[0]); nt.links.new(h2.outputs[0], m2.inputs["Scale"])
        aus = m2.outputs[0]
    nt.links.new(aus, bsdf.inputs["Base Color"])
    return m


# ---------------- Pullover (in die Hose gesteckt) mit Rollkragen, Bündchen und Rippen
schulter_x = knochen["upperarm_l"][0].x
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

# ---------------- Haut: nur noch Kopf, Hals und Hände (alles unter Stoff wird entfernt)
kopf_schnitte = [((0, 0, z_kragen - 0.03), (0, 0, 1))]
for s in "lr":
    a, b = knochen["lowerarm_" + s][0], knochen["hand_" + s][0]
    r = (b - a).normalized()
    kopf_schnitte.append((b - r * 0.035, r))


def haut_wahl(c, teile):
    if c.z > z_kragen - 0.03 and abs(c.x) < 0.2:
        return True
    return abs(c.x) > schulter_x + 0.05 and arm_lage(c)[0] < 0.035


bm = stueck("haut", haut_wahl, kopf_schnitte, 0)
haut_mat = netz.materials[0]
haut = als_objekt("haut", bm, haut_mat, 0.0)
haut.modifiers.new("fein", "SUBSURF").render_levels = 2
pruefnetz = bpy.data.meshes.new("pruefnetz"); urbild.to_mesh(pruefnetz)  # der Körper, der wirklich eingekleidet wird
koerper.hide_render = True; koerper.hide_viewport = True
# Unsichtbare Körpermasken der Assets dürfen die neuen Teile nicht beschneiden
for o in (augen, schuhe):
    o.hide_render = False
