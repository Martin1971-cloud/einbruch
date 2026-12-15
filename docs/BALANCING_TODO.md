# Balancing: offene Aufgabe (nach Fertigstellung des Kiosks)

- Ziel: Beutewerte, Kosten, Polizeizeit und Schwierigkeit für alle Gebäude gegeneinander prüfen und festlegen.
- Ausgangspunkt: Kiosk „Zum Anker“ mit 20.000 € Beute (Kasse 4.000 €, Wertschrank 16.000 €). Der Originalwert 380 wird nicht übernommen, weil die Einheit unbekannt ist.
- Original-Relation (Referenz, `docs/REFERENZ_ORIGINALDATEN.md`) nur als Ordnung nutzen, nicht als Geldbetrag.
- Prüfen je Gebäude: Beute, Teamkosten, Fahrt, Polizeizeit, Schwierigkeit der Schlösser und Wachen, Ergebnis der Testdurchläufe.
- Testdurchläufe mit Teams unterschiedlicher Größe, bevor die Werte festgelegt werden.

## Stand: Balancing der ersten drei Gebäude
Erlös = Beute aus der Tasche, verkauft an einem Hehler, der für die ganze Beute am meisten zahlt (GameData.HEHLER). Kosten: Honorare, Wagenmiete, Ermittlung, Werkzeug.

| Gebäude | Beute gesamt | Polizeizeit | Schlösser (Komplexität) | Sicherung |
|---|---|---|---|---|
| 1 Kiosk „Zum Anker“ | 20.000 € | 600 s (Original) | Eingang 20 | keine |
| 2 Kuriositätenladen „Alte Gasse 7“ | 57.500 € (halbiert, vorher 115.000 €) | 880 s (Original) | Eingang 35, Innentür (Mitteltür) 25, Vitrinen 40 | keine Alarm, keine Wache |
| 3 Juwelier „Silberstern“ | 180.000 € | 600 s (kürzer als Original 900: Alarm wird direkt aufgeschaltet) | Eingang 40, Stahltür 60, Alarmpanel 45 | Alarmpanel, Mikrofon, Glasbruchmelder am Schaufenster |

Realistische Sicherungen, die eingebaut wurden:
- Glasbruchmelder am Schaufenster: reagiert schon auf kleinen Lärm (Schwelle 15). Der Glasschneider ist leise genug, das Brecheisen nicht.
- Mikrofon im Verkauf (Schwelle 25).
- Alarmpanel mit Überbrückung über Elektronik-Werkzeug.
- Stahltür zum Tresor: nur Schneidbrenner oder Stethoskop.

Offen: Werte im Testdurchlauf mit verschiedenen Teamgrößen prüfen (siehe oben), Museum ist noch nicht bewertet.

## Testdurchläufe (tests/balance_lauf.gd, ohne Grafik)
Stand: Plan wird aus den Gebäudedaten erzeugt (Türen, Beute, Treppen). Auto Limousine bzw. Kombi wie angegeben. Kontostand = Startgeld − Erstausstattung + Erlös − Honorare − Wagenmiete. Alle Läufe ohne Alarm. Erlös = echter Verkauf der Tasche an einem Hehler (bester Satz), nicht mehr die Schätzung.

| Gebäude | Team | Erlös | Kontostand |
|---|---|---|---|
| Kiosk (Teodor führt aus, Limousine) | 2 Personen | 25.200 € | +29.000 € |
| Kiosk | 3 Personen | 25.200 € | +22.900 € |
| Kiosk | 4 Personen | 25.200 € | +19.300 € |
| Kuriositätenladen (Teodor allein, Kombi) | 2 Personen | 15.000 € | +5.300 € |
| Kuriositätenladen | 3 Personen | 15.000 € | −800 € |
| Kuriositätenladen | 4 Personen | 15.000 € | −4.400 € |
| Kuriositätenladen (Teodor und Otto je eigener Teil, Kombi) | 2 Personen | 33.000 € | +23.300 € |
| Juwelier (`testhaus`) | – | nicht neu gemessen, alte Werte: +100.300 € (2 Personen) |

Befunde:
- Der Kiosk bleibt mit allen Teamgrößen im Plus. Mehr Personen kosten nur Honorar. Die Warnung im Planer greift erst, wenn der Erlös die Kosten nicht mehr deckt.
- Kleinwagen und Sportwagen bringen beim Kiosk nichts: Der Lauf bricht ab, weil die Beute nicht hineinpasst (`ABBRUCH`, Erlös 0). Das ist bisher nicht geprüft.
- Der Kuriositätenladen braucht zwei Personen für die volle Beute. Teodor allein nimmt nur 15.000 € mit (die 5-kg-Kassette passt nicht in seine Tragkraft). Mit zwei Personen (Teodor und Otto, je eigener Teil) sind es 57.500 € Beute, 33.000 € Erlös.
- Fahrzeug-Größe zählt: Mit der Limousine passen die großen Gemälde nicht, deshalb nur 21.000 € bei zwei Personen. Kleinwagen und Sportwagen brechen ab.
- Das Skript deckt den Juwelier noch nicht ab (der Eintrag `testhaus` mit Stahltür braucht eigene Werkzeuge).

