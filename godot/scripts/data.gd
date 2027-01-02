class_name GameData
extends RefCounted
## Spieldaten. Alle Namen, Orte und Werte sind eigene Erfindungen.
## Die Mechanik orientiert sich am Spielablauf der Open-Source-Portierung
## (Planung mit Aktions-Timelines, Wachrouten, Lärm, Spuren, Fahndung).


## Gemeinsame Daten aus daten/: Möbel, Bilder und Regeln. Die Gebäudedateien verweisen nur auf deren IDs.
static var MOEBEL_DATEN: Dictionary = _lade_daten("moebel")
static var BILDER_DATEN: Dictionary = _lade_daten("bilder")
static var REGELN_DATEN: Dictionary = _lade_daten("regeln")
## Oberflächen: Kacheln mit ID, Art (boden, wand, fenster, aussen, holz, metall, gelaende) und Datei in assets/tiles/.
## Gebäude verweisen nur auf diese IDs (siehe oberflaeche()).
static var OBERFLAECHEN: Dictionary = _lade_daten("oberflaechen")
static var ZIELE_BASIS: Dictionary = _lade_daten("ziele")

const TOOLS := {
	# Fähigkeit laut Quelle (tcGetNecessaryAbility): "Schlösser", "Kampf", "Elektronik", "Safes", "Sprengstoff" oder "" (jeder).
	# min = Mindeststufe der Fähigkeit (Vorkenntnisse). obj = was damit geöffnet wird: schloss, alarm, glas, tresor, wache.
	"lockpick": {"name": "werkzeug.lockpick.name", "type": "TECH", "ability": "Schlösser", "min": 25, "obj": "schloss", "max": 60, "time": 15.0, "noise": 5.0, "destroys": false, "evidence": 2.0, "price": 300, "stufe": 0},
	"schlosstecher": {"name": "werkzeug.schlosstecher.name", "type": "TECH", "ability": "Schlösser", "min": 15, "obj": "schloss", "max": 40, "time": 10.0, "noise": 4.0, "destroys": false, "evidence": 2.0, "price": 150, "stufe": 0},
	"bohrmaschine": {"name": "werkzeug.bohrmaschine.name", "type": "TECH", "ability": "Schlösser", "min": 35, "obj": "schloss", "max": 75, "time": 8.0, "noise": 45.0, "destroys": true, "evidence": 6.0, "price": 700, "stufe": 2},
	"crowbar": {"name": "werkzeug.crowbar.name", "type": "FORCE", "ability": "", "min": 0, "obj": "schloss", "max": 75, "time": 4.0, "noise": 65.0, "destroys": true, "evidence": 20.0, "price": 200, "stufe": 0},
	"hammer": {"name": "werkzeug.hammer.name", "type": "FORCE", "ability": "", "min": 0, "obj": "schloss", "max": 70, "time": 5.0, "noise": 60.0, "destroys": true, "evidence": 20.0, "price": 60, "stufe": 0},
	"axt": {"name": "werkzeug.axt.name", "type": "FORCE", "ability": "", "min": 0, "obj": "schloss", "max": 80, "time": 5.0, "noise": 70.0, "destroys": true, "evidence": 25.0, "price": 120, "stufe": 1},
	"glasschneider": {"name": "werkzeug.glasschneider.name", "type": "FORCE", "ability": "", "min": 10, "obj": "glas", "max": 40, "time": 8.0, "noise": 5.0, "destroys": false, "evidence": 3.0, "price": 120, "stufe": 0},
	"chloroform": {"name": "werkzeug.chloroform.name", "type": "FORCE", "ability": "Kampf", "min": 30, "obj": "wache", "max": 100, "time": 4.0, "noise": 0.0, "destroys": false, "evidence": 3.0, "price": 250, "stufe": 3},
	"bypass": {"name": "werkzeug.bypass.name", "type": "ELECTRONICS", "ability": "Elektronik", "min": 30, "obj": "alarm", "max": 85, "time": 12.0, "noise": 2.0, "destroys": false, "evidence": 5.0, "price": 900, "stufe": 2},
	"stethoskop": {"name": "werkzeug.stethoskop.name", "type": "TECH", "ability": "Safes", "min": 40, "obj": "tresor", "max": 100, "time": 20.0, "noise": 1.0, "destroys": false, "evidence": 3.0, "price": 500, "stufe": 2},
	"schneidbrenner": {"name": "werkzeug.schneidbrenner.name", "type": "TECH", "ability": "Safes", "min": 55, "obj": "tresor", "max": 100, "time": 30.0, "noise": 30.0, "destroys": true, "evidence": 8.0, "price": 2500, "stufe": 2},
	"kernbohrer": {"name": "werkzeug.kernbohrer.name", "type": "TECH", "ability": "Safes", "min": 65, "obj": "tresor", "max": 100, "time": 40.0, "noise": 60.0, "destroys": true, "evidence": 10.0, "price": 3000, "stufe": 3},
	"dynamit": {"name": "werkzeug.dynamit.name", "type": "TECH", "ability": "Sprengstoff", "min": 60, "obj": "tresor", "max": 100, "time": 10.0, "noise": 120.0, "destroys": true, "evidence": 40.0, "price": 1500, "stufe": 3},
}

const GEAR := {
	"none": {"name": "ausruestung.none.name", "ev": 1.0, "noise": 1.0, "vis": 1.0, "price": 0},
	"gloves": {"name": "ausruestung.gloves.name", "ev": 0.2, "noise": 1.0, "vis": 1.0, "price": 100},
	"sneakers": {"name": "ausruestung.sneakers.name", "ev": 0.5, "noise": 0.4, "vis": 1.0, "price": 150},
	"darksuit": {"name": "ausruestung.darksuit.name", "ev": 1.0, "noise": 1.0, "vis": 0.7, "price": 400},
}

## Personen. Jede Person hat ein Punktebudget von 150, verteilt auf ihre Fähigkeiten (höchstens 100 je Fähigkeit).
## Erfolgreiche Einbrüche steigern die genutzten Fähigkeiten (siehe Game.apply_result).
const BUDGET := 150
const SKILL_CAP := 100
## Wählbare Geschwindigkeiten der Ausführung; zum Zuschauen beginnt sie doppelt so schnell.
const AUSFUEHRUNG_TEMPI := [1.0, 2.0, 4.0, 16.0]
const AUSFUEHRUNG_TEMPO := 2.0
## Tragkraft einer Person in kg: Grundlast ohne Stärke plus Zuschlag je Stärkepunkt.
const TRAGLAST_GRUND_KG := 5.0
const TRAGLAST_JE_STAERKE_KG := 0.13

## Tragkraft einer Person aus ihren Fertigkeiten (kg).
static func tragkraft_kg(skills: Dictionary) -> float:
	return TRAGLAST_GRUND_KG + float(skills.get("FORCE", 0)) * TRAGLAST_JE_STAERKE_KG
