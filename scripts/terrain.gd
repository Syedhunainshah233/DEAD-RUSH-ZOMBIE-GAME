class_name Terrain
extends Node2D
## ZAMEEN: 5000 meter ka raasta. Har 8 pixel par ek oonchai, phir sab kuch gol kar diya jata hai,
## is liye kahin bhi seedhi deewar ya kata hua kinara nahi banta.
## DECK = toota hua pul (oopar wala raasta). Neeche paani, sookhi nadi ya aag (neeche wala raasta).

const STEP := 8.0
const X0 := -1600.0
const X1 := 5000.0 * 40.0 + 3200.0
const BASE := 520.0
const FAR := 1.0e7
# is level ka raasta (Terrain.use bharta hai, data level1.gd ... level5.gd mein)
static var TUBE := {}                # surang ki tasveerein aur rang. "open" = surang nahi, sarak oopar charhti hai
static var WADE := 74.0                # paani zyada se zyada kitna gehra (neechi gaari wale level mein kam)
static var DEEP := BASE              # surang ka farsh
static var CEIL := -FAR              # surang ki chhat
static var TUNNEL: Array = [FAR, FAR + 60.0, FAR + 200.0, FAR + 260.0]     # utar shuru, farsh, charhai shuru, bahar (meter)
static var LAB := FAR                # surang yahan se doosri jagah ban jati hai (meter)
const MOUTH := 350.0                 # surang ke munh par farsh se chhat tak
static var PORTAL_IN := FAR * 40.0   # darwaze: jahan chhat zameen ki satah se milti hai
static var PORTAL_OUT := FAR * 40.0
const LIFT := 40.0                   # tasveer "plane" mein farsh neeche se itne px oopar
const TOP := 26.0                    # tasveer mein sarak ka oopar ka kinara, pahiye ki line se itna oopar
const CHUNK := 40
const LAP := 1.2                       # zameen ke do tukron ka jor (pixel)
const ROWS := [-26.0, 0.0, 40.0, 120.0, 250.0, 400.0]
const SHADE := [1.0, 1.0, 0.92, 0.66, 0.32, 0.03]
## Raaste mein bane kamre: gaari in ke andar se guzarti hai. high = farsh se chhat tak (px), wall/roof/post = tasveerein.
## kind: shed = lohe ki imarat, hill = pahaar ke andar, plane = toota hua jahaz
static var ROOMS: Array = []

# ramp: [meter, charhai px, oonchai px, utrai px]
static var RAMPS: Array = []
# khaai: [shuru m, khatam m, gehrai px, kinare ka uchhal px, neeche kya (dry, water, ice, fire), pul: [shuru m, khatam m] ...]
static var BASINS: Array = []


class Deck:
	var x0 := 0.0
	var x1 := 0.0
	var y0 := 0.0                    # do sire ki oonchai
	var y1 := 0.0
	var last := false                # aakhri tukra zameen ki taraf jhukta hai
	var skin := ""                    # "", _hull, _wood, _steel, _snow

	func y(x: float) -> float:
		var u := clampf((x - x0) / (x1 - x0), 0.0, 1.0)
		var h := lerpf(y0, y1, u)
		h += 36.0 * (1.0 - smoothstep(0.0, 190.0, x - x0))
		var e := x1 - x
		if last:
			h += 30.0 * (1.0 - smoothstep(0.0, 260.0, e))
		else:
			h -= 44.0 * pow(1.0 - clampf(e / 300.0, 0.0, 1.0), 2.0)
		return h


## Naye level ka raasta. Purani zameen ki jagah nayi main.gd banata hai
static func use(d: Dictionary) -> void:
	ROOMS = d.rooms
	RAMPS = d.ramps
	BASINS = d.basins
	TUBE = d.tunnel
	WADE = d.get("wade", 74.0)
	TUNNEL = [FAR, FAR + 60.0, FAR + 200.0, FAR + 260.0]
	LAB = FAR
	DEEP = BASE
	CEIL = -FAR
	PORTAL_IN = FAR * Game.M
	PORTAL_OUT = FAR * Game.M
	if TUBE.is_empty():
		return
	TUNNEL = TUBE.m
	DEEP = BASE + float(TUBE.get("deep", 780.0))
	if TUBE.has("open"):
		return
	LAB = TUBE.split
	CEIL = DEEP - 560.0
	PORTAL_IN = _portal(TUNNEL[0], TUNNEL[1])
	PORTAL_OUT = _portal(TUNNEL[3], TUNNEL[2])


