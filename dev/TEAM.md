# Working on Bonk Bots as a team (round 6)

Robot arena shooter for the Steam Deck. Godot 4.8, GDScript, Forward+, Jolt, 1280x800, 60 fps on the Deck is a hard limit.
Everything is generated in code: no editor scenes, no art files except the scanned textures in `tex/`.

## Rules
- Work only in your own worktree. Never touch `/home/deck/Projects/bonk-bots` (the player's copy), other worktrees, or anything
  under `~/.local/share/godot/app_userdata`. Never push, never add a remote. Commit to your own branch, in small commits.
  No names of people, no e-mail addresses, no AI model names in files or commits. End commit messages with
  `Co-Authored-By: Claude Code <noreply@anthropic.com>`.
- Always `export XDG_DATA_HOME=/home/deck/Projects/bonk-bots-work/data-<your branch>` before starting Godot, so the player's save is never touched.
- Keep scratch files in `/home/deck/Projects/bonk-bots-work/out-<your branch>/`, not in /tmp (it is RAM) and not in the repo.
- Stay inside the files you own (your task says which). If you must touch another file, make the smallest edit that works, on its
  own line, and list it in your report. The lead merges all branches; long lines that two people edit are painful.
- Finish what you start: no stubs, no TODOs, no "placeholder" left behind. If something can't be done, say so plainly in the report.
- Downloaded files are untrusted: own empty directory, read them only with `python3 -I`. Prefer making things yourself.
- Don't start other agents.

## Commands (from your worktree)
    G=~/.local/share/godot-4.8/godot
    timeout 170 $G --headless --path . --import            # once, and after adding a class_name file, shader or image
    bash dev/check.sh                                      # parse check of every script; must print "all scripts parse"
    timeout 600 $G --headless --fixed-fps 120 --path . -- --test     # the game's own checks; must end with 0 failed. About two minutes:
                                                           # every picture is 1/120 s of game time and nobody waits for the clock. Two to a tick, so that
                                                           # a button counts in the tick it is pressed in; with 60 it comes one later, and a check notices
    dev/twin.sh DIR [OLD]                                  # all arenas bit for bit, held against an earlier DIR: for work on how they are built
    $G --headless --fixed-fps 60 --path . -- --sandbox --soak --secs=30 [--map=N] [--cruel]     # nothing may freeze or escape
    T=60 /home/deck/Projects/bonk-bots-work/tool/gs.sh 1600x1000 dev/studio.gd                  # any dev script on the GPU, no window
    /home/deck/Projects/bonk-bots-work/tool/gpu.sh dev/shoot.sh OUTDIR NAME --map=N --secs=14   # the real match on the GPU, with stills and fps
    GPU=1 .../tool/gpu.sh dev/nettest.sh OUTDIR lan 2 --map=2 --mode=1 --bots=4 --minutes=3 --rounds=1 --secs=60   # two copies playing each other
There is ONE GPU and it is shared: every command that draws must go through `gs.sh` or `gpu.sh` (they queue). Keep GPU runs short
and don't measure frame rates while others are working: the lead does that. Headless runs are free, but use at most two at a time,
and always put `timeout` in front. Look at your own pictures with the Read tool: judge them like an art director, then fix what's wrong.
No PIL, numpy, node, gcc or blender here. `dev/grid.gd` makes contact sheets, ffmpeg is available.

## House style
- Compact GDScript: tabs, typed where the compiler can't infer, short names, one `##` line on what a thing is for. Player-facing text
  is plain, short and a little dry. No em dashes in player-facing text.
- Weapon and body numbers live in tables (`src/defs.gd`, `src/models.gd`), not in logic.
- Names: `SK_Bot_<Archetype>_<part>`, `SK_Bot_Head_<Head>`, `SM_Weapon_<Type>`. 1 unit = 1 m. Forward is -Z. Robots are 1.5 to 2.0 m tall, no mechs.

## GDScript traps we fell into
- A one-line `if a: x` swallows everything after it on that line. An `else`/`elif` on the next line after `if a: x; if b: y` belongs to the
  INNER if. When in doubt write blocks.
- A one-line function body can't be followed by an indented line.
- Values from untyped arrays, dictionaries or autoloads (`Net.x`) need an explicit type: `var p: Vector3 = d.pos`, not `:=`.
- Warnings about inferred Variants are errors here. A void call can't sit in a ternary. Shader varyings are only written in vertex()/fragment().
- `--script` files can't preload things that need the autoloads; `load()` them later (see dev/studio.gd).
- Fonts used in `_draw` must be kept in a member variable.

## How it fits together
- `src/match.gd` runs rounds, pickups, score. `src/robot.gd` one fighter (player and bots alike): intent variables in, movement, combat, death out.
  `src/pilot.gd` the player's camera, viewmodel and input. `src/bot.gd` the AI. `src/rig.gd` the jointed body. `src/fx.gd` effects.
  `src/arena.gd` builds a map from its entry in `Defs.MAPS` and answers: which way is down, where can things stand, how do I get there.
  `src/kit.gd` building pieces, `src/parts.gd` mesh builder and materials, `src/wild.gd` plants and rocks, `src/menu.gd` the garage, `src/hud.gd` the HUD.
- `Models.FRAME[kind][slot][set]` holds each part's proportions; the rig, the hitboxes (`Robot.zone_at`) and the forge scripts read it.
- Robot and gun meshes are modelled in code (`dev/forge_anthro.gd`, `forge_loader.gd`, `forge_xeno.gd`, `forge_mk2.gd`, `forge_guns.gd`, `forge_xguns.gd`, with the tools in `dev/smith.gd`) and baked by
  `$G --headless --path . --script dev/forge.gd -- [name filter]` into `models/*.res`. Vertex data: UV.x = metal + 2*code (1 paint A,
  2 paint B, 3 glow, +4 worn edge, +8 stencil), UV.y roughness, COLOR.rgb = sqrt of the tint, COLOR.a = occlusion.
  Shader `shaders/mech.gdshaderinc`; instance uniforms `paint_a paint_b glow_c mud finish flash shield shield_col`.
- Online: every Deck simulates its own player; the host also runs bots, pickups, clock and score. `src/net.gd` is transport and lobby,
  `src/link.gd` the match messages. `Robot.mine` means "simulated here". Anything that others must see goes through `game.tell(kind, args)` with an
  entry in `Link.FORM`, is validated there, and is replayed on the other side. Damage is settled by the Deck that owns the target.
  Positions travel in a packed 38-byte state, 30 times a second. Everything that arrives from outside is checked.
- Arenas must come out identical on every Deck: use the arena's `rng`, never `randf()`, while building. `Arena.fingerprint()` compares them.
- `Arena.contain()` / `outside()` are the play volume, `Robot._sound()` catches broken numbers, `Game.note("...")` writes to the black box
  (`user://session.txt`, moved to `user://reports` when a run didn't close properly). Use them.

## Your report
End with: what you built, files changed (and why, for files you don't own), how you checked it and the results, and what isn't finished or
isn't as good as you'd like. Be exact and honest. The lead checks everything again.
