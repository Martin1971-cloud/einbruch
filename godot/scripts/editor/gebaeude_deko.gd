class_name GebaeudeDeko
extends RefCounted
## Zierstücke im Gebäude-Editor (Teppich, Standuhr, Spiegel …): die Liste "deko" im Gebäude. Sie dienen nur der Ansicht
## und sperren keine Wege, darum stehen sie nicht als Zeichen in der Karte. Auf Teppichen darf etwas stehen.

const KEIN_BODEN := ["", "o", "W", "D", "F"]


## Die Editor-Befehle "deko", "deko_entfernen" und "deko_drehen". Liefert "" bei Erfolg, sonst einen Textschlüssel.
static func wende_an(d: Dictionary, feld: Vector2i, a: Dictionary) -> String:
	match a.kind:
		"deko":
			return setze(d, feld, a.param)
		"deko_entfernen":
			return entferne(d, feld)
	return drehe(d, feld)


static func setze(d: Dictionary, feld: Vector2i, art: String) -> String:
	var eintrag := {"kind": art, "rect": _rechteck(feld, groesse_von(art))}
	var lagen := _wandlagen(d, eintrag) if braucht_wand(eintrag) else [eintrag]
	var fehler := "editor.braucht_wand"
	for lage in lagen:
		fehler = _platz_frei(d, lage)
		if fehler == "":
			d.get_or_add("deko", []).append(lage)
			break
	return fehler


## Bilder, Schilder, Wanduhren: Sie hängen an der Wand, der Boden darunter bleibt frei.
static func haengt(e: Dictionary) -> bool:
	return GameData.MOEBEL_MODELL.get(str(e.kind), {}).get("haengt", 0.0) > 0.0


## Standuhr, Spiegel, Regale: Sie haben eine Rückseite und gehören an eine Wand.
static func braucht_wand(e: Dictionary) -> bool:
	return GameData.MOEBEL_MODELL.get(str(e.kind), {}).get("wand", false)


## Ob das Stück längs mit dem Rücken an einer Wand steht, mit "blick" in die Richtung, in die es zeigt.
static func an_wand(karte: Array, e: Dictionary) -> bool:
	var breite := float(e.rect[2]) - float(e.rect[0])
	var tiefe := float(e.rect[3]) - float(e.rect[1])
	var belegt := felder(e)
	for blick in ([e.blick] if e.has("blick") else GebaeudeMoebel.BLICKE):
		var hinten: Vector2i = -GebaeudeMoebel.RICHTUNG[blick]
		if (breite >= tiefe if hinten.y != 0 else tiefe >= breite) and belegt.all(func(f): return f + hinten in belegt \
				or GebaeudeVerschieben._zeichen({"map": karte}, f + hinten) == "W"):
			return true
	return false


## Alle Lagen eines Wandstücks an seiner Stelle, auch quer: mit dem Rücken zur Wand und dem Gesicht in den Raum.
static func _wandlagen(d: Dictionary, e: Dictionary) -> Array:
	var lagen := []
	for rect in [e.rect, _quer(e.rect)]:
		for blick in GebaeudeMoebel.BLICKE:
			var lage := {"kind": e.kind, "rect": rect, "blick": blick}
			if an_wand(d.map, lage) and not lagen.has(lage):
				lagen.append(lage)
	return lagen


static func _quer(r: Array) -> Array:
	return [r[0], r[1], r[0] + r[3] - r[1], r[1] + r[2] - r[0]]


## Die Grundfläche, die das Stück auf diesem Feld bekäme: an einer Seitenwand steht ein langes Stück quer.
static func groesse_bei(d: Dictionary, feld: Vector2i, art: String) -> Vector2i:
	var probe := d.duplicate()
	probe["deko"] = d.get("deko", []).duplicate()
	if setze(probe, feld, art) != "":
		return groesse_von(art)
	var belegt := felder(probe.deko.back())
	return belegt.back() - belegt.front() + Vector2i.ONE


## Grundfläche in Feldern, wie sie im Katalog steht.
static func groesse_von(art: String) -> Vector2i:
	for gruppe in GameData.KATALOG.stuecke:
		for e in gruppe.eintraege:
			if e.art == art:
				return Vector2i(int(e.breite), int(e.tiefe))
	return Vector2i.ONE


## Das oberste Stück auf dem Feld: was steht vor dem, was flach liegt. Leer ohne Stück. Wandbilder zählen nicht.
static func eintrag_bei(d: Dictionary, feld: Vector2i) -> Dictionary:
	var treffer := {}
	var rang := 0
	for e in d.get("deko", []):
		if GameData.MOEBEL_MODELL.has(str(e.kind)) and GebaeudeVerschieben._liegt_auf(e.rect, feld):
			var neu := 3 if ist_auflage(e) else (1 if ist_flach(e) else 2)
			if neu > rang:
				treffer = e
				rang = neu
	return treffer


static func ist_flach(e: Dictionary) -> bool:
	return GameData.MOEBEL_MODELL.get(str(e.kind), {}).get("flach", false)


static func steht_dort(d: Dictionary, feld: Vector2i) -> bool:
	return d.get("deko", []).any(func(e): return GameData.MOEBEL_MODELL.has(str(e.kind)) and not ist_flach(e) \
		and not ist_auflage(e) and GebaeudeVerschieben._liegt_auf(e.rect, feld))


## Kleines wie ein Zeitungsstapel: Es liegt auf der Theke oder einem Tisch, nicht auf dem Boden.
static func ist_auflage(e: Dictionary) -> bool:
	return GameData.MOEBEL_MODELL.get(str(e.kind), {}).get("auflage", false)


