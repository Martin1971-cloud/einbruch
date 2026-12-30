class_name Gantt
extends Control
## Zeitleiste des Einbruchs: je Person eine Zeile mit abgerundeten Balken. Die Namensspalte ist zugleich die Teamliste,
## ein Klick auf den Namen wählt die Person (ihre Schritte stehen dann neben dem Grundriss).
## Zeigt Abspielmarke, Alarmzeitpunkt und die Polizei-Phase. Klick setzt die Zeit.

signal seek(t: float)
signal dropped(crew_id: String, kind: String)
signal bar_clicked(crew_id: String, index: int)
signal person_clicked(crew_id: String)

const ROW_H := 24.0  # schmalste Zeile je Person
const ROW_MAX := 56.0
const ZEILEN_H := 120.0  # mehr nehmen alle Zeilen zusammen nicht, dem Grundriss zuliebe
const ZWEIZEILIG_AB := 40.0  # ab dieser Zeilenhöhe nennt der Balken auch, woran gearbeitet wird
const LOUD_STD := 5.0  # Grundlautstärke einer Person (dB): darüber zeigt der Balken den Lärm
var text_size := 11  # Schriftgröße der Zeitleiste (vom Planer über A−/A+ gesteuert)
const MIN_SPANNE_S := 20.0
const KURZ_S := 120.0  # bis hier beschriftet das Lineal Sekunden
const LABEL_W_BASE := 154.0  # Breite der Namensspalte bei Standardschrift
const MIN_PX := 10.0  # kleinste Schrift auf dem Bildschirm in Pixeln: bei kleinen Fenstern wird die Schrift im Spielraum größer


## Breite der Namensspalte: wächst mit der Schrift, damit die Namen nicht abgeschnitten werden.
func _label_w() -> float:
	return LABEL_W_BASE * maxf(1.0, float(_schrift()) / 11.0)


## Schriftgröße im Spielraum: mindestens so groß, dass sie auf dem Bildschirm MIN_PX Pixel hat.
func _schrift() -> int:
	return schrift_fuer(text_size, get_viewport().get_final_transform().get_scale().x)


## Text am Balken: nur wenn genug Platz ist. Passt er nicht und gibt es ein Symbol, bleibt nur das Symbol;
## abgeschnittene Wörter lesen sich schlechter als gar kein Text (der volle Text steht im Tooltip).
static func text_zeigen(maxw: float, breite: float, hat_symbol: bool) -> bool:
	return maxw > 34.0 and (breite <= maxw or not hat_symbol)


static func schrift_fuer(basis: int, skala: float) -> int:
	return maxi(basis, ceili(MIN_PX / maxf(skala, 0.01)))
const RULER_H := 20.0
const MS_H := 18.0  # eine Zeile der Meilensteine über den Personenzeilen
const MS_D := 5.0  # halbe Größe der Raute eines Meilensteins
const MS_LUFT := 8.0  # Mindestabstand zwischen zwei Beschriftungen in derselben Zeile
const PAD := 8.0
const KLICK_PX := 12.0  # so breit ist auch der kürzeste Balken für die Maus
const STATUS_W_BASE := 130.0  # rechte Spalte: im Auto ab wann
## Farbe nach dem Zweck: Kräftig heißt „hier passiert etwas“, gedeckt heißt „nur unterwegs“ oder „nichts“. Die Töne sind
## auch bei Farbschwäche verschieden hell; Symbol und Wort stehen immer dabei. Kräftiges Rot bleibt dem Alarm vorbehalten.
const COL := {
	"gehen": Color("a9b8cc"),
	"zugang": Color("56b4e9"),
	"beute": Color("f0c33c"),
	"flucht": Color("c060a0"),
	"warten": Color("8a8578"),
	"wache": Color("d55e00"),
}
const THEMA := {
	"MOVE": "gehen", "TREPPE": "gehen", "TOOL": "zugang", "OPEN": "zugang", "CLOSE": "zugang", "TAKE": "beute",
	"CALL_CAR": "flucht", "WAIT": "warten", "WARTE_AUF": "warten", "POSTEN": "warten", "FLAG_SET": "warten",
	"FLAG_WAIT": "warten", "NEUTRALIZE": "wache",
}
const ALARM := Color(1.0, 0.35, 0.3)
const SYMBOL_W := 14.0  # Platz für das Symbol links im Balken
const FUSS_H := 18.0  # Platz unter den Personenzeilen für die Zeit an der Abspielmarke
const ROLL_H := 12.0  # Rollbalken darunter, nur bei vergrößerter Zeit
const ZOOM_SCHRITT := 1.25

