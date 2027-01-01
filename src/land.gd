class_name Land extends RefCounted
## The ground of the open arenas, baked into one height map that the mesh, the paths and the buildings all read.
## Without a plan it is rolling mesas from noise. With one it is a valley: a river, banks, terraces, benches and cliffs,
## roads that climb them, level plots for buildings, and a landscape that carries on beyond the fence.

## tables: flat-topped rocks to stand on, as [shape, x, z, height of the top, bearing]. dry: [how far down the river bed is dry, its height there].
## river: [z, x, half width]. east/west: where each shape begins, going down the river. shapes: steps up from the bank as
## [distance, rise, width, layers, how much it wanders]. sites: [kind, x, z, bearing, level radius, height (optional)].
## stacks: standing rocks as [x, z, height, thickness, how much heavier the top is].
## bridges: [arches, x0, z0, x1, z1, deck height]. roads: half width, then points [x, z, height (optional)].
## walls, pipes, poles, rows (solar panels) and brooks follow lines of points.
const PLANS := {
	"verdant": {
		river = [[-150, -8, 8], [-124, -10, 12], [-104, -14, 13], [-80, -17, 9], [-50, -6, 8.5], [-15, 9, 12], [12, 13, 17], [40, 5, 12], [66, -6, 9.5], [95, -6, 10], [124, 2, 11], [150, 6, 12], [240, -14, 18], [420, 30, 30], [700, -40, 44], [1500, 60, 80]],
		east = [[-150, "cliff"], [-58, "terrace"], [88, "hill"]], west = [[-150, "cliff"], [-70, "bench"], [84, "low"]],
		shapes = {
			"cliff": [[20, 8.4, 8.0, 3, 1.0], [60, 9.0, 9.0, 3, 1.0]], "bench": [[21, 8.4, 7.5, 3, 0.8], [62, 10.0, 9.0, 3, 1.0]], "low": [[24, 4.4, 5.0, 2, 1.0], [54, 7.0, 8.0, 3, 1.0]],
			"terrace": [[27, 1.7, 1.3, 1, 0.30], [38, 1.7, 1.3, 1, 0.30], [49, 1.7, 1.3, 1, 0.30], [60, 1.7, 1.3, 1, 0.30], [71, 1.7, 1.3, 1, 0.30]], "hill": [[26, 3.6, 16.0, 1, 1.0], [54, 5.0, 8.0, 2, 1.0]]},
		rim = [122.0, 31.0], head = [-121.0, 34.0], mouth = 133.0,
		sites = [["dome", -50, -14, 80, 11.5, 9.2], ["dome", 97, 44, -100, 11.5, 9.6], ["pods", -47, 40, 60, 9.0, 9.2], ["pods", 38, -88, -60, 8.5, 1.6], ["helix", 98, -34, -60, 8.5, 9.6], ["lattice", 42, 101, 0, 8.0, 4.6], ["lattice", -44, 103, 0, 8.0, 5.0],
			["podium", 13, 10, 20, 6.5, 0.0], ["podium", -52, 14, 45, 6.0, 9.2], ["podium", 62, -74, 10, 6.0, 9.4], ["podium", 4, 118, 0, 6.0, 1.4], ["ruin", 30, 44, 20, 5.0], ["ruin", -20, 88, 100, 5.0], ["ruin", 22, -60, 200, 5.0], ["vat", 44, 74, 0, 4.5], ["vat", -38, -80, 0, 4.5, 9.2]],
		bridges = [[5, 25.5, -52, -39.5, -47, 9.2], [3, 17.5, 62, -28.5, 69, 6.2]],
		roads = [
			[2.6, [13, -112], [12, -90], [6, -76], [14, -58], [22, -40], [32, -20], [40, 0], [42, 20], [31, 40], [21, 54], [22, 74], [21, 96], [24, 118]],
			[2.3, [40, 2], [50, 14], [60, 26], [72, 28], [84, 16], [90, -2], [89, -22], [78, -38], [58, -48], [40, -52, 9.2], [30, -52, 9.2]],
			[2.2, [84, 16], [92, 28], [97, 44], [88, 62], [70, 72], [48, 64], [32, 61, 6.2], [20, 62, 6.2]],
			[2.3, [-35, -47, 9.2], [-46, -46, 9.2], [-50, -30], [-39, -14], [-42, 8], [-40, 26], [-37, 42], [-44, 58], [-36, 70, 6.2], [-27, 69, 6.2]],
			[2.2, [-46, -46, 9.2], [-52, -64], [-46, -84], [-40, -98], [-31, -108], [-27, -118]],
			[2.2, [-36, 70, 6.2], [-40, 88], [-30, 104], [-14, 112], [-12, 120]], [2.0, [-14, 62], [-16, 78], [-14, 94], [-14, 112]], [2.0, [21, 96], [34, 96], [42, 101]], [2.0, [-40, 88], [-44, 103]], [2.0, [12, -90], [26, -92], [38, -88]], [2.0, [90, -22], [98, -34]]],
		walls = [[1.1, [9, -104], [8, -92], [2, -78]], [1.1, [18, -58], [26, -42], [30, -34]], [1.1, [36, -20], [44, -2], [47, 8]], [1.1, [28, -20], [35, -4], [37, 12]], [1.6, [46, 22], [36, 38], [30, 46]], [1.1, [17, 74], [16, 90], [18, 104]], [1.1, [26, 78], [25, 92]], [1.1, [-34, -30], [-34, -8], [-37, 8]], [1.1, [-36, 14], [-35, 30], [-32, 44]], [1.6, [-46, 24], [-54, 30]], [1.1, [-46, -66], [-41, -82]], [1.1, [56, -44], [76, -34], [84, -22]], [1.6, [93, 14], [104, 20]]],
		pipes = [[0.21, [17, -100], [16, -84], [10, -74], [18, -62]], [0.24, [47, 4], [46, 22], [38, 36], [28, 52]], [0.21, [-56, -34], [-56, 4]], [0.18, [102, -26], [103, 30]]],
		poles = [[18, -108], [17, -86], [11, -70], [19, -50], [29, -32], [38, -12], [47, 10], [44, 30], [27, 52], [27, 76], [26, 100]],
		rows = [[60, -30, 60, 60, 3], [71, -34, 71, 56, 3], [83, 58, 83, 76, 2]], crops = [[31, -44, 72], [42, -44, 74], [53, -44, 70]],
		brooks = [[[-122, 16], [-92, 14], [-66, 18], [-44, 21], [-22, 20]]], falls = [[-9, -141, 0, 1, 9.0], [-112, -76, 1, 0, 6.0], [118, -96, -1, 0, 8.0]],
		arches = [["natural", 48, -106, 20, 1.0, 0.0]], pads = 7, fill = 24,
		trusses = [[-48.5, -100, 20, -100, 9.9, 9.3, "rope"], [-35.6, -84, 23.5, -86, 8.9, 8.9, "rope"]],
		props = [["root_0_115", 8, -24, 4, 0.4], ["root_1_64", -31, 20, 186, 0.8], ["root_0_90", 4, 92, 172, 0.0], ["root_1_80", 60, 30, 20], ["root_0_70", -60, -74, 60], ["root_1_110", -26, -122, 170, 0.0]],
		far = [["aqueduct_9_150_160", 3, 153, 0, 13.0, 1.0], ["root_0_100", 24, 214, 12, -2.0, 2.6], ["root_1_100", -86, 236, 20, 0.0, 2.8], ["helix", 92, 268, 0, 6.0, 2.8], ["root_0_100", 150, 90, 110, 26.0, 1.8], ["root_1_100", -150, -10, -70, 22.0, 1.7], ["root_0_100", -40, 380, 30, -4.0, 4.4], ["lattice", -96, 300, 40, 6.0, 2.2], ["aqueduct_9_150_160", 20, 420, 14, 22.0, 2.2]]},
	"vesper": { # a dry rift between flat-topped shelves; it opens on a lagoon and a plain full of towers
		river = [[-150, -34, 6], [-122, -26, 8], [-99, -10, 10], [-78, 10, 10], [-56, 17, 10], [-26, 17, 10], [8, 7, 11], [38, -5, 12], [70, -11, 14], [98, -6, 20], [122, 0, 32], [150, 0, 46], [260, -14, 90], [420, -24, 130], [700, 0, 170], [1500, 0, 240]], dry = [84.0, 1.1],
		east = [[-150, "high"], [-66, "shelf"], [2, "steps"], [44, "shelf"], [96, "shore"]], west = [[-150, "shelf"], [-34, "steps"], [22, "shelf"], [92, "shore"]],
		shapes = {
			"high": [[2.5, 15.6, 5.5, 5, 0.45], [58, 6.0, 7.0, 3, 1.0]], "shelf": [[2.5, 10.4, 4.0, 4, 0.45], [36, 4.2, 4.0, 2, 0.9], [66, 6.0, 7.0, 3, 1.0]],
			"steps": [[3, 5.0, 3.0, 2, 0.5], [16, 5.4, 3.5, 2, 0.6], [44, 4.2, 4.0, 2, 0.9], [72, 6.0, 7.0, 3, 1.0]], "shore": [[8, 3.2, 6.0, 2, 1.0], [40, 5.0, 7.0, 3, 1.0]]},
		rim = [126.0, 17.0], head = [-126.0, 27.0], mouth = 137.0, wide = [84.0, 1.1, 15.0, 12.0], bridge = "slim",
		sites = [["horn_a", 65, 4, 10, 13.0, 14.8], ["horn_b", 98, -10, 24, 10.0], ["horn_c", -78, 40, -6, 11.0], ["horn_d", -76, 0, 14, 10.0], ["horn_s", -72, -34, 172, 14.0], ["horn_b", 60, 70, -14, 11.0], ["horn_s", 78, -52, 60, 14.0], ["horn_s", -62, 88, 200, 14.0], ["horn_d", 44, 108, 150, 10.0], ["horn_b", -92, -84, 190, 10.0],
			["podium", 18, 96, 0, 6.0], ["podium", -54, 14, 10, 6.0], ["horn_e", -23, -61, 10, 3.6], ["horn_e", 44, -40, 24, 3.6], ["horn_e", -30, 46, -30, 3.6], ["horn_t", 25, -66, 0, 3.6], ["horn_t", -24, -78, 0, 3.6], ["horn_e", 6, 84, 100, 3.6], ["horn_e", -34, -100, 200, 3.6], ["horn_t", 52, 36, 0, 3.6]],
		tables = [["a", 17.5, -80.5, 13.0, 30], ["c", 27.5, -30, 10.7, 84], ["b", 42, -74, 16.6, 20], ["b", 36, -98, 21.0, 100], ["a", -8.5, -72, 10.4, 200], ["c", -13, 4, 10.4, 70], ["d", -30, -52, 13.4, 40], ["a", 23, 22, 10.2, 120], ["d", 14, -52, 3.8, 0], ["d", 11, -8, 4.2, 70], ["d", -6, 56, 4.2, 140], ["b", -44, -76, 15.0, 60], ["c", 10, 66, 9.8, 100], ["b", 40, 60, 19.0, 10], ["d", -40, 74, 15.0, 90]],
		bridges = [[5, 38, -60, -5, -52, 10.6], [5, 25, 17, -15, 25, 10.6], [5, 12, 73, -34, 78, 9.4]],
		roads = [
			[2.2, [-29, -116], [-17, -102], [1, -82], [13, -60], [19, -36], [17, -14], [9, 6], [2, 26], [-6, 44], [-10, 62], [-8, 82], [-4, 100]],
			[2.3, [18, -114], [17, -98, 16.4], [31, -86, 16.2], [42, -74, 13.8], [43, -60, 10.6], [40, -34], [36, -10], [31, 14, 10.6], [30, 34], [22, 54], [18, 72, 9.6], [20, 96], [22, 116]],
			[2.3, [-54, -112], [-42, -94], [-30, -72], [-12, -51, 10.6], [-20, -24], [-24, 4], [-21, 26, 10.6], [-34, 42], [-38, 60], [-40, 79, 9.4], [-36, 98], [-32, 116]],
			[2.0, [18, -30, 1.2], [26, -22, 3.6], [32, -10, 7.4], [32, 4, 10.4]], [2.0, [15, -42, 1.2], [6, -38, 3.4], [-4, -34, 6.8], [-15, -34, 10.4]],
			[2.0, [0, 30, 1.2], [-10, 34, 3.6], [-20, 40, 7.4], [-32, 42, 10.4]], [2.0, [-9, 52, 1.2], [2, 56, 3.8], [12, 58, 7.0], [22, 56, 10.0]],
			[2.0, [40, -36, 10.8], [52, -30, 13.0], [60, -46], [58, -66], [46, -84], [30, -98], [17, -98, 16.4]], [2.0, [52, -30, 13.0], [74, -24], [92, -34], [96, -56]], [2.0, [31, 14, 10.6], [46, 20, 13.6], [52, 40], [70, 46], [76, 62]], [2.0, [52, 40], [44, 56], [46, 80], [30, 92], [20, 96]],
			[2.0, [-12, -51, 10.6], [-34, -46, 13.0], [-50, -52], [-60, -72], [-52, -92], [-42, -94]], [2.0, [-34, -46, 13.0], [-52, -22], [-54, 0], [-44, 16], [-24, 4]], [2.0, [-54, 0], [-60, 20], [-58, 50], [-46, 62], [-38, 60]]],
		props = [["horn_f", 12, -70, 0, 9.4], ["horn_f", 6.5, -65, 40, 8.0], ["horn_f", 24, -40, 80, 9.2], ["horn_f", 22, -14, 20, 9.8], ["horn_f", 16, -19, 60, 8.3], ["horn_f", 13, -2, 10, 10.0], ["horn_f", -3, 36, 30, 8.8], ["horn_f", 3, 44, 0, 9.8], ["horn_f", -14, 64, 50, 8.8], ["horn_f", -10, 89, 70, 7.8]],
		walls = [], pipes = [], poles = [], rows = [], falls = [], arches = [["natural", 11, -101, 40, 0.8, 0.0]], stacks = [[37, -89, 27.0, 6.0, 0.22]], pads = 8, fill = 14,
		far = [["horn_m", -104, 182, 0, 4.0, 2.3], ["horn_m", -152, 84, 40, 12.0, 1.7], ["horn_m", 58, 226, 0, 0.0, 1.6], ["horn_m", -196, 150, 40, 8.0, 1.5], ["horn_c", 4, 226, 0, -2.0, 0.9], ["horn_b", 66, 176, 8, -1.0, 1.0], ["horn_m", 96, 236, 20, 0.0, 1.1], ["horn_a", 178, 128, 0, 6.0, 1.0], ["slim_600", 0, 186, 0, 6.5, 2.7], ["horn_b", -196, 72, -10, 12.0, 1.1], ["horn_c", -176, 226, 10, 2.0, 0.9], ["horn_d", -52, 300, -20, -2.0, 1.3], ["horn_b", -92, 380, 0, -2.0, 1.4], ["horn_a", 150, 330, 0, 0.0, 1.5], ["horn_c", 60, 420, 0, -3.0, 1.2], ["horn_m", -20, 460, 0, 0.0, 2.2],
			["horn_a", 178, -30, -60, 14.0, 1.1], ["horn_c", -184, -40, 40, 14.0, 1.0], ["horn_b", 40, -196, 180, 20.0, 1.2], ["horn_d", -60, -190, 170, 20.0, 1.4], ["horn_m", 190, -130, 0, 16.0, 1.4], ["horn_b", -190, -130, 100, 16.0, 1.3]]},
	"overgrowth": {
		river = [[-150, 22, 7], [-118, 20, 10], [-86, 4, 10], [-52, -12, 9], [-18, -8, 13], [16, 12, 15], [50, 18, 11], [84, 4, 10], [118, -10, 12], [150, -6, 14], [260, 14, 22], [420, -24, 30], [700, 40, 44], [1500, -40, 80]],
		east = [[-150, "cliff"], [-64, "bench"], [30, "cliff"], [62, "ledge"], [98, "low"]], west = [[-150, "bench"], [-40, "cliff"], [48, "ledge"], [100, "low"]],
		shapes = {
			"cliff": [[18, 10.5, 6.0, 3, 1.0], [54, 11.0, 8.0, 3, 1.0]], "bench": [[20, 8.4, 6.0, 3, 0.9], [60, 11.0, 8.0, 3, 1.0]], "ledge": [[10, 4.4, 4.0, 2, 0.5], [42, 8.0, 7.0, 3, 1.0]], "low": [[24, 4.4, 5.0, 2, 1.0], [56, 7.0, 8.0, 3, 1.0]]},
		rim = [118.0, 40.0], head = [-119.0, 42.0], mouth = 133.0,
		sites = [["podium", 44, -92, 20, 6.0], ["podium", -62, -8, 45, 6.0], ["podium", 70, 40, 10, 6.0], ["podium", 12, 118, 0, 6.0, 1.4], ["podium", -4, 40, 30, 5.5], ["flare_38", 74, -20, 100, 8.0], ["gate", -52, -66, 60, 9.0], ["tendril_3_80", -62, 56, 70, 8.5], ["flare_46", 86, 72, -110, 9.0], ["ledge", 34, 14, 20, 8.0], ["flare_30", -20, -88, 0, 8.0],
			["ruin", 27, -84, 20, 5.0], ["ruin", 16, -34, 100, 5.0], ["ruin", 46, 6, 200, 5.0], ["ruin", -24, 14, 60, 5.0], ["ledge", -24, 100, 100, 8.0], ["ruin", 40, 84, 200, 5.0], ["ruin", -58, 24, 30, 5.0], ["gate", 62, -52, 10, 9.0]],
		props = [["tendril_0_110", -2, 12, 10, 0.0], ["tendril_0_90", 6, -78, 100, 0.0], ["tendril_1_120", 58, -10, 200], ["tendril_1_90", -44, -20, 20], ["tendril_2_100", 24, 34, 0, 0.0], ["tendril_2_120", -10, 66, 40, -0.4], ["tendril_0_120", -4, 108, 170, 0.0], ["tendril_1_130", 70, 100, 230], ["tendril_2_90", 2, -50, 70, 0.0]],
		bridges = [[5, 23.5, -51, -46.5, -46, 9.8], [3, 32.5, 73, -20.5, 78, 6.2]],
		roads = [
			[2.3, [38, -112], [37, -98], [25, -76], [10, -58], [8, -38], [14, -16], [28, 4], [38, 22], [38, 44], [31, 62], [24, 74], [20, 86], [17, 104], [12, 120]],
			[2.3, [-4, -112], [-12, -94], [-22, -74], [-32, -56], [-34, -30], [-33, -8], [-19, 14], [-12, 34], [-3, 56], [-12, 78], [-22, 98], [-32, 118]],
			[2.0, [38, 22], [45, 34, 4.6], [50, 45, 8.4], [58, 53], [70, 42], [80, 24], [82, 4], [76, -16], [62, -36], [48, -46], [38, -51, 9.8], [28, -51, 9.8]],
			[2.0, [-51, -46, 9.8], [-58, -36], [-64, -18], [-62, 6], [-54, 26], [-46, 42], [-37, 53, 8.0], [-24, 57, 4.2], [-12, 56]], [2.0, [-33, -8], [-43, 0, 5.0], [-51, 10, 9.0], [-56, 22]],
			[2.0, [37, 73, 6.2], [44, 71], [51, 64, 9.4], [58, 53]], [2.0, [-25, 78, 6.2], [-32, 74], [-37, 64, 8.4], [-40, 56, 9.0]], [2.0, [-51, -46, 9.8], [-52, -66]], [2.0, [25, -76], [38, -84, 5.5], [44, -92]], [2.0, [51, 64, 9.4], [68, 70], [84, 72]]],
		walls = [[1.1, [14, -50], [13, -36]], [1.1, [32, 10], [42, 22]], [1.1, [-28, -4], [-15, 14]], [1.6, [-68, -20], [-67, 2]], [1.1, [76, 24], [78, 6]], [1.1, [-18, 78], [-28, 98]], [1.1, [30, -98], [20, -78]]],
		pipes = [[0.24, [32, -106], [30, -92], [18, -70], [4, -50]], [0.24, [70, -10], [77, 6], [75, 26]]], poles = [], rows = [],
		falls = [[22, -141, 0, 1, 10.0], [-112, -90, 1, 0, 7.0], [112, -62, -1, 0, 8.0], [-112, 34, 1, 0, 5.0]],
		arches = [["natural", 13, -103, 4, 1.5, 0.0], ["natural", -80, 6, 74, 1.5, 11.0], ["natural", 92, 32, 100, 1.3, 11.0], ["natural", 44, 108, 30, 1.0, 3.0]],
		stacks = [[-46, 92, 58.0, 8.0, 0.30], [64, -78, 54.0, 8.0, 0.24], [-78, -44, 46.0, 7.0, 0.36]], pads = 9, fill = 14,
		far = [["tendril_0_100", 10, 178, 10, -2.0, 2.4], ["tendril_1_100", -56, 214, 150, 0.0, 2.6], ["tendril_0_100", 64, 300, 40, -4.0, 3.6], ["tendril_1_100", 120, 190, 210, 8.0, 2.2], ["flare_46", -30, 260, 20, -2.0, 1.8], ["flare_38", 44, 236, 120, -2.0, 1.5], ["flare_46", 150, 96, 60, 26.0, 1.4], ["tendril_1_100", -150, 60, 40, 30.0, 1.7], ["tendril_0_100", 156, -40, 100, 30.0, 1.9], ["flare_46", -158, -60, 100, 32.0, 1.4]]},
	"redline": {
		river = [[-150, 20, 7], [-120, 18, 9], [-85, 2, 10], [-45, -8, 9], [-5, -4, 13], [35, 12, 10], [75, 10, 9], [115, -6, 11], [150, -8, 12], [260, 20, 18], [420, -30, 26], [800, 40, 40], [1500, 0, 60]],
		east = [[-150, "low"], [-78, "bench"], [80, "low"]], west = [[-150, "bench"], [-30, "shelf"], [64, "cliff"]],
		shapes = {
			"cliff": [[22, 9.0, 8.0, 3, 1.0], [60, 11.0, 9.0, 3, 1.0]], "bench": [[24, 9.0, 8.0, 3, 0.8], [78, 9.0, 8.0, 3, 1.0]], "shelf": [[18, 4.2, 4.5, 2, 0.8], [44, 5.0, 5.0, 2, 0.8], [84, 9.0, 8.0, 3, 1.0]], "low": [[26, 4.6, 6.0, 2, 1.0], [56, 8.0, 8.0, 3, 1.0]]},
		rim = [120.0, 36.0], head = [-122.0, 38.0], mouth = 133.0,
		bridge = "haunch", sites = [["citadel", 62, -6, -90, 24.0, 9.6], ["monolith_44_0", -36, 34, 80, 14.0, 5.4], ["dome", -66, -22, 70, 11.5, 10.0], ["pods", 60, 58, -110, 8.5, 9.6], ["ledge", -48, -62, 40, 9.0, 9.8], ["ledge", 34, 42, 100, 8.0], ["vat", 28, -34, 0, 4.5], ["gate", -30, -8, 14, 8.0], ["monolith_52_1", 64, 98, -140, 15.0, 9.0], ["monolith_38_2", -80, -88, 62, 14.0, 10.0], ["monolith_60_2", 98, -92, -60, 15.0],
			["podium", -4, 4, 20, 6.0], ["podium", 44, 96, 45, 6.0], ["podium", -76, 24, 10, 6.0, 10.4], ["podium", 36, -100, 0, 6.0], ["keep", -46, 98, 60, 9.0], ["twall", 26, 14, 80, 5.0], ["twall", 30, -22, 100, 5.0], ["ruin", -22, -34, 30, 5.0], ["ruin", 30, 74, 200, 5.0], ["ledge", 74, -66, 0, 8.5, 9.6], ["gate", -78, 62, 70, 9.0]],
		bridges = [[5, 25.5, -50, -40.5, -44, 9.6], [3, 34.5, 74, -14.5, 82, 6.6]],
		roads = [
			[2.7, [32, -112], [24, -92], [18, -70], [16, -50], [22, -30], [22, -8], [22, 12], [30, 30], [32, 52], [27, 66], [20, 92], [14, 112], [16, 122]],
			[2.5, [32, -100], [44, -84], [48, -66], [44, -52, 9.6], [30, -50, 9.6]], [2.6, [44, -52, 9.6], [46, -36], [40, -6, 9.6], [44, 22], [52, 42], [56, 58], [50, 68], [40, 73, 6.6]], [2.2, [30, 52], [40, 73, 6.6], [44, 96]], [2.0, [48, -66], [62, -68], [74, -66]],
			[2.4, [-20, -112], [-34, -98], [-50, -84], [-56, -64], [-48, -44, 9.6], [-44, -44, 9.6]], [2.4, [-48, -44, 9.6], [-62, -38], [-66, -22, 10.0], [-68, -2], [-76, 24, 10.4], [-66, 40], [-52, 42], [-38, 32], [-28, 18], [-22, 0], [-24, -20], [-28, -40]], [2.2, [-36, 34], [-32, 54], [-26, 74], [-20, 82, 6.6]], [2.0, [-26, 74], [-38, 88], [-46, 98]], [2.0, [-24, -20], [-26, -60], [-20, -90], [-6, -112]], [2.0, [-28, 18], [-16, 40], [-10, 64], [-22, 100], [-24, 118]]],
		walls = [[1.1, [28, -88], [22, -70]], [1.1, [26, -12], [26, 4]], [1.6, [35, 30], [37, 46]], [1.1, [-18, 4], [-24, 16]], [1.1, [-62, 6], [-68, 14]], [1.1, [40, -44], [41, -28]], [1.1, [38, 14], [46, 34]], [1.1, [-50, -78], [-60, -66]]],
		pipes = [[0.30, [38, -104], [30, -88], [24, -66], [27, -46], [30, -30]], [0.30, [36, 20], [38, 50], [34, 64]], [0.26, [-60, -44], [-72, -36], [-76, -16]], [0.26, [-30, 50], [-28, 68]], [0.34, [84, 30], [84, 60]]],
		poles = [[36, -108], [27, -90], [23, -70], [21, -46], [27, -26], [17, -4], [28, 22], [37, 40], [36, 60], [24, 80], [22, 104]],
		rows = [[96, -44, 96, -76, 2], [70, 72, 88, 72, 2]], falls = [], arches = [["natural", -6, -76, 82, 1.15, 0.0], ["natural", 54, 116, 30, 1.0, 0.0], ["natural", -92, -64, 120, 1.0, 9.6]], pads = 7, fill = 26,
		trusses = [[-56, 8, -38, 21, 9.9, 5.9]],
		far = [["haunch_9_150_160", -8, 153, 0, 13.0, 1.0], ["monolith_60_0", 96, 232, 200, 14.0, 2.0], ["monolith_60_1", -92, 262, 160, 12.0, 2.2], ["citadel", -120, 420, 160, 40.0, 3.2], ["monolith_52_2", -168, 150, 120, 26.0, 1.7], ["monolith_52_0", 176, 60, -90, 30.0, 1.6], ["monolith_60_2", 30, 330, 180, 6.0, 2.6], ["monolith_44_0", 172, -60, -80, 30.0, 1.6], ["monolith_60_1", -172, -30, 95, 30.0, 1.5], ["monolith_60_0", 20, -176, 10, 34.0, 1.5]]}}