## Komplette Testreihe (nach dem Balancing)
- 31 Tests: 30 bestanden. `test_durchlauf` scheitert weiter am Frame-Budget (4000 Frames). Ein Lauf mit 40000 Frames war in dieser Umgebung nicht in angemessener Zeit fertig und wurde abgebrochen. Ursache ist die Geschwindigkeit der Rendering-Umgebung, nicht die Logik.
- Testdurchläufe ohne Grafik (`tests/balance_lauf.gd`): Ergebnisse siehe oben.
- Ungültiger Versuch verworfen: Brecheisen an der Stahltür ist nach den Regeln nicht zulässig (nur Schneidbrenner oder Stethoskop).

## Kiosk mit mehreren Personen (tests/kiosk_team.gd, Arbeitsteilung über Signal „tuer“)
| Team | Zeit | Auszahlung | Kosten | Ergebnis |
|---|---|---|---|---|
| Teo allein | 71 s | 12.000 € | 7.700 € | +4.300 € |
| Teo + Ilja (Ilja öffnet den Wertschrank) | 55 s | 12.000 € | 13.700 € | −1.700 € |
| Teo + Ilja + Rosa (Rosa wartet, dann Tresor-Beute) | 75 s | 12.000 € | 17.200 € | −5.200 € |

Befund: Die Beute des Kiosks ist klein und passt in die Hände einer Person. Mehr Personen sparen Zeit, bringen aber keine Beute und kosten Honorar. Ergebnis mit Team von zwei Personen ist negativ.
Entscheidung offen: Honorar für kleine Orte senken, oder Warnung im Planer, oder den Kiosk bewusst als Einzel-Einstieg lassen.

## Entscheidung: Teamgröße ist Spielerwahl
- Der Spieler entscheidet die Teamgröße. Größeres Team = mehr Honorar, dafür schneller. Kleines Team = mehr Gewinn, dafür langsamer.
- Keine Pflicht-Änderung der Werte für kleine Orte. Der Kiosk bleibt, wie er ist (20.000 €).
- Zeit wird bei schweren Gebäuden ein Faktor: Die Polizeizeit (`police_time`) ist schon ein Zeitdruck je Gebäude (Kiosk 600 s, Laden 880 s, Juwelier 600 s). Künftig kann die Zeit zusätzlich die Lage verschärfen, etwa über Wachrundgänge oder Schichtwechsel, die nach einer bestimmten Zeit kommen.
- Für die Planung: Die Teamgröße soll im Planer sichtbar sein mit Kosten und voraussichtlicher Zeit, damit die Entscheidung bewusst fällt (offen, nicht umgesetzt).

## Stufen für Werkzeuge und Autos (Laden und Autohaus)
Stufe = Anzahl erfolgreich abgeschlossener Gebäude. Gesperrte Artikel stehen im Laden mit dem Hinweis „gesperrt, ab „…““ und sind nicht kaufbar. Der Startbetrag ist 80.000 €.

| Stufe (ab) | Werkzeuge | Autos |
|---|---|---|
| 0 (Anfang) | Dietrich-Set 300 €, Schlosstecher 150 €, Brecheisen 200 €, Hammer 60 €, Glasschneider 120 € | Limousine (Miete 1.500 € je Einbruch) |
| 1 (nach Kiosk) | Axt 120 € | Kombi Grau 15.000 € |
| 2 (nach Kuriositätenladen) | Bohrmaschine 700 €, Elektroset 900 €, Stethoskop 500 €, Schneidbrenner 2.500 € | Sportwagen 42.000 € |
| 3 (nach Juwelier) | Chloroform 250 €, Kernbohrer 3.000 €, Dynamit 1.500 € | – |

Prüfung je Gebäude (tests/test_stufen.gd):
- Kiosk: Dietrich-Set (Stufe 0). Ausreichend.
- Kuriositätenladen: Dietrich-Set, Glasschneider für das Schaufenster (Stufe 1, nach dem Kiosk verfügbar).
- Juwelier: Stahltür braucht Schneidbrenner oder Stethoskop (Stufe 2, nach dem Laden verfügbar), Alarmpanel Elektroset (Stufe 2).
- Museum: Wache braucht Chloroform (Stufe 3, nach dem Juwelier verfügbar).
Die Geldlage passt: Der Start mit 80.000 € deckt Stufe 0 und 1 ab, der Sportwagen ist nach dem Laden mit 115.000 € Beute erreichbar.