static func _portal(a: float, b: float) -> float:
	for i in 40:
		var m := (a + b) * 0.5
		if _floor_line(m) < BASE + MOUTH + 30.0:
			a = m
		else:
			b = m
	return a * Game.M


var heights := PackedFloat32Array()
var arc := PackedFloat32Array()      # raaste ki asal lambai: tasveer dhalan par khinchti nahi
var decks: Array[Deck] = []
var pools: Array = []                # [x0, x1, satah y]
var fires: Array = []                # [x0, x1]
var view_x := 0.0                    # camera
var _chunks := {}
var _index := PackedInt32Array()
var _walls: Array = []               # [node, shuru x, khatam x, tasveer]
var _hills := {}
var _roof: Node2D
var _top: Node2D


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var rows := ROWS.size()
	for c in range(1, CHUNK + 1):
		for r in range(1, rows):
			var a := c * rows + r
			_index.append_array([a, a - 1, a - rows, a - 1, a - rows - 1, a - rows])
	_generate()
	_make_wall()
	_roof = Node2D.new()
	_roof.draw.connect(_draw_roof)
	add_child(_roof)
	_top = Node2D.new()
	_top.draw.connect(_draw_decks)
	add_child(_top)


# ------------------------------------------------------------- SHAKAL
static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## Surang ka utar charhao (surang ke bahar BASE)
static func _floor_line(m: float) -> float:
	return BASE + (DEEP - BASE) * (_ease((m - TUNNEL[0]) / (TUNNEL[1] - TUNNEL[0])) - _ease((m - TUNNEL[2]) / (TUNNEL[3] - TUNNEL[2])))


func _generate() -> void:
	var big := FastNoiseLite.new()
	big.seed = 7
	big.frequency = 0.00042
	big.fractal_octaves = 2
	var small := FastNoiseLite.new()
	small.seed = 8
	small.frequency = 0.0021
	small.fractal_octaves = 2
	var n := int((X1 - X0) / STEP) + 1
	heights.resize(n)
	for i in n:
		var x := X0 + i * STEP
		var m := x / Game.M
		var k := smoothstep(500.0, 5000.0, x) * (0.6 + 0.35 * clampf(m / 2500.0, 0.0, 1.0))
		for c: float in Game.CHECKPOINTS:                            # checkpoint aur us ka fuel station: seedhi zameen
			k *= smoothstep(27.0, 75.0, absf(m - c - 12.0))
		k *= 1.0 - smoothstep(4890.0, 4950.0, m)
		var t := smoothstep(TUNNEL[0] - 40.0, TUNNEL[0], m) * (1.0 - smoothstep(TUNNEL[3], TUNNEL[3] + 40.0, m))
		k *= lerpf(1.0, 0.30, t)
		for q: Dictionary in ROOMS:                                  # kamre ka farsh taqreeban hamwar
			k *= lerpf(0.0 if q.kind == "plane" else 0.10, 1.0, smoothstep(6.0, 60.0, maxf(float(q.from) - m, m - float(q.to))))
		var w := 1.0                                                 # surang ke utar charhao par koi pahari nahi
		for e: Array in [[TUNNEL[0], TUNNEL[1]], [TUNNEL[2], TUNNEL[3]]]:
			w *= smoothstep(0.0, 34.0, maxf(e[0] - m, m - e[1]))
		heights[i] = _floor_line(m) - (big.get_noise_1d(x) * 400.0 + small.get_noise_1d(x) * 70.0) * k * w
	for i in range(1, n):                                            # lambi pahariyan halki: charhai aur utrai ki had
		if absf(_floor_line((X0 + i * STEP) / Game.M) - _floor_line((X0 + (i - 1) * STEP) / Game.M)) < 0.01:
			heights[i] = clampf(heights[i], heights[i - 1] - 0.15 * STEP, heights[i - 1] + 0.22 * STEP)
	for b: Array in BASINS:
		_basin(b)
	for r: Array in RAMPS:
		_ramp(float(r[0]) * Game.M, r[1], r[2], r[3])
	for k in 3:                                                      # sab kinare gol
		_smooth(3)
	arc.resize(n)
	arc[0] = 0.0
	for i in range(1, n):
		arc[i] = arc[i - 1] + Vector2(STEP, heights[i] - heights[i - 1]).length()
	_place()


