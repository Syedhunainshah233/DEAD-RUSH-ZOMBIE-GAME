class_name Car
extends Node2D
## GAARI (bhaari physics): har pahiye ka apna spring, pahiya sach mein ghoomta aur phisalta hai, wazan aage peeche jata hai.
## Gas / brake sirf raftaar. TILT (peeche / aage) gaari ko jhukata hai: zameen par wheelie, hawa mein flip, ulti gaari seedhi.
## main.gd har frame step() chalata hai.

signal landed(info: Dictionary)
signal hit_hard(at: Vector2, power: float)
signal splashed(at: Vector2, power: float)
signal part_lost(part: String)

const DT := 1.0 / 240.0              # physics ka chhota qadam: FPS kuch bhi ho, gaari ek jaisi chalti hai
const GRAVITY := 1290.0
const REST := 25.0                   # spring ki lambai
const TRAVEL := 25.0
const SPRING := 88.0                 # naram spring: landing par gaari poori baithti hai
const DAMP := 5.0
const BUMP := 780.0                  # spring khatam hone par sakht rok
const WHEEL_MASS := 0.15
const GRIP_K := 25.0
const SPLIT := [0.64, 0.36]          # taqat: peeche, aage
const BACK_WAIT := 0.35              # ruk kar itni der brake dabi rahe to reverse. Fuel khatam ho to reverse kabhi nahi
const SPIN_MAX := 6.5                # is se tez gaari kabhi nahi ghoomti
const TILT_AIR := 10.5               # hawa mein jhukane ka zor
const TILT_GROUND := 27.0            # ek pahiye par uthane ka zor
const TILT_ROLL := 30.0              # chhat ke bal pari gaari ko palatne ka zor
const ROLL_FAST := 4.6               # us waqt ghoomne ki sab se zyada raftaar
const LEAD := 190.0                  # pul ke shuru se pehle chhupa sahara: pichhla pahiya kinare mein nahi atakta
const TAIL := 170.0                  # pul ke baad dhalwan: aahista gaari phisal kar utarti hai, palti nahi khati
const MUZZLE := 45.0                 # nali ka sira

var terrain: Terrain
var fx: Fx
var show_only := false               # garage mein sirf dikhana hai
var bare := false                    # safe zone mein khari nayi gaari: koi kit nahi lagi
var lit := true                      # battiyan aur engine chalu (safe zone mein nayi gaari pehle band khari hoti hai)
var model := 0:                      # kaun si gaari (Game.CARS)
	set(m):
		model = m
		_measure()
# is gaari ka naap (Game.CARS, Game.FRAME)
var mount: Array = Game.FRAME.mount  # pahiye peeche se aage: do, teen ya chaar
var rad: float = Game.FRAME.r        # pahiye ka size
var hull: Array = Game.FRAME.hull
var box: Rect2 = Game.FRAME.box      # takkar ka dabba
var tall: float = Game.FRAME.tall
var _righting := 0.0                 # abhi abhi chhat se palti
var inertia: float = Game.FRAME.inertia      # zyada = bhaari, dheere ghoomti hai
var _load: Array = Game.FRAME.load   # har pahiye par kitna wazan (sab mila kar 1)
# input
var gas := 0.0
var brake := 0.0
var tilt := 0.0                      # -1 = peeche (agla pahiya upar), +1 = aage
var boost := false
var fire := false
# halat
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var ang := 0.0
var omega := 0.0
var spin: Array = [0.0, 0.0]         # har pahiye ki satah ki raftaar (px / s)
var turn: Array = [0.0, 0.0]
var comp: Array = [7.0, 7.0]
var on: Array = [false, false]       # zameen par: [koi pichhla pahiya, agla pahiya]
var _down: Array = [false, false]    # har pahiya alag
var power := 0.0                     # engine ka zor dheere charhta hai
var fuel := 1.0
var fuel_max := 1.0
var hp := 1.0
var hp_max := 1.0
var nitro := 0.0
var nitro_max := 0.0
var ammo := 0
var boosting := false
var alive := true
var safe := false                    # fuel station par koi nuqsaan nahi
var gun_angle := 0.0
var gun_kick := 0.0
var gun_turn := 0.0
var wet := 0.0                       # kitna paani mein hai (0..1)
var lost := {}                       # jo hisse gir chuke
var marks: Array = []                # khoon ke dhabbe
var taken := {}                      # nuqsaan kis se hua (test ke liye)
var _over := {}                      # Deck -> NICHE, ya chhupe sahare ki dhalan (gaari oopar hai)
var _near: Array = []
var _acc := 0.0
var _air := 0.0
var _back := 0.0                     # rukne ke baad brake kitni der se dabi hai
var _aim := 0.0                      # hawa mein: jahan utarna hai wahan ki dhalan
var _rolled := 0.0
var _park := 0.0                      # khari gaari ko dhalan par bilkul jamane wali taqat
var _touch := false
var _fall := 0.0
var _since := 9.0                    # chhat / body zameen ko aakhri dafa kab lagi
var _first := -1.0                   # pehla pahiya kab laga (saaf landing)
var _land := {}
var _drip := 0.0
var _heat := 0.0                     # jet ki nali kitni garam
var _seen_y := 0.0
var _glow: Node2D
var _jet: Node2D
var _thrust := 0.0                   # jet ka shola: jalne aur bujhne mein pal bhar lagta hai
var burn: Burn                       # aag aur dhuan


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Node2D.new()
	_glow.material = m
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_jet = Node2D.new()
	var jm := ShaderMaterial.new()
	jm.shader = load("res://shaders/jet.gdshader")
	jm.set_shader_parameter("sheet", load("res://assets/fx/fire.webp"))
	jm.set_shader_parameter("noise", load("res://assets/fx/noise.webp"))
	_jet.material = jm
	_jet.draw.connect(_draw_jet)
	add_child(_jet)
	burn = Burn.new()
	burn.car = self
	burn.visible = not show_only
	add_child(burn)


