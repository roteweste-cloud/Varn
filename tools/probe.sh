#!/bin/sh
# Tests + Bot-Durchlauf gleichzeitig. Aufruf: tools/probe.sh <bildordner> <bildzeiten> <sekunden>
cd "$(dirname "$0")/.."; mkdir -p "$1"
F='^(TESTS|FEHLER|BOT|LEISTUNG|SCRIPT|ERROR|WARNING|SHADER)|Parse|at:.*\.gd|\[[0-9]\].*\.gd|error\('
(timeout 50 sh tools/godot.sh --headless --path . res://tests/run.tscn 2>&1 | grep -E "$F" | head -20 > "$1/tests.txt") &
timeout $(($3 + 25)) sh tools/godot.sh --path . -- --bot "$1" "$2" "$3" 2>&1 | grep -E "$F" | sort | uniq -c | sort -rn | head -25
wait; cat "$1/tests.txt"
