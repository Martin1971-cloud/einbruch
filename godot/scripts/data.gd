class_name GameData
extends RefCounted
## Spieldaten. Alle Namen, Orte und Werte sind eigene Erfindungen.
## Die Mechanik orientiert sich am Spielablauf der Open-Source-Portierung
## (Planung mit Aktions-Timelines, Wachrouten, Lärm, Spuren, Fahndung).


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

## Reihenfolge der Gebäude: jedes erfolgreiche Gebäude schaltet die Werkzeuge und Autos der nächsten Stufe frei.
## Testhilfen (Beispielteam, Beispielplan) im Spiel anzeigen. Im Spiel ausgeblendet; zum Testen auf true setzen.
const TESTHILFEN := false

const ORDER := ["kiosk", "kuriositaet"]  # auswählbare Gebäude in Reihenfolge; jeder Erfolg schaltet das nächste frei
## Gebäude für die Sicherungsstufen: das Testgebäude zählt mit, ist aber nicht auf der Karte wählbar.
const STUFEN_GEBAEUDE := ["kiosk", "testhaus"]

## Fahrzeuge: gemietet (Limousine, Miete je Einbruch) oder gekauft. "stufe" = Anzahl erfolgreicher Gebäude, ab der es zu haben ist.
const CARS := {
	"limo": {"id": "limo", "name": "fahrzeug.limo.name", "bild": "res://assets/fahrzeuge/limo_seite.png", "seite": "res://assets/fahrzeuge/limo_seite.png", "rent": 1500, "price": 0, "eta_base": 20.0, "speed": 145.0, "ps": 150.0, "laderaum": "mittel", "auffaelligkeit": 1.0, "stufe": 0,
		"info": "fahrzeug.limo.info"},
	"kleinwagen": {"id": "kleinwagen", "name": "fahrzeug.kleinwagen.name", "bild": "res://assets/fahrzeuge/kleinwagen_seite.png", "seite": "res://assets/fahrzeuge/kleinwagen_seite.png", "rent": 0, "price": 8000, "eta_base": 18.0, "speed": 130.0, "ps": 120.0, "laderaum": "klein", "auffaelligkeit": 0.7, "stufe": 0,
		"info": "fahrzeug.kleinwagen.info"},
	"kleinlaster": {"id": "kleinlaster", "name": "fahrzeug.kleinlaster.name", "bild": "res://assets/fahrzeuge/kleinlaster_seite.png", "seite": "res://assets/fahrzeuge/kleinlaster_seite.png", "rent": 0, "price": 12000, "eta_base": 18.0, "speed": 140.0, "ps": 130.0, "laderaum": "gross", "auffaelligkeit": 0.9, "stufe": 1,
		"info": "fahrzeug.kleinlaster.info"},
	"kombi": {"id": "kombi", "name": "fahrzeug.kombi.name", "bild": "res://assets/fahrzeuge/kombi_seite.png", "seite": "res://assets/fahrzeuge/kombi_seite.png", "rent": 0, "price": 15000, "eta_base": 16.0, "speed": 160.0, "ps": 200.0, "laderaum": "gross", "auffaelligkeit": 1.0, "stufe": 1,
		"info": "fahrzeug.kombi.info"},
	"sport": {"id": "sport", "name": "fahrzeug.sport.name", "bild": "res://assets/fahrzeuge/sport_seite.png", "seite": "res://assets/fahrzeuge/sport_seite.png", "rent": 0, "price": 42000, "eta_base": 12.0, "speed": 220.0, "ps": 400.0, "laderaum": "klein", "auffaelligkeit": 1.8, "stufe": 2,
		"info": "fahrzeug.sport.info"},
}

## Polizeifahrzeuge: die Szene wählt pro Einbruch zufällig eines.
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

const FLAGS := ["tuer", "alarm"]
const FLAG_NAMES := {"tuer": "signal.tuer", "alarm": "signal.alarm"}

const ACTION_NAMES := {
	"MOVE": "aktion.MOVE",
	"TOOL": "aktion.TOOL",
	"OPEN": "aktion.OPEN",
	"CLOSE": "aktion.CLOSE",
	"TAKE": "aktion.TAKE",
	"WAIT": "aktion.WAIT",
	"POSTEN": "aktion.POSTEN",
	"CALL_CAR": "aktion.CALL_CAR",
	"FLAG_SET": "aktion.FLAG_SET",
	"FLAG_WAIT": "aktion.FLAG_WAIT",
	"NEUTRALIZE": "aktion.NEUTRALIZE",
}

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


## Oberflächen: eine Quelle der Wahrheit. Jede Kachel hat eine ID, eine Art (boden, wand, fenster, aussen)
## und die Datei in assets/tiles/. Gebäude verweisen nur auf diese IDs (siehe oberflaeche()).
const OBERFLAECHEN := {
	"parkett": {"art": "boden", "datei": "parkett"},
	"teppich": {"art": "boden", "datei": "teppich"},
	"laeufer": {"art": "boden", "datei": "laeufer"},
	"boden_dielen": {"art": "boden", "datei": "boden_dielen"},
	"boden_eiche": {"art": "boden", "datei": "boden_eiche"},
	"boden_schachbrett": {"art": "boden", "datei": "boden_schachbrett"},
	"boden_marmor": {"art": "boden", "datei": "boden_marmor"},
	"boden_paket_eiche": {"art": "boden", "datei": "boden_paket_eiche"},
	"laminate_floor_02": {"art": "boden", "datei": "laminate_floor_02"},
	"ambient_holz_tuer": {"art": "holz", "datei": "ambient_holz_tuer"},
	"ambient_holz_treppe": {"art": "holz", "datei": "ambient_holz_treppe"},
	"vorplatz_granit": {"art": "boden", "datei": "vorplatz_granit"},
	"vorplatz_klinker": {"art": "boden", "datei": "vorplatz_klinker"},
	"vorplatz_kopfstein": {"art": "boden", "datei": "vorplatz_kopfstein"},
	"vorplatz_gehweg": {"art": "boden", "datei": "vorplatz_gehweg"},
	"vorplatz_sandstein": {"art": "boden", "datei": "vorplatz_sandstein"},
	"wand_putz": {"art": "wand", "datei": "wand_putz"},
	"schiffsboden": {"art": "boden", "datei": "schiffsboden"},
	"fliese_quadrat_beige": {"art": "boden", "datei": "fliese_quadrat_beige"},
	"kalkputz": {"art": "wand", "datei": "kalkputz"},
	"vertaefelung": {"art": "wand", "datei": "vertaefelung"},
	"wand_streifen": {"art": "wand", "datei": "wand_streifen"},
	"wand_damast_gruen": {"art": "wand", "datei": "wand_damast_gruen"},
	"wand_damast_rot": {"art": "wand", "datei": "wand_damast_rot"},
	"mauer": {"art": "wand", "datei": "mauer"},
	"wand_quader": {"art": "wand", "datei": "aussen_quader"},
	"fenster": {"art": "fenster", "datei": "fenster"},
	"rasen": {"art": "aussen", "datei": "rasen"},
	"aussen_backstein": {"art": "aussen", "datei": "aussen_backstein"},
	"aussen_quader": {"art": "aussen", "datei": "aussen_quader"},
	"aussen_putz": {"art": "aussen", "datei": "aussen_putz"},
	"aussen_naturstein": {"art": "aussen", "datei": "aussen_naturstein"},
}