func setup(at: Vector2) -> void:
	pos = at
	vel = Vector2.ZERO
	ang = 0.0
	omega = 0.0
	power = 0.0
	model = Game.car
	fuel_max = Game.of(Game.FUEL, "fuel")
	fuel = fuel_max
	hp_max = Game.health()
	hp = hp_max
	nitro_max = Game.of(Game.NITRO, "nitro")
	nitro = nitro_max
	ammo = int(Game.of(Game.AMMO, "gun"))
	alive = true
	safe = false
	lost = {}
	marks = []
	taken = {}
	wet = 0.0
	gas = 0.0
	brake = 0.0
	tilt = 0.0
	boost = false
	boosting = false
	gun_angle = 0.0
	gun_kick = 0.0
	_over.clear()
	_near.clear()
	_acc = 0.0
	_air = 0.0
	_aim = 0.0
	_back = 0.0
	_rolled = 0.0
	_park = 0.0
	_heat = 0.0
	_first = -1.0
	_land = {}
	burn.place(Game.frame(model, "fires"))
	burn.clear()
	_sync()


## Is gaari ke pahiye, dhancha aur wazan
func _measure() -> void:
	mount = Game.frame(model, "mount")
	rad = Game.frame(model, "r")
	hull = Game.frame(model, "hull")
	box = Game.frame(model, "box")
	tall = Game.frame(model, "tall")
	inertia = Game.frame(model, "inertia")
	_load = Game.frame(model, "load")
	set_spin(0.0)
	turn = spin.duplicate()
	rest()


func set_spin(v: float) -> void:
	spin = []
	for i in mount.size():
		spin.append(v)


## Spring aise jaise gaari chup khari ho
func rest() -> void:
	comp = []
	_down = []
	for i in mount.size():
		comp.append(7.0)
		_down.append(false)
	on = [false, false]


func _sync() -> void:
	position = pos
	rotation = ang


func speed() -> float:
	return vel.dot(Vector2.from_angle(ang))


func airborne() -> bool:
	return not on[0] and not on[1] and not _touch


func upside_down() -> bool:
	return not on[0] and not on[1] and _since < 0.3 and cos(ang) < 0.35


func hurt(d: float, by := "hit") -> void:
	if not alive or safe or d <= 0.0:
		return
	d *= float(Game.now.harm)                          # agle level ki gaari mazboot, wahan ka nuqsaan bhi utna hi zyada
	hp = maxf(hp - d, 0.0)
	taken[by] = taken.get(by, 0.0) + d
	if hp < hp_max * 0.6 and not lost.has("hood"):
		_drop("hood", Game.frame(model, "hood"))
	if hp < hp_max * 0.3 and not lost.has("bumper"):
		_drop("bumper", Game.frame(model, "bumper"))
	if hp <= 0.0:
		alive = false


func repair(k: float) -> void:
	hp = minf(hp + hp_max * k, hp_max)
	if hp > hp_max * 0.6:
		lost.clear()
	marks = marks.slice(marks.size() / 2)


func _drop(p: String, at: Vector2) -> void:
	lost[p] = true
	var n: String = Game.CARS[model].art + p
	var t := Art.car_tex(n)
	var b: Rect2 = CarArt.BOX[n]
	fx.part(t, Rect2(Vector2.ZERO, t.get_size()), Rect2(-b.size * 0.5, b.size), pos + at.rotated(ang), vel * 0.55 + Vector2(-40, -430), ang, randf_range(-9, -4), 4.0)
	fx.spark(pos + at.rotated(ang), vel, 10)
	part_lost.emit(p)


## Zombie ya dabba laga: raftaar kam. mass gaari ke muqable mein (0..1)
func bump(mass: float) -> void:
	vel.x -= vel.x * mass
	for i in spin.size():
		spin[i] -= spin[i] * mass * 0.6
	omega += mass * 1.6 * signf(vel.x)               # naak zara neeche: takkar ka wazan


