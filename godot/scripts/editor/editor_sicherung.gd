class_name EditorSicherung
extends ConfirmationDialog
## Schützt nicht gespeicherte Änderungen im Gebäude-Editor. Merkt sich den gespeicherten Stand und fragt, bevor
## eine Aktion ihn verwerfen würde: Speichern, Verwerfen oder Abbrechen.

var speichern := Callable()  # speichert und meldet, ob es geklappt hat
var behalten := Callable()   # wird nach „Abbrechen“ aufgerufen
var verwerfen_knopf: Button
var _stand := ""
var _weiter := Callable()


func _init() -> void:
	title = Texte.t("editor.sichern_titel")
	dialog_text = Texte.t("editor.sichern_frage")
	ok_button_text = Texte.t("editor.speichern")
	cancel_button_text = Texte.t("editor.sichern_abbrechen")
	verwerfen_knopf = add_button(Texte.t("editor.sichern_verwerfen"), true, "verwerfen")
	confirmed.connect(func() -> void:
		if speichern.call():
			_weiter.call())
	custom_action.connect(func(_name: StringName) -> void:
		hide()
		_weiter.call())
	canceled.connect(func() -> void: behalten.call())


## Der Stand, der als gespeichert gilt.
func merke(daten: Dictionary) -> void:
	_stand = _abdruck(daten)


func geaendert(daten: Dictionary) -> bool:
	return _stand != "" and _abdruck(daten) != _stand


## Führt weiter sofort aus, wenn nichts verloren gehen kann, sonst erst nach der Antwort.
func frage(daten: Dictionary, weiter: Callable) -> void:
	if not geaendert(daten):
		weiter.call()
		return
	_weiter = weiter
	popup_centered()


## Text eines Gebäudes zum Vergleichen. Einmal gelesen und neu geschrieben, damit 5 und 5.0 gleich sind.
static func _abdruck(daten: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(daten)))
