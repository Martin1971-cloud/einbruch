# Fliegerbrille auf der Stirn: zwei Fassungen mit dunklen Gläsern, Lederband um den Kopf.
RAHMEN_B, RAHMEN_H = 0.033, 0.023
Z_VORN, Z_HINTEN = [H_haar - zeile * PX for zeile in FLIEGERBRILLE]
ym_ = knochen["head"][0].y
haar_bvh = BVHTree.FromPolygons([v.co.copy() for v in frisur.data.vertices], [list(f.vertices) for f in frisur.data.polygons])


def auf_dem_haar(winkel, z, abstand):
    """Punkt knapp über der Frisur, von außen zur Kopfachse gesehen (Winkel 0 = vorn)."""
    richtung_ = Vector((math.sin(winkel), -math.cos(winkel), 0))
    mitte = Vector((0, ym_, z))
    treffer = haar_bvh.ray_cast(mitte + richtung_ * 0.3, -richtung_)[0]
    return (treffer if treffer is not None else mitte + richtung_ * 0.1) + richtung_ * abstand


def flaeche(bm, ecken, material):
    f = bm.faces.new(ecken); f.material_index = material


bm = bmesh.new()
for vz in (1, -1):
    mitte = auf_dem_haar(vz * 0.36, Z_VORN, 0.010)
    seitlich = Vector((math.cos(0.36), vz * math.sin(0.36), 0))
    hoch = Vector((0, 0.42, 0.91))  # nach hinten geneigt wie die Stirn
    rand = [mitte + seitlich * (RAHMEN_B * math.cos(w)) + hoch * (RAHMEN_H * math.sin(w)) for w in (2 * math.pi * k / 32 for k in range(32))]
    vorher = len(bm.faces)
    rohr(bm, rand, 0.0055, True)
    bm.faces.ensure_lookup_table()
    for f in bm.faces[vorher:]:
        f.material_index = 0
    glas = [bm.verts.new(p) for p in rand]
    flaeche(bm, glas, 1)
winkel = np.linspace(0.85, 2 * math.pi - 0.85, 60)  # vorn halten die Fassungen
band = []
for w in winkel:
    z = Z_HINTEN + (Z_VORN - Z_HINTEN) * (1 + math.cos(w)) / 2
    band.append([bm.verts.new(auf_dem_haar(w, z + dz, 0.004)) for dz in (-0.011, 0.011)])
for a, b in zip(band, band[1:]):
    flaeche(bm, (a[0], b[0], b[1], a[1]), 2)
bm.normal_update()
me = bpy.data.meshes.new("fliegerbrille"); bm.to_mesh(me); bm.free()
for name, farbe, rau, metall in (("fassung", (0.36, 0.30, 0.22), 0.3, 0.9), ("glas", (0.012, 0.010, 0.009), 0.35, 0.0), ("leder", (0.045, 0.022, 0.010), 0.6, 0.0)):
    mat = bpy.data.materials.new(name); mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*farbe, 1); bsdf.inputs["Roughness"].default_value = rau; bsdf.inputs["Metallic"].default_value = metall
    me.materials.append(mat)
for f in me.polygons:
    f.use_smooth = f.material_index == 0
fliegerbrille = bpy.data.objects.new("fliegerbrille", me); bpy.context.collection.objects.link(fliegerbrille)
KOPFTEILE.append(fliegerbrille)