func _i(x: float) -> int:
	return clampi(int((x - X0) / STEP), 0, heights.size() - 1)


func _ramp(a: float, up: float, h: float, down: float) -> void:
	for i in range(_i(a), _i(a + up + down) + 1):
		var x := X0 + i * STEP - a
		if x < up:
			var u := x / up
			heights[i] -= (u * u * (3.0 - 2.0 * u) * 0.5 + u * u * 0.5) * h
		else:
			heights[i] -= (1.0 - _ease((x - up) / down)) * h


func _basin(b: Array) -> void:
	var a := float(b[0]) * Game.M
	var e := float(b[1]) * Game.M
	var d := float(b[2])
	var lip := float(b[3])
	var ya := heights[_i(a)]
	var ye := heights[_i(e)]
	var fall := (d + lip) * 1.62 + 60.0
	var rise := d * 1.5 / 0.34
	_ramp(a - 380.0, 380.0, lip, 0.001)
	for i in range(_i(a), _i(e) + 1):
		var x := X0 + i * STEP
		var line := lerpf(ya, ye, (x - a) / (e - a))
		var down := _ease((x - a) / fall)
		var up := _ease((e - x) / rise)
		var wave := sin((x - a) * 0.0062) * 13.0 * minf(down, up)
		heights[i] = line - lip * (1.0 - down) + d * minf(down, up) + wave
	if b[4] == "water" or b[4] == "ice":
		pools.append([a, e, 0.0, b[4] == "ice"])
	elif b[4] == "fire":
		fires.append([a + fall * 0.8, e - rise * 0.55])
	for k in range(5, b.size()):
		var s := Deck.new()
		s.x0 = float(b[k][0]) * Game.M
		s.x1 = float(b[k][1]) * Game.M
		s.y0 = lerpf(ya, ye, (s.x0 - a) / (e - a)) - lip * 0.42 - 6.0
		s.y1 = lerpf(ya, ye, (s.x1 - a) / (e - a)) - (lip * 0.42 + 6.0 if k < b.size() - 1 else 22.0)
		s.last = k == b.size() - 1
		s.skin = Areas.LIST[Areas.at(float(b[k][0]))].deck
		decks.append(s)


func _smooth(r: int) -> void:
	var n := heights.size()
	var src := heights.duplicate()
	var w := 1.0 / (2 * r + 1)
	var sum := 0.0
	for i in range(0, 2 * r + 1):
		sum += src[i]
	for i in range(r, n - r - 1):
		heights[i] = sum * w
		sum += src[i + r + 1] - src[i - r]


## Paani aur aag ka asal phailao zameen dekh kar
func _place() -> void:
	for p: Array in pools:
		var y := -INF
		for k in range(_i(p[0]), _i(p[1])):
			y = maxf(y, heights[k])
		y -= WADE                                                    # paani ki gehrai
		p[2] = y
		var i := _i(p[0])
		while heights[i] < y:
			i += 1
		var j := _i(p[1])
		while heights[j] < y:
			j -= 1
		p[0] = X0 + i * STEP
		p[1] = X0 + j * STEP


func height_at(x: float) -> float:
	var f := clampf((x - X0) / STEP, 0.0, heights.size() - 1.001)
	var i := int(f)
	return lerpf(heights[i], heights[i + 1], f - i)


func normal_at(x: float) -> Vector2:
	return Vector2((height_at(x + 9.0) - height_at(x - 9.0)) / 18.0, -1.0).normalized()


## Is x ke gird jo pul ho (pad = kitna aage peeche dekhna hai)
func deck_near(x: float, pad := 0.0) -> Deck:
	for d in decks:
		if d.x0 - pad > x:
			break
		if x <= d.x1 + pad:
			return d
	return null


## Girti hui cheez kis satah par rukegi
func floor_at(p: Vector2) -> float:
	var d := deck_near(p.x)
	if d:
		var y := d.y(p.x)
		if p.y < y + 14.0:
			return y
	return height_at(p.x)


