extends SceneTree
## Prüft das Speichern aus der Spielleiste: ein Platz bekommt den aktuellen Stand, der alte bleibt als Sicherung,
## andere Plätze bleiben unberührt.
## Aufruf: godot --headless --path godot --script res://tests/test_speichern_platz.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var G = root.get_node("/root/Game")
	# Platz 2 und 3 vorher leeren, damit der Test nur seine eigenen Stände sieht
	for n in [2, 3]:
		G.delete_slot(n)
		var bak: String = G.slot_path(n) + ".bak"
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
	G.reset()
	G.money = 500
	G.save_to_slot(2)
	_check(not G.slot_info(2).get("leer", true), "Leerer Platz 2 bekommt den Stand")
	_check(int(G.slot_info(2).get("geld", 0)) == 500, "Platz 2 speichert das Geld 500")
	_check(G.slot_info(3).get("leer", true), "Platz 3 bleibt leer")

	G.money = 999
	G.save_to_slot(2)
	_check(int(G.slot_info(2).get("geld", 0)) == 999, "Speichern überschreibt Platz 2 mit dem aktuellen Stand")
	_check(FileAccess.file_exists(G.slot_path(2) + ".bak"), "Der alte Stand bleibt als Sicherung (.bak)")
	_check(G.slot == 2, "Der zuletzt gespeicherte Platz wird gemerkt")

	for n in [2, 3]:
		G.delete_slot(n)
		var bak: String = G.slot_path(n) + ".bak"
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