## The same valley seen in a mirror, with other things standing in it.
static func _mirrored(over: Dictionary) -> Dictionary:
	var s: Dictionary = PLANS[over.mirror].duplicate(true); var o := {}
	for k: String in ["river", "roads", "bridges", "arches", "stacks", "shapes", "rim", "head", "mouth", "pads", "fill"]: o[k] = s.get(k, [])
	o.east = s.west; o.west = s.east; o.sites = []; for k: String in ["walls", "pipes", "poles", "rows", "falls", "far"]: o[k] = []
	for q: Array in o.river: q[1] = -float(q[1])
	for r: Array in o.roads: for i in range(1, r.size()): r[i][0] = -float(r[i][0])
	for q: Array in o.bridges: q[1] = -float(q[1]); q[3] = -float(q[3])
	for q: Array in o.arches: q[1] = -float(q[1]); q[3] = -float(q[3])
	for q: Array in o.stacks: q[0] = -float(q[0])
	o.merge(over.duplicate(true), true); return o

var a: Arena
var p := {}
var n := 0
var step := 2.0
var half := 0.0
var beyond: Array[ArrayMesh] = [] # the land out of reach as it is drawn, for whatever is to stand on it
var g := PackedVector3Array()      # the grid, with a border of one extra point all round
var track := PackedFloat32Array()  # how trodden each point is
var trails: Array = []             # ways up, over and through for the bots: PackedVector3Array each
var road: PackedVector3Array = []  # one point every few metres of every road
var W := 0
var tone := PackedColorArray()        # how each point is coloured, (n + 1) a side

