extends SceneTree
## Prüft die Bilder von Crew, Wachen und Polizei in acht Richtungen: vollständig, gleich groß, gleich viele Gehbilder je Richtung,
## und dass die Gehstellung aus der gegangenen Strecke folgt.
const WACHEN := ["wache_innen", "wache_chef", "wache_streife", "polizei_streife", "polizist"]
var _fails := 0


func _init() -> void:
	var figuren: Array = GameData.CREW.map(func(person): return "crew_%s" % person.id) + WACHEN
	for key in figuren:
		_pruefe_bilder(key)
		_check(FigurRichtung.gehbilder(key, Vector2(1, 0)) == 24, "%s: 24 Gehbilder je Doppelschritt" % key)
	_check(FigurRichtung.geh_pose("crew_greta", Vector2(1, 0), 0.0) == "walk1", "Start: erstes Gehbild")
	_check(FigurRichtung.geh_pose("crew_greta", Vector2(1, 0), 0.5) == "walk13", "halber Doppelschritt: dreizehntes von 24")
	_check(FigurRichtung.geh_pose("crew_greta", Vector2(1, 0), 1.0) == "walk1", "der Zyklus beginnt neu")
	_check(FigurRichtung.geh_pose("gibt_es_nicht", Vector2(1, 0), 0.75) == "walk4", "ohne Richtungsbilder: vier Gehbilder")
	print("Fehler: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _pruefe_bilder(key: String) -> void:
	var anzahl := FigurRichtung.gehbilder(key, Vector2(1, 0))
	var groesse := Vector2.ZERO
	var fehlt: Array = []
	for i in range(FigurRichtung.RICHTUNGEN_8.size()):
		var dir := Vector2.from_angle(i * PI / 4.0)
		var posen := ["stehen", "arbeiten"]
		for n in range(anzahl):
			posen.append("gehen_%d" % (n + 1))
		for pose in posen:
			var pfad := FigurRichtung.bild_pfad(key, pose, dir)
			if pfad == "":
				fehlt.append("%s %s" % [FigurRichtung.name(dir), pose])
				continue
			var bild := load(pfad) as Texture2D
			if groesse == Vector2.ZERO:
				groesse = bild.get_size()
			if bild.get_size() != groesse:
				fehlt.append("%s %s: andere Größe" % [FigurRichtung.name(dir), pose])
		if FigurRichtung.gehbilder(key, dir) != anzahl:
			fehlt.append("%s: andere Zahl an Gehbildern" % FigurRichtung.name(dir))
	_check(fehlt.is_empty(), "%s: %d Gehbilder, Größe %s, vollständig %s" % [key, anzahl, groesse, fehlt])


func _check(ok: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FEHL", text])
	if not ok:
		_fails += 1
