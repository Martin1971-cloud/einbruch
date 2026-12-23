"""Wandelt eine .gltf-Datei (mit Nebendateien) in eine GLB-Datei um.

Aufruf: blender -b --factory-startup --python tools/gltf_zu_glb.py -- <quelle.gltf> <ziel.glb>
Wird von tools/deko_holen.py für Poly-Haven-Modelle benutzt.
"""
import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:]
quelle, ziel = argv[0], argv[1]
bpy.ops.import_scene.gltf(filepath=quelle)
bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB", use_selection=False)
print("GLB_OK", ziel, os.path.getsize(ziel))
