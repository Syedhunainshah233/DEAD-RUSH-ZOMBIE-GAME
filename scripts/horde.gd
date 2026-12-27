class_name Horde
extends Node2D
## ZOMBIES: 69 kirdar: 39 sirf Level 1 mein (Zeds), 30 Level 2 se 5 mein mile jule (Zeds2). Har ek 10 hisson ka: chalta hai, pakarta hai, takkar par
## ragdoll ban jata hai aur haath, taang, sar alag ho sakte hain. Sab ek hi node mein draw hote hain (phone par halka).

signal killed(z: Z, pos: Vector2, by: String)
signal boom(pos: Vector2, size: float)
signal boss_seen(z: Z)
signal boss_down(z: Z)
signal sound(what: String, z: Z)

# ragdoll ke nuqte
enum {HEAD, NECK, PEL, EL, HL, ER, HR, KL, AL, KR, AR}
const JOINT := ["top", "neck", "pel", "EL", "HL", "ER", "HR", "KL", "AL", "KR", "AR"]
const BONES := [[HEAD, NECK], [NECK, PEL], [NECK, EL], [EL, HL], [NECK, ER], [ER, HR], [PEL, KL], [KL, AL], [PEL, KR], [KR, AR], [HEAD, PEL]]
# tasveer ke hisse (Zeds.PARTS ki tarteeb)
enum {UAL, FAL, THR, SHR, THL, SHL, TORSO, SKULL, UAR, FAR}
const CUTS := [[UAL, FAL], [FAL], [UAR, FAR], [FAR], [THL, SHL], [SHL], [THR, SHR], [SHR], [SKULL]]

# kaun sa zombie kahan: areas.gd (cast, fat). Taqat 4 hisson mein barhti hai: shuru, checkpoint 1, 2, 3
const HP := {"n": [2.0, 4.0, 7.0, 11.0], "m": [2.0, 4.5, 8.0, 12.0], "f": [9.0, 17.0, 28.0, 42.0]}
const HARM := {"n": [0.7, 1.1, 1.5, 1.9], "m": [0.7, 1.2, 1.7, 2.2], "f": [3.5, 5.5, 7.5, 10.0]}
const MASS := {"n": [0.042, 0.052, 0.062, 0.072], "m": [0.042, 0.054, 0.065, 0.076], "f": [0.15, 0.18, 0.21, 0.24]}
const GRAB := [2.4, 3.8, 5.6, 7.8]       # pakar kar har second nuqsaan
const PACE := [[24.0, 50.0], [28.0, 62.0], [36.0, 82.0], [48.0, 110.0]]
const KILL_SPEED := [165.0, 185.0, 205.0, 225.0]
const TOXIC := ["biohazard", "hazmat", "venom", "reactor"]
const BURNING := ["burned", "fireman"]
const HEAVY := ["moss", "venom", "builder", "viking", "diver", "lineman"]      # Level 2 se 5: motay aur taqatwar
const DASH := {"football": 3.0, "lineman": 2.6, "runner": 2.4, "boxer": 1.8}   # qareeb aa kar daurne wale
const ACTIVE := 1700.0
# boss: [meter, naam, nishaan, hp, waar, raftaar]
static var BOSSES: Array = []       # [meter, naam, nishaan, hp, waar, raftaar, qad, chaal]
static var stage := 0


class Z:
	var name := ""
	var kind := "n"                  # taqat: n aam, m side wala, f mota, b boss
	var walk := "n"                  # chaal: n saamne se bani tasveer, m side se
	var move := ""                   # boss ki khaas chaal: spit, rush, both
	var data := {}
	var zone := 0
	var x := 0.0
	var y := 0.0
	var deck: Terrain.Deck
	var size := 1.0
	var pace := 40.0
	var phase := 0.0
	var hp := 2.0
	var hp_max := 2.0
	var dead := false
	var age := 0.0                   # marne ke baad ka waqt
	var hit := 0.0                   # goli lagne ki chamak
	var grab := false
	var near := 0.0                  # gaari qareeb: haath uth jate hain
	var flip := false
	var pts := PackedVector2Array()
	var old := PackedVector2Array()
	var gone := 0                    # jo hisse alag ho gaye (bit)
	var fire := false
	# boss
	var boss := -1
	var title := ""
	var harm := 0.0
	var stun := 0.0
	var wind := 0.0                  # waar ki tayyari
	var cool := 1.5
	var rush := 0.0
	var seen := false


