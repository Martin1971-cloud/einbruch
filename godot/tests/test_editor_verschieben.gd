extends SceneTree
## Verschieben per Ziehen: ein Möbel oder ein Beute-Gegenstand wandert auf ein freies Feld. Das Ziel wird mit denselben
## Regeln geprüft wie beim Neusetzen: freie Grundfläche, Gemälde nur an einer Wand, keine Beute auf dem Möbel.
## Geprüft wird im Editor an kuriositaet, gespeichert wird nichts.
## Aufruf: godot --headless --path . --script res://tests/test_editor_verschieben.gd
const OHNE := Vector2i(-1, -1)
var _fails := 0


func _init() -> void:
	var editor: Control = load("res://scenes/editor/gebaeude_editor.tscn").instantiate()
	get_root().add_child(editor)
	await process_frame
	editor._lade("kuriositaet")
	var d: Dictionary = editor._daten

	var von := _frei(d, OHNE, "egal")
	_pruefe("Es gibt ein freies Feld für das Möbel", von.x >= 0)
	GebaeudeMoebel.setze(d, von, "U")
	GebaeudeMoebel.objekt_bei(d, von)["blick"] = "ost"
	_pruefe("Ein Möbel steht zum Verschieben bereit", GebaeudeVerschieben.ist_verschiebbar(d, von))
	var nach := _frei(d, von, "egal")
	_pruefe("Das Möbel zieht auf ein freies Feld", GebaeudeVerschieben.verschiebe(d, von, nach) == "")
	_pruefe("Das alte Feld ist danach wieder frei", String(d.map[von.y]).substr(von.x, 1) == ".")
	_pruefe("Das neue Feld trägt das Möbel", GebaeudeMoebel.objekt_bei(d, nach).get("code", "") == "U")
	_pruefe("Das Möbel behält seine Blickrichtung", GebaeudeMoebel.objekt_bei(d, nach).get("blick", "") == "ost")
	_pruefe("Ein Möbel lässt sich nicht auf eine Wand ziehen", GebaeudeVerschieben.verschiebe(d, nach, Vector2i(0, 0)) != "")

	var beute_von := _frei(d, OHNE, "egal")
	GebaeudeBeute.setze(d, beute_von, ".", "diamant", 1000)
	var beute_nach := _frei(d, beute_von, "egal")
	_pruefe("Beute zieht auf ein freies Feld", GebaeudeVerschieben.verschiebe(d, beute_von, beute_nach) == "")
	_pruefe("Die Beute steht danach auf dem neuen Feld", GebaeudeBeute.eintrag_bei(d, beute_nach).get("id", "") == "diamant")
	_pruefe("Das alte Feld hat keine Beute mehr", GebaeudeBeute.eintrag_bei(d, beute_von).is_empty())

	var gemaelde_von := _frei(d, beute_von, "wand")  # das Feld bleibt für das Zurückziehen frei
	_pruefe("Es gibt ein freies Feld an einer Wand", gemaelde_von.x >= 0)
	d.loot = d.loot.filter(func(l): return l.id != "landschaft")  # jedes Stück gibt es im Gebäude nur einmal
	GebaeudeBeute.setze(d, gemaelde_von, ".", "landschaft", 1000)
	var ohne_wand := _frei(d, gemaelde_von, "ohne_wand")
	_pruefe("Es gibt ein freies Feld ohne Wand", ohne_wand.x >= 0)
	_pruefe("Ein Gemälde lässt sich nicht auf ein Feld ohne Wand ziehen", GebaeudeVerschieben.verschiebe(d, gemaelde_von, ohne_wand) == "editor.beute_nur_wand")

	editor._daten = d
	editor._verschieben_gewaehlt(beute_nach, beute_von)
	_pruefe("Die Beute lässt sich im Editor zurückziehen", GebaeudeBeute.eintrag_bei(editor._daten, beute_von).get("id", "") == "diamant")
	_pruefe("Die Meldung nennt das neue Feld", editor._meldung.text.begins_with(Texte.t("editor.verschoben") % [beute_von.x, beute_von.y]))

	_grundrissmoebel(editor)
	editor.queue_free()
	print("Ergebnis: %d Fehler" % _fails)
	quit(_fails)