const CREW := [
	{"id": "mira", "name": "Mira Calder", "role": "rolle.mira.role", "skills": {"TECH": 60, "FORCE": 35, "ELECTRONICS": 55}, "fee": 4000, "start": [0, 4]},
	{"id": "ilja", "name": "Ilja Brandt", "role": "rolle.ilja.role", "skills": {"TECH": 30, "FORCE": 20, "ELECTRONICS": 100}, "fee": 6000, "start": [0, 6]},
	{"id": "teo", "name": "Teodor Vance", "role": "rolle.teo.role", "skills": {"TECH": 65, "FORCE": 40, "ELECTRONICS": 45}, "fee": 5000, "start": [0, 5]},
	{"id": "rosa", "name": "Rosa Wendt", "role": "rolle.rosa.role", "skills": {"TECH": 20, "FORCE": 100, "ELECTRONICS": 30}, "fee": 3500, "start": [0, 7]},
	{"id": "greta", "name": "Greta Lind", "role": "rolle.greta.role", "skills": {"FAHREN": 100, "TECH": 50}, "fee": 2500, "start": [19, 5], "driver": true},
	{"id": "otto", "name": "Otto Brenner", "role": "rolle.otto.role", "skills": {"FAHREN": 60, "TECH": 45, "FORCE": 45}, "fee": 1200, "start": [19, 5], "driver": true},
]


## Lexikon: Begriffe des Spiels, in der Reihenfolge der Anzeige.
const LEXIKON := [
	{"term": "lex.0.term", "text": "lex.0.text"},
	{"term": "lex.1.term", "text": "lex.1.text"},
	{"term": "lex.2.term", "text": "lex.2.text"},
	{"term": "lex.3.term", "text": "lex.3.text"},
	{"term": "lex.4.term", "text": "lex.4.text"},
	{"term": "lex.5.term", "text": "lex.5.text"},
	{"term": "lex.6.term", "text": "lex.6.text"},
	{"term": "lex.7.term", "text": "lex.7.text"},
	{"term": "lex.8.term", "text": "lex.8.text"},
	{"term": "lex.9.term", "text": "lex.9.text"},
	{"term": "lex.10.term", "text": "lex.10.text"},
	{"term": "lex.11.term", "text": "lex.11.text"},
	{"term": "lex.12.term", "text": "lex.12.text"},
	{"term": "lex.13.term", "text": "lex.13.text"},
	{"term": "lex.14.term", "text": "lex.14.text"},
	{"term": "lex.15.term", "text": "lex.15.text"},
	{"term": "lex.16.term", "text": "lex.16.text"},
	{"term": "lex.17.term", "text": "lex.17.text"},
	{"term": "lex.18.term", "text": "lex.18.text"},
	{"term": "lex.19.term", "text": "lex.19.text"},
	{"term": "lex.20.term", "text": "lex.20.text"},
	{"term": "lex.21.term", "text": "lex.21.text"},
	{"term": "lex.22.term", "text": "lex.22.text"},
	{"term": "lex.23.term", "text": "lex.23.text"},
	{"term": "lex.24.term", "text": "lex.24.text"},
	{"term": "lex.25.term", "text": "lex.25.text"},
	{"term": "lex.26.term", "text": "lex.26.text"},
	{"term": "lex.27.term", "text": "lex.27.text"},
	{"term": "lex.28.term", "text": "lex.28.text"},
	{"term": "lex.29.term", "text": "lex.29.text"},
	{"term": "lex.30.term", "text": "lex.30.text"},
	{"term": "lex.31.term", "text": "lex.31.text"},
	{"term": "lex.32.term", "text": "lex.32.text"},
	{"term": "lex.33.term", "text": "lex.33.text"},
]

## Hinweise beim ersten Auftreten einer Mechanik (Text als Daten, nicht im Code).
const HINTS := {
	"glas": {"title": "hinweis.glas.title", "text": "hinweis.glas.text"},
	"treppe": {"title": "hinweis.treppe.title", "text": "hinweis.treppe.text"},
	"laut": {"title": "hinweis.laut.title", "text": "hinweis.laut.text"},
}

## Einführung im Grundriss: die Schritte in Reihenfolge. Jeder Schritt gilt als erledigt, sobald die Handlung passiert (siehe planner_aktion.gd).
const EINFUEHRUNG := ["person", "feld", "menue", "zeitleiste", "einsteigen"]
## Zusätzliche Erklärungen bei der Hilfe-Stufe Ausführlich. Sie werden mit „Weiter“ bestätigt, nicht durch eine Handlung.
const EINFUEHRUNG_AUSF := ["werkzeug", "wache", "beute", "auto", "lexikon"]
## Erste Schritte in der Stadt, in dieser Reihenfolge; jeder Schritt erscheint einmal.
const STADT_EINFUEHRUNG := ["karte", "auswahl", "planung"]

## Ermittlung: je Weg eine Frage auf der Notizwand, so wird nichts doppelt gefragt. Die Reihenfolge ist die der Zettel.
const ERKENNTNISSE := ["tag", "nacht", "informant"]
## Welche Erkenntnis einen Fakt des Gebäudes sichtbar macht.
const FAKT_ERKENNTNIS := {"Lage": "tag", "oeffnung": "tag", "wache": "nacht", "ueberwachung": "informant", "besonderheit": "informant"}
const BEOBACHTEN_STUNDEN := 2.0
const INFORMANT_STUNDEN := 1.0
const ARGWOHN_GRENZE := 2         # ab so vielen Beobachtungen fällt man auf
const ARGWOHN_FAHNDUNG := 10.0    # Fahndung je auffälliger Beobachtung
const ARGWOHN_ABBAU_PRO_TAG := 1

## Reihenfolge der Gebäude: jedes erfolgreiche Gebäude schaltet die Werkzeuge und Autos der nächsten Stufe frei.
## Testhilfen (Beispielteam, Beispielplan) im Spiel anzeigen. Im Spiel ausgeblendet; zum Testen auf true setzen.
const TESTHILFEN := false

## Beispielpläne der Testhilfe je Ziel und Person. Die zwei Schritte vor einem Objekt stellen die Blickrichtung ein.
const BEISPIELPLAENE := {
	"kiosk": {
		"teo": [
			{"t": "MOVE", "to": "aussen_eingang"},
			{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"}, {"t": "OPEN", "on": "eingangstuer"},
			{"t": "MOVE", "cell": [8, 4]}, {"t": "MOVE", "cell": [10, 2]},
			{"t": "TOOL", "tool": "lockpick", "on": "kasse"}, {"t": "OPEN", "on": "kasse"}, {"t": "TAKE", "loot": "kasse"},
			{"t": "CALL_CAR"}, {"t": "MOVE", "to": "fluchtwagen", "board": true},
		],
		"ilja": [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "MOVE", "to": "fluchtwagen", "board": true}],
	},
	"kuriositaet": {
		"teo": [
			{"t": "MOVE", "to": "aussen_eingang"},
			{"t": "TOOL", "tool": "lockpick", "on": "eingangstuer"}, {"t": "OPEN", "on": "eingangstuer"},
			{"t": "MOVE", "cell": [8, 6]}, {"t": "MOVE", "cell": [9, 6]},
			{"t": "TOOL", "tool": "lockpick", "on": "mitteltuer"}, {"t": "OPEN", "on": "mitteltuer"},
			{"t": "MOVE", "cell": [13, 6]}, {"t": "MOVE", "cell": [14, 6]},
			{"t": "TOOL", "tool": "lockpick", "on": "kassette"}, {"t": "OPEN", "on": "kassette"}, {"t": "TAKE", "loot": "kassette"},
			{"t": "CALL_CAR"}, {"t": "MOVE", "to": "fluchtwagen", "board": true},
		],
		"ilja": [{"t": "MOVE", "to": "aussen_eingang"}, {"t": "MOVE", "to": "fluchtwagen", "board": true}],
	},
}

