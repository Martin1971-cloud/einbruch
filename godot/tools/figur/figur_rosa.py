"""Alles, was nur für Rosa gilt: Bauschritte, Umrisse, Gesichtspunkte, Maße. Die Kleidung nimmt ihre Farben aus den Ansichten."""
NAME = "rosa"
SPIELNAMEN = ("crew_rosa",)   # unter diesen Namen liegen die Spielbilder
QUELLE_ANSICHTEN = "crew/figur3d/rosa_stehen_%d.png"
QUELLE_PORTRAIT, PORTRAIT_AUSSCHNITT = "crew/portraits/rosa.png", None
SCHRITTE = ("grund", "anzug", "mantel", "haut", "kopfform", "gesicht", "frisur", "aufnahme", "stand", "projektion", "pruefung")

# Grundkörper (MPFB), derselbe wie bei Greta: so gelten deren Messpunkte auf der Frontansicht
KOERPERBAU = dict(gender=0.0, age=0.5, height=0.55, weight=0.34, muscle=0.42, cupsize=0.42, proportions=0.8)
HAUTTEXTUR = "young_caucasian_female"
SCHUHMODELL = "shoes01"
ANZUGMODELL = "male_elegantsuit01"
HEMD, KRAWATTE = (160, 46, 36), (150, 42, 34)
ZM = 1.54                  # Höhe der Gesichtsmitte (m), darauf beziehen sich die Punkte der Frontansicht
KAMERA_DREHUNG = 26        # Startwert für die Blickrichtung des Porträts (Grad)
HAUT_ZEILEN = (150, 545)   # nur dazwischen liefert das Porträt Haut
BRAUEN_AUGEN = (slice(245, 345), slice(260, 530))  # bleibt im Hautbild erhalten
KOPF_BREITE, KOPF_HOCH = 80, 74  # Kopfausschnitt der Ansichten (Bildpunkte)
HAAR_UEBER = 0.03         # Haar und Baskenmütze über dem Scheitel (m)
GESICHT_FREI = (0.022, 0.032, 0.044)  # darunter liegt vorn kein Haar
FARBABGLEICH = False       # nur bei einfarbigem Haar die Farbstufen des Porträts übernehmen
HAAR_KOERNUNG = (700, 700, 220)  # leicht in der Höhe gestreckt
HAAR_UNTERGRUND, HAAR_GLAETTEN = 1.0, 5
HAAR_KURZ = True           # am Hinterkopf liegt eine Haarschicht auf dem Kopf
SCHULTER_ABFALL = 0.035    # so weit fallen die Schultern des Anzugs zur Seite ab (m)
ARM_WINKEL, BEIN_WINKEL = 8.0, 6.5   # Stehen wie in der Vorlage (Grad)
ARM_ABSTAND = 0.035        # beim Gehen und Stehen: Arme weiter vom Körper (Mantel)

# Umriss von Haar und Kopfschmuck im Porträt (grob, GrabCut bestimmt die Kante)
PORTRAIT = [(330,30),(400,12),(470,25),(540,75),(610,110),(660,180),(680,250),(740,290),(745,350),(720,390),(775,430),(780,480),(745,510),(730,560),(680,595),(620,570),(590,520),(590,420),(625,380),(640,320),(600,315),(585,360),(560,300),(550,240),(500,160),(460,130),(390,135),(320,150),(290,200),(280,250),(270,290),(270,350),(280,410),(300,480),(340,540),(350,565),(310,590),(250,580),(215,540),(175,500),(180,450),(200,420),(155,390),(160,350),(195,310),(165,250),(170,180),(225,140),(240,90),(280,50)]

# Umriss von Haar und Kopfschmuck in den vier Ansichten (Bildpunkte des Kopfausschnitts)
ANSICHT = {
 1: [(41,1),(51,3),(60,9),(61,16),(65,20),(67,29),(72,35),(72,41),(74,50),(76,56),(72,63),(67,68),(59,68),(55,60),(58,48),(60,37),(58,26),(53,17),(44,13),(36,17),(29,22),(25,29),(24,37),(23,45),(26,53),(27,60),(30,67),(23,69),(14,66),(8,58),(8,51),(11,47),(10,38),(13,34),(9,27),(11,22),(17,15),(26,5),(34,2)],
 2: [(44,2),(55,3),(59,10),(66,11),(68,16),(66,22),(61,22),(55,28),(49,32),(47,39),(45,48),(48,53),(44,58),(42,64),(37,69),(28,72),(19,70),(12,66),(9,58),(10,50),(16,47),(18,40),(14,36),(11,29),(15,20),(21,12),(30,6)],
 3: [(40,2),(52,4),(61,10),(67,18),(68,27),(65,31),(69,38),(68,47),(74,53),(73,60),(68,66),(61,69),(50,70),(41,69),(30,70),(20,67),(10,60),(10,50),(14,45),(13,36),(19,29),(20,22),(18,15),(22,8),(30,3)],
 4: [(23,2),(34,2),(45,5),(56,9),(68,20),(69,30),(66,37),(64,41),(70,48),(74,53),(73,60),(72,65),(65,70),(59,70),(51,67),(45,64),(41,59),(38,53),(40,47),(38,41),(37,36),(42,34),(36,29),(28,22),(21,17),(13,15),(12,11),(19,9)]}
