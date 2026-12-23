extends SceneTree
## Prüft Symbole, Schrift und Meilenstein-Zeilen der Zeitleiste: jede Aktionsart mit Farbe hat ein Symbol, unbekannte Arten keins.
## Aufruf: godot --headless --path . --script res://tests/test_gantt_symbole.gd
var _fails := 0


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		_fails += 1


func _init() -> void:
	for t in Gantt.COL.keys():
		_check(Gantt.symbol_fuer(t) != "", "Aktionsart %s hat ein Symbol" % t)
	_check(Gantt.symbol_fuer("TOOL") != Gantt.symbol_fuer("TAKE"), "Schloss und Beute sehen verschieden aus")
	_check(Gantt.symbol_fuer("MOVE") != Gantt.symbol_fuer("CALL_CAR"), "Gehen und Wagen sehen verschieden aus")
	_check(Gantt.symbol_fuer("WARTE_AUF") == Gantt.symbol_fuer("WAIT"), "Warten-Arten teilen das Symbol")
	_check(Gantt.symbol_fuer("OPEN") != "" and Gantt.symbol_fuer("OPEN") != Gantt.symbol_fuer("TOOL"), "Öffnen hat eigenes Symbol")
	_check(Gantt.symbol_fuer("GIBTS_NICHT") == "", "Unbekannte Art hat kein Symbol")
	for name in Gantt.SYMBOL_ORDER:
		_check(Texte.t(Gantt.SYMBOL_TEXT[name]) != Gantt.SYMBOL_TEXT[name], "Legende hat einen Text für %s" % name)
	_check(Gantt.schrift_fuer(11, 1.0) == 11, "Bei 1920 Breite bleibt die Schrift bei der Grundgröße")
	_check(Gantt.schrift_fuer(11, 0.711) >= 14, "Bei 1366 Breite wird die Schrift so groß, dass sie 10 px auf dem Bildschirm hat")
	_check(Gantt.schrift_fuer(18, 0.711) == 18, "Eine größere Grundschrift bleibt erhalten")
	_check(Gantt.text_zeigen(100.0, 80.0, true), "Passender Text wird gezeigt")
	_check(not Gantt.text_zeigen(40.0, 80.0, true), "Zu langer Text verschwindet, wenn ein Symbol da ist")
	_check(Gantt.text_zeigen(40.0, 80.0, false), "Ohne Symbol wird der Text gekürzt gezeigt")
	_check(not Gantt.text_zeigen(20.0, 10.0, false), "Zu schmaler Balken zeigt keinen Text")
	_check(Gantt.ms_zeilen([Vector2(0, 100), Vector2(20, 150), Vector2(200, 260)]) == [0, 1, 0], "Überlappende Meilensteine stehen in getrennten Zeilen")
	_check(Gantt.ms_zeilen([Vector2(0, 100), Vector2(104, 150)]) == [0, 1], "Zu knapper Abstand rückt in die nächste Zeile")
	_check(Gantt.ms_zeilen([]) == [], "Ohne Meilensteine keine Zeilen")
	print("Ergebnis: %s" % ("ok" if _fails == 0 else "%d Fehler" % _fails))
	quit(1 if _fails > 0 else 0)
