# Schnurrbart als eigener Körper auf der Oberlippe, starr am Kopf.
hautbaum = BVHTree.FromPolygons([haut.matrix_world @ v.co for v in haut.data.vertices], [list(f.vertices) for f in haut.data.polygons])
Z_BART = ZM - 0.040


def auf_der_lippe(x):
    """Punkt knapp vor der Haut; zu den Enden hin hängt der Bart etwas herab."""
    z = Z_BART - 0.010 * (x / 0.030) ** 2
    return hautbaum.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0)))[0] + Vector((0, -0.002, 0))


bm = bmesh.new()
for haelfte in (1, -1):
    for lage, dicke in ((0.0, 0.0042), (-0.003, 0.0032)):
        rohr(bm, [auf_der_lippe(haelfte * x) + Vector((0, 0, lage)) for x in np.linspace(0.001, 0.030, 8)], dicke)
bm.normal_update()
me = bpy.data.meshes.new("schnurrbart"); bm.to_mesh(me); bm.free()
bart = bpy.data.materials.new("schnurrbart"); bart.use_nodes = True
bsdf = bart.node_tree.nodes["Principled BSDF"]
bsdf.inputs["Base Color"].default_value = (*[(k / 255.0) ** 2.2 for k in SCHNURRBART], 1); bsdf.inputs["Roughness"].default_value = 0.8
me.materials.append(bart)
for f in me.polygons:
    f.use_smooth = True
schnurrbart = bpy.data.objects.new("schnurrbart", me); bpy.context.collection.objects.link(schnurrbart)
KOPFTEILE.append(schnurrbart)
