"""Breite der Figur gegen die Vorlage auf mehreren Höhen, von vorn und von der Seite. Aufruf: python3 breiten.py"""
from PIL import Image

from figur_greta import NAME
from pfade import ASSETS, BILD

def breiten(p, f):
    im=Image.open(p).convert("RGBA"); a=im.split()[3].point(lambda v:255 if v>128 else 0); x0,y0,x1,y1=a.getbbox(); H=y1-y0; m=a.load(); px=im.load()
    y=min(y1-1,int(y1-f*H)); laeufe=[]; s=None
    for x in range(x0,x1+1):
        c=px[x,y] if x<x1 else (0,0,0,0)
        an = x<x1 and m[x,y] and not (c[0]>90 and c[2]>90 and c[1]<c[0]*0.5)
        if an and s is None: s=x
        if not an and s is not None: laeufe.append(x-s); s=None
    xs=[x for x in range(x0,x1) if m[x,y]]
    return ((xs[-1]-xs[0])/H if xs else 0), [round(l/H,3) for l in laeufe]
C = ASSETS + "crew/figur3d/" + NAME + "_stehen_%d.png"
for blickname,i in (("vorn",0),("seite",1)):
    print("==",blickname,"(Höhe%: Vorlage / Modell, Gesamtbreite und Einzelteile)")
    for p in (80,70,62,55,45,35,25,15,9):
        print(p, breiten(C%(i+1),p/100), breiten(BILD + "g%d.png" % i, p / 100))