### Regel: Werkzeug nach Objekt
Sobald ein Objekt im Gebäude vorkommt, ist sein Werkzeug ab dem ersten Gebäude mit diesem Objekt verfügbar, auch wenn man es mit einem anderen Werkzeug aufbrechen könnte:
- Fenster oder Glasvitrine: Glasschneider (Stufe 0, weil der Kiosk schon ein Schaufenster hat). Das Museum hat Glasvitrinen (Flag `glasvitrinen`).
- Stahltür oder Tresor: Schneidbrenner, Stethoskop, Kernbohrer oder Dynamit (Stufe 2, Juwelier).
- Alarmpanel: Elektroset (Stufe 2, Juwelier).
- Wache: Chloroform (Stufe 3, Museum).
- Schloss: Dietrich-Set (Stufe 0).
Geprüft in `tests/test_stufen.gd`, das die Anforderungen aus den Gebäudedaten liest.

## Umgesetzt: Ablauf, Logik, Grafik (Punkte aus dem letzten Schritt)
- Planer: Vorschau zeigt oben Teamgröße, Kosten (Honorar, Wagen), Gewinn und Dauer. Alarme nennen den auslösenden Melder.
- Testdurchlauf (`test_durchlauf`): treibt die Simulation direkt voran statt auf Bilder zu warten. Läuft jetzt in wenigen Sekunden und besteht.
- Laden und Autohaus: Sperre mit Hinweis geprüft (`test_laden_sperre`).
- Glasbruchmelder: Alarm mit Namen im Protokoll und in der Planer-Vorschau (`test_melder`).
- Ortsbilder: in der Stadtkarte geprüft (Juwelier und Kuriositätenladen).
- Komplette Testreihe: 35 Tests, alle bestanden.

## Lautstärke im Planer
- Die Simulation merkt sich die lauteste Lautstärke des Einbruchs (`peak_loud`) und die Grenze des Gebäudes (`max_volume`).
- Die Vorschau zeigt direkt unter dem Team: Lautstärke in dB und die Grenze. Grün bis 70 % der Grenze, gelb bis zur Grenze, rot darüber (dann wird Alarm ausgelöst).
- Geprüft mit `test_laerm`, `test_sim`, `test_planung_klick`, `test_juwelier`, `test_melder`.
- Lautstärke je Aktion: Jeder Ablaufschritt speichert seine Lautstärke. Im Zeitplan steht bei lauten Schritten (über 5 dB) die Zahl am Balken und im Tooltip „Lärm: x dB“. Geprüft mit `test_laerm_aktion` (Gehen 5 dB, Brecheisen 57 dB).
- Zeitplan mit Brecheisen-Plan geprüft (`tests/pruef_brecheisen.gd`): roter Schild „22 dB“ am Brecheisen-Balken, auch bei kurzer Dauer. Der Wert ist niedriger als die 57 dB ohne Kleidung, weil Teodor im Planer mit seiner Ausrüstung antritt (Kleidung dämpft den Lärm).
- Kiosk-Plan geprüft (`tests/kiosk_laerm.gd`): Dietrich-Set ohne Kleidung 3,7 bis 4,1 dB, Spitze 5 dB (Gehen), also leise und ohne Schild im Zeitplan. Brecheisen mit Gummisohlen (Dämpfung 0,4) 22,9 dB, mit Schild. Ohne Kleidung wären es 57 dB. Die Gummisohlen dämpfen also den Brecheisen-Lärm deutlich.

## Hinweissystem (erste drei Hinweise)
- Texte liegen in `GameData.HINTS` (Schlüssel: glas, treppe, laut).
- Jeder Hinweis erscheint nur einmal. Gesehene Hinweise stehen im Spielstand (`hints_seen`) und werden beim Neustart zurückgesetzt.
- Auslöser: „Glas“ beim ersten Klick auf ein Schaufenster, „Treppe“ beim ersten Klick auf ein Treppenfeld, „Lärm“ wenn eine Aktion lauter als 5,5 dB ist.
- Geprüft mit `test_hinweise` (Text vorhanden, einmalig, Auslösung über den Grundriss) und den Planer-Tests. Sichtbild: `pruef_hinweis.gd`.
- Noch offen: geführte erste Mission, Lexikon, Optionen zum Abschalten der Hinweise.

## Lexikon
- 22 Einträge in `GameData.LEXIKON` (Ermittlung, Honorar, Fluchtwagen, Auszahlung, Gewinn, Dauer, Lautstärke, Alarm, Polizeizeit, Wachrate, Fahndung, Werkzeug, Freischaltung, Tür, Vitrine, Schaufenster, Treppe, Etage, Beute, Mikrofon, Glasbruchmelder, Wache).
- Öffnen mit L von jedem Bildschirm aus oder über „Lexikon (L)“ im Stadtkopf. Esc oder ein zweites L schließt es.
- Suchfeld: filtert nach Begriff und Text (Suche „Lärm“ findet „Lautstärke“).
- Geprüft mit `test_lexikon` (Einträge, Suche, Öffnen und Schließen) und den Screen-Tests. Sichtbild: `pruef_lexikon.gd`.
- Noch offen: geführte erste Mission, Option zum Abschalten der Hinweise.
- Hinweise abschalten: Schalter „Hinweise: an/aus“ im Lexikon, Einstellung im Spielstand (`hints_enabled`). „Alle Hinweise wieder zeigen“ setzt die gesehenen Hinweise zurück. Geprüft mit `test_hinweise`.

