extends Node
## GAME (autoload): paisa, upgrades, qeemat, save. Mushkil badalni ho to sirf yahan ki lists badlein.

const SAVE := "user://save_v2.json"
const OLD_NAME := "Zombie Car Game 2"      # pehla naam: Godot naam ke hisab se save ka folder banata hai
const M := 40.0                      # 40 pixel = 1 meter
const ROUTE := 5000.0                # har level ke raaste ki lambai (meter)
const CHECKPOINTS := [1250.0, 2500.0, 3750.0]
const PARTS := ["engine", "wheels", "fuel", "armor", "gun", "nitro"]
const STEPS := 3                      # har garage mein har hisse ke 3 darje
const LEVELS := 5                     # khelne wale level. LEVEL 6: COMING SOON
## GAARIYAN: har level ki apni.  art = tasveeron ka naam, pull / top / hp = pehli gaari se kitna behtar.
## engine, fuel = Level 1 ke hisson ki jagah (baqi levels ke hisse apni gaari par naap kar bane hain).
## Jo cheez yahan na likhi ho woh FRAME se aati hai: pahiyon ki jagah, dhancha, aag aur jet ki jagah.
const FRAME := {
	"mount": [Vector2(-60, 6), Vector2(62, 6)], "load": [0.5, 0.5], "r": 23.0, "inertia": 4300.0,      # pahiye, har ek par wazan, size, ghoomne ka wazan
	"hull": [Vector2(-104, 8), Vector2(-101, -20), Vector2(-60, -32), Vector2(-26, -51), Vector2(12, -51), Vector2(46, -27), Vector2(98, -16), Vector2(106, 8), Vector2(0, 16)],
	"box": Rect2(-102, -52, 214, 100), "tall": 62.0, "engine": Vector2.ZERO, "fuel": Vector2.ZERO,
	"hood": Vector2(68, -25), "bumper": Vector2(99, 2), "hose": Vector2(-72, -20),
	"jets": [[], [Vector2(-106, 4)], [Vector2(-106, 4)], [Vector2(-119, -32)], [Vector2(-122, -44), Vector2(-122, -25)]],      # har garage ke booster ki aag kahan se
	"flame": [0.0, 0.62, 0.78, 1.15, 1.25], "fires": {}, "cut": -62.0, "blade": 94.0}
