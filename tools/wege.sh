#!/bin/sh
# Kommt man in jedem Gebiet der Kampagne ueberall hin?   sh tools/wege.sh [vorsilbe]   vier Gebiete gleichzeitig
cd "$(dirname "$0")/.." || exit 1
grep -ho "^	\"[a-z0-9]*_[a-z0-9]*\": {\"thema\"" kampagne/*.gd | cut -d'"' -f2 | grep "^$1" | xargs -P 4 -I{} sh -c 'timeout 60 sh tools/godot.sh --headless --path . -- --klasse klingenwacht --gebiet {} --stufe 6 --ansicht x 0:0 --wege 2>&1 | grep "^WEG\|SCRIPT ERROR" || echo "WEG {}: kein Ergebnis"'
