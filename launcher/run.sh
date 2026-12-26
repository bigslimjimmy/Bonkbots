#!/bin/bash
# launcher/run.sh ROOT VERSION [--play] [--cli=...] [game arguments]   one turn: launcher, then the game, then the launcher again if the game fell over.
# launcher/run.sh --source FOLDER [game arguments]                     just the game, from the source folder.
# Called by bonk-bots.sh. Ends with 0 = done, 42 = look again which version is current, 43 = nothing in this version starts.
# The launcher answers with 10 = play, 0 = quit, 42 = a different version is current now. Anything else means it broke: then the game starts anyway.
set -euo pipefail

# The Godot this version was made for: in the package, next to the start script, or in the home folder. launcher/work.gd looks in the same places.
engine() {
	local want x
	want=$(sed -n 's/^config\/features=PackedStringArray("\([0-9]*\.[0-9]*\)".*/\1/p' "$2/project.godot" | head -n 1)
	for x in "$1/engine/$want/godot" "$1/godot" "$HOME/.local/share/godot-$want/godot"; do
		[ -f "$x" ] || continue
		[ -x "$x" ] || chmod +x "$x" 2>/dev/null || continue
		[ "$x" != "$1/godot" ] || [[ $("$x" --version 2>/dev/null) == "$want".* ]] || continue
		echo "$x"; return 0
	done
	echo "Godot $want is missing. It belongs in $1/engine/$want/godot or in ~/.local/share/godot-$want/godot." >&2; return 1
}

child=
stop() { trap - TERM INT HUP; [ -z "$child" ] || { kill -TERM "$child" 2>/dev/null; wait "$child"; } || true; exit 0; }
run() { code=0; "$@" & child=$!; wait "$child" || code=$?; child=; } # in the background, so that Steam's "exit game" reaches us at once
number() { local n=; read -r n 2>/dev/null < "$1" || true; [[ $n =~ ^[0-9]{1,6}$ ]] && echo "$n" || echo 0; }

launcher() { # sets code; 10 when the launcher didn't come up, so that it never stands between the player and the game
	local tries dog; tries=$(number "$state/launcher-tries"); up=yes
	if [ "$tries" -ge 2 ]; then rm -f "$state/launcher-tries"; echo "The launcher didn't come up twice. Skipping it this time."; up=no; code=10; return 0; fi
	echo $((tries + 1)) 2>/dev/null > "$state/launcher-tries" || true
	rm -f "$state/launcher-hung"; "$godot" --path "$dir/launcher" -- "$@" > "$state/launcher.log" 2>&1 & child=$!
	# It deletes launcher-tries once it has drawn a picture. Still there after a while: it hangs.
	( for ((i = 0; i < ${BONK_PATIENCE:-25}; i++)); do sleep 1; [ -e "$state/launcher-tries" ] || exit 0; done; : > "$state/launcher-hung"; kill -KILL "$child" 2>/dev/null ) 9>&- & dog=$!
	code=0; wait "$child" || code=$?; child=; kill "$dog" 2>/dev/null || true
	if [ -e "$state/launcher-hung" ]; then code=hung; elif [ "$code" = 0 ] && [ -e "$state/launcher-tries" ]; then code=blank; fi
	case $code in 0|10|42) ;; 130|137|143) code=0 ;; # closed from outside
		*) echo "The launcher broke ($code, see $state/launcher.log). Starting the game without it."; up=no; code=10 ;; esac
}

if [ "${1:-}" = --source ]; then
	dir=$2; shift 2; godot=$(engine "$dir" "$dir") || exit 1
	exec "$godot" --path "$dir" "$@"
fi

root=$1 version=$2; shift 2; dir=$root/versions/$version; state=$root/state; busy=; up=yes; code=0; play=; flags=()
while [ $# -gt 0 ]; do case $1 in --play) play=yes; shift ;; --cli=*|--hub=*|--hub-cert=*|--hub-quiet=*|--hold=*) flags+=("$1"); shift ;; *) break ;; esac; done
godot=$(engine "$root" "$dir") || exit 43
mkdir -p "$state" 2>/dev/null || true
if ! { : >> "$state/lock"; } 2>/dev/null; then state=$(mktemp -d); busy=locked # a folder we can't write in: play from a throwaway one
else exec 9>> "$state/lock"; flock -n 9 || busy=yes; fi
trap stop TERM INT HUP
export BONK_ROOT=$root BONK_VERSION=$version BONK_BUSY=$busy BONK_STATE=$state

if [[ " ${flags[*]-} " == *" --cli="* ]]; then # for the terminal and the tests: bonk-bots.sh --cli=check|update|back|verify|status|source=owner/name
	run "$godot" --headless --path "$dir/launcher" -- "${flags[@]}"; [ "$code" -le 1 ] || code=1; exit "$code"
fi

while :; do
	if [ -z "$play" ]; then
		launcher ${flags[@]+"${flags[@]}"}
		[ "$code" = 10 ] || exit "$code"
	else up=no; fi
	play=; began=$SECONDS
	run "$godot" --path "$dir" "$@"; secs=$((SECONDS - began))
	# 0 is a normal goodbye, unless it came before anyone could have reached the Quit button. 130, 137, 143: somebody closed it from outside.
	case $code in 130|137|143) exit 0 ;; 0) if [ "$secs" -ge 4 ]; then rm -f "$state/last-run"; exit 0; fi ;; esac
	falls=0; if [ -f "$state/last-run" ]; then read -r v _ _ falls < "$state/last-run" || true; [ "${v:-}" = "$version" ] && [[ ${falls:-} =~ ^[0-9]{1,4}$ ]] || falls=0; fi
	if [ "$secs" -lt 30 ]; then falls=$((falls + 1)); else falls=0; fi
	echo "$version $code $secs $falls" 2>/dev/null > "$state/last-run" || true
	echo "The game ended by itself after $secs seconds (code $code)."
	[ "$up" = yes ] || [ "$falls" -lt 2 ] || exit 43 # no launcher to ask, and the game doesn't start either
done