const CARS := [
	{"name": "OLD RUSTY", "art": "", "wheel": "wheel1", "pull": 1.0, "top": 1.0, "hp": 1.0,
		"engine": Vector2(-5, 0), "gun": Vector2(0, -57), "lamp": Vector2(99, -7), "tail": Vector2(-101, -8)},
	{"name": "IRON HOUND", "art": "b_", "wheel": "b_wheel", "pull": 1.10, "top": 1.06, "hp": 1.35,
		"engine": Vector2(-5, -5), "fuel": Vector2(0, -9), "gun": Vector2(0, -61), "lamp": Vector2(98, -13), "tail": Vector2(-103, -14),
		"jets2": [[], [Vector2(-125, -19), Vector2(-125, -9)], [Vector2(-126, -14)], [Vector2(-130, -16)], [Vector2(-128, -20), Vector2(-128, -8)]]},
	{"name": "ROAD KING", "art": "c_", "wheel": "c_wheel", "pull": 1.12, "top": 1.04, "hp": 1.70,        # lambi naak wala 6 pahiyon ka truck
		"mount": [Vector2(-104, 10), Vector2(-46, 10), Vector2(100, 10)], "load": [0.2857, 0.2857, 0.4286], "r": 25.0, "inertia": 7600.0,
		"hull": [Vector2(-150, 6), Vector2(-150, -38), Vector2(-40, -92), Vector2(2, -92), Vector2(38, -82), Vector2(62, -42), Vector2(140, -36), Vector2(150, 8), Vector2(0, 18)],
		"box": Rect2(-152, -90, 306, 138), "tall": 100.0, "hood": Vector2(100, -38), "bumper": Vector2(143, 7), "hose": Vector2(-92, -36), "blade": 138.0,
		"fires": {"pipe": Vector2(-37, -108), "engine_smoke": Vector2(98, -44), "cabin_smoke": Vector2(16, -84), "engine": Vector2(96, -36), "engine2": Vector2(118, -30), "cabin": Vector2(26, -62), "tail": Vector2(-88, -38),
		"jets": [[], [Vector2(-167, -18)], [Vector2(-164, -27)], [Vector2(-170, -22)], [Vector2(-169, -24), Vector2(-169, -12)]]},
		"gun": Vector2(2, -94), "lamp": Vector2(134, -24), "tail": Vector2(-150, -17)},
	{"name": "NIGHT VIPER", "art": "d_", "wheel": "d_wheel", "pull": 1.18, "top": 1.12, "hp": 1.60,
		"mount": [Vector2(-62, 8), Vector2(64, 8)], "load": [0.508, 0.492], "r": 22.0, "inertia": 4100.0,
		"hull": [Vector2(-104, 8), Vector2(-102, -20), Vector2(-56, -21), Vector2(-34, -36), Vector2(6, -37), Vector2(42, -17), Vector2(92, -10), Vector2(105, 4), Vector2(0, 13)],
		"box": Rect2(-104, -40, 212, 88), "tall": 48.0, "hood": Vector2(62, -15), "bumper": Vector2(102, 12), "hose": Vector2(-74, -16), "blade": 96.0,
		"fires": {"pipe": Vector2(-104, 8), "engine_smoke": Vector2(62, -20), "cabin_smoke": Vector2(-8, -34), "engine": Vector2(60, -14), "engine2": Vector2(80, -9), "cabin": Vector2(4, -30), "tail": Vector2(-72, -18),
		"jets": [[], [Vector2(-123, -10), Vector2(-123, -2)], [Vector2(-124, -13), Vector2(-124, -2)], [Vector2(-132, -11)], [Vector2(-125, -13), Vector2(-125, -1)]]},
		"gun": Vector2(-5, -47), "lamp": Vector2(92, -5), "tail": Vector2(-103, -13)},
	{"name": "WAR TITAN", "art": "e_", "wheel": "e_wheel", "pull": 1.20, "top": 1.10, "hp": 2.10,       # 8 pahiyon wala fauji truck
		"mount": [Vector2(-104.8, 10), Vector2(-48, 10), Vector2(40.8, 10), Vector2(97.6, 10)], "load": [0.24, 0.24, 0.26, 0.26], "r": 25.0, "inertia": 8200.0,
		"hull": [Vector2(-148, 5), Vector2(-149, -36), Vector2(42, -38), Vector2(50, -67), Vector2(92, -67), Vector2(121, -38), Vector2(146, -10), Vector2(134, 13), Vector2(0, 17)],
		"box": Rect2(-150, -68, 302, 116), "tall": 80.0, "hood": Vector2(-94, -36), "bumper": Vector2(142, 6), "hose": Vector2(-24, -38), "blade": 140.0,
		"fires": {"pipe": Vector2(-148, 4), "engine_smoke": Vector2(-94, -50), "cabin_smoke": Vector2(80, -66), "engine": Vector2(-94, -38), "engine2": Vector2(-70, -36), "cabin": Vector2(88, -56), "tail": Vector2(-24, -40),
		"jets": [[], [Vector2(-169, -22)], [Vector2(-167, -21)], [Vector2(-173, -20)], [Vector2(-166, -20)]]},
		"gun": Vector2(70, -78), "lamp": Vector2(137, -21), "tail": Vector2(-149, -22)},
]
## Har hissa: naam, kaam, aur qeemat mein us ka hissa (0 = sab se sasta, 1 = sab se mehnga). Har garage ke model ke naam level ki file mein hain
const INFO := {
	"engine": {"name": "ENGINE", "text": "Speed and pull", "dear": 1.0},
	"wheels": {"name": "TYRES", "text": "Grip and wheelies", "dear": 0.0},
	"fuel": {"name": "FUEL TANK", "text": "Drive further", "dear": 0.9},
	"armor": {"name": "ARMOUR", "text": "Plow and health", "dear": 0.35},
	"gun": {"name": "ROOF GUN", "text": "Ammo and damage", "dear": 0.55},
	"nitro": {"name": "BOOSTER", "text": "Thrust, even in the air", "dear": 0.7},
}
# har list mein 4 garage, har garage ke 4 number: [khaali gaari, darja 1, 2, 3].  Checkpoint par purana kit utar jata hai,
# yani har garage mein gaari pehle number se shuru hoti hai
const ACCEL := [470.0, 525.0, 585.0, 665.0,   590.0, 670.0, 725.0, 780.0,   700.0, 775.0, 825.0, 870.0,   770.0, 830.0, 880.0, 920.0]          # khinchao
const TOP := [620.0, 680.0, 742.0, 830.0,   740.0, 820.0, 890.0, 960.0,   860.0, 930.0, 1000.0, 1060.0,   940.0, 1010.0, 1070.0, 1120.0]       # raftaar (pixel / second)
const GRIP := [0.85, 0.95, 1.02, 1.10,   1.00, 1.09, 1.18, 1.26,   1.10, 1.20, 1.30, 1.39,   1.18, 1.29, 1.40, 1.50]
const FUEL := [20.0, 30.0, 41.0, 60.0,   36.0, 55.0, 76.0, 99.0,   68.0, 104.0, 140.0, 188.0,   132.0, 202.0, 280.0, 366.0]                   # litre
const HP := [100.0, 130.0, 165.0, 205.0,   150.0, 200.0, 250.0, 300.0,   210.0, 275.0, 340.0, 405.0,   270.0, 350.0, 430.0, 510.0]
const PLOW := [0.0, 0.20, 0.32, 0.44,   0.20, 0.38, 0.50, 0.60,   0.30, 0.48, 0.60, 0.70,   0.38, 0.55, 0.68, 0.78]                           # zombie ki takkar kitni kam lagti hai
const AMMO := [0, 60, 90, 120,   0, 120, 155, 190,   0, 180, 225, 270,   0, 240, 300, 360]
const RATE := [0.0, 3.6, 4.5, 5.5,   0.0, 6.0, 7.2, 8.5,   0.0, 8.5, 10.0, 12.0,   0.0, 11.0, 13.0, 15.0]                                     # goli / second
const DAMAGE := [0.0, 2.0, 2.0, 2.0,   0.0, 2.2, 2.3, 2.4,   0.0, 2.5, 2.6, 2.7,   0.0, 2.8, 3.0, 3.2]
const NITRO := [0.0, 1.6, 2.1, 2.6,   0.0, 2.6, 3.2, 3.8,   0.0, 3.4, 4.1, 4.8,   0.0, 4.2, 5.1, 6.0]                                         # second
const THRUST := [0.0, 600.0, 660.0, 720.0,   0.0, 740.0, 800.0, 850.0,   0.0, 870.0, 940.0, 1000.0,   0.0, 1020.0, 1090.0, 1160.0]
# INAAM. Asal kamai raaste se hai: har level ki file mein "pay" = har meter ke dollar (Level 1 ka pehla hissa: 20 meter = 20 dollar).
# Neeche sab kuch METER mein likha hai: 2 ka matlab 2 meter chalne jitne paise. Is liye har level aur checkpoint par khud barhta hai
const PAY_KILL := {"n": 1.0, "m": 1.0, "f": 4.0, "b": 0.0}
const PAY_CROWD := [1.0, 0.75, 0.6, 0.5]      # aage zombies bohat zyada: kamai phir bhi zyada tar faasle se aaye
const PAY_BOSS := 80.0
const PAY_FLIP := 25.0
const PAY_SPEED := 2.0               # top speed par har second
const PAY_WHEELIE := 5.0             # ek pahiye par har second (ek dafa mein 5 second tak)
const PAY_LAND := 5.0                # hawa ka har second (saaf landing par dugna)
const PAY_CHECKPOINT := 250.0        # sirf pehli dafa
# level poora karne ka inaam = us level ke sab se mehnge hisse ki qeemat, yani agle level ka pehla hissa isi se aa jata hai

