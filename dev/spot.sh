#!/bin/bash
# dev/spot.sh OUT.png MAP "x,y,z" "tx,ty,tz" [fov]  one place in an arena, looked at from wherever you like
cd "$(dirname "$0")/.."
export XDG_DATA_HOME=${XDG_DATA_HOME:-$(mktemp -d /tmp/bb-data.XXXX)}
exec flock -w 1500 "$(dirname "$PWD")/.gpu.lock" timeout ${T:-120} gamescope --backend headless -r 60 -W 1280 -H 800 -w 1280 -h 800 -- ~/.local/share/godot-4.8/godot --audio-driver Dummy --path . -s dev/spot.gd -- map=$2 out=$1 at="$3" to="$4" fov=${5:-60}