## Optionen
- Öffnen mit O von jedem Bildschirm aus oder über „Optionen (O)“ im Stadtkopf. Esc schließt.
- Musik: 0 bis 100 % in 10er-Schritten, sofort wirksam.
- Textgröße in der Planung: 10 bis 18 (nur die Planung, andere Bildschirme haben feste Größen).
- Hinweise an/aus (gleicher Schalter wie im Lexikon).
- Vollbild: sofort wirksam, auf dem Desktop.
- Speicherung in einer eigenen Datei (`user://einbruch_optionen.cfg`), getrennt vom Spielstand.
- Geprüft mit `test_optionen` (speichern, laden, Grenzen, Öffnen) und den Planer-, Hinweis- und Lexikon-Tests. Sichtbild: `pruef_optionen.gd`.
- Noch offen: Farbmodus für Farbenblinde, Schriftgröße außerhalb der Planung.

## Rückblick: Journal
- Öffnen mit J oder „Journal (J)“ im Stadtkopf. Esc schließt.
- Je Einbruch ein Eintrag: Tag und Uhrzeit, Ziel, Ergebnis (mit Symbol und Wort), Auszahlung, Kosten, Gewinn, Dauer, Beute, ausgelöster Alarm (mit Melder), fehlgeschlagene Aktionen (die ersten drei).
- Zusammenfassung oben: Einbrüche, erfolgreiche, festgenommene, Summen.
- Gespeichert im Spielstand (höchstens 200 Einträge), neues Spiel leert es.
- Geprüft mit `test_journal`. Sichtbild: `pruef_journal.gd`. Dabei einen Parse-Fehler behoben (Typangabe).

## Spielende und Speicherplätze
- Spielende: Fahndung 100 oder Pleite (Geld unter den günstigsten Kosten eines Einbruchs, derzeit 6.200 €). Danach der Bildschirm „Spielende“ mit Grund, Bilanz aus dem Journal und den Wegen „Neues Spiel“ oder „Zum Titelbild“. Festnahme beendet das Spiel nicht, sie kostet Auszahlung und erhöht die Fahndung.
- Speicherplätze: drei Plätze, Übersicht mit Tag, Geld und Einbrüchen. Neues Spiel auf belegtem Platz fragt vorher nach. Vor jedem Überschreiben oder Löschen bleibt eine Sicherung (.bak). „Fortsetzen“ lädt den zuletzt benutzten Platz. Der alte Einzelstand wird auf Platz 1 übernommen.
- Geprüft mit `test_spielende` und `test_spielstaende`. Sichtbilder: `pruef_spielende.gd`, `pruef_spielstaende.gd`.

## Tastatur, Bedienung und Barrierefreiheit
- Planung: Leertaste (abspielen oder Pause), Tab und Shift+Tab (Person wechseln), Entf (letzte Aktion zurück), dazu Strg+Z und Esc. Die Kürzel stehen im Lexikon unter „Tastenkürzel“. F1 öffnet das Lexikon.
- Tooltips auf den wichtigsten Planer-Knöpfen (Abspielen, Rückgängig, Speichern, Laden, Vorschau). Noch nicht auf allen Knöpfen.
- Barrierefreiheit: Die Lautstärke-Zeile nennt das Ergebnis mit Wort (leise, hörbar, Alarm), das Journal nutzt Symbole (✔, ✖, ⚠, ✗) und Wörter. Die Farben allein tragen die Bedeutung dort nicht mehr.
- Noch offen: Farben auf der Karte und in der 3D-Ansicht (Sichtfelder, Wachen, Sicherheitsstufen) brauchen Muster oder Symbole, und ein Farbmodus für Farbenblinde wäre sinnvoll.
- Geprüft mit `test_tastatur`, `test_laerm`, `test_planung_klick`, `test_hinweise`.

## Entwickler-Punkte
- Telemetrie (lokal, nur wenn eingeschaltet): Optionen → „Telemetrie (nur lokal)“. Je Einbruch eine Zeile in `user://einbruch_telemetrie.jsonl` (Ziel, Stufe, Teamgröße, Ergebnis, Auszahlung, Kosten, Dauer, Alarmquelle, Fehler, letzte Aktion, Spitzen-dB). Keine Namen. Geprüft mit `test_telemetrie`.
- Prüf-Pipeline: `tools/pruefe_alles.sh` führt alle 47 Tests aus, schreibt eine Zusammenfassung und endet mit 1 bei Fehlern. Letzter Lauf: 47 Tests, 0 Fehler.
- Lokalisierung: Texttabelle `scripts/texte.gd` (Deutsch und Englisch). Umgestellt sind Spielende, Optionen und Journal. Der Rest liegt noch im Code.
- Versionsnummer und Migration: Spielstand trägt `version` (aktuell 2). Ältere Stände werden beim Laden ergänzt. Neuere Versionen werden abgelehnt mit Hinweis. Geprüft mit `test_spielstand_version`.
- Fehlerbericht: Bei einem nicht ladbaren Platz erscheint eine Meldung mit Hinweis. Liegt eine Sicherung vor, wird sie automatisch wiederhergestellt und der Spieler wird informiert. Fehler stehen zusätzlich in `user://einbruch_fehler.log`. Geprüft mit `test_fehlerbericht`.
- Profiling der 3D-Ansicht (`tests/profil_3d.gd`, Software-Rendering): Sichtkegel der Wachen ca. 3,7 ms je Aufruf (der größte Posten), Zustand 0,07 ms, Etagen 0,16 ms. Die Zeit der Grafikkarte ist nicht gemessen; dafür braucht es Messungen auf echter Hardware.
- Noch offen: Lokalisierung der übrigen Texte, Profiling mit echter Grafikkarte, Sichtkegel-Optimierung (Aktualisierung seltener oder nur bei sichtbaren Wachen), Schalter für einfachere Darstellung.

