class_name Road
extends Node2D
## SARAK KI CHEEZEIN: dabbe, drum, petrol, lamp, khambe, board, checkpoint ke gate, aag.

signal pickup(kind: String, pos: Vector2)
signal boom(pos: Vector2, size: float)
signal broke(kind: String, pos: Vector2)


# seedhi khari rehne wali cheezein (dhalan par bhi), aur jin ki likhai ulti nahi honi chahiye
const TALL := ["lamp_post", "board1", "board2", "board3", "lantern", "flood", "radar", "tank", "shelf", "rack", "console", "pine1", "pine2", "deadtree", "tent",
	"buoy", "totem", "idol", "crystal1", "signal4", "popcart", "vending", "speaker", "neonpalm", "oilpump", "signal5", "spike", "hedgehog"]
const OUTSIDE := ["pine1", "pine2", "flood", "radar", "tent", "jet", "board1", "board2", "board3", "lamp_post", "signal4", "neonpalm", "oilpump", "signal5", "heliwreck", "capsule", "jfern"]
const ONE_WAY := ["container1", "container2", "metrocar", "truck", "nose", "vending", "cont_b"]


const STOP := 640.0                  # gate se pump tak (main.gd PUMP)
const FORT := 760.0                  # 5000 m se safe zone ke qile ke beech tak (px)
const PARK := 560.0                  # 5000 m se jahan gaari rukti hai: bare gate ke saamne
const BAY := Rect2(123.6, -232.0, 433.6, 226.0)      # qile ki tasveer mein nayi gaari ka kamra


class Thing:
	var kind := ""
	var pos := Vector2.ZERO
	var gone := false
	var tilt := 0.0


var terrain: Terrain
var fx: Fx
var car: Car
var things: Array[Thing] = []        # takkar wali cheezein
var decor: Array = []                # sirf nazara: [naam, jagah, ulta, size, jhukao, rang]
var lamps: Array = []                # surang ke bulb
var poles: PackedVector2Array = []
var burn := 0.0                      # gaari aag mein hai
var _time := 0.0
var flames: Node2D                   # gaari ke aage wali aag (main.gd isay sab se aage rakhta hai)
var _fires: Array = []
var _add: Node2D
var _seed := 0
var hose := 0.0                      # station par petrol ki nali gaari mein lagi hui (0..1)
var prize: Car                       # safe zone ki bay mein khari gaari
var door := 0.0                      # bay ka shutter: 0 band, 1 poora khula
var _shutter: Node2D


func _init() -> void:
	flames = _make_fire(118.0, 430.0, 26.0, 1.5)       # main.gd isay gaari ke aage lagata hai


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	prize = Car.new()
	prize.show_only = true
	prize.bare = true
	add_child(prize)
	_shutter = Node2D.new()
	_shutter.draw.connect(_draw_shutter)
	add_child(_shutter)
	_add = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = m
	_add.draw.connect(_draw_add)
	add_child(_add)
	_fires = [_make_fire(300.0, 880.0, 6.0, 1.0), _make_fire(196.0, 610.0, 14.0, 1.25)]
	add_child(_fires[0])
	add_child(_fires[1])
	_fires.append(flames)


func setup() -> void:
	things.clear()
	burn = 0.0
	_park_prize()
	if decor.is_empty():
		_dress()
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var m := 90.0
	while m < Game.ROUTE - 90.0:
		var area: Dictionary = Areas.LIST[Areas.at(m)]
		var px := m * Game.M
		if not _busy(m):
			var roll := r.randf()
			if roll < 0.44:
				for k in r.randi_range(1, 3):
					for row in (2 if k > 0 and r.randf() < 0.5 else 1):
						_put("crate", px + k * 47.0, -row * 45.0)
			elif roll < 0.72:
				_put("barrel_toxic" if area.has("under") or r.randf() < 0.25 else "barrel_fire", px, 0.0)
				if r.randf() < 0.5:
					_put("barrel_fire", px + 38.0, 0.0)
			elif roll < 0.86:
				_put("tires", px, 0.0)
			else:
				for k in 3:
					_put("cone", px + k * 62.0, 0.0)
		m += r.randf_range(30, 52)
	# petrol: neeche wale mushkil raaste ka inaam, aur har ilaqe mein ek pul par
	for b: Array in Terrain.BASINS:
		var mid := (float(b[0]) + float(b[1])) * 0.5 * Game.M
		if b.size() > 5:
			_put("can", mid + 160.0, 0.0)
			var d: Array = b[b.size() - 1]
			var x := (float(d[0]) + float(d[1])) * 0.5 * Game.M
			var t := Thing.new()
			t.kind = "can"
			t.pos = Vector2(x, terrain.deck_near(x).y(x))
			things.append(t)
	things.sort_custom(func(p: Thing, q: Thing) -> bool: return p.pos.x < q.pos.x)