var terrain: Terrain
var fx: Fx
var car: Car
var boss: Z                          # jo abhi saamne hai
var gate := INF                      # fuel station ka gate: zombies is se aage nahi aate
var globs: Array = []                # zehreele gole: [jagah, raftaar, umar]
var _list: Array[Z] = []
var _next := 0
var _live: Array[Z] = []
var _groan := 2.0
var _add: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_add = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = m
	_add.draw.connect(_draw_add)
	add_child(_add)


# ------------------------------------------------------------- PAIDA KARNA
func setup(s: int, from: float) -> void:
	gate = INF
	_list.clear()
	_live.clear()
	globs.clear()
	boss = null
	_next = 0
	var r := RandomNumberGenerator.new()
	r.seed = s
	var bags := {}                       # thaili se nikalo: har kirdar zaroor aaye
	var m := 30.0
	while m < Game.ROUTE - 70.0:
		var zone := Game.zone_at(m)
		var at := Areas.at(m)
		var k := m / Game.ROUTE
		var n := r.randi_range(2, 4) + int(k * 4.4)
		if m >= from + 26.0 and not _boss_spot(m) and not _gate_spot(m):
			var d := terrain.deck_near(m * Game.M)
			for i in n:
				var z := Z.new()
				var fat := r.randf() < 0.05 + k * 0.20 and m > 90.0
				if fat:
					var f: Array = Areas.LIST[at].fat
					z.name = f[r.randi() % f.size()]
				else:
					if not bags.has(at) or bags[at].is_empty():
						var bag: Array = Areas.LIST[at].cast.duplicate()
						for q in range(bag.size() - 1, 0, -1):
							var w := r.randi_range(0, q)
							var t: String = bag[q]
							bag[q] = bag[w]
							bag[w] = t
						bags[at] = bag
					z.name = bags[at].pop_back()
				_fill(z, zone, r)
				z.fire = z.fire or r.randf() < float(Areas.LIST[at].get("fire", 0.0))      # aag wale ilaqe: kuch zombies jalte hue
				z.x = (m + r.randf_range(0, 4.0 + n * 0.5)) * Game.M
				if d and r.randf() < 0.45 and z.x > d.x0 + 60.0 and z.x < d.x1 - 60.0:
					z.deck = d
				_list.append(z)
		m += r.randf_range(14.0, 23.0) - k * 5.0
	for i in BOSSES.size():
		var b: Array = BOSSES[i]
		if b[0] < from:
			continue
		var z := Z.new()
		z.name = b[1]
		_fill(z, Game.zone_at(b[0]), r)
		z.boss = i
		z.kind = "b"
		z.walk = "b"
		z.fire = false
		z.title = b[2]
		z.hp = b[3]
		z.hp_max = b[3]
		z.harm = b[4]
		z.pace = b[5]
		z.size = b[6]
		z.move = b[7]
		z.x = float(b[0]) * Game.M
		_list.append(z)
	_list.sort_custom(func(a: Z, b: Z) -> bool: return a.x < b.x)


func _fill(z: Z, zone: int, r: RandomNumberGenerator) -> void:
	z.data = Zeds.DATA[z.name] if stage == 0 else Zeds2.DATA[z.name]
	z.kind = z.data.kind
	z.walk = z.kind
	if stage > 0:
		z.walk = "m" if z.kind == "m" else "n"
		z.kind = "f" if z.name in HEAVY else "n"
	z.zone = zone
	z.size = r.randf_range(0.95, 1.10)
	if z.kind != "b":
		z.hp = HP[z.kind][zone] * float(Game.now.tough)
		z.hp_max = z.hp
		z.pace = r.randf_range(PACE[zone][0], PACE[zone][1]) * (0.62 if z.kind == "f" else 1.0)
	z.phase = r.randf() * TAU
	z.fire = z.name in BURNING
	z.pts.resize(11)


func _boss_spot(m: float) -> bool:
	for b: Array in BOSSES:
		if absf(m - b[0]) < 22.0:
			return true
	return false


func _gate_spot(m: float) -> bool:
	for c: float in Game.CHECKPOINTS:
		if m > c - 20.0 and m < c + 42.0:
			return true
	return false


