class_name Garage
extends Control
## GARAGE: baayen gaari aur us ki taqat, daayen 6 upgrade, neeche shuru karne ki jagah aur DRIVE.
## Do column, sab kinare ek line mein.

signal drive
signal menu
signal levels                       # level chunne ki screen

const COL_W := 560.0                 # daayan column
const TOP_H := 56.0
const BOTTOM_H := 80.0
var _car: Car
var _t := 0.0
var _pay := 0                         # station par abhi kamaya hua
var _won := false                     # abhi safe zone se nayi gaari mili
var _since := 0.0
var _money := 0.0                     # ginti ke pahiye dheere ghoomte hain
var _reach := 0.0                    # RANGE ki patti dheere charhti hai
var _flash := {}                     # part -> chamak
var dialog: Dialog                   # sab mitane ka sawal (gaari ke oopar)
var _down := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_car = Car.new()
	_car.show_only = true
	_car.rest()
	add_child(_car)
	dialog = Dialog.new()
	add_child(dialog)


func open(pay := 0, won := false) -> void:
	visible = true
	_pay = pay
	_won = won
	_car.model = Game.car
	_since = 0.0
	if pay > 0:                          # paisa ginti ke pahiyon mein aata dikhe
		_money = float(Game.money - pay)
	dialog.visible = false
	_down = ""


# ------------------------------------------------------------- JAGAH
func rects() -> Dictionary:
	var a := Ui.area(self)
	var d := {}
	d["sound"] = Rect2(a.end.x - TOP_H, a.position.y, TOP_H, TOP_H)
	d["trash"] = Rect2(a.end.x - TOP_H * 2.0 - 16.0, a.position.y, TOP_H, TOP_H)
	d["menu"] = Rect2(a.end.x - TOP_H * 3.0 - 32.0, a.position.y, TOP_H, TOP_H)
	var x := a.end.x - COL_W
	d["swap"] = Rect2(x - Ui.PAD - 232.0, a.position.y, 232.0, TOP_H)      # gaari badlo
	var y := a.position.y + TOP_H + Ui.GAP
	var h := floorf((a.end.y - BOTTOM_H - Ui.GAP - y - Ui.GAP * 2.0) / 3.0)
	var w := (COL_W - Ui.GAP) * 0.5
	for i in Game.PARTS.size():
		d[Game.PARTS[i]] = Rect2(x + (i % 2) * (w + Ui.GAP), y + (i / 2) * (h + Ui.GAP), w, h)
	d["drive"] = Rect2(x, a.end.y - BOTTOM_H, COL_W, BOTTOM_H)
	if Ads.live or Ads.fake:             # ad dekh kar paisa
		d["free"] = Rect2(x - Ui.PAD - 232.0, a.position.y + TOP_H + Ui.GAP, 232.0, 76.0)
	var lw := x - Ui.PAD - a.position.x
	var cw := floorf((lw - Ui.GAP * 3.0) / 4.0)
	for i in 4:
		d["start%d" % i] = Rect2(a.position.x + i * (cw + Ui.GAP), a.end.y - BOTTOM_H, cw if i < 3 else lw - (cw + Ui.GAP) * 3.0, BOTTOM_H)
	return d


# ------------------------------------------------------------- INPUT
func _input(e: InputEvent) -> void:
	if not visible or dialog.visible or Ads.busy:
		return
	if e is InputEventScreenTouch:
		if not e.pressed:
			_down = ""
			return
		var all := rects()
		for n: String in all:
			if all[n].has_point(e.position):
				_down = n
				get_viewport().set_input_as_handled()
				_press(n)
				return
	elif e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		if e.keycode == KEY_ESCAPE:
			_press("menu")
		elif e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_press("drive")
		elif e.keycode in [KEY_C, KEY_TAB]:
			_press("swap")
		elif e.keycode >= KEY_1 and e.keycode <= KEY_6:
			_press(Game.PARTS[e.keycode - KEY_1])


