# Prüfungen am fertigen Stand und die Bilder zum Ansehen.
def vergleich_ansichten():
    """Haarfläche des Modells (mit Verdeckung durch den Kopf) gegen die der vier Vorlagen."""
    for i, gier in enumerate((0, -90, 180, 90)):
        achse, vz = ACHSE[i]
        off = (V[i]["x0"] + KOPF_BREITE / 2 - V[i]["mitte"]) * PX * vz
        ziel = [0, 0, H_haar - KOPF_HOCH / 2 * PX]; ziel[achse] = off + (yc if achse == 1 else 0)
        if achse == 0:
            ziel[1] = 0
        merk = maske_farbe(HAARTEILE); sc.cycles.samples = 1
        aufnahme(BILD + "maske.png", gier, ziel, max(KOPF_HOCH, KOPF_BREITE) * PX, KOPF_BREITE * 10, KOPF_HOCH * 10)
        zuruecksetzen(merk)
        ist = weisse_pixel(BILD + "maske.png", KOPF_BREITE * 10, KOPF_HOCH * 10)
        soll = V[i]["haar"] > 0
        print("PIXEL Ansicht %d: Deckung %.0f %%, fehlt %.0f %%, zu viel %.0f %%" % (i + 1, 100 * (ist & soll).sum() / (ist | soll).sum(), 100 * (soll & ~ist).sum() / soll.sum(), 100 * (ist & ~soll).sum() / soll.sum()))


def vergleich_portrait():
    sc.cycles.samples = 64
    portraitkamera()
    sc.render.filepath = BILD + "portrait.png"; bpy.ops.render.render(write_still=True)
    merk = maske_farbe(HAARTEILE); sc.cycles.samples = 1
    sc.render.filepath = BILD + "maske.png"; bpy.ops.render.render(write_still=True)
    zuruecksetzen(merk)
    ist, soll = weisse_pixel(BILD + "maske.png", 887, 887), FOTO["haar"]
    print("PIXEL Porträt: Deckung %.0f %%, fehlt %.0f %%, zu viel %.0f %%" % (100 * (ist & soll).sum() / (ist | soll).sum(), 100 * (soll & ~ist).sum() / soll.sum(), 100 * (ist & ~soll).sum() / soll.sum()))


def ansehen():
    """Ganze Figur aus vier Richtungen (g0 bis g3) und der Kopf aus fünf Winkeln (k)."""
    sc.cycles.samples = 48
    for i, gier in enumerate((0, -90, 180, -35)):
        aufnahme(BILD + "g%d.png" % i, gier, (0, 0, H / 2), H * 1.04, 360, 940)
    for gier in (-60, -30, 0, 30, 60):
        aufnahme(BILD + "k%+d.png" % gier, gier, (0, 0, H - 0.11), 0.34, 500, 500)


def gesicht_frei():
    """Bleibt das Gesicht aus jedem Winkel frei von Haar?"""
    probe = bmesh.new(); probe.from_mesh(haut.data)
    augen_z = max(v.co.z for v in augen.data.vertices) - 0.016
    ym_ = knochen["head"][0].y
    weg = [f for f in probe.faces if not (f.calc_center_median().y < ym_ - 0.045 and augen_z - 0.095 < f.calc_center_median().z < augen_z + 0.012 and abs(f.calc_center_median().x) < 0.052)]
    bmesh.ops.delete(probe, geom=weg, context="FACES")
    probe.normal_update()
    for v in probe.verts:
        v.co += v.normal * 0.0006
    me_f = bpy.data.meshes.new("frei"); probe.to_mesh(me_f); probe.free()
    me_f.materials.clear(); me_f.materials.append(weiss)
    zone = bpy.data.objects.new("frei", me_f); sc.collection.objects.link(zone)
    for f in me_f.polygons:
        f.material_index = 0
    sc.cycles.samples = 1
    for gier in (-60, -30, 0, 30, 60):
        werte = []
        for haar_da in (False, True):
            merk = maske_farbe((zone,))
            verdecker = [haut, augen] + HAARTEILE + KLEIDUNG
            for o in verdecker:
                o.hide_render = True
            for o in HAARTEILE:
                o.hide_render = not haar_da
            aufnahme(BILD + "maske.png", gier, (0, 0, H - 0.11), 0.34, 500, 500)
            for o in verdecker:
                o.hide_render = False
            zuruecksetzen(merk)
            b = bpy.data.images.load(BILD + "maske.png", check_existing=False)
            werte.append(int((np.array(b.pixels[:]).reshape(500, 500, 4)[:, :, 0] > 0.5).sum())); bpy.data.images.remove(b)
        print("FREI Gesicht bei %+d°: %.0f %% unverdeckt" % (gier, 100 * werte[1] / max(1, werte[0])))
    bpy.data.objects.remove(zone)


vergleich_ansichten()
vergleich_portrait()
ansehen()
gesicht_frei()