func stain() -> void:
	if marks.size() < 34:
		marks.append([Vector2(randf_range(box.end.x * 0.28, box.end.x - 11.0), randf_range(-16, 12)), randf_range(1.5, 6.5), randf_range(0.4, 1.0), randf_range(0.5, 0.9)])


func push(at: Vector2, impulse: Vector2, turn_by := 1.0) -> void:
	vel += impulse
	omega += (at - pos).cross(impulse) / inertia * turn_by


func step(delta: float) -> void:
	if not alive:
		gas = 0.0
		brake = 0.0
		tilt = 0.0
		boost = false
	if fuel <= 0.0:
		gas = 0.0
	if brake <= 0.0 or fuel <= 0.0 or not alive or safe:      # station aur safe zone par khari gaari peeche nahi jati
		_back = 0.0
	elif _back > 0.0 or speed() < 30.0:
		_back += delta
	boosting = boost and nitro > 0.0
	if boosting:
		nitro = maxf(nitro - delta, 0.0)
	power = move_toward(power, gas, delta * (3.4 if gas > power else 6.0))
	if alive:
		fuel = maxf(fuel - delta * (maxf(gas, brake * 0.5) + 0.05) * (0.0 if safe else Game.BURN[Game.zone_at(pos.x / Game.M)]), 0.0)
	_find_decks()
	_find_aim()
	var was := _down.duplicate()
	_acc += delta
	while _acc >= DT:
		_acc -= DT
		_physics(DT)
	if not pos.is_finite() or not is_finite(ang):    # kabhi na ho, magar ho to game na ruke
		setup(Vector2(clampf(position.x, 0.0, Terrain.X1), terrain.height_at(position.x) - 60.0))
	_sync()
	_water(delta)
	_effects(delta, was)
	gun_kick = move_toward(gun_kick, 0.0, delta * 60.0)
	queue_redraw()
	_glow.queue_redraw()
	_thrust = move_toward(_thrust, 1.0 if boosting and alive else 0.0, delta * 7.0)
	(_jet.material as ShaderMaterial).set_shader_parameter("clock", fmod(Time.get_ticks_msec() * 0.001, 200.0))
	_jet.queue_redraw()


# ------------------------------------------------------------- PUL
func _find_decks() -> void:
	_near.clear()
	for d in terrain.decks:
		if d.x0 > pos.x + 420.0:
			break
		if d.x1 < pos.x - 420.0:
			continue
		_near.append(d)
	for d: Terrain.Deck in _over.keys():
		if d.x1 < pos.x + mount[0].x - 70.0 or d.x0 > pos.x + mount[-1].x + 70.0:
			_over.erase(d)


const NICHE := -1.0


## Faisla sirf ek dafa, jab agla pahiya pul ke sire par pohanche: oopar ya neeche. Is ke baad beech mein nahi badalta.
func _judge_decks() -> void:
	var up := Vector2(sin(ang), -cos(ang))
	var back: Vector2 = pos + mount[0].rotated(ang) - up * (REST - comp[0])
	var nose: Vector2 = pos + mount[-1].rotated(ang) - up * (REST - comp[-1])
	if back.x > nose.x:
		var q := back
		back = nose
		nose = q
	for d: Terrain.Deck in _near:
		if d.x1 < pos.x + mount[0].x - 70.0 or d.x0 > pos.x + mount[-1].x + 70.0:
			continue
		if not _over.has(d):
			if back.x < d.x0 and nose.x < d.x0 - 6.0 or nose.x > d.x1 and back.x > d.x1 + 6.0:
				continue
			var w := nose if back.x < d.x0 else back
			if d.y(w.x) - w.y - rad > -24.0:
				_over[d] = clampf((back.y + rad - d.y(d.x0)) / maxf(d.x0 - back.x, 1.0), 0.10, 0.80) if back.x < d.x0 else 0.10
			else:
				_over[d] = NICHE
		elif pos.x > d.x0 and pos.x < d.x1:
			var gap := d.y(pos.x) - pos.y                  # musbat = gaari oopar
			if _over[d] >= 0.0:
				if gap < -34.0:
					_over[d] = NICHE
			elif gap > 62.0 and d.y(back.x) > back.y + rad and d.y(nose.x) > nose.y + rad:
				_over[d] = 0.10


## Pul ki satah, dono taraf chhupe sahare samet
func _deck_y(d: Terrain.Deck, x: float, slope: float) -> float:
	if x < d.x0:
		return d.y(d.x0) + (d.x0 - x) * slope
	if x > d.x1:
		var e := x - d.x1
		return d.y(d.x1) + (0.009 * e * e if e < 56.0 else 28.2 + (e - 56.0) * 1.01)
	return d.y(x)


func surface(x: float) -> float:
	var h := terrain.height_at(x)
	for d: Terrain.Deck in _near:
		if x < d.x0 - LEAD or x > d.x1 + TAIL:
			continue
		var k: float = _over.get(d, NICHE)
		if k >= 0.0:
			h = minf(h, _deck_y(d, x, k))
	return h


