extends SceneTree
## 3D-Möbelmodelle: jedes Modell im Eintrag MOEBEL_MODELL lädt, hat eine Ausdehnung und liegt im Projekt.
## Aufruf: godot --headless --path . --script res://tests/test_moebel_modelle.gd

var _fehler := 0


func _check(ok: bool, text: String) -> void:
	print("  %s   %s" % ["ok" if ok else "FAIL", text])
	if not ok:
		_fehler += 1


func _init() -> void:
	print("== Möbelmodelle laden ==")
	for typ in GameData.MOEBEL_MODELL:
		var eintrag: Dictionary = GameData.MOEBEL_MODELL[typ]
		var pfad: String = eintrag.pfad
		_check(ResourceLoader.exists(pfad), "%s: Datei vorhanden (%s)" % [typ, pfad])
		var szene := load(pfad) as PackedScene
		_check(szene != null, "%s: lädt als Szene" % typ)
		if szene == null:
			continue
		var modell := szene.instantiate() as Node3D
		root.add_child(modell)
		var groesse := Vector3.ZERO
		var netze := 0
		for m in modell.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			groesse = groesse.max(mi.get_aabb().size)
			netze += 1
		_check(netze > 0 and groesse.length() > 0.0, "%s: hat Gitter mit Ausdehnung (%d Gitter)" % [typ, netze])
		modell.queue_free()
		_check(eintrag.front in ["sued", "nord", "ost", "west"], "%s: Blickrichtung gesetzt (%s)" % [typ, eintrag.front])

	print("== Eine Quelle je Möbel ==")
	for typ in GameData.MOEBEL_MODELL:
		var quelle := str(GameData.MOEBEL_MODELL[typ].get("quelle", ""))
		var art := quelle.get_slice(":", 0)
		var wo := quelle.trim_prefix(art + ":")
		var belegt := (art == "polyhaven" and wo != "") or (art == "eigen" and FileAccess.file_exists("res://" + wo))
		_check(belegt, "%s: Quelle ist Poly Haven oder ein eigenes Blender-Skript (%s)" % [typ, quelle])
	for code in GameData.MOEBEL_TYP_FUER_CODE:
		_check(GameData.MOEBEL_MODELL.has(GameData.MOEBEL_TYP_FUER_CODE[code]), "Code %s: hat ein 3D-Modell" % code)
	for datei in DirAccess.get_files_at("res://assets/objekte/moebel"):
		if datei.ends_with(".glb"):
			_check(GameData.MOEBEL_MODELL.values().any(func(m): return m.pfad.get_file() == datei), "%s: kein Modell ohne Eintrag und Quelle" % datei)

	print("== Drehung nach Blickrichtung ==")
	var welt = load("res://scripts/screens/execution_welt.gd")
	var sued: float = welt._blick_winkel("sued")
	_check(absf(welt._blick_winkel("nord") - sued) == PI, "nord liegt gegenüber von sued")
	_check(absf(welt._blick_winkel("ost") - sued) == PI * 0.5 or absf(welt._blick_winkel("ost") - sued) == PI * 1.5, "ost ist um 90 Grad gegen sued gedreht")

	print("")
	print("Ergebnis: %d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)