## Kachel für Boden oder Wand eines Gebäudes; ohne Angabe bleibt es beim Standard (parkett, mauer).
## Türmodell (Grab3D, CC0): Zarge "door_body" und Blatt "door_leaf". Die Höhe ist die Modellhöhe in Metern; die Zarge wird auf die Öffnung gestreckt.
const TUER_MODELL := {"pfad": "res://assets/objekte/tueren/tuer.glb", "hoehe": 2.073}
# Holzfarbe des Blatts: die Blatt-Textur des Modells ist violett (Platzhalter im Download), das Blatt bekommt deshalb diese Farbe
const TUER_BLATT_FARBE := Color(0.42, 0.28, 0.16)
# Holzfarbe der Zarge: auch die Zargen-Textur des Modells ist nur eine Platzhalter-Vorlage (creme-weißes UV-Layout)
const TUER_RAHMEN_FARBE := Color(0.36, 0.24, 0.14)
## Haustür (Tür mit stil "haus"): schweres dunkles Holz, Eisenbänder und eine Steinzarge
## Tönung über der Holztextur des Blatts: dunkler als die Vorlage, damit es wie eine schwere Haustür wirkt
const HAUSTUER_HOLZ_TOENUNG := Color(1.0, 0.8, 0.56)
const HAUSTUER_BAND_FARBE := Color(0.12, 0.12, 0.13)
const HAUSTUER_STEIN_FARBE := Color(0.52, 0.47, 0.40)
## Höhe der Eisenbänder als Anteil der Blatthöhe
const HAUSTUER_BAENDER := [0.2, 0.5, 0.8]
## Breite der Steinpfosten neben der Öffnung, in m
const HAUSTUER_PFOSTEN_BREITE := 0.24
## Fenster: Holzrahmen und Flügel, Glas leicht blau und durchsichtig
const FENSTER_RAHMEN_FARBE := Color(0.6, 0.42, 0.26)
const FENSTER_GLAS_FARBE := Color(0.25, 0.33, 0.38, 0.12)
## 3D-Bild der Vitrine (freigestellt, aufrecht stehend im Feingrundriss).
## 3D-Bilder der Vitrine: Körper ohne Deckel (aufrecht) und Deckel (flach, schwenkt an der Rückkante).
## Vitrine nach Blickrichtung (Blender-Rendering, Variante A). Gleiche Box je Richtung, damit der Maßstab überall passt.
const VITRINE_KORPUS_BILD := {
	"west": "res://assets/objekte/einrichtung/vitrine_a/korpus_west.png",
	"ost": "res://assets/objekte/einrichtung/vitrine_a/korpus_ost.png",
	"nord": "res://assets/objekte/einrichtung/vitrine_a/korpus_nord.png",
	"sued": "res://assets/objekte/einrichtung/vitrine_a/korpus_sued.png",
}
const VITRINE_DECKEL_BILD := {
	"west": "res://assets/objekte/einrichtung/vitrine_a/deckel_west.png",
	"ost": "res://assets/objekte/einrichtung/vitrine_a/deckel_ost.png",
	"nord": "res://assets/objekte/einrichtung/vitrine_a/deckel_nord.png",
	"sued": "res://assets/objekte/einrichtung/vitrine_a/deckel_sued.png",
}
## Stehende Treppenbilder: Erdgeschoss (steigt) und Obergeschoss (Abgang nach unten).
# Lange Vitrine: fünf Felder, eine Fläche ohne Trennwände. Die Bilder sind mit PX_PRO_M skaliert, nicht auf Felder.
const VITRINE_LANG_LAENGE := 5
const VITRINE_LANG_PX_PRO_M := 1024.0 / 5.6
const VITRINE_LANG_KORPUS_BILD := {
	"sued": "res://assets/objekte/einrichtung/vitrine_lang/korpus_sued.png",
	"west": "res://assets/objekte/einrichtung/vitrine_lang/korpus_west.png",
	"nord": "res://assets/objekte/einrichtung/vitrine_lang/korpus_nord.png",
	"ost": "res://assets/objekte/einrichtung/vitrine_lang/korpus_ost.png",
}
const VITRINE_LANG_DECKEL_BILD := {
	"sued": "res://assets/objekte/einrichtung/vitrine_lang/deckel_sued.png",
	"west": "res://assets/objekte/einrichtung/vitrine_lang/deckel_west.png",
	"nord": "res://assets/objekte/einrichtung/vitrine_lang/deckel_nord.png",
	"ost": "res://assets/objekte/einrichtung/vitrine_lang/deckel_ost.png",
}
# Treppe als Geometrie: Steigung je Stufe und Trittlänge in m, Höhe des Geländers über der Stufe
const TREPPE_STUFENHOEHE := 0.2
## Das Läuferbild zeigt zwei Stufen, es wiederholt sich entlang der Treppe.
const TREPPE_BILD_STUFEN := 2
const TREPPE_TRITTTIEFE := 0.3
const TREPPE_GELAENDER_HOEHE := 0.9
const TREPPE_LAEUFER := "res://assets/objekte/einrichtung/treppe_laeufer.png"
## Geländer: warmes Messing
const TREPPE_GELAENDER_FARBE := Color(0.92, 0.66, 0.25)
## Warmer Farbton über dem Läuferbild. Werte über 1 hellen es auf.
const TREPPE_LAEUFER_TOENUNG := Color(1.55, 1.3, 1.0)
## Tönung über der Holzkachel der rechten Treppenseite
const TREPPE_HOLZ_TOENUNG := Color(1.9, 1.55, 1.2)
## Holzwand an den Seiten der Treppe: so hoch über der Schräge (Meter), damit sie von oben sichtbar bleibt.
const TREPPE_VERKLEIDUNG_UEBER := 0.6
## 3D-Bild des Schreibtischs (freigestellt, aufrecht stehend) mit Breite zu Höhe.
## 3D-Bild der Theke von oben (freigestellt, flach): liegt auf der Oberkante, Breite zu Länge wie der Grundriss 1 zu 3.
const THEKE_BILD := "res://assets/objekte/einrichtung/theke_draufsicht.png"
## 3D-Bild der Frontseite der Theke (Schubladenfronten, drei Felder nebeneinander), liegt an der Raumseite.
const THEKE_FRONT_BILD := "res://assets/objekte/einrichtung/theke_front.png"
const KASSE_AUFSATZ_BILD := "res://assets/objekte/einrichtung/kasse_aufsatz.png"
## Echte Höhe der Einrichtung in Metern (Oberkante des Bildes). Die Breite folgt aus dem Bild,
## damit kein Möbelstück gestreckt wird. Gleiche Größen wie in der Raumbeschreibung.
const OBJEKT_HOEHE := {"H": 1.15, "stuhl": 0.9, "sessel": 1.0, "pflanze": 1.2, "kasse": 0.5, "rundtisch": 0.75, "tisch": 0.75}
## Möbel und Deko in vier Blickrichtungen (Sitz, Vorderseite und Front zeigen dorthin), gerendert im Stil der Vitrine A.
## Alle Bilder haben denselben Maßstab (MOEBEL_PX_PRO_M Pixel je Meter), die Breite folgt aus dem Bild.
const MOEBEL_PX_PRO_M := 512.0 / 3.4
# Anteil der Bildhöhe, auf dem die Tischplatte im Möbelbild liegt (von unten): dort liegt Beute, die auf dem Möbel steht
const MOEBEL_PLATTE_ANTEIL := 0.65
const MOEBEL_BILD := {
	"kommode": {"sued": "res://assets/objekte/einrichtung/moebel_neu/kommode_sued.png", "west": "res://assets/objekte/einrichtung/moebel_neu/kommode_west.png", "nord": "res://assets/objekte/einrichtung/moebel_neu/kommode_nord.png", "ost": "res://assets/objekte/einrichtung/moebel_neu/kommode_ost.png"},
	"regal": {"sued": "res://assets/objekte/einrichtung/moebel_neu/regal_sued.png", "west": "res://assets/objekte/einrichtung/moebel_neu/regal_west.png", "nord": "res://assets/objekte/einrichtung/moebel_neu/regal_nord.png", "ost": "res://assets/objekte/einrichtung/moebel_neu/regal_ost.png"},
	"schreibtisch": {"sued": "res://assets/objekte/einrichtung/moebel_neu/schreibtisch_sued.png", "west": "res://assets/objekte/einrichtung/moebel_neu/schreibtisch_west.png", "nord": "res://assets/objekte/einrichtung/moebel_neu/schreibtisch_nord.png", "ost": "res://assets/objekte/einrichtung/moebel_neu/schreibtisch_ost.png"},
	"tisch": {"sued": "res://assets/objekte/einrichtung/moebel_neu/tisch_sued.png", "west": "res://assets/objekte/einrichtung/moebel_neu/tisch_west.png", "nord": "res://assets/objekte/einrichtung/moebel_neu/tisch_nord.png", "ost": "res://assets/objekte/einrichtung/moebel_neu/tisch_ost.png"},
	"rundtisch": {"sued": "res://assets/objekte/einrichtung/moebel_neu/rundtisch_sued.png", "west": "res://assets/objekte/einrichtung/moebel_neu/rundtisch_west.png", "nord": "res://assets/objekte/einrichtung/moebel_neu/rundtisch_nord.png", "ost": "res://assets/objekte/einrichtung/moebel_neu/rundtisch_ost.png"},
	"stuhl": {"sued": "res://assets/objekte/einrichtung/moebel_neu/stuhl_sued.png", "west": "res://assets/objekte/einrichtung/moebel_neu/stuhl_west.png", "nord": "res://assets/objekte/einrichtung/moebel_neu/stuhl_nord.png", "ost": "res://assets/objekte/einrichtung/moebel_neu/stuhl_ost.png"},
	"sessel": {"sued": "res://assets/objekte/einrichtung/moebel_neu/sessel_sued.png", "west": "res://assets/objekte/einrichtung/moebel_neu/sessel_west.png", "nord": "res://assets/objekte/einrichtung/moebel_neu/sessel_nord.png", "ost": "res://assets/objekte/einrichtung/moebel_neu/sessel_ost.png"},
	"pflanze": {"sued": "res://assets/objekte/einrichtung/moebel_neu/pflanze_sued.png", "west": "res://assets/objekte/einrichtung/moebel_neu/pflanze_west.png", "nord": "res://assets/objekte/einrichtung/moebel_neu/pflanze_nord.png", "ost": "res://assets/objekte/einrichtung/moebel_neu/pflanze_ost.png"},
	"sessel_ph": {"sued": "res://assets/objekte/einrichtung/poly_haven/sessel_sued.png", "west": "res://assets/objekte/einrichtung/poly_haven/sessel_west.png", "nord": "res://assets/objekte/einrichtung/poly_haven/sessel_nord.png", "ost": "res://assets/objekte/einrichtung/poly_haven/sessel_ost.png"},
	"stuhl_ph": {"sued": "res://assets/objekte/einrichtung/poly_haven/stuhl_sued.png", "west": "res://assets/objekte/einrichtung/poly_haven/stuhl_west.png", "nord": "res://assets/objekte/einrichtung/poly_haven/stuhl_nord.png", "ost": "res://assets/objekte/einrichtung/poly_haven/stuhl_ost.png"},
	"tisch_ph": {"sued": "res://assets/objekte/einrichtung/poly_haven/tisch_sued.png", "west": "res://assets/objekte/einrichtung/poly_haven/tisch_west.png", "nord": "res://assets/objekte/einrichtung/poly_haven/tisch_nord.png", "ost": "res://assets/objekte/einrichtung/poly_haven/tisch_ost.png"},
	"regal_echt": {"sued": "res://assets/objekte/einrichtung/kurio_echt/regal_sued.png", "west": "res://assets/objekte/einrichtung/kurio_echt/regal_west.png", "nord": "res://assets/objekte/einrichtung/kurio_echt/regal_nord.png", "ost": "res://assets/objekte/einrichtung/kurio_echt/regal_ost.png"},
	"sessel_echt": {"sued": "res://assets/objekte/einrichtung/kurio_echt/sessel_sued.png", "west": "res://assets/objekte/einrichtung/kurio_echt/sessel_west.png", "nord": "res://assets/objekte/einrichtung/kurio_echt/sessel_nord.png", "ost": "res://assets/objekte/einrichtung/kurio_echt/sessel_ost.png"},
	"stuhl_echt": {"sued": "res://assets/objekte/einrichtung/kurio_echt/stuhl_sued.png", "west": "res://assets/objekte/einrichtung/kurio_echt/stuhl_west.png", "nord": "res://assets/objekte/einrichtung/kurio_echt/stuhl_nord.png", "ost": "res://assets/objekte/einrichtung/kurio_echt/stuhl_ost.png"},
	"theke_echt": {"sued": "res://assets/objekte/einrichtung/kurio_echt/theke_sued.png", "west": "res://assets/objekte/einrichtung/kurio_echt/theke_west.png", "nord": "res://assets/objekte/einrichtung/kurio_echt/theke_nord.png", "ost": "res://assets/objekte/einrichtung/kurio_echt/theke_ost.png"},
	"tisch_echt": {"sued": "res://assets/objekte/einrichtung/kurio_echt/tisch_sued.png", "west": "res://assets/objekte/einrichtung/kurio_echt/tisch_west.png", "nord": "res://assets/objekte/einrichtung/kurio_echt/tisch_nord.png", "ost": "res://assets/objekte/einrichtung/kurio_echt/tisch_ost.png"},
	"schrank_echt": {"sued": "res://assets/objekte/einrichtung/kurio_echt/schrank_sued.png", "west": "res://assets/objekte/einrichtung/kurio_echt/schrank_west.png", "nord": "res://assets/objekte/einrichtung/kurio_echt/schrank_nord.png", "ost": "res://assets/objekte/einrichtung/kurio_echt/schrank_ost.png"},
	"pflanze_echt": {"sued": "res://assets/objekte/einrichtung/kurio_echt/pflanze_sued.png", "west": "res://assets/objekte/einrichtung/kurio_echt/pflanze_west.png", "nord": "res://assets/objekte/einrichtung/kurio_echt/pflanze_nord.png", "ost": "res://assets/objekte/einrichtung/kurio_echt/pflanze_ost.png"},
	"schrank_ph": {"sued": "res://assets/objekte/einrichtung/poly_haven/schrank_sued.png", "west": "res://assets/objekte/einrichtung/poly_haven/schrank_west.png", "nord": "res://assets/objekte/einrichtung/poly_haven/schrank_nord.png", "ost": "res://assets/objekte/einrichtung/poly_haven/schrank_ost.png"},
	"zeitung": {"sued": "res://assets/objekte/einrichtung/moebel_neu/zeitung_sued.png", "west": "res://assets/objekte/einrichtung/moebel_neu/zeitung_west.png", "nord": "res://assets/objekte/einrichtung/moebel_neu/zeitung_nord.png", "ost": "res://assets/objekte/einrichtung/moebel_neu/zeitung_ost.png"},
}
## 3D-Bild des Tresors im geschlossenen Zustand (freigestellt, aufrecht stehend, Tür im Bild).
const SAFE_KORPUS_BILD := "res://assets/objekte/einrichtung/safe_korpus.png"
## 3D-Bild des Regals (freigestellt, aufrecht stehend) und sein Verhältnis Breite zu Höhe.
## Grundriss-Code eines Möbelstücks ohne Beute und sein Typ im Bildschlüssel MOEBEL_BILD.
const MOEBEL_TYP_FUER_CODE := {"R": "regal", "G": "kommode", "P": "schreibtisch", "Z": "zeitung", "E": "sessel", "U": "stuhl", "L": "tisch", "M": "rundtisch", "N": "pflanze", "V": "sessel_ph", "X": "stuhl_ph", "Y": "tisch_ph", "A": "schrank_ph"}
## Grundriss-Codes der Möbel, die der Planer neu einsetzen kann (Sessel, Stuhl, Tisch, Rundtisch, Pflanze).
## V, X, Y, A sind die Poly-Haven-Varianten von Sessel, Stuhl, Tisch und Schrank.
## Sie blockieren Laufwege und Sicht. Entspricht den neuen Zeichen in tools/openplan_karte.py (MOEBEL_AUS).
const MOEBEL_NEU_CODES := ["E", "U", "L", "M", "N", "V", "X", "Y", "A"]
## Draufsicht-Grafik je Tür: Dateistamm in assets/objekte/zustand/2d (stamm_zu.png, stamm_offen.png). Ohne Eintrag gilt "tuer".
## Wandbild der Einrichtung (Deko "bild"): flache Bildfläche auf der Wand.
const GEMAELDE_BILD := "res://assets/objekte/einrichtung/wandbild_landschaft.png"
const TUER_ZUSTAND_2D := {
	"eingangstuer": "tuer",
	"stahltuer": "stahltuer",
}
## Fenster in 3D: Öffnung und Fenstermodell (Grab3D, CC0, Flügel mit Glas).
# Fensteröffnung in Metern über dem Boden: Brüstung (Unterkante) und Sturz (Oberkante). Das Modell füllt sie, darüber und darunter ist Wand.
const FENSTER_BRUSTHOEHE := 0.45
const FENSTER_STURZHOEHE := 2.15
# Modellmaße in Metern (Breite und Höhe des unverzerrten Modells); es wird auf die Öffnung gestreckt
const FENSTER_MODELL := {"pfad": "res://assets/objekte/tueren/fenster.glb", "breite": 1.1, "hoehe": 1.23}
# Beute, die flach auf einer Möbelplatte liegt (Zieldaten "bild_unter"): Pergament-Farbe des Blatts und der Rollen
const FLACHE_BEUTE_FARBE := Color(0.9, 0.84, 0.66)
# Abstand des Blatts vor dem Möbelbild, in Richtung Kamera (m): groß genug, dass die Fläche des Bildes es nicht verdeckt
const FLACHE_BEUTE_VOR_BILD := 0.15
## Innenansicht des offenen Safes (3D), erscheint bei geöffneter Tresortür.
const SAFE_OFFEN_BILD := "res://assets/objekte/zustand/3d/safe_offen.png"

