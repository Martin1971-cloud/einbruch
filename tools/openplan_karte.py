#!/usr/bin/env python3
"""Konverter zwischen der Kurio-Karte (godot/scripts/data.gd, Feld = 1 m) und OpenPlan3D-Projekten.

Aufruf:
  python3 tools/openplan_karte.py export  [data.gd] [ausgabe.json]   Karte -> OpenPlan3D-Projekt
  python3 tools/openplan_karte.py import  eingabe.json [ziel-data.gd]  Projekt -> Karte (als Text)
  python3 tools/openplan_karte.py katalog                              Erlaubte Möbel zum Planen
  python3 tools/openplan_karte.py selbsttest [data.gd]                 Hin-und-zurück prüfen

Zeichen je Feld (wie in data.gd):
  o Außen, . Boden, W Wand, D Tür, F Fenster,
  R Regal, C Vitrine/Ständer, P Schreibtisch, G Kommode, K Kasse, H Theke, Z Zeitungsständer, T Treppe,
  E Sessel, U Stuhl, L Tisch, M Rundtisch, N Pflanze (blockieren Laufwege und Sicht im Spiel)
  V kleiner Sessel, X hoher Stuhl, Y großer Tisch, A Schrank (Bilder in godot/assets/objekte/einrichtung/modellbilder)

Beim Import läuft das Werkzeug durch, auch wenn etwas nicht übernommen werden kann (unbekanntes Möbel,
Raum, Säule, Anmerkung, Messung, schräge Wand, Treppe ohne gerade Form). Die Liste steht in
<eingabe>.verluste.txt, eine Warnung auf stderr.

Bekannte Verluste beim Hin-und-zurück (in OpenPlan3D nicht abbildbar oder mehrdeutig):
  o/. Außen/Innen: Außen wird aus den Wänden bestimmt. Felder ohne Wandabschluss gelten als außen.
Treppen (T) werden als gerade Treppen in Richtung Ebene exportiert. Eine zusammenhängende Reihe T ist eine Treppe.
"""
import json
import re
import sys
from pathlib import Path

FELD = 100          # cm je Feld
WAND_DICKE = 100    # cm, wie im Spiel: Wände sind ein Feld dick
WAND_HOEHE = 260    # cm, Annahme
OG_HOEHE = 260      # cm, Höhe des Obergeschosses über dem Boden
GROESSE = 20        # Kartenbreite und -höhe in Feldern
ETAGE_GRENZE = 12   # Zeilen 0-11 Erdgeschoss, 12-19 Obergeschoss

# Feldzeichen -> (OpenPlan3D-Katalog, Tiefe cm, Höhe cm, Kennung in der ID).
# OpenPlan3D hat manche Einträge doppelt belegt (Kasse und Tisch: "table", Poly-Haven-Sessel und Sessel: "chair").
# Dann unterscheidet die Kennung in der ID: beim Export "<etage>_<kennung>_<n>". Ohne Kennung gilt der Eintrag ohne Kennung.
MOEBEL_AUS = {
    "R": ("bookshelf", 30, 190, ""),
    "C": ("storage", 50, 120, ""),
    "P": ("desk", 70, 75, ""),
    "G": ("dresser", 50, 80, ""),
    "K": ("table", 60, 85, "kasse"),
    "H": ("counter", 60, 85, ""),
    "Z": ("side_table", 50, 55, ""),
    "E": ("chair", 80, 90, ""),
    "U": ("dining_chair", 45, 90, ""),
    "L": ("dining_table", 80, 75, ""),
    "M": ("coffee_table", 60, 45, ""),  # OpenPlan3D hat keinen runden Tisch; der Grundriss zeigt trotzdem einen Rundtisch
    "N": ("floor_plant", 50, 120, ""),
    "V": ("chair", 80, 90, "ph"),  # kleiner Sessel
    "X": ("dining_chair", 45, 90, "ph"),  # hoher Stuhl
    "Y": ("coffee_table", 60, 45, "ph"),  # großer Tisch
    "A": ("wardrobe", 60, 200, "ph"),  # Schrank
}


def zeichen_fuer(m: dict) -> str | None:
    """Feldzeichen eines OpenPlan3D-Möbels, None wenn es nicht erlaubt ist."""
    kandidaten = [code for code, eintrag in MOEBEL_AUS.items() if eintrag[0] == m["catalogId"]]
    for code in kandidaten:
        kennung = MOEBEL_AUS[code][3]
        if kennung and f"_{kennung}_" in m["id"]:
            return code
    for code in kandidaten:
        if not MOEBEL_AUS[code][3]:
            return code
    return None


