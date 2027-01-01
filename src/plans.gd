class_name Plans
## Floor plans of the arenas City builds. Cells are 4 m, counted from the north-west corner; storeys from the street up.
## block: how many storeys, x0, z0, x1, z1, finish. dig: storeys from and to, rectangle. room, deck: storey, rectangle. stair: storey it starts
## on, its lower cell, the way it climbs (two cells long). pad: storey, x, z of the pad and of the landing. bare: a deck cell without railings.
## A hole in the ground (rim: the storey the ground is on) also has: ledge: storey, x, z, side of the cell its wall is on. hole: storeys from and to,
## x, z of a chimney through a room's floor. hook: height in storeys, x, z, the cell it throws you to, side its crane stands on. mark, lantern: height, x, z, side.
## thing: what, storey, x, z, quarter turns. heavy: storey, x, z. sign: words, storey, x, z, side of the cell it hangs on, shape, colour.
## sea: the lowest storey is a sea of molten rock, and this is the storey people walk on. line: x0, x1, z, the way it runs, what it does. Plant reads those.
## abyss: there is nothing under the lowest storey, and whoever is lower than this is out. room: how far beyond the plan one can still fly. Citadel reads those, pylons and spires.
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
	"longdrop": {size = [22, 22, 7], tall = 4.5, coats = ["cut"], root = [10, 10], sky = 10.0, gaps = 62, lamp_e = 2.4, lamp_r = 8.0, lamp_gap = 11.0, lamps = ["ffc27a", "ffb060"], bulbs = ["ffd08a", "ffb86a", "ff9ab0"], rim = 4, ops = [
		["block", 4, 0, 0, 21, 21, "cut"], ["dig", 0, 3, 10, 7, 11, 14],
		# the bottom, where everybody starts: the floor of the shaft and a cave on either side of it
		["room", 0, 6, 6, 9, 9], ["room", 0, 12, 12, 15, 15],
		# houses round the mouth
		["block", 5, 4, 8, 7, 12, "rosa"], ["room", 4, 5, 8, 5, 11], ["room", 4, 6, 10, 6, 11], ["room", 4, 7, 10, 7, 10], ["room", 4, 4, 11, 4, 11],
		["block", 6, 17, 8, 20, 12, "ocker"], ["room", 4, 17, 10, 18, 10], ["room", 4, 18, 11, 18, 12],
		["block", 5, 14, 13, 17, 16, "chalk"], ["room", 4, 16, 13, 16, 16], ["room", 4, 14, 15, 15, 15],
		["block", 5, 8, 2, 12, 4, "ocker"], ["room", 4, 8, 3, 12, 3], ["room", 4, 10, 4, 10, 4],
		["block", 6, 15, 2, 18, 5, "rosa"], ["room", 4, 15, 4, 18, 4],
		["block", 5, 2, 2, 4, 5, "chalk"], ["block", 5, 2, 15, 5, 18, "ocker"], ["room", 4, 3, 16, 5, 16], ["room", 4, 3, 17, 3, 18],
		["block", 5, 9, 17, 12, 19, "rosa"], ["room", 4, 9, 18, 12, 18], ["room", 4, 10, 17, 10, 17], ["block", 5, 17, 18, 19, 20, "rosa"],
		# up the middle: a ledge on the right, one higher up on the left, and the hook
		["ledge", 1, 11, 10, "e"], ["ledge", 1, 11, 11, "e"], ["ledge", 2, 10, 10, "w"], ["ledge", 2, 10, 11, "w"], ["hook", 3.155, 10.5, 10.5, 12, 10, -1.0],
		# up either end: ledges all the way
		["ledge", 1, 10, 8, "w"], ["ledge", 2, 11, 8, "e"], ["ledge", 3, 10, 8, "w"], ["ledge", 4, 11, 8, "e"],
		["ledge", 1, 11, 13, "e"], ["ledge", 2, 10, 13, "w"], ["ledge", 3, 11, 13, "e"], ["ledge", 3, 11, 14, "e"], ["ledge", 4, 10, 13, "w"],
		# a chimney out of each cave, into a house, and a tunnel to it from the shaft
		["hole", 1, 4, 6, 9], ["ledge", 1, 6, 9, "e"], ["ledge", 2, 6, 9, "w"], ["ledge", 3, 6, 9, "e"], ["room", 2, 6, 11, 9, 11], ["room", 2, 6, 10, 6, 10],
		["hole", 1, 4, 15, 14], ["ledge", 1, 15, 14, "w"], ["ledge", 2, 15, 14, "e"], ["ledge", 3, 15, 14, "w"], ["room", 3, 12, 14, 13, 14], ["room", 3, 13, 13, 15, 13],
		# up on the roofs
		["stair", 4, 6, 14, "n"], ["stair", 4, 14, 18, "n"], ["stair", 5, 17, 14, "n"], ["stair", 4, 6, 2, "e"], ["stair", 5, 13, 3, "e"], ["stair", 4, 3, 7, "n"], ["stair", 4, 7, 17, "w"], ["stair", 4, 7, 19, "e"], ["stair", 4, 15, 20, "e"],
		["mark", 0, 10, 10.5, "w"], ["mark", 1, 11, 10.5, "e"], ["mark", 2, 10, 10, "w"], ["mark", 0, 11, 8, "e"], ["mark", 1, 10, 8, "w"], ["mark", 2, 11, 8, "e"], ["mark", 3, 10, 8, "w"], ["mark", 0, 10, 13, "w"], ["mark", 1, 11, 13, "e"], ["mark", 2, 10, 13, "w"], ["mark", 3, 11, 13, "e"],
		["mark", 0, 6, 9, "w"], ["mark", 1, 6, 9, "e"], ["mark", 2, 6, 9, "w"], ["mark", 3, 6, 9, "e"], ["mark", 0, 15, 14, "e"], ["mark", 1, 15, 14, "w"], ["mark", 2, 15, 14, "e"], ["mark", 3, 15, 14, "w"],
		["pipe", 10, 14, -1, 1], ["pipe", 11, 7, 1, -1],
		["lantern", 0, 10.5, 7, "n", 2.0], ["lantern", 0, 10.5, 14, "s", 2.0], ["lantern", 0, 11, 11.4, "e"], ["lantern", 1, 10, 12, "w", 2.0], ["lantern", 1, 11, 9, "e"], ["lantern", 2, 11, 12, "e"], ["lantern", 2, 10, 9, "w"], ["lantern", 1, 6, 9, "n", 2.0], ["lantern", 3, 6, 9, "n"], ["lantern", 1, 15, 14, "s"], ["lantern", 2, 15, 14, "n", 2.0], ["lantern", 0, 7.5, 6, "n"], ["lantern", 0, 6, 7, "w"], ["lantern", 0, 13.5, 15, "s"], ["lantern", 0, 15, 12.6, "e"],
		["heavy", 6, 19, 10], ["heavy", 6, 16, 4], ["heavy", 4, 2, 10], ["heavy", 4, 9, 15], ["heavy", 4, 13, 6], ["heavy", 3, 14, 13], ["heavy", 5, 4, 16],
		["thing", "dome", 5, 4.7, 10.8, 0], ["thing", "turret", 5, 6.8, 11.0, 0], ["thing", "silo", 4, 14.5, 10.4, 0, "rosa"], ["thing", "dome", 6, 17.1, 3.0, 0], ["thing", "turret", 5, 3, 2.4, 0], ["thing", "dome", 5, 3.2, 17.6, 0], ["thing", "turret", 5, 18.6, 19.4, 0], ["thing", "turret", 5, 11.6, 2.2, 0],
		["thing", "spoil", 4, 8.4, 14.6, 0], ["thing", "spoil", 4, 12.7, 16.0, 0], ["thing", "spoil", 4, 8.7, 6.2, 0],
		["thing", "wall", 4, 11, 16, 0, "rosa"], ["thing", "wall", 4, 9, 16, 1, "rosa"], ["thing", "wall", 4, 13, 8, 1, "chalk"], ["thing", "wall", 4, 7, 6, 0, "ocker"], ["thing", "wall", 4, 11, 5.7, 0, "ocker"], ["thing", "wall", 4, 2, 8, 0, "chalk"], ["thing", "wall", 4, 2, 13, 0, "rosa"], ["thing", "wall", 4, 19, 14, 0, "chalk"], ["thing", "wall", 4, 18, 16, 1, "ocker"], ["thing", "wall", 4, 19, 6.6, 0, "rosa"],
		["thing", "jars", 4, 8, 9, 0], ["thing", "jars", 4, 12, 12, 1], ["thing", "jars", 4, 16, 7, 0], ["thing", "crates", 4, 8, 12, 1], ["thing", "crates", 4, 12, 7, 0], ["thing", "crates", 4, 16, 17, 1], ["thing", "tub", 4, 6, 6, 0], ["thing", "tub", 4, 13, 1, 0], ["thing", "tub", 4, 12, 20, 0], ["thing", "tub", 4, 1, 20, 0], ["thing", "tub", 4, 20, 16, 0], ["thing", "kiosk", 4, 13, 5, 0], ["thing", "tank", 4, 20, 3, 0], ["thing", "tank", 4, 1, 12, 0], ["thing", "tank", 4, 7, 20, 0],
		["thing", "tank", 6, 18, 9, 0], ["thing", "solar", 6, 20, 12, 0], ["thing", "solar", 6, 19, 12, 0], ["thing", "solar", 5, 10, 18, 0], ["thing", "solar", 5, 9, 4, 0], ["thing", "tank", 5, 16, 15, 0], ["thing", "jars", 5, 14, 14, 0],
		["thing", "crates", 0, 7, 7, 0], ["thing", "jars", 0, 9, 6, 1], ["thing", "crates", 0, 13, 14, 1], ["thing", "jars", 0, 12, 15, 0], ["thing", "crates", 0, 11, 9, 1], ["thing", "jars", 2, 8, 11, 1]]},
	"plant": {size = [26, 20, 4], tall = 4.5, sea = 1, coats = ["forge", "works"], root = [13, 10], sky = 5.0, hall = [2, 23, 8, 13, [1.5, 5.5, 8.5, 11.5, 14.5, 17.5, 20.5, 23.5]], loop = [5.4, 9.62, 19.6, 11.38, 8.42], boards = [[2, Vector2i(4, 9), "e", "DAYS WITHOUT|INCIDENT:  0"], [2, Vector2i(21, 12), "w", "QUALITY IS|A FEELING"], [1, Vector2i(4, 12), "e", "BONKED TODAY:|MOST OF YOU"]], floors = 8, lamp_e = 2.8, lamp_r = 9.0, lamp_gap = 11.0, lamps = ["ffd9a8", "ffc88a", "d8ecff"], gaps = 30, ops = [
		# three piers over the melt: furnaces to the north, the hall in the middle, dispatch to the south
		["block", 1, 2, 2, 23, 5, "forge"], ["block", 1, 2, 8, 23, 13, "forge"], ["block", 1, 2, 16, 23, 18, "forge"],
		["deck", 1, 4, 6, 4, 7], ["deck", 1, 12, 6, 13, 7], ["deck", 1, 21, 6, 21, 7], ["deck", 1, 3, 14, 3, 15], ["deck", 1, 9, 14, 9, 15], ["deck", 1, 16, 14, 16, 15], ["deck", 1, 22, 14, 22, 15],
		# west end of the hall: offices, with the control room above. East end: the press shop
		["block", 4, 2, 9, 4, 12, "works"], ["room", 1, 3, 9, 3, 12], ["room", 1, 4, 10, 4, 11], ["room", 2, 2, 10, 4, 11], ["room", 3, 3, 10, 4, 11],
		["block", 3, 21, 9, 23, 12, "works"], ["room", 1, 22, 9, 22, 12], ["room", 1, 21, 10, 21, 11], ["room", 2, 21, 10, 22, 11],
		["block", 2, 2, 17, 4, 18, "works"], ["room", 1, 3, 17, 4, 17], ["block", 2, 21, 17, 23, 18, "works"], ["room", 1, 21, 17, 22, 17],
		# gantries round and across the lines
		["deck", 2, 5, 8, 15, 8], ["deck", 2, 10, 13, 20, 13], ["deck", 2, 5, 8, 5, 11], ["deck", 2, 10, 9, 10, 13], ["deck", 2, 15, 8, 15, 13], ["deck", 2, 20, 10, 20, 13],
		["stair", 1, 18, 8, "w"], ["stair", 1, 7, 13, "e"], ["deck", 2, 16, 8, 16, 8], ["deck", 2, 9, 13, 9, 13],
		# over the north channel to the charging floor, over the south one to the yard
		["deck", 2, 10, 5, 10, 7], ["deck", 2, 9, 5, 16, 5], ["stair", 1, 18, 5, "w"], ["deck", 2, 15, 14, 15, 16], ["deck", 2, 13, 16, 15, 16], ["stair", 1, 18, 16, "w"], ["deck", 2, 16, 16, 16, 16],
		# the high road, hung from the roof
		["stair", 2, 13, 8, "w"], ["deck", 3, 11, 8, 11, 9], ["deck", 3, 5, 10, 20, 10], ["deck", 2, 16, 10, 19, 10], ["stair", 2, 20, 12, "n"], ["deck", 3, 8, 11, 8, 11], ["stair", 3, 7, 11, "w"], ["deck", 4, 5, 11, 5, 11],
		["line", 6, 9, 9, 1, "body"], ["line", 11, 14, 9, 1, "arms"], ["line", 16, 19, 9, 1, "head"], ["line", 16, 19, 12, -1, "paint"], ["line", 11, 14, 12, -1, "wake"], ["line", 6, 9, 12, -1, "gun"],
		["furnace", 6.0, 3.2], ["furnace", 12.5, 3.2], ["furnace", 19.0, 3.2],
		["thing", "pod", 1, 8.7, 18.12, 2], ["thing", "pod", 1, 12.9, 18.12, 2], ["parade", 16.0, 17.9, 6, 2, 0], ["thing", "ladle", 1, 3.0, 3.6, 1, "round"], ["thing", "ladle", 1, 9.2, 4.2, 0, "round"], ["thing", "ingots", 1, 22.4, 2.6, 0], ["thing", "ingots", 1, 15.6, 2.4, 1], ["thing", "ingots", 1, 21.6, 4.2, 1], ["thing", "crates", 1, 18, 17, 0], ["thing", "crates", 1, 5, 16, 1], ["thing", "crates", 1, 20.0, 9.0, 0], ["thing", "vent", 2, 21.4, 17.6, 0], ["thing", "vent", 2, 2.6, 17.6, 1],
		["pad", 1, 2, 5, 2, 9, 5], ["pad", 1, 23, 8, 3, 22, 10], ["pad", 1, 8, 16, 2, 10, 13], ["pad", 1, 6, 18, 2, 3, 18], ["pad", 1, 19, 18, 2, 22, 18], ["pad", 1, 11, 18, 2, 13, 16], ["pad", 1, 9, 2, 2, 11, 5],
		["heavy", 4, 3, 10], ["heavy", 3, 22, 10], ["heavy", 1, 16, 3], ["heavy", 1, 12, 17], ["heavy", 2, 10, 6], ["heavy", 3, 13, 10], ["heavy", 1, 3, 10]]},
	"brood": {size = [22, 22, 4], tall = 4.5, sea = 1, makes = "xeno", coats = ["hive", "hive"], root = [9, 13], sky = 5.0, loop = [8.72, 8.72, 12.28, 12.28, 10.1], floors = 8, lamp_e = 2.4, lamp_r = 8.0, lamp_gap = 13.0, lamps = ["8dff7a", "b9ff9a", "b48cff"], gaps = 34, ops = [
		# the heart in the middle, four nurseries round it, and four mounds between those
		["block", 1, 8, 8, 13, 13, "hive"], ["block", 1, 2, 3, 7, 6, "hive"], ["block", 1, 14, 3, 19, 6, "hive"], ["block", 1, 2, 15, 7, 18, "hive"], ["block", 1, 14, 15, 19, 18, "hive"],
		["block", 1, 2, 9, 5, 12, "hive"], ["block", 1, 16, 9, 19, 12, "hive"], ["block", 1, 9, 2, 12, 5, "hive"], ["block", 1, 9, 16, 12, 19, "hive"],
		["block", 2, 2, 9, 3, 12, "hive"], ["block", 2, 18, 9, 19, 12, "hive"], ["block", 2, 10, 2, 11, 3, "hive"], ["block", 2, 10, 18, 11, 19, "hive"],
		# over the melt: from the heart to the mounds, and from island to island all the way round
		["deck", 1, 6, 9, 7, 9], ["deck", 1, 14, 12, 15, 12], ["deck", 1, 12, 6, 12, 7], ["deck", 1, 9, 14, 9, 15],
		["deck", 1, 3, 7, 3, 8], ["deck", 1, 18, 7, 18, 8], ["deck", 1, 4, 13, 4, 14], ["deck", 1, 17, 13, 17, 14], ["deck", 1, 8, 3, 8, 3], ["deck", 1, 13, 5, 13, 5], ["deck", 1, 8, 17, 8, 17], ["deck", 1, 13, 18, 13, 18],
		# the ring round the heart, and its ways up and out to the mounds
		["deck", 2, 7, 7, 14, 7], ["deck", 2, 7, 14, 14, 14], ["deck", 2, 7, 7, 7, 14], ["deck", 2, 14, 7, 14, 14], ["stair", 1, 8, 12, "s"], ["stair", 1, 13, 9, "n"], ["stair", 1, 7, 4, "s"], ["deck", 2, 7, 6, 7, 6], ["stair", 1, 14, 17, "n"], ["deck", 2, 14, 15, 14, 15],
		["deck", 2, 4, 10, 6, 10], ["deck", 2, 15, 10, 17, 10], ["deck", 2, 11, 4, 11, 6], ["deck", 2, 10, 15, 10, 17],
		# the high road, from one mound to the other
		["stair", 2, 3, 12, "n"], ["deck", 3, 3, 8, 3, 10], ["deck", 3, 3, 8, 18, 8], ["deck", 3, 18, 8, 18, 10], ["stair", 2, 18, 12, "n"], ["deck", 2, 2, 13, 3, 13], ["deck", 2, 18, 13, 19, 13], # both flights have a landing at their foot: there was only the melt
		["furnace", 10.5, 10.5], ["line", 3, 6, 4, 1, "body"], ["line", 15, 18, 4, 1, "arms"], ["line", 15, 18, 17, -1, "head"], ["line", 3, 6, 17, -1, "wake"],
		["rib", 2.4, 6.425, 1], ["rib", 5.6, 6.425, 1], ["rib", 15.4, 6.425, 1], ["rib", 18.6, 6.425, 1], ["rib", 2.4, 14.575, -1], ["rib", 5.6, 14.575, -1], ["rib", 15.4, 14.575, -1], ["rib", 18.6, 14.575, -1],
		["thing", "husks", 1, 10.5, 3.95, 0], ["thing", "husks", 1, 10.5, 17.05, 2], ["thing", "husks", 1, 3.95, 11.6, 1], ["thing", "husks", 1, 17.05, 9.4, 3],
		["thing", "eggs", 1, 13, 13, 1], ["thing", "eggs", 1, 2.1, 3.0, 0], ["thing", "eggs", 1, 19, 6, 1], ["thing", "eggs", 1, 2, 18, 0], ["thing", "eggs", 1, 9, 19, 1], ["thing", "eggs", 1, 5, 9, 0], ["thing", "eggs", 1, 16, 12, 0], ["thing", "eggs", 1, 12, 2, 1],
		["thing", "basin", 1, 8.3, 8.4, 0], ["thing", "basin", 1, 19.0, 18.0, 0], ["thing", "gill", 2, 2, 9, 0], ["thing", "gill", 2, 19, 9, 0], ["thing", "gill", 2, 10, 2, 0], ["thing", "gill", 2, 11, 19, 0],
		["pad", 1, 9, 5, 2, 10, 3], ["pad", 1, 12, 16, 2, 11, 18], ["pad", 1, 2, 6, 3, 3, 9], ["pad", 1, 19, 15, 2, 19, 12], ["pad", 1, 5, 12, 2, 7, 13], ["pad", 1, 16, 9, 3, 14, 8],
		["heavy", 3, 10, 8], ["heavy", 2, 2, 12], ["heavy", 2, 19, 11], ["heavy", 1, 12, 10], ["heavy", 1, 9, 17], ["heavy", 1, 9, 3]]},
	"meridian": {size = [26, 18, 4], tall = 4.5, sea = 1, abyss = -22.0, room = 14.0, coats = ["alloy"], root = [10, 8], sky = 16.0, floors = 6, lamp_e = 2.0, lamp_r = 9.0, lamp_gap = 11.0, lamps = ["dcecff"], gaps = 45,
		pylons = [[-2.8, -0.8, 46.0, 3.0, "azure"], [-3.6, 8.5, 64.0, 3.8, "azure"], [-2.8, 17.8, 46.0, 3.0, "azure"], [7.5, -3.2, 36.0, 2.6, "azure"], [7.5, 20.2, 36.0, 2.6, "azure"], [27.8, 17.8, 46.0, 3.0, "amber"], [28.6, 8.5, 64.0, 3.8, "amber"], [27.8, -0.8, 46.0, 3.0, "amber"], [17.5, 20.2, 36.0, 2.6, "amber"], [17.5, -3.2, 36.0, 2.6, "amber"]],
		orbit = {at = 205.0, far = 760.0, y = -240.0, r = 760.0, w = 58.0, turn = 0.5, lean = -0.22, from = 0.5, to = 2.35},
		spires = [[8.0, 640.0, 620.0, 46.0], [64.0, 520.0, 330.0, 26.0], [118.0, 760.0, 560.0, 40.0], [171.0, 560.0, 380.0, 30.0], [232.0, 700.0, 700.0, 52.0], [300.0, 600.0, 360.0, 28.0]], ops = [
		# what everybody stands on: a base at either end, a lane along either side, and the middle. The two openings between them make it an eight
		["block", 1, 1, 2, 6, 15, "azure"], ["block", 1, 19, 2, 24, 15, "amber"], ["block", 1, 7, 2, 9, 4, "azure"], ["block", 1, 16, 13, 18, 15, "amber"], ["block", 1, 7, 13, 9, 15, "azure"], ["block", 1, 16, 2, 18, 4, "amber"], ["block", 1, 10, 2, 15, 15, "alloy"],
		# the keeps: a hall open to the yard, a gun room above it, and the roof
		["block", 3, 1, 6, 3, 11, "azure"], ["block", 3, 22, 6, 24, 11, "amber"], ["room", 1, 2, 6, 2, 11], ["room", 1, 23, 6, 23, 11], ["room", 1, 3, 7, 3, 10], ["room", 1, 22, 7, 22, 10], ["room", 2, 2, 7, 3, 10], ["room", 2, 22, 7, 23, 10],
		# a gallery from each keep along its own lane to the middle; a flight of steps up to it from the yard, and round the corner a perch over the other lane
		["deck", 2, 4, 2, 4, 12, "azure"], ["deck", 2, 21, 5, 21, 15, "amber"], ["deck", 2, 5, 2, 12, 2, "azure"], ["deck", 2, 13, 15, 20, 15, "amber"], ["deck", 2, 12, 3, 12, 6, "azure"], ["deck", 2, 13, 11, 13, 14, "amber"], ["stair", 1, 4, 14, "n"], ["stair", 1, 21, 3, "s"], ["block", 2, 1, 13, 2, 15, "azure"], ["block", 2, 23, 2, 24, 4, "amber"], ["deck", 2, 3, 12, 3, 13, "azure"], ["deck", 2, 22, 4, 22, 5, "amber"],
		# the middle: a platform everybody can see, a passage under it, and steps up to it from either lane
		["block", 2, 11, 7, 14, 10, "alloy"], ["room", 1, 11, 8, 14, 9], ["stair", 1, 11, 5, "s"], ["stair", 1, 14, 12, "n"],
		# bridges over the openings, from yard to passage. Nothing at their sides
		["deck", 1, 7, 8, 9, 9, "azure"], ["deck", 1, 16, 8, 18, 9, "amber"], ["bare", 1, 7, 8], ["bare", 1, 18, 9], ["bare", 1, 8, 8], ["bare", 1, 17, 9], ["bare", 1, 9, 8], ["bare", 1, 16, 9], ["bare", 1, 7, 9], ["bare", 1, 18, 8], ["bare", 1, 8, 9], ["bare", 1, 17, 8], ["bare", 1, 9, 9], ["bare", 1, 16, 8], ["bare", 2, 12, 4], ["bare", 2, 13, 13], ["bare", 2, 8, 2], ["bare", 2, 17, 15], ["bare", 2, 9, 2], ["bare", 2, 16, 15],
		# what stops the eye: a pair of towers either side of each bridgehead, and in every lane one thing on the left and one on the right, so that nobody sees down the whole of it
		["block", 4, 6, 6, 6, 6, "azure"], ["block", 4, 6, 11, 6, 11, "azure"], ["block", 4, 19, 11, 19, 11, "amber"], ["block", 4, 19, 6, 19, 6, "amber"], ["block", 2, 7, 3, 7, 4, "azure"], ["block", 2, 18, 13, 18, 14, "amber"], ["block", 2, 10, 2, 10, 3, "alloy"], ["block", 2, 15, 14, 15, 15, "alloy"], ["block", 4, 16, 3, 16, 4, "amber"], ["block", 4, 9, 13, 9, 14, "azure"],
		["hole", 4, 4, 6, 6], ["hole", 4, 4, 6, 11], ["hole", 4, 4, 19, 11], ["hole", 4, 4, 19, 6], ["hole", 4, 4, 16, 3], ["hole", 4, 4, 16, 4], ["hole", 4, 4, 9, 13], ["hole", 4, 4, 9, 14],
		# cover
		["thing", "m_fin", 1, 18.0, 2.2, 1, "amber"], ["thing", "m_fin", 1, 7.0, 14.8, 3, "azure"], ["thing", "m_slab", 1, 12.5, 3.4, 0, "alloy"], ["thing", "m_slab", 1, 12.5, 13.6, 2, "alloy"], ["thing", "m_slab", 1, 5.6, 7.0, 1, "azure"], ["thing", "m_slab", 1, 19.4, 10, 3, "amber"], ["thing", "m_slab", 1, 5.2, 10.2, 1, "azure"], ["thing", "m_slab", 1, 19.8, 6.8, 3, "amber"], ["thing", "m_fin", 1, 5.4, 4.4, 0, "azure"], ["thing", "m_fin", 1, 19.6, 12.6, 2, "amber"], ["thing", "m_slab", 1, 8.0, 8.5, 1, "azure"], ["thing", "m_slab", 1, 17, 8.5, 3, "amber"], ["thing", "m_slab", 2, 13.7, 7.5, 1, "alloy"], ["thing", "m_slab", 2, 11.3, 9.5, 3, "alloy"], ["thing", "m_slab", 1, 10.0, 11.4, 0, "alloy"], ["thing", "m_slab", 1, 15, 5.6, 2, "alloy"], ["thing", "m_slab", 3, 2.6, 8.5, 1, "azure"], ["thing", "m_slab", 3, 22.4, 8.5, 3, "amber"],
		# lifts: up to the keep's roof, over the opening to the other side's perch, and out of the lane up to the middle
		["pad", 1, 6, 13, 3, 2, 10], ["pad", 1, 19, 4, 3, 23, 7], ["pad", 1, 10, 6, 2, 4, 3], ["pad", 1, 15, 11, 2, 21, 14], ["pad", 1, 10, 15, 2, 2, 15], ["pad", 1, 15, 2, 2, 23, 2],
		["ward", 2, 24, 2, 24, 4, "e"], ["ward", 2, 1, 13, 1, 15, "w"], ["ward", 3, 1, 6, 1, 11, "w"], ["ward", 3, 24, 6, 24, 11, "e"],
		["heavy", 2, 12.5, 8.5], ["heavy", 2, 1, 13], ["heavy", 2, 24, 4], ["heavy", 1, 14.2, 3.4], ["heavy", 1, 10.8, 13.6], ["heavy", 3, 1, 7], ["heavy", 3, 24, 10]]},
}
