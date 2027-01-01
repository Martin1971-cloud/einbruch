"""Alles, was nur für Teo gilt: Bauschritte, Umrisse, Gesichtspunkte, Maße. Die Kleidung nimmt ihre Farben aus den Ansichten."""
NAME = "teo"
SPIELNAMEN = ("crew_teo",)   # unter diesen Namen liegen die Spielbilder
QUELLE_ANSICHTEN = "crew/figur3d/teo_stehen_%d.png"
QUELLE_PORTRAIT, PORTRAIT_AUSSCHNITT = "crew/portraits/teo.png", None
SCHRITTE = ("grund", "anzug", "mantel", "haut", "kopfform", "gesicht", "brille", "frisur", "aufnahme", "stand", "projektion", "pruefung")

# Grundkörper (MPFB), derselbe wie bei Otto: so gelten dessen Messpunkte auf der Frontansicht
KOERPERBAU = dict(gender=1.0, age=0.55, height=0.55, weight=0.5, muscle=0.55, proportions=0.8)
HAUTTEXTUR = "middleage_caucasian_male"
SCHUHMODELL = "shoes03"
ANZUGMODELL = "male_elegantsuit01"
HEMD, KRAWATTE = (222, 206, 184), (48, 36, 32)
ZM = 1.66                  # Höhe der Gesichtsmitte (m), darauf beziehen sich die Punkte der Frontansicht
KAMERA_DREHUNG = 22        # Startwert für die Blickrichtung des Porträts (Grad)
HAUT_ZEILEN = (170, 556)   # nur dazwischen liefert das Porträt Haut
BRAUEN_AUGEN = (slice(235, 330), slice(265, 545))  # bleibt im Hautbild erhalten
KOPF_BREITE, KOPF_HOCH = 72, 62  # Kopfausschnitt der Ansichten (Bildpunkte)
HAAR_UEBER = 0.030         # Haartolle über dem Scheitel (m)
GESICHT_FREI = (0.020, 0.030, 0.040)  # darunter liegt vorn kein Haar
FARBABGLEICH = True        # Haar nimmt die Farbstufen des Porträts an
HAAR_KOERNUNG = (900, 900, 260)  # in der Höhe gestreckt wie Strähnen
HAAR_UNTERGRUND, HAAR_GLAETTEN = 1.0, 6
HAAR_KURZ = True           # an Schläfen und Nacken liegt das Haar flach an
SCHULTER_ABFALL = 0.042    # so weit fallen die Schultern des Anzugs zur Seite ab (m)
ARM_WINKEL, BEIN_WINKEL = 6.0, 7.5   # Stehen wie in der Vorlage (Grad)
ARM_ABSTAND = 0.035        # beim Gehen und Stehen: Arme weiter vom Körper (Mantel)

# Umriss des Haars im Porträt (grob, GrabCut bestimmt die Kante)
PORTRAIT = [(262,258),(240,232),(232,205),(222,170),(216,130),(232,95),(270,68),(300,40),(350,22),(420,8),(480,18),(545,50),(590,75),(630,120),(655,170),(655,215),(645,245),(615,262),(600,268),(590,318),(575,318),(570,270),(555,240),(545,200),(530,150),(500,128),(450,132),(380,140),(340,150),(335,190),(300,210),(275,205),(272,245),(268,285),(258,275)]

# Umriss des Haars in den vier Ansichten (Bildpunkte des Kopfausschnitts)
ANSICHT = {
 1: [(26,3),(37,1),(47,3),(52,8),(58,13),(59,21),(56,30),(54,33),(52,30),(52,21),(49,15),(38,15),(32,16),(31,21),(25,22),(22,23),(21,30),(20,34),(17,32),(16,25),(14,20),(15,13),(19,9)],
 2: [(25,4),(35,2),(45,5),(50,1),(59,5),(61,11),(58,20),(53,21),(50,19),(44,19),(44,28),(40,32),(39,36),(37,36),(34,30),(29,30),(26,34),(26,43),(25,50),(22,50),(18,44),(13,34),(11,26),(11,20),(14,15),(18,10)],
 3: [(28,3),(36,1),(46,3),(54,8),(58,15),(58,22),(56,31),(55,39),(49,47),(46,50),(36,51),(26,50),(21,44),(17,34),(15,25),(15,18),(18,11)],
 4: [(14,6),(24,2),(35,1),(46,3),(55,7),(57,11),(62,17),(64,26),(61,36),(58,45),(55,49),(51,50),(50,45),(49,37),(48,32),(42,30),(41,34),(38,36),(35,37),(35,32),(31,26),(30,15),(24,16),(19,18),(14,22),(11,21),(11,11)]}