# Jedes Feldzeichen mit Möbel braucht ein Bild im Spiel (relativ zu godot/assets). Ohne Bild kein neues Zeichen.
SPRITE_FUER_CODE = {
    "R": "objekte/einrichtung/modellbilder/regal_sued.png",
    "C": "objekte/einrichtung/vitrine_modellbild.png",
    "P": "objekte/einrichtung/modellbilder/schreibtisch_sued.png",
    "G": "objekte/einrichtung/modellbilder/kommode_sued.png",
    "K": "objekte/einrichtung/modellbilder/kasse_sued.png",
    "H": "objekte/einrichtung/modellbilder/theke_sued.png",
    "Z": "objekte/einrichtung/modellbilder/zeitung_sued.png",
    "E": "objekte/einrichtung/modellbilder/sessel_sued.png",
    "U": "objekte/einrichtung/modellbilder/stuhl_sued.png",
    "L": "objekte/einrichtung/modellbilder/tisch_lang_sued.png",
    "M": "objekte/einrichtung/modellbilder/rundtisch_sued.png",
    "N": "objekte/einrichtung/modellbilder/pflanze_sued.png",
    "V": "objekte/einrichtung/modellbilder/sessel_klein_sued.png",
    "X": "objekte/einrichtung/modellbilder/stuhl_hoch_sued.png",
    "Y": "objekte/einrichtung/modellbilder/tisch_breit_sued.png",
    "A": "objekte/einrichtung/modellbilder/schrank_sued.png",
}
# OpenPlan3D-Listen, die der Konverter nicht in die Karte übernimmt
NICHT_UEBERNOMMEN = ("rooms", "columns", "textAnnotations", "annotations", "measurements")
BEKANNTE_VERLUSTE: set[tuple[str, str]] = set()
TREPPE_STUFEN = 14  # Stufen je Treppe, Standardwert von OpenPlan3D
ABSCHLUSS_PRAEFIX = "abschluss_"


def lies_karte(data_gd: Path) -> list[str]:
    """Liest die Kurio-Karte aus data.gd. Gibt 20 Zeilen zurück."""
    zeilen = data_gd.read_text(encoding="utf-8").splitlines()
    start = next(i for i, z in enumerate(zeilen) if '"kuriositaet": {' in z)
    map_i = next(i for i in range(start, len(zeilen)) if '"map": [' in zeilen[i])
    rows = []
    for z in zeilen[map_i + 1:]:
        if z.strip().startswith("]"):
            break
        m = re.search(r'"([^"]*)"', z)
        if m:
            rows.append(m.group(1))
    return rows


def korrigiere_zeilen(rows: list[str]) -> tuple[list[str], list[str]]:
    """Zeilen mit einem Zeichen zuviel (Quelle: OG, Zeile 15) auf 20 kürzen. Gibt Hinweise zurück."""
    hinweise = []
    out = []
    for y, r in enumerate(rows):
        if len(r) == 21 and "ZZ" in r:
            i = r.index("ZZ") + 2
            r = r[:i] + r[i + 1:]
            hinweise.append(f"Zeile {y} hatte 21 Zeichen, ein Punkt nach 'ZZ' wurde entfernt (Datenfehler in data.gd).")
        out.append(r)
    if len(out) != GROESSE or any(len(r) != GROESSE for r in out):
        raise ValueError(f"Karte muss {GROESSE}x{GROESSE} sein, gefunden: {[len(r) for r in out]}")
    return out, hinweise