func _init(arena: Arena) -> void:
	a = arena; p = PLANS.get(a.cfg.get("plan", ""), {}).duplicate(true); if p.has("mirror"): p = _mirrored(p)
	step = 1.5 if p.size() else 2.0; half = float(a.cfg.size) * 0.5; n = int(a.cfg.size / step); W = n + 3
	g.resize(W * W); track.resize(W * W)
	g.clear(); for r: PackedVector3Array in Arena.share(W, _rows, 4): g.append_array(r)
	if p.size(): _plots(); _brooks(); _roads()

func _rows(z0: int, z1: int) -> PackedVector3Array:
	var o := PackedVector3Array()
	for z in range(z0 - 1, z1 - 1):
		var wz := z * step - half; var c := river(wz) if p.size() else Vector2.ZERO
		for x in range(-1, n + 2): var wx := x * step - half; o.append(Vector3(wx, _valley(wx, wz, c) if p.size() else _mesas(wx, wz), wz))
	return o

## Height of the ground, exactly as drawn.
func at(x: float, z: float) -> float:
	var fx := clampf((x + half) / step, -1.0, n + 0.999); var fz := clampf((z + half) / step, -1.0, n + 0.999); var ix := floori(fx); var iz := floori(fz); fx -= ix; fz -= iz
	var i := (iz + 1) * W + ix + 1; var A := g[i].y; var B := g[i + 1].y; var D := g[i + W].y; var C := g[i + W + 1].y
	if (ix + iz) & 1: return A + fx * (B - A) + fz * (C - B) if fx >= fz else A + fx * (C - D) + fz * (D - A)
	return A + fx * (B - A) + fz * (D - A) if fx + fz <= 1.0 else C + (1.0 - fx) * (D - C) + (1.0 - fz) * (B - C)