AUSSCHNITT_X = {1: 27, 2: 3, 3: 26, 4: 10}  # linke Kante des Kopfausschnitts
GESICHTSMITTE = {1: 37.0, 2: 32.0, 3: 36.0, 4: 42.5}  # Kopfachse in jeder Ansicht
STRICK_UMRISS, STRICK_PROBE = None, None
# Brille im Porträt: Gläser (Mitte, Halbachsen) und Bügel; sie wird aus der Haut entfernt und als Körper nachgebaut
HAUT_UMRISS = None
ABZEICHEN = ()
BRILLE = {"glaeser": (((320, 322), (49, 45)), ((470, 311), (52, 46))),
          "linien": (((370, 292), (418, 291)), ((520, 285), (606, 272)), ((255, 308), (274, 303)))}

# Mantelschoß laut Vorlage: (Bildzeile, halbe Breite von vorn, Vorderkante und Rückenkante von der Seite)
MANTEL = ((176, 36, 74, 13), (190, 41, 76, 9), (210, 43, 77, 7), (240, 47, 78, 5), (289, 51, 81, 1))

HAAR_SATT = None
SAUM, KRAGEN = 0.038, 0.845   # Höhen als Anteil der Körpergröße
# Hosenbein laut Vorlage: (Höhe, Breite von vorn, Tiefe von der Seite), alles als Anteil der Körpergröße
BEIN = ((0.06, 0.072, 0.097), (0.15, 0.074, 0.103), (0.25, 0.078, 0.111), (0.35, 0.084, 0.120), (0.44, 0.095, 0.134))
SAKKO_TIEFE = 1.14         # der Mantel der Vorlage ist über der Brust tiefer
KAPPE = None
HAUT = (198, 138, 104)
SCHUH = (38, 28, 24)
HAAR_HELL = 0.90
KOPF_SCHMAL = 1.0
SCHULTER = 0.0
STOFFPROBE = False         # der Körper unter dem Anzug ist entfernt

# Gesichtspunkte: (Punkt auf der Frontansicht des Modells, Punkt im Porträt, Gewicht)
PAARE = {
 "auge_aussen_r": ((344, 452), (305, 309), 1), "auge_innen_r": ((436, 455), (355, 312), 1), "pupille_r": ((393, 449), (335, 306), 1),
 "auge_innen_l": ((604, 455), (441, 300), 1), "auge_aussen_l": ((696, 452), (510, 294), 1), "pupille_l": ((647, 449), (476, 292), 1),
 "braue_aussen_r": ((326, 408), (279, 279), .7), "braue_hoch_r": ((382, 390), (312, 263), .7), "braue_innen_r": ((470, 410), (357, 280), .7),
 "braue_innen_l": ((570, 410), (412, 270), .7), "braue_hoch_l": ((658, 390), (475, 245), .7), "braue_aussen_l": ((714, 408), (535, 267), .7),
 "nasenwurzel": ((520, 440), (392, 300), .6), "nasenspitze": ((520, 598), (395, 387), 1), "nasengrund": ((520, 640), (397, 402), 1),
 "fluegel_r": ((461, 619), (361, 392), .8), "fluegel_l": ((579, 619), (437, 390), .8),
 "mund_r": ((424, 735), (354, 457), 1), "mund_l": ((616, 735), (467, 450), 1), "lippe_oben": ((520, 708), (400, 441), 1),
 "lippe_mitte": ((520, 729), (402, 452), .8), "lippe_unten": ((520, 765), (400, 474), 1), "kinn": ((520, 884), (402, 557), 1),
 "wange_r": ((285, 630), (280, 410), .25), "kiefer_r": ((310, 795), (315, 505), .25), "kiefer_l": ((730, 792), (580, 470), .5)}
OHR = {"ohr_oben": ((.083, 323, 412), (625, 268)), "ohr_unten": ((.079, 311, 621), (600, 392)), "ohr_hinten": ((.084, 384, 493), (647, 325))}
