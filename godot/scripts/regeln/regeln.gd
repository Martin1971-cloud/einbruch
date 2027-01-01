class_name Regeln
extends RefCounted
## Das Regelwerk für Gebäude nach docs/RAUMREGELN.md (Abschnitte 4a und 7a). Editor, Tests und Spiel prüfen
## damit dieselben Regeln. Ein Befund ist ein Dictionary {id, art, text, feld, teil}:
## art ist HART (sperrt das Speichern) oder WARNUNG, feld ist das betroffene Feld oder OHNE_FELD,
## teil ist eine Kennung wie eine Beute- oder Punkt-ID. Die Karte ist das Raster aus Zeichen (map), "o" ist draußen.

const HART := "hart"
const WARNUNG := "warnung"
const OHNE_FELD := Vector2i(-1, -1)
const NACHBARN := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## Feste Punkte müssen auf dem Feldtyp liegen, den sie brauchen: Türen auf einer Tür, Treppen auf einer Treppe.
const PUNKT_FELDTYP := {"eingangstuer": "D", "lagertuer": "D", "treppe_eg": "T", "treppe_og": "T"}
## Bargeld liegt auf einer Theke (H), an der Kasse (K) oder im Tresor (S).
const BARGELD_FELDER := ["H", "K", "S"]
## Bedienstellen: Tür, Vitrine, Kasse, Tresor. Vor ihnen muss ein Feld frei sein.
const BEDIENSTELLEN := ["D", "C", "K", "S"]
## Felder, die man betreten kann, ohne ein Objekt zu verschieben.
const FREI := [".", "o", "T"]
const REGALE := ["R", "G"]
## Lautstärke, ab der ein Gebäude ohne eigenen Wert auskommt (wie in sim.gd).
const STANDARD_LAUTSTAERKE := 30.0
## Werte, die die Simulation zum Aufbau braucht. Sie beeinflussen die Erreichbarkeit nicht.
const STANDARD_BEUTE := {"name": "", "value": 0, "kat": "deko", "weight": 0.0}


## Alle Befunde für ein Gebäude. Leer heißt: alle Regeln eingehalten.
static func pruefe(zid: String, daten: Dictionary) -> Array:
	return lokal(zid, daten) + laufwege(zid, daten)


## Die Befunde ohne Laufwegsuche. Schnell genug für die Vorschau beim Setzen eines Objekts.
static func lokal(zid: String, daten: Dictionary) -> Array:
	var karte: Array = daten.map
	var befunde := []
	befunde.append_array(ecken(karte, "D", "A01", "regel.a01"))
	befunde.append_array(ecken(karte, "F", "A02", "regel.a02"))
	befunde.append_array(aussenzugang(karte, daten))
	befunde.append_array(treppen(karte, daten))
	befunde.append_array(tueren_passen(karte, daten))
	befunde.append_array(punkte(karte, daten))
	befunde.append_array(beute_abstand(karte, daten))
	befunde.append_array(alarm_einstieg(karte, daten))
	befunde.append_array(bedienstellen_frei(karte))
	befunde.append_array(regale_an_wand(karte))
	befunde.append_array(wandstuecke(karte, daten))
	befunde.append_array(tueren_werkzeug(daten.get("doors", []), _lautstaerke(zid)))
	if not polizei_gesetzt(zid):
		befunde.append(_befund("B03", WARNUNG, "regel.b03", OHNE_FELD))
	return befunde


## Die Befunde aus "nachher", die es vorher nicht gab. Zeigt, was eine Änderung neu verletzt.
static func neu_gegen(vorher: Array, nachher: Array) -> Array:
	var bekannt := {}
	for b in vorher:
		bekannt[_schluessel(b)] = true
	return nachher.filter(func(b): return not bekannt.has(_schluessel(b)))


static func _schluessel(befund: Dictionary) -> String:
	return "%s@%d,%d:%s" % [befund.id, befund.feld.x, befund.feld.y, befund.teil]


## Nur die Befunde, die das Speichern sperren.
static func harte(befunde: Array) -> Array:
	return befunde.filter(func(b): return b.art == HART)


## Ein Befund als Satz für den Spieler: Regel-ID, Text und, wenn bekannt, das Feld.
static func beschreibe(befund: Dictionary) -> String:
	var satz := "%s: %s" % [befund.id, Texte.t(befund.text)]
	if befund.teil != "":
		satz += " (%s)" % befund.teil
	if befund.feld != OHNE_FELD:
		satz += " [Feld %d, %d]" % [befund.feld.x, befund.feld.y]
	return satz


