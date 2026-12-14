extends SceneTree
## Jede Wache hat ein Bild (Schlüssel für die Pixelfigur), und zu dem Schlüssel gibt es das Standbild.
## Aufruf: godot --headless --path . --script res://tests/test_wache_bild.gd
var _fails := 0


func _init() -> void:
	for ziel_id in GameData.TARGETS:
		for g in GameData.TARGETS[ziel_id].get("guards", []):
			var ok_feld: bool = g.has("bild")
			_check(ok_feld, "%s/%s hat ein Feld bild" % [ziel_id, g.id])
			if ok_feld:
				var pfad := "res://assets/sprites/%s_idle.png" % g.bild
				_check(ResourceLoader.exists(pfad) or ResourceLoader.exists("res://assets/sprites/%s.png" % g.bild), "%s/%s: Standbild %s vorhanden" % [ziel_id, g.id, g.bild])
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
