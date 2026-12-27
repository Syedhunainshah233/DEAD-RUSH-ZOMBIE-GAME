class_name Menu
extends Control
## HOME SCREEN: logo, START, LEVELS, GARAGE, SETTINGS, EXIT, aur level chunne ki screen. Peeche asal duniya mein gaari khud chalti rehti hai (main.gd, SHOTS).

signal start
signal garage
signal level(i: int)                 # level chuna gaya

const W := 392.0
const LOGO := 0.50                   # logo.webp (tools/logo2.py) kitna bara
const SLAM := 0.32                   # logo itne second mein aa kar girta hai
const ITEMS := ["start", "levels", "garage", "settings", "exit"]
const CARDS := 6                     # 5 level aur LEVEL 6: COMING SOON
const NAMES := {"start": ["START", "play"], "levels": ["LEVELS", "flag"], "garage": ["GARAGE", "garage"], "settings": ["SETTINGS", "gear"], "exit": ["EXIT", "exit"]}
const KEYS := [["GAS", "W   or   UP"], ["BRAKE / REVERSE", "S   or   DOWN"], ["TILT BACK", "A   or   LEFT"], ["TILT FORWARD", "D   or   RIGHT"],
	["JET BOOSTER", "SHIFT"], ["FIRE", "SPACE"], ["PAUSE", "ESC"], ["RESTART", "R"]]
const TOUCH := [["GAS and BRAKE", "Right side pedals"], ["TILT", "Left side, lifts the front or back wheels"], ["JET", "Blue button, short burst of speed"],
	["GUN", "Orange button, shoots ahead"], ["PAUSE", "Top right corner"]]
var dialog: Dialog
var settings := false
var levels := false                  # level chunne ki screen khuli hai
var _pick := 0
var _no := 0.0                       # band level dabaya: tala hilta hai
var _peek: Array = []
var _sel := 0
var _over := ""
var _t := 0.0
var dark := 0.0                      # manzar badalte waqt parda (main.gd)
var _kit := ""
var _area := ""
var _tone := Color.WHITE
var _hit := false
var _ready_at := 0.0                 # is waqt se pehle level ke card nahi dabte


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog = Dialog.new()
	add_child(dialog)


func open() -> void:
	visible = true
	settings = false
	levels = false
	dialog.visible = false
	_t = 0.0
	_sel = 0
	_hit = false


## Naya manzar: kaun si kit, kaun sa ilaqa
func scene(kit: String, area: String, tone: Color) -> void:
	_kit = kit
	_area = area
	_tone = tone


func show_levels() -> void:
	levels = true
	settings = false
	_ready_at = _t + 0.35
	_pick = Game.stage
	_peek = []
	for i in Game.LEVELS:
		_peek.append(Game.peek(i))
	Sfx.ui("ui_open", -8.0)


# ------------------------------------------------------------- JAGAH
func rects() -> Dictionary:
	var a := Ui.area(self)
	if settings:
		var p := _panel()
		var w := (p.size.x - 64.0 - Ui.GAP) * 0.5
		var x := p.position.x + 32.0
		var s := {"sound": Rect2(x, p.position.y + 96, w, 72), "rich": Rect2(x + w + Ui.GAP, p.position.y + 96, w, 72),
			"trash": Rect2(x, p.end.y - 96, w, 64), "close": Rect2(x + w + Ui.GAP, p.end.y - 96, w, 64)}
		if _phone():
			s["policy"] = Rect2(x, p.end.y - 176, w, 64)
			s["terms"] = Rect2(x + w + Ui.GAP, p.end.y - 176, w, 64)
			if Ads.has_choices():
				s["choices"] = Rect2(x, p.end.y - 256, w * 2.0 + Ui.GAP, 64)
		return s
	if levels:
		var all := {"close": Rect2(a.end.x - 168.0, a.position.y, 168.0, 56.0)}
		var top := a.position.y + 56.0 + Ui.GAP
		var cw := floorf((a.size.x - Ui.GAP * 2.0) / 3.0)
		var ch := floorf((a.end.y - top - Ui.GAP) / 2.0)
		for i in CARDS:
			all["level%d" % i] = Rect2(a.position.x + (i % 3) * (cw + Ui.GAP), top + (i / 3) * (ch + Ui.GAP), cw, ch)
		return all
	var d := {}
	var x := a.position.x + 40.0
	var y := a.end.y - 24.0 - (88.0 + 2.0 * (64.0 + Ui.GAP))
	var half := (W - Ui.GAP) * 0.5
	d["start"] = Rect2(x, y, W, 88)
	y += 88.0 + Ui.GAP
	d["levels"] = Rect2(x, y, half, 64)
	d["garage"] = Rect2(x + half + Ui.GAP, y, half, 64)
	y += 64.0 + Ui.GAP
	d["settings"] = Rect2(x, y, half, 64)
	d["exit"] = Rect2(x + half + Ui.GAP, y, half, 64)
	return d


