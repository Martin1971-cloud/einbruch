# Raumregeln für Grundrisse und Einrichtung

Stand: freigegeben. Diese Regeln gelten für alle Gebäude, Etagen und Objekte.
Wenn eine Regel und ein bestehender Grundriss sich widersprechen, gewinnt die Regel. Der Grundriss wird angepasst.

## 1. Raster

- **1 Feld = 1 m.** Alle Maße in Feldern oder ganzen Metern.
- **Logik nur in ganzen Feldern.** Objekte, Wände, Türen, Wege und Abstände liegen auf dem Feldraster. Keine halben Felder, keine Abstände wie 0,5 oder 0,75.
- **Bewegung und Sicht** arbeiten intern in Unterfeldern (16 je Feld). Das ist Technik, keine Gestaltungsvorgabe: Die Figuren gleiten, die Sichtlinien sind genau. Die Daten der Gebäude bleiben in ganzen Feldern.
- **Wände** sind volle Felder, 1 m dick. Ein Raum hat ganzzahlige Innenmaße. In der 3D-Ansicht werden Wände 0,5 m dick gezeichnet, auf der Feldlinie zentriert. Im Grundriss und in der Logik bleibt es bei 1 Feld.
- **Türen** sind genau 1 Feld breit und sitzen auf einer Feldgrenze.

## 2. Objekte

- **Stellfläche ganzzahlig:** 1×1, 1×2, 1×3, 2×2 Felder, in beide Richtungen drehbar. Ein Tisch ist 2×1, ein Regal 1×2, eine Theke 1×3, ein Tresor 2×2.
- **Höhenstufen:**
  - niedrig: Boden, Kiste, Stuhl, Zeitungsständer, Blumentopf,
  - mittel: Tisch, Theke, Vitrine, Schreibtisch,
  - hoch: Regal, Schrank, Tresor, Wand mit Bild.
  Die Stufe bestimmt, ob ein Objekt die Sicht verdeckt.
- **Fahrzeuge und alles mit Rädern** stehen auf dem Boden. Die Bildfläche endet an der Bodenlinie.
- **Objekte stehen an einer Wand oder frei im Raum.** Nie in einer Wand, nie halb darin.
- **Regale und Schränke stehen immer an einer Wand.** Die Öffnung (Vorderseite) zeigt in den Raum, die Rückwand liegt an der Wand. Ein Regal steht mit seiner langen Seite an der Wand, nicht nur mit einer Schmalseite.
- **Alle Objekte stehen von Beginn an im Grundriss,** mit und ohne Beute, unabhängig von den Erkenntnissen. Der Grundriss ist die Grundlage für den Aufbau, deshalb fehlt nie ein Objekt.
- **Beute im Grundriss:** Jedes Objekt mit Beute hat einen goldenen Kreis, auch ein Wandbild. Objekte ohne Beute (Deko) haben keinen Kreis. So erkennt man im Grundriss, was Beute ist.
- **Die Erkenntnisse bestimmen nur die Wertangabe:** ohne „Beute“ kein Wert, mit ihr ein gerundeter Wert, vom Informanten der genaue Wert.

## 3. Abstände (immer in ganzen Feldern)

- **Gehweg:** mindestens 1 Feld frei, damit eine Person durchgeht.
- **Bedienstelle** (Tür, Vitrine, Kasse, Tresor, Alarmpanel): 1 Feld frei davor, von der Bedienseite aus.
- **Objekt zu Objekt:** 0 Felder (Anlehnen) oder mindestens 1 Feld. Keine Zwischenwerte.
- **Objekt zu Wand:** 0 Felder (an der Wand) oder mindestens 1 Feld.
- **Person:** belegt 1 Feld.

## 4. Wege

- Vom Eingang und vom Fluchtwagen aus erreicht man jede Bedienstelle und jede Beute über freie Felder. Ein Weg genügt.
- Ein Weg führt nie durch ein Objekt oder eine Wand.
- Ein Objekt darf einen Weg versperren, solange die Beute und die Bedienstelle noch erreichbar bleiben.

## 4a. Architektur und Geometrie

Diese Regeln folgen dem, wie ein Architekt ein Gebäude plant. Sie gelten für Editor und Spiel gleich.

