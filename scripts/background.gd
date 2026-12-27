class_name Background
extends Node2D
## Aasman, pahar aur door ki imaratein. Door wali cheezen kam hilti hain. Ilaqa badalta hai to manzar dheere badalta hai (areas.gd).
## front = camera ke bilkul paas: raakh, chingari, baarish, barf, vignette.

var front := false
var cam_pos := Vector2.ZERO
var indoor := 0.0                    # 0..1: chhat ke neeche baarish aur barf nahi
var _dust: Array = []
var _time := 0.0
var _flash := 0.0                    # bijli ki chamak
var _next := 3.0
var bolt := false                    # is frame bijli chamki (main.gd awaaz chalata hai)


## In manzaron ke kinare par darakht ya imarat aati hai
const MIRROR := ["bg_rocketbg", "bg_road3", "bg_sawbg", "bg_craterbg", "bg_refin", "bg_bonesbg", "bg_deckbg", "bg_dambg", "bg_beach"]
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if front:
		for i in 90:
			_dust.append([Vector2(randf(), randf()), randf_range(0.4, 1.5), randf() * TAU])


func _process(d: float) -> void:
	_time += d
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	var m := Areas.mix_at(cam_pos.x / Game.M)
	if front:
		var k: float = m[2]
		if m[0] == m[1]:
			_air(Areas.LIST[m[0]].air, size, 1.0)
		else:
			_air(Areas.LIST[m[0]].air, size, clampf(1.0 - k * 2.0, 0.0, 1.0))
			_air(Areas.LIST[m[1]].air, size, clampf(k * 2.0 - 1.0, 0.0, 1.0))
		draw_texture_rect(preload("res://assets/fx/vignette.webp"), Rect2(Vector2.ZERO, size), false)
		return
	var up := clampf(500.0 - cam_pos.y, -700.0, 700.0)
	_scene(m[0], size, up, 1.0)
	if m[2] > 0.01 and m[1] != m[0]:
		_scene(m[1], size, up, m[2])


func _scene(z: int, size: Vector2, up: float, a: float) -> void:
	var s: Dictionary = Areas.LIST[z]
	draw_texture_rect(Art.world(s.sky), Rect2(0, -20, size.x, size.y + 40), false, Color(1, 1, 1, a))
	var rain: bool = s.air == "rain"
	if rain:
		_storm(size, a)
	var f: Color = s.fog
	for i in s.layers.size():
		if i == 1 and s.has("beams"):
			_beams(size, up, a)
		var l: Array = s.layers[i]
		var t := Art.world(l[0])
		var y: float = size.y * l[2] + up * l[3]
		var h := t.get_height() * 2048.0 / t.get_width()
		var roll := cam_pos.x * float(l[1])
		var x := -fposmod(roll, 2048.0)
		var turn := int(floorf(roll / 2048.0)) if MIRROR.has(l[0]) else 0       # har doosra tukra ulta: jor par koi cheez kati nahi dikhti
		var tint: Color = l[4]
		if rain:
			tint = tint.lerp(Color(1.5, 1.6, 1.7), _flash * 0.6)
		while x < size.x:
			draw_texture_rect(t, Rect2(x, y, 2049.0 if turn % 2 == 0 else -2049.0, h), false, Color(tint, a))
			turn += 1 if MIRROR.has(l[0]) else 0
			if s.has("hot") and i == 1:            # jalti hui imaratein
				for k in 4:
					var fx := x + 170.0 + k * 520.0 + 60.0 * sin(k * 7.0)
					Art.glow(self, Vector2(fx, y + h - 130.0), 230.0, Color(1.0, 0.36, 0.08, 0.34 * a * (0.85 + 0.15 * sin(_time * 7.0 + k * 3.0))))
			x += 2048.0
		# tehon ke darmiyan dhund: gehrai nazar aati hai
		var top := y + h * 0.42
		var pts := PackedVector2Array([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, y + h), Vector2(0, y + h)])
		var d := (0.52 if i == 0 else 0.34) * a
		draw_polygon(pts, PackedColorArray([Color(f, 0), Color(f, 0), Color(f, d), Color(f, d)]))
		if y + h < size.y:
			draw_rect(Rect2(0, y + h, size.x, size.y - y - h), Color(f.darkened(0.45 if i == 1 else 0.2), a))


