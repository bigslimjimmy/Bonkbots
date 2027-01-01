#!/bin/bash
# Writes down every arena bit for bit, or holds it against an earlier record.
# dev/twin.sh DIR            write the record to DIR
# dev/twin.sh DIR OLD        the same, then say which arenas differ from OLD. MAPS="2 15" for some of them, JOBS=4 how many at once
cd "$(dirname "$0")/.."; G=${GODOT:-~/.local/share/godot-4.8/godot}; out=$1; old=$2; bad=0; mkdir -p "$out"; out=$(realpath "$out"); [ -n "$old" ] && old=$(realpath "$old")
[ -n "$XDG_DATA_HOME" ] || { export XDG_DATA_HOME=$(mktemp -d); trap 'rm -rf "$XDG_DATA_HOME"' EXIT; }   # never the player's own logs and save
maps=${MAPS:-$(seq $(grep -c '^	{id = ".*kind = ' src/defs.gd))}; export G out X=${X-xvfb-run -a}   # any display will do, it only has to remember what it is given. X= to use the one there is
for m in $maps; do rm -f "$out/$m.txt" "$out/$m.log"; done
echo $maps | tr ' ' '\n' | xargs -P ${JOBS:-4} -I@ sh -c 'timeout 300 $X $G --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --path . --script dev/twin.gd -- map=@ out=$out/@.txt > $out/@.log 2>&1; grep TWIN $out/@.log || echo "TWIN @ broke, see $out/@.log"'
for m in $maps; do grep -q 'SCRIPT ERROR\|TWIN BLIND' $out/$m.log && { echo "map $m: errors, see $out/$m.log"; bad=1; }; [ -s "$out/$m.txt" ] || bad=1
	[ -n "$old" ] && { cmp -s "$out/$m.txt" "$old/$m.txt" || { echo "map $m DIFFERS: $(diff "$out/$m.txt" "$old/$m.txt" | grep -c '^<') lines, first $(diff "$out/$m.txt" "$old/$m.txt" | grep '^<' | head -1)"; bad=1; }; }; done
[ $bad = 0 ] && echo "$(echo $maps | wc -w) arenas written$([ -n "$old" ] && echo ', all the same as before')"; exit $bad