- **A01 Keine Tür in einer Gebäudeecke.** Eine Tür liegt mindestens 1 Feld von jeder Ecke entfernt. Die Tür braucht Wand auf beiden Seiten.
- **A02 Keine Fenster in einer Ecke.** Gleiche Regel wie A01.
- **A03 Außentüren und Fenster liegen an der Außenwand.** Eine Innentür liegt an einer Innenwand.
- **A04 Wände sind geschlossen.** Jede Wand endet an einer anderen Wand oder an der Außenkante. Keine offenen Enden außer an Türen.
- **A05 Räume sind rechteckig oder L-förmig.** Innenmaße in ganzen Feldern. Keine Zacken oder Splitter.
- **A06 Jeder Raum ist erreichbar.** Von einem Eingang oder einer Innentür aus führt ein Weg in jeden Raum.
- **A07 Eine Etage hat mindestens einen Zugang nach außen.** Gilt für das Erdgeschoss, nicht für das Obergeschoss.
- **G01 Wände liegen auf Feldgrenzen,** 1 Feld dick (siehe Abschnitt 1).
- **G02 Türen sind genau 1 Feld breit** und sitzen auf einer Feldgrenze.
- **G03 Objekte liegen nie in einer Wand** und nie halb darin (siehe Abschnitt 2).
- **G04 Treppen liegen auf denselben Feldern in beiden Etagen** (siehe 6c, Punkt 7 und 8).

## 5. Sicht und Transparenz

- **Licht und Schatten:** Warmes Licht. Weiche Schatten werfen nur sichtbare Leuchten (Steh- und Tischlampen); Raumlampen ohne sichtbaren Körper, Mond und Scheinwerfer nicht. Dazu kommt der kurze Bodenschatten unter allem, was steht.
- **Kamera:** fest, orthografisch, Neigung wie im Spiel (etwa 44 Grad von oben). Der Grundriss ist die Draufsicht derselben Ebene, deshalb passen Feld und Bild zusammen.
- **Wände:** volle Blöcke über die Feldbreite (1 m). Ecken und Wandenden stoßen von selbst zusammen. Im Grundriss gilt dafür: Hat ein Wandfeld einen Wandnachbarn, läuft sein Balken bis zur gemeinsamen Feldkante. Lange Wandstücke werden feldweise gezeichnet und danach zusammengefasst. Eine Ecke ist eine saubere L-Form ohne Lücke und ohne Überstand. Tür und Fenster sind Aussparungen in der Wand und liegen in ihrer Zelle. Die Türzarge reicht bis zum Boden und ist so tief wie die Wand.
- **Vorderwand (zur Straße):** Betritt eine Figur das Gebäude und ist ein Zugang offen, wird die Vorderwand gerastert durchlässig, auf 50 % (`GameData.VORDERWAND_DRINNEN`). Dazu gehören Wandkrone und Sturz über der Tür. Der Übergang gleitet über einige Bilder.
- **Bei geschlossener Tür bleibt die Vorderwand fest.** Die Durchlässigkeit gilt nur, wenn man hineingehen kann.
- **Hintere Wand:** bleibt immer voll.
- **Nur Figuren und Gegenstände:** Gegenstände, Beute, Türen und Fenster lösen keine eigene Durchlässigkeit aus.
- **Verdeckte Figuren:** Liegt eine Figur im Gebäude hinter der geschlossenen Vorderwand, erscheint sie als dunkle Silhouette über der Wand (Kopie des Sprites, ohne Tiefentest). Ein dünner Randumriss ist noch offen.
- **Beute und Bedienstellen** dürfen nie hinter einer Wand unsichtbar sein. Liegt ein Gegenstand in der Reihe vor der Vorderwand, muss er dafür eine Reihe weiter nach innen.

## 5a. Gebäude

- Ein Gebäude hat einen Eingang (Tür, 1 Feld) und mindestens einen weiteren Zugang (Fenster oder Tür), der eine Schwachstelle sein kann.
- Ein Raum hat Zonen mit Funktion: Eingangsbereich, Verkauf, Sicherung (Tresor, Wertschrank), Fluchtweg.
- Der Innenraum ist rechteckig oder L-förmig, Innenmaße in ganzen Feldern. Jede Außenwand liegt auf einer Feldgrenze.
- Dekoration und Beute werden nach Zonen verteilt, nicht zufällig.
- Ein Gebäude ohne Wache: Die Polizei kommt nur über Streifen, wenn eine Tür oder ein Fenster zu lange offen steht. Ein Dietrich-Einsatz allein löst keinen Alarm aus (Kuriositätenladen).

## 5b. Objekte

