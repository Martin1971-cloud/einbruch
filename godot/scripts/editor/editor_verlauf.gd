class_name EditorVerlauf
extends RefCounted
## Rückgängig und Wiederholen für den Gebäude-Editor. Speichert ganze Zustände als Kopien,
## damit jede Änderung, auch über mehrere Werkzeuge, mit einem Schritt zurückgenommen werden kann.

const TIEFE := 100

var _zurueck: Array = []
var _vor: Array = []
## Schlüssel der letzten Änderung. Gleiche Schlüssel nacheinander ergeben einen Schritt (z. B. Tippen in ein Zahlenfeld).
var _schluessel := ""


## Kopie eines Gebäudes. Änderungen an der Kopie wirken nicht auf das Original.
static func kopie(daten: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(daten))


## Den Zustand vor einer Änderung merken. Eine neue Änderung macht den Wiederholen-Verlauf ungültig.
## Folgen mehrere Änderungen mit demselben Schlüssel aufeinander, bleibt nur der erste Zustand im Verlauf.
func merken(vorher: Dictionary, schluessel := "") -> void:
	if schluessel == "" or schluessel != _schluessel:
		_zurueck.append(vorher)
		if _zurueck.size() > TIEFE:
			_zurueck.pop_front()
	_schluessel = schluessel
	_vor.clear()


func kann_zurueck() -> bool:
	return not _zurueck.is_empty()


func kann_wiederholen() -> bool:
	return not _vor.is_empty()


## Liefert den vorigen Zustand. `aktuell` wandert in den Wiederholen-Verlauf.
func rueckgaengig(aktuell: Dictionary) -> Dictionary:
	_vor.append(aktuell)
	_schluessel = ""
	return _zurueck.pop_back()


## Liefert den wiederhergestellten Zustand. `aktuell` wandert zurück in den Rückgängig-Verlauf.
func wiederholen(aktuell: Dictionary) -> Dictionary:
	_zurueck.append(aktuell)
	_schluessel = ""
	return _vor.pop_back()


func leeren() -> void:
	_zurueck.clear()
	_vor.clear()
	_schluessel = ""
