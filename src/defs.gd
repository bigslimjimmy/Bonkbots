class_name Defs
## All tunable game data lives here.

const WEAPONS := {
	"rifle": {name = "AN-04 Carbine", slot = "main", dmg = 15.0, rpm = 600.0, mag = 32, reserve = 160, reload = 1.5, spread = 0.40, ads = 0.18, kick = 0.55, falloff = 70.0, auto = true, pellets = 1, head = 1.6, zoom = 1.7, move = 1.0, note = "Steady at any range"},
	"shotgun": {name = "C-14 Breacher", slot = "main", dmg = 11.5, rpm = 88.0, mag = 7, reserve = 35, reload = 1.9, spread = 3.9, ads = 3.3, kick = 3.0, falloff = 15.0, auto = true, pellets = 9, head = 1.25, zoom = 1.3, move = 1.03, note = "Two blasts up close"},
	"sniper": {name = "LR-9 Longwave", slot = "main", dmg = 108.0, rpm = 54.0, mag = 5, reserve = 25, reload = 2.2, spread = 1.8, ads = 0.0, kick = 3.4, falloff = 900.0, auto = false, pellets = 1, head = 2.25, zoom = 3.2, move = 0.98, wide = 0.12, note = "Two anywhere, or one in the head"},
	"lmg": {name = "H-24 Heavy", slot = "main", dmg = 14.0, rpm = 540.0, mag = 80, reserve = 240, reload = 3.2, spread = 1.3, ads = 0.7, kick = 0.75, falloff = 60.0, auto = true, pellets = 1, head = 1.3, zoom = 1.5, move = 0.90, brace = 0.84, note = "Never empty. Slow on its feet, slower while it fires"},
	"smg": {name = "SMG-4 Hornet", slot = "main", dmg = 9.5, rpm = 920.0, mag = 38, reserve = 190, reload = 1.35, spread = 1.25, ads = 0.9, kick = 0.4, falloff = 26.0, auto = true, pellets = 1, head = 1.4, zoom = 1.4, move = 1.10, note = "Fastest on its feet"},
	"pistol": {name = "P-8 Clerk", slot = "side", dmg = 21.0, rpm = 340.0, mag = 14, reserve = 70, reload = 1.1, spread = 0.35, ads = 0.18, kick = 1.1, falloff = 40.0, auto = false, pellets = 1, head = 1.7, zoom = 1.6, move = 1.08, draw = 0.18, note = "Quick to draw"},
	"magnum": {name = "M-12 Judge", slot = "side", dmg = 46.0, rpm = 130.0, mag = 6, reserve = 30, reload = 1.7, spread = 0.4, ads = 0.1, kick = 3.4, falloff = 60.0, auto = false, pellets = 1, head = 1.9, zoom = 1.8, move = 1.05, draw = 0.24, note = "Two in the head"},
	"machpistol": {name = "P-8A Stutter", slot = "side", dmg = 8.5, rpm = 1000.0, mag = 22, reserve = 110, reload = 1.2, spread = 1.9, ads = 1.4, kick = 0.6, falloff = 18.0, auto = true, pellets = 1, head = 1.3, zoom = 1.15, move = 1.1, draw = 0.18, note = "Panic button"},
	"missile": {name = "Comet Launcher", slot = "heavy", dmg = 140.0, rpm = 62.0, mag = 6, reserve = 0, reload = 1.0, spread = 0.0, ads = 0.0, kick = 4.0, falloff = 900.0, auto = false, pellets = 1, head = 1.0, zoom = 1.4, move = 0.92, note = "Arena pickup"},
	"minigun": {name = "Tempest Minigun", slot = "heavy", dmg = 14.0, rpm = 1500.0, mag = 240, reserve = 0, reload = 1.0, spread = 1.3, ads = 0.9, kick = 0.3, falloff = 60.0, auto = true, pellets = 1, head = 1.2, zoom = 1.15, move = 0.90, brace = 0.82, spin = 0.30, note = "Arena pickup"},
	"coil": {name = "SCL-8 Coil-Lance", slot = "heavy", energy = true, dmg = 225.0, rpm = 110.0, mag = 8, reserve = 0, reload = 1.0, spread = 0.0, ads = 0.0, kick = 3.4, falloff = 900.0, auto = true, pellets = 1, head = 1.5, zoom = 1.8, move = 0.98, note = "Arena pickup",
		charge = 0.5, tap = 0.12, pierce = 5, keep = 0.90, wide = 0.20, reach = 420.0}, # seconds to full; damage of an uncharged tap; robots it goes through; what each one leaves of it; beam radius
	"pulse": {name = "PAR-4 Pulse-Arc", slot = "heavy", energy = true, dmg = 13.0, rpm = 600.0, mag = 120, reserve = 0, reload = 1.0, spread = 0.0, ads = 0.0, kick = 0.22, falloff = 900.0, auto = true, pellets = 1, head = 1.0, zoom = 1.3, move = 1.05, note = "Arena pickup",
		reach = 19.0, cone = 9.0, hop = 8.0, hops = 2, keep = 0.80, on_shield = 2.0, on_hull = 0.85}, # metres; degrees off the crosshair it still finds; jump length, how many, what each leaves; damage times
	"thermal": {name = "TBR-12 Rupturer", slot = "heavy", energy = true, dmg = 13.0, rpm = 600.0, mag = 140, reserve = 0, reload = 1.0, spread = 0.0, ads = 0.0, kick = 0.05, falloff = 900.0, auto = true, pellets = 1, head = 1.25, zoom = 1.5, move = 0.96, note = "Arena pickup",
		reach = 70.0, wide = 0.20, ramp = 3.0, ramp_t = 0.9, grace = 0.40, hold = 3.6, vent = 1.3}, # damage grows to `ramp` times in ramp_t seconds on one target, and may lose it for `grace`; seconds until it overheats, and to cool off
	"chrono": {name = "CPB-6 Chrono-Plasma", slot = "heavy", energy = true, dmg = 38.0, rpm = 110.0, mag = 54, reserve = 0, reload = 1.0, spread = 0.9, ads = 0.45, kick = 0.8, falloff = 900.0, auto = true, pellets = 1, head = 1.2, zoom = 1.4, move = 0.96, note = "Arena pickup",
		wind_t = 0.30, burst = 3, gap = 0.075, speed = 62.0, wide = 0.30, splash = 2.6, slow = 0.55, slow_t = 0.9}, # seconds to spin up; bolts in a burst and between them; metres a second; splash radius; run speed times, for how long
	"gravity": {name = "GAP-1 Gravity-Arc", slot = "heavy", energy = true, dmg = 170.0, rpm = 52.0, mag = 6, reserve = 0, reload = 1.0, spread = 0.0, ads = 0.0, kick = 2.4, falloff = 900.0, auto = true, pellets = 1, head = 1.0, zoom = 1.3, move = 0.96, note = "Arena pickup",
		speed = 32.0, lob = 3.0, reach = 9.0, pull = 44.0, drift = 13.0, life = 1.2, blast = 6.5, push = 13.0}, # throw; metres it reaches; how hard and how fast it draws you in; seconds; the collapse: radius and shove
}
## Weapons that lie about in the arena and are never chosen in the garage.
const HEAVIES := ["missile", "minigun", "coil", "pulse", "thermal", "chrono", "gravity"]
## What a mallet round is fought with: hammers, or swords if the rules say so. say: what it sounds like going through the air, landing, and on a guard. verb: what it
## did to somebody. shout: the same in one word. bounce: how much of a blow into a wall or the ground throws one back.
const BLOWS := {reach = 2.65, carry = 4.4, guard = 0.15, full = 0.85, # how far the head of it gets, from how far a blow still carries you in, what a guard lets through, seconds until a heavy blow is fully wound
		mass = 2, poise = 24.0, cleave = 0.65, # which of the three ways it rolls in; how much weight one shrugs off in the middle of a wind-up or a blow; a heavy blow takes everybody along who stands there, with this much of it
		# up: seconds until it lands. down: until you are yourself again. arc: how square to it one has to stand (1 dead ahead, 0 beside). A pair runs from hardly wound to fully wound
		light = [{up = 0.37, down = 0.31, dmg = 38.0, cost = 13.0, push = 4.5, lift = 0.0, weight = 17.0, arc = 0.20, zone = "core"},
			{up = 0.34, down = 0.31, dmg = 38.0, cost = 13.0, push = 4.5, lift = 0.0, weight = 17.0, arc = 0.20, zone = "core"},
			{up = 0.46, down = 0.50, dmg = 56.0, cost = 18.0, push = 10.0, lift = 2.6, weight = 26.0, arc = 0.55, zone = "head"}],
		heavy = {up = 0.31, down = 0.54, dmg = [62.0, 160.0], cost = [20.0, 32.0], push = [9.0, 26.0], lift = [3.0, 9.0], weight = [34.0, 74.0], arc = 0.30, zone = "head"},
		sweep = {up = 0.45, down = 0.52, dmg = 20.0, cost = 18.0, push = 5.0, lift = 1.0, weight = 24.0, arc = 0.0, reach = 2.7, zone = "leg"},
		# drawn, locked on: from over the head, straight in with the head of it, and wound up from a side and from below
		chop = {up = 0.41, down = 0.38, dmg = 45.0, cost = 15.0, push = 6.0, lift = 1.2, weight = 21.0, arc = 0.50, zone = "head"},
		poke = {up = 0.33, down = 0.34, dmg = 27.0, cost = 11.0, push = 9.0, lift = 0.6, weight = 22.0, arc = 0.80, reach = 2.95, zone = "core"},
		hew = {up = 0.33, down = 0.55, dmg = [56.0, 142.0], cost = [20.0, 32.0], push = [11.0, 29.0], lift = [1.5, 5.0], weight = [34.0, 74.0], arc = 0.05, zone = "core"},
		rise = {up = 0.35, down = 0.55, dmg = [52.0, 130.0], cost = [20.0, 32.0], push = [5.0, 13.0], lift = [7.0, 15.0], weight = [32.0, 70.0], arc = 0.35, zone = "core"},
		riposte = {up = 0.34, down = 0.55, dmg = 140.0, cost = 0.0, push = 19.0, lift = 10.0, weight = 0.0, arc = 0.40, reach = 3.1, zone = "head"}}
## On one knee: how far the eyes come down, how long that takes, how fast one still gets about and how much closer the shots lie.
const DUCK := {eye = 0.44, time = 0.16, pace = 0.45, spread = 0.62}
## What a blast does to where somebody is, in metres a second right beside it: away from it, and off the ground.
const BLAST := {out = 9.5, up = 4.6}
## Rocket Bonk: the one weapon of that mode. The same launcher, but it never runs dry; its rockets fly straight and are slow enough to be seen coming,
## and what they do to where somebody is counts for more than what they do to the plating.
const ROCKET := {name = "Comet Launcher", slot = "rocket", endless = true, shout = "BONK", dmg = 40.0, rpm = 72.0, mag = 1, reserve = 0, reload = 1.0, spread = 0.0, ads = 0.0, kick = 2.6, falloff = 900.0, auto = true, pellets = 1, head = 1.0, zoom = 1.4, move = 1.0, note = "Rocket Bonk",
	speed = 36.0, wide = 5.5, direct = 34.0, own = 0.12, push = 1.8, juggle = 1.25}
const HAMMER := {name = "H-12 Maul", say = {swing = "swing", hit = "slam", block = "clank"}, verb = "BONKED", shout = "BONK", bounce = 0.8, slot = "mallet", dmg = 38.0, rpm = 120.0, mag = 1, reserve = 0, reload = 1.0, spread = 0.0, ads = 0.0, kick = 2.0, falloff = 3.0, auto = true, pellets = 1, head = 1.3, zoom = 1.0, move = 1.05, note = "Lock on, parry, bonk", duel = BLOWS}
const MALLET := {name = "Rubber Mallet", say = {swing = "swing", hit = "bonk", block = "block"}, verb = "BONKED", shout = "BONK", bounce = 1.0, slot = "mallet", dmg = 38.0, rpm = 120.0, mag = 1, reserve = 0, reload = 1.0, spread = 0.0, ads = 0.0, kick = 2.0, falloff = 3.0, auto = true, pellets = 1, head = 1.3, zoom = 1.0, move = 1.05, note = "Out of service", duel = BLOWS} # the first of them, put away
const SWORD := {name = "S-40 Brand", slot = "mallet", dmg = 33.0, rpm = 156.0, mag = 1, reserve = 0, reload = 1.0, spread = 0.0, ads = 0.0, kick = 1.6, falloff = 3.0, auto = true, pellets = 1, head = 1.3, zoom = 1.0, move = 1.05, note = "Quick and light on the servos. A guard shrugs it off",
	say = {swing = "slash", hit = "cut", block = "clash"}, verb = "SLICED", shout = "SLICE", bounce = 0.0,
	duel = {reach = 2.65, carry = 4.4, guard = 0.18, full = 0.66, mass = 1, poise = 0.0,
		light = [{up = 0.30, down = 0.24, dmg = 33.0, cost = 9.0, push = 2.6, lift = 0.0, weight = 13.0, arc = 0.10, zone = "core"},
			{up = 0.27, down = 0.24, dmg = 33.0, cost = 9.0, push = 2.6, lift = 0.0, weight = 13.0, arc = 0.10, zone = "core"},
			{up = 0.38, down = 0.38, dmg = 50.0, cost = 13.0, push = 6.0, lift = 1.4, weight = 20.0, arc = 0.50, zone = "head"}],
		heavy = {up = 0.26, down = 0.42, dmg = [54.0, 136.0], cost = [18.0, 28.0], push = [5.0, 14.0], lift = [1.5, 4.5], weight = [27.0, 60.0], arc = 0.40, zone = "head"},
		sweep = {up = 0.40, down = 0.46, dmg = 18.0, cost = 16.0, push = 3.5, lift = 0.6, weight = 18.0, arc = 0.0, reach = 2.7, zone = "leg"},
		chop = {up = 0.33, down = 0.30, dmg = 39.0, cost = 11.0, push = 3.0, lift = 0.4, weight = 16.0, arc = 0.45, zone = "head"},
		poke = {up = 0.29, down = 0.31, dmg = 34.0, cost = 10.0, push = 2.0, lift = 0.0, weight = 12.0, arc = 0.82, reach = 3.05, zone = "core"},
		hew = {up = 0.28, down = 0.43, dmg = [48.0, 122.0], cost = [18.0, 28.0], push = [6.0, 16.0], lift = [0.5, 2.5], weight = [27.0, 60.0], arc = 0.05, zone = "core"},
		rise = {up = 0.29, down = 0.44, dmg = [46.0, 116.0], cost = [18.0, 28.0], push = [3.0, 8.0], lift = [4.0, 9.0], weight = [25.0, 56.0], arc = 0.35, zone = "core"},
		riposte = {up = 0.32, down = 0.52, dmg = 140.0, cost = 0.0, push = 12.0, lift = 6.5, weight = 0.0, arc = 0.40, reach = 3.2, zone = "head"}}}