- Jedes Objekt hat Maße in Feldern, eine Höhenstufe (niedrig, mittel, hoch) und eine Bedienseite.
- Die Grafik füllt die Stellfläche des Objekts: ein Feld breit heißt ein Feld breit. Bilder werden dafür auf die Feldbreite skaliert.
- Ein Objekt, das nicht zur Wand gehört, steht mindestens auf einem Feld Abstand zur Südwand, wenn es niedrig ist (Sichtregel).
- Gruppen: Theke mit Hocker, Tisch mit Stühlen, Regal mit Vitrine. Eine Gruppe belegt ganze Felder.

## 6. Organische Einrichtung

- **Gruppen statt Einzelstücke:** Tisch mit Stühlen, Regal mit Vitrine, Theke mit Kasse und Hocker. Eine Gruppe belegt ganze Felder.
- **Zonen:** Ein Raum hat Zonen mit eigener Funktion (Empfang, Arbeitsbereich, Lager, Ausstellung). Jede Zone hat ein eigenes Ordnungsprinzip.
- **Beute und Dekoration gemischt:** keine Beute in einer leeren Ecke und die Dekoration an der anderen Seite. Beute liegt in den Gruppen, Dekoration füllt die Lücken.
- **Unregelmäßigkeit ohne Regelbruch:** Nischen, versetzte Wände, Eckausschnitte, alles auf dem Raster.
- **Nur die Darstellung darf versetzt sein:** Sprites bekommen einen Versatz von höchstens einem Achtel Feld und eine leichte Drehung. Die Logik bleibt unverändert.

## 6a. Funktion und Platzierung

- **Raumfunktion bestimmt die Möbel:** Ein Verkaufsraum hat Theke, Kasse, Vitrinen und Regale. Ein Ausstellungsraum hat Vitrinen und Bilder. Ein Aufenthaltsbereich hat Sitzmöbel und Tisch. Eine Funktion ohne passende Möbel ist ein Fehler.
- **Theke und Kasse:** Die Kasse liegt auf der Theke oder dem Tisch und ist zum Verkäufer ausgerichtet. Sie ist vom Eingang aus zu sehen (Sichtachse).
- **Vitrinen:** an gut einsehbaren Stellen, nie in einem Laufweg oder vor einer Tür.
- **Regale:** an einer Wand, mit Abstand zueinander, so dass Waren erreichbar sind.
- **Sitzmöbel:** in einer natürlichen Gruppe mit Bewegungsfläche. Stuhl und Sessel blicken zu einem Objekt (Tisch, Schreibtisch, Theke) oder in den Raum, nie auf eine nahe Wand.
- **Dekoration:** Bilder an Wandfeldern, Pflanzen in freien Ecken, Teppiche in Aufenthaltsbereichen, Lampen an sinnvollen Stellen. Teppiche und Lampen brauchen Grafiken, die noch fehlen.
- **Blickachsen:** Vom Eingang oder der Innentür aus fällt der Blick auf einen Blickpunkt (Kasse, Vitrine, Bild), nicht auf eine leere Wand.

## 6a2. Einrichten wie ein Innenarchitekt

- **Gruppen mit Zweck:** Leseecke (Sessel, Lampentisch, Pflanze), Sitzgruppe (zwei Sessel, Lampentisch, Teppich), Lagerecke (Kisten, Fass).
- **Blickpunkt je Wand:** Bild oder Regal in der Mitte, links und rechts ein passendes Paar oder Gegenstück.
- **Türen rahmen:** gleiche Sockel als Paar neben einer Innentür.
- **Licht gehört zu Möbeln:** Jede Leuchte steht an einem Sitzplatz oder einer Wandgruppe.
- **Nie zwei gleiche Leuchten nebeneinander:** Eine Sitzgruppe bekommt einen Lampentisch. Braucht der Raum mehr Licht,
  kommt eine Stehlampe oder Wandleuchte dazu. Das prüft `godot/tests/test_deko_laufweg.gd`.
- **Teppiche tragen Gruppen,** sie liegen nicht leer im Raum.
- **Luft lassen:** Die Wege von Tür zu Tür bleiben frei.
- **Jedes Stück braucht einen Grund:** Wer benutzt es, wozu, und wozu gehört es? Ohne Antwort bleibt es weg. Ein Fass mit Korb im Verkaufsraum hat keine.
- **Sichtbar:** Nichts Niedriges direkt hinter der Vorderwand.
- **Vorbild:** Vor dem Einrichten ein Foto oder eine Skizze des Raumtyps festlegen und am Ende damit vergleichen.

