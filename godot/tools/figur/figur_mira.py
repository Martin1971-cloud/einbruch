"""Alles, was nur für Mira gilt: Bauschritte, Umrisse, Gesichtspunkte, Maße. Die Kleidung nimmt ihre Farben aus den Ansichten."""
NAME = "mira"
SPIELNAMEN = ("crew_mira",)   # unter diesen Namen liegen die Spielbilder
QUELLE_ANSICHTEN = "crew/figur3d/mira_stehen_%d.png"
QUELLE_PORTRAIT, PORTRAIT_AUSSCHNITT = "crew/portraits/mira.png", None
SCHRITTE = ("grund", "anzug", "mantel", "haut", "kopfform", "gesicht", "brille", "frisur", "aufnahme", "stand", "projektion", "pruefung")

# Grundkörper (MPFB), derselbe wie bei Greta: so gelten deren Messpunkte auf der Frontansicht
KOERPERBAU = dict(gender=0.0, age=0.5, height=0.55, weight=0.34, muscle=0.42, cupsize=0.42, proportions=0.8)
HAUTTEXTUR = "young_caucasian_female"
SCHUHMODELL = "shoes01"
ANZUGMODELL = "male_elegantsuit01"
HEMD, KRAWATTE = (92, 26, 34), (92, 26, 34)
ZM = 1.54                  # Höhe der Gesichtsmitte (m), darauf beziehen sich die Punkte der Frontansicht
KAMERA_DREHUNG = 26        # Startwert für die Blickrichtung des Porträts (Grad)
HAUT_ZEILEN = (160, 556)   # nur dazwischen liefert das Porträt Haut
BRAUEN_AUGEN = (slice(245, 345), slice(260, 530))  # bleibt im Hautbild erhalten
KOPF_BREITE, KOPF_HOCH = 72, 62  # Kopfausschnitt der Ansichten (Bildpunkte)
HAAR_UEBER = 0.016         # Haar über dem Scheitel (m)
GESICHT_FREI = (0.022, 0.032, 0.044)  # darunter liegt vorn kein Haar
FARBABGLEICH = True       # nur bei einfarbigem Haar die Farbstufen des Porträts übernehmen
HAAR_KOERNUNG = (700, 700, 220)  # leicht in der Höhe gestreckt
HAAR_UNTERGRUND, HAAR_GLAETTEN = 1.0, 5
HAAR_KURZ = True           # am Hinterkopf liegt eine Haarschicht auf dem Kopf
SCHULTER_ABFALL = 0.035    # so weit fallen die Schultern des Anzugs zur Seite ab (m)
ARM_WINKEL, BEIN_WINKEL = 8.0, 6.5   # Stehen wie in der Vorlage (Grad)
ARM_ABSTAND = 0.035        # beim Gehen und Stehen: Arme weiter vom Körper (Mantel)

# Umriss von Haar und Kopfschmuck im Porträt (grob, GrabCut bestimmt die Kante)
PORTRAIT = [(250,150),(290,90),(350,40),(420,18),(500,30),(560,70),(620,120),(660,200),(670,280),(655,340),(700,370),(720,430),(710,500),(660,530),(600,520),(590,470),(600,400),(640,360),(650,310),(620,300),(590,330),(580,290),(555,250),(540,200),(500,150),(470,130),(420,135),(350,135),(310,150),(290,200),(280,260),(270,290),(250,270),(238,220)]

# Umriss von Haar und Kopfschmuck in den vier Ansichten (Bildpunkte des Kopfausschnitts)
ANSICHT = {
 1: [(36,1),(43,2),(49,6),(55,11),(58,19),(59,28),(58,34),(61,40),(60,48),(54,54),(49,54),(52,47),(53,41),(54,34),(53,26),(49,18),(43,13),(36,13),(28,17),(23,22),(21,29),(21,34),(19,40),(21,47),(26,53),(22,54),(15,49),(12,40),(17,34),(14,27),(16,18),(20,9),(28,3)],
 2: [(30,2),(40,1),(51,3),(61,6),(63,12),(60,16),(57,14),(51,20),(47,26),(44,30),(40,32),(37,34),(34,29),(30,30),(30,36),(30,43),(28,47),(25,50),(21,54),(15,55),(8,50),(6,44),(6,37),(13,30),(15,30),(15,21),(17,12),(23,5)],
 3: [(35,1),(45,3),(53,9),(57,20),(58,29),(56,34),(53,40),(52,47),(48,54),(42,56),(30,56),(24,53),(20,47),(17,40),(16,29),(17,19),(21,9),(28,3)],
 4: [(34,1),(45,3),(55,8),(58,16),(60,26),(58,30),(62,32),(67,38),(67,47),(62,53),(55,55),(49,51),(43,47),(41,41),(43,37),(46,34),(43,29),(37,31),(34,34),(32,30),(30,22),(21,15),(15,15),(11,17),(9,12),(13,6),(22,3)]}
