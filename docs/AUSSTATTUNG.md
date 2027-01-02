# Ausstattungsblätter je Gebäudetyp

Status: **Entwurf, noch nicht freigegeben.** Erst nach der Freigabe werden Stücke gesucht oder gebaut.

## So wird ausgewählt

1. Ausgangspunkt ist das Gebäude, nicht der Katalog: Was braucht man dort, um zu arbeiten, zu verkaufen, zu warten?
2. Jedes Stück hat **Gebäudetyp, Bereich und Zweck**. Ohne Zweck kommt es nicht ins Gebäude.
3. Vor dem Suchen liegt je Typ ein Vorbild (Foto oder Skizze) vor.
4. Suchtreffer sind noch keine Kandidaten. Jeder wird vorher angesehen und mit der Wirklichkeit abgeglichen: Ist es genau
   dieser Gegenstand? Stünde er so in einem echten Geschäft? Stimmen Größe, Bauart und Zustand? Wenn nichts passt,
   steht auf dem Bogen „nichts gefunden“.
   Gezeigt werden höchstens drei je Stück; eingebaut wird nur, was nicht gestrichen ist.
5. Die Anzahl folgt dem Zweck. 20 je Gruppe ist ein Richtwert, kein Ziel.

**Epoche:** nicht festgelegt. Moderne Stücke sind erlaubt. Innerhalb eines Gebäudes soll der Stil aber zusammenpassen:
Ein Traditionsjuwelier darf alt eingerichtet sein, ein Büro modern.

**Nie:** Spielzeug, Straßenmöbel in Innenräumen, Stücke ohne Bezug zum Gebäude (zum Beispiel eine japanische
Steinlaterne beim Juwelier).

**Spalte „Stand“:** `da` = im Spiel vorhanden · `Bibliothek` = in der noch nicht geprüften Bibliothek, Eignung wird im
Bildbogen gezeigt · `fehlt` = muss gesucht oder gebaut werden.

## Kiosk

Kleiner Laden mit einem Raum: Kundschaft kommt herein, kauft an der Theke, geht wieder. Wenig Platz, viel Ware an den Wänden.

| Bereich | Stück | Zweck | Zahl | Stand |
|---|---|---|---|---|
| Theke | Verkaufstheke | bedienen | 1 | da |
| Theke | Registrierkasse | kassieren | 1 | da |
| Theke | Kartenlesegerät, Lottoterminal | bezahlen, Lotto | je 1 | da, als Lottopult hinter der Theke (`kiosk_lottostand`) |
| Theke | Bonbongläser | Süßwaren einzeln verkaufen | 2–3 | da (`kiosk_bonbons`) |
| Theke | Zeitungsstapel | Tagesblätter griffbereit | 1 | da (`kiosk_zeitungsstapel`) |
| Hinter der Theke | Tabak- und Zigarettenregal | Ware außer Reichweite | 1 | da (`kiosk_tabakregal`) |
| Hinter der Theke | Hocker | Sitzplatz der Bedienung | 1 | Bibliothek (`hocker_holz`) |
| Hinter der Theke | Tresor | Tageseinnahmen | 1 | da |
| Verkaufsraum | Zeitungs- und Zeitschriftenständer | Auslage | 1 | da |
| Verkaufsraum | Warenregal | Auslage | 1–2 | da |
| Verkaufsraum | Getränkekisten | Nachschub, Pfand | 1–2 | Bibliothek (`kiosk_getraenkekisten`) |
| Verkaufsraum | Getränkekühlschrank | kalte Getränke | 1 | da, als Kühltheke (`kiosk_kuehltheke`) |
| Wand | Reklameschilder aus Blech | Werbung | 2–3 | da (`kiosk_schild_zeitung`, `kiosk_schild_getraenke`) |
| Wand | Wanduhr | Öffnungszeiten, Wartende | 1 | da (`uhr_buero`) |
| Ecke | Stehtisch | Kaffee oder Bier im Stehen | 0–1 | fehlt |
| Lager | Kartons, Kisten, Sackkarre | Anlieferung | 2–4 | Bibliothek (`karton`, `kiste_brand`, `sackkarre`) |

Im heutigen Kiosk stehen ein runder Tisch mit drei Stühlen. Ob der Kiosk eine Sitzecke behalten soll, ist offen.

Für Büro und Juwelier liegen geprüfte Treffer in `docs/auswahl/` (Bildbögen und `treffer.tsv` mit Fundstelle, Urheber und Lizenz). Noch nichts davon ist gebaut.