func _normal(x: float) -> Vector2:
	return Vector2(clampf((surface(x + 8.0) - surface(x - 8.0)) / 16.0, -1.1, 1.1), -1.0).normalized()


## Hawa mein gaari kahan utregi: wahan ki dhalan ke hisab se khud seedhi hoti rehti hai
func _find_aim() -> void:
	if not airborne():
		return
	var x := pos.x
	var y := pos.y
	var vx := vel.x
	var vy := vel.y
	for i in 40:
		vy += GRAVITY * 0.05
		x += vx * 0.05
		y += vy * 0.05
		if y > _land_y(x) - 44.0:
			break
	var d := _land_deck(x)
	var to := terrain.normal_at(x).angle() + PI * 0.5
	if d:
		to = atan2(d.y(x + 20.0) - d.y(x - 20.0), 40.0)
	_aim = lerpf(_aim, clampf(to, -0.40, 0.40), 0.18)


func _land_deck(x: float) -> Terrain.Deck:
	for d: Terrain.Deck in terrain.decks:
		if d.x0 > x:
			break
		if x < d.x1 and _over.get(d, 0.1) >= 0.0:
			return d
	return null


func _land_y(x: float) -> float:
	var d := _land_deck(x)
	return d.y(x) if d else terrain.height_at(x)


# ------------------------------------------------------------- PHYSICS
func _physics(dt: float) -> void:
	_judge_decks()
	vel.y += GRAVITY * dt
	vel -= vel * 0.035 * dt
	if boosting:
		var room := clampf(2.3 - vel.length() / (Game.top() * 0.66), 0.0, 1.0)   # raftaar ki had
		vel += Vector2.from_angle(ang) * Game.of(Game.THRUST, "nitro") * room * dt
	if wet > 0.0:                                      # paani rokta aur zara uthata hai
		vel.x -= vel.x * wet * 0.62 * dt
		vel.y -= (vel.y * 2.4 + GRAVITY * 0.18) * wet * dt
		omega -= omega * wet * 1.6 * dt
	_touch = false
	var last := mount.size() - 1
	on[0] = false
	for i in last + 1:
		_wheel(i, dt)
		if i < last:
			on[0] = on[0] or _down[i]
	on[1] = _down[last]
	for p: Vector2 in hull:
		_hull(p, dt)
	var lid := terrain.ceil_at(pos.x)                  # surang, kamra, jahaz: chhat
	if pos.y < lid + tall:
		vel.y = maxf(vel.y, maxf(vel.x, 0.0) * 0.8 if terrain.ceil_at(pos.x + 8.0) > lid + 1.0 else 0.0)
		pos.y = maxf(pos.y, lid + tall - 4.0)
	_since = 0.0 if _touch else _since + dt
	_stand(dt)
	var free: bool = not on[0] and not on[1]
	_lean(free, dt)
	if free and not _touch:
		_air += dt
		_rolled += omega * dt
		_fall = maxf(vel.y, 0.0)
		_first = -1.0
	elif _air > 0.0:
		if on[0] or on[1]:
			_land = {"speed": _fall, "flips": int((absf(_rolled) + 0.9) / TAU), "air": _air, "clean": on[0] and on[1]}
			_first = 0.0
			_air = 0.0
			_rolled = 0.0
		elif _touch and cos(ang) < 0.2:
			_air = 0.0
			_rolled = 0.0
	if _first >= 0.0:                                  # dono pahiye saath lage = saaf landing
		_first += dt
		if on[0] and on[1] and _first < 0.085:
			_land.clean = true
		if _land.clean or _first > 0.085:
			_first = -1.0
			landed.emit(_land)
	omega = clampf(omega, -SPIN_MAX, SPIN_MAX)
	pos += vel * dt
	ang += omega * dt


## Ruki hui gaari dhalan par bilkul jam jati hai, aahista aahista phisalti nahi.
func _stand(dt: float) -> void:
	var held: bool = power <= 0.0 and not boosting and tilt == 0.0 and (on[0] or on[1]) and cos(ang) > 0.4 and _back <= BACK_WAIT
	if not held or absf(spin[0]) > 36.0 or vel.length() > 60.0:
		_park = 0.0
		return
	var n := _normal(pos.x)
	var t := Vector2(-n.y, n.x)
	_park = clampf(_park - vel.dot(t) * 64.0 * dt, -760.0, 760.0)
	vel += t * _park * dt


