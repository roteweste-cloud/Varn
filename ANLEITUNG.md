# Varn 0.3.0 – Gebiete 1 bis 3

Der Anfang der Geschichte am Stück: **Laternenkai**, **Das Watt** und **Ertrunkener Markt** mit dem ersten Boss, dem Zöllner. Drei Klassen, vier Gefährten, acht Aufträge.

## Auf dem Steam Deck starten
1. In den **Desktopmodus** wechseln und `Varn-SteamDeck.tar.gz` aufs Deck kopieren (USB-Stick oder Netzwerk).
2. Den alten Ordner `Varn` löschen, dann Rechtsklick → **Hier entpacken**. Liegt der neue Ordner an derselben Stelle, bleibt der Eintrag in Steam gültig.
3. Beim ersten Mal in Steam: **Spiele → Steam-fremdes Spiel hinzufügen → Durchsuchen** und `Varn/Varn.x86_64` wählen. Controller-Vorlage **Gamepad**.

## Was neu ist
- **Neues Spiel beginnt am Kai.** Die Klasse wählst du nicht mehr im Titel. Pell im Lizenzamt stellt drei Fragen, schlägt eine Klasse vor, und du entscheidest. Name und Gestalt legst du dort auch fest.
- **Reisen:** Ebbtreppe und Stadttor führen hin und zurück. Was besiegt ist, bleibt besiegt.
- **Entscheidungen wirken nach.** Wer am Kai etwas tut oder lässt, sieht das im Watt und beim Zöllner wieder.
- **Gefährten** haben eine Meinung. Wer die Gruppe gründlich satt hat, sagt es am Lagerfeuer.
- **Attribute** öffnen Antworten und Wege, zum Beispiel über den Priel oder durch den vernagelten Durchgang am Markt.
- **Händler:** Ollo am Kai, bei manchen Entscheidungen auch jemand am Markt.
- Oben rechts stehen die laufenden Aufträge, oben links erscheinen Hinweise für neue Spieler.

## Steuerung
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
- Neue Figuren starten mit 6 freien Punkten. Am Kai ist es ruhig, dort bleibt Zeit, sie zu verteilen.
- Allein lässt die Treppenwache dich nicht hinunter. Wie viele mitkommen, entscheidest du. Kleinere Gruppen treffen auf schwächere Gegner.
- In den Zollhof führen zwei Wege: durch das Tor und am Wasser entlang.
- Gespeichert wird automatisch nach Kämpfen, Gesprächen, Reisen und Rast, dazu auf drei eigenen Plätzen.
- **Spielstände aus 0.2.0** laden weiter und stehen dann im neuen Markt. Dessen Gegner sind wieder da. Für die Geschichte lohnt ein neues Spiel.
- Unter **Menü → System** steht die Grafik auf „Automatisch“. Wird es zu langsam, rechnet das Spiel innen mit 85 % Auflösung. „Scharf“ und „Flüssig“ legen es fest.
- Nach dem Zöllner ruft die Glocke im Süden des Markts immer stärkere Wellen. Dort lassen sich Bäume ausprobieren.
- Hinter dem Archivtor ist vorerst Schluss.

## Leistung messen
`Varn/Leistungslauf.sh` spielt den Kampf gegen den Zöllner mit fünf Figuren von selbst. Ergebnis: `~/.local/share/godot/app_userdata/Varn/leistung.txt`. Deine Spielstände bleiben unberührt.

## Bitte prüfen
- [ ] Zieht dich der Anfang hinein? Ist das Lizenzamt zu lang, zu kurz, richtig?
- [ ] Versteht man Angriff, Kraft, Ausweichen und die Pause ohne Anleitung?
- [ ] Merkst du, dass Entscheidungen Folgen haben?
- [ ] Hinterhalt im Watt, Schlickfresser, Zöllner: zu leicht, zu schwer, zu lang?
- [ ] Findest du dich ohne Karte zurecht?
- [ ] Bildrate auf dem Deck in allen drei Gebieten
- [ ] Speichern, Beenden, Fortsetzen, Standby
