#!/usr/bin/env python3
"""Erzeugt docs/GEBAEUDE_FORMAT.md aus den Schemata in daten/schema/.

Die Doku ist daher nie veraltet: Schlüssel, Typen, Pflicht und Beschreibung kommen direkt aus den Schemata.

Aufruf:
  python3 tools/schema_doku.py            schreibt die Doku neu
  python3 tools/schema_doku.py --pruefen  Rückgabe 1, wenn die Datei nicht zu den Schemata passt
Braucht das Python-Paket jsonschema nur für schema_pruefen.py; dieses Werkzeug braucht nur die Standardbibliothek.
"""
import json
import os
import sys

WURZEL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOKU = os.path.join(WURZEL, "..", "docs", "GEBAEUDE_FORMAT.md")
SCHEMAS = [
    ("daten/schema/ziel.schema.json", "Ziel: Eintrag in daten/ziele.json"),
    ("daten/schema/gebaeude.schema.json", "Gebäude: gebaeude/<id>.json"),
]


def lade(pfad):
    with open(os.path.join(WURZEL, pfad), encoding="utf-8") as f:
        return json.load(f)


def ref_name(ref, wurzel):
    name = ref.split("/")[-1]
    return wurzel["$defs"][name].get("title", name)


def typ_text(s, wurzel):
    if "$ref" in s:
        return f"Objekt, siehe Abschnitt „{ref_name(s['$ref'], wurzel)}“"
    if "enum" in s:
        return "Text, einer aus: " + ", ".join(f"`{e}`" for e in s["enum"])
    t = s.get("type")
    if t == "array":
        items = s.get("items", {})
        if items.get("type") == "number" and s.get("minItems") == s.get("maxItems") and s.get("minItems"):
            return f"Liste aus {s['minItems']} Zahlen"
        if items.get("type") == "array" and items.get("minItems") == items.get("maxItems") and items.get("items", {}).get("type") == "number":
            return f"Liste von Rechtecken oder Feldern aus {items['minItems']} Zahlen"
        if "$ref" in items:
            return f"Liste von Einträgen, siehe Abschnitt „{ref_name(items['$ref'], wurzel)}“"
        if items.get("type") == "array":
            return "Liste von Listen"
        if items.get("type") == "string":
            return "Liste von Texten"
        return "Liste"
    if t == "object":
        if "properties" in s:
            return "Objekt"
        ap = s.get("additionalProperties")
        if isinstance(ap, dict) and "$ref" in ap:
            return f"Schlüssel → Objekt, siehe Abschnitt „{ref_name(ap['$ref'], wurzel)}“"
        if isinstance(ap, dict) and ap.get("type"):
            return f"Schlüssel → {typ_text(ap, wurzel)}"
        return "Objekt"
    if t == "string":
        return "Text"
    if t == "integer":
        return "ganze Zahl" + bereich(s)
    if t == "number":
        return "Zahl" + bereich(s)
    if t == "boolean":
        return "ja oder nein"
    return "beliebig"


def bereich(s):
    teile = []
    if "minimum" in s:
        teile.append(f"ab {s['minimum']:g}")
    if "maximum" in s:
        teile.append(f"bis {s['maximum']:g}")
    return f" ({', '.join(teile)})" if teile else ""


def tabelle(objekt, wurzel):
    pflicht = set(objekt.get("required", []))
    zeilen = ["| Schlüssel | Typ | Pflicht | Beschreibung |", "| --- | --- | --- | --- |"]
    for name in sorted(objekt.get("properties", {})):
        s = objekt["properties"][name]
        beschreibung = s.get("description", "").replace("|", "\\|")
        zeilen.append(f"| `{name}` | {typ_text(s, wurzel)} | {'ja' if name in pflicht else 'nein'} | {beschreibung} |")
    return "\n".join(zeilen)


def abschnitt(titel_ebene, text, schema_objekt, wurzel):
    teile = [f"{titel_ebene} {text}"]
    if schema_objekt.get("description"):
        teile.append(schema_objekt["description"])
    teile.append(tabelle(schema_objekt, wurzel))
    return "\n\n".join(teile)


def erzeuge():
    teile = [
        "# Gebäudeformat",
        "Diese Datei wird aus `daten/schema/*.schema.json` erzeugt (`tools/schema_doku.py`). Nicht von Hand ändern, sondern das Schema anpassen und die Doku neu erzeugen.",
        "Die Dateien werden mit `tools/schema_pruefen.py` gegen das Schema geprüft.",
    ]
    for pfad, titel in SCHEMAS:
        wurzel = lade(pfad)
        teile.append(f"## {titel}")
        if wurzel.get("description"):
            teile.append(wurzel["description"])
        teile.append(tabelle(wurzel, wurzel))
        for name in sorted(wurzel.get("$defs", {})):
            d = wurzel["$defs"][name]
            if "properties" in d:
                teile.append(abschnitt("###", d.get("title", name), d, wurzel))
    return "\n\n".join(teile) + "\n"


def main():
    text = erzeuge()
    if "--pruefen" in sys.argv:
        ist = open(DOKU, encoding="utf-8").read() if os.path.exists(DOKU) else ""
        if ist != text:
            print("docs/GEBAEUDE_FORMAT.md ist nicht aktuell: python3 tools/schema_doku.py ausführen")
            return 1
        print("docs/GEBAEUDE_FORMAT.md ist aktuell")
        return 0
    with open(DOKU, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"geschrieben: {os.path.normpath(DOKU)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
