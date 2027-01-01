class_name GebaeudeVerschieben
extends RefCounted
## Verschiebt ein Möbel oder einen Beute-Gegenstand. Ein Möbel nimmt mit, was darauf liegt, und behält Drehung und
## Blickrichtung; das gilt für Möbel aus der Liste wie für solche, die nur als Zeichen im Grundriss stehen. Das Ziel muss
## frei sein. Die Regelhinweise kommen vom Editor, der diese Funktion als Aktion ausführt.

## Punkte, die am Möbel selbst hängen und mitwandern.
const PUNKTE_AM_MOEBEL := ["safe"]
## Punkte, auf die kein Möbel gezogen werden darf.
const PUNKTE_AM_BODEN := ["alarmpanel"]


## Ob auf dem Feld etwas liegt, das sich verschieben lässt: ein Möbel oder ein Beute-Gegenstand.
static func ist_verschiebbar(d: Dictionary, feld: Vector2i) -> bool:
	return not flaeche(d, feld).is_empty() or not GebaeudeBeute.eintrag_bei(d, feld).is_empty()


## Alle Felder dessen, was man auf feld anfasst: das Möbel, sonst das Zierstück auf freiem Boden.
static func flaeche(d: Dictionary, feld: Vector2i) -> Array:
	var felder := stueck(d, feld)
	var deko := GebaeudeDeko.eintrag_bei(d, feld)
	if felder.is_empty() and not deko.is_empty() and GebaeudeBeute.eintrag_bei(d, feld).is_empty():
		return GebaeudeDeko.felder(deko)
	return felder


## Alle Felder des Möbels auf feld, leer ohne Möbel. Ein Objekt aus der Liste hat seine Grundfläche. Sonst zählt wie
## im Spiel: eine Vitrine reicht über ihre Zeile, eine Theke über alle verbundenen Felder, alles andere ist ein Feld.
static func stueck(d: Dictionary, feld: Vector2i) -> Array:
	var objekt := GebaeudeMoebel.objekt_bei(d, feld)
	if not objekt.is_empty():
		return GebaeudeMoebel.belegt(objekt)
	var z := _zeichen(d, feld)
	if not (z in GebaeudeMoebel.CODES or z in GebaeudeMoebel.BEDIENSTELLEN):
		return []
	var nachbarn: Array = []
	if z == "C":
		nachbarn = [Vector2i.LEFT, Vector2i.RIGHT]
	elif z == "H":
		nachbarn = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	var felder := [feld]
	var i := 0
	while i < felder.size():
		for n in nachbarn:
			var f: Vector2i = felder[i] + n
			if not f in felder and _zeichen(d, f) == z:
				felder.append(f)
		i += 1
	return felder


## Verschiebt in der Kopie d um den Weg von "von" nach "nach". nur_beute lässt das Möbel stehen und zieht nur den
## Gegenstand. Liefert "" bei Erfolg, sonst einen Textschlüssel. Bei einem Fehler ist d zu verwerfen.
static func verschiebe(d: Dictionary, von: Vector2i, nach: Vector2i, nur_beute := false) -> String:
	var felder := stueck(d, von)
	if not felder.is_empty() and not nur_beute:
		return _moebel(d, felder, nach - von)
	var beute := GebaeudeBeute.eintrag_bei(d, von)
	if beute.is_empty():
		return GebaeudeDeko.verschiebe(d, von, nach)
	var fehler := GebaeudeBeute.entferne(d, von)
	if fehler != "":
		return fehler
	return GebaeudeBeute.setze(d, nach, _zeichen(d, nach), beute.id, int(beute.value), bool(beute.get("leer", false)))


static func _moebel(d: Dictionary, felder: Array, weg: Vector2i) -> String:
	var fehler := _ziel_frei(d, felder, weg)
	if fehler != "":
		return fehler
	_verschiebe_anhang(d, felder, weg)
	var zeichen := []
	for f in felder:
		zeichen.append(_zeichen(d, f))
		GebaeudeMoebel._setze_zeichen(d, f, GebaeudeMoebel.FREI)
	for i in felder.size():
		GebaeudeMoebel._setze_zeichen(d, felder[i] + weg, zeichen[i])
	return ""


static func _ziel_frei(d: Dictionary, felder: Array, weg: Vector2i) -> String:
	for f in felder:
		var ziel: Vector2i = f + weg
		if ziel in felder:
			continue
		if _zeichen(d, ziel) != GebaeudeMoebel.FREI:
			return "moebel.nicht_frei"
		if not GebaeudeBeute.eintrag_bei(d, ziel).is_empty():
			return "moebel.beute_dort"
		if d.get("deko", []).any(func(e): return not GebaeudeDeko.ist_flach(e) and _liegt_auf(e.rect, ziel)):
			return "moebel.nicht_frei"
		for id in PUNKTE_AM_BODEN:
			if d.get("points", {}).has(id) and Sim._v2i(d.points[id]) == ziel:
				return "moebel.nicht_frei"
	return ""


## Alles, was auf den Feldern liegt oder an ihnen hängt, wandert mit: Beute, Punkte, Deko und lange Vitrinen.
static func _verschiebe_anhang(d: Dictionary, felder: Array, weg: Vector2i) -> void:
	var objekt := GebaeudeMoebel.objekt_bei(d, felder[0])
	if not objekt.is_empty():
		var anker := GebaeudeMoebel.anker(objekt) + weg
		objekt["pos"] = [anker.x, anker.y]
	for l in d.get("loot", []):
		if Sim._v2i(l.pos) in felder:
			var p := Sim._v2i(l.pos) + weg
			l["pos"] = [p.x, p.y]
	for id in PUNKTE_AM_MOEBEL:
		if d.get("points", {}).has(id) and Sim._v2i(d.points[id]) in felder:
			var p := Sim._v2i(d.points[id]) + weg
			d.points[id] = [p.x, p.y]
	var rechtecke: Array = d.get("deko", []).filter(func(e): return not GebaeudeDeko.ist_flach(e)).map(func(e): return e.rect)
	for r in rechtecke + d.get("vitrinen_lang", []):
		if felder.any(func(f): return _liegt_auf(r, f)):
			for i in 4:
				r[i] = float(r[i]) + (weg.x if i % 2 == 0 else weg.y) * Sim.SUB


## Ob das Rechteck in Malkoordinaten (x0, y0, x1, y1) das Feld berührt.
static func _liegt_auf(rect: Array, feld: Vector2i) -> bool:
	var f := Rect2(Vector2(feld) * Sim.SUB, Vector2.ONE * Sim.SUB)
	return Rect2(float(rect[0]), float(rect[1]), float(rect[2]) - float(rect[0]), float(rect[3]) - float(rect[1])).intersects(f)


static func _zeichen(d: Dictionary, feld: Vector2i) -> String:
	if feld.y < 0 or feld.y >= d.map.size():
		return ""
	return String(d.map[feld.y]).substr(feld.x, 1) if feld.x >= 0 else ""