def karte_zu_openplan(rows: list[str]) -> dict:
    """Erzeugt ein OpenPlan3D-Projekt (Web-JSON, cm) aus der Karte."""
    def etage(fid, name, level, elev, y0, y1):
        walls, doors, windows, furniture = [], [], [], []
        n = [0]

        def neu(p):
            n[0] += 1
            return f"{fid}_{p}_{n[0]}"

        def laufe(kind):
            if kind == "h":
                for y in range(y0, y1):
                    x = 0
                    while x < GROESSE:
                        if rows[y][x] in "WDF":
                            x1 = x
                            while x1 + 1 < GROESSE and rows[y][x1 + 1] in "WDF":
                                x1 += 1
                            yield (y, x, x1); x = x1 + 1
                        else:
                            x += 1
            else:
                for x in range(GROESSE):
                    y = y0
                    while y < y1:
                        if rows[y][x] in "WDF":
                            y1r = y
                            while y1r + 1 < y1 and rows[y1r + 1][x] in "WDF":
                                y1r += 1
                            yield (x, y, y1r); y = y1r + 1
                        else:
                            y += 1

        for kind in ("h", "v"):
            for a, b, c in laufe(kind):
                if kind == "h":
                    y, xa, xb = a, b, c
                    s = {"x": xa * FELD, "y": y * FELD + FELD / 2}
                    e = {"x": (xb + 1) * FELD, "y": s["y"]}
                    span = (xb + 1 - xa) * FELD
                    cells = [(x, y) for x in range(xa, xb + 1)]
                    pos = lambda x, y=y: (x * FELD + FELD / 2 - s["x"]) / span
                    kennz = lambda x, y=y: rows[y][x]
                else:
                    x, ya, yb = a, b, c
                    s = {"x": x * FELD + FELD / 2, "y": ya * FELD}
                    e = {"x": s["x"], "y": (yb + 1) * FELD}
                    span = (yb + 1 - ya) * FELD
                    cells = [(x, y) for y in range(ya, yb + 1)]
                    pos = lambda y, x=x: (y * FELD + FELD / 2 - s["y"]) / span
                    kennz = lambda y, x=x: rows[y][x]
                if all(rows[cy][cx] in "DF" for cx, cy in cells):
                    continue  # reine Öffnungen ohne Wand
                wid = neu("wand")
                walls.append({"id": wid, "start": s, "end": e, "thickness": WAND_DICKE,
                              "height": WAND_HOEHE, "startHeight": WAND_HOEHE, "endHeight": WAND_HOEHE})
                for idx, (cx, cy) in enumerate(cells):
                    ch = rows[cy][cx]
                    p = round(pos(cx if kind == "h" else cy), 4)
                    if ch == "D":
                        doors.append({"id": neu("tuer"), "wallId": wid, "position": p, "width": 100,
                                      "height": 210, "type": "single", "swingDirection": "left"})
                    elif ch == "F":
                        windows.append({"id": neu("fenster"), "wallId": wid, "position": p, "width": 100,
                                        "height": 120, "sillHeight": 90, "type": "fixed"})

        # Innen-Abschluss: Ein Innenfeld neben dem Rand ohne Wand ist im Spiel Innenboden.
        # OpenPlan3D sähe dort einen Durchgang nach draußen, daher wird die Lücke geschlossen.
        # Diese Wände bekommen das Präfix "abschluss_" und werden beim Zurücklesen nicht als Wand gewertet.
        for y in range(y0, y1):
            for x, aussen in ((2, 1), (GROESSE - 3, GROESSE - 2)):
                if rows[y][x] == "." and rows[y][aussen] == "o":
                    sx = x * FELD + FELD / 2
                    walls.append({"id": f"{ABSCHLUSS_PRAEFIX}{fid}_{x}_{y}", "start": {"x": sx, "y": y * FELD},
                                  "end": {"x": sx, "y": (y + 1) * FELD}, "thickness": WAND_DICKE,
                                  "height": WAND_HOEHE, "startHeight": WAND_HOEHE, "endHeight": WAND_HOEHE})

        # Treppen: zusammenhängende vertikale Reihen aus T werden je eine gerade Treppe
        stairs = []
        for x in range(GROESSE):
            y = y0
            while y < y1:
                if rows[y][x] == "T":
                    y1r = y
                    while y1r + 1 < y1 and rows[y1r + 1][x] == "T":
                        y1r += 1
                    laenge = y1r - y + 1
                    stairs.append({"id": neu("treppe"), "position": {"x": x * FELD + FELD / 2, "y": y * FELD + laenge * FELD / 2},
                                   "rotation": 0, "width": FELD, "depth": laenge * FELD, "riserCount": TREPPE_STUFEN,
                                   "direction": "up" if fid == "eg" else "down", "stairType": "straight"})
                    y = y1r + 1
                else:
                    y += 1

        # Möbel: zusammenhängende gleiche Zeichen als ein Objekt, horizontal
        gesehen = set()
        for y in range(y0, y1):
            for x in range(GROESSE):
                ch = rows[y][x]
                if ch not in MOEBEL_AUS or (x, y) in gesehen:
                    continue
                x1 = x
                while x1 + 1 < GROESSE and rows[y][x1 + 1] == ch and (x1 + 1, y) not in gesehen:
                    x1 += 1
                for xx in range(x, x1 + 1):
                    gesehen.add((xx, y))
                nfelder = x1 - x + 1
                cat, tiefe, hoehe, kennung = MOEBEL_AUS[ch]
                furniture.append({"id": neu(kennung or "moebel"), "catalogId": cat,
                                  "position": {"x": x * FELD + nfelder * FELD / 2, "y": y * FELD + FELD / 2},
                                  "rotation": 0, "width": nfelder * FELD - 10, "depth": tiefe, "height": hoehe})
        return {"id": fid, "name": name, "level": level, "elevation": elev, "walls": walls,
                "doors": doors, "windows": windows, "furniture": furniture, "rooms": [], "stairs": stairs,
                "columns": [], "textAnnotations": [], "annotations": [], "measurements": []}

    return {"id": "kurio_alte_gasse_7", "name": "Kuriositätenladen Alte Gasse 7",
            "description": "Aus godot/scripts/data.gd (kuriositaet.map) mit tools/openplan_karte.py.",
            "floors": [etage("eg", "Erdgeschoss", 0, 0, 0, ETAGE_GRENZE),
                       etage("og", "Obergeschoss", 1, OG_HOEHE, ETAGE_GRENZE, GROESSE)],
            "activeFloorId": "eg"}