## Is jagah paani kitna gehra hai (0 = sookha) aur satah kahan hai
func water_at(x: float) -> float:
	for p: Array in pools:
		if x > p[0] and x < p[1]:
			return p[2]
	return INF


func in_tunnel(x: float) -> bool:
	return x > PORTAL_IN and x < PORTAL_OUT


static func room_at(x: float) -> Dictionary:
	for q: Dictionary in ROOMS:
		if x > float(q.from) * Game.M + float(q.get("in0", 0.0)) and x < float(q.to) * Game.M - float(q.get("in1", 0.0)):
			return q
	return {}


## Andar kitna andhera: 0 = khula aasman, 1 = surang
func dark(x: float) -> float:
	if in_tunnel(x):
		return TUBE.dark[0 if x < LAB * Game.M else 1]
	return room_at(x).get("dark", 0.0)


## Chhat kahan hai (-INF = khula aasman). Darwaze se pehle ek dhalan: hawa mein aati gaari andar hi jati hai, chhat ke oopar nahi.
func ceil_at(x: float) -> float:
	if x > PORTAL_IN - 1000.0 and x < PORTAL_OUT:
		return lid(x)
	for q: Dictionary in ROOMS:
		var a: float = float(q.from) * Game.M + float(q.get("in0", 0.0))
		if x > a - 1000.0 and x < float(q.to) * Game.M - float(q.get("in1", 0.0)):
			return BASE - float(q.high) - maxf(a - x, 0.0) * 0.8
	return -INF


## Surang ki chhat: beech mein seedhi, dono munh par farsh ke saath saath uthti hai, taake gaari kahin na phanse
static func lid(x: float) -> float:
	if x < PORTAL_IN:
		return BASE + 30.0 - (PORTAL_IN - x) * 0.8
	return minf(CEIL, _floor_line(x / Game.M) - MOUTH)


## Kisi darwaze (surang, kamra) ke paas: wahan sajawat nahi rakhte
static func near_door(x: float, pad: float) -> bool:
	if absf(x - PORTAL_IN) < pad or absf(x - PORTAL_OUT) < pad or absf(x - LAB * Game.M) < pad * 0.6:
		return true
	for q: Dictionary in ROOMS:
		var a: float = float(q.from) * Game.M
		var b: float = float(q.to) * Game.M
		if absf(x - a) < pad or absf(x - b) < pad or (q.kind == "plane" and x > a and x < b):
			return true
	return false


# ------------------------------------------------------------- TASVEER
func _process(_delta: float) -> void:
	if not visible:
		return
	var a := floori((view_x - 1500.0 - X0) / (CHUNK * STEP))
	var b := floori((view_x + 1700.0 - X0) / (CHUNK * STEP))
	for c: int in _chunks.keys():
		if c < a - 2 or c > b + 2:
			_chunks[c].queue_free()
			_chunks.erase(c)
	for c in range(maxi(a, 0), b + 1):
		if not _chunks.has(c) and c * CHUNK < heights.size() - 1:
			_chunks[c] = _build(c)
	for w: Array in _walls:
		var n: MeshInstance2D = w[0]
		n.visible = view_x > float(w[1]) - 1800.0 and view_x < float(w[2]) + 1800.0
		if n.visible:
			n.texture = Art.world(w[3])
			(n.material as ShaderMaterial).set_shader_parameter("cam", view_x)
		else:
			n.texture = null
	_draw_hills()
	_roof.queue_redraw()
	_top.queue_redraw()


func _build(c: int) -> Node2D:
	var holder := Node2D.new()
	holder.position.x = X0 + c * CHUNK * STEP
	add_child(holder)
	move_child(holder, _walls.size())    # deewar ke oopar, chhat aur pul ke neeche
	var x0 := holder.position.x
	var x1 := x0 + CHUNK * STEP
	for z in Areas.LIST.size():
		var start := Areas.edge(z)
		var end := Areas.edge(z + 1)
		if x1 < start - 200.0 or x0 > end + 200.0:
			continue
		holder.add_child(_strip(c, z, start, x0))
	return holder


