class_name Art
## Tasveerein, rang aur chhote draw helper. Har screen yahi rang aur likhai istemal karti hai.

const GLOW := preload("res://assets/fx/glow.webp")
const SMOKE := preload("res://assets/fx/smoke.webp")
const FLAME := preload("res://assets/fx/flame.webp")
const BOOM := preload("res://assets/fx/boom.webp")
const SPLASH := preload("res://assets/fx/splash.webp")
const BEAM := preload("res://assets/fx/beam.webp")
const JET := preload("res://assets/fx/jet.webp")
const BOLD := preload("res://assets/font/saira_condensed_800.woff2")
const TEXT := preload("res://assets/font/saira_condensed_600.woff2")

const INK := Color("14110f")
const PAPER := Color("f3e9da")
const DIM := Color("b3a698")
const GOLD := Color("ffc22e")
const RED := Color("ff4b33")
const GREEN := Color("7fd45c")
const BLUE := Color("4cb8ff")
const ORANGE := Color("ff8a2a")

# world ki cheezein: naam -> game mein jagah (0,0 = zameen par beech)
const BOX := {
	"crate": Rect2(-24, -46, 48, 52), "barrel_fire": Rect2(-17, -42, 34, 47), "barrel_toxic": Rect2(-17, -42, 34, 47),
	"barrel_plain": Rect2(-17, -42, 34, 47), "can": Rect2(-15, -32, 30, 36), "cone": Rect2(-12, -32, 24, 36),
	"wreck1": Rect2(-112, -110, 224, 110), "wreck2": Rect2(-112, -110, 224, 110), "wreck3": Rect2(-112, -110, 224, 110),
	"lamp_post": Rect2(-20, -305, 115, 313), "pylon": Rect2(-55, -320, 110, 328), "barrier": Rect2(-55, -38, 110, 43),
	"rubble1": Rect2(-70, -46, 140, 54), "rubble2": Rect2(-70, -46, 140, 54), "tires": Rect2(-40, -38, 80, 44),
	"bulb": Rect2(-13, -20, 26, 26), "gate": Rect2(-245, -325, 490, 333), 
	"board1": Rect2(-98, -178, 196, 184), "board2": Rect2(-98, -178, 196, 184), "board3": Rect2(-98, -178, 196, 184),
	"shrub": Rect2(-38, -34, 76, 38),
	# naye ilaqe (pack3.py)
	"engine_big": Rect2(-84, -111, 167, 119),
	"seats": Rect2(-48, -55, 97, 56),
	"cargo": Rect2(-57, -84, 119, 83),
	"panel": Rect2(-68, -96, 141, 104),
	"nose": Rect2(-166, -149, 331, 157),
	"minecart": Rect2(-44, -72, 89, 76),
	"lantern": Rect2(-4, -140, 40, 140),
	"woodfence": Rect2(-81, -59, 161, 60),
	"ore": Rect2(-58, -39, 136, 45),
	"container1": Rect2(-124, -110, 248, 114),
	"container2": Rect2(-124, -110, 248, 114),
	"boat": Rect2(-124, -150, 252, 154),
	"bollard": Rect2(-20, -36, 79, 40),
	"forklift": Rect2(-46, -104, 132, 107),
	"pallet": Rect2(-41, -75, 81, 78),
	"shelf": Rect2(-115, -292, 230, 294),
	"metrocar": Rect2(-321, -137, 641, 140),
	"tank": Rect2(-44, -182, 88, 186),
	"console": Rect2(-59, -76, 117, 78),
	"rack": Rect2(-31, -130, 61, 133),
	"jet": Rect2(-196, -145, 400, 146),
	"truck": Rect2(-173, -123, 325, 127),
	"sandbags": Rect2(-76, -34, 152, 35),
	"radar": Rect2(-27, -220, 70, 223),
	"flood": Rect2(-28, -288, 56, 289),
	"missiles": Rect2(-72, -60, 151, 62),
	"tent": Rect2(-124, -120, 247, 124),
	"pine1": Rect2(-74, -257, 141, 262),
	"pine2": Rect2(-65, -257, 141, 262),
	"icerock": Rect2(-73, -67, 150, 73),
	"snowcar": Rect2(-116, -49, 232, 85),
	"deadtree": Rect2(-84, -176, 95, 180),
	# Level 2 se 5 (pack4.py)
	"anchor": Rect2(-61, -120, 140, 125),
	"buoy": Rect2(-43, -120, 86, 122),
	"lifeboat": Rect2(-120, -110, 244, 115),
	"cont_a": Rect2(-123, -110, 247, 114),
	"cont_b": Rect2(-123, -110, 284, 114),
	"treasure": Rect2(-66, -74, 126, 79),
	"cannon": Rect2(-56, -58, 138, 62),
	"torpedo": Rect2(-97, -65, 201, 69),
	"valves": Rect2(-80, -105, 160, 106),
	"logpile": Rect2(-72, -102, 144, 107),
	"totem": Rect2(-70, -199, 141, 201),
	"idol": Rect2(-84, -148, 172, 154),
	"crystal1": Rect2(-54, -116, 110, 122),
	"heliwreck": Rect2(-190, -150, 432, 158),
	"ribs": Rect2(-120, -114, 244, 119),
	"jfern": Rect2(-72, -68, 148, 74),
	"lavarock": Rect2(-78, -58, 160, 65),
	"taxi": Rect2(-113, -96, 226, 100),
	"hydrant": Rect2(-22, -55, 43, 57),
	"signal4": Rect2(-11, -255, 122, 256),
	"popcart": Rect2(-48, -117, 110, 120),
	"vending": Rect2(-34, -131, 69, 134),
	"shopcart": Rect2(-44, -66, 84, 68),
	"speaker": Rect2(-34, -140, 69, 142),
	"hospbed": Rect2(-70, -104, 153, 106),
	"acunit": Rect2(-58, -74, 138, 76),
	"neonpalm": Rect2(-52, -184, 123, 186),
	"wagon": Rect2(-127, -106, 254, 111),
	"oilpump": Rect2(-125, -176, 241, 180),
	"raddrums": Rect2(-56, -104, 135, 108),
	"hedgehog": Rect2(-58, -86, 116, 91),
	"shells": Rect2(-46, -86, 171, 88),
	"capsule": Rect2(-64, -114, 207, 121),
	"meteor": Rect2(-82, -91, 162, 98),
	"spike": Rect2(-56, -184, 125, 190),
	"signal5": Rect2(-32, -156, 65, 157),
}
static var _zed: Texture2D
static var _zed_name := ""
static var _world := {}
static var _asked := {}
static var _car := {}
static var _boxes := {}


