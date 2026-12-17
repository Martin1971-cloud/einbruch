class_name JsonLesen
extends RefCounted
## Liest JSON-Text und behält den Zahlentyp: "8" wird eine ganze Zahl, "8.0" eine Fließkommazahl.
## JSON.parse_string macht alle Zahlen zu Fließkommazahlen. Für Grundrisse würde das Feldkoordinaten
## und Größen still verändern, deshalb liest dieser Leser den Text selbst.
##
## Aufruf: var leser := JsonLesen.new(); var daten = leser.lies(text).
## Bei einem Fehler gibt lies() null zurück, und leser.fehler beschreibt den Fehler. Der Leser meldet selbst nichts,
## damit fehlerhafte Eingaben in Tests keine Fehlermeldungen im Log hinterlassen.

var fehler := ""
var _t := ""
var _i := 0
var _ok := true


func lies(text: String) -> Variant:
	_t = text
	_i = 0
	var wert = _wert()
	_leer()
	if _ok and _i < _t.length():
		_fehler("Text nach dem Ende")
	return wert if _ok else null


func _wert() -> Variant:
	if not _ok:
		return null
	_leer()
	if _i >= _t.length():
		return _fehler("unerwartetes Textende")
	var c := _t[_i]
	if c == "{":
		return _objekt()
	if c == "[":
		return _liste()
	if c == "\"":
		return _text()
	if _passt("true"):
		return true
	if _passt("false"):
		return false
	if _passt("null"):
		return null
	if c == "-" or (c >= "0" and c <= "9"):
		return _zahl()
	return _fehler("unbekanntes Zeichen '%s'" % c)


func _objekt() -> Dictionary:
	var out := {}
	_i += 1
	_leer()
	if _zeichen("}"):
		return out
	while _ok:
		_leer()
		if _i >= _t.length() or _t[_i] != "\"":
			_fehler("Schlüssel erwartet")
			break
		var schluessel = _text()
		if not _ok:
			break
		_leer()
		if not _zeichen(":"):
			_fehler("':' erwartet")
			break
		out[schluessel] = _wert()
		_leer()
		if _zeichen("}"):
			break
		if not _zeichen(","):
			_fehler("',' oder '}' erwartet")
			break
	return out


func _liste() -> Array:
	var out := []
	_i += 1
	_leer()
	if _zeichen("]"):
		return out
	while _ok:
		out.append(_wert())
		_leer()
		if _zeichen("]"):
			break
		if not _zeichen(","):
			_fehler("',' oder ']' erwartet")
			break
	return out


func _text() -> Variant:
	var out := ""
	_i += 1
	while _i < _t.length():
		var c := _t[_i]
		if c == "\"":
			_i += 1
			return out
		if c != "\\":
			out += c
			_i += 1
			continue
		_i += 1
		if _i >= _t.length():
			break
		var e := _t[_i]
		_i += 1
		match e:
			"n": out += "\n"
			"t": out += "\t"
			"r": out += "\r"
			"b": out += char(8)
			"f": out += char(12)
			"\"", "\\", "/": out += e
			"u":
				if _i + 4 > _t.length():
					break
				out += char(_t.substr(_i, 4).hex_to_int())
				_i += 4
			_:
				return _fehler("unbekannte Escape-Folge '\\%s'" % e)
	return _fehler("Text ohne schließendes Anführungszeichen")


func _zahl() -> Variant:
	var start := _i
	if _t[_i] == "-":
		_i += 1
	while _i < _t.length() and "0123456789.eE+-".contains(_t[_i]):
		_i += 1
	var roh := _t.substr(start, _i - start)
	# Punkt oder Exponent machen eine Fließkommazahl, sonst bleibt es eine ganze Zahl
	if roh.contains(".") or roh.contains("e") or roh.contains("E"):
		if roh.is_valid_float():
			return roh.to_float()
	elif roh.is_valid_int():
		return roh.to_int()
	return _fehler("ungültige Zahl '%s'" % roh)


func _leer() -> void:
	while _i < _t.length() and " \t\r\n".contains(_t[_i]):
		_i += 1


func _zeichen(c: String) -> bool:
	if _i < _t.length() and _t[_i] == c:
		_i += 1
		return true
	return false


func _passt(wort: String) -> bool:
	if _t.substr(_i, wort.length()) == wort:
		_i += wort.length()
		return true
	return false


func _fehler(meldung: String) -> Variant:
	if _ok:
		fehler = "%s bei Zeichen %d" % [meldung, _i]
	_ok = false
	return null