## The same for rows z0 to z1 of a square of m by m places, each `st` metres wide.
func strip(z0: int, z1: int, m: int, st: float, size: float) -> Array:
	var Y := PackedFloat32Array(); Y.resize((z1 - z0) * m); var k := 0
	for z in range(z0, z1): for x in m: Y[k] = at((x + 0.5) * st - size * 0.5, (z + 0.5) * st - size * 0.5); k += 1
	return [Y]

func worn(x: float, z: float) -> float:
	var ix := clampi(roundi((x + half) / step), -1, n + 1); var iz := clampi(roundi((z + half) / step), -1, n + 1); return track[(iz + 1) * W + ix + 1]

## Can this be reached on foot from a road? A guess, good enough to choose where things go.
func handy(q: Vector3, reach: float, rise := 3.0) -> bool:
	for r in road: if absf(r.x - q.x) < reach and absf(r.z - q.z) < reach and absf(r.y - q.y) < rise: return true
	return false

## The middle of the river and half its width, for a place along it.
func river(z: float) -> Vector2:
	var R: Array = p.river; var i := 0
	while i < R.size() - 2 and z > float(R[i + 1][0]): i += 1
	var u := clampf((z - float(R[i][0])) / (float(R[i + 1][0]) - float(R[i][0])), 0.0, 1.0); var q: Array = R[maxi(0, i - 1)]; var e: Array = R[mini(R.size() - 1, i + 2)]
	var s0 := (float(R[i + 1][1]) - float(q[1])) / maxf(1.0, float(R[i + 1][0]) - float(q[0])); var s1 := (float(e[1]) - float(R[i][1])) / maxf(1.0, float(e[0]) - float(R[i][0])); var L := float(R[i + 1][0]) - float(R[i][0]) # Hermite, so it bends smoothly
	var u2 := u * u; var u3 := u2 * u; return Vector2((2.0 * u3 - 3.0 * u2 + 1.0) * float(R[i][1]) + (u3 - 2.0 * u2 + u) * L * s0 + (3.0 * u2 - 2.0 * u3) * float(R[i + 1][1]) + (u3 - u2) * L * s1, lerpf(R[i][2], R[i + 1][2], smoothstep(0.0, 1.0, u)))

