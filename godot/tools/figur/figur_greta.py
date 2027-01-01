"""Alles, was nur für Greta gilt: Bauschritte, Umrisse, Gesichtspunkte, Farben, Maße."""
NAME = "greta"
SPIELNAMEN = ("crew_greta",)   # unter diesen Namen liegen die Spielbilder
QUELLE_ANSICHTEN = "crew/figur3d/greta_stehen_%d.png"
QUELLE_PORTRAIT, PORTRAIT_AUSSCHNITT = "crew/portraits/greta.png", None
SCHRITTE = ("grund", "pulli_hose", "haut", "kopfform", "gesicht", "kragen", "frisur", "straehnen", "aufnahme", "stand", "pruefung")

# Grundkörper (MPFB)
KOERPERBAU = dict(gender=0.0, age=0.5, height=0.55, weight=0.34, muscle=0.42, cupsize=0.42, proportions=0.8)
HAUTTEXTUR = "young_caucasian_female"
SCHUHMODELL = "shoes01"
ZM = 1.54                  # Höhe der Gesichtsmitte (m), darauf beziehen sich die Punkte der Frontansicht
KAMERA_DREHUNG = 28        # Startwert für die Blickrichtung des Porträts (Grad)
HAUT_ZEILEN = (150, 566)   # nur dazwischen liefert das Porträt Haut
BRAUEN_AUGEN = (slice(245, 345), slice(265, 525))  # bleibt im Hautbild erhalten
KOPF_BREITE, KOPF_HOCH = 60, 62  # Kopfausschnitt der Ansichten (Bildpunkte)
HAAR_UEBER = 0.016         # Haar über dem Scheitel (m)
GESICHT_FREI = (0.022, 0.032, 0.044)  # bis so weit über den Augen liegt vorn kein Haar (außen, Mitte breit, Mitte)
FARBABGLEICH = True        # Haarfarbe der Ansichten auf die des Porträts bringen
HAAR_KOERNUNG = (520, 520, 45)   # feine Streifen längs der Haare
HAAR_UNTERGRUND, HAAR_GLAETTEN = 0.8, 0   # unter den Strähnen etwas dunkler
HAAR_KURZ = False          # das Haar fällt weit ab, keine angelegte Schicht
ARM_WINKEL, BEIN_WINKEL = 10.5, 5.2   # Stehen wie in der Vorlage (Grad)
ARM_ABSTAND = 0.0          # beim Gehen und Stehen: Arme weiter vom Körper (weite Jacke)
STOFFPROBE = True          # prüfen, ob beim Gehen Körper durch den Stoff scheint

# Umriss der Haare im Porträt (grob, GrabCut bestimmt die Kante)
PORTRAIT = [(300,72),(370,32),(440,18),(500,24),(548,62),(600,90),(640,135),(665,195),(680,250),(700,290),(722,340),(730,395),(728,436),(710,475),(672,498),(622,504),
    (592,482),(578,462),(584,438),(603,418),(627,394),(642,350),(642,305),(620,292),(597,310),(585,345),(576,310),(562,272),(540,225),(512,185),
    (482,150),(445,146),(385,150),(338,152),(312,175),(297,210),(280,245),(268,290),(270,330),(280,370),(300,420),(315,470),(335,522),(300,528),
    (260,518),(225,498),(196,470),(178,430),(180,395),(198,362),(214,322),(202,280),(196,232),(212,180),(250,122),(262,108)]

# Umriss der Haare in den vier Ansichten (Bildpunkte des 60 x 62 großen Kopfausschnitts)
ANSICHT = {
 1: [(28,.5),(36,.5),(42,4),(48,10),(53,18),(55,26),(58,32),(58,46),(55,51),(50,53),(45,54),(46,50),(48,44),(49,38),(48,30),(46,22),(44,15),(40,14),(27,14),(24,18),(21,24),(17,28),(16,34),(17,42),(18,50),(20,54),(13,53),(6,49),(3,45),(3,36),(6,30),(7,24),(10,16),(14,9),(20,4)],
 2: [(22,1),(40,3),(50,8),(54,10),(54,15),(50,15),(47,22),(43,26),(38,28),(35,30),(32,34),(30,34),(28,31),(25,32),(24,38),(27,42),(30,44),(32,47),(28,51),(24,54),(14,54),(6,51),(0,46),(0,34),(3,30),(5,22),(10,12),(16,4)],
 3: [(24,2),(38,2),(44,6),(48,12),(52,20),(55,30),(56,38),(58,42),(58,47),(55,52),(48,54),(40,55),(20,55),(10,54),(5,50),(2,46),(3,40),(7,34),(9,24),(12,14),(18,5)],
 4: [(22,2),(34,1),(44,4),(52,10),(56,20),(58,28),(60,34),(60,48),(55,52),(48,54),(40,54),(33,50),(31,46),(32,42),(38,38),(39,32),(36,28),(31,29),(30,33),(27,32),(24,28),(21,22),(18,14),(8,15),(6,16),(7,9),(12,5)]}
