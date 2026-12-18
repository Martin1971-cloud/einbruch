extends SceneTree
## Sichtprüfung der Vorderwand in der 3D-Ausführung: Was der Spieler von der Straße sieht.
## Entlang der Vorderwand wird in mehreren Höhen gemessen, ob dort ein Wandkörper, eine Glasscheibe
## oder eine Tür steht. Eine Lücke (Luft zwischen zwei Wandstücken) fällt auf, auch wenn die Daten stimmen.
## Aufruf: godot --headless --path . --script res://tests/test_front_sicht.gd (mit Grafik, z. B. xvfb-run)
const ZIEL := "kuriositaet2"
const VORDERE_ZEILE := 9          # Südwand des Erdgeschosses (Grundrisszeile)
const SPALTEN := [2, 13]          # äußere Ecken der Front, einschließlich
const HOEHEN := [0.5, 1.0, 2.0, 2.5]
const EPS := 0.01
var _main: Node
var _ex: Node = null
var _frames := 0
var _fails := 0

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

## Alle sichtbaren Netze, auch Tür- und Fenstermodelle: eine geschlossene Tür ist von der Straße aus Wand.
func _boxen(knoten: Node, liste: Array) -> void:
	for ch in knoten.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null:
			liste.append(ch)
		_boxen(ch, liste)

func _deckt(m: MeshInstance3D, p: Vector3) -> bool:
	var a: AABB = m.global_transform * m.mesh.get_aabb()
	return p.x >= a.position.x - EPS and p.x <= a.end.x + EPS and p.y >= a.position.y - EPS and p.y <= a.end.y + EPS and p.z >= a.position.z - EPS and p.z <= a.end.z + EPS

func _process(_d: float) -> bool:
	_frames += 1
	if _ex == null:
		if _frames % 4 != 1:
			return false
		var G = root.get_node("/root/Game")
		G.reset()
		var cfg := {"target": GameData.TARGETS[ZIEL], "team": [], "plans": {}, "car": GameData.car_now("limo", 85.0), "karte": false}
		G.ausfuehrung_cfg = cfg
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		_main.go("execution", {"config": cfg})
		_ex = _main.current
		_frames = 0
		return false
	if _frames < 6:
		return false
	var boxen: Array = []
	_boxen(_ex, boxen)
	var luecken := []
	for c in range(SPALTEN[0], SPALTEN[1] + 1):
		# An den Außenecken liegt die Feldkante außerhalb des Gebäudes: dort zählt die Wanddicke
		var xs := [c + 0.25, c + 0.5, c + 0.75] if c == SPALTEN[0] or c == SPALTEN[1] else [c + 0.05, c + 0.5, c + 0.95]
		for x in xs:
			for h in HOEHEN:
				var p := Vector3(x, h, VORDERE_ZEILE + 0.5)
				var gedeckt := false
				for m in boxen:
					if _deckt(m, p):
						gedeckt = true
						break
				if not gedeckt:
					luecken.append("Spalte %d, x %.2f, Höhe %.1f" % [c, x, h])
	print("Lücken an der Vorderwand: %d" % luecken.size())
	for l in luecken:
		print("  Lücke: " + l)
	_check(luecken.is_empty(), "%s: Vorderwand ist von der Straße aus geschlossen (%d Lücken)" % [ZIEL, luecken.size()])
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