func _phone() -> bool:
	return OS.has_feature("mobile") or Ads.fake


func _panel() -> Rect2:
	return Rect2(roundf(size.x * 0.5 - 320), roundf(size.y * 0.5 - 296), 640, 592)


# ------------------------------------------------------------- INPUT
func _input(e: InputEvent) -> void:
	if not visible or dialog.visible or Ads.busy:
		return
	if e is InputEventMouseMotion:
		var was := _over
		_over = _at(e.position)
		if _over != "" and _over != was:
			Sfx.ui("tick", -12.0)
			if _over in ITEMS:
				_sel = ITEMS.find(_over)
			elif _card(_over) >= 0:
				_pick = _card(_over)
	elif e is InputEventScreenTouch and e.pressed:
		var n := _at(e.position)
		if n != "" and not (e.double_tap and _card(n) >= 0):      # LEVELS par double click ka doosra click card na khole
			get_viewport().set_input_as_handled()
			_press(n)
	elif e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		if settings:
			if e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
				_press("close")
			return
		if levels:
			match e.keycode:
				KEY_ESCAPE: _press("close")
				KEY_LEFT, KEY_A: _hop(-1)
				KEY_RIGHT, KEY_D: _hop(1)
				KEY_UP, KEY_W: _hop(-3)
				KEY_DOWN, KEY_S: _hop(3)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _press("level%d" % _pick)
			return
		match e.keycode:
			KEY_LEFT, KEY_A: _move(-1)
			KEY_RIGHT, KEY_D: _move(1)
			KEY_UP, KEY_W: _move(-1)
			KEY_DOWN, KEY_S: _move(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _press(ITEMS[_sel])


func _move(k: int) -> void:
	_sel = wrapi(_sel + k, 0, ITEMS.size())
	Sfx.ui("tick", -8.0)


func _hop(k: int) -> void:
	if _pick + k >= 0 and _pick + k < CARDS:
		_pick += k
		Sfx.ui("tick", -8.0)


func _at(p: Vector2) -> String:
	var all := rects()
	for n: String in all:
		if all[n].has_point(p):
			return n
	return ""


## "level0" .. "level5" = card ka number, baqi sab ("levels" button bhi) = -1
func _card(n: String) -> int:
	var k := n.trim_prefix("level")
	return int(k) if k != n and k.is_valid_int() else -1


func _press(n: String) -> void:
	if _card(n) >= 0:
		if _t < _ready_at:
			return
		_pick = _card(n)
		if _pick < Game.open and _pick < Game.LEVELS:
			Sfx.ui("ui_click", -4.0)
			level.emit(_pick)
		else:
			_no = 1.0
			Sfx.ui("ui_error", -5.0)
		return
	Sfx.ui("ui_click", -4.0)
	match n:
		"start": start.emit()
		"levels": show_levels()
		"garage": garage.emit()
		"settings":
			settings = true
			Sfx.ui("ui_open", -8.0)
		"exit": get_tree().quit()
		"close":
			settings = false
			levels = false
		"sound": Sfx.set_mute(not Game.mute)
		"rich":
			Game.rich = not Game.rich
			Game.save_game()
		"trash": dialog.open()
		"policy": OS.shell_open(Ads.POLICY)
		"terms": OS.shell_open(Ads.TERMS)
		"choices": Ads.show_choices()


## Phone ka BACK button. true = yahin sambhal liya
func back() -> bool:
	if dialog.visible:
		dialog.visible = false
		return true
	if settings or levels:
		settings = false
		levels = false
		return true
	return false


func _process(delta: float) -> void:
	Ads.banner(visible and not settings and not levels and not dialog.visible)      # sirf home page par
	if visible:
		_t += delta
		_no = maxf(_no - delta * 2.5, 0.0)
		if _t > SLAM and not _hit:                     # logo zor se lagta hai
			_hit = true
			Sfx.ui("bosshit", -5.0)
			Sfx.ui("metal", -4.0, 0.8)
		queue_redraw()


# ------------------------------------------------------------- TASVEER
func _draw() -> void:
	var a := Ui.area(self)
	if dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.012, dark))
	# baayen kinara aur neeche halka gehra: gaari saaf nazar aati rahe
	var edge := a.position.x + 40.0 + W
	var ink := Color(0.03, 0.022, 0.02, 0.80)
	var none := Color(ink, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(edge * 0.55, 0), Vector2(edge * 0.55, size.y), Vector2(0, size.y)]), PackedColorArray([ink, Color(ink, 0.62), Color(ink, 0.62), ink]))
	draw_polygon(PackedVector2Array([Vector2(edge * 0.55, 0), Vector2(edge + 200, 0), Vector2(edge + 200, size.y), Vector2(edge * 0.55, size.y)]), PackedColorArray([Color(ink, 0.62), none, none, Color(ink, 0.62)]))
	draw_polygon(PackedVector2Array([Vector2(0, size.y - 190), Vector2(size.x, size.y - 190), size, Vector2(0, size.y)]), PackedColorArray([none, none, Color(ink, 0.72), Color(ink, 0.72)]))
	if settings:
		_draw_settings()
		return
	if levels:
		_draw_levels(a)
		return
	var r := rects()
	_logo(Vector2(r.start.position.x - 16.0, a.position.y))
	for i in ITEMS.size():
		var n: String = ITEMS[i]
		var b: Rect2 = r[n]
		b.position.x -= (1.0 - ease(clampf((_t - 0.30 - 0.08 * i) / 0.35, 0.0, 1.0), 0.3)) * (W + 120.0)      # button baari baari andar
		if i == _sel:
			Art.panel(self, b.grow(5.0), Color.TRANSPARENT, Color(Art.GOLD, 0.45 + 0.30 * sin(_t * 4.0)), 14, 3)
		Ui.button(self, b, NAMES[n][0], NAMES[n][1], n == "start", false, 48 if n == "start" else 26)
	# oopar daayen: abhi kaun si kit dikh rahi hai
	var see := 1.0 - dark
	var top := a.position.y + Ads.banner_space()                 # banner ke neeche
	Art.text(self, _kit, Vector2(a.end.x, top + 24.0), 36, Color(_tone, see), 2, Art.BOLD, 8 if see > 0.9 else 0)
	Art.text(self, _area, Vector2(a.end.x, top + 56.0), 20, Color(Art.PAPER, see), 2, Art.TEXT, 5 if see > 0.9 else 0)
	_journey(Rect2(a.end.x - 600.0, a.end.y - 104.0, 600.0, 104.0))


