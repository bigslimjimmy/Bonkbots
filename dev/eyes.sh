#!/bin/bash
# dev/eyes.sh OUTDIR [args]  hand to hand seen from inside the helmet, every stance, guard and blow in one picture: see dev/eyes.gd
cd "$(dirname "$0")/.."; out=$1; shift
export XDG_DATA_HOME=${XDG_DATA_HOME:-$(mktemp -d /tmp/bb-data.XXXX)}
exec flock -w 1500 "$(dirname "$PWD")/.gpu.lock" timeout ${T:-200} gamescope --backend headless -r 60 -W 1280 -H 800 -w 1280 -h 800 -- ~/.local/share/godot-4.8/godot --audio-driver Dummy --path . -- --sandbox --eyes --out=$out "$@"
