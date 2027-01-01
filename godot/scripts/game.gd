extends Node
## Globaler Spielzustand (Autoload "Game").

const START_MONEY := 12000
const START_HOUR := 19.0

var money := START_MONEY
var day := 1
var hour := START_HOUR
var heat := 0.0
const HEAT_ABBAU_PRO_TAG := 10.0
var wissen := {}         # target_id -> bekannte Erkenntnisse (GameData.ERKENNTNISSE)
var argwohn := {}        # target_id -> Argwohn durch Beobachten
# target_id -> true: Beutegewichte sind nach einem Durchlauf bekannt. Gespeichert; alte Stände ohne Eintrag bleiben leer.
var gelernt := {}
var beute := []  # Beute in der Tasche, noch nicht verkauft: je {"id", "value", "kat"}
var car_gelernt := {}  # Fahrzeug-ID -> true, sobald ein Einbruch mit diesem Wagen gelaufen ist (Auffälligkeit bekannt)
var erloes := 0  # Summe aller Verkäufe beim Hehler: nur echtes Geld zählt für den Rang
## Woher die Informationen stammen: target_id -> {"look": 0..2 (Umsehen), "inf": bool (Informant)}
var haft := {}  # Person-ID -> Tag, ab dem sie wieder frei ist (Sitzung, nicht gespeichert)
var ausfuehrung_cfg := {}  # gültige Planung für die Ausführung (leer: nichts bereit, nur zur Laufzeit)
var tools_owned := {}    # tool_id -> true
var gear_owned := {}     # gear_id -> true
var cars_owned := {}     # car_id -> true (gekaufte Fahrzeuge)
var car_id := ""         # gewähltes Fahrzeug für den nächsten Einbruch (leer = keins; Miete im Autoverleih, Kauf im Autohaus)
# Auswahl in der Organisation (Team, Einbrechen, Kleidung). Bleibt erhalten, wenn man zwischendurch die Stadt oder den Laden besucht.
var org_selected := {}
var org_burgle := {}
var kleidung := {}  # Person -> gewählte Stücke, bleibt über Teamwechsel erhalten
var team: Array = []     # [{id, name, skills, start, gear}]
var driver: Dictionary = {}  # gewählter Fahrer (Pflicht)
var roster := {}          # id -> aktuelle Fähigkeiten (wachsen mit Erfolgen)
var stufe := {}           # Ziel -> Sicherungsstufe (steigt nach jedem Erfolg)
var target_id := "kiosk"  # gewähltes Ziel
var unlocked := {"kiosk": true}  # Ziele, die spielbar sind
var last_result: Dictionary = {}
var game_over := false
var game_over_reason := ""  # "fahndung" oder "pleite" (leer = läuft)

var _music: AudioStreamPlayer
var _music_name := ""


func _input(event: InputEvent) -> void:
	# F11 wechselt zwischen Fenster und Vollbild
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		toggle_fullscreen()


func toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _ready() -> void:
	_music = AudioStreamPlayer.new()
	add_child(_music)
	load_settings()
	# Ältere Spielstände (vor Version 3) gibt es nicht mehr: die alten Dateien werden entfernt
	for n in range(1, 4):
		var v = _read_save(slot_path(n))
		if v != null and int(v.get("version", 1)) < SAVE_VERSION:
			loesche_slot(n)
	reset()


const SLOTS := 3  # Speicherplätze
const SAVE_VERSION := 6  # 6 = Hilfe-Stufe Ausführlich. 5 = Beute als Textschlüssel. Ältere Stände werden gelöscht.
var last_error := ""  # verständliche Meldung für den Spieler (leer = keine)
var slot := 1  # aktueller Speicherplatz (1 bis 3)
const LAST_SLOT_KEY := "letzter_platz"
## Gespeicherte Planungen je Ziel: Ziel-Id -> Liste von {name, team, plans}
var saved_plans := {}


## Spielstand speichern (in der Stadt, zwischen den Einbrüchen). Fehler werden still übergangen.
## Hinweis, wenn das Geld für die Kosten eines Einbruchs nicht reicht. Leer, wenn es reicht.
## Verkaufen bringt Geld (Beute, Wagen, Werkzeuge), darauf verweist der Hinweis.
func geldhinweis(kosten: int) -> String:
	if money >= kosten:
		return ""
	return Texte.t("geld.zu_knapp") % [kosten, money]

