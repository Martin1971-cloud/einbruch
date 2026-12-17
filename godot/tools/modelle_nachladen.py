#!/usr/bin/env python3
"""Lädt die ausgewählten 3D-Modelle (CC0) nach und wandelt sie in GLB um.

Die GLB-Dateien gehören nicht ins Repository (zu groß). Im Repository liegen nur der Katalog
(assets/KATALOG.md), die Vorschaubilder (assets/moebel/vorschau/) und die Lizenznachweise.

Voraussetzung: Blender ab Version 5.3 (die Quelldateien sind für 5.2 und neuer gebaut).
Aufruf (aus dem Ordner godot/):
    BLENDER=/pfad/zu/blender python3 tools/modelle_nachladen.py            # alle
    BLENDER=/pfad/zu/blender python3 tools/modelle_nachladen.py bench_vice_01 Camera_01
Ziel: assets/moebel/<ordner>/<id>.glb. Vorhandene Dateien werden übersprungen.
"""
import os
import subprocess
import sys
import urllib.request

HIER = os.path.dirname(os.path.abspath(__file__))
ZIEL = os.path.join(HIER, "..", "assets", "moebel")
CACHE = os.path.join(ZIEL, "_cache")
UMWANDLUNG = os.path.join(HIER, "blend_zu_glb.py")
CDN = "https://cdn.extensions.blender.org/asset-libraries/"
AGENT = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64)"}

