class_name Hud
extends Control
## MISSION KI SCREEN: fuel, gaari, raasta, buttons, boss, pause aur nateeja. Touch, mouse aur keyboard teeno.

signal retry
signal garage
signal next                          # level poora: agla level
signal menu
signal resume
signal pause

const KEYS := {"back": "A", "lean": "D", "brake": "S", "gas": "W", "nitro": "SHIFT", "fire": "SPACE"}
const LABEL := {"back": "TILT", "lean": "TILT", "brake": "BRAKE", "gas": "GAS", "nitro": "JET", "fire": "FIRE"}
const COLOR := {"back": Art.GOLD, "lean": Art.GOLD, "brake": Art.RED, "gas": Art.GREEN, "nitro": Art.BLUE, "fire": Art.ORANGE}
const BIG := 104.0                   # TILT, BRAKE, GAS
const SMALL := 84.0                  # JET aur FIRE
const DIAL := 124.0
const SEEN := 0.62                   # button kitne nazar aate hain jab dabe na hon (touch)
const FAINT := 0.34                  # keyboard se khelte waqt aur bhi halke: raasta saaf nazar aaye
const TOP_H := 56.0
var main: Node2D
var clean := false                    # safe zone ka manzar: sirf likhai, koi meter nahi
var held := {}                       # button ka naam -> daba hai
var mode := "run"                    # run, wait, pause, result
var result := {}
var _touch := {}                     # ungli -> button
var _money := 0.0
var _t := 0.0
var _hurt := 0.0
var _last_hp := 0.0
var _touch_seen := false
var _banner := []                    # [bara, chhota, rang, waqt]
var _zone := []                      # [naam, number, waqt]
var _ticks := 0
var _press_ := {}                    # button -> 0..1 kitna daba
var _needle := 0.0
var _pads := {}
var fade := 0.0                      # station par: parda band
var _keys := false                   # aakhri dafa keyboard chala ya ungli


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_seen = OS.has_feature("mobile")
	for n: String in ["dial", "back", "lean", "brake", "gas", "fire", "nitro"]:      # har button alag: apni apni shaffafiyat
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.modulate.a = SEEN
		c.draw.connect(_draw_pad.bind(c, n))
		add_child(c)
		_pads[n] = c


func start() -> void:
	set_mode("run")
	clean = false
	_money = 0.0
	_banner = []
	_zone = []
	_hurt = 0.0
	_last_hp = main.car.hp


func set_mode(m: String) -> void:
	mode = m
	fade = 0.0
	held = {}
	_touch = {}


func banner(big: String, small: String, col: Color) -> void:
	_banner = [big, small, col, 0.0]


func banner_off(big: String) -> void:
	if not _banner.is_empty() and _banner[0] == big:
		_banner = []


func zone_title(n: String, i: int) -> void:
	_zone = [n, i, 0.0]


func show_result(r: Dictionary) -> void:
	set_mode("result")
	result = r
	result.double = r.total > 0 and Ads.can_reward()       # ad dekh kar kamai dugni: khiladi ki marzi
	result.side = Ads.has_native()
	_t = 0.0
	_ticks = 0
	if result.side:
		Ads.native(_ad_rect())
	queue_redraw()


## Nateeje ka dabba. Native ad ho to dabba baayen, ad daayen
func _result_rect() -> Rect2:
	var h := 576.0 + (80.0 if result.get("double", false) else 0.0)
	var p := _panel_rect(640, h)
	if result.get("side", false):
		var a := Ui.area(self)
		p.position.x = roundf(maxf(a.position.x, a.get_center().x - (640.0 + Ui.PAD + _ad_width()) * 0.5))
	return p


func _ad_width() -> float:
	return minf(Ui.area(self).size.x - 640.0 - Ui.PAD, 600.0)


func _ad_rect() -> Rect2:
	var p := _result_rect()
	return Rect2(p.end.x + Ui.PAD, roundf(size.y * 0.5 - 250.0), _ad_width(), 500.0)


