#!/bin/bash
# Every check that needs no window, side by side. Usage: tests/all.sh /path/to/godot
# Takes about a minute. Prints one line for each check and stops with an error if any fails.
G="${1:-godot}"
cd "$(dirname "$0")/.." || exit 1
command -v "$G" > /dev/null || { echo "Godot not found: $G"; exit 1; }
L=$(mktemp -d)
"$G" --headless --path . --import > "$L/import.log" 2>&1
check() {  # name, then what to run
	local name=$1; shift
	perl -e 'alarm shift; exec @ARGV' 240 "$G" --headless --path . "$@" > "$L/$name.log" 2>&1
	local code=$?
	if [ $code -ne 0 ] || grep -qE "^FAIL|SCRIPT ERROR|SHADER ERROR|Parse Error" "$L/$name.log"; then
		echo "FAIL  $name (exit $code), see $L/$name.log"; grep -E "^ *FAIL|SCRIPT ERROR|SHADER ERROR|Parse Error" "$L/$name.log" | head -5; touch "$L/failed"
	else
		echo "ok    $name"
	fi
}
if grep -qE "SCRIPT ERROR|SHADER ERROR|Parse Error" "$L/import.log"; then echo "FAIL  import, see $L/import.log"; touch "$L/failed"; else echo "ok    import"; fi
check rules -s res://tests/run_tests.gd &
check footing res://tests/footing.tscn &
check saves res://tests/saves.tscn &
for part in story story2 easy normal hard extreme; do
	check "$part" --fixed-fps 60 res://tests/playthrough.tscn -- --part=$part &
done
wait
[ ! -e "$L/failed" ]