var segments: Dictionary = {}   # crew id -> Array of {i, t, start, end}
var hervor := {}                 # {"id": Person, "i": Schritt}: der Balken, der über der Marke im Grundriss liegt
var labels: Dictionary
var labels_voll: Dictionary = {}     # crew id -> Array of Strings (Beschriftung je Aktion)
var zwei: Dictionary = {}       # crew id -> je Aktion [Tätigkeit, woran]
var crew: Array = []            # [{id, name, color}]
var max_time := 900.0
var alarm_time := -1.0
var playhead := 0.0
var gewaehlt := ""             # gewählte Person: ihre Zeile ist in der Personenfarbe hinterlegt
var status: Dictionary = {}    # crew id -> {text, color}
var person_tip := Callable()   # Tooltip am Namen: (crew id) -> String
var zoom := 1.0                # 1: der ganze Plan in der Breite
var ab := 0.0                  # Zeit am linken Rand
var rollbalken: HScrollBar
var alles_knopf: Button


func _init() -> void:
	custom_minimum_size = Vector2(560, _top() + ROW_MAX + PAD + FUSS_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_baue_zoom_knoepfe()
	_baue_rollbalken()


## −, + und „Alles“ in der freien Ecke über den Namen.
func _baue_zoom_knoepfe() -> void:
	var leiste := HBoxContainer.new()
	leiste.add_theme_constant_override("separation", 2)
	add_child(leiste)
	for eintrag in [["−", func() -> void: _zoome(1.0 / ZOOM_SCHRITT, _mitte())], ["+", func() -> void: _zoome(ZOOM_SCHRITT, _mitte())], [Texte.t("grid.alles"), alles_zeigen]]:
		var b := Button.new()
		b.text = eintrag[0]
		b.tooltip_text = Texte.t("gantt.zoom_tip")
		b.custom_minimum_size = Vector2(24, RULER_H)
		b.add_theme_font_size_override("font_size", 11)
		for zustand in ["normal", "hover", "pressed", "disabled", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(1, 1, 1, 0.16 if zustand == "hover" else 0.07)
			box.content_margin_left = 6
			box.content_margin_right = 6
			b.add_theme_stylebox_override(zustand, box)
		b.pressed.connect(eintrag[1])
		leiste.add_child(b)
		alles_knopf = b


func _baue_rollbalken() -> void:
	rollbalken = HScrollBar.new()
	rollbalken.visible = false
	rollbalken.value_changed.connect(func(v: float) -> void:
		ab = v
		queue_redraw())
	add_child(rollbalken)
	resized.connect(_stelle_rollbalken)


func _spanne() -> float:
	return max_time / zoom


func _mitte() -> float:
	return ab + _spanne() * 0.5


func _sichtbar(von: float, bis: float) -> bool:
	return bis >= ab and von <= ab + _spanne()


## Vergrößert oder verkleinert die Zeit; der Zeitpunkt fest bleibt an seiner Stelle. Kleinster Ausschnitt: MIN_SPANNE_S.
func _zoome(faktor: float, fest: float) -> void:
	var anteil := (fest - ab) / _spanne()
	zoom = clampf(zoom * faktor, 1.0, maxf(max_time / MIN_SPANNE_S, 1.0))
	_setze_ab(fest - anteil * _spanne())


func alles_zeigen() -> void:
	zoom = 1.0
	_setze_ab(0.0)


func _setze_ab(t: float) -> void:
	ab = clampf(t, 0.0, max_time - _spanne())
	var rollt := zoom > 1.001
	if rollbalken.visible != rollt:
		rollbalken.visible = rollt
		_mindesthoehe()
	rollbalken.max_value = max_time
	rollbalken.page = _spanne()
	rollbalken.set_value_no_signal(ab)
	_stelle_rollbalken()
	queue_redraw()


func _stelle_rollbalken() -> void:
	rollbalken.position = Vector2(_label_w(), size.y - ROLL_H)
	rollbalken.size = Vector2(_track_w(), ROLL_H)


func _fuss() -> float:
	return FUSS_H + (ROLL_H if rollbalken != null and rollbalken.visible else 0.0)


func set_data(p_segments: Dictionary, p_labels: Dictionary, p_crew: Array, p_max: float, p_alarm: float, p_voll: Dictionary = {}) -> void:
	segments = p_segments
	labels = p_labels
	labels_voll = p_voll
	crew = p_crew
	max_time = maxf(p_max, MIN_SPANNE_S)  # kurze Pläne nutzen die Breite, sonst sind die Balken winzig
	alarm_time = p_alarm
	_mindesthoehe()
	_zoome(1.0, ab)  # der Ausschnitt bleibt, solange er in den neuen Plan passt


func set_status(p_status: Dictionary) -> void:
	status = p_status
	queue_redraw()


func _mindesthoehe() -> void:
	custom_minimum_size = Vector2(560, _top() + minf(ZEILEN_H, ROW_MAX * maxi(crew.size(), 1)) + PAD + _fuss())


## Zeilenhöhe: wenige Personen bekommen hohe Zeilen, viele teilen sich ZEILEN_H.
func _rh() -> float:
	return clampf((size.y - _top() - PAD - _fuss()) / float(maxi(crew.size(), 1)), ROW_H, ROW_MAX)


func _row_y(i: int) -> float:
	return _top() + i * _rh()


## Oberkante der Personenzeilen: unter Zeitskala und Meilenstein-Zeilen.
func _top() -> float:
	return RULER_H + MS_H * _ms_reihen


## Meilensteine: Liste aus {t, text, color}. Sie stehen über den Personen; überlappende Beschriftungen rücken in weitere Zeilen.
var milestones: Array = []
var _ms_reihen := 1

func set_milestones(p_milestones: Array) -> void:
	milestones = p_milestones
	queue_redraw()


## Zeile je Bereich (x = Anfang, y = Ende, nach Anfang sortiert): die erste Zeile, in der er nichts überdeckt.
static func ms_zeilen(bereiche: Array) -> Array:
	var enden: Array = []
	var zeilen: Array = []
	for b in bereiche:
		var z := 0
		while z < enden.size() and b.x < enden[z] + MS_LUFT:
			z += 1
		if z == enden.size():
			enden.append(b.y)
		else:
			enden[z] = b.y
		zeilen.append(z)
	return zeilen


## Lage jedes Meilensteins: Raute (x), Textanfang (px), belegter Bereich und Zeile.
func _ms_lage() -> Array:
	var font := ThemeDB.fallback_font
	var lage: Array = []
	for m in milestones:
		if not _sichtbar(float(m.t), float(m.t)):
			continue
		var x := _x(float(m.t))
		var txt := "%s %s" % [Sim.clock(float(m.t)), m.text]
		var breite := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, _schrift()).x
		# Am rechten Rand schreibt die Beschriftung nach links, damit sie nicht aus dem Bild läuft
		var px := x - 8 - breite if x + 8 + breite > size.x else x + 8
		var bereich := Vector2(minf(x - MS_D, px), maxf(x + MS_D, px + breite))
		lage.append({"x": x, "px": px, "text": txt, "color": m.color, "bereich": bereich})
	lage.sort_custom(func(p, q): return p.bereich.x < q.bereich.x)
	var zeilen := ms_zeilen(lage.map(func(e): return e.bereich))
	for i in lage.size():
		lage[i]["zeile"] = zeilen[i]
	return lage


func _draw_milestones(lage: Array) -> void:
	var font := ThemeDB.fallback_font
	for m in lage:
		var mitte := RULER_H + MS_H * (float(m.zeile) + 0.5)
		var x: float = m.x
		draw_rect(Rect2(m.bereich.x - 2, mitte - MS_H * 0.5 + 1, m.bereich.y - m.bereich.x + 4, MS_H - 2), Color(0.05, 0.08, 0.14, 0.92))
		draw_colored_polygon(PackedVector2Array([Vector2(x, mitte - MS_D), Vector2(x + MS_D, mitte), Vector2(x, mitte + MS_D), Vector2(x - MS_D, mitte)]), m.color)
		draw_string(font, Vector2(m.px, mitte + 4), m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _schrift(), m.color)


## Zahl der Meilenstein-Zeilen übernehmen; die Mindesthöhe folgt nach dem Zeichnen.
func _ms_reihen_setzen(lage: Array) -> void:
	var reihen := 1
	for m in lage:
		reihen = maxi(reihen, int(m.zeile) + 1)
	if reihen != _ms_reihen:
		_ms_reihen = reihen
		_mindesthoehe.call_deferred()


func set_playhead(t: float) -> void:
	playhead = clampf(t, 0.0, max_time)
	# Vergrößert wandert der Ausschnitt mit, sobald die Marke ihn verlässt
	if zoom > 1.001 and (playhead < ab or playhead > ab + _spanne() * 0.95):
		_setze_ab(playhead - _spanne() * 0.1)
	queue_redraw()


func _status_w() -> float:
	return STATUS_W_BASE * maxf(1.0, float(_schrift()) / 11.0)


func _track_w() -> float:
	return maxf(size.x - _label_w() - _status_w() - PAD, 10.0)


func _x(t: float) -> float:
	return _label_w() + clampf((t - ab) / _spanne(), 0.0, 1.0) * _track_w()


func _zeit_bei(x: float) -> float:
	return clampf(ab + (x - _label_w()) / _track_w() * _spanne(), 0.0, max_time)


## Zeile, in der der Punkt liegt (-1: keine).
func _row_at(p: Vector2) -> int:
	for i in range(crew.size()):
		if p.y >= _row_y(i) and p.y < _row_y(i + 1):
			return i
	return -1


## Alle Schritte unter der Maus, der nächstliegende zuerst. Kurze Balken sind dafür mindestens KLICK_PX breit.
func _schritte_bei(p: Vector2) -> Array:
	var i := _row_at(p)
	if i < 0 or p.x < _label_w():
		return []
	var treffer: Array = []
	for sg in segments.get(crew[i].id, []):
		if not _sichtbar(float(sg.start), float(sg.end)):
			continue
		var x1 := _x(float(sg.start))
		var x2 := maxf(_x(float(sg.end)), x1 + 3.0)
		var zugabe := maxf(KLICK_PX - (x2 - x1), 0.0) * 0.5
		if p.x >= x1 - zugabe and p.x <= x2 + zugabe:
			treffer.append({"abstand": absf(p.x - (x1 + x2) * 0.5), "schritt": sg})
	treffer.sort_custom(func(a, b): return a.abstand < b.abstand)
	return treffer.map(func(t): return t.schritt)


## Schritt für einen Klick (-1: keiner). Liegen mehrere übereinander, wählt der nächste Klick den folgenden.
func _schritt_bei(p: Vector2) -> int:
	var alle := _schritte_bei(p)
	if alle.is_empty():
		return -1
	var i := _row_at(p)
	for n in alle.size():
		if crew[i].id == hervor.get("id", "") and int(alle[n].i) == int(hervor.get("i", -1)):
			return int(alle[(n + 1) % alle.size()].i)
	return int(alle[0].i)


## Mausrad: Zeit vergrößern um den Mauszeiger; mit Umschalttaste (oder seitlichem Rad) verschieben. true: verbraucht.
func _rad(mb: InputEventMouseButton) -> bool:
	var richtung := 0
	if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
		richtung = -1
	elif mb.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
		richtung = 1
	if richtung == 0 or not mb.pressed:
		return false
	if mb.shift_pressed or mb.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		_setze_ab(ab + richtung * _spanne() * 0.15)
	else:
		_zoome(ZOOM_SCHRITT if richtung < 0 else 1.0 / ZOOM_SCHRITT, _zeit_bei(mb.position.x))
	accept_event()
	return true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and _rad(event):
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var i := _row_at(event.position)
	var schritt := _schritt_bei(event.position)
	if schritt >= 0:
		bar_clicked.emit(crew[i].id, schritt)
	elif event.position.x < _label_w():
		if i >= 0:
			person_clicked.emit(crew[i].id)
	else:
		seek.emit(_zeit_bei(event.position.x))


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("type", "") == "aktion" and _row_at(at_position) >= 0


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var i := _row_at(at_position)
	if i >= 0:
		dropped.emit(crew[i].id, data.kind)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var lage := _ms_lage()
	_ms_reihen_setzen(lage)
	var top := _top()
	var bottom := _row_y(maxi(crew.size(), 1))
	_draw_spur(top, bottom)
	_draw_zeitlineal(top, bottom, font)
	_draw_zeilen(top, font)
	_draw_alarmmarke(top, bottom, font)
	_draw_abspielmarke(bottom, font)
	_draw_milestones(lage)  # nach der Abspielmarke, damit die Linie keine Beschriftung durchstreicht

# Hintergrund der Spur, dahinter die Polizei-Phase nach dem Alarm (schraffiert)
func _draw_spur(top: float, bottom: float) -> void:
	draw_rect(Rect2(_label_w(), top, _track_w(), bottom - top), Color(0.05, 0.08, 0.14, 0.9))
	if alarm_time >= 0.0:
		var x0 := _x(alarm_time)
		draw_rect(Rect2(x0, top, size.x - x0, bottom - top), Color(ALARM, 0.07))
		var pattern := Color(ALARM, 0.25)
		var x := x0
		while x < size.x:
			draw_line(Vector2(x, top), Vector2(x + 6, bottom), pattern, 1.0)
			x += 10.0

## Abstand der beschrifteten Striche: bei kurzen Plänen Sekunden, sonst zwei Minuten.
func _hauptstrich_s() -> int:
	if _spanne() > KURZ_S:
		return 120
	return 5 if _spanne() <= KURZ_S * 0.5 else 15

# Zeitlineal: Sekundenstriche, Minutenbeschriftung
func _draw_zeitlineal(top: float, bottom: float, font: Font) -> void:
	var t: float = 0.0
	while t <= max_time + 0.1:
		if not _sichtbar(t, t):
			t += _hauptstrich_s() if _spanne() <= KURZ_S else 30.0
			continue
		var x2 := _x(t)
		var major := int(t) % _hauptstrich_s() == 0
		var h := 8.0 if major else 4.0
		draw_line(Vector2(x2, RULER_H - h), Vector2(x2, RULER_H), Color(0.6, 0.66, 0.78, 0.8 if major else 0.4), 1.0)
		if major:
			draw_line(Vector2(x2, top), Vector2(x2, bottom), Color(1, 1, 1, 0.06), 1.0)
			draw_string(font, Vector2(x2 + 3, RULER_H - 9), Sim.clock(t), HORIZONTAL_ALIGNMENT_LEFT, -1, _schrift(), Color(0.7, 0.75, 0.84))
		t += _hauptstrich_s() if _spanne() <= KURZ_S else 30.0

# Eine Zeile je Person: Name, Farbpunkt und die Schritte als Balken
func _draw_zeilen(top: float, font: Font) -> void:
	for i in range(crew.size()):
		var c: Dictionary = crew[i]
		var y := _row_y(i)
		_draw_name(c, y, font)
		# Grundlinie für Leerlauf
		draw_line(Vector2(_label_w(), y + _rh() * 0.5), Vector2(size.x - PAD, y + _rh() * 0.5), Color(1, 1, 1, 0.07), 1.0)
		var segs: Array = segments.get(c.id, [])
		var labs: Array = labels.get(c.id, [])
		for s in segs:
			_draw_schritt(s, c, y, labs, font)

# Ein Schritt als Balken mit Lautstärke-Schild, Abhängigkeitskante und Beschriftung
func _draw_schritt(s: Dictionary, c: Dictionary, y: float, labs: Array, font: Font) -> void:
	if not _sichtbar(float(s.start), float(s.end)):
		return
	var x1 := _x(float(s.start))
	var x2b := _x(float(s.end))
	var w := maxf(x2b - x1, 3.0)
	var paare: Array = zwei.get(c.id, [])
	var paar: Array = paare[int(s.i)] if int(s.i) < paare.size() else ["", ""]
	var flucht: bool = paar.size() > 2  # der Weg zum Fluchtwagen gehört zur Flucht, nicht zum Gehen
	var col: Color = COL[thema(str(s.t), flucht)]
	var r := Rect2(x1 + 0.5, y + 5, w - 1.0, _rh() - 10)
	var hoch: bool = c.id == hervor.get("id", "") and int(s.i) == int(hervor.get("i", -1))
	if hoch:
		r = r.grow(2.0)
	_bar(r, col)
	if hoch:
		draw_rect(r.grow(1.0), Color(0.98, 0.85, 0.35), false, 2.0)
	# Lautstärke des Schrittes: kleines Schild oben links am Balken (auch bei kurzen Balken sichtbar)
	var db_b := float(s.get("loud", 0.0))
	if db_b > LOUD_STD + 0.5:
		var tag := "%d dB" % int(db_b)
		var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_rect(Rect2(x1 + 3, y + 1, tw + 8, 12), Color(0.85, 0.2, 0.15, 0.95))
		draw_string(font, Vector2(x1 + 7, y + 10), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1))
	var label: String = labs[int(s.i)] if int(s.i) < labs.size() else ""
	# Abhängigkeit: orange Kante links am Balken, auch wenn der Text abgeschnitten ist
	if label.contains(Texte.t("plan.braucht_kurz")):
		draw_rect(Rect2(x1, y + 3, 3.0, _rh() - 6), Color(1.0, 0.65, 0.2))
	# Das Symbol zeigt die Aktionsart auch dann, wenn der Text keinen Platz mehr hat
	var sym := "wagen" if flucht else symbol_fuer(str(s.t))
	var sym_w := SYMBOL_W if sym != "" and w >= SYMBOL_W + 8.0 else 0.0
	var dunkel := Color(0.08, 0.07, 0.1)
	if sym_w > 0.0:
		_zeichne_symbol(sym, Vector2(x1 + 4.0 + SYMBOL_W * 0.5, y + _rh() * 0.5), dunkel)
	var maxw := w - 12.0 - sym_w
	var links := x1 + 6.0 + sym_w
	if paar[1] != "" and _rh() >= ZWEIZEILIG_AB:
		_balkentext(paar[0], links, y + _rh() * 0.5 - 1, maxw, sym_w > 0.0, font)
		_balkentext(paar[1], links, y + _rh() * 0.5 + 12, maxw, sym_w > 0.0, font)
		return
	# Der Pfeil steht schon im Symbol, der Text braucht ihn nicht noch einmal
	var txt := label.trim_prefix("→ ") if sym == "pfeil" or flucht else label
	# Passt das Ziel nicht in den Balken, steht dort wenigstens die Tätigkeit
	if paar[0] != "" and not text_zeigen(maxw, font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, _schrift()).x, sym_w > 0.0):
		txt = paar[0]
	_balkentext(txt, links, y + _rh() * 0.5 + 4, maxw, sym_w > 0.0, font)


