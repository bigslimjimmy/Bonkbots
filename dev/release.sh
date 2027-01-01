#!/bin/bash
# dev/release.sh VERSION [--notes FILE] [--out DIR] [--key FILE]
#   Builds everything a GitHub release needs into DIR (normally ~/BonkBots-releases/VERSION) and says what to do with it.
#   It uploads nothing and pushes nothing: every version goes out only after whoever owns the game has said yes to that version. Notes: a text file with what's new; without it, docs/notes/VERSION.txt or the list of commits.
# dev/release.sh --make-key
#   Makes a private key, once. From then on releases are signed, and copies of the game only take updates signed by it.
set -euo pipefail

stop() { printf '\n%s\n' "$1" >&2; exit 1; }
from=$(readlink -f "$(dirname "${BASH_SOURCE[0]}")/.."); keys=${XDG_CONFIG_HOME:-$HOME/.config}/bonk-bots; key=$keys/release-key.pem; version='' notes='' out=''
while [ $# -gt 0 ]; do case $1 in
	--make-key)
		[ ! -e "$key" ] || stop "There's already a key: $key"
		mkdir -p "$keys"; chmod 700 "$keys"; (umask 077; openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out "$key" 2>/dev/null)
		echo "Made $key"; echo "Copy it to a USB stick now and show it to nobody. If you lose it, friends need a fresh BonkBots-Setup from you."; exit 0 ;;
	--notes) [ -f "${2:-}" ] || stop "There's no file ${2:-}."; notes=$(readlink -f "$2"); shift 2 ;;
	--out) out=$(readlink -m -- "$2"); shift 2 ;;
	--key) [ -f "${2:-}" ] || stop "There's no key at ${2:-}."; key=$(readlink -f "$2"); shift 2 ;;
	-*) stop "I don't know $1" ;; *) version=${1#v}; shift ;; esac; done
[ -n "$version" ] || { sed -n '2,6s/^# \?//p' "${BASH_SOURCE[0]}"; exit 1; }
cd "$from"; out=${out:-$HOME/BonkBots-releases/$version}; tag=v$version

# ---- is this really what you want to release?
[[ $version =~ ^(0|[1-9][0-9]{0,3})(\.(0|[1-9][0-9]{0,3})){2}(-(test|beta|rc)([0-9]{1,3})?)?$ ]] || stop "\"$version\" isn't a version. It looks like 0.7.0, or 0.7.0-test1 for a test version."
inside=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
[ "$inside" = "$version" ] || stop "The game says it's $inside, not $version. Change config/version in project.godot, commit it, and try again."
[ "$(git rev-parse --show-toplevel 2>/dev/null)" = "$from" ] || stop "This folder isn't a git project. A release is always made from committed files."
[ -z "$(git status --porcelain)" ] || { git status --short | head -n 20; stop "There are changes that aren't committed (above). Commit them or undo them, then try again."; }
if at=$(git rev-parse -q --verify "refs/tags/$tag^{commit}"); then [ "$at" = "$(git rev-parse HEAD)" ] || stop "$tag was already made from another commit. Take the next number."; fi
case "$out/" in "$from"/*) stop "$out is inside the project. Choose a folder outside it with --out." ;; esac
[ ! -d "$out" ] || [ -z "$(ls -A -- "$out")" ] || stop "$out already has something in it. Delete it or choose another with --out."
big=$(git ls-files -z | xargs -0 -r stat -c '%s %n' -- | awk '$1 > 99000000'); [ -z "$big" ] || stop "GitHub takes no files over 100 MB: $big"
before=$(git describe --tags --abbrev=0 --match 'v[0-9]*' --exclude "$tag" 2>/dev/null || true)
if [ -n "$before" ] && [ -f src/net.gd ]; then
	proto() { sed -n 's/^const VERSION := \([0-9]*\).*/\1/p'; }
	if [ "$(git show "$before:src/net.gd" 2>/dev/null | proto)" = "$(proto < src/net.gd)" ] && ! git diff --quiet "$before" -- src/net.gd src/link.gd src/arena.gd src/defs.gd; then
		echo "Note: weapons, arenas or messages changed since $before, but VERSION in src/net.gd is still the same."; echo "      If $before and $version can't play together, raise it, commit and start again."
	fi
fi

# ---- the game's own checks, on a clean copy of exactly what's committed
mkdir -p "$out"; work=$(mktemp -d "$out/.work.XXXXXX"); trap 'rm -rf -- "${work:?}"' EXIT
engine=$(sed -n 's/^config\/features=PackedStringArray("\([0-9.]*\)".*/\1/p' project.godot); godot=$HOME/.local/share/godot-$engine/godot; [ -x "$godot" ] || stop "Godot $engine is missing: $godot"
mkdir "$work/project" "$work/home"; git archive HEAD | tar -x -C "$work/project"
if [ -z "$notes" ]; then
	notes=$work/notes.txt
	if [ -f "docs/notes/$version.txt" ]; then cp "docs/notes/$version.txt" "$notes"; else git log --no-merges --format='- %s' ${before:+"$before..HEAD"} | head -n 40 > "$notes"; echo "No --notes: using the list of commits."; fi
fi
quiet() { XDG_DATA_HOME=$work/home XDG_CONFIG_HOME=$work/home XDG_CACHE_HOME=$work/home "$@"; }
echo "Checking the scripts"
quiet timeout 600 "$godot" --headless --path "$work/project" --import > "$work/log" 2>&1 || { tail -n 20 "$work/log"; stop "Godot can't import the project."; }
quiet bash "$work/project/dev/check.sh" > "$work/log" 2>&1 || true; grep -qx "all scripts parse" "$work/log" || { cat "$work/log"; stop "Some scripts have mistakes (above). No release."; }
for f in "$work"/project/launcher/*.gd; do bad=$(quiet timeout 60 "$godot" --headless --path "$work/project/launcher" --check-only --script "res://$(basename "$f")" 2>&1 | grep -A 1 "Parse Error" || true); [ -z "$bad" ] || stop "launcher/$(basename "$f"): $bad"; done
for f in "$work/project/bonk-bots.sh" "$work/project/install.sh" "$work/project/launcher/run.sh"; do bash -n "$f" || stop "$(basename "$f") has a mistake."; done
echo "Running the game's tests, this takes a minute or two"
quiet timeout 1500 "$godot" --headless --fixed-fps 120 --path "$work/project" -- --test > "$work/log" 2>&1 || true
grep -qE "^RESULT [0-9]+ checks, 0 failed" "$work/log" || { grep -iE "fail|error" "$work/log" | head -n 30; tail -n 3 "$work/log"; stop "The game's own tests don't all pass. No release."; }
! grep -A 1 "SHADER ERROR" "$work/log" || stop "A shader has a mistake (above). No release."
grep -E "^RESULT [0-9]+ checks" "$work/log"

# ---- build
if [ -z "${BONK_SOURCE:-}" ]; then BONK_SOURCE=$(git remote get-url origin 2>/dev/null | sed -n 's/^\(https:\/\/github\.com\/\|git@github\.com:\|ssh:\/\/git@github\.com\/\)\([A-Za-z0-9-]*\/[A-Za-z0-9._-]*\)$/\2/p' || true); export BONK_SOURCE=${BONK_SOURCE%.git}; fi
rm -rf -- "${work:?}/project"/.godot; bash "$work/project/dev/package.sh" "$out" --notes "$notes" --key "$key"
cp "$notes" "$out/notes.txt"; rm -rf -- "${out:?}/BonkBots" # the packed Setup holds the same
assets=("BonkBots-$version.zip" manifest.json); [ ! -f "$out/manifest.json.sig" ] || assets+=(manifest.json.sig); assets+=("BonkBots-Setup-$version.tar.xz")
repo=${BONK_SOURCE:-YOUR-NAME/bonk-bots}; pre=; [[ $version != *-* ]] || pre=yes

cat <<T

$version is ready in $out:
$(cd "$out" && ls -1sh -- "${assets[@]}" notes.txt | sed 's/^/  /')

Nothing has been uploaded. What to do now:

$( [ -n "$BONK_SOURCE" ] || cat <<N
First time only
  1. On https://github.com/new make a project, for example "bonk-bots". Add no files there.
     Private works too. Then every copy of the game needs an access key, because GitHub shows a private project to nobody else:
       https://github.com/settings/personal-access-tokens/new  ->  Only select repositories: this one.  Contents: Read-only. Nothing else.
     Give the key to your friends yourself: OPTIONS, Access key, or a file access-key.txt next to bonk-bots.sh. Never put it into the project.
     Whoever has that key can read everything in the project, so give it only to people you'd show it to.
  2. In a terminal, in $from:
       git remote add origin https://github.com/$repo.git
       git push -u origin HEAD:main
  3. Run this script again afterwards into a new folder, so that the Setup package knows where updates come from.
     (Or type the project's name into the launcher on each Deck: OPTIONS, Update source.)

N
)
The release, on the website
  1. Open https://github.com/$repo/releases/new
  2. "Select tag": type $tag and choose "Create new tag on publish". The commit you're on has to be pushed first: git push
  3. Title: $version. Text: paste notes.txt.
  4. Drag these files into the box "Attach binaries" and wait until all of them are there:
$(printf '       %s\n' "${assets[@]}")
  5. $( [ -n "$pre" ] && echo 'Tick "Set as a pre-release": this is a test version.' || echo 'Leave "Set as the latest release" ticked.')
  6. Publish release. Launchers find it within ten minutes, or at once with "Look for updates".

Or, with the gh program
  cd "$from" && git tag $tag && git push origin HEAD $tag
  cd "$out" && gh release create $tag --repo $repo --verify-tag${pre:+ --prerelease} --title "$version" --notes-file notes.txt $(printf '"%s" ' "${assets[@]}")
T
