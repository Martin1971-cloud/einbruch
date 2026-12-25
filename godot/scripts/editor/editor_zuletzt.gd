class_name EditorZuletzt
extends RefCounted
## Die zuletzt benutzten Aktionen des Gebäude-Editors. Sie stehen oben im Aktionsmenü, soweit sie zum Feld passen.

const ANZAHL := 5

var _kennungen: Array = []  # neueste zuerst


func merke(a: Dictionary) -> void:
	var k := _kennung(a)
	_kennungen.erase(k)
	_kennungen.push_front(k)
	if _kennungen.size() > ANZAHL:
		_kennungen.pop_back()


## Die Gruppe „Zuletzt benutzt“ aus den Aktionen im Menübaum. Leer, wenn keine davon dabei ist.
func gruppe(baum: Array) -> Array:
	var blaetter := {}
	_sammle(baum, blaetter)
	var treffer := _kennungen.filter(func(k: String) -> bool: return blaetter.has(k)).map(func(k: String) -> Dictionary: return blaetter[k])
	return [] if treffer.is_empty() else [{"name": Texte.t("editor.gruppe_zuletzt"), "kinder": treffer, "offen": true}]


static func _sammle(baum: Array, blaetter: Dictionary) -> void:
	for k in baum:
		if k.has("kinder"):
			_sammle(k.kinder, blaetter)
		else:
			blaetter[_kennung(k)] = k


## Was eine Aktion tut, unabhängig vom Feld. Der Beutewert gehört nicht dazu.
static func _kennung(a: Dictionary) -> String:
	return "%s|%s|%s|%s" % [a.kind, a.param, a.get("material", ""), a.get("quer", "")]