## Umgesetzt in diesem Schritt
- Prüf-Pipeline: 48 Tests, 0 Fehler (zwei Läufe und ein Lauf nach den letzten Änderungen).
- Wachsicht: Sichtkegel werden nur neu gebaut, wenn sich Position, Blickrichtung, Sichtweite oder Zustand der Wache ändern. Im Messlauf mit ruhender Szene fällt der Aufwand von 3,65 ms auf 0,01 ms. Bei sich bewegenden Wachen fällt der Gewinn kleiner aus, das ist nicht separat gemessen.
- Schalter „Einfache Darstellung (ohne Sichtkegel)“ in den Optionen: blendet Sichtkegel, Sichtlinien und Ringe aus. Gespeichert in den Optionen. Geprüft mit `test_einfach`.
- Profiling mit echter Grafikkarte: nicht möglich in dieser Umgebung (nur Software-Rendering, kein angebundener Rechner). Anleitung: `tests/profil_3d.gd` auf dem eigenen Rechner ausführen (`godot --path . --script res://tests/profil_3d.gd -- <Ordner>`) und die Zeilen „PROFIL“ senden.
- Lokalisierung der übrigen Texte: nicht abgeschlossen. Im Code stehen noch 539 deutsche Texte in 17 Dateien. Umstellung je Bildschirm, mit einer Prüfung, die deutsche Texte außerhalb der Texttabelle meldet.

## Lokalisierung (laufend)
- Umgestellt: Titel, Kopfzeile und Knöpfe der Stadt, Ortsbeschriftungen (Schlüssel in `scripts/texte.gd`, Deutsch und Englisch). Geprüft mit `test_lokalisierung_stadt`.
- Noch offen: Planung, Organisation, Ausführung, Auswertung, Laden, Meldungen und Protokolltexte. Verbleibend etwa 509 deutsche Textstellen im Code.
- Planung umgestellt: Kopfzeile, Legende, Checkliste, Knöpfe, Tooltips, Statuswörter, Aktionsbeschreibungen (Deutsch und Englisch). Geprüft mit `test_lokalisierung_planung`. Verbleibend etwa 452 deutsche Textstellen, vor allem Meldungen mit Platzhaltern in Organisation, Ausführung, Auswertung und Protokoll.
- Organisation umgestellt: Titel, Gruppen, Fähigkeitenliste, Besitz, Hinweise und Meldungen (Deutsch und Englisch). Geprüft mit `test_lokalisierung_organisation`. Verbleibend etwa 424 deutsche Textstellen, vor allem Ausführung, Auswertung, Ereignisse, Protokoll und Meldungen mit Platzhaltern.
- Ausführung und Auswertung umgestellt: Knöpfe, Statusanzeige, Ergebnistexte. Geprüft mit `test_lokalisierung_auswertung`. Verbleibend etwa 401 deutsche Textstellen (Ereignisse, Protokoll, Meldungen mit Platzhaltern, Ortsnamen in Daten).
- Protokoll und Ereignisse umgestellt: Alle Protokollzeilen und Fehlschläge der Simulation (etwa 60) laufen über die Texttabelle, Deutsch und Englisch. Der Alarmgrund (`alarm_source`) und die Überschneidungen (`ueberschneidungen`) sind strukturierte Werte, Journal und Planung lesen sie nicht mehr aus dem Text. Geprüft mit `test_lokalisierung_protokoll`.
- Prüf-Pipeline: 53 Tests. Der letzte Lauf zeigte einen Fehler im Telemetrie-Test (Alarmquelle nur als Text geliefert), der Test ist angepasst und einzeln grün.
- Noch offen: Ereignisse im Town-Teil (Hinweistexte, Tagesmeldungen), Meldungen mit Platzhaltern in der Stadt, Ortsnamen in den Gebäudedaten, ROLE_OF und SKILL_NAMES als Funktionen.
- Stadt-Meldungen und Hinweistexte umgestellt (Stadtmeldungen mit Platzhaltern, sechs Hinweise, Ermittlungsstufen, Skillnamen). Geprüft mit `test_lokalisierung_stadt2`. Pipeline: 54 Tests, 0 Fehler.