const MOLTEN := 2.9 # half the width of a river of lava
## The middle of the lava, which wanders inside the river bed.
func molten(z: float) -> float: var c := river(z); return c.x + sin(z * 0.071 + 1.0) * (c.y - 5.0) * 0.45 + a.noise.get_noise_1d(z * 2.2) * 2.4

# ---------------------------------------------------------------- shape

func _mesas(x: float, z: float) -> float:
	var nz := a.noise; var cfg := a.cfg; var m: float = cfg.mesa; var q := nz.get_noise_2d(x * 0.9, z * 0.9); var ramp := m * 0.0062 + 0.17 * (0.5 + 0.5 * nz.get_noise_2d(x * 0.6 + 900.0, z * 0.6))
	var h := smoothstep(0.02, 0.02 + ramp, q) * m + smoothstep(0.24, 0.24 + ramp, q) * m * 0.8 + nz.get_noise_2d(x * 5.0 + 50.0, z * 5.0) * 0.9
	if cfg.has("river"): h -= float(cfg.river) * (1.0 - smoothstep(0.012, 0.075, absf(nz.get_noise_2d(x * 0.42 + 300.0, z * 0.42 - 300.0)))) * (1.0 - smoothstep(-0.03, 0.03, q))
	return h + _beds(clampf((maxf(absf(x), absf(z)) / half - 0.86 + 0.05 * nz.get_noise_2d(x * 1.7, z * 1.7)) / 0.14, 0.0, 1.0), 5.0) * 46.0