# ------------------------------------------------------------- HAR FRAME
## Gaari station pahunch gayi: gate band. Jo gaari se chipke hain woh gir jate hain
func shut(x: float) -> void:
	gate = x
	boss = null
	globs.clear()
	for z in _live:
		if not z.dead and z.boss < 0 and z.x > x - 60.0:
			kill(z, Vector2(-420.0, -300.0), "car")


func step(delta: float) -> void:
	while _next < _list.size() and _list[_next].x < car.pos.x + ACTIVE:
		_live.append(_list[_next])
		_next += 1
	var inv := Transform2D(car.ang, car.pos).affine_inverse()
	var sp := car.vel.length()
	var ragdolls := 0
	for i in range(_live.size() - 1, -1, -1):
		var z := _live[i]
		if z.x < car.pos.x - 1300.0 and z.boss < 0:
			_live.remove_at(i)
			continue
		z.hit = maxf(z.hit - delta * 6.0, 0.0)
		if z.dead:
			z.age += delta
			ragdolls += 1
			if z.gone < 1023 and z.age < 3.4 and ragdolls < 16:
				_ragdoll(z, delta)
			continue
		z.flip = car.pos.x > z.x
		z.near = move_toward(z.near, 1.0 if absf(z.x - car.pos.x) < 420.0 else 0.0, delta * 2.2)
		if z.boss >= 0:
			_boss(z, inv, sp, delta)
		else:
			_walk(z, delta)
			_touch(z, inv, sp, delta)
		if z.x > gate and z.x < gate + 900.0:
			z.x = gate
	_globs(delta)
	_groan -= delta
	if _groan <= 0.0:
		_groan = randf_range(0.9, 2.6)
		var near: Array[Z] = []
		for z in _live:
			if not z.dead and absf(z.x - car.pos.x) < 800.0:
				near.append(z)
		if not near.is_empty():
			sound.emit("groan", near.pick_random())
	queue_redraw()
	_add.queue_redraw()


func _floor(z: Z) -> float:
	if z.deck:
		if z.x > z.deck.x0 and z.x < z.deck.x1:
			return z.deck.y(z.x)
		z.deck = null
	return terrain.height_at(z.x)


func _walk(z: Z, delta: float) -> void:
	var dir := signf(car.pos.x - z.x)
	var go := z.pace
	if DASH.has(z.name) and absf(car.pos.x - z.x) < 620.0:         # daur kar takrata hai
		go *= float(DASH[z.name])
	if terrain.water_at(z.x) < _floor(z) - 30.0:
		go *= 0.6
	if not z.grab:
		z.x += dir * go * delta
		if z.deck:
			z.x = clampf(z.x, z.deck.x0 + 24.0, z.deck.x1 - 24.0)
	z.phase += delta * (2.2 + go * 0.085 + (4.0 if z.grab else 0.0)) / z.size
	z.y = _floor(z)


func _touch(z: Z, inv: Transform2D, sp: float, delta: float) -> void:
	z.grab = false
	var body := car.box
	if absf(z.x - car.pos.x) > body.end.x + 88.0 or absf(z.y - car.pos.y) > 240.0:
		return
	var tall: float = -z.data.j.top.y * z.size
	var inside := false
	var local := Vector2.ZERO
	for u: float in [0.05, 0.42, 0.75, 0.98]:
		local = inv * Vector2(z.x, z.y - tall * u)
		if local.x > body.position.x and local.x < body.end.x + (10.0 if z.kind == "f" else 0.0) and local.y > body.position.y and local.y < body.end.y:
			inside = true
			break
	if not inside:
		return
	var plow := Game.plow()
	var need: float = KILL_SPEED[z.zone] * (1.5 if z.kind == "f" else 1.0) * (1.0 - plow * 0.35)
	if sp > need or car.boosting:
		car.bump(float(MASS[z.kind][z.zone]) * (1.0 - plow))
		car.hurt(float(HARM[z.kind][z.zone]) * (1.0 - plow), "ram")
		car.stain()
		if z.kind == "f":
			car.stain()
		kill(z, car.vel * randf_range(0.7, 1.05) + Vector2(randf_range(0, 130), -randf_range(130, 400) - sp * 0.13), "car")
		return
	# dheemi gaari: zombie pakar leta hai
	z.grab = true
	if local.x > 0.0:
		var edge := car.pos.x + body.end.x * cos(car.ang)
		z.x = maxf(z.x, minf(edge, z.x + 260.0 * delta))
		if car.vel.x > 0.0:
			car.vel.x -= car.vel.x * minf((0.85 if z.kind != "f" else 2.2) * (1.0 - plow * 0.7) * delta, 0.5)
	car.hurt(float(GRAB[z.zone]) * (2.2 if z.kind == "f" else 1.0) * delta * (1.0 - plow * 0.5), "grab")
	if randf() < delta * 1.6:
		sound.emit("attack", z)
		fx.spark(car.pos + Vector2(local.x * 0.9, randf_range(-20, 0)).rotated(car.ang), Vector2.ZERO, 3)


