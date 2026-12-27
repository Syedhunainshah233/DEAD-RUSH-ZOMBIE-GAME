class_name Fx
extends Node2D
## EFFECTS: khoon, dhool, dhuan, aag, dhamaka, paani ke chheente, tukre, tairte hue number.
## Sab ek jagah aur ek had ke andar, taake phone par bhi halka rahe.

enum {SMOKE, FLAME, GLOW, STREAK, BOOM, SPLASH, RING, PART, DROP}
const LIMIT := 300


class P:
	var kind := 0
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var life := 1.0
	var full := 1.0
	var size := 10.0
	var grow := 0.0
	var grav := 0.0
	var drag := 0.0
	var rot := 0.0
	var spin := 0.0
	var col := Color.WHITE
	var pick := 0                    # flipbook ka khana
	var tex: Texture2D
	var src := Rect2()
	var box := Rect2()
	var flip := false
	var bleed := false


var terrain: Terrain
var _list: Array[P] = []
var _words: Array = []               # [pos, text, rang, umar, size]
var _stains: Array = []              # zameen par khoon: [pos, size, rang, jhukao]
var _add: Node2D
var _top: Node2D
var _ground: Node2D


func _ready() -> void:
	_add = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = m
	_add.draw.connect(_draw_add)
	add_child(_add)
	_top = Node2D.new()
	_top.draw.connect(_draw_words)
	add_child(_top)


## Khoon ke dhabbe gaari ke neeche, sarak par
func ground_layer() -> Node2D:
	_ground = Node2D.new()
	_ground.draw.connect(_draw_stains)
	return _ground


func _new(kind: int, pos: Vector2, vel: Vector2, life: float, size: float, col: Color) -> P:
	if _list.size() >= LIMIT:
		_list.pop_front()
	var p := P.new()
	p.kind = kind
	p.pos = pos
	p.vel = vel
	p.life = life
	p.full = life
	p.size = size
	p.col = col
	p.rot = randf() * TAU
	p.pick = randi() % 4
	_list.append(p)
	return p


func blood(pos: Vector2, vel: Vector2, n := 12, col := Color("7c120e")) -> void:
	for i in n:
		var p := _new(STREAK, pos + Vector2(randf_range(-9, 9), randf_range(-18, 18)), vel * randf_range(0.2, 0.95)
			+ Vector2.from_angle(randf() * TAU) * randf_range(30, 280) + Vector2(0, -110), randf_range(0.5, 1.1),
			randf_range(1.8, 5.0), col.lerp(col.lightened(0.25), randf()))
		p.grav = 1100.0
		p.bleed = true
	var s := _new(SMOKE, pos, vel * 0.45, 0.42, 26.0, Color(col, 0.62))
	s.grow = 110.0


## Tasveer ka tukra jo ghoom kar girta hai (haath, sar, gaari ka hissa, lakri)
func part(tex: Texture2D, src: Rect2, box: Rect2, pos: Vector2, vel: Vector2, rot: float, spin: float, life := 3.0, flip := false, bleed := false, rest := 0.0) -> void:
	var p := _new(PART, pos, vel, life, rest, Color.WHITE)      # rest: zameen par markaz itna oopar rukta hai
	p.tex = tex
	p.src = src
	p.box = box
	p.rot = rot
	p.spin = spin
	p.grav = 1250.0
	p.flip = flip
	p.bleed = bleed


## Poori tasveer ke kuch be-tarteeb tukre
func shards(tex: Texture2D, box: Rect2, pos: Vector2, vel: Vector2, n: int) -> void:
	var ts := tex.get_size()
	for i in n:
		var w := Vector2(randf_range(0.16, 0.5), randf_range(0.10, 0.26))
		var o := Vector2(randf() * (1.0 - w.x), 0.1 + randf() * (0.8 - w.y))
		var b := Rect2(-w * box.size * 0.5, w * box.size)
		part(tex, Rect2(o * ts, w * ts), b, pos + (o - Vector2(0.5, 0.6)) * box.size, vel * randf_range(0.3, 1.0) + Vector2(randf_range(-190, 190), randf_range(-420, -80)),
			randf() * TAU, randf_range(-13, 13), randf_range(1.4, 2.6))


func dust(pos: Vector2, vel: Vector2, size: float, a := 0.4, col := Color(0.80, 0.62, 0.45)) -> void:
	var p := _new(SMOKE, pos, vel, randf_range(0.6, 1.2), size, Color(col, a))
	p.grow = size * 2.2
	p.drag = 2.0
	p.grav = -26.0
	p.spin = randf_range(-0.8, 0.8)


