extends SceneTree
## Klick auf eine Aktionsmarke im Grundriss wählt ihren Schritt. Die Trefferprüfung liegt im Grundriss,
## die Auswahl teilt sich der Planer mit der Zeitleiste.
## Aufruf: godot --headless --path . --script res://tests/test_schritt_klick.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var g := GridView.new()
	g._cw = 26.0
	g._ch = 26.0
	_check(g.has_signal("step_clicked"), "Der Grundriss meldet Klicks auf Schritte")
	_check(g.marked_step.is_empty(), "Am Anfang ist kein Schritt markiert")
	g._waypoints = [
		{"pos": Vector2(100, 100), "id": "teo", "i": 3},
		{"pos": Vector2(200, 100), "id": "otto", "i": 0},
	]
	_check(g._schritt_bei(Vector2(105, 100)) == 0, "Nahe an der ersten Marke trifft sie")
	_check(g._schritt_bei(Vector2(195, 104)) == 1, "Nahe an der zweiten Marke trifft sie")
	_check(g._schritt_bei(Vector2(150, 100)) == -1, "Zwischen den Marken trifft nichts")
	_check(g._schritt_bei(Vector2(100, 100 + 26 * 0.6)) == -1, "Außerhalb des Trefferradius trifft nichts")
	var treffer: Dictionary = g._waypoints[g._schritt_bei(Vector2(105, 100))]
	_check(treffer.id == "teo" and int(treffer.i) == 3, "Der Treffer nennt Person und Schritt")
	print("Hover")
	var gemeldet: Array = []
	g.step_hovered.connect(func(id: String, i: int) -> void: gemeldet.append([id, i]))
	g._melde_hover(0)
	g._melde_hover(0)
	_check(gemeldet == [["teo", 3]], "Hover auf eine Marke wird einmal gemeldet (%s)" % str(gemeldet))
	g._melde_hover(1)
	g._melde_hover(-1)
	_check(gemeldet == [["teo", 3], ["otto", 0], ["", -1]], "Wechsel und Verlassen werden gemeldet (%s)" % str(gemeldet))
	print("Klick")
	g.target = GameData.TARGETS["kiosk"]
	g.size = Vector2(900, 700)
	g._layout()
	var schritte: Array = []
	var felder: Array = []
	g.step_clicked.connect(func(id: String, i: int) -> void: schritte.append([id, i]))
	g.cell_clicked.connect(func(c: Vector2i) -> void: felder.append(c))
	g._waypoints[0].pos = g._origin + Vector2(g._cw * 2.5, g._ch * 2.5)
	g._click(g._waypoints[0].pos)
	_check(schritte == [["teo", 3]], "Klick auf eine Marke wählt den Schritt (%s)" % str(schritte))
	_check(felder.size() == 1, "Derselbe Klick geht auch an das Feld, damit das Objektmenü aufgeht (%s)" % str(felder))
	print("Auto-Fokus")
	g.size = Vector2(900, 600)
	g._zoom = 2.0
	g._layout()
	g._waypoints = [{"pos": Vector2(450, 300), "id": "otto", "i": 0}, {"pos": Vector2(5000, 300), "id": "otto", "i": 1}]
	var davor: Vector2 = g._pan
	g.zeige_schritt("otto", 0)
	_check(g._pan == davor, "Schritt im Bild: die Ansicht bleibt stehen")
	var vorher: Vector2 = g._pan
	g.zeige_schritt("otto", 1)
	_check(g._pan != vorher, "Schritt außerhalb des Bildes: die Ansicht verschiebt sich dorthin")
	g._zoom = 1.0
	g._pan = Vector2.ZERO
	g.zeige_schritt("otto", 1)
	_check(g._pan == Vector2.ZERO, "Ohne Zoom bleibt die Ansicht stehen")
	print("Wagen")
	var ex := Sim._v2i(g.target.points.fluchtwagen)
	_check(g._car_treffer(ex).has_point(g._c(ex)), "Klick auf das Einstiegsfeld trifft den Fluchtwagen")
	g.free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
