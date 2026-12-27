"""Gibt der Registrierkasse (Poly Haven, CC0) die Zustände "Zu" und "Offen".

Das Modell liefert die Schublade als eigenes, herausgezogenes Teil. Es heißt danach "Offen"; eine eingeschobene Kopie
heißt "Zu". Das Spiel zeigt je nach Zustand eine davon. tools/modell_holen.py ruft das Skript nach dem Laden auf.
Aufruf (aus dem Ordner godot/):
    blender -b --factory-startup --python tools/kasse_teile.py -- assets/objekte/moebel/kasse.glb
"""
import sys

import bpy

EINSCHUB = 0.188  # m nach hinten (Blender +Y): dann schließt die Schublade bündig mit dem Gehäuse ab

ziel = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ziel)
if "Offen" not in bpy.data.objects:
    offen = next(o for o in bpy.data.objects if o.name.endswith("drawer"))
    offen.name = "Offen"
    zu = offen.copy()
    zu.name = "Zu"
    zu.location.y += EINSCHUB
    bpy.context.collection.objects.link(zu)
    bpy.ops.export_scene.gltf(filepath=ziel, export_format="GLB", use_selection=False)
print("GLB_OK", ziel)