## 6a3. Was in ein Gebäude gehört

Stücke werden vom Gebäudetyp aus gewählt, nicht vom Katalog aus: Grundlage ist das freigegebene Blatt in
[AUSSTATTUNG.md](AUSSTATTUNG.md). Kandidaten werden vor dem Einbau als Bildbogen gezeigt.

## 6a4. Laufwege

- Vor jeder Tür bleibt das Feld frei.
- Eine ein Feld breite Stelle zwischen Wand, Theke oder Möbeln, durch die man hindurchgeht, wird nicht zugestellt.
  Das gilt besonders für den Weg hinter die Theke.
- Der Zugang zur Arbeitsseite muss im Bild zu sehen sein, nicht nur hinter der Vorderwand liegen.

Die ersten beiden Regeln prüfen der Editor beim Setzen und `godot/tests/test_deko_laufweg.gd` für alle Gebäude.

## 6b. Stil

- **Einheitlicher Stil für alle Räume und Etagen:** 1930er-Jahre. Warmes, dunkles Nussholz, Messing- und Golddetails, dunkelrote Samtstoffe, gedämpfte Farben, klassische Teppiche, antike Möbel, gemütliches Licht.
- **Neue Grafiken passen zu den vorhandenen:** gemalt, mit klaren Konturen. Stil wird am Bild geprüft (6c), nicht durch einen Test.

## 6c. Qualitätsprüfung nach der Einrichtung

Die Prüfung läuft nach jeder Änderung an einem Grundriss oder an der Einrichtung. Sie stützt sich auf die Tests in Abschnitt 7. Was kein Test prüfen kann, steht bei der Sichtprüfung (6d).

1. Alle Objekte liegen im Raum und stehen an einer Wand oder frei.
2. Türen und Fenster sind frei zugänglich.
3. Laufwege sind mindestens 1 Feld breit.
4. Objekte überschneiden sich nicht.
5. Alle Gegenstände sind erreichbar.
6. Ausrichtungen stimmen (Stühle zum Tisch, Kasse zum Verkäufer).
7. Etagen sind verbunden, die Treppe liegt an derselben Stelle wie im Obergeschoss.
8. Die Treppe ist korrekt positioniert.
9. Die Möbel passen zur Funktion des Raumes.
10. Die Einrichtung wirkt harmonisch (nur Sichtprüfung).

Fehler werden vom Menschen behoben. Ein Algorithmus, der selbständig alternative Positionen sucht, ist nicht Teil dieses Entwurfs.

## 6d. Sichtprüfung

Bild- und Gefühlsfragen (organisch, durchdacht, nicht zufällig, Harmonie, Stil) prüft jemand am Bild, nicht der Test. Dazu gehört eine kurze Sichtprüfung der Grundrisse und der 3D-Ansicht vor jeder Freigabe.

## 7. Prüfungen

Die folgenden Regeln prüfen Tests. Die vorhandenen Tests werden auf diese Regeln angepasst:

| Regel | Test (vorhanden oder neu) |
|---|---|
| Ganzzahlige Felder, Wände auf Feldgrenzen | `test_bezuege.gd` (Erweiterung) |
| Dekoration: Anlaufseite frei, Nachbarn frei | `test_deko_abstand.gd` |
| Überlappung und Wand im Grundriss | `test_ueberlappung_2d.gd` |
| Wandecken im Grundriss stoßen ohne Lücke zusammen | `test_wand_ecken_2d.gd` |
| Bild an der Wand liegt an einem Wandfeld | `test_wandbild.gd` |
| Überlappung im 3D-Körper | `test_ueberlappung_3d.gd` |
| Wege zu jeder Beute und Bedienstelle (ein Weg genügt) | `test_laufwege.gd` |
| Architektur A01–A07 und Geometrie G01–G04 | `test_bezuege.gd` / `test_geometrie_2d.gd` (Erweiterung), neu für A01, A02, A06, A07 |
| Alle Beute und Deko vom Eingang aus erreichbar (Laufbreite über Körpergröße) | `test_laufwege.gd` |
| Kasse von der Innentür aus zu sehen (Sichtachse) | `test_laufwege.gd` |
| Bedienstelle mit Freiraum | neu |
| Gehweg mindestens 1 Feld | `test_laufwege.gd` (indirekt über die Körpergröße), eigene Prüfung offen |
| Stellfläche und Höhenstufe je Objekt | neu |
| Sicht: keine Figur hinter hoher Wand | neu (nach Höhenstufen) |
| Stühle und Sessel blicken zu einem Objekt oder in den Raum | `test_stuhl_blick.gd` |
| Alle Regeln aus 7a (Befunde) | `tests/test_regeln.gd` (je Regel ein Beispiel, dazu alle Gebäude) |
| Funktion passt zum Raum, Stil, Harmonie | nicht prüfbar, nur Sichtprüfung (6d) |

