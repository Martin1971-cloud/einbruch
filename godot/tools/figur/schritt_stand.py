# Schultern auf die Breite der Vorlage: Arme samt Gelenken nach innen, in der Ruhehaltung


def schmaler(c):
    if abs(c.x) < 0.24:  # am Rumpf nur oben, die Hüfte bleibt
        hoch = max(0.0, min(1.0, (c.z - 0.66 * H) / 0.14))
    else:
        hoch = 1.0
    aussen = max(0.0, min(1.0, (abs(c.x) - 0.04) / 0.11))
    return c.x - math.copysign(SCHULTER * hoch * aussen * aussen * (3 - 2 * aussen), c.x)


for o_ in KLEIDUNG + [haut]:
    if o_.name == "kragen":
        continue  # sitzt am Hals und bleibt, wie er gebaut ist
    for v in o_.data.vertices:
        v.co.x = schmaler(v.co)
bpy.context.view_layer.objects.active = rig; rig.hide_set(False); rig.hide_viewport = False
bpy.ops.object.mode_set(mode="EDIT")
alt_ = {b.name: (b.head.copy(), b.tail.copy()) for b in rig.data.edit_bones}
for b in rig.data.edit_bones:
    b.use_connect = False
for b in rig.data.edit_bones:
    kopf_, spitze_ = alt_[b.name]
    b.head.x, b.tail.x = schmaler(kopf_), schmaler(spitze_)
bpy.ops.object.mode_set(mode="OBJECT")
for b in rig.data.bones:
    knochen[b.name] = (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local)

for o_, knochen_ in [(o, "head") for o in HAARTEILE + KOPFTEILE] + [(o, "neck_01") for o in KLEIDUNG if o.name == "kragen"]:  # für die Animation am Knochen befestigen
    g_ = o_.vertex_groups.new(name=knochen_); g_.add(range(len(o_.data.vertices)), 1.0, "REPLACE")
    o_.modifiers.new("Skelett", "ARMATURE").object = rig


def drehe(name, achse, grad):
    """Dreht einen Knochen um eine Weltachse (Gelenk als Drehpunkt)."""
    pb = rig.pose.bones[name]
    bpy.context.view_layer.update()
    kopf = rig.matrix_world @ pb.head
    m = Matrix.Translation(kopf) @ Matrix.Rotation(math.radians(grad), 4, achse) @ Matrix.Translation(-kopf)
    pb.matrix = rig.matrix_world.inverted() @ m @ rig.matrix_world @ pb.matrix
    bpy.context.view_layer.update()


def haltung():
    """Stehen wie in der Vorlage: Arme hängen, Füße eng."""
    for pb in rig.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    for s, vz in (("l", 1), ("r", -1)):
        a, b = knochen["upperarm_" + s]
        winkel = math.degrees(math.atan2(abs(knochen["hand_" + s][0].x - a.x), a.z - knochen["hand_" + s][0].z))
        drehe("upperarm_" + s, "Y", vz * (winkel - ARM_WINKEL))
        drehe("thigh_" + s, "Y", vz * BEIN_WINKEL)
        drehe("foot_" + s, "Y", -vz * BEIN_WINKEL)


def pruefkoerper():
    """Kopie des vollen Körpers, nur die Flächen, die unter Stoff liegen müssen, in Signalfarbe."""
    soll = []
    for p in pruefnetz.polygons:
        ecken = [pruefnetz.vertices[i].co for i in p.vertices]
        c = sum(ecken, Vector()) / len(ecken)
        am_arm = abs(c.x) > schulter_x + 0.03
        if am_arm:
            soll.append(arm_lage(c)[0] > 0.02)
        else:
            soll.append(max(e.z for e in ecken) < z_kragen - 0.012 and min(e.z for e in ecken) > z_saum + 0.004)
    obj = bpy.data.objects.new("pruefkoerper", pruefnetz.copy()); sc.collection.objects.link(obj)
    for g in gruppen:
        obj.vertex_groups.new(name=g)
    for name, farbe in (("soll", (1, 0, 1)), ("frei", (0, 0, 0))):
        m = bpy.data.materials.new(name); m.use_nodes = True
        n = m.node_tree.nodes; n.clear()
        e = n.new("ShaderNodeEmission"); e.inputs["Color"].default_value = (*farbe, 1)
        m.node_tree.links.new(e.outputs[0], n.new("ShaderNodeOutputMaterial").inputs[0])
    obj.data.materials.clear()
    obj.data.materials.append(bpy.data.materials["soll"]); obj.data.materials.append(bpy.data.materials["frei"])
    for p, s in zip(obj.data.polygons, soll):
        p.material_index = 0 if s else 1
    obj.modifiers.new("skelett", "ARMATURE").object = rig
    return obj, soll


if STOFFPROBE:
    pk_, _soll = pruefkoerper()  # alles, was unter Stoff liegen muss, für die Prüfung beim Laufen
    for v in pk_.data.vertices:
        v.co.x = schmaler(v.co)
    pk_.hide_render = True
haltung()