func _press(n: String) -> void:
	if n in Game.PARTS:
		if Game.buy(n):
			_flash[n] = 1.0
			Sfx.ui("ui_buy", -2.0)
			Sfx.ui("metal", -10.0)
		else:
			Sfx.ui("ui_error", -5.0)
		return
	if n.begins_with("start"):
		var i := int(n.substr(5))
		if i <= Game.checkpoints:
			Game.start = i
			Game.dress()                  # us garage ka apna samaan gaari par
			_pay = 0
			_won = false
			Game.save_game()
			Sfx.ui("ui_tab", -4.0)
		else:
			Sfx.ui("ui_error", -5.0)
		return
	if n == "swap":
		if Game.stage > 0:                # har level ki apni gaari: yeh button level badalta hai
			Sfx.ui("ui_click", -4.0)
			levels.emit()
			return
		if Game.cars < 2:
			Sfx.ui("ui_error", -5.0)
			return
		Game.car = (Game.car + 1) % 2
		_car.model = Game.car
		_won = false
		Game.save_game()
		Sfx.ui("ui_tab", -4.0)
		Sfx.ui("eng_start", -10.0, 1.0 if Game.car == 0 else 0.86)
		return
	Sfx.ui("ui_click", -4.0)
	match n:
		"free": _free()
		"drive": drive.emit()
		"sound": Sfx.set_mute(not Game.mute)
		"trash": dialog.open()
		"menu": menu.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_since += delta
	_money = lerpf(_money, float(Game.money), 1.0 - exp(-7.0 * delta)) if absf(_money - Game.money) > 0.6 else float(Game.money)
	for p: String in _flash:
		_flash[p] = maxf(_flash[p] - delta * 2.0, 0.0)
	var a := Ui.area(self)
	var lw := a.size.x - COL_W - Ui.PAD
	var s := minf(lw / (_car.box.size.x + 54.0), 2.5) * (0.88 if _won else 1.0)      # nayi gaari ka dabba oopar: gaari zara chhoti
	_car.scale = Vector2(s, s)
	_car.position = Vector2(a.position.x + lw * 0.5 + (4.0 - _car.box.get_center().x - 1.0) * s, _floor_y() - (_car.mount[0].y + _car.rad + 18.0) * s)
	_car.queue_redraw()
	_car.get_child(0).queue_redraw()
	queue_redraw()


## FREE CASH: ek achhe match jitna, is garage ke hisab se
func _gift() -> int:
	return int(snappedf(500.0 * float(Game.now.pay[Game.start]), 50.0))


func _free() -> void:
	if Ads.free_left() > 0.0 or not Ads.can_reward():
		Sfx.ui("ui_error", -5.0)
		return
	if await Ads.reward("rewarded"):
		Ads.free_at = Ads.now()
		Game.money += _gift()
		Game.save_game()
		Sfx.ui("coin", -2.0)


func _free_chip(r: Rect2) -> void:
	var left := Ads.free_left()
	var ok := left <= 0.0 and Ads.can_reward()
	Ui.box(self, r, Color(Art.GREEN, 0.55 + 0.3 * sin(_t * 4.0)) if ok else Ui.LINE)
	Ui.icon(self, "play", Vector2(r.position.x + 36.0, r.get_center().y), 28, Art.GREEN if ok else Art.DIM)
	Art.text(self, "+" + Art.cash(_gift()), Vector2(r.position.x + 62.0, r.position.y + 27.0), 26, Art.GOLD if ok else Art.DIM)
	Art.text(self, "FREE  -  WATCH AN AD" if ok else ("READY IN %d:%02d" % [int(left) / 60, int(left) % 60] if left > 0.0 else "NO AD RIGHT NOW"), Vector2(r.position.x + 62.0, r.position.y + 52.0), 16, Art.GREEN if ok else Art.DIM, 0, Art.TEXT)


func _floor_y() -> float:
	return size.y * 0.655


