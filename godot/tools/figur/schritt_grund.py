# Grundkörper (MPFB) mit Augen und Schuhen, Arbeitsnetz und Hilfen für die Kleidung.
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
mac = TargetService.get_default_macro_info_dict()
mac.update(**KOERPERBAU)
mac["race"] = {"asian": 0.0, "caucasian": 1.0, "african": 0.0}
KOPFTEILE = []  # starre Teile am Kopf außer dem Haar (Brille)
koerper = HumanService.create_human(feet_on_ground=True, scale=0.1, macro_detail_dict=mac)
rig = HumanService.add_builtin_rig(koerper, "game_engine")
HumanService.set_character_skin(D + "skins/%s/%s.mhmat" % (HAUTTEXTUR, HAUTTEXTUR), koerper, skin_type="MAKESKIN")


def asset(ordner, name, art):
    return HumanService.add_mhclo_asset(D + ordner + "/" + name + "/" + name + ".mhclo", koerper, asset_type=art,
                                        material_type="MAKESKIN", subdiv_levels=1)


augen = asset("eyes", "high-poly", "Eyes")
schuhe = asset("clothes", SCHUHMODELL, "Clothes")
schuhe.name = "schuhe"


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
z_saum = SAUM * H
vorn_kopf = [v.co for v in netz.vertices if v.co.z > knochen["head"][0].z - 0.06 and abs(v.co.x) < 0.012]
nase_y = min(c.y for c in vorn_kopf)
KINN_Z = min(c.z for c in vorn_kopf if c.y < nase_y + 0.040)
z_kragen = min(KRAGEN * H, KINN_Z - 0.012)  # die Kleidung endet unter dem Kinn
schulter_x = knochen["upperarm_l"][0].x
urbild = bmesh.new(); urbild.from_mesh(netz); urbild.normal_update()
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


def rohr(bm, punkte, dicke, geschlossen=False, ecken=8):
    """Dünnes Rohr entlang der Punkte."""
    punkte = [Vector(p) for p in punkte]
    n = len(punkte)
    ringe = []
    for i, p in enumerate(punkte):
        vor = punkte[(i + 1) % n] if geschlossen or i + 1 < n else p
        zurueck = punkte[i - 1] if geschlossen or i > 0 else p
        t = (vor - zurueck).normalized()
        a = t.orthogonal().normalized(); b = t.cross(a)
        if ringe:  # ohne Verdrehung an den vorigen Ring anschließen
            a = (ringe[-1][0].co - punkte[i - 1]); a = (a - t * a.dot(t)).normalized(); b = t.cross(a)
        ringe.append([bm.verts.new(p + (a * math.cos(w) + b * math.sin(w)) * dicke) for w in (2 * math.pi * k / ecken for k in range(ecken))])
    for i in range(n if geschlossen else n - 1):
        r, s = ringe[i], ringe[(i + 1) % n]
        for k in range(ecken):
            bm.faces.new((r[k], r[(k + 1) % ecken], s[(k + 1) % ecken], s[k]))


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
