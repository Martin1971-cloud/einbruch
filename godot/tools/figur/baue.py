"""Baut die Figur in Blender, prüft sie und speichert figur.blend.
Aufruf: blender -b --python-exit-code 1 --python baue.py   (nach vorlagen.py)
Die Schritte bauen aufeinander auf und teilen sich darum einen Namensraum."""
import math
import os
import random
import sys

HIER = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HIER)
import bmesh
import bpy
import numpy as np
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

from figur_greta import *
from pfade import ARBEIT, BILD, VORLAGE

D = bpy.utils.extension_path_user("bl_ext.user_default.mpfb") + "/data/"
for schritt in ("koerper", "kopfform", "gesicht", "kragen", "frisur", "straehnen", "aufnahme", "stand", "pruefung"):
    pfad = os.path.join(HIER, "schritt_%s.py" % schritt)
    exec(compile(open(pfad).read(), pfad, "exec"))
bpy.ops.wm.save_as_mainfile(filepath=ARBEIT + "figur.blend")