func _strip(c: int, z: int, start: float, ox: float) -> MeshInstance2D:
	var last := heights.size() - 1
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	for j in CHUNK + 1:
		var i := mini(c * CHUNK + j, last)
		var x := X0 + i * STEP
		var a := 1.0 if z == 0 else smoothstep(start - 200.0, start + 200.0, x)     # naya ilaqa dheere aata hai
		var lap := LAP if j == CHUNK and a > 0.999 else 0.0      # aakhri kinara agle tukre par zara sa charha hua: beech mein barik darar na dikhe
		for r in ROWS.size():
			v.append(Vector2(x - ox + lap, heights[i] + ROWS[r]))
			uv.append(Vector2(arc[i] / 2048.0, (ROWS[r] + TOP) / 426.0))
			col.append(Color(SHADE[r], SHADE[r], SHADE[r], a))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := MeshInstance2D.new()
	m.texture = Art.world("ground_" + str(Areas.LIST[z].ground))
	m.mesh = mesh
	if z == 0 or a_first(z, start, ox):
		m.draw.connect(_fill.bind(m, c, ox))
	return m


## Har tukre ke neeche ka andhera sirf ek dafa bharna hai
func a_first(z: int, start: float, ox: float) -> bool:
	return ox - 200.0 >= start and ox - 200.0 < Areas.edge(z + 1)


func _fill(m: MeshInstance2D, c: int, ox: float) -> void:
	var pts := PackedVector2Array()
	var last := heights.size() - 1
	for j in range(0, CHUNK + 1, 4):
		var i := mini(c * CHUNK + j, last)
		pts.append(Vector2(X0 + i * STEP - ox + (LAP if j == CHUNK else 0.0), heights[i] + 398.0))
	pts.append(Vector2(pts[-1].x, 3200.0))
	pts.append(Vector2(pts[0].x, 3200.0))
	m.draw_colored_polygon(pts, Color(0.012, 0.009, 0.010))


## Deewarein gaari ke peeche, camera se aadhi raftaar par: surang, lab aur har kamra
func _make_wall() -> void:
	var a: float = TUNNEL[0] * Game.M
	var b: float = TUNNEL[3] * Game.M
	var bend := (BASE - 6.0)
	var tunnel: MeshInstance2D = null
	if CEIL > -FAR:
		tunnel = _wall(a, b, bend, DEEP + 620.0 - BASE, TUBE.wall, CEIL - 24.0, TUBE.get("tile", Vector2(2560.0, 900.0)), PORTAL_IN, PORTAL_OUT, TUBE.get("gain", 1.15), TUBE.get("fold", false))
		_wall(LAB * Game.M, b, bend, DEEP + 890.0 - BASE - 560.0, TUBE.wall2, CEIL - 60.0, Vector2(2048.0, 720.0), -INF, PORTAL_OUT, TUBE.get("gain2", 1.2), true)
	for q: Dictionary in ROOMS:
		if q.has("wall"):
			var x0: float = float(q.from) * Game.M
			var x1: float = float(q.to) * Game.M
			var top: float = BASE - float(q.high)
			_wall(x0, x1, top - 30.0, float(q.high) + 330.0, q.wall, top - 40.0, Vector2(2048.0, float(q.high) + 90.0), x0, x1, q.get("gain", 1.12), true)
	if tunnel == null:
		return
	# khule hisse mein deewar ke oopar kankreet ki patti aur lohe ka jangla
	var c := Node2D.new()
	c.position = -tunnel.position
	c.draw.connect(_draw_coping.bind(c))
	tunnel.add_child(c)


func _wall(a: float, b: float, y: float, h: float, pic: String, top: float, tile: Vector2, left: float, right: float, gain: float, fold: bool) -> MeshInstance2D:
	var n := MeshInstance2D.new()
	var q := QuadMesh.new()
	q.size = Vector2(b - a, h)
	n.mesh = q
	n.position = Vector2((a + b) * 0.5, y + h * 0.5)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wall.gdshader")
	m.set_shader_parameter("left", left if left > -INF else -1.0e7)
	m.set_shader_parameter("right", right)
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("gain", gain)
	m.set_shader_parameter("fold", fold)
	n.material = m
	add_child(n)
	_walls.append([n, a, b, pic])
	return n


