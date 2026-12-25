# Varn 4.0.0 – Die Lange Ebbe

Die ganze Kampagne: der Prolog in der ertrunkenen Stadt und danach acht Kapitel bis zum Schluss. Was du im Prolog entscheidest, zählt später mit. Wer schon einen Stand vom Ende des Prologs hat (ab 3.0.0), lädt ihn und spielt weiter.

## Auf Windows starten
1. Das passende Paket wählen: `Varn-Windows-ARM64.zip` für Rechner mit Snapdragon-Prozessor, `Varn-Windows-x64.zip` für Rechner mit Intel oder AMD. Welcher es ist, steht unter **Einstellungen → System → Info → Systemtyp**.
2. Rechtsklick auf die ZIP-Datei → **Alle extrahieren**. Nicht direkt aus der ZIP-Datei starten: `Varn.exe` und `Varn.pck` müssen nebeneinander liegen.
3. `Varn.exe` doppelklicken. Das Spiel ist nicht signiert, deshalb kann Windows beim ersten Mal warnen: **Weitere Informationen → Trotzdem ausführen**.

Das Spiel startet im Vollbild. **F11** oder **Alt + Eingabe** schaltet auf ein Fenster um, ebenso **Einstellungen → Vollbild**. Maus und Tastatur oder ein Controller funktionieren beide, die Anzeige wechselt von selbst mit. Spielstände liegen unter `%APPDATA%\Godot\app_userdata\Varn`.

## Auf dem Steam Deck starten
1. In den **Desktopmodus** wechseln und `Varn-SteamDeck.tar.gz` aufs Deck kopieren (USB-Stick oder Netzwerk).
2. Den alten Ordner `Varn` löschen, dann Rechtsklick → **Hier entpacken**. Liegt der neue Ordner an derselben Stelle, bleibt der Eintrag in Steam gültig. Spielstände liegen woanders und bleiben erhalten.
3. Beim ersten Mal in Steam: **Spiele → Steam-fremdes Spiel hinzufügen → Durchsuchen** und `Varn/Varn.x86_64` wählen. Controller-Vorlage **Gamepad mit Maus-Trackpad**, dann zeigt das rechte Trackpad wie eine Maus.

## Aktualisieren
Ab Version 1.1.0 aktualisiert sich Varn selbst. Beim Start fragt das Spiel bei GitHub nach der neuesten Version. Gibt es eine, steht im Titelbild **„Update auf … verfügbar“**. Dort **Jetzt aktualisieren** wählen: Varn lädt das Paket, prüft es, startet neu und zeigt, was sich geändert hat. Spielstände bleiben erhalten. **Ausnahme:** Stände aus Version 2 lassen sich in Version 3 nicht fortsetzen, weil Gruppe, Punkte und Geschichte nicht mehr passen. Sie werden angezeigt und als `vor_version_3_….json` gesichert, bevor etwas sie überschreibt.

- **Von 1.0.0** geht es einmal von Hand: neues Paket herunterladen und den alten Ordner ersetzen.
- Die Suche beim Start lässt sich unter **Neuigkeiten → Beim Start suchen** abschalten. Übertragen wird nur die Anfrage an GitHub, keine Spieldaten.
- Den Versionsverlauf findest du im Titelbild unter **Neuigkeiten** und im Spiel unter **Menü → System**.

## Steuerung
| Steam Deck | Tastatur/Maus | Wirkung |
|---|---|---|
| Linker Stick | WASD | Bewegen |
| Rechter Stick | Maus | Zielen |
| L3 | Mausrad oder Z | Kamera näher und weiter |
| – | Mausrad über der Minimap | Minimap zoomen |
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
| Gruppenmenü, Reiter „Karte“ | M | Karte des Gebiets |
| Gruppenmenü, Reiter „Aufträge“ | C, dann Reiter | Aufträge und Journal |
| Menü-Taste | Esc | Menü mit Speichern |

Alle Tasten außer den Sticks lassen sich ändern: **Menü → System → Tasten belegen**. Ist die neue Taste schon vergeben, tauschen beide.

**In der Pause:** Zeiger mit dem Stick bewegen. Eine Fähigkeitstaste merkt einen Befehl vor, A schickt die Figur hin, B löscht den letzten. Bis zu drei Befehle je Figur.

**Im Gruppenmenü:** L1/R1 wechselt den Reiter, L2/R2 die Figur.

## Deine Figur bauen
Nach „Wie tief?“ baust du deine Figur, bevor das Spiel beginnt. Links stehen die sechs Schritte, L1/R1 wechselt. Zurück geht jederzeit, ohne dass etwas verloren geht. Wer nicht basteln will, nimmt nach der Klasse **Fertige Figur**.
- **Klasse:** sieben zur Wahl, jede mit Stärken, Schwächen, einer Eigenheit und einer Kehrseite. **Talentbaum ansehen** zeigt den ganzen Baum ohne Nebel.
- **Werte:** 12 Punkte, höchstens 5 je Wert. Kein Wert gehört einer einzelnen Klasse, jeder hilft jeder.
- **Vergangenheit:** ein Punkt dazu und eigene Antworten in Gesprächen, erkennbar an der eckigen Klammer.
- **Gestalt und Name:** Haar, Kleidung und Porträt sind frei wählbar, unabhängig von der Klasse.

