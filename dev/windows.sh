#!/bin/bash
# dev/windows.sh OUTDIR [GODOT.zip]
#   From a finished build in OUTDIR (dev/release.sh or dev/package.sh made it) makes OUTDIR/BonkBots-Windows-VERSION.zip: the same game with the
#   Windows engine. Unpack it, double-click "Bonk Bots.exe". There's no launcher in it and it doesn't update itself: a new version is a new zip.
#   GODOT.zip is Godot_v4.8-stable_win64.exe.zip from godotengine.org, as it is; its checksum has to be the one below.
set -euo pipefail
SUM=77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a # SHA512-SUMS.txt of Godot 4.8-stable
from=$(readlink -f "$(dirname "${BASH_SOURCE[0]}")/.."); out=$(readlink -f "${1:?where the build is}"); zip=$(readlink -f "${2:-$HOME/.local/share/godot-4.8/Godot_v4.8-stable_win64.exe.zip}")
version=$(head -n 1 "$out/BonkBots/current" 2>/dev/null || true); [ -n "$version" ] || version=$(sed -n 's/^ *"version": "\(.*\)",$/\1/p' "$out/manifest.json" | head -n 1)
[ -f "$zip" ] || { echo "Godot for Windows is missing: $zip"; exit 1; }
echo "$SUM  $zip" | sha512sum -c --quiet - || { echo "That isn't Godot 4.8 for Windows as it was published."; exit 1; }
work=$(mktemp -d "$out/.win.XXXXXX"); trap 'rm -rf -- "${work:?}"' EXIT; top=$work/BonkBots; mkdir "$top" "$work/engine"
if [ -d "$out/BonkBots/versions/$version" ]; then cp -a "$out/BonkBots/versions/$version/." "$top/"; cp "$out/BonkBots/engine/"*/LICENCES.txt "$top/"
else mkdir "$work/setup"; tar -xJf "$out/BonkBots-Setup-$version.tar.xz" -C "$work/setup"; cp -a "$work/setup/BonkBots/versions/$version/." "$top/"; cp "$work/setup/BonkBots/engine/"*/LICENCES.txt "$top/"; fi
rm -rf -- "${top:?}/launcher" "${top:?}/manifest.json" "${top:?}/bonk-bots.sh"
python3 -I - "$zip" "$work/engine" <<'PY'
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); n = 'Godot_v4.8-stable_win64.exe'; open(sys.argv[2] + '/' + n, 'wb').write(z.read(n))
PY
# What Godot has imported it doesn't read again: the pictures and sounds themselves can stay at home, they are in the project.
while IFS= read -r -d "" f; do [[ $f == */icon.svg.import ]] || ! grep -q '^path.*"res://.godot/imported/' "$f" || rm -f -- "${f%.import}"; done < <(find "$top" -path "$top/.godot" -prune -o -name '*.import' -print0)
mv "$work/engine/Godot_v4.8-stable_win64.exe" "$top/Bonk Bots.exe"
sed 's/$/\r/' "$from/dev/windows.txt" > "$top/READ ME.txt"
python3 -I - "$work" "$out/BonkBots-Windows-$version.zip" <<'PY'
import os, sys, zipfile
work, path = sys.argv[1:]; n = 0
with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for d, dirs, names in os.walk(os.path.join(work, 'BonkBots')):
        dirs.sort()
        for f in sorted(names):
            p = os.path.join(d, f); i = zipfile.ZipInfo(os.path.relpath(p, work), (2020, 1, 1, 0, 0, 0)); i.compress_type = zipfile.ZIP_DEFLATED; i.external_attr = 0o100644 << 16; z.writestr(i, open(p, 'rb').read()); n += 1
print(f'{n} files, zipped {os.path.getsize(path) / 1e6:.0f} MB: {path}')
PY
