#!/bin/sh
# Durchspiel-Bots ohne Fenster, gleichzeitig: drei Klassen am Anfang, voller Trupp, Stufe 6 mit Endfaehigkeit
cd "$(dirname "$0")/.."; T=$(mktemp -d); F='^(BOT|REST)|SCRIPT ERROR|at:.*\.gd|\[[0-9]\].*\.gd'
b() { n=$1; shift; timeout 90 sh tools/godot.sh --headless --fixed-fps 60 --path . -- --bot "" - 150 "$@" 2>&1 | grep -E "$F" | sort | uniq -c | sort -rn | head -8 | sed "s/^/$n /" > "$T/$n"; }
b 1klinge --klasse klingenwacht & b 2schatten --klasse schattengaenger & b 3glut --klasse glutweber & b 4voll --klasse klingenwacht --alle & b 5ende --klasse glutweber --alle --stufe 6 &
wait; cat "$T"/*; rm -rf "$T"
