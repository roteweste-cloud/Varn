#!/bin/sh
# Kampfmessung ohne Fenster, je Argument ein Lauf: "ART KLASSE STAND GEBIET,GEBIET [weitere Schalter]". Laeufe gleichzeitig, SEK = Zeitgrenze
cd "$(dirname "$0")/.."; T=$(mktemp -d); n=0
for a in "$@"; do n=$((n+1)); ( set -- $a; k=$1; kl=$2; s=$3; g=$4; shift 4
  timeout ${SEK:-55} sh tools/godot.sh --headless --fixed-fps 60 --path . -- --klasse $kl --stand $s --bot "" - 36000 --ziele $k --eichen $g --spur "$@" > $T/$n 2>&1
  { echo "== $a"; grep -E "^(KAMPF|EICHEN|ABBRUCH)|SCRIPT ERROR|Parse Error|at:.*\.gd|GEFALLEN" $T/$n | grep -v stil.gd | uniq | awk '!/ERROR|at:/ || n++ < 6'; } > $T/a$n ) & done
wait; cat $T/a*; rm -rf $T
