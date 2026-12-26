"""Bausteine für die eigenen Holzmöbel (Blender): Material, Quader mit Faserrichtung und Rahmen aus Leisten.

Genutzt von vitrine_bauen.py und theke_bauen.py.
"""
import bmesh
import bpy


def material(name, farbe, rauheit, metall=0.0, textur=None, leuchten=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = farbe
    b.inputs["Roughness"].default_value = rauheit
    b.inputs["Metallic"].default_value = metall
    b.inputs["Emission Color"].default_value = farbe
    b.inputs["Emission Strength"].default_value = leuchten
    if textur:
        bild = m.node_tree.nodes.new("ShaderNodeTexImage")
        bild.image = bpy.data.images.load(textur)
        m.node_tree.links.new(bild.outputs["Color"], b.inputs["Base Color"])
        if leuchten:
            m.node_tree.links.new(bild.outputs["Color"], b.inputs["Emission Color"])
    return m


def uv_entlang(netz, masse):
    """Faserrichtung: die Textur läuft mit ihrer Hochachse entlang der längsten Kante des Bauteils."""
    lang = max(range(3), key=lambda i: masse[i])
    uv = netz.uv_layers.new(name="UVMap")
    for flaeche in netz.polygons:
        n = max(range(3), key=lambda i: abs(flaeche.normal[i]))
        a, b = [i for i in range(3) if i != n]
        if a == lang:
            a, b = b, a
        for li in flaeche.loop_indices:
            p = netz.vertices[netz.loops[li].vertex_index].co
            uv.data[li].uv = (p[a] * 2.2 + 0.13 * n, p[b] * 0.9)


def quader(name, mitte, masse, m, oben=1.0, fase=0.0025):
    """Quader um mitte; oben < 1 verjüngt die Unterseite (Füße)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        f = oben if v.co.z < 0 else 1.0
        v.co = (v.co.x * masse[0] * f, v.co.y * masse[1] * f, v.co.z * masse[2])
    if fase:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=fase, segments=1, affect="EDGES", profile=0.5)
    netz = bpy.data.meshes.new(name)
    bm.to_mesh(netz)
    bm.free()
    uv_entlang(netz, masse)
    netz.materials.append(m)
    o = bpy.data.objects.new(name, netz)
    o.location = mitte
    bpy.context.collection.objects.link(o)
    return o


def ring(name, l, t, z, hoehe, breite, m):
    """Rechteckiger Rahmen aus vier Leisten, Außenmaß l × t."""
    return [quader(name, (0, s * (t - breite) / 2, z), (l, breite, hoehe), m) for s in (-1, 1)] + \
        [quader(name, (s * (l - breite) / 2, 0, z), (breite, t - 2 * breite, hoehe), m) for s in (-1, 1)]
