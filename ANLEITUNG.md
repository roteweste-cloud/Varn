# Varn – Qualitätsprobe 0.1.0

Eine Ecke des Ertrunkenen Markts: drei Figuren, drei Gegnertypen, ein Boss, taktische Pause.

## Auf dem Steam Deck starten
1. In den **Desktopmodus** wechseln und `Varn-SteamDeck.tar.gz` aufs Deck kopieren (USB-Stick oder Netzwerk).
2. Rechtsklick → **Hier entpacken**. Es entsteht der Ordner `Varn`.
3. In Steam: **Spiele → Steam-fremdes Spiel hinzufügen → Durchsuchen** und `Varn/Varn.x86_64` wählen.
4. Zurück in den Spielmodus. Als Controller-Vorlage **Gamepad** wählen.

## Steuerung
| Steam Deck | Tastatur/Maus | Wirkung |
|---|---|---|
| Linker Stick | WASD | Bewegen |
| Rechter Stick | Maus | Zielen |
| X / Y | Linke / rechte Maustaste | Grundangriff / Kernfähigkeit |
| R1 / R2 | 1 / 2 | Fähigkeiten |
| B | Umschalt | Ausweichrolle |
| L1 | Leertaste | Taktische Pause |
| L2 | Tab | Ziel festlegen |
| Steuerkreuz oben/rechts/unten | F1 / F2 / F3 | Figur wechseln |
| Steuerkreuz links | G | Formation |
| Menü / Ansicht | Esc / F10 | Menü / Leistungsanzeige |

**In der Pause:** Zeiger mit dem Stick bewegen, X, Y, R1 oder R2 merkt einen Befehl vor, A schickt die Figur hin, B löscht den letzten. Bis zu drei Befehle je Figur.

**Tipp:** Sefkas Fangnetz hält Gegner fest. Trifft Joris sie dann mit dem Glockenschlag, zerreißt das Netz für 50 % mehr Schaden.

## Leistung messen
`Varn/Leistungslauf.sh` spielt die Probe von selbst durch. Ergebnis: `~/.local/share/godot/app_userdata/Varn/leistung.txt`.

## Bitte prüfen
- [ ] Fühlt sich der Angriff sofort und wuchtig an? Unterbricht die Rolle zuverlässig?
- [ ] Wirkt der Look stimmig? Sind Figuren und Text gut lesbar?
- [ ] Ist die Pause mit dem Stick bequem bedienbar?
- [ ] Zu leicht oder zu schwer?
- [ ] Bildrate (Ansicht-Taste), Standby und Wiederaufwachen
