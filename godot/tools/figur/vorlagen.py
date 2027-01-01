"""Wertet Porträt und Ansichten aus: Haare und Person freistellen, Haarrichtung, Haut- und Strickbild.
Aufruf: python3 vorlagen.py   (braucht numpy und opencv, Ausgabe in $FIGUR_ARBEIT/vorlage)"""
import cv2
import numpy as np

from figur import *
from pfade import ANSICHTBILD, ASSETS, PORTRAITBILD, VORLAGE

ANSICHT_HOCH = 392         # Höhe der Ansichten in Bildpunkten, darauf beziehen sich alle Maße


def vorlagen_holen():
    for i in range(1, 5):
        a = cv2.imread(ASSETS + QUELLE_ANSICHTEN % i, cv2.IMREAD_UNCHANGED)
        if a.shape[0] != ANSICHT_HOCH:
            a = cv2.resize(a, (round(a.shape[1] * ANSICHT_HOCH / a.shape[0]), ANSICHT_HOCH), interpolation=cv2.INTER_AREA)
        cv2.imwrite(ANSICHTBILD % i, a)
    if PORTRAIT_AUSSCHNITT:  # ohne eigenes Porträt: Kopf der Frontansicht vor dunklem Grund
        x, y, seite = PORTRAIT_AUSSCHNITT
        a = cv2.imread(ANSICHTBILD % 1, cv2.IMREAD_UNCHANGED)
        a = cv2.copyMakeBorder(a, 0, 0, seite, seite, cv2.BORDER_CONSTANT)[y:y + seite, x + seite:x + 2 * seite]
        al = a[:, :, 3:] / 255.0
        p = (a[:, :, :3] * al + np.array((26, 22, 18)) * (1 - al)).astype(np.uint8)
    else:
        p = cv2.imread(ASSETS + QUELLE_PORTRAIT)
    cv2.imwrite(PORTRAITBILD, p[:, :, :3])


def kern(n):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n))


def freistellen(farbe, m, runden):
    cv2.grabCut(farbe, m, None, np.zeros((1, 65)), np.zeros((1, 65)), runden, cv2.GC_INIT_WITH_MASK)
    return np.isin(m, (cv2.GC_FGD, cv2.GC_PR_FGD)).astype(np.uint8)


def richtung(farbe, sobel, weite):
    """Laufrichtung der Haare: quer zum stärksten Helligkeitswechsel."""
    grau = cv2.cvtColor(farbe, cv2.COLOR_BGR2GRAY).astype(np.float32)
    gx, gy = cv2.Sobel(grau, cv2.CV_32F, 1, 0, ksize=sobel), cv2.Sobel(grau, cv2.CV_32F, 0, 1, ksize=sobel)
    jxx, jyy, jxy = [cv2.GaussianBlur(t, (0, 0), weite) for t in (gx * gx, gy * gy, gx * gy)]
    winkel = 0.5 * np.arctan2(2 * jxy, jxx - jyy) + np.pi / 2
    return np.cos(winkel), np.sin(winkel)


def auffuellen(farbe, haar, rand, radius):
    """Farbe über den Haarrand hinaus fortsetzen, damit die Projektion keine Haut oder Säume aufnimmt."""
    innen = cv2.erode(haar, kern(rand))
    return cv2.inpaint(farbe, ((innen == 0) * 255).astype(np.uint8), radius, cv2.INPAINT_TELEA)


def kontrollbild(farbe, haar):
    o = farbe.copy()
    o[haar > 0] = (o[haar > 0] * 0.55 + np.array((0, 255, 0)) * 0.45).astype(np.uint8)
    return o


def portrait_haare(bild):
    grob = np.zeros(bild.shape[:2], np.uint8)
    cv2.fillPoly(grob, [np.array(PORTRAIT)], 1)
    m = np.full(grob.shape, cv2.GC_BGD, np.uint8)
    m[cv2.dilate(grob, kern(25)) > 0] = cv2.GC_PR_BGD
    m[grob > 0] = cv2.GC_PR_FGD
    m[cv2.erode(grob, kern(21)) > 0] = cv2.GC_FGD
    haar = cv2.morphologyEx(freistellen(bild, m, 8), cv2.MORPH_OPEN, kern(3))
    cv2.imwrite(VORLAGE + "kontrolle_portrait.png", kontrollbild(bild, haar))
    du, dv = richtung(bild, 3, 6)
    np.savez(VORLAGE + "portrait.npz", haar=haar > 0, farbe=auffuellen(bild, haar, 7, 5)[:, :, ::-1], du=du, dv=dv)
    return haar