var money := 0
var runs := 0
var stage := 0                       # kaun sa level: 0 = LEVEL 1
var open := 1                        # kitne level khul chuke
var now: Dictionary = Level1.DATA    # is level ki file (level1.gd ... level5.gd)
var STATIONS: Array = now.stations   # har checkpoint ka apna station
var KITS: Array = now.kits           # har garage ke apne hisse, apna look
var KIT_COLOR: Array = now.colors
var BURN: Array = now.burn           # har hisse ki sarak par litre / second: aage raasta bhaari, petrol zyada
# is level ka haal (baqi levels ka "saved" mein)
var best := 0.0
var cleared := false
var kits: Array = []                 # har garage ke apne lage hue hisse: kits[garage][hissa] = 0..3
var car := 0                         # chuni hui gaari
var checkpoints := 0                 # kitne checkpoint khul chuke
var start := 0                       # agla run kahan se: 0 = shuru, 1..3 = checkpoint
var saved: Array = []
var level := {}                      # gaari par is waqt lage hisse (0..3), hamesha garage "bay" ke
var bay := 0                         # yeh hisse kis garage ke hain: 0 = shuru wala, 1..3 = checkpoint wale
var cars := 1                        # kitni gaariyan khul chuki (nayi gaari level ke aakhir mein khulti hai)
var mute := false
var rich := true                     # paani ka aks aur garmi ki lehar (kamzor phone par khud band)
var go := ""                         # level badal kar kaun si screen kholni hai (main.gd)