static func thema(t: String, flucht := false) -> String:
	return "flucht" if flucht else str(THEMA.get(t, "warten"))


## Eine Zeile im Balken, gekürzt mit „…“; passt fast nichts, bleibt sie weg.
func _balkentext(txt: String, x: float, grundlinie: float, maxw: float, hat_symbol: bool, font: Font) -> void:
	var breite := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, _schrift()).x
	if txt == "" or not text_zeigen(maxw, breite, hat_symbol):
		return
	while txt.length() > 3 and font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, _schrift()).x > maxw:
		txt = txt.substr(0, txt.length() - 2) + "…"
	draw_string(font, Vector2(x, grundlinie), txt, HORIZONTAL_ALIGNMENT_LEFT, maxw, _schrift(), Color(0.08, 0.07, 0.1))

# Zeilenkopf: Farbpunkt, Name; rechts, ob die Person im Auto ankommt
func _draw_name(c: Dictionary, y: float, font: Font) -> void:
	var mitte := y + _rh() * 0.5
	if c.id == gewaehlt:
		draw_rect(Rect2(0, y + 1, _label_w() - 2, _rh() - 2), Color(c.color, 0.24))
		draw_rect(Rect2(0, y + 1, _label_w() - 2, _rh() - 2), c.color, false, 1.5)
	if y > _top():
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.05), 1.0)
	draw_circle(Vector2(14, mitte), 6.0, c.color)
	draw_circle(Vector2(14, mitte), 6.0, Color(0, 0, 0, 0.3), false, 1.5)
	draw_string(font, Vector2(26, mitte + 4), c.name, HORIZONTAL_ALIGNMENT_LEFT, _label_w() - 30, _schrift() + 1, Color(0.94, 0.92, 0.88))
	var st: Dictionary = status.get(c.id, {})
	if not st.is_empty():
		draw_string(font, Vector2(size.x - _status_w(), mitte + 4), st.text, HORIZONTAL_ALIGNMENT_LEFT, _status_w(), _schrift(), st.color)

