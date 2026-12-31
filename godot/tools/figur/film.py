"""GIF und Bildstreifen aus den Laufbildern. Aufruf: python3 film.py"""
from PIL import Image, ImageDraw

from figur import NAME
from pfade import ARBEIT, AUSSCHNITT_HOEHE, AUSSCHNITT_MITTE, LAUF

N, W, H, ZYKLUS = 24, 420, 640, 1.4
px_m = H / AUSSCHNITT_HOEHE
boden = int(H / 2 + AUSSCHNITT_MITTE * px_m)
bilder = []
for i in range(N):
    c = Image.new('RGB', (W * 3, H), (150, 142, 132))
    d = ImageDraw.Draw(c)
    d.rectangle((0, boden, W * 3, H), fill=(112, 104, 96))
    # Bodenmarken laufen in der Seitenansicht mit dem Gehtempo mit: so sieht man, ob ein Fuß rutscht
    abstand = ZYKLUS / 4 * px_m
    versatz = (ZYKLUS * i / N * px_m) % abstand
    x = versatz
    while x < W:
        d.line((W - x, boden, W - x - 12, H), fill=(78, 70, 64), width=3)
        x += abstand
    for k, name in enumerate(('seite', 'schraeg', 'vorn')):
        a = Image.open(LAUF + '%s_%02d.png' % (name, i)).convert('RGBA')
        c.paste(a, (k * W, 0), a)
    bilder.append(c)
bilder[0].save(ARBEIT + '%s_laeuft.gif' % NAME, save_all=True, append_images=bilder[1:], duration=50, loop=0)
s = Image.new('RGB', (W * 6, H * 2), (150, 142, 132))
for k in range(6):
    s.paste(bilder[k * 4].crop((0, 0, W, H)), (k * W, 0))
    s.paste(bilder[k * 4].crop((W, 0, W * 2, H)), (k * W, H))
s.save(ARBEIT + 'lauf_streifen.png')