## Jhukao: TILT ke button. Koi button na ho to hawa mein gaari utrai ki dhalan par khud baithti hai.
func _lean(free: bool, dt: float) -> void:
	var flat := wrapf(_normal(pos.x).angle() + PI * 0.5 - ang, -PI, PI)      # zameen ke barabar hone mein kitna baqi
	if free and _touch and tilt != 0.0:
		_righting = 1.0
	if _righting > 0.0 and absf(flat) < 1.7:           # chhat se palat kar pahiyon par aa rahi hai: naram baithe, aage na lurhke
		_righting -= dt * (4.0 if on[0] and on[1] else 1.0)
		omega = lerpf(omega, clampf(flat * 5.0, -4.6, 4.6), 1.0 - exp(-16.0 * dt))
	elif free and _touch:                              # chhat ya pehlu ke bal
		if omega * tilt < ROLL_FAST:                   # palatne ki raftaar ki had: warna bhaari truck pahiyon par aa kar phir ulat jata hai
			omega += tilt * TILT_ROLL * remap(box.size.x, 214.0, 304.0, 1.0, 1.3) * dt      # lamba truck: zyada zor chahiye
		omega *= exp(-1.2 * dt)
	elif free:
		if tilt != 0.0:
			omega += tilt * TILT_AIR * dt
			omega *= exp(-1.5 * dt)
		else:
			omega += clampf(wrapf(_aim - ang, -PI, PI), -0.9, 0.9) * 7.0 * dt
			omega *= exp(-2.6 * dt)
	elif tilt == 0.0:
		if on[0] != on[1] and absf(omega) > 2.2:       # ramp ke sire par pichhla pahiya gaari ko zor se na ghumaye
			omega = lerpf(omega, 2.2 * signf(omega), 1.0 - exp(-34.0 * dt))
	else:                                              # zameen par: agla ya pichhla pahiya uthta hai aur wahin sambhalta hai
		var rel := wrapf(ang - _normal(pos.x).angle() - PI * 0.5, -PI, PI) * tilt
		omega += tilt * TILT_GROUND * (1.0 - smoothstep(0.30, 0.72, rel) * 1.35) * dt
		omega *= exp(-2.0 * dt)


func _wheel(i: int, dt: float) -> void:
	var up := Vector2(sin(ang), -cos(ang))
	var last: bool = i == mount.size() - 1
	var q: float = _load[i] * 2.0                      # is pahiye ka hissa: do pahiyon wali gaari mein 1
	var c: Vector2 = pos + mount[i].rotated(ang) - up * REST
	var pen := -1000.0
	var cx := c.x
	for k in 7:
		var dx := (k - 3) / 3.0 * rad * 0.94
		var h := surface(c.x + dx)
		if h < c.y - 46.0:                             # pul ka sira pahiye ke oopar: is se na charhe
			continue
		var p := c.y + sqrt(rad * rad - dx * dx) - h
		if p > pen:
			pen = p
			cx = c.x + dx
	var drive: float = Game.pull() * (SPLIT[1] if last else SPLIT[0] / (mount.size() - 1))
	var top := Game.top()
	var s: float = spin[i]
	if pen <= 0.0 or -up.y < 0.25:
		_down[i] = false
		comp[i] = move_toward(comp[i], 0.0, 130.0 * dt)
		if power > 0.0:
			s = move_toward(s, top * 1.1 * power, 1500.0 * dt)
		elif brake > 0.0:
			s = move_toward(s, 0.0, 2600.0 * dt)
		spin[i] = s
		turn[i] += s / rad * dt
		return
	_down[i] = true
	var x := pen * -up.y
	comp[i] = minf(x, TRAVEL + 3.0)
	var n := _normal(cx)
	var at := Vector2(cx, surface(cx))
	var arm := at - pos
	var v := vel + Vector2(-omega * arm.y, omega * arm.x)
	var vn := v.dot(n)
	var press := SPRING * x - DAMP * vn * (1.0 if vn < 0.0 else 1.35)       # wapsi par zyada rok: gaari baar baar nahi uchhalti
	if x > TRAVEL:
		press += BUMP * minf(x - TRAVEL, 14.0) - 15.0 * vn
	if x > TRAVEL and vn > 150.0:                      # bohat gehra dhansa ho to bhi top ki tarah na uchhle
		press = minf(press, SPRING * TRAVEL)
	press = clampf(press, 0.0, 25000.0) * q
	# ragar: pahiye ki raftaar aur zameen ki raftaar ka farq
	var t := Vector2(-n.y, n.x)
	var vt := v.dot(t)
	var grip: float = Game.of(Game.GRIP, "wheels") * press * (1.0 - 0.25 * wet)
	var f := clampf((s - vt) * GRIP_K * q, -grip, grip)
	var torque := 0.0
	if power > 0.0 and brake <= 0.0:
		torque = drive * power * clampf((1.0 - s / top) * 3.0, 0.0, 1.0)
		if not last and not _down[-1]:                       # bohat oonchi wheelie par engine khud halka: gaari peeche na ulte
			torque *= 1.0 - smoothstep(0.50, 0.85, wrapf(n.angle() + PI * 0.5 - ang, -PI, PI))
	elif brake > 0.0:
		if _back > BACK_WAIT:
			torque = -drive * 0.8 * brake * clampf(1.0 + s / 280.0, 0.0, 1.0)   # reverse
		else:
			torque = clampf(-s * 45.0, -760.0, 760.0) * q * brake                    # sirf rokna: gaari khari rehti hai
	else:
		torque = -clampf(s, -45.0, 45.0) * q
		if absf(s) < 36.0 and not boosting:            # ruki gaari dhalan par khud peeche nahi phisalti. Jet jale to pahiye azaad: akela booster bhi dhakelta hai
			torque = clampf(-s * 45.0, -420.0, 420.0) * q
	s += (torque - f) / (WHEEL_MASS * q) * dt
	spin[i] = s
	turn[i] += s / rad * dt
	vel += (n * press + t * f) * dt
	var soft := minf(press, SPRING * TRAVEL * q)           # sakht jhatka gaari ko utna nahi ghumata jitna rokta hai
	omega += arm.cross(n * (soft + (press - soft) * 0.42) + t * f) / inertia * dt


