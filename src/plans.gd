class_name Plans
## Floor plans of the arenas City builds. Cells are 4 m, counted from the north-west corner; storeys from the street up.
## block: how many storeys, x0, z0, x1, z1, finish. dig: storeys from and to, rectangle. room, deck: storey, rectangle. stair: storey it starts
## on, its lower cell, the way it climbs (two cells long). pad: storey, x, z of the pad and of the landing. bare: a deck cell without railings.
## thing: what, storey, x, z, quarter turns. heavy: storey, x, z. sign: words, storey, x, z, side of the cell it hangs on, shape, colour.
## Later lines overrule earlier ones.

const ALL := {
	"narrows": {size = [18, 22, 7], tall = 4.5, coats = ["conc", "plaster", "iron"], root = [8, 8], sky = 12.0, lamp_e = 4.4, lamp_r = 9.5, lamps = ["ffc890", "ffb070", "9ae8ff"], towers = {n = 40, deep = 110.0, high = [44.0, 92.0], cols = ["3a4258", "2e3a4a", "4a4058", "38444a"], lit = 1.2}, ops = [
		["block", 8, 0, 0, 17, 0, "conc"], ["block", 8, 0, 21, 17, 21, "plaster"], ["block", 8, 0, 0, 0, 21, "iron"], ["block", 8, 17, 0, 17, 21, "conc"],
		["block", 5, 3, 1, 6, 5, "conc"], ["block", 6, 3, 8, 6, 13, "plaster"], ["block", 4, 3, 16, 6, 20, "iron"],
		["block", 4, 10, 1, 13, 5, "iron"], ["block", 5, 10, 8, 13, 13, "conc"], ["block", 6, 10, 16, 13, 20, "white"],
		# street: a passage under the plaster house, the market hall across from it, a garage and a dead end
		["room", 0, 3, 10, 6, 11], ["room", 0, 10, 9, 13, 12], ["room", 0, 5, 17, 6, 19], ["room", 0, 10, 3, 11, 4],
		# first floor: the east gangway of the main canyon, round the gallery of the hall and out to the east side
		["room", 1, 10, 9, 13, 12], ["dig", 1, 1, 11, 10, 12, 11], ["deck", 1, 7, 1, 9, 2], ["deck", 1, 9, 3, 9, 13], ["room", 1, 10, 1, 13, 2], ["deck", 1, 14, 1, 14, 5], ["deck", 1, 14, 8, 14, 13],
		["stair", 0, 7, 4, "n"], ["stair", 0, 15, 7, "n"], ["deck", 1, 15, 4, 15, 5],
		# second: the west gangway, through the houses to the west alley, and across the south end
		["stair", 1, 14, 14, "s"], ["deck", 2, 14, 16, 14, 20], ["room", 2, 10, 17, 13, 18], ["deck", 2, 9, 16, 9, 20], ["deck", 2, 7, 18, 8, 18], ["deck", 2, 7, 8, 7, 20], ["room", 2, 3, 10, 6, 11], ["deck", 2, 2, 8, 2, 20], ["room", 2, 3, 18, 6, 18],
		# third: over the north end and down the east side
		["stair", 2, 2, 7, "n"], ["deck", 3, 2, 1, 2, 5], ["room", 3, 3, 3, 6, 4], ["deck", 3, 7, 1, 7, 5], ["deck", 3, 8, 3, 8, 3], ["deck", 3, 9, 3, 9, 13], ["room", 3, 10, 3, 13, 4], ["room", 3, 10, 10, 13, 11], ["deck", 3, 14, 5, 14, 13],
		# fourth: two roofs, two top floors and the bridges between them
		["stair", 3, 14, 4, "n"], ["deck", 4, 14, 1, 14, 2], ["room", 4, 4, 3, 6, 4], ["deck", 4, 7, 4, 9, 4], ["deck", 4, 4, 6, 4, 7], ["room", 4, 4, 8, 5, 13], ["room", 4, 4, 5, 4, 5], ["deck", 4, 4, 14, 5, 15], ["deck", 4, 7, 19, 9, 19], ["room", 4, 10, 19, 13, 19], ["deck", 4, 14, 17, 14, 20],
		# fifth and sixth: the high road
		["stair", 4, 12, 6, "s"], ["deck", 5, 7, 12, 9, 12], ["room", 5, 5, 8, 6, 12], ["deck", 5, 5, 6, 5, 7], ["stair", 5, 11, 14, "s"], ["deck", 5, 14, 9, 14, 12],
		["bare", 3, 8, 3], ["bare", 5, 8, 12], ["bare", 2, 8, 18], ["bare", 4, 8, 4], ["bare", 4, 8, 19],
		["pad", 0, 8, 10, 2, 7, 12], ["pad", 0, 1, 3, 3, 2, 3], ["pad", 0, 15, 11, 3, 14, 10], ["pad", 0, 16, 3, 4, 13, 2], ["pad", 0, 8, 16, 4, 6, 17], ["pad", 4, 4, 17, 6, 4, 12], ["pad", 5, 4, 2, 6, 4, 9], ["pad", 0, 1, 18, 2, 2, 17], ["pad", 0, 15, 19, 4, 14, 18],
		["heavy", 0, 11, 10], ["heavy", 6, 5, 10], ["heavy", 3, 8, 3], ["heavy", 2, 11, 17], ["heavy", 4, 5, 4], ["heavy", 0, 1, 11], ["heavy", 6, 12, 18],
		["thing", "crates", 0, 9, 3, 1], ["thing", "crates", 0, 7, 14, 0], ["thing", "crates", 0, 14, 6, 2], ["thing", "kiosk", 0, 8, 13, 0], ["thing", "kiosk", 0, 8, 6, 2], ["thing", "tub", 0, 7, 8, 0], ["thing", "tub", 0, 9, 14, 0], ["thing", "tub", 0, 2, 15, 1], ["thing", "bin", 0, 1, 7, 1], ["thing", "bin", 0, 16, 15, 3], ["thing", "crates", 0, 5, 18, 0], ["thing", "crates", 0, 12, 12, 1], ["thing", "bin", 0, 9, 19, 3],
		["thing", "crates", 0, 1, 14, 2], ["thing", "kiosk", 0, 15, 14, 1],
		["thing", "tank", 4, 11, 2, 0], ["thing", "solar", 4, 10, 4, 0], ["thing", "vent", 4, 6, 19, 1], ["thing", "solar", 4, 3, 19, 0], ["thing", "tank", 5, 3, 4, 0], ["thing", "solar", 5, 6, 2, 0], ["thing", "vent", 5, 10, 9, 0], ["thing", "hut", 5, 11, 11, 0], ["thing", "solar", 6, 3, 10, 0], ["thing", "tank", 6, 6, 9, 0], ["thing", "vent", 6, 4, 8, 1], ["thing", "hut", 6, 11, 19, 2], ["thing", "solar", 6, 13, 17, 0], ["thing", "tub", 5, 13, 12, 0], ["thing", "tub", 6, 12, 20, 0], ["thing", "tub", 4, 13, 1, 0],
		["sign", "BONK", 2, 9, 10, "e", "tall", "ff4a8a"], ["sign", "HOT OIL", 0, 7, 12, "w", "wide", "ffb03a"], ["sign", "SPARE HEADS", 0, 9, 3, "e", "wide", "3affd0"], ["sign", "TORQUE BAR", 0, 9, 17, "e", "wide", "ff5a3a"], ["sign", "24H", 1, 7, 9, "w", "tall", "5ab8ff"],
		["sign", "RUST REMOVAL", 0, 14, 10, "w", "wide", "ffd23a"], ["sign", "NO REFUNDS", 0, 2, 4, "e", "wide", "ff4a4a"], ["sign", "SOCKETS", 1, 14, 3, "w", "tall", "7dff5a"], ["sign", "HEAD OFFICE", 0, 2, 19, "e", "wide", "b88aff"], ["sign", "CHARGE", 3, 7, 17, "w", "tall", "3affd0"], ["sign", "LOOSE SCREW", 0, 14, 18, "w", "wide", "ff7ac0"], ["sign", "BOLTS", 2, 9, 4, "e", "tall", "ffb03a"], ["sign", "COOLANT", 1, 1, 13, "w", "tall", "5ab8ff"], ["sign", "USED LEGS", 0, 8, 20, "s", "wide", "7dff5a"], ["sign", "MERCY BOLT", 0, 8, 1, "n", "wide", "ff4a8a"]]},
	"longdrop": {size = [13, 26, 10], tall = 4.5, coats = ["cut"], root = [6, 12], sky = 10.0, gaps = 62, lamp_e = 2.2, lamp_r = 9.0, lamp_gap = 9.0, lamps = ["ffc27a", "ffb060"], bulbs = ["ffd08a", "ffb86a", "ff9ab0"], rim = 7, ops = [
		["block", 7, 0, 0, 12, 25, "cut"], ["dig", 0, 9, 5, 2, 7, 23],
		["block", 8, 1, 3, 3, 6, "rosa"], ["block", 8, 1, 17, 3, 21, "ocker"], ["block", 9, 10, 3, 11, 6, "ocker"], ["block", 8, 10, 9, 11, 13, "rosa"], ["block", 8, 10, 18, 11, 22, "chalk"],
		# the bottom: a strip of ground with three rooms cut into the rock
		["room", 0, 2, 4, 4, 6], ["room", 0, 8, 14, 10, 17], ["room", 0, 3, 19, 4, 21], ["stair", 0, 5, 9, "n"], ["stair", 0, 7, 20, "n"],
		["deck", 1, 5, 3, 5, 7], ["deck", 1, 7, 12, 7, 18], ["room", 1, 3, 6, 4, 13], ["deck", 1, 5, 12, 5, 13], ["deck", 1, 6, 13, 6, 13], ["room", 1, 8, 13, 9, 15],
		["stair", 1, 7, 11, "n"], ["deck", 2, 7, 4, 7, 9], ["room", 2, 8, 7, 9, 16], ["deck", 2, 7, 15, 7, 17], ["deck", 2, 6, 16, 6, 16], ["deck", 2, 5, 14, 5, 20], ["room", 2, 2, 17, 4, 19],
		["stair", 2, 5, 13, "n"], ["stair", 2, 7, 18, "s"], ["deck", 3, 5, 6, 5, 11], ["room", 3, 2, 7, 4, 10], ["deck", 3, 7, 20, 7, 23], ["deck", 3, 5, 22, 6, 23], ["room", 3, 8, 21, 10, 22],
		["stair", 3, 5, 5, "n"], ["stair", 3, 5, 21, "n"], ["deck", 4, 5, 2, 5, 3], ["deck", 4, 6, 2, 6, 2], ["deck", 4, 7, 2, 7, 8], ["deck", 4, 5, 12, 5, 19], ["deck", 4, 6, 15, 6, 15], ["deck", 4, 7, 13, 7, 16], ["room", 4, 8, 6, 9, 14],
		["stair", 4, 7, 9, "s"], ["stair", 4, 5, 11, "n"], ["deck", 5, 7, 11, 7, 18], ["deck", 5, 5, 4, 5, 9], ["room", 5, 3, 5, 4, 8], ["deck", 5, 6, 16, 6, 16], ["deck", 5, 5, 15, 5, 18], ["room", 5, 8, 12, 10, 13],
		["stair", 5, 5, 19, "s"], ["deck", 6, 5, 21, 5, 23], ["deck", 6, 6, 23, 7, 23], ["deck", 6, 7, 20, 7, 22], ["room", 6, 8, 8, 9, 21], ["deck", 6, 7, 3, 7, 9], ["room", 6, 8, 4, 9, 5],
		# the rim, and the houses on it
		["stair", 6, 7, 10, "s"], ["stair", 6, 6, 22, "n"], ["deck", 7, 7, 12, 7, 13], ["deck", 7, 5, 20, 7, 20], ["deck", 7, 5, 7, 7, 7], ["room", 7, 2, 4, 3, 5], ["room", 7, 10, 10, 10, 12], ["room", 7, 10, 19, 11, 20], ["stair", 7, 4, 9, "n"], ["deck", 8, 4, 5, 4, 7], ["stair", 7, 9, 16, "n"], ["deck", 8, 9, 12, 9, 14], ["stair", 7, 4, 14, "s"], ["deck", 8, 4, 16, 4, 17],
		["bare", 7, 6, 7], ["bare", 7, 6, 20], ["bare", 4, 6, 15], ["bare", 2, 6, 16], ["bare", 5, 6, 16], ["bare", 1, 6, 13],
		["pad", 0, 6, 4, 3, 5, 8], ["pad", 0, 6, 11, 2, 5, 14], ["pad", 0, 6, 8, 4, 7, 13], ["pad", 7, 9, 24, 8, 10, 20], ["pad", 0, 6, 21, 3, 7, 22], ["pad", 3, 6, 22, 7, 8, 23], ["pad", 4, 6, 2, 7, 8, 1], ["pad", 5, 7, 13, 7, 4, 14], ["pad", 7, 8, 8, 9, 10, 5],
		["heavy", 0, 9, 15], ["heavy", 3, 3, 8], ["heavy", 7, 6, 7], ["heavy", 9, 11, 4], ["heavy", 2, 3, 18], ["heavy", 5, 9, 12], ["heavy", 7, 2, 24],
		["thing", "tower", 7, 2, 13, 0], ["thing", "dome", 8, 2, 4.5, 0], ["thing", "turret", 8, 3, 6, 0], ["thing", "dome", 8, 10.5, 10.5, 0], ["thing", "tower", 7, 10, 1, 0], ["thing", "turret", 8, 11, 21, 0],
		["thing", "tub", 7, 4, 2, 0], ["thing", "tub", 7, 8, 15, 0], ["thing", "jars", 0, 5, 14, 0], ["thing", "jars", 0, 7, 6, 1], ["thing", "crates", 0, 5, 17, 1], ["thing", "jars", 7, 4, 17, 0], ["thing", "crates", 7, 8, 4, 0], ["thing", "jars", 3, 3, 10, 0], ["thing", "jars", 8, 2, 20, 0], ["thing", "solar", 8, 2, 18, 0], ["thing", "solar", 8, 11, 19, 0], ["thing", "tank", 9, 11, 6, 0], ["thing", "tub", 7, 1, 1, 0], ["thing", "crates", 7, 1, 23, 1], ["thing", "jars", 7, 11, 24, 0], ["thing", "kiosk", 0, 6, 22, 2],
		["hang", 7, 5, 10, "w", 9.0], ["hang", 7, 7, 17, "e", 13.0], ["hang", 7, 5, 16, "w", 5.0], ["hang", 7, 7, 4, "e", 7.0]]},
}