## DOUBLE MONEY: ad poora dekha to is match ki kamai dobara milti hai
func _double() -> void:
	if not await Ads.reward("bonus"):
		return
	Game.money += int(result.total)
	Game.save_game()
	result.total = int(result.total) * 2
	result.double = false
	result.doubled = true
	_t = 0.45
	Sfx.ui("coin", -2.0)


# ------------------------------------------------------------- JAGAH
func _panel_rect(w: float, h: float) -> Rect2:
	return Rect2(roundf((size.x - w) * 0.5), roundf((size.y - h) * 0.5), w, h)


func rects() -> Dictionary:
	var a := Ui.area(self)
	if mode == "pause":
		var p := _panel_rect(416, 448)
		var x := p.position.x + 32.0
		var y := p.position.y + 104.0
		return {"resume": Rect2(x, y, 352, 64), "retry": Rect2(x, y + 80, 352, 64), "garage": Rect2(x, y + 160, 168, 64), "menu": Rect2(x + 184, y + 160, 168, 64),
			"sound": Rect2(x, y + 240, 168, 72), "rich": Rect2(x + 184, y + 240, 168, 72)}
	if mode == "result":
		var p := _result_rect()
		var d := {}
		if result.get("next", false):    # level poora: teen button
			d = {"next": Rect2(p.position.x + 32, p.end.y - 96, 256, 64), "garage": Rect2(p.position.x + 304, p.end.y - 96, 144, 64), "retry": Rect2(p.position.x + 464, p.end.y - 96, 144, 64)}
		else:
			d = {"garage": Rect2(p.position.x + 32, p.end.y - 96, 280, 64), "retry": Rect2(p.position.x + 328, p.end.y - 96, 280, 64)}
		if result.get("double", false):
			d["double"] = Rect2(p.position.x + 32, p.end.y - 176, 576, 64)
		return d
	if mode == "wait":
		return {}
	# sab button ek hi qatar mein, sab se neeche: gaari aur aage ka raasta khula rahe
	# baayan haath: TILT peeche / aage.  daayan haath: FIRE, JET, BRAKE, GAS
	var y := a.end.y - BIG
	var g := Ui.GAP
	var d := {"back": Rect2(a.position.x, y, BIG, BIG), "lean": Rect2(a.position.x + BIG + g, y, BIG, BIG),
		"gas": Rect2(a.end.x - BIG, y, BIG, BIG), "brake": Rect2(a.end.x - BIG * 2.0 - g, y, BIG, BIG),
		"pause": Rect2(a.end.x - TOP_H, a.position.y, TOP_H, TOP_H)}
	var x := a.end.x - BIG * 2.0 - g * 2.0 - SMALL
	for n: String in ["nitro", "fire"]:
		if Game.level.nitro > 0 if n == "nitro" else Game.level.gun > 0:
			d[n] = Rect2(x, a.end.y - SMALL, SMALL, SMALL)
			x -= SMALL + g
	return d


# ------------------------------------------------------------- INPUT
func _input(e: InputEvent) -> void:
	if not visible or Ads.busy:
		return
	if e is InputEventScreenTouch:
		_keys = false
		if e.pressed:
			var all := rects()
			for n: String in all:
				if all[n].grow(7).has_point(e.position):
					_touch[e.index] = n
					get_viewport().set_input_as_handled()
					if n in LABEL:
						held[n] = true
					else:
						_press(n)
					return
		elif _touch.has(e.index):
			held.erase(_touch[e.index])
			_touch.erase(e.index)
	elif e is InputEventScreenDrag and mode == "run" and _touch.has(e.index) and _touch[e.index] in LABEL:
		var all := rects()
		for n: String in LABEL:          # ungli sarka kar doosra button
			if all.has(n) and all[n].grow(7).has_point(e.position) and _touch[e.index] != n:
				held.erase(_touch[e.index])
				_touch[e.index] = n
				held[n] = true
	elif e is InputEventKey and e.pressed and not e.echo:
		_keys = true
		match e.keycode:
			KEY_ESCAPE, KEY_P:
				if mode == "run":
					_press("pause")
				elif mode == "pause":
					_press("resume")
			KEY_R:
				if mode == "run" or mode == "pause" or (mode == "result" and _t > 0.4):
					_press("retry")
			KEY_ENTER, KEY_KP_ENTER, KEY_G:
				if mode == "result" and _t > 0.4:
					_press("garage")