## A slope broken into beds: a sheer face, then a ledge, and again.
static func _beds(u: float, k: float) -> float: var q := u * k; var i := floorf(q); return (i + smoothstep(0.0, 0.46, q - i)) / k

func _profile(S: Array, t: float, n1: float, n2: float) -> float:
	var y := 0.0
	for e: Array in S:
		var u := (t + (n1 * 15.0 + n2 * 5.0) * float(e[4]) - float(e[0])) / float(e[2])
		if u > 0.0: u = minf(u, 1.0); y += float(e[1]) * (_beds(u, e[3]) if int(e[3]) > 1 else smoothstep(0.0, 1.0, u))
	return y

func _side(Z: Array, z: float, t: float, n1: float, n2: float) -> float:
	var y := 0.0; var i := 0
	while i < Z.size() - 1 and z > float(Z[i + 1][0]) - 9.0: i += 1
	y = _profile(p.shapes[Z[i][1]], t, n1, n2)
	if i > 0 and z < float(Z[i][0]) + 9.0: y = lerpf(_profile(p.shapes[Z[i - 1][1]], t, n1, n2), y, smoothstep(-9.0, 9.0, z - float(Z[i][0]) + n2 * 8.0))
	return y

func _valley(x: float, z: float, c: Vector2) -> float:
	var nz := a.noise; var n1 := nz.get_noise_2d(x * 1.5, z * 1.5); var n2 := nz.get_noise_2d(x * 4.6 + 70.0, z * 4.6); var t := absf(x - c.x) - c.y; var wet: float = a.cfg.get("water", -0.6); var tt := t + n2 * 3.5
	var fl := 0.75 + clampf(t, 0.0, 30.0) * 0.022 + n2 * 1.5 * smoothstep(3.0, 14.0, t) + nz.get_noise_2d(x * 13.0, z * 13.0) * 0.30
	var bed := wet - 1.10; if p.has("dry"): bed = lerpf(float(p.dry[1]), bed, smoothstep(-8.0, 8.0, z - float(p.dry[0]) + n1 * 10.0)) # no water this side of there
	var y := lerpf(bed + n2 * 0.5 + 0.35 * nz.get_noise_2d(x * 11.0, z * 11.0), fl, smoothstep(-3.0, 4.6, tt))
	y += _side(p.east if x > c.x else p.west, z, t, n1, n2) * smoothstep(4.0, 12.0, t)
	if a.cfg.has("lava"): var d := absf(x - molten(z)) - MOLTEN; var ly: float = a.cfg.lava; y = lerpf(ly - 0.55, maxf(y, ly + 0.30 + 0.25 * n2 + 0.4 * smoothstep(0.0, 4.0, d)), smoothstep(-0.7, 1.7, d)) if d < 9.0 else y
	var top := 1.0 + 0.45 * n1 + 0.18 * n2; var R: Array = p.rim; var u := (absf(x) - float(R[0]) + n1 * 16.0 + n2 * 7.0) / 20.0
	if z < -100.0: var v := (float(p.head[0]) - z + n1 * 12.0 + n2 * 7.0) / 18.0; u = maxf(u, v)
	if u > 0.0: y = maxf(y, lerpf(y, float(R[1]) * top, _beds(minf(u, 1.0), 6.0)))
	if z > float(p.mouth): y += (2.6 + 4.0 * n2) * _beds(clampf((z - float(p.mouth) + n2 * 8.0) / 9.0, 0.0, 1.0), 2.0) * smoothstep(5.0, 9.0, t) # a lip of rock where the valley leaves the arena
	return y