# ------------------------------------------------------------- BOSS
func _boss(z: Z, inv: Transform2D, sp: float, delta: float) -> void:
	var gap := z.x - car.pos.x
	if not z.seen:
		z.y = terrain.height_at(z.x)
		z.phase += delta * 1.5
		if absf(gap) < 1050.0 and car.alive:
			z.seen = true
			boss = z
			boss_seen.emit(z)
		return
	z.stun = maxf(z.stun - delta, 0.0)
	z.cool -= delta
	var tall: float = -z.data.j.top.y * z.size
	var plow := Game.plow()
	if z.stun <= 0.0:
		if z.wind > 0.0:                                # haath uthaya, ab maarega
			z.wind -= delta
			if z.wind <= 0.0:
				z.cool = randf_range(1.3, 2.1)
				if absf(gap) < car.box.end.x + 93.0 and absf(z.y - car.pos.y) < 220.0:
					car.hurt(z.harm * (1.0 - plow * 0.5), "boss")
					car.push(car.pos + Vector2(signf(gap) * 60.0, -10.0), Vector2(-signf(gap) * 260.0, -150.0))
					fx.spark(car.pos + Vector2(signf(gap) * 90.0, -10.0), Vector2(0, -200), 16)
					sound.emit("bosshit", z)
				else:
					fx.dust(Vector2(z.x - signf(gap) * 70.0, z.y - 8.0), Vector2(0, -60), 40.0, 0.5)
					sound.emit("slam", z)
		elif absf(gap) < car.box.end.x + 78.0 and z.cool <= 0.0:
			z.wind = 0.42
			sound.emit("attack", z)
		elif z.move in ["spit", "both"]:               # door se zehar phenkta hai
			if z.cool <= 0.0 and absf(gap) > 260.0 and absf(gap) < 760.0:
				z.cool = 2.0
				var t := 0.95
				var aim := car.pos + car.vel * t * 0.55 - Vector2(z.x, z.y - tall * 0.8)
				globs.append([Vector2(z.x - signf(gap) * 30.0, z.y - tall * 0.8), Vector2(aim.x / t, aim.y / t - 0.5 * 900.0 * t), 3.0])
				sound.emit("spit", z)
		elif z.move in ["rush", "both"] and z.rush <= 0.0 and z.cool <= 0.0 and absf(gap) < 620.0:
			z.rush = 0.9                                  # seedha hamla
			z.cool = 3.0
			sound.emit("roar", z)
		z.rush = maxf(z.rush - delta, 0.0)
		if absf(gap) > car.box.end.x + 18.0 and z.wind <= 0.0:
			var go := z.pace * (4.2 if z.rush > 0.0 else 1.0)
			z.x -= signf(gap) * go * delta
			z.phase += delta * (1.6 + go * 0.045)
	z.y = terrain.height_at(z.x)
	if car.pos.x > z.x + 420.0:                          # gaari nikal gayi: peecha karta hai magar rokta nahi
		if boss == z:
			boss = null
	elif boss == null and absf(gap) < 800.0:
		boss = z
	if absf(gap) > car.box.end.x + 118.0 or absf(z.y - car.pos.y) > 260.0:
		return
	var inside := false
	for u: float in [0.06, 0.3, 0.55, 0.8]:
		var l := inv * Vector2(z.x, z.y - tall * u)
		if car.box.grow_individual(16.0, 4.0, 18.0, 4.0).has_point(l):
			inside = true
			break
	if not inside:
		return
	var toward := car.vel.x * signf(gap)
	if toward > 110.0:                                   # takkar: boss ko chot, gaari ruk kar peeche
		var d := toward * 0.036 * (1.0 + plow * 1.2) * (1.5 if car.boosting else 1.0)
		car.hurt(toward * 0.010 * (1.0 - plow * 0.6), "boss")
		var push := clampf(toward * 0.30, 60.0, 300.0)
		z.x += signf(gap) * push * 0.35
		z.stun = 0.75
		z.wind = 0.0
		z.rush = 0.0
		if z.hp - d > 0.0:
			car.vel.x = -signf(gap) * toward * 0.34
			car.set_spin(car.vel.x)
			car.omega += signf(gap) * 0.5
		else:
			car.vel.x *= 0.72
		sound.emit("ram", z)
		_wound(z, d, "car")
	else:
		z.x += signf(gap) * 120.0 * delta if car.gas > 0.0 else 0.0
		if car.vel.x * signf(gap) > 0.0:
			car.vel.x *= 1.0 - minf(2.4 * delta, 0.5)


