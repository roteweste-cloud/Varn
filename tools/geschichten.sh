#!/bin/sh
# Spielt Kai, Watt und Markt von selbst: drei Klassen mit verschiedenen Entscheidungen, gleichzeitig, ohne Fenster.
# Dazu der Zoellner mit vollem Trupp, einmal auf Stufe 6 mit Endfaehigkeit, einmal auf dem schwersten Grad.
# Aufruf: geschichten.sh ["0 1 2"] [Sekunden je Lauf]
cd "$(dirname "$0")/.."; T=$(mktemp -d); F='^(GESCHICHTE|LANG|   )|SCRIPT ERROR|at:.*\.gd|\[[0-9]\].*\.gd'; n=0
g() { k=$1; m=$2; z=$3; shift 3; timeout $z sh tools/godot.sh --headless --fixed-fps 60 --path . -- --bot "" - 1500 --ziele $k "$@" > "$T/$m" 2>&1 & p=$!
  while kill -0 $p 2>/dev/null; do if grep -qE "Parse Error|Compile Error" "$T/$m"; then kill $p 2>/dev/null; break; fi; sleep 0.5; done
  wait $p; r=$?; { echo "Lauf $k endet mit $r"; [ $r -eq 124 ] && grep PULS "$T/$m" | tail -1; grep -E "$F" "$T/$m" | uniq -c | head -40; } > "$T/a$m"; }
for i in ${1:-0 1 2}; do n=$((n+1)); g $i $n ${2:-90} --geschichte & done
[ -n "$1" ] || { g 0 8 90 --klasse glutweber --gebiet markt --boss --alle --stufe 6 & g 1 9 90 --geschichte --grad 2 & }
wait; cat "$T"/a*; rm -rf "$T"
