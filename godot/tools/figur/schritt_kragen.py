# Rollkragen wie im Porträt: glatter Ring um den Hals, umgeschlagen und gerippt.
KINN = min(v.co.z for v in netz.vertices if abs(v.co.x) < 0.012 and v.co.y < knochen["head"][0].y - 0.075 and v.co.z > ZM - 0.12)
Rk = drehung(*KAMERA[:3])


def hoehe_zu_zeile(v_, y_):
    """z eines Punkts in der Mitte vorn, der im Porträt auf Zeile v_ liegt."""
    return ((KAMERA[5] - v_) / KAMERA[3] - y_ * Rk[1, 1]) / Rk[2, 1]


OBEN = hoehe_zu_zeile(598, knochen["neck_01"][0].y - 0.062) + 0.004
UNTEN = OBEN - 0.085
pulli_o = bpy.data.objects["pulli"]
pulli_bvh = BVHTree.FromPolygons([v.co.copy() for v in pulli_o.data.vertices], [list(f.vertices) for f in pulli_o.data.polygons])
hals = BVHTree.FromPolygons([v.co.copy() for v in netz.vertices], [list(f.vertices) for f in netz.polygons])
ACHSE_Y = knochen["neck_01"][0].y
SEG = 240


def halsradius(t, z):
    d = Vector((math.sin(t), -math.cos(t), 0))
    mitte = Vector((0, ACHSE_Y, z))
    treffer = hals.ray_cast(mitte, d, 0.11)[0]
    return (treffer - mitte).length if treffer is not None else 0.055


radien = [max(0.047, min(0.062, halsradius(2 * math.pi * i / SEG, OBEN - 0.012))) for i in range(SEG)]
for _ in range(30):
    radien = [(radien[i - 1] + radien[i] * 2 + radien[(i + 1) % SEG]) / 4 for i in range(SEG)]
# (Höhe unter der Oberkante, Abstand zum Hals, Stärke der Rippen)
PROFIL = [(0.085, 0.026, 0.0), (0.066, 0.021, .6), (0.050, 0.012, 1), (0.015, 0.004, 1), (0.002, 0.005, 1), (0.000, 0.009, 1),
          (0.004, 0.016, 1), (0.015, 0.021, 1), (0.032, 0.023, 1), (0.047, 0.023, 1), (0.054, 0.019, .5), (0.051, 0.012, 0)]
bk = bmesh.new()
rippe_l = bk.verts.layers.float.new("rippe")
ringe = []
for tief, ab, stark in PROFIL:
    ring = []
    for i in range(SEG):
        t = 2 * math.pi * i / SEG
        rippe = math.sin(t * 48)
        r = radien[i] + ab + 0.0016 * stark * rippe
        if tief > 0.08:  # der unterste Ring liegt auf dem Pullover
            d_ = Vector((math.sin(t), -math.cos(t), 0))
            mitte = Vector((0, ACHSE_Y, OBEN - tief))
            treffer = pulli_bvh.ray_cast(mitte + d_ * 0.2, -d_, 0.2)[0]
            if treffer is not None:
                r = min(0.086, (treffer - mitte).length + 0.002)
        vorn = max(0.0, math.cos(t)) ** 2  # vorn unter dem Kinn etwas tiefer
        v = bk.verts.new((math.sin(t) * r, ACHSE_Y - math.cos(t) * r, OBEN - tief - 0.008 * vorn))
        v[rippe_l] = rippe * stark
        ring.append(v)
    ringe.append(ring)
for a_, b_ in zip(ringe, ringe[1:]):
    for i in range(SEG):
        bk.faces.new((a_[i], a_[(i + 1) % SEG], b_[(i + 1) % SEG], b_[i]))
bmesh.ops.recalc_face_normals(bk, faces=bk.faces)
me_k = bpy.data.meshes.new("kragen"); bk.to_mesh(me_k); bk.free()
for f in me_k.polygons:
    f.use_smooth = True
me_k.materials.append(pulli_o.material_slots[0].material)
kragen = bpy.data.objects.new("kragen", me_k); bpy.context.scene.collection.objects.link(kragen)
bp = bmesh.new(); bp.from_mesh(pulli_o.data)
innen = lambda c: Vector((c.x, c.y - ACHSE_Y)).length
weg = [v for v in bp.verts if (v.co.z > OBEN - 0.030 and innen(v.co) < 0.098) or (v.co.z > OBEN - 0.018 and v.co.y < ACHSE_Y - 0.085)]
bmesh.ops.delete(bp, geom=weg, context="VERTS")
bp.to_mesh(pulli_o.data); bp.free()
print("KRAGEN Kinn %.3f, Oberkante %.3f, Halsradius %.0f bis %.0f mm" % (KINN, OBEN, min(radien) * 1000, max(radien) * 1000))


# Strick liegt über der Brust glatt: Vorderseite glätten, dann wieder etwas nach außen
bm_ = bmesh.new(); bm_.from_mesh(pulli_o.data)
brust_ = [v for v in bm_.verts if 1.10 < v.co.z < 1.30 and v.co.y < -0.055 and abs(v.co.x) < 0.17 and not v.is_boundary]
for _ in range(45):
    bmesh.ops.smooth_vert(bm_, verts=brust_, factor=0.6, use_axis_x=True, use_axis_y=True, use_axis_z=True)
bm_.normal_update()
for v in brust_:
    v.co += v.normal * 0.004
bm_.to_mesh(pulli_o.data); bm_.free()
KLEIDUNG.append(kragen)