func smoke(pos: Vector2, vel: Vector2, size: float, dark := 0.12, a := 0.5, life := 1.5) -> void:
	var p := _new(SMOKE, pos, vel, randf_range(0.6, 1.0) * life, size, Color(dark, dark * 0.95, dark * 0.95, a))
	p.grow = size * 1.7
	p.drag = 1.3
	p.grav = -100.0
	p.spin = randf_range(-0.9, 0.9)


func flame(pos: Vector2, vel: Vector2, size: float, life := 0.45) -> void:
	var p := _new(FLAME, pos, vel, life * randf_range(0.8, 1.2), size, Color.WHITE)
	p.pick = randi() % 16
	p.rot = 0.0
	p.grow = size * 0.4
	p.drag = 1.5


func puff_glow(pos: Vector2, vel: Vector2, size: float, col: Color, life := 0.25) -> void:
	var p := _new(GLOW, pos, vel, life, size, col)
	p.grow = -size * 1.2
	p.drag = 1.5


func spark(pos: Vector2, vel: Vector2, n := 6, col := Color(1.0, 0.78, 0.36)) -> void:
	for i in n:
		var p := _new(STREAK, pos, vel * 0.35 + Vector2.from_angle(randf() * TAU) * randf_range(80, 460), randf_range(0.18, 0.55),
			randf_range(1.2, 2.4), col)
		p.grav = 800.0


func shell(pos: Vector2, vel: Vector2) -> void:
	var p := _new(DROP, pos, vel, 1.2, 2.2, Color("d9a441"))
	p.grav = 1250.0
	p.spin = randf_range(-20, 20)


func splash(pos: Vector2, speed: float, size: float) -> void:
	var p := _new(SPLASH, pos, Vector2(speed * 0.25, 0), 0.55, size, Color(1, 1, 1, 0.85))
	p.grow = size * 0.9
	p.rot = 0.0
	for i in 5:
		var d := _new(DROP, pos, Vector2(speed * randf_range(0.1, 0.8) + randf_range(-140, 140), randf_range(-430, -140)), randf_range(0.5, 1.0), randf_range(1.6, 3.4), Color(0.82, 0.92, 0.95, 0.85))
		d.grav = 1100.0


func explosion(pos: Vector2, k := 1.0) -> void:
	puff_glow(pos, Vector2.ZERO, 520.0 * k, Color(1.0, 0.8, 0.5, 1.0), 0.24)
	for i in 3:
		var b := _new(BOOM, pos + Vector2(randf_range(-34, 34), randf_range(-50, 6)) * k * (1.0 if i > 0 else 0.0), Vector2(randf_range(-40, 40), -46), 0.85 + 0.16 * i, (190.0 - i * 36.0) * k, Color.WHITE)
		b.rot = randf_range(-0.7, 0.7)
	var r := _new(RING, pos, Vector2.ZERO, 0.32, 40.0 * k, Color(1.0, 0.86, 0.66, 0.6))
	r.grow = 900.0 * k
	for i in 8:
		var d := Vector2.from_angle(randf_range(-PI, 0.0))
		smoke(pos + d * 26.0, d * randf_range(50, 260) * k, randf_range(46, 84) * k, 0.10, 0.6, 2.6)
	spark(pos, Vector2(0, -420), 22)
	for i in 7:                          # jalte hue tukre
		var c := _new(DROP, pos, Vector2(randf_range(-420, 420), randf_range(-640, -160)), randf_range(0.8, 1.5), randf_range(2.5, 5.0), Color(1.0, 0.55, 0.2))
		c.grav = 1100.0


func word(pos: Vector2, s: String, col := Art.GOLD, size := 26) -> void:
	_words.append([pos, s, col, 0.0, size])
	if _words.size() > 12:
		_words.pop_front()


func stain(pos: Vector2, size: float, col: Color) -> void:
	if terrain.water_at(pos.x) < pos.y:
		return
	_stains.append([Vector2(pos.x, terrain.floor_at(pos - Vector2(0, 10)) + randf_range(-6, 10)), size, Color(col.darkened(0.35), randf_range(0.45, 0.8))])
	if _stains.size() > 90:
		_stains.pop_front()


