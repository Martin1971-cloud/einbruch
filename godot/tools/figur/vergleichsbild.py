"""Ein Bild zum Ansehen: Vorlage neben Figur (Porträt, Kopfwinkel, ganze Figur). Aufruf: python3 vergleichsbild.py"""
from PIL import Image, ImageDraw, ImageFont

from figur_greta import NAME
from pfade import ARBEIT, ASSETS, BILD

blatt = Image.new("RGB", (2500, 1500), (150, 142, 132))


def setze(pfad, x, y, groesse=None):
    a = Image.open(pfad).convert("RGBA")
    if groesse:
        a = a.resize(groesse)
    blatt.paste(a, (x, y), a)


schrift = ImageFont.load_default(size=24)
setze(ASSETS + "crew/portraits/%s.png" % NAME, 0, 0, (500, 500))
setze(BILD + "portrait.png", 500, 0, (500, 500))
stift = ImageDraw.Draw(blatt)
stift.text((10, 8), "Vorlage", font=schrift, fill=(255, 255, 255))
stift.text((510, 8), "3D-Figur, gleicher Winkel", font=schrift, fill=(0, 0, 0))
for i, gier in enumerate((-60, -30, 0, 30, 60)):
    setze(BILD + "k%+d.png" % gier, i * 500, 500)
for i in range(3):
    vorlage = ASSETS + "crew/figur3d/%s_stehen_%d.png" % (NAME, i + 1)
    breite, hoehe = Image.open(vorlage).size
    setze(vorlage, 40 + i * 780, 1015, (int(breite * 470 / hoehe), 470))
    setze(BILD + "g%d.png" % i, 330 + i * 780, 1012, (int(360 * 478 / 940), 478))
blatt.save(ARBEIT + "vergleich.png")
