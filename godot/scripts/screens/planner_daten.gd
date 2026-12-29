class_name PlannerDaten
extends Control
## Planer, Grundlage: Zustand, Auswahllisten, Texte und Hilfen, Layout-Bausteine.

var main: Node

var args: Dictionary = {}

var target: Dictionary

var plans := {}

var _grid: GridView

var _gantt: Gantt
var _zeit_reihe: HBoxContainer  # untere Reihe mit der Zeitleiste
var _status: Statuszeile          # Kennzahlen des Plans in der Werkzeugzeile
var _problem_orte := {}            # Fehlertext -> [Personen-Id, Schritt, Zeit] für den Sprung dorthin
var _warnungen: Array = []        # Warnzeilen der letzten Vorschau, stehen unter jeder Meldung
var _kanban: HBoxContainer       # Kanban-Ansicht der Schritte (Umschalter zur Zeitleiste)
var _zeit_btn: Button
var _phasen_btn: Button

var _preview: RichTextLabel


var _options := {}

var _checklist: VBoxContainer
var _ausruestung: Ausruestung


var _intel_label: Label

var _res: Dictionary = {}

var _labels := {}

var _playing := false

var _play_until := -1.0  # beim Abspielen einer neuen Aktion: bei dieser Sekunde anhalten

var _speed := 2.0

var _playhead := 0.0

var _play_btn: Button

var _speed_btn: Button

var _slider: HSlider

var _time_lbl: Label

var _active := ""          # ausgewählte Person im Team


const CREW_COL := GridView.COLORS

const LOUD_HINT_DB := 5.5  # ab diesem Lärm erklärt der Hinweis „Lärm“ (über dem Gehen)

const LEFT_W := 400  # schmal: der Grundriss ist der wichtigste Bereich
const EINSCHUB_W := 390.0
const MELDUNG_W := 250.0  # Meldungen oben links auf dem Plan


const TEXT_MIN := 10  # kleinste Schriftgröße in Zeitleiste und Vorschau

const TEXT_MAX := 18

var _text_size := 13

var _timeline_col: Control
var _detail_btn: Button          # öffnet den Bearbeitungsdialog des ausgewählten Schritts
var _etagen_knoepfe: Array = []  # je Etage ein Knopf, der letzte zeigt alle
var _etage_markiert := -1
var _liste: Schrittliste         # Schritte der gewählten Person neben dem Grundriss
var _zeilen_je_person: Dictionary = {}  # crew id -> Array aus {i, text, fehler}
var _labels_voll := {}           # volle Texte der Schritte, für den Tooltip der Zeitleiste
var _sel := {}                   # ausgewählter Schritt: {"id": Person, "i": Index im Plan}

## Etagen des Ziels (leer = eine Etage).
func _floor_list() -> Array:
	return target.get("floors", [])

## Etage eines Feldes (Zeile der Karte). "" wenn das Ziel keine Etagen hat.
func _floor_name_at_row(y: float) -> String:
	for fl in _floor_list():
		if y >= float(fl.rows[0]) and y < float(fl.rows[1]):
			return Texte.t(str(fl.name))
	return ""

## Etage einer Person: an ihrer Stelle im Ablauf (Abspielmarke), sonst am Start.
func _crew_floor(id: String) -> String:
	if _floor_list().is_empty():
		return ""
	var y := -1.0
	var frames: Array = _res.get("frames", [])
	if not frames.is_empty():
		var f := _interp_frame(frames, _playhead)
		if f.has("crew") and f.crew.has(id):
			y = float(f.crew[id][1]) / float(Sim.SUB)
	if y < 0.0:
		for c in Game.team:
			if c.id == id and c.has("start"):
				y = float(Sim._v2i(c.start).y)
	return _floor_name_at_row(y)