AUSSCHNITT_X = {1: 17, 2: -4, 3: 16, 4: 6}  # linke Kante des Kopfausschnitts
GESICHTSMITTE = {1: 41.5, 2: 41.0, 3: 40.0, 4: 40.0}  # Kopfachse in jeder Ansicht
STRICK_UMRISS, STRICK_PROBE = None, None
HAUT_UMRISS = None
ABZEICHEN = ()
BRILLE = None

# Mantelschoß laut Vorlage: (Bildzeile, halbe Breite von vorn, Vorderkante und Rückenkante von der Seite)
MANTEL = ((170, 35, 72, 16), (200, 40, 75, 11), (240, 45, 79, 7), (300, 51, 82, 2))

SAUM, KRAGEN = 0.038, 0.845   # Höhen als Anteil der Körpergröße
# Hosenbein laut Vorlage: (Höhe, Breite von vorn, Tiefe von der Seite), alles als Anteil der Körpergröße
BEIN = ((0.06, 0.072, 0.092), (0.15, 0.075, 0.098), (0.25, 0.080, 0.108), (0.35, 0.086, 0.118), (0.44, 0.095, 0.130))
SAKKO_TIEFE = 1.10         # der Mantel der Vorlage ist über der Brust tiefer
HAAR_SATT = None
KAPPE = (27, -0.42, -0.5)  # Unterkante der Mütze: Zeile an der Kopfachse, Gefälle je Bildpunkt seitlich und nach vorn
HAUT = (196, 134, 104)
SCHUH = (112, 54, 30)
HAAR_HELL = 0.90
KOPF_SCHMAL = 0.90         # der Kopf des Grundkörpers ist oben breiter als in der Vorlage
SCHULTER = 0.015           # so weit rücken die Schultern nach innen (m)
STOFFPROBE = False         # der Körper unter dem Anzug ist entfernt

# Gesichtspunkte: (Punkt auf der Frontansicht des Modells, Punkt im Porträt, Gewicht)
PAARE = {
 "auge_aussen_r": ((370, 482), (290, 316), 1), "auge_innen_r": ((458, 488), (350, 319), 1), "pupille_r": ((413, 481), (323, 312), 1),
 "auge_innen_l": ((580, 488), (417, 307), 1), "auge_aussen_l": ((670, 480), (495, 295), 1), "pupille_l": ((625, 481), (454, 300), 1),
 "braue_aussen_r": ((316, 458), (272, 275), .7), "braue_hoch_r": ((372, 422), (290, 262), .7), "braue_innen_r": ((478, 440), (341, 286), .7),
 "braue_innen_l": ((562, 440), (399, 272), .7), "braue_hoch_l": ((668, 420), (460, 241), .7), "braue_aussen_l": ((722, 456), (510, 265), .7),
 "nasenwurzel": ((520, 478), (372, 307), .6), "nasenspitze": ((520, 600), (369, 372), 1), "nasengrund": ((520, 634), (376, 392), 1),
 "fluegel_r": ((468, 624), (345, 385), .8), "fluegel_l": ((572, 624), (412, 385), .8),
 "mund_r": ((438, 731), (342, 457), 1), "mund_l": ((603, 731), (447, 450), 1), "lippe_oben": ((520, 698), (385, 435), 1),
 "lippe_mitte": ((520, 724), (389, 455), .8), "lippe_unten": ((520, 767), (382, 477), 1), "kinn": ((520, 884), (385, 545), 1),
 "wange_r": ((288, 630), (282, 390), .25), "kiefer_r": ((322, 778), (317, 490), .25), "kiefer_l": ((728, 748), (567, 470), .5)}
OHR = {"ohr_oben": ((.070, 355, 463), (617, 307)), "ohr_unten": ((.063, 315, 660), (587, 415)), "ohr_hinten": ((.075, 408, 520), (637, 335))}
