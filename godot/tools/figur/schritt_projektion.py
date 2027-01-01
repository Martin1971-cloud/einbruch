# Kleidung und Schuhe bekommen die Farben der vier Ansichten: in der Standhaltung von vorn, hinten und den Seiten.
zum_faerben = KLEIDUNG + [schuhe]
for o in zum_faerben:
    for mod in o.modifiers:
        mod.show_viewport = mod.type == "ARMATURE"
bpy.context.view_layer.update()


def gestellt(o):
    """Punkte und Normalen in der Standhaltung (Weltmaße)."""
    ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = ev.to_mesh()
    m = o.matrix_world
    punkte = np.array([m @ v.co for v in me.vertices])
    normalen = np.array([(m.to_3x3() @ v.normal).normalized() for v in me.vertices])
    flaechen = [list(f.vertices) for f in me.polygons]
    ev.to_mesh_clear()
    return punkte, normalen, flaechen


stellung = {o: gestellt(o) for o in zum_faerben + [haut] + HAARTEILE}
baeume = [BVHTree.FromPolygons([Vector(p) for p in punkte], flaechen) for punkte, _n, flaechen in stellung.values()]
# Ränder ohne Hände: sie sind auch in den Ansichten ausgeblendet
alle = np.concatenate([stellung[o][0] for o in zum_faerben + HAARTEILE])
GANZ = [dict(np.load(VORLAGE + "ganz%d.npz" % i)) for i in (1, 2, 3, 4)]


def zeilen_raender(i):
    """Je Bildzeile: linker und rechter Rand beim Modell und in der Vorlage, leicht geglättet."""
    achse, vz = ACHSE[i]
    maske = GANZ[i]["maske"]
    hoehe = maske.shape[0]
    zeile = (392 - alle[:, 2] / PX).astype(int)
    modell, vorlage = np.full((2, hoehe), np.nan), np.full((2, hoehe), np.nan)
    for z in range(hoehe):
        u = vz * alle[np.abs(zeile - z) <= 1, achse]
        spalten = np.nonzero(maske[z])[0]
        if len(u) and len(spalten):
            modell[:, z] = u.min(), u.max()
            vorlage[:, z] = spalten.min(), spalten.max()
    da = np.nonzero(~np.isnan(modell[0]))[0]
    for feld_ in (modell, vorlage):
        for j in range(2):
            reihe = np.interp(np.arange(hoehe), da, feld_[j, da])
            feld_[j] = np.convolve(np.pad(reihe, 2, mode="edge"), np.ones(5) / 5, "valid")
    return modell, vorlage


RAENDER = [zeilen_raender(i) for i in range(4)]


def sichtbar(p, richtung_):
    start = Vector(p) + richtung_ * 0.004
    return all(b.ray_cast(start, richtung_)[0] is None for b in baeume)


def farben_fuer(punkte, normalen):
    summe, gewicht = np.zeros((len(punkte), 3)), np.zeros(len(punkte))
    for i in range(4):
        achse, vz = ACHSE[i]
        modell, vorlage = RAENDER[i]
        farbe = GANZ[i]["farbe"]
        zeile = np.clip((392 - punkte[:, 2] / PX).astype(int), 0, farbe.shape[0] - 1)
        anteil = (vz * punkte[:, achse] - modell[0][zeile]) / np.maximum(1e-4, modell[1][zeile] - modell[0][zeile])
        spalte = vorlage[0][zeile] + np.clip(anteil, 0, 1) * (vorlage[1][zeile] - vorlage[0][zeile])
        v = np.clip(392 - punkte[:, 2] / PX, 0, farbe.shape[0] - 1.001)
        u = np.clip(spalte, 0, farbe.shape[1] - 1.001)
        u0, v0 = u.astype(int), v.astype(int)
        du, dv = (u - u0)[:, None], (v - v0)[:, None]
        wert = (farbe[v0, u0] * (1 - du) * (1 - dv) + farbe[v0, u0 + 1] * du * (1 - dv)
                + farbe[v0 + 1, u0] * (1 - du) * dv + farbe[v0 + 1, u0 + 1] * du * dv)
        zur = Vector(NAH[i].tolist())
        w = np.clip(normalen @ NAH[i], 0, 1) ** 4
        for k in np.nonzero(w > 0.01)[0]:
            if not sichtbar(punkte[k], zur):
                w[k] = 0.0
        summe += wert * w[:, None]; gewicht += w
    return summe / np.maximum(gewicht, 1e-9)[:, None], gewicht > 0.002


