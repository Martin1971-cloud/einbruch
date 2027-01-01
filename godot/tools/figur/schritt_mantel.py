# Mantelschoß unter dem Sakko: Ringe nach den Maßen der Vorlage, die Beine nehmen ihn beim Gehen mit.
PX_M = (H + HAAR_UEBER) / 392     # Meter je Bildpunkt der Vorlage
MITTE_SEITE = AUSSCHNITT_X[2] + GESICHTSMITTE[2]
ECKEN = 96


def ueber_dem_sakko(sakko, punkt, mitte):
    """Schiebt einen Ringpunkt nach außen, wenn dort das Sakko weiter vorsteht (die Hände hängen weiter außen)."""
    weg = punkt - mitte
    richtung_ = weg.normalized()
    treffer = sakko.ray_cast(punkt + richtung_ * 0.045, -richtung_, 0.045)[0]
    return punkt if treffer is None else treffer + richtung_ * 0.008


def mantel_netz():
    zeilen, halb, vorn_, hinten = [np.array(spalte, float) for spalte in zip(*MANTEL)]
    stufen = np.arange(zeilen[0], zeilen[-1] + 0.1, 3.0)
    yc_ = knochen["head"][0].y
    m = anzug.matrix_world
    sakko = BVHTree.FromPolygons([m @ v.co for v in anzug.data.vertices], [list(f.vertices) for f in anzug.data.polygons])
    bm = bmesh.new()
    ringe = []
    for z_ in stufen:
        a = np.interp(z_, zeilen, halb) * PX_M
        tv = (np.interp(z_, zeilen, vorn_) - MITTE_SEITE) * PX_M
        th = (MITTE_SEITE - np.interp(z_, zeilen, hinten)) * PX_M
        ring = []
        for k in range(ECKEN):
            w = 2 * math.pi * k / ECKEN
            sx, sy = math.sin(w), math.cos(w)
            x = a * math.copysign(abs(sx) ** 0.85, sx)
            y = yc_ - (tv - th) / 2 - (tv + th) / 2 * math.copysign(abs(sy) ** 0.85, sy)
            z = (392 - z_) * PX_M
            punkt = Vector((x, y, z))
            ring.append(bm.verts.new(ueber_dem_sakko(sakko, punkt, Vector((0.0, yc_, z))) if z > 0.46 * H else punkt))
        ringe.append(ring)
    for oben, unten in zip(ringe, ringe[1:]):
        for k in range(ECKEN):
            bm.faces.new((oben[k], unten[k], unten[(k + 1) % ECKEN], oben[(k + 1) % ECKEN]))
    bm.normal_update()
    return bm, stufen


def mantel_gewichte(obj, stufen):
    """Oben hängt der Schoß am Becken, nach unten folgt er immer mehr dem Oberschenkel derselben Seite."""
    weich_ = lambda t: max(0.0, min(1.0, t)) ** 2 * (3 - 2 * max(0.0, min(1.0, t)))
    gruppe = {n: obj.vertex_groups.new(name=n) for n in ("pelvis", "thigh_l", "thigh_r")}
    huefte, fuss_ = knochen["thigh_l"][0], knochen["foot_l"][0]
    spreizung = (fuss_.x - huefte.x) / (huefte.z - fuss_.z)  # so schräg stehen die Beine in Ruhe
    for v in obj.data.vertices:
        zeile = 392 - v.co.z / PX_M
        bein_ = 0.85 * weich_((zeile - 180) / 80)
        links = weich_((v.co.x + 0.07) / 0.14)
        gruppe["pelvis"].add([v.index], 1.0 - bein_, "REPLACE")
        gruppe["thigh_l"].add([v.index], bein_ * links, "REPLACE")
        gruppe["thigh_r"].add([v.index], bein_ * (1.0 - links), "REPLACE")
        # beim Stehen und Gehen schließen sich die Beine und ziehen den Stoff nach innen: vorab nach außen
        v.co.x += (2 * links - 1) * bein_ * max(0.0, huefte.z - v.co.z) * spreizung


bm, stufen = mantel_netz()
me = bpy.data.meshes.new("mantel"); bm.to_mesh(me); bm.free()
for f in me.polygons:
    f.use_smooth = True
mantel = bpy.data.objects.new("mantel", me); bpy.context.collection.objects.link(mantel)
mantel_gewichte(mantel, stufen)
mantel["seiten_ruhig"] = True
mantel.modifiers.new("skelett", "ARMATURE").object = rig
huelle = mantel.modifiers.new("ueber_der_hose", "SHRINKWRAP")  # kein Bein darf durch den Stoff stoßen
huelle.target, huelle.wrap_method, huelle.wrap_mode, huelle.offset = anzug, "NEAREST_SURFACEPOINT", "OUTSIDE", 0.008
ruhig = mantel.modifiers.new("glatt", "SMOOTH"); ruhig.factor, ruhig.iterations = 0.5, 4
mantel.parent = rig
KLEIDUNG.append(mantel)
