# Runde Brille vor den Augen, starr am Kopf.
GLAS_B, GLAS_H, DRAHT = 0.022, 0.019, 0.0017


auge = np.array([augen.matrix_world @ v.co for v in augen.data.vertices])
ym_ = knochen["head"][0].y
bm = bmesh.new()
innen = []
for vz in (1, -1):
    eines = auge[auge[:, 0] * vz > 0]
    mx, mz = eines[:, 0].mean(), eines[:, 2].mean() - 0.002
    y = eines[:, 1].min() - 0.011
    rohr(bm, [(mx + GLAS_B * math.cos(w), y, mz + GLAS_H * math.sin(w)) for w in (2 * math.pi * k / 40 for k in range(40))], DRAHT, True)
    aussen = mx + vz * GLAS_B
    innen.append(Vector((mx - vz * GLAS_B, y, mz + 0.004)))
    rohr(bm, [(aussen, y, mz + 0.004), (vz * 0.078, y + 0.028, mz + 0.006), (vz * 0.081, ym_ + 0.005, mz + 0.004), (vz * 0.078, ym_ + 0.022, mz - 0.016)], DRAHT)
rohr(bm, [innen[0], (innen[0] + innen[1]) / 2 + Vector((0, -0.003, 0.005)), innen[1]], DRAHT)
bm.normal_update()
me = bpy.data.meshes.new("brille"); bm.to_mesh(me); bm.free()
draht = bpy.data.materials.new("brille"); draht.use_nodes = True
bsdf = draht.node_tree.nodes["Principled BSDF"]
bsdf.inputs["Base Color"].default_value = (0.030, 0.018, 0.012, 1); bsdf.inputs["Roughness"].default_value = 0.35
me.materials.append(draht)
brille = bpy.data.objects.new("brille", me); bpy.context.collection.objects.link(brille)
KOPFTEILE.append(brille)
