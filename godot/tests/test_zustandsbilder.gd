extends SceneTree
## Prüft die Zustandsbilder (Tür, Fenster, Vitrine, Tresor, Kasse): alle Dateien vorhanden und ladbar,
## jedes Ziel mit gültigem Fensterbild, Türbilder für alle Türen.
var _fails := 0

func _check(ok: bool, n: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + n)
	if not ok:
		_fails += 1

func _initialize() -> void:
	# Draufsicht für den Grundriss: je Zustand eine Datei
	for n in ["tuer_zu", "tuer_offen", "stahltuer_zu", "stahltuer_offen", "fenster_intakt", "fenster_zerbrochen", "tresor_zu", "tresor_offen", "kasse_zu", "kasse_offen", "vitrine_zu", "vitrine_offen"]:
		var p := "res://assets/objekte/zustand/2d/%s.png" % n
		_check(ResourceLoader.exists(p) and load(p) is Texture2D, "2D-Bild ladbar: %s" % n)
	# Jede Tür mit Draufsicht-Stamm hat beide Zustandsbilder
	for id in GameData.TUER_ZUSTAND_2D:
		for zustand in ["_zu", "_offen"]:
			var p := "res://assets/objekte/zustand/2d/%s%s.png" % [GameData.TUER_ZUSTAND_2D[id], zustand]
			_check(ResourceLoader.exists(p), "Draufsicht Tür %s: %s" % [id, p.get_file()])
	# 3D-Modelle für Tür und Fenster (Grab3D) sind vorhanden
	for p in [GameData.TUER_MODELL.pfad, GameData.FENSTER_MODELL.pfad]:
		_check(ResourceLoader.exists(p), "3D-Modell vorhanden: %s" % p.get_file())

	_pruefe_einheitlich()
	print("Ergebnis: %d Fehler" % _fails)
	quit(1 if _fails > 0 else 0)

## Tresor und Kasse: zu und offen stammen aus demselben Modell und zeigen dasselbe Objekt an derselben Stelle.
func _pruefe_einheitlich() -> void:
	for typ in ["tresor", "kasse"]:
		var modell := (load(GameData.MOEBEL_MODELL[typ].pfad) as PackedScene).instantiate()
		_check(modell.find_child("Zu", true, false) != null and modell.find_child("Offen", true, false) != null,
			"%s: Modell hat die Teile Zu und Offen" % typ)
		modell.free()
		var zu: Image = (load("res://assets/objekte/zustand/2d/%s_zu.png" % typ) as Texture2D).get_image()
		var offen: Image = (load("res://assets/objekte/zustand/2d/%s_offen.png" % typ) as Texture2D).get_image()
		_check(zu.get_size() == offen.get_size(), "%s: beide Bilder gleich groß" % typ)
		var deckend := 0
		var auch_offen := 0
		for y in range(0, zu.get_height(), 2):
			for x in range(0, zu.get_width(), 2):
				if zu.get_pixel(x, y).a > 0.9:
					deckend += 1
					auch_offen += 1 if offen.get_pixel(x, y).a > 0.9 else 0
		_check(deckend > 0 and auch_offen >= deckend * 0.9, "%s: der Körper sitzt in beiden Bildern gleich (%d von %d)" % [typ, auch_offen, deckend])
