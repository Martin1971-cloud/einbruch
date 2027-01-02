# Hinweise für die Arbeit am Projekt

## Werkzeuge
- Vor der Suche nach neuen Werkzeugen und vor Arbeiten an Figuren, Möbeln, Deko, Licht oder Raumaufteilung `../docs/WERKZEUGE.md` lesen. Neue Erfahrungen dort eintragen.

## Gebäude und Dekoobjekte
- Bei jedem neuen Gebäude (und bei Änderungen an Grundrissen) Dekoobjekte ohne Beute so setzen, dass sie Platz haben:
  - Die Anlaufseite jedes Dekoobjekts ist frei und vom Eingang aus erreichbar.
  - Das Objekt ist nicht eingeschlossen (mindestens zwei freie Nachbarfelder).
  - Bei Objekten mit Beute liegt kein anderes Objekt (Beute, Tür, Alarmpanel) auf einem der vier Nachbarfelder. Bei Dekoobjekten ohne Beute gilt das nicht. Diagonal ist erlaubt, Wände dürfen sein.
- `tests/test_deko_abstand.gd` prüft das für alle Ziele mit Dekoobjekten. Vor dem Commit laufen lassen.
- Abstände im Grundriss (2D): `tests/test_ueberlappung_2d.gd` prüft, dass sich Einrichtung, Vitrinen, Treppen und Türen nicht überschneiden und nicht in Wände ragen. Ausnahmen: Türen und Fenster liegen absichtlich in der Wandlinie, die Kasse darf auf dem Tresen oder auf einem Tisch liegen.
- Geometrie in 2D: Die Prüfung gilt auch für die Zeichnung im Grundriss, nicht nur für die Daten. `tests/test_geometrie_2d.gd` prüft jede Tür und jedes Fenster (Codes D und F) so, wie die Ansicht sie zeichnet: genau so dick wie die Mauer, auf der Mittelachse einer Mauer, innerhalb der Mauerenden. Ändert man Zeichnung, Grundriss oder Mauern, muss diese Prüfung grün sein. Eine Öffnung, die die volle Feldfläche füllt, ragt sonst über die Außenwand.
- Abstände in 3D: `tests/test_ueberlappung_3d.gd` prüft die 3D-Körper in der Ausführung der drei bestehenden Gebäude. Beute in Vitrinen und Safes, Türblätter, Bilder und Gemälde zählen nicht.
- Beim Platzieren eines Objekts in 3D die Körpergröße berücksichtigen (Halbe Breite plus Abstand zur Wand), nicht nur das Raster. Der Fluchtwagen steht vom Gebäuderand aus, nicht von einer festen Zahl.
- Dekoobjekte nutzen dieselben Grundrisskacheln wie die Beute (C, S, K) oder die Dekotypen R, Z, P, damit Kollision und Sichtregel gleich sind.
- Jedes neu verwendete Möbelmodell bekommt seine Grundfläche in `daten/moebel.json` (`groesse`): das, was man im Spiel sieht, auf ganze Felder gerundet. Soll ein Stuhl mittig davor passen, ist die Breite ungerade (1 oder 3). Modelle werden nie über ihre echte Größe vergrößert; Reihenmöbel (`strecken`) füllen ihre Länge.
- Schatten: eine Regel für alles, was auf dem Boden steht (`_schatten`, `SCHATTEN_VERSATZ` in `scripts/data.gd`): gleiche Richtung, gleiche Länge. Nur sichtbare Leuchten werfen zusätzlich weiche Schatten, Raumlampen und Mond nicht. `tests/test_bodenschatten.gd` prüft das.

- Raumabnahme: Nach Änderungen an Räumen `tools/raumpruefung.sh` laufen lassen und nur die dort gemeldeten Etagen im Bild prüfen (Licht, Schatten, Wandabstand, Laufwege). Mit `tools/raumabnahme.gd -- abnehmen <Gebäude> [Etage]` wird erst abgenommen, wenn der Auftraggeber den Raum für fertig erklärt.

## Alarm und Einstieg
- Jedes Gebäude mit Alarmanlage braucht einen Einstieg ohne Alarm. Entweder eine Schwachstelle (Tür oder Fenster ohne Alarmkontakt) oder die Eintrittskarte des Informanten für die Haupttür (`karte_tuer` im Ziel).
- Nicht jedes Gebäude bekommt eine Schwachstelle. Das Museum braucht die Karte.
- Aufbrechen einer gesicherten Tür oder Vitrine löst den Alarmkontakt aus wie das Öffnen.
- `tests/test_ziel_durchlauf.gd` prüft diese Regeln.

## Code
- Sauber heißt: keine toten Funktionen, Variablen, Schlüssel oder Dateien; keine auskommentierten Blöcke; keine Debug-Reste.
- Eine Quelle der Wahrheit: Spielwerte in `scripts/data.gd`, Texte in `scripts/texte.gd`. Keine Zahl oder Text doppelt im Code.
- Keine Sonderfälle über einzelne IDs im Code (also kein `if id == "deko_vitrine"`). Verhalten kommt aus Eigenschaften wie `leer` oder dem Kachel-Typ.
- Kleine Funktionen mit klaren Namen. Keine Funktion ist länger als 60 Zeilen; längere Funktionen werden in benannte Helfer aufgeteilt. Kommentare erklären das Warum, nicht das Was.
- Godot-Log ohne Fehler und Parse-Warnungen. Warnungen gelten als Fehler.
- Neue Funktion oder neues Verhalten: passender Test dazu.

## IDs und Bezüge
- IDs sind klein geschrieben, ASCII, mit Unterstrich (`deko_vitrine`). Eine ID ist pro Kategorie eindeutig.
- Umbenennen einer ID nur mit Suche über alle Dateien (Daten, Pläne, Texte, Tests). Anzeigetexte stehen nie in der ID.
- Jeder Bezug muss auf etwas Vorhandenes zeigen: Beute, Tür, Punkt, Kachel, Textschlüssel. Ein Bezug auf eine fehlende ID ist ein Fehler.
- Geplante Gebäude (heute `museum`) stehen in `PLANUNG` in `tests/test_bezuege.gd`. Dort gilt der Feingrundriss-Check erst, wenn das Gebäude gebaut ist. Dann aus der Liste nehmen.
- `tests/test_bezuege.gd` prüft ID-Format und Eindeutigkeit, Verweise, Koordinaten, Grundrisscodes und Texte für alle Ziele.
- Koordinaten liegen innerhalb des Grundrisses und auf einem begehbaren Feld, wenn dort ein Objekt oder ein Punkt steht.

## Daten und Tabellen
- Jeder Eintrag eines Typs hat dieselben Pflichtfelder in derselben Reihenfolge.
- Zahlen mit Einheit im Namen oder im Kommentar (`gewicht` in kg, `time` in Sekunden).
- Schlüssel für Texte beginnen mit der Kategorie (`deko.`, `fail.`, `sim.`), Deutsch und Englisch stehen paarweise.

## Prozess
- Kleine Commits mit verständlicher Nachricht. Nicht mehrere Themen in einem Commit mischen.
- Vor jedem Commit: `tools/pruefe_alles.sh` (mit `GODOT=<Pfad zum Godot-Binary>` aufrufen).
- Änderungen am Spielstand-Format nur mit Versionsnummer und Hinweis im Commit.
- „Commit and push“ heißt in jeder Umgebung: auf `dekoobjekte` committen und pushen und den Stand direkt nach `main` übernehmen und pushen, ohne Pull Request. Nie mit Gewalt (`--force`); bei Konflikten erst nachfragen.