def finde_verluste(projekt: dict) -> list[str]:
    """Alles, was der Import nicht in die Karte übernehmen kann. Leere Liste heißt: nichts geht verloren."""
    verluste = []
    for f in projekt["floors"]:
        fid = f["id"]
        for m in f["furniture"]:
            if zeichen_fuer(m) is None:
                verluste.append(f"{fid}: Möbel '{m.get('id', '?')}' mit Katalog '{m['catalogId']}' ist nicht erlaubt")
        for w in f["walls"]:
            if w["id"].startswith(ABSCHLUSS_PRAEFIX):
                continue
            s, e = w["start"], w["end"]
            if abs(s["x"] - e["x"]) > 1e-6 and abs(s["y"] - e["y"]) > 1e-6:
                verluste.append(f"{fid}: Wand '{w['id']}' ist nicht achsparallel")
        for t in f.get("stairs", []):
            if t.get("stairType") != "straight":
                verluste.append(f"{fid}: Treppe '{t['id']}' hat die Form '{t.get('stairType')}', übernommen wird nur gerade")
        for liste in NICHT_UEBERNOMMEN:
            if f.get(liste):
                verluste.append(f"{fid}: {len(f[liste])} Eintrag/Einträge in '{liste}' werden nicht übernommen")
    return verluste