## Ob auf dem Feld eine Theke oder ein Tisch steht, auf dem noch nichts liegt.
static func ablage_frei(d: Dictionary, feld: Vector2i) -> bool:
	var traegt: bool = GebaeudeVerschieben._zeichen(d, feld) == "H"
	for e in d.get("deko", []):
		if not GebaeudeVerschieben._liegt_auf(e.rect, feld):
			continue
		if ist_auflage(e):
			return false
		traegt = traegt or GameData.MOEBEL_MODELL.get(str(e.kind), {}).get("traegt", false)
	return traegt


static func felder(e: Dictionary) -> Array:
	var out := []
	var sb := float(Sim.SUB)
	for y in range(floori(float(e.rect[1]) / sb), ceili(float(e.rect[3]) / sb)):
		for x in range(floori(float(e.rect[0]) / sb), ceili(float(e.rect[2]) / sb)):
			out.append(Vector2i(x, y))
	return out


static func entferne(d: Dictionary, feld: Vector2i) -> String:
	var e := eintrag_bei(d, feld)
	if e.is_empty():
		return "editor.keine_aenderung"
	d.deko.erase(e)
	return ""


static func verschiebe(d: Dictionary, von: Vector2i, nach: Vector2i) -> String:
	var e := eintrag_bei(d, von)
	if e.is_empty():
		return "editor.verschieben_nichts"
	var weg := Vector2(nach - von) * Sim.SUB
	var neu := e.duplicate()
	neu["rect"] = [e.rect[0] + weg.x, e.rect[1] + weg.y, e.rect[2] + weg.x, e.rect[3] + weg.y]
	if not braucht_wand(e):
		return _ersetze(d, e, [neu])
	# Die bisherige Lage zuerst, sonst dreht sich das Stück zur Wand am neuen Platz
	return _ersetze(d, e, ([neu] if an_wand(d.map, neu) else []) + _wandlagen(d, neu))


## Nächste Blickrichtung; ein längliches Stück tauscht dabei Breite und Tiefe. Wandstücke drehen nur zu Lagen,
## in denen sie eine Wand im Rücken haben.
static func drehe(d: Dictionary, feld: Vector2i) -> String:
	var e := eintrag_bei(d, feld)
	if e.is_empty():
		return "editor.keine_aenderung"
	var blick := str(e.get("blick", "sued"))
	if braucht_wand(e):
		var lagen := _wandlagen(d, e)
		var stelle := lagen.find({"kind": e.kind, "rect": e.rect, "blick": blick})
		var andere := lagen.slice(stelle + 1) + lagen.slice(0, maxi(stelle, 0))
		return "editor.keine_andere_wand" if andere.is_empty() else _ersetze(d, e, andere)
	var neu := e.duplicate()
	var blicke: Array = GebaeudeMoebel.BLICKE
	neu["blick"] = blicke[(blicke.find(blick) + 1) % blicke.size()]
	neu["rect"] = _quer(e.rect)
	var fehler := _ersetze(d, e, [neu])
	return "editor.kein_platz_drehen" if fehler != "" else ""


## Tauscht das Stück gegen die erste Lage, für die Platz ist; sonst bleibt es, wie es war.
static func _ersetze(d: Dictionary, alt: Dictionary, lagen: Array) -> String:
	var stelle: int = d.deko.find(alt)
	d.deko.remove_at(stelle)
	var fehler := "editor.braucht_wand"
	for neu in lagen:
		fehler = _platz_frei(d, neu)
		if fehler == "":
			d.deko.insert(stelle, neu)
			return ""
	d.deko.insert(stelle, alt)
	return fehler


## Flaches braucht nur Boden darunter, auch unter Möbeln. Was steht, braucht freien Boden ohne Beute, Punkt und Stück.
static func _platz_frei(d: Dictionary, e: Dictionary) -> String:
	if ist_auflage(e):
		return "" if felder(e).all(func(f): return ablage_frei(d, f)) else "moebel.braucht_ablage"
	for f in felder(e):
		var z := GebaeudeVerschieben._zeichen(d, f)
		if z in KEIN_BODEN:
			return "moebel.nicht_frei"
		if ist_flach(e):
			continue
		if z != GebaeudeMoebel.FREI or steht_dort(d, f):
			return "moebel.nicht_frei"
		if not haengt(e) and sperrt_durchgang(d, f):
			return "moebel.durchgang"
		if not GebaeudeBeute.eintrag_bei(d, f).is_empty() or d.get("points", {}).values().any(func(p): return Sim._v2i(p) == f):
			return "moebel.beute_dort"
	return ""


## Laufwege: Ein stehendes Stück darf weder vor einer Tür stehen noch eine ein Feld breite Stelle zwischen zwei
## Hindernissen der Karte (Wand, Theke, Möbel) zustellen, durch die man hindurchgeht.
static func sperrt_durchgang(d: Dictionary, feld: Vector2i) -> bool:
	for achse: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var quer := Vector2i(achse.y, achse.x)
		if GebaeudeVerschieben._zeichen(d, feld - achse) == "D" or GebaeudeVerschieben._zeichen(d, feld + achse) == "D":
			return true
		if _fest(d, feld - achse) and _fest(d, feld + achse) and not _fest(d, feld - quer) and not _fest(d, feld + quer):
			return true
	return false


static func _fest(d: Dictionary, feld: Vector2i) -> bool:
	return not GebaeudeVerschieben._zeichen(d, feld) in [GebaeudeMoebel.FREI, "D"]


static func _rechteck(feld: Vector2i, groesse: Vector2i) -> Array:
	var a := feld * Sim.SUB
	var b := (feld + groesse) * Sim.SUB
	return [float(a.x), float(a.y), float(b.x), float(b.y)]
