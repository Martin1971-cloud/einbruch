extends SceneTree
## Prüft: Gekaufte Kleidung wird in der Planung je Person gewählt und bleibt beim nächsten Bestätigen erhalten.
## Die Planung nennt außerdem fehlendes Werkzeug.
var _fails := 0
var _frames := 0
var _main: Node

func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1

func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 2:
		root.get_node("/root/Game").reset()
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("shop", {"kind": "laden"})
	elif _frames == 6:
		var G = root.get_node("/root/Game")
		_main.current.buy_gear("gloves")
		_check(G.gear_owned.has("gloves"), "Lederhandschuhe gekauft")
		G.team = [{"id": "mira", "name": "Mira", "skills": {}, "gear": []}]
		_main.go("planner")
	elif _frames == 12:
		var G = root.get_node("/root/Game")
		var p = _main.current
		var reiter: Dictionary = p._links.register.karten
		var hinten: Node = reiter.vorhaben.get_parent()
		_check(reiter.notiz.get_parent() == hinten and reiter.vorbereitung.get_parent() == reiter.ausruestung.get_parent() and reiter.ausruestung.get_parent() != hinten, "Die Reiter stehen in zwei Reihen")
		p._links.zeige("vorhaben")
		_check(reiter.vorhaben.get_parent() == hinten and p._links.register.aktiv == "vorhaben", "Ein gewählter Reiter behält seinen Platz")
		p._ausruestung.knoepfe["mira"]["gloves"].button_pressed = true
		_check(G.team[0].gear == ["gloves"], "In der Planung gewählte Kleidung trägt die Person")
		_check(G.kleidung_von("mira") == ["gloves"], "und sie bleibt für das nächste Team gemerkt")
		_check(p._ausruestung.hinweis.visible, "Ohne Werkzeug nennt die Planung, was fehlt")
		for t in GameData.TOOLS:
			G.tools_owned[t] = true
		p._on_preview()
		_check(not p._ausruestung.hinweis.visible, "Mit dem passenden Werkzeug fehlt nichts mehr")
		print("Ergebnis: %d Fehler" % _fails)
		quit(1 if _fails > 0 else 0)
	return false
