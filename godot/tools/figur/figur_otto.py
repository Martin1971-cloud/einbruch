"""Alles, was nur für Otto gilt: Bauschritte, Umrisse, Gesichtspunkte, Maße. Die Kleidung nimmt ihre Farben aus den Ansichten."""
NAME = "otto"
SPIELNAMEN = ("crew_otto",)   # unter diesen Namen liegen die Spielbilder
QUELLE_ANSICHTEN = "crew/figur3d/otto_stehen_%d.png"
QUELLE_PORTRAIT, PORTRAIT_AUSSCHNITT = "crew/portraits/otto.png", None
SCHRITTE = ("grund", "anzug", "haut", "kopfform", "gesicht", "frisur", "aufnahme", "stand", "projektion", "pruefung")

# Grundkörper (MPFB)
KOERPERBAU = dict(gender=1.0, age=0.55, height=0.55, weight=0.5, muscle=0.55, proportions=0.8)
HAUTTEXTUR = "middleage_caucasian_male"
SCHUHMODELL = "shoes03"
ANZUGMODELL = "male_elegantsuit01"
HEMD, KRAWATTE = (206, 184, 152), (78, 62, 40)
ZM = 1.66                  # Höhe der Gesichtsmitte (m), darauf beziehen sich die Punkte der Frontansicht
KAMERA_DREHUNG = 22        # Startwert für die Blickrichtung des Porträts (Grad)
HAUT_ZEILEN = (200, 562)   # nur dazwischen liefert das Porträt Haut
BRAUEN_AUGEN = (slice(230, 325), slice(260, 535))  # bleibt im Hautbild erhalten
KOPF_BREITE, KOPF_HOCH = 72, 62  # Kopfausschnitt der Ansichten (Bildpunkte)
HAAR_UEBER = 0.030         # Mütze über dem Scheitel (m)
GESICHT_FREI = (0.020, 0.028, 0.034)  # darunter liegt vorn weder Haar noch Schirm
FARBABGLEICH = False       # Mütze und graues Haar behalten die Farben der Ansichten
HAAR_KOERNUNG = (380, 380, 380)  # gleichmäßige Körnung wie Wollstoff
HAAR_UNTERGRUND, HAAR_GLAETTEN = 1.0, 12   # keine Strähnen, Farben verlaufen lassen
HAAR_KURZ = True           # an Schläfen und Nacken liegt das Haar flach an
SCHULTER_ABFALL = 0.038    # so weit fallen die Schultern des Anzugs zur Seite ab (m)
ARM_WINKEL, BEIN_WINKEL = 6.0, 6.5   # Stehen wie in der Vorlage (Grad)
ARM_ABSTAND = 0.02         # beim Gehen und Stehen: Arme weiter vom Körper (Sakko)

# Umriss von Mütze und Haar im Porträt (grob, GrabCut bestimmt die Kante)
PORTRAIT = [(156,204),(165,147),(204,95),(277,43),(364,17),(450,14),(537,28),(615,55),(667,104),(679,156),(667,204),(644,225),(650,260),(638,263),(617,260),(598,286),(592,329),(589,395),(572,390),(563,312),(546,243),(541,194),(468,187),(381,194),(312,217),(269,243),(263,286),(208,274),(187,256),(165,234)]

# Umriss von Mütze und Haar in den vier Ansichten (Bildpunkte des Kopfausschnitts)
ANSICHT = {
 1: [(35,0.5),(46,3),(56,9),(63,15),(63,20),(58,26),(56,30),(56,36),(54,39),(52,34),(53,27),(52,23),(46,21),(35,20),(24,21),(18,23),(18,28),(19,34),(18,38),(16,36),(15,28),(10,24),(8,19),(9,13),(17,6),(25,2)],
 2: [(33,2),(45,4),(55,9),(66,11),(70,16),(68,19),(60,21),(54,22),(44,23),(42,24),(41,30),(39,33),(37,37),(35,37),(33,32),(28,30),(25,33),(24,38),(26,43),(27,46),(24,50),(20,52),(16,46),(13,38),(11,33),(7,30),(4,24),(5,18),(11,11),(20,5)],
 3: [(35,1),(46,3),(56,10),(63,18),(61,25),(56,29),(54,30),(54,38),(51,45),(48,49),(35,49),(22,49),(19,45),(17,38),(16,30),(12,28),(8,21),(10,15),(17,8),(26,3)],
 4: [(40,1),(52,2),(62,8),(69,16),(70,22),(66,27),(62,30),(63,36),(60,44),(55,50),(51,51),(50,46),(52,40),(51,34),(47,31),(43,32),(41,36),(38,36),(37,31),(35,27),(33,23),(26,21),(17,18),(8,17),(3,15),(4,11),(14,8),(28,3)]}