static func _befund(id: String, art: String, text: String, feld: Vector2i, teil := "") -> Dictionary:
	return {"id": id, "art": art, "text": text, "feld": feld, "teil": teil}


static func _lautstaerke(zid: String) -> float:
	return float(GameData.TARGETS.get(zid, {}).get("max_volume", STANDARD_LAUTSTAERKE))


static func _zeichen(karte: Array, feld: Vector2i) -> String:
	if feld.y < 0 or feld.y >= karte.size():
		return "o"
	var zeile: String = karte[feld.y]
	if feld.x < 0 or feld.x >= zeile.length():
		return "o"
	return zeile[feld.x]


static func _felder(karte: Array, zeichen: String) -> Array:
	var out := []
	for y in karte.size():
		var zeile: String = karte[y]
		for x in zeile.length():
			if zeile[x] == zeichen:
				out.append(Vector2i(x, y))
	return out


static func _hat_nachbar(karte: Array, feld: Vector2i, zeichen: String) -> bool:
	for d in NACHBARN:
		if _zeichen(karte, feld + d) == zeichen:
			return true
	return false


## Eine Wand, eine Tür oder ein Fenster: alles, was in einer Wandlinie steht.
static func _wandteil(karte: Array, feld: Vector2i) -> bool:
	return _zeichen(karte, feld) in ["W", "D", "F"]


## Eine Ecke: Das Feld hat Wand in beiden Richtungen, waagerecht und senkrecht.
static func _ist_ecke(karte: Array, feld: Vector2i) -> bool:
	var waagerecht := _wandteil(karte, feld + Vector2i(1, 0)) or _wandteil(karte, feld + Vector2i(-1, 0))
	var senkrecht := _wandteil(karte, feld + Vector2i(0, 1)) or _wandteil(karte, feld + Vector2i(0, -1))
	return waagerecht and senkrecht


## A01/A02: Tür oder Fenster liegt in einer Ecke oder direkt neben einer Ecke.
static func ecken(karte: Array, zeichen: String, id: String, text: String) -> Array:
	var out := []
	for f in _felder(karte, zeichen):
		var betroffen := _ist_ecke(karte, f)
		for d in NACHBARN:
			if _zeichen(karte, f + d) == "W" and _ist_ecke(karte, f + d):
				betroffen = true
		if betroffen:
			out.append(_befund(id, HART, text, f))
	return out


## A03: Fenster und Eingangstür liegen an der Außenwand, also neben dem Außenbereich.
static func aussenzugang(karte: Array, daten: Dictionary) -> Array:
	var out := []
	var punkte_daten: Dictionary = daten.get("points", {})
	var aussen := aussenbereich(karte, Sim._v2i(punkte_daten.get("aussen_eingang", OHNE_FELD)))
	# Ohne Haupteingang fehlt der Startpunkt. Die Meldung nennt dann den Grund, nicht nur das Fenster.
	var text := "regel.a03" if punkte_daten.has("aussen_eingang") else "regel.a03_kein_eingang"
	for f in _felder(karte, "F"):
		if not _an_aussen(karte, f, aussen):
			out.append(_befund("A03", HART, text, f))
	if punkte_daten.has("eingangstuer"):
		var f := Sim._v2i(punkte_daten.eingangstuer)
		if not _an_aussen(karte, f, aussen):
			out.append(_befund("A03", HART, "regel.a03", f, "eingangstuer"))
	return out


## Alle Felder, die vom Außeneingang aus ohne Wand, Tür oder Fenster erreichbar sind: der Vorplatz und das Freie.
static func aussenbereich(karte: Array, start: Vector2i) -> Dictionary:
	var aussen := {}
	if not _im_raster(karte, start) or _wandteil(karte, start):
		return aussen
	aussen[start] = true
	var offen := [start]
	while not offen.is_empty():
		var f: Vector2i = offen.pop_back()
		for d in NACHBARN:
			var n: Vector2i = f + d
			if aussen.has(n) or not _im_raster(karte, n) or _wandteil(karte, n):
				continue
			aussen[n] = true
			offen.append(n)
	return aussen


static func _an_aussen(karte: Array, feld: Vector2i, aussen: Dictionary) -> bool:
	for d in NACHBARN:
		var n: Vector2i = feld + d
		if not _im_raster(karte, n) or aussen.has(n):
			return true
	return false


static func _im_raster(karte: Array, feld: Vector2i) -> bool:
	if feld.y < 0 or feld.y >= karte.size():
		return false
	return feld.x >= 0 and feld.x < String(karte[feld.y]).length()


