extends SceneTree
## Beute im Editor: setzen mit Art und Wert, doppelte und belegte Felder abweisen, "leer" umschalten,
## entfernen. Nur Kopien der Daten werden verändert, nichts wird gespeichert.
## Aufruf: godot --headless --path . --script res://tests/test_editor_beute.gd
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	_pruefe_katalog()
	editor._lade("kiosk")
	var d := EditorVerlauf.kopie(editor._daten)
	var wand := _freies_feld(d, "W")
	var frei := _freies_feld(d, ".")
	var deko_art := _unbenutzte_deko_art(d)

	editor._waehle(frei)
	var beute_angebote: Array = editor._aktion_liste.filter(func(a: Dictionary) -> bool: return a.kind == "beute_setzen" and not a.deko)
	var beutearten := GameData.ITEMS.keys().filter(func(id): return GameData.ITEMS[id].kat != "deko")
	_pruefe("Ein Bodenfeld ohne Beute bietet jede Beuteart in der Auswahl an, aber keine Deko", beute_angebote.size() == beutearten.size())
	_pruefe("Eine Wand bietet keine Beute an", not _bietet(editor, wand, "beute_setzen"))
	_pruefe("Beute auf eine Wand wird abgewiesen", GebaeudeBeute.setze(d, wand, "W", "tresor", 500) == "editor.beute_feld")
	_pruefe("Beute setzen gelingt auf freiem Feld", GebaeudeBeute.setze(d, frei, ".", "tresor", 500) == "")
	var eintrag := GebaeudeBeute.eintrag_bei(d, frei)
	_pruefe("Der Eintrag hat Art, Kategorie und Wert", eintrag.id == "tresor" and eintrag.kat == "bargeld" and int(eintrag.value) == 500)
	_pruefe("Gewicht kommt aus dem Katalog", is_equal_approx(float(eintrag.weight), float(GameData.ITEMS["tresor"].gewicht)))
	_pruefe("Dieselbe Beuteart zweimal wird abgewiesen", GebaeudeBeute.setze(d, _freies_feld(d, "."), ".", "tresor", 500) == "editor.beute_doppelt")
	_pruefe("Ein belegtes Feld wird abgewiesen", GebaeudeBeute.setze(d, frei, ".", "diamant", 100) == "editor.beute_belegt")

	var deko := _freies_feld(d, ".")
	var kachel: String = GameData.DEKO_AUF_KACHEL[GameData.ITEMS[deko_art].unter][0]
	_setze_kachel(d, deko, kachel)
	GebaeudeBeute.setze(d, deko, kachel, deko_art, 0, true)
	_pruefe("Ein Deko-Gegenstand ist leer, also ohne Beute", GebaeudeBeute.eintrag_bei(d, deko).get("leer", false))
	_pruefe("Ein Deko-Gegenstand hat keinen Wert", int(GebaeudeBeute.eintrag_bei(d, deko).value) == 0)
	var kein_deko := ""
	for id in GameData.ITEMS:
		if GameData.ITEMS[id].kat != "deko" and GebaeudeBeute.setze(d.duplicate(true), _freies_feld(d, "."), ".", id, 0) == "":
			kein_deko = id
			break
	_pruefe("Als Deko ist nur ein Deko-Gegenstand erlaubt", GebaeudeBeute.setze(d, _freies_feld(d, "."), ".", kein_deko, 0, true) == "editor.deko_nur_deko")
	_pruefe("Eine Beute ist nicht leer", not GebaeudeBeute.eintrag_bei(d, frei).has("leer"))
	_pruefe("Der Wert einer gesetzten Beute lässt sich nachträglich ändern", GebaeudeBeute.setze_wert(d, frei, 2000) == "" and int(GebaeudeBeute.eintrag_bei(d, frei).value) == 2000)
	_pruefe("Ohne Beute gibt es keinen Wert zu ändern", GebaeudeBeute.setze_wert(d, _freies_feld(d, "."), 100) == "editor.beute_keine")

	GebaeudeBeute.entferne(d, frei)
	_pruefe("Entfernen nimmt die Beute vom Feld", GebaeudeBeute.eintrag_bei(d, frei).is_empty())
	_pruefe("Entfernen ohne Beute meldet das", GebaeudeBeute.entferne(d, frei) == "editor.beute_keine")

	_pruefe("Im Editor ist Beute auf einer Wand gesperrt", editor._pruefe_aktion(wand, {"kind": "beute_setzen", "param": "tresor", "wert": 500}).sperre)
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


func _pruefe_katalog() -> void:
	var arten := ["bargeld", "schmuck", "metall", "kunst", "deko"]
	var alle := GameData.ITEMS.keys().all(func(id): return String(GameData.ITEMS[id].get("kat", "")) in arten)
	_pruefe("Jede Beuteart im Katalog hat eine bekannte Kategorie", alle)


func _bietet(editor: Control, feld: Vector2i, art: String) -> bool:
	editor._waehle(feld)
	for a in editor._aktion_liste:
		if a.kind == art:
			return true
	return false


## Das erste Feld mit diesem Zeichen, auf dem noch keine Beute liegt.
func _freies_feld(d: Dictionary, zeichen: String) -> Vector2i:
	for y in range(d.map.size()):
		for x in range(String(d.map[y]).length()):
			var feld := Vector2i(x, y)
			if String(d.map[y][x]) == zeichen and GebaeudeBeute.eintrag_bei(d, feld).is_empty():
				return feld
	return Vector2i(-1, -1)


## Eine Deko-Art, die im Gebäude noch nicht vorkommt.
## Stellt die Kachel auf feld auf zeichen, damit die Dekoration dort passt.
func _setze_kachel(d: Dictionary, feld: Vector2i, zeichen: String) -> void:
	var zeile := String(d.map[feld.y])
	d.map[feld.y] = zeile.substr(0, feld.x) + zeichen + zeile.substr(feld.x + 1)


func _unbenutzte_deko_art(d: Dictionary) -> String:
	var benutzt: Array = d.loot.map(func(l): return l.id)
	for id in GameData.ITEMS:
		if GameData.ITEMS[id].kat == "deko" and not id in benutzt:
			return id
	return ""


func _pruefe(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + name)
	if not ok:
		_fails += 1
