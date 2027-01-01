# Bonk Bots
Robot arena shooter for Steam Deck. Godot 4.8. Models and maps are made by the code in this folder; surface and sky photographs are from Poly Haven (CC0), and the sounds start from CC0 recordings (`snd/README.md` lists them all).

Start: `./bonk-bots.sh`  (engine: `~/.local/share/godot-4.8/godot`)

- `src/defs.gd` every weapon, map, upgrade, price and achievement. Tune the game here.
- `src/robot.gd` movement and combat shared by player and bots. `pilot.gd` = player, `bot.gd` = AI.
- `src/net.gd` playing with friends: lobby, codes, finding games on the Wi-Fi, hole punching. `src/link.gd` keeps a running match in step. `src/keypad.gd` on-screen keys.
- `src/arena.gd` map generation, gravity, navigation. `src/match.gd` rounds, scoring, pickups.
- `src/kit.gd` the building kits: human, alien and stone. `shaders/` surfaces, sky, camera feed. `tex/` baked by `dev/bake.gd`.
- `src/models.gd` robots and guns, baked into `models/` by `dev/forge.gd`. Two kinds, Anthrobots and Xenobots, with five sets of four parts each (`Defs.SETS`: base, scout, stealth, prototype, heavy); any four parts of one kind fit together. Modelled in `dev/forge_anthro.gd`, `forge_loader.gd` (the Anthrobots' heavy set), `forge_xeno.gd`, `forge_mk2.gd` (the Xenobots'), guns in `forge_guns.gd` and `forge_xguns.gd`, first-person arms in `forge_view.gd`. `parts.gd` = the shape-building tools. `rig.gd` = poses.
- `src/wild.gd` grown and sketched structures: mushrooms, helix towers, solar dishes, obelisks, palms, pines, ferns, water. `src/land.gd` the lie of the land, `src/rock.gd` boulders, arches, stacks, waterfalls and drifting islands.
- `src/style.gd` the look of menus and HUD: font, frames, bars made of cells, and one visor colour per arena (`VISOR`; Settings > Visor color overrides it).
- `src/hud.gd` draws the read-outs onto a sheet of glass; `shaders/visor.gdshader` tears, splits and drops parts of that glass the more the robot is damaged, `shaders/feed.gdshader` tints the edge of the picture. Settings > Video link effects switches the damage effects off.
- `src/menu.gd` the home screen: a launch bay with both of the player's robots, and the chosen arena outside its door (`tex/view_<arena>.res`, made with `dev/backdrop.gd`).
- `src/fx.gd` explosions and hits, `src/cloud.gd` smoke, dust, sparks and marks, `src/wreck.gd` robots coming apart. `src/sfx.gd` sounds and music; `dev/sound.py` mixes `snd/` from the recordings.
- `fonts/` Inconsolata on screen (looks like Consolas, which may not be passed on; SIL Open Font License), Selawik for the stencils on robots and walls (Microsoft, SIL Open Font License). Licences included.

Sky and landscape keys for a map in `defs.gd`: `moon`, `giant`, `moonlet` = [bearing, height, size, colour, name]; `strata`, `ledge` = banded cliffs with greenery;
`river`, `water`, `falls`; `plants` = [kind, count, min size, max size, dark, light]; `mist`, `aerial` = haze.

## Controls (Settings > Button layout has "Classic" too)
RT fire, LT throw, click right stick = zoom on/off, click left stick = slide (standing still = crouch; there is no sprint, a robot always runs at full speed), B melee, Y swap weapon, X tactic,
LB Packet Dash (one cell, two from Agility 3, three at Agility 5; `Defs.DASH`), D-pad up = Part Kit (puts lost limbs back), RB reload, held over a weapon = pick it up, A jump, D-pad left/right choose tactic, hold D-pad down = self-destruct.
With a hammer or sword: RB light blow, RT heavy, Y low sweep, LT guard (late = parry), B dodge, L3 thrust, which only a guard in the middle stops (without a lock, at a run, L3 slides), R3 lock on and let go. Locked on, the right stick (or the mouse) holds the weapon up, down or to a side: a blow comes from there and goes through to the other side, up or down on its way brings it to the head or the feet, and a guard held where the blow comes from costs half as much, lets nothing through and parries sooner. Held in the middle a guard keeps out everything but a sweep. D-pad left and right (or the wheel) take the next opponent. Keyboard: Shift or E dash, H kit, F pick up or sweep, V dodge or melee, R reload or thrust, T lock on, X tactic, Caps Lock walk, Ctrl slide or (held, standing) crouch. View switches between first and third person, held it shows the scores. F11: full screen or a window.

## Upgrades
Thirteen slots for all five together (`TRAIT_SLOTS`), one of each is given. A new slot costs 3 tokens and one more every time; moving slots is free. `Defs.fitted()` cuts anything above that down, in saves and in what comes over the network.
"Everyone starts with" (`Defs.STARTS`, rule `start`) puts the same weapon into everybody's hands at every start; hammers make every round a mallet round.

## Friends
FRIENDS page: host, or join from the list (same Wi-Fi) or with the host's code of eight letters (internet). Up to 4 players.
`src/meet.gd`: both devices leave their addresses, encrypted with the code, on a public notice board (ntfy.sh) and then open the way to each other at the same time. `src/door.gd` asks the router for an open port (UPnP). If the board is down there are the old long codes, typed in on both sides.
Each Deck runs its own player; the host runs bots, pickups, clock and score. Raise `VERSION` in `src/net.gd` whenever messages, weapons or arenas change.
Two strict (symmetric) routers, or one strict and one port-filtering, can't be punched; there is no relay.
`dev/nettest.sh DIR home|strict|strictj|strict2|lan N` plays N copies in a simulated network (`LAG=40 LOSS=1`, `GPU=1`, `BOARD=1` with short codes), `dev/netdiff.py` compares their logs.

