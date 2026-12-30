#!/bin/bash
# dev/launchtest.sh [--out DIR] [--keep] [name ...]   tests the launcher, the start script, install.sh, package.sh and release.sh. No screen, no internet.
# A small stand-in game is packaged by the real dev/package.sh, a pretend GitHub (dev/fakehub.py) hands it out, and the real start script
# runs the real launcher. The engine in each copy is a small script: it runs the launcher without a screen and plays the game's part itself.
# With names it runs only those (see the list at the end). Writes DIR/launchtest.txt and ends with a summary; exit code 1 when something failed.
set -euo pipefail

from=$(readlink -f "$(dirname "${BASH_SOURCE[0]}")/.."); out='' keep='' only=()
while [ $# -gt 0 ]; do case $1 in --out) out=$(readlink -m -- "$2"); shift 2 ;; --keep) keep=yes; shift ;; *) only+=("$1"); shift ;; esac; done
out=${out:-${XDG_CACHE_HOME:-$HOME/.cache}/bonk-launchtest}; mkdir -p "$out"; box=$(mktemp -d "$out/box.XXXXXX"); report=$out/launchtest.txt; : > "$report"
export SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT=0xffff/0xffff # without this, whoever holds the Deck right now presses buttons in here too
unset DISPLAY WAYLAND_DISPLAY BONK_ROOT BONK_VERSION BONK_STATE BONK_BUSY BONK_SOURCE; engine=$(sed -n 's/^config\/features=PackedStringArray("\([0-9.]*\)".*/\1/p' "$from/project.godot"); real=$HOME/.local/share/godot-$engine/godot
home=$HOME; mkdir -p "$box/home/.local/share"; ln -s "$HOME/.local/share/godot-$engine" "$box/home/.local/share/godot-$engine"
export HOME=$box/home XDG_DATA_HOME=$box/home/data XDG_CONFIG_HOME=$box/home/config XDG_CACHE_HOME=$box/home/cache BONK_LAUNCHER_TEST=fakehub BONK_QUIET=1 # nothing in here touches the real home folder
hub=$box/hub; hubpid=; good=0; bad=0; failed=(); now=

log() { printf '%s\n' "$*" >> "$report"; }
ok() { if [ "$1" = 0 ]; then good=$((good + 1)); log "   ok    $2"; else bad=$((bad + 1)); failed+=("$now: $2"); log "   FAIL  $2"; printf '      FAIL %s\n' "$2"; [ ! -f "$box/said" ] || sed 's/^/         | /' "$box/said" | tail -n 12 | cut -c 1-300 | tee -a "$report" | tail -n 4; fi; }
is() { local c=0; [ "$1" = "$2" ] || c=1; ok $c "$3 (is \"$1\", should be \"$2\")"; }
has() { local c=0; grep -qF -- "$1" "$box/said" || c=1; ok $c "says: $1"; }
hasnt() { local c=0; ! grep -qF -- "$1" "$box/said" || c=1; ok $c "doesn't say: $1"; }
yes_() { local c=0; "${@:2}" || c=1; ok $c "$1"; }
no_() { local c=0; ! "${@:2}" || c=1; ok $c "$1"; }

finish() {
	[ -z "$hubpid" ] || kill "$hubpid" 2>/dev/null || true
	chmod -R u+w "$box" 2>/dev/null || true
	if [ -n "$keep" ]; then echo "Kept: $box"; else rm -rf -- "${box:?}"; fi
}
trap finish EXIT

# ---- the stand-in game and its releases
make_game() { # VERSION  makes the source project of the stand-in game
	local d=$box/src/$1; mkdir -p "$d/dev" "$d/stuff"; cp -r "$from/launcher" "$from/fonts" "$from/bonk-bots.sh" "$from/install.sh" "$from/icon.svg" "$from/icon.svg.import" "$d/"; rm -rf -- "${d:?}/launcher/.godot"
	cp "$from/dev/package.sh" "$from/dev/package.txt" "$from/dev/licences.gd" "$from/dev/release.sh" "$d/dev/"
	printf 'config_version=5\n[application]\nconfig/name="Bonk Bots stand-in"\nconfig/version="%s"\nrun/main_scene="res://main.tscn"\nconfig/features=PackedStringArray("%s", "Forward Plus")\n' "$1" "$engine" > "$d/project.godot"
	printf '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://main.gd" id="1"]\n[node name="Main" type="Node"]\nscript = ExtResource("1")\n' > "$d/main.tscn"
	printf 'extends Node\nfunc _ready() -> void:\n\tif "--test" in OS.get_cmdline_user_args(): print("RESULT 3 checks, 0 failed")\n\tget_tree().quit()\n' > "$d/main.gd"
	head -c 6000000 /dev/urandom > "$d/stuff/noise.bin"; for i in $(seq 120); do echo "$1 $i" > "$d/stuff/small $i.txt"; done; echo '0 0' > "$d/behave"
	printf '#!/bin/bash\necho "all scripts parse"\n' > "$d/dev/check.sh"; printf '# New in %s\n- A [link](https://example.com) and **bold** words\n' "$1" > "$box/src/$1.md"
}
publish() { # VERSION [test]  packages it and puts it on the pretend GitHub
	local r=$hub/releases/$1; HOME=$home bash "$box/src/$1/dev/package.sh" "$box/pk/$1" --no-setup --notes "$box/src/$1.md" --key "${KEY:-/nowhere}" > "$box/said" 2>&1 || { cat "$box/said"; echo "package.sh failed"; exit 1; }
	mkdir -p "$r"; cp "$box/pk/$1/BonkBots-$1.zip" "$box/pk/$1"/manifest.json* "$r/"; cp "$box/src/$1.md" "$r/notes.md"; [ "${2:-}" != test ] || : > "$r/test"
}
mode() { printf '%s\n' "$1" > "$hub/mode.json"; }
stock() { rm -rf -- "${hub:?}/releases"; mkdir -p "$hub/releases"; for v in "$@"; do cp -r "$box/shelf/$v" "$hub/releases/$v"; done; } # which releases exist
fresh() { # a new installed copy of 0.1.0, in a folder with an awkward name
	root="$box/Bonk Bots' copy \$1/x"; chmod -R u+w "$box/Bonk Bots' copy \$1" 2>/dev/null || true; rm -rf -- "${root:?}"; mkdir -p "$root"; cp -a "$box/base/." "$root/"; echo some-person/bonk-bots >> "$root/update-source.txt"; mode '{}'; stock 0.1.0 0.2.0; rm -f "$box/played" "$hub/requests.log"
}
engine_script() { # the stand-in engine: real Godot for the launcher and the import, a pretended game
	cat > "$1" <<T
#!/bin/bash
path=; for ((i = 1; i <= \$#; i++)); do [ "\${!i}" = --path ] && { j=\$((i + 1)); path=\${!j}; }; done
if [[ " \$* " == *" --import "* || " \$* " == *" --version "* ]]; then exec "$real" "\$@"; fi
if [[ \$path == */launcher ]]; then
	if [[ " \$* " != *" --cli="* ]]; then # each start of the launcher takes the next line of the plan; without one it only looks and leaves
		plan=\$(head -n 1 "$box/plan" 2>/dev/null); [ ! -f "$box/plan" ] || sed -i 1d "$box/plan"; a=()
		for x in "\$@"; do if [ "\$x" = -- ]; then a+=(--script "$from/dev/launchshots.gd" -- "--do=\${plan:-wait:0.6}"); else a+=("\$x"); fi; done; exec "$real" --headless "\${a[@]}" > >(tee -a "$box/screens") 2>&1
	fi
	exec "$real" --headless "\$@"
fi
read -r code secs < "\$path/behave"; echo "\$(basename "\$path") \$(date +%s%N)" >> "$box/played"; [ -z "\${QUICK:-}" ] || exit 143; sleep "\$secs"; exit "\$code"
T
	chmod +x "$1"
}
start() { timeout -k 5 "${LIMIT:-90}" bash "$root/bonk-bots.sh" --hub="$(cat "$hub/port")" --hub-cert="$hub/ca.pem" --hub-quiet=2500 "$@" > "$box/said" 2>&1; } # what a double-click does
cli() { local c=0; start "--cli=$1" || c=$?; return $c; }
screen() { rm -f "$box/screens"; printf '%s\n' "$@" > "$box/plan"; start || true; rm -f "$box/plan"; cp "$box/screens" "$box/said" 2>/dev/null || true; } # presses the buttons: one plan for each time the launcher opens
played() { tail -n 1 "$box/played" 2>/dev/null | cut -d ' ' -f 1; }
plays() { rm -f "$box/played"; QUICK=1 start --play || true; is "$(played)" "${2:-$1}" "PLAY starts ${2:-$1}"; }
current() { head -n 1 "$root/current"; }
back() { sed -n 2p "$root/current"; }
asked() { cat "$hub/requests.log" 2>/dev/null | grep -c "$1" || true; }
clean() { is "$(find "$root/versions" "$root/downloads" -mindepth 1 -maxdepth 1 \( -name '.*' -o -path '*/downloads/*' \) 2>/dev/null | wc -l)" 0 "no leftovers"; }
whole() { yes_ "every file of $(current) is right" cli verify; }

# ---- the tests
t_nosource() {
	fresh; : > "$root/update-source.txt"; yes_ "a check without a source is no error" cli check; has "No update source set yet"; plays 0.1.0; is "$(asked .)" 0 "nothing was asked on the internet"
	screen "wait:0.5 say rb wait:0.2 say"; has "[PLAY]"; has "Set the update source"; has "HOW UPDATES WORK"
}
t_sources() {
	fresh; local s
	for s in some-person/bonk-bots github.com/some-person/bonk-bots https://github.com/some-person/bonk-bots https://github.com/some-person/bonk-bots/ https://github.com/some-person/bonk-bots.git https://www.github.com/some-person/bonk-bots/releases/latest; do
		: > "$root/update-source.txt"; cli "source=$s" || true; is "$(grep -v '^#' "$root/update-source.txt")" some-person/bonk-bots "takes $s"; done
	for s in '' bonk-bots a/b/c http://github.com/a/b https://gitlab.com/a/b https://github.com.evil.example/a/b https://github.com@evil.example/a/b https://github.com:444/a/b ../../etc a/.. 'a/b?x=1' 'a b/c' '-a/b' 'a/b#c' "a/b'" 'ä/b' "$(printf 'x%.0s' {1..50})/b"; do
		no_ "refuses \"$s\"" cli "source=$s"; done
	is "$(grep -v '^#' "$root/update-source.txt")" some-person/bonk-bots "the old source is still there"
	echo "some junk here" > "$root/update-source.txt"; no_ "junk in update-source.txt is an error" cli check; has "isn't a GitHub project"; plays 0.1.0
}
t_uptodate() {
	fresh; stock 0.1.0; yes_ "check" cli check; has "You have the newest version"; is "$(asked '"/repos/.*latest"')" 1 "one question to the API"
	yes_ "check again" cli check; has "You have the newest version"; is "$(asked If-None-Match)" 1 "the second question carries the ETag"
	screen "until:newest wait:0.2 say"; has "Look for updates"; is "$(asked '"/repos/')" 2 "an answer from a moment ago is used again at start"
	is "$(python3 -I -c 'import json, sys; print(sorted({k for l in open(sys.argv[1]) for k in json.loads(l)["head"]} - {"Host", "Accept", "If-None-Match", "X-GitHub-Api-Version", "Range"}), {json.loads(l)["head"]["User-Agent"] for l in open(sys.argv[1])})' "$hub/requests.log")" "['User-Agent'] {'BonkBotsLauncher'}" "nothing about the player is sent"
	stock 0.0.9; rm -f "$root/state/github.json"; yes_ "an older release is no update" cli update; has "newer than the newest release"; is "$(current)" 0.1.0 "still on 0.1.0"
}
t_update() {
	fresh; yes_ "update" cli update; is "$(current)" 0.2.0 "0.2.0 is current"; is "$(back)" 0.1.0 "0.1.0 is the way back"; whole; clean; plays 0.2.0
	yes_ "scripts can be run" test -x "$root/versions/0.2.0/bonk-bots.sh"; no_ "other files can't" test -x "$root/versions/0.2.0/project.godot"
	yes_ "imported" test -f "$root/versions/0.2.0/.godot/global_script_class_cache.cfg"; no_ "no throwaway home left" test -e "$root/versions/0.2.0/.godot/home"
	is "$(find "$HOME" -path '*app_userdata*' -name '*stand-in*' | wc -l)" 0 "the game's own user folder was never touched"
	is "$(diff -rq "$box/src/0.2.0" "$root/versions/0.2.0" | grep -vE ': (dev|install.sh|\.godot|manifest.json|main.gd.uid)$' || true)" "" "the files are the ones that were released"
	stock 0.1.0 0.2.0 0.3.0; yes_ "and the next one" cli update; is "$(ls "$root/versions" | tr '\n' ' ')" "0.2.0 0.3.0 " "the oldest version is gone, two stay"
}
t_screen() { # the same by pressing buttons, with the keyboard on the screen
	fresh; : > "$root/update-source.txt"
	screen "wait:0.5 down a wait:0.2 say type:some-person/bonk-bots say start until:is_out say a wait:25" "wait:0.5 say"; has "UPDATE SOURCE"; has "github.com/some-person/bonk-bots_"; has "0.2.0 is out"; has "UPDATE TO 0.2.0"; has "SCREEN Updated to 0.2.0"; is "$(current)" 0.2.0 "0.2.0 is current"
	screen "wait:0.5 rb*2 wait:0.2 say lb wait:0.2 down a wait:25"; has "[Update source]"; has "SCREEN You're on 0.1.0 now"; is "$(current)" 0.1.0 "back on 0.1.0 with the option"
	screen "wait:0.5 lb wait:0.2 down*3 a wait:0.5 say b wait:0.2 say"; has "Test versions too"; has "[PLAY]"
	echo '0 5' > "$root/versions/0.1.0/behave"; rm -f "$box/played"; screen "wait:0.5 a wait:25"; is "$(played)" 0.1.0 "PLAY plays"; is "$(wc -l < "$box/played")" 1 "just once, and a normal goodbye ends it"
}
t_never_in_the_way() { # PLAY while GitHub doesn't answer
	fresh; mode '{"api": "silent"}'; echo '0 5' > "$root/versions/0.1.0/behave"; local t; t=$(date +%s%N); screen "wait:0.3 say a wait:25"; has "Looking for updates"; t=$((($(tail -n 1 "$box/played" | cut -d ' ' -f 2) - t) / 1000000))
	yes_ "the game started $t ms after the double-click, with a check hanging" test "$t" -lt 3000
}
t_resume() {
	fresh; mode '{"cut": [2000000, 2]}'; yes_ "two cuts are bridged" cli update; is "$(asked 'release-assets.*"Range": "bytes=')" 2 "picked up where it stopped, twice"; is "$(current)" 0.2.0 "0.2.0 is current"; whole
	fresh; mode '{"cut": [1000000, 9]}'; no_ "a line that keeps breaking" cli update; has "The connection broke off"; is "$(current)" 0.1.0 "still on 0.1.0"; plays 0.1.0; yes_ "what arrived is kept" test -n "$(find "$root/downloads" -name '*.part' -size +1M)"
	rm -f "$hub/requests.log"; mode '{}'; yes_ "carries on later" cli update; yes_ "from where it was" grep -q '"Range": "bytes=[1-9]' "$hub/requests.log"; whole; clean
	fresh; mode '{"cut": [2000000, 1], "dl": "norange"}'; yes_ "a server that starts from the beginning again" cli update; whole
	fresh; mkdir -p "$root/downloads"; head -c 3000000 /dev/urandom > "$root/downloads/0.2.0-$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["archive"]["sha256"][:12])' "$hub/releases/0.2.0/manifest.json").zip.part"; yes_ "a rotten beginning is noticed and fetched again" cli update; is "$(current)" 0.2.0 "0.2.0 is current"; whole
}
t_hash() {
	fresh; mode '{"dl": "flip"}'; no_ "one flipped bit" cli update; has "isn't what the release says"; is "$(current)" 0.1.0 "still on 0.1.0"; clean; plays 0.1.0
	fresh; mode '{"dl": "long"}'; no_ "more than announced" cli update; has "More arrived than the release says"; clean; is "$(current)" 0.1.0 "still on 0.1.0"
}
evil() { # NAME  makes release 0.2.0 dishonest; the archive's own hash in manifest.json always fits
	python3 -I - "$box/shelf/0.2.0" "$hub/releases/0.2.0" "$1" <<'PY'
import hashlib, io, json, os, struct, sys, warnings, zipfile
warnings.simplefilter("ignore")
src, dst, how = sys.argv[1:]; m = json.load(open(src + '/manifest.json')); raw = open(src + '/BonkBots-0.2.0.zip', 'rb').read(); f = m['files']; h = hashlib.sha256(b'evil').hexdigest()
def add(name, data=b'evil', mode=0o100644, listed=None):
    global raw
    b = io.BytesIO(raw); z = zipfile.ZipFile(b, 'a', zipfile.ZIP_DEFLATED); i = zipfile.ZipInfo(name); i.create_system = 3; i.external_attr = mode << 16; i.compress_type = zipfile.ZIP_DEFLATED; z.writestr(i, data); z.close(); raw = b.getvalue()
    if listed: f[listed] = [len(data), hashlib.sha256(data).hexdigest()]
if how == 'cut': raw = raw[:len(raw) // 2]
if how == 'up': add('../../../evil.txt', listed='../../../evil.txt')
if how == 'up-hidden': add('../../../evil.txt')
if how == 'up-inside': add('src/../../../evil.txt', listed='src/../../../evil.txt')
if how == 'absolute': add('/tmp/bonk-evil.txt', listed='/tmp/bonk-evil.txt')
if how == 'backslash': add('..\\evil.txt', listed='..\\evil.txt')
if how == 'hidden': add('.godot/evil.cfg', listed='.godot/evil.cfg')
if how == 'link': add('stuff/evil', b'/etc/passwd', 0o120777, 'stuff/evil')
if how == 'folderlink': add('stuff/evil', b'/tmp', 0o120777, 'stuff/evil'); add('stuff/evil/evil.txt', listed='stuff/evil/evil.txt')
if how == 'device': add('stuff/evil', b'', 0o020666, 'stuff/evil')
if how == 'extra': add('stuff/evil.txt')
if how == 'missing': f['stuff/evil.txt'] = [4, h]
if how == 'twice': add('main.gd')
if how == 'swapped': f['main.gd'][1] = h
if how == 'bomb': add('stuff/bomb', bytes(600 << 20)); f['stuff/bomb'] = [10, h]
if how == 'huge': f['stuff/huge'] = [1 << 30, h]; f['stuff/huge2'] = [1 << 30, h]; f['stuff/huge3'] = [1 << 30, h]; f['stuff/huge4'] = [1 << 30, h]; f['stuff/huge5'] = [1 << 30, h]
if how == 'lying': # the table of contents claims 3 GB for a small file, and so does the list
    at = raw.rfind(b'PK\x01\x02'); raw = raw[:at + 24] + struct.pack('<I', 3 << 30) + raw[at + 28:]
if how == 'locked':
    at = raw.rfind(b'PK\x01\x02'); raw = raw[:at + 8] + struct.pack('<H', 1) + raw[at + 10:]
if how == 'negative': f['main.gd'][0] = -5
if how == 'words': f['main.gd'][0] = 'many'
if how == 'nolauncher': del f['launcher/run.sh']
if how == 'other': m['version'] = '0.9.0'; m['archive']['name'] = 'BonkBots-0.9.0.zip'
if how == 'format': m['format'] = 2
if how == 'launcher': m['min_launcher'] = '9.0.0'
if how == 'engine': m['engine'] = '9.9'
m['archive'].update(size=len(raw), sha256=hashlib.sha256(raw).hexdigest()); open(dst + '/BonkBots-0.2.0.zip', 'wb').write(raw); open(dst + '/manifest.json', 'w').write('{"format": 1,' if how == 'half' else json.dumps(m))
PY
}
t_evil() {
	local e
	for e in cut up up-hidden up-inside absolute backslash hidden link folderlink device extra missing twice swapped bomb huge lying locked negative words nolauncher other half; do
		fresh; evil "$e"; no_ "refuses: $e" cli update; is "$(current)$(back)" 0.1.0 "still on 0.1.0"; log "         $(grep -E '^(force|install): ' "$box/said" | tail -n 1)"; hasnt "Something went wrong"
		is "$(find "$box" /tmp -maxdepth 6 \( -name '*evil*' -o -name bomb \) -not -path '*/hub/*' 2>/dev/null | wc -l)" 0 "nothing of it is anywhere"; is "$(ls "$root/versions")" 0.1.0 "no second version"
	done; clean; plays 0.1.0
	fresh; evil format; no_ "made for a later launcher" cli update; has "needs a newer launcher"
	fresh; evil launcher; no_ "needs a later launcher" cli update; has "0.2.0 needs a newer launcher"; has "BonkBots-Setup"; plays 0.1.0
	fresh; evil engine; no_ "needs another engine" cli update; has "needs Godot 9.9"
}
t_server() {
	local a w
	while IFS='|' read -r a w; do fresh; mode "$a"; no_ "$a" cli update; has "$w"; hasnt "Something went wrong"; is "$(current)" 0.1.0 "still on 0.1.0"; done <<'T'
{"api": "error"}|GitHub has a problem of its own right now (error 502)
{"api": "garbage"}|GitHub's answer made no sense
{"api": "huge"}|GitHub's answer made no sense
{"api": "nowhere"}|There's no public project at github.com/some-person/bonk-bots
{"api": "elsewhere"}|isn't complete
{"api": "plain"}|isn't complete
{"api": "badtag"}|is called "spring-party"
{"api": "nolist"}|manifest.json is missing
{"api": "silent"}|The connection went quiet
{"dl": "error"}|error 503
{"dl": "silent"}|The connection went quiet
T
	plays 0.1.0; fresh; stock; yes_ "no release yet is no error" cli check; has "no finished release yet"
	fresh; local p; p=$(cat "$hub/port"); echo 9 > "$hub/port"; no_ "nobody answers" cli check; has "GitHub can't be reached. Are you online?"; plays 0.1.0; echo "$p" > "$hub/port"
	fresh; no_ "a certificate from a stranger" timeout 60 bash "$root/bonk-bots.sh" --hub="$p" --cli=check; timeout 60 bash "$root/bonk-bots.sh" --hub="$p" --cli=check > "$box/said" 2>&1 || true; has "isn't secure"
	fresh; BONK_LAUNCHER_TEST='' timeout 60 bash "$root/bonk-bots.sh" --hub="$p" --hub-cert="$hub/ca.pem" --cli=status > "$box/said" 2>&1; is "$(asked .)" 0 "without the test variable the pretend GitHub isn't used"
}
t_private() { # a project that only opens with a key
	local k=github_pat_11TESTtest0123456789_abcdefGHIJKLMNOP o='{"private": "github_pat_11TESTtest0123456789_abcdefGHIJKLMNOP"}'
	fresh; mode "$o"; no_ "without a key there's nothing to see" cli check; has "needs an access key"; plays 0.1.0; screen "until:needs_an_access_key say"; has "Enter the access key"
	echo "hello there" > "$root/access-key.txt"; no_ "something else isn't a key" cli check; yes_ "and that file is left alone" test -f "$root/access-key.txt"; no_ "nothing was saved" test -e "$root/state/access-key"
	echo "$k" > "$root/access-key.txt"; yes_ "a file beside the start script is taken in" cli update; is "$(current)" 0.2.0 "0.2.0 is current"; whole; no_ "the file is gone" test -e "$root/access-key.txt"; is "$(stat -c %a "$root/state/access-key")" 600 "the key is for its owner only"
	is "$(python3 -I -c 'import json, sys; print(sorted({(j["host"], "Authorization" in j["head"]) for j in map(json.loads, open(sys.argv[1])) if j["host"] != "api.github.com"}))' "$hub/requests.log")" "[('release-assets.githubusercontent.com', False)]" "the key was shown to api.github.com and to nobody else"
	is "$(grep -rlF "$k" "$root" "$box/said" "$box/screens" 2>/dev/null | sed 's/.*\///')" access-key "and it's written down in one place"; cli status || true; has "access key saved"; hasnt "$k"
	mode '{"private": "github_pat_anotheranotheranother"}'; no_ "a key that has run out" cli check; has "doesn't take this copy's access key any more"; plays 0.2.0
	mode '{"private": "'$k'", "api": "forbidden"}'; no_ "a key with too few rights" cli check; has "isn't allowed to read"; mode "$o"; yes_ "back in" cli check; yes_ "another project" cli source=some-person/other; no_ "the key went with the old one" test -e "$root/state/access-key"
	fresh; mode "$o"; screen "until:needs_an_access_key rb wait:0.2 a wait:0.2 say type:$k say start until:is_out say a wait:25" "wait:0.5 say"; has "ACCESS KEY"; has "github_pat_11T…MNOP"; has "UPDATE TO 0.2.0"; has "SCREEN Updated to 0.2.0"; is "$(current)" 0.2.0 "the same with buttons"
	fresh; mode '{"private": "'$k'", "cut": [2000000, 2]}'; echo "$k" > "$root/access-key.txt"; yes_ "two cuts are bridged here too" cli update; whole
}
t_limit() {
	fresh; mode '{"api": "limit"}'; yes_ "over the hourly limit: the direct address still works" cli update; is "$(current)" 0.2.0 "0.2.0 is current"
	fresh; mode '{"api": "limit429", "assets": "limit"}'; no_ "and when that is closed too" cli check; has "wants a break until"; has "You can play the version you have"; plays 0.1.0
	rm -f "$hub/requests.log"; cli check || true; has "wants a break until"; is "$(asked api.github.com)" 0 "the API is left in peace until then"
}
t_disk() { # a real, small disk: tmpfs in a private namespace
	fresh; local small=$box/small
	cat > "$box/disk.sh" <<'T'
set -euo pipefail
small=$1 mb=$2 base=$3 fill=$4; shift 4; mkdir -p "$small"; mount -t tmpfs -o size="${mb}m" none "$small"; cp -a "$base/." "$small/"
[ -z "$fill" ] || ( for ((i = 0; i < 600; i++)); do if grep -qs "^HOLD\|^STEP $fill" "$small.said"; then dd if=/dev/zero of="$small/filler" bs=1M 2>/dev/null; exit 0; fi; sleep 0.05; done ) &
code=0; timeout 80 bash "$small/bonk-bots.sh" "$@" > "$small.said" 2>&1 || code=$?; echo "code $code"; head -n 1 "$small/current"; ls -A "$small/versions" | tr '\n' ' '; echo; find "$small/downloads" -type f 2>/dev/null | wc -l
rm -f "$small/filler"; bash "$small/bonk-bots.sh" "${@:1:3}" --cli=verify | tail -n 1; QUICK=1 bash "$small/bonk-bots.sh" --play > /dev/null 2>&1 || true
[ -z "$fill" ] || { bash "$small/bonk-bots.sh" "${@:1:3}" --cli=update > "$small.said2" 2>&1; head -n 1 "$small/current"; }
T
	local a=(--hub="$(cat "$hub/port")" --hub-cert="$hub/ca.pem" --hub-quiet=2500) got
	got=$(unshare -Urm bash "$box/disk.sh" "$small" 60 "$root" '' "${a[@]}" --cli=update) || true; cp "$small.said" "$box/said"; has "Not enough room"; is "$(tr '\n' '|' <<< "$got")" "code 1|0.1.0|0.1.0 |0|verify: All $(python3 -I -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["files"]))' "$root/versions/0.1.0/manifest.json") files of 0.1.0 are exactly as they were released.|" "a small disk is noticed before the download"; is "$(played)" 0.1.0 "and the game runs"
	local when; for when in download unpack prepare; do
		if [ $when = download ]; then mode '{"rate": 3000000}'; else mode '{}'; fi; rm -f "$box/played" "$small.said" "$small.said2"
		got=$(unshare -Urm bash "$box/disk.sh" "$small" 130 "$root" $when "${a[@]}" --cli=update --hold=$when) || true; cp "$small.said" "$box/said"; log "         $(grep '^install: ' "$box/said" || true)"
		is "$(sed -n '1p;2p;3p' <<< "$got" | tr '\n' '|')" "code 1|0.1.0|0.1.0 |" "disk full during $when: nothing changed"; has "disk"; is "$(sed -n 6p <<< "$got")" 0.2.0 "with room again the update goes through"; is "$(played)" 0.1.0 "and in between the game ran"; done
}
t_rollback() {
	fresh; no_ "nowhere to go back to" cli back; has "no earlier version"; cli update || true; rm -f "$hub/requests.log"
	yes_ "back" cli back; is "$(current)$(back)" 0.1.00.2.0 "0.1.0 is current, 0.2.0 stays"; plays 0.1.0; yes_ "check" cli check; has "you went back from it"
	screen "wait:0.5 until:went_back say"; has "Use 0.2.0 again"; yes_ "and forward again" cli update; is "$(asked 'BonkBots-0.2.0.zip')" 0 "without downloading it again"; is "$(current)$(back)" 0.2.00.1.0 "0.2.0 is current"
}
t_broken() {
	fresh; stock 0.1.0 0.2.0; cli update || true; echo '134 1' > "$root/versions/0.2.0/behave" # it crashes after a second
	rm -f "$box/played"; screen "wait:0.5 a wait:25" "wait:0.5 say a wait:25" "wait:0.5 say a wait:25" "wait:0.5 say"; has "The game closed by itself after 1 second. Try it once more."; has "0.2.0 DOESN'T START"; has "[GO BACK TO 0.1.0]"; has "SCREEN You're on 0.1.0 now"; is "$(current)" 0.1.0 "back on 0.1.0 after two crashes and one press"; is "$(cut -d ' ' -f 1 "$box/played" | tr '\n' ' ')" "0.2.0 0.2.0 " "it was given two chances"
	fresh; cli update || true; echo '134 1' > "$root/versions/0.2.0/behave"; echo 'func broken(' >> "$root/versions/0.2.0/launcher/main.gd"; rm -f "$box/played"
	rm -f "$box/screens"; BONK_PATIENCE=2 start || true; is "$(current)" 0.1.0 "launcher and game both broken: the start script goes back by itself"; cp "$box/screens" "$box/said"; has "0.2.0 doesn't start on this device"
	fresh; cli update || true; echo '0 5' > "$root/versions/0.2.0/behave"; echo 'func broken(' >> "$root/versions/0.2.0/launcher/main.gd"; rm -f "$box/played"; BONK_PATIENCE=2 start || true; is "$(played)" 0.2.0 "only the launcher is broken: the game starts anyway"; is "$(current)" 0.2.0 "and the version stays"
	fresh; cli update || true; echo 'if then (' > "$root/versions/0.2.0/launcher/run.sh"; start --play || true; is "$(current)" 0.1.0 "a broken run.sh: back to 0.1.0"; is "$(played)" 0.1.0 "which plays"
	fresh; echo '139 31' > "$root/versions/0.1.0/behave"; rm -f "$box/played"; LIMIT=45 screen "wait:0.3 a wait:25"; has "The game closed by itself after 31 seconds. Sorry about that."
}
t_selfupdate() {
	fresh; sed -i 's/^config\/version=.*/config\/version="1.7.0"/' "$box/src/0.4.0/launcher/project.godot" 2>/dev/null || true; stock 0.1.0 0.4.0; is "$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$root/versions/0.1.0/launcher/project.godot")" 1.2.0 "launcher 1.2.0 installs it"
	screen "until:is_out down a wait:25"; has "SCREEN Updated to 0.4.0"; has "THE NEW LAUNCHER SPEAKING"; is "$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$root/versions/$(current)/launcher/project.godot")" 1.7.0 "and launcher 1.7.0 runs afterwards"
}
unplug() { pkill -KILL -s "$1" 2>/dev/null || true; pkill -KILL -f -- "$box/Bonk" 2>/dev/null || true; wait "$1" 2>/dev/null || true; } # by path as well: Godot importing for the launcher has a session of its own
t_kill() { # everything dies at once, as in a power cut
	local at n pid
	for at in download check unpack prepare import rename switch tidy; do
		fresh; n=0; : > "$box/said"; [ $at != download ] || mode '{"rate": 4000000}'
		setsid bash "$root/bonk-bots.sh" --hub="$(cat "$hub/port")" --hub-cert="$hub/ca.pem" --cli=update "--hold=$at" > "$box/said" 2>&1 & pid=$!
		while ! grep -qE "^HOLD $at|$([ $at = import ] && echo '^STEP prepare' || echo '^nothing')" "$box/said" && [ $n -lt 600 ]; do sleep 0.05; n=$((n + 1)); done
		case $at in import) sleep 1.2 ;; download) sleep 0.3 ;; esac
		unplug "$pid"; yes_ "reached \"$at\" and pulled the plug" test $n -lt 600
		plays "$(current)"; whole; mode '{}'; yes_ "and the update goes through afterwards" cli update; is "$(current)" 0.2.0 "0.2.0 is current"; whole; clean; is "$(ls "$root/versions" | tr '\n' ' ')" "0.1.0 0.2.0 " "two versions, no spare ones"
	done
	# only the launcher dies, while Godot is still importing for it
	fresh; : > "$box/said"; setsid bash "$root/bonk-bots.sh" --hub="$(cat "$hub/port")" --hub-cert="$hub/ca.pem" --cli=update > "$box/said" 2>&1 & pid=$!
	n=0; while ! grep -q "^STEP prepare" "$box/said" && [ $n -lt 600 ]; do sleep 0.05; n=$((n + 1)); done; pkill -KILL -s "$pid" -f -- '/launcher -- ' || true; wait "$pid" 2>/dev/null || true
	plays 0.1.0; n=0; while pgrep -f -- "$box/Bonk.* --import" > /dev/null && [ $n -lt 300 ]; do sleep 0.1; n=$((n + 1)); done; yes_ "launcher killed during the import: next time it works" cli update; is "$(current)" 0.2.0 "0.2.0 is current"; whole; clean
	local r; for r in 1 2 3 4 5 6; do # and at moments nobody picked
		fresh; setsid bash "$root/bonk-bots.sh" --hub="$(cat "$hub/port")" --hub-cert="$hub/ca.pem" --cli=update > "$box/said" 2>&1 & pid=$!; sleep "$((r / 2)).$((RANDOM % 9 + 1))"; unplug "$pid"
		plays "$(current)"; whole; done; yes_ "finally the update goes through" cli update; clean
}
t_two() {
	fresh; : > "$box/first"; setsid bash "$root/bonk-bots.sh" --hub="$(cat "$hub/port")" --hub-cert="$hub/ca.pem" --cli=update --hold=unpack > "$box/first" 2>&1 & local pid=$! n=0
	while ! grep -q "^HOLD" "$box/first" && [ $n -lt 600 ]; do sleep 0.05; n=$((n + 1)); done
	no_ "a second launcher keeps its hands off" cli update; has "Another copy"; plays 0.1.0; no_ "and doesn't change the source" cli source=a/b; screen "wait:0.4 say"; has "Updates are off"; wait $pid || true; is "$(current)" 0.2.0 "the first one finishes its work"; whole
}
t_repair() {
	fresh; cli update || true; echo rot >> "$root/versions/0.2.0/main.gd"; rm "$root/versions/0.2.0/stuff/small 7.txt"; no_ "damage is noticed" cli verify; has "2 of the files in 0.2.0 are damaged or missing"
	yes_ "a fresh copy is fetched" cli update; is "$(current)$(back)" 0.2.0+r20.1.0 "in a folder of its own, 0.1.0 is still the way back"; whole; clean; is "$(ls "$root/versions" | tr '\n' ' ')" "0.1.0 0.2.0+r2 " "the damaged one is gone"; plays 0.2.0 0.2.0+r2
	yes_ "that's enough" cli update; has "You have the newest version"
	fresh; cli update || true; echo rot >> "$root/versions/0.2.0/main.gd"; screen "wait:0.5 rb wait:0.2 down*2 a until:damaged say until:again a wait:25"; has "are damaged or missing"; has "Download 0.2.0 again"; is "$(current)" 0.2.0+r2 "the same with buttons"
}
t_pointer() {
	fresh; cli update || true; local x
	for x in "" "garbage" "../../etc" "0.9.9" "$(printf '0.9.9\n0.9.8')" "0.2.0 rm -rf"; do printf '%s' "$x" > "$root/current"; plays 0.2.0; done
	rm "$root/current"; plays 0.2.0; is "$(current)" 0.2.0 "the pointer is written again"; rm "$root/versions/0.2.0/project.godot"; plays 0.1.0; printf '{"check": 3, "channel": "x", "seen": [1]}' > "$root/state/settings.json"; echo '{"repo": "some-person/bonk-bots", "test": false, "at": 99999999999, "release": {"version": 1}, "raw": []}' > "$root/state/github.json"; yes_ "junk in its own files doesn't matter" cli update; hasnt "Something went wrong"
	rm "$root/versions/"*/project.godot; no_ "nothing left at all" start --play; has "There's no complete copy of the game"
}
t_locked() { # a folder nobody may write in
	fresh; chmod -R a-w "$root"; plays 0.1.0; screen "wait:0.5 say a wait:25"; has "[PLAY]"; has "Updates are off"; is "$(played)" 0.1.0 "PLAY works from a locked folder"; no_ "an update says why not" cli update; chmod -R u+w "$root"
}
t_test_channel() {
	fresh; stock 0.1.0 0.2.0 0.5.0-test1; yes_ "stable" cli check; has "0.2.0 is out"; mkdir -p "$root/state"; echo '{"channel": "test"}' > "$root/state/settings.json"; yes_ "test" cli update; is "$(current)" 0.5.0-test1 "the test version is installed"
	echo '{"channel": "stable"}' > "$root/state/settings.json"; yes_ "stable again" cli update; has "newer than the newest release"; is "$(current)" 0.5.0-test1 "nothing goes backwards by itself"; stock 0.1.0 0.5.0; yes_ "the finished one comes after its test version" cli update; is "$(current)" 0.5.0 "0.5.0 is current"
}
t_notes() {
	fresh; printf '## Better [b]bold[/b]\r\n* one <script>alert(1)</script>\n- **two** `code` ![x](https://example.com/x.png) [three](https://example.com)\n---\n\xe2\x80\xaetxet\n' > "$hub/releases/0.2.0/notes.md"; screen "until:is_out rb wait:0.2 say"; has "BETTER [B]BOLD[/B]"; has "one alert(1)"; has "two code  three"; hasnt "script>"; hasnt "https://example"; hasnt "$(printf '\xe2\x80\xae')"
}
t_signature() {
	stock 0.1.0 0.2.0; fresh; stock_signed; yes_ "a signed update" cli update; yes_ "its key is remembered" test -s "$root/update-key.pub"
	stock 0.3.0; no_ "an unsigned one is refused from then on" cli update; has "only takes signed updates"; is "$(current)" 0.2.0 "still on 0.2.0"; plays 0.2.0
	cp "$box/shelf-bad/manifest.json.sig" "$box/shelf-bad/manifest.json" "$box/shelf-bad/BonkBots-0.3.0.zip" "$hub/releases/0.3.0/"; no_ "somebody else's signature is refused" cli update; has "wrong signature"; is "$(current)" 0.2.0 "still on 0.2.0"
	yes_ "another project" cli source=some-person/other; no_ "has no key yet" test -e "$root/update-key.pub"
	fresh; stock_signed; sed -i 's/New in/Nasty in/' "$hub/releases/0.2.0/manifest.json"; no_ "a changed list" cli update; has "wrong signature"; is "$(current)" 0.1.0 "still on 0.1.0"
}
stock_signed() { rm -rf -- "${hub:?}/releases"; mkdir -p "$hub/releases"; cp -r "$box/shelf-signed" "$hub/releases/0.2.0"; }
t_install() {
	local pk="$box/unpacked here/BonkBots" to=$HOME/Games/BonkBots apps=$XDG_DATA_HOME/applications said; mkdir -p "$box/unpacked here"; cp -a "$box/pk/0.2.0/BonkBots" "$pk"; engine_script "$pk/engine/$engine/godot"; rm -rf -- "${to:?}"
	yes_ "first install" bash "$pk/install.sh"; bash "$pk/install.sh" > "$box/said" 2>&1; has "0.2.0+r2 is ready"; is "$(cat "$to/current")" "0.2.0+r2" "a second time repairs it"; is "$(ls "$to/versions")" 0.2.0+r2 "and leaves one copy"
	yes_ "the menu entry is valid" desktop-file-validate "$apps/bonk-bots.desktop"; is "$(sed -n 's/^Exec=//p' "$apps/bonk-bots.desktop")" "\"$to/bonk-bots.sh\"" "it starts the installed copy"; yes_ "its icon is there" test -f "$(sed -n 's/^Icon=//p' "$apps/bonk-bots.desktop")"
	root=$to; echo a/b > "$to/update-source.txt"; bash "$pk/install.sh" > /dev/null; is "$(tail -n 1 "$to/update-source.txt")" a/b "the update source survives"; plays 0.2.0 "$(current)"
	cp -a "$box/pk/0.1.0/BonkBots" "$box/unpacked here/old"; bash "$box/unpacked here/old/install.sh" > "$box/said" 2>&1; has "already a newer version"; is "$(sed 's/+.*//;q' "$to/current")" 0.2.0 "an older package doesn't take it back"
	cp -a "$box/pk/0.3.0/BonkBots" "$box/unpacked here/new"; engine_script "$box/unpacked here/new/engine/$engine/godot"; bash "$box/unpacked here/new/install.sh" > "$box/said" 2>&1; is "$(current)" 0.3.0 "a newer package updates it"; is "$(back | sed 's/+.*//')" 0.2.0 "with a way back"; plays 0.3.0
	local odd="$box/a \"quoted\" \$HOME 100% \`copy\`"; printf '[Desktop Entry]\nType=Application\nName=Mine\nExec=/some/where/else\n' > "$apps/bonk-bots.desktop"; bash "$pk/install.sh" "$odd" > "$box/said" 2>&1; is "$(sed -n 's/^Exec=//p' "$apps/bonk-bots.desktop")" /some/where/else "somebody else's entry is left alone"; yes_ "the new one is valid, odd folder name and all" desktop-file-validate "$apps/bonk-bots-updating.desktop"
	is "$(python3 -I - "$apps/bonk-bots-updating.desktop" <<'PY'
import re, sys
v = next(l[5:] for l in open(sys.argv[1]).read().split('\n') if l.startswith('Exec=')); v = re.sub(r'\\(.)', lambda m: {'s': ' ', 'n': '\n', 't': '\t', 'r': '\r', '\\': '\\'}.get(m[1], m[0]), v)
print(re.sub(r'\\(.)', r'\1', v.strip('"')).replace('%%', '%'))
PY
)" "$odd/bonk-bots.sh" "and leads to the right file"
	mkdir -p "$box/full"; echo x > "$box/full/photo"; no_ "a folder with other things in it is refused" bash "$pk/install.sh" "$box/full"; is "$(ls "$box/full")" photo "and left alone"; no_ "sudo is refused" unshare -Ur bash "$pk/install.sh" "$box/rooted"
	rm "$apps/bonk-bots.desktop"; yes_ "--here" bash "$pk/install.sh" --here; root=$pk; plays 0.2.0; exec 8>> "$to/state/lock"; flock 8; no_ "not while the game runs" bash "$pk/install.sh"; exec 8>&-
	root=$to; HOME=$home XDG_CACHE_HOME=$box/home/cache bash "$box/src/0.4.0/install.sh" "$box/from source" > "$box/said" 2>&1; root="$box/from source"; is "$(current)" 0.4.0 "from the source folder it makes the package itself"; is "$(find "$home/.cache" "$box/home/cache" -maxdepth 1 -name 'bonk-bots-setup*' 2>/dev/null | wc -l)" 0 "and cleans up"
}
t_release() {
	local d=$box/src/0.3.0 o=$box/rel; git -C "$d" init -q -b main; g() { git -C "$d" -c user.name=test -c user.email=test@localhost "$@"; }; rel() { HOME=$home timeout 170 bash "$d/dev/release.sh" "$@" > "$box/said" 2>&1; }
	no_ "not committed" rel 0.3.0 --out "$o"; has "aren't committed"; g add -A; g commit -qm "First version"; no_ "wrong version" rel 0.4.0 --out "$o"; has "The game says it's 0.3.0, not 0.4.0"; no_ "no version" rel banana --out "$o"; has "isn't a version"; no_ "inside the project" rel 0.3.0 --out "$d/release"; has "inside the project"
	yes_ "a release" rel 0.3.0 --out "$o" --notes "$box/src/0.3.0.md"; has "RESULT 3 checks, 0 failed"; has "Nothing has been uploaded"; has "https://github.com/new"; has "gh release create v0.3.0"; is "$(ls "$o" | tr '\n' ' ')" "BonkBots-0.3.0.zip BonkBots-Setup-0.3.0.tar.xz manifest.json notes.txt " "makes what GitHub needs, and nothing else"
	is "$(cd "$o" && sha256sum BonkBots-0.3.0.zip | cut -d ' ' -f 1)" "$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["archive"]["sha256"])' "$o/manifest.json")" "the hash fits"; is "$(tar -tvJf "$o/BonkBots-Setup-0.3.0.tar.xz" | awk '{ print $2 }' | sort -u)" 0/0 "nobody's user name is in the package"; is "$(git -C "$d" status --porcelain; git -C "$d" tag)" "" "the project is as it was, no tag, nothing pushed"
	no_ "the folder isn't empty now" rel 0.3.0 --out "$o"; has "already has something in it"; g remote add origin https://github.com/some-person/bonk-bots.git; rm -rf -- "${o:?}"; yes_ "again, the project has an address now" rel 0.3.0 --out "$o"; has "some-person/bonk-bots/releases/new"; hasnt "First time only"; mkdir "$box/unpack"; tar -xJf "$o/BonkBots-Setup-0.3.0.tar.xz" -C "$box/unpack"; is "$(tail -n 1 "$box/unpack/BonkBots/update-source.txt")" some-person/bonk-bots "the Setup knows where updates come from"
	yes_ "and its engine's licences are in it" grep -q "Godot Engine contributors" "$box/unpack/BonkBots/engine/$engine/LICENCES.txt"
	g tag v0.3.0; echo '# more' >> "$d/main.gd"; g commit -qam "More"; no_ "the same number twice" rel 0.3.0 --out "$box/rel2"; has "already made from another commit"
	sed -i 's/version="0.3.0"/version="0.3.1-test1"/; ' "$d/project.godot"; sed -i 's/0 failed/1 failed/' "$d/main.gd"; g commit -qam "Next"; no_ "failing tests" rel 0.3.1-test1 --out "$box/rel3"; has "tests don't all pass"
	sed -i 's/1 failed/0 failed/' "$d/main.gd"; g commit -qam "Fixed"; no_ "a second key isn't made" bash -c 'mkdir -p "$XDG_CONFIG_HOME/bonk-bots" && bash "$1" --make-key > /dev/null && bash "$1" --make-key 2> /dev/null' x "$d/dev/release.sh"; is "$(stat -c %a "$XDG_CONFIG_HOME/bonk-bots/release-key.pem")" 600 "the key is for its owner only"
	yes_ "a signed test version" rel 0.3.1-test1 --out "$box/rel4"; has "Signed with"; has 'Set as a pre-release'; has "--prerelease"; yes_ "with its signature" test -s "$box/rel4/manifest.json.sig"; rm -f "$XDG_CONFIG_HOME/bonk-bots/release-key.pem"
}