func save_game() -> void:
	var data := {
		"money": money, "day": day, "hour": hour, "heat": heat,
		"wissen": wissen, "argwohn": argwohn, "gelernt": gelernt, "beute": beute, "erloes": erloes, "car_gelernt": car_gelernt, "tools_owned": tools_owned, "gear_owned": gear_owned,
		"cars_owned": cars_owned, "car_id": car_id,
		"team": team, "driver": driver, "roster": roster, "stufe": stufe,
		"target_id": target_id, "unlocked": unlocked, "game_over": game_over,
		"saved_plans": saved_plans, "hints_seen": hints_seen, "hints_enabled": hints_enabled, "hilfe_ausfuehrlich": hilfe_ausfuehrlich, "journal": journal, "game_over_reason": game_over_reason,
		"version": SAVE_VERSION,
	}
	# Sicherungskopie vor dem Überschreiben: der vorige Stand bleibt als .bak erhalten
	var p := slot_path(slot)
	if FileAccess.file_exists(p):
		DirAccess.copy_absolute(p, p + ".bak")
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
	_remember_slot()


func slot_path(n: int) -> String:
	return "user://einbruch_spielstand_%d.json" % n


func has_save(n: int = -1) -> bool:
	var k := slot if n < 0 else n
	return FileAccess.file_exists(slot_path(k))


## Übersicht eines Platzes für die Auswahl: leer oder Tag, Geld, Einbrüche.
func slot_info(n: int) -> Dictionary:
	if not has_save(n):
		return {"leer": true}
	var f := FileAccess.open(slot_path(n), FileAccess.READ)
	if f == null:
		return {"leer": true}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"leer": true, "defekt": true}
	return {"leer": false, "tag": int(parsed.get("day", 1)), "geld": int(parsed.get("money", 0)), "einbrueche": (parsed.get("journal", []) as Array).size(), "pleite": str(parsed.get("game_over_reason", ""))}


## Ein Platz löschen (mit Sicherungskopie).
func delete_slot(n: int) -> void:
	var p := slot_path(n)
	if FileAccess.file_exists(p):
		DirAccess.copy_absolute(p, p + ".bak")
		DirAccess.remove_absolute(p)


## Den zuletzt benutzten Platz merken (für „Fortsetzen“).
func _remember_slot() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("spiel", LAST_SLOT_KEY, slot)
	cfg.save(SETTINGS_PATH)


func last_slot() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		return clampi(int(cfg.get_value("spiel", LAST_SLOT_KEY, 1)), 1, SLOTS)
	return 1


## Spielstand laden. Gibt false zurück, wenn keiner da ist oder er nicht lesbar ist.
func load_game(n: int = -1) -> bool:
	if n > 0:
		slot = n
	last_error = ""
	if not has_save():
		return false
	var parsed = _read_save(slot_path(slot))
	if parsed == null:
		# Beschädigt: die Sicherung (.bak) versuchen
		var bak = _read_save(slot_path(slot) + ".bak")
		if bak == null:
			last_error = Texte.t("game.beschaedigt_ohne_sicherung") % slot
			return false
		DirAccess.copy_absolute(slot_path(slot) + ".bak", slot_path(slot))
		parsed = bak
		last_error = Texte.t("game.wiederhergestellt") % slot
	var v := int(parsed.get("version", 1))
	if v > SAVE_VERSION:
		last_error = Texte.t("game.neuere_version") % slot
		return false
	if v < SAVE_VERSION:
		# Älterer Stand: wird gelöscht, nicht umgeschrieben
		loesche_slot(slot)
		last_error = Texte.t("game.alt_geloescht") % slot
		return false
	_apply_save(parsed)
	return true