| Wert | Jeder Punkt über 1 | Bei 1 | Ab 5 | Ab 8 |
|---|---|---|---|---|
| Kraft | mehr Schaden mit allem, auch mit Zaubern | schwere Treffer unterbrechen dich | schwere Treffer werfen Gegner um | nichts unterbricht dich |
| Gewandtheit | öfter kritisch, schnellere Angriffe | Ausweichrollen laden langsamer | erster Treffer nach der Rolle ist kritisch | eine Rolle mehr |
| Geist | Heilung, Schilde, Fläche, Dauer | Stärkungen halten kürzer | jede fünfte Fähigkeit wirkt noch einmal halb | ein Drittel der ultimativen Ladung bleibt |
| Zähigkeit | mehr Leben und Haltung | Gift, Brand, Blutung und Kälte halten doppelt so lange | unter 30 % Leben weniger Schaden | überlebt einmal je Kampf |
| Gespür | kürzere Abklingzeiten, mehr Atem | Treffer in den Rücken schmerzen mehr | mehr Schaden gegen Gegner mit einem Zustand | alle 12 s geht ein Treffer daneben |

**Spielstände aus 3.0.0** laufen weiter. Du verteilst die Werte einmal neu, und Sefka bekommt ihre Talentpunkte zurück, weil sie jetzt einen eigenen Baum hat.

## Der Fähigkeitenbaum
- Jede Klasse hat einen eigenen Baum mit 685 Knoten und sechs Pfaden. Sefkas Baum mischt fünf Pfade aus anderen Klassen mit einem, den es nur bei ihr gibt.
- Linker Stick bewegt den Zeiger, rechter Stick hoch/runter zoomt. A lernt den ganzen angezeigten Weg auf einmal.
- Form und Farbe kleiner Knoten zeigen, was sie bringen: Raute Angriff, Schild Schutz, Perlenring Attribut, Kreis Atem und Abklingzeit, Tropfen Zustände. R3 oder Tab hebt eine Gruppe hervor, mit der Maus geht es per Klick in die Legende.
- **Im Prolog** beginnst du mit zwei Fähigkeiten und ohne freie Punkte. Jede Stufe bringt drei. Zweimal öffnet dir die Geschichte einen neuen Platz und gibt drei Punkte dazu. Am Ende sind es 15 Punkte und vier Fähigkeiten.
- Es lassen sich nur so viele Fähigkeiten lernen, wie Plätze offen sind. Passive Knoten gehen immer.
- Was im Nebel liegt, öffnet sich in den Kapiteln danach. Du kannst es dir trotzdem ansehen. Mit Kapitel 6 hast du alle 170 Punkte, danach kommen keine neuen mehr dazu.
- Umlernen kostet am Lager nichts, unterwegs 5 Gold je Knoten.

## Reisen, Schiff und Gefährten
- **Reisen:** Am Rand eines Gebiets (goldener Ring) öffnet sich die Karte. Ziel wählen, fertig. Zufällige Überfälle gibt es nicht. Hält dich unterwegs etwas auf, gehört es zu einer Geschichte.
- **Freie Mitte:** Nach Kapitel 2 stehen drei Orte offen. Die Reihenfolge ist egal, die Gegner richten sich danach, der wievielte Ort es ist.
- **Schiff:** Dein Lager auf dem Wasser. Hier wechselst du die Gruppe, sprichst mit allen und setzt Werkstücke zusammen.
- **Gefährten:** Vier gehen mit. Wer an Bord bleibt, steigt trotzdem mit auf. Jeder hat eine Meinung zu dem, was du tust. Wer zu oft übergangen wird, warnt dich einmal am Lagerfeuer und geht danach für immer. Seine besonderen Stücke bleiben bei dir.
- **Allein oder zu zweit** sind die Gegner etwas schwächer, trotzdem wird es ohne Gefährten schwerer.

## Versprechen
- Wer dich um etwas bittet, gibt dir ein Pfand mit. Im Reiter „Aufträge“ siehst du es zusammen mit der Bitte in den Worten der Person.
- Ein Versprechen lässt sich halten, brechen oder anders einlösen. Eine Meldung sagt, was davon es geworden ist.
- Du musst nichts versprechen. Wer Nein sagt, wird nicht bestraft, aber man merkt es sich.

