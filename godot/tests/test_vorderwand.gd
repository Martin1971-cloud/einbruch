extends SceneTree
## Vorderwand (zur Straße): die Südkante gilt je Etage, nicht für das ganze Gebäude. Eine senkrechte Wand, die an dieser
## Kante endet, ist das Eckstück und trägt das Vorderwand-Material.
## Aufruf: godot --headless --path . --script res://tests/test_vorderwand.gd
var _fails := 0
## Gebäude, die noch nicht auf das Raster umgestellt sind (siehe test_ueberlappung_2d).
const NOCH_NICHT_UMGESTELLT := ["testhaus"]


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _welt(t: Dictionary) -> Object:
	var welt = load("res://scripts/screens/execution_welt.gd").new()
	welt.cfg = {"target": t}
	welt._build_walls(Sim.fine_spec(t))
	return welt


func _init() -> void:
	for tid in GameData.TARGETS:
		var t: Dictionary = GameData.TARGETS[tid]
		if not t.has("fine") or NOCH_NICHT_UMGESTELLT.has(tid):
			continue
		var welt := _welt(t)
		var etagen: int = maxi(1, t.get("floors", []).size())
		_check(welt._vorn_je_etage.size() == etagen, "%s: eine Vorderkante je Etage" % tid)
		for fi in welt._vorn_je_etage:
			var kante := int(welt._vorn_je_etage[fi])
			_check(welt._ist_vorderwand_zeile(kante - 1), "%s Etage %d: Südkante ist Vorderwand" % [tid, fi])
			_check(not welt._ist_vorderwand_zeile(kante - 2), "%s Etage %d: Zeile darüber ist keine Vorderwand" % [tid, fi])
		welt.free()

	# Kuriositätenladen: EG und OG haben je eigene Vorderwand. Die EG-Vorderwand (Zeile 10) bleibt Vorderwand, auch wenn das OG tiefer liegt.
	var kurio := _welt(GameData.TARGETS.kuriositaet)
	_check(kurio._ist_vorderwand_zeile(10), "kuriositaet EG: Eingangswand (Zeile 10) ist Vorderwand")
	_check(kurio._ist_vorderwand_zeile(20), "kuriositaet OG: Zeile 20 ist Vorderwand der OG-Etage (Kante bei 21)")
	# Eckstück am Vordereck (senkrechte Westwand endet an der EG-Vorderkante) und Wand darüber
	_check(kurio._ist_vorderwand_arm([2.25, 10.0, 2.75, 10.75], false), "kuriositaet: Westecke am Vordereck ist Eckstück")
	_check(not kurio._ist_vorderwand_arm([2.25, 9.0, 2.75, 9.5], false), "kuriositaet: Westwand weiter oben ist kein Eckstück")
	_check(kurio._ist_vorderwand_arm([8.5, 10.25, 9.0, 10.75], true), "kuriositaet: waagerechte Vorderwand ist Vorderwand")
	kurio.free()

	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)