func _cells(x: float, z: float, r: float) -> Array: return [maxi(-1, floori((x - r + half) / step)), mini(n + 1, ceili((x + r + half) / step)), maxi(-1, floori((z - r + half) / step)), mini(n + 1, ceili((z + r + half) / step))]

## Level ground under each building, with a slope down to whatever was there.
func _plots() -> void:
	var L := []
	for s: Array in p.sites:
		if s.size() < 6: s.append(at(s[1], s[2]))
		L.append([s[1], s[2], s[4], s[5]])
	for b: Array in p.bridges: var d := Vector2(b[3] - b[1], b[4] - b[2]).normalized(); L.append([b[1] - d.x * 4.0, b[2] - d.y * 4.0, 4.6, b[5]]); L.append([b[3] + d.x * 4.0, b[4] + d.y * 4.0, 4.6, b[5]])
	for s: Array in L:
		var r: float = s[2]; var e := _cells(s[0], s[1], r + 7.0)
		for z in range(e[2], e[3] + 1):
			for x in range(e[0], e[1] + 1): var i: int = (z + 1) * W + x + 1; var d := Vector2(g[i].x - float(s[0]), g[i].z - float(s[1])).length(); var y := g[i].y; g[i].y = lerpf(y, s[3], 1.0 - smoothstep(r, r + 2.0 + minf(5.0, absf(y - float(s[3])) * 0.75), d))

## Lines of points as [x, z] or [x, z, height] become a smooth run of points a metre apart. Heights in between are eased.
func line(P: Array, every := 1.0) -> PackedVector3Array:
	var o := PackedVector3Array(); var K := []
	for q: Array in P: K.append(Vector3(q[0], q[2] if q.size() > 2 else at(q[0], q[1]), q[1]))
	for i in K.size() - 1:
		var A: Vector3 = K[i]; var B: Vector3 = K[i + 1]; var m := maxi(1, int(Vector2(B.x - A.x, B.z - A.z).length() / every))
		for k in m: var u := k / float(m); var q := Parts.Builder._cat(K[maxi(0, i - 1)], A, B, K[mini(K.size() - 1, i + 2)], u); q.y = lerpf(A.y, B.y, u); o.append(q)
	o.append(K[-1]); return o

func _brooks() -> void: # a channel for the little streams on the high ground
	for b: Array in p.get("brooks", []):
		for q in line(b, 1.5):
			var e := _cells(q.x, q.z, 5.0); var y := at(q.x, q.z)
			for z in range(e[2], e[3] + 1):
				for x in range(e[0], e[1] + 1): var i: int = (z + 1) * W + x + 1; var d := Vector2(g[i].x - q.x, g[i].z - q.z).length(); g[i].y = minf(g[i].y, maxf(g[i].y - 0.9, y - 0.75 + smoothstep(1.4, 3.4, d) * 1.2))

func _roads() -> void:
	var near := PackedFloat32Array(); near.resize(W * W); near.fill(99.0); var hb := PackedFloat32Array(); hb.resize(W * W); var runs := []
	for r: Array in p.roads: runs.append(line(r.slice(1)))
	for k in runs.size():
		var w: float = p.roads[k][0]; var P: PackedVector3Array = runs[k]; var way := PackedVector3Array()
		for m in P.size():
			var q := P[m]; if m % 4 == 0 or m == P.size() - 1: way.append(q); road.append(q)
			var e := _cells(q.x, q.z, w + 6.5)
			for z in range(e[2], e[3] + 1):
				for x in range(e[0], e[1] + 1):
					var i: int = (z + 1) * W + x + 1; var d := Vector2(g[i].x - q.x, g[i].z - q.z).length() - w
					if d < near[i]: near[i] = d; hb[i] = q.y
		trails.append(way)
	for i in W * W:
		if near[i] > 20.0: continue
		var y := g[i].y; g[i].y = lerpf(hb[i], y, smoothstep(0.0, 1.8 + minf(4.6, absf(y - hb[i]) * 0.9), near[i])); track[i] = 1.0 - smoothstep(-1.2, 0.9, near[i])
	for w: PackedVector3Array in trails: for k in w.size(): w[k].y = at(w[k].x, w[k].z)

# ---------------------------------------------------------------- picture

const CHUNK := 25
func show() -> void:
	var st := a._fresh(); a._sheet(st, g, n, n, false, a._shade); tone = st.c
	var sh := ConcavePolygonShape3D.new(); sh.set_faces(st.f); a._hit(sh, Transform3D.IDENTITY); var R := n + 1; var mat := a._ground_mat()
	for cz in ceili(n / float(CHUNK)):
		for cx in ceili(n / float(CHUNK)):
			var w := mini(CHUNK, n - cx * CHUNK); var h := mini(CHUNK, n - cz * CHUNK); var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array()
			for z in h + 1: var i0 := (cz * CHUNK + z) * R + cx * CHUNK; V.append_array(st.v.slice(i0, i0 + w + 1)); N.append_array(st.n.slice(i0, i0 + w + 1)); C.append_array(st.c.slice(i0, i0 + w + 1))
			for z in h:
				for x in w:
					var q := z * (w + 1) + x; var odd := (x + cx * CHUNK + z + cz * CHUNK) & 1
					I.append_array([q, q + 1, q + w + 2, q, q + w + 2, q + w + 1] if odd else [q, q + 1, q + w + 1, q + 1, q + w + 2, q + w + 1])
			_piece(V, N, C, I, mat, true)
	if p.size(): _beyond(mat)
	if a.cfg.has("lava"): _lava()