AUSSCHNITT_X = {1: 27, 2: 4, 3: 27, 4: 3}  # linke Kante des Kopfausschnitts
GESICHTSMITTE = {1: 35.5, 2: 28.5, 3: 35.3, 4: 45.0}  # Kopfachse in jeder Ansicht
STRICK_UMRISS, STRICK_PROBE = None, None
HAUT_UMRISS = None
ABZEICHEN = ()
BRILLE = None

HAAR_SATT = None
SAUM, KRAGEN = 0.038, 0.875   # Höhen als Anteil der Körpergröße
# Hosenbein laut Vorlage: (Höhe, Breite von vorn, Tiefe von der Seite), alles als Anteil der Körpergröße
BEIN = ((0.06, 0.074, 0.112), (0.15, 0.076, 0.120), (0.25, 0.080, 0.128), (0.35, 0.090, 0.134), (0.44, 0.103, 0.142))
SAKKO_TIEFE = 1.14         # das Sakko der Vorlage ist über der Brust tiefer
KAPPE = None
HAUT = (188, 132, 100)
SCHUH = (70, 42, 28)
HAAR_HELL = 0.86
KOPF_SCHMAL = 1.0
SCHULTER = 0.0
STOFFPROBE = False         # der Körper unter dem Anzug ist entfernt

# Gesichtspunkte: (Punkt auf der Frontansicht des Modells, Punkt im Porträt, Gewicht)
PAARE = {
 "auge_aussen_r": ((344, 452), (294, 308), 1), "auge_innen_r": ((436, 455), (354, 303), 1), "pupille_r": ((393, 449), (324, 303), 1),
 "auge_innen_l": ((604, 455), (425, 299), 1), "auge_aussen_l": ((696, 452), (501, 293), 1), "pupille_l": ((647, 449), (464, 291), 1),
 "braue_aussen_r": ((326, 408), (268, 280), .7), "braue_hoch_r": ((382, 390), (303, 268), .7), "braue_innen_r": ((470, 410), (358, 288), .7),
 "braue_innen_l": ((570, 410), (398, 273), .7), "braue_hoch_l": ((658, 390), (465, 250), .7), "braue_aussen_l": ((714, 408), (520, 270), .7),
 "nasenwurzel": ((520, 440), (380, 295), .6), "nasenspitze": ((520, 598), (370, 380), 1), "nasengrund": ((520, 640), (383, 403), 1),
 "fluegel_r": ((461, 619), (348, 395), .8), "fluegel_l": ((579, 619), (420, 393), .8),
 "mund_r": ((424, 735), (338, 460), 1), "mund_l": ((616, 735), (460, 453), 1), "lippe_oben": ((520, 708), (393, 448), 1),
 "lippe_mitte": ((520, 729), (393, 456), .8), "lippe_unten": ((520, 765), (393, 476), 1), "kinn": ((520, 884), (413, 565), 1),
 "wange_r": ((285, 630), (278, 365), .25), "kiefer_r": ((310, 795), (318, 510), .25), "kiefer_l": ((730, 792), (580, 462), .5)}
OHR = {"ohr_oben": ((.083, 323, 412), (630, 263)), "ohr_unten": ((.079, 311, 621), (608, 395)), "ohr_hinten": ((.084, 384, 493), (659, 310))}