## Fauji adda: aasman mein ghoomti search light
func _beams(size: Vector2, up: float, a: float) -> void:
	for k in 4:
		var x := fposmod(330.0 + k * 520.0 - cam_pos.x * 0.10, size.x + 700.0) - 350.0
		draw_set_transform(Vector2(x, size.y * 0.74 + up * 0.08), -PI * 0.5 + 0.55 * sin(_time * (0.34 + 0.07 * k) + k * 1.9))
		draw_texture_rect(Art.BEAM, Rect2(0, -85, 760, 170), false, Color(0.72, 0.84, 1.0, 0.30 * a))
	draw_set_transform(Vector2.ZERO)


## Bandargah: door bijli chamakti hai
func _storm(size: Vector2, a: float) -> void:
	var d := get_process_delta_time()
	_flash = maxf(_flash - d * 3.4, 0.0)
	_next -= d
	bolt = false
	if _next <= 0.0:
		bolt = _next > -9.0 and a > 0.5
		_flash = 1.0
		_next = randf_range(4.0, 10.0) if randf() < 0.7 else 0.16
	if _flash > 0.02:
		Art.glow(self, Vector2(size.x * (0.25 + 0.5 * fmod(_next * 7.3, 1.0)), size.y * 0.16), 520.0, Color(0.72, 0.86, 1.0, 0.75 * _flash * a))


func _air(kind: String, size: Vector2, a: float) -> void:
	if a <= 0.01:
		return
	var wide := size.x + 200.0
	match kind:
		"rain":
			a *= 1.0 - indoor
			for d: Array in _dust:
				var v: float = 900.0 + 700.0 * d[1]
				var p := Vector2(fposmod(d[0].x * wide * 1.7 - cam_pos.x * (0.7 + d[1] * 0.4) - _time * 210.0, wide) - 100.0, fposmod(d[0].y * size.y * 1.3 + _time * v, size.y + 80.0) - 40.0)
				draw_line(p, p + Vector2(-7.0, 34.0) * (0.5 + 0.5 * d[1]), Color(0.78, 0.88, 0.95, 0.30 * a), 1.4)
		"snow":
			a *= 1.0 - 0.85 * indoor
			for d: Array in _dust:
				var p := Vector2(fposmod(d[0].x * wide - cam_pos.x * (0.5 + d[1] * 0.5) - _time * 70.0 * d[1], wide) - 100.0, fposmod(d[0].y * size.y + _time * 95.0 * d[1] + sin(_time * 1.3 + d[2]) * 16.0, size.y + 20.0) - 10.0)
				draw_circle(p, 2.3 * d[1], Color(0.96, 0.98, 1.0, 0.72 * a))
		"ember":
			for i in 46:
				var d: Array = _dust[i]
				var p := Vector2(fposmod(d[0].x * wide - cam_pos.x * (0.6 + d[1] * 0.5) + _time * 30.0, wide) - 100.0, fposmod(d[0].y * size.y - _time * 60.0 * d[1] + sin(_time + d[2]) * 18.0, size.y))
				draw_circle(p, 1.7 * d[1], Color(1.0, 0.50 + 0.25 * sin(_time * 9.0 + d[2]), 0.14, 0.9 * a))
		"spore":
			for i in 40:
				var d: Array = _dust[i]
				var p := Vector2(fposmod(d[0].x * wide - cam_pos.x * (0.5 + d[1] * 0.5), wide) - 100.0, fposmod(d[0].y * size.y - _time * 16.0 * d[1] + sin(_time * 0.8 + d[2]) * 24.0, size.y))
				draw_circle(p, 1.9 * d[1], Color(0.45, 1.0, 0.68, (0.35 + 0.25 * sin(_time * 2.0 + d[2])) * a))
		_:
			var c := Color(0.95, 0.86, 0.72, 0.22 * a) if kind == "dust" else Color(0.55, 0.52, 0.50, 0.42 * a)
			for i in 46:
				var d: Array = _dust[i]
				var p := Vector2(fposmod(d[0].x * wide - cam_pos.x * (0.6 + d[1] * 0.5) + _time * 30.0, wide) - 100.0, fposmod(d[0].y * size.y + _time * (14.0 if kind == "dust" else 38.0) + sin(_time + d[2]) * 18.0, size.y))
				draw_circle(p, 1.8 * d[1], c)
