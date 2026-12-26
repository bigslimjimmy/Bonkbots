#!/bin/bash
# dev/tour.sh OUTDIR MAP...  four stills of each arena on one sheet per map
cd "$(dirname "$0")/.."; out=$1; shift
for m in "$@"; do rm -f $out/t${m}_*; dev/shoot.sh $out t$m --map=$m --fly=${FLY:-0} --secs=${SECS:-14} --first=6 --every=2 $EXTRA | grep -vE "team=|SHAKE"; ~/.local/share/godot-4.8/godot --headless --script dev/grid.gd -- $out/sheet$m.png 2 $out/t${m}_00.png $out/t${m}_01.png $out/t${m}_02.png $out/t${m}_03.png 2>&1 | grep ERROR; done
