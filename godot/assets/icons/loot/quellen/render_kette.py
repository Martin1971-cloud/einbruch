# Blender-Render der Diamantkette: Cycles, HDRI-Umgebung, Silber als Metall, Brillant als Glas (IOR 2.42).
# Aufruf: blender -b -P render_kette.py -- <glb> <hdr> <png> <kamera_hoch_grad>
# HDRI: Ferndale Studio 01 (Poly Haven, CC0), Ausgabe 2k.
import bpy, sys, math
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
glb, hdr, png = argv[0], argv[1], argv[2]
hoch = math.radians(float(argv[3]) if len(argv) > 3 else 15.0)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)

def material_fuer(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    if name.startswith("brillant"):
        bsdf.inputs["Base Color"].default_value = (0.95, 0.98, 1.0, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.0
        bsdf.inputs["IOR"].default_value = 2.42
        bsdf.inputs["Transmission Weight"].default_value = 1.0
    else:
        bsdf.inputs["Base Color"].default_value = (0.78, 0.80, 0.84, 1.0)
        bsdf.inputs["Metallic"].default_value = 1.0
        bsdf.inputs["Roughness"].default_value = 0.18
    return m

for obj in list(bpy.context.scene.objects):
    if obj.type == "MESH":
        mat_name = obj.name.split(".")[0]
        obj.data.materials.clear()
        obj.data.materials.append(material_fuer(mat_name))
        obj.data.shade_smooth() if not mat_name.startswith("brillant") else obj.data.shade_flat()

# Schwerpunkt und Größe
punkte = []
for obj in bpy.context.scene.objects:
    if obj.type == "MESH":
        punkte += [obj.matrix_world @ v.co for v in obj.data.vertices]
lo = Vector((min(p.x for p in punkte), min(p.y for p in punkte), min(p.z for p in punkte)))
hi = Vector((max(p.x for p in punkte), max(p.y for p in punkte), max(p.z for p in punkte)))
mitte = (lo + hi) / 2
groesse = max(hi - lo)

# Umgebung: HDRI
welt = bpy.data.worlds.new("Welt")
bpy.context.scene.world = welt
welt.use_nodes = True
nodes, links = welt.node_tree.nodes, welt.node_tree.links
env = nodes.new("ShaderNodeTexEnvironment")
env.image = bpy.data.images.load(hdr)
links.new(env.outputs["Color"], nodes["Background"].inputs["Color"])

# Kamera: frontal, leicht erhöht
kamera_data = bpy.data.cameras.new("Kamera")
kamera_data.lens = 85
kamera = bpy.data.objects.new("Kamera", kamera_data)
bpy.context.scene.collection.objects.link(kamera)
richtung = Vector((0, -math.cos(hoch), math.sin(hoch)))
abstand = groesse * 2.4
kamera.location = mitte + richtung.normalized() * abstand
kamera.rotation_euler = (mitte - kamera.location).to_track_quat("-Z", "Y").to_euler()
bpy.context.scene.camera = kamera

# Render-Einstellungen
szene = bpy.context.scene
szene.render.engine = "CYCLES"
szene.cycles.device = "CPU"
szene.cycles.samples = 256
szene.cycles.use_denoising = False
szene.render.resolution_x = 800
szene.render.resolution_y = 800
szene.render.film_transparent = True
szene.render.image_settings.file_format = "PNG"
szene.render.image_settings.color_mode = "RGBA"
szene.render.filepath = png
bpy.ops.render.render(write_still=True)
print("RENDER fertig", png)
