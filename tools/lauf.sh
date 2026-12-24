#!/bin/sh
# Einzelne Botlaeufe gleichzeitig, je Argument einer: "ART SEKUNDEN weitere Schalter". Kurzer Bericht, bricht bei Skriptfehlern ab.
cd "$(dirname "$0")/.."; T=$(mktemp -d); n=0
for a in "$@"; do n=$((n+1)); ( set -- $a; k=$1; z=$2; shift 2; timeout $z sh tools/godot.sh --headless --fixed-fps 60 --path . -- --bot "" - 3600 --ziele $k "$@" > $T/$n 2>&1 & p=$!
  while kill -0 $p 2>/dev/null; do grep -qE "Parse Error|SCRIPT ERROR" $T/$n && { sleep 1; kill $p 2>/dev/null; break; }; sleep 0.5; done; wait $p; r=$?
  { echo "== $a -> $r"; [ $r -ne 0 ] && grep PULS $T/$n | tail -2; grep -E "^(GESCHICHTE|LANG|SPUR|   )|SCRIPT ERROR|at:.*\.gd|\[[0-9]\].*\.gd" $T/$n | uniq | head -${ZEILEN:-60}; } > $T/a$n ) & done
wait; cat $T/a*; rm -rf $T