## Profiling 3D (Messung auf dem Windows-PC)
- Rechner: NVIDIA GeForce RTX 4080 SUPER, Vulkan, Forward+. Lauf mit `tests/profil_3d.gd` (Testhaus, Ausführung, Etagenwechsel) durchgelaufen, Screenshots 10_alle und 11_og erzeugt.
- CPU je Bild (Gesamtbild ohne Sichtkegel): 0,13 ms. Zustand 0,03 ms, Etagen 0,08 ms.
- Sichtkegel nach Cache-Leerung: 7,93 ms je vollständiger Neuberechnung (alle Wachen). Im Spiel läuft die Aktualisierung alle 0,1 s und nur bei geänderter Wache, im Schnitt deutlich weniger.
- Einfache Darstellung: Sichtkegel 0,00 ms.
- Offen: GPU-Frame-Zeit und Draw-Calls aus dem Monitor-Reiter des Editors. Das Skript misst nur die CPU.
- Hinweis: Messung zuerst mit leerem Cache ergab 0,01 ms. Der Messfehler lag an der Zwischenspeicherung, nicht am Spiel. Die Messung leert den Cache jetzt vor jedem Durchlauf.
- GPU-Auslastung (nvidia-smi, Testlauf profil_3d.gd): im Mittel 0,4 %, Spitze 3 %, 9 Messpunkte. Die Testszene belastet die Grafikkarte kaum. Das ist nur eine Momentaufnahme, kein Spielablauf in Echtzeit. Der Prozessor misst die teuersten Teile (Sichtkegel bis etwa 8 ms je Neuberechnung).
- Noch offen: längere Messung im echten Spielablauf (Ausführung über mindestens 30 s) und die Frame-Zeit der Grafikkarte aus dem Monitor-Reiter des Editors.
- Lokalisierung Werkzeugladen, Autohaus, Spielstände, Spielende, Journal und Lexikon-Suche umgestellt (Deutsch und Englisch). Geprüft mit `test_lokalisierung_rest`. Pipeline: 55 Tests, 0 Fehler.
- Stadtkarte: Zoom mit Mausrad zum Mauszeiger, Ziehen zum Verschieben (nur bei Zoom), Rechtsklick oder Doppelklick setzt die Ansicht zurück. Geprüft mit `test_stadtkarte_zoom`.
- Werkzeugladen: Kaufstatus als Kästchen am Zeilenanfang („[✓]“ / „[  ]“). Sperrhinweis neu formuliert: „nach erfolgreichem Einbruch bei …“ (vorher „ab …“ mit doppeltem Anführungszeichen). Geprüft mit `test_stufen`.
- Werkzeugladen: Werkzeug und Kleidung nebeneinander in zwei Spalten (Werkzeug breiter), damit die Kleidung nicht unter der Liste verschwindet.
- Werkzeuge: Anzeige nennt die Fähigkeit, die die Crew wirklich hat (Technik, Kampf, Elektronik) statt „Safes“ oder „Sprengstoff“. Schneidbrenner ab Technik 55, Kernbohrer ab 65 (Fachmann). Dauer sinkt mit der Fähigkeit (ab 100 % etwa ein Drittel der Basiszeit), das steht jetzt im Tooltip und im Lexikon.
- Offen: Die Vorschau in der Planung zeigt die Dauer noch nicht pro Person. Eine Anzeige „Dauer mit diesem Teammitglied“ wäre der nächste Schritt.
- Kasse statt Vitrine: Menü, Meldungen, Fehlschläge und Planer-Hilfe nennen bei der Kasse „Kasse“ (Begriff je Behälter über `obj.kasse`/`obj.vitrine`). Lexikon-Eintrag „Kasse“ ergänzt. Pipeline: 56 Tests, 0 Fehler.
- Zeitleiste: Länge richtet sich nach dem Plan (vorher feste Mindestlänge 2 Minuten). Vorschau zeigt die Dauer je Person und Werkzeug, mit Fähigkeit (Segment-Feld `dur`). Pipeline: 56 Tests, 0 Fehler.
- Offen: Gestrichelte Darstellung der Tür in der 3D-Ausführung (Otto vor der Tür). Auf Standbildern vor dem Öffnen nicht reproduzierbar, vermutlich Flimmern der offenen Türblätter an den Wandflächen.
- Auswertung: Ablauf als Zeitleiste mit einer Spalte je Person, Filter nach Person, Alarm über die ganze Breite. Beute je Person oberhalb. Grundlage: strukturierte Ereignisse `events` in der Simulation (Zeit, Person, Art, Objekt, Ergebnis).
- Zeitleiste: nur noch die aktuelle Zeit, keine Gesamtzeit mehr. Einzige zeitliche Grenze ist die Polizei (Alarm). Eine Maximalzeit für einzelne Aktionen gibt es nicht; das wäre eine eigene Designentscheidung.
- Pipeline: 56 Tests, 0 Fehler.
- Telemetrie-Schalter nur noch in Entwicklungsbuilds sichtbar (`OS.is_debug_build()`). In Auslieferungsbuilds schreibt das Spiel nichts, auch nicht bei einer alten Einstellung. Pipeline: 56 Tests, 0 Fehler.
- Hintergründe: Pinnwand bei der Personenauswahl (gedämpft), Büro hinter dem Grundriss (der Rasen außen entfällt, wenn ein Hintergrund gesetzt ist). Bilder: assets/art/bg_pinnwand.webp, bg_buero.webp.
- Musik: Stadt und Planung mit Bogenstreichern (Cello-Klang, weich mit Vibrato), Ausführung mit Pizzicato-Streichern. Erzeugt mit tools/make_streicher.py (eigene Synthese, keine Samples). Lautheit an die bisherige Musik angeglichen. Noch nicht gehört: bitte prüfen.
- Hintergrund-Idee für später: Blaupause (Bild mit Gebäudeplänen) für Ermittlung oder Vorbereitung. Für die Planung ungeeignet: eigene Linien und Raster stören den Grundriss.
- Lokalisierung weiter: Planung, Organisation, Optionen, Stadtkarte, Zeitleiste und Simulationsmeldungen über die Texttabelle (Deutsch und Englisch). Bewusst deutsch geblieben: Ortsnamen, die als Schlüssel für Aktionen dienen. Noch offen: Zustandsbezeichnungen im Grundriss, Gebäudedaten, Hilfetexte der Planung.
- Auswertung: Bild je Ausgang (erfolgreich oben, Festnahme unten), aus den hochgeladenen Motiven. Bei Abbruch ohne Bild. Quelle: assets/art/result_erfolg.webp und result_fehl.webp.
- Lokalisierung: Zustandsbezeichnungen im Grundriss (Rundgang, Anfahrt, ALARM …), Beschreibungen Fenster/Wand/Außen/Raum und die Planer-Hilfe umgestellt. Noch offen: Gebäudedaten in scripts/data.gd (Fakten, Dialoge, Bedarfsgründe, Hinweise zu Fähigkeiten).
- Gebäudedaten: englische Fassung über scripts/texte_daten.gd (Texte.d). Umgestellt: Stadtansicht (Name, Beschreibung, Dialog, Fakten, Bedarf), Laden (Werkzeug-, Kleidungs- und Fahrzeugnamen), Planung (Ziel, Werkzeuge), Lexikon, Hinweise, Fähigkeitenhinweise. Namen der Crew bleiben unverändert. Test: test_lokalisierung_daten. Noch offen: Beutenamen in Ergebnis und Protokoll, Kartenbeschriftungen im Grundriss.
- Texttabelle: Gebäudedaten sind in scripts/texte.gd zusammengeführt (texte_daten.gd entfällt). tools/texte_pruefen.py meldet fehlende englische Fassungen (Fehler, bricht die Pipeline ab) und feste deutsche Texte im Code (Warnung, 25 Stück, Stand nach dieser Runde). Export/Import als CSV ist optional und noch nicht gebaut.
- GPU-Last im echten Spielablauf (RTX 4080 SUPER, Kiosk-Einbruch in Echtzeit, 52 s, Ergebnis Entkommen): GPU im Mittel 28 %, Spitze 35 %. Bildrate meist 144 (vermutlich Monitor-Grenze, Vsync), Mittel 142. Bildzeit rund 10 ms. Einzelbilder mit 50 bis 60 ms bei 19 s und 43 s, Start bei 70 fps. Offen: Ursache der Ausreißer prüfen, Messung ohne Vsync.
- GPU-Messung ohne Vsync (RTX 4080 SUPER, Kiosk-Einbruch in Echtzeit, 52 s): Bildrate im Schnitt rund 2230, Bildzeit rund 1,2 ms. GPU im Mittel 68 %, Spitze 85 %. Die Auslastung schwankt stark, nvidia-smi ist dafür grob, die Werte mit Vsync (28 %) und ohne (68 %) lassen sich nicht direkt vergleichen.
- Ruckler (wichtiger als die Auslastung): einzelne Bilder dauern 13 bis 60 ms, bei 6, 7, 9, 19, 23 und 44 s. Ursache vermutlich Software (Laden, Ton oder Speicherverwaltung), nicht die Grafikkarte. Offen: mit dem Profiler finden.
- Ruckler-Diagnose auf dem PC (RTX 4080 SUPER, Echtzeitlauf, 52 s): drei Bilder über 20 ms (17,7 s, 40,8 s, 42,3 s), jeweils 26 bis 45 ms. Dabei Verarbeitung nur 10 bis 15 ms, Physik 0 ms, Knoten unverändert (142), Speicher +0,01 MB. Die übrige Zeit liegt außerhalb des Spielcodes (Darstellung, Treiber oder anderes Programm). Ein Laden durch das Spiel ist damit unwahrscheinlich. Nächster Schritt: Ton ausschalten und prüfen, ob die Ausreißer bleiben.
- Ruckler ohne Ton (Musik aus): die Ausreißer bleiben (17,7 s, 36,1 s, 42,3 s, 43,7 s). Der Ton ist also nicht die Ursache. Neu: bei 43,7 s dauert die Verarbeitung 60 ms (echte Spielzeit), bei 36,1 s 21 ms. Nächster Schritt: diese Momente im Ablauf zuordnen (was passiert dort).
- Hintergrund der 3D-Ausführung: neues Innenbild (assets/art/bg_juwelier_ausfuehrung.webp), vollflächig hinter der Szene. Passt zum Juwelier; für den Kiosk eventuell ein eigenes Bild.