func _hull(p: Vector2, dt: float) -> void:
	var at := pos + p.rotated(ang)
	var h := surface(at.x)
	var pen := at.y - h
	if pen <= 0.0:
		return
	if pen > 46.0:                                     # pul ke sire se neeche: takkar nahi, neeche wala raasta
		h = terrain.height_at(at.x)
		pen = at.y - h
		if pen <= 0.0:
			return
	_touch = true
	var n := _normal(at.x)
	var arm := at - pos
	var v := vel + Vector2(-omega * arm.y, omega * arm.x)
	var vn := v.dot(n)
	pos += n * minf(pen, 6.0) * 0.12
	if vn >= 0.0:
		return
	var rn := arm.cross(n)
	var j := -1.08 * vn / (1.0 + rn * rn / inertia)
	push(at, n * j, 0.55)
	var t := Vector2(-n.y, n.x)
	var rt := arm.cross(t)
	var jt := clampf(-v.dot(t) / (1.0 + rt * rt / inertia), -0.38 * j, 0.38 * j)
	push(at, t * jt, 0.55)
	if -vn > 480.0:
		hurt((-vn - 480.0) * 0.034 * (1.0 - Game.plow() * 0.4), "crash")
		hit_hard.emit(at, clampf((-vn - 380.0) / 500.0, 0.1, 1.0))
	elif absf(v.dot(t)) > 160.0 and randf() < dt * 26.0:
		fx.spark(at, vel, 2)


# ------------------------------------------------------------- PAANI AUR DHUAN
func _water(delta: float) -> void:
	var y := terrain.water_at(pos.x)
	var deep := clampf((pos.y + 40.0 - y) / 74.0, 0.0, 1.0) if y < INF else 0.0
	if deep > 0.0 and wet <= 0.02 and (vel.y > 120.0 or absf(vel.x) > 130.0):
		var k := clampf((vel.y * 0.8 + absf(vel.x) * 0.55) / 900.0, 0.15, 1.0)
		for i in 4:
			fx.splash(Vector2(pos.x + randf_range(mount[0].x - 10.0, mount[-1].x + 28.0), y + 8.0), vel.x, randf_range(90, 150) * (0.6 + k))
		vel.x *= 1.0 - 0.16 * k
		splashed.emit(Vector2(pos.x, y), k)
	wet = deep
	if deep > 0.0 and absf(vel.x) > 90.0 and randf() < delta * (8.0 + absf(vel.x) * 0.03):
		var w: Vector2 = wheel_pos(randi() % mount.size())
		fx.splash(Vector2(w.x - signf(vel.x) * 14.0, y + 6.0), -vel.x * 0.35, randf_range(46, 78) * (0.6 + absf(vel.x) * 0.0007))


func _dirt() -> Color:
	return Areas.LIST[Areas.at(pos.x / Game.M)].dirt


## Booster ki aag kahan se nikalti hai (har garage ka booster alag jagah)
func jets() -> Array:
	var own: bool = Game.stage > 0 and Game.CARS[model].has("jets2")      # IRON HOUND: Level 1 ke booster alag, Level 2 ke alag
	return Game.CARS[model].jets2[Game.kit("nitro")] if own else Game.frame(model, "jets")[Game.kit("nitro")]


func jet_pos(k: int) -> Vector2:
	var l := jets()
	return Vector2(-106, 4) if l.is_empty() else l[mini(k, l.size() - 1)]


func _flame() -> float:
	return Game.frame(model, "flame")[Game.kit("nitro")]


func _effects(delta: float, was: Array) -> void:
	for i in mount.size():
		var c := wheel_pos(i)
		var slip := absf(spin[i] - speed())
		if _down[i] and wet <= 0.0 and (absf(speed()) > 150.0 or slip > 90.0) and randf() < delta * (13.0 + slip * 0.12) * _load[i] * 2.0:
			fx.dust(c + Vector2(-8, rad - 5.0), Vector2(-vel.x * 0.05 - signf(spin[i]) * slip * 0.35, randf_range(-60, -15)), randf_range(11, 21) + slip * 0.02, 0.30, _dirt())
		if _down[i] and not was[i] and _fall > 330.0:
			fx.spark(c + Vector2(0, rad), Vector2(vel.x * 0.4, -60), 5)
	if boosting:
		_heat = minf(_heat + delta * 1.6, 1.0)
		if randf() < delta * 16.0:
			fx.spark(pos + jet_pos(0).rotated(ang) - Vector2.from_angle(ang) * 40.0, vel - Vector2.from_angle(ang) * 900.0, 1)
	else:
		_heat = maxf(_heat - delta * 0.7, 0.0)
	_burn(delta)


