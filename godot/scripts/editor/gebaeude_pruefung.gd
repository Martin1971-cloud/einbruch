class_name GebaeudePruefung
extends RefCounted
## Laufwege-Prüfung für den Gebäude-Editor. Nutzt dieselbe Wegsuche wie das Spiel (Sim) und dieselben Regeln
## wie tests/test_deko_abstand.gd: Türen gelten als öffenbar, jedes Dekoobjekt muss vom Eingang aus erreichbar
## sein, die Treppe EG auch. Die Daten werden nicht verändert, die Prüfung arbeitet auf einer Kopie.

const NACHBARN := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## Feste Punkte müssen auf dem Feldtyp liegen, den sie brauchen: Türen auf einer Tür, Treppen auf einer Treppe.
const PUNKT_FELDTYP := {"eingangstuer": "D", "lagertuer": "D", "treppe_eg": "T", "treppe_og": "T"}
## Bargeld liegt auf einer Theke (H), an der Kasse (K) oder im Tresor (S).
const BARGELD_FELDER := ["H", "K", "S"]
## Werte, die die Simulation zum Aufbau braucht. Sie beeinflussen die Erreichbarkeit nicht.
const STANDARD_BEUTE := {"name": "", "value": 0, "kat": "deko", "weight": 0.0, "size": "klein"}


## Feste Punkte und Bargeld, die nicht auf dem passenden Feld liegen, als [Textschlüssel, Kennung].
static func punkte_falsch(daten: Dictionary) -> Array:
	var out := []
	var punkte: Dictionary = daten.get("points", {})
	for id in PUNKT_FELDTYP:
		if not punkte.has(id):
			continue
		var f := Sim._v2i(punkte[id])
		var zeile: String = daten.map[f.y] if f.y >= 0 and f.y < daten.map.size() else ""
		if f.x < 0 or f.x >= zeile.length() or zeile[f.x] != PUNKT_FELDTYP[id]:
			out.append(["punkt.falsches_feld", id])
	for l in daten.get("loot", []):
		if str(l.get("kat", "")) != "bargeld":
			continue
		var f := Sim._v2i(l.pos)
		var zeile: String = daten.map[f.y] if f.y >= 0 and f.y < daten.map.size() else ""
		if f.x < 0 or f.x >= zeile.length() or not BARGELD_FELDER.has(zeile[f.x]):
			out.append(["punkt.bargeld_nicht_am_tresen", str(l.id)])
	return out


## Liefert eine Liste von Problemen als [Textschlüssel, Kennung]. Leer heißt: alles erreichbar.
## Grundlage ist das Ziel, wie das Spiel es baut (GameData.TARGETS), überlagert mit den Daten des Editors.
static func laufwege(zid: String, daten: Dictionary) -> Array:
	var t: Dictionary = GameData.TARGETS[zid].duplicate(true) if GameData.TARGETS.has(zid) else {}
	var kopie: Dictionary = JSON.parse_string(JSON.stringify(daten))
	for k in kopie:
		if k != "deko":
			t[k] = kopie[k]
	t.fine.paint = GebaeudeDatei.paint_aus_karte(t.map)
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
		probleme.append(["laufweg.punkt", "treppe_eg"])
	for l in t.loot:
		if not l.get("leer", false):
			continue
		if not _gegenstand_erreichbar(sim, eingang, Sim._v2i(l.pos)):
			probleme.append(["laufweg.gegenstand", str(l.id)])
	return probleme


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