func _press(n: String) -> void:
	Sfx.ui("ui_click", -5.0)
	match n:
		"pause":
			Sfx.ui("ui_open", -8.0)
			pause.emit()
		"resume": resume.emit()
		"retry": retry.emit()
		"garage": garage.emit()
		"next": next.emit()
		"menu": menu.emit()
		"double": _double()
		"sound": Sfx.set_mute(not Game.mute)
		"rich":
			Game.rich = not Game.rich
			main.water.clear()
			Game.save_game()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_money = lerpf(_money, float(main.cash), 1.0 - exp(-10.0 * delta))
	var hp: float = main.car.hp
	if hp < _last_hp - 0.2:
		_hurt = minf(_hurt + (_last_hp - hp) * 0.05, 1.0)
	_last_hp = hp
	_hurt = maxf(_hurt - delta * 2.0, 0.0)
	if not _banner.is_empty():
		_banner[3] += delta
		if _banner[3] > 3.0:
			_banner = []
	elif not _zone.is_empty() and not Game.at_station(main.car.pos.x / Game.M):      # station ka board chhupe nahi
		_zone[2] += delta
		if _zone[2] > 3.2:
			_zone = []
	if mode == "result" and _t > 0.5 and _t < 1.2 and int(_t * 18.0) != _ticks:
		_ticks = int(_t * 18.0)
		Sfx.ui("coin_tick", -10.0, 0.9 + _t * 0.3)
	if mode == "result" and (result.record or result.car) and _t > 0.4 and _t - delta <= 0.4:
		Sfx.ui("count", -3.0)
	var idle := FAINT if _keys else SEEN
	for n: String in _pads:
		var c: Control = _pads[n]
		c.visible = mode == "run"
		var want := 0.80 if n == "dial" else idle
		if held.has(n) or _live(n):
			want = 0.95
		elif n in ["back", "lean"] and main.flip_t > 0.0:
			want = 1.0
		c.modulate.a = move_toward(c.modulate.a, want, delta * 5.0)
		c.queue_redraw()
	queue_redraw()


# ------------------------------------------------------------- TASVEER
func _draw() -> void:
	if _hurt > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.05, 0.02, 0.20 * _hurt))
	if mode == "result":
		_draw_result()
		return
	if not clean:
		_gauges()
		_route()
		_corner()
		_boss_bar()
	if mode == "run":
		_hint()
	if mode == "pause":
		_draw_pause()
	else:
		_titles()
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, fade))


func _gauges() -> void:
	var car: Car = main.car
	var a := Ui.area(self)
	var rows := [["fuel", car.fuel / car.fuel_max, Art.GOLD, 0.2], ["car", car.hp / car.hp_max, Art.GREEN, 0.35]]
	if car.nitro_max > 0.0:
		rows.append(["nitro", car.nitro / car.nitro_max, Art.BLUE, -1.0])
	var r := Rect2(a.position, Vector2(248, 18 + rows.size() * 27))
	Ui.box(self, r, Ui.LINE, Color(Ui.BACK, 0.78))
	for i in rows.size():
		var row: Array = rows[i]
		var y := r.position.y + 9.0 + i * 27.0 + 13.5
		var low: bool = row[1] < row[3]
		var col: Color = row[2] if not low else (Art.RED if fmod(_t, 0.5) < 0.3 else Color(0.42, 0.10, 0.08))
		if low:
			Art.glow(self, Vector2(r.position.x + 26, y), 24.0, Color(Art.RED, 0.35))
		Ui.icon(self, row[0], Vector2(r.position.x + 26, y), 20, col.lerp(Color.WHITE, 0.12))
		Ui.bar(self, Rect2(r.position.x + 48, y - 7, 140, 14), row[1], col)
		Art.text(self, "%d%%" % ceili(row[1] * 100.0), Vector2(r.end.x - 14, y), 18, Art.PAPER, 2)