def kopfausschnitt(i):
    """Kopf der Ansicht i zehnfach vergrößert: Farbe und Körpermaske ohne den Magenta-Rand vom Freistellen."""
    a = cv2.imread(ANSICHTBILD % i, cv2.IMREAD_UNCHANGED)
    x0 = AUSSCHNITT_X[i]
    a = cv2.copyMakeBorder(a, 0, 0, 8, 8, cv2.BORDER_CONSTANT)[:KOPF_HOCH, x0 + 8:x0 + 8 + KOPF_BREITE]
    b, g, r, al = [a[:, :, k].astype(int) for k in range(4)]
    saum = (r > 150) & (b > 110) & (g < 110) & (b > g + 50)
    koerper = ((al > 128) & ~saum).astype(np.uint8)
    gross = lambda x, v: cv2.resize(x, None, fx=10, fy=10, interpolation=v)
    return a, x0, gross(a[:, :, :3], cv2.INTER_CUBIC), gross(koerper, cv2.INTER_LINEAR) > 0


def ansicht_haare(i):
    a, x0, farbe, kg = kopfausschnitt(i)
    grob = np.zeros(kg.shape, np.uint8)
    cv2.fillPoly(grob, [(np.array(ANSICHT[i]) * 10).astype(int)], 1)
    grob[~kg] = 0
    m = np.full(grob.shape, cv2.GC_PR_BGD, np.uint8)
    m[grob > 0] = cv2.GC_PR_FGD
    m[cv2.erode(grob, kern(21)) > 0] = cv2.GC_FGD
    m[cv2.dilate(grob, kern(31)) == 0] = cv2.GC_BGD
    m[~kg] = cv2.GC_BGD
    haar = cv2.morphologyEx(cv2.morphologyEx(freistellen(farbe, m, 5), cv2.MORPH_CLOSE, kern(9)), cv2.MORPH_OPEN, kern(9))
    haar[~kg] = 0
    spalten = np.nonzero((a[8:16, :, 3] > 128).any(axis=0))[0]
    mitte = x0 + GESICHTSMITTE.get(i, (spalten.min() + spalten.max()) / 2)
    du, dv = richtung(farbe, 5, 14)
    np.savez(VORLAGE + "ansicht%d.npz" % i, du=du, dv=dv, haar=haar, koerper=kg.astype(np.uint8),
             farbe=auffuellen(farbe, haar, 23, 6)[:, :, ::-1], x0=x0, mitte=mitte)
    o = kontrollbild(farbe, haar)
    o[~kg] = 255
    return o