def openplan_zu_karte(projekt: dict) -> list[str]:
    """Liest Wände, Öffnungen und Möbel aus einem OpenPlan3D-Projekt zurück in die Karte."""
    rows = [["."] * GROESSE for _ in range(GROESSE)]
    sperre: set[tuple[int, int]] = set()
    etagen = {f["id"]: f for f in projekt["floors"]}
    for fid, y0, y1 in (("eg", 0, ETAGE_GRENZE), ("og", ETAGE_GRENZE, GROESSE)):
        f = etagen.get(fid)
        if f is None:
            raise ValueError(f"Etage '{fid}' fehlt im Projekt.")
        wand = {w["id"]: w for w in f["walls"]}
        # Wandfelder setzen: jedes Feld unter einer Wand ist W.
        # Innen-Abschlüsse sperren nur den Außenbereich, sie sind keine Wand im Grundriss.
        for w in f["walls"]:
            s, e = w["start"], w["end"]
            if w["id"].startswith(ABSCHLUSS_PRAEFIX):
                spalte = int(s["x"] // FELD)
                for zeile in range(int(min(s["y"], e["y"]) // FELD), int(max(s["y"], e["y"]) // FELD)):
                    sperre.add((spalte, zeile))
                continue
            if abs(s["y"] - e["y"]) < 1e-6:  # horizontal
                row = int(s["y"] // FELD)
                for x in range(int(min(s["x"], e["x"]) // FELD), int(max(s["x"], e["x"]) // FELD)):
                    if y0 <= row < y1:
                        rows[row][x] = "W"
            elif abs(s["x"] - e["x"]) < 1e-6:  # vertikal
                col = int(s["x"] // FELD)
                for y in range(int(min(s["y"], e["y"]) // FELD), int(max(s["y"], e["y"]) // FELD)):
                    if y0 <= y < y1:
                        rows[y][col] = "W"
        for kind, zeichen in (("doors", "D"), ("windows", "F")):
            for o in f[kind]:
                w = wand.get(o["wallId"])
                if w is None:
                    raise ValueError(f"Öffnung {o['id']} verweist auf fehlende Wand {o['wallId']}.")
                s, e, t = w["start"], w["end"], o["position"]
                x = s["x"] + (e["x"] - s["x"]) * t
                y = s["y"] + (e["y"] - s["y"]) * t
                cx, cy = int(x // FELD), int(y // FELD)
                if y0 <= cy < y1:
                    rows[cy][cx] = zeichen
        for m in f["furniture"]:
            code = zeichen_fuer(m)
            if code is None:
                continue
            links = m["position"]["x"] - m.get("width", FELD) / 2
            rechts = m["position"]["x"] + m.get("width", FELD) / 2
            cy = int(m["position"]["y"] // FELD)
            for cx in range(GROESSE):
                mitte = cx * FELD + FELD / 2
                if links <= mitte <= rechts and y0 <= cy < y1 and rows[cy][cx] not in "WDF":
                    rows[cy][cx] = code
        for t in f.get("stairs", []):
            n = max(1, round(t["depth"] / FELD))
            cx = int(t["position"]["x"] // FELD)
            y_start = int((t["position"]["y"] - t["depth"] / 2) // FELD)
            for dy in range(n):
                cy = y_start + dy
                if y0 <= cy < y1 and rows[cy][cx] not in "WDF":
                    rows[cy][cx] = "T"
    # Außen: alles, was vom Rand aus ohne Wand erreichbar ist
    von = [[False] * GROESSE for _ in range(GROESSE)]
    randfelder = [(x, y) for x in range(GROESSE) for y in (0, GROESSE - 1)] + \
                 [(x, y) for y in range(GROESSE) for x in (0, GROESSE - 1)]
    stapel = []
    for x, y in randfelder:
        if rows[y][x] not in "WDF" and (x, y) not in sperre and not von[y][x]:
            von[y][x] = True
            stapel.append((x, y))
    while stapel:
        x, y = stapel.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if (0 <= nx < GROESSE and 0 <= ny < GROESSE and not von[ny][nx]
                    and rows[ny][nx] not in "WDF" and (nx, ny) not in sperre):
                von[ny][nx] = True
                stapel.append((nx, ny))
    # Nur Bodenfelder werden Außen. Möbel, Treppen und Öffnungen am Rand bleiben erhalten.
    for y in range(GROESSE):
        for x in range(GROESSE):
            if von[y][x] and rows[y][x] == ".":
                rows[y][x] = "o"
    return ["".join(r) for r in rows]


def vergleiche(alt: list[str], neu: list[str]) -> list[tuple[int, int, str, str]]:
    return [(y, x, alt[y][x], neu[y][x]) for y in range(GROESSE) for x in range(GROESSE) if alt[y][x] != neu[y][x]]


def main(argv: list[str]) -> int:
    if not argv or argv[0] not in ("export", "import", "katalog", "selbsttest"):
        print(__doc__)
        return 2
    befehl = argv[0]
    if befehl == "export":
        data = Path(argv[1]) if len(argv) > 1 else Path("godot/scripts/data.gd")
        ziel = Path(argv[2]) if len(argv) > 2 else Path("kurio.openplan.json")
        rows, hinweise = korrigiere_zeilen(lies_karte(data))
        for h in hinweise:
            print("Hinweis:", h)
        ziel.write_text(json.dumps(karte_zu_openplan(rows), ensure_ascii=False, indent=1), encoding="utf-8")
        print("geschrieben:", ziel)
        return 0
    if befehl == "katalog":
        print("Erlaubt zum Planen (catalogId, Zeichen, Tiefe x Höhe in cm, Bild im Spiel):")
        for code, (cat, tiefe, hoehe, _) in MOEBEL_AUS.items():
            print(f"  {cat:<12} {code}  {tiefe} x {hoehe}  {SPRITE_FUER_CODE[code]}")
        return 0
    if befehl == "import":
        projekt = json.loads(Path(argv[1]).read_text(encoding="utf-8"))
        verluste = finde_verluste(projekt)
        if verluste:
            protokoll = Path(argv[1]).with_suffix(".verluste.txt")
            protokoll.write_text("\n".join(verluste) + "\n", encoding="utf-8")
            print(f"Warnung: {len(verluste)} Element(e) nicht übernommen, Liste in {protokoll}", file=sys.stderr)
        for z in openplan_zu_karte(projekt):
            print(f'\t\t"{z}",')
        return 0
    data = Path(argv[1]) if len(argv) > 1 else Path("godot/scripts/data.gd")
    original, hinweise = korrigiere_zeilen(lies_karte(data))
    for h in hinweise:
        print("Hinweis:", h)
    fehler = []
    if len({(e[0], e[3]) for e in MOEBEL_AUS.values()}) != len(MOEBEL_AUS):
        fehler.append("Zwei Feldzeichen teilen sich einen Katalogeintrag, Zurücklesen wäre mehrdeutig")
    for code in MOEBEL_AUS:
        if code not in SPRITE_FUER_CODE:
            fehler.append(f"Möbelzeichen {code} hat kein Bild in SPRITE_FUER_CODE")
        elif not (data.parent.parent / "assets" / SPRITE_FUER_CODE[code]).is_file():
            fehler.append(f"Bild fehlt für {code}: {SPRITE_FUER_CODE[code]}")
    export = karte_zu_openplan(original)
    fehler += [f"Export verliert: {v}" for v in finde_verluste(export)]
    # Prüft, dass die Verlustliste wirklich greift: ein unbekanntes Möbel, ein Tisch ohne Kasse-Kennung
    # und ein Raum müssen gemeldet werden. Eine Kasse mit Kennung dagegen nicht.
    probe = karte_zu_openplan(original)
    probe["floors"][0]["furniture"].append({"id": "probe_sofa", "catalogId": "sofa", "position": {"x": 0, "y": 0},
                                            "width": FELD, "depth": 50, "height": 50})
    probe["floors"][0]["furniture"].append({"id": "probe_tisch", "catalogId": "table", "position": {"x": 0, "y": 0},
                                            "width": FELD, "depth": 50, "height": 50})
    probe["floors"][0]["rooms"].append({"id": "probe_raum"})
    if len(finde_verluste(probe)) != 3:
        fehler.append("Verlustprüfung meldet unbekanntes Möbel, Tisch ohne Kennung oder Raum nicht")
    if zeichen_fuer({"id": "eg_kasse_1", "catalogId": "table"}) != "K":
        fehler.append("Kasse mit Kennung wird nicht als K erkannt")
    if (zeichen_fuer({"id": "eg_ph_1", "catalogId": "chair"}), zeichen_fuer({"id": "eg_moebel_1", "catalogId": "chair"})) != ("V", "E"):
        fehler.append("Poly-Haven-Sessel und Sessel werden nicht unterschieden")
    # Möbel am Kartenrand dürfen beim Zurücklesen nicht zu Außen werden
    randzeilen = [list(z) for z in original]
    randzeilen[0][1] = "U"
    if openplan_zu_karte(karte_zu_openplan(["".join(z) for z in randzeilen]))[0][1] != "U":
        fehler.append("Möbel am Kartenrand geht beim Zurücklesen verloren")
    if fehler:
        for f in fehler:
            print("FEHLER:", f)
        print("Selbsttest FEHLGESCHLAGEN.")
        return 1
    zurueck = openplan_zu_karte(export)
    unerwartet = []
    for y, x, alt, neu in vergleiche(original, zurueck):
        if (alt, neu) in BEKANNTE_VERLUSTE:
            continue
        unerwartet.append((y, x, alt, neu))
    bekannt = [v for v in vergleiche(original, zurueck) if (v[2], v[3]) in BEKANNTE_VERLUSTE]
    print(f"Felder gesamt: {GROESSE * GROESSE}, Unterschiede: {len(vergleiche(original, zurueck))}")
    print(f"  davon bekannte Verluste: {len(bekannt)}")
    for y, x, alt, neu in unerwartet:
        print(f"  UNERWARTET Zeile {y} Spalte {x}: {alt!r} -> {neu!r}")
    if unerwartet:
        print("Selbsttest FEHLGESCHLAGEN.")
        return 1
    print("Selbsttest bestanden (keine Abweichungen).")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