func _init() -> void:
	_strip_all()


func _ready() -> void:
	load_game()


## Doosra level: us ka raasta, zombies, garage aur us ka apna save. Screen ko dobara banana main.gd ka kaam hai
func use(i: int) -> void:
	_store()
	stage = clampi(i, 0, LEVELS - 1)
	_recall()
	_apply()


func _apply() -> void:
	now = Levels.ALL[stage]
	STATIONS = now.stations
	KITS = now.kits
	KIT_COLOR = now.colors
	BURN = now.burn
	if not car in now.cars or car >= cars:
		car = now.car
	Levels.use(now)
	dress()


func _store() -> void:
	while saved.size() < LEVELS:
		saved.append({})
	saved[stage] = {"best": best, "cleared": cleared, "kits": kits, "checkpoints": checkpoints, "start": start, "car": car}


func _recall() -> void:
	var d: Variant = saved[stage] if stage < saved.size() else {}
	if not d is Dictionary:
		d = {}
	best = clampf(float(d.get("best", 0.0)), 0.0, ROUTE)
	cleared = bool(d.get("cleared", false))
	checkpoints = clampi(int(d.get("checkpoints", 0)), 0, CHECKPOINTS.size())
	start = clampi(int(d.get("start", 0)), 0, checkpoints)
	car = clampi(int(d.get("car", Levels.ALL[stage].car)), 0, CARS.size() - 1)
	_strip_all()
	var k: Variant = d.get("kits", [])
	for g in kits.size():
		if k is Array and g < k.size() and k[g] is Dictionary:
			for p: String in PARTS:
				kits[g][p] = clampi(int(k[g].get(p, 0)), 0, STEPS)
	dress()


## Kisi level ka haal (level chunne ki screen ke liye)
func peek(i: int) -> Dictionary:
	_store()
	var d: Dictionary = saved[i]
	return {"best": float(d.get("best", 0.0)), "cleared": bool(d.get("cleared", false)), "checkpoints": int(d.get("checkpoints", 0)), "open": i < open}


## Gaari ka naap: jo CARS mein likha hai, warna FRAME se
static func frame(model: int, what: String) -> Variant:
	return CARS[model].get(what, FRAME[what])