func _route_rect() -> Rect2:
	var a := Ui.area(self)
	var side := maxf(248.0 + 24.0 + a.position.x, 194.0 + TOP_H + 16.0 + 24.0 + size.x - a.end.x)
	var w := minf(size.x - side * 2.0, 640.0)
	return Rect2(roundf((size.x - w) * 0.5), a.position.y, w, TOP_H)


func _route() -> void:
	var r := _route_rect()
	Ui.box(self, r)
	var y := r.get_center().y
	Ui.drums(self, Vector2(r.position.x + 94, y), main.distance, 4, 30.0)
	Art.text(self, "m", Vector2(r.position.x + 102, y + 3), 20, Art.DIM)
	var x0 := r.position.x + 142.0
	var x1 := r.end.x - 46.0
	var w := x1 - x0
	_track(x0, w, y, clampf(main.distance / Game.ROUTE, 0.0, 1.0), main.from_m / Game.ROUTE, Game.checkpoints)


## Chhoti sarak: jo hissa tay ho gaya wo roshan, checkpoint par petrol pump, aakhir mein jhanda
func _track(x0: float, w: float, y: float, u: float, from: float, done: int) -> void:
	var t := Ui.skin("track")
	Art.panel(self, Rect2(x0 - 5, y - 12, w + 10, 24), Color(0.02, 0.018, 0.016), Color(1, 1, 1, 0.14), 6, 1)
	draw_texture_rect_region(t, Rect2(x0, y - 9, w, 18), Rect2(0, 0, minf(w * 2.2, t.get_width()), t.get_height()), Color(0.72, 0.72, 0.74))
	if u > from:
		draw_rect(Rect2(x0 + w * from, y - 9, w * (u - from), 18), Color(Art.GOLD, 0.40))
		draw_rect(Rect2(x0 + w * from, y + 6, w * (u - from), 3), Art.GOLD)
	if Game.best > 5.0 and Game.best < Game.ROUTE:                 # sab se door kahan tak pahunche
		var bx := x0 + w * Game.best / Game.ROUTE
		draw_rect(Rect2(bx - 1.0, y - 13, 2, 26), Art.PAPER)
		draw_colored_polygon(PackedVector2Array([Vector2(bx, y - 14), Vector2(bx + 9, y - 10), Vector2(bx, y - 6)]), Art.PAPER)
	for i in Game.CHECKPOINTS.size():
		var c := Vector2(x0 + w * Game.CHECKPOINTS[i] / Game.ROUTE, y)
		var ok: bool = i < done
		draw_texture_rect(Ui.skin("round"), Rect2(c.x - 16, c.y - 16, 32, 32), false)
		if ok:
			Art.glow(self, c, 20.0, Color(Art.GREEN, 0.30))
		Ui.icon(self, "fuel", c, 15, Art.GREEN if ok else Color("93887b"))
	draw_texture_rect(Ui.skin("round"), Rect2(x0 + w - 5, y - 18, 36, 36), false)
	Ui.icon(self, "ride" if Game.prize_left() else "flag", Vector2(x0 + w + 13, y), 21 if Game.prize_left() else 17, Art.PAPER)
	# apni gaari ki chhoti tasveer
	draw_set_transform(Vector2(x0 + w * u, y - 4.0), 0.0, Vector2.ONE * 0.19)
	Art.glow(self, Vector2.ZERO, 190.0, Color(1.0, 0.86, 0.5, 0.35))
	var me: Dictionary = Game.CARS[main.car.model]
	var wheel: String = Game.art("wheels") if Game.level.wheels > 0 else me.wheel
	Art.car(self, me.art + "body")
	for at: Vector2 in main.car.mount:
		draw_set_transform(Vector2(x0 + w * u, y - 4.0) + (at + Vector2(0, 26)) * 0.19, 0.0, Vector2.ONE * 0.19 * main.car.rad / 23.0)
		Art.car(self, wheel)
	draw_set_transform(Vector2.ZERO)