## Einen Platz samt Sicherung löschen.
func loesche_slot(n: int) -> void:
	for p in [slot_path(n), slot_path(n) + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Lesen einer Spielstand-Datei. null, wenn sie fehlt, nicht lesbar oder kein Spielstand ist.
func _read_save(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return parsed


func _apply_save(parsed: Dictionary) -> void:
	money = int(parsed.get("money", START_MONEY))
	day = int(parsed.get("day", 1))
	hour = float(parsed.get("hour", START_HOUR))
	heat = float(parsed.get("heat", 0.0))
	gelernt = parsed.get("gelernt", {})
	beute = parsed.get("beute", [])
	erloes = int(parsed.get("erloes", 0))
	car_gelernt = parsed.get("car_gelernt", {})
	_uebernimm_ermittlung(parsed)
	tools_owned = parsed.get("tools_owned", {})
	gear_owned = parsed.get("gear_owned", {"none": true})
	cars_owned = parsed.get("cars_owned", {})
	car_id = str(parsed.get("car_id", ""))
	ausfuehrung_cfg = {}
	team = parsed.get("team", [])
	kleidung = {}
	driver = parsed.get("driver", {})
	roster = parsed.get("roster", roster)
	stufe = parsed.get("stufe", {"kiosk": 0})
	target_id = str(parsed.get("target_id", "kiosk"))
	if not GameData.TARGETS.has(target_id):  # das gespeicherte Ziel gibt es nicht mehr
		target_id = "kiosk"
	unlocked = parsed.get("unlocked", {"kiosk": true})
	_schalte_naechste_frei()
	game_over = bool(parsed.get("game_over", false))
	saved_plans = parsed.get("saved_plans", {})
	hints_seen = parsed.get("hints_seen", {})
	hints_enabled = bool(parsed.get("hints_enabled", true))
	hilfe_ausfuehrlich = bool(parsed.get("hilfe_ausfuehrlich", false))
	journal = parsed.get("journal", [])
	game_over_reason = str(parsed.get("game_over_reason", ""))
	# Ältere Stände wurden als pleite gesperrt, obwohl noch etwas zu verkaufen war
	if game_over_reason == "pleite" and not _zahlungsunfaehig():
		game_over = false
		game_over_reason = ""


## Entspricht das Team der Auswahl in der Organisation? Erst „Team bestätigen“ übernimmt sie.
func auswahl_uebernommen() -> bool:
	var fahrer := []
	var einbrecher := []
	var gewaehlt := 0
	for c in GameData.CREW:
		if not org_selected.get(c.id, false) or in_haft(c.id):
			continue
		gewaehlt += 1
		if c.get("driver", false):
			fahrer.append(c.id)
		if not c.get("driver", false) or org_burgle.get(c.id, false):
			einbrecher.append(c.id)
	return gewaehlt == 0 or (team.map(func(c): return c.id) == einbrecher and fahrer.has(driver.get("id", "")))


## Die Kleidung einer Person: die letzte Wahl, sonst die aus dem geladenen Team.
func kleidung_von(id: String) -> Array:
	if not kleidung.has(id):
		var alt := team.filter(func(c): return c.id == id)
		kleidung[id] = alt[0].get("gear", []).duplicate() if not alt.is_empty() else []
	return kleidung[id]


## Ist die Person gerade in Haft?
func in_haft(id: String) -> bool:
	return int(haft.get(id, 0)) > day


func reset() -> void:
	haft = {}
	saved_plans = {}
	money = START_MONEY
	day = 1
	hour = START_HOUR
	heat = 0.0
	wissen = {}
	argwohn = {}
	gelernt = {}
	beute = []
	erloes = 0
	car_gelernt = {}
	tools_owned = {}
	gear_owned = {"none": true}
	cars_owned = {}
	car_id = ""
	org_selected = {}
	org_burgle = {}
	kleidung = {}
	team = []
	driver = {}
	roster = {}
	for c in GameData.CREW:
		roster[c.id] = c.skills.duplicate(true)
	stufe = {"kiosk": 0}
	target_id = "kiosk"
	ausfuehrung_cfg = {}
	unlocked = {"kiosk": true}
	hints_seen = {}
	hints_enabled = true
	hilfe_ausfuehrlich = false
	journal = []
	last_result = {}
	game_over = false
	game_over_reason = ""


func clock_text() -> String:
	return "%02d:%02d" % [int(hour) % 24, int(fmod(hour, 1.0) * 60.0)]


func advance_hours(h: float) -> void:
	hour += h
	while hour >= 24.0:
		hour -= 24.0
		day += 1
		heat = maxf(0.0, heat - HEAT_ABBAU_PRO_TAG)  # Fahndungslevel klingt jeden Tag ab
		for t in argwohn:
			argwohn[t] = maxi(0, int(argwohn[t]) - GameData.ARGWOHN_ABBAU_PRO_TAG)


func skills_of(id: String) -> Dictionary:
	if roster.has(id):
		return roster[id]
	return {}


## Hinweise: jeder Hinweis erscheint nur einmal. Gibt true zurück, wenn er jetzt gezeigt werden soll.
var hints_seen := {}
var hints_enabled := true  # Schalter im Lexikon: aus = keine Hinweise mehr
var hilfe_ausfuehrlich := false  # beim Start gewählt: zusätzliche Erklärungen in der Einführung


func hint_once(id: String) -> bool:
	if not hints_enabled or hints_seen.has(id):
		return false
	hints_seen[id] = true
	return true


## Aktuellen Stand auf einen Platz speichern (aus der Spielleiste). Der alte Stand bleibt als Sicherung.
func save_to_slot(n: int) -> void:
	slot = n
	save_game()


## Neues Spiel auf einem Platz: der Platz wird überschrieben (Bestätigung kommt vorher vom Bildschirm).
## Die Hinweise-Wahl kommt beim Start, lässt sich aber später im Lexikon und in den Optionen ändern.
func new_game_in_slot(n: int, hinweise := true, ausfuehrlich := false) -> void:
	slot = n
	reset()
	hints_enabled = hinweise
	hilfe_ausfuehrlich = hinweise and ausfuehrlich
	save_game()


## Nächster offener Schritt der Einführung, "" wenn keine Hinweise sind, übersprungen wurde oder alles erledigt ist.
## Nächster Erste-Schritt-Hinweis in der Stadt, leer wenn keiner mehr offen ist oder Hinweise aus sind.
func stadt_schritt() -> String:
	if not hints_enabled or hints_seen.has("stadt_aus"):
		return ""
	for s in GameData.STADT_EINFUEHRUNG:
		if not hints_seen.has("stadt_" + s):
			return s
	return ""


func einfuehrung_naechster() -> String:
	if not hints_enabled or hints_seen.has("einf_aus"):
		return ""
	var schritte: Array = GameData.EINFUEHRUNG.duplicate()
	if hilfe_ausfuehrlich:
		schritte.append_array(GameData.EINFUEHRUNG_AUSF)
	for s in schritte:
		if not hints_seen.has("einf_" + s):
			return s
	return ""

## Alle Hinweise wieder zeigen (Lexikon).
func hints_reset() -> void:
	hints_seen = {}
	save_game()


func stufe_of(target_id: String) -> int:
	return int(stufe.get(target_id, 0))


## Jedes gelungene Gebäude schaltet das nächste der Reihenfolge frei (auch in älteren Ständen nachgeholt).
func _schalte_naechste_frei() -> void:
	for i in range(GameData.ORDER.size() - 1):
		if stufe_of(GameData.ORDER[i]) > 0:
			unlocked[GameData.ORDER[i + 1]] = true


## Das nächste Gebäude nach einem Erfolg: das erste freigeschaltete, das noch nicht gelungen ist.
## Gibt es keines mehr, bleibt das zuletzt gewählte Ziel.
func naechstes_gebaeude() -> String:
	for id in GameData.ORDER:
		if unlocked.get(id, false) and stufe_of(id) == 0:
			return id
	return target_id


## Ob die Erkenntnis über das Gebäude bekannt ist.
func kennt(target_id: String, erkenntnis: String) -> bool:
	return erkenntnis in wissen.get(target_id, [])


## Die noch offenen Fragen zum Gebäude.
func offen(target_id: String) -> Array:
	return GameData.ERKENNTNISSE.filter(func(e): return not kennt(target_id, e))


func _lerne(target_id: String, erkenntnisse: Array) -> void:
	var bekannt: Array = wissen.get(target_id, [])
	for e in erkenntnisse:
		if not e in bekannt:
			bekannt.append(e)
	wissen[target_id] = bekannt


## Einmal beobachten: deckt die gefragte Erkenntnis auf, kostet Zeit und erhöht den Argwohn. Wer zu oft da ist, fällt
## auf, dann steigt die Fahndung. false, wenn man das so nicht (mehr) erfährt; das kostet nichts.
func beobachte(target_id: String, erkenntnis: String) -> bool:
	if kennt(target_id, erkenntnis) or erkenntnis == "informant":
		return false
	_lerne(target_id, [erkenntnis])
	advance_hours(GameData.BEOBACHTEN_STUNDEN)
	argwohn[target_id] = mini(int(argwohn.get(target_id, 0)) + 1, GameData.ARGWOHN_GRENZE)
	if aufgefallen(target_id):
		heat = clampf(heat + GameData.ARGWOHN_FAHNDUNG, 0.0, 100.0)
		if heat >= 100.0:
			_end_game("fahndung")
	return true


func aufgefallen(target_id: String) -> bool:
	return int(argwohn.get(target_id, 0)) >= GameData.ARGWOHN_GRENZE


## Der Informant verrät gegen Geld, was nur er weiß.
func informant(target_id: String) -> void:
	money -= int(GameData.TARGETS[target_id].price_intel)
	_lerne(target_id, ["informant"])
	advance_hours(GameData.INFORMANT_STUNDEN)


## Setzt das Wissen auf eine Stufe: 0 nichts, 1 alles Beobachtbare, 2 alles. Für das Testfeld und die Tests.
func setze_ermittlung(target_id: String, stufe: int) -> void:
	wissen.erase(target_id)
	if stufe >= 1:
		_lerne(target_id, ["tag", "nacht"])
	if stufe >= 2:
		_lerne(target_id, ["informant"])


## Spielstände vor der Notizwand kennen nur "Umsehen" (0 bis 2) und "Informant"; daraus wird das Wissen.
func _uebernimm_ermittlung(parsed: Dictionary) -> void:
	argwohn = parsed.get("argwohn", {})
	wissen = parsed.get("wissen", {})
	if parsed.has("wissen"):
		return
	var alt: Dictionary = parsed.get("ermittlung_quelle", {})
	for t in GameData.TARGETS:
		var q: Dictionary = alt.get(t, {"look": parsed.get("intel", {}).get(t, 0), "inf": false})
		if int(q.get("look", 0)) >= 1:
			_lerne(t, ["tag"])
		if int(q.get("look", 0)) >= 2:
			_lerne(t, ["nacht"])
		if bool(q.get("inf", false)):
			_lerne(t, ["informant"])


## Stufe für Beutewerte: 0, solange die Beute nie beobachtet wurde, dann ungefähr, mit dem Informanten genau.
func wert_stufe(target_id: String) -> int:
	if not kennt(target_id, "tag"):
		return 0
	return 2 if kennt(target_id, "informant") else 1


## Stufe für die Angaben zu den Fähigkeiten in der Stadt: 2 mit dem genauen Wert vom Informanten, 1 mit irgendeinem Wissen.
func intel_level(target_id: String) -> int:
	if kennt(target_id, "informant"):
		return 2
	return 1 if not wissen.get(target_id, []).is_empty() else 0


## Anzahl erfolgreich abgeschlossener Gebäude (Stufe für Werkzeuge und Autos).
func stage() -> int:
	var n := 0
	for t in GameData.STUFEN_GEBAEUDE:
		if stufe_of(t) > 0:
			n += 1
	return n


## Lernen: Jede genutzte Fähigkeit wächst. Pro Erfolg 10 Punkte, verteilt nach
## Nutzung (wer eine Fähigkeit oft einsetzt, verbessert sie). Höchstens 100 je Fähigkeit.
func _grow(id: String, usage: Dictionary, points := 10) -> void:
	if not roster.has(id):
		return
	var sk: Dictionary = roster[id]
	# Nur Fähigkeiten, die die Person hat und die noch nicht am Maximum sind
	var cand := {}
	var total := 0
	for k in usage:
		if sk.has(k) and int(sk[k]) < GameData.SKILL_CAP and int(usage[k]) > 0:
			cand[k] = int(usage[k])
			total += int(usage[k])
	if total == 0:
		return
	var given := 0
	var top := ""
	for k in cand:
		var add := int(points * cand[k] / total)
		sk[k] = mini(GameData.SKILL_CAP, int(sk[k]) + add)
		given += add
		if top == "" or cand[k] > cand[top]:
			top = k
	# Rest (Rundung) an die meistgenutzte Fähigkeit
	var rest := points - given
	if rest > 0:
		sk[top] = mini(GameData.SKILL_CAP, int(sk[top]) + rest)


## Rückblick: jeder Einbruch wird im Journal festgehalten (neueste zuletzt, höchstens 200).
var journal: Array = []


func journal_add(res: Dictionary) -> void:
	var fails: Array = []
	for id in res.get("segments", {}):
		for sg in res.segments[id]:
			if str(sg.get("fail", "")) != "":
				fails.append(str(sg.fail))
	var alarm_src := str(res.get("alarm_source", ""))
	var driver_extra := 0
	if not driver.is_empty() and not team.any(func(c): return c.id == driver.get("id", "")):
		driver_extra = int(driver.get("fee", 0))
	var rent := int(GameData.car_now(car_id, 85.0).get("rent", 0))
	var cost := team_fee_total() + driver_extra + rent
	# Erlös des Einbruchs als Schätzung: das Geld kommt erst beim Verkauf der Beute, der Eintrag soll den Job trotzdem bewerten
	var payout_v := int(res.get("schaetzung", 0))
	journal.append({
		"tag": day, "stunde": hour, "ziel": Texte.t(GameData.TARGETS[target_id].name),
		"status": str(res.get("status", "")), "auszahlung": payout_v, "kosten": cost, "gewinn": payout_v - cost,
		"dauer": int(res.get("time", 0.0)), "beute": res.get("loot_taken", []), "fehler": fails.size(),
		"fehler_text": fails.slice(0, 3), "alarm": alarm_src,
	})
	while journal.size() > 200:
		journal.pop_front()
	# Telemetrie (nur wenn eingeschaltet): wo wurde abgebrochen, wie viele Personen, Ergebnis
	var last_act := ""
	for id in res.get("segments", {}):
		for sg in res.segments[id]:
			last_act = str(sg.get("t", ""))
	Telemetrie.record({"typ": "einbruch", "ziel": target_id, "stufe": stage(), "team": team.size() + (0 if driver.is_empty() or team.any(func(c): return c.id == driver.get("id", "")) else 1),
		"status": str(res.get("status", "")), "auszahlung": payout_v, "kosten": cost, "dauer": int(res.get("time", 0.0)),
		"alarm": alarm_src, "fehler": fails.size(), "letzte_aktion": last_act, "spitze_db": int(res.get("peak_loud", 0.0))})


## Ausführen geht nur mit einer Planung für das gewählte Ziel.
func ausfuehrung_bereit() -> bool:
	return not ausfuehrung_cfg.is_empty() and str(ausfuehrung_cfg.target.id) == target_id


func apply_result(res: Dictionary) -> void:
	ausfuehrung_cfg = {}  # ein Plan gilt für einen Durchgang, sonst liefe derselbe Einbruch mit vollen Schränken noch einmal
	journal_add(res)
	last_result = res
	# Der Durchlauf deckt die Gewichte der Beute dieses Ziels auf
	gelernt[target_id] = true
	if car_id != "":
		car_gelernt[car_id] = true
	for id in res.get("gefangen", []):
		haft[id] = day + GameData.HAFT_TAGE
	team = team.filter(func(c): return not in_haft(c.id))
	if not driver.is_empty() and in_haft(driver.id):
		driver = {}
	if str(res.get("status", "")).begins_with("ENTKOMMEN"):
		stufe[target_id] = stufe_of(target_id) + 1
		_schalte_naechste_frei()
		var used: Dictionary = res.get("used", {})
		for c in team:
			_grow(c.id, used.get(c.id, {}))
		if not driver.is_empty():
			_grow(driver.id, {"FAHREN": 1})
	beute.append_array(res.get("beute_mitgenommen", []))
	heat = clampf(heat + float(res.get("heat", 0.0)), 0.0, 100.0)
	if heat >= 100.0:
		_end_game("fahndung")
	advance_hours(float(res.get("time", 0.0)) / 3600.0 + 1.0)


## Verkauft ein Beutestück aus der Tasche beim gewählten Hehler. Gibt den Betrag zurück (0, wenn es das Stück nicht gibt).
func verkaufe(index: int, hehler: String) -> int:
	if index < 0 or index >= beute.size():
		return 0
	var stueck: Dictionary = beute[index]
	beute.remove_at(index)
	var betrag := GameData.auszahlung([[int(stueck.value), str(stueck.kat)]], hehler)
	money += betrag
	erloes += betrag
	return betrag


## Anzeige der Auffälligkeit eines Fahrzeugs: erst bekannt, wenn man schon einmal damit einen Einbruch gemacht hat
func auffaelligkeit_anzeige(cid: String) -> String:
	if not bool(car_gelernt.get(cid, false)):
		return Texte.t("auffaellig.unbekannt")
	return Texte.t("auffaellig.zeile") % Texte.t("auffaellig." + GameData.auffaelligkeit_stufe(float(GameData.CARS[cid].auffaelligkeit)))


func play_music(track: String) -> void:
	if track == _music_name:
		return
	# Ohne Audiogerät (Testlauf mit dem Dummy-Treiber) keine Wiedergabe: der Motor hielte den Stream beim Beenden fest
	if AudioServer.get_driver_name() == "Dummy":
		return
	_music_name = track
	var path := "res://audio/%s.ogg" % track
	if not ResourceLoader.exists(path):
		_music.stop()
		return
	var stream: AudioStream = load(path)
	# Ogg Vorbis: Schleife über die Import-Einstellung (loop) der Datei
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_music.stream = stream
	_music.play()


func team_fee_total() -> int:
	var total := 0
	for c in team:
		total += int(c.get("fee", 0))
	return total


## Honorare für Team und Fahrer plus Miete für den Fluchtwagen.
func einsatzkosten() -> int:
	var fahrer := 0
	if not driver.is_empty() and not team.any(func(c): return c.id == driver.get("id", "")):
		fahrer = int(driver.get("fee", 0))
	return team_fee_total() + fahrer + int(GameData.car_now(car_id, 85.0).get("rent", 0))


## Bezahlt wird erst beim Start der Ausführung, Planen und Abbrechen kosten nichts. Gibt false zurück, wenn das Geld fehlt.
func bezahle_einsatz() -> bool:
	if money < einsatzkosten():
		return false
	money -= einsatzkosten()
	return true


## Optionen des Spielers: eigene Datei, unabhängig vom Spielstand.
const SETTINGS_PATH := "user://einbruch_optionen.cfg"
var settings := {"music": 80, "text_size": 13, "fullscreen": false, "einfach": false}


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		settings.music = clampi(int(cfg.get_value("ton", "musik", 80)), 0, 100)
		settings.text_size = clampi(int(cfg.get_value("anzeige", "textgroesse", 13)), 10, 18)
		settings.fullscreen = bool(cfg.get_value("anzeige", "vollbild", false))
		settings.einfach = bool(cfg.get_value("anzeige", "einfach", false))
		hints_enabled = bool(cfg.get_value("hinweise", "an", true))
	apply_settings()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ton", "musik", settings.music)
	cfg.set_value("anzeige", "textgroesse", settings.text_size)
	cfg.set_value("anzeige", "vollbild", settings.fullscreen)
	cfg.set_value("anzeige", "einfach", bool(settings.get("einfach", false)))
	cfg.set_value("hinweise", "an", hints_enabled)
	cfg.save(SETTINGS_PATH)


## Einstellungen wirksam machen: Musik-Lautstärke und Vollbild.
func apply_settings() -> void:
	if _music != null:
		_music.volume_db = -80.0 if settings.music <= 0 else linear_to_db(float(settings.music) / 100.0) - 6.0
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


## Spielende: Fahndung zu hoch, oder Pleite (zu wenig Geld für einen Einbruch mit dem günstigsten Team).
func min_job_cost() -> int:
	var cheapest_crew := 999999
	var cheapest_driver := 999999
	for c in GameData.CREW:
		if c.get("driver", false):
			cheapest_driver = mini(cheapest_driver, int(c.fee))
		else:
			cheapest_crew = mini(cheapest_crew, int(c.fee))
	return cheapest_crew + cheapest_driver + int(GameData.CARS.limo.rent)


func check_pleite() -> void:
	if not game_over and _zahlungsunfaehig():
		_end_game("pleite")


func _zahlungsunfaehig() -> bool:
	return money + verkaufswert() < min_job_cost()


## Was sich noch zu Geld machen lässt: Beute beim besten Hehler; Werkzeug, Kleidung und Wagen zum Rückkaufwert.
func verkaufswert() -> int:
	var summe := 0
	for stueck in beute:
		var bestes := 0
		for hehler in GameData.HEHLER_ORDER:
			bestes = maxi(bestes, GameData.auszahlung([[int(stueck.value), str(stueck.kat)]], hehler))
		summe += bestes
	for tid in tools_owned:
		summe += GameData.rueckkauf(int(GameData.TOOLS[tid].price))
	for gid in gear_owned:
		summe += GameData.rueckkauf(int(GameData.GEAR[gid].price))
	for cid in cars_owned:
		summe += rueckkaufwert(cid)
	return summe


## Der Leihwagen gehört dir nicht und bringt nichts.
func rueckkaufwert(cid: String) -> int:
	return 0 if cid == "limo" else GameData.rueckkauf(int(GameData.CARS[cid].price))


func _end_game(reason: String) -> void:
	if game_over:
		return
	game_over = true
	game_over_reason = reason
	save_game()