## Plan: erste drei Gebäude (Kiosk, Kuriositätenladen, Juwelier)
Das Museum (Gebäude 4) bleibt bis zur Fertigstellung der ersten drei unberührt.
1. Kiosk-Balance entscheiden: Honorare für kleine Orte senken, Warnung im Planer oder Einzel-Einstieg (Entscheidung beim Spieler).
2. Balance-Läufe für Kuriositätenladen und Juwelier mit verschiedenen Teamgrößen (vorhandene Testskripte).
3. Planer: Teamgröße mit Kosten und voraussichtlicher Zeit sichtbar machen.
4. Tür-Flimmern auf dem PC mit neuer Türgeometrie prüfen.
5. Ruckler-Ursache weiter eingrenzen (Ausreißer bei 43 s).
6. Eigene 3D-Hintergründe für Kiosk und Juwelier, falls das Hafenbild nicht reicht.

## Ergebnis Punkte 1 bis 3 (erste drei Gebäude)
1. Kiosk: Entscheidung des Spielers. Werte bleiben, keine Warnung und kein Einzel-Einstieg. Der Planer zeigt die Abwägung: kleines Team mehr Gewinn, aber länger; großes Team weniger Gewinn, aber schneller.
2. Balance-Läufe (tests/balance_lauf.gd):
   - Nur Teodor arbeitet: Zeit gleich für alle Teamgrößen (Kiosk 71 s, Kuriositätenladen 121 s, Juwelier 134 s). Mehr Team heißt nur mehr Kosten. Das zeigt noch nicht den Zeitvorteil.
   - Arbeit verteilt (Eingang bei Teodor, Werkzeug-Blöcke reihum, andere warten vor der Tür): Teams sind schneller (Kiosk 61 s, Kuriositätenladen 63 s, Juwelier 64 bis 68 s). Die Auszahlung bei größeren Teams fällt aber deutlich (Kiosk Team 3: 2.400 € statt 12.000 €). Vermutlich Konflikte durch die Rotation, nicht die Spielregeln. Offen: Protokoll der Teams 3 prüfen.
   - Ergebnis nur mit Teodor: Kiosk +4.300 € allein, mit 2 Personen -1.700 €. Kuriositätenladen und Juwelier bleiben mit allen Teamgrößen positiv.