# ------------------------------------------------------------- TASVEER
func _draw() -> void:
	# garage ki tasveer screen ko poora bharti hai, farsh hamesha gaari ke pahiye par
	var t := Art.world(Game.scene("garage", Game.start))      # har station ka apna garage
	var k := maxf(size.x / 1600.0, size.y / 720.0) * 1.26
	var ts := Vector2(1600, 720) * k
	draw_texture_rect(t, Rect2(Vector2((size.x - ts.x) * 0.5, minf(_floor_y() - 0.70 * ts.y, 0.0)), ts), false)
	var a := Ui.area(self)
	var x := a.end.x - COL_W
	var lw := x - Ui.PAD - a.position.x
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 150), Vector2(0, 150)]), PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.62), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	draw_polygon(PackedVector2Array([Vector2(0, size.y - 260), Vector2(size.x, size.y - 260), size, Vector2(0, size.y)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.78), Color(0, 0, 0, 0.78)]))
	draw_texture_rect(Art.GLOW, Rect2(a.position.x - 260.0, a.position.y - 150.0, 760.0, 360.0), false, Color(0, 0, 0, 0.92))      # naam ke peeche andhera: khirki ki roshni par bhi saaf parha jaye
	# daayan column gehra, taake peeche ki roshni dabbon mein se na jhaanke
	var cx := x - Ui.PAD
	draw_polygon(PackedVector2Array([Vector2(cx - 120, 0), Vector2(cx, 0), Vector2(cx, size.y), Vector2(cx - 120, size.y)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.62), Color(0, 0, 0, 0)]))
	draw_rect(Rect2(cx, 0, size.x - cx, size.y), Color(0, 0, 0, 0.62))
	draw_set_transform(Vector2(_car.position.x, _floor_y()), 0.0, Vector2(1.0, 0.10))
	draw_texture_rect(Art.GLOW, Rect2(-150.0 * _car.scale.x, -300, 300.0 * _car.scale.x, 600), false, Color(0, 0, 0, 1.0))
	draw_set_transform(Vector2.ZERO)
	# oopar ki line
	var ty := a.position.y + TOP_H * 0.5
	Art.text(self, Game.now.home if Game.start == 0 else Game.STATIONS[Game.start - 1], Vector2(a.position.x, ty - 10), 40, Art.PAPER)
	var got := 0
	for p: String in Game.PARTS:
		got += int(Game.level[p])
	var tone: Color = Game.KIT_COLOR[Game.start]
	Art.text(self, "%s  %d / %d" % [Game.KITS[Game.start], got, Game.PARTS.size() * Game.STEPS], Vector2(a.position.x, ty + 23), 21, tone, 0, Art.TEXT, 4)
	Art.text(self, "BEST %d m     RUNS %d" % [int(Game.best), Game.runs], Vector2(a.position.x + 200.0, ty + 23), 18, Art.PAPER, 0, Art.TEXT, 4)
	var r := rects()
	_swap(r.swap)
	Ui.money(self, Rect2(x, a.position.y, r.menu.position.x - 16.0 - x, TOP_H), _money)
	for b: Array in [["menu", "home", Art.PAPER], ["trash", "trash", Art.DIM], ["sound", "mute" if Game.mute else "sound", Art.PAPER]]:
		Ui.patch(self, "bezel", r[b[0]], 46.0, 14.0)
		Ui.patch(self, "lens", (r[b[0]] as Rect2).grow(-7), 40.0, 10.0, Color(0.26, 0.24, 0.22))
		Ui.icon(self, b[1], r[b[0]].get_center(), 26, b[2])
	if _won:                             # safe zone se mili gaari
		var me: Dictionary = Game.CARS[Game.car]
		var n := Rect2(a.position.x, a.position.y + TOP_H + Ui.GAP + 40.0 * (1.0 - smoothstep(0.0, 0.35, _since)), minf(lw, 392.0), 76.0)
		Ui.box(self, n, Color(Art.GOLD, 0.9))
		Ui.icon(self, "ride", Vector2(n.position.x + 40.0, n.get_center().y), 36, Art.GOLD)
		Art.text(self, "NEW CAR: %s" % me.name, Vector2(n.position.x + 72.0, n.position.y + 27.0), 24, Art.GOLD)
		Art.text(self, "Health +%d%%    Pull +%d%%    Speed +%d%%" % [roundi((me.hp - 1.0) * 100.0), roundi((me.pull - 1.0) * 100.0), roundi((me.top - 1.0) * 100.0)], Vector2(n.position.x + 72.0, n.position.y + 53.0), 18, Art.PAPER, 0, Art.TEXT)
	elif _pay > 0:                       # checkpoint: is run ki kamai
		var pw := minf(lw, 392.0)
		var p := Rect2(a.position.x, a.position.y + TOP_H + Ui.GAP + 40.0 * (1.0 - smoothstep(0.0, 0.35, _since)), pw, 76.0)
		Ui.box(self, p, Color(Art.GREEN, 0.8))
		Ui.icon(self, "check", Vector2(p.position.x + 40.0, p.get_center().y), 34, Art.GREEN)
		Art.text(self, "CHECKPOINT %d REACHED" % Game.start, Vector2(p.position.x + 72.0, p.position.y + 27.0), 22, Art.PAPER)
		Art.text(self, "Old parts are off. Fit the %s" % Game.KITS[Game.start], Vector2(p.position.x + 72.0, p.position.y + 52.0), 17, Art.DIM, 0, Art.TEXT)
		Art.text(self, "+" + Art.cash(_pay), Vector2(p.end.x - 22.0, p.get_center().y), 34, Art.GOLD, 2)
	_range(Rect2(a.position.x, a.end.y - BOTTOM_H - Ui.GAP * 2.0 - 64.0 - 46.0, lw, 46.0))
	_stats(Rect2(a.position.x, a.end.y - BOTTOM_H - Ui.GAP - 64.0, lw, 64.0))
	for i in 4:
		_start_chip(i, r["start%d" % i])
	for p: String in Game.PARTS:
		_card(p, r[p])
	if r.has("free"):
		_free_chip(r.free)
	Ui.button(self, r.drive, "DRIVE", "play", true, _down == "drive", 48)