AUSSCHNITT_X = {1: 22, 2: -1, 3: 21, 4: 4}  # linke Kante des Kopfausschnitts
GESICHTSMITTE = {1: 37.0, 2: 37.5, 3: 36.0, 4: 38.0}  # Kopfachse in jeder Ansicht
STRICK_UMRISS, STRICK_PROBE = None, None
HAUT_UMRISS = None
ABZEICHEN = ()
BRILLE = {"glaeser": (((305, 329), (53, 50)), ((457, 317), (56, 51))),
          "linien": (((360, 297), (400, 296)), ((520, 285), (600, 285)), ((235, 302), (256, 296)))}

# Mantelschoß laut Vorlage: (Bildzeile, halbe Breite von vorn, Vorderkante und Rückenkante von der Seite)
MANTEL = ((170, 36, 70, 9), (190, 39, 71, 6), (230, 45, 73, 4), (279, 50, 76, 1))

HAAR_SATT = None
SAUM, KRAGEN = 0.038, 0.845   # Höhen als Anteil der Körpergröße
# Hosenbein laut Vorlage: (Höhe, Breite von vorn, Tiefe von der Seite), alles als Anteil der Körpergröße
BEIN = ((0.06, 0.069, 0.085), (0.15, 0.071, 0.090), (0.25, 0.074, 0.097), (0.35, 0.080, 0.108), (0.44, 0.092, 0.125))
SAKKO_TIEFE = 1.10         # der Mantel der Vorlage ist über der Brust tiefer
KAPPE = None
HAUT = (196, 134, 104)
SCHUH = (24, 20, 20)
HAAR_HELL = 0.90
KOPF_SCHMAL = 0.90         # der Kopf des Grundkörpers ist oben breiter als in der Vorlage
SCHULTER = 0.015           # so weit rücken die Schultern nach innen (m)
STOFFPROBE = False         # der Körper unter dem Anzug ist entfernt

# Gesichtspunkte: (Punkt auf der Frontansicht des Modells, Punkt im Porträt, Gewicht)
PAARE = {
 "auge_aussen_r": ((370, 482), (296, 310), 1), "auge_innen_r": ((458, 488), (352, 318), 1), "pupille_r": ((413, 481), (326, 311), 1),
 "auge_innen_l": ((580, 488), (427, 312), 1), "auge_aussen_l": ((670, 480), (507, 300), 1), "pupille_l": ((625, 481), (467, 302), 1),
 "braue_aussen_r": ((316, 458), (275, 267), .7), "braue_hoch_r": ((372, 422), (292, 254), .7), "braue_innen_r": ((478, 440), (347, 282), .7),
 "braue_innen_l": ((562, 440), (406, 270), .7), "braue_hoch_l": ((668, 420), (475, 240), .7), "braue_aussen_l": ((722, 456), (525, 267), .7),
 "nasenwurzel": ((520, 478), (380, 307), .6), "nasenspitze": ((520, 600), (376, 385), 1), "nasengrund": ((520, 634), (382, 405), 1),
 "fluegel_r": ((468, 624), (349, 392), .8), "fluegel_l": ((572, 624), (420, 395), .8),
 "mund_r": ((438, 731), (347, 462), 1), "mund_l": ((603, 731), (452, 457), 1), "lippe_oben": ((520, 698), (386, 444), 1),
 "lippe_mitte": ((520, 724), (392, 456), .8), "lippe_unten": ((520, 767), (385, 479), 1), "kinn": ((520, 884), (395, 555), 1),
 "wange_r": ((288, 630), (287, 410), .25), "kiefer_r": ((322, 778), (320, 500), .25), "kiefer_l": ((728, 748), (575, 480), .5)}
OHR = {"ohr_oben": ((.070, 355, 463), (630, 307)), "ohr_unten": ((.063, 315, 660), (595, 410)), "ohr_hinten": ((.075, 408, 520), (652, 325))}