AUSSCHNITT_X = {1: 23, 2: 3, 3: 22, 4: -1}  # linke Kante des Kopfausschnitts
GESICHTSMITTE = {1: 31.7, 3: 30.7}          # vorn und hinten zählt Gesichts- bzw. Halsmitte, nicht die schiefe Frisur

# Pullover und Kragen im Porträt, dazu eine reine Strickstelle zum Auffüllen
STRICK_UMRISS = [(330,602),(372,590),(410,603),(480,598),(560,566),(625,556),(645,590),(656,672),(700,690),(790,745),(835,860),(840,886),(92,886),(130,780),(190,722),(300,690),(326,660)]
STRICK_PROBE = (760, 880, 180, 300)  # Zeilen und Spalten
HAUT_UMRISS = None
ABZEICHEN = ()
BRILLE = None

# Farben aus der Messung der Vorlage (etwas heller, weil die Vorlage schon beschattet ist)
PULLI = (88, 84, 66); HOSE = (58, 49, 40); GURT = (40, 32, 26)
# Höhen als Anteil der Körpergröße, ebenfalls gemessen
BUND, SAUM, KRAGEN = 0.612, 0.038, 0.890
# Hosenbein laut Vorlage: (Höhe, Breite von vorn, Tiefe von der Seite), alles als Anteil der Körpergröße
BEIN = ((0.03, 0.064, 0.080), (0.15, 0.066, 0.083), (0.25, 0.071, 0.093), (0.35, 0.080, 0.097), (0.45, 0.096, 0.108), (0.52, 0.110, 0.125))

HAAR_SATT = None
KAPPE = None
HAUT = (188, 128, 98)
SCHUH = (104, 56, 36)
HAAR_HELL = 0.82   # etwas dunkler als die Vorlage
KOPF_SCHMAL = 0.90  # der Kopf des Grundkörpers ist oben breiter als in der Vorlage
SCHULTER = 0.034    # so weit rücken die Schultern nach innen (m)

# Gesichtspunkte: (Punkt auf der Frontansicht des Modells, Punkt im Porträt, Gewicht)
PAARE = {
 "auge_aussen_r": ((370, 482), (291, 318), 1), "auge_innen_r": ((458, 488), (350, 324), 1), "pupille_r": ((413, 481), (324, 316), 1),
 "auge_innen_l": ((580, 488), (419, 322), 1), "auge_aussen_l": ((670, 480), (494, 309), 1), "pupille_l": ((625, 481), (459, 309), 1),
 "braue_aussen_r": ((316, 458), (270, 280), .7), "braue_hoch_r": ((372, 422), (281, 266), .7), "braue_innen_r": ((478, 440), (340, 296), .7),
 "braue_innen_l": ((562, 440), (396, 289), .7), "braue_hoch_l": ((668, 420), (470, 251), .7), "braue_aussen_l": ((722, 456), (516, 278), .7),
 "nasenwurzel": ((520, 478), (381, 306), .6), "nasenspitze": ((520, 600), (345, 394), 1), "nasengrund": ((520, 634), (378, 413), 1),
 "fluegel_r": ((468, 624), (347, 408), .8), "fluegel_l": ((572, 624), (418, 404), .8),
 "mund_r": ((438, 731), (344, 469), 1), "mund_l": ((603, 731), (448, 464), 1), "lippe_oben": ((520, 698), (378, 455), 1),
 "lippe_mitte": ((520, 724), (380, 469), .8), "lippe_unten": ((520, 767), (383, 490), 1), "kinn": ((520, 884), (392, 558), 1),
 "wange_r": ((288, 630), (279, 366), .25), "kiefer_r": ((322, 778), (306, 462), .25), "kiefer_l": ((728, 748), (562, 482), .5)}
OHR = {"ohr_oben": ((.070, 355, 463), (622, 296)), "ohr_unten": ((.063, 315, 660), (593, 411)), "ohr_hinten": ((.075, 408, 520), (642, 332))}
