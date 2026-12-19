extends SceneTree
## Lange Vitrinen (Schlüssel "vitrinen_lang" im Ziel): genau so lang wie das Vierrichtungs-Bild
## (VITRINE_LANG_LAENGE Felder), als Vitrinenfeld ("C") gezeichnet und mit Bildern in allen Richtungen.
## Aufruf: godot --headless --path . --script res://tests/test_vitrine_lang.gd
var _fails := 0


func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1


func _init() -> void:
	for id in GameData.TARGETS:
		var ziel: Dictionary = GameData.TARGETS[id]
		for rect in ziel.get("vitrinen_lang", []):
			var breite: int = (int(rect[2]) - int(rect[0])) / Sim.SUB
			var hoehe: int = (int(rect[3]) - int(rect[1])) / Sim.SUB
			_check(hoehe == 1 and breite == GameData.VITRINE_LANG_LAENGE, "%s: lange Vitrine %s hat %d × %d Felder, erwartet %d × 1" % [id, str(rect), breite, hoehe, GameData.VITRINE_LANG_LAENGE])
			var gefunden := false
			for p in ziel.fine.paint:
				gefunden = gefunden or (p.slice(0, 4) == rect and String(p[4]) == "C")
			_check(gefunden, "%s: lange Vitrine %s ist als Vitrinenfeld (C) gezeichnet" % [id, str(rect)])
			for richtung in ["sued", "west", "nord", "ost"]:
				_check(ResourceLoader.exists(GameData.VITRINE_LANG_KORPUS_BILD[richtung]), "%s: Korpusbild %s fehlt" % [id, richtung])
				_check(ResourceLoader.exists(GameData.VITRINE_LANG_DECKEL_BILD[richtung]), "%s: Deckelbild %s fehlt" % [id, richtung])
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