## Zombies ki tasveer: Level 1 ke 39 alag, baqi levels ke 30 alag. Sirf kaam wali memory mein
static func zed(stage: int) -> Texture2D:
	var n := "zombies" if stage == 0 else "zombies2"
	if _zed_name != n:
		_zed_name = n
		_zed = load("res://assets/art/%s.png" % n)
	return _zed


static func world(n: String) -> Texture2D:
	if not _world.has(n):
		var f := "res://assets/world/%s.webp" % n
		_world[n] = ResourceLoader.load_threaded_get(f) if _asked.erase(n) else load(f)
	return _world[n]


## Doosre dhaage par load shuru: jab zaroorat pare tab tak tayyar, khel nahi atakta
static func ask(n: String) -> void:
	if _world.has(n) or _asked.has(n):
		return
	_asked[n] = true
	ResourceLoader.load_threaded_request("res://assets/world/%s.webp" % n)


## Khel band hote waqt: doosra dhaaga apna kaam poora kare, warna band hote hue khel girta hai
static func finish() -> void:
	for n: String in _asked.keys():
		ResourceLoader.load_threaded_get("res://assets/world/%s.webp" % n)
	_asked.clear()


## Jo asked tasveerein aa chuki hain unhein rakho, jo bhaari cheez kaam ki nahi rahi usay chhor do
static func trim(keep: Dictionary, heavy: Array) -> void:
	for n: String in _asked.keys():
		var f := "res://assets/world/%s.webp" % n
		if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_LOADED:
			_world[n] = ResourceLoader.load_threaded_get(f)
			_asked.erase(n)
	for n: String in _world.keys():
		if not keep.has(n):
			for h: String in heavy:
				if n.begins_with(h):
					_world.erase(n)
					break


static func car_tex(n: String) -> Texture2D:
	if not _car.has(n):
		_car[n] = load("res://assets/art/car/%s.png" % n)
	return _car[n]


static func car(ci: CanvasItem, n: String, tint := Color.WHITE, off := Vector2.ZERO) -> void:
	var b: Rect2 = CarArt.BOX[n]
	ci.draw_texture_rect(car_tex(n), Rect2(b.position + off, b.size), false, tint)


static func prop(ci: CanvasItem, n: String, tint := Color.WHITE) -> void:
	ci.draw_texture_rect(world(n), BOX[n], false, tint)


## Flipbook ka ek khana
static func frame(ci: CanvasItem, t: Texture2D, cols: int, i: int, r: Rect2, tint := Color.WHITE) -> void:
	var s := t.get_width() / float(cols)
	ci.draw_texture_rect_region(t, r, Rect2((i % cols) * s + 0.5, (i / cols) * s + 0.5, s - 1.0, s - 1.0), tint)


static func glow(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	ci.draw_texture_rect(GLOW, Rect2(p.x - r, p.y - r, r * 2.0, r * 2.0), false, col)


static func width(s: String, size: int, font: Font = BOLD) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## p.y = likhai ke bare huroof ka BEECH, taake har dabbe mein likhai bilkul darmiyan aaye.
## align: 0 baayan, 1 beech, 2 daayan
static func text(ci: CanvasItem, s: String, p: Vector2, size: int, col := PAPER, align := 0, font: Font = BOLD, outline := 0) -> void:
	p.x = roundf(p.x - width(s, size, font) * 0.5 * align)
	p.y = roundf(p.y + size * CAP)
	if outline > 0:
		ci.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(INK, col.a * 0.9))
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


const CAP := 0.355                   # bare harf ki aadhi oonchai (Saira Condensed)


static func panel(ci: CanvasItem, r: Rect2, col: Color, border := Color.TRANSPARENT, radius := 8, line := 2) -> void:
	var key := [col.to_rgba32(), border.to_rgba32(), radius, line]
	var s: StyleBoxFlat = _boxes.get(key)
	if s == null:
		if _boxes.size() > 240:
			_boxes.clear()
		s = StyleBoxFlat.new()
		s.bg_color = col
		s.set_corner_radius_all(radius)
		s.border_color = border
		s.set_border_width_all(line if border.a > 0.0 else 0)
		s.anti_aliasing = true
		_boxes[key] = s
	ci.draw_style_box(s, r)


static func cash(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-$" if n < 0 else "$") + s + out