const MELEE := {"hammer": HAMMER, "sword": SWORD, "mallet": MALLET}
const ARMS := ["hammer", "sword"] # what one can bring to a mallet round
## Fighting hand to hand, the same for every weapon that has a `duel` table of its own. Servo power is what blows, dodges and a held guard are paid with.
const DUEL := {
	servo = 100.0, regen = [26.0, 62.0], swell = 0.9, held = 0.36, rest = 0.50, spent = 1.00, # how much; how fast it comes back, at first and once it has had `swell` seconds of peace; what a guard leaves of that; how long after the last effort it starts, and after running dry
	poise = {pool = 72.0, brawn = 4.0, wait = 2.4, rate = 40.0, reel = 1.0, spine = 1.6}, # how much weight of blows somebody takes before they stagger, more for every level of Strength; seconds without one until that comes back and how much a second; how long they reel, open to be finished; what a blow to the spine weighs
	stop = {light = 0.042, heavy = 0.066, guard = 0.040, drag = 0.10}, # the moment both stand still when steel meets steel, seconds: 40 to 70 ms. And what is left of their speed meanwhile
	parry = 0.20, again = 0.28, gain = 25.0, least = 0.17, # a guard this young throws the blow back. It has to have been down this long, or it is only a guard. However short the tap, it stays up for `least`
	reel = 1.60, broken = 1.30, flinch = 0.30, clash = 0.40, # how long one is open after being parried, after a broken guard, after a hit, after hitting a guard
	dodge = {cost = 20.0, back = 0.7, tiers = [{t = 0.46, safe = [0.02, 0.33], speed = 16.4}, {t = 0.52, safe = [0.02, 0.32], speed = 13.8}, {t = 0.60, safe = [0.03, 0.31], speed = 11.0}]}, # seconds, those in which nothing touches it, metres a second: light, middling and heavy. Agility 4 makes everything one step lighter
	face = 0.10, spine = 0.80, back = 2.2, armour = 0.30, # how far round a guard reaches; how squarely from behind a blow has to come to find the spine, and what it is worth then; from how far wound up on the weight of the weapon counts for its owner
	trip = {t = 0.60, fall = 0.28, rise = 0.40, all = 1.02, steady = 1.5, hurt = 1.2}, # swept off its feet: seconds until it starts getting up, falling and rising, until it can do anything again, and after that in which it can't be done again. What blows are worth meanwhile
	line = {bend = 0.11, worth = 0.15, parry = 0.26, weight = 0.5, dead = 0.45, linger = 0.35}, # drawing where the weapon is held: seconds a blow takes to be steered from the body to the head or the feet, and how much more or less it does there; a guard held exactly where the blow comes from throws it back when it is this young, and takes this much of its weight; how far the stick has to be pushed, and how long it still counts once it is let go of
	tell = 0.30, # this long before a blow lands on the player it glints: press now and it is a parry
	buffer = 0.28, chain = 0.75, cancel = 0.45, tap = 0.17, turn = 9.0, see = 32.0, keep = 42.0}
## How robots move. Everything here is before upgrades.
const SHIELD := 100.0     # the same for everybody. Comes back by itself
const SHIELD_WAIT := 4.0  # seconds without a scratch before it does
const SHIELD_RATE := 60.0
const HULL := 70.0        # of a new robot. Comes back slowly, long after the shield has
const HULL_WAIT := 5.5    # seconds without a scratch before that starts, and how much a second
const HULL_RATE := 10.0
## The punch with a gun in the hands. reach: from how far off it still finds somebody, chest to chest; near: closer than that there is nothing to cross; speed: how
## fast it carries one there; wait: until the next. Speed adds to all of it.
const PUNCH := {reach = 2.9, near = 2.1, speed = 13.0, wait = 0.66}
const FIST := 90.0        # a punch finishes anyone whose shield is down, whatever the hull is made of
const BRAWN := {fist = 0.06, mallet = 0.07, throw = 0.22, heave = 0.08} # what a level of Strength adds: to a punch, to a mallet blow, and to how far either sends somebody
const MOVE := {
	run = 6.5,          # metres a second, whichever way it runs, and 0.46 more for every level of Speed. There is no sprint: to be somewhere else at once there is the dash
	accel = 36.0,       # at its best, halfway up to full speed. A heavy machine: it takes a quarter of a second to get there, a fifth with all of Speed
	push = 0.60,        # how much of that the first step has, and the last bit before full speed
	brake = 36.0,       # letting go of the stick
	skid = 28.0,        # turning round at a run: the feet slide before they push
	over = 15.0,        # faster than it can run, out of a slide, a dash or a blast: how quickly that wears off on the ground
	air = 15.0,         # steering while airborne: half a second to stop a strafe, a whole jump to turn it round
	flung = 7.5,        # and on the way from a launch pad, or through open space, where a little has to do
	jump = 1.85,        # jump height in metres, whatever the gravity
	rise = 0.90, fall = 1.04, hang = 0.46, # how much of the pull counts in a jump: going up, coming down, and floating over the top of it
	hard = 9.5,         # metres a second downwards that the knees take without slowing it down: any jump of its own
	coyote = 0.16,      # seconds after running off an edge in which a jump still counts
	climb = 2.3,        # highest ledge a robot can haul itself onto
}
## Legs come off below the knee. With one of them gone a robot hops. With both gone, which is what a hit there does that would have finished it, it drops
## to its belly and crawls until somebody does finish it, it runs dry, or a Part Kit puts new ones on.
const LEG := {
	first = 0.60, hop = 0.48, spring = 0.6, # hull left when the first one goes, as a share of a full one; how fast it hops, times run speed, and how high it jumps, times what it could
	pool = 22.0,        # hull damage below the knees before one can give way
	share = 0.5,        # and it has to be at least this much of all the hull damage taken
	at = 0.40,          # hull left when it happens, as a share of a full one
	over = 45.0,        # a hit that would leave less than minus this simply scraps the robot
	hull = 26.0,        # what is left to crawl with
	bleed = 1.25,       # hull lost every second from then on
	speed = 1.6,        # metres a second, in short lunges
	beat = 0.80,        # seconds from one lunge to the next
	eye = 0.55,         # height of the eye
	fall = 0.6,         # seconds of falling, no shooting
	rise = 0.7,         # seconds of getting up again
	reload = 1.7,       # reloading with one hand takes this much longer
	lies = 14.0,        # seconds the lost leg stays where it fell
}
## The arm that isn't on the trigger comes off at the elbow, and with it everything that takes two hands: the big gun, the grenades, the guard.
const ARM := {
	pool = 22.0,        # hull damage to the arm before it gives
	at = 0.62,          # hull left when it happens, as a share of a full one. It has to survive the hit
	blow = 100.0,       # a blow this hard takes it off whatever side it comes from
	reload = 1.7,       # how much longer reloading takes
	spread = 1.35,      # how much wider the sidearm shoots
	weak = 0.75,        # what is left of a blow struck with one arm
	second = 0.45,      # hull left when the other one goes as well. Then there is nothing left to hold anything with
}
## Part Kits. They don't mend the hull, that happens by itself out of trouble: all they do is put back whatever has come off.
const KIT := {
	start = 1, most = 3, # with a new robot, and as many as it can carry
	t = 0.80,           # seconds it takes. Being hit breaks it off, and so does firing: the kit is still there then
	pace = 0.55,        # run speed meanwhile
}
## A short push of its own, on a button of its own. Paid with bandwidth.
const DASH := {name = "Packet Dash", full = 3.0, at = [1, 3, 5], wait = 0.35, t = 0.24, least = 15.0, more = 5.0, most = 25.0, note = "Burst in any direction, even in mid-air"} # full: seconds until a cell has charged again. at: the level of Agility that brings each cell. Then: metres a second at the least; that much on top of what it already does that way
## How heavy each gun feels in the hands: 1 is a rifle. Only moves the picture, never the shot.
const MASS := {"rifle": 1.0, "shotgun": 1.1, "sniper": 1.45, "lmg": 1.8, "smg": 0.7, "pistol": 0.45, "magnum": 0.65, "machpistol": 0.5, "missile": 2.0, "minigun": 2.4, "coil": 1.7, "pulse": 1.2, "thermal": 1.8, "chrono": 1.7, "gravity": 1.6, "mallet": 1.6, "sword": 1.2, "hammer": 1.8}
const INKED := ["rifle", "shotgun", "sniper", "lmg", "smg", "pistol", "magnum", "machpistol"] # the order of every table of guns
## What a match can put into everybody's hands at every start instead of their own: [what the menu calls it, what of it is given]. The sidearm is then the pistol for all.
const STARTS := [["Everyone's own", {}], ["Snipers", {main = "sniper"}], ["Rocket launchers", {main = "missile"}], ["Shotguns", {main = "shotgun"}], ["Hammers", {arm = "hammer"}]]
## The launcher as something to start with: the one from the arena, with rockets to load it again.
static var LAUNCHER: Dictionary = (WEAPONS.missile as Dictionary).merged({slot = "main", mag = 4, reserve = 12, reload = 2.6, note = "Four rockets, then load again"}, true)
const MAINS := ["rifle", "shotgun", "sniper", "lmg", "smg"]
const SIDES := ["pistol", "magnum", "machpistol"]
const MUNITIONS := {"explosive": "Explosive grenade", "stun": "Stun grenade"}
const MUN_START := 2
const MUN_MAX := 4

const TRAITS := {
	"speed": {name = "Speed", note = "Faster run and slide, quicker off the mark. A longer, faster punch"},
	"perception": {name = "Perception", note = "Wider radar, tighter aim, longer Light-Sight"},
	"agility": {name = "Agility", note = "More Packet Dashes in a row: 2 at level 3, 3 at level 5. Higher jumps, longer wall-runs, quicker reloads"},
	"strength": {name = "Strength", note = "Bigger punches that send robots flying. More hull and poise, less recoil"},
	"software": {name = "Software", note = "More bandwidth and new tactics"},
}
const TRAIT_MAX := 5
const TRAIT_MIN := 1 # everybody starts with this much of everything
## Nobody can be good at all of it. There are this many slots for the five of them together: whoever fills one up has two left for each of the others. The first five
## are there from the start, the rest are bought once and can be moved about for nothing.
const TRAIT_SLOTS := 13
const EVEN := {speed = 3, perception = 2, agility = 3, strength = 3, software = 2} # the same for all, where a match asks for that
static func slots_in(d: Dictionary) -> int:
	var n := 0; for t: String in TRAITS: n += int(d.get(t, 0))
	return n
## Cut down to what is allowed: what stands highest gives first.
static func fitted(d: Dictionary) -> Dictionary:
	var out := {}; for t: String in TRAITS: out[t] = clampi(int(d.get(t, 0)), TRAIT_MIN, TRAIT_MAX)
	while slots_in(out) > TRAIT_SLOTS:
		var most := "software"; for t: String in ["perception", "strength", "agility", "speed"]: if out[t] > out[most]: most = t
		out[most] -= 1
	return out
## What each level is worth. A robot with everything is a little better at all of it, not another class of robot: between bots of one skill it
## comes out about 3 to 2 against a new one (dev/trial.gd). It used to be more than 2 to 1.
const GAIN := {run = 0.46, accel = 4.0, punch = 0.30, lunge = 1.2, jab = 0.03, spread = 0.03, light = 1.5, radar = 8.0, ear = 3.0, jump = 0.10, air = 0.8, wall = 0.07, reload = 0.04, draw = 0.06, servo = 5.0,
	hull = 3.0, kick = 0.05, bloom = 0.03, wind = 0.05, band = 8.0, flow = 0.35}
