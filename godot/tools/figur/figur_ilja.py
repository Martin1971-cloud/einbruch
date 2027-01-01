"""Alles, was nur für Ilja gilt: Bauschritte, Umrisse, Gesichtspunkte, Maße. Die Kleidung nimmt ihre Farben aus den Ansichten."""
NAME = "ilja"
SPIELNAMEN = ("crew_ilja",)   # unter diesen Namen liegen die Spielbilder
QUELLE_ANSICHTEN = "crew/figur3d/ilja_stehen_%d.png"
QUELLE_PORTRAIT, PORTRAIT_AUSSCHNITT = "crew/portraits/ilja.png", None
SCHRITTE = ("grund", "anzug", "mantel", "haut", "kopfform", "gesicht", "frisur", "fliegerbrille", "aufnahme", "stand", "projektion", "pruefung")

# Grundkörper (MPFB), derselbe wie bei Greta: so gelten deren Messpunkte auf der Frontansicht
KOERPERBAU = dict(gender=0.0, age=0.5, height=0.55, weight=0.34, muscle=0.42, cupsize=0.42, proportions=0.8)
HAUTTEXTUR = "young_caucasian_female"
SCHUHMODELL = "shoes01"
ANZUGMODELL = "male_elegantsuit01"
HEMD, KRAWATTE = (208, 178, 134), (196, 166, 122)
ZM = 1.54                  # Höhe der Gesichtsmitte (m), darauf beziehen sich die Punkte der Frontansicht
KAMERA_DREHUNG = 26        # Startwert für die Blickrichtung des Porträts (Grad)
HAUT_ZEILEN = (190, 562)   # nur dazwischen liefert das Porträt Haut
BRAUEN_AUGEN = (slice(245, 345), slice(260, 530))  # bleibt im Hautbild erhalten
KOPF_BREITE, KOPF_HOCH = 80, 82  # Kopfausschnitt der Ansichten (Bildpunkte)
HAAR_UEBER = 0.022         # Haar und Fliegerbrille über dem Scheitel (m)
GESICHT_FREI = (0.022, 0.032, 0.044)  # darunter liegt vorn kein Haar
FARBABGLEICH = False       # nur bei einfarbigem Haar die Farbstufen des Porträts übernehmen
HAAR_KOERNUNG = (700, 700, 220)  # leicht in der Höhe gestreckt
HAAR_UNTERGRUND, HAAR_GLAETTEN = 1.0, 14
HAAR_KURZ = True           # am Hinterkopf liegt eine Haarschicht auf dem Kopf
SCHULTER_ABFALL = 0.035    # so weit fallen die Schultern des Anzugs zur Seite ab (m)
ARM_WINKEL, BEIN_WINKEL = 8.0, 6.5   # Stehen wie in der Vorlage (Grad)
ARM_ABSTAND = 0.035        # beim Gehen und Stehen: Arme weiter vom Körper (Mantel)

# Umriss von Haar und Kopfschmuck im Porträt (grob, GrabCut bestimmt die Kante)
PORTRAIT = [(300,30),(380,8),(470,20),(560,60),(630,120),(660,200),(650,260),(700,300),(715,360),(700,420),(760,450),(795,510),(780,570),(800,620),(780,670),(720,680),(660,600),(600,540),(580,470),(590,420),(625,390),(625,340),(590,320),(565,350),(560,300),(555,250),(520,215),(450,190),(390,150),(330,180),(280,220),(265,270),(270,330),(280,400),(300,480),(330,540),(370,570),(330,600),(300,640),(250,650),(225,610),(240,560),(190,540),(175,490),(200,430),(165,360),(180,300),(160,240),(170,200),(205,190),(210,130),(260,70)]

# Umriss von Haar und Kopfschmuck in den vier Ansichten (Bildpunkte des Kopfausschnitts)
ANSICHT = {
 1: [(39,1),(49,2),(58,9),(64,19),(65,28),(71,34),(70,39),(67,47),(75,50),(76,58),(74,64),(75,72),(71,76),(64,74),(57,66),(54,58),(59,47),(59,37),(57,28),(51,22),(41,17),(33,22),(26,28),(25,34),(23,43),(24,49),(29,58),(26,65),(20,70),(13,76),(6,72),(7,65),(4,58),(5,51),(11,47),(12,35),(17,27),(20,17),(26,7),(33,2)],
 2: [(49,3),(57,5),(65,11),(67,17),(65,22),(61,22),(58,26),(53,29),(48,34),(44,36),(39,40),(37,47),(38,56),(40,60),(36,64),(31,69),(26,76),(19,80),(10,78),(6,72),(4,58),(9,49),(16,46),(16,37),(12,32),(12,22),(18,15),(26,7),(38,4)],
 3: [(40,2),(52,6),(61,15),(64,23),(62,29),(67,35),(67,43),(65,47),(70,51),(74,56),(74,64),(71,66),(74,73),(69,78),(61,77),(52,78),(43,79),(37,77),(24,78),(17,77),(9,74),(8,67),(9,63),(6,58),(8,51),(17,45),(17,38),(14,32),(19,26),(19,20),(22,12),(31,4)],
 4: [(29,2),(41,4),(51,5),(61,10),(68,18),(69,29),(66,38),(64,43),(72,48),(76,53),(76,69),(71,77),(64,79),(59,77),(55,69),(49,67),(44,63),(43,54),(45,47),(45,37),(40,32),(35,25),(28,22),(21,22),(15,21),(13,17),(17,9),(23,4)]}