func _wound(z: Z, d: float, by: String) -> void:
	z.hp -= d
	z.hit = 1.0
	fx.blood(Vector2(z.x, z.y + z.data.j.neck.y * z.size * 0.8), Vector2(signf(z.x - car.pos.x) * 180.0, 0), 10 if by == "car" else 3)
	if z.hp <= 0.0:
		kill(z, Vector2(signf(z.x - car.pos.x) * 380.0, -340.0), by)


func _globs(delta: float) -> void:
	for i in range(globs.size() - 1, -1, -1):
		var g: Array = globs[i]
		g[1].y += 900.0 * delta
		g[0] += g[1] * delta
		g[2] -= delta
		var hit: bool = g[0].distance_to(car.pos) < car.box.size.x * 0.39
		if hit:
			car.hurt(9.0 * (1.0 - Game.plow() * 0.5), "toxic")
		if hit or g[0].y > terrain.floor_at(g[0]) or g[2] <= 0.0:
			fx.blood(g[0], Vector2(0, -120), 12, Color("4f8f1c"))
			fx.smoke(g[0], Vector2(0, -30), 26.0, 0.3, 0.3, 1.2)
			sound.emit("splat", null)
			globs.remove_at(i)


# ------------------------------------------------------------- MARNA
func shoot(z: Z, damage: float, at: Vector2) -> void:
	if z.boss >= 0:
		_wound(z, damage, "gun")
		return
	z.hp -= damage
	z.hit = 1.0
	fx.blood(at, Vector2(170, -20), 4)
	if z.hp <= 0.0:
		kill(z, Vector2(randf_range(120, 260), -randf_range(80, 230)), "gun")
	elif z.kind != "f":
		z.x += 5.0


func kill(z: Z, v: Vector2, by: String) -> void:
	if z.dead:
		return
	_pose(z)
	z.dead = true
	for i in 11:
		z.pts[i] = _joint(z, i)
	z.old = z.pts.duplicate()
	var mid := z.pts[PEL]
	var green := z.name in TOXIC or z.name == "toxic"
	var ink := Color("4f8f1c") if green else Color("7c120e")
	killed.emit(z, mid, by)
	if z.boss >= 0:
		if boss == z:
			boss = null
		boss_down.emit(z)
	if z.name in TOXIC:                                  # zehreele zombie phat jate hain
		_burst(z, v)
		boom.emit(mid, 0.55)
		return
	for i in 11:
		var up := clampf((z.y - z.pts[i].y) / (75.0 * z.size), 0.0, 1.2)
		z.old[i] = z.pts[i] - (v * (0.5 + 0.55 * up) + Vector2(randf_range(-90, 90), randf_range(-90, 90))) / 60.0
	var hard := v.length() > 560.0 or by == "boom"       # zor ki takkar: haath, taang ya sar alag
	var n := 0
	for c: Array in CUTS:
		if n < 3 and randf() < (0.17 if hard else (0.06 if by == "gun" else 0.02)) * (0.6 if z.boss >= 0 else 1.0):
			_cut(z, c, v)
			n += 1
	fx.blood(mid - Vector2(0, 18), v * 0.75, 9 if by == "gun" else (26 if z.boss >= 0 else 15), ink)
	if z.fire:
		for i in 3:
			fx.flame(mid + Vector2(randf_range(-20, 20), 0), v * 0.4, randf_range(50, 90), 0.6)