## Level 1: gaari badalne ka button (doosri na mili ho to batata hai kahan milegi). Baqi level: konsa level hai
func _swap(r: Rect2) -> void:
	var have := Game.cars > 1 or Game.stage > 0
	Ui.box(self, r, Color(Art.GOLD, 0.55 + (0.35 * sin(_t * 5.0) if _won else 0.0)) if have else Ui.LINE)
	Ui.icon(self, "ride" if have else "lock", Vector2(r.position.x + 33.0, r.get_center().y), 36 if have else 24, Art.GOLD if have else Art.DIM)
	var c := r.get_center().y
	Art.text(self, Game.CARS[Game.car].name if have else "NEW CAR", Vector2(r.position.x + 60.0, c - 10.0), 22, Art.PAPER if have else Art.DIM)
	var low := "LEVEL %d  -  TAP FOR LEVELS" % (Game.stage + 1) if Game.stage > 0 else ("TAP TO CHANGE CAR" if have else "WAITS AT THE SAFE ZONE")
	Art.text(self, low, Vector2(r.position.x + 60.0, c + 12.0), 14, Art.DIM, 0, Art.TEXT)


## Is haal mein gaari kahan tak jayegi: patti poori = agla checkpoint
func _range(r: Rect2) -> void:
	var leg := Game.leg()
	var x := minf(Game.reach(), leg)
	var full := x >= leg
	Ui.box(self, r, Color(Art.GREEN, 0.8) if full else Ui.LINE)
	var y := r.get_center().y
	var where := "THE " + str(Game.now.end) if Game.start >= Game.CHECKPOINTS.size() else "CHECKPOINT %d" % (Game.start + 1)
	Ui.icon(self, "check" if full else "fuel", Vector2(r.position.x + 28.0, y), 24, Art.GREEN if full else Art.GOLD)
	Art.text(self, "RANGE", Vector2(r.position.x + 48.0, y), 20, Art.PAPER)
	var right := "READY FOR " + where if full else "%d / %d m TO %s" % [roundi(x / 10.0) * 10, int(leg), where]
	Art.text(self, right, Vector2(r.end.x - 18.0, y), 19, Art.GREEN if full else Art.PAPER, 2)
	var b := Rect2(r.position.x + 122.0, y - 8.0, r.size.x - 122.0 - 276.0, 16.0)
	Art.panel(self, b, Color(0, 0, 0, 0.75), Color(1, 1, 1, 0.16), 5)
	_reach = lerpf(_reach, x / leg, 0.12)
	Art.panel(self, Rect2(b.position + Vector2(2, 2), Vector2(maxf((b.size.x - 4.0) * _reach, 8.0), 12.0)), Art.GREEN if full else Game.KIT_COLOR[Game.start], Color.TRANSPARENT, 4)


func _stats(r: Rect2) -> void:
	Ui.box(self, r)
	var l := Game.level
	var list := [["TOP SPEED", "%d km/h" % roundi(Game.top() / Game.M * 3.6)], ["GRIP", "%d%%" % roundi(Game.of(Game.GRIP, "wheels") * 100.0)],
		["TANK", "%d L" % int(Game.of(Game.FUEL, "fuel"))], ["HEALTH", str(roundi(Game.health()))],
		["GUN", "%d /s" % roundi(Game.of(Game.RATE, "gun") * Game.of(Game.DAMAGE, "gun")) if l.gun > 0 else "NONE"], ["JET", "%.1f s" % Game.of(Game.NITRO, "nitro") if l.nitro > 0 else "NONE"]]
	var w := r.size.x / list.size()
	for i in list.size():
		var c := r.position.x + w * (i + 0.5)
		Art.text(self, list[i][0], Vector2(c, r.position.y + 20), 16, Art.DIM, 1)
		Art.text(self, list[i][1], Vector2(c, r.position.y + 44), 23, Art.PAPER, 1)
		if i > 0:
			draw_rect(Rect2(roundf(r.position.x + w * i) - 1, r.position.y + 14, 2, r.size.y - 28), Ui.LINE)


