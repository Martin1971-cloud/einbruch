# Anzug aus den MakeHuman-Paketen (Sakko, Hemd, Krawatte, Hose); Farben und Weste kommen später aus den Vorlagen.
haut_bvh = BVHTree.FromBMesh(urbild)


def verfeinern(obj, teilungen):
    """Netz selbst unterteilen: genug Punkte für die Farben, und die Punktzahl bleibt beim Posieren gleich."""
    for mod in list(obj.modifiers):
        if mod.type != "ARMATURE":
            obj.modifiers.remove(mod)
    bm = bmesh.new(); bm.from_mesh(obj.data)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=teilungen, use_grid_fill=True, smooth=0.6)
    bm.to_mesh(obj.data); bm.free()
    for f in obj.data.polygons:
        f.use_smooth = True


anzug = asset("clothes", ANZUGMODELL, "Clothes")
anzug.name = "anzug"
verfeinern(anzug, 3)
# Die Schultern des Anzugs stehen höher als in der Vorlage: nach außen hin absenken
weich_ = lambda t: max(0.0, min(1.0, t)) ** 2 * (3 - 2 * max(0.0, min(1.0, t)))
for v in anzug.data.vertices:
    v.co.z -= SCHULTER_ABFALL * weich_((abs(v.co.x) - 0.05) / 0.10) * weich_((v.co.z - 0.73 * H) / 0.10)


def teile_merken(obj):
    """Hemd und Krawatte an der Originaltextur erkennen, solange sie noch da ist (0 Stoff, 1 Hemd, 2 Krawatte)."""
    bild_ = bpy.data.images.load(D + "clothes/%s/%s_diffuse.png" % (ANZUGMODELL, ANZUGMODELL))
    b, h = bild_.size
    farbe = np.array(bild_.pixels[:]).reshape(h, b, 4)[:, :, :3]
    uv = obj.data.uv_layers.active.data
    klasse = np.zeros(len(obj.data.vertices), np.int32)
    for l in obj.data.loops:
        u, v = uv[l.index].uv
        r, g, blau = farbe[int(v % 1 * (h - 1)), int(u % 1 * (b - 1))]
        if min(r, g, blau) > 0.45:
            klasse[l.vertex_index] = 1
        elif blau > r + 0.04 and obj.data.vertices[l.vertex_index].co.z > 0.62 * H:
            klasse[l.vertex_index] = 2
    co = np.array([v.co for v in obj.data.vertices])
    blaue = co[klasse == 2]
    for i in np.nonzero((klasse != 2) & (np.abs(co[:, 0]) < 0.045) & (co[:, 2] > 0.62 * H))[0]:  # auch die Streifen zwischen dem Blau
        if len(blaue) and np.min(np.linalg.norm(blaue - co[i], axis=1)) < 0.012:
            klasse[i] = 2
    obj.data.attributes.new("teil", "INT", "POINT").data.foreach_set("value", klasse)
    print("ANZUG Hemdpunkte %d, Krawattenpunkte %d" % ((klasse == 1).sum(), (klasse == 2).sum()))


def beine_glaetten(obj, runden):
    """Die Hose fällt in der Vorlage gerade: Knie- und Wadenform der Vorlage-Anzugs ausbügeln."""
    bm = bmesh.new(); bm.from_mesh(obj.data)
    skala = obj.matrix_world.to_scale().z
    beine = [v for v in bm.verts if 0.08 < v.co.z * skala < 0.45 * H and not v.is_boundary]
    for _ in range(runden):
        bmesh.ops.smooth_vert(bm, verts=beine, factor=0.6, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(obj.data); bm.free()


def beine_formen(obj):
    """Jedes Hosenbein je Höhe auf Breite und Tiefe der Vorlage bringen: gerader Fall statt Wadenform."""
    co = np.array([v.co for v in obj.data.vertices])
    hoehen, breiten_, tiefen = [np.array(spalte) for spalte in zip(*BEIN)]
    stufen = np.arange(0.06 * H, 0.46 * H, 0.01)
    for seite_ in (1, -1):
        bein_ = (co[:, 0] * seite_ > 0) & (co[:, 2] < 0.46 * H) & (np.abs(co[:, 0]) < 0.3)
        mitte, faktor = np.zeros((len(stufen), 2)), np.ones((len(stufen), 2))
        for k, z in enumerate(stufen):
            p = co[bein_ & (np.abs(co[:, 2] - z) < 0.02)][:, :2]
            mitte[k] = (p.min(0) + p.max(0)) / 2
            soll = np.array((np.interp(z / H, hoehen, breiten_), np.interp(z / H, hoehen, tiefen))) * H
            faktor[k] = np.clip(soll / (p.max(0) - p.min(0)), 0.85, 1.6)
        for werte in (mitte, faktor):
            for j in range(2):
                werte[:, j] = np.convolve(np.pad(werte[:, j], 3, mode="edge"), np.ones(7) / 7, "valid")
        misch = np.clip((0.45 * H - co[:, 2]) / (0.06 * H), 0, 1)  # zum Schritt hin auslaufen
        for j in range(2):
            m_, f_ = np.interp(co[:, 2], stufen, mitte[:, j]), np.interp(co[:, 2], stufen, faktor[:, j])
            co[bein_, j] = (m_ + (co[:, j] - m_) * (1 + (f_ - 1) * misch))[bein_]
    # Sakko über der Brust tiefer
    rumpf = (co[:, 2] > 0.52 * H) & (co[:, 2] < 0.80 * H)
    ym_ = np.median(co[rumpf, 1])
    anteil = np.clip(1 - np.abs(co[:, 2] / H - 0.66) / 0.14, 0, 1)
    co[:, 1] = ym_ + (co[:, 1] - ym_) * (1 + (SAKKO_TIEFE - 1) * anteil)
    for v, neu in zip(obj.data.vertices, co):
        v.co = neu


teile_merken(anzug)
beine_glaetten(anzug, 40)
beine_formen(anzug)
KLEIDUNG = [anzug]