## Gegner lesen
- Zeichen am Gegner und am Bossbalken zeigen seine Eigenschaften. In der taktischen Pause erklärt ein Blatt den anvisierten Gegner und nennt Fähigkeiten deiner Gruppe, die jetzt helfen.
- **Gepanzert:** Treffer richten 45 % weniger an. Wucht, Fluch, Brand, Gift und Blutung gehen hindurch. Ist die Haltung gebrochen, schützt der Panzer nicht.
- **Schwarm:** viele mit wenig Leben. Flächenschaden trifft sie härter.
- **Stützer:** stärken alle ringsum. Zuerst ausschalten oder ihre Haltung brechen.
- **Anfällig / widersteht:** 35 % mehr oder weniger Schaden durch diese Schadensart.
- **Schwierigkeit:** „Erzählung“ geht auch ohne viel Planung. „Abenteuer“ verlangt verteilte Punkte und angelegte Ausrüstung. „Tiefsee“ ist für abgestimmte Gruppen.

## Ausrüstung
- Jede Figur hat zwölf Plätze. Links steht sie so, wie sie im Spiel aussieht: rechter Stick oder Ziehen mit der Maus dreht sie.
- **Platz anwählen** zeigt im Beutel nur, was dort hinpasst. So bestimmst du auch, welcher Ring wohin kommt oder ob eine zweite Waffe in die Nebenhand soll. **Gegenstand anwählen** legt ihn direkt an.
- Rechts stehen das neue und das getragene Stück nebeneinander, darunter jeder Wert vorher und nachher. Kleine graue Zahlen sind die Spanne, in der ein Wert ausfallen kann, die römische Ziffer ist seine Stufe.
- Rote Werte sind **Bürden**. Dafür ist der Vorteil daneben größer als üblich.
- **Kampfstile** ergeben sich aus beiden Händen: Zweihandwaffen treffen härter und brechen Haltung, ein Schild blockt, zwei Waffen sind schneller, ein Fokus stärkt Zauber.

## Gut zu wissen
- Normale Gegner lassen nur Gold und selten einen Trank fallen. Ausrüstung findest du an wenigen festen Stellen, bei Bossen und für Versprechen.
- In Gesprächen verschwindet das Fenster manchmal für einen Moment. Das ist Absicht. Wer die Szene kennt, drückt weiter.
- Sefka kann dich im Archiv verlassen. Das Spiel geht dann trotzdem weiter, die Gegner werden schwächer.
- In den Zollhof führen zwei Wege: durch das Tor und am Wasser entlang.
- Gespeichert wird automatisch nach Kämpfen, Gesprächen, Reisen und Rast, dazu auf drei eigenen Plätzen.
- Im Turm rückt das Meer nach. Vor dem Aufstieg liegt das letzte Feuer zum Rasten.
- Unter **Menü → System** steht die Grafik auf „Automatisch“. Wird es zu langsam, rechnet das Spiel innen mit 85 % Auflösung, reicht das nicht, ohne weiche Schatten. „Scharf“ und „Flüssig“ legen es fest.
- Nach dem Zöllner ruft die Glocke im Süden des Markts immer stärkere Wellen. Dort lassen sich Fähigkeiten ausprobieren.

## Leistung messen (Steam Deck)
`Varn/Leistungslauf.sh` spielt den Kampf gegen den Zöllner mit fünf Figuren von selbst. Ergebnis: `~/.local/share/godot/app_userdata/Varn/leistung.txt`. Deine Spielstände bleiben unberührt.

## Bitte prüfen
**Kampagne**
- [ ] Bildrate auf dem Deck in den neuen Gebieten, vor allem mit fünf Figuren
- [ ] Erstes Kapitel: Sind die Kämpfe fair, solange du noch kaum Gefährten hast?
- [ ] Längen: Wo ist es zu leer, wo zieht es sich?
- [ ] Gefährten: Wen willst du dabeihaben, wer bleibt blass?
- [ ] Karten: Findest du immer, wohin es weitergeht?

**Prolog**
- [ ] Bildrate auf dem Deck, vor allem im Archiv, beim Kampf im Turm und mit weit herausgezogener Kamera
- [ ] Schwierigkeit: Lohnt sich das Nachdenken, ohne zu bremsen?
- [ ] Ton: Klingen die Gespräche nach dieser Welt? Wo ist es zu viel, wo zu knapp?
- [ ] Sefka: Willst du wissen, wie es mit ihr weitergeht?
- [ ] Versprechen: War klar, was du wem zugesagt hast?
- [ ] Tempo: Kommen neue Fähigkeiten zur richtigen Zeit?
- [ ] Bossmusik: bedrohlich genug?
- [ ] Musik: Lautstärke, Übergang in den Kampf, geht sie dir irgendwann auf die Nerven?
- [ ] Das Rad im Archiv: Wird klar, was man tun muss?
- [ ] Stimmgeberin: Erkennst du die stillen Stellen beim siebten Schlag rechtzeitig?
- [ ] Flucht: knapp genug, ohne zu ärgern?
- [ ] Trifft dich die Entscheidung an der Glocke?
- [ ] Speichern, Beenden, Fortsetzen, Standby
- [ ] Schrift lesbar in der Hand?
