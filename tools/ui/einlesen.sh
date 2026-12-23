#!/bin/sh
# Bilder der Oberflaeche einlesen: alle mit Verkleinerungsstufen, Gemaltes und Flaechen verlustbehaftet, damit die Pakete klein bleiben.
cd "$(dirname "$0")/../.." || exit 1
sh tools/godot.sh --headless --path . --import > /dev/null 2>&1
find art/ui -name '*.import' ! -name '*.ttf.import' -exec sed -i 's/^mipmaps\/generate=false/mipmaps\/generate=true/; s/^detect_3d\/compress_to=1/detect_3d\/compress_to=0/' {} +
for f in art/ui/*/*.webp.import art/ui/schiefer.png.import art/ui/pergament.png.import art/ui/dunkel.png.import art/ui/leder.png.import art/ui/buchrand.png.import art/ui/tafel.png.import art/ui/saeule.png.import; do sed -i 's/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.88/' "$f"; done
sh tools/godot.sh --headless --path . --import 2>&1 | grep -iE "error|fehler" | head