func _busy(m: float) -> bool:
	for c: float in Game.CHECKPOINTS:
		if m > c - 14.0 and m < c + 38.0:
			return true
	for r: Array in Terrain.RAMPS:
		if m > r[0] - 3.0 and m < r[0] + (r[1] + r[3]) / Game.M + 2.0:
			return true
	for b: Array in Terrain.BASINS:
		if m > b[0] - 13.0 and m < b[1] + 2.0:
			return true
	for b: Array in Horde.BOSSES:
		if absf(m - b[0]) < 12.0:
			return true
	return m > Terrain.TUNNEL[0] - 6.0 and m < Terrain.TUNNEL[1] + 4.0


func _put(kind: String, x: float, dy: float) -> void:
	var t := Thing.new()
	t.kind = kind
	t.pos = Vector2(x, terrain.height_at(x) + 1.0 + dy)
	t.tilt = terrain.normal_at(x).angle() + PI * 0.5
	things.append(t)


## Nazara ek hi dafa banta hai
func _dress() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var x := -900.0
	while x < minf(Terrain.TUNNEL[0] * 40.0 - 400.0, Terrain.X1 - 900.0):
		if Areas.LIST[Areas.at(x / Game.M)].has("poles") and not _station_near(x):
			poles.append(Vector2(x, terrain.height_at(x) - 17.0))
		x += 640.0
	x = 260.0
	var last := ""
	var turn := 0
	var place := -1
	var signs := 0
	while x < Terrain.X1 - 900.0:
		var z := Areas.at(x / Game.M)
		var area: Dictionary = Areas.LIST[z]
		if z != place:
			place = z
			turn = 0
		var n: String = area.decor[turn % area.decor.size()]      # bari bari: har ilaqe ki har cheez nazar aaye
		var room := Terrain.room_at(x)
		if not room.is_empty() and n in OUTSIDE or area.has("under") and not terrain.in_tunnel(x):
			turn += 1                         # chhat ke neeche darakht, khamba, board nahi; lab ki cheez bahar nahi
			x += 90.0
			continue
		var half: float = absf(Art.BOX[n].position.x)
		if n != last and terrain.water_at(x) == INF and not Terrain.near_door(x, 130.0 + half) and not _gate_near(x) and not (half > 90.0 and _steep(x, half)) and not (n.begins_with("board") and _fork_near(x)):
			var tilt := 0.0 if n in TALL else terrain.normal_at(x).angle() + PI * 0.5
			var back := r.randf_range(12, 19) if half < 90.0 else 7.0
			var flip := r.randf() < 0.5 and not n.begins_with("board") and not n in ONE_WAY
			var tone := Color(0.80, 0.79, 0.80)
			if n.begins_with("wreck"):       # jis taraf pahiya nahi, gaari us taraf baithi hui
				tilt += {"wreck1": -0.13, "wreck2": 0.0, "wreck3": 0.13}[n] * (-1.0 if flip else 1.0)
				back = 4.0
				tone = Color(1.5, 1.4, 1.34)
			var y := terrain.height_at(x)
			if n in TALL:                    # dhalan par jarh hawa mein na rahe
				y = maxf(y, maxf(terrain.height_at(x - half * 0.4), terrain.height_at(x + half * 0.4)))
			decor.append([n, Vector2(x, y - back), flip, r.randf_range(0.86, 1.04), tilt, tone, ("!" if n == "board1" else "?") + area.lines[signs % area.lines.size()] if n.begins_with("board") else ""])
			last = n
			turn += 1
			signs += 1 if n.begins_with("board") else 0
			x += half * 0.8
		x += r.randf_range(230, 480)
	# do raaston ke board
	for b: Array in Terrain.BASINS:
		if b.size() > 5:
			var bx := float(b[0]) * Game.M - 560.0
			var low: String = {"dry": Areas.LIST[Areas.at(b[0])].dry, "water": "WATER", "ice": "ICE LAKE", "fire": "FIRE PIT"}[b[4]]
			decor.append(["board1", Vector2(bx, terrain.height_at(bx) - 14.0), false, 1.1, 0.0, Color.WHITE, low])
	decor.sort_custom(func(p: Array, q: Array) -> bool: return p[1].x < q[1].x)
	x = Terrain.PORTAL_IN + 340.0
	while x < Terrain.PORTAL_OUT - 200.0:
		lamps.append([Vector2(x, Terrain.lid(x) + 24.0), r.randf() < 0.22, Terrain.TUBE.bulbs[0 if x < Terrain.LAB * Game.M else 1], true])
		x += 512.0
	for q: Dictionary in Terrain.ROOMS:       # godaam aur hangar: chhat ki batti tasveer mein bani hui hai
		if q.kind == "shed":
			x = float(q.from) * Game.M + 256.0
			while x < float(q.to) * Game.M:
				lamps.append([Vector2(x, Terrain.BASE - float(q.high) + 9.0), r.randf() < 0.15, q.get("bulb", Color(1.0, 0.76, 0.46)), false])
				x += 512.0
	lamps.sort_custom(func(p: Array, q: Array) -> bool: return p[0].x < q[0].x)


