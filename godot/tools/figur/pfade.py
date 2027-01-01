"""Pfade für alle Schritte. Arbeitsordner (Zwischenstände, Bilder): Umgebungsvariable FIGUR_ARBEIT."""
import os

ASSETS = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets")) + "/"
ARBEIT = os.path.abspath(os.environ["FIGUR_ARBEIT"]) + "/"
VORLAGE, BILD, LAUF = ARBEIT + "vorlage/", ARBEIT + "bild/", ARBEIT + "lauf/"
for ordner in (VORLAGE, BILD, LAUF):
    os.makedirs(ordner, exist_ok=True)
# Vorlagen der Figur, von vorlagen.py auf ein Maß gebracht
PORTRAITBILD, ANSICHTBILD = VORLAGE + "vorlage_portrait.png", VORLAGE + "vorlage_stehen_%d.png"

# Bildausschnitt der Laufvorschau (m), hoch genug für die größte Figur
AUSSCHNITT_MITTE, AUSSCHNITT_HOEHE = 0.92, 1.96
