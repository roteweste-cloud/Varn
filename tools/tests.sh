#!/bin/sh
# Alle Tests gleichzeitig, je Teil ein eigener Prozess ohne Fenster. Ende: 0 = alles gut
cd "$(dirname "$0")/.."; T=$(mktemp -d); F='^(TESTS|FEHLER|BEUTE|   )|SCRIPT ERROR|Parse Error|at:.*\.gd|\[[0-9]\].*\.gd'
# Laedt ein Skript nicht, bliebe das Fenster offen: dann sofort beenden statt aufs Zeitlimit zu warten.
g() { n=$1; shift; timeout 80 sh tools/godot.sh --headless --fixed-fps 60 --path . "$@" > "$T/$n" 2>&1 & p=$!
  while kill -0 $p 2>/dev/null; do if grep -q "Parse Error" "$T/$n"; then kill $p 2>/dev/null; break; fi; sleep 0.5; done
  wait $p || echo "FEHLER  Teil $n endete mit Fehler" >> "$T/$n"; }
g regeln res://tests/run.tscn & g systeme res://tests/systems.tscn &
g ablauf res://tests/ablauf.tscn & g journal res://tests/journal.tscn &
for i in 0 1 2; do { g kampf$i res://tests/kampf.tscn -- $i; g kampf$((i+3)) res://tests/kampf.tscn -- $((i+3)); } & done   # nacheinander, der Speicher ist knapp
# Der Geschichtenbot ohne Punkte und Ausruestung, eine halbe Minute Watt
{ timeout 80 sh tools/godot.sh --headless --fixed-fps 60 --path . -- --bot "" - 45 --ziele 1 --klasse schattengaenger --gebiet watt --stufe 2 --nackt > "$T/nackt" 2>&1; grep -q "NACKT unver" "$T/nackt" && grep -q "Gruppe tief" "$T/nackt" || echo "FEHLER  --nackt laeuft nicht" >> "$T/nackt"; } &
wait; cat "$T"/* | grep -E "$F" | sort | uniq -c | sort -rn | head -${1:-40}; grep -q "FEHLER\|SCRIPT ERROR" "$T"/*; r=$?; rm -rf "$T"; [ $r -ne 0 ]
