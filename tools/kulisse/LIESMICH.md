# Kulissen: vom Skript zum Bild im Spiel

Jeder Ort ist ein Skript in `orte/`. Es ist die einzige Quelle für Bild, Kollision, Lampen, Rauch und Plätze (`b.fest`, `b.lampen`, `b.rauch`, `b.orte`).

| Schritt | Befehl (in `tools/kulisse/`) |
|---|---|
| Nur Grundriss, ohne Bild | `blender -b --factory-startup -P rechne.py -- <ort> <ebenen> --nurplan` |
| Schnelle Vorschau | `blender -b --factory-startup -P rechne.py -- <ort> <ebenen> --ppm 24 --proben 16` |
| Volles Bild | `blender -b --factory-startup -P rechne.py -- <ort> <ebenen> --ppm 96 --proben 36` |
| Malerischer Strich | `python finish.py <ebenen> <bild.png>` |
| Übermalte Fassung einpassen | `python uebermalt.py <bild.png> <gemalt.png> <ziel.png>` |
| Kacheln fürs Spiel | `python packe.py <ebenen> ../../art/kulisse/<ort> --bild <bild.png>` |

`<ebenen>` gehört in einen Ordner außerhalb des Repos, die Rohdaten sind groß.
Stimmt nur die Stimmung nicht, reicht `MISCHUNG` im Ortsskript oder `--misch sonne,himmel,laternen,schaltlicht`, neu gerechnet werden muss dann nichts.

Probe im Spiel: `sh tools/godot.sh --path . res://world/probe.tscn`. F7 stellt die Gegner neu auf, F8 schaltet die Kailaterne, F9 wechselt die Fassung.
Messen: `-- --ruhig --messe` (was kostet welcher Teil), `-- --ruhig --schau <ordner>` (Bilder und Bildzeit).