## Symbol je Aktionsart: einfache Formen statt Bilddateien. Unbekannte Arten bekommen keins.
static func symbol_fuer(t: String) -> String:
	match t:
		"MOVE", "TREPPE":
			return "pfeil"
		"OPEN", "CLOSE":
			return "tuer"
		"TOOL":
			return "schluessel"
		"TAKE":
			return "beute"
		"CALL_CAR":
			return "wagen"
		"WAIT", "WARTE_AUF":
			return "uhr"
		"POSTEN", "NEUTRALIZE":
			return "posten"
		"FLAG_SET", "FLAG_WAIT":
			return "flagge"
	return ""

func _zeichne_symbol(name: String, m: Vector2, col: Color) -> void:
	match name:
		"pfeil":
			draw_colored_polygon(PackedVector2Array([m + Vector2(-5, -3), m + Vector2(1, -3), m + Vector2(1, -6), m + Vector2(6, 0), m + Vector2(1, 6), m + Vector2(1, 3), m + Vector2(-5, 3)]), col)
		"tuer":
			draw_rect(Rect2(m + Vector2(-4, -6), Vector2(8, 12)), col, false, 1.5)
			draw_circle(m + Vector2(2, 0), 1.2, col)
		"schluessel":
			draw_arc(m + Vector2(-3, 0), 3.0, 0.0, TAU, 12, col, 2.0)
			draw_line(m + Vector2(0, 0), m + Vector2(6, 0), col, 2.0)
			draw_line(m + Vector2(4, 0), m + Vector2(4, 3), col, 2.0)
		"beute":
			draw_rect(Rect2(m + Vector2(-5, -3), Vector2(10, 9)), col)
			draw_arc(m + Vector2(0, -3), 3.0, PI, TAU, 8, col, 1.5)
		"wagen":
			draw_rect(Rect2(m + Vector2(-6, -3), Vector2(12, 5)), col)
			draw_circle(m + Vector2(-3, 3), 1.8, col)
			draw_circle(m + Vector2(3, 3), 1.8, col)
		"uhr":
			draw_arc(m, 5.5, 0.0, TAU, 14, col, 1.5)
			draw_line(m, m + Vector2(0, -3), col, 1.5)
			draw_line(m, m + Vector2(2.5, 0), col, 1.5)
		"posten":
			draw_circle(m + Vector2(0, -4), 2.2, col)
			draw_rect(Rect2(m + Vector2(-3, -1), Vector2(6, 6)), col)
		"flagge":
			draw_line(m + Vector2(-4, -6), m + Vector2(-4, 6), col, 1.5)
			draw_colored_polygon(PackedVector2Array([m + Vector2(-4, -6), m + Vector2(5, -3), m + Vector2(-4, 0)]), col)