## Do raaston wale board ke paas doosra board nahi
func _fork_near(x: float) -> bool:
	for b: Array in Terrain.BASINS:
		if b.size() > 5 and absf(float(b[0]) * Game.M - 560.0 - x) < 420.0:
			return true
	return false


## Bari cheez dhalan par tairti hui na lage
func _steep(x: float, half: float) -> bool:
	var a := terrain.height_at(x - half)
	var b := terrain.height_at(x + half)
	return absf(a - b) > half * 0.30 or absf(terrain.height_at(x) - (a + b) * 0.5) > 16.0


func _station_near(x: float) -> bool:
	for c: float in Game.CHECKPOINTS:
		if x > (c - 11.0) * Game.M and x < (c + 40.0) * Game.M:
			return true
	return false


func _gate_near(x: float) -> bool:
	if _station_near(x):
		return true
	return x > (Game.ROUTE - 12.0) * Game.M


func step(delta: float) -> void:
	_time += delta
	var inv := Transform2D(car.ang, car.pos).affine_inverse()
	var sp := car.vel.length()
	var plow := Game.plow()
	for t in things:
		if t.pos.x > car.pos.x + 260.0:
			break
		if t.gone or t.pos.x < car.pos.x - 260.0:
			continue
		var solid := t.kind != "can"
		var l := inv * (t.pos + (Vector2(0, -21) if solid else Vector2(0, -16)))
		var pad := 17.0 if solid else 34.0
		if l.x < car.box.position.x - 2.0 - pad or l.x > car.box.end.x - 5.0 + pad or l.y < car.box.position.y - pad or l.y > car.box.end.y - 4.0 + pad * 0.6:
			continue
		if not solid:
			t.gone = true
			pickup.emit(t.kind, t.pos)
		elif t.kind.begins_with("barrel"):
			if sp > 90.0:
				explode(t)
		elif sp > 60.0:
			t.gone = true
			var w: float = {"crate": 0.065, "tires": 0.05, "cone": 0.0}.get(t.kind, 0.05)
			car.bump(w * (1.0 - plow))
			car.hurt((1.5 if t.kind == "crate" else 0.4) * (1.0 - plow), "crate")
			_break(t, car.vel * 0.7)
	# aag ki khaai
	burn = 0.0
	for f: Array in terrain.fires:
		if car.pos.x > f[0] and car.pos.x < f[1] and car.pos.y > terrain.height_at(car.pos.x) - 105.0:
			burn = 1.0
	if burn > 0.0:
		car.hurt(7.0 * delta * (1.0 - plow * 0.45), "fire")
		if randf() < delta * 14.0:
			fx.flame(car.pos + Vector2(randf_range(-90, 90), 20), car.vel * 0.7, randf_range(50, 90), 0.4)
	queue_redraw()
	if prize.visible:
		prize.queue_redraw()
		prize.get_child(0).queue_redraw()
	if _shutter.visible:
		_shutter.queue_redraw()
	_add.queue_redraw()
	for n: Node2D in _fires:
		(n.material as ShaderMaterial).set_shader_parameter("clock", _time * float(n.get_meta("speed")))
		n.queue_redraw()


func _break(t: Thing, v: Vector2) -> void:
	broke.emit(t.kind, t.pos)
	if t.kind == "crate":
		fx.shards(Art.world("crate"), Art.BOX.crate, t.pos + Vector2(0, -22), v, 7)
		fx.dust(t.pos + Vector2(0, -20), v * 0.4, 24.0, 0.4)
	else:
		var tex := Art.world(t.kind)
		fx.part(tex, Rect2(Vector2.ZERO, tex.get_size()), Art.BOX[t.kind], t.pos, v * randf_range(0.7, 1.1) + Vector2(0, randf_range(-420, -200)), 0.0, randf_range(-8, 8), 2.6)


