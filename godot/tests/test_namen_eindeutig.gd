extends SceneTree
## Namen im Editor sind eindeutig: keine zwei Beute- oder Dekoobjekte und keine zwei Möbel tragen denselben Namen.
## Geprüft wird der Text je Sprache, den der Spieler sieht. Doppelte Namen wären im Menü nicht zu unterscheiden.
## Aufruf: godot --headless --path . --script res://tests/test_namen_eindeutig.gd
var _fails := 0


func _init() -> void:
	for sprache in ["de", "en"]:
		TranslationServer.set_locale(sprache)
		var namen := {}
		for id in GameData.ITEMS:
			var name := Texte.t(GameData.ITEMS[id].name)
			_pruefe("%s: Der Name von %s ist eindeutig (%s)" % [sprache, id, name], not namen.has(name))
			namen[name] = id
		var moebel := {}
		for code in GebaeudeMoebel.CODES:
			var name := Texte.t("moebel.%s" % code.to_lower())
			_pruefe("%s: Das Möbel %s hat einen eindeutigen Namen (%s)" % [sprache, code, name], not moebel.has(name))
			moebel[name] = code

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe(name: String, ok: bool) -> void:
	if not ok:
		print("FEHLER %s" % name)
		_fails += 1