# (Ordner, Dateiname ohne .blend, Anzeigename, Katalog-Gruppe)
POLY_HAVEN_LITE = [
    ("Werkzeuge", "bench_vice_01", "Bench Vice 01", "Werkzeuge"),
    ("Werkzeuge", "bolt_cutters_01", "Bolt Cutters 01", "Werkzeuge"),
    ("Werkzeuge", "crowbar_01", "Crowbar 01", "Werkzeuge"),
    ("Werkzeuge", "Drill_01", "Drill 01", "Werkzeuge"),
    ("Werkzeuge", "flathead_screwdriver", "Flathead Screwdriver", "Werkzeuge"),
    ("Werkzeuge", "hand_plane_no4", "Hand Plane No4", "Werkzeuge"),
    ("Werkzeuge", "handsaw_wood", "Handsaw Wood", "Werkzeuge"),
    ("Werkzeuge", "ladder_sectioned_01", "Ladder Sectioned 01", "Werkzeuge"),
    ("Werkzeuge", "measuring_tape_01", "Measuring Tape 01", "Werkzeuge"),
    ("Werkzeuge", "pipe_wrench", "Pipe Wrench", "Werkzeuge"),
    ("Werkzeuge", "ratchet_wrench", "Ratchet Wrench", "Werkzeuge"),
    ("Werkzeuge", "sledgehammer_01", "Sledgehammer 01", "Werkzeuge"),
    ("Werkzeuge", "tire_pump", "Tire Pump", "Werkzeuge"),
    ("Werkzeuge", "vintage_hand_drill", "Vintage Hand Drill", "Werkzeuge"),
    ("Werkzeuge", "wooden_hammer_01", "Wooden Hammer 01", "Werkzeuge"),
    ("Werkzeuge", "metal_tool_chest", "Metal Tool Chest", "Werkzeuge"),
    ("Werkzeuge", "trowel_01", "Trowel 01", "Werkzeuge"),
    ("Werkzeuge", "rusted_spade_01", "Rusted Spade 01", "Werkzeuge"),
    ("Werkzeuge", "watering_can_metal_01", "Watering Can Metal 01", "Werkzeuge"),
    ("Werkzeuge", "wooden_ladder", "Wooden Ladder", "Werkzeuge"),
    ("Werkzeuge", "small_oil_can_01", "Small Oil Can 01", "Werkzeuge"),
    ("Werkzeuge", "garden_gloves_01", "Garden Gloves 01", "Werkzeuge"),
    ("Dekoration", "chess_set", "Chess Set", "Dekogegenstände"),
    ("Dekoration", "concrete_cat_statue", "Concrete Cat Statue", "Dekogegenstände"),
    ("Dekoration", "garden_gnome", "Garden Gnome", "Dekogegenstände"),
    ("Dekoration", "potted_plant_02", "Potted Plant 02", "Dekogegenstände"),
    ("Dekoration", "planter_pot_clay", "Planter Pot Clay", "Dekogegenstände"),
    ("Dekoration", "wicker_basket_01", "Wicker Basket 01", "Dekogegenstände"),
    ("Dekoration", "treasure_chest", "Treasure Chest", "Dekogegenstände"),
    ("Dekoration", "wine_bottles_01", "Wine Bottles 01", "Dekogegenstände"),
    ("Dekoration", "rubber_duck_toy", "Rubber Duck Toy", "Dekogegenstände"),
    ("Dekoration", "marble_bust_01", "Marble Bust 01", "Dekogegenstände"),
    ("Dekoration", "pocket_watch", "Pocket Watch", "Dekogegenstände"),
    ("Dekoration", "round_spectacles", "Round Spectacles", "Dekogegenstände"),
    ("Dekoration", "planter_box_01", "Planter Box 01", "Dekogegenstände"),
    ("Dekoration", "planter_box_02", "Planter Box 02", "Dekogegenstände"),
    ("Dekoration", "planter_box_03", "Planter Box 03", "Dekogegenstände"),
    ("Dekoration", "sungka_board", "Sungka Board", "Dekogegenstände"),
    ("Dekoration", "dartboard", "Dartboard", "Dekogegenstände"),
    ("Dekoration", "stone_fire_pit", "Stone Fire Pit", "Dekogegenstände"),
    ("Dekoration", "Barrel_02", "Barrel 02", "Dekogegenstände"),
    ("Beleuchtung", "desk_lamp_arm_01", "Desk Lamp Arm 01", "Beleuchtung"),
    ("Beleuchtung", "lightbulb_01", "Lightbulb 01", "Beleuchtung"),
    ("Beleuchtung", "lightbulb_led", "Lightbulb Led", "Beleuchtung"),
    ("Beleuchtung", "pull_chain_light_socket", "Pull Chain Light Socket", "Beleuchtung"),
    ("Beleuchtung", "street_lamp_01", "Street Lamp 01", "Beleuchtung"),
    ("Beleuchtung", "street_lamp_02", "Street Lamp 02", "Beleuchtung"),
    ("Beleuchtung", "security_light", "Security Light", "Beleuchtung"),
    ("Geschaeftseinrichtung", "metal_office_desk", "Metal Office Desk", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "steel_frame_shelves_01", "Steel Frame Shelves 01", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "steel_frame_shelves_02", "Steel Frame Shelves 02", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "cardboard_box_01", "Cardboard Box 01", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "long_life_food", "Long Life Food", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "multi_cleaner_bottle", "Multi Cleaner Bottle", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "multi_cleaner_5_litre", "Multi Cleaner 5 Litre", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "all_purpose_cleaner", "All Purpose Cleaner", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "bleach_bottle", "Bleach Bottle", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "cleaner_tin_01", "Cleaner Tin 01", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "plastic_bottle_gallon", "Plastic Bottle Gallon", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "rollershutter_window_01", "Rollershutter Window 01", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "rollershutter_door", "Rollershutter Door", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "security_camera_01", "Security Camera 01", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "utility_box_01", "Utility Box 01", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "power_box_01", "Power Box 01", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "fire_hydrant", "Fire Hydrant", "Geschäftseinrichtung"),
    ("Geschaeftseinrichtung", "old_tyre", "Old Tyre", "Geschäftseinrichtung"),
    ("Wohnen", "mid_century_lounge_chair", "Mid Century Lounge Chair", "Wohneinrichtung"),
    ("Wohnen", "wooden_bookshelf_worn", "Wooden Bookshelf Worn", "Wohneinrichtung"),
    ("Wohnen", "WoodenTable_03", "Wooden Table 03", "Wohneinrichtung"),
    ("Wohnen", "wooden_stool_01", "Wooden Stool 01", "Wohneinrichtung"),
    ("Wohnen", "plastic_monobloc_chair_01", "Plastic Monobloc Chair 01", "Wohneinrichtung"),
    ("Wohnen", "Television_01", "Television 01", "Wohneinrichtung"),
    ("Wohnen", "boombox", "Boombox", "Wohneinrichtung"),
    ("Wohnen", "barrel_stove", "Barrel Stove", "Wohneinrichtung"),
    ("Wohnen", "classic_laptop", "Classic Laptop", "Wohneinrichtung"),
    ("Wohnen", "Camera_01", "Camera 01", "Wohneinrichtung"),
]