static func oberflaeche(target: Dictionary, art: String, standard: String) -> String:
	return str(target.get("oberflaeche", {}).get(art, standard))

static func portrait_path(id: String) -> String:
	var key: String = PORTRAIT.get(id, "")
	return "res://assets/portraits/%s.png" % key if key != "" else ""


## Beutetabelle: ein Eintrag je Beutestück. Name, Gewicht (kg), Größe und Icon stehen nur hier.
## Größe für den Fluchtwagen: klein, mittel, gross. Ein Stück passt in den Wagen, wenn seine Größe nicht über
## dem Laderaum liegt (CARS.laderaum). Icons: assets/icons/loot/.
const SIZE_RANK := {"klein": 0, "mittel": 1, "gross": 2}
const ITEMS := {
	"kasse": {"name": "beute.kasse.name", "gewicht": 0.5, "groesse": "mittel", "icon": "kasse"},
	# Dekoration: nichts drin, nur zum Öffnen und Durchsuchen (kein Wert)
	"deko_regal": {"name": "deko.regal.name", "gewicht": 0, "groesse": "klein"},
	"deko_kommode_2": {"name": "deko.kommode.name", "gewicht": 0, "groesse": "klein"},
	"deko_regal_3": {"name": "deko.regal.name", "gewicht": 0, "groesse": "klein"},
	"deko_zeitung": {"name": "deko.zeitung.name", "gewicht": 0, "groesse": "klein"},
	"deko_vitrine": {"name": "deko.vitrine.name", "gewicht": 0, "groesse": "klein"},
	"deko_zeitung_2": {"name": "deko.zeitung.name", "gewicht": 0, "groesse": "klein"},
	"deko_tisch": {"name": "deko.tisch.name", "gewicht": 0, "groesse": "klein"},
	"deko_regal_4": {"name": "deko.regal.name", "gewicht": 0, "groesse": "klein"},
	"safe": {"name": "beute.safe.name", "gewicht": 2.5, "groesse": "mittel", "icon": "tresor"},
	"gemaelde": {"name": "beute.gemaelde.name", "gewicht": 2, "groesse": "gross"},
	"landschaft": {"name": "beute.landschaft.name", "gewicht": 2, "groesse": "gross"},
	"portraet": {"name": "beute.portraet.name", "gewicht": 2, "groesse": "gross"},
	"skulptur": {"name": "beute.skulptur.name", "gewicht": 7, "groesse": "gross", "icon": "bronzestatue"},
	"diamant": {"name": "beute.diamant.name", "gewicht": 1, "groesse": "klein"},
	"diamantring": {"name": "beute.diamantring.name", "gewicht": 1, "groesse": "klein"},
	"perlen": {"name": "beute.perlen.name", "gewicht": 1, "groesse": "klein"},
	"gemmen": {"name": "beute.gemmen.name", "gewicht": 1, "groesse": "klein"},
	"muenzen": {"name": "beute.muenzen.name", "gewicht": 3, "groesse": "mittel", "icon": "muenzsammlung"},
	"muenzen_og": {"name": "beute.muenzen_og.name", "gewicht": 3, "groesse": "mittel"},
	"goldbarren": {"name": "beute.goldbarren.name", "gewicht": 6, "groesse": "mittel"},
	"uhren": {"name": "beute.uhren.name", "gewicht": 3, "groesse": "mittel"},
	"besteck": {"name": "beute.besteck.name", "gewicht": 4, "groesse": "mittel"},
	"kassette": {"name": "beute.kassette.name", "gewicht": 5, "groesse": "mittel"},
	"pergamente": {"name": "beute.pergamente.name", "gewicht": 2, "groesse": "mittel"},
	"tresor": {"name": "beute.tresor.name", "gewicht": 6, "groesse": "mittel"},
}