# Alarmmarke: rote Linie und Uhrzeit am unteren Rand
func _draw_alarmmarke(top: float, bottom: float, font: Font) -> void:
	if alarm_time < 0.0 or not _sichtbar(alarm_time, alarm_time):
		return
	var ax := _x(alarm_time)
	draw_line(Vector2(ax, top - 2), Vector2(ax, bottom + 2), ALARM, 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(ax, bottom + 2), Vector2(ax - 5, bottom + 9), Vector2(ax + 5, bottom + 9)]), ALARM)
	draw_string(font, Vector2(ax + 4, bottom + 9), Texte.t("gantt.alarm") % Sim.clock(alarm_time), HORIZONTAL_ALIGNMENT_LEFT, -1, _schrift(), ALARM)

# Abspielmarke: weiße Linie mit Zeitschild unter der Leiste
func _draw_abspielmarke(bottom: float, font: Font) -> void:
	if not _sichtbar(playhead, playhead):
		return
	var px := _x(playhead)
	draw_line(Vector2(px, 2), Vector2(px, bottom + 2), Color(1, 1, 1, 0.9), 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(px - 6, 0), Vector2(px + 6, 0), Vector2(px, 8)]), Color(1, 1, 1, 0.95))
	var tl := Sim.clock(playhead)
	var tw := font.get_string_size(tl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_rect(Rect2(px - tw * 0.5 - 4, bottom + 10, tw + 8, 15), Color(0.95, 0.95, 0.97))
	draw_string(font, Vector2(px - tw * 0.5, bottom + 22), tl, HORIZONTAL_ALIGNMENT_LEFT, -1, _schrift(), Color(0.05, 0.06, 0.1))

func _bar(r: Rect2, col: Color) -> void:
	## Abgerundeter Balken mit Glanzkante.
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = col.lightened(0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 1)
	draw_style_box(sb, r)
	draw_rect(Rect2(r.position + Vector2(3, 2), Vector2(maxf(r.size.x - 6, 0), 3)), Color(1, 1, 1, 0.22))


## Tooltip beim Darüberfahren: größere Schrift auf dunklem Grund mit Rahmen, damit die Angaben lesbar sind
func _make_custom_tooltip(for_text: String) -> Object:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.09, 0.97)
	sb.border_color = Color(0.97, 0.85, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	var text := Label.new()
	text.text = for_text
	text.add_theme_font_size_override("font_size", 16)
	text.add_theme_color_override("font_color", Color(0.97, 0.97, 0.99))
	panel.add_child(text)
	return panel


func _get_tooltip(at_position: Vector2) -> String:
	## Beim Darüberfahren: am Namen die Person, am Balken Aktion und Zeitraum.
	var i := _row_at(at_position)
	if i < 0 or at_position.y >= _row_y(i) + _rh():
		return ""
	var c: Dictionary = crew[i]
	if at_position.x < _label_w():
		return person_tip.call(c.id) if person_tip.is_valid() else ""
	var labs: Array = labels_voll.get(c.id, labels.get(c.id, []))
	return "\n\n".join(_schritte_bei(at_position).map(func(sg): return _schritt_tip(c.name, sg, labs)))


func _schritt_tip(wer: String, s: Dictionary, labs: Array) -> String:
	var lab: String = labs[int(s.i)] if int(s.i) < labs.size() else String(s.t)
	var db := float(s.get("loud", 0.0))
	var extra := "\n" + Texte.t("gantt.laerm") % int(db) if db > LOUD_STD + 0.5 else ""
	var ergebnis := "\n→ %s" % s.msg if str(s.get("msg", "")) != "" else ""
	var fehler := "\n✗ %s" % s.fail if str(s.get("fail", "")) != "" else ""
	return "%s: %s\n%s – %s%s%s%s" % [wer, lab, Sim.clock(float(s.start)), Sim.clock(float(s.end)), extra, ergebnis, fehler]