## How many dashes in a row somebody has in him.
static func cells(agility: int) -> int: return maxi(1, (DASH.at as Array).filter(func(l: int) -> bool: return agility >= l).size())
static func levels(n: int) -> Dictionary:
	var out := {}; for t: String in TRAITS: out[t] = n
	return out
static func slot_cost(bought: int) -> int: return 3 + bought # 52 tokens for all eight

const TACTICS := {
	"firewall": {name = "Firewall", cost = 40.0, need = 1, note = "Drops a wall that stops all fire for 6 seconds"},
	"overclock": {name = "Overclock", cost = 50.0, need = 2, note = "Fires and reloads faster for 6 seconds"},
	"shock": {name = "System Shock", cost = 60.0, need = 3, note = "Pulse that stuns nearby enemies"},
}
const TACTIC_ORDER := ["firewall", "overclock", "shock"]

const HEAVY := {first = 30.0, call = 10.0} # seconds: when the ones that are not there from the start come, and how long before it comes one shows and can be heard
const PICKUPS := {
	"ammo": {name = "Ammo Crate", col = Color("ffd166"), wait = 14.0},
	"munition": {name = "Munition", col = Color("ff9f43"), wait = 18.0},
	"kit": {name = "Part Kit", col = Color("5dff9b"), wait = 24.0},
	"light": {name = "Light-Sight", col = Color("63e6ff"), wait = 40.0},
	"booster": {name = "Booster Pack", col = Color("ff5edb"), wait = 32.0},
	"jump": {name = "Jump Pack", col = Color("a78bff"), wait = 32.0},
	"missile": {name = "Comet Launcher", col = Color("ff4d2e"), wait = 75.0},
	"minigun": {name = "Tempest Minigun", col = Color("ff4d2e"), wait = 60.0},
	"coil": {name = "Solaris Coil-Lance", col = Color("b8ff5a"), wait = 75.0},
	"pulse": {name = "Pulse-Arc Resonator", col = Color("5ab8ff"), wait = 60.0},
	"thermal": {name = "Thermal Beam Rupturer", col = Color("ff7a3a"), wait = 60.0},
	"chrono": {name = "Chrono-Plasma Cannon", col = Color("c88aff"), wait = 75.0},
	"gravity": {name = "Gravity-Arc Projector", col = Color("8a7aff"), wait = 75.0},
	"drop": {name = "Supplies", col = Color("ffb35a"), wait = 0.0}, # out of the sky, see crate.gd
	"gun": {name = "Weapon", col = Color("c8d2dc"), wait = 0.0},
	"scrap": {name = "Scrap", col = Color("c8d2dc"), wait = 0.0},
}

## The two kinds of robot. Each has its own experience, tokens, traits, records and shop, and nothing earned with one counts for the
## other. Whatever one of them has, the other has too, at the same price: every table below holds both, key for key.
const KINDS := {
	"anthro": {name = "Anthrobot", arms = "MODULAR MILITARY ARMS", note = "Built by people, after people: two knees, ten fingers, spare parts everywhere"},
	"xeno": {name = "Xenobot", arms = "BIOMECHANICAL ALIEN ARMS", note = "Grown for this sport by somebody who had never seen a human. Same rules, more leg"},
}
const SLOTS := {"head": "Head", "torso": "Torso", "arms": "Arms", "legs": "Legs"}
## Four sets of four parts for each kind. Parts of different sets go together, parts of different kinds don't. cost: tokens a part.
const SETS := {"base": {name = "Base", cost = 0}, "scout": {name = "Scout", cost = 2}, "stealth": {name = "Stealth", cost = 4}, "proto": {name = "Prototype", cost = 6}, "heavy": {name = "Heavy", cost = 8}}
## The two coats of paint each set leaves the works in.
const COATS := {
	"anthro": {"base": ["857f59", "625f40"], "scout": ["d9d5c6", "46515c"], "stealth": ["4a3f66", "1d1928"], "proto": ["cfc6b2", "93281f"], "heavy": ["d29a1c", "1d1c1a"]},
	"xeno": {"base": ["d3cad6", "5b34a8"], "scout": ["bfb8a6", "4c3a66"], "stealth": ["57337c", "33263e"], "proto": ["c2b49c", "6e2fa8"], "heavy": ["b9b2a0", "3b3a3e"]},
}
const PART_NOTES := {
	"anthro": {
		"head": {"base": "Field helmet, two round lamps for eyes, two aerials", "scout": "Nine lenses. It has already seen you", "stealth": "Black glass from chin to crown", "proto": "One big eye that never blinks, and the wiring to prove it", "heavy": "A miner's lamp with a helmet round it"},
		"torso": {"base": "Flat steel plates over a ribbed waist, a radio on each shoulder", "scout": "Lenses, a dish and its own solar panel", "stealth": "Folded plate that gives radar nothing to hold on to", "proto": "An untested core behind a six-sided window", "heavy": "A loading dock's old chest, winch included"},
		"arms": {"base": "Square shoulder boxes and bracers you could park behind", "scout": "Light arms with a range finder in the shoulder", "stealth": "Closed shells, no screws on the outside", "proto": "Cargo arms with the cooling on the outside", "heavy": "Pistons, clevis pins and a spare tank on the left"},
		"legs": {"base": "Thigh boxes, open knees, good boots", "scout": "Long shins and split feet for bad ground", "stealth": "Smooth from the hip to the sole", "proto": "Two hydraulic columns with opinions", "heavy": "Knee guards, toe caps, tread. Mind your feet"}},
	"xeno": {
		"head": {"base": "One long sweep of bone, one big eye", "scout": "Nine eyes, no lids", "stealth": "The whole skull is one black lens", "proto": "A mask of horn that grew around its eye", "heavy": "Glass from brow to chin under one long arch of plate"},
		"torso": {"base": "A shell grown in one piece round a violet heart", "scout": "Eyes along the ribs and feelers on the back", "stealth": "One seamless hide, not a rib to be seen", "proto": "No plates left, only what was growing inside", "heavy": "A ring of sawn-off spines, and ribs nobody bothered to cover"},
		"arms": {"base": "Round shoulders, slim bone, a spur at the elbow", "scout": "An eye in each shoulder", "stealth": "Hide drawn tight over the bone", "proto": "Something has moved in and is still growing", "heavy": "Plate on the outside, pistons on the inside"},
		"legs": {"base": "Hind legs, clawed feet, no patience", "scout": "Eyes on the hips, to watch where it lands", "stealth": "Hind legs in a sleeve of dark hide", "proto": "Bone split open by the growth beneath", "heavy": "A disc at every joint, an exhaust at the heel"}},
}
## Two more digits on a colour make it a pattern (camo() in shaders/mech.gdshaderinc): cc and b2 are sprayed patches, 90 and 70 are stripes; the second of each pair is violet.
## Paints and weapon finishes. An empty colour leaves every part the way its set was built.
const PAINTS := {
	"anthro": {
		"works": {name = "As Built", a = "", b = "", cost = 0, note = "Every part in the color of its set"},
		"guard": {name = "Violet Guard", a = "683f7a", b = "4d5636", cost = 0},
		"bone": {name = "Bone", a = "dfe3e6", b = "39424d", cost = 0},
		"signal": {name = "Signal Orange", a = "f0702a", b = "2b2f36", cost = 0},
		"olive": {name = "Surplus Olive", a = "68705a", b = "2c302a", cost = 0},
		"brown": {name = "Saddle Brown", a = "5c4431", b = "2a211a", cost = 0},
		"camo": {name = "Woodland", a = "5f6841cc", b = "2b2a22", cost = 0, note = "Four colors, sprayed on by hand"},
		"violet": {name = "Violet Hour", a = "553b78b2", b = "1f1a2b", cost = 0, note = "Camouflage, for a place that is purple"},
		"sunroom": {name = "Sunroom", a = "d6caac", b = "35584a", cost = 0},
		"terrace": {name = "Terracotta", a = "c06a44", b = "e6d8b8", cost = 4},
		"canopy": {name = "Canopy", a = "4c7340", b = "d8c48e", cost = 4},
		"cobalt": {name = "Cobalt", a = "2f62d9", b = "d8dee8", cost = 4},
		"rose": {name = "Rose Chrome", a = "e88fae", b = "4a2f45", cost = 4},
		"toxic": {name = "Toxic", a = "b6e02c", b = "23262b", cost = 6},
		"midnight": {name = "Midnight", a = "1c2233", b = "8a94a8", cost = 6},
		"gold": {name = "Champion Gold", a = "e2b13c", b = "2a2320", cost = 0, ach = "champion"}},
	"xeno": {
		"works": {name = "As Grown", a = "", b = "", cost = 0, note = "Every part in the color of its set"},
		"guard": {name = "Brood Guard", a = "e3dccb", b = "7a5aa0", cost = 0},
		"bone": {name = "Ivory", a = "ece4d2", b = "2c2438", cost = 0},
		"signal": {name = "Ember Shell", a = "d9623a", b = "2b1c30", cost = 0},
		"olive": {name = "Lichen", a = "7c8a5e", b = "28302a", cost = 0},
		"brown": {name = "Tannin", a = "6a5140", b = "2e2120", cost = 0},
		"camo": {name = "Thicket", a = "6c714b90", b = "2a2820", cost = 0, note = "It grew in this way"},
		"violet": {name = "Nightshade", a = "5f438670", b = "221730", cost = 0, note = "Stripes for hunting after dark"},
		"sunroom": {name = "Nectar", a = "e0c48a", b = "6a3f5e", cost = 0},
		"terrace": {name = "Coral", a = "cc7460", b = "f0dcc8", cost = 4},
		"canopy": {name = "Moss Wing", a = "3c6a50", b = "c8b4e0", cost = 4},
		"cobalt": {name = "Abyss", a = "274ba8", b = "bfe4ee", cost = 4},
		"rose": {name = "Orchid", a = "c57acb", b = "3a2448", cost = 4},
		"toxic": {name = "Venom", a = "9fe038", b = "2a1840", cost = 6},
		"midnight": {name = "Eclipse", a = "1d1730", b = "8f7fc0", cost = 6},
		"gold": {name = "Amber Queen", a = "dc9a2c", b = "2c1a10", cost = 0, ach = "champion"}},
}
const GLOWS := {"cyan": "36e0ff", "amber": "ffb020", "lime": "9dff3a", "magenta": "ff3ec8", "violet": "a06bff", "white": "f4f8ff", "crimson": "ff3040"}
const SKINS := {
	"anthro": {
		"factory": {name = "Field Olive", a = "686a53", b = "43545d", g = "ff9a2e", cost = 0, note = "Tactical matte, straight from the works"},
		"service": {name = "Blackout", a = "2c2e30", b = "1b1c1e", g = "6fd8ff", cost = 0},
		"desert": {name = "Desert Tan", a = "a08a62", b = "3a3428", g = "ffb45a", cost = 0},
		"hazard": {name = "Hazard", a = "f2c21a", b = "1b1b1d", g = "ff7a1a", cost = 4},
		"arctic": {name = "Arctic", a = "e9f1f6", b = "8fa9ba", g = "7fe3ff", cost = 4},
		"magma": {name = "Magma", a = "2a1512", b = "120a0a", g = "ff5a14", cost = 8},
		"void": {name = "Void", a = "171029", b = "0b0815", g = "a14bff", cost = 0, ach = "sharp"},
		"gilded": {name = "Gilded", a = "d8a83a", b = "f1e6cf", g = "fff0b0", cost = 0, ach = "hundred"}},
	"xeno": {
		"factory": {name = "Bone", a = "b5ad9f", b = "453758", g = "ad50ff", cost = 0, note = "The color they hatch in"},
		"service": {name = "Deep Purple", a = "5a3a86", b = "2a1c3e", g = "9a8cff", cost = 0},
		"desert": {name = "Dune Shell", a = "c4a578", b = "4a3040", g = "ffc27a", cost = 0},
		"hazard": {name = "Wasp", a = "e8b020", b = "221428", g = "ff8a2a", cost = 4},
		"arctic": {name = "Frostbone", a = "dcebf2", b = "6f86b8", g = "8fe8ff", cost = 4},
		"magma": {name = "Emberglass", a = "33121c", b = "14080e", g = "ff4a2a", cost = 8},
		"void": {name = "Nebula", a = "141036", b = "3a1a5c", g = "c04bff", cost = 0, ach = "sharp"},
		"gilded": {name = "Royal Jelly", a = "d99e34", b = "f2dfc0", g = "ffe9a0", cost = 0, ach = "hundred"}},
}
## Whatever lies about in the arena belongs to neither kind.
const NEUTRAL := {a = "2c2e30", b = "1b1c1e", g = "6fd8ff"}

## Every gun takes the same sights, but the sniper: it has its scope, or the holo. mul: how much closer it brings things than the gun does by itself. up: how fast it comes to the eye.
const SIGHTS := {
	"iron": {name = "Iron", cost = 0, mul = 0.92, up = 1.25, note = "Nothing in the way, and the quickest to the eye"},
	"dot": {name = "Dot", cost = 1, mul = 1.0, up = 1.0, note = "One lit dot. Where it is, the shot goes"},
	"holo": {name = "Holo", cost = 2, mul = 1.14, up = 0.85, note = "A lit mark in a wide window. A little closer, a little slower"},
	"scope": {name = "Scope", cost = 0, mul = 1.0, up = 0.9, note = "Four times closer. The sniper is born with it"},
}
static func sights(id: String) -> Array: return ["scope", "holo"] if id == "sniper" else (["iron", "dot", "holo"] if id in MAINS or id in SIDES else [])
static func sight(id: String, want: Variant) -> String: var l := sights(id); return "" if l.is_empty() else (want if want is String and want in l else l[0])
static func zoom(id: String, with: String) -> float:
	if id == "sniper" and with != "scope": return 1.9 * float(SIGHTS.holo.mul)
	return float(WEAPONS[id].zoom) * float(SIGHTS.get(with, {mul = 1.0}).mul)