func _corner() -> void:
	var a := Ui.area(self)
	Ui.money(self, Rect2(a.end.x - TOP_H - 16 - 194, a.position.y, 194, TOP_H), _money)
	if mode != "run":
		return
	var b := Rect2(a.end.x - TOP_H, a.position.y, TOP_H, TOP_H)
	Ui.patch(self, "bezel", b, 46.0, 14.0)
	Ui.patch(self, "lens", b.grow(-7), 40.0, 10.0, Color(0.26, 0.24, 0.22))
	Ui.icon(self, "pause", b.get_center(), 24, Art.PAPER)
	if main.combo >= 3 and main.combo_t > 0.0:
		var y := b.end.y + 36.0
		var pop: float = 1.0 + 0.3 * maxf(main.combo_t - 1.35, 0.0) / 0.25
		Art.text(self, "COMBO x%d" % main.combo, Vector2(a.end.x, y), int(34 * pop), Art.ORANGE, 2, Art.BOLD, 6)
		var w: float = 144.0 * main.combo_t / 1.6
		draw_rect(Rect2(a.end.x - w, y + 20, w, 4), Art.GOLD)


func _boss_bar() -> void:
	var z: Horde.Z = main.horde.boss
	if z == null or z.dead:
		return
	var r := _route_rect()
	r = Rect2(r.position.x, r.end.y + 12, r.size.x, 52)
	Ui.box(self, r, Color(Art.RED, 0.7))
	Ui.icon(self, "skull", Vector2(r.position.x + 28, r.get_center().y), 28, Art.RED)
	Art.text(self, z.title, Vector2(r.position.x + 56, r.position.y + 16), 20, Art.PAPER)
	Ui.bar(self, Rect2(r.position.x + 56, r.position.y + 30, r.size.x - 72, 12), z.hp / z.hp_max, Art.RED)


func _live(n: String) -> bool:
	var car: Car = main.car
	match n:
		"back": return car.tilt < 0.0
		"lean": return car.tilt > 0.0
		"gas": return car.gas > 0.0
		"brake": return car.brake > 0.0
		"nitro": return car.boosting
		"fire": return car.fire
	return false


func _draw_pad(ci: Control, n: String) -> void:
	if n == "dial":
		_speed(ci)
		return
	var all := rects()
	if not all.has(n):
		return
	var b: Rect2 = all[n]
	var press: float = move_toward(_press_.get(n, 0.0), 1.0 if held.has(n) or _live(n) else 0.0, get_process_delta_time() * 12.0)
	_press_[n] = press
	if n == "gas" or n == "brake":
		_pedal(ci, n, b, press)
	elif n == "nitro" or n == "fire":
		_round(ci, n, b, press)
	else:
		_square(ci, n, b, press)
	if not _touch_seen:
		Ui.key(ci, Vector2(b.get_center().x, b.position.y + 3.0), KEYS[n], 14)


func _hint() -> void:
	if main.distance - main.from_m < 14.0 and Game.runs < 3:
		var a := Ui.area(self)
		Art.text(self, "Hold GAS to drive", Vector2(size.x * 0.5, a.end.y - 178), 28, Art.PAPER, 1, Art.BOLD, 6)
		Art.text(self, "TILT lifts the front or back wheels and flips the car in the air", Vector2(size.x * 0.5, a.end.y - 146), 21, Art.PAPER, 1, Art.TEXT, 6)


## Naam ki chhoti patti button ke neeche wale kinare par
func _tag(ci: Control, c: Vector2, label: String, col := Art.PAPER, fs := 17) -> void:
	var w := Art.width(label, fs) + 16.0
	var r := Rect2(c.x - w * 0.5, c.y - 11.0, w, 22.0)
	Art.panel(ci, r, Color(0.035, 0.032, 0.030, 0.96), Color(1, 1, 1, 0.16), 5, 1)
	Art.text(ci, label, c, fs, col, 1)


