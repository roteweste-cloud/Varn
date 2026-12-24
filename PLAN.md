# Bauplan der Kampagne (ohne Spoiler)

Stand: Zweig `v4-kampagne`. Handlung, Figuren und Folgen stehen in `geheim/` (nur lokal, `BESCHLUESSE.md` geht vor `WELTBUCH.md`).

| Teil | Kennung | Gebiete | Stufe am Ende | Punkte |
|---|---|---|---|---|
| Prolog | – | 8 | 4 | 15 |
| Kapitel 1 | `k1_` | 9 | 9 | 50 |
| Kapitel 2 | `k2_` | 9 | 12 | 75 |
| Kapitel 3 bis 5, Reihenfolge frei | `tr_`, `si_`, `um_` | 7 + 7 + 7 | 22 | 145 |
| Zwischenspiel nach dem zweiten freien Ort | `zs_` | 4 | – | – |
| Kapitel 6 | `sa_` | 6 | 25 | 170, Bauweise fertig |
| Kapitel 7 | `an_` | 8 | 28 | 170 |
| Kapitel 8 | `f_` | 6 | 30 | 170 |

## Wo was liegt
- `kampagne/<teil>.gd`: Gebiete, Gegner, Funde, Aufträge, Werkstücke. `kampagne/texte/<teil>.dlg`: Gespräche. `kampagne/kampagne.gd` fügt alles zusammen.
- `kampagne/welt.gd`: Schiff, Seekarte, Ereignisse unterwegs, Lagergespräche. `kampagne/liebe.gd`, `kampagne/nachspiel.gd`: Zuneigung und Nachspiel.
- `data/kapitel.gd`: Stufen, Punkte, Gegnerstärke. `MASS` ist je Kapitelteil gemessen.

## Ein neuer Ort in sieben Schritten
1. Drehbuch in `geheim/`.
2. Gebiete im Teil anlegen, `sh tools/wege.sh <vorsilbe>`: Alles muss zu Fuß erreichbar sein.
3. Gespräche schreiben, `NUR=systeme sh tools/tests.sh`: prüft Marken, Bedingungen, Aufträge und tote Flaggen.
4. Gegner und Bosse, `sh tools/eichen.sh "0 klingenwacht <stand> gebiet,gebiet"`: misst jeden Kampf mit voller Gruppe. Ziel: 10 bis 35 Sekunden, Bosse rund eine Minute.
5. Bilder: Auftrag in `tools/ui/prompts5.py`, Porträts in `prompts6.py` (jede Figur mit eigener Haltung, eigenem Blickwinkel und Licht), einbauen mit `tools/ui/boegen5.py`. Musik: `tools/make_ortsmusik.py`.
6. Bots: `sh tools/kampagne.sh "ART KLASSE SEKUNDEN ENDFLAGGE"`, drei Arten (freundlich, gemischt, hart).
7. `sh tools/tests.sh`.
