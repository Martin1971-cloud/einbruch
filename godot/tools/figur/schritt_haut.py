# ---------------- Haut: nur noch Kopf, Hals und Hände (alles unter Stoff wird entfernt)
kopf_schnitte = [((0, 0, z_kragen - 0.03), (0, 0, 1))]
for s in "lr":
    a, b = knochen["lowerarm_" + s][0], knochen["hand_" + s][0]
    r = (b - a).normalized()
    kopf_schnitte.append((b - r * 0.035, r))


def haut_wahl(c, teile):
    if c.z > z_kragen - 0.03 and abs(c.x) < 0.09:  # Hals und Kopf, nicht die Schultern
        return True
    return abs(c.x) > schulter_x + 0.05 and arm_lage(c)[0] < 0.035


bm = stueck("haut", haut_wahl, kopf_schnitte, 0)
haut_mat = netz.materials[0]
haut = als_objekt("haut", bm, haut_mat, 0.0)
haut.modifiers.new("fein", "SUBSURF").render_levels = 2
pruefnetz = bpy.data.meshes.new("pruefnetz"); urbild.to_mesh(pruefnetz)  # der Körper, der wirklich eingekleidet wird
koerper.hide_render = True; koerper.hide_viewport = True
# Unsichtbare Körpermasken der Assets dürfen die neuen Teile nicht beschneiden
for o in (augen, schuhe):
    o.hide_render = False
