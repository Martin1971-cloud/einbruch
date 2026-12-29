extends RefCounted
## Gemeinsame Einrichtung der 3D-Prüfskripte: Spielstand, Team, Einbruchsplan und Start der Ausführung.
## Die Skripte wählen Ziel und Plan selbst. Alles andere steht hier, damit eine Änderung an einer Stelle wirkt.
## Aufruf: const H := preload("res://tests/helfer_3d.gd")


## Frischer Spielstand mit Leihwagen. Das Ziel setzt der Aufrufer, bevor die Szene startet.
static func spiel_zuruecksetzen(wurzel: Node) -> Node:
	var G = wurzel.get_node("/root/Game")
	G.reset()
	G.car_id = "limo"  # Leihwagen im Autoverleih gemietet
	G.money = 30000  # Beispielteam kostet mehr als das Startkapital
	return G


## Hauptszene anlegen und auf den gewünschten Bildschirm gehen.
static func szene_starten(wurzel: Node, bildschirm: String) -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	wurzel.add_child(main)
	main.go(bildschirm)
	return main


## Teo (Einbrecher, mit Handschuhen und Turnschuhen) und Otto (Fahrer). Bestätigen macht der Aufrufer.
static func team_einstellen(org: Node, G: Node) -> void:
	for c in GameData.CREW:
		org._selected[c.id] = c.id in ["teo", "otto"]
		root.get_node("/root/Game").kleidung[c.id] = ["gloves", "sneakers"] if c.id == "teo" else []
	G.tools_owned["lockpick"] = true
	G.gear_owned["gloves"] = true
	G.gear_owned["sneakers"] = true
	org._burgle["otto"] = true
	org._build_people()
	org._refresh_summary()


## Einbruchsplan für Teo, Otto fährt nur.
static func plan_setzen(pl: Node, plan: Array) -> void:
	pl.plans["teo"] = plan.duplicate(true)
	if pl.plans.has("otto"):
		pl.plans["otto"] = [{"t": "MOVE", "to": "fluchtwagen", "board": true}]
	pl._on_changed()


## Ausführung nur mit einer gespeicherten Planung, wie im Spiel über das Auswahlfenster.
static func planung_speichern_und_starten(cur: Node) -> void:
	cur._save_plan()
	cur._run_execution()
