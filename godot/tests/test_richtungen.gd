extends SceneTree
## Prüft die Zuordnung der Bewegungsrichtung zu den acht Blickrichtungen der Figuren.
var _fails := 0


func _init() -> void:
	_check(FigurRichtung.name(Vector2(1, 0)) == "rechts", "nach rechts: rechts")
	_check(FigurRichtung.name(Vector2(-1, 0)) == "links", "nach links: links")
	_check(FigurRichtung.name(Vector2(0, 1)) == "vorn", "zum Betrachter: vorn")
	_check(FigurRichtung.name(Vector2(0, -1)) == "hinten", "vom Betrachter weg: hinten")
	_check(FigurRichtung.name(Vector2(1, 1).normalized()) == "rechts_vorn", "schräg rechts vorn")
	_check(FigurRichtung.name(Vector2(-1, 1).normalized()) == "links_vorn", "schräg links vorn")
	_check(FigurRichtung.name(Vector2(-1, -1).normalized()) == "links_hinten", "schräg links hinten")
	_check(FigurRichtung.name(Vector2(1, -1).normalized()) == "rechts_hinten", "schräg rechts hinten")
	_check(FigurRichtung.bild_pfad("gibt_es_nicht", "stehen", Vector2(1, 0)) == "", "fehlendes Bild: kein Pfad, alte Anzeige greift")
	_check(FigurRichtung.wartepose(0.5) == "idle", "Wache: am Anfang Normalhaltung")
	_check(FigurRichtung.wartepose(4.0) == "arbeit", "Wache: nach drei Sekunden Gürtel-Haltung")
	_check(FigurRichtung.wartepose(6.5) == "idle", "Wache: der Zyklus beginnt nach sechs Sekunden neu")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
