#!/bin/bash
# dev/shoot.sh OUTDIR NAME args...  runs the harness on the GPU without opening a window
cd "$(dirname "$0")/.."; out=$1; name=$2; shift 2
timeout 170 gamescope --backend headless -W 1280 -H 800 -w 1280 -h 800 -- ~/.local/share/godot-4.8/godot --audio-driver Dummy --path . -- --dev --sandbox --shots=$out --name=$name "$@" 2>&1 | grep -A4 -E "RESULT|SCRIPT ERROR|^ERROR|SHADER" | grep -vE "RID alloc" | sort | uniq -c | sort -rn | head -14