def personmaske(bild, haar):
    hsv = cv2.cvtColor(bild, cv2.COLOR_BGR2HSV)
    person = cv2.morphologyEx(((haar > 0) | (hsv[:, :, 2] > 45)).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    np.savez(VORLAGE + "person.npz", person=cv2.dilate(person, np.ones((5, 5), np.uint8)) > 0,
             haar=cv2.dilate(haar, np.ones((5, 5), np.uint8)) > 0)


def ohne_brille(bild):
    """Die aufgemalte Brille aus dem Porträt entfernen, sie wird als eigener Körper nachgebaut."""
    if not BRILLE:
        return bild
    maske = np.zeros(bild.shape[:2], np.uint8)
    for mitte, achsen in BRILLE["glaeser"]:
        cv2.ellipse(maske, mitte, achsen, 0, 0, 360, 255, 11)
    for a, b in BRILLE["linien"]:
        cv2.line(maske, a, b, 255, 12)
    return cv2.inpaint(bild, maske, 5, cv2.INPAINT_TELEA)


def hautbild(bild, haar):
    """Haar, Hintergrund und Pullover durch benachbarten Hautton ersetzen, damit die Projektion nur Haut liefert."""
    hsv = cv2.cvtColor(bild, cv2.COLOR_BGR2HSV)
    keine = (cv2.dilate(haar * 255, np.ones((19, 19))) > 0) | (hsv[:, :, 2] < 45)
    keine[HAUT_ZEILEN[1]:, :] = True
    keine[BRAUEN_AUGEN] = False
    keine[:HAUT_ZEILEN[0], :] = True
    if HAUT_UMRISS:  # außerhalb liegt Hintergrund, den die Helligkeit nicht erkennt
        innen = cv2.fillPoly(np.zeros(bild.shape[:2], np.uint8), [np.array(HAUT_UMRISS)], 1)
        keine |= innen == 0
    klein = cv2.resize(bild, None, fx=0.25, fy=0.25)
    maske = cv2.resize(keine.astype(np.uint8), None, fx=0.25, fy=0.25, interpolation=cv2.INTER_NEAREST)
    voll = cv2.resize(cv2.inpaint(klein, maske * 255, 5, cv2.INPAINT_TELEA), (887, 887), interpolation=cv2.INTER_CUBIC)
    weich = cv2.GaussianBlur(keine.astype(np.float32), (0, 0), 5)[:, :, None]
    weich = np.maximum(weich, keine[:, :, None].astype(np.float32))
    cv2.imwrite(VORLAGE + "haut_portrait.png", (bild * (1 - weich) + voll * weich).astype(np.uint8))


def strickbild(bild):
    """Pullover und Kragen aus dem Porträt, der Rest mit einer gekachelten Stelle davon gefüllt."""
    z0, z1, s0, s1 = STRICK_PROBE
    flick = bild[z0:z1, s0:s1]
    paar = np.hstack((flick, flick[:, ::-1]))
    paar = np.vstack((paar, paar[::-1]))
    kachel = np.tile(paar, (4, 4, 1))[:887, :887]
    maske = np.zeros(bild.shape[:2], np.uint8)
    cv2.fillPoly(maske, [np.array(STRICK_UMRISS)], 1)
    m = cv2.GaussianBlur(maske.astype(np.float32), (0, 0), 3)[:, :, None]
    cv2.imwrite(VORLAGE + "strick_portrait.png", (bild * m + kachel * (1 - m)).astype(np.uint8))


def ganzbild(i):
    """Ganze Ansicht für die Projektion auf die Kleidung: Farbe ohne Saum, über den Rand hinaus fortgesetzt."""
    a = cv2.imread(ANSICHTBILD % i, cv2.IMREAD_UNCHANGED)
    b, g, r, al = [a[:, :, k].astype(int) for k in range(4)]
    saum = (r > 110) & (b > 80) & (g < r * 0.6) & (b > g + 25)
    haut_hemd = ((r > 172) & (r + g + b > 390)).astype(np.uint8)  # Gesicht, Hände und Hemd gehören nicht auf den Stoff
    haut_hemd = cv2.dilate(haut_hemd, kern(11))
    if i == 1:
        for x, y, radius in ABZEICHEN:  # helle Metallteile gehören doch auf den Stoff
            cv2.circle(haut_hemd, (x, y), radius, 0, -1)
    maske = cv2.erode(((al > 128) & ~saum & (haut_hemd == 0)).astype(np.uint8), kern(3))
    farbe = cv2.inpaint(a[:, :, :3], ((maske == 0) * 255).astype(np.uint8), 4, cv2.INPAINT_TELEA)
    np.savez(VORLAGE + "ganz%d.npz" % i, farbe=farbe[:, :, ::-1], maske=maske)


vorlagen_holen()
bild = cv2.resize(cv2.imread(PORTRAITBILD), (887, 887), interpolation=cv2.INTER_CUBIC)
haar = portrait_haare(bild)
cv2.imwrite(VORLAGE + "kontrolle_ansichten.png", np.hstack([ansicht_haare(i) for i in ANSICHT]))
personmaske(bild, haar)
hautbild(ohne_brille(bild), haar)
if STRICK_UMRISS:
    strickbild(bild)
if "projektion" in SCHRITTE:
    for i in range(1, 5):
        ganzbild(i)
print("VORLAGEN fertig: Kontrollbilder in", VORLAGE)
