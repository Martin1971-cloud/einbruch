"""Wandelt eine .blend-Datei in eine GLB-Datei um, Texturen werden auf eine Maximalgröße verkleinert.

Aufruf: blender -b --factory-startup --python godot/tools/blend_zu_glb.py -- <quelle.blend> <ziel.glb> <max_px>
Wird von godot/tools/modelle_nachladen.py benutzt.
"""
import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:]
quelle, ziel, maxpx = argv[0], argv[1], int(argv[2])
bpy.ops.wm.open_mainfile(filepath=quelle)
for bild in bpy.data.images:
    if bild.size[0] > maxpx or bild.size[1] > maxpx:
        bild.scale(min(maxpx, bild.size[0]), min(maxpx, bild.size[1]))
bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB", use_selection=False, export_image_format="AUTO")
print("GLB_OK", ziel, os.path.getsize(ziel))
