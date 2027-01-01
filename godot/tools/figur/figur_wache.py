"""Die Wache im Gebäude: Bauschritte, Umrisse, Gesichtspunkte, Maße. Die Uniform nimmt ihre Farben aus den Ansichten."""
NAME = "wache"
SPIELNAMEN = ("wache_innen",)
QUELLE_ANSICHTEN = "crew/figur3d_wache/wache_stehen_%d.png"
QUELLE_PORTRAIT, PORTRAIT_AUSSCHNITT = None, (25, 0, 80)  # Kopf der Frontansicht: Spalte, Zeile, Seitenlänge
SCHRITTE = ("grund", "anzug", "haut", "kopfform", "gesicht", "frisur", "aufnahme", "stand", "projektion", "pruefung")

# Grundkörper (MPFB), derselbe wie bei Otto: so gelten dessen Messpunkte auf der Frontansicht
KOERPERBAU = dict(gender=1.0, age=0.55, height=0.55, weight=0.5, muscle=0.55, proportions=0.8)
HAUTTEXTUR = "middleage_caucasian_male"
SCHUHMODELL = "shoes03"
ANZUGMODELL = "male_elegantsuit01"
HEMD, KRAWATTE = (228, 205, 190), (36, 28, 26)
ZM = 1.66                  # Höhe der Gesichtsmitte (m), darauf beziehen sich die Punkte der Frontansicht
KAMERA_DREHUNG = 0         # das Gesicht kommt aus der Frontansicht
HAUT_ZEILEN = (385, 735)   # nur dazwischen liefert das Porträt Haut
BRAUEN_AUGEN = (slice(375, 455), slice(270, 640))  # bleibt im Hautbild erhalten
KOPF_BREITE, KOPF_HOCH = 72, 70  # Kopfausschnitt der Ansichten (Bildpunkte)
HAAR_UEBER = 0.048         # Dienstmütze über dem Scheitel (m)
GESICHT_FREI = (0.016, 0.022, 0.028)  # darunter liegt vorn weder Haar noch Schirm
FARBABGLEICH = False       # Mütze und Haar behalten die Farben der Ansichten
HAAR_KOERNUNG = (900, 900, 900)  # glatter Stoff
HAAR_UNTERGRUND, HAAR_GLAETTEN = 1.0, 4
HAAR_KURZ = True           # an Schläfen und Nacken liegt das Haar flach an
SCHULTER_ABFALL = 0.034    # so weit fallen die Schultern des Anzugs zur Seite ab (m)
ARM_WINKEL, BEIN_WINKEL = 7.0, 6.5   # Stehen wie in der Vorlage (Grad)
ARM_ABSTAND = 0.02         # beim Gehen und Stehen: Arme weiter vom Körper (Uniformjacke)

# Umriss von Mütze und Haar im Porträt (grob, GrabCut bestimmt die Kante)
PORTRAIT = [(454,25),(602,50),(714,112),(764,186),(757,267),(689,329),(671,372),(658,428),(640,422),(637,372),(602,360),(460,366),(305,360),(268,372),(261,428),(249,428),(243,372),(218,329),(144,267),(137,198),(181,124),(268,56)]

# Umriss von Mütze und Haar in den vier Ansichten (Bildpunkte des Kopfausschnitts)
ANSICHT = {
 1: [(36.9,2.2),(50.3,4.5),(60.4,10.1),(64.9,16.8),(64.3,24),(58.2,29.6),(56.5,33.6),(55.4,38.6),(53.7,38),(53.5,33.6),(50.3,32.4),(37.5,33),(23.5,32.4),(20.1,33.6),(19.6,38.6),(18.5,38.6),(17.9,33.6),(15.7,29.6),(8.9,24),(8.4,17.9),(12.3,11.2),(20.1,5)],
 2: [(59.8,2),(60.4,16.8),(61,25.2),(62.6,29.1),(68.2,30.2),(62.6,31.9),(61,31.3),(52.6,30.2),(47,32.4),(44.7,41.4),(41.9,41.4),(40.8,36.9),(36.9,34.7),(33.6,38),(32.4,44.7),(33.6,49.2),(29.1,49.2),(26.3,53.7),(23.5,55.9),(20.1,55.9),(17.9,48.1),(14.5,40.3),(12.3,34.7),(6.7,33.6),(6.2,30.8),(13.4,24.6),(22.4,16.8),(33.6,11.2),(47,6.7)],
 3: [(38,2.5),(53.7,5),(63.8,11.2),(64.9,20.1),(63.8,25.7),(58.2,30.8),(56.5,34.7),(55.4,38.6),(55.9,47),(54.8,52.6),(51.5,56.5),(38,57.6),(24.6,56.5),(20.1,52.6),(17.9,44.7),(16.8,39.1),(16.2,33.6),(12.3,29.1),(9.5,22.4),(10.1,13.4),(17.9,6.7),(28,3.4)],
 4: [(10.1,2),(19,3.9),(33.6,10.1),(48.1,19),(58.2,29.1),(66,33.6),(62.6,35.8),(55.9,35.8),(53.7,42.5),(50.3,50.3),(47,57),(43.6,55.9),(41.4,49.2),(43.6,42.5),(42.5,36.9),(36.9,34.7),(33.6,38),(31.9,41.4),(30.2,41.4),(29.6,34.7),(26.8,31.3),(20.1,30.2),(11.2,30.8),(6.7,29.6),(13.4,26.8),(15.1,21.3),(14,16.8),(15.7,6.7)]}