## G04: Jede Treppe liegt auf zwei Feldern, die als Treppe gezeichnet sind (EG und OG).
static func treppen(karte: Array, daten: Dictionary) -> Array:
	var out := []
	for e in daten.get("treppen", []):
		var a := Vector2i(int(e[0]), int(e[1]))
		var b := Vector2i(int(e[2]), int(e[3]))
		if _zeichen(karte, a) != "T" or _zeichen(karte, b) != "T":
			out.append(_befund("G04", HART, "regel.g04", a))
	return out


## R01: Jede Tür und jedes Fenster steht im Grundriss und in den Türdaten, und umgekehrt.
static func tueren_passen(karte: Array, daten: Dictionary) -> Array:
	var out := []
	var eintraege := {}
	for d in daten.get("doors", []):
		var f := Sim._v2i(d.pos)
		eintraege[f] = true
		if not (_zeichen(karte, f) in ["D", "F"]):
			out.append(_befund("R01", HART, "regel.r01", f, str(d.get("id", ""))))
	for f in _felder(karte, "D") + _felder(karte, "F"):
		if not eintraege.has(f):
			out.append(_befund("R01", HART, "regel.r01", f))
	return out


## R01 (feste Punkte) und R10 (Bargeld): Punkte und Bargeld liegen auf dem richtigen Feld.
static func punkte(karte: Array, daten: Dictionary) -> Array:
	var out := []
	var punkte_daten: Dictionary = daten.get("points", {})
	for id in PUNKT_FELDTYP:
		if not punkte_daten.has(id):
			continue
		var f := Sim._v2i(punkte_daten[id])
		if _zeichen(karte, f) != PUNKT_FELDTYP[id]:
			out.append(_befund("R01", HART, "punkt.falsches_feld", f, id))
	for l in daten.get("loot", []):
		if str(l.get("kat", "")) != "bargeld":
			continue
		var f := Sim._v2i(l.pos)
		if not (_zeichen(karte, f) in BARGELD_FELDER):
			out.append(_befund("R10", HART, "punkt.bargeld_nicht_am_tresen", f, str(l.id)))
	return out


## R02: Vom Eingang aus erreicht man die Treppe EG und jede Beute und jedes Dekoobjekt.
## Grundlage ist das Ziel, wie das Spiel es baut (GameData.TARGETS), überlagert mit den Daten des Editors.
static func laufwege(zid: String, daten: Dictionary) -> Array:
	# Ohne Außeneingang gibt es keinen Weg zu prüfen; so bleibt ein neues Gebäude ein Entwurf.
	if not daten.get("points", {}).has("aussen_eingang"):
		return []
	var t: Dictionary = GameData.TARGETS[zid].duplicate(true) if GameData.TARGETS.has(zid) else {}
	var kopie: Dictionary = JSON.parse_string(JSON.stringify(daten))
	for k in kopie:
		if k != "deko":
			t[k] = kopie[k]
	t.fine.paint = GebaeudeDatei.paint_aus_karte(t.map, daten.get("deko", []))
	t["name"] = t.get("name", "")
	t["guards"] = t.get("guards", [])
	_fuelle_auf(t.loot, STANDARD_BEUTE)
	_fuelle_auf(t.doors, {"name": "", "res": 0.0, "cplx": 0.0})
	_fuelle_auf(t.get("sensors", []), {"name": "", "threshold": 0.0, "verzoegerung": 0.0})
	var sim := Sim.create(t, [], {}, GameData.car_now("limo", 85.0))
	var sicher := {}
	for d in t.doors:
		if bool(d.get("sicher", false)):
			sicher[Sim._v2i(d.pos)] = true
	for k in sim.doors.keys():
		if not sicher.has(k):
			sim.open_cells[k] = true
	var eingang := Sim._v2i(t.points.aussen_eingang)
	var probleme := []
	if t.points.has("treppe_eg") and not _erreichbar(sim, eingang, Sim._v2i(t.points.treppe_eg)):
		probleme.append(_befund("R02", HART, "laufweg.punkt", OHNE_FELD, "treppe_eg"))
	for l in t.loot:
		if not l.get("leer", false):
			continue
		var f := Sim._v2i(l.pos)
		if not _gegenstand_erreichbar(sim, eingang, f):
			probleme.append(_befund("R02", HART, "laufweg.gegenstand", f, str(l.id)))
	return probleme


## R04: Beute liegt nicht neben einer Tür, einer anderen Beute oder einem Alarmpanel.
static func beute_abstand(karte: Array, daten: Dictionary) -> Array:
	var out := []
	var beute := {}
	for l in daten.get("loot", []):
		beute[Sim._v2i(l.pos)] = true
	var sensoren := {}
	for s in daten.get("sensors", []):
		sensoren[Sim._v2i(s.pos)] = true
	for l in daten.get("loot", []):
		var f := Sim._v2i(l.pos)
		for d in NACHBARN:
			var n: Vector2i = f + d
			if beute.has(n) or sensoren.has(n) or _zeichen(karte, n) == "D":
				out.append(_befund("R04", HART, "regel.r04", f, str(l.id)))
				break
	return out


