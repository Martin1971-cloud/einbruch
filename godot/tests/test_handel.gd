extends SceneTree
## Das Handelsfenster: in Laden und Hehler gleich. Kachel wählen, Knopf drücken; verkauft wird erst nach der Rückfrage.
## Aufruf: godot --headless --path . --script res://tests/test_handel.gd
var _fails := 0
var _G: Node
var _main: Node


func _check(ok: bool, name: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1


func _init() -> void:
	await process_frame
	_G = root.get_node("/root/Game")
	_G.reset()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _pruefe_laden()
	await _pruefe_hehler()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _fenster(screen: String, args: Dictionary) -> Node:
	_main.go(screen, args)
	await process_frame
	await process_frame
	return _main.current._handel


func _pruefe_laden() -> void:
	var h = await _fenster("shop", {"kind": "laden"})
	var start: int = _G.money
	h.kacheln["angebot:lockpick"].pressed.emit()
	h.knoepfe[0].pressed.emit()
	_check(_G.tools_owned.has("lockpick") and _G.money == start - 300, "Kaufen geht ohne Rückfrage")
	_check(h.kacheln.has("besitz:lockpick"), "Das Stück steht danach im Besitz")
	h.kacheln["besitz:lockpick"].pressed.emit()
	h.knoepfe[0].pressed.emit()
	_check(_G.tools_owned.has("lockpick") and h.rueckfrage != null, "Verkaufen fragt erst nach")
	h.rueckfrage.confirmed.emit()
	_check(not _G.tools_owned.has("lockpick") and _G.money == start, "Bestätigt: im selben Besuch zum vollen Preis")
	await _pruefe_wagen()


func _pruefe_hehler() -> void:
	var id: String = GameData.ITEMS.keys()[0]
	_G.beute = [{"key": GameData.ITEMS[id].name, "value": 1000, "kat": "kunst"}]
	var h = await _fenster("hehler", {"id": "kunst"})
	var start: int = _G.money
	_check(h.kacheln.has("besitz:0") and h.kacheln["besitz:0"].icon != null, "Die Beute steht mit Bild im Besitz")
	h.knoepfe[0].pressed.emit()
	_check(_G.beute.size() == 1 and h.rueckfrage != null, "Auch beim Hehler wird erst gefragt")
	h.rueckfrage.confirmed.emit()
	_check(_G.beute.is_empty() and _G.money == start + 800, "Bestätigt: verkauft zum Satz des Hehlers")


## Ein zurückgenommener Wagenkauf stellt Geld und die alte Wahl wieder her.
func _pruefe_wagen() -> void:
	_G.money = 20000
	_G.car_id = "limo"
	var h = await _fenster("shop", {"kind": "autohaus"})
	h.kacheln["angebot:kleinwagen"].pressed.emit()
	h.knoepfe[0].pressed.emit()
	h.kacheln["besitz:kleinwagen"].pressed.emit()
	h.knoepfe[1].pressed.emit()
	h.rueckfrage.confirmed.emit()
	_check(_G.money == 20000 and _G.car_id == "limo" and not _G.cars_owned.has("kleinwagen"), "Wagenkauf zurückgenommen: Geld und Wahl wie vorher")