func explode(t: Thing) -> void:
	if t.gone:
		return
	t.gone = true
	fx.shards(Art.world(t.kind), Art.BOX[t.kind], t.pos + Vector2(0, -20), Vector2(0, -420), 5)
	if t.kind == "barrel_toxic":
		fx.blood(t.pos + Vector2(0, -30), Vector2(0, -260), 16, Color("5a9c1e"))
	boom.emit(t.pos + Vector2(0, -22), 1.0)


func blast(at: Vector2, radius: float) -> void:
	for t in things:
		if t.gone or t.kind == "can" or absf(t.pos.x - at.x) > radius:
			continue
		if t.pos.distance_to(at) < radius:
			if t.kind.begins_with("barrel"):
				explode(t)
			else:
				t.gone = true
				_break(t, (t.pos - at) * 3.0 + Vector2(0, -200))


## Bandooq ke raaste mein drum
func barrel_near(from: Vector2, reach: float) -> Thing:
	for t in things:
		if t.pos.x > from.x + reach:
			break
		if not t.gone and t.kind.begins_with("barrel") and t.pos.x > from.x + 190.0 and absf(t.pos.y - from.y) < 300.0:
			return t
	return null


func _seen(x: float, pad: float) -> bool:
	return absf(x - car.pos.x - 180.0) < 1250.0 + pad


# ------------------------------------------------------------- TASVEER
func _draw() -> void:
	var wire := Color("1d1614")
	for i in poles.size():
		if not _seen(poles[i].x, 700.0):
			continue
		if i + 1 < poles.size() and poles[i + 1].x - poles[i].x < 700.0:
			for w: Vector2 in [Vector2(-38, -288), Vector2(46, -284), Vector2(-14, -288)]:
				var pts := PackedVector2Array()
				for k in 11:
					var u := k / 10.0
					pts.append((poles[i] + w).lerp(poles[i + 1] + w, u) + Vector2(0, 200.0 * u * (1.0 - u)))
				draw_polyline(pts, wire, 1.6, true)
		draw_set_transform(poles[i])
		Art.prop(self, "pylon", Color(0.86, 0.85, 0.86))
		draw_set_transform(Vector2.ZERO)
	for d: Array in decor:
		if d[1].x > car.pos.x + 1700.0:
			break
		if not _seen(d[1].x, 200.0):
			continue
		draw_set_transform(d[1], d[4], Vector2(-d[3] if d[2] else d[3], d[3]))
		Art.prop(self, d[0], d[5])
		if d[6] != "":
			_sign(d[6])
	for l: Array in lamps:
		if l[3] and _seen(l[0].x, 60.0):
			draw_set_transform(l[0], sin(_time * 1.3 + l[0].x) * 0.06, Vector2.ONE * 1.4)
			Art.prop(self, "bulb")
	draw_set_transform(Vector2.ZERO)
	for i in Game.CHECKPOINTS.size():
		var x: float = Game.CHECKPOINTS[i] * Game.M
		if _seen(x + STOP, 460.0):
			_station(i, x + STOP)
		if _seen(x, 400.0):
			draw_set_transform(Vector2(x, terrain.height_at(x) - 10.0))
			Art.prop(self, "gate")
			Art.text(self, "CHECKPOINT %d" % (i + 1), Vector2(0, -262), 34, Art.GREEN if i < Game.checkpoints else Art.GOLD, 1)
	var fort := Game.ROUTE * Game.M + FORT
	var near := _seen(fort, 900.0)
	prize.visible = near and door > 0.0
	_shutter.visible = near and door < 1.0
	if near:
		draw_set_transform(Vector2(fort, terrain.height_at(fort) - 9.0))
		draw_texture_rect(Art.world(Game.now.gate), Rect2(-750.0, -576.0, 1500.0, 600.0), false)
		Art.text(self, Game.now.end, Vector2(-200, -330), 62 if str(Game.now.end).length() < 11 else 50, Game.now.ink, 1)
		Art.text(self, "VEHICLE BAY", Vector2(240, -173), 22, Game.now.ink, 1)
		if door > 0.0:                   # gaari ke neeche saaya
			draw_set_transform(Vector2(fort, terrain.height_at(fort) - 9.0) + Vector2(BAY.get_center().x, -3.0), 0.0, Vector2(1.0, 0.12))
			draw_texture_rect(Art.GLOW, Rect2(-160, -100, 320, 200), false, Color(0, 0, 0, 0.9))
	draw_set_transform(Vector2.ZERO)
	for t in things:
		if t.pos.x > car.pos.x + 1700.0:
			break
		if t.gone or not _seen(t.pos.x, 60.0):
			continue
		draw_set_transform(t.pos + Vector2(0, 2), 0.0, Vector2(1.0, 0.2))
		draw_texture_rect(Art.GLOW, Rect2(-34, -26, 68, 52), false, Color(0, 0, 0, 0.6))
		draw_set_transform(t.pos, t.tilt, Vector2.ONE * (1.25 if t.kind == "can" else 1.0))
		Art.prop(self, t.kind)
	draw_set_transform(Vector2.ZERO)