## Level 1 ke hisse do gaariyon par lagte hain, is liye un ki jagah alag. Baqi levels ke hisse apni jagah bane hue hain
func fit(part: String, model: int) -> Vector2:
	return frame(model, part) if stage == 0 and part in ["engine", "fuel"] else Vector2.ZERO


## Station aur garage ki tasveer ka naam: Level 1 mein "station2", Level 3 mein "station32"
func scene(n: String, k: int) -> String:
	if stage == 0:
		return n if k == 0 else n + str(k)
	return "%s%d%d" % [n, stage + 1, k]


## Is level ke aakhir mein nayi gaari abhi mili nahi?
func prize_left() -> bool:
	return now.prize >= 0 and cars <= now.prize


func start_meter() -> float:
	return 0.0 if start == 0 else float(CHECKPOINTS[start - 1])


## Gaari kisi fuel station ke saamne hai?
func at_station(m: float) -> bool:
	for c: float in CHECKPOINTS:
		if m > c - 1.0 and m < c + 30.0:
			return true
	return false


## Meter -> mushkil ka darja (0..3). Ilaqe areas.gd mein hain.
func zone_at(m: float) -> int:
	for i in CHECKPOINTS.size():
		if m < CHECKPOINTS[i]:
			return i
	return CHECKPOINTS.size()


func _strip_all() -> void:
	kits = []
	for i in CHECKPOINTS.size() + 1:
		var k := {}
		for p: String in PARTS:
			k[p] = 0
		kits.append(k)
	dress()


## Gaari par us garage ka samaan lagao jahan se chalna hai. Har garage ka samaan alag: ek ka hissa doosre mein nahi jata
func dress() -> void:
	bay = start
	level = kits[bay]


## Home screen: thori der ke liye kisi aur garage ki poori kit. Save mein kits rehti hain, yeh nahi
func borrow(g: int, step: int) -> void:
	bay = g
	level = {}
	for p: String in PARTS:
		level[p] = step


## Station par purana hissa utra. Us garage ka apna samaan (kits) wahin mehfooz rehta hai
func take_off(part: String) -> void:
	level = level.duplicate()
	level[part] = 0


## Lage hue hisse ka number, list se
func of(list: Array, part: String) -> float:
	return list[bay * (STEPS + 1) + int(level[part])]


func pull() -> float:
	return of(ACCEL, "engine") * CARS[car].pull


func top() -> float:
	return of(TOP, "engine") * CARS[car].top


func health() -> float:
	return of(HP, "armor") * CARS[car].hp


func plow() -> float:
	return of(PLOW, "armor")


## Is meter par har meter ke kitne dollar. Har checkpoint ke baad zyada
func rate(m: float) -> float:
	return now.pay[zone_at(m)]


## Lage hue hisse ka look: 0 = kuch nahi laga, 1 HOME, 2 CITY, 3 METRO, 4 AIRBASE
func kit(part: String) -> int:
	return bay + 1 if level[part] > 0 else 0


## Hisse ki tasveer ka naam: garage aur darja, jaise engine23 (engine, CITY, darja 3). Level 2 se aage level bhi: engine423
func art(part: String) -> String:
	return pic(part, bay, level[part])


func pic(part: String, g: int, step: int) -> String:
	var n := "wheel" if part == "wheels" else part
	return "%s%d%d" % [n, g + 1, step] if stage == 0 else "%s%d%d%d" % [n, stage + 1, g + 1, step]


## Is garage mein agla darja. -1 = MAX
func next(part: String) -> int:
	return -1 if level[part] >= STEPS else int(level[part]) + 1


func cost(part: String) -> int:
	var n := next(part)
	return -1 if n < 0 else price(part, bay, n)


## Hisse ki qeemat: level ka sab se sasta (HOME ke tyres, darja 1) se sab se mehnga (aakhri garage ka engine, darja 3) tak barabar barhti hai
func price(part: String, g: int, step: int) -> int:
	var lo: float = now.price[0]
	var hi: float = now.price[1]
	var last := (CHECKPOINTS.size() + 1) * STEPS - 1 + 0.4
	var v := lerpf(lo, hi, (g * STEPS + step - 1 + 0.4 * float(INFO[part].dear)) / last)
	var snap := 10.0 if v < 1000.0 else (50.0 if v < 10000.0 else (100.0 if v < 50000.0 else 500.0))
	return clampi(roundi(v / snap) * int(snap), int(lo), int(hi))