AUSSCHNITT_X = {1: 19, 2: -3, 3: 17, 4: 2}  # linke Kante des Kopfausschnitts
GESICHTSMITTE = {1: 41.0, 2: 39.0, 3: 40.0, 4: 43.0}  # Kopfachse in jeder Ansicht
STRICK_UMRISS, STRICK_PROBE = None, None
HAUT_UMRISS = None
ABZEICHEN = ()
BRILLE = None
FLIEGERBRILLE = (12, 37)  # Höhe vorn und hinten (Zeile der Vorlage)

# Mantelschoß laut Vorlage: (Bildzeile, halbe Breite von vorn, Vorderkante und Rückenkante von der Seite)
MANTEL = ((170, 34, 71, 16), (200, 40, 73, 10), (240, 46, 75, 7), (294, 52, 78, 3))

HAAR_SATT = 0.74          # Haarfarben mit weniger Sättigung gehören zum Kopfschmuck
SAUM, KRAGEN = 0.038, 0.845   # Höhen als Anteil der Körpergröße
# Hosenbein laut Vorlage: (Höhe, Breite von vorn, Tiefe von der Seite), alles als Anteil der Körpergröße
BEIN = ((0.06, 0.050, 0.076), (0.13, 0.079, 0.093), (0.20, 0.082, 0.107), (0.35, 0.086, 0.116), (0.44, 0.095, 0.130))
SAKKO_TIEFE = 1.10         # der Mantel der Vorlage ist über der Brust tiefer
KAPPE = None
HAUT = (196, 134, 104)
SCHUH = (92, 50, 28)
HAAR_HELL = 0.90
KOPF_SCHMAL = 0.90         # der Kopf des Grundkörpers ist oben breiter als in der Vorlage
SCHULTER = 0.015           # so weit rücken die Schultern nach innen (m)
STOFFPROBE = False         # der Körper unter dem Anzug ist entfernt

# Gesichtspunkte: (Punkt auf der Frontansicht des Modells, Punkt im Porträt, Gewicht)
PAARE = {
 "auge_aussen_r": ((370, 482), (285, 322), 1), "auge_innen_r": ((458, 488), (345, 331), 1), "pupille_r": ((413, 481), (319, 324), 1),
 "auge_innen_l": ((580, 488), (414, 322), 1), "auge_aussen_l": ((670, 480), (492, 309), 1), "pupille_l": ((625, 481), (454, 315), 1),
 "braue_aussen_r": ((316, 458), (265, 289), .7), "braue_hoch_r": ((372, 422), (287, 277), .7), "braue_innen_r": ((478, 440), (335, 300), .7),
 "braue_innen_l": ((562, 440), (392, 292), .7), "braue_hoch_l": ((668, 420), (457, 264), .7), "braue_aussen_l": ((722, 456), (507, 280), .7),
 "nasenwurzel": ((520, 478), (372, 320), .6), "nasenspitze": ((520, 600), (367, 397), 1), "nasengrund": ((520, 634), (375, 412), 1),
 "fluegel_r": ((468, 624), (342, 404), .8), "fluegel_l": ((572, 624), (410, 402), .8),
 "mund_r": ((438, 731), (339, 472), 1), "mund_l": ((603, 731), (442, 467), 1), "lippe_oben": ((520, 698), (380, 455), 1),
 "lippe_mitte": ((520, 724), (384, 467), .8), "lippe_unten": ((520, 767), (377, 490), 1), "kinn": ((520, 884), (380, 562), 1),
 "wange_r": ((288, 630), (280, 410), .25), "kiefer_r": ((322, 778), (317, 500), .25), "kiefer_l": ((728, 748), (562, 480), .5)}
OHR = {"ohr_oben": ((.070, 355, 463), (618, 331)), "ohr_unten": ((.063, 315, 660), (585, 415)), "ohr_hinten": ((.075, 408, 520), (632, 355))}