## Safe zone ki bay: pehli dafa shutter band aur andar nayi gaari. Khulne ke baad wahan wo gaari khari hoti hai jo chalayi nahi ja rahi
func _park_prize() -> void:
	var fort := Game.ROUTE * Game.M + FORT
	var fresh := Game.prize_left()
	door = 0.0 if fresh or Game.now.prize < 0 else 1.0             # aakhri level: shutter band, us par LEVEL 6 COMING SOON
	prize.model = maxi(Game.now.prize, 0) if fresh or Game.stage > 0 else 1 - Game.car
	prize.lit = false
	prize.brake = 0.0
	prize.rest()
	prize.position = Vector2(fort + BAY.get_center().x, terrain.height_at(fort) - 9.0 - 45.0)
	_shutter.position = Vector2(fort, terrain.height_at(fort) - 9.0)


func _draw_shutter() -> void:
	var t := Art.world(Game.now.shutter)
	var h := t.get_height() * (1.0 - door)
	_shutter.draw_texture_rect_region(t, Rect2(BAY.position, Vector2(BAY.size.x, BAY.size.y * (1.0 - door))), Rect2(0, t.get_height() - h, t.get_width(), h))
	if Game.now.prize < 0:
		Art.text(_shutter, "LEVEL 6", BAY.get_center() + Vector2(0, -34), 64, Color(1.0, 0.86, 0.46), 1, Art.BOLD, 10)
		Art.text(_shutter, "COMING SOON", BAY.get_center() + Vector2(0, 30), 46, Color(1.0, 0.95, 0.86), 1, Art.BOLD, 10)


## Fuel station: har checkpoint ka apna. Gaari beech mein rukti hai (main.gd PUMP).
func _station(i: int, x: float) -> void:
	var y := terrain.height_at(x) - 13.0
	draw_set_transform(Vector2(x, y))
	draw_texture_rect(Art.world(Game.scene("station", i + 1)), Rect2(-450.0, -496.0, 900.0, 520.0), false)
	var on := Color(1.0, 0.93, 0.80) if fmod(_time, 5.0) > 0.12 else Color(1.0, 0.93, 0.80, 0.45)
	var g: Array = Game.now.signs[i]
	Art.text(self, g[0], g[1], g[2], Color(g[3], on.a), 1, Art.BOLD, 4)
	if Game.stage == 0 and i == 0:
		Art.text(self, "24 H", Vector2(300, -340), 38, Color("ff5a3c"), 1)
	draw_set_transform(Vector2.ZERO)


func _draw_hose(on: Node2D) -> void:
	if hose <= 0.0:
		return
	var a := Vector2(roundf(car.pos.x / 1.0) - 122.0, terrain.height_at(car.pos.x) - 70.0)
	var b: Vector2 = car.pos + (Game.frame(car.model, "hose") as Vector2).rotated(car.ang)
	var pts := PackedVector2Array()
	for k in 13:
		var u := k / 12.0 * hose
		pts.append(a.lerp(b, u) + Vector2(0, 74.0 * u * (1.0 - u)))
	on.draw_polyline(pts, Color(0.03, 0.03, 0.03), 6.0, true)
	on.draw_polyline(pts, Color(0.22, 0.20, 0.19), 2.0, true)