## Andaza: is garage se gaari kitne meter jayegi (garage ka RANGE meter). Bot ki 32 doron se naapa gaya.
## Kit poori = 1280 m, yani agle checkpoint se zara aage. Engine ya tanki ka ek darja bhi kam ho to raaste mein ruk jati hai
const SHARE := {"engine": [0.88, 0.93, 0.97, 1.0], "wheels": [0.97, 0.985, 0.99, 1.0], "armor": [0.62, 0.90, 0.96, 1.0],
	"gun": [0.93, 0.97, 0.985, 1.0], "nitro": [0.93, 0.97, 0.985, 1.0]}


func reach() -> float:
	var m: float = 1280.0 * pow(of(FUEL, "fuel") / FUEL[bay * (STEPS + 1) + STEPS], now.share[bay])
	for p: String in SHARE:
		m *= SHARE[p][level[p]]
	return m


## Is garage se agle checkpoint (ya aakhir) tak kitne meter
func leg() -> float:
	return (ROUTE if start >= CHECKPOINTS.size() else float(CHECKPOINTS[start])) - start_meter()


func buy(part: String) -> bool:
	var c := cost(part)
	if c < 0 or money < c:
		return false
	money -= c
	level[part] = next(part)
	save_game()
	return true


## Sab levels ki tarraqqi mita do, wapas LEVEL 1
func reset() -> void:
	money = 0
	runs = 0
	open = 1
	cars = 1
	saved = []
	stage = 0
	_recall()
	_apply()
	save_game()


func save_game() -> void:
	_store()
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": 5, "money": money, "runs": runs, "stage": stage, "open": open, "cars": cars, "levels": saved, "mute": mute, "rich": rich}))


func load_game() -> void:
	_read()
	_recall()
	_apply()


func _read() -> void:
	var from := SAVE
	if not FileAccess.file_exists(from):                # naam badla to purani save wahin se utha lo (purani file waisi hi rehti hai)
		from = OS.get_user_data_dir().get_base_dir().path_join(OLD_NAME).path_join(SAVE.get_file())
	if not FileAccess.file_exists(from):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(from))
	if not d is Dictionary:
		return
	money = maxi(int(d.get("money", 0)), 0)
	runs = int(d.get("runs", 0))
	mute = bool(d.get("mute", false))
	rich = bool(d.get("rich", true))
	cars = clampi(int(d.get("cars", 1)), 1, CARS.size())
	if int(d.get("v", 2)) >= 5:
		open = clampi(int(d.get("open", 1)), 1, LEVELS)
		stage = clampi(int(d.get("stage", 0)), 0, open - 1)
		var l: Variant = d.get("levels", [])
		if l is Array:
			saved = l.slice(0, LEVELS)
	else:
		saved = [_old(d)]
		open = 2 if bool(d.get("cleared", false)) else 1       # Level 1 pehle hi poora kiya hua: Level 2 khula
		if open == 2:
			cars = maxi(cars, 2)


## Purana save (sirf Level 1 tha) naye andaaz mein
func _old(d: Dictionary) -> Dictionary:
	var v := int(d.get("v", 2))
	if v >= 4:
		return d
	var got: Variant = d.get("level", {})
	var out := d.duplicate()
	out["kits"] = []
	for g in CHECKPOINTS.size() + 1:
		var k := {}
		for p: String in PARTS:
			var n := 0
			if got is Dictionary and g <= int(d.get("checkpoints", 0)):      # ek hi ginti 0..12 (us se pehle 0..4)
				n = int(got.get(p, 0)) * (1 if v == 3 else STEPS) - g * STEPS
			k[p] = clampi(n, 0, STEPS)
		out.kits.append(k)
	return out
