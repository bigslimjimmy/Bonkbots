#!/bin/bash
# dev/package.sh OUTDIR   makes BonkBots/ and BonkBots.tar.xz: engine, game and instructions, ready for a friend's Deck.
set -e; cd "$(dirname "$0")/.."; out=$(readlink -f "$1"); d="$out/BonkBots"; [ -e "$d" ] && { echo "$d already exists"; exit 1; }
mkdir -p "$d/game/.godot"; cp ~/.local/share/godot-4.8/godot "$d/godot"
cp -r src shaders tex models fonts snd main.tscn project.godot icon.svg icon.svg.import "$d/game/"; rm -f "$d/game/tex/sky_day.res"
cp -r .godot/imported .godot/global_script_class_cache.cfg .godot/uid_cache.bin "$d/game/.godot/"
printf '#!/bin/bash\nd="$(dirname "$(readlink -f "$0")")"\nexec "$d/godot" --path "$d/game" "$@"\n' > "$d/bonk-bots.sh"; chmod +x "$d/bonk-bots.sh" "$d/godot"
cp dev/package.txt "$d/READ ME.txt"; "$d/godot" --headless --version > /dev/null
tar -C "$out" -cJf "$out/BonkBots.tar.xz" BonkBots; ls -la "$out"; (cd "$out" && sha256sum BonkBots.tar.xz)
