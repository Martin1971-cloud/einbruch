# Kamera, Licht und Hilfen zum Rendern.
sc = bpy.context.scene
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
sonne = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sc.collection.objects.link(sonne); sonne.data.energy = 2.2; sonne.data.angle = 0.8
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes["Background"]; bg.inputs["Color"].default_value = (1, 0.97, 0.94, 1); bg.inputs["Strength"].default_value = 0.6
sc.render.engine = "CYCLES"; sc.render.film_transparent = True; sc.view_settings.view_transform = "Standard"


def aufnahme(pfad, gier, ziel, groesse, w_, h_, neigung=0):
    sc.render.resolution_x, sc.render.resolution_y = w_, h_
    cam.data.ortho_scale = groesse
    r = Matrix.Rotation(math.radians(gier), 3, "Z") @ Matrix.Rotation(math.radians(90 - neigung), 3, "X")
    cam.rotation_euler = r.to_euler(); cam.location = Vector(ziel) + r @ Vector((0, 0, 5))
    sonne.rotation_euler = (math.radians(45), 0, math.radians(gier + 20))
    sc.render.filepath = pfad; bpy.ops.render.render(write_still=True)


# Flächen einfarbig schalten, für die Pixelvergleiche
def maske_farbe(objekt):
    mats = {o: [s.material for s in o.material_slots] for o in sc.objects if o.type == "MESH" and not o.hide_render}
    for o in mats:
        for s in o.material_slots:
            s.link = "OBJECT"; s.material = weiss if o in objekt else schwarz
    return mats


weiss = bpy.data.materials.new("weiss"); weiss.use_nodes = True
e = weiss.node_tree.nodes.new("ShaderNodeEmission"); e.inputs["Color"].default_value = (1, 1, 1, 1)
weiss.node_tree.links.new(e.outputs[0], weiss.node_tree.nodes["Material Output"].inputs["Surface"])
schwarz = weiss.copy(); next(n for n in schwarz.node_tree.nodes if n.type == "EMISSION").inputs["Color"].default_value = (0, 0, 0, 1)

def portraitkamera():
    """Stellt Kamera und Licht so wie im Porträt."""
    yaw, neig, _r, s_, cx, cy = KAMERA
    R_ = drehung(yaw, neig, KAMERA[2])
    mitte = R_[:, 0] * (443.5 - cx) / s_ + R_[:, 1] * (cy - 443.5) / s_
    cam.data.ortho_scale = 887 / s_; cam.rotation_euler = Matrix(R_.tolist()).to_euler()
    cam.location = Vector(mitte) + Vector(R_[:, 2]) * 5
    sonne.rotation_euler = (math.radians(45), 0, yaw + math.radians(10))
    sc.render.resolution_x = sc.render.resolution_y = 887


def zuruecksetzen(merk):
    for o, mats in merk.items():
        for s, mat in zip(o.material_slots, mats):
            s.material = mat


def weisse_pixel(pfad, breite, hoehe):
    b = bpy.data.images.load(pfad, check_existing=False)
    ist = np.array(b.pixels[:]).reshape(hoehe, breite, 4)[::-1, :, 0] > 0.5
    bpy.data.images.remove(b)
    return ist
