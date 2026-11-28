extends SceneTree
## Prüft die Zustandsbilder (Tür, Fenster, Vitrine, Safe): alle Dateien vorhanden und ladbar,
## jedes Ziel mit gültigem Fensterbild, Türbilder für alle Türen, Safe-Innenansicht vorhanden.
var _fails := 0

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

func _initialize() -> void:
	# Draufsicht für den Grundriss: je Zustand eine Datei
	for n in ["tuer_zu", "tuer_offen", "stahltuer_zu", "stahltuer_offen", "fenster_intakt", "fenster_zerbrochen", "safe_zu", "safe_offen", "vitrine_zu", "vitrine_offen"]:
		var p := "res://assets/objekte/zustand/2d/%s.png" % n
		_check(ResourceLoader.exists(p) and load(p) is Texture2D, "2D-Bild ladbar: %s" % n)
	# Jede Tür mit Draufsicht-Stamm hat beide Zustandsbilder
	for id in GameData.TUER_ZUSTAND_2D:
		for zustand in ["_zu", "_offen"]:
			var p := "res://assets/objekte/zustand/2d/%s%s.png" % [GameData.TUER_ZUSTAND_2D[id], zustand]
			_check(ResourceLoader.exists(p), "Draufsicht Tür %s: %s" % [id, p.get_file()])
	# Schrägansicht/Frontansicht für 3D
	for n in ["safe_offen", "fenster_sprossen", "fenster_milchglas", "fenster_bleiglas"]:
		var p := "res://assets/objekte/zustand/3d/%s.png" % n
		_check(ResourceLoader.exists(p) and load(p) is Texture2D, "3D-Bild ladbar: %s" % n)
	_check(ResourceLoader.exists(GameData.SAFE_OFFEN_BILD), "Safe-Innenansicht vorhanden")

	# Türbilder: alle Tür-IDs der Ziele haben ein Bild, und jede Datei existiert
	for id in GameData.TUER_BILD:
		_check(ResourceLoader.exists(GameData.TUER_BILD[id]), "Türbild vorhanden: %s" % id)
	for t in GameData.TARGETS.values():
		var tid := str(t.get("id", ""))
		for d in t.get("doors", []):
			# Schaufenster (kind "glas") sind Fenster im Grundriss und bekommen das Fensterbild
			if str(d.get("kind", "")) == "glas":
				continue
			_check(GameData.TUER_BILD.has(str(d.id)), "%s: Tür %s hat ein Bild" % [tid, d.id])

	# Fenster: jedes Ziel mit Fenster hat einen gültigen Schlüssel mit Datei
	for id in GameData.FENSTER_BILD:
		_check(ResourceLoader.exists(GameData.FENSTER_BILD[id]), "Fensterbild vorhanden: %s" % id)
	for t in GameData.TARGETS.values():
		if t.has("fenster"):
			var fid := str(t.fenster)
			_check(GameData.FENSTER_BILD.has(fid), "%s: Fensterbild gültig (%s)" % [str(t.get("id", "")), fid])

	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)
