# Sounds

Everything here is made by `dev/sound.py`. Do not edit the files: change the script and run it again (`python3 dev/sound.py [name]`).
It layers recordings with synthesised parts. All recordings are public domain (CC0), so nothing here needs a credit; these people get one anyway:

- **The Free Firearm Sound Library**, Ben Jaszczak and team: every gunshot, the echoes, and (slowed down) the explosions.
- **rubberduck** (100 CC0 metal and wood SFX, 75 CC0 breaking / falling / hit SFX, 25 CC0 bang / firework SFX, 100 CC0 SFX #2): impacts, debris, metal, water, air.
- **Thimras**, metal footsteps on concrete. **Fantozzi**, footsteps on sand and stone. **Corsica_S**, walking in snow.
- **BMacZero**, metal impacts, metal interactions, gun reload sound effects. **SpringySpringo**, gun reload sounds. **zer0_sol**, handgun reload. The impacts pack by the uploader of "impactsgunsfx".
- **Kenney**, sci-fi sounds: thrusters.

The menus (`ui`, `ui_ok`, `ui_back`, `buy`, `deny`) are single soft boops, no recordings and no melody. The jingles (`start`, `win`, `lose`) belong to the match.
All were taken from opengameart.org on 26 December 2026. The unpacked originals are not part of the game; `BONK_REC` tells the script where they are.
`step`, `hit`, `case` and so on have several takes (`_1`, `_2` ...); the game picks one. `my_` is the pilot's own weapon in stereo, `far_` is how it sounds from a long way off, `loop_` and `amb_` go round.