const ORDER := ["kiosk", "kuriositaet"]  # auswählbare Gebäude in Reihenfolge; jeder Erfolg schaltet das nächste frei
## Gebäude für die Sicherungsstufen: das Testgebäude zählt mit, ist aber nicht auf der Karte wählbar.
const STUFEN_GEBAEUDE := ["kiosk", "testhaus"]

## Fahrzeuge: gemietet (Limousine, Miete je Einbruch) oder gekauft. "stufe" = Anzahl erfolgreicher Gebäude, ab der es zu haben ist.
const CARS := {
	"limo": {"id": "limo", "name": "fahrzeug.limo.name", "bild": "res://assets/fahrzeuge/limo_seite.png", "seite": "res://assets/fahrzeuge/limo_seite.png", "rent": 1500, "price": 0, "eta_base": 20.0, "speed": 145.0, "ps": 150.0, "zuladung": 10.0, "sitze": 4, "auffaelligkeit": 1.0, "stufe": 0,
		"info": "fahrzeug.limo.info"},
	"kleinwagen": {"id": "kleinwagen", "name": "fahrzeug.kleinwagen.name", "bild": "res://assets/fahrzeuge/kleinwagen_seite.png", "seite": "res://assets/fahrzeuge/kleinwagen_seite.png", "rent": 0, "price": 8000, "eta_base": 18.0, "speed": 130.0, "ps": 120.0, "zuladung": 6.0, "sitze": 2, "auffaelligkeit": 0.7, "stufe": 0,
		"info": "fahrzeug.kleinwagen.info"},
	"kleinlaster": {"id": "kleinlaster", "name": "fahrzeug.kleinlaster.name", "bild": "res://assets/fahrzeuge/kleinlaster_seite.png", "seite": "res://assets/fahrzeuge/kleinlaster_seite.png", "rent": 0, "price": 12000, "eta_base": 18.0, "speed": 140.0, "ps": 130.0, "zuladung": 16.0, "sitze": 3, "auffaelligkeit": 0.9, "stufe": 1,
		"info": "fahrzeug.kleinlaster.info"},
	"kombi": {"id": "kombi", "name": "fahrzeug.kombi.name", "bild": "res://assets/fahrzeuge/kombi_seite.png", "seite": "res://assets/fahrzeuge/kombi_seite.png", "rent": 0, "price": 15000, "eta_base": 16.0, "speed": 160.0, "ps": 200.0, "zuladung": 20.0, "sitze": 5, "auffaelligkeit": 1.0, "stufe": 1,
		"info": "fahrzeug.kombi.info"},
	"sport": {"id": "sport", "name": "fahrzeug.sport.name", "bild": "res://assets/fahrzeuge/sport_seite.png", "seite": "res://assets/fahrzeuge/sport_seite.png", "rent": 0, "price": 42000, "eta_base": 12.0, "speed": 220.0, "ps": 400.0, "zuladung": 4.0, "sitze": 2, "auffaelligkeit": 1.8, "stufe": 2,
		"info": "fahrzeug.sport.info"},
}

## Polizeifahrzeuge: die Szene wählt pro Einbruch zufällig eines.
## Intro beim neuen Spiel: Bilder mit Text in dieser Reihenfolge.
## "ganz": das Bild wird vollständig gezeigt statt die Fläche auszufüllen (Stadtplan oder Motive, die bis an den Rand reichen).
const INTRO := [
	{"bild": "res://assets/intro/tor.webp", "text": "intro.tor", "ganz": true},
	{"bild": "res://assets/intro/umschlag.webp", "text": "intro.umschlag", "ganz": true},
	{"bild": "res://assets/intro/karl.webp", "text": "intro.karl", "ganz": true},
	{"bild": "res://assets/art/location_kiosk.jpg", "text": "intro.wandel", "ganz": true},
	{"bild": "res://assets/map/koenigsbrueck.webp", "text": "intro.los", "ganz": true},
]
const POLIZEI_SEITE := ["res://assets/art/seite_polizeiauto.webp", "res://assets/art/seite_polizeivan.webp"]

## Hinweis, wie eine Stufe zu erreichen ist. Ohne auswählbares Gebäude für die Stufe (das zweite
## richtige Gebäude fehlt noch) ist der Hinweis leer. Was man für eine Stufe braucht (Hinweis im Laden).
static func stufe_hint(stufe: int) -> String:
	if stufe <= 0 or stufe > ORDER.size():
		return ""
	return Texte.t("stufe.hint") % Texte.t(TARGETS[ORDER[stufe - 1]].name)


