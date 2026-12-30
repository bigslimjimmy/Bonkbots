#!/bin/bash
# Parse-check every script.
export XDG_DATA_HOME=$(mktemp -d); trap 'rm -rf "$XDG_DATA_HOME"' EXIT   # never the player's own logs and save
cd "$(dirname "$0")/.."; G=~/.local/share/godot-4.8/godot; bad=0
# On its own a script knows nothing of Game, Sfx and Net, which only the running game has, so whatever needs it doesn't compile either and is "leaked at exit". None of that is a mistake, and a real one shows up in its own file; each message comes with a line saying where.
real() { awk '/(Parse|Compile) Error|WARNING/ {skip = /Identifier not found: (Game|Sfx|Net)$|Failed to compile depended scripts|leaked at exit/; if (!skip) {print; n = 1}; next} n && !skip {print; n = 0}'; }
for f in src/*.gd dev/*.gd; do o=$(timeout 30 $G --headless --path . --check-only --script $f 2>&1 | real); [ -n "$o" ] && { echo "== $f"; echo "$o" | head -12; bad=1; }; done
# "if a: b; if c: d" with an else under it: the engine gives that else to the second if. It parses, and does something else than it says.
command -v python3 >/dev/null && { python3 -I dev/dangle.py 300 || bad=1; }
[ $bad = 0 ] && echo "all scripts parse"