## Setzt Name, Gewicht, Größe und Icon aus ITEMS in die Beute jedes Ziels ein. Die Ziele enthalten nur ID, Position, Wert.
## Anzeigenamen der Türen, des Alarmpanels und der Orte. Beute steht in ITEMS, Wachen und Figuren bei ihren Listen.
const NAMEN := {
	"eingangstuer": "name.eingangstuer", "stahltuer": "name.stahltuer", "schaufenster": "name.schaufenster", "fenster_ost_1": "name.fenster", "fenster_ost_3": "name.fenster", "fenster_sued_1": "name.fenster", "tresortuer": "name.tresortuer",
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
			var it: Dictionary = ITEMS[e.id]
			var m: Dictionary = e.duplicate(true)
			m["name"] = it.name
			m["weight"] = float(it.gewicht)
			m["size"] = it.groesse
			liste.append(m)
		z["loot"] = liste
		for d in z.doors:
			d["name"] = name_von(d.id)
		if z.has("panel"):
			z.panel["name"] = name_von(z.panel.id)
		out[zid] = z
	return out


static var TARGETS := _mit_beute(ZIELE_ROH)


const ZIELE_ROH := {
	"kiosk": {
		"id": "kiosk",
		"karte": [0.3, 0.62],  # Ort auf dem Stadtplan (Anteil Breite, Anteil Höhe)
		"oberflaeche": {"boden": "schiffsboden", "wand": "kalkputz", "aussen": "aussen_backstein"},
		"sprecher": "karl_oster",
		"hauptweg": ["eingangstuer"],  # Haupteingang und Schwachstelle: Schutz der Streife bis zum Schließen
		# Original (TCBUILD.DAT, Nr. 10): Polizeizeit 600 s, Lautstärkegrenze 200, keine Wache
		"guard_rate": 10.0,   # Wachrate (Original GRate): bestimmt das Polizeitempo
		"escape_km": 10.0,    # Fluchtweg in km (Original EscapeRouteLength)
		"max_volume": 200.0,
		"name": "ziel.kiosk.name",
		"info": "ziel.kiosk.info",
		"desc": "ziel.kiosk.desc",
		# Grundriss aus den Originaldaten (tools/make_kiosk_grundriss.py, TOBAETA0.DAT / TCBUILD.DAT).
		# Pixel des Originals = Unterfelder (SUB 16). Ein Feld = 16 Pixel.
		"map": [
			"oooooWWWWWWWWWWooooo",
			"oooooW..S.....Wooooo",
			"oooooW.....K..Wooooo",
			"oooooW.....C..Wooooo",
			"oooooW...U.C..Wooooo",
			"oooooW........Wooooo",
			"oooooWWWDWWWWWWooooo",
			"oooooooooooooooooooo",
			"oooooooooooooooooooo",
			"oooooooooooooooooooo",
			"oooooooooooooooooooo",
			"oooooooooooooooooooo",
			],
		"fine": {
			"sub": 16, "w": 320, "h": 192, "bg": "o",
			"paint": [
					# Raster: 1 Feld = 16 Unterfelder, Wand = 1 Feld, Innenraum 8 x 5 Felder (Feldkarte oben)
					[96, 16, 224, 96, "."],     # Innenraum
					[80, 0, 240, 16, "W"],      # Nordwand
					[80, 0, 96, 112, "W"],      # Westwand (Schaufenster in Zeile 3)
					[224, 0, 240, 112, "W"],    # Ostwand
					[80, 96, 128, 112, "W"],    # Südwand links der Tür
					[144, 96, 240, 112, "W"],   # Südwand rechts der Tür
					[128, 96, 144, 112, "D"],   # Eingangstür: 1 Feld, Südwand, Mitte
					[80, 48, 96, 64, "F"],      # Schaufenster (Glas): ein Feld in der Westwand, von außen mit dem Glasschneider öffnen
					[128, 16, 144, 32, "S"],    # Wertschrank: 1 x 1 Feld an der Nordwand, Vorderseite nach Süden
					[176, 32, 192, 80, "H"],    # Theke: 1 x 3 Felder, Mitte des Raums an der Ostseite (Kasse vorn, Verkäufer dahinter)
					[176, 48, 192, 64, "K"],    # Kasse auf der Mitte der Theke
					[96, 64, 112, 80, "Z"],     # Zeitungsständer an der Westwand, Feld (6,4): in der Südreihe würde die Vorderwand die Figur und das Stück verdecken
					[96, 16, 112, 32, "R"],     # Regal in der Nordwestecke (Dekoration, Kollision wie Vitrine)
				[144, 64, 160, 80, "U"],
			],
		},
		"doors": [
			{"pos": [8, 6], "id": "eingangstuer", "res": 20, "cplx": 20, "locked": true},
			{"pos": [5, 3], "id": "schaufenster", "res": 15, "cplx": 15, "locked": true, "kind": "glas"},
		],
		"points": {
			"aussen_eingang": [8, 7],
			"eingangstuer": [8, 6],
			"verkaufsraum": [7, 3],
			"kasse": [11, 2],
			"safe": [8, 1],
			"fluchtwagen": [4, 7],
		},
		"rooms": [
			{"name": "ziel.kiosk.raum.1.name", "pos": [8, 3]},
		],
		"sensors": [],
		"loot": [
			{"id": "kasse", "pos": [11, 2], "kat": "bargeld", "value": 6000},
			# Wertschrank (Original: Geld 500 g und eine Zigarrenkiste 2 kg, im selben Behälter)
			# Aufteilung: Geld 16.000 € (500 g), Zigarrenkiste 6.000 € (2 kg). Im Spiel ein Beutestück.
			{"id": "deko_regal", "pos": [6, 1], "kat": "deko", "value": 0, "weight": 0.0, "size": "klein", "open": false, "leer": true},
			{"id": "deko_zeitung", "pos": [6, 4], "kat": "deko", "value": 0, "weight": 0.0, "size": "klein", "open": false, "leer": true},
			{"id": "safe", "pos": [8, 1], "kat": "bargeld", "value": 22000, "parts": [["ziel.kiosk.teil.safe.0", 16000], ["ziel.kiosk.teil.safe.1", 6000]]},
		],
		"guards": [],
		"facts": [
			["Lage", "ziel.kiosk.fakt.Lage"],
			["oeffnung", "ziel.kiosk.fakt.oeffnung"],
			["wache", "ziel.kiosk.fakt.wache"],
			["ueberwachung", "ziel.kiosk.fakt.ueberwachung"],
			["besonderheit", "ziel.kiosk.fakt.besonderheit"],
		],
		"bedarf": {
			"TECH": {"wert": 25, "grund": "ziel.kiosk.grund.TECH"},
			"FORCE": {"wert": 25, "grund": "ziel.kiosk.grund.FORCE"},
			"FAHREN": {"wert": 20, "grund": "ziel.kiosk.grund.FAHREN"},
		},
		"dialog": "ziel.kiosk.dialog",
		"fence": 0.6,
		"price_intel": 200,
	},
	"kuriositaet": {
		"id": "kuriositaet",
		"karte": [0.45, 0.66],  # Ort auf dem Stadtplan (Anteil Breite, Anteil Höhe)
		"sprecher": "paul_renner",
		"guard_rate": 10.0,   # keine Wache: die Polizei kommt nur über Streifen, wenn eine Tür oder ein Fenster zu lange offen steht (ein Dietrich-Einsatz allein löst nichts aus)
		"escape_km": 10.0,
		"max_volume": 200.0,
		"oberflaeche": {"boden": "laminate_floor_02", "vorplatz": "vorplatz_sandstein", "wand": "vertaefelung", "wand_vorn": "wand_quader", "aussen": "aussen_quader"},
		"vorplatz_ab": 160,
		# Helligkeit des Innenbodens (1 = Standard 0,97). Holzdielen brauchen mehr Licht als die dunkle Kachel.
		"boden_helligkeit": 1.3,
		# Gehweg westlich des Gebäudes (Felder x0, y0, x1, y1), mit dem Belag des Vorplatzes
		"vorplatz_rechtecke": [[0, 0, 2, 21]],
		# Warme Lichtinseln im Erdgeschoss (Feld, Höhe über dem Boden in m, Helligkeit, Reichweite in m). Ohne Schatten.
		"lichter": [
			{"feld": [15, 6], "hoehe": 2.4, "energie": 1.6, "reichweite": 4.5},  # Lampe über der Kasse, aus der Ostseite durch die Mitteltür zu sehen
			{"feld": [12, 7], "hoehe": 2.4, "energie": 1.4, "reichweite": 4.0},  # Warme Insel über der Sitzgruppe am Tisch
		],
		"name": "ziel.kuriositaet.name",
		"info": "ziel.kuriositaet.info",
		"desc": "ziel.kuriositaet.desc",
		# Möbelbilder dieses Gebäudes: alte Möbelcodes zeigen auf die realistischen Bilder (Poly Haven, Cycles)
		"typ_fuer_code": {"N": "pflanze_echt", "R": "regal_echt", "G": "schrank_echt", "H": "theke_echt"},
		"bild_unter": {"pergamente": "tisch_echt"},  # Möbeltyp aus MOEBEL_BILD, Vierrichtungs-Sprite wie bei den anderen Tischen
		"vitrinen_lang": [[80, 224, 160, 240]],  # Subfelder der langen Vitrine im Obergeschoss, eine Fläche statt fünf Kästen
		# Grundriss nach dem Schema (Raster nach docs/RAUMREGELN.md). Erdgeschoss oben, Obergeschoss ab Zeile 12.
		"map": [
			"oooooooooooooooooooo",   # neue Außenreihe nördlich des Gebäudes: davor liegt das Nordfenster
			"ooWWWWWWFWWWWWWWWWoo",
			"ooWRR.....WRR.RR.Woo",
			"ooW.......W......Woo",
			"ooW...N.C.W......Woo",
			"ooWT.C....W......Woo",
			"ooWT......D....K.Foo",
			"ooWT...C..W......Woo",
			"ooW.......W......Woo",
			"ooW.......W......Woo",
			"ooWWWWWDWWWWWWWWWWoo",
			"oo................oo",
			"oo................oo",
			"ooWWWWWWWWWWWWWWWWoo",
			"ooW..CCCCC..RR...Woo",
			"ooWT.............Foo",
			"ooWT...ZZ........Woo",
			"ooW..........CC..Woo",
			"ooW..............Woo",
			"ooW..............Woo",
			"ooWWWWWWWWWFWWWWWWoo",
		],
		"fine": {
			"sub": 16, "w": 320, "h": 336, "bg": "o",
			"paint": [
				[80, 32, 160, 48, "."],
				[256, 32, 272, 48, "."],
				[48, 48, 160, 64, "."],
				[96, 64, 112, 80, "."],
				[176, 48, 224, 64, "."],
				[208, 48, 272, 64, "."],
				[48, 64, 128, 80, "."],
				[144, 64, 160, 80, "."],
				[176, 64, 272, 80, "."],
				[48, 80, 64, 96, "."],
				[64, 80, 80, 96, "."],
				[80, 80, 96, 96, "."],
				[112, 80, 160, 96, "."],
				[208, 80, 272, 96, "."],
				[64, 96, 160, 112, "."],
				[176, 96, 192, 112, "."],
				[192, 96, 208, 112, "."],
				[208, 96, 272, 112, "."],
				[64, 112, 112, 128, "."],
				[112, 112, 128, 128, "C"],
				[128, 112, 160, 128, "."],
				[176, 112, 192, 128, "."],
				[208, 112, 224, 128, "."],
				[224, 112, 240, 128, "."],
				[240, 112, 272, 128, "."],
				[48, 128, 160, 144, "."],
				[176, 128, 192, 144, "."],
				[208, 128, 272, 144, "."],
				[192, 112, 208, 144, "H"],
				[48, 144, 160, 160, "."],
				[176, 144, 272, 160, "."],
				[32, 176, 288, 192, "."],
				[32, 192, 288, 208, "."],
				[48, 224, 80, 240, "."],
				[160, 224, 192, 240, "."],
				[224, 224, 272, 240, "."],
				[48, 240, 272, 256, "."],
				[64, 256, 112, 272, "."],
				[144, 256, 272, 272, "."],
				[64, 272, 208, 288, "."],
				[240, 272, 272, 288, "."],
				[48, 288, 272, 304, "."],
				[48, 304, 272, 320, "."],
				[32, 16, 128, 32, "W"],
				[128, 16, 144, 32, "F"],
				[144, 16, 160, 32, "W"],
				[160, 16, 288, 32, "W"],
				[32, 32, 48, 48, "W"],
				[48, 32, 80, 48, "R"],
				[160, 32, 176, 48, "W"],
				[176, 32, 224, 48, "."],
				[224, 32, 256, 48, "R"],
				[176, 32, 208, 48, "G"],
				[272, 32, 288, 48, "W"],
				[32, 48, 48, 64, "W"],
				[160, 48, 176, 64, "W"],
				[272, 48, 288, 64, "W"],
				[32, 64, 48, 80, "W"],
				[128, 64, 144, 80, "C"],
				[160, 64, 176, 80, "W"],
				[272, 64, 288, 80, "W"],
				[32, 80, 48, 96, "W"],
				[80, 80, 96, 96, "C"],
				[96, 80, 112, 96, "."],
				[176, 80, 208, 96, "."],
				[160, 80, 176, 96, "W"],
				[272, 80, 288, 96, "W"],
				[32, 96, 48, 112, "W"],
				[48, 96, 64, 112, "T"],
				[160, 96, 176, 112, "D"],
				[272, 96, 288, 112, "F"],
				[32, 112, 48, 128, "W"],
				[48, 112, 64, 128, "T"],
				[48, 80, 64, 96, "T", 14],  # Kopf der Treppe: 6. Feld = Stufenzahl (OpenPlan3D-Standard 14), sonst aus der Höhe
				[48, 128, 64, 144, "."],
				[48, 144, 64, 160, "."],
				[160, 112, 176, 128, "W"],
				[240, 64, 256, 80, "."],
				[240, 96, 256, 112, "K"],
				[272, 112, 288, 128, "W"],
				[32, 128, 48, 144, "W"],
				[160, 128, 176, 144, "W"],
				[272, 128, 288, 144, "W"],
				[32, 144, 48, 160, "W"],
				[160, 144, 176, 160, "W"],
				[272, 144, 288, 160, "W"],
				[32, 160, 112, 176, "W"],
				[112, 160, 128, 176, "D"],
				[128, 160, 288, 176, "W"],
				[32, 208, 288, 224, "W"],
				[32, 224, 48, 240, "W"],
				[80, 224, 160, 240, "C"],
				[192, 224, 224, 240, "R"],
				[272, 224, 288, 240, "W"],
				[32, 240, 48, 256, "W"],
				[272, 240, 288, 256, "F"],
				[32, 256, 48, 272, "W"],
				[48, 256, 64, 272, "T"],
				[112, 256, 144, 272, "."],
				[272, 256, 288, 272, "W"],
				[32, 272, 48, 288, "W"],
				[48, 272, 64, 288, "T"],
				[208, 272, 240, 288, "C"],
				[272, 272, 288, 288, "W"],
				[32, 288, 48, 304, "W"],
				[272, 288, 288, 304, "W"],
				[32, 304, 48, 320, "W"],
				[272, 304, 288, 320, "W"],
				[32, 320, 176, 336, "W"],
				[176, 320, 192, 336, "F"],
				[192, 320, 208, 336, "W"],
				[208, 320, 288, 336, "W"],
				[144, 32, 160, 48, "N"],
				[128, 272, 160, 288, "Z"],
			],
		},
		"doors": [
			{"pos": [7, 10], "id": "eingangstuer", "res": 30, "cplx": 35, "locked": true, "stil": "haus"},
			{"pos": [10, 6], "id": "mitteltuer", "res": 20, "cplx": 25, "locked": true},
			{"pos": [8, 1], "id": "schaufenster", "res": 15, "cplx": 15, "locked": true, "kind": "glas"},
			{"pos": [17, 6], "id": "fenster_ost_1", "res": 15, "cplx": 15, "locked": true, "kind": "glas"},
			{"pos": [17, 15], "id": "fenster_ost_3", "res": 15, "cplx": 15, "locked": true, "kind": "glas"},
			{"pos": [11, 20], "id": "fenster_sued_1", "res": 15, "cplx": 15, "locked": true, "kind": "glas"},
		],
		"points": {
			"aussen_eingang": [7, 11],
			"eingangstuer": [7, 10],
			"verkaufsraum": [7, 7],
			"kasse": [13, 7],
			"mitteltuer": [10, 6],
			"treppe_eg": [3, 6],
			"treppe_og": [3, 16],
			"fluchtwagen": [3, 11],
		},
		"rooms": [
			{"name": "ziel.kuriositaet.raum.1.name", "pos": [7, 7]},
			{"name": "ziel.kuriositaet.raum.2.name", "pos": [7, 16]},
		],
		"treppen": [[3, 6, 3, 16], [3, 7, 3, 17]],
		"floors": [{"id": "eg", "name": "EG", "rows": [1, 13]}, {"id": "og", "name": "OG", "rows": [13, 21]}],
		"sensors": [],
		"loot": [
			{"id": "kassette", "pos": [15, 6], "kat": "bargeld", "value": 20000},
			{"id": "deko_regal", "pos": [4, 2], "kat": "deko", "value": 0, "weight": 0.0, "size": "klein", "open": false, "leer": true},
			{"id": "deko_kommode_2", "pos": [12, 2], "kat": "deko", "value": 0, "weight": 0.0, "size": "klein", "open": false, "leer": true},
			{"id": "deko_regal_4", "pos": [15, 2], "kat": "deko", "value": 0, "weight": 0.0, "size": "klein", "open": false, "leer": true},
			{"id": "deko_vitrine", "pos": [8, 4], "kat": "deko", "value": 0, "weight": 0.0, "size": "klein", "open": false, "leer": true},
			{"id": "uhren", "pos": [4, 5], "kat": "schmuck", "value": 3000},
			{"id": "besteck", "pos": [7, 7], "kat": "metall", "value": 2000},
			{"id": "landschaft", "pos": [6, 2], "kat": "kunst", "value": 10000, "wall": true, "bild": "res://assets/objekte/einrichtung/wandbild_landschaft.png", "breite": 0.9},
			{"id": "gemmen", "pos": [5, 14], "kat": "schmuck", "value": 7500},
			{"id": "portraet", "pos": [3, 14], "kat": "kunst", "value": 12500, "wall": true, "bild": "res://assets/objekte/einrichtung/wandbild_portraet.png", "breite": 0.6},
			{"id": "pergamente", "pos": [13, 17], "kat": "kunst", "value": 2500},
			{"id": "deko_regal_3", "pos": [13, 14], "kat": "deko", "value": 0, "weight": 0.0, "size": "klein", "open": false, "leer": true},
			{"id": "deko_zeitung_2", "pos": [8, 17], "kat": "deko", "value": 0, "weight": 0.0, "size": "klein", "open": false, "leer": true},
		],
		"guards": [],
		"facts": [
			["Lage", "ziel.kuriositaet.fakt.Lage"],
			["oeffnung", "ziel.kuriositaet.fakt.oeffnung"],
			["wache", "ziel.kuriositaet.fakt.wache"],
			["ueberwachung", "ziel.kuriositaet.fakt.ueberwachung"],
			["besonderheit", "ziel.kuriositaet.fakt.besonderheit"],
		],
		"bedarf": {
			"TECH": {"wert": 35, "grund": "ziel.kuriositaet.grund.TECH"},
			"FORCE": {"wert": 25, "grund": "ziel.kuriositaet.grund.FORCE"},
			"FAHREN": {"wert": 20, "grund": "ziel.kuriositaet.grund.FAHREN"},
		},
		"dialog": "ziel.kuriositaet.dialog",
		"fence": 0.6,
		"price_intel": 200,
	},
	# Testgebäude (Prüfstand, nicht auf der Stadtkarte): Stahltür, Alarmpanel, Ausstellungskästen.
	# Dient dazu, Animationen und Abläufe zu prüfen. Im Spiel nicht erreichbar.
	"testhaus": {
		"id": "testhaus",
		"sprecher": "stefan_krall",
		"guard_rate": 60.0,
		"escape_km": 15.0,
		"max_volume": 150.0,
		"oberflaeche": {"boden": "schiffsboden", "wand": "kalkputz", "aussen": "aussen_putz"},
		"name": "ziel.testhaus.name",
		"info": "ziel.testhaus.info",
		"desc": "ziel.testhaus.desc",
		"map": [
			"oooooooooooooooooooo",
			"oooooooooooooooooooo",
			"ooWWWWWWWWWWWWWWWooo",
			"ooW......W......Wooo",
			"ooW.C....W......Wooo",
			"ooW......W..C.V.Wooo",
			"ooW......D......Wooo",
			"ooW......W......Wooo",
			"ooW.T..A.W......Wooo",
			"ooW......W..Y...Wooo",
			"ooWWWWDWWWWWWWWWWooo",
			"oooooooooooooooooooo",
			"oooooooooooooooooooo",
			"oooooooooooooooooooo",
			"ooWWWWWWWWWWWWWWWooo",
			"ooW.............Wooo",
			"ooW.C...........Wooo",
			"ooW.............Wooo",
			"ooW.............Wooo",
			"ooW.............Wooo",
			"ooW.T...........Wooo",
			"ooW.............Wooo",
			"ooWWWWWWWWWWWWWWWooo",
			"oooooooooooooooooooo",
		],
		"fine": {
			"sub": 16, "w": 320, "h": 384, "bg": "o",
			"paint": [
				[40, 40, 264, 168, "."],
				[32, 32, 272, 40, "W"],
				[32, 168, 272, 176, "W"],
				[32, 40, 40, 168, "W"],
				[264, 40, 272, 168, "W"],
				[144, 40, 152, 96, "W"],
				[144, 112, 152, 168, "W"],
				[64, 128, 80, 144, "T"],   # Treppe EG (Halle), führt ins Obergeschoss
				[88, 168, 104, 176, "D"],  # Eingangstür (Schloss)
				[144, 96, 152, 112, "D"],  # Stahltür (Schneidbrenner oder Stethoskop)
				[64, 64, 80, 80, "C"],     # Ausstellungskasten in der Halle
				[192, 80, 208, 96, "C"],   # Ausstellungskasten im Tresorraum
				[40, 232, 264, 360, "."],
				[32, 224, 272, 232, "W"],
				[32, 360, 272, 368, "W"],
				[32, 232, 40, 360, "W"],
				[264, 232, 272, 360, "W"],
				[64, 320, 80, 336, "T"],   # Treppe OG
				[64, 256, 80, 272, "C"],   # Münzvitrine im Obergeschoss
				[224, 80, 240, 96, "V"],
				[112, 128, 128, 144, "A"],
				[192, 144, 208, 160, "Y"],
			],
		},
		"doors": [
			{"pos": [6, 10], "id": "eingangstuer", "res": 30, "cplx": 35, "locked": true},
			{"pos": [9, 6], "id": "stahltuer", "res": 80, "cplx": 60, "locked": true, "kind": "stahl"},
		],
		 "panel": {"id": "alarmpanel", "pos": [3, 3], "res": 45, "cplx": 40},
		"gesichert": ["stahltuer"],
		"scheinwerfer": [[6, 11]],
		"sirene": [9, 1],
		"points": {
			"aussen_eingang": [6, 11],
			"eingangstuer": [6, 10],
			"halle": [5, 6],
			"stahltuer": [9, 6],
			"tresorraum": [12, 7],
			"alarmpanel": [3, 3],
			"fluchtwagen": [3, 11],
			"treppe_eg": [4, 8],
			"treppe_og": [4, 20],
			"obergeschoss": [6, 18],
		},
		"rooms": [
			{"name": "ziel.testhaus.raum.1.name", "pos": [5, 6]},
			{"name": "ziel.testhaus.raum.2.name", "pos": [12, 7]},
			{"name": "ziel.testhaus.raum.3.name", "pos": [6, 18]},
		],
		# Treppe: EG-Feld [4, 8] und OG-Feld [4, 20] sind verbunden
		"treppen": [[4, 8, 4, 20]],
		# Etagen: Kartenzeilen von bis (ohne Ende). Ohne "floors" gibt es nur einen Grundriss.
		"floors": [{"id": "eg", "name": "EG", "rows": [0, 13]}, {"id": "og", "name": "OG", "rows": [13, 24]}],
		"sensors": [
			{"name": "ziel.testhaus.sensor.1.name", "pos": [5, 8], "verzoegerung": 0.0, "threshold": 20.0},
		],
		"loot": [
			{"id": "diamant", "pos": [4, 4], "kat": "schmuck", "value": 150000},
			{"id": "goldbarren", "pos": [12, 5], "kat": "metall", "value": 240000},
			{"id": "muenzen_og", "pos": [4, 16], "kat": "metall", "value": 80000},
			# Gemälde hängt an der Wand: ohne Werkzeug abnehmbar (open), Bild wird als Wandbild gezeigt
			{"id": "gemaelde", "pos": [3, 6], "kat": "kunst", "value": 60000, "open": true, "wall": true},
		],
		"guards": [
			{"id": "g_tres", "name": "ziel.testhaus.wache.g_tres.name", "kampf": 50, "type": "INDOOR", "bild": "wache_innen", "start": [11, 8], "route": [[11, 8], [13, 8], [13, 4], [11, 4]], "vision": 6.0, "hearing": 15.0, "reaction": 4.0, "effizienz": 1.0, "dwell": 2.0},
		],
		"facts": [
			["Lage", "ziel.testhaus.fakt.Lage"],
			["oeffnung", "ziel.testhaus.fakt.oeffnung"],
			["wache", "ziel.testhaus.fakt.wache"],
			["ueberwachung", "ziel.testhaus.fakt.ueberwachung"],
		],
		"bedarf": {
			"TECH": {"wert": 40, "grund": "ziel.testhaus.grund.TECH"},
			"FORCE": {"wert": 50, "grund": "ziel.testhaus.grund.FORCE"},
			"ELECTRONICS": {"wert": 50, "grund": "ziel.testhaus.grund.ELECTRONICS"},
			"FAHREN": {"wert": 40, "grund": "ziel.testhaus.grund.FAHREN"},
		},
		"dialog": "ziel.testhaus.dialog",
		"fence": 0.6,
		"price_intel": 0,
	},
}

## Beutewert-Spanne: Abweichung je Stufe (0 = genau)
const STAGE_LOOT_SPREAD := {0: 0.4, 1: 0.15, 2: 0.0}


## Beutewert als Text, je nach Ermittlungsstufe. Stufe 2 ist genau.
static func loot_text(target: Dictionary, lvl: int) -> String:
	var total := 0
	for l in target.loot:
		total += int(l.value)
	return wert_text(total, lvl)


## Ein Geldbetrag als Spanne je Ermittlungsstufe (Stufe 2 genau, ohne Spanne).
static func wert_text(betrag: int, lvl: int) -> String:
	var spread: float = float(STAGE_LOOT_SPREAD.get(lvl, 0.4))
	if spread <= 0.0:
		return "%s €" % _grp(betrag)
	var lo := int(round(betrag * (1.0 - spread) / 1000.0)) * 1000
	var hi := int(round(betrag * (1.0 + spread) / 1000.0)) * 1000
	return "%s – %s €" % [_grp(lo), _grp(hi)]


## Beutestand für Planung und Ausführung: was ist schon genommen, wer trägt was, und was fehlt noch.
## Die Stückzahl steht immer da, der Wert ist eine Spanne bis die Ermittlung genau ist. "Noch übrig"
## nur bei genauer Kenntnis (Stufe 2), sonst ist unbekannt, wie viel überhaupt da ist.
## traeger: Beute-Id -> Personen-Id für alles, was genommen oder schon abgegeben ist. namen: Personen-Id -> Vorname.
static func beute_text(target: Dictionary, traeger: Dictionary, lvl: int, namen: Dictionary) -> String:
	var wert := {}
	var anzahl := 0
	var gesamt := 0
	for l in target.loot:
		if bool(l.get("leer", false)):
			continue  # Dekoobjekt: keine Beute
		wert[l.id] = int(l.value)
		anzahl += 1
		gesamt += int(l.value)
	var genommen := 0
	var summe := 0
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
	# Die Gesamtzahl kennt man erst ab Stufe 1 (Umsehen), vorher nur, was schon genommen ist
	var kopf := [Texte.t("beute.stand") % [genommen, anzahl, wert_text(summe, lvl), wert_text(gesamt, lvl)] if lvl >= 1 else Texte.t("beute.stand_ohne_zahl") % [genommen, wert_text(summe, lvl), wert_text(gesamt, lvl)]]
	if lvl >= 2:
		var rest := anzahl - genommen
		kopf.append(Texte.t("beute.komplett") if rest == 0 else Texte.t("beute.rest") % rest)
	var personen: Array = []
	for pid in namen:
		if je.has(pid):
			personen.append(Texte.t("beute.person") % [namen[pid], je[pid][0], wert_text(je[pid][1], lvl)])
	var text := " · ".join(kopf)
	if not personen.is_empty():
		text += "  |  " + ", ".join(personen)
	return text


## Endstand des Ablaufs aus dem letzten Bild: Zustand jeder Vitrine oder Kasse, und wer im Auto sitzt.
## Steht oben im Zeitplan, damit man den Ausgang sieht und nicht den Stand eines einzelnen Schritts.
static func endstand_text(fr: Dictionary, namen: Dictionary) -> String:
	var teile: Array = []
	var objekte: Dictionary = fr.get("obj", {})
	for k in objekte:
		var o: Dictionary = objekte[k]
		if o.get("kind", "") != "case" or bool(o.get("leer", false)):
			continue
		var zustand := "plan.end_offen" if bool(o.get("open", false)) else "plan.end_verschlossen"
		teile.append(Texte.t(zustand) % str(o.name))
	var crew: Dictionary = fr.get("crew", {})
	for pid in namen:
		if not crew.has(pid):
			continue
		var im_auto := bool(crew[pid][7])
		teile.append(Texte.t("plan.end_im_auto" if im_auto else "plan.end_nicht_im_auto") % namen[pid])
	return Texte.t("plan.endstand") % ", ".join(teile)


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
	return "%d–%d Min." % [lo, hi]


static func _grp(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


## Weitere Orte der Stadt (auf dem Stadtplan, noch nicht spielbar).
const OTHER_PLACES := [
	{"id": "villa", "name": "ort.villa.name", "pos": [0.913, 0.284], "info": "ort.villa.info"},
	{"id": "bank", "name": "ort.bank.name", "pos": [0.513, 0.273], "info": "ort.bank.info"},
	{"id": "auktion", "name": "ort.auktion.name", "pos": [0.700, 0.420], "info": "ort.auktion.info"},
	{"id": "theater", "name": "ort.theater.name", "pos": [0.373, 0.462], "info": "ort.theater.info"},
	{"id": "hafen", "name": "ort.hafen.name", "pos": [0.833, 0.569], "info": "ort.hafen.info"},
	{"id": "bahnhof", "name": "ort.bahnhof.name", "pos": [0.143, 0.237], "info": "ort.bahnhof.info"},
	{"id": "schloss", "name": "ort.schloss.name", "pos": [0.837, 0.083], "info": "ort.schloss.info"},
	{"id": "buero", "name": "ort.buero.name", "pos": [0.900, 0.840], "info": "ort.buero.info"},
	{"id": "archiv", "name": "ort.archiv.name", "pos": [0.180, 0.830], "info": "ort.archiv.info"},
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


## Einrichtung ohne Beute (Deko): nur zur Ansicht, nicht anklickbar, blockiert keine Wege.
## rect in Unterfeldern (1 Feld = 16), kind: tisch, stuhl, regal, bild, pflanze, kiste.
const DEKO := {
	"kiosk": [
		{"kind": "pflanze", "rect": [208, 16, 224, 32]},  # Nordostecke, 1 Feld (Vorderwand verdeckt die Südreihe)
		{"kind": "stuhl", "rect": [192, 48, 208, 64], "blick": "west"},  # Stuhl hinter der Theke, Lehne zur Wand, Sitz zur Theke
		{"kind": "rundtisch", "rect": [112, 32, 128, 48]},               # runder Tisch in der Raummitte (Plan)
		{"kind": "stuhl", "rect": [96, 32, 112, 48], "blick": "ost"},   # Stuhl westlich des Tisches, Sitz nach Osten zum Tisch
		{"kind": "stuhl", "rect": [112, 48, 128, 64], "blick": "nord"}, # Stuhl südlich des Tisches, Sitz nach Norden zum Tisch
		{"kind": "pflanze", "rect": [112, 80, 128, 96]},  # Südwestecke, Feld (7,5): frei zu den Nachbarn (Zeitungsständer liegt diagonal auf (6,4))
	],
	"kuriositaet": [
		{"kind": "tisch", "typ": "tisch_echt", "rect": [240, 96, 256, 112]},  # Tisch für die Geldkassette, Feld (15,6) auf Höhe der Mitteltür: von dort aus zu sehen
		{"kind": "pflanze", "typ": "pflanze_echt", "rect": [256, 144, 272, 160]},  # Ostraum, Südostecke, Feld (16,9): Blickfang am Ende der Sitzecke
		{"kind": "pflanze", "typ": "pflanze_echt", "rect": [176, 64, 192, 80]},  # Ostraum, Südwestecke, Feld (11,9): Ecke an der Südwand, die Mitteltür (10,6) bleibt frei
		{"kind": "pflanze", "typ": "pflanze_echt", "rect": [256, 256, 272, 272]},              # Pflanze Nr. 14, Ecke Südost
		{"kind": "sessel", "typ": "sessel_echt", "rect": [256, 112, 272, 128], "blick": "ost"},  # Sessel an der Ostwand, Feld (16,7): Sitz zum Raum, neben der Lampe über der Kasse
		{"kind": "bild", "rect": [268, 72, 272, 88], "bild": "res://assets/objekte/einrichtung/wandbild_landschaft.png"},  # Bild Nr. 7, Ostwand, zeigt in den Raum
	],
}
