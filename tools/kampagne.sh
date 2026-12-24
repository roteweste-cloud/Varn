#!/bin/sh
# Bot spielt die Kampagne ohne Fenster, je Argument ein Lauf: "ART KLASSE SEKUNDEN ENDFLAGGE [weitere Schalter]". Laeufe gleichzeitig.
# Beispiel: sh tools/kampagne.sh "0 klingenwacht 110 k1_ende" "1 glutweber 110 k1_ende"
# STAENDE=<ordner> legt je Gebiet einen Spielstand ab, mit --stand <datei> geht es von dort weiter
cd "$(dirname "$0")/.."; T=$(mktemp -d); n=0
for a in "$@"; do n=$((n+1)); ( set -- $a; k=$1; kl=$2; z=$3; e=$4; shift 4; [ -n "$STAENDE" ] && s="--sichere $STAENDE"; case "$*" in *--stand*) w="";; *) w="--kampagne";; esac
  timeout $z sh tools/godot.sh --headless --fixed-fps 60 --path . -- --klasse $kl $w --entdecker --bot "" - 36000 --ziele $k --endflag $e $s "$@" > $T/$n 2>&1 & p=$!
  while kill -0 $p 2>/dev/null; do grep -qE "Parse Error|Compile Error" $T/$n && { sleep 1; kill $p 2>/dev/null; break; }; sleep 0.5; done; wait $p; r=$?
  { echo "== $a -> $r"; [ $r -ne 0 ] && grep PULS $T/$n | tail -2 | cut -c1-240; grep SPUR $T/$n | tail -${SPUR:-0}; grep -E "^(GESCHICHTE|KAPITEL|LANG|    [A-Z])|SCRIPT ERROR|at:.*\.gd|FEHLER" $T/$n | grep -v "stil.gd" | uniq | head -${ZEILEN:-60}; [ -n "$BEHALTE" ] && cp $T/$n $BEHALTE/lauf$n.txt; } > $T/a$n ) & done
wait; cat $T/a*; rm -rf $T