## Logo oopar se aa kar zor se lagta hai: jhatka, chingariyan, phir theher jata hai
func _logo(at: Vector2) -> void:
	var t: Texture2D = Ui.skin("logo")
	var u := clampf(_t / SLAM, 0.0, 1.0)
	var k := LOGO * lerpf(1.9, 1.0, u * u)
	var jolt := Vector2.ZERO
	var mid := at + t.get_size() * LOGO * 0.5
	if _t > SLAM:
		var s := _t - SLAM
		var z := maxf(1.0 - s / 0.35, 0.0)
		jolt = Vector2(sin(_t * 90.0), cos(_t * 77.0)) * 9.0 * z * z
		if s < 0.7:                                    # takkar ki chingariyan
			for i in 26:
				var dir := Vector2.from_angle(i * 2.399) * Vector2(1.0, 0.55)
				var far := 150.0 + 60.0 * (i % 5) + dir.length() * (420.0 + 90.0 * (i % 3)) * ease(s / 0.7, 0.4)
				var from := mid + dir * far * 0.8 + Vector2(0, 240.0 * s * s)
				draw_line(from, from + dir * 16.0 * (1.0 - s / 0.7), Color(1.0, 0.72, 0.34, 1.0 - s / 0.7), 2.5, true)
	draw_set_transform(mid + jolt, (1.0 - u) * -0.10, Vector2(k, k))
	draw_texture(t, -t.get_size() * 0.5, Color(1, 1, 1, u))
	draw_set_transform(Vector2.ZERO)