func _sign(low: String) -> void:
	if low[0] in "!?":             # purane board par rang se likha hua
		var two := low.substr(1).split("|")
		for i in two.size():
			var fs := 34
			while Art.width(two[i], fs) > 150.0:
				fs -= 2
			Art.text(self, two[i], Vector2(0, -149.0 + i * 37.0), fs, Color(0.45, 0.07, 0.04, 0.95) if low[0] == "!" else Color(0.93, 0.87, 0.74, 0.92), 1)
		return
	draw_rect(Rect2(-86, -170, 172, 78), Color("1c2326"))
	draw_rect(Rect2(-86, -170, 172, 78), Color("e8b53a"), false, 3.0)
	_arrow(Vector2(-64, -149), -1.0, Art.GREEN)
	Art.text(self, "BRIDGE", Vector2(-42, -149), 27, Art.PAPER)
	_arrow(Vector2(-64, -113), 1.0, Art.RED)
	Art.text(self, low, Vector2(-42, -113), 27, Art.PAPER)


func _arrow(p: Vector2, d: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -1 * d), p + Vector2(11, -1 * d), p + Vector2(0, 13 * d)]), c)
	draw_rect(Rect2(p.x - 4, minf(p.y - 13 * d, p.y), 8, 13), c)


## Khaai mein aag ki do deewarein: bari gaari ke peeche, chhoti gaari ke aage
func _make_fire(tall: float, wide: float, down: float, speed: float) -> Node2D:
	var n := Node2D.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/firewall.gdshader")
	m.set_shader_parameter("sheet", load("res://assets/fx/firewall.webp"))
	n.material = m
	n.draw.connect(_draw_fire.bind(n, tall, wide, down))
	n.set_meta("speed", speed)
	return n


func _draw_fire(n: Node2D, tall: float, wide: float, down: float) -> void:
	for f: Array in terrain.fires:
		var a := maxf(f[0], floorf((car.pos.x - 1400.0) / 40.0) * 40.0)
		var b := minf(f[1], car.pos.x + 1700.0)
		if a >= b:
			continue
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		var col := PackedColorArray()
		var idx := PackedInt32Array()
		var x := a
		while true:
			var k := smoothstep(0.0, 260.0, minf(x - f[0], f[1] - x))       # kinaron par chhoti
			var y := terrain.height_at(x) + down
			pts.append_array([Vector2(x, y - tall * (0.25 + 0.75 * k)), Vector2(x, y)])
			uv.append_array([Vector2(x / wide, 0.0), Vector2(x / wide, 1.0)])
			var c := Color(1, 1, 1, 0.25 + 0.75 * k)
			col.append_array([c, c])
			var i := pts.size()
			if i > 2:
				idx.append_array([i - 4, i - 3, i - 2, i - 3, i - 1, i - 2])
			if x >= b:
				break
			x = minf(x + 40.0, b)
		RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(), idx, pts, col, uv)


func _draw_add() -> void:
	for l: Array in lamps:
		if not _seen(l[0].x, 420.0):
			continue
		var a := 1.0
		if l[1]:                              # kharab bulb jhilmilata hai
			a = 1.0 if sin(_time * 23.0 + l[0].x) + sin(_time * 7.3) > -0.4 else 0.15
		Art.glow(_add, l[0] + Vector2(0, 4), 60.0, Color(l[2], 0.9 * a))
		_add.draw_set_transform(l[0], PI * 0.5, Vector2.ONE)
		_add.draw_texture_rect(Art.BEAM, Rect2(-6, -250, 640, 500), false, Color(l[2], 0.34 * a))
		_add.draw_set_transform(Vector2.ZERO)
	for i in Game.CHECKPOINTS.size():
		var x: float = Game.CHECKPOINTS[i] * Game.M
		if _seen(x, 400.0):
			var y := terrain.height_at(x) - 312.0
			var on := fmod(_time + 0.0, 0.8) < 0.4
			Art.glow(_add, Vector2(x + (-208.0 if on else 208.0), y), 80.0, Color(1.0, 0.3, 0.1, 0.9))
	for f: Array in terrain.fires:            # khaai ki aag ki roshni
		var gx := maxf(f[0], floorf((car.pos.x - 1300.0) / 260.0) * 260.0)
		while gx < minf(f[1], car.pos.x + 1500.0):
			Art.glow(_add, Vector2(gx, terrain.height_at(gx) - 30.0), 250.0, Color(1.0, 0.32, 0.06, 0.22 + 0.04 * sin(_time * 9.0 + gx)))
			gx += 260.0
	for t in things:
		if not t.gone and t.kind == "can" and _seen(t.pos.x, 60.0):
			Art.glow(_add, t.pos + Vector2(0, -18), 52.0 + 6.0 * sin(_time * 5.0), Color(1.0, 0.5, 0.2, 0.42))