func _legend_row(col: Color, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var swatch := ColorRect.new()
	swatch.color = col
	swatch.custom_minimum_size = Vector2(14, 10)
	h.add_child(swatch)
	h.add_child(_l(text, 12, Color(0.8, 0.84, 0.9)))
	return h

## Legendenzeile für ein Schlosszeichen.
func _legend_schloss(zustand: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.add_child(SchlossZeichen.new(zustand))
	h.add_child(_l(Texte.t("plan.leg_schloss_" + zustand), 12, Color(0.8, 0.84, 0.9)))
	return h

## Setzt die Schriftgröße für Schaltflächen, Eingaben und Auswahlfelder unterhalb von node.
func _shrink_text(node: Node, size: int) -> void:
	for c in node.get_children():
		if c is Button or c is LineEdit or c is OptionButton or c is Label or c is CheckBox:
			c.add_theme_font_size_override("font_size", size)
		_shrink_text(c, size)

## Karte mit einheitlichem Stil; optional mit Titel.
func _card(content: Control, title := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.card_style())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	if title != "":
		v.add_child(_l(title.to_upper(), 11, Color(0.89, 0.71, 0.35)))
	v.add_child(content)
	return p

func _l(t: String, size := 14, col := Color(0.92, 0.9, 0.85)) -> Label:
	## Einzeilige Beschriftung ohne Umbruch.
	var lbl := UI.label(t, size, col)
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	return lbl

func _w(t: String, size := 14, col := Color(0.92, 0.9, 0.85)) -> Label:
	## Mehrzeilige Beschriftung, darf umbrechen.
	return UI.label(t, size, col)

# ---------------------------------------------------------------- Daten
func _build_options() -> void:
	var points: Array = []
	for id in target.points:
		points.append([GameData.name_von(id), id])
	points.sort_custom(func(x, y): return x[0] < y[0])
	var tools: Array = []
	for tid in GameData.TOOLS:
		if Game.tools_owned.has(tid):
			tools.append([Texte.t(GameData.TOOLS[tid].name), tid])
	var doors: Array = []
	for d in target.doors:
		doors.append([Texte.t(d.name), d.id])
	if target.has("panel"):
		doors.append([Texte.t(target.panel.name), target.panel.id])
	for l in target.loot:
		doors.append([Texte.t(l.name), l.id])
	var loot: Array = []
	for l in target.loot:
		loot.append([Texte.t(l.name), l.id])
	var flags: Array = []
	for f in GameData.FLAGS:
		flags.append([GameData.FLAG_NAMES[f], f])
	var guards: Array = []
	for g in target.guards:
		guards.append([Texte.t(g.name), g.id])
	_options = {"points": points, "tools": tools, "doors": doors, "loot": loot, "flags": flags, "guards": guards}

## Ist die Anlage im Plan abgeschaltet (Elektroset auf das Panel)?
func _alarm_aus_im_plan() -> bool:
	for pid in plans:
		for a in plans[pid]:
			if a.t == "TOOL" and a.get("tool", "") == "bypass" and a.get("on", "") == target.panel.id:
				return true
	return false

## Gesicherte Objekte der Alarmanlage mit Anzeigenamen (Türen direkt, Vitrinen über den Beutenamen).
func _gesichert_namen(t: Dictionary) -> String:
	var namen: Array = []
	for g in t.get("gesichert", []):
		namen.append(Texte.t(GameData.name_von(str(g))))
	return ", ".join(namen) if namen.size() > 0 else Texte.t("plan.alarm_keine")

## Jede neue Aktion merken, damit man sie wieder zurücknehmen kann (Original: Escape = RemLastAction).
var _history: Array = []
var _notizwand: Notizwand
var _zeit_kopf: Button  # Kopfzeile des Zeitplans
var _links: Einschub  # Karten zum Vorbereiten
var _einschub: Einschub  # Schritte, Hinweise, Person
var _meldung: Label  # kurze Rückmeldung über dem Grundriss
var _person_lbl: Label
var _schrittzahl := 0  # alle geplanten Schritte: beim ersten geht der Einschub auf
var _ablage: PopupPanel  # Speichern und Laden
var _wissen_box: VBoxContainer  # die Zeilen der Ortskarte, die vom Wissen abhängen
var _zeit_lbl: Label
var _vorhaben_lbl: Label
var _stand_lbl: Label  # offen, planbar oder ausführbar

## Letzte Aktion zurücknehmen. Die Zeit springt an den Anfang dieser Aktion zurück.
func _has_call_car(id: String) -> bool:
	for a in plans.get(id, []):
		if a.t == "CALL_CAR":
			return true
	return false

var _plan_name: LineEdit

var _saved_opt: OptionButton
var _car_opt: OptionButton
var _car_ids: Array = []  # Wagen-IDs in der Reihenfolge von _car_opt; "" = kein Wagen

func _saved_for_target() -> Array:
	return Game.saved_plans.get(target.id, [])

## Jede Einbrecherin muss den Plan am Fluchtwagen beenden.
func all_at_car() -> bool:
	for c in Game.team:
		var pl: Array = plans[c.id]
		if pl.is_empty() or not (pl[-1].t == "MOVE" and pl[-1].get("to", "") == "fluchtwagen"):
			return false
	return not Game.team.is_empty()

func _crew_name(id: String) -> String:
	for c in Game.team:
		if c.id == id:
			return c.name
	return id

var _problems: Array = []  # Aktionen, die in der Vorschau nicht ausgeführt werden können

## Alle Schritte der Simulation als eine zeitlich sortierte Liste. Grundlage für die Schrittlisten und die Zeitleiste:
## jede Ansicht liest nur diese Liste, die Texte entstehen an einer Stelle.
func _schritte(res: Dictionary) -> Array:
	var out: Array = []
	for c in Game.team:
		var plan: Array = plans[c.id]
		for seg in res.get("segments", {}).get(c.id, []):
			var idx := int(seg.i)
			var act: Dictionary = plan[idx] if idx < plan.size() else {"t": seg.t}
			var text := _describe(act)
			var braucht := _vorbedingung(act)
			if braucht != "":
				text += "  ·  " + Texte.t("plan.braucht") % Texte.t("ms." + braucht)
			out.append({"id": c.id, "i": idx, "who": c.name.split(" ")[0], "start": float(seg.start), "end": float(seg.end), "text": text, "ergebnis": str(seg.get("msg", "")), "fehler": str(seg.get("fail", "")), "phase": _phase(act)})
	out.sort_custom(func(a, b): return a.start < b.start)
	return out

## Vorbedingung, die das Spiel vorgibt: wer ins Gebäude geht, braucht die offene Haupttür.
## Wird nur angezeigt, wenn der Plan die Tür überhaupt öffnet.
func _vorbedingung(a: Dictionary) -> String:
	if str(a.get("t", "")) != "MOVE" or a.has("fine"):
		return ""
	var zelle := Vector2i(-1, -1)
	if a.has("cell"):
		zelle = Vector2i(int(a.cell[0]), int(a.cell[1]))
	elif target.points.has(str(a.get("to", ""))):
		zelle = Sim._v2i(target.points[a.to])
	if zelle.x < 0 or zelle.y < 0 or zelle.y >= target.map.size():
		return ""
	if String(target.map[zelle.y]).substr(zelle.x, 1) != "." or _ist_draussen(zelle):
		return ""
	return "tuer_offen" if _tuer_wird_geoeffnet() else ""

func _tuer_wird_geoeffnet() -> bool:
	for id in plans:
		for a in plans[id]:
			if str(a.get("t", "")) == "OPEN" and str(a.get("on", "")) == "eingangstuer":
				return true
	return false

## Phase eines Schritts für das Kanban: Eingang, Innen, Beute oder Flucht.
## Eingang = Weg nach außen, Tür und Schloss; Beute = Mitnehmen; Flucht = Wagen rufen und einsteigen.
const PHASEN := ["eingang", "innen", "beute", "flucht"]

func _phase(a: Dictionary) -> String:
	match str(a.get("t", "")):
		"TAKE":
			return "beute"
		"WARTE_AUF":
			return "eingang" if a.get("ms", "") == "tuer_offen" else "innen"
		"CALL_CAR":
			return "flucht"
		"MOVE":
			if a.get("board", false) or a.get("to", "") == "fluchtwagen":
				return "flucht"
			if a.get("to", "") == "aussen_eingang" or a.get("on", "") == "eingangstuer":
				return "eingang"
			return "innen"
		"TOOL", "OPEN", "CLOSE":
			return "eingang" if a.get("on", "") == "eingangstuer" else "innen"
	return "innen"

func _describe(a: Dictionary) -> String:
	match a.t:
		"MOVE":
			var ort := _ort_name(a)
			return Texte.t("res.geh_nach") % ort if ort != "" else Texte.t("res.geht_ort") % _lage(_zielfeld(a))
		"TOOL":
			return Texte.t("res.werkzeug_an") % [Texte.t(GameData.TOOLS[a.tool].name), Texte.t(GameData.name_von(a.on))]
		"OPEN":
			return Texte.t("plan.oeffnen_obj") % Texte.t(GameData.name_von(a.on))
		"CLOSE":
			return Texte.t("plan.schliessen_obj") % Texte.t(GameData.name_von(a.on))
		"TAKE":
			return Texte.t("plan.beute_nehmen")
		"WAIT":
			return Texte.t("plan.warten_s") % int(a.sec)
		"WARTE_AUF":
			return Texte.t("plan.warte_auf") % Texte.t("ms." + str(a.ms))
		"POSTEN":
			return Texte.t("plan.posten_s") % int(a.sec)
		"TREPPE":
			return Texte.t("plan.treppe")
		"CALL_CAR":
			return Texte.t("plan.wagen_rufen")
		"NEUTRALIZE":
			return Texte.t("plan.wache_aus") % _guard_name(a.guard)
		"FLAG_SET":
			return Texte.t("plan.signal") % GameData.FLAG_NAMES.get(a.flag, a.flag)
		_:
			return Texte.t("plan.warte_signal")

# ---------------------------------------------------------------- Aktionen
func _default_action(kind: String) -> Dictionary:
	match kind:
		"MOVE":
			return {"t": "MOVE", "to": _ort_vorschlag()}
		"TOOL":
			return {"t": "TOOL", "tool": _first_tool(), "on": _tuer_vorschlag()}
		"TAKE":
			return {"t": "TAKE", "loot": target.loot[0].id if not target.loot.is_empty() else ""}
		"OPEN":
			return {"t": "OPEN", "on": _tuer_vorschlag()}
		"WAIT":
			return {"t": "WAIT", "sec": 5.0}
		"POSTEN":
			return {"t": "POSTEN", "sec": GameData.POSTEN_DAUER_S}
		"NEUTRALIZE":
			return {"t": "NEUTRALIZE", "guard": target.guards[0].id if not target.guards.is_empty() else ""}
		"CALL_CAR":
			return {"t": "CALL_CAR"}
		"FLAG_SET":
			return {"t": "FLAG_SET", "flag": "tuer"}
		_:
			return {"t": "FLAG_WAIT", "flag": "tuer"}

## Vorschläge passen zum gewählten Ziel: erster Ort (außer dem Wagen), erste Tür.
func _ort_vorschlag() -> String:
	if target.points.has("aussen_eingang"):
		return "aussen_eingang"
	for k in target.points:
		if k != "fluchtwagen":
			return k
	return ""


func _tuer_vorschlag() -> String:
	return target.doors[0].id if not target.doors.is_empty() else ""


func _first_tool() -> String:
	for tid in GameData.TOOLS:
		if Game.tools_owned.has(tid):
			return tid
	return "lockpick"

func _config() -> Dictionary:
	var team: Array = []
	for c in Game.team:
		team.append(c)
	var skill := float(Game.driver.get("skills", {}).get("FAHREN", 85))
	var car: Dictionary = GameData.car_now(Game.car_id, skill)  # gewähltes Fahrzeug (gemietet oder gekauft)
	# Eintrittskarte: liegt vor, wenn der Informant für dieses Ziel gesprochen wurde
	var karte := Game.kennt(str(target.id), "besonderheit")
	return {"target": target, "team": team, "plans": plans, "car": car, "karte": karte}

## Werkzeugdauer je Person: Dauer und Fähigkeit, die sie dafür mitbringt.
func _duration_lines(res: Dictionary) -> Array:
	var out: Array = []
	var segs: Dictionary = res.get("segments", {})
	for c in Game.team:
		var parts: Array = []
		for seg in segs.get(c.id, []):
			if str(seg.t) != "TOOL" or str(seg.fail) != "" or float(seg.dur) <= 0.0:
				continue
			var a: Dictionary = plans[c.id][int(seg.i)]
			var tool: Dictionary = GameData.TOOLS[a.tool]
			var skill_name := Texte.t(GameData.TOOL_SKILL_KEY.get(tool.type, "skill.technik"))
			parts.append("%s: %s s (%s %d)" % [_describe(a), ("%.1f" % float(seg.dur)).replace(".", "," if Texte.sprache == "de" else "."), skill_name, int(seg.skill)])
		if not parts.is_empty():
			out.append("[color=gray]%s:[/color] %s" % [c.name.split(" ")[0], " · ".join(parts)])
	if out.is_empty():
		return out
	out.insert(0, Texte.t("plan.dauer_je_person"))
	return out

func _status_text(s: String) -> String:
	match s:
		"ENTKOMMEN":
			return Texte.t("status.entkommen")
		"ENTKOMMEN_HEISS":
			return Texte.t("status.entkommen_heiss")
		"GEFASST":
			return Texte.t("status.festgenommen")
		_:
			return Texte.t("status.abbruch")

## Möglichkeiten an einer Tür oder Vitrine, abhängig vom Zustand am Ende der Planung
## (Original: verschlossen -> entriegeln oder aufbrechen; entriegelt -> öffnen; offen -> Beute nehmen).
func _object_entries(cell: Vector2i) -> Array:
	var out: Array = []
	var st: Dictionary = _res.get("states", {}).get("%d,%d" % [cell.x, cell.y], {}) if _res != null else {}
	if st.is_empty():
		return out
	var nm: String = str(st.get("id", ""))
	var what := Texte.t("plan.leg_tuer") if st.kind == "door" else str(st.get("word", Texte.t("obj.vitrine")))
	# Crosscheck wie im Original: Objekt nur in Blickrichtung der Person erreichbar (plGetObjectsList)
	var stand := _stand_after(_active)
	# Nahe heißt: benachbartes Feld UND innerhalb der Reichweite der Simulation (sonst liegt die Person am Feldrand zu weit weg)
	var nahe := absi(stand.cell.x - cell.x) + absi(stand.cell.y - cell.y) == 1 and _in_reichweite(stand, cell)
	if not nahe:
		# Nicht daneben: die Aktionen werden trotzdem angeboten, die Person geht vorher neben das Objekt
		var nb := _neighbor_of(cell, stand.cell)
		if nb == Vector2i(-1, -1):
			out.append(["%s: zu weit weg" % Texte.t(GameData.name_von(nm)), {}, false])
			return out
		var aktionen := _aktionen_nahe(cell, st, nm, what)
		for e in aktionen:
			if bool(e[2]) and not (e[1] as Dictionary).is_empty():
				(e[1] as Dictionary)["approach"] = [nb.x, nb.y]
				e[0] = Texte.t("plan.vorher_neben") % e[0]
		out.append_array(aktionen)
		return out
	out.append_array(_aktionen_nahe(cell, st, nm, what))
	return out

## Aktionen für ein Objekt, wenn die Person daneben steht (Schloss, Öffnen, Beute, Schließen).
func _aktionen_nahe(cell: Vector2i, st: Dictionary, nm: String, what: String) -> Array:
	var out: Array = []
	if st.locked:
		# Alle Werkzeuge für Schlösser, die man besitzt (Original: Werkzeugliste am Objekt)
		var any := false
		for tid in GameData.TOOLS:
			var t: Dictionary = GameData.TOOLS[tid]
			# Schaufenster: nur Glasschneider; Türen und Vitrinen: Schloss-Werkzeuge
			var needs := str(st.get("needs", "schloss"))
			if t.obj != needs or not Game.tools_owned.has(tid):
				continue
			any = true
			var how := Texte.t("plan.aufbrechen") if t.destroys else Texte.t("plan.entriegeln")
			var obj := float(st.get("cplx" if t.type in ["TECH", "ELECTRONICS"] else "res", 0.0))
			var secs := Sim.tool_secs(t, _skill_von(_active, str(t.type)), obj)
			out.append(["%s %s: %s%s" % [what, how, Texte.t(t.name), _dauer_text(secs)], {"t": "TOOL", "tool": tid, "on": nm}, true])
		if not any:
			out.append([Texte.t("plan.kein_passendes_werkzeug") % what, {}, false])
	elif not st.open:
		out.append([Texte.t("plan.von_hand") % what, {"t": "OPEN", "on": nm}, true])
	elif st.kind == "door" and not st.get("destroyed", false):
		out.append([Texte.t("plan.tuer_schliessen") % what, {"t": "CLOSE", "on": nm}, true])
	if st.kind == "case":
		var lid := ""
		for l in target.loot:
			if l.id == nm:
				lid = l.id
		var kg := 0.0
		for l in target.loot:
			if l.id == nm:
				kg = float(l.weight)
		var anzeige := Texte.t(GameData.name_von(nm))
		var beschriftung := Texte.t("plan.beute_erst_oeffnen") % anzeige
		if st.open:
			beschriftung = Texte.t("plan.beute_nehmen_kg") % [anzeige, kg] if _beute_bekannt() else Texte.t("plan.beute_nehmen_ohne_kg") % anzeige
		out.append([beschriftung, {"t": "TAKE", "loot": lid}, bool(st.open)])
	return out

## Symbol zu einer Aktion im Menü.
func _menu_icon(a: Dictionary) -> Texture2D:
	var name := ""
	match a.get("t", ""):
		"MOVE":
			name = "walk"
		"OPEN", "CLOSE":
			name = "open"
		"TAKE":
			name = "take"
		"NEUTRALIZE":
			name = "guard"
		"TOOL":
			match a.get("tool", ""):
				"lockpick", "schlosstecher", "bohrmaschine":
					name = "lockpick"
				"crowbar", "hammer", "axt", "glasschneider":
					name = "crowbar"
				"bypass":
					name = "alarm"
				"chloroform":
					name = "guard"
				_:
					name = "unlock"
		"CALL_CAR":
			name = "car"
		"WAIT", "WARTE_AUF":
			name = "wait"
	return UI.icon(name) if name != "" else null

## Wo die Person nach ihrem bisherigen Plan steht und wohin sie blickt: aus der Simulation (Endstand).
func _stand_after(id: String) -> Dictionary:
	var ends: Dictionary = _res.get("crew_end", {}) if _res != null else {}
	if ends.has(id):
		var e: Dictionary = ends[id]
		var fein := Vector2(float(e.fine[0]), float(e.fine[1])) if e.has("fine") else Sim.center(Vector2i(int(e.cell[0]), int(e.cell[1])))
		return {"cell": Vector2i(int(e.cell[0]), int(e.cell[1])), "fine": fein, "face": Vector2i(int(e.face[0]), int(e.face[1]))}
	return {"cell": Sim._v2i(target.points.fluchtwagen), "fine": Sim.center(Sim._v2i(target.points.fluchtwagen)), "face": Vector2i(0, 1)}

## Zu viel Gewicht für den gewählten Fluchtwagen (kg). Nur mit allen Informationen (Umsehen und Informant) rechenbar,
## sonst 0; dann gibt es nur den allgemeinen Hinweis, siehe _koennte_zuladung.
func _zuladung_luecke() -> float:
	if Game.car_id == "" or not alles_bekannt():
		return 0.0
	return maxf(0.0, _beute_gewicht() - float(GameData.CARS[Game.car_id].zuladung))

## Traglast des Teams: zählt alle im Team. Ein Fahrer steht nur dann im Team, wenn er auch einbricht (Haken „auch einbrechen“).
func _traglast_team() -> float:
	var summe := 0.0
	for c in Game.team:
		summe += GameData.tragkraft_kg(c.skills)
	return summe

## Fähigkeit einer Person (ohne Eintrag zählt 1, wie in der Simulation).
func _skill_von(id: String, typ: String) -> float:
	for c in Game.team:
		if c.id == id:
			return float(c.skills.get(typ, 1))
	if not Game.driver.is_empty() and Game.driver.get("id", "") == id:
		return float(Game.driver.get("skills", {}).get(typ, 1))
	return 1.0

## Laufzeit zum Ziel: Weglänge in Feldern, eine Person geht ein Feld pro Sekunde (wie in der Simulation).
## Nichts, wenn es keinen Weg gibt (die Aktion ist dann ohnehin gesperrt).
func _weg_text(act: Dictionary) -> String:
	var von: Vector2i = _stand_after(_active).cell
	var ziel := Vector2i(-1, -1)
	if act.has("fine"):
		ziel = Sim.cell_of(Vector2(float(act.fine[0]), float(act.fine[1])))
	elif act.has("cell"):
		ziel = Vector2i(int(act.cell[0]), int(act.cell[1]))
	if ziel.x < 0:
		return ""
	if ziel == von:
		return _dauer_text(0.0)
	var weg := Sim.plan_route(target, von, ziel)
	if weg.is_empty():
		return ""
	return _dauer_text(float(weg.size()) / Sim.WALK)

## Dauer im Menü: „ · ca. 12 s“ hinter dem Eintrag, damit man nach Zeit entscheiden kann.
func _dauer_text(secs: float) -> String:
	return Texte.t("plan.dauer") % maxi(1, roundi(secs))

## Gesamtgewicht der Beute ohne Dekoobjekte.
func _beute_gewicht() -> float:
	var summe := 0.0
	for l in target.loot:
		if not l.get("leer", false):
			summe += float(l.weight)
	return summe

## Würde die stärkste nicht eingesetzte Einbrecherin oder der Einbrecher die Lücke schließen?
func _zweite_person_reicht() -> bool:
	var beste := 0.0
	for c in GameData.CREW:
		if c.get("driver", false):
			continue
		var im_team := false
		for m in Game.team:
			if m.id == c.id:
				im_team = true
		if not im_team:
			beste = maxf(beste, GameData.tragkraft_kg(c.get("skills", {})))
	return _traglast_team() + beste >= _beute_gewicht()

## Ohne Umsehen kennt die Planung das Gewicht der Beute nicht. Erst mit Umsehen gibt es Gewicht und Warnung.
func _beute_bekannt() -> bool:
	return Game.kennt(target.id, "tag") or bool(Game.gelernt.get(target.id, false))

## Positiv: so viel kg Beute bleibt liegen, weil das Team nicht alles tragen kann. Null, wenn es passt, kein Team gewählt ist oder das Gewicht unbekannt ist.
func _traglast_luecke() -> float:
	if Game.team.is_empty() or not _beute_bekannt():
		return 0.0
	return maxf(0.0, _beute_gewicht() - _traglast_team())

## Ohne alle Informationen: die Zuladung könnte zu klein sein. Der Hinweis nennt keine Zahlen.
func _koennte_zuladung() -> bool:
	return Game.car_id != "" and not alles_bekannt()

## Mehr Personen im Team als Sitze im Fluchtwagen: die Planung lässt sich damit nicht ausführen.
func _sitze_zu_klein() -> bool:
	return Game.car_id != "" and Game.team.size() > int(GameData.CARS[Game.car_id].sitze)

## Umsehen und Informant liegen vor.
func alles_bekannt() -> bool:
	return Game.offen(target.id).is_empty()

## Wie die Simulation: die Person erreicht ein Objekt nur innerhalb etwa eines Feldes von seiner Mitte.
func _in_reichweite(stand: Dictionary, cell: Vector2i) -> bool:
	var d: Vector2 = (Sim.center(cell) - stand.fine) / float(Sim.SUB)
	return absf(d.x) + absf(d.y) <= 1.05

func _walkable(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.y >= target.map.size() or c.x >= String(target.map[0]).length():
		return false
	var t := String(target.map[c.y]).substr(c.x, 1)
	if not (t == "o" or t == "."):
		return false
	# Vitrinen blockieren den Weg (Original: Gegenstand mit Kollision)
	for l in target.loot:
		if Sim._v2i(l.pos) == c:
			return false
	return true

## Ein begehbares Feld orthogonal neben dem Objekt, möglichst nahe an der Person.
func _neighbor_of(cell: Vector2i, from: Vector2i) -> Vector2i:
	# Erst Nachbarn ohne geschlossene Tür auf dem Weg, sonst (wenn keiner frei ist) der nächste
	var best := Vector2i(-1, -1)
	var best_frei := Vector2i(-1, -1)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var c: Vector2i = cell + d
		if not _walkable(c):
			continue
		var naeher := best == Vector2i(-1, -1) or absi(c.x - from.x) + absi(c.y - from.y) < absi(best.x - from.x) + absi(best.y - from.y)
		if naeher:
			best = c
		if _tuer_im_weg(c) == "" and (best_frei == Vector2i(-1, -1) or absi(c.x - from.x) + absi(c.y - from.y) < absi(best_frei.x - from.x) + absi(best_frei.y - from.y)):
			best_frei = c
	return best_frei if best_frei != Vector2i(-1, -1) else best

## Die erste verschlossene oder geschlossene Tür auf dem Weg von der Person zum Feld (leer, wenn keine). Der Weg
## darf durch Türen laufen, die der Plan erst öffnet; deshalb zählt der Stand am Ende des bisherigen Plans.
func _tuer_im_weg(ziel: Vector2i) -> String:
	var start: Vector2i = _stand_after(_active).cell
	if start == ziel:
		return ""
	# plan_route arbeitet in Unterfeldern: die Mitten der beiden Felder. Nur ein Unterfeld mit Tür zählt,
	# denn die Wand reicht oft nur über die halbe Feldtiefe (der Weg draußen läuft am Rest vorbei).
	for f in Sim.plan_route(target, Sim.center_i(start), Sim.center_i(ziel)):
		if Sim.plan_tile(target, f) != "D":
			continue
		var c := Vector2i(floori(f.x / float(Sim.SUB)), floori(f.y / float(Sim.SUB)))
		var st: Dictionary = _res.get("states", {}).get("%d,%d" % [c.x, c.y], {}) if _res != null else {}
		if str(st.get("kind", "")) == "door" and (st.get("locked", false) or not st.get("open", false)):
			return str(st.get("id", ""))
	return ""

## Name eines benannten Ortes an einer Zelle, sonst die Koordinaten.
## Kurzer Text für den Balken in der Zeitleiste. Der volle Text steht im Tooltip.
func _kurz(a: Dictionary) -> String:
	match str(a.get("t", "")):
		"MOVE":
			if a.get("board", false) or a.get("to", "") == "fluchtwagen":
				return "→ " + Texte.t("kurz.wagen")
			# Am Balken die kurze Lage („draußen“, „bei …“); den genauen Namen nennen Tooltip und Liste
			var feld := Sim._v2i(target.points[a.to]) if a.has("to") else _zielfeld(a)
			return "→ " + _lage(feld)
		"TOOL":
			return Texte.t("kurz.schloss")
		"OPEN":
			return Texte.t("kurz.oeffnen")
		"CLOSE":
			return Texte.t("kurz.schliessen")
		"TAKE":
			return Texte.t("kurz.beute")
		"CALL_CAR":
			return Texte.t("kurz.wagen")
		"WAIT":
			return Texte.t("kurz.warten")
		"WARTE_AUF":
			return Texte.t("kurz.warten")
	return _describe(a)

func _name_at(cell) -> String:
	var v := Sim._v2i(cell)
	for k in target.points:
		if Sim._v2i(target.points[k]) == v:
			return GameData.name_von(k)
	return ""

func _fmt(n: int) -> String:
	return GameData.geld(n)

func _guard_name(id: String) -> String:
	for g in target.guards:
		if g.id == id:
			return Texte.t(g.name)
	return id

## Name des Ziels, wenn es ein benannter Punkt ist (leer: ein bloßes Feld).
func _ort_name(a: Dictionary) -> String:
	if a.has("fine"):
		var punkt := _point_label(Vector2i(int(a.fine[0]), int(a.fine[1])))
		return Texte.t(punkt) if punkt != "" else ""
	if a.has("cell"):
		var feld := _name_at(a.cell)
		return Texte.t(feld) if feld != "" else ""
	return Texte.t(GameData.name_von(str(a.get("to", "?"))))

func _zielfeld(a: Dictionary) -> Vector2i:
	if a.has("fine"):
		return Vector2i(floori(a.fine[0] / float(Sim.SUB)), floori(a.fine[1] / float(Sim.SUB)))
	return Sim._v2i(a.cell)

## Außerhalb der Mauern: auch der Vorplatz zählt, obwohl er im Plan wie Fußboden aussieht.
func _ist_draussen(feld: Vector2i) -> bool:
	var zeilen: Array = target.map
	if feld.y < 0 or feld.y >= zeilen.size() or feld.x < 0 or feld.x >= str(zeilen[feld.y]).length():
		return true
	var eingang := Sim._v2i(target.points.get("aussen_eingang", [-1, -1]))
	return str(zeilen[feld.y])[feld.x] == "o" or Regeln.aussenbereich(zeilen, eingang).has(feld)

## Wo ein unbenanntes Feld liegt, in Worten: draußen, bei einer Tür oder Beute, sonst die Etage.
func _lage(feld: Vector2i) -> String:
	if _ist_draussen(feld):
		return Texte.t("ort.draussen")
	var nahe: Array = []
	for d in target.doors:
		if target.points.has(d.id):
			nahe.append([Sim._v2i(target.points[d.id]), d.name])
	for l in target.loot:
		if not bool(l.get("leer", false)):  # Dekoobjekte sind für den Spieler kein Orientierungspunkt
			nahe.append([Sim._v2i(l.pos), l.name])
	for n in nahe:
		if maxi(absi(n[0].x - feld.x), absi(n[0].y - feld.y)) <= 1:
			return Texte.t("ort.bei") % Texte.t(n[1])
	var etage := _floor_name_at_row(float(feld.y))
	return Texte.t("ort.etage") % etage if etage != "" else Texte.t("ort.drinnen")

## Klick auf den Grundriss: Person geht dorthin oder Menü zum Gegenstand.
var _menu: PopupMenu
## Leiste oben im Planer: zeigt den nächsten Einführungsschritt oder einen gerade offenen Hinweis.
var _banner: PanelContainer
var _banner_lbl: Label
var _banner_btn: Button
var _banner_hinweis := ""  # Text eines offenen Hinweises (hat Vorrang vor dem Einführungsschritt)

func _baue_banner() -> PanelContainer:
	_banner = PanelContainer.new()
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_banner.add_child(box)
	_banner_lbl = _l("", 14, Color(0.97, 0.9, 0.7))
	_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_banner_lbl)
	_banner_btn = UI.button("", _banner_druck, 200)
	box.add_child(_banner_btn)
	_banner_aktualisieren()
	return _banner

## Zeigt den offenen Hinweis, sonst den nächsten Schritt der Einführung, sonst nichts.
func _banner_aktualisieren() -> void:
	if _banner == null:
		return
	if _banner_hinweis != "":
		_banner_lbl.text = _banner_hinweis
		_banner_btn.text = Texte.t("hint.verstanden")
		_banner.visible = true
		return
	var schritt := Game.einfuehrung_naechster()
	_banner.visible = schritt != ""
	if schritt != "":
		_banner_lbl.text = Texte.t("einf." + schritt)
		_banner_btn.text = Texte.t("einf.weiter") if GameData.EINFUEHRUNG_AUSF.has(schritt) else Texte.t("einf.ueberspringen")

## Knopf der Leiste: Hinweis schließen, Erklärung weiter, sonst die Einführung für dieses Spiel abschalten.
func _banner_druck() -> void:
	var schritt := Game.einfuehrung_naechster()
	if _banner_hinweis != "":
		_banner_hinweis = ""
	elif GameData.EINFUEHRUNG_AUSF.has(schritt):
		Game.hints_seen["einf_" + schritt] = true
	else:
		Game.hints_seen["einf_aus"] = true
	_banner_aktualisieren()

var _menu_entries: Array = []

var _click_fine := Vector2i(-1, -1)

## Name eines Ortes in der Nähe eines Unterfeldes, sonst die Position in Feldern.
func _point_label(f: Vector2i) -> String:
	var sb := float(Sim.SUB)
	for k in target.points:
		if Vector2(Sim.center(Sim._v2i(target.points[k]))).distance_to(Vector2(f)) <= sb:
			return GameData.name_von(k)
	return ""

## Zwischen zwei Sekundenbildern: Positionen gleiten gleichmäßig (Laufbewegung).
func _interp_frame(frames: Array, t: float) -> Dictionary:
	var fidx := t / Sim.SNAP
	var idx := clampi(int(floor(fidx)), 0, frames.size() - 1)
	var nxt := mini(idx + 1, frames.size() - 1)
	# Zwischen zwei Momentaufnahmen (0,1 s) gleitet die Position: bei 1,5 m/s sind das 15 cm, also kein Sprung und kein Sprung durch Wände
	var frac := fidx - float(idx)
	var a: Dictionary = frames[idx]
	var b: Dictionary = frames[nxt]
	var out := a.duplicate(false)
	# Die Laufanimation folgt der Abspielzeit, nicht der 0,1-s-Momentaufnahme: sonst ruckelt die Beinbewegung
	out.t = t
	out.crew = {}
	for id in a.crew:
		var ca: Array = a.crew[id]
		var cb: Array = b.crew.get(id, ca)
		var p := Vector2(ca[0], ca[1]).lerp(Vector2(cb[0], cb[1]), frac)
		var c := ca.duplicate()
		c[0] = p.x
		c[1] = p.y
		out.crew[id] = c
	return out