func _draw_coping(c: Node2D) -> void:
	var t: Texture2D = Art.world(TUBE.roof)
	c.set_meta("pic", t)                      # yeh patti ek hi dafa banti hai: tasveer yaad se na nikle
	var row: float = TUBE.get("cope", 60.0)
	var k := t.get_width() / 1024.0
	for part: Array in [[TUNNEL[0] * 40.0, PORTAL_IN], [PORTAL_OUT, TUNNEL[3] * 40.0]]:
		var x: float = part[0]
		while x < part[1]:                    # jangla
			c.draw_rect(Rect2(x, BASE - 62.0, 5.0, 44.0), Color(0.17, 0.11, 0.085))
			c.draw_rect(Rect2(x, BASE - 62.0, 1.5, 44.0), Color(0.38, 0.24, 0.17))
			x += 92.0
		for y: float in [-62.0, -42.0]:
			c.draw_rect(Rect2(part[0], BASE + y, part[1] - part[0], 4.0), Color(0.20, 0.125, 0.09))
			c.draw_rect(Rect2(part[0], BASE + y, part[1] - part[0], 1.3), Color(0.44, 0.28, 0.19))
		x = part[0]
		while x < part[1]:                    # patti
			var w := minf(1024.0, part[1] - x)
			c.draw_texture_rect_region(t, Rect2(x, BASE - 20.0, w, 30.0), Rect2(0, row * k, w * k, 30.0 * k), Color(1.5, 1.45, 1.4))
			x += 1024.0
		c.draw_rect(Rect2(part[0], BASE - 20.0, part[1] - part[0], 2.5), Color(0.62, 0.60, 0.57, 0.8))
		for i in 4:                           # patti ka saaya
			c.draw_rect(Rect2(part[0], BASE + 10.0, part[1] - part[0], 7.0 + i * 7.0), Color(0, 0, 0, 0.20))


func _draw_roof() -> void:
	for q: Dictionary in ROOMS:
		var a: float = float(q.from) * Game.M
		var b: float = float(q.to) * Game.M
		if view_x > a - 1900.0 and view_x < b + 1900.0:
			_draw_room(q, a, b)
	if view_x < PORTAL_IN - 1800.0 or view_x > PORTAL_OUT + 1800.0:
		return
	# chhat ke oopar ki zameen (thos), us ke neeche chhat ki patti. Munh ke paas chhat farsh ke saath oopar uthti hai
	var t: Texture2D = Art.world(TUBE.roof)
	var x := PORTAL_IN + floorf(maxf(view_x - 1400.0 - PORTAL_IN, 0.0) / 64.0) * 64.0
	while x < minf(view_x + 1400.0, PORTAL_OUT):
		var e := minf(x + 64.0, PORTAL_OUT)
		var ya := lid(x)
		var ye := lid(e)
		_roof.draw_colored_polygon(PackedVector2Array([Vector2(x, BASE - 14.0), Vector2(e, BASE - 14.0), Vector2(e, maxf(ye - 190.0, BASE - 10.0)), Vector2(x, maxf(ya - 190.0, BASE - 10.0))]), Color(0.020, 0.016, 0.017))
		x = e
	for side: Array in [[PORTAL_IN, 1.0, TUBE["in"]], [PORTAL_OUT, -1.0, TUBE.out]]:
		if absf(view_x - side[0]) > 3500.0:
			continue
		var g: Texture2D = Art.world(side[2])
		var k := g.get_width() / 2048.0
		x = 0.0
		while x < 2048.0:                     # oopar wali sarak ki mitti, chhat tak
			var gx: float = side[0] + x if side[1] > 0.0 else side[0] - 2048.0 + x
			var deep := clampf(minf(lid(gx), lid(gx + 64.0)) - 180.0 - BASE + TOP, 44.0, 420.0)
			_roof.draw_texture_rect_region(g, Rect2(gx, BASE - TOP, 64.0, deep), Rect2(x * k, 0, 64.0 * k, deep * k))
			x += 64.0
	x = PORTAL_IN + floorf(maxf(view_x - 1400.0 - PORTAL_IN, 0.0) / 64.0) * 64.0
	while x < minf(view_x + 1400.0, PORTAL_OUT):
		var e := minf(x + 64.0, PORTAL_OUT)
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for q: Array in [[x, false], [e, false], [e, true], [x, true]]:
			var y0 := lid(q[0]) - 240.0
			var y := y0 + 260.0 if q[1] else maxf(y0, BASE - 12.0)
			pts.append(Vector2(q[0], y))
			uv.append(Vector2(fposmod(x - PORTAL_IN, 1024.0) / 1024.0 + (float(q[0]) - x) / 1024.0, (y - y0) / 260.0))
		var tint: Color = TUBE.tint if x > LAB * Game.M else Color.WHITE
		_roof.draw_polygon(pts, PackedColorArray([tint, tint, tint, tint]), uv, t)
		x = e
	var lx := LAB * Game.M                # lab ka bhari darwaza
	if absf(view_x - lx) < 1500.0:
		_roof.draw_texture_rect(Art.world(TUBE.door), Rect2(lx - 60.0, CEIL - 60.0, 120.0, 640.0), false)
	for px: float in [PORTAL_IN, PORTAL_OUT]:     # munh ke dono khambe, farsh tak
		if absf(view_x - px) > 1800.0:
			continue
		var p: Texture2D = Art.world(TUBE.post)
		var h := p.get_height() / 364.0
		var y := height_at(px) + 16.0
		while y > BASE - 14.0:
			var tall := minf(262.0, y - BASE + 14.0)
			_roof.draw_texture_rect_region(p, Rect2(px - 46.0, y - tall, 92.0, tall), Rect2(0, 0 if tall < 262.0 else 60.0 * h, p.get_width(), tall * h))
			y -= tall