## Aag aur dhuan apni jagah se bandhe hain (burn.gd). Yahan sirf yeh tay hota hai ke kab kitna.
func _burn(delta: float) -> void:
	var k := hp / hp_max
	var big := minf(_flame() * 0.85, 1.0)
	burn.set_plume("jet", big if boosting else 0.0, jet_pos(0) + Vector2(-150.0 * big, 0))
	burn.set_plume("pipe", clampf(power * 1.2, 0.0, 1.0) if alive and fuel > 0.0 and power > 0.15 and not boosting and wet < 0.4 else 0.0)
	burn.set_plume("engine", 0.0 if k > 0.6 or not alive else (0.45 if k > 0.3 else 1.0))
	burn.set_plume("cabin", 0.0 if alive else 1.0)
	burn.set_fire("engine", 0.0 if k > 0.3 else (1.0 if not alive else lerpf(1.0, 0.6, k / 0.3)))
	burn.set_fire("engine2", 1.0 if k < 0.18 else 0.0)
	burn.set_fire("cabin", 0.0 if alive else 1.0)
	burn.set_fire("tail", 0.0 if alive else 1.0)
	burn.step(delta)


func wheel_pos(i: int) -> Vector2:
	return pos + (mount[i] + Vector2(0, REST - minf(comp[i], 21.0))).rotated(ang)


func gun_pos() -> Vector2:
	return pos + (Game.CARS[model].gun as Vector2).rotated(ang)


# ------------------------------------------------------------- TASVEER
func _draw() -> void:
	if not show_only:                                  # zameen par saaya
		var g := surface(pos.x)
		var h := clampf((g - pos.y - 40.0) / 420.0, 0.0, 1.0)
		draw_set_transform_matrix(get_transform().affine_inverse() * Transform2D(_normal(pos.x).angle() + PI * 0.5, Vector2(1.0 - h * 0.35, 0.16), 0.0, Vector2(pos.x, g + 6.0)))
		draw_texture_rect(Art.GLOW, Rect2(box.position.x - 48.0, -100, box.size.x + 86.0, 200), false, Color(0, 0, 0, 0.85 * (1.0 - h)))
	draw_set_transform(Vector2.ZERO)
	var jolt := Vector2.ZERO                           # engine ki tharthrahat
	if alive and lit and (show_only or fuel > 0.0):
		jolt = Vector2(0, sin(Time.get_ticks_msec() * 0.055) * (0.35 + power * 0.35))
	draw_set_transform(jolt)
	# TARTEEB (peeche se aage). Level 1: jet, tanki, body, bonnet, bumper, bakhtar, ENGINE, side ki bottle, pahiye, stand, gun.
	# Level 2 se 5: tanki, body, bonnet, bumper, BOOSTER, bakhtar, ENGINE, pahiye, stand, gun
	var me: Dictionary = Game.CARS[model]
	var jet := Game.stage == 0 and Game.kit("nitro") > 2 and not bare       # Level 1 ke jet ki ek hi tasveer mein do hisse hain
	if jet:
		_half(Game.art("nitro"), true)
	if _has("fuel"):
		Art.car(self, Game.art("fuel"), Color.WHITE, Game.fit("fuel", model))
	Art.car(self, me.art + "body")
	if not lost.has("hood"):
		Art.car(self, me.art + "hood")
	if not lost.has("bumper"):
		Art.car(self, me.art + "bumper")
	if _has("nitro") and Game.stage > 0:
		Art.car(self, Game.art("nitro"))
	if _has("armor"):
		Art.car(self, Game.art("armor"))
	if _has("engine"):                                 # engine hamesha bonnet ke oopar, pipe fender ke saamne
		Art.car(self, Game.art("engine"), Color.WHITE, Game.fit("engine", model))
	if jet:
		_half(Game.art("nitro"), false)
	elif _has("nitro") and Game.stage == 0:
		Art.car(self, Game.art("nitro"))
	for b: Array in marks:
		draw_set_transform(b[0] + jolt, 0.0, Vector2(1.0, b[2]))
		draw_circle(Vector2.ZERO, b[1], Color(0.36, 0.03, 0.025, b[3]))
	var tyre := Game.art("wheels") if _has("wheels") else str(me.wheel)
	var size: Vector2 = Vector2.ONE * rad / 23.0       # tasveer 23 px ke pahiye ki hai
	for i in mount.size():
		var w: Vector2 = mount[i] + Vector2(0, REST - minf(comp[i], 21.0))
		draw_set_transform(w, turn[i], size)
		Art.car(self, tyre)
		draw_set_transform(w, -ang, size)              # roshni oopar se hai, chahe pahiya ghoom raha ho
		draw_texture_rect(Art.GLOW, Rect2(-24, -4, 48, 36), false, Color(0, 0, 0, 0.42))
	if _has("gun"):
		draw_set_transform(jolt)
		if Game.stage == 0:
			Art.car(self, "mount", Color.WHITE, (me.gun as Vector2) + Vector2(0, 57))
		else:                                          # apna stand, dhuri (0, 0) par
			Art.car(self, "mount%d" % (Game.stage + 1), Color.WHITE, me.gun)
		draw_set_transform((me.gun as Vector2) + jolt + Vector2.from_angle(gun_angle) * -gun_kick, gun_angle, Vector2.ONE)
		Art.car(self, Game.art("gun"))
	draw_set_transform(Vector2.ZERO)