func _start_chip(i: int, r: Rect2) -> void:
	var open_ := i <= Game.checkpoints
	var on := i == Game.start
	Ui.box(self, r, Art.GOLD if on else Ui.LINE, Color(0.26, 0.19, 0.06, 0.94) if on else Ui.BACK)
	var m := 0 if i == 0 else int(Game.CHECKPOINTS[i - 1])
	var c := r.get_center()
	if open_:
		Art.text(self, "START" if i == 0 else "CHECKPOINT %d" % i, c - Vector2(0, 21), 15, Art.GOLD if on else Art.DIM, 1)
		Art.text(self, "%d m" % m, c + Vector2(0, 1), 25, Art.PAPER, 1)
	else:
		Ui.icon(self, "lock", c - Vector2(0, 21), 22, Art.DIM)
		Art.text(self, "%d m" % m, c + Vector2(0, 3), 19, Art.DIM, 1)
	# yahan se har meter ke kitne dollar milte hain
	Art.text(self, "$%s / METRE" % str(Game.now.pay[i]).trim_suffix(".0"), c + Vector2(0, 22), 14, Art.GREEN if open_ else Color(Art.GREEN, 0.55), 1, Art.TEXT)


func _card(p: String, r: Rect2) -> void:
	var c := Game.cost(p)
	var can := c >= 0 and Game.money >= c
	var tone: Color = Game.KIT_COLOR[Game.start]
	var f: float = _flash.get(p, 0.0)
	Ui.box(self, r, Color(Art.GOLD, 0.95) if can else Ui.LINE, Ui.BACK.lerp(Color(1.0, 0.85, 0.5, 1.0), f * 0.6))
	# agle hisse ki tasveer
	var pic := Rect2(r.position + Vector2(15, 15), Vector2(96, r.size.y - 30))
	Ui.patch(self, "slot", pic, 28.0, 12.0)
	Art.glow(self, pic.get_center(), pic.size.x * 0.62, Color(tone.lerp(Color(1.0, 0.86, 0.62), 0.5), 0.24))
	_picture(p, Game.next(p) if c >= 0 else Game.STEPS, pic.grow(-6))
	var x := pic.end.x + 12.0
	var w := r.end.x - 16.0 - x
	Art.text(self, Game.INFO[p].name, Vector2(x, r.position.y + 28), 24, Art.PAPER)
	Art.text(self, Game.now.parts[p][Game.bay], Vector2(x, r.position.y + 51), 16, tone, 0, Art.TEXT)
	var pw := (w - 6.0 * (Game.STEPS - 1)) / Game.STEPS
	for i in Game.STEPS:
		draw_texture_rect(Ui.skin("seg"), Rect2(x + i * (pw + 6.0), r.position.y + 64, pw, 13), false, tone if i < Game.level[p] else Color(0.34, 0.31, 0.28))
	var b := Rect2(x, r.end.y - 15 - 44, w, 44)
	if c < 0:
		Art.panel(self, b, Color(Art.GREEN, 0.16), Color(Art.GREEN, 0.7), 8)
		Art.text(self, "MAX", b.get_center(), 24, Art.GREEN, 1)
	else:
		Ui.button(self, b, Art.cash(c), "" if can else "lock", can, false, 25)


## Lambe hisson ka sirf khaas tukra dikhta hai: armour ka agla blade, jet ki nali
func _picture(p: String, step: int, box: Rect2) -> void:
	var key := Game.pic(p, Game.bay, step)
	var jet := p == "nitro" and Game.bay >= 2 and Game.stage == 0
	var t := Art.car_tex(key)
	var b: Rect2 = CarArt.BOX[key]
	var from := b.position.x
	var to := b.end.x
	if p == "armor":
		from = maxf(from, 94.0 if Game.stage == 0 else float(Game.frame(Game.car, "blade")))
	elif jet:
		to = -72.0
	var px := t.get_width() / b.size.x
	var src := Rect2((from - b.position.x) * px, 0, (to - from) * px, t.get_height())
	if jet:                       # neeche ki bottles nahi, sirf jet
		src.size.y = minf(src.size.y, (-9.0 - b.position.y) * px)
	var k := minf(box.size.x / src.size.x, box.size.y / src.size.y)
	draw_texture_rect_region(t, Rect2(box.get_center() - src.size * k * 0.5, src.size * k), src)
