"""Wandelt eine .gltf-Datei (mit Nebendateien) in eine GLB-Datei um.

Aufruf: blender -b --factory-startup --python tools/gltf_zu_glb.py -- <quelle.gltf> <ziel.glb> [max_px]
Wird von tools/deko_holen.py für Poly-Haven-Modelle benutzt.
"""
import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:]
quelle, ziel = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)  # ohne den Würfel, die Kamera und das Licht der Startszene
bpy.ops.import_scene.gltf(filepath=quelle)
if len(argv) > 2:
    grenze = int(argv[2])
    for bild in bpy.data.images:
        if max(bild.size) > grenze:
            f = grenze / max(bild.size)
            bild.scale(int(bild.size[0] * f), int(bild.size[1] * f))
            bild.pack()
bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB", use_selection=False)
print("GLB_OK", ziel, os.path.getsize(ziel))
