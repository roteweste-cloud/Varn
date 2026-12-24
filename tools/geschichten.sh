#!/bin/sh
# Spielt die Geschichte von selbst, ohne Fenster, Teile gleichzeitig: alle Klassen mit verschiedenen Entscheidungen, Vergangenheiten und Ausgaengen.
# KLASSEN="glutweber ..." waehlt aus. Die Teile laufen nacheinander, die Spiele darin zugleich.
# Teil "anfang" = Kai bis Markt, "ende" = Archiv, Turm, Flucht, "ganz" = alles am Stueck, "schwer" = Zoellner auf Stufe 6 und hoechster Grad.
# BEHALTE=<ordner> hebt die vollen Protokolle auf.
# Aufruf: geschichten.sh [anfang|ende|ganz|schwer ...] (ohne Angabe: anfang ende schwer)
cd "$(dirname "$0")/.."; T=$(mktemp -d); F='^(GESCHICHTE|LANG|   )|SCRIPT ERROR|at:.*\.gd|\[[0-9]\].*\.gd'; n=0
KLASSEN=${KLASSEN:-klingenwacht schattengaenger glutweber bergungsmeisterin kerzenmoench netzfaengerin gezeitengelehrter}; HERKUNFT="kueche werft amt abschriften nebel alles"
g() { k=$1; m=$2; z=$3; shift 3; timeout $z sh tools/godot.sh --headless --fixed-fps 60 --path . -- --bot "" - 3600 --ziele $k "$@" > "$T/$m" 2>&1 & p=$!
  while kill -0 $p 2>/dev/null; do if grep -qE "Parse Error|Compile Error" "$T/$m"; then kill $p 2>/dev/null; break; fi; sleep 0.5; done
  wait $p; r=$?; [ -n "$BEHALTE" ] && cp "$T/$m" "$BEHALTE/$m.txt"; { echo "Lauf $k ($*) endet mit $r"; [ $r -eq 124 ] && grep PULS "$T/$m" | tail -1; grep -E "$F" "$T/$m" | uniq -c | head -${ZEILEN:-60}; } > "$T/a$m"; }
for t in ${@:-anfang ende schwer}; do case $t in
  anfang) i=0; for kl in $KLASSEN; do g $((i%3)) 1$i 170 --geschichte --klasse $kl --herkunft $(echo $HERKUNFT | cut -d" " -f$((i%6+1))) --bis markt & i=$((i+1)); done;;
  ende) i=0; for kl in $KLASSEN; do g $((i%3)) 2$i 170 --klasse $kl --gebiet archiv --stufe 4 --bis archiv & i=$((i+1)); done; wait
    i=0; for kl in $KLASSEN; do g $((i%3)) 5$i 170 --klasse $kl --gebiet turm --stufe 4 & i=$((i+1)); done;;
  ganz) for i in 0 1 2; do g $i 3$i 280 --geschichte & done;;
  schwer) g 0 40 100 --klasse glutweber --gebiet markt --boss --stufe 6 --bis markt & g 1 41 100 --geschichte --grad 2 --bis markt & g 0 42 100 --klasse klingenwacht --gebiet archiv --stufe 5 --grad 2 &;;
esac; wait; done
cat "$T"/a*; rm -rf "$T"