## R05: Gibt es einen Alarm, braucht das Gebäude mindestens eine Tür oder ein Fenster ohne Alarmkontakt.
static func alarm_einstieg(karte: Array, daten: Dictionary) -> Array:
	var sensoren: Array = daten.get("sensors", [])
	if sensoren.is_empty():
		return []
	var belegt := {}
	for s in sensoren:
		belegt[Sim._v2i(s.pos)] = true
	for f in _felder(karte, "D") + _felder(karte, "F"):
		if not belegt.has(f):
			return []
	return [_befund("R05", HART, "regel.r05", OHNE_FELD)]


## R06 (Warnung): Vor jeder Bedienstelle ist ein Feld frei.
static func bedienstellen_frei(karte: Array) -> Array:
	var out := []
	for z in BEDIENSTELLEN:
		for f in _felder(karte, z):
			var frei := false
			for d in NACHBARN:
				if _zeichen(karte, f + d) in FREI:
					frei = true
			if not frei:
				out.append(_befund("R06", WARNUNG, "regel.r06", f))
	return out


## R08 (Warnung): Eine Gruppe aus Regalen oder Schränken steht an einer Wand.
static func regale_an_wand(karte: Array) -> Array:
	var out := []
	var besucht := {}
	for start in _felder(karte, "R") + _felder(karte, "G"):
		if besucht.has(start):
			continue
		var gruppe := [start]
		besucht[start] = true
		var an_wand := false
		var i := 0
		while i < gruppe.size():
			var f: Vector2i = gruppe[i]
			i += 1
			if _hat_nachbar(karte, f, "W"):
				an_wand = true
			for d in NACHBARN:
				var n: Vector2i = f + d
				if not besucht.has(n) and _zeichen(karte, n) in REGALE:
					besucht[n] = true
					gruppe.append(n)
		if not an_wand:
			out.append(_befund("R08", WARNUNG, "regel.r08", start))
	return out


## R11 (Warnung): Standuhr, Spiegel und Regale der Deko stehen mit dem Rücken an einer Wand und zeigen in den Raum.
static func wandstuecke(karte: Array, daten: Dictionary) -> Array:
	var out := []
	for e in daten.get("deko", []):
		if GebaeudeDeko.braucht_wand(e) and not GebaeudeDeko.an_wand(karte, e):
			var feld: Vector2i = GebaeudeDeko.felder(e)[0]
			out.append(_befund("R11", WARNUNG, "regel.r11", feld, str(e.kind)))
	return out


## B01 (hart) und B02 (Warnung): Jede Tür lässt sich mit einem Werkzeug öffnen, und das Werkzeug ist leise
## genug für die Lautstärkegrenze des Ortes.
static func tueren_werkzeug(doors: Array, lautstaerke: float) -> Array:
	var out := []
	for d in doors:
		var obj := Sim.door_tool(d)
		var leiseste: float = INF
		for id in GameData.TOOLS:
			var werkzeug: Dictionary = GameData.TOOLS[id]
			if werkzeug.obj == obj:
				leiseste = minf(leiseste, float(werkzeug.noise))
		var f := Sim._v2i(d.pos)
		if leiseste == INF:
			out.append(_befund("B01", HART, "regel.b01", f, str(d.get("id", ""))))
		elif leiseste >= lautstaerke:
			out.append(_befund("B02", WARNUNG, "regel.b02", f, str(d.get("id", ""))))
	return out


## B03 (Warnung): Der Ort hat eine Polizeizeit.
static func polizei_gesetzt(zid: String) -> bool:
	return GameData.POLIZEI.has(zid)


## Fehlende Felder ergänzen, damit die Simulation vollständig aufgebaut wird.
static func _fuelle_auf(eintraege: Array, standard: Dictionary) -> void:
	for e in eintraege:
		for schluessel in standard:
			if not e.has(schluessel):
				e[schluessel] = standard[schluessel]


static func _gegenstand_erreichbar(sim: Sim, start: Vector2i, feld: Vector2i) -> bool:
	for d in NACHBARN:
		if _erreichbar(sim, start, feld + d):
			return true
	return false


static func _erreichbar(sim: Sim, start: Vector2i, feld: Vector2i) -> bool:
	if not sim.body_clear(Sim.center(feld)):
		return false
	return sim.erreicht(start, feld)
