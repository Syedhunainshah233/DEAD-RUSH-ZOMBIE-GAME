class_name Burn
extends Node2D
## GAARI KI AAG AUR DHUAN. Aag ek hi jagah jalti hai (gaari par bandhi hui), sirf us ki nok hawa se peeche jhukti hai.
## Dhuan ek musalsal lakeer hai jo us jagah se nikal kar hawa mein peeche behta hai: na tukre, na jhatke.
## car.gd ka child hai, magar khud ko duniya ke hisab se seedha rakhta hai.

const NODES := 9                     # shole ki reedh ke jor


class Fire:
	var at := Vector2.ZERO           # gaari par jagah
	var size := 1.0
	var power := 0.0                 # 0 = bujhi, 1 = poori
	var want := 0.0
	var wind := PackedVector2Array()
	var node: Node2D
	var mat: ShaderMaterial


class Plume:
	var at := Vector2.ZERO
	var wide := 10.0
	var grow := 40.0
	var life := 1.3
	var rise := 80.0
	var keep := 0.5                  # gaari ki raftaar ka kitna hissa dhuan le kar nikalta hai
	var push := Vector2.ZERO         # nikalne ka zor (gaari ke hisab se)
	var strong := 0.0
	var want := 0.0
	var fresh := true
	var next := 0.0
	var roll := 0.0                  # kitna dhuan nikal chuka (nakshe ki lambai)
	var dots: Array = []             # [pos, vel, umar, naksha, zor, jura hua?]
	var node: Node2D
	var mat: ShaderMaterial


var car: Car
var fires := {}
var plumes := {}
var clock := 0.0


func _fire(n: String, at: Vector2, size: float) -> void:
	var f := Fire.new()
	f.at = at
	f.size = size
	f.wind.resize(NODES)
	f.node = Node2D.new()
	f.mat = ShaderMaterial.new()
	f.mat.shader = load("res://shaders/fire.gdshader")
	f.mat.set_shader_parameter("sheet", load("res://assets/fx/fire.webp"))
	f.mat.set_shader_parameter("pick", float(fires.size() % 3))
	f.mat.set_shader_parameter("flip", -1.0 if fires.size() % 2 else 1.0)
	f.node.material = f.mat
	f.node.draw.connect(_draw_fire.bind(f))
	add_child(f.node)
	fires[n] = f


func _plume(n: String, at: Vector2, tint: Color, wide: float, grow: float, life: float, rise: float, keep: float, push := Vector2.ZERO) -> void:
	var p := Plume.new()
	p.at = at
	p.wide = wide
	p.grow = grow
	p.life = life
	p.rise = rise
	p.keep = keep
	p.push = push
	p.node = Node2D.new()
	p.mat = ShaderMaterial.new()
	p.mat.shader = load("res://shaders/plume.gdshader")
	p.mat.set_shader_parameter("noise", load("res://assets/fx/noise.webp"))
	p.mat.set_shader_parameter("seed", plumes.size() * 0.29)
	p.mat.set_shader_parameter("tint", tint)
	p.node.material = p.mat
	p.node.show_behind_parent = true                   # dhuan gaari ke peeche
	p.node.draw.connect(_draw_plume.bind(p))
	add_child(p.node)
	plumes[n] = p


func _ready() -> void:
	show_behind_parent = false
	_plume("jet", Vector2.ZERO, Color(0.34, 0.31, 0.29, 0.42), 9.0, 34.0, 0.75, 40.0, 0.42, Vector2(-260, 0))
	_plume("pipe", Vector2(-34, 16), Color(0.36, 0.33, 0.30, 0.34), 3.0, 17.0, 0.6, 30.0, 0.62, Vector2(-70, 6))
	_plume("engine", Vector2(66, -36), Color(0.07, 0.065, 0.06, 0.78), 9.0, 38.0, 1.5, 95.0, 0.62)
	_plume("cabin", Vector2(-12, -48), Color(0.05, 0.045, 0.04, 0.85), 20.0, 62.0, 2.6, 130.0, 0.5)
	_fire("engine", Vector2(64, -27), 1.0)
	_fire("engine2", Vector2(84, -20), 0.62)
	_fire("cabin", Vector2(6, -44), 1.45)
	_fire("tail", Vector2(-62, -26), 1.15)


## Aag aur dhuan is gaari par kahan (Game.CARS "fires"). Jo na likha ho apni pehli jagah par
func place(spots: Dictionary) -> void:
	for all: Dictionary in [plumes, fires]:
		for n: String in all:
			var key := n + "_smoke" if all == plumes and n != "pipe" and n != "jet" else n
			if not all[n].node.has_meta("at"):
				all[n].node.set_meta("at", all[n].at)
			all[n].at = spots.get(key, all[n].node.get_meta("at"))


func clear() -> void:
	for f: Fire in fires.values():
		f.power = 0.0
		f.want = 0.0
		f.wind.fill(Vector2(0, -150))
	for p: Plume in plumes.values():
		p.dots.clear()
		p.strong = 0.0
		p.want = 0.0
		p.fresh = true


func set_fire(n: String, k: float) -> void:
	fires[n].want = k


func set_plume(n: String, k: float, at := Vector2.INF) -> void:
	plumes[n].want = k
	if at != Vector2.INF:
		plumes[n].at = at


