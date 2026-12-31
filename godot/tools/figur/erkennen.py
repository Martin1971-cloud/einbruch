"""Wiedererkennung: Wie ähnlich ist ein Bild jedem Crew-Porträt? (YuNet findet das Gesicht, SFace vergleicht)
Aufruf: python3 erkennen.py bild.png ...   (Modelle in $FIGUR_ARBEIT/erkennung)"""
import glob
import os
import sys

import cv2
import numpy as np

from pfade import ARBEIT, ASSETS

M = ARBEIT + "erkennung/"
finder = cv2.FaceDetectorYN.create(M + "face_detection_yunet_2023mar.onnx", "", (320, 320), 0.6)
erkenner = cv2.FaceRecognizerSF.create(M + "face_recognition_sface_2021dec.onnx", "")


def merkmale(pfad):
    a = cv2.imread(pfad, cv2.IMREAD_UNCHANGED)
    if a.shape[2] == 4:
        m = a[:, :, 3:] / 255.0
        a = (a[:, :, :3] * m + np.array((40, 30, 25)) * (1 - m)).astype(np.uint8)
    finder.setInputSize((a.shape[1], a.shape[0]))
    _, f = finder.detect(a)
    return None if f is None else erkenner.feature(erkenner.alignCrop(a, f[0]))


crew = {os.path.basename(p)[:-4]: merkmale(p) for p in sorted(glob.glob(ASSETS + "crew/portraits/*.png"))}
crew = {n: m for n, m in crew.items() if m is not None}
for pfad in sys.argv[1:]:
    m = merkmale(pfad)
    if m is None:
        print("ERKENNEN %-22s kein Gesicht gefunden" % os.path.basename(pfad)); continue
    werte = sorted(((float(erkenner.match(m, c, cv2.FaceRecognizerSF_FR_COSINE)), n) for n, c in crew.items()), reverse=True)
    print("ERKENNEN %-22s %s %.2f | nächste: %s %.2f   (%d Porträts, gleiche Person ab 0.36)" % (os.path.basename(pfad), werte[0][1], werte[0][0], werte[1][1], werte[1][0], len(werte)))
