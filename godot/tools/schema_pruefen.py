#!/usr/bin/env python3
"""Prüft die Gebäudedaten gegen ihre Schemata in daten/schema/ und alle Verweise auf die Bibliothek daten/.

- daten/ziele.json: jeder Eintrag gegen ziel.schema.json; der Schlüssel ist die ID, und zu jedem Ziel gibt es gebaeude/<id>.json.
- gebaeude/*.json: jede Datei gegen gebaeude.schema.json; zu jeder Datei gibt es ein Ziel.
- Verweise: Beute-IDs stehen in daten/gegenstaende.json, Möbeltypen in daten/moebel.json, Kacheln in daten/oberflaechen.json,
  Textschlüssel in scripts/texte.gd (Deutsch und Englisch), Bilddateien existieren. Jeder Verweis muss auf etwas Vorhandenes zeigen.
- ID-Regeln: IDs sind klein geschrieben, ASCII, mit Unterstrich (^[a-z][a-z0-9_]*$). Grundrisscodes (ein Buchstabe, z. B. "A") sind
  keine IDs und sind davon ausgenommen. Ein späteres Paket-Manifest muss diese Regeln einhalten und seine Dateien in daten/ oder
  in seinem eigenen Ordner nennen, damit die Verweisprüfung es sieht.

Aufruf: python3 tools/schema_pruefen.py   (im Ordner godot/). Rückgabe 0 = in Ordnung, 1 = Fehler.
Braucht das Python-Paket jsonschema.
"""
import glob
import json
import os
import sys

import re

from jsonschema import Draft202012Validator

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def lade(pfad):
    with open(os.path.join(WURZEL, pfad), encoding="utf-8") as f:
        return json.load(f)


def fehler_von(validator, daten, bezeichnung):
    meldungen = []
    for fehler in sorted(validator.iter_errors(daten), key=lambda e: list(e.path)):
        pfad = "/".join(str(p) for p in fehler.path) or "(Wurzel)"
        meldungen.append(f"{bezeichnung}: {pfad}: {fehler.message}")
    return meldungen


ID_MUSTER = re.compile(r"^[a-z][a-z0-9_]*$")
TEXT_ART = {"boden": "boden", "wand": "wand", "wand_vorn": "wand", "aussen": "aussen"}


def textschluessel_je_sprache():
    """Schlüssel aus scripts/texte.gd, getrennt nach Sprache. Die Tabelle steht in TABELLE: erst "de", dann "en"."""
    quelle = open(os.path.join(WURZEL, "scripts", "texte.gd"), encoding="utf-8").read()
    start = quelle.index("const TABELLE := {")
    en = quelle.index('"en": {', start)
    de_teil = quelle[start:en]
    en_teil = quelle[en:]
    finde = lambda teil: set(re.findall(r'^\s*"([A-Za-z0-9_.]+)":', teil, re.M))
    return {"de": finde(de_teil), "en": finde(en_teil)}