3. Planer: Teambox zeigt Teamgröße und Kosten sofort, die Zeit nach der ersten Vorschau.

## Balance: verteilte Arbeit geprüft (bereinigt)
Zuordnung im Test: Eingang bei Teodor, Werkzeug-Blöcke an Teammitglieder mit ausreichender Fähigkeit, Treppen-Strecke bleibt bei einer Person, andere warten vor der Tür.
- Kiosk: Teams 2 und 3 je 12.000 €, Zeit 61 s (Einzelbetrieb 71 s). Mit Kosten: 2 Personen -1.700 €, 3 Personen -5.200 €.
- Kuriositätenladen: Teams 2 und 3 je 37.200 €, Zeit 99 s (Einzelbetrieb 121 s). Ergebnis +23.500 bzw. +20.000 €.
- Juwelier: Teams 2 und 3 je 108.000 €, Zeit 112 s (Einzelbetrieb 134 s). Ergebnis +94.300 bzw. +90.800 €.
Fazit: Die Auszahlung ist unabhängig von der Teamgröße (gleiche Beute). Ein größeres Team spart Zeit, kostet aber Honorar. Beim Kiosk lohnt sich ein zweites Teammitglied wegen der kleinen Beute nicht.

## Musik aus Pixabay (Quellenhinweis)
- Stadt: Schleife aus „Emotional Cello“ von renrebello (Pixabay). Planung: Schleife aus „Chamber Violins and Cello“ von moonpub (Pixabay). Pixabay-Inhaltslizenz (Zusammenfassung): kostenlos, Namensnennung nicht nötig, Bearbeitung erlaubt, nicht als eigenständiges Produkt verkaufen. Die vollständige Lizenz ist nicht geprüft.
- Quellenhinweis steht in den Optionen (deutsch und englisch). Vor dem Verkauf des Spiels die vollständige Lizenz prüfen.
- Ausführung: Schleife aus „Dramatic Violins“ von music_for_videos (Pixabay), ersetzt die synthetische Ausführungsmusik. Quellenhinweis in den Optionen ergänzt. Gleiche Pixabay-Inhaltslizenz wie oben (vollständige Lizenz nicht geprüft).
