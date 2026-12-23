"""Baut die Glasvitrine (Sockel mit Füßen, Holzeckpfosten, Glasseiten, Holzboden, Glasdeckel mit Holzrand) als GLB.

Eigene Geometrie, Maße nach einer Vorlage in Schrägansicht geschätzt, Maße in Metern, Boden bei z=0.
Das Holz ist eine prozedurale Maserung, die in ein Bild gebacken und als Farbtextur exportiert wird.
Der Deckel heißt "Glasdeckel" und verschwindet beim Öffnen.
Aufruf (aus dem Ordner godot/): blender -b --factory-startup --python tools/vitrine_bauen.py -- assets/objekte/einrichtung/vitrine_modell.glb
Lange Vitrine: dieselbe Zeile mit dem Ziel vitrine_lang_modell.glb und der Korpuslänge 4.92 dahinter.
"""
import sys
import bpy

argumente = sys.argv[sys.argv.index("--") + 1:]
ziel = argumente[0]
L, D = float(argumente[1]) if len(argumente) > 1 else 1.0, 0.6
FELDER = max(1, round(L))  # je Meter Länge ein Glasfeld mit eigenen Pfosten und Füßen
FUSS_H, SOCKEL_H = 0.12, 0.14
KORPUS_Z0 = FUSS_H + SOCKEL_H
KORPUS_H = 0.55
DECKEL_Z = KORPUS_Z0 + KORPUS_H
POST = 0.03
GLAS = 0.008

bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, farbe, rough, glas=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = farbe
    b.inputs["Roughness"].default_value = rough
    if glas:
        b.inputs["Transmission Weight"].default_value = 1.0
        b.inputs["IOR"].default_value = 1.5
    return m


holz = mat("Mahagoni", (0.08, 0.02, 0.01, 1.0), 0.4)
glas = mat("Glas", (0.85, 0.92, 0.95, 1.0), 0.03, glas=True)


def kasten(name, x, y, z, sx, sy, sz, m):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + sz / 2))
    o = bpy.context.active_object
    o.name = name
    o.scale = (sx, sy, sz)
    o.data.materials.append(m)
    return o


# Sockel und Füße
kasten("Sockel", 0, 0, FUSS_H, L + 0.08, D + 0.08, SOCKEL_H, holz)
for i in range(FELDER + 1):
    for sy in (-1, 1):
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.04, radius2=0.025, depth=FUSS_H,
                                        location=(-L / 2 + 0.05 + i * (L - 0.1) / FELDER, sy * (D / 2 - 0.05), FUSS_H / 2))
        fuss = bpy.context.active_object
        fuss.name = "Fuss"
        fuss.rotation_euler = (0, 0, 0.785398)
        fuss.data.materials.append(holz)
# eingelassenes Frontfeld am Sockel: dunkler, leicht vor der Sockelfläche
kasten("Frontfeld", 0, -(D / 2 + 0.04) - 0.002, FUSS_H + 0.025, L * 0.8, 0.004, SOCKEL_H - 0.05, mat("Frontfeld", (0.22, 0.05, 0.03, 1.0), 0.5))

# Holzboden im Inneren
kasten("Innenboden", 0, 0, KORPUS_Z0, L - 2 * POST, D - 2 * POST, 0.02, holz)

# Eckpfosten und, bei langen Vitrinen, die Pfosten zwischen den Glasfeldern
for i in range(FELDER + 1):
    for sy in (-1, 1):
        kasten("Pfosten", -L / 2 + POST / 2 + i * (L - POST) / FELDER, sy * (D / 2 - POST / 2), KORPUS_Z0, POST, POST, KORPUS_H, holz)

# Glasseiten (Front, Rück, links, rechts)
kasten("Glas_Sued", 0, -D / 2 + POST / 2, KORPUS_Z0, L - 2 * POST, GLAS, KORPUS_H, glas)
kasten("Glas_Nord", 0, D / 2 - POST / 2, KORPUS_Z0, L - 2 * POST, GLAS, KORPUS_H, glas)
kasten("Glas_West", -L / 2 + POST / 2, 0, KORPUS_Z0, GLAS, D - 2 * POST, KORPUS_H, glas)
kasten("Glas_Ost", L / 2 - POST / 2, 0, KORPUS_Z0, GLAS, D - 2 * POST, KORPUS_H, glas)

