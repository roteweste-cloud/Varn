#!/bin/sh
# Baut beide Pakete und lehnt sie ab, wenn Texturen im falschen Format oder gar nicht enthalten sind.
cd "$(dirname "$0")/.."; mkdir -p build/deck build/windows; bad=0
one() { sh tools/godot.sh --headless --path . --export-release "$1" "$2" 2>&1 | grep -E '^(ERROR|SCRIPT)|Parse|rror:' | head -8
  pck="${2%.*}.pck"; n=$(grep -aoE '[A-Za-z0-9_.-]+\.s3tc\.ctex' "$pck" | sort -u | wc -l); w=$(ls art/textures/*.import | wc -l)
  echo "$1: $n von $w Texturen im Paket, $(du -m "$pck" | cut -f1) MB"; [ "$n" -ge "$w" ] || { echo "ABGELEHNT: Texturen fehlen"; return 1; }; }
one "Steam Deck" build/deck/Varn.x86_64 || bad=1
one "Windows ARM" build/windows/Varn.exe || bad=1
exit $bad