## What the Xenobots call the same guns.
const XENO_GUNS := {"rifle": "XN-04 Marrow", "shotgun": "XC-14 Maw", "sniper": "XL-9 Longtooth", "lmg": "XH-24 Carapace", "smg": "XS-4 Stinger", "pistol": "XP-8 Talon", "magnum": "XM-12 Gorgon", "machpistol": "XT-8A Chitter", "sword": "XB-6 Shear", "hammer": "XK-3 Molar"}
const GUN_CLASS := {"rifle": "Assault rifle", "shotgun": "Shotgun", "sniper": "Sniper rifle", "lmg": "Light machine gun", "smg": "Submachine gun", "pistol": "Standard pistol", "magnum": "Heavy pistol", "machpistol": "Auto pistol", "mallet": "Rubber mallet", "sword": "Two-handed sword", "hammer": "War hammer"}
## A robot can learn to use what the other kind makes: so many of them scrapped with the same type of gun, and their version of it is its to carry.
const LEARN := 50
## A gun in a finish. What a robot has taken over from the other kind keeps its maker's colors until it is painted.
static func finish(skin: String, kind: String, id := "", make := "") -> Dictionary: return SKINS[make if skin == "factory" and SKINS.has(make) and XENO_GUNS.has(id) else kind][skin]
## What a sword glows in. The first is the way it left the works, and that depends on whose works. The others are won with melee weapons only.
const BLADES := {
	"works": {name = "As forged", cost = 0, note = "Embers in an Anthrobot's sword, plasma in a Xenobot's"},
	"azure": {name = "Azure", cost = 0, ach = "bonk", note = "Cold as a pilot light", hot = "e0f6ff", mid = "2f9bff", deep = "0a2a8c"},
	"jade": {name = "Jade", cost = 0, ach = "parry", note = "For those who send it back", hot = "e6ffdc", mid = "35e06a", deep = "0a5a34"},
	"gold": {name = "Sunlight", cost = 0, ach = "riposte", note = "For those who finish what they start", hot = "fff6d0", mid = "ffb81e", deep = "8a4a06"},
	"frost": {name = "Frost", cost = 0, ach = "clean", note = "Not a scratch on you", hot = "ffffff", mid = "c8dcf0", deep = "5a7090"},
	"rose": {name = "Neon Rose", cost = 0, ach = "fifty", note = "Fifty robots have seen it up close", hot = "ffe6f4", mid = "ff4fa0", deep = "8a1450"},
	"void": {name = "Eventide", cost = 0, ach = "reign", note = "Black, with a pale burning edge", hot = "f4f0ff", mid = "9a86ff", deep = "050209", dark = true},
}
static func gun_name(id: String, make := "") -> String: return XENO_GUNS[id] if make == "xeno" and XENO_GUNS.has(id) else String((MELEE[id] if MELEE.has(id) else WEAPONS[id]).name)

const ACHIEVEMENTS := {
	"first": {name = "Hello, World", alien = "First Light", note = "Scrap your first robot", stat = "kills", goal = 1, tokens = 2},
	"ace": {name = "Unhandled Exception", alien = "Unbroken Shell", note = "5 kills without being scrapped", stat = "best_streak", goal = 5, tokens = 3},
	"sharp": {name = "No Head? :(", alien = "No Head? :(", note = "25 headshot kills (unlocks the %s finish)", gives = ["SKINS", "void"], stat = "headshots", goal = 25, tokens = 4},
	"hundred": {name = "Garbage Collector", alien = "Apex Predator", note = "100 kills (unlocks the %s finish)", gives = ["SKINS", "gilded"], stat = "kills", goal = 100, tokens = 6},
	"champion": {name = "Root Access", alien = "Hive Mother", note = "Win 3 matches (unlocks %s paint)", gives = ["PAINTS", "gold"], stat = "wins", goal = 3, tokens = 6},
	"airborne": {name = "Flight Mode", alien = "Pounce", note = "10 kills while airborne", stat = "air_kills", goal = 10, tokens = 4},
	"boom": {name = "Core Dump", alien = "Burst Pod", note = "3 kills with self-destruct", stat = "sd_kills", goal = 3, tokens = 4},
	"far": {name = "Long-Distance Call", alien = "Song Across The Void", note = "Scrap a robot from 100 metres", stat = "far_kills", goal = 1, tokens = 4},
	"bonk": {name = "Percussive Maintenance", alien = "First Bite", note = "10 kills with a hammer or sword (unlocks the %s blade)", gives = ["BLADES", "azure"], stat = "bonks", goal = 10, tokens = 2},
	"parry": {name = "Return To Sender", alien = "Mirror Shell", note = "Parry 10 blows (unlocks the %s blade)", gives = ["BLADES", "jade"], stat = "parries", goal = 10, tokens = 2},
	"riposte": {name = "Exit Strategy", alien = "Cast Out", note = "Finish 10 staggering robots (unlocks the %s blade)", gives = ["BLADES", "gold"], stat = "ripostes", goal = 10, tokens = 3},
	"clean": {name = "Frame Perfect", alien = "Untouched Moult", note = "5 kills in a row in a mallet round (unlocks the %s blade)", gives = ["BLADES", "frost"], stat = "best_bonks", goal = 5, tokens = 3},
	"fifty": {name = "Full Metal Racket", alien = "Queen's Blade", note = "50 kills with a hammer or sword (unlocks the %s blade)", gives = ["BLADES", "rose"], stat = "bonks", goal = 50, tokens = 4},
	"reign": {name = "Blackout", alien = "Eclipse", note = "Most kills in 3 mallet rounds (unlocks the %s blade)", gives = ["BLADES", "void"], stat = "bonk_rounds", goal = 3, tokens = 4},
}
static func ach_name(id: String, kind: String) -> String: return ACHIEVEMENTS[id].alien if kind == "xeno" else ACHIEVEMENTS[id].name
static func ach_note(id: String, kind: String) -> String:
	var a: Dictionary = ACHIEVEMENTS[id]; if not a.has("gives"): return a.note
	return a.note % (BLADES if a.gives[0] == "BLADES" else (SKINS if a.gives[0] == "SKINS" else PAINTS)[kind])[a.gives[1]].name

## Two lists of four colours, head to legs, for a look of this kind in this paint.
static func coat(kind: String, paint: String, look: Dictionary) -> Array:
	var p: Dictionary = PAINTS[kind].get(paint, PAINTS[kind].works); var a := []; var b := []
	for s: String in SLOTS: var c: Array = COATS[kind][look[s]]; a.append(c[0] if p.a == "" else p.a); b.append(c[1] if p.b == "" else p.b)
	return [a, b]