func step(delta: float) -> void:
	clock += delta
	transform = car.get_transform().affine_inverse()   # yahan se sab kuch duniya ke naap mein
	# chalti gaari mein hawa peeche ko lagti hai. Aag zyada se zyada 55 darje jhukti hai, taake gaari par let na jaye
	var w := Vector2(clampf(-car.vel.x * 0.17, -215.0, 215.0), minf(-150.0 - absf(car.vel.x) * 0.018 - car.vel.y * 0.16, -70.0))
	for f: Fire in fires.values():
		f.power = move_toward(f.power, f.want, delta * (1.6 if f.want > f.power else 0.9))
		f.node.visible = f.power > 0.02
		if not f.node.visible:
			f.wind.fill(w)
			continue
		for i in NODES:                                # nok der se murti hai: jar gaari ke saath, nok hawa ke saath
			f.wind[i] = f.wind[i].lerp(w, 1.0 - exp(-delta / (0.035 + 0.16 * i / float(NODES))))
		f.mat.set_shader_parameter("clock", clock)
		f.node.queue_redraw()
	for p: Plume in plumes.values():
		_run(p, delta)


func _run(p: Plume, delta: float) -> void:
	p.strong = move_toward(p.strong, p.want, delta * 3.0)
	for d: Array in p.dots:
		d[2] += delta
		d[1] = (d[1] as Vector2).lerp(Vector2(-14.0, -p.rise), 1.0 - exp(-2.6 * delta))
		d[0] += d[1] * delta
	while not p.dots.is_empty() and p.dots[0][2] >= p.life:
		p.dots.pop_front()
	if p.strong > 0.02:
		p.next -= delta
		p.roll += maxf(car.vel.length() * (1.0 - p.keep * 0.6), p.rise) * delta / (p.wide * 2.0 + p.grow * 1.6)
		var at := car.pos + p.at.rotated(car.ang)
		var vel := car.vel * p.keep + p.push.rotated(car.ang) + Vector2(0, -p.rise * 0.6)
		if p.next <= 0.0 or p.dots.is_empty() or p.fresh:
			p.next = 0.030
			p.dots.append([at, vel, 0.0, p.roll, p.strong, not p.fresh])
			p.fresh = false
		else:                                          # sab se naya sira hamesha gaari se jura
			var last: Array = p.dots[-1]
			last[0] = at
			last[1] = vel
			last[2] = 0.0
			last[3] = p.roll
			last[4] = p.strong
	else:
		p.fresh = true
	p.node.visible = p.dots.size() > 1
	if p.node.visible:
		p.node.queue_redraw()


# ------------------------------------------------------------- TASVEER
func _ribbon(ci: Node2D, c: PackedVector2Array, half: PackedFloat32Array, v: PackedFloat32Array, cols: PackedColorArray) -> void:
	var n := c.size()
	if n < 2:
		return
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var side := Vector2.ZERO
	for i in n:
		var t := c[mini(i + 1, n - 1)] - c[maxi(i - 1, 0)]
		if t.length_squared() > 0.01:
			var s := t.normalized().orthogonal()
			if side != Vector2.ZERO:
				s = (side * 0.55 + s).normalized() if s.dot(side) > -0.9 else side
			side = s
		pts.append(c[i] + side * half[i])
		pts.append(c[i] - side * half[i])
		uv.append(Vector2(0.0, v[i]))
		uv.append(Vector2(1.0, v[i]))
		col.append(cols[i])
		col.append(cols[i])
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, col, uv)


func _draw_fire(f: Fire) -> void:
	var p := car.pos + f.at.rotated(car.ang)
	var up := Vector2(0, -1).rotated(car.ang) if cos(car.ang) > 0.2 else Vector2(0, -1)
	var long := (132.0 + minf(car.vel.length() * 0.040, 44.0)) * f.size * (0.40 + 0.60 * f.power)
	var wide := 50.0 * f.size * (0.50 + 0.50 * f.power)
	var c := PackedVector2Array()
	var h := PackedFloat32Array()
	var v := PackedFloat32Array()
	var col := PackedColorArray()
	p -= up * 7.0 * f.size
	for i in NODES:
		var u := i / float(NODES - 1)
		c.append(p)
		h.append(wide)
		v.append(u)
		col.append(Color(1, 1, 1, minf(f.power * 1.6, 1.0)))
		p += up.lerp(f.wind[i].normalized(), smoothstep(0.0, 0.40, u)).normalized() * long / (NODES - 1)
	_ribbon(f.node, c, h, v, col)


func _draw_plume(p: Plume) -> void:
	var c := PackedVector2Array()
	var h := PackedFloat32Array()
	var v := PackedFloat32Array()
	var col := PackedColorArray()
	for d: Array in p.dots:
		if not d[5] and c.size() > 0:                  # beech mein band hua tha: do alag lakeerein
			_ribbon(p.node, c, h, v, col)
			c.clear()
			h.clear()
			v.clear()
			col.clear()
		var u: float = d[2] / p.life
		c.append(d[0])
		h.append((p.wide + p.grow * pow(u, 0.7)) * (0.6 + 0.4 * d[4]))
		v.append(d[3])
		col.append(Color(u, 0.0, 0.0, d[4]))
	_ribbon(p.node, c, h, v, col)
