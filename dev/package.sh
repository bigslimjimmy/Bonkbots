#!/bin/bash
# dev/package.sh OUTDIR [--notes FILE] [--key FILE] [--no-setup]
# Makes, from the project this script is in:
#   OUTDIR/BonkBots/                    a complete installed copy: start script, launcher, engine, the game. Runs where it is.
#   OUTDIR/BonkBots-Setup-VERSION.tar.xz  that folder packed up, for a friend's first install (not with --no-setup)
#   OUTDIR/BonkBots-VERSION.zip + manifest.json (+ manifest.json.sig with a key)   what the launcher downloads for an update
# dev/release.sh calls this after its checks. Zip and not tar.xz because Godot unpacks zip by itself: the launcher then needs no other
# program, sees the whole table of contents before it writes a byte, and never has to trust a tool with links or odd paths.
set -euo pipefail

MIN_LAUNCHER=1.0.0 # the oldest launcher that can install this; raise it only when what's in manifest.json changes meaning
from=$(readlink -f "$(dirname "${BASH_SOURCE[0]}")/.."); out='' notes='' key="${XDG_CONFIG_HOME:-$HOME/.config}/bonk-bots/release-key.pem" setup=yes
while [ $# -gt 0 ]; do case $1 in --notes) notes=$(readlink -f "$2"); shift 2 ;; --key) key=$2; shift 2 ;; --no-setup) setup=; shift ;; -*) echo "I don't know $1"; exit 1 ;; *) out=$1; shift ;; esac; done
[ -n "$out" ] || { sed -n '2,8s/^# \?//p' "${BASH_SOURCE[0]}"; exit 1; }
mkdir -p "$out"; out=$(readlink -f "$out"); top=$out/BonkBots
case "$out/" in "$from"/*) echo "Choose a folder outside the project."; exit 1 ;; esac
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$from/project.godot"); engine=$(sed -n 's/^config\/features=PackedStringArray("\([0-9.]*\)".*/\1/p' "$from/project.godot")
[[ $version =~ ^(0|[1-9][0-9]{0,3})(\.(0|[1-9][0-9]{0,3})){2}(-(test|beta|rc)([0-9]{1,3})?)?$ ]] || { echo "config/version in project.godot is \"$version\". It has to look like 1.2.3 or 1.2.3-test1."; exit 1; }
for x in "$top" "$out/BonkBots-$version.zip" "$out/BonkBots-Setup-$version.tar.xz" "$out/manifest.json"; do [ ! -e "$x" ] || { echo "$x already exists. Choose an empty folder."; exit 1; }; done
godot=$HOME/.local/share/godot-$engine/godot; [ -x "$godot" ] || { echo "Godot $engine is missing: $godot"; exit 1; }
game=$top/versions/$version; mkdir -p "$game" "$top/engine/$engine"

echo "Copying $version"
# Everything git knows about, or in a plain folder everything that isn't hidden. The last lines are for people who make the game, not for those who play it.
cd "$from"
if [ -e .git ]; then list() { git ls-files -z; }; new=$(git ls-files --others --exclude-standard | head -n 5); [ -z "$new" ] || printf 'Not in git, so left out:\n%s\n' "$new"
else list() { find . -name '.?*' ! -name .gdignore -prune -o -type f -printf '%P\0'; }; fi
while IFS= read -r -d '' f; do
	case $f in dev/*|docs/*|.github/*|.git*|README.md|install.sh|update-source.txt|update-key.pub|tex/sky_day.res|*.log) continue ;; esac
	[ -f "$f" ] || continue # deleted but not committed yet
	mkdir -p "$game/$(dirname "$f")"; cp -p -- "$f" "$game/$f"
done < <(list)
[ -f "$game/launcher/run.sh" ] || { echo "launcher/ is missing from the project"; exit 1; }

echo "Letting Godot import it"
home=$(mktemp -d "$out/.home.XXXXXX"); log=$out/import.log
XDG_DATA_HOME=$home XDG_CONFIG_HOME=$home XDG_CACHE_HOME=$home timeout 600 "$godot" --headless --path "$game" --import > "$log" 2>&1 || { tail -n 20 "$log"; exit 1; }
XDG_DATA_HOME=$home XDG_CONFIG_HOME=$home XDG_CACHE_HOME=$home timeout 60 "$godot" --headless --path "$from/launcher" --script "$from/dev/licences.gd" -- "$top/engine/$engine/LICENCES.txt" >> "$log" 2>&1 || { tail -n 20 "$log"; exit 1; }
rm -rf -- "${home:?}"; rm -f -- "$log"

echo "Zip and manifest.json"
pub=; if [ -f "$key" ]; then pub=$(openssl pkey -in "$key" -pubout); fi
PUB=$pub python3 -I - "$game" "$out" "$version" "$engine" "$MIN_LAUNCHER" "$notes" <<'PY'
import hashlib, json, os, re, sys, zipfile
game, out, version, engine, low, notes = sys.argv[1:]
files = {}
for d, dirs, names in os.walk(game):
    dirs[:] = [x for x in dirs if x != '.godot']
    for n in names:
        p = os.path.relpath(os.path.join(d, n), game)
        if os.path.islink(os.path.join(d, n)): sys.exit(f'{p} is a link. Links are not allowed in a release.')
        if not re.fullmatch(r'[A-Za-z0-9_@+()#,. -]+(/[A-Za-z0-9_@+()#,. -]+){0,9}', p) or len(p) > 200 or any((s.startswith('.') and s != '.gdignore') or s.endswith('.') or s != s.strip() for s in p.split('/')) or p == 'manifest.json': sys.exit(f'{p}: the launcher would refuse this file name. Plain letters, digits, _ - . only.')
        b = open(os.path.join(d, n), 'rb').read()
        if re.search(rb'github_pat_[A-Za-z0-9_]{40,}|gh[pousr]_[A-Za-z0-9]{36}', b): sys.exit(f'{p}: there is an access key for GitHub in this file. Take it out, and out of the project, before anything is released.')
        files[p] = [len(b), hashlib.sha256(b).hexdigest()]
files = dict(sorted(files.items())); name = f'BonkBots-{version}.zip'; path = os.path.join(out, name)
with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z: # same files in, same bytes out: fixed dates and order
    for p in files:
        i = zipfile.ZipInfo(p, (2020, 1, 1, 0, 0, 0)); i.compress_type = zipfile.ZIP_DEFLATED; i.create_system = 3
        i.external_attr = (0o100755 if p.endswith('.sh') else 0o100644) << 16; z.writestr(i, open(os.path.join(game, p), 'rb').read())
raw = open(path, 'rb').read(); text = open(notes, encoding='utf-8').read().strip() if notes else ''
m = {'format': 1, 'name': 'BonkBots', 'version': version, 'engine': engine, 'min_launcher': low, 'notes': text, 'archive': {'name': name, 'size': len(raw), 'sha256': hashlib.sha256(raw).hexdigest()}}
if os.environ.get('PUB'): m['key'] = os.environ['PUB'].strip() + '\n'
m['files'] = files; t = json.dumps(m, indent=1, ensure_ascii=False) + '\n'
for f in (os.path.join(out, 'manifest.json'), os.path.join(game, 'manifest.json')): open(f, 'w', encoding='utf-8').write(t)
print(f'{len(files)} files, {sum(x[0] for x in files.values()) / 1e6:.1f} MB, zipped {len(raw) / 1e6:.1f} MB')
PY
if [ -n "$pub" ]; then openssl dgst -sha256 -sign "$key" "$out/manifest.json" | base64 -w 0 > "$out/manifest.json.sig"; echo "Signed with $key"; fi

echo "The complete copy"
cp "$godot" "$top/engine/$engine/godot"; cp bonk-bots.sh install.sh "$top/"; cp icon.svg "$top/icon.svg"; cp dev/package.txt "$top/READ ME.txt"; printf '%s\n\n' "$version" > "$top/current"
chmod +x "$top/engine/$engine/godot" "$top/bonk-bots.sh" "$top/install.sh"; [ -z "$pub" ] || printf '%s\n' "$pub" > "$top/update-key.pub"
# Where its updates come from: update-source.txt in the project, else the project's own address on GitHub, else nothing yet.
source=${BONK_SOURCE:-}; [ -n "$source" ] || [ ! -f update-source.txt ] || source=$(grep -v '^ *#' update-source.txt | grep . | head -n 1 || true)
[ -n "$source" ] || source=$(git remote get-url origin 2>/dev/null | sed -n 's/^\(https:\/\/github\.com\/\|git@github\.com:\|ssh:\/\/git@github\.com\/\)\([A-Za-z0-9-]*\/[A-Za-z0-9._-]*\)$/\2/p' || true); source=${source%.git}
{ printf '# Where Bonk Bots gets its updates: the project'\''s name on github.com, as owner/name.\n# Example (without the #):   some-person/bonk-bots\n'; [ -z "$source" ] || echo "$source"; } > "$top/update-source.txt"
echo "Updates: ${source:-no source yet, the launcher asks for it}"
if [ -n "$setup" ]; then
	echo "Packing BonkBots-Setup-$version.tar.xz, this takes a minute"
	XZ_OPT='-T0' tar -C "$out" --owner=0 --group=0 --numeric-owner --sort=name -cJf "$out/BonkBots-Setup-$version.tar.xz" BonkBots
fi
echo "Done: $out"