func _draw_room(q: Dictionary, a: float, b: float) -> void:
	if q.kind == "plane":
		_roof.draw_texture_rect(Art.world("plane"), Rect2(a, height_at((a + b) * 0.5) - 960.0 + LIFT, 2048.0, 960.0), false)
		return
	var top: float = BASE - float(q.high)
	if q.has("post"):                     # dono sire par khambe
		var p: Texture2D = Art.world(q.post)
		for x: float in [a + 6.0, b - 6.0]:
			var y := height_at(x) + 14.0
			while y > top:
				var h := minf(364.0, y - top + 10.0)
				_roof.draw_texture_rect_region(p, Rect2(x - 50.0, y - h, 100.0, h), Rect2(0, p.get_height() * (1.0 - h / 364.0), p.get_width(), p.get_height() * h / 364.0))
				y -= 364.0
	var t: Texture2D = Art.world(q.roof)
	if q.kind == "hill":                  # ghaar ka munh: khare pathar aur barf
		for side in 2:
			var ex := a if side == 0 else b
			var ground := height_at(ex) + 20.0
			_roof.draw_set_transform(Vector2(ex, ground), -PI * 0.5 if side == 0 else PI * 0.5, Vector2(1.0, 0.62 if side == 0 else 0.62))
			var long := ground - top + 60.0
			var piece := Rect2(0.0, -150.0, long, 230.0) if side == 0 else Rect2(-long, -150.0, long, 230.0)
			_roof.draw_texture_rect_region(t, piece, Rect2(0, 0, long / 1024.0 * t.get_width(), t.get_height()))
			_roof.draw_set_transform(Vector2.ZERO)
	var x := a + floorf(maxf(view_x - 1500.0 - a, 0.0) / 1024.0) * 1024.0
	var low := 76.0 if q.kind == "hill" else 32.0            # pathar deewar ke oopar chadhe rahein, kaali jhirri na ho
	while x < minf(view_x + 1500.0, b):
		var w := minf(1024.0, b - x)
		_roof.draw_texture_rect_region(t, Rect2(x, top + low - 230.0, w, 230.0), Rect2(0, 0, w / 1024.0 * t.get_width(), t.get_height()))
		x += 1024.0


## Pahaar: kamre ki chhat ke oopar chattan ka dhair, usi ilaqe ki mitti ka
func _draw_hills() -> void:
	for i in ROOMS.size():
		var q: Dictionary = ROOMS[i]
		if q.kind != "hill":
			continue
		var a: float = float(q.from) * Game.M
		var b: float = float(q.to) * Game.M
		var close := view_x > a - 1900.0 and view_x < b + 1900.0
		if close and not _hills.has(i):
			_hills[i] = _hill(q, a, b)
			add_child(_hills[i])
			move_child(_hills[i], _roof.get_index())
		elif not close and _hills.has(i):
			_hills[i].queue_free()
			_hills.erase(i)


