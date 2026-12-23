#!/bin/sh
# Baut alle drei Pakete und lehnt sie ab, wenn Texturen im falschen Format oder gar nicht enthalten sind.
cd "$(dirname "$0")/.."; mkdir -p build/deck build/windows build/windows-x64; bad=0
one() { sh tools/godot.sh --headless --path . --export-release "$1" "$2" 2>&1 | grep -E '^(ERROR|SCRIPT)|Parse|rror:' | head -8
  pck="${2%.*}.pck"; n=$(grep -aoE '[A-Za-z0-9_.-]+\.s3tc\.ctex' "$pck" | sort -u | wc -l); w=$(ls art/textures/*.import | wc -l)
  echo "$1: $n von $w Texturen im Paket, $(du -m "$pck" | cut -f1) MB"; [ "$n" -ge "$w" ] || { echo "ABGELEHNT: Texturen fehlen"; return 1; }; }
one "Steam Deck" build/deck/Varn.x86_64 || bad=1
one "Windows ARM" build/windows/Varn.exe || bad=1
one "Windows x64" build/windows-x64/Varn.exe || bad=1
[ $bad -eq 0 ] || exit 1
# Archiv fuers Deck mit Ausfuehrrechten, die Windows selbst nicht kennt
sh tools/godot.sh --headless --path . --script tools/godot_lizenz.gd >/dev/null 2>&1
cat art/ui/schrift/*-OFL.txt > build/SCHRIFT-LIZENZEN.txt
for d in deck windows windows-x64; do cp ANLEITUNG.md LIZENZEN.md build/GODOT-LIZENZEN.txt build/SCHRIFT-LIZENZEN.txt "build/$d/"; done
printf '#!/bin/sh\ncd "$(dirname "$0")" && ./Varn.x86_64 -- --bot "" - 75 --alle --gebiet markt --boss --ziele 0\n' > build/deck/Leistungslauf.sh
tar -C build --transform 's,^deck,Varn,' --owner=0 --group=0 --mode='u=rwX,go=rX' --exclude='*.x86_64' --exclude='*.sh' -cf build/v.tar deck
tar -C build --transform 's,^deck,Varn,' --owner=0 --group=0 --mode='0755' -rf build/v.tar deck/Varn.x86_64 deck/Leistungslauf.sh
# Die drei Archive sind unabhaengig voneinander und werden gleichzeitig gepackt
gzip -c build/v.tar > build/Varn-SteamDeck.tar.gz & a=$!
python tools/packe_windows.py build/windows build/Varn-Windows-ARM64.zip & b=$!
python tools/packe_windows.py build/windows-x64 build/Varn-Windows-x64.zip & c=$!
wait $a || bad=1; wait $b || bad=1; wait $c || bad=1
rm build/v.tar; echo "Archiv: $(du -m build/Varn-SteamDeck.tar.gz | cut -f1) MB"
# Text der Veroeffentlichung: oberster Abschnitt aus CHANGELOG.md. Das Spiel zeigt davon alles vor "## Herunterladen".
python tools/notizen.py > build/NOTIZEN.md || bad=1
exit $bad
