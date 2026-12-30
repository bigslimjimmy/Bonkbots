#!/bin/bash
# dev/windows.sh OUTDIR [GODOT.zip]
#   From a finished build in OUTDIR (dev/release.sh or dev/package.sh made it) makes OUTDIR/BonkBots-Windows-VERSION.zip: the same game and launcher
#   with the Windows engine. Unpack it, double-click "Bonk Bots.exe". From then on it updates itself like the one on the Deck, from the same
#   release files. dev/windows/ is what's beside the program: a tiny project that never changes and shows the launcher of the current version.
#   GODOT.zip is Godot_v4.8-stable_win64.exe.zip from godotengine.org, as it is; its checksum has to be the one below.
set -euo pipefail
SUM=77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a # SHA512-SUMS.txt of Godot 4.8-stable
from=$(readlink -f "$(dirname "${BASH_SOURCE[0]}")/.."); out=$(readlink -f "${1:?where the build is}"); zip=$(readlink -f "${2:-$HOME/.local/share/godot-4.8/Godot_v4.8-stable_win64.exe.zip}")
version=$(head -n 1 "$out/BonkBots/current" 2>/dev/null || true); [ -n "$version" ] || version=$(sed -n 's/^ *"version": "\(.*\)",$/\1/p' "$out/manifest.json" | head -n 1)
[ -f "$zip" ] || { echo "Godot for Windows is missing: $zip"; exit 1; }
echo "$SUM  $zip" | sha512sum -c --quiet - || { echo "That isn't Godot 4.8 for Windows as it was published."; exit 1; }
work=$(mktemp -d "$out/.win.XXXXXX"); trap 'rm -rf -- "${work:?}"' EXIT; top=$work/BonkBots; game=$top/versions/$version; mkdir -p "$game" "$work/engine"
if [ -d "$out/BonkBots/versions/$version" ]; then setup=$out/BonkBots
else mkdir "$work/setup"; tar -xJf "$out/BonkBots-Setup-$version.tar.xz" -C "$work/setup"; setup=$work/setup/BonkBots; fi
cp -a "$setup/versions/$version/." "$game/"; cp "$setup/engine/"*/LICENCES.txt "$setup/current" "$setup/update-source.txt" "$top/"; [ ! -f "$setup/update-key.pub" ] || cp "$setup/update-key.pub" "$top/"
cp "$from/dev/windows/"{project.godot,start.gd,start.tscn} "$top/"
[ "$(cat "$top/current")" = "$version" ] && grep -q "^[A-Za-z0-9]" "$top/update-source.txt" || { echo "The build doesn't say which version it is or where its updates come from."; exit 1; }
python3 -I - "$zip" "$work/engine" <<'PY'
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); n = 'Godot_v4.8-stable_win64.exe'; open(sys.argv[2] + '/' + n, 'wb').write(z.read(n))
PY
mv "$work/engine/Godot_v4.8-stable_win64.exe" "$top/Bonk Bots.exe"
sed 's/$/\r/' "$from/dev/windows.txt" > "$top/READ ME.txt"
python3 -I - "$work" "$out/BonkBots-Windows-$version.zip" <<'PY'
import os, sys, zipfile
work, path = sys.argv[1:]; n = 0; longest = ''
with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for d, dirs, names in os.walk(os.path.join(work, 'BonkBots')):
        dirs.sort()
        for f in sorted(names):
            p = os.path.join(d, f); q = os.path.relpath(p, work); i = zipfile.ZipInfo(q, (2020, 1, 1, 0, 0, 0)); i.compress_type = zipfile.ZIP_DEFLATED; i.external_attr = 0o100644 << 16; z.writestr(i, open(p, 'rb').read()); n += 1; longest = max(longest, q, key=len)
if len(longest) > 170: sys.exit(f'Explorer unpacks no path over 260 letters, and people have long folder names: {longest}')
print(f'{n} files, zipped {os.path.getsize(path) / 1e6:.0f} MB, longest name {len(longest)}: {path}')
PY
