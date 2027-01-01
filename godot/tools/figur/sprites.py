"""Rechnet die Spielbilder auf 128 x 192 herunter, gibt ihnen eine dünne dunkle Kontur und legt sie ins Spiel.
Aufruf: python3 sprites.py   (nach lauf.py -- spiel)"""
import glob
import os

from PIL import Image, ImageFilter

from figur import NAME, SPIELNAMEN
from pfade import ASSETS, LAUF

GROESSE = (128, 192)
KONTUR = (24, 20, 26)


def spielbild(pfad):
    a = Image.open(pfad).convert("RGBA").resize(GROESSE, Image.LANCZOS)
    a = a.filter(ImageFilter.UnsharpMask(radius=0.8, percent=60))
    deckend = a.getchannel("A").point(lambda v: 255 if v > 110 else 0)
    bild = Image.new("RGBA", GROESSE, KONTUR + (0,))
    bild.putalpha(deckend.filter(ImageFilter.MaxFilter(3)).point(lambda v: v * 3 // 4))
    bild.alpha_composite(a)
    return bild


bilder = sorted(glob.glob(LAUF + "spiel/*.png"))
for pfad in bilder:
    bild = spielbild(pfad)
    for name in SPIELNAMEN:
        bild.save(ASSETS + "sprites/%s_%s" % (name, os.path.basename(pfad)))
print("SPRITES %d Bilder für %s" % (len(bilder), NAME))
