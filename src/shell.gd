class_name Shell extends Node3D
## Missiles and thrown munitions.

var game: Match
var who: Robot
var kind := "explosive"
var vel := Vector3.ZERO
var life := 2.0
var _trail := 0.0
var ghost := false          # someone else's: flies here, but only their Deck decides where it goes off
var id := 0

func _ready() -> void:
	var make: String = who.build.kind if is_instance_valid(who) else "anthro"; var gren := Models.grenade(make, kind) if kind != "missile" else null
	if gren: # half as big again as in the hand, so that it is seen coming
		var g := MeshInstance3D.new(); g.mesh = gren; g.scale = Vector3.ONE * 1.5; Models.dress(g, Color("4d5638") if make == "anthro" else Color("6d4a86"), Color("2b2e2c") if make == "anthro" else Color("d8ccb2"), Color("ff7a1a") if kind == "explosive" else Color("6fe0ff")); add_child(g); return
	var b := Parts.Builder.new()
	if kind == "missile":
		life = 7.0
		b.tube(Vector3.ZERO, 0.08, 0.5, Parts.solid("d8dee6")); b.tube(Vector3(0, 0, -0.3), 0.02, 0.14, Parts.solid("e2382c"), Parts.METAL, 0.08); b.tube(Vector3(0, 0, 0.28), 0.07, 0.06, Parts.glow("ff7a1a"), Parts.GLOW)
	else:
		var c := "ff7a1a" if kind == "explosive" else "b46bff"
		b.loft([[-0.11, 0.05, 0.05], [-0.05, 0.1, 0.1], [0.05, 0.1, 0.1], [0.11, 0.05, 0.05]], Parts.solid("2a2f36"), Parts.METAL); b.loft([[-0.025, 0.105, 0.105], [0.025, 0.105, 0.105]], Parts.glow(c), Parts.GLOW)
	var m := MeshInstance3D.new(); m.mesh = b.done(); m.material_override = Parts.material("body"); add_child(m)

func _physics_process(dt: float) -> void:
	life -= dt; _trail -= dt
	if ghost and life < -2.0: queue_free(); return
	if ghost and _done: return
	if not global_position.is_finite() or not vel.is_finite() or game.arena.outside(global_position, 60.0): life = -9.0; queue_free(); return
	if kind != "missile": vel += game.arena.gravity_at(global_position) * dt
	else:
		if _trail <= 0.0: _trail = 0.03; game.fx.cloud.puff(global_position, vel * -0.04, 0.16, randf_range(0.7, 1.2), randf_range(0.9, 1.6), Color(0.62, 0.60, 0.58, 0.5), Cloud.EMBER, Vector3.ZERO, 2.0)
		var best: Robot = null; var ba := 0.32 # gentle homing
		for r: Robot in game.robots:
			if r.alive and is_instance_valid(who) and who.enemy_of(r):
				var a := vel.angle_to(r.chest() - global_position)
				if a < ba: ba = a; best = r
		if best: vel = vel.slerp((best.chest() - global_position).normalized() * vel.length(), minf(1.0, dt * 1.6))
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + vel * dt, 7)
	if is_instance_valid(who): q.exclude = [who.get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q); if game.arena.dolls: h = game.arena.dolls.ray(q.from, q.to, h)
	if h:
		if ghost and (kind == "missile" or h.collider is Robot): _done = true; visible = false; return
		if kind == "missile" or h.collider is Robot: global_position = h.position; burst(); return
		vel = vel.bounce(h.normal) * 0.48; global_position = h.position + h.normal * 0.06
		if vel.length() > 2.0: Sfx.play("bounce", global_position, -8.0)
	else: global_position += vel * dt
	if kind == "missile": Sfx.hum(5000 + get_instance_id() % 1000, "thermal", global_position, -5.0, 1.35)
	if vel.length() > 0.5: look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT)
	if life <= 0.0 and not ghost: burst()
var _done := false

## Flash and bang only.
static func show_burst(g: Match, kind_: String, p: Vector3) -> void:
	if kind_ == "stun": g.fx.blast(p, 9.0, Color("b46bff")); Sfx.play("stun", p, 4.0)
	else: g.fx.blast(p, 8.0 if kind_ == "missile" else 7.0, Color("ff7a1a")); Sfx.bang("boom", p, 4.0)

func burst() -> void:
	var p := global_position; show_burst(game, kind, p); if is_instance_valid(who): game.tell("burst", [who.idx, kind, p, id])
	if kind == "stun":
		for r: Robot in game.robots:
			if r.alive and (who == r or who.enemy_of(r)) and r.chest().distance_to(p) < 9.0 and not r._ray(r.chest(), p + (r.chest() - p) * 0.1, 1):
				r.stun(2.4 if r != who else 1.2); if r != who: r.hurt(12.0, who, "stun", "limb", (r.chest() - p).normalized())
	else:
		var big := kind == "missile"
		game.explode(p, 8.0 if big else 7.0, 190.0 if big else 150.0, who, "missile" if big else "explosive", 0.45)
	queue_free()