func _cut(z: Z, parts: Array, v: Vector2) -> void:
	for i: int in parts:
		if z.gone & (1 << i):
			continue
		z.gone |= 1 << i
		var e: Array = z.data.p[i]
		var s: float = z.data.scale * z.size
		var o := _joint(z, [EL, HL, KR, AR, KL, AL, PEL, HEAD, ER, HR][i])
		fx.part(Art.zed(stage), e[0], Rect2(-e[1] * s, e[0].size * s), o, v * randf_range(0.5, 1.15) + Vector2(randf_range(-160, 160), randf_range(-330, -60)),
			randf_range(-0.5, 0.5), randf_range(-13, 13), 3.2, z.flip, true)


func _burst(z: Z, v: Vector2) -> void:
	for i in 10:
		_cut(z, [i], v * 0.5 + Vector2(0, -160))
	z.gone = 1023


func blast(at: Vector2, radius: float) -> void:
	for z in _live:
		if z.dead or absf(z.x - at.x) > radius:
			continue
		var c := Vector2(z.x, z.y - 38.0 * z.size)
		if c.distance_to(at) < radius:
			if z.boss >= 0:
				_wound(z, 26.0, "boom")
			else:
				var d := (c + Vector2(0, -14) - at).normalized()
				kill(z, d * 640.0 + Vector2(0, -330), "boom")


## Bandooq ka nishana: aage wala sab se qareeb zombie
func target(from: Vector2, reach: float) -> Z:
	var best: Z = null
	for z in _live:
		if not z.dead and z.x > from.x + 70.0 and z.x < from.x + reach and absf(z.y - from.y) < 330.0 and (best == null or z.x < best.x):
			best = z
	return best


func chest(z: Z) -> Vector2:
	return Vector2(z.x, z.y + (z.data.j.neck.y * 0.82) * z.size)


## Zinda zombie jo is jagah ke paas ho (aag aur test ke liye)
func alive_near(x: float, r: float) -> int:
	var n := 0
	for z in _live:
		if not z.dead and absf(z.x - x) < r:
			n += 1
	return n


# ------------------------------------------------------------- RAGDOLL
func _len(z: Z, a: int, b: int) -> float:
	return (z.data.j[JOINT[a]] - z.data.j[JOINT[b]]).length() * z.size


func _ragdoll(z: Z, delta: float) -> void:
	var dt := minf(delta, 0.033)
	var g := Vector2(0, 1290.0) * dt * dt
	var pad := 5.0 * z.size
	for i in 11:
		var p := z.pts[i]
		var v := (p - z.old[i]) * 0.993
		z.old[i] = p
		p += v + g
		var h := terrain.floor_at(p) - pad
		if p.y > h:
			p.y = h
			z.old[i].x = lerpf(z.old[i].x, p.x, 0.35)
			z.old[i].y = p.y + v.y * 0.22
		z.pts[i] = p
	for it in 3:
		for bone: Array in BONES:
			var a := z.pts[bone[0]]
			var c := z.pts[bone[1]]
			var d := c - a
			var l := maxf(d.length(), 0.01)
			var want := _len(z, bone[0], bone[1])
			if bone[0] == HEAD and bone[1] == PEL and l > want * 0.82:
				continue
			var off := d * ((l - want) / l * 0.5)
			z.pts[bone[0]] = a + off
			z.pts[bone[1]] = c - off


# ------------------------------------------------------------- CHAAL (har hisse ka jorh aur ghumao)
var _jp := PackedVector2Array()      # abhi wale zombie ke 10 jorh (us ki apni jagah se)
var _jr := PackedFloat32Array()