# Oberer Holzrand und Glasdeckel
RAND = 0.035
RAND_H = 0.03
kasten("Rand_Sued", 0, -D / 2 + RAND / 2, DECKEL_Z, L, RAND, RAND_H, holz)
kasten("Rand_Nord", 0, D / 2 - RAND / 2, DECKEL_Z, L, RAND, RAND_H, holz)
kasten("Rand_West", -L / 2 + RAND / 2, 0, DECKEL_Z, RAND, D - 2 * RAND, RAND_H, holz)
kasten("Rand_Ost", L / 2 - RAND / 2, 0, DECKEL_Z, RAND, D - 2 * RAND, RAND_H, holz)
kasten("Glasdeckel", 0, 0, DECKEL_Z + RAND_H * 0.5, L - 2 * RAND, D - 2 * RAND, GLAS, glas)


# Holzteile zu einem Objekt verbinden, Glasteile bleiben getrennt
holz_objekte = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Glas")]
bpy.ops.object.select_all(action="DESELECT")
for o in holz_objekte:
    o.select_set(True)
bpy.context.view_layer.objects.active = holz_objekte[0]
bpy.ops.object.join()
holz_obj = bpy.context.active_object
holz_obj.name = "Holz"
holz_obj.data.materials.clear()
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.01)
bpy.ops.object.mode_set(mode="OBJECT")

# Prozedurale Maserung, dann in ein Bild gebacken
wood = bpy.data.materials.new("Holzmaserung")
wood.use_nodes = True
nt = wood.node_tree
for n in list(nt.nodes):
    if n.type != "OUTPUT_MATERIAL":
        nt.nodes.remove(n)
out = nt.nodes["Material Output"]
koord = nt.nodes.new("ShaderNodeTexCoord")
mapping = nt.nodes.new("ShaderNodeMapping")
mapping.inputs["Scale"].default_value = (1.0, 10.0, 1.0)
nt.links.new(koord.outputs["Object"], mapping.inputs["Vector"])
welle = nt.nodes.new("ShaderNodeTexWave")
welle.wave_type = "BANDS"
welle.bands_direction = "Y"
welle.inputs["Scale"].default_value = 3.0
welle.inputs["Distortion"].default_value = 10.0
welle.inputs["Detail"].default_value = 3.0
nt.links.new(mapping.outputs["Vector"], welle.inputs["Vector"])
rampe = nt.nodes.new("ShaderNodeValToRGB")
rampe.color_ramp.elements[0].color = (0.02, 0.004, 0.002, 1.0)
rampe.color_ramp.elements[1].color = (0.13, 0.03, 0.015, 1.0)
nt.links.new(welle.outputs["Fac"], rampe.inputs["Fac"])
bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
bsdf.inputs["Roughness"].default_value = 0.45
nt.links.new(rampe.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
holz_obj.data.materials.append(wood)

kante = 1024 if FELDER == 1 else 2048
bild = bpy.data.images.new("Holz_Farbe", kante, kante)
knoten = nt.nodes.new("ShaderNodeTexImage")
knoten.image = bild
nt.nodes.active = knoten
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 1
bpy.ops.object.select_all(action="DESELECT")
holz_obj.select_set(True)
bpy.context.view_layer.objects.active = holz_obj
sc.render.bake.use_pass_direct = False
sc.render.bake.use_pass_indirect = False
sc.render.bake.use_pass_color = True
bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, margin=4)

# Nach dem Backen nur das Bild als Farbe behalten
for n in list(nt.nodes):
    if n.type not in ("OUTPUT_MATERIAL", "TEX_IMAGE"):
        nt.nodes.remove(n)
bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
bsdf.inputs["Roughness"].default_value = 0.45
nt.links.new(knoten.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB", use_selection=False)
print("GLB_OK", ziel)
