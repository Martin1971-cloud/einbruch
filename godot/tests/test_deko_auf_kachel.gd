extends SceneTree
## Dekoration steht nur auf ihrem passenden Möbel oder Behälter (GameData.DEKO_AUF_KACHEL). Geprüft werden die Fälle
## an Kopien, und alle Dekorationen der Gebäude im Ordner gebaeude/ müssen die Regel erfüllen.
## Aufruf: godot --headless --path . --script res://tests/test_deko_auf_kachel.gd
var _fails := 0


func _init() -> void:
	var basis: Dictionary = JSON.parse_string(JSON.stringify(GebaeudeDatei.lade("res://gebaeude/kuriositaet2.json")))
	basis.loot = []
	var frei := _feld_mit(basis, ".")
	_pruefe("Es gibt ein freies Feld", frei.x >= 0)

	_pruefe("Ein Regal auf Kachel R ist erlaubt", _setze(basis, frei, "R", "deko_regal_1") == "")
	_pruefe("Ein Regal auf dem freien Boden ist gesperrt", _setze(basis, frei, ".", "deko_regal_1") == "editor.deko_nicht_auf_kachel")
	_pruefe("Ein Regal auf Kachel G ist gesperrt", _setze(basis, frei, "G", "deko_regal_1") == "editor.deko_nicht_auf_kachel")
	_pruefe("Eine Kommode auf Kachel G ist erlaubt", _setze(basis, frei, "G", "deko_kommode_2") == "")
	_pruefe("Eine Zeitung auf Kachel Z ist erlaubt", _setze(basis, frei, "Z", "deko_zeitung") == "")
	_pruefe("Ein Schreibtisch auf Kachel P ist erlaubt", _setze(basis, frei, "P", "deko_schreibtisch_1") == "")
	_pruefe("Ein Tisch auf Kachel L ist erlaubt", _setze(basis, frei, "L", "deko_tisch") == "")
	_pruefe("Ein Tisch auf Kachel M ist erlaubt", _setze(basis, frei, "M", "deko_tisch") == "")
	_pruefe("Ein Tisch auf Kachel R ist gesperrt", _setze(basis, frei, "R", "deko_tisch") == "editor.deko_nicht_auf_kachel")
	_pruefe("Eine Vitrine auf Kachel C ist erlaubt", _setze(basis, frei, "C", "deko_vitrine") == "")
	_pruefe("Ein Safe auf Kachel S ist erlaubt", _setze(basis, frei, "S", "deko_safe_1") == "")

	var alle_ok := true
	var anzahl := 0
	for datei in ["kiosk", "kuriositaet", "kuriositaet2", "testhaus"]:
		var d: Dictionary = GebaeudeDatei.lade("res://gebaeude/%s.json" % datei)
		for l in d.get("loot", []):
			if l.get("kat", "") != "deko":
				continue
			anzahl += 1
			var zeichen := String(d.map[int(l.pos[1])]).substr(int(l.pos[0]), 1)
			var erlaubt: Array = GameData.DEKO_AUF_KACHEL.get(GameData.ITEMS[l.id].unter, [])
			if not zeichen in erlaubt:
				alle_ok = false
				print("  nicht erlaubt: %s %s auf %s" % [datei, l.id, zeichen])
	_pruefe("Alle Dekorationen der Gebäude (%d) stehen auf erlaubten Kacheln" % anzahl, alle_ok)

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Setzt eine Dekoration auf feld, nachdem die Kachel dort auf zeichen gestellt wurde. Gibt den Fehlerschlüssel zurück.
func _setze(basis: Dictionary, feld: Vector2i, zeichen: String, id: String) -> String:
	var kopie: Dictionary = basis.duplicate(true)
	var zeile := String(kopie.map[feld.y])
	kopie.map[feld.y] = zeile.substr(0, feld.x) + zeichen + zeile.substr(feld.x + 1)
	return GebaeudeBeute.setze(kopie, feld, zeichen, id, 0, true)


func _feld_mit(daten: Dictionary, zeichen: String) -> Vector2i:
	for y in range(daten.map.size()):
		var zeile := String(daten.map[y])
		for x in range(zeile.length()):
			if zeile.substr(x, 1) == zeichen:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