func _pose(z: Z) -> void:
	_jp.resize(10)
	_jr.resize(10)
	var j: Dictionary = z.data.j
	var s := sin(z.phase)
	var c := cos(z.phase)
	var tor := 0.05 * sin(z.phase * 0.5) + (0.10 if z.grab else 0.0)
	var la := 0.0
	var ra := 0.0
	var lk := 0.0
	var rk := 0.0
	if z.walk != "m" and z.walk != "f":                 # saamne se bani tasveer: chhota qadam
		var a := 0.20 if z.walk == "n" else 0.23
		la = s * a
		ra = -s * a
		lk = -maxf(c, 0.0) * 0.34
		rk = -maxf(-c, 0.0) * 0.34
	else:                                                # side se bani: taange aage aur peeche ki asal jagah ke darmiyan
		var al: float = (j.AL - j.PL).angle()
		var ar: float = (j.AR - j.PR).angle()
		var u := 0.5 + 0.56 * s
		la = lerpf(0.0, ar - al, u)
		ra = lerpf(0.0, al - ar, u)
		lk = -maxf(c * signf(ar - al), 0.0) * 0.5
		rk = -maxf(-c * signf(ar - al), 0.0) * 0.5
	var pel: Vector2 = j.pel
	_leg(j.PL, j.KL, la, lk, THL, SHL, pel)
	_leg(j.PR, j.KR, ra, rk, THR, SHR, pel)
	# neeche wala pair zameen par rahe
	var fl: float = (_jp[SHL] + (j.AL - j.KL).rotated(_jr[SHL])).y + (j.TL.y - j.AL.y)
	var fr: float = (_jp[SHR] + (j.AR - j.KR).rotated(_jr[SHR])).y + (j.TR.y - j.AR.y)
	var drop := -maxf(fl, fr)
	for i: int in [THL, SHL, THR, SHR]:
		_jp[i].y += drop
	pel.y += drop
	_jp[TORSO] = pel
	var raise := 0.0
	var flail := 0.0
	if z.boss >= 0:
		raise = 0.16 * sin(z.phase * 0.5) + (1.9 * sin(clampf(z.wind / 0.42, 0.0, 1.0) * PI) if z.wind > 0.0 else 0.0)
		tor += -0.12 * z.stun + (0.16 if z.wind > 0.0 and z.wind < 0.2 else 0.0)
	else:
		raise = z.near * (0.46 if z.walk == "n" else 0.20)
		flail = 0.55 if z.grab else 0.0
	_jr[TORSO] = tor
	var sw := 0.13 + 0.05 * z.near
	_arm(j, pel, tor, j.SL, j.EL, raise + s * sw + flail * sin(z.phase * 2.1), 0.10 + flail * 0.5 * cos(z.phase * 2.3), UAL, FAL)
	_arm(j, pel, tor, j.SR, j.ER, raise - s * sw + flail * sin(z.phase * 2.1 + 1.9), 0.10 + flail * 0.5 * cos(z.phase * 2.3 + 1.2), UAR, FAR)
	_jp[SKULL] = pel + (j.neck - j.pel).rotated(tor)
	_jr[SKULL] = tor * 0.5 + 0.07 * sin(z.phase * 0.7) - 0.18 * z.hit


func _leg(p: Vector2, k: Vector2, a: float, b: float, thigh: int, shin: int, _pel: Vector2) -> void:
	_jp[thigh] = p
	_jr[thigh] = a
	_jp[shin] = p + (k - p).rotated(a)
	_jr[shin] = a + b


func _arm(j: Dictionary, pel: Vector2, tor: float, sh: Vector2, el: Vector2, a: float, b: float, up: int, low: int) -> void:
	_jp[up] = pel + (sh - j.pel).rotated(tor)
	_jr[up] = tor + a
	_jp[low] = _jp[up] + (el - sh).rotated(tor + a)
	_jr[low] = tor + a + b


## Zinda zombie ke nuqte duniya mein (marne ke waqt ragdoll yahan se shuru)
func _joint(z: Z, i: int) -> Vector2:
	if z.dead and not z.old.is_empty():
		return z.pts[i]
	var j: Dictionary = z.data.j
	var p := Vector2.ZERO
	match i:
		HEAD: p = _jp[SKULL] + (j.top - j.neck).rotated(_jr[SKULL])
		NECK: p = _jp[SKULL]
		PEL: p = _jp[TORSO]
		EL: p = _jp[FAL]
		HL: p = _jp[FAL] + (j.HL - j.EL).rotated(_jr[FAL])
		ER: p = _jp[FAR]
		HR: p = _jp[FAR] + (j.HR - j.ER).rotated(_jr[FAR])
		KL: p = _jp[SHL]
		AL: p = _jp[SHL] + (j.AL - j.KL).rotated(_jr[SHL])
		KR: p = _jp[SHR]
		AR: p = _jp[SHR] + (j.AR - j.KR).rotated(_jr[SHR])
	return Vector2(z.x, z.y) + p * z.size * Vector2(-1.0 if z.flip else 1.0, 1.0)


