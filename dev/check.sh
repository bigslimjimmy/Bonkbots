#!/bin/bash
# Parse-check every script.
export XDG_DATA_HOME=$(mktemp -d); trap 'rm -rf "$XDG_DATA_HOME"' EXIT   # never the player's own logs and save
cd "$(dirname "$0")/.."; G=~/.local/share/godot-4.8/godot; bad=0
# On its own a script knows nothing of Game, Sfx and Net, which only the running game has, so whatever needs it doesn't compile either and is "leaked at exit". None of that is a mistake, and a real one shows up in its own file; each message comes with a line saying where.
real() { awk '/(Parse|Compile) Error|WARNING/ {skip = /Identifier not found: (Game|Sfx|Net)$|Failed to compile depended scripts|leaked at exit/; if (!skip) {print; n = 1}; next} n && !skip {print; n = 0}'; }
one() { o=$(timeout 60 $G --headless --path . --check-only --script $1 2>&1); e=$?; r=$(echo "$o" | real); [ $e = 124 ] && r="took more than a minute"; [ -n "$r" ] && printf '== %s\n%s\n' $1 "$(echo "$r" | head -12)"; true; }
export -f one real; export G
o=$(printf '%s\n' src/*.gd dev/*.gd | xargs -P "${JOBS:-4}" -I{} bash -c 'one {}') || bad=1; [ -n "$o" ] && { echo "$o"; bad=1; } # four at a time
# "if a: b; if c: d" with an else under it: the engine gives that else to the second if. It parses, and does something else than it says.
command -v python3 >/dev/null && { python3 -I dev/dangle.py 300 || bad=1; }
[ $bad = 0 ] && echo "all scripts parse"