func _hill(q: Dictionary, a: float, b: float) -> MeshInstance2D:
	var base: float = BASE - float(q.high) + 6.0
	var n := FastNoiseLite.new()
	n.seed = 12
	n.frequency = 0.0032
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var rows := [-26.0, 0.0, 40.0, 120.0, 250.0, 400.0, 2000.0]
	var shade := [1.0, 1.0, 0.92, 0.66, 0.32, 0.05, 0.03]
	var x := a - 26.0
	var along := 0.0
	var last := Vector2.ZERO
	var c := 0
	while x <= b + 26.0:
		var d := minf(x - a, b - x) + 26.0
		var y := base - 34.0 - 560.0 * _ease(minf(d / 620.0, 1.0)) * (0.80 + 0.35 * n.get_noise_1d(x)) - 40.0 * n.get_noise_1d(x * 5.0) * minf(d / 200.0, 1.0)
		if c > 0:
			along += Vector2(x, y).distance_to(last)
		last = Vector2(x, y)
		for r in rows.size():
			var py := minf(y + rows[r], base)
			v.append(Vector2(x, py))
			uv.append(Vector2(along / 2048.0, (minf(py - y, 398.0) + TOP) / 426.0))
			var s: float = shade[r]
			col.append(Color(s, s, s))
		if c > 0:
			for r in range(1, rows.size()):
				var k := c * rows.size() + r
				var m := rows.size()
				idx.append_array([k, k - 1, k - m, k - 1, k - m - 1, k - m])
		c += 1
		x += 16.0
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m2 := MeshInstance2D.new()
	m2.mesh = mesh
	m2.texture = Art.world(q.ground)
	return m2


func _draw_decks() -> void:
	for d in decks:
		if d.x1 < view_x - 1500.0 or d.x0 > view_x + 1500.0:
			continue
		var t: Texture2D = Art.world("deck" + d.skin)
		var torn: Texture2D = Art.world("end" + d.skin if d.skin != "" else "deck_end")
		var pil: Texture2D = Art.world({"": "pillar", "_snow": "pillar_wood", "_wood": "pillar_wood", "_hull": "pillar_steel", "_steel": "pillar_steel"}.get(d.skin, "pillar" + d.skin))
		var n := maxi(int((d.x1 - d.x0) / 460.0), 1)
		for i in n:                      # khambe zameen tak
			var px := lerpf(d.x0, d.x1, (i + 0.5) / n)
			var py := d.y(px) + 22.0
			var h := minf(height_at(px) + 10.0 - py, 356.0)
			if h > 30.0:
				_top.draw_texture_rect_region(pil, Rect2(px - 50.0, py, 100.0, h), Rect2(0, 0, pil.get_width(), pil.get_height() * h / 364.0), Color(0.82, 0.82, 0.86))
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		var low := PackedVector2Array()
		var luv := PackedVector2Array()
		var x := d.x0
		while true:
			var y := d.y(x) + 8.0
			var u := (x - d.x0) / 1024.0
			pts.append(Vector2(x, y - 40.0))
			uv.append(Vector2(u, 0.0))
			low.append(Vector2(x, y + 36.0))
			luv.append(Vector2(u, 1.0))
			if x >= d.x1:
				break
			x = minf(x + 20.0, d.x1)
		for i in pts.size() - 1:
			_top.draw_primitive(PackedVector2Array([pts[i], pts[i + 1], low[i + 1], low[i]]), PackedColorArray([Color.WHITE]),
				PackedVector2Array([uv[i], uv[i + 1], luv[i + 1], luv[i]]), t)
		_top.draw_texture_rect(torn, Rect2(d.x1 - 16.0, d.y(d.x1) - 4.0, 70.0, 58.0), false)
		_top.draw_set_transform(Vector2(d.x0, d.y(d.x0) - 4.0), 0.0, Vector2(-1.0, 1.0))
		_top.draw_texture_rect(torn, Rect2(-16.0, 0.0, 70.0, 58.0), false)
		_top.draw_set_transform(Vector2.ZERO)