## Ragdoll ke nuqton se har hisse ka jorh aur ghumao
func _pose_dead(z: Z) -> void:
	_jp.resize(10)
	_jr.resize(10)
	var j: Dictionary = z.data.j
	var f := Vector2((-1.0 if z.flip else 1.0) / z.size, 1.0 / z.size)
	var o := Vector2(z.x, z.y)
	var q := PackedVector2Array()
	q.resize(11)
	for i in 11:
		q[i] = (z.pts[i] - o) * f
	var pel := q[PEL]
	var tor: float = (q[NECK] - pel).angle() - (j.neck - j.pel).angle()
	_jp[TORSO] = pel
	_jr[TORSO] = tor
	_jp[SKULL] = pel + (j.neck - j.pel).rotated(tor)
	_jr[SKULL] = (q[HEAD] - q[NECK]).angle() - (j.top - j.neck).angle()
	for e: Array in [[UAL, FAL, j.SL, j.EL, j.HL, EL, HL], [UAR, FAR, j.SR, j.ER, j.HR, ER, HR], [THL, SHL, j.PL, j.KL, j.AL, KL, AL], [THR, SHR, j.PR, j.KR, j.AR, KR, AR]]:
		var root: Vector2 = pel + (e[2] - j.pel).rotated(tor)
		_jp[e[0]] = root
		_jr[e[0]] = (q[e[5]] - root).angle() - (e[3] - e[2]).angle()
		_jp[e[1]] = root + (e[3] - e[2]).rotated(_jr[e[0]])
		_jr[e[1]] = (q[e[6]] - q[e[5]]).angle() - (e[4] - e[3]).angle()


# ------------------------------------------------------------- TASVEER
func _draw() -> void:
	var sheet: Texture2D = Art.zed(stage)
	for z in _live:
		if z.gone == 1023 or absf(z.x - car.pos.x) > 1500.0:
			continue
		if z.dead:
			_pose_dead(z)
		else:
			_pose(z)
			draw_set_transform(Vector2(z.x, z.y + 2.0), 0.0, Vector2(1.0, 0.18))       # pair ke neeche saaya
			draw_texture_rect(Art.GLOW, Rect2(-34.0 * z.size, -30.0, 68.0 * z.size, 60.0), false, Color(0, 0, 0, 0.55))
		var c := Color.WHITE.lerp(Color(2.4, 1.5, 1.3), z.hit)
		if z.fire:
			c = Color(c.r * 1.05, c.g * 0.86, c.b * 0.74)
		var far := Color(c.r * 0.80, c.g * 0.78, c.b * 0.80)
		var base := Transform2D(0.0, Vector2(-z.size if z.flip else z.size, z.size), 0.0, Vector2(z.x, z.y))
		var s: float = z.data.scale
		for i in 10:
			if z.gone & (1 << i):
				continue
			var e: Array = z.data.p[i]
			draw_set_transform_matrix(base * Transform2D(_jr[i], Vector2(s, s), 0.0, _jp[i]))
			draw_texture_rect_region(sheet, Rect2(-e[1], e[0].size), e[0], far if i < 2 and (z.walk == "m" or z.walk == "f") else c)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for g: Array in globs:
		draw_circle(g[0], 11.0, Color("3f7a16"))
		draw_circle(g[0] + Vector2(-3, -4), 5.0, Color("9bd84a"))


func _draw_add() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for z in _live:
		if z.fire and z.gone < 1023 and z.age < 2.6 and absf(z.x - car.pos.x) < 1500.0:
			var a := 1.0 - clampf(z.age - 1.6, 0.0, 1.0)
			var o := z.pts[PEL] if z.dead else Vector2(z.x, z.y - 44.0 * z.size)
			for k in 3:
				var p := o + Vector2((k - 1) * 13.0, k * -11.0) * z.size
				Art.frame(_add, Art.FLAME, 4, int(t * 18.0 + z.phase + k * 5.0) % 16, Rect2(p.x - 24.0, p.y - 44.0, 48.0, 56.0), Color(1, 1, 1, 0.75 * a))
	for g: Array in globs:
		Art.glow(_add, g[0], 34.0, Color(0.5, 1.0, 0.2, 0.7))