## Neeche daayen: 5000 m ka safar, 3 station, ab tak kahan pohanche
func _journey(q: Rect2) -> void:
	Ui.box(self, q)
	var info := [["BEST", "%d m" % int(Game.best)], ["RUNS", str(Game.runs)], ["MONEY", Art.cash(Game.money)]]
	for i in 3:
		var x := q.position.x + 28.0 + (q.size.x - 56.0) * i * 0.5
		var y := q.position.y + 27.0
		var gap := Art.width(info[i][0], 17) + 10.0
		var all := gap + Art.width(info[i][1], 25)
		var from := x - all * 0.5 * i
		Art.text(self, info[i][0], Vector2(from, y), 17, Art.DIM)
		Art.text(self, info[i][1], Vector2(from + gap, y), 25, Art.GOLD if i == 2 else Art.PAPER)
	var l := Rect2(q.position.x + 34.0, q.position.y + 58.0, q.size.x - 68.0, 8.0)
	Art.panel(self, l, Color(0, 0, 0, 0.75), Color(1, 1, 1, 0.18), 4)
	var k := clampf(Game.best / Game.ROUTE, 0.0, 1.0)
	if k > 0.004:
		Art.panel(self, Rect2(l.position, Vector2(maxf(l.size.x * k, 8.0), l.size.y)), Art.GOLD, Color.TRANSPARENT, 4)
	for i in 5:
		var m: float = 0.0 if i == 0 else (Game.ROUTE if i == 4 else float(Game.CHECKPOINTS[i - 1]))
		var c := Vector2(l.position.x + l.size.x * m / Game.ROUTE, l.get_center().y)
		var open_ := i <= Game.checkpoints or i == 4 and Game.cleared
		draw_circle(c, 11.0, Color(0.05, 0.045, 0.04))
		draw_circle(c, 8.0, Game.KIT_COLOR[mini(i, 3)] if open_ else Color(0.36, 0.33, 0.30))
		Art.text(self, Game.now.stops[i], Vector2(c.x, q.position.y + 86.0) if i < 4 else Vector2(q.end.x - 18.0, q.position.y + 86.0), 14, Art.PAPER if open_ else Art.DIM, 1 if i < 4 else 2, Art.TEXT)


func _draw_settings() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.02, 0.45))
	var p := _panel()
	Ui.box(self, p, Ui.LINE, Color(0.075, 0.068, 0.062, 0.98))
	Art.text(self, "SETTINGS", Vector2(p.get_center().x, p.position.y + 50), 44, Art.PAPER, 1)
	var r := rects()
	Ui.toggle(self, r.sound, "SOUND", not Game.mute, "ON", "OFF")
	Ui.toggle(self, r.rich, "EFFECTS", Game.rich, "HIGH", "LOW")
	var y := p.position.y + 200.0
	var list := TOUCH if _phone() else KEYS
	Art.text(self, "CONTROLS" if _phone() else "KEYBOARD", Vector2(p.position.x + 32, y), 20, Art.GOLD)
	y += 32.0
	for i in (3 if r.has("choices") else list.size()):
		var line := Rect2(p.position.x + 32, y + i * 30.0 - 15.0, p.size.x - 64.0, 30.0)
		if i % 2 == 0:
			Art.panel(self, line, Color(1, 1, 1, 0.035), Color.TRANSPARENT, 5)
		Art.text(self, list[i][0], Vector2(line.position.x + 12, line.get_center().y), 20, Art.PAPER, 0, Art.TEXT)
		Art.text(self, list[i][1], Vector2(line.end.x - 12, line.get_center().y), 20, Art.DIM, 2, Art.TEXT)
	if r.has("policy"):
		Ui.button(self, r.policy, "PRIVACY POLICY", "", false, false, 24)
		Ui.button(self, r.terms, "TERMS", "", false, false, 24)
	if r.has("choices"):
		Ui.button(self, r.choices, "AD CHOICES", "", false, false, 24)
	Ui.button(self, r.trash, "ERASE PROGRESS", "trash", false, false, 24)
	Ui.button(self, r.close, "DONE", "check", true)