func step(delta: float) -> void:
	for i in range(_list.size() - 1, -1, -1):
		var p := _list[i]
		p.life -= delta
		if p.life <= 0.0:
			_list.remove_at(i)
			continue
		p.vel.y += p.grav * delta
		p.vel *= exp(-p.drag * delta)
		p.pos += p.vel * delta
		p.rot += p.spin * delta
		p.size = maxf(p.size + p.grow * delta, 0.0)
		if p.kind == PART or p.kind == DROP or (p.kind == STREAK and p.grav > 0.0):
			var g := terrain.floor_at(p.pos) - 2.0 - (p.size if p.kind == PART else 0.0)
			if p.pos.y <= g or p.vel.y < 0.0:
				continue
			if p.kind == STREAK:
				if p.bleed and randf() < 0.5:
					stain(p.pos, p.size * randf_range(1.6, 3.2), p.col)
				p.life = 0.0
				continue
			p.pos.y = g
			if p.kind == PART and p.size > 0.0:          # bhaari hissa zameen par seedha let jata hai
				p.rot = lerp_angle(p.rot, roundf(p.rot / PI) * PI, 1.0 - exp(-14.0 * delta))
			if p.bleed and p.vel.y > 160.0:
				stain(p.pos, randf_range(6, 12), Color("7c120e"))
			p.vel = Vector2(p.vel.x * 0.62, -p.vel.y * 0.34)
			p.spin *= 0.45
	for i in range(_words.size() - 1, -1, -1):
		_words[i][3] += delta
		_words[i][0].y -= 62.0 * delta
		if _words[i][3] > 1.25:
			_words.remove_at(i)
	queue_redraw()
	_add.queue_redraw()
	_top.queue_redraw()
	if _ground:
		_ground.queue_redraw()


func _draw() -> void:
	for p in _list:
		if p.kind == SMOKE:
			var k := p.life / p.full
			draw_set_transform(p.pos, p.rot, Vector2.ONE)
			Art.frame(self, Art.SMOKE, 2, p.pick, Rect2(-p.size, -p.size, p.size * 2, p.size * 2), Color(p.col, p.col.a * k * minf((1.0 - k) * 8.0 + 0.25, 1.0)))
	for p in _list:
		match p.kind:
			PART:
				draw_set_transform(p.pos, p.rot, Vector2(-1.0 if p.flip else 1.0, 1.0))
				draw_texture_rect_region(p.tex, p.box, p.src, Color(1, 1, 1, minf(p.life * 3.0, 1.0)))
			STREAK:
				draw_set_transform(Vector2.ZERO)
				draw_line(p.pos, p.pos - p.vel * 0.020 - Vector2(0, 1), Color(p.col, minf(p.life * 5.0, 1.0)), p.size, true)
			DROP:
				draw_set_transform(Vector2.ZERO)
				draw_line(p.pos, p.pos - p.vel * 0.012 - Vector2(0, 1), Color(p.col, p.col.a * minf(p.life * 4.0, 1.0)), p.size, true)
			SPLASH:
				var k := p.life / p.full
				draw_set_transform(p.pos)
				Art.frame(self, Art.SPLASH, 2, p.pick, Rect2(-p.size * 0.5, -p.size * (1.0 - k * k * 0.55), p.size, p.size), Color(p.col, p.col.a * minf(k * 2.2, 1.0)))
	draw_set_transform(Vector2.ZERO)
	for p in _list:
		if p.kind == BOOM:
			var u := 1.0 - p.life / p.full
			draw_set_transform(p.pos, p.rot, Vector2.ONE)
			Art.frame(self, Art.BOOM, 4, mini(int(u * 16.0), 15), Rect2(-p.size, -p.size, p.size * 2, p.size * 2))
	draw_set_transform(Vector2.ZERO)


func _draw_add() -> void:
	for p in _list:
		var k := p.life / p.full
		match p.kind:
			GLOW:
				Art.glow(_add, p.pos, p.size * 0.5, Color(p.col, p.col.a * k))
			FLAME:
				Art.frame(_add, Art.FLAME, 4, (p.pick + int((1.0 - k) * 12.0)) % 16, Rect2(p.pos.x - p.size * 0.5, p.pos.y - p.size * 0.88, p.size, p.size), Color(1, 1, 1, minf(k * 2.0, 1.0)))
			RING:
				_add.draw_arc(p.pos, p.size * 0.5, 0.0, TAU, 48, Color(p.col, p.col.a * k * k), 14.0 * k + 1.0, true)


func _draw_words() -> void:
	for w: Array in _words:
		var a := clampf((1.25 - float(w[3])) * 3.0, 0.0, 1.0)
		var s := 1.0 + 0.45 * maxf(0.12 - float(w[3]), 0.0) / 0.12
		Art.text(_top, w[1], w[0], int(w[4] * s), Color(w[2], a), 1, Art.BOLD, 6)


func _draw_stains() -> void:
	for s: Array in _stains:
		_ground.draw_set_transform(s[0], terrain.normal_at(s[0].x).angle() + PI * 0.5, Vector2(1.0, 0.30))
		_ground.draw_circle(Vector2.ZERO, s[1], s[2])
	_ground.draw_set_transform(Vector2.ZERO)


func clear() -> void:
	_list.clear()
	_words.clear()
	_stains.clear()