# (Ordner, Dateiname ohne .blend, Anzeigename, Katalog-Gruppe) — Quelle: rileyb3d (Blender-Extension, CC0)
RILEYB3D = [
    ("rileyb3d", "wood-cabinet-5322542", "Holzschrank", "Möbel"),
    ("rileyb3d", "sideboard-5052802", "Sideboard", "Möbel"),
    ("rileyb3d", "wooden-dining-table-1050054", "Esstisch aus Holz", "Möbel"),
    ("rileyb3d", "leather-chair-3150240", "Ledersessel", "Möbel"),
    ("rileyb3d", "wall-mounted-shelf-2674769", "Wandregal", "Möbel"),
    ("rileyb3d", "tapered-table-lamp-2883149", "Tischlampe", "Beleuchtung"),
    ("rileyb3d", "checkout-counter-4216498", "Ladentheke", "Geschäftseinrichtung"),
    ("rileyb3d", "cash-register-6120145", "Kasse", "Geschäftseinrichtung"),
]


def quelle(eintrag: tuple) -> str:
    ordner, datei = eintrag[0], eintrag[1]
    if ordner == "rileyb3d":
        return CDN + "rileyb3d/assets/" + datei + ".blend"
    return CDN + "poly-haven/" + datei + ".blend"


def ziel_ordner(eintrag: tuple) -> str:
    # RileyB3D liegt flach unter assets/moebel/rileyb3d/, Poly Haven Lite nach Gruppen unter polyhaven_lite/
    if eintrag[0] == "rileyb3d":
        return os.path.join(ZIEL, "rileyb3d")
    return os.path.join(ZIEL, "polyhaven_lite", eintrag[0])


def holen(eintrag: tuple, blender: str) -> None:
    datei = eintrag[1]
    glb = os.path.join(ziel_ordner(eintrag), datei + ".glb")
    if os.path.exists(glb):
        print("vorhanden:", datei)
        return
    os.makedirs(os.path.dirname(glb), exist_ok=True)
    os.makedirs(CACHE, exist_ok=True)
    blend = os.path.join(CACHE, datei + ".blend")
    anfrage = urllib.request.Request(quelle(eintrag), headers=AGENT)
    with urllib.request.urlopen(anfrage, timeout=600) as antwort, open(blend, "wb") as datei_out:
        datei_out.write(antwort.read())
    subprocess.run([blender, "-b", "--factory-startup", "--python", UMWANDLUNG, "--", blend, glb, "1024"],
                   check=True, stdout=subprocess.DEVNULL)
    os.remove(blend)
    print("fertig:", datei)


def main() -> None:
    blender = os.environ.get("BLENDER")
    if not blender:
        sys.exit("BLENDER zeigt nicht auf eine Blender-5.3-Installation.")
    gewaehlt = set(sys.argv[1:])
    for eintrag in POLY_HAVEN_LITE + RILEYB3D:
        if not gewaehlt or eintrag[1] in gewaehlt:
            holen(eintrag, blender)


if __name__ == "__main__":
    main()