## Level chunne ki screen: har level ka manzar, gaari, tarraqqi. LEVEL 6 abhi ban raha hai
func _draw_levels(a: Rect2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.02, 0.78))
	var r := rects()
	Art.text(self, "SELECT LEVEL", Vector2(a.position.x, a.position.y + 28.0), 46, Art.PAPER)
	Ui.button(self, r.close, "BACK", "home", false, false, 26)
	for i in CARDS:
		var b: Rect2 = r["level%d" % i]
		var here := i < Game.LEVELS
		var open_ := here and i < Game.open
		var info: Dictionary = Levels.ALL[i] if here else {}
		var tone: Color = info.tone if here else Color(0.75, 0.72, 0.68)
		var jolt := sin(_no * 26.0) * 6.0 * _no if i == _pick and not open_ else 0.0
		b.position.x += jolt
		Ui.box(self, b, Color(tone, 0.9) if open_ else Ui.LINE)
		var pic := b.grow(-7.0)
		var t: Texture2D = Ui.skin("level%d" % (i + 1))
		var k := maxf(pic.size.x / t.get_width(), pic.size.y / t.get_height())
		var src := Vector2(pic.size.x / k, pic.size.y / k)
		draw_texture_rect_region(t, pic, Rect2((t.get_size() - src) * 0.5, src), Color.WHITE if open_ else (Color(0.34, 0.34, 0.36) if here else Color(0.68, 0.68, 0.70)))
		var low := Color(0.02, 0.016, 0.014, 0.92)
		draw_polygon(PackedVector2Array([Vector2(pic.position.x, pic.end.y - 130.0), Vector2(pic.end.x, pic.end.y - 130.0), pic.end, Vector2(pic.position.x, pic.end.y)]), PackedColorArray([Color(low, 0.0), Color(low, 0.0), low, low]))
		if i == _pick:
			Art.panel(self, b.grow(4.0), Color.TRANSPARENT, Color(Art.GOLD, 0.6 + 0.3 * sin(_t * 4.0)), 14, 3)
		var x := pic.position.x + 16.0
		var tag := Rect2(x - 4.0, pic.position.y + 12.0, 112.0, 34.0)
		Art.panel(self, tag, Color(0.04, 0.035, 0.03, 0.86), Color(tone, 0.9 if open_ else 0.35), 7)
		Art.text(self, "LEVEL %d" % (i + 1), tag.get_center(), 23, tone if open_ else Art.DIM, 1)
		if not here:
			Art.text(self, "COMING SOON", pic.get_center() + Vector2(0, 4), 46, Color(1.0, 0.86, 0.46), 1, Art.BOLD, 8)
			Art.text(self, "New land, new ride, new parts", Vector2(pic.get_center().x, pic.end.y - 26.0), 18, Art.DIM, 1, Art.TEXT)
			continue
		Art.text(self, info.name, Vector2(x, pic.end.y - 76.0), 29, Art.PAPER if open_ else Art.DIM, 0, Art.BOLD, 5)
		if not open_:
			Ui.icon(self, "lock", pic.get_center() - Vector2(0, 14), 52, Color(1, 1, 1, 0.85))
			Art.text(self, "CLEAR LEVEL %d FIRST" % i, Vector2(x, pic.end.y - 46.0), 19, Art.DIM, 0, Art.TEXT)
			continue
		var p: Dictionary = _peek[i]
		Art.text(self, Game.CARS[info.cars[-1] if i == 0 and Game.cars > 1 else info.car].name, Vector2(x, pic.end.y - 47.0), 19, tone, 0, Art.TEXT, 4)
		Art.text(self, "CLEARED" if p.cleared else "%d m" % int(p.best), Vector2(pic.end.x - 16.0, pic.end.y - 47.0), 21, Art.GREEN if p.cleared else Art.PAPER, 2, Art.BOLD, 4)
		var l := Rect2(x, pic.end.y - 25.0, pic.size.x - 32.0, 8.0)
		Art.panel(self, l, Color(0, 0, 0, 0.8), Color(1, 1, 1, 0.22), 4)
		var u := 1.0 if p.cleared else clampf(p.best / Game.ROUTE, 0.0, 1.0)
		if u > 0.01:
			Art.panel(self, Rect2(l.position, Vector2(maxf(l.size.x * u, 8.0), 8.0)), Art.GREEN if p.cleared else Art.GOLD, Color.TRANSPARENT, 4)
		for c in 3:
			draw_circle(Vector2(l.position.x + l.size.x * Game.CHECKPOINTS[c] / Game.ROUTE, l.get_center().y), 7.0, Color(0.04, 0.035, 0.03))
			draw_circle(Vector2(l.position.x + l.size.x * Game.CHECKPOINTS[c] / Game.ROUTE, l.get_center().y), 4.5, Art.GOLD if p.checkpoints > c else Color(0.4, 0.37, 0.34))