def referenzen_pruefen(ziele, gebaeude_daten):
    """Prüft alle Verweise. ziele: Dict der Ziele; gebaeude_daten: Dict ID -> Gebäudedatei."""
    fehler = []
    moebel = lade("daten/moebel.json")
    gegenstaende = lade("daten/gegenstaende.json")
    oberflaechen = lade("daten/oberflaechen.json")
    texte = textschluessel_je_sprache()
    # Möbeltypen: Bildtypen aus "typen" und 3D-Modelle aus "modelle" (Schlüssel wie "regal_glb") teilen sich einen Namensraum
    moebeltypen = set(moebel["typen"]) | set(moebel["modelle"])

    def datei_vorhanden(pfad, wo):
        if not isinstance(pfad, str) or not pfad.startswith("res://"):
            return
        if not os.path.exists(os.path.join(WURZEL, pfad[len("res://"):])):
            fehler.append(f"{wo}: Datei fehlt: {pfad}")

    def textschluessel(schluessel, wo):
        for sprache in ("de", "en"):
            if schluessel not in texte[sprache]:
                fehler.append(f"{wo}: Textschlüssel \"{schluessel}\" fehlt auf {sprache} in scripts/texte.gd")

    # Bibliothek: Möbel, Bilder, Oberflächen
    for code, eintrag in moebel["codes"].items():
        if eintrag["typ"] not in moebeltypen:
            fehler.append(f"daten/moebel.json: Code {code} hat unbekannten Typ {eintrag['typ']}")
    for typ, richtungen in moebel["typen"].items():
        for richtung, pfad in richtungen.items():
            datei_vorhanden(pfad, f"daten/moebel.json typen.{typ}.{richtung}")
    for name, modell in moebel["modelle"].items():
        datei_vorhanden(modell.get("pfad"), f"daten/moebel.json modelle.{name}")
    for code in lade("daten/regeln.json")["moebel_neu_codes"]:
        if code not in moebel["codes"]:
            fehler.append(f"daten/regeln.json: moebel_neu_codes nennt unbekannten Code {code}")
    for name, pfad in lade("daten/bilder.json")["bilder"].items():
        if isinstance(pfad, str):
            datei_vorhanden(pfad, f"daten/bilder.json bilder.{name}")
    for kachel, eintrag in oberflaechen.items():
        datei_vorhanden("res://assets/tiles/%s.png" % eintrag["datei"], f"daten/oberflaechen.json {kachel}")

    # Ziele: Textschlüssel und Verweise auf Türen
    for zid, z in ziele.items():
        for feld in ("name", "info", "desc", "dialog"):
            textschluessel(z[feld], f"ziele.json[{zid}].{feld}")
        for wert, grund in z["bedarf"].items():
            textschluessel(grund["grund"], f"ziele.json[{zid}].bedarf.{wert}")
        for name, schluessel in z["facts"]:
            textschluessel(schluessel, f"ziele.json[{zid}].facts")
        for wache in z["guards"]:
            textschluessel(wache["name"], f"ziele.json[{zid}].guards.{wache['id']}")

    # Gebäude gegen Bibliothek und Ziel
    for gid, d in gebaeude_daten.items():
        wo = f"gebaeude/{gid}.json"
        tuer_ids = [t["id"] for t in d["doors"]]
        if len(tuer_ids) != len(set(tuer_ids)):
            fehler.append(f"{wo}: Tür-IDs sind nicht eindeutig")
        loot_ids = [l["id"] for l in d["loot"]]
        if len(loot_ids) != len(set(loot_ids)):
            fehler.append(f"{wo}: Beute-IDs sind nicht eindeutig")
        for lid in loot_ids:
            if lid not in gegenstaende:
                fehler.append(f"{wo}: Beute {lid} fehlt in daten/gegenstaende.json")
        for eintrag in d["deko"]:
            if eintrag.get("typ") and eintrag["typ"] not in moebeltypen:
                fehler.append(f"{wo}: Deko-Typ {eintrag['typ']} fehlt in daten/moebel.json")
        for code, typ in d.get("typ_fuer_code", {}).items():
            if typ not in moebeltypen:
                fehler.append(f"{wo}: typ_fuer_code {code} nennt unbekannten Typ {typ}")
        for lid, typ in d.get("bild_unter", {}).items():
            if typ not in moebeltypen:
                fehler.append(f"{wo}: bild_unter {lid} nennt unbekannten Typ {typ}")
        for art, kachel in d["oberflaeche"].items():
            if kachel not in oberflaechen:
                fehler.append(f"{wo}: Oberfläche {art} nennt unbekannte Kachel {kachel}")
                continue
            erwartet = TEXT_ART.get(art, "boden" if art == "vorplatz" else None)
            if art == "vorplatz" and not kachel.startswith("vorplatz_"):
                fehler.append(f"{wo}: Vorplatz nennt {kachel}, der Name muss mit vorplatz_ beginnen")
            if erwartet and oberflaechen[kachel]["art"] != erwartet:
                fehler.append(f"{wo}: Oberfläche {art} nennt {kachel}, Art ist {oberflaechen[kachel]['art']}")
        for g in d.get("gesichert", []):
            if g not in tuer_ids and g not in loot_ids:
                fehler.append(f"{wo}: gesichert nennt {g}, das weder Tür noch Beute ist")
        for name in ("hauptweg",):
            for t in ziele.get(gid, {}).get(name, []):
                if t not in tuer_ids:
                    fehler.append(f"ziele.json[{gid}].hauptweg nennt {t}, das keine Tür im Grundriss ist")
        karte_tuer = ziele.get(gid, {}).get("karte_tuer")
        if karte_tuer and karte_tuer not in tuer_ids:
            fehler.append(f"ziele.json[{gid}].karte_tuer nennt {karte_tuer}, das keine Tür im Grundriss ist")
        panel = ziele.get(gid, {}).get("panel")
        if panel and panel["id"] not in d["points"]:
            fehler.append(f"{wo}: Alarmpanel {panel['id']} fehlt in points")
        for raum in d["rooms"]:
            textschluessel(raum["name"], f"{wo} rooms")
        for sensor in d["sensors"]:
            textschluessel(sensor["name"], f"{wo} sensors")
        for lid_teil in [t for l in d["loot"] for t in l.get("parts", [])]:
            textschluessel(lid_teil[0], f"{wo} loot parts")
    return fehler


def main():
    ziel_schema = Draft202012Validator(lade("daten/schema/ziel.schema.json"))
    gebaeude_schema = Draft202012Validator(lade("daten/schema/gebaeude.schema.json"))
    fehler = []

    ziele = lade("daten/ziele.json")
    for zid, eintrag in ziele.items():
        fehler += fehler_von(ziel_schema, eintrag, f"ziele.json[{zid}]")
        if eintrag.get("id") != zid:
            fehler.append(f"ziele.json[{zid}]: id ist \"{eintrag.get('id')}\", muss \"{zid}\" sein")
        if not os.path.exists(os.path.join(WURZEL, "gebaeude", f"{zid}.json")):
            fehler.append(f"ziele.json[{zid}]: gebaeude/{zid}.json fehlt")

    for pfad in sorted(glob.glob(os.path.join(WURZEL, "gebaeude", "*.json"))):
        zid = os.path.splitext(os.path.basename(pfad))[0]
        fehler += fehler_von(gebaeude_schema, lade(os.path.relpath(pfad, WURZEL)), f"gebaeude/{zid}.json")
        if zid not in ziele:
            fehler.append(f"gebaeude/{zid}.json: kein Ziel in ziele.json")

    fehler += referenzen_pruefen(ziele, {gid: lade(f"gebaeude/{gid}.json") for gid in ziele if os.path.exists(os.path.join(WURZEL, "gebaeude", f"{gid}.json"))})

    for zeile in fehler:
        print(zeile)
    print(f"Schemaprüfung: {len(ziele)} Ziele, {len(fehler)} Fehler")
    return 1 if fehler else 0


if __name__ == "__main__":
    sys.exit(main())