## TILT: chaukor lohe ka khol, andar roshan hone wala button
func _square(ci: Control, n: String, b: Rect2, press: float) -> void:
	var col: Color = COLOR[n]
	var k := b.size.x / 128.0
	var beat := 0.0
	if main.flip_t > 0.0:                                          # ulti gaari: yahi do button chamakte hain
		beat = 0.5 + 0.5 * sin(_t * 9.0)
	var lit := maxf(press, beat)
	if lit > 0.0:
		Art.glow(ci, b.get_center(), 112.0 * k, Color(col, 0.38 * lit))
	ci.draw_texture_rect(Ui.skin("bezel"), b, false)
	ci.draw_texture_rect(Ui.skin("lens"), b.grow(-13.0 * k - 1.5 * press), false, Color(0.23, 0.20, 0.15).lerp(col, lit * 0.92))
	var c := b.get_center() + Vector2(0, -4.0 + 1.5 * press)
	Ui.icon(ci, n, c + Vector2(0, 2.0), 66 * k, Color(0, 0, 0, 0.55))
	Ui.icon(ci, n, c, 66 * k, col.lerp(Color(0.10, 0.07, 0.02), lit * 0.95))
	_tag(ci, Vector2(b.get_center().x, b.end.y - 6.0), LABEL[n])


## GAS aur BRAKE: asli pedal jo dabta hai
func _pedal(ci: Control, n: String, b: Rect2, press: float) -> void:
	var col: Color = COLOR[n]
	var k := b.size.x / 128.0
	if press > 0.0:
		Art.glow(ci, b.get_center(), 112.0 * k, Color(col, 0.34 * press))
	ci.draw_texture_rect(Ui.skin("bezel"), b, false)
	Art.glow(ci, b.get_center() + Vector2(0, 8), 62.0 * k, Color(col, 0.20 + 0.65 * press))
	var c := b.get_center() + Vector2(0, -5.0 + 6.0 * press)
	var s := Vector2(108.0, 108.0 * (1.0 - 0.12 * press)) * k
	ci.draw_texture_rect(Ui.skin("pedal_" + n), Rect2(c - s * 0.5 + Vector2(0, 4.0 * (1.0 - press)), s), false, Color(0, 0, 0, 0.45))
	ci.draw_texture_rect(Ui.skin("pedal_" + n), Rect2(c - s * 0.5, s), false, Color(0.92, 0.92, 0.92).lerp(Color.WHITE.lerp(col, 0.30), press))
	_tag(ci, Vector2(b.get_center().x, b.end.y - 6.0), LABEL[n], col.lerp(Color.WHITE, 0.35))


## FIRE aur JET: gol button. JET ke gird bacha hua jet, FIRE ke neeche goliyan
func _round(ci: Control, n: String, b: Rect2, press: float) -> void:
	var car: Car = main.car
	var col: Color = COLOR[n]
	var k := b.size.x / 96.0
	var c := b.get_center()
	var empty := (n == "fire" and car.ammo == 0) or (n == "nitro" and car.nitro <= 0.0)
	if press > 0.0 and not empty:
		Art.glow(ci, c, 92.0 * k, Color(col, 0.45 * press))
	ci.draw_texture_rect(Ui.skin("round"), b, false)
	var face := Color(col.r * 0.44, col.g * 0.44, col.b * 0.44).lerp(col.lerp(Color.WHITE, 0.12), press)
	ci.draw_texture_rect(Ui.skin("rlens"), b.grow(-15.0 * k - press), false, Color(0.26, 0.25, 0.24) if empty else face)
	var ic := "gun" if n == "fire" else n
	Ui.icon(ci, ic, c + Vector2(0, 2), 36 * k, Color(0, 0, 0, 0.55))
	Ui.icon(ci, ic, c, 36 * k, Color(0.5, 0.48, 0.45) if empty else Color(1.0, 0.97, 0.90))
	if n == "nitro":
		ci.draw_arc(c, 42.5 * k, -PI * 0.5, PI * 1.5, 48, Color(0.02, 0.02, 0.02, 0.75), 4.0 * k, true)
		if car.nitro > 0.0:
			ci.draw_arc(c, 42.5 * k, -PI * 0.5, -PI * 0.5 + TAU * car.nitro / car.nitro_max, 48, col.lerp(Color.WHITE, 0.2), 4.0 * k, true)
		_tag(ci, Vector2(c.x, b.end.y - 6.0), LABEL[n], Art.PAPER, 16)
	else:
		_tag(ci, Vector2(c.x, b.end.y - 6.0), str(car.ammo), Art.RED if car.ammo == 0 else Art.GOLD, 16)


