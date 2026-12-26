#!/bin/bash
# install.sh [FOLDER]   sets up Bonk Bots in ~/Games/BonkBots, or in FOLDER: a copy that updates itself, and an entry in the start menu.
# install.sh --here     leaves everything where it is and only makes the entry.
# Run it from the unpacked BonkBots package, or from the project's source folder (then it makes the package first).
# Running it again is fine: it repairs the copy and keeps the settings. Your progress lives elsewhere and isn't touched.
# It doesn't need a password, changes nothing in Steam and nothing outside the folder but that one menu entry.
set -euo pipefail

say() { printf '%s\n' "$1"; [ -t 1 ] || [ -n "${BONK_QUIET:-}" ] || kdialog --title "Bonk Bots" --msgbox "$1" 2>/dev/null || zenity --info --no-markup --text="$1" 2>/dev/null || true; }
fail() { say "$1"; exit 1; }
good() { [[ $1 =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-z]+[0-9]*)?(\+r[0-9]+)?$ ]] && [ -f "$2/versions/$1/project.godot" ] && [ -f "$2/versions/$1/manifest.json" ]; }
line() { sed -n "$2p" "$1/current" 2>/dev/null || true; }
put() { cp -f -- "$1" "$2.new" && mv -f -- "$2.new" "$2"; } # beside it, then renamed over it
newer() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "${1/-/~}" "${2/-/~}" | sort -V | tail -n 1)" = "${1/-/~}" ]; } # 0.7.0-test1 comes before 0.7.0

[ "$(id -u)" != 0 ] || fail "Please run this as yourself, without sudo. Otherwise the game ends up in the wrong place."
here=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")"); from=$here; made=
trap '[ -z "$made" ] || rm -rf -- "${made:?}"' EXIT
if [ ! -d "$here/versions" ]; then
	[ -f "$here/project.godot" ] && [ -f "$here/dev/package.sh" ] || fail "install.sh has to stay in the BonkBots folder it came with."
	[ "${1:-}" != --here ] || fail "This is the source folder. Give me another folder to set the game up in, or none for ~/Games/BonkBots."
	mkdir -p "$HOME/.cache"; made=$(mktemp -d "$HOME/.cache/bonk-bots-setup.XXXXXX"); bash "$here/dev/package.sh" "$made" --no-setup; from=$made/BonkBots
fi
to=$HOME/Games/BonkBots; case ${1:-} in --here) to=$from ;; '') ;; *) to=$(readlink -m -- "$1") ;; esac
case $to in "$HOME"|/|*$'\n'*) fail "That folder can't be used. Take a new one, for example $HOME/Games/BonkBots." ;; esac
version=$(line "$from" 1); good "$version" "$from" || fail "This package isn't complete. Unpack it again, all of it."

if [ "$to" != "$from" ]; then
	if [ -d "$to" ] && [ ! -d "$to/versions" ] && [ -n "$(ls -A -- "$to")" ]; then fail "$to already has something else in it. Choose another folder: install.sh FOLDER"; fi
	mkdir -p "$to/versions" "$to/state" || fail "$to can't be made."
	exec 9>> "$to/state/lock"; flock -n 9 || fail "Bonk Bots is running. Close it and try again."
	need=$(du -sk -- "$from" | cut -f 1); free=$(df -Pk -- "$to" | awk 'NR == 2 { print $4 }'); [ "$free" -gt $((need + 60000)) ] || fail "Not enough room: this needs $(((need + 60000) / 1000)) MB in $to, and there's $((free / 1000)) MB."
	echo "Copying to $to"
	for e in "$from"/engine/*/; do e=$(basename "$e"); mkdir -p "$to/engine/$e"; for f in "$from/engine/$e"/*; do cmp -s -- "$f" "$to/engine/$e/$(basename "$f")" || put "$f" "$to/engine/$e/$(basename "$f")"; done; done
	cur=$(line "$to" 1); prev=$(line "$to" 2); good "$cur" "$to" || cur=; good "$prev" "$to" || prev=
	if [ -n "$cur" ] && newer "${cur%%+*}" "$version"; then echo "There's already a newer version here ($cur). It stays."
	else
		name=$version; n=2; while [ -e "$to/versions/$name" ]; do name=$version+r$n; n=$((n + 1)); done
		tmp=$to/versions/.new-$version; rm -rf -- "${tmp:?}"; cp -a -- "$from/versions/$version" "$tmp"; sync -f "$to"; mv -- "$tmp" "$to/versions/$name"
		[ "${cur%%+*}" = "$version" ] && cur=$prev # the same version again: this is a repair, so the way back stays the older one
		printf '%s\n%s\n' "$name" "$cur" > "$to/current.new"; sync -f "$to"; mv -f -- "$to/current.new" "$to/current"
		for d in "$to"/versions/*/; do d=$(basename "$d"); if [ "$d" != "$name" ] && [ "$d" != "$cur" ] && [[ $d =~ ^[0-9][0-9a-z.+-]*$ ]]; then rm -rf -- "${to:?}/versions/${d:?}"; fi; done
	fi
	for f in bonk-bots.sh install.sh icon.svg "READ ME.txt"; do put "$from/$f" "$to/$f"; done
	if [ -f "$from/update-key.pub" ]; then put "$from/update-key.pub" "$to/update-key.pub"; fi
	if ! grep -qsv -e '^ *#' -e '^ *$' "$to/update-source.txt"; then put "$from/update-source.txt" "$to/update-source.txt"; fi
fi
chmod +x "$to/bonk-bots.sh" "$to"/engine/*/godot

# The start menu entry. If there's already one for another copy, that one is left alone.
apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications; entry=$apps/bonk-bots.desktop; name="Bonk Bots"; mkdir -p "$apps"
quoted=$(printf '%s' "$to/bonk-bots.sh" | sed 's/[\\"`$]/\\\\&/g; s/%/%%/g')
if [ -f "$entry" ] && ! grep -qF -- "$quoted" "$entry"; then entry=$apps/bonk-bots-updating.desktop; name="Bonk Bots (with updates)"; fi
printf '[Desktop Entry]\nType=Application\nName=%s\nComment=Robot arena shooter\nExec="%s"\nIcon=%s\nCategories=Game;\nTerminal=false\n' "$name" "$quoted" "$(printf '%s' "$to/icon.svg" | sed 's/\\/\\\\/g')" > "$entry.new"; mv -f -- "$entry.new" "$entry"

say "Bonk Bots $(line "$to" 1) is ready in $to

Start it: \"$name\" in the start menu, under Games.

Put it in Steam, for Gaming Mode:
  1. Stay in Desktop Mode. Right-click \"$name\" in the start menu and choose \"Add to Steam\".
     (Or in Steam: Games, Add a Non-Steam Game, tick \"$name\".)
  2. In Gaming Mode it's in your library under Non-Steam.
     The controls work best with the \"Gamepad with Joystick Trackpad\" template."
