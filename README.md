# Varn – Die Lange Ebbe

Ein Gruppen-Rollenspiel mit Echtzeitkampf und taktischer Pause, für Windows und das Steam Deck. Das Meer hat sich zurückgezogen und eine versunkene Stadt freigegeben. In einer einzigen Nacht steigst du hinab, bevor das Wasser wiederkommt. Was du dort anfängst, führt dich danach über das Meer, zu Orten, die alle ihre eigene Glocke haben.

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
- Eine ganze Kampagne: Prolog und acht Kapitel, die drei mittleren Orte in der Reihenfolge deiner Wahl
- Reisen über gemalte Karten, mit eigenen Begebenheiten statt zufälliger Überfälle
- Gefährten mit eigenem Willen, eigenen Aufträgen und eigener Meinung, dazu Romanzen mit eigenen Vorlieben
- Versprechen und Entscheidungen, die später wiederkommen, und ein Nachspiel, das davon erzählt
- Ein Schiff als Lager und seltene Teile, die man an Bord zu besonderen Stücken zusammensetzt
- Sieben Klassen mit radialem Fähigkeitenbaum. Der Build ist mit Kapitel 6 fertig, den Rest spielst du damit
- Ein ausführlicher Charakterbau mit Werten, Vergangenheit, Gestalt und Porträt
- Wenige, von Hand gesetzte Funde, sichtbar an der Figur
- Einstellbare Taktiken für die Gruppe
- Gegner mit Eigenschaften, die eine Antwort verlangen
- Journal, das festhält, was du erlebt und entschieden hast
- Minimap und Gebietskarte, die sich beim Erkunden aufdeckt
- Controller, Maus und Tastatur, alle Tasten frei belegbar
- Sprache: Deutsch

| | |
|---|---|
| ![Taktische Pause beim Zöllner](docs/kampf.jpg) | ![Fähigkeitenbaum](docs/baum.jpg) |
| ![Ein Versprechen](docs/versprechen.jpg) | ![Ausrüstung](docs/ausruestung.jpg) |
| ![Gespräch](docs/gespraech.jpg) | ![Laden](docs/laden.jpg) |

## Selbst bauen
Varn ist mit Godot 4.8 in GDScript geschrieben. Projekt in Godot öffnen und starten genügt zum Spielen. `tools/export.sh` baut alle Pakete, `tools/tests.sh` prüft die Regeln. Die Pfade zu Godot in `tools/godot.sh` und zu den Exportvorlagen in `export_presets.cfg` müssen an den eigenen Rechner angepasst werden.

## Lizenzen
Modelle und Texturen stammen von Quaternius und Poly Haven (CC0). Näheres in [LIZENZEN.md](LIZENZEN.md).
