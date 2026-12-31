# Der Kopf des Grundkörpers ist oben breiter als in der Vorlage: ab Wangenhöhe schmaler
for me_ in {o.data for o in bpy.context.scene.objects if o.type == "MESH"} | {netz}:
    for v in me_.vertices:
        t = max(0.0, min(1.0, (v.co.z - (ZM - 0.075)) / 0.045))
        v.co.x *= 1.0 - (1.0 - KOPF_SCHMAL) * t * t * (3 - 2 * t)