## The story the default playlist tells: the green valley, the city, a garden adrift over the clouds, the plant where your robot was put together and the one where theirs was grown, the spires by night, the jungle, the canyon town, the laboratories the plants took back, the burning worlds, and gardens above the clouds.
const JOURNEY := [5, 9, 14, 13, 11, 12, 8, 7, 10, 6, 1, 4, 0]
## style: who built it. soil/ground: material layer and tint for flat ground, worn patches and cliffs. See kit.gd and arena.gd.
const MAPS := [
	{id = "shatterbelt", flare = 0.6, rays = 0.26, tones = ["3f78b4", "ffecc8"], bank = 0.16, name = "SHATTERBELT", kind = "belt", style = "stone", note = "Gardens on what is left of a moon. The clouds are a long way down.", vista = {shade = 1500.0, shade_at = Vector3(0, 0, 0), air = {thick = 0.00060, h = 700.0, y = -200.0, col = "ccd4dc", glow = 0.34}, roots = ["shard_a", "shard_b", "shard_c"],
			tones = {stone = "b0a8a0", inner = "8e8880", raw = "9c8c7e", steel = "54382a", cap = "5c6a34", cap_on = 1.0, hang = "46582a", hang_on = 0.6, leaf_a = "22301a", leaf_b = "707a44"},
			ring = [["shard_a", 20.0, 330.0, 6.0, 0.50, 10.0], ["shard_b", 64.0, 430.0, 12.0, 0.62, -30.0], ["shard_c", 108.0, 360.0, 2.0, 0.55, 40.0], ["shard_a", 150.0, 560.0, 16.0, 0.85, 80.0], ["shard_b", 192.0, 340.0, 4.0, 0.50, 150.0], ["shard_c", 236.0, 500.0, 14.0, 0.75, -60.0], ["shard_a", 280.0, 400.0, 0.0, 0.60, 200.0], ["shard_b", 322.0, 640.0, 20.0, 0.95, 100.0],
				["world_a", 42.0, 980.0, 60.0, 1.5, 20.0], ["world_b", 132.0, 1250.0, 10.0, 1.7, 0.0], ["world_a", 214.0, 1100.0, 90.0, 1.3, 140.0], ["world_b", 300.0, 1500.0, 40.0, 2.0, 60.0], ["world_b", 256.0, 760.0, -150.0, 0.8, 200.0], ["world_a", 350.0, 1900.0, 120.0, 2.2, 250.0], ["world_b", 88.0, 2100.0, 70.0, 2.3, 300.0]]}, grav = 17.0, seed = 11, sizes = [30, 24, 20, 26, 16, 22, 14, 19, 25, 15, 21], amp = 0.07,
		hue = 1.0, soil = [5, 17, 4, 10], path_col = "bc9e7a", ssao = false, ground = ["a2a47e", "969070", "d2c6b4"], patchy = 0.36, sere = 0.6, calm = 0.45, vivid = 0.74, dirt = "6e5236", photo = ["warm", 0.6001, 0.95, "f4f6ff"], air = 0.75, amb_sky = 0.6, bounce = "8c96a0", vein = "ffd27a", veinp = 0.0, build = ["dccfb4", "a89c82", "ffcf82"], third = "94866a", sun = "ffe4c0", sun_e = 2.9, sun_up = 34.0, amb = "b4bcc0", amb_e = 1.4, agx = 1.2, grade = [1.0, 1.14, 1.12],
		sky = ["4a7fae", "dcd6cc", "3a6a98", "6a90b0"], stars = 0.0, hud = "sun", moon = [150.0, 20.0, 0.24, "f2efe8", "LITANY"], giant = [64.0, 30.0, 0.10, "ecd4b0", "THE CANTOR"], moonlet = [205.0, 46.0, 0.05, "eef0ee", "ECHO"], body = 1.0, veil_amt = 0.2, tilt = 0.5, clouds = 0.4, cloud_col = "f4ece0", fog = 0.0024, fog_col = "b8cde0", aerial = 0.4, scatter_sun = 0.08, scatter = "rock", moss_b = 0.8, leafy = 1.0, ivy = "a4ae84",
		kinds = ["cover", "alley", "flare_24", "ledge", "bunker", "gate", "fins", "ruin", "cover"], cast = "a59a88", growth = "7e8440", plants = [["fern", 700, 0.7, 1.5, "1d3014", "dce2c0"], ["shrub", 420, 0.6, 1.5, "1d3014", "e4e6c2"], ["thorn", 160, 0.6, 1.1, "4a3a24", "d8c8a4"], ["flower", 220, 0.8, 1.4, "8a2a50", "ffffff"]], turf = {per = 2.1, tall = 0.23, dry = 0.10, bloom = 0.22, reach = 72.0, high = "d0d8ac", straw = "ecdcb0"}, grass = {n = 5000, low = "22300f", high = "c4c69c", dry = 0.25}, trees = {n = 40, low = "17280c", high = "eeeecb", bark = "d8ccba", vines = 1.0},
		motes = {col = "fff6c8", size = 0.035, n = 90, drift = 0.8, fall = 0.0}, backs = [["islet", 0.2, 170.0, 34.0, 3.2, 0.1, 0.05], ["islet", 2.2, 215.0, -40.0, 4.2, -0.08, 0.0], ["islet", 4.2, 190.0, 58.0, 2.6, 0.0, 0.1]]},
	{id = "redline", tones = ["2f7890", "ffdcae"], bank = 0.30, name = "REDLINE CITADEL", kind = "terrain", style = "human", note = "Drowned in rust and dusk: concrete giants over a river of fire.", vista = {map = "redline", land = "canyon", from = 430.0, seed = 4, high = 300.0, calm = 260.0, wide = 420.0, base = -6.0, shade = 1500.0, air = {thick = 0.00150, h = 240.0, col = "dca488", glow = 0.46},
			tones = {stone = "a4968a", inner = "80736a", raw = "947c6c", steel = "5a3626", cap = "b47c56", cap_on = 0.7, dust = "a86442", dust_h = 46.0, flat_col = "bc8460", steep_col = "b4704e", strata = 1.0, lay_flat = 17.0, lay_steep = 11.0, under = "ff6a2a", under_h = 30.0},
			ring = [["yoke", 8.0, 330.0, -30.0, 0.85, 12.0, 0.0, 0.0], ["bore", -52.0, 420.0, -30.0, 0.9, -20.0, 0.0, 4.0], ["sill", 74.0, 360.0, -60.0, 0.8, 24.0, 0.0, -12.0], ["comb", 128.0, 400.0, -30.0, 1.0, 16.0, 0.0, 0.0], ["sill", 186.0, 620.0, -80.0, 1.2, -18.0, 0.0, 10.0], ["hollow", -122.0, 340.0, -26.0, 0.9, 30.0, 0.0, -5.0], ["bank", -165.0, 700.0, -20.0, 0.9, 8.0, 0.0, 0.0]]},
		grav = 24.0, seed = 5, size = 300.0, mesa = 9.0, plan = "redline",
		hue = 0.95, vivid = 0.74, body = 1.0, veil_amt = 0.25, soil = [17, 6, 11, 10], strata = 0.7, ground = ["dcc0a4", "bc9a7c", "ecd2c0"], path_col = "d2b496", photo = ["dusk", 0.6011, 1.0, "ffffff"], paint = 1.0, rise = 0.55, moss_b = 0.38, leafy = 0.8, ivy = "c8b860", cast = "95897c", growth = "6e6a2a", lava = -2.2, pad = "ramp", amb_sky = 0.6, bounce = "5a3a28", vein = "4cbcff", build = ["8d8374", "57504a", "4cbcff"], third = "8a4a2a", sun = "ffdcb4", sun_e = 2.7, agx = 1.4, sun_up = 27.0, amb = "a49aa4", amb_e = 1.15,
		sky = ["5c4a78", "f0bc8c", "c89a90", "5a4a78"], arc = [-150.0, 56.0, 0.02, 0.055, "f0d4c0"], stars = 0.7, hud = "tech", moon = [40.0, 24.0, 0.25, "f6e6d8", "MOON-01"], giant = [84.0, 36.0, 0.085, "ecc79c", "OLD COPPER"], moonlet = [108.0, 42.0, 0.03, "e6dccc", "MOON-02"], tilt = 0.4, clouds = 0.22, cloud_col = "f0b09c", fog = 0.0022, fog_col = "d4a484", aerial = 0.45, mist = [1.5, 0.05], river = 1.6,
		kinds = ["podium", "ledge", "twall", "gate", "keep", "cover", "ledge", "twall", "alley", "fins", "gate", "cover"], scatter = "rock", soot_b = 0.35, plants = [["twist", 14, 0.55, 0.95, "3c4a26", "b8b492"], ["thorn", 620, 0.7, 1.7, "3a2e20", "ffe8cc"], ["shrub", 150, 0.4, 0.9, "2c331c", "d0ccaa"]], meadow = {high = "dcc8a8", straw = "e8d0a8", tall = 0.30, dry = 0.6, desert = 1.0, much = 0.16}, grade = [1.0, 1.15, 1.14],
		motes = {col = "e8c090", size = 0.035, n = 90, drift = 3.0, fall = 0.4}, backs = [["spire", 5.3, 205.0, 22.0, 6.0, 0.0, 0.0], ["rockarch", 0.1, 215.0, 34.0, 5.5, 0.0, 0.0], ["spire", 3.0, 210.0, 24.0, 5.0, 0.0, 0.0, 2.0]]},
	{id = "spindle", tones = ["3a7a8c", "fff2cc"], bank = 0.14, name = "THE SPINDLE", kind = "cyl", style = "human", clean = true, note = "Inside a spinning habitat. The ceiling is also the floor.", grav = 18.0, seed = 21, radius = 56.0, length = 230.0,
		hue = 1.0, soil = [5, 17, 4, 14], vivid = 0.74, ground = ["a4b088", "a08c68", "c0c0ba"], patchy = 0.28, sere = 0.7, calm = 0.42, aged = 0.45, meadow = {high = "ccd6aa", straw = "ecdcb0", tall = 0.24, dry = 0.09, bloom = 0.30}, path_col = "e8e4dc", vein = "36e0ff", build = ["cdc6b2", "7d868a", "ff9f43"], third = "8a6a4a", sun = "fff0d2", sun_e = 2.5, amb = "a4c0dc", amb_e = 1.10, ssao = false, agx = 1.35, grade = [1.0, 1.12, 1.18], dirt = "6a5a40",
		sky = ["04070d", "0a1420", "123048", "1f5fa8"], stars = 1.0, hud = "sun", moon = [30.0, 5.0, 0.2, "c8d8e8", "HARBOUR"], fog = 0.0030, fog_col = "9ccbef", scatter = "rock", grass = {n = 7000, low = "26400f", high = "d4d8b8"}, trees = {n = 170, groves = 0.02, low = "1d3410", high = "eeeecb", bark = "c8bca8", vines = 1.0}, moss_b = 0.35,
		kinds = ["tower", "alley", "dish", "bunker", "helix", "cover", "arch", "dish", "alley", "cover", "podium"], plants = [["palm", 26, 0.6, 1.0, "26421a", "f0f8d8"], ["fern", 700, 0.7, 1.6, "1f3a16", "dce4c4"], ["shrub", 620, 0.6, 1.6, "1f3a16", "e0e4c4"], ["broad", 260, 0.5, 1.0, "14260c", "5a7038"], ["flower", 260, 0.8, 1.4, "7a2a48", "ffffff"]]},
	{id = "whiteout", cloud_col = "e2edff", tones = ["3a68b0", "fff4e4"], rays = 0.4, bank = 0.42, name = "WHITEOUT MOON", kind = "terrain", style = "human", note = "Lighter gravity, longer jumps, nowhere to hide.", vista = {map = "whiteout", land = "peaks", from = 430.0, seed = 33, high = 900.0, calm = 480.0, wide = 2200.0, base = -4.0, shade = 1600.0, air = {thick = 0.00150, h = 240.0, col = "b4c6dc", glow = 0.50},
			tones = {stone = "8a929a", inner = "6a727a", raw = "7c8288", steel = "46342c", cap = "e6eef8", cap_on = 1.0, hang = "c8d8e8", hang_on = 0.45, dust = "dce6f2", dust_h = 12.0, flat_col = "dfe8f2", steep_col = "7e8288", snow_y = -400.0, lay_flat = 8.0, lay_steep = 4.0},
			ring = [["bore", 62.0, 400.0, -34.0, 0.95, 14.0, 0.0, -4.0], ["comb", 155.0, 330.0, -40.0, 0.8, -12.0, 0.0, 7.0], ["sill", 196.0, 520.0, -90.0, 1.1, 20.0, 0.0, 9.0], ["yoke", 246.0, 380.0, -60.0, 0.9, -16.0, 0.0, 6.0], ["sill", 305.0, 640.0, -120.0, 1.2, 30.0, 0.0, -24.0], ["bank", 18.0, 760.0, -20.0, 1.0, 0.0, 0.0, 0.0]]},
		grav = 13.0, seed = 33, size = 285.0, mesa = 11.0,
		hue = 0.38, vivid = 0.75, body = 1.0, veil_amt = 0.25, strata = 0.45, soil = [8, 8, 11, 6], photo = ["cold", 0.6372, 0.85, "ffeedd"], amb_sky = 0.6, bounce = "a4b6cc", ground = ["e6eaee", "ccd8e0", "9aa2aa"], vein = "36e0ff", build = ["7f8a86", "3b464e", "ff6a3a"], third = "7a5038", sun = "fff0e0", sun_e = 2.2, sun_up = 28.0, amb = "a2acba", amb_e = 1.9, agx = 1.25, grade = [1.0, 1.10, 1.08], dirt = "b8c0c8",
		sky = ["060d1e", "2f5b7e", "1fae98", "3b5fd0"], stars = 0.8, hud = "tech", moon = [130.0, 15.0, 0.20, "dfeaf4", "MOTHER"], giant = [60.0, 30.0, 0.09, "9fc4d8", "BLUE ANVIL"], air = 0.5, mist = [1.0, 0.04], kinds = ["podium", "ledge", "keep", "alley", "gate", "cover", "monolith_38_0", "arch", "twall", "ledge", "cover", "fins", "viaduct", "flare_26", "cover"], cast = "8a9096", pad_col = "49d2ff", fog = 0.0030, fog_col = "8fa4b8", scatter = "rock", snow_b = 1.0, calm = 0.75,
		plants = [["pine", 190, 0.75, 1.75, "101a14", "a0b0a0"], ["thorn", 700, 0.6, 1.5, "3a322a", "c8bca8"], ["shrub", 160, 0.5, 1.1, "141c12", "b0b098"]], meadow = {high = "dccdb2", straw = "e8dcc0", tall = 0.30, dry = 0.6, desert = 1.0, much = 0.065},
		motes = {col = "ffffff", size = 0.045, n = 160, drift = 3.0, fall = 3.0}, backs = [["spire", 5.4, 205.0, 22.0, 5.5, 0.0, 0.0]]},
	{id = "cinder", tones = ["3a5a9c", "ffb878"], bank = 0.20, name = "CINDER TWINS", kind = "belt", style = "stone", note = "Charred ruins on two burning worlds, under what is left of the ring.", vista = {shade = 1500.0, shade_at = Vector3(0, 0, 0), air = {thick = 0.00055, h = 900.0, y = -300.0, col = "7a4034", glow = 0.30},
			tones = {stone = "8a7c74", inner = "665a54", raw = "4a3e3a", steel = "3a221a", cap = "3a3230", cap_on = 0.8, under = "ff5a1e", under_h = 70.0},
			ring = [["world_a", 24.0, 520.0, 10.0, 0.9, 0.0], ["shard_b", 70.0, 420.0, 30.0, 0.70, -30.0, 20.0, 30.0], ["world_b", 118.0, 760.0, -40.0, 1.2, 40.0], ["shard_c", 158.0, 380.0, 50.0, 0.60, 60.0, -30.0, 20.0], ["world_a", 205.0, 1000.0, 80.0, 1.6, 160.0], ["shard_a", 246.0, 460.0, -30.0, 0.65, 20.0, 24.0, -20.0], ["world_b", 288.0, 640.0, 40.0, 1.0, 260.0], ["shard_b", 330.0, 540.0, 90.0, 0.80, 100.0, -50.0, 40.0], ["world_b", 350.0, 1500.0, 120.0, 2.2, 90.0], ["world_a", 92.0, 1700.0, 140.0, 2.4, 30.0], ["world_a", 264.0, 1800.0, 60.0, 2.5, 200.0]]}, grav = 18.0, seed = 8, sizes = [44, 40, 14, 17, 13, 18, 12, 16], amp = 0.06,
		hue = 0.5, soil = [6, 17, 4, 6], path_col = "c8b8b0", ground = ["d0c0b8", "8a7a72", "d8c8bc"], vein = "ff5a14", veinp = 2.6, build = ["b4a698", "6a625c", "ff7a1a"], third = "82766c", sun = "ffa468", sun_e = 3.0, amb = "9a9cb4", amb_e = 2.1, agx = 1.35,
		sky = ["1a1a2c", "6a3a34", "9a5a40", "46406a"], stars = 0.1, ring = 2.0, hud = "tech", moon = [165.0, 30.0, 0.22, "d8907a", "THE WITNESS"], moonlet = [100.0, 48.0, 0.05, "e0b8a0", "CINDER III"], kinds = ["cover", "alley", "flare_24", "ledge", "bunker", "gate", "fins", "cover"], cast = "6e645e", pad = "hazard", pad_col = "ff8a3a", clouds = 0.0, fog = 0.0012, fog_col = "6a3428", scatter = "shard", soot_b = 0.6, grade = [1.0, 1.12, 1.06],
		motes = {col = "ff9a4a", glow = 2.2, size = 0.04, n = 150, drift = 1.6, fall = -0.9, a = 0.9}, backs = []},
	{id = "verdant", tones = ["3f70a0", "ffdca4"], bank = 0.18, name = "VERDANT REACH", kind = "terrain", style = "stone", note = "Rope bridges, holed cliffs and falling water.", vista = {roots = ["yoke", "hollow", "comb"], map = "verdant", land = "peaks", from = 430.0, seed = 52, high = 620.0, calm = 470.0, wide = 2200.0, base = -4.0, shade = 1500.0, air = {thick = 0.00190, h = 300.0, col = "d8d4c0", glow = 0.62},
			homes = [{who = "human", at = [-215, 110], r = 105.0, n = 22, seed = 3, trees = 150, turn = 115.0, dry = 0.6, steep = 9.0}], craft = [["hopper", 90, 60, 190, 215, -4, 1.0], ["hopper", -140, 110, 360, 60, 0, 1.0]],
			tones = {stone = "b4aa98", inner = "8e8678", raw = "a08c74", steel = "5a3a28", cap = "56682e", cap_on = 1.0, hang = "46581f", hang_on = 0.9, flat_col = "7a7c48", steep_col = "a49680", green = "4c5c26", green_on = 1.0, green_top = 900.0, lay_flat = 5.0, lay_steep = 4.0},
			ring = [["bank", 6.0, 640.0, -20.0, 0.9, 6.0, 0.0, 0.0], ["yoke", -48.0, 380.0, -30.0, 0.95, 10.0, 0.0, 0.0], ["sill", 52.0, 460.0, -70.0, 1.0, -22.0, 0.0, 11.0], ["hollow", 104.0, 330.0, -24.0, 0.95, 20.0, 0.0, -4.0], ["bore", 172.0, 480.0, -30.0, 1.0, -10.0, 0.0, 0.0], ["comb", -128.0, 420.0, -36.0, 1.0, 24.0, 0.0, 6.0]]},
		grav = 21.0, seed = 14, size = 300.0, mesa = 8.0, plan = "verdant", sun_az = -24.0,
		hue = 1.0, soil = [5, 17, 11, 10], strata = 0.5, ledge = 0.45, vivid = 0.72, ledge_col = "545836", ground = ["9ca27e", "9c8764", "c2b49e"], patchy = 0.40, sere = 0.8, calm = 0.45, path_col = "bc9e7a", still = 0.4, water_col = ["7fbcb4", "1d5a5a"], dirt = "6e5236", photo = ["warm", 0.6001, 1.0, "ffffff"], paint = 1.0, rise = 0.40, root_col = "a08c74", amb_sky = 0.7, bounce = "4a4630", vein = "7fffd0", build = ["ece2cc", "b8ab92", "5fffd8"], third = "a89a80", sun = "ffdaa4", sun_e = 3.0, agx = 1.2, sun_up = 27.0, amb = "b0a8b4", amb_e = 1.3,
		sky = ["3a6fb6", "ffe3bc", "3a6a98", "6a90b0"], stars = 0.0, hud = "sun", moon = [-40.0, 31.0, 0.055, "f4f4f0", "MOON-01"], clouds = 0.42, cloud_col = "fff0de", fog = 0.0019, fog_col = "dfd6c0", aerial = 0.45, scatter_sun = 0.26, mist = [0.6, 0.05], water = -0.6,
		kinds = ["ruin", "cover", "arch", "vat", "alley", "cover", "ruin", "bunker", "cover", "fins"], plants = [["palm", 8, 0.7, 1.1, "24401a", "eaf4cc"], ["fern", 1500, 0.8, 1.7, "1d3014", "dce2c0"], ["shrub", 1200, 0.6, 1.8, "1d3014", "e4e6c2"], ["thorn", 260, 0.6, 1.1, "4a3a24", "d8c8a4"], ["flower", 500, 0.8, 1.4, "8a2a50", "ffffff"]], scatter = "rock", moss_b = 0.8, leafy = 1.0, grade = [1.0, 1.12, 1.12],
		ivy = "a4ae84", body = 1.0, veil_amt = 0.25, meadow = {high = "a4ac84", straw = "d8c090", tall = 0.24, dry = 0.13, bloom = 0.35}, grass = {n = 16000, low = "22300f", high = "ccccac", dry = 0.22}, trees = {n = 80, low = "17280c", high = "eeeecb", bark = "d8ccba", vines = 1.0}, motes = {col = "fff6c8", size = 0.035, n = 90, drift = 0.7, fall = 0.05},
		backs = []},
	{id = "quarantine", tones = ["2f7a80", "ffeccc"], rays = 0.6, name = "QUARANTINE", kind = "halls", style = "human", note = "The plants in the laboratories got out first. Nobody talks about the other end.", grav = 21.0, seed = 3,
		soil = [7, 7, 4], ground = ["808080", "808080", "808080"], vein = "7dff5a", build = ["dfe6e8", "59646a", "7dff9a"], sun = "ffe2b8", sun_e = 2.7, sun_up = 50.0, amb = "98988c", amb_e = 0.62, agx = 1.25, photo = ["warm", 0.6001, 0.95, "f6f6ff"], bounce = "4a463a",
		sky = ["4a7fae", "e2dccb", "3a6a98", "6a90b0"], stars = 0.0, hud = "tech", moon = [150.0, 44.0, 0.12, "f4f4f0", "MOON-01"], giant = [-120.0, 40.0, 0.06, "f0e6d6", "AMBER"], body = 1.0, veil_amt = 0.25, tilt = 0.42, clouds = 0.42, cloud_col = "fff2dc", fog = 0.0016, fog_col = "b4ae9e", vol = [0.008, "efe8da", 0.5], ssr = false, scale = 0.88, scatter = "rock", ivy = "b0b88c", grade = [1.0, 1.08, 1.04],
		motes = {col = "c8d8d0", size = 0.022, n = 60, drift = 0.3, fall = 0.05},
		themes = {"lab": {build = ["b2ad9c", "5c625a", "9cd8b4"], third = "77705f", clean = true, leafy = 1.0, wet = 0.45, moss = 0.8, aged = 1.0, lamp = "f4e6c8"}, "soot": {build = ["8a8a6c", "56534a", "ff9a26"], third = "6e3c22", soot = 0.55, wet = 1.0, lamp = "ff9a38"}},
		furnish = [["podium", 10.0, 5.5, 0.0], ["podium", 18.5, 2.5, 0.0], ["podium", 11.0, 10.5, 0.0], ["podium", 17.0, 15.0, 0.0], ["catwalk", 8.0, 9.0, 0.0], ["catwalk", 14.0, 12.0, 3.14], ["catwalk", 20.0, 10.0, 0.0], ["tank", 1.4, 1.4, 0.0], ["tank", 3.6, 1.4, 0.0], ["tank", 1.4, 2.8, 0.0], ["tank", 3.8, 3.0, 1.0], ["tank", 4.0, 8.0, 0.0], ["tank", 8.3, 4.2, 0.0], ["tank", 11.8, 4.2, 0.0], ["tank", 8.3, 6.8, 0.0], ["tank", 11.8, 6.8, 0.0], ["tank", 1.5, 13.8, 0.0], ["tank", 3.6, 15.2, 0.0], ["cover", 14.0, 9.4, 0.4], ["cover", 8.4, 11.6, 1.2], ["cover", 16.4, 3.8, 0.3], ["cover", 20.4, 1.6, 1.2], ["cover", 19.0, 14.4, 0.2], ["cover", 2.6, 14.6, 1.57]],
		layout = [
			"########################",
			"#bbbb####aaaaa##dddddd##",
			"#bbbbaaaaa###accddddddc#",
			"#bbbb#a####aaa##ddddddc#",
			"##aa##a#bbbbb###ddddddc#",
			"##a###a#bbbbb###c##c##c#",
			"#aaaaaaabbbbbcccc##c##c#",
			"#a#bbb##bbbbb#c##cccc#c#",
			"#a#bbbaa##a###c##c##c#c#",
			"#a#bbb#ooooooooo##ddddc#",
			"#aa####oooooooooccddddc#",
			"##aaaaaooooooooo##dddd##",
			"##a##a#ooooooooo#c######",
			"#bbbbaa##a##c##c#cccccc#",
			"#bbbba##aa##cc#ddddd##c#",
			"#bbbbaaaa####ccdddddccc#",
			"#bbbb##a######cddddd####",
			"########################"]},
	{id = "overgrowth", flare = 0.7, tones = ["3f7aa8", "ffeccc"], rays = 0.34, bank = 0.20, name = "OVERGROWTH", kind = "terrain", style = "stone", note = "Something grew through the drowned city. It is still growing.", vista = {roots = ["needle", "hollow", "yoke"], map = "overgrowth", land = "peaks", from = 430.0, seed = 14, high = 300.0, calm = 500.0, wide = 2000.0, base = -6.0, shade = 1200.0, air = {thick = 0.00230, h = 130.0, col = "b8ccc4", glow = 0.56},
			tones = {stone = "8a8c7e", inner = "666a5e", raw = "74705e", steel = "4e3628", cap = "4c5c28", cap_on = 1.0, hang = "3a4e20", hang_on = 1.2, dust = "3c4424", dust_h = 16.0, flat_col = "5a6238", steep_col = "6c6a58", green = "3e5222", green_on = 1.0, green_top = 900.0, lay_flat = 5.0, lay_steep = 4.0},
			ring = [["needle", -18.0, 250.0, -24.0, 1.1, 20.0, 0.0, 13.0], ["needle", 22.0, 330.0, -30.0, 1.5, 200.0, 0.0, 9.0], ["needle", 64.0, 260.0, -24.0, 1.0, 130.0, 0.0, -16.0], ["needle", 118.0, 300.0, -30.0, 1.3, 40.0, 0.0, -10.0], ["hollow", 160.0, 340.0, -36.0, 1.0, 20.0, 0.0, -8.0], ["needle", 205.0, 280.0, -26.0, 1.2, 250.0, 0.0, 12.0], ["needle", 262.0, 320.0, -30.0, 1.5, 90.0, 0.0, 8.0], ["yoke", -62.0, 520.0, -50.0, 1.1, 14.0, 0.0, 3.0], ["needle", 236.0, 480.0, -30.0, 2.0, 10.0, 0.0, -6.0]]},
		grav = 21.0, seed = 31, size = 300.0, mesa = 8.0, plan = "overgrowth", sun_az = -62.0,
		hue = 0.9, soil = [5, 17, 4, 10], strata = 0.35, ledge = 0.95, vivid = 0.74, ledge_col = "3c4a26", ground = ["86946a", "7c6c50", "b8ac98"], patchy = 0.42, sere = 0.25, calm = 0.42, path_col = "8f7e62", dirt = "56432e", water_col = ["86c0c0", "24565e"], still = 1.0, cast = "8a8a80", growth = "6a7440", shell_col = "9d8ca6", pad = "hazard", amb_sky = 0.45, bounce = "4a5240", vein = "6fe8c8", build = ["c0b498", "8f8670", "6ff0d0"], third = "8a7c64", sun = "ffe2c0", sun_e = 2.2, agx = 1.36, sun_up = 27.0, amb = "a8b0b4", amb_e = 1.75,
		sky = ["4f8ab8", "e6eee6", "1a5a66", "1a3c54"], rise = 0.42, stars = 0.0, photo = ["warm", 0.6001, 1.0, "ffffff"], paint = 1.0, hud = "tech", moon = [-26.0, 17.0, 0.20, "f0eee6", "MOON-A"], giant = [12.0, 31.0, 0.10, "ece0cc", "LUNAR-1"], moonlet = [16.0, 15.0, 0.020, "eef0ee", "MOON-B"], body = 1.0, veil_amt = 0.2, tilt = 0.35, clouds = 0.20, cloud_col = "fff6ea", fog = 0.0026, fog_col = "b8d0d6", aerial = 0.35, scatter_sun = 0.15, mist = [3.0, 0.045], water = -0.6,
		kinds = ["ruin", "cover", "vat", "ruin", "cover", "fins"], scatter = "rock", moss_b = 1.0, leafy = 1.6, grade = [1.0, 1.10, 1.08], ivy = "b4c290",
		plants = [["palm", 14, 0.7, 1.25, "1c3414", "dcecc0"], ["twist", 10, 0.5, 0.8, "2a1830", "a878b0", 0.75], ["shroom", 12, 0.55, 1.4, "ffffff", "ffffff"], ["fern", 2600, 1.0, 2.6, "16300f", "e0eec8"], ["shrub", 1100, 0.7, 1.9, "18300f", "d8e4bc"], ["broad", 900, 0.5, 1.15, "0e200a", "4e6830"], ["rosette", 260, 0.7, 1.7, "0c2428", "4c747a"], ["rosette", 130, 0.5, 1.0, "24102a", "7c4a74"], ["broad", 150, 0.5, 0.9, "341010", "a04a2c"], ["flower", 260, 0.8, 1.4, "8a2a50", "ffffff"]],
		meadow = {high = "92a472", straw = "c8b080", tall = 0.27, dry = 0.05, bloom = 0.12, sere = 0.15}, grass = {n = 9000, low = "1a300f", high = "c8d4a8", dry = 0.05}, trees = {n = 46, low = "142a0c", high = "dce8c0", bark = "a8987c", vines = 1.0, big = 1.7}, motes = {col = "fff0c0", size = 0.035, n = 90, drift = 0.5, fall = 0.03},
		backs = [["rockarch", 5.9, 235.0, 30.0, 5.5, 0.0, 0.0], ["spire", 0.35, 225.0, 24.0, 6.5, 0.0, 0.0], ["spire", 5.4, 260.0, 24.0, 7.5, 0.0, 0.0], ["spire", 3.4, 215.0, 24.0, 6.0, 0.0, 0.0], ["rockarch", 2.5, 230.0, 30.0, 6.0, 0.0, 0.0], ["spire", 1.7, 220.0, 24.0, 6.5, 0.0, 0.0]]},
	{id = "vesper", tones = ["3a50d0", "f4e4ff"], bank = 0.12, name = "VESPER SPIRES", kind = "terrain", style = "alien", note = "Nobody has met whoever built these. The lamps are still on.", vista = {roots = ["needle", "comb", "yoke"], map = "vesper", land = "peaks", from = 430.0, seed = 71, high = 760.0, calm = 460.0, wide = 2000.0, base = -6.0, shade = 1500.0, air = {thick = 0.00105, h = 220.0, col = "8a6cc4", glow = 0.34},
			homes = [{who = "xeno", at = [-40, 300], r = 150.0, n = 20, seed = 4, trees = 130, turn = 180.0, grand = 1.9}], craft = [["ray", 120, 70, 210, 150, 0, 1.0], ["crown", 420, 210, 480, 40, 8, 1.4]],
			tones = {leaf_a = "241a58", leaf_b = "c86ab4", stone = "8c8298", inner = "685e7a", raw = "7a6a80", steel = "44304a", cap = "7a4a8c", cap_on = 0.9, hang = "6a3a84", hang_on = 0.7, dust = "a07c9c", dust_h = 26.0, flat_col = "8a6484", steep_col = "6c5a74", green = "743c8c", green_on = 0.7, green_top = 500.0, lay_flat = 17.0, lay_steep = 4.0, strata = 0.5},
			ring = [["comb", 20.0, 420.0, -30.0, 1.0, 10.0, 0.0, 0.0], ["bore", 84.0, 470.0, -40.0, 1.0, -14.0, 0.0, 5.0], ["sill", 142.0, 560.0, -80.0, 1.1, 26.0, 0.0, -14.0], ["yoke", 208.0, 430.0, -40.0, 1.0, -8.0, 0.0, 0.0], ["needle", 262.0, 320.0, -20.0, 1.6, 40.0, 0.0, 9.0], ["bank", 318.0, 680.0, -20.0, 0.9, 6.0, 0.0, 0.0]]},
		grav = 19.0, seed = 47, size = 300.0, mesa = 11.0, plan = "vesper", sun_az = 128.0,
		hue = 0.06, soil = [4, 17, 11, 4], strata = 0.85, slabs = 1.0, vivid = 0.72, ground = ["b98b9a", "83616e", "cca0ac"], patchy = 0.40, path_col = "c0a0a8", dirt = "664a5e", amb_sky = 0.35, bounce = "3a2a5a", vein = "40d8ff", build = ["787c9e", "2e2d40", "40d0ff"], third = "564f78", cast = "8a80a0", growth = "5a4a78", sun = "ece0ff", sun_e = 2.15, sun_up = 36.0, amb = "8478bc", amb_e = 1.36, agx = 1.45,
		sky = ["1c1d3a", "aa80ea", "48307c", "5c2c60"], rise = 0.21, deep = 1.0, stars = 4.2, arc = [82.8, 59.0, -0.350, 0.180, "bca79e", 0.92], air = 0.15, glare = 0.25, hud = "tech", moon = [-174.0, 12.0, 0.030, "e6dcf4", "PALE EYE"], moonlet = [-111.0, 28.0, 0.020, "d8c8f0", "SPLINTER"], body = 0.4, veil_amt = 0.0, clouds = 0.0, fog = 0.0015, fog_col = "9a86d0", aerial = 0.22, scatter_sun = 0.1, mist = [2.4, 0.085],
		haze = [[152.0, 2.0, 11.0, "58d8f0", "a878f0", 0.8], [215.0, 1.0, 20.0, "60c8f0", "b080f0", 0.7]],
		aurora = [[26.0, -52.0, 900.0, 265.0, 590.0, 420.0, "40ffb0", "a03cff", 1.9], [10.0, -56.0, 1010.0, 205.0, 400.0, 300.0, "38f0c0", "8a50ff", 1.1], [120.0, 205.0, 940.0, 300.0, 520.0, 460.0, "40ffc8", "a048ff", 1.7], [62.0, 118.0, 1040.0, 560.0, 330.0, 420.0, "50ffb8", "e048d8", 1.3]],
		kinds = ["horn_e", "horn_t", "cover", "horn_e", "horn_t", "horn_e", "horn_t"], scatter = "rock", pad = "octa", grade = [1.0, 1.18, 1.12], ivy = "a890d8",
		plants = [["rosette", 60, 0.5, 1.2, "1c2450", "6a8ad8"]],
		motes = {col = "a8e8ff", glow = 1.6, size = 0.035, n = 110, drift = 0.5, fall = -0.05}, backs = []},
	{id = "narrows", tones = ["2c5cc4", "ffd4b0"], name = "THE NARROWS", kind = "stack", plan = "narrows", style = "human", note = "Eight metres across and thirty up. The rent is murder.", grav = 21.0, seed = 61, sun_az = 24.0,
		soil = [7, 7, 4], ground = ["808080", "808080", "808080"], vein = "3affd0", build = ["6e737c", "343a42", "ffc890"], third = "7a4a34", face = 12, flush = 1.0, wet = 1.0, rain = 1.0, pour = 1.0, dirt = "4a4e56", path_col = "8a909a",
		themes = {"conc": {build = ["7c8088", "343a42", "cfe6ff"], third = "5c4a40", face = 23, finish = "conc", windows = 0.36, wet = 0.35, rain = 0.0}, "plaster": {build = ["9a7466", "3a3634", "ffc080"], third = "3c625c", face = 22, finish = "plaster", windows = 0.46, wet = 0.25, rain = 0.0},
			"iron": {build = ["4c666a", "2c3236", "ffa8d0"], third = "8a4a2a", face = 18, finish = "iron", windows = 0.32, wet = 0.45, rain = 0.0}, "white": {build = ["b4b8b6", "424a50", "8affdc"], third = "4a7a70", face = 11, finish = "white", aged = 0.7, windows = 0.42, wet = 0.3, rain = 0.0}},
		sky = ["101c4c", "a06aa0", "2a2a6a", "7a4a7a"], rise = 0.42, stars = 0.4, clouds = 0.55, cloud_col = "6a5a86", air = 0.6, bounce = "1c2030", hud = "tech", moon = [150.0, 46.0, 0.05, "dfe6f6", "NIGHT SHIFT"], body = 0.4, veil_amt = 0.0, fog = 0.0095, fog_col = "50649a", aerial = 0.2, scatter_sun = 0.0,
		sun = "a8b8ff", sun_e = 1.5, sun_up = 58.0, shade = 48.0, amb = "7c92c4", amb_e = 1.5, amb_sky = 0.2, agx = 1.75, ssao = false, grade = [1.0, 1.14, 1.14], scatter = "rock", pad = "ring", backs = []},
	{id = "longdrop", flare = 0.6, tones = ["4a78a0", "ffeec8"], rays = 0.2, name = "LONGDROP", kind = "stack", plan = "longdrop", style = "human", note = "Everybody starts at the bottom. The way out is up.", grav = 15.0, seed = 73, sun_az = 14.0,
		soil = [7, 7, 4], ground = ["808080", "808080", "808080"], vein = "ffb84a", build = ["d8c0a8", "7a5238", "ffc27a"], third = "b87848", face = 10, finish = "timber", flush = 1.0, dirt = "a08a74", path_col = "d8c0a8",
		themes = {"cut": {build = ["f0d4c0", "7a5238", "ffc27a"], third = "c08a68", face = 2, finish = "cut", windows = 0.55, moss = 0.08}, "rosa": {build = ["e8aca0", "5e4232", "ffc27a"], third = "d8884e", face = 22, finish = "clay", windows = 0.5}, "ocker": {build = ["e29a62", "5a3c2c", "ffc27a"], third = "e8b0a4", face = 22, finish = "clay", windows = 0.5}, "chalk": {build = ["e6b9a4", "604636", "ffc27a"], third = "d8788a", face = 22, finish = "clay", windows = 0.5}},
		sky = ["e698f4", "ffbaf4", "ecaaea", "f6b4d6"], lift = 0.92, rise = 0.7, stars = 0.0, clouds = 0.0, cloud_col = "fff0fa", air = 0.9, bounce = "b08c8c", hud = "sun", suns = [[0.0, 38.0, 0.115, "ffd860", "OLD GOLD"], [-13.0, 29.0, 0.062, "f0104a", "THE EMBER"]], body = 0.4, veil_amt = 0.0, fog = 0.0030, fog_col = "e2b4d6", aerial = 0.3, scatter_sun = 0.05,
		sun = "fff0c8", sun_e = 2.7, sun_up = 40.0, shade = 80.0, amb = "e0c0d8", amb_e = 1.8, amb_sky = 0.4, agx = 1.12, ssao = false, grade = [1.0, 1.12, 0.96], scatter = "rock", pad = "ramp", backs = [], motes = {col = "ffe8c8", size = 0.022, n = 60, drift = 0.3, fall = 0.05}},
	{id = "plant", lamp_far = 28.0, tones = ["2a7c98", "ffd2a0"], name = "FABRICATION PLANT", kind = "stack", plan = "plant", style = "human", note = "This is where you were made. The floor is lava, and means it.", grav = 21.0, seed = 91, sun_az = 148.0, lava = 1.45, burn = 14.0,
		soil = [7, 7, 4], ground = ["808080", "808080", "808080"], vein = "ff8a3a", build = ["77706a", "3a3634", "ffb070"], third = "8a3f1e", face = 12, flush = 1.0, soot_b = 0.22, dirt = "3a302c", path_col = "8a909a",
		barren = true, aged = 0.55, finish = "forge", themes = {"forge": {finish = "forge", build = ["736b66", "383433", "ffb070"], third = "8a3f1e", face = 23}, "round": {finish = "forge", build = ["736b66", "383433", "ffb070"], third = "8a3f1e", face = 23, flush = 0.0}, "works": {finish = "iron", build = ["66706e", "343536", "ffd9a8"], third = "a8481e", face = 18, windows = 0.55}},
		magma = {crust = "3a2c28", deep = "ff2a04", hot = "ffa64a", gain = 1.0},
		sky = ["1c1e26", "8a4a34", "5a3230", "3a3440"], rise = 0.4, stars = 0.12, clouds = 0.7, cloud_col = "6a3a2c", air = 0.7, bounce = "a8481e", hud = "tech", moon = [150.0, 38.0, 0.12, "e8a078", "THE SMITHY"], body = 0.5, veil_amt = 0.2, fog = 0.0030, fog_col = "6e4234", aerial = 0.3, scatter_sun = 0.1,
		sun = "ffd8b8", sun_e = 2.6, sun_up = 40.0, shade = 90.0, amb = "a4a8b4", amb_e = 1.2, amb_sky = 0.2, agx = 1.45, ssao = false, grade = [1.0, 1.12, 1.08], scatter = "rock", pad = "hazard", pad_col = "4cc8ff",
		motes = {col = "ff9a4a", glow = 2.4, size = 0.035, n = 110, drift = 1.4, fall = -1.2, a = 0.9}, backs = []},
	{id = "brood", tones = ["3a58d8", "ecffdc"], name = "BROOD FORGE", kind = "stack", plan = "brood", style = "alien", note = "Where the other side grows its own. Quality control has teeth.", grav = 21.0, seed = 97, sun_az = 212.0, lava = 1.45, burn = 14.0,
		soil = [4, 4, 4], ground = ["808080", "808080", "808080"], vein = "7dff62", build = ["57466f", "251d33", "8dff7a"], third = "b9a684", face = 25, flush = 0.0, grown = 1.0, soot_b = 0.10, wet_b = 0.45, dirt = "2a2236", path_col = "8a80a0",
		barren = true, finish = "hive", themes = {"hive": {finish = "hive"}},
		magma = {crust = "35204a", deep = "12c22a", hot = "a8f25a", gain = 0.9, under = "3cf04a", flow = "4cff5a", smoke = "4a3a5c", air = "3e2656", pour = "d2ff86", light = "7dff62"},
		sky = ["140c28", "7a3a9a", "46246a", "22143c"], rise = 0.4, stars = 0.35, clouds = 0.6, cloud_col = "6a3a8a", air = 0.7, bounce = "2f8a42", hud = "tech", moon = [318.0, 34.0, 0.15, "a8f0a0", "THE CLUTCH"], body = 0.5, veil_amt = 0.35, fog = 0.0030, fog_col = "4c2c6a", aerial = 0.3, scatter_sun = 0.1,
		sun = "f0dcff", sun_e = 3.0, sun_up = 42.0, shade = 90.0, amb = "9a90b4", amb_e = 1.0, amb_sky = 0.2, agx = 1.4, ssao = false, grade = [1.0, 1.12, 1.08], scatter = "rock", pad = "hazard", pad_col = "c07aff",
		motes = {col = "8dff7a", glow = 2.2, size = 0.035, n = 110, drift = 1.2, fall = -0.9, a = 0.9}, backs = []},
	{id = "cloudbreak", flare = 0.55, rays = 0.22, tones = ["4a78c8", "ffe6d8"], bank = 0.16, name = "CLOUDBREAK", kind = "isles", plan = "cloudbreak", style = "stone", note = "A garden that came apart and never came down. Mind the edge.", vista = {roots = ["shard_a", "shard_b", "shard_c"], shade = 1500.0, air = {thick = 0.00095, h = 420.0, y = -260.0, col = "d4d2e6", glow = 0.46},
			tones = {stone = "b8b0aa", inner = "948c88", raw = "a4907f", steel = "5c3c30", cap = "6c8044", cap_on = 1.0, hang = "56682e", hang_on = 0.7},
			ring = [["shard_a", 20.0, 330.0, -18.0, 0.85, 14.0, 0.0, 0.0], ["shard_b", 62.0, 250.0, -6.0, 0.75, 40.0, 0.0, 0.0], ["shard_c", 96.0, 380.0, -12.0, 1.0, -12.0, 0.0, 0.0], ["shard_b", 138.0, 300.0, -10.0, 1.1, 120.0, 0.0, 0.0], ["shard_a", 176.0, 460.0, -24.0, 1.3, 190.0, 0.0, 0.0], ["shard_c", 222.0, 290.0, -4.0, 0.8, 22.0, 0.0, 0.0], ["shard_b", 262.0, 420.0, -14.0, 1.5, 70.0, 0.0, 0.0], ["shard_a", 306.0, 620.0, -30.0, 1.9, 40.0, 0.0, 0.0], ["shard_c", 340.0, 560.0, -20.0, 1.6, -30.0, 0.0, 0.0], ["shard_b", 40.0, 900.0, -30.0, 2.6, 200.0, 0.0, 0.0], ["shard_a", 120.0, 1100.0, -40.0, 3.0, 20.0, 0.0, 0.0], ["shard_c", 246.0, 1000.0, -30.0, 2.8, 10.0, 0.0, 0.0]]},
		grav = 16.0, seed = 23, size = 190.0, coyote = 0.26, sun_az = -58.0,
		hue = 0.9, soil = [5, 17, 4, 10], strata = 0.4, ledge = 0.35, vivid = 0.80, ledge_col = "5c7048", ground = ["93a884", "a09a80", "d6cfc8"], patchy = 0.36, sere = 0.2, calm = 0.4, path_col = "cbb8a4", dirt = "6a5844", water_col = ["a8e0dc", "2f7a86"], pad = "octa", pad_col = "ffb0e0", ssao = false, air = 0.8, amb_sky = 0.6, bounce = "a8b0c4", vein = "ff9fe0", build = ["e8e2da", "a8a4ac", "ffb8e6"], third = "b48a94", sun = "ffe8d4", sun_e = 2.8, sun_up = 32.0, amb = "b4bcd4", amb_e = 1.45, agx = 1.12, shade = 100.0,
		sky = ["3a70bc", "dcc6d0", "5a6ab8", "a890c8"], stars = 0.0, photo = ["warm", 0.6001, 0.74, "eceaff"], paint = 1.0, rise = 0.42, hud = "sun", arc = [160.0, 48.0, 0.0, 0.05, "ffe8f0"], moon = [28.0, 18.0, 0.21, "f6f0f4", "VESTIGE"], giant = [-24.0, 27.0, 0.06, "f0d8e4", "ROSE"], moonlet = [52.0, 36.0, 0.022, "f4f0f4", "CRUMB"], body = 1.0, veil_amt = 0.2, tilt = 0.4, clouds = 0.4, cloud_col = "fff2ee", fog = 0.0022, fog_col = "d8d8ec", aerial = 0.4, scatter_sun = 0.14, mist = [-13.0, 0.035],
		scatter = "rock", moss_b = 0.5, leafy = 0.9, ivy = "b0c090", cast = "b4aca0", growth = "7e9450", grade = [1.0, 1.12, 1.14],
		plants = [["fern", 260, 0.7, 1.4, "1d3018", "d4e2c4"], ["shrub", 230, 0.6, 1.5, "1d3018", "dce8c8"], ["thorn", 60, 0.6, 1.0, "5a4038", "e8c8c4"], ["flower", 520, 0.8, 1.5, "b04a80", "ffffff"], ["broad", 90, 0.5, 1.0, "2a1028", "a85a88"]],
		meadow = {high = "9cb488", straw = "e4c8b4", tall = 0.22, dry = 0.08, bloom = 0.55}, grass = {n = 3200, low = "22361a", high = "c4d4ac", dry = 0.10}, trees = {n = 30, low = "8a3c64", high = "ffe0ee", bark = "c8b8b0", vines = 0.0, big = 1.25, dye = 1.0}, motes = {col = "ffd8ec", size = 0.045, n = 130, drift = 1.1, fall = 0.35},
		backs = [["islet", 0.6, 150.0, 26.0, 2.6, 0.08, 0.05], ["islet", 1.9, 190.0, -24.0, 3.6, -0.06, 0.0], ["islet", 3.0, 175.0, 44.0, 2.4, 0.0, 0.08], ["islet", 4.4, 210.0, 6.0, 4.4, 0.05, -0.05], ["islet", 5.4, 260.0, 60.0, 5.0, 0.05, 0.1], ["islet", 2.5, 340.0, -70.0, 8.0, -0.1, 0.05]]},
	{id = "meridian", tones = ["2a6ac0", "ffe2b4"], flare = 0.6, name = "MERIDIAN", kind = "stack", plan = "meridian", mirror = true, style = "human", note = "Two keeps, one middle, and a very long way down.", vista = {shade = 2200.0, air = {thick = 0.00042, h = 620.0, y = -420.0, col = "b8c6da", glow = 0.36},
			tones = {stone = "9c9a98", inner = "7a7876", raw = "8c8278", steel = "4e382e", cap = "e2e8f0", cap_on = 0.8, hang = "4a5438", hang_on = 0.2},
			ring = [["sill", 12.0, 1150.0, -560.0, 2.0, 18.0, 0.0, 12.0], ["sill", 58.0, 1500.0, -620.0, 2.4, -24.0, 0.0, -17.0], ["yoke", 104.0, 1000.0, -420.0, 1.5, 8.0, 0.0, 0.0], ["sill", 150.0, 1300.0, -560.0, 2.1, 34.0, 0.0, 21.0], ["bore", 200.0, 1250.0, -430.0, 1.9, -12.0, 0.0, 3.0], ["sill", 246.0, 1200.0, -600.0, 2.2, -14.0, 0.0, -12.0], ["comb", 292.0, 1100.0, -420.0, 1.8, 20.0, 0.0, 0.0], ["sill", 330.0, 1700.0, -640.0, 2.6, 30.0, 0.0, 15.0]]},
		grav = 18.0, seed = 113, coyote = 0.24, sun_az = 62.0,
		soil = [7, 7, 4], ground = ["808080", "808080", "808080"], vein = "7fdcff", build = ["97a2b0", "3a4048", "8fe4ff"], third = "8a7a5a", face = 12, flush = 1.0, dirt = "6a6e74", path_col = "a4a8ac", barren = true, finish = "alloy",
		themes = {"alloy": {finish = "alloy"}, "azure": {finish = "alloy", build = ["8898ae", "384250", "26b8ff"]}, "amber": {finish = "alloy", build = ["aaa29a", "463e36", "ff9a24"]}},
		far = {under = "20303c", air = "a9bcd4", thick = 0.00062, snow = 330.0, shade = "7488a8"},
		sky = ["2f62a8", "d8dce0", "3a6a98", "8aa4c0"], rise = 0.46, stars = 0.15, clouds = 0.34, cloud_col = "fff4e6", air = 0.9, bounce = "8c9098", hud = "tech", moon = [38.0, 24.0, 0.16, "f0ece6", "ANTIPODE"], moonlet = [70.0, 40.0, 0.022, "e8eef4", "SECOND HAND"], body = 1.0, veil_amt = 0.2, tilt = 0.45, fog = 0.0008, fog_col = "b4c4d8", aerial = 0.2, scatter_sun = 0.12, mist = [-60.0, 0.008],
		sun = "ffe2bc", sun_e = 3.0, sun_up = 26.0, shade = 120.0, amb = "bcc4d0", amb_e = 1.45, amb_sky = 0.18, agx = 1.24, ssao = false, grade = [1.0, 1.20, 1.08], scatter = "rock", pad = "octa", pad_col = "7fdcff",
		motes = {col = "f4f0e4", size = 0.028, n = 70, drift = 1.6, fall = 0.05}, backs = []},
]

