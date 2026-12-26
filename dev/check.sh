#!/bin/bash
# Parse-check every script.
export XDG_DATA_HOME=$(mktemp -d); trap 'rm -rf "$XDG_DATA_HOME"' EXIT   # never the player's own logs and save
cd "$(dirname "$0")/.."; G=~/.local/share/godot-4.8/godot; bad=0
for f in src/*.gd dev/*.gd; do o=$(timeout 30 $G --headless --path . --check-only --script $f 2>&1 | grep -A1 -E "Parse Error|WARNING" | grep -vE "Identifier not found: (Game|Sfx|Net)|^--"); [ -n "$o" ] && { echo "== $f"; echo "$o" | head -12; bad=1; }; done; [ $bad = 0 ] && echo "all scripts parse"