func _has(part: String) -> bool:
	return not bare and Game.level[part] > 0


## Jet wali tasveer ke do hisse: jet body ke peeche, side ki bottles body ke saamne
func _half(n: String, rear: bool) -> void:
	var t := Art.car_tex(n)
	var b: Rect2 = CarArt.BOX[n]
	var cut: float = (float(Game.FRAME.cut) - b.position.x) / b.size.x
	var u := 0.0 if rear else cut
	var w := cut if rear else 1.0 - cut
	draw_texture_rect_region(t, Rect2(b.position.x + u * b.size.x, b.position.y, w * b.size.x, b.size.y), Rect2(u * t.get_width(), 0, w * t.get_width(), t.get_height()))


## Jet ki aag: ek hi tasveer jo shader mein behti hai (jet.gdshader)
func _draw_jet() -> void:
	if _thrust <= 0.02 or not alive:
		return
	var big := _flame()
	var l := jets()
	for j: Vector2 in l:
		var len_ := 268.0 * big * _thrust
		var wide := 74.0 * big * (0.66 if l.size() > 1 else 1.0) * (0.6 + 0.4 * _thrust)
		_jet.draw_texture_rect(Art.JET, Rect2(j.x - len_ + 4.0, j.y - wide * 0.5, len_, wide), false, Color(1, 1, 1, minf(_thrust * 1.4, 1.0)))


func _draw_glow() -> void:
	var tick := Time.get_ticks_msec() * 0.001
	if not alive:
		Art.glow(_glow, Vector2(0, -50), 190.0, Color(1.0, 0.42, 0.10, 0.45 + 0.05 * sin(tick * 21.0)))
		return
	if not lit:
		return
	var lamp: Vector2 = Game.CARS[model].lamp
	if (not show_only or bare) and fuel > 0.0:
		var a := lerpf(0.30, 0.62, terrain.dark(pos.x)) if terrain else 0.40
		_glow.draw_texture_rect(Art.BEAM, Rect2(lamp.x - 4, lamp.y - 128, 620, 262), false, Color(1.0, 0.90, 0.72, a))
	if show_only or fuel > 0.0:
		Art.glow(_glow, lamp, 24.0, Color(1.0, 0.88, 0.62, 0.8))
	if brake > 0.0:
		Art.glow(_glow, Game.CARS[model].tail, 30.0, Color(1.0, 0.16, 0.08, 0.95))
	if _heat > 0.02 and Game.kit("nitro") >= 3:
		Art.glow(_glow, jet_pos(0) + Vector2(10, 0), 26.0, Color(1.0, 0.35, 0.1, 0.8 * _heat))
	if boosting:
		var big := _flame()
		for j: Vector2 in jets():
			Art.glow(_glow, j + Vector2(-30, 0) * big, 78.0 * big, Color(1.0, 0.44, 0.14, 0.34))
	if burn.fires.engine.power > 0.0 and not show_only:    # aag ki roshni gaari par
		Art.glow(_glow, burn.fires.engine.at + Vector2(0, -18), 84.0, Color(1.0, 0.45, 0.12, 0.42 * burn.fires.engine.power * (0.88 + 0.12 * sin(tick * 23.0))))
	if gun_kick > 2.0:
		var tip: Vector2 = (Game.CARS[model].gun as Vector2) + Vector2.from_angle(gun_angle) * (MUZZLE - gun_kick)
		var s := 30.0 + randf() * 14.0
		Art.glow(_glow, tip, s, Color(1.0, 0.78, 0.4, 1.0))
		_glow.draw_set_transform(tip, gun_angle + PI, Vector2.ONE)
		_glow.draw_texture_rect(Art.JET, Rect2(-54, -12, 58, 24), false, Color(1.0, 0.85, 0.5, 0.95))
		_glow.draw_set_transform(Vector2.ZERO)


## Aag ki khaai paas hai? (awaz ke liye)
func burn_near(fires: Array) -> bool:
	for f: Array in fires:
		if pos.x > f[0] - 300.0 and pos.x < f[1] + 300.0:
			return true
	return false
