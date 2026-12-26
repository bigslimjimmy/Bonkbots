#!/bin/bash
# Starts Bonk Bots, from Steam or from the desktop. In an installed copy it opens the launcher of the current version
# (--play goes straight to the game); in the source folder it just starts the game.
# Kept small on purpose: updates replace everything else, and this is what finds a version that works.
set -euo pipefail

good() { [[ $1 =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-z]+[0-9]*)?(\+r[0-9]+)?$ ]] && [ -f "$root/versions/$1/project.godot" ] && [ -f "$root/versions/$1/manifest.json" ] && [ -f "$root/versions/$1/launcher/run.sh" ]; }
note() { echo "$1" >&2; { mkdir -p "$root/state" && echo "$(date '+%F %T')  $1" >> "$root/state/log.txt"; } 2>/dev/null || true; }
sorry() { note "$1"; [ -t 2 ] || [ -n "${BONK_QUIET:-}" ] || kdialog --title "Bonk Bots" --error "$1" 2>/dev/null || zenity --error --text="$1" 2>/dev/null || true; exit 1; } # nobody sees a terminal in Game Mode
# The file `current` has two lines, the version to play and the way back. Written beside it and renamed: always the old one or the new one.
point() { { printf '%s\n%s\n' "$1" "$2" > "$root/current.new" && mv -f "$root/current.new" "$root/current"; } 2>/dev/null || note "Couldn't write $root/current."; }

main() {
	local cur prev v x code child fell=''
	root=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
	[ -d "$root/versions" ] || exec bash "$root/launcher/run.sh" --source "$root" "$@"
	while :; do
		cur='' prev='' v=''
		{ read -r cur || true; read -r prev || true; } 2>/dev/null < "$root/current" || true
		if good "$cur"; then v=$cur; elif good "$prev"; then v=$prev; else
			while read -r x; do if good "$x"; then v=$x; break; fi; done < <(ls -1 "$root/versions" | sort -rV)
		fi
		[ -n "$v" ] || sorry "There's no complete copy of the game in $root. Run install.sh from the BonkBots package again. Your progress is kept somewhere else and is safe."
		[ "$prev" != "$v" ] && good "$prev" || prev=''
		if [ "$v" != "$cur" ]; then note "Version \"$cur\" isn't complete. Using $v."; point "$v" "$prev"; fi

		code=0; bash "$root/versions/$v/launcher/run.sh" "$root" "$v" "$@" & child=$!
		trap 'kill -TERM "$child" 2>/dev/null; wait "$child"; exit 0' TERM INT HUP
		wait "$child" || code=$?; trap - TERM INT HUP
		if [ "$code" = 0 ]; then exit 0; elif [ "$code" = 42 ]; then continue; fi # 42: a different version is current now
		[[ $code != 1 || " $* " != *" --cli="* ]] || exit 1

		# This version can't start its launcher or its game. Take the one before it, once; its launcher tells the player.
		[ -z "$fell" ] && [ -n "$prev" ] || sorry "Version $v doesn't start (code $code). The details are in $root/state/launcher.log."
		fell=yes; note "Version $v doesn't start here (code $code). Going back to $prev."; echo "$v" 2>/dev/null > "$root/state/broken" || true; point "$prev" "$v"
		rm -f "$root/state/launcher-tries" "$root/state/last-run" # the other version starts with a clean sheet
	done
}

main "$@"; exit $?