const BOT_NAMES := ["Null_Pointer", "Dial_Tone", "MrToaster", "Kernel Panic", "Lag Wizard", "GrandmaBot", "404_Aim", "Sudo", "Overfit", "Buttons", "Capslock", "Ping 900", "Firmware", "Rustbucket", "Segfault", "Beep Beep", "Hex", "Tin Opener"]
const MODES := ["Red v Blue", "Free For All", "Rocket Bonk"]
const DIFFS := ["Rookie", "Standard", "Veteran", "Hardened", "Ace"]
## How the pilots behind the bots play. Nobody hits harder or takes more: they only see, think and aim differently.
## Pairs are ranges, picked anew each time. Times in seconds, angles in degrees.
## see: how far, and how wide a view (cosine). notice: from an enemy coming into view to acting on it. again: the same for one
## that had just slipped out of sight. tell: stands and aims, eyes lit, before the first shot. cone: how far the aim wanders
## once settled. first: how much worse it starts. settle: how long that takes. track: how much moving targets throw it off.
## lead: how well it aims ahead. turn: fastest turn, in radians a second. slack: shoots when the aim is this near (degrees).
## burst, rest: shooting and pausing. dodge: how much it moves in a fight. hop: jumps while at it. grit: keeps its distance to
## suit the weapon, and backs off when the shield is down. flank: comes from another side than its mates. nade: throws when it
## could. push: follows a mate's grenade in. tricks: uses tactics when it could. reload: tops up in a lull. fist: how near it
## starts punching. crowd: how many may gang up on one enemy. points: trait points it has saved up.
## spar, hand to hand: wits: seconds before it reacts to a blow it sees coming. parry, guard, dodge: how often it answers with which. nerve: how
## long its strings of blows are. wait: seconds between them. punish: how often it goes for somebody who left themselves open.
## draw: how often it says where its blow is to come from, read: how often it holds its guard exactly where one is coming from, prod: how often it thrusts.
const TIERS := [
	{see = [55.0, 0.60], notice = [0.70, 1.30], again = [0.85, 1.60], tell = [0.45, 0.80], cone = 5.0, first = 2.6, settle = 1.8, track = 1.7, lead = 0.0, turn = 2.7, slack = 7.0, burst = [0.22, 0.60], rest = [0.75, 1.60], dodge = 0.35, hop = 0.05, grit = 0.0, flank = 0.0, nade = 0.10, push = 0.0, tricks = 0.15, reload = 0.35, fist = 1.7, crowd = 1, points = 0,
		spar = {wits = 0.40, parry = 0.05, guard = 0.25, dodge = 0.08, nerve = 0.35, wait = [1.3, 2.6], punish = 0.25, draw = 0.15, read = 0.10, prod = 0.05}},
	{see = [85.0, 0.50], notice = [0.42, 0.75], again = [0.45, 0.85], tell = [0.20, 0.40], cone = 2.0, first = 2.1, settle = 1.0, track = 0.95, lead = 0.45, turn = 4.6, slack = 4.0, burst = [0.45, 1.10], rest = [0.35, 0.75], dodge = 0.65, hop = 0.14, grit = 0.35, flank = 0.15, nade = 0.30, push = 0.1, tricks = 0.45, reload = 0.65, fist = 2.4, crowd = 2, points = 3,
		spar = {wits = 0.27, parry = 0.14, guard = 0.42, dodge = 0.14, nerve = 0.55, wait = [0.8, 1.8], punish = 0.50, draw = 0.35, read = 0.30, prod = 0.10}},
	{see = [120.0, 0.42], notice = [0.28, 0.50], again = [0.26, 0.48], tell = [0.08, 0.20], cone = 1.35, first = 1.9, settle = 0.72, track = 0.7, lead = 0.65, turn = 6.6, slack = 3.2, burst = [0.55, 1.30], rest = [0.25, 0.55], dodge = 0.85, hop = 0.22, grit = 0.60, flank = 0.35, nade = 0.45, push = 0.35, tricks = 0.75, reload = 0.85, fist = 3.4, crowd = 3, points = 5,
		spar = {wits = 0.20, parry = 0.28, guard = 0.44, dodge = 0.18, nerve = 0.65, wait = [0.6, 1.4], punish = 0.75, draw = 0.55, read = 0.50, prod = 0.14}},
	{see = [150.0, 0.35], notice = [0.19, 0.34], again = [0.16, 0.30], tell = [0.0, 0.08], cone = 0.95, first = 1.6, settle = 0.50, track = 0.5, lead = 0.85, turn = 9.0, slack = 2.4, burst = [0.70, 1.70], rest = [0.14, 0.32], dodge = 1.0, hop = 0.30, grit = 0.80, flank = 0.60, nade = 0.60, push = 0.65, tricks = 0.90, reload = 0.95, fist = 4.2, crowd = 12, points = 7,
		spar = {wits = 0.14, parry = 0.45, guard = 0.34, dodge = 0.18, nerve = 0.65, wait = [0.5, 1.2], punish = 0.90, draw = 0.75, read = 0.70, prod = 0.18}},
	{see = [180.0, 0.25], notice = [0.12, 0.22], again = [0.09, 0.18], tell = [0.0, 0.0], cone = 0.55, first = 1.4, settle = 0.32, track = 0.3, lead = 1.0, turn = 12.5, slack = 1.8, burst = [0.90, 2.30], rest = [0.05, 0.18], dodge = 1.0, hop = 0.36, grit = 0.95, flank = 0.80, nade = 0.70, push = 0.85, tricks = 1.0, reload = 1.0, fist = 4.8, crowd = 12, points = 8,
		spar = {wits = 0.10, parry = 0.66, guard = 0.18, dodge = 0.15, nerve = 0.65, wait = [0.4, 1.0], punish = 1.0, draw = 0.90, read = 0.88, prod = 0.22}},
]
const TEAM_COL := [Color("ff4438"), Color("3d8bff")]
const TEAM_PAINT := [Color("8c3a28"), Color("3a5c7c")] # what the machines themselves are sprayed with: red primer and slate blue, not toy colours. Lamps and chips keep the bright ones
const TEAM_NAME := ["RED", "BLUE"]

static func lin(hex: String) -> Color: return Color(hex).srgb_to_linear()