## 7a. Sperren oder warnen

Der Editor und die Prüfung arbeiten mit denselben Regel-IDs. Eine Regel ist entweder **hart** oder **Warnung**.

- **Hart (rot):** Der Editor setzt das Feld nicht, und Speichern ist gesperrt, bis der Fehler behoben ist.
- **Warnung (gelb):** Der Editor zeigt den Hinweis. Speichern ist trotzdem möglich.

Jede Sperre oder Warnung nennt dem Nutzer den Grund in Klartext, zum Beispiel: „Tür kann nicht in der Ecke liegen (A01).“ Die Texte stehen in `scripts/texte.gd`, Deutsch und Englisch.

| ID | Regel | Art |
|---|---|---|
| A01 | Tür nicht in der Ecke | hart |
| A02 | Fenster nicht in der Ecke | hart |
| A03 | Außentür und Fenster an der Außenwand | hart |
| A04 | Wände geschlossen | hart |
| A05 | Räume rechteckig oder L-förmig | hart |
| A06 | Jeder Raum erreichbar | hart |
| A07 | Etage mit Zugang nach außen | hart |
| G01 | Wände auf Feldgrenzen | hart |
| G02 | Türen 1 Feld breit | hart |
| G03 | Objekte nicht in Wänden | hart |
| G04 | Treppen auf denselben Feldern | hart |
| R01 | Wand und Tür korrekt | hart |
| R02 | Wege zum Eingang vorhanden | hart |
| R03 | Objekte nicht in Wänden | hart |
| R04 | Beute ohne Tür oder Alarm daneben | hart |
| R05 | Alarm mit alarmfreiem Einstieg | hart |
| R06 | Bedienstelle mit einem freien Feld davor | Warnung |
| R07 | Gehweg mindestens 1 Feld | Warnung |
| R08 | Regale an der Wand | Warnung |
| R09 | Sicht auf Blickpunkt | Warnung |
| B01 | Jedes Schloss hat ein Werkzeug, mit dem es sich öffnen lässt (Original: Holztür mit Hand, Dietrich oder Brecheisen) | hart |
| B02 | Lautstärke der Werkzeuge unter der Lautstärkegrenze des Ortes (Original: je Ort 100 bis 250) | Warnung |
| B03 | Polizeizeit je Ort gesetzt (Original: 90 bis 1000 Sekunden) | Warnung |
| R10 | Bargeld liegt auf Theke, Kasse oder Tresor | hart |
| R11 | Wandstücke der Deko (Standuhr, Spiegel, Regale, Koffer) längs mit dem Rücken an der Wand, Blick in den Raum | Warnung |

Entschieden (ohne Regel-ID):
- Zwei unabhängige Fluchtwege pro Ziel gelten **nicht**.
- Bedienstellen brauchen **ein** freies Feld davor. Dekoration braucht weiterhin zwei freie Nachbarn (CLAUDE.md).
- Türen dürfen **nicht** in einer Gebäudeecke liegen (A01).
- Die Balance-Regeln B01 bis B03 stammen aus den Originaldaten (`docs/REFERENZ_ORIGINALDATEN.md`).

## 8. Offene Punkte

- Testhaus (`testhaus`): Das Wandfeld (5,10) ist jetzt Wand. Der Durchgang war nur in der Rasterkarte als Tür eingetragen. Die Eingangstür (6,10) bleibt bestehen.

- Die Höhenstufen gelten zunächst nur für Verdeckung. Sie bestimmen nicht, wie hoch ein Objekt im Bild erscheint.
- Die Stellflächen aller bestehenden Objekte müssen einmal erfasst werden.
- **Langfristiges Ziel, nicht Teil dieser Regeln:** Ein System, das aus einem Grundriss und einer Nutzung selbständig einrichtet, mit Möbelbibliothek und Bewertung der Harmonie. Dafür fehlen heute eine Möbelbibliothek mit Stilvorgaben und ein Bewertungsmaßstab für Harmonie.
- **Noch offen:** Grafiken für Teppich, Lampe, Sessel und Kiste (siehe Abschnitt 6a und 6b).
