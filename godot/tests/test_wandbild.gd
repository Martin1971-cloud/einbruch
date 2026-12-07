extends SceneTree
## Wandbilder (Beute mit "wall"): Jedes Bild liegt neben einer Wand, damit der Rahmen im Grundriss an der Wand hängt.
## Aufruf: godot --headless --path . --script res://tests/test_wandbild.gd
var _fails := 0
## Gebäude, die noch nicht auf das Raster umgestellt sind (siehe test_ueberlappung_2d).
const NOCH_NICHT_UMGESTELLT := ["testhaus"]


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	for tid in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[tid]
		if not t.has("fine") or NOCH_NICHT_UMGESTELLT.has(tid):
			continue
		for l in t.loot:
			if not l.get("wall", false):
				continue
			var mitte := Vector2i(int(l.pos[0]) * Sim.SUB + Sim.SUB / 2, int(l.pos[1]) * Sim.SUB + Sim.SUB / 2)
			var wand := false
			for d in [Vector2i(-Sim.SUB, 0), Vector2i(Sim.SUB, 0), Vector2i(0, -Sim.SUB), Vector2i(0, Sim.SUB)]:
				var f: Vector2i = mitte + d
				if f.x >= 0 and f.y >= 0 and f.x < int(t.fine.w) and f.y < int(t.fine.h) and Sim.plan_tile(t, f) == "W":
					wand = true
			_check(wand, "%s %s: Wandbild liegt neben einer Wand" % [tid, l.id])
			_check(ResourceLoader.exists(str(l.get("bild", ""))), "%s %s: Gemälde hat eine vorhandene Bilddatei" % [tid, l.id])
		for d in t.get("deko", []):
			if str(d.get("kind", "")) == "bild":
				_check(ResourceLoader.exists(str(d.get("bild", ""))), "%s: Wanddeko-Bild hat eine vorhandene Bilddatei" % tid)
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