## Möbel, die nur als Zeichen im Grundriss stehen (Altbestand), samt Beute, Punkt und Deko darauf.
func _grundrissmoebel(editor: Control) -> void:
	editor._lade("kuriositaet")
	var d: Dictionary = editor._daten
	var kasse := Vector2i(15, 6)
	var beute: String = GebaeudeBeute.eintrag_bei(d, kasse).get("id", "")
	var ziel := _frei_fuer(d, kasse)
	editor._verschieben_gewaehlt(kasse, ziel)
	d = editor._daten
	_pruefe("Eine vorhandene Kasse lässt sich ziehen", String(d.map[ziel.y]).substr(ziel.x, 1) == "K" and String(d.map[kasse.y]).substr(kasse.x, 1) == ".")
	_pruefe("Die Beute darauf wandert mit", beute != "" and GebaeudeBeute.eintrag_bei(d, ziel).get("id", "") == beute)
	_pruefe("Der Tisch darunter wandert mit", d.deko.any(func(e): return e.kind == "tisch" and Vector2i(int(e.rect[0]) / 16, int(e.rect[1]) / 16) == ziel))
	_pruefe("Die Meldung nennt die Umschalttaste", editor._meldung.text.contains(Texte.t("editor.verschieben_umschalt")))

	_pruefe("Die lange Vitrine zählt als ein Stück", GebaeudeVerschieben.stueck(d, Vector2i(7, 14)).size() == 5)
	var vorher: Array = d.vitrinen_lang[0].duplicate()
	_pruefe("Sie lässt sich um ein Feld nach unten ziehen", GebaeudeVerschieben.verschiebe(d, Vector2i(7, 14), Vector2i(7, 15)) == "")
	_pruefe("Ihre Zeichnung wandert mit", float(d.vitrinen_lang[0][1]) == float(vorher[1]) + 16.0)
	_pruefe("Die Theke zählt als ein Stück", GebaeudeVerschieben.stueck(d, Vector2i(12, 8)).size() == 2)
	_pruefe("Eine Treppe bleibt stehen", GebaeudeVerschieben.stueck(d, Vector2i(3, 6)).is_empty())

	editor._lade("kiosk")
	d = editor._daten
	var tresor := Vector2i(8, 1)
	var frei := _frei_fuer(d, tresor)
	_pruefe("Der Tresor lässt sich ziehen", GebaeudeVerschieben.verschiebe(d, tresor, frei) == "")
	_pruefe("Sein Punkt wandert mit", Sim._v2i(d.points.safe) == frei)


## Ein freies Bodenfeld, auf das sich ein Möbel ziehen lässt.
func _frei_fuer(d: Dictionary, von: Vector2i) -> Vector2i:
	for y in range(d.map.size()):
		for x in String(d.map[y]).length():
			var kopie := EditorVerlauf.kopie(d)
			if GebaeudeVerschieben.verschiebe(kopie, von, Vector2i(x, y)) == "":
				return Vector2i(x, y)
	return OHNE


## Ein freies Feld (ohne Beute, ohne Möbel, nicht ausser). Modus "wand": mit Wand daneben. "ohne_wand": ohne Wand daneben.
## "egal": beliebig. Liefert OHNE, wenn nichts passt.
func _frei(d: Dictionary, ausser: Vector2i, modus: String) -> Vector2i:
	for y in range(d.map.size()):
		var zeile := String(d.map[y])
		for x in range(zeile.length()):
			var f := Vector2i(x, y)
			if f == ausser or zeile.substr(x, 1) != "." or not GebaeudeBeute.eintrag_bei(d, f).is_empty() or not GebaeudeMoebel.objekt_bei(d, f).is_empty() or not GebaeudeDeko.eintrag_bei(d, f).is_empty():
				continue
			var hat_wand := GebaeudeBeute.wand_blick(d, f) != ""
			if modus == "wand" and not hat_wand:
				continue
			if modus == "ohne_wand" and hat_wand:
				continue
			return f
	return OHNE


func _pruefe(name: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FEHLER", name])
	if not ok:
		_fails += 1
