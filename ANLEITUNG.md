# Varn 0.2.0 – Systeme

Der Ertrunkene Markt mit allen Spielsystemen: drei Klassen, großer Fähigkeitenbaum, bis zu fünf Figuren, Ausrüstung, Gespräche, Aufträge, Speichern.

## Auf dem Steam Deck starten
1. In den **Desktopmodus** wechseln und `Varn-SteamDeck.tar.gz` aufs Deck kopieren (USB-Stick oder Netzwerk).
2. Den alten Ordner `Varn` löschen, dann Rechtsklick → **Hier entpacken**. Liegt der neue Ordner an derselben Stelle, bleibt der Eintrag in Steam gültig.
3. Beim ersten Mal in Steam: **Spiele → Steam-fremdes Spiel hinzufügen → Durchsuchen** und `Varn/Varn.x86_64` wählen. Controller-Vorlage **Gamepad**.

## Steuerung
**Neu gegenüber 0.1.0:** L2 ist jetzt eine Fähigkeit, das Ziel legt R3 fest. Das Steuerkreuz wechselt hoch und runter durch die Gruppe.

| Steam Deck | Tastatur/Maus | Wirkung |
|---|---|---|
| Linker Stick | WASD | Bewegen |
| Rechter Stick | Maus | Zielen |
| X / Y | Linke / rechte Maustaste | Grundangriff / Kernfähigkeit |
| R1 / R2 / L2 | 1 / 2 / 3 | Fähigkeiten |
| L3 + R3 zusammen | 4 | Ultimative Fähigkeit |
| A | F | Sprechen, öffnen, rasten |
| B | Umschalt | Ausweichrolle |
| L1 | Leertaste | Taktische Pause |
| R3 | Tab | Ziel festlegen |
| Steuerkreuz hoch / runter | F1 bis F6 | Figur wechseln |
| Steuerkreuz rechts / links | Q / G | Heiltrank / Formation |
| Ansicht-Taste | C | Gruppenmenü |
| Menü-Taste | Esc | Menü mit Speichern |

**In der Pause:** Zeiger mit dem Stick bewegen. Eine Fähigkeitstaste merkt einen Befehl vor, A schickt die Figur hin, B löscht den letzten. Bis zu drei Befehle je Figur.

**Im Gruppenmenü:** L1/R1 wechselt den Reiter, L2/R2 die Figur.

## Der Fähigkeitenbaum
- Jede Klasse hat einen eigenen Baum mit 337 Knoten und sechs Pfaden. Gefährten haben eigene, kleinere Bäume mit drei Pfaden.
- Linker Stick bewegt den Zeiger, rechter Stick hoch/runter zoomt. A lernt den ganzen angezeigten Weg auf einmal.
- Fähigkeiten liegen im Pfad. Die stärkste liegt ganz außen und kostet insgesamt 20 Punkte.
- Zwischen zwei Nachbarpfaden liegt eine Synergie. Sie braucht 6 Punkte in beiden Pfaden.
- Auf Stufe 6 hast du 31 Punkte. Das reicht für eine Endfähigkeit mit etwas Beiwerk oder für mehrere Pfade mit Synergien, nicht für alles.
- Umlernen kostet am Lager nichts, unterwegs 5 Gold je Knoten.

## Gut zu wissen
- Neue Figuren starten mit 6 freien Punkten. Am Anfang bleibt Zeit, sie zu verteilen.
- Der Mönch am Lager und der Fremde am Nordrand können sich dir anschließen.
- Gespeichert wird automatisch nach Kämpfen, Gesprächen und Rast, dazu auf drei eigenen Plätzen.
- Unter **Menü → System** steht die Grafik auf „Automatisch“. Wird es zu langsam, rechnet das Spiel innen mit 85 % Auflösung. „Scharf“ und „Flüssig“ legen es fest.
- Ist der Markt befreit, ruft die Glocke im Süden immer stärkere Wellen. Dort lassen sich Bäume ausprobieren.

## Leistung messen
`Varn/Leistungslauf.sh` spielt den Markt mit fünf Figuren von selbst durch. Ergebnis: `~/.local/share/godot/app_userdata/Varn/leistung.txt`. Deine Spielstände bleiben unberührt.

## Bitte prüfen
- [ ] Macht der Baum Lust aufs Planen? Ist er mit dem Stick gut bedienbar und lesbar?
- [ ] Spielen sich zwei verschiedene Pfade wirklich verschieden?
- [ ] Verhalten sich die Gefährten sinnvoll? Bleibt es mit fünf Figuren übersichtlich?
- [ ] Sind Gespräche und Texte so, wie du es dir vorstellst?
- [ ] Zu leicht oder zu schwer? Bildrate mit fünf Figuren?
- [ ] Speichern, Beenden, Fortsetzen, Standby