## Juwelier

Ruhig, hochwertig, übersichtlich: wenige Stücke mit Abstand, Licht auf der Ware. Die Wertsachen selbst sind Beute und
stehen nicht auf diesem Blatt.

| Bereich | Stück | Zweck | Zahl | Stand |
|---|---|---|---|---|
| Verkaufsraum | Wandvitrinen | Schmuck zeigen | 3–4 | fehlt (Vitrine A als Vorbild) |
| Verkaufsraum | Tischvitrinen | Ringe, Uhren zeigen | 2–3 | da |
| Verkaufsraum | Schmuckbüsten und Ringständer | Auslage in Vitrine und Fenster | 3–5 | fehlt |
| Beratung | Beratungstisch | Stücke vorlegen | 1 | da (`tisch`) |
| Beratung | Samttablett mit Handspiegel | Anprobe | 1 | fehlt |
| Beratung | Kundensessel | sitzen während der Beratung | 2 | Bibliothek (`sessel_gruen`, `sessel_barock`) |
| Beratung | Standspiegel | Anprobe | 1 | da (`spiegel`) |
| Kasse | Verkaufstheke und Kasse | bezahlen, verpacken | 1 | da |
| Wand | Teure Wanduhren | Ware und Zierde | 1–3 | Bibliothek (Wanduhren, Auswahl) |
| Boden | Teppich, einfarbig mit Bordüre | Ruhe, Wertigkeit | 1–2 | Bibliothek (`teppich_rahmen_*`) |
| Werkstatt | Goldschmiedebrett (Werktisch) | reparieren, fassen | 1 | fehlt |
| Werkstatt | Arbeitslampe, Lupe, Feinwaage | sehen, wiegen | je 1 | teils Bibliothek (`lampe_industrie`), sonst fehlt |
| Werkstatt | Schubladenschrank | Werkzeug und Teile | 1 | Bibliothek (`karteischrank`) |
| Hinterzimmer | Tresor, Wertschrank | Lagerung über Nacht | 1–2 | da |

## Büro

Arbeitsplätze in Reihen mit Wegen dazwischen, ein Chefzimmer, ein Archiv. Sachlich, wenig Zierde.

| Bereich | Stück | Zweck | Zahl | Stand |
|---|---|---|---|---|
| Empfang | Empfangstresen | anmelden | 1 | da (`theke`) |
| Empfang | Wartestühle und kleiner Tisch | warten | 2–3 und 1 | da |
| Empfang | Garderobenständer, Schirmständer | Mantel und Schirm ablegen | je 1 | fehlt |
| Arbeitsraum | Schreibtische | arbeiten | 3–6 | da, Bibliothek (`tisch_buero`) |
| Arbeitsraum | Bürostühle | sitzen | je Schreibtisch 1 | fehlt |
| Arbeitsraum | Computer mit Bildschirm und Tastatur | arbeiten | je Schreibtisch | fehlt |
| Arbeitsraum | Drucker, Kopierer | drucken | 1 | fehlt |
| Arbeitsraum | Telefon | telefonieren | 2–4 | fehlt |
| Arbeitsraum | Schreibtischlampe | Arbeitslicht | je Schreibtisch 1 | Bibliothek (`lampe_banker`, `lampe_schreibtisch`) |
| Arbeitsraum | Papierkorb, Ablagekörbe | Akten | je Schreibtisch | fehlt |
| Wand | Bürouhr | Arbeitszeit | 1 | Bibliothek (`uhr_buero`) |
| Wand | Wandkalender, Landkarte | planen | je 1 | fehlt |
| Chefzimmer | Großer Schreibtisch, Ledersessel | leiten, Gespräche | je 1 | da, Bibliothek (`ledersessel`) |
| Chefzimmer | Bücherschrank | Nachschlagen, Eindruck | 1 | da |
| Chefzimmer | Tresor hinter oder neben dem Schreibtisch | Vertrauliches | 1 | da |
| Archiv | Aktenschränke, Karteischränke | ablegen | 3–6 | Bibliothek (`karteischrank`), Rest fehlt |
| Archiv | Regale mit Ordnern, Trittleiter | ablegen, erreichen | 2–4 und 1 | Ordner fehlen, `leiter` Bibliothek |
| Teeküche | Kleiner Tisch, Kaffeemaschine, Tassen | Pause | 1 | teils da |

## Villa und Sonderfälle

Private Einrichtung wird erst ausgesucht, wenn die Villa gebaut wird, dann gezielt aus den Katalogen.