AUSSCHNITT_X = {1: 29, 2: -2, 3: 31, 4: 4}  # linke Kante des Kopfausschnitts
GESICHTSMITTE = {1: 37.3, 2: 41.0, 3: 36.3, 4: 32.0}  # Kopfachse in jeder Ansicht
STRICK_UMRISS, STRICK_PROBE = None, None
HAUT_UMRISS = [(277,376),(643,376),(643,532),(609,631),(543,704),(460,731),(376,704),(310,631),(277,532)]
ABZEICHEN = ((94, 106, 9), (67, 166, 9))  # Marke und Gürtelschnalle in der Frontansicht
BRILLE = None
RANG = None                # Dienstgrad-Zeichen, die die Vorlage nicht hat

SAUM, KRAGEN = 0.038, 0.865   # Höhen als Anteil der Körpergröße
# Hosenbein laut Vorlage: (Höhe, Breite von vorn, Tiefe von der Seite), alles als Anteil der Körpergröße
BEIN = ((0.06, 0.071, 0.095), (0.15, 0.079, 0.102), (0.25, 0.090, 0.112), (0.35, 0.098, 0.122), (0.44, 0.105, 0.135))
SAKKO_TIEFE = 1.12         # die Uniformjacke ist über der Brust tiefer als der Anzug
HAAR_SATT = None
KAPPE = None
HAUT = (214, 146, 110)
SCHUH = (32, 24, 22)
HAAR_HELL = 0.90
KOPF_SCHMAL = 1.0
SCHULTER = 0.0
STOFFPROBE = False         # der Körper unter dem Anzug ist entfernt

# Gesichtspunkte: (Punkt auf der Frontansicht des Modells, Punkt im Porträt, Gewicht)
PAARE = {
 "auge_aussen_r": ((344, 452), (333, 429), 1), "auge_innen_r": ((436, 455), (398, 431), 1), "pupille_r": ((393, 449), (365, 430), 1),
 "auge_innen_l": ((604, 455), (522, 431), 1), "auge_aussen_l": ((696, 452), (590, 429), 1), "pupille_l": ((647, 449), (555, 430), 1),
 "braue_aussen_r": ((326, 408), (286, 395), .7), "braue_hoch_r": ((382, 390), (348, 380), .7), "braue_innen_r": ((470, 410), (410, 392), .7),
 "braue_innen_l": ((570, 410), (499, 392), .7), "braue_hoch_l": ((658, 390), (565, 380), .7), "braue_aussen_l": ((714, 408), (638, 397), .7),
 "nasenwurzel": ((520, 440), (457, 428), .6), "nasenspitze": ((520, 598), (457, 527), 1), "nasengrund": ((520, 640), (458, 558), 1),
 "fluegel_r": ((461, 619), (420, 543), .8), "fluegel_l": ((579, 619), (495, 543), .8),
 "mund_r": ((424, 735), (390, 624), 1), "mund_l": ((616, 735), (530, 624), 1), "lippe_oben": ((520, 708), (460, 610), 1),
 "lippe_mitte": ((520, 729), (460, 624), .8), "lippe_unten": ((520, 765), (460, 645), 1), "kinn": ((520, 884), (460, 730), 1),
 "wange_r": ((285, 630), (246, 527), .25), "kiefer_r": ((310, 795), (293, 657), .25), "kiefer_l": ((730, 792), (628, 657), .5)}
OHR = {"ohr_oben": ((.083, 323, 412), (665, 432)), "ohr_unten": ((.079, 311, 621), (652, 543)), "ohr_hinten": ((.084, 384, 493), (682, 482))}