all=(nosource sources private uptodate update screen never_in_the_way resume hash evil server limit disk rollback broken selfupdate kill two repair pointer locked test_channel notes signature install release)
[ ${#only[@]} -gt 0 ] || only=("${all[@]}")
echo "Packaging the stand-in game"; began=$SECONDS; mkdir -p "$hub/releases" "$box/shelf"
for v in 0.1.0 0.2.0 0.3.0 0.4.0 0.5.0 0.5.0-test1 0.0.9; do
	make_game $v
	if [ $v = 0.4.0 ]; then sed -i 's/^config\/version=.*/config\/version="1.7.0"/' "$box/src/$v/launcher/project.godot"; sed -i 's/"Updated to %s\. /"Updated to %s. THE NEW LAUNCHER SPEAKING. /' "$box/src/$v/launcher/main.gd"; fi
	publish $v "$([[ $v != *-* ]] || echo test)"; mv "$hub/releases/$v" "$box/shelf/$v"
done
for k in one two; do openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out "$box/$k.pem" 2>/dev/null; done
sign() { python3 -I -c 'import json,sys; m=json.load(open(sys.argv[1])); m["key"]=open(sys.argv[2]).read(); json.dump(m, open(sys.argv[1], "w"), indent=1)' "$1/manifest.json" <(openssl pkey -in "$2" -pubout); openssl dgst -sha256 -sign "$2" "$1/manifest.json" | base64 -w 0 > "$1/manifest.json.sig"; }
cp -r "$box/shelf/0.2.0" "$box/shelf-signed"; sign "$box/shelf-signed" "$box/one.pem"; cp -r "$box/shelf/0.3.0" "$box/shelf-bad"; sign "$box/shelf-bad" "$box/two.pem"
cp -a "$box/pk/0.1.0/BonkBots" "$box/base"; engine_script "$box/base/engine/$engine/godot"
python3 -I "$from/dev/fakehub.py" "$hub" > "$box/hub.log" 2>&1 & hubpid=$!; for i in $(seq 100); do [ -f "$hub/port" ] && break; sleep 0.1; done
for t in "${only[@]}"; do now=$t; echo "$t"; log "== $t"; before=$bad; t0=$SECONDS; "t_$t" || ok 1 "the test itself broke"; log "   -- $((SECONDS - t0)) s"; done
[ "$(grep -v '"GET\|Broken pipe' "$box/hub.log" | grep -c Traceback || true)" = 0 ] || { echo "The pretend GitHub had an error:"; tail -n 20 "$box/hub.log"; }
{ echo; echo "RESULT $((good + bad)) checks, $bad failed, $((SECONDS - began)) s"; for f in ${failed[@]+"${failed[@]}"}; do echo "  $f"; done; } | tee -a "$report"
[ "$bad" = 0 ]
