#!/bin/sh
# Spielt die Geschichte von selbst, ohne Fenster, Teile gleichzeitig: drei Klassen mit verschiedenen Entscheidungen und Ausgaengen.
# Teil "anfang" = Kai bis Markt, "ende" = Archiv, Turm, Flucht mit fertigem Trupp, "ganz" = alles am Stueck, "schwer" = Zoellner auf Stufe 6 und hoechster Grad.
# Aufruf: geschichten.sh [anfang|ende|ganz|schwer ...] (ohne Angabe: anfang ende schwer)
cd "$(dirname "$0")/.."; T=$(mktemp -d); F='^(GESCHICHTE|LANG|   )|SCRIPT ERROR|at:.*\.gd|\[[0-9]\].*\.gd'; n=0
g() { k=$1; m=$2; z=$3; shift 3; timeout $z sh tools/godot.sh --headless --fixed-fps 60 --path . -- --bot "" - 3600 --ziele $k "$@" > "$T/$m" 2>&1 & p=$!
  while kill -0 $p 2>/dev/null; do if grep -qE "Parse Error|Compile Error" "$T/$m"; then kill $p 2>/dev/null; break; fi; sleep 0.5; done
  wait $p; r=$?; { echo "Lauf $k ($*) endet mit $r"; [ $r -eq 124 ] && grep PULS "$T/$m" | tail -1; grep -E "$F" "$T/$m" | uniq -c | head -${ZEILEN:-60}; } > "$T/a$m"; }
for t in ${@:-anfang ende schwer}; do case $t in
  anfang) for i in 0 1 2; do g $i 1$i 100 --geschichte --bis markt & done;;
  ende) g 0 20 100 --klasse klingenwacht --gebiet archiv --alle --stufe 4 & g 1 21 100 --klasse schattengaenger --gebiet archiv --stufe 4 & g 2 22 100 --klasse glutweber --gebiet archiv --alle --stufe 5 &;;
  ganz) for i in 0 1 2; do g $i 3$i 280 --geschichte & done;;
  schwer) g 0 40 100 --klasse glutweber --gebiet markt --boss --alle --stufe 6 --bis markt & g 1 41 100 --geschichte --grad 2 --bis markt & g 0 42 100 --klasse klingenwacht --gebiet archiv --alle --stufe 5 --grad 2 &;;
esac; done
wait; cat "$T"/a*; rm -rf "$T"