## Launcher and updates
`launcher/` is a small Godot project of its own (PLAY, UPDATES, OPTIONS). It asks GitHub for the newest release, checks it file by file, unpacks it beside the old version and switches over; the version before stays as the way back.
`main.gd` pages, `work.gd` checking and installing, `hub.gd` HTTPS to GitHub and nowhere else, `store.gd` the installed copy on disk, `manifest.gd` what a release may contain, `run.sh` starts launcher and game.
Private projects need an access key on each device (`state/access-key`, readable only by its owner). It never goes into this project or a package; `dev/package.sh` stops if it finds one.
`dev/release.sh VERSION` checks and builds a release from what's committed and uploads nothing. **Every version is published only after its owner has said yes to that version.** Notes: `docs/notes/VERSION.txt`.
`dev/launchtest.sh` tests all of it against a pretend GitHub. `dev/harness.gd --menu --bay=DIR` takes the launcher's pictures from the game.

## Windows
`dev/windows.sh OUTDIR GODOT.zip` turns a finished build into `BonkBots-Windows-VERSION.zip`: the same game and launcher with Godot's own Windows program. It updates itself from the same release files as the Deck. `dev/windows/` is the small project beside the program; an update never touches it, so change it only if you must: everybody would need the new zip. Tested under Proton; it plays with Decks of the same version.

## Music
`mus/` (makers and licences in `mus/README.md`), `src/radio.gd` plays it: hangar tunes, a new track every round with its drop on GO.

## Arenas
Verdant Reach: solarpunk valley. Overgrowth: jungle and lagoon at first light. Quarantine: laboratories the plants have taken over. Redline Citadel: refinery in red mesas at dusk.
Shatterbelt: gardens on the pieces of a moon, above the clouds. Cinder Twins: basalt and lava. The Spindle: farmland inside a turning drum. Whiteout Moon: snow, conifers and frozen scrub. Vesper Spires: alien towers under a violet evening.
The Narrows: a rainy canyon of a city, seven storeys from the street to the roofs. Longdrop: a shaft town under two suns, ten storeys.
Fabrication Plant and Brood Forge: where Anthrobots are built and Xenobots are grown, over a melt that burns (`src/plant.gd`, `src/brood.gd`). `src/overhead.gd` and `src/assembly.gd` move the half-built robots, `src/dolls.gd` lets them be shot to pieces, `dev/line.gd` bakes them.
Cloudbreak: a garden in pieces over an open drop (`src/isles.gd`: a plan of islands, bridges, jump pads and ruins; `roads()` finds the ways and the jumps between them for the bots). Whoever goes over the edge is out at once, and whoever pushed them gets the point.
Rocket Bonk (Mode on the match page): everyone for themselves on the islands, nothing but rocket launchers that never run dry (`Defs.ROCKET`), no mallet round, no limbs lost. Blasts push twice as hard, and harder still on somebody already in the air.
Meridian: two keeps facing each other over a gorge, one half the other turned round (`src/citadel.gd`), blue at one end and amber at the other. Mirrored places get the same heavy weapon (`mirror`); the one in the middle comes last. The gorge is deadly, like the drop on Cloudbreak.
The Narrows, Longdrop, both factories and Meridian are kind `stack`: `src/plans.gd` is the plan (4 m cells, 4.5 m storeys), `src/city.gd` lays it out and finds the ways, `src/facade.gd` draws the walls and what stands on them. `dev/plan.gd` prints whether every place can be reached.
Arena "Journey" plays most of them in the order of `JOURNEY` in `defs.gd` (indexes into `MAPS`); "Shuffle" is random.

## Checks
Checks: `dev/check.sh` (scripts parse); gameplay tests: `XDG_DATA_HOME=$(mktemp -d) ~/.local/share/godot-4.8/godot --headless --path . -- --test` (only some of them: `--menus`, `--dolls`, `--dash`, `--mallets`, `--energy`);
bot matches: `dev/harness.gd` lists the options; `dev/shoot.sh DIR NAME --map=1` takes screenshots off-screen.
`--sights=0` photographs every gun aimed (`--hip` from the hip), `--menu --tab=N` the menus, `--board` the scoreboard, `--hull=0.2` a damaged robot, `--die=S` the death page.
`--split=S` freezes a match after S seconds and prints what each layer of the HUD costs the GPU; for timing a match add `--first=900`, saving pictures takes half a second each.
`dev/studio.gd` renders robots and guns alone. `dev/tour.sh DIR 1 2 3` stills of arenas; `-- --walk --sandbox --map=N` (headless) runs a robot off every spawn point and reports snags.
How robots hold themselves: `dev/limbs.gd` (how deep arms, legs and weapon sink into the body, and with `JOINTS=1` how the elbows and wrists bend; `PICS=` takes pictures), `dev/ease.gd` (finds poses that are easy to hold), `dev/bulk.gd` (writes `src/bulk.gd`, the outline of every chest: run it after changing a torso or legs), `dev/tick.gd` (what one robot's movements cost a frame).
After adding a script with `class_name`, run the engine once with `--headless --path . --import`.
Save file: `~/.local/share/godot/app_userdata/Bonk Bots/pilot.json`