def auffuellen_netz(farben, bekannt, kanten):
    """Verdeckte Stellen (Achseln, Innenbein) aus den Nachbarpunkten füllen."""
    while not bekannt.all():
        summe, zahl = np.zeros_like(farben), np.zeros(len(farben))
        for a_, b_ in ((kanten[:, 0], kanten[:, 1]), (kanten[:, 1], kanten[:, 0])):
            gut = bekannt[b_]
            np.add.at(summe, a_[gut], farben[b_[gut]])
            np.add.at(zahl, a_[gut], 1)
        neu = ~bekannt & (zahl > 0)
        if not neu.any():
            break
        farben[neu] = summe[neu] / zahl[neu][:, None]
        bekannt = bekannt | neu
    return farben


def stoff_material():
    m = bpy.data.materials.new("vorlagenstoff"); m.use_nodes = True
    nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.9; bsdf.inputs["Specular IOR Level"].default_value = 0.1
    a = nt.nodes.new("ShaderNodeAttribute"); a.attribute_name = "vorlage"
    halb = nt.nodes.new("ShaderNodeVectorMath"); halb.operation = "SCALE"; halb.inputs["Scale"].default_value = 0.35
    nt.links.new(a.outputs["Color"], halb.inputs[0])
    nt.links.new(halb.outputs[0], bsdf.inputs["Base Color"])
    nt.links.new(a.outputs["Color"], bsdf.inputs["Emission Color"]); bsdf.inputs["Emission Strength"].default_value = 0.62
    return m


vorlagenstoff = stoff_material()
for o in zum_faerben:
    punkte, normalen, _f = stellung[o]
    farben, bekannt = farben_fuer(punkte, normalen)
    kanten = np.array([e.vertices[:] for e in o.data.edges])
    print("PROJEKTION %s: %.0f %% der Punkte aus den Ansichten, Rest aus Nachbarn" % (o.name, 100 * bekannt.mean()))
    farben = auffuellen_netz(farben, bekannt, kanten)
    oben = np.clip((normalen[:, 2] - 0.2) / 0.4, 0, 1)[:, None]  # Schulterdächer sieht keine Ansicht
    if o in KLEIDUNG:
        farben = farben * (1 - oben) + np.median(farben[(oben[:, 0] == 0) & (punkte[:, 2] > min(0.65 * H, punkte[:, 2].max() - 0.1))], axis=0) * oben
    if o.get("seiten_ruhig"):  # an den Seiten verdecken in der Vorlage Arm und Hand den Stoff: ruhige Farbe
        ruhig_ = np.clip((np.abs(normalen[:, 0]) - 0.35) / 0.35, 0, 1)
        mittel = np.median(farben, axis=0)
        ruhig_ = np.where(farben.sum(1) < 0.7 * mittel.sum(), 1.0, ruhig_)[:, None]  # dunkler Schlitz: würde mitgezerrt
        farben = farben * (1 - ruhig_) + mittel * ruhig_
        for _ in range(8):  # Flecken zwischen den Ansichten verlaufen lassen
            summe, zahl = farben.copy(), np.ones(len(farben))
            for a_, b_ in ((0, 1), (1, 0)):
                np.add.at(summe, kanten[:, a_], farben[kanten[:, b_]]); np.add.at(zahl, kanten[:, a_], 1)
            farben = summe / zahl[:, None]
    if "teil" in o.data.attributes:
        teil = np.zeros(len(punkte), np.int32)
        o.data.attributes["teil"].data.foreach_get("value", teil)
        farben[teil == 1], farben[teil == 2] = HEMD, KRAWATTE
    linear = (np.clip(farben, 0, 255) / 255.0) ** 2.2
    attr = o.data.color_attributes.new("vorlage", "FLOAT_COLOR", "POINT")
    attr.data.foreach_set("color", np.c_[linear, np.ones(len(punkte))].astype(np.float32).ravel())
    o.data.materials.clear(); o.data.materials.append(vorlagenstoff)
    for f in o.data.polygons:
        f.material_index = 0
    for mod in o.modifiers:
        mod.show_viewport = True