func _piece(V: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray, I: PackedInt32Array, mat: Material, shadow: bool) -> ArrayMesh:
	var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = V; r[Mesh.ARRAY_NORMAL] = N; r[Mesh.ARRAY_COLOR] = C; r[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a._solid.add_child(mi); return m

## Molten rock running down the bed, with light of its own.
func _lava() -> void:
	var b := Parts.Builder.new(); var P := []; var z := -half - 2.0; var ly: float = a.cfg.lava
	while z < 900.0: var out := smoothstep(half - 4.0, half + 40.0, z); P.append([Vector3(lerpf(molten(z), river(z).x, out), lerpf(ly, float(a.cfg.get("water", -0.6)) - 0.7, out), z), lerpf(MOLTEN + 1.5, river(z).y + 9.0, out)]); z += 2.5 if z < half + 10.0 else 14.0
	var run := 0.0; var rows := []
	for i in P.size():
		var q: Vector3 = P[i][0]; var d: Vector3 = (P[mini(i + 1, P.size() - 1)][0] - P[maxi(i - 1, 0)][0]); d.y = 0.0; var side := Vector3.UP.cross(d.normalized()); if i: run += q.distance_to(P[i - 1][0])
		var row := []; for k in 5: row.append([q + side * (k / 4.0 - 0.5) * 2.0 * float(P[i][1]), Vector2(k / 4.0, run), Vector2(float(P[i][1]) * 2.0, 0)])
		rows.append(row)
	for i in rows.size() - 1:
		for k in 4:
			for e: Array in [[i, k], [i + 1, k + 1], [i, k + 1], [i, k], [i + 1, k], [i + 1, k + 1]]: var w: Array = rows[e[0]][e[1]]; b.v.append(w[0]); b.n.append(Vector3.UP); b.c.append(Color.WHITE); b.uv.append(w[1]); b.uv2.append(w[2])
	if (b.v[2] - b.v[0]).cross(b.v[1] - b.v[0]).y < 0.0: for i in range(0, b.v.size(), 3): var t := b.v[i + 1]; b.v[i + 1] = b.v[i + 2]; b.v[i + 2] = t; var u := b.uv[i + 1]; b.uv[i + 1] = b.uv[i + 2]; b.uv[i + 2] = u
	var m := MeshInstance3D.new(); m.mesh = b.done(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/lava.gdshader"); m.material_override = sm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(m)
	z = -half + 14.0
	while z < half: a._lamp(Vector3(molten(z), ly + 1.5, z), Color("ff6a1c"), 1.5, 12.0); z += 17.0

## Land out of reach: the valley runs on between mesas until the haze takes it.
func _wide(x: float, z: float) -> float:
	var nz := a.noise; var n1 := nz.get_noise_2d(x * 0.34 + 40.0, z * 0.34); var n2 := nz.get_noise_2d(x * 1.3, z * 1.3 + 90.0); var c := river(z); var d := absf(x - c.x) - c.y; var out := maxf(absf(x), absf(z))
	var plain := 1.5 + clampf(d, 0.0, 200.0) * 0.035 + 5.0 * n2; plain = lerpf(float(a.cfg.get("water", -0.6)) - (3.0 if a.cfg.has("lava") else 1.5), plain, smoothstep(-2.0, 10.0, d + n2 * 10.0))
	var o: Array = p.get("wide", [58.0, 0.34, 34.0, 22.0]) # how far off the high ground is, how fast it draws back, how high
	var w := float(o[0]) + maxf(0.0, z - 150.0) * float(o[1]); var u := (d - w + n1 * 110.0 + n2 * 26.0) / (34.0 + out * 0.05)
	if z < 150.0: u = maxf(u, 1.0 - smoothstep(60.0, 150.0, z) * smoothstep(150.0, 132.0, absf(x)))
	var high := float(o[2]) * (1.0 + 0.47 * n1 + 0.29 * n2) + smoothstep(0.02, 0.14, n1) * (float(o[3]) + out * 0.035); var y := lerpf(plain, high, _beds(clampf(u, 0.0, 1.0), 5.0))
	return y + smoothstep(0.20, 0.27, nz.get_noise_2d(x * 0.55 - 200.0, z * 0.55)) * (26.0 + out * 0.05) * smoothstep(180.0, 260.0, out) * smoothstep(8.0, 60.0, d)

func _beyond(mat: Material) -> void:
	var M := 60; var K := 27; var rows := []; var s := half - 1.5
	for k in K:
		var row := PackedVector3Array()
		for q in M * 4:
			var u := (q % M) / float(M) * 2.0 - 1.0; var e: Vector2 = [Vector2(u, -1), Vector2(1, u), Vector2(-u, 1), Vector2(-1, -u)][q / M] * s; if k > 2: e *= 1.0 - 0.16 * smoothstep(0.55, 1.0, absf(u)) # rounder further out
			var y := at(clampf(e.x, -half, half), clampf(e.y, -half, half)) - (0.4 if k == 0 else 0.0); if k: y = lerpf(y, _wide(e.x, e.y), smoothstep(half, half + 34.0, maxf(absf(e.x), absf(e.y))))
			row.append(Vector3(e.x, y, e.y))
		rows.append(row); s = half + 4.0 if k == 0 else s * 1.055 + 3.0
	for side in 4: # four pieces, so what is behind the camera is skipped
		var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var T := M * 4
		for k in K:
			for q in M + 1:
				var i := (side * M + q) % T; var c: Vector3 = rows[k][i]; var A: Vector3 = rows[k][(i + 1) % T] - rows[k][(i + T - 1) % T]; var B: Vector3 = rows[mini(k + 1, K - 1)][i] - rows[maxi(k - 1, 0)][i]; var nn := A.cross(B).normalized(); if nn.y < 0.0: nn = -nn
				V.append(c); N.append(nn); C.append(Color(1.0, 0.0, 0.9))
		for k in K - 1:
			for q in M: var i := k * (M + 1) + q; I.append_array([i, i + M + 2, i + 1, i, i + M + 1, i + M + 2])
		beyond.append(_piece(V, N, C, I, mat, false))