## Geldbetrag mit Tausendertrennzeichen in der Sprache des Spiels (de: 1.500 €, en: 1,500 €).
static func geld(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var i := s.length()
	while i > 3:
		out = ("," if Texte.sprache == "en" else ".") + s.substr(i - 3, 3) + out
		i -= 3
	out = s.substr(0, i) + out
	return ("-" if n < 0 else "") + out

## Erfolgschance beim Ausschalten einer Wache. Methode „chloroform“ braucht den Mindestwert des Werkzeugs (Kampfsport);
## „knock“ scheitert, wenn die Stärke der Wache mehr als 25 über dem Kampfsport liegt. Im Toleranzbereich von 5 Punkten
## um die Grenze ist es ein Versuch mit 50 % Chance.
static func wache_chance(method: String, k: float, gk: float) -> float:
	const TOL := 5.0
	if method == "chloroform":
		var need := float(TOOLS.chloroform.min)
		if k >= need:
			return 1.0
		if k >= need - TOL:
			return 0.5
		return 0.0
	var diff := gk - k
	if diff <= 25.0:
		return 1.0
	if diff <= 25.0 + TOL:
		return 0.5
	return 0.0

## Fahrzeug mit Abholzeit: die Zeit richtet sich nach dem Fahren des Fahrers und dem Fahrzeug.
## Auffälligkeit des Wagens in Stufen (Anzeige): gering, mittel, hoch
static func auffaelligkeit_stufe(wert: float) -> String:
	if wert < 0.9:
		return "gering"
	return "mittel" if wert < 1.5 else "hoch"

static func car_now(cid: String, skill: float) -> Dictionary:
	var c: Dictionary = CARS.get(cid, CARS.limo).duplicate(true)
	c["eta"] = car_eta(skill) * float(c.eta_base) / 20.0
	# Fahrleistung für die Verfolgung (wie Original tcCalcCarEscape): Geschwindigkeit stärker gewichtet als PS,
	# der Fahrer holt bis zu ein Viertel mehr heraus (Fahrfähigkeit „Fahren“).
	var kmh_part: float = 0.6 * float(c.speed)
	var ps_part: float = 0.4 * float(c.ps) / 3.0
	c["v"] = (kmh_part + ps_part) * (1.0 + 0.25 * clampf(skill, 0.0, 100.0) / 100.0)
	return c

static func driver_by_id(id: String) -> Dictionary:
	for c in CREW:
		if c.id == id:
			return c
	return {}


static func car_eta(skill: float) -> float:
	return 20.0 + (85.0 - skill) * 0.4


## Hinweise zu den Fähigkeiten (Scroll-over).
## Fähigkeit je Werkzeugart (Anzeige und Prüfung). Die Crew hat genau diese Fähigkeiten.
const TOOL_SKILL_KEY := {"TECH": "skill.technik", "FORCE": "skill.kampf", "ELECTRONICS": "skill.elektronik"}

const SKILL_INFO := {
	"TECH": "faehigkeit.TECH.info",
	"FORCE": "faehigkeit.FORCE.info",
	"ELECTRONICS": "faehigkeit.ELECTRONICS.info",
	"FAHREN": "faehigkeit.FAHREN.info",
}

const FLAG_NAMES := {"tuer": "signal.tuer", "alarm": "signal.alarm"}

## Grundriss-Codes: o = Außen, . = Boden, W = Wand, F = Fenster (blockiert Bewegung und Sicht wie eine Wand), D = verschlossene Tür.
## Porträts (2D, Krimi-Stil) je Figur, nach Geschlecht und Rolle (weiblich: Mira, Ilja, Rosa, Greta). Dateien in assets/portraits/.
## Sprecherinnen und Sprecher der Stadtansicht: jede Anzeige wechselt zwischen weiblich und männlich.
const SPRECHER := [
	{"id": "mira_calder", "name": "Mira Calder", "bild": "beobachterin", "weiblich": true},
	{"id": "lena_hartmann", "name": "Lena Hartmann", "bild": "rezeptionistin", "weiblich": true},
	{"id": "vera_lind", "name": "Vera Lind", "bild": "hehlerin", "weiblich": true},
	{"id": "marta_quell", "name": "Marta Quell", "bild": "einbrecherin", "weiblich": true},
	{"id": "jonas_berg", "name": "Jonas Berg", "bild": "wachmann", "weiblich": false},
	{"id": "karl_oster", "name": "Karl Oster", "bild": "hausmeister", "weiblich": false},
	{"id": "paul_renner", "name": "Paul Renner", "bild": "planer", "weiblich": false},
	{"id": "stefan_krall", "name": "Stefan Krall", "bild": "kraeftige", "weiblich": false},
]

const PORTRAIT := {
	"mira": "mira", "ilja": "ilja", "teo": "teo", "rosa": "rosa",
	"greta": "greta", "otto": "otto",
	"informant": "informant", "hehlerin": "hehlerin", "auftraggeber": "auftraggeber", "polizist": "polizist",
}



## Kachel für Boden oder Wand eines Gebäudes; ohne Angabe bleibt es beim Standard (parkett, mauer).
## Türmodell (Grab3D, CC0): Zarge "door_body" und Blatt "door_leaf". Die Höhe ist die Modellhöhe in Metern; die Zarge wird auf die Öffnung gestreckt.
static var TUER_MODELL: Dictionary = BILDER_DATEN.bilder.TUER_MODELL
# Holzfarbe des Blatts: die Blatt-Textur des Modells ist violett (Platzhalter im Download), das Blatt bekommt deshalb diese Farbe
const TUER_BLATT_FARBE := Color(0.42, 0.28, 0.16)
# Holzfarbe der Zarge: auch die Zargen-Textur des Modells ist nur eine Platzhalter-Vorlage (creme-weißes UV-Layout)
const TUER_RAHMEN_FARBE := Color(0.36, 0.24, 0.14)
## Haustür (Tür mit stil "haus"): schweres dunkles Holz, Eisenbänder und eine Steinzarge
## Tönung über der Holztextur des Blatts: dunkler als die Vorlage, damit es wie eine schwere Haustür wirkt
const HAUSTUER_HOLZ_TOENUNG := Color(1.0, 0.8, 0.56)
const STAHLTUER_TOENUNG := Color(0.8, 0.82, 0.86)
const HAUSTUER_BAND_FARBE := Color(0.12, 0.12, 0.13)
const HAUSTUER_STEIN_FARBE := Color(0.52, 0.47, 0.40)
## Höhe der Eisenbänder als Anteil der Blatthöhe
const HAUSTUER_BAENDER := [0.2, 0.5, 0.8]
## Breite der Steinpfosten neben der Öffnung, in m
const HAUSTUER_PFOSTEN_BREITE := 0.24
## Fenster: Holzrahmen und Flügel
const FENSTER_RAHMEN_FARBE := Color(0.6, 0.42, 0.26)
## 3D-Bild der Vitrine (freigestellt, aufrecht stehend im Feingrundriss).
## 3D-Bilder der Vitrine: Körper ohne Deckel (aufrecht) und Deckel (flach, schwenkt an der Rückkante).
## Vitrine nach Blickrichtung (Blender-Rendering, Variante A). Gleiche Box je Richtung, damit der Maßstab überall passt.
static var VITRINE_MODELL: Dictionary = BILDER_DATEN.bilder.VITRINE_MODELL
## Stehende Treppenbilder: Erdgeschoss (steigt) und Obergeschoss (Abgang nach unten).
# Lange Vitrine: fünf Felder, eine Fläche ohne Trennwände. Die Bilder sind mit PX_PRO_M skaliert, nicht auf Felder.
const VITRINE_LANG_LAENGE := 5
static var VITRINE_LANG_MODELL: Dictionary = BILDER_DATEN.bilder.VITRINE_LANG_MODELL
# Treppe als Geometrie: Steigung je Stufe und Trittlänge in m, Höhe des Geländers über der Stufe
const TREPPE_STUFENHOEHE := 0.2
## Das Läuferbild zeigt zwei Stufen, es wiederholt sich entlang der Treppe.
const TREPPE_BILD_STUFEN := 2
const TREPPE_TRITTTIEFE := 0.3
const TREPPE_GELAENDER_HOEHE := 0.9
static var TREPPE_LAEUFER: String = BILDER_DATEN.bilder.TREPPE_LAEUFER
## Vorschaubilder im Editor-Menü: Draufsicht mit Pfeil nach oben bzw. unten
static var TREPPE_AUFWAERTS: String = BILDER_DATEN.bilder.TREPPE_AUFWAERTS
static var TREPPE_ABWAERTS: String = BILDER_DATEN.bilder.TREPPE_ABWAERTS
## Bild für Wand im Editor-Menü (Mauerstein, wie die Wandtextur im Spiel)
static var WAND_BILD: String = BILDER_DATEN.bilder.WAND_BILD
## Geländer: warmes Messing
const TREPPE_GELAENDER_FARBE := Color(0.92, 0.66, 0.25)
## Warmer Farbton über dem Läuferbild. Werte über 1 hellen es auf.
const TREPPE_LAEUFER_TOENUNG := Color(1.55, 1.3, 1.0)
## Tönung über der Holzkachel der rechten Treppenseite
const TREPPE_HOLZ_TOENUNG := Color(1.9, 1.55, 1.2)
## Holzwand an den Seiten der Treppe: so hoch über der Schräge (Meter), damit sie von oben sichtbar bleibt.
const TREPPE_VERKLEIDUNG_UEBER := 0.6
## Echte Höhe der Einrichtung in Metern (Körper für Kollision, Höhe der Kasse).
static var OBJEKT_HOEHE: Dictionary = BILDER_DATEN.hoehen
## Eine Schattenregel für alle Objekte und Figuren: derselbe weiche Fleck, um denselben Versatz (x, z in m) aus der
## Standfläche geschoben, als käme das Licht von links hinten. GROESSE ist der Anteil der Standfläche.
const SCHATTEN_VERSATZ := Vector2(0.07, 0.04)
const SCHATTEN_GROESSE := 1.15
const SCHATTEN_DECKUNG := 0.68
## Standfläche einer Figur.
const SCHATTEN_FIGUR := Vector2(0.55, 0.32)
## Bilder je Möbeltyp und Blickrichtung.
static var MOEBEL_BILD: Dictionary = _moebel_bilder(MOEBEL_DATEN.modelle)

static func _lade_daten(name: String) -> Dictionary:
	return JsonLesen.new().lies(FileAccess.get_file_as_string("res://daten/%s.json" % name))


static func _groessen(codes: Dictionary) -> Dictionary:
	var out := {}
	for code in codes:
		out[code] = Vector2i(int(codes[code].groesse[0]), int(codes[code].groesse[1]))
	return out


## Je Modell und Blickrichtung das Bild, das tools/modellbilder.gd daraus macht (für Editor und Plan).
static func _moebel_bilder(modelle: Dictionary) -> Dictionary:
	var out := {}
	for typ in modelle:
		out[typ] = {}
		for blick in ["sued", "ost", "nord", "west"]:
			out[typ][blick] = "res://assets/objekte/einrichtung/modellbilder/%s_%s.png" % [typ, blick]
	return out


static func _typen_fuer_code(codes: Dictionary) -> Dictionary:
	var out := {}
	for code in codes:
		out[code] = str(codes[code].typ)
	return out


## Gegenstände (Beute und Deko) aus daten/gegenstaende.json. Gebäude verweisen über die ID darauf.
## Deko hat keinen Wert und ist nicht mitnehmbar; die Art "unter" bestimmt, auf welchen Kacheln sie steht.
static var ITEMS: Dictionary = JsonLesen.new().lies(FileAccess.get_file_as_string("res://daten/gegenstaende.json"))
## Möbeltyp je Grundrisscode, Möbel und Bedienstellen (Theke, Kasse, Tresor).
static var MOEBEL_TYP_FUER_CODE: Dictionary = _typen_fuer_code(MOEBEL_DATEN.codes).merged(MOEBEL_DATEN.bedienstellen)
## Dekoration (Art "unter" in ITEMS) steht nur auf diesen Kacheln: dem passenden Möbel oder dem Behälter.
static var DEKO_AUF_KACHEL: Dictionary = REGELN_DATEN.deko_auf_kachel
## Grundriss-Codes der Möbel, die der Planer neu einsetzen kann (Sessel, Stuhl, Tisch, Rundtisch, Pflanze).
## V, X, Y, A sind kleiner Sessel, hoher Stuhl, breiter Tisch und Schrank.
## Sie blockieren Laufwege und Sicht. Entspricht den neuen Zeichen in tools/openplan_karte.py (MOEBEL_AUS).
## 3D-Modelle aller Möbel und Bedienstellen, je mit Quelle (Poly Haven, CC0, oder eigenes Blender-Skript).
## "front": Blickrichtung des Modells ohne Drehung. Ein Modell wird nie größer als MAX_SKALA und MAX_HOEHE (Meter).
const MOEBEL_MAX_SKALA := 1.0
const MOEBEL_MAX_HOEHE := 2.2
static var MOEBEL_MODELL: Dictionary = MOEBEL_DATEN.modelle
static var MOEBEL_NEU_CODES: Array = REGELN_DATEN.moebel_neu_codes
## Was in der Leiste des Gebäude-Editors unter welcher Kategorie und Gruppe steht.
static var KATALOG: Dictionary = _lade_daten("katalog")
## Grundfläche je Möbelcode in Feldern (Breite × Tiefe, unverdreht). Sie entspricht dem, was man im Spiel sieht.
## Soll ein Stuhl mittig davor passen, ist die Breite ungerade (1 oder 3 Felder).
static var MOEBEL_GROESSE: Dictionary = _groessen(MOEBEL_DATEN.codes)
## Draufsicht-Grafik je Tür: Dateistamm in assets/objekte/zustand/2d (stamm_zu.png, stamm_offen.png). Ohne Eintrag gilt "tuer".
## Wandbild der Einrichtung (Deko "bild"): flache Bildfläche auf der Wand.
static var GEMAELDE_BILD: String = BILDER_DATEN.bilder.GEMAELDE_BILD
const TUER_ZUSTAND_2D := {
	"eingangstuer": "tuer",
	"stahltuer": "stahltuer",
}
## Fenster in 3D: Öffnung und Fenstermodell (Grab3D, CC0, Flügel mit Glas).
# Fensteröffnung in Metern über dem Boden: Brüstung (Unterkante) und Sturz (Oberkante). Das Modell füllt sie, darüber und darunter ist Wand.
const FENSTER_BRUSTHOEHE := 0.45
const FENSTER_STURZHOEHE := 2.15
# Modellmaße in Metern (Breite und Höhe des unverzerrten Modells); es wird auf die Öffnung gestreckt
static var FENSTER_MODELL: Dictionary = BILDER_DATEN.bilder.FENSTER_MODELL
# Beute, die flach auf einer Möbelplatte liegt (Zieldaten "bild_unter"): Pergament-Farbe des Blatts und der Rollen
const FLACHE_BEUTE_FARBE := Color(0.9, 0.84, 0.66)
# Größte Kante eines Beute-Modells, das auf einer Platte steht (m)
const BEUTE_MODELL_GROESSE := 0.3
# Möbeltypen mit Platte: darauf kann Beute flach liegen (bild_unter)
const PLATTEN_TYPEN := ["tisch", "tisch_lang", "tisch_breit", "rundtisch", "schreibtisch", "kommode"]

## Standardkacheln, wenn ein Gebäude für eine Art keine Angabe macht. Die IDs müssen in OBERFLAECHEN stehen.
const OBERFLAECHE_STANDARD := {"boden": "parkett", "wand": "mauer", "aussen": "aussen_quader"}

## Kachel-ID einer Art (boden, wand, aussen, wand_vorn, vorplatz). Ohne Angabe im Gebäude gilt der übergebene Wert, sonst die Standardkachel.
static func oberflaeche(target: Dictionary, art: String, standard := "") -> String:
	var fallback := standard if standard != "" else str(OBERFLAECHE_STANDARD.get(art, ""))
	return str(target.get("oberflaeche", {}).get(art, fallback))

static func portrait_path(id: String) -> String:
	var key: String = PORTRAIT.get(id, "")
	return "res://assets/portraits/%s.png" % key if key != "" else ""


## Beutetabelle: ein Eintrag je Beutestück. Name, Gewicht (kg), Größe und Icon stehen nur hier.
## Icons: assets/icons/loot/. Die Zuladung des Fluchtwagens steht in CARS (zuladung, kg).


## Setzt Name, Gewicht, Größe und Icon aus ITEMS in die Beute jedes Ziels ein. Die Ziele enthalten nur ID, Position, Wert.
## Anzeigenamen der Türen, des Alarmpanels und der Orte. Beute steht in ITEMS, Wachen und Figuren bei ihren Listen.
const NAMEN := {
	"eingangstuer": "name.eingangstuer", "stahltuer": "name.stahltuer", "schaufenster": "name.schaufenster", "schaufenster_1": "name.schaufenster", "schaufenster_2": "name.schaufenster", "schaufenster_3": "name.schaufenster", "schaufenster_4": "name.schaufenster", "schaufenster_5": "name.schaufenster", "schaufenster_6": "name.schaufenster", "schaufenster_7": "name.schaufenster", "schaufenster_8": "name.schaufenster", "schaufenster_9": "name.schaufenster", "schaufenster_10": "name.schaufenster", "schaufenster_11": "name.schaufenster", "fenster_ost_2": "name.fenster", "fenster_og_ost_1": "name.fenster", "fenster_og_ost_2": "name.fenster", "fenster_og_ost_3": "name.fenster", "lagertuer": "name.lagertuer", "fenster_ost_1": "name.fenster", "fenster_ost_3": "name.fenster", "fenster_sued_1": "name.fenster", "tresortuer": "name.tresortuer",
	"mitteltuer": "name.mitteltuer", "hintertuer": "name.hintertuer", "alarmpanel": "name.alarmpanel",
	"aussen_eingang": "name.aussen_eingang", "aussen_schaufenster": "name.aussen_schaufenster",
	"fluchtwagen": "name.fluchtwagen", "halle": "name.halle", "mittelraum": "name.mittelraum", "tresorraum": "name.tresorraum",
	"korridor": "name.korridor", "verkauf": "name.verkauf", "verkaufsraum": "name.verkaufsraum", "laden": "name.laden",
	"hinterzimmer": "name.hinterzimmer", "treppe_eg": "name.treppe_eg", "treppe_og": "name.treppe_og", "obergeschoss": "name.obergeschoss",
}


## Fakten der Stadtansicht (Schlüssel -> Anzeigename).
const FAKTEN := {"oeffnung": "fakt.name.oeffnung", "wache": "fakt.name.wache", "ueberwachung": "fakt.name.ueberwachung", "besonderheit": "fakt.name.besonderheit"}

## Anzeigename zu einer Objekt-ID (Tür, Panel, Ort, Beute).
static func name_von(id: String) -> String:
	if NAMEN.has(id):
		return NAMEN[id]
	if ITEMS.has(id):
		return ITEMS[id].name
	return id


static func _mit_beute(ziele: Dictionary) -> Dictionary:
	var out := {}
	for zid in ziele:
		var z: Dictionary = ziele[zid].duplicate(true)
		var liste: Array = []
		for e in z.loot:
			var m: Dictionary = e.duplicate(true)
			m["name"] = ITEMS[e.id].name
			liste.append(m)
		z["loot"] = liste
		for d in z.doors:
			d["name"] = name_von(d.id)
		if z.has("panel"):
			z.panel["name"] = name_von(z.panel.id)
		out[zid] = z
	return out


## Gebäude-Layouts (Grundriss, Türen, Beute, Deko usw.) liegen als JSON in gebaeude/<id>.json.
## Die Datei fügt sich in den Eintrag des Gebäudes ein. Die Deko-Liste steht nur bei Gebäuden mit Deko.
## Ob der Schritt die Haupttür öffnet: von Hand nach dem Entriegeln, oder mit einem Werkzeug, das sie aufbricht.
static func oeffnet_haupttuer(a: Dictionary) -> bool:
	if str(a.get("on", "")) != "eingangstuer":
		return false
	var art := str(a.get("t", ""))
	return art == "OPEN" or (art == "TOOL" and bool(TOOLS[a.tool].destroys))


static func layout_pfad(zid: String) -> String:
	return "res://gebaeude/%s.json" % zid


static func layout(zid: String) -> Dictionary:
	return JsonLesen.new().lies(FileAccess.get_file_as_string(layout_pfad(zid)))


## Angaben der Gebäudedatei, die nicht in das Ziel kopiert werden, sondern in eigene Tabellen wandern.
const NICHT_INS_ZIEL := ["deko"]

static func _mit_layout(basis: Dictionary) -> Dictionary:
	var out := {}
	for zid in basis:
		var z: Dictionary = basis[zid].duplicate(true)
		var daten := layout(zid)
		for k in daten:
			if not NICHT_INS_ZIEL.has(k):
				z[k] = daten[k]
		out[zid] = z
	return out


static func _deko_aus_layout(basis: Dictionary) -> Dictionary:
	var out := {}
	for zid in basis:
		var deko: Array = layout(zid).get("deko", [])
		if not deko.is_empty():
			out[zid] = deko
	return out


static var ZIELE_ROH := _mit_layout(ZIELE_BASIS)
static var DEKO := _deko_aus_layout(ZIELE_BASIS)

static var TARGETS := _mit_beute(ZIELE_ROH)



## Beutewert-Spanne: Abweichung je Stufe (0 = genau)
const STAGE_LOOT_SPREAD := {1: 0.15, 2: 0.0}


## Beutewert als Text, je nach Ermittlungsstufe. Stufe 2 ist genau.
static func loot_text(target: Dictionary, lvl: int) -> String:
	var total := 0
	for l in target.loot:
		total += int(l.value)
	return wert_text(total, lvl)


## Ein Geldbetrag je Ermittlungsstufe: 0 (Beute nie beobachtet) sagt nichts und zeigt 0 €, 1 eine Spanne, 2 genau.
## Den echten Wert erfährt man ohne Ermittlung erst beim Hehler.
static func wert_text(betrag: int, lvl: int) -> String:
	if lvl <= 0 or betrag == 0:
		return "0 €"
	var spread: float = float(STAGE_LOOT_SPREAD.get(lvl, 0.0))
	if spread <= 0.0:
		return "%s €" % _grp(betrag)
	var schritt := 1000.0 if betrag >= 10000 else 100.0
	var lo := int(round(betrag * (1.0 - spread) / schritt) * schritt)
	var hi := int(round(betrag * (1.0 + spread) / schritt) * schritt)
	return "%s – %s €" % [_grp(lo), _grp(hi)]


## Beutestand für Planung und Ausführung: was ist schon genommen, wer trägt was, und was fehlt noch.
## Die Stückzahl steht immer da, der Wert ist eine Spanne bis die Ermittlung genau ist. "Noch übrig"
## nur bei genauer Kenntnis (Stufe 2), sonst ist unbekannt, wie viel überhaupt da ist.
## traeger: Beute-Id -> Personen-Id für alles, was genommen oder schon abgegeben ist. namen: Personen-Id -> Vorname.
## Stückzahl und Gewicht (kg) der genommenen Beute und wie viele Stücke es gibt (ohne Dekoobjekte).
static func beute_zahlen(target: Dictionary, traeger: Dictionary) -> Dictionary:
	var z := {"genommen": 0, "anzahl": 0, "gewicht": 0.0}
	for l in target.loot:
		if bool(l.get("leer", false)):
			continue
		z.anzahl += 1
		if traeger.has(l.id):
			z.genommen += 1
			z.gewicht += float(l.weight)
	return z


static func beute_text(target: Dictionary, traeger: Dictionary, lvl: int, namen: Dictionary, zuladung := 0.0) -> String:
	var wert := {}
	var kg := {}
	var anzahl := 0
	var gesamt := 0
	for l in target.loot:
		if bool(l.get("leer", false)):
			continue  # Dekoobjekt: keine Beute
		wert[l.id] = int(l.value)
		kg[l.id] = float(l.weight)
		anzahl += 1
		gesamt += int(l.value)
	var genommen := 0
	var summe := 0
	var gewicht := 0.0
	var je := {}  # Personen-Id -> [Anzahl, Wert]
	for lid in traeger:
		if not wert.has(lid):
			continue
		var eintrag: Array = je.get(traeger[lid], [0, 0])
		eintrag[0] += 1
		eintrag[1] += int(wert[lid])
		je[traeger[lid]] = eintrag
		genommen += 1
		summe += int(wert[lid])
		gewicht += float(kg[lid])
	# Die Gesamtzahl kennt man erst ab Stufe 1 (Umsehen), vorher nur, was schon genommen ist
	var kopf := [Texte.t("beute.stand") % [genommen, anzahl, wert_text(summe, lvl), wert_text(gesamt, lvl)] if lvl >= 1 else Texte.t("beute.stand_ohne_zahl") % [genommen, wert_text(summe, lvl), wert_text(gesamt, lvl)]]
	if lvl >= 2:
		var rest := anzahl - genommen
		kopf.append(Texte.t("beute.komplett") if rest == 0 else Texte.t("beute.rest") % rest)
	if zuladung > 0.0:  # nur im Planer: in der Ausführung ist die Statuszeile dafür zu schmal
		kopf.append(Texte.t("beute.gewicht") % [gewicht, int(zuladung), maxf(0.0, zuladung - gewicht)])
	var personen: Array = []
	for pid in namen:
		if je.has(pid):
			personen.append(Texte.t("beute.person") % [namen[pid], je[pid][0], wert_text(je[pid][1], lvl)])
	var text := " · ".join(kopf)
	if not personen.is_empty():
		text += "  |  " + ", ".join(personen)
	return text


## Wandblöcke aus den W-Feldern des Grundrisses, ohne die Öffnungen (D Tür, F Fenster) und ohne Überlappung.
## So stoßen Ecken und Wandenden zusammen. Koordinaten in Feldern, Rechtecke als [x0, y0, x1, y1].
static func wand_bloecke(paint: Array) -> Array:
	var aussparungen := []
	for r in paint:
		if String(r[4]) == "D" or String(r[4]) == "F":
			aussparungen.append(_feld_rechteck(r))
	var out := []
	for r in paint:
		if String(r[4]) != "W":
			continue
		var stuecke := [_feld_rechteck(r)]
		for ab in aussparungen + out:
			var neu := []
			for st in stuecke:
				neu.append_array(_ohne(st, ab))
			stuecke = neu
		out.append_array(stuecke)
	return out


## Rechteck in Feldkoordinaten aus einer Zeile des Grundrisses (Unterfelder, 16 je Feld).
static func _feld_rechteck(r: Array) -> Array:
	return [float(r[0]) / 16.0, float(r[1]) / 16.0, float(r[2]) / 16.0, float(r[3]) / 16.0]


## Das Rechteck a ohne den Teil, den b überdeckt. Liefert höchstens vier Rechtecke.
static func _ohne(a: Array, b: Array) -> Array:
	var x0: float = maxf(a[0], b[0])
	var y0: float = maxf(a[1], b[1])
	var x1: float = minf(a[2], b[2])
	var y1: float = minf(a[3], b[3])
	if x0 >= x1 or y0 >= y1:
		return [a]
	var out := []
	if y0 > a[1]:
		out.append([a[0], a[1], a[2], y0])
	if y1 < a[3]:
		out.append([a[0], y1, a[2], a[3]])
	if x0 > a[0]:
		out.append([a[0], y0, x0, y1])
	if x1 < a[2]:
		out.append([x1, y0, a[2], y1])
	return out


## Vordere Wand, wenn eine Figur im Gebäude ist: Anteil der gerasterten Durchlässigkeit (0.5 = 50 % durchlässig).
const VORDERWAND_DRINNEN := 0.5

## Vornamen je Personen-Id, für die Beutezeile.
static func vornamen(team: Array) -> Dictionary:
	var out := {}
	for c in team:
		out[c.id] = String(c.name).split(" ")[0]
	return out



## Polizeizeit nach Alarm = Reaktionszeit + Fahrzeit vom Revier.
## Fahrzeit (Minuten) = Luftlinie (km) x 2,4 + 3 (Umweg durch das Straßennetz, Verkehr, Ausrücken).
## Tabelle POLIZEI: reaktion = Minuten bis die Streife ausrückt, km = Luftlinie vom Polizeirevier (Karte ~3 km breit).
## Die Spanne gilt nur für die Fahrt (FAHRT_SPANNE). Mit Informant steht der genaue Wert da.
const FAHRT_FAKTOR := 2.4
const FAHRT_PUFFER := 3.0
const FAHRT_SPANNE := 0.2
## Lauter Alarm (Mikrofon, Glasbruch, Lärm, Wache): die Streife ist in der Nähe, Eintreffen in dieser Spanne (Sekunden).
## Streife: fährt im Abstand um einen Mittelwert herum zufällig vorbei (Spielzeit). Der Mittelwert hängt von der
## Gesamtbeute ab (patrol_mittel_s). Sieht sie eine offene Tür oder ein offenes Fenster, schlägt sie Alarm.
const PATROL_SCHWANKUNG_S := 30.0
## Schutz des Hauptwegs (Haupttür, Hauptfenster): bleibt unbemerkt, bis das Team schließt, höchstens so lange.
const PATROL_SCHUTZ_HAUPTWEG_S := 90.0
## Zeit nach dem Öffnen, in der eine Tür unbemerkt bleibt: der Einbrecher kann sie schließen.
## Schonfrist für alle übrigen Türen und Fenster (Hintertür, Stahltür, Vitrinenzugänge).
const PATROL_GRACE_S := 30.0

## Mittlerer Streifenabstand nach Gesamtbeute: wenig Beute seltener, viel Beute öfter.
## Hehler: Anteil des Beutewerts, der beim Verkauf als Geld zurückkommt. "satz" gilt für alle Kategorien,
## "kat" überschreibt ihn für einzelne Beutearten. Drei Hehler mit je einem Schwerpunkt; alle kaufen alles.
const HEHLER_ORDER := ["bar", "kunst", "gold"]
## "karte": Lage auf dem Stadtplan (Anteil Breite, Anteil Höhe), wie bei den Orten.
const HEHLER := {
	"kunst": {"satz": 0.4, "kat": {"kunst": 0.8}, "karte": [0.72, 0.70]},
	"gold": {"satz": 0.4, "kat": {"schmuck": 0.8, "metall": 0.75}, "karte": [0.44, 0.36]},
	"bar": {"satz": 0.4, "kat": {"bargeld": 0.9}, "karte": [0.58, 0.52]},
}

## Verlustwarnung im Planer: Der erwartete Erlös reicht nicht für Honorare und Wagen.
static func verlustgefahr(erloes: int, kosten: int) -> bool:
	return erloes < kosten
const POSTEN_VORWARNUNG_S := 20.0  # Vorwarnzeit, die eine postierte Schmiere der Streife verschafft (Sekunden)
const POSTEN_DAUER_S := 20.0  # Dauer einer Postenwache (Sekunden)
const HAFT_TAGE := 2  # Tage Haft nach einer Festnahme (Spieltage)
const KATEGORIEN := ["kunst", "schmuck", "metall", "bargeld", "deko"]

## Auszahlung für eine Liste aus [Wert, Kategorie]-Paaren beim gewählten Hehler (ganze Euro).
static func auszahlung(beute: Array, hehler_id: String) -> int:
	var h: Dictionary = HEHLER.get(hehler_id, HEHLER[HEHLER_ORDER[0]])
	var summe := 0.0
	for b in beute:
		summe += float(b[0]) * float(h.kat.get(str(b[1]), h.satz))
	return int(round(summe))


## Was der Händler für Werkzeug, Kleidung und Wagen zurückgibt: die Hälfte des Kaufpreises.
static func rueckkauf(preis: int) -> int:
	return preis / 2

## Schätzung für die Planung, bevor man weiß, zu welchem Hehler man geht: Mittelwert über alle Hehler.
static func schaetzung(beute: Array) -> int:
	var summe := 0
	for id in HEHLER_ORDER:
		summe += auszahlung(beute, id)
	return int(round(float(summe) / HEHLER_ORDER.size()))

## Rang nach der Gesamtauszahlung aller Einbrüche: [Schwelle in €, Textschlüssel], aufsteigend.
const RANG := [[0, "rang.anfaenger"], [50000, "rang.einzelgaenger"], [200000, "rang.profi"], [500000, "rang.mr_big"]]

static func rang_key(auszahlung_gesamt: int) -> String:
	var key := str(RANG[0][1])
	for r in RANG:
		if auszahlung_gesamt >= int(r[0]):
			key = str(r[1])
	return key

static func patrol_mittel_s(target: Dictionary) -> float:
	var summe := 0
	for l in target.get("loot", []):
		summe += int(l.get("value", 0))
	if summe < 50000:
		return 180.0
	if summe < 118000:
		return 120.0
	return 60.0
const LAUT_MIN_S := 120.0
const LAUT_MAX_S := 240.0
const POLIZEI := {
	"kiosk": {"reaktion": 5.0, "km": 0.84},
	"kuriositaet": {"reaktion": 5.0, "km": 0.84},
	"testhaus": {"reaktion": 5.0, "km": 0.8},  # Prüfgebäude, nicht auf der Karte
}


## Polizeizeit eines Gebäudes: zeit in Sekunden (Simulation), lo/hi in Minuten (Spanne ohne Informant).
static func polizei(id: String) -> Dictionary:
	if not POLIZEI.has(id):
		return {"zeit": 60.0, "reaktion_s": 60.0, "fahrt_s": 0.0, "lo": 1.0, "hi": 1.0}  # ohne Eintrag: Standard von 60 s, wie bisher
	var p: Dictionary = POLIZEI[id]
	var fahrt: float = float(p.km) * FAHRT_FAKTOR + FAHRT_PUFFER
	var min_: float = float(p.reaktion) + fahrt
	return {"zeit": min_ * 60.0, "reaktion_s": float(p.reaktion) * 60.0, "fahrt_s": fahrt * 60.0, "lo": float(p.reaktion) + fahrt * (1.0 - FAHRT_SPANNE), "hi": float(p.reaktion) + fahrt * (1.0 + FAHRT_SPANNE)}


## Polizeizeit nach Alarm als Text: genau mit Informant, sonst als Spanne in Minuten.
static func police_text(target: Dictionary, exakt: bool) -> String:
	var p := polizei(str(target.get("id", "")))
	if exakt:
		return "%d Min." % maxi(1, roundi(float(p.zeit) / 60.0))
	var lo := maxi(1, roundi(float(p.lo)))
	var hi := maxi(lo, roundi(float(p.hi)))
	return "%d Min." % lo if lo == hi else "%d–%d Min." % [lo, hi]


static func _grp(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


## Weitere Orte der Stadt (auf dem Stadtplan, noch nicht spielbar). „ansicht“: anklickbar, mit Bild und Beschreibung.
const OTHER_PLACES := [
	{"id": "villa", "name": "ort.villa.name", "pos": [0.913, 0.284], "info": "ort.villa.info", "ansicht": true},
	{"id": "bank", "name": "ort.bank.name", "pos": [0.513, 0.273], "info": "ort.bank.info"},
	{"id": "auktion", "name": "ort.auktion.name", "pos": [0.700, 0.420], "info": "ort.auktion.info"},
	{"id": "theater", "name": "ort.theater.name", "pos": [0.373, 0.462], "info": "ort.theater.info", "ansicht": true},
	{"id": "hafen", "name": "ort.hafen.name", "pos": [0.833, 0.569], "info": "ort.hafen.info"},
	{"id": "bahnhof", "name": "ort.bahnhof.name", "pos": [0.143, 0.237], "info": "ort.bahnhof.info"},
	{"id": "schloss", "name": "ort.schloss.name", "pos": [0.837, 0.083], "info": "ort.schloss.info"},
	{"id": "buero", "name": "ort.buero.name", "pos": [0.900, 0.840], "info": "ort.buero.info", "ansicht": true},
	{"id": "archiv", "name": "ort.archiv.name", "pos": [0.180, 0.830], "info": "ort.archiv.info"},
	{"id": "museum", "name": "ort.museum.name", "pos": [0.470, 0.760], "info": "ort.museum.info", "ansicht": true},
	{"id": "labor", "name": "ort.labor.name", "pos": [0.280, 0.900], "info": "ort.labor.info"},
]


## Bedarf des Ziels nach Sicherungsstufe: je Stufe +5 auf jede Anforderung.
static func bedarf_now(stufe: int, id: String) -> Dictionary:
	var out := {}
	for k in TARGETS[id].bedarf:
		var b: Dictionary = TARGETS[id].bedarf[k].duplicate(true)
		b.wert = mini(SKILL_CAP, int(b.wert) + 5 * stufe)
		out[k] = b
	return out


## Ziel nach Sicherungsstufe: Schlösser und Alarmpanel schwerer, Mikrofone empfindlicher.
static func target_now(stufe: int, id: String) -> Dictionary:
	var t: Dictionary = TARGETS[id].duplicate(true)
	for d in t.doors:
		d.cplx = float(d.cplx) + 5.0 * stufe
	if t.has("panel"):
		t.panel.cplx = float(t.panel.cplx) + 5.0 * stufe
	for sn in t.sensors:
		sn.threshold = float(sn.threshold) - 2.0 * stufe
	t.bedarf = bedarf_now(stufe, id)
	t.stufe = stufe
	return t


