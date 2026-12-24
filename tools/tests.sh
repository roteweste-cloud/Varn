#!/bin/sh
# Alle Tests gleichzeitig, je Teil ein eigener Prozess ohne Fenster. Ende: 0 = alles gut
# NUR="systeme journal ablauf_anfang" laesst nur diese Teile laufen, fuer die schnelle Fehlersuche
cd "$(dirname "$0")/.."; T=$(mktemp -d); F='^(TESTS|ZEIT|FEHLER|BEUTE|   )|SCRIPT ERROR|Parse Error|at:.*\.gd|\[[0-9]\].*\.gd'
# Laedt ein Skript nicht, bliebe das Fenster offen: dann sofort beenden statt aufs Zeitlimit zu warten.
g() { n=$1; shift; [ -n "$NUR" ] && case " $NUR " in *" $n "*) ;; *) return;; esac; t0=$(date +%s); timeout 80 sh tools/godot.sh --headless --fixed-fps 60 --path . "$@" > "$T/$n" 2>&1 & p=$!
  # Bricht ein Ablauf mit einem Skriptfehler ab, kommt nichts mehr nach: nach zehn stillen Sekunden beenden.
  alt=x; ruhig=0
  while kill -0 $p 2>/dev/null; do
    if grep -q "Parse Error" "$T/$n"; then kill $p 2>/dev/null; break; fi
    if grep -q "SCRIPT ERROR" "$T/$n"; then jetzt=$(wc -c < "$T/$n"); [ "$jetzt" = "$alt" ] && ruhig=$((ruhig+1)) || ruhig=0; alt=$jetzt; if [ $ruhig -gt 20 ]; then echo "FEHLER  Teil $n blieb nach einem Skriptfehler stehen" >> "$T/$n"; kill $p 2>/dev/null; break; fi; fi
    sleep 0.5; done
  echo "ZEIT $n $(( $(date +%s) - t0 )) s" >> "$T/$n"
  wait $p || echo "FEHLER  Teil $n endete mit Fehler" >> "$T/$n"; }
g regeln res://tests/run.tscn & g systeme res://tests/systems.tscn &
for i in anfang stand ende; do g ablauf_$i res://tests/ablauf.tscn -- $i & done; g journal res://tests/journal.tscn & g musik res://tests/musik.tscn &
# Kampf: fuenf Laeufer holen sich die Teile aus einer Schlange, die langen (Umwandlungen) zuerst. BAEUME = Klassen und Gefaehrten mit eigenem Baum, der Test prueft die Zahl. Mehr gleichzeitig gibt der Speicher nicht her
BAEUME=8; N=$(seq 0 $((BAEUME-1))); TEILE="$(for i in $N; do echo u$i; done) dinge regeln $(for i in $N; do echo k$i; done)"; Q=$(mktemp -d); for w in 1 2 3 4 5; do { for i in $TEILE; do mkdir "$Q/$i" 2>/dev/null && g kampf_$i res://tests/kampf.tscn -- $i; done; } & done
# Der Geschichtenbot ohne Punkte und Ausruestung, eine halbe Minute Watt
[ -n "$NUR" ] || { timeout 80 sh tools/godot.sh --headless --fixed-fps 60 --path . -- --bot "" - 45 --ziele 1 --klasse schattengaenger --gebiet watt --stufe 2 --nackt > "$T/nackt" 2>&1; grep -q "NACKT unver" "$T/nackt" && grep -q "Gruppe tief" "$T/nackt" || echo "FEHLER  --nackt laeuft nicht" >> "$T/nackt"; } &
wait; cat "$T"/* | grep -E "$F" | sort | uniq -c | sort -rn | head -${1:-40}; grep -q "FEHLER\|SCRIPT ERROR" "$T"/*; r=$?; rm -rf "$T" "$Q"; [ $r -ne 0 ]
