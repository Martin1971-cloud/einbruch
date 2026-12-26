class_name EditorVorschau
extends RefCounted
## Was der nächste Klick im Grundriss tut: die Farbe der Vorschau am Mauszeiger, ihre Grundfläche und der Satz für
## die Statuszeile. Grün geht, Gelb geht mit Regelhinweis, Rot geht nicht (mit Grund), ohne Farbe gibt es nichts zu tun.

const GRUEN := Color(0.3, 0.9, 0.35)
const GELB := Color(1.0, 0.82, 0.2)
const ROT := Color(0.95, 0.25, 0.25)
const OHNE_FARBE := Color(0, 0, 0, 0)


## Gewählte Kachel (pinsel) auf einem Feld. pruefe(feld, aktion) liefert {sperre, grund, hinweis}.
static func kachel(pinsel: Dictionary, feld: Vector2i, zeichen: String, beute: bool, pruefe: Callable) -> Dictionary:
	var v := _leer(feld)
	if pinsel.kind == "moebel":
		v.groesse = GebaeudeMoebel.groesse_von(pinsel.param, pinsel.quer)
	if pinsel.kind == "zeichen" and zeichen == pinsel.param:
		v.text = Texte.t("editor.status_schon_da") % pinsel.name
		return v
	var grund := EditorPalette.sperrgrund(pinsel, zeichen, beute)
	if grund != "":
		return _rot(v, Texte.t(grund))
	v.bild = EditorBilder.zugeschnitten(pinsel.bild)
	return _nach_pruefung(v, pruefe.call(feld, pinsel), Texte.t("editor.status_setzt") % pinsel.name)


## Ein Werkzeug der oberen Leiste auf einem Feld.
static func werkzeug(befehl: Dictionary, feld: Vector2i, pruefe: Callable) -> Dictionary:
	var v := _leer(feld)
	if befehl.is_empty():
		v.text = Texte.t("editor.status_nichts")
		return v
	var satz := Texte.t("editor.status_klick") % befehl.name
	if befehl.kind == "treppe_entfernen":
		return _nach_pruefung(v, {"sperre": false, "grund": "", "hinweis": ""}, satz)
	return _nach_pruefung(v, pruefe.call(feld, befehl), satz)


## Ein Stück wird mit der Maus gezogen. felder sind die Felder des Möbels am Start (leer: nur der Gegenstand),
## bild zeigt das Stück an seinem neuen Platz.
static func ziehen(aktion: Dictionary, felder: Array, von: Vector2i, bild: Texture2D, pruefe: Callable) -> Dictionary:
	var v := _leer(aktion.ziel)
	if not felder.is_empty():
		var oben: Vector2i = felder[0]
		var unten: Vector2i = felder[0]
		for f: Vector2i in felder:
			oben = oben.min(f)
			unten = unten.max(f)
		v.feld = oben + aktion.ziel - von
		v.groesse = unten - oben + Vector2i.ONE
	v.bild = bild
	return _nach_pruefung(v, pruefe.call(von, aktion), Texte.t("editor.status_loslassen"))


static func _leer(feld: Vector2i) -> Dictionary:
	return {"feld": feld, "groesse": Vector2i.ONE, "farbe": OHNE_FARBE, "bild": null, "text": ""}


static func _rot(v: Dictionary, grund: String) -> Dictionary:
	v.farbe = ROT
	v.text = grund
	return v


static func _nach_pruefung(v: Dictionary, pruefung: Dictionary, satz: String) -> Dictionary:
	if pruefung.sperre:
		return _rot(v, pruefung.grund)
	v.farbe = GRUEN
	v.text = satz
	if pruefung.hinweis != "":
		v.farbe = GELB
		v.text = Texte.t("editor.hinweis") % [satz, pruefung.hinweis]
	return v