## Gol speed meter, sui ke saath
func _speed(ci: Control) -> void:
	var a := Ui.area(self)
	var kmh: float = main.car.vel.length() / Game.M * 3.6
	_needle = lerpf(_needle, kmh, 1.0 - exp(-14.0 * get_process_delta_time()))
	var k := DIAL / 160.0
	var c := Vector2(roundf(size.x * 0.5), a.end.y - DIAL * 0.5 + 4.0)
	ci.draw_texture_rect(Ui.skin("dial"), Rect2(c.x - DIAL * 0.5, c.y - DIAL * 0.5, DIAL, DIAL), false)
	var ang := deg_to_rad(140.0 + 260.0 * clampf(_needle / 200.0, 0.0, 1.03)) + (randf_range(-0.012, 0.012) if main.car.power > 0.5 else 0.0)
	Ui.drums(ci, Vector2(c.x + 25 * k, c.y + 45 * k), kmh, 3, 24.0 * k)
	ci.draw_set_transform(c, ang, Vector2.ONE * k)
	ci.draw_texture_rect(Ui.skin("needle"), Rect2(-13, -5, 72, 10.8), false)
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_texture_rect(Ui.skin("hub"), Rect2(c.x - 11 * k, c.y - 11 * k, 22 * k, 22 * k), false)


func _titles() -> void:
	var big := ""
	var small := ""
	var col := Art.PAPER
	var t := 0.0
	if not _banner.is_empty():
		big = _banner[0]
		small = _banner[1]
		col = _banner[2]
		t = _banner[3] / 3.0
	elif not _zone.is_empty() and mode != "wait":
		big = _zone[0]
		small = "AREA %d OF %d" % [_zone[1] + 1, Areas.LIST.size()]
		t = _zone[2] / 3.2
	else:
		return
	var a := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.82, 1.0, t))
	var slide := (1.0 - smoothstep(0.0, 0.12, t)) * -60.0
	var y := size.y - 118.0 if mode == "wait" else 204.0       # station par neeche, wahan button nahi hote
	var w := maxf(Art.width(big, 56), Art.width(small, 22, Art.TEXT)) + 96.0
	var r := Rect2(roundf(size.x * 0.5 - w * 0.5), y - 46, w, 112)
	draw_polygon(PackedVector2Array([Vector2(r.position.x - 80, r.position.y), Vector2(size.x * 0.5, r.position.y), Vector2(size.x * 0.5, r.end.y), Vector2(r.position.x - 80, r.end.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.62 * a), Color(0, 0, 0, 0.62 * a), Color(0, 0, 0, 0)]))
	draw_polygon(PackedVector2Array([Vector2(size.x * 0.5, r.position.y), Vector2(r.end.x + 80, r.position.y), Vector2(r.end.x + 80, r.end.y), Vector2(size.x * 0.5, r.end.y)]),
		PackedColorArray([Color(0, 0, 0, 0.62 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.62 * a)]))
	Art.text(self, big, Vector2(size.x * 0.5 + slide, y - 4), 56, Color(col, a), 1)
	Art.text(self, small, Vector2(size.x * 0.5 - slide, y + 42), 22, Color(Art.PAPER, a), 1, Art.TEXT)


