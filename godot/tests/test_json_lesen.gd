extends SceneTree
## Prüft den eigenen JSON-Leser: Zahlentypen, Texte, Fehler und den Grundriss-Stand der Gebäude-Layouts.

var _fails := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		print("ok   ", label)
	else:
		print("FAIL ", label)
		_fails += 1


## Gleich heißt: gleicher Typ und gleicher Wert, rekursiv. 8 und 8.0 gelten als verschieden.
func _typgleich(a, b) -> bool:
	if typeof(a) != typeof(b):
		return false
	if a is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if not b.has(k) or not _typgleich(a[k], b[k]):
				return false
		return true
	if a is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _typgleich(a[i], b[i]):
				return false
		return true
	return a == b


func lesen(text: String) -> Variant:
	var leser := JsonLesen.new()
	return leser.lies(text)


func _init() -> void:
	var zahlen = lesen("[8, 6.0, 2.4, -3, 1e2, 0]")
	_check(zahlen != null and typeof(zahlen[0]) == TYPE_INT and zahlen[0] == 8, "8 bleibt ganze Zahl")
	_check(zahlen != null and typeof(zahlen[1]) == TYPE_FLOAT and zahlen[1] == 6.0, "6.0 bleibt Fließkommazahl")
	_check(zahlen != null and typeof(zahlen[2]) == TYPE_FLOAT, "2.4 bleibt Fließkommazahl")
	_check(zahlen != null and typeof(zahlen[3]) == TYPE_INT and zahlen[3] == -3, "negative ganze Zahl")
	_check(zahlen != null and typeof(zahlen[4]) == TYPE_FLOAT and zahlen[4] == 100.0, "Exponent wird Fließkommazahl")
	_check(zahlen != null and typeof(zahlen[5]) == TYPE_INT, "0 bleibt ganze Zahl")

	var text = lesen("\"a\\nb\\u00e4\\\"c\"")
	_check(text == "a\nbä\"c", "Escape-Folgen in Texten")

	var kombi = lesen(" { \"wahr\": true, \"falsch\": false, \"nichts\": null, \"liste\": [ ], \"ob\": {} } ")
	_check(kombi != null and kombi["wahr"] == true and kombi["falsch"] == false, "true und false")
	_check(kombi != null and kombi.has("nichts") and kombi["nichts"] == null, "null")
	_check(kombi != null and kombi["liste"] is Array and kombi["liste"].is_empty(), "leere Liste")
	_check(kombi != null and kombi["ob"] is Dictionary and kombi["ob"].is_empty(), "leeres Objekt")

	var kaputt := [
		"[1, 2",
		"{\"a\" 1}",
		"[1,]x",
		"\"ohne Ende",
		"tru",
		"[1] 2",
	]
	for k in kaputt:
		_check(lesen(k) == null, "Fehler erkannt: " + k)

	# Hin- und Rückweg mit Godots eigenem Schreiben: Typen müssen erhalten bleiben
	var probe := {"feld": [8, 6], "hoehe": 2.4, "schwelle": 20.0, "name": "ü \"x\"", "liste": [{"n": 0.0}]}
	var zurueck = lesen(JSON.stringify(probe))
	_check(_typgleich(probe, zurueck), "Hin- und Rückweg mit JSON.stringify")

	# Der Grundriss-Stand der Gebäude-Layouts übersteht den Hin- und Rückweg unverändert
	var d = load("res://scripts/data.gd")
	var layout := ["map", "fine", "doors", "points", "rooms", "treppen", "floors", "sensors",
		"vorplatz_rechtecke", "vitrinen_lang", "typ_fuer_code", "bild_unter", "lichter",
		"gesichert", "scheinwerfer", "sirene"]
	var geprueft := 0
	var alle_gleich := true
	for zid in d.ZIELE_ROH:
		var z: Dictionary = d.ZIELE_ROH[zid]
		for k in layout:
			if not z.has(k):
				continue
			geprueft += 1
			var back = lesen(JSON.stringify(z[k]))
			if not _typgleich(z[k], back):
				alle_gleich = false
				print("     Unterschied bei ", zid, " ", k)
		var dk = d.DEKO.get(zid, [])
		geprueft += 1
		if not _typgleich(dk, lesen(JSON.stringify(dk))):
			alle_gleich = false
			print("     Unterschied bei Deko ", zid)
	_check(geprueft > 20, "Grundriss-Teile geprüft: %d" % geprueft)
	_check(alle_gleich, "Grundriss-Teile der Gebäude-Layouts bleiben typgleich")

	quit(1 if _fails > 0 else 0)
