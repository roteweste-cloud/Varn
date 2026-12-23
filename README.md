# Varn – Die Lange Ebbe

Ein Gruppen-Rollenspiel mit Echtzeitkampf und taktischer Pause, für Windows und das Steam Deck. Das Meer hat sich zurückgezogen und eine versunkene Stadt freigegeben. In einer einzigen Nacht steigst du mit deiner Bergungsgruppe hinab, bevor das Wasser wiederkommt.

![Titelbild von Varn](docs/titel.jpg)

## Herunterladen
Die fertigen Pakete liegen unter **[Releases](../../releases/latest)**:

| Gerät | Paket |
|---|---|
| Windows mit Snapdragon (ARM64) | `Varn-Windows-ARM64.zip` |
| Windows mit Intel oder AMD | `Varn-Windows-x64.zip` |
| Steam Deck | `Varn-SteamDeck.tar.gz` |

Entpacken, `Varn.exe` starten, fertig. Ab Version 1.1.0 aktualisiert sich das Spiel auf Knopfdruck selbst, was neu ist, steht im [Changelog](CHANGELOG.md). Einzelheiten, Steuerung und Tipps stehen in der [Anleitung](ANLEITUNG.md).

## Was drin ist
- Der ganze Prolog mit fünf Gebieten, drei Bosskämpfen und drei Ausgängen
- Drei Klassen und vier Gefährtenklassen, jede mit einem radialen Fähigkeitenbaum aus 685 Knoten
- Dazu ein eigener kleiner Baum je Fähigkeit, mit Umwandlungen, die sie neu denken
- Zwölf Ausrüstungsplätze, Kampfstile, Gegenstände in fünf Stufen mit Zusatzwerten und Bürden, sichtbar an der Figur
- Gefährten mit eigener Meinung und einstellbaren Taktiken
- Gegner mit Eigenschaften, die eine Antwort verlangen
- Journal, das festhält, was du erlebt und entschieden hast
- Minimap und Gebietskarte, die sich beim Erkunden aufdeckt
- Controller, Maus und Tastatur, alle Tasten frei belegbar
- Sprache: Deutsch

| | |
|---|---|
| ![Taktische Pause beim Zöllner](docs/kampf.jpg) | ![Fähigkeitenbaum](docs/baum.jpg) |
| ![Ausbau einer Fähigkeit](docs/ausbau.jpg) | ![Ausrüstung](docs/ausruestung.jpg) |
| ![Gespräch](docs/gespraech.jpg) | ![Laden](docs/laden.jpg) |

## Selbst bauen
Varn ist mit Godot 4.8 in GDScript geschrieben. Projekt in Godot öffnen und starten genügt zum Spielen. `tools/export.sh` baut alle Pakete, `tools/tests.sh` prüft die Regeln. Die Pfade zu Godot in `tools/godot.sh` und zu den Exportvorlagen in `export_presets.cfg` müssen an den eigenen Rechner angepasst werden.

## Lizenzen
Modelle und Texturen stammen von Quaternius und Poly Haven (CC0). Näheres in [LIZENZEN.md](LIZENZEN.md).