func _draw_pause() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.02, 0.70))
	var p := _panel_rect(416, 448)
	Ui.box(self, p, Ui.LINE, Color(0.075, 0.068, 0.062, 0.97))
	Art.text(self, "PAUSED", Vector2(size.x * 0.5, p.position.y + 56), 48, Art.PAPER, 1)
	var r := rects()
	Ui.button(self, r.resume, "RESUME", "play", true)
	Ui.button(self, r.retry, "RESTART", "restart")
	Ui.button(self, r.garage, "GARAGE", "garage", false, false, 24)
	Ui.button(self, r.menu, "MENU", "home", false, false, 24)
	Ui.toggle(self, r.sound, "SOUND", not Game.mute, "ON", "OFF")
	Ui.toggle(self, r.rich, "EFFECTS", Game.rich, "HIGH", "LOW")


func _draw_result() -> void:
	var a := clampf(_t * 3.0, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.02, 0.72 * a))
	var p := _result_rect()
	p.position.y += (1.0 - a) * 30.0
	var tone := Art.GREEN if result.win else Art.RED
	Ui.box(self, p, Color(tone, 0.6 * a), Color(0.075, 0.068, 0.062, 0.97 * a))
	var x0 := p.position.x + 32.0
	var x1 := p.end.x - 32.0
	var y := p.position.y + 52.0
	Art.text(self, result.title, Vector2(x0, y), 44, Color(tone, a))
	if result.record or result.car:
		var chip := Rect2(x1 - 128, y - 18, 128, 36)
		Art.panel(self, chip, Color(Art.GOLD, a), Color.TRANSPARENT, 8)
		Art.text(self, "NEW RIDE" if result.car else "NEW BEST", chip.get_center(), 21, Color(Art.INK, a), 1)
	# raasta
	y = p.position.y + 104.0
	var w := x1 - x0
	var u: float = result.at / Game.ROUTE * clampf(_t * 1.6, 0.0, 1.0)
	_track(x0 + 6.0, w - 44.0, y, u, 0.0, Game.checkpoints)
	Art.text(self, "%d m" % int(result.at), Vector2(x0, y + 28), 20, Art.PAPER)
	Art.text(self, "%d m" % int(Game.ROUTE), Vector2(x1, y + 28), 20, Art.DIM, 2)
	# hisab
	y = p.position.y + 176.0
	for i in result.rows.size():
		var row: Array = result.rows[i]
		var ry: float = y + i * 38.0
		if i % 2 == 0:
			Art.panel(self, Rect2(x0 - 12, ry - 19, w + 24, 38), Color(1, 1, 1, 0.035), Color.TRANSPARENT, 6)
		if _t < 0.2 + i * 0.10:
			continue
		Art.text(self, row[0], Vector2(x0, ry), 24, Art.PAPER, 0, Art.TEXT)
		Art.text(self, row[1], Vector2(x0 + w * 0.68, ry), 24, Art.DIM, 2, Art.TEXT)
		Art.text(self, Art.cash(row[2]), Vector2(x1, ry), 26, Art.GOLD if row[2] > 0 else Art.DIM, 2)
	y = p.position.y + 176.0 + 6 * 38.0 - 9.0
	draw_rect(Rect2(x0, y, w, 2), Ui.LINE)
	Art.text(self, "EARNED x2" if result.get("doubled", false) else "EARNED", Vector2(x0, y + 38), 32, Art.PAPER)
	Art.text(self, Art.cash(roundi(result.total * clampf((_t - 0.5) * 1.5, 0.0, 1.0))), Vector2(x1, y + 38), 44, Art.GOLD, 2)
	var r := rects()
	if r.has("double"):
		Ui.button(self, r.double, "DOUBLE MONEY  -  WATCH AD", "play", false, false, 27)
	if r.has("next"):
		Ui.button(self, r.next, "LEVEL %d" % (Game.stage + 2), "play", true)
		Ui.button(self, r.garage, "GARAGE", "", false, false, 24)
		Ui.button(self, r.retry, "AGAIN", "", false, false, 24)
	else:
		Ui.button(self, r.garage, "GARAGE", "garage", true)
		Ui.button(self, r.retry, "DRIVE AGAIN", "restart")
