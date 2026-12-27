extends Node2D
## GAME KA FLOW:  MENU -> (GARAGE) -> RUN -> NATEEJA -> GARAGE ya dobara RUN

enum {GARAGE, RUN, OVER, MENU, STATION, SAFE}
const START := 160.0
const PUMP := 640.0                  # checkpoint ke gate se itna aage fuel station ka pump (px)
const GUN_REACH := 780.0
const STOP_WAIT := 5.0               # gaari ruk jaye to itne second baad khud nateeja (screen par kuch nahi aata)
const SHOT_LEN := 11.0               # home screen: har manzar itne second
const OFF_ORDER := ["gun", "engine", "nitro", "armor", "fuel", "wheels"]      # station par purane hisse isi tarteeb se utarte hain
const PUMP_TIME := 2.5               # tanki bharne mein itne second
const FUEL_WAIT := 2.0               # fuel khatam ho AUR gaari poori tarah ruk jaye, us ke itne second baad nateeja
const STILL := 4.0                   # poori tarah ruki hui: itne px (10 cm) se zyada na hile
const FLIP_WAIT := 4.0               # ulat jaye to itne second baad nateeja

var state := MENU
var paused := false
var terrain: Terrain
var road: Road
var horde: Horde
var car: Car
var fx: Fx
var water: Water
var cam: Camera2D
var back: Background
var front: Background
var hud: Hud
var garage: Garage
var menu: Menu
var _shot := 0                       # home screen ka manzar
var _shot_t := 0.0
var _demo_t := 0.0                   # menu ke peeche ki gaari kab se phansi hai
# is run ka hisab
var from_m := 0.0                    # kahan se shuru kiya
var distance := 0.0                  # meter, raaste ke shuru se
var kills := 0
var cash := 0
var earned := {}                     # hissa -> paisa
var count := {}                      # hissa -> ginti
var combo := 0
var combo_t := 0.0
var _tip := 0.0                      # is lamhe ke zombies ka paisa
var _tip_t := 0.0
var _tip_at := Vector2.ZERO
var stop_t := 0.0
var flip_t := 0.0
var fuel_t := 0.0
var _rest_at := Vector2.ZERO           # fuel khatam hone par gaari yahan aakhri dafa hili thi
var _rest_ang := 0.0
var next_check := 0
var _speed_t := 0.0
var _wheelie := 0.0
var _nose := false
var _shake := 0.0
var _slow := 0.0
var _stop := 0.0
var _gun_t := 0.0
var _spool := 0.0
var _late := 0.0
var _result := {}
var _booms: Array = []
var _tracers: Array = []
var _shots: Node2D
var _haze: MeshInstance2D
var _hot: ColorRect
var _tone: CanvasModulate
var _zone := -1
var _was_boost := false
var _was_wet := false
var _wade := 0.0
var _was_fuel := true
var _drip := 1.0
var _slow_frames := 0.0
var _roof_seen := false
var _spawn := START                  # is run mein gaari kahan khari thi
var _pump_t := 0.0                   # station par kitni der se
var _pump_from := 0.0                # tanki kahan se bharni shuru hui
var _pump_step := 0
var _area := -1
var _pay := 0                        # station par bank hua paisa (garage mein dikhana)
var _new_car := false                # safe zone se abhi nayi gaari mili (garage mein dikhana)
var _off := 0                        # kitne purane hisse utar chuke
var _still := false                  # ad ka waqfa: duniya ruki hui hai
var _pan := 0.0                      # camera safe zone ki bay ki taraf (0..1)


func _ready() -> void:
	randomize()
	var sky := CanvasLayer.new()
	sky.layer = -10
	add_child(sky)
	back = Background.new()
	sky.add_child(back)
	_tone = CanvasModulate.new()
	add_child(_tone)
	terrain = Terrain.new()
	fx = Fx.new()
	fx.terrain = terrain
	car = Car.new()
	car.terrain = terrain
	car.fx = fx
	road = Road.new()
	road.terrain = terrain
	road.fx = fx
	road.car = car
	horde = Horde.new()
	horde.terrain = terrain
	horde.fx = fx
	horde.car = car
	water = Water.new()
	water.terrain = terrain
	_shots = Node2D.new()
	_shots.draw.connect(_draw_shots)
	_shots.draw.connect(func() -> void: road._draw_hose(_shots))
	for n: Node in [terrain, fx.ground_layer(), road, horde, car, _shots, fx, road.flames, water]:
		add_child(n)
	_haze = MeshInstance2D.new()
	var q := QuadMesh.new()
	q.size = Vector2(420, 210)
	_haze.mesh = q
	_haze.material = _shader("haze")
	_haze.visible = false
	add_child(_haze)
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	var near := CanvasLayer.new()
	near.layer = 5
	add_child(near)
	_hot = ColorRect.new()
	_hot.material = _shader("haze_wide")
	_hot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hot.visible = false
	near.add_child(_hot)
	_hot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	front = Background.new()
	front.front = true
	near.add_child(front)
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	hud = Hud.new()
	hud.main = self
	ui.add_child(hud)
	garage = Garage.new()
	ui.add_child(garage)
	garage.drive.connect(_play)
	garage.menu.connect(open_menu)
	menu = Menu.new()
	ui.add_child(menu)
	menu.start.connect(_play)
	menu.garage.connect(open_garage)
	hud.menu.connect(_leave.bind(open_menu))
	hud.retry.connect(_leave.bind(_play))
	hud.garage.connect(_leave.bind(open_garage))
	hud.pause.connect(func() -> void: _set_pause(true))
	hud.resume.connect(func() -> void: _set_pause(false))
	horde.killed.connect(_on_kill)
	horde.boom.connect(func(p: Vector2, s: float) -> void: _booms.append([p, s]))
	horde.boss_seen.connect(_on_boss)
	horde.boss_down.connect(_on_boss_down)
	horde.sound.connect(_on_zombie_sound)
	road.boom.connect(func(p: Vector2, s: float) -> void: _booms.append([p, s]))
	road.pickup.connect(_on_pickup)
	road.broke.connect(_on_broke)
	car.landed.connect(_on_land)
	car.hit_hard.connect(_on_hit)
	car.splashed.connect(_on_splash)
	car.part_lost.connect(_on_part)
	hud.next.connect(_leave.bind(func() -> void: open_level(Game.stage + 1, "garage")))
	menu.level.connect(func(i: int) -> void: open_level(i, "garage"))
	garage.levels.connect(_open_levels)
	var go := Game.go
	Game.go = ""
	if go == "garage":
		open_garage()
		return
	if not Ads.booted:                   # app abhi khuli hai: loading screen (phone par app open ad bhi yahin)
		Ads.booted = true
		_still = true
		await Ads.app_open()
		_still = false
	open_menu()


## Doosre level mein jao: us ki zameen, ilaqe aur zombies naye sire se bante hain
func open_level(i: int, screen: String) -> void:
	if i >= Game.open or i >= Game.LEVELS:
		return
	if i == Game.stage:
		open_garage()
		return
	Game.use(i)
	Game.save_game()
	Game.go = screen
	Sfx.quiet()
	Areas.also = -1
	get_tree().reload_current_scene()


func _open_levels() -> void:
	open_menu()
	menu.show_levels()


func _shader(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	m.set_shader_parameter("noise", load("res://assets/fx/noise.webp"))
	return m


func _notification(what: int) -> void:
	if Ads.busy:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED and state == RUN:       # phone par call aa jaye
		_set_pause(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state == RUN:
			_set_pause(not paused)
		elif state == OVER:
			_leave(open_garage)
		elif state == GARAGE:
			open_menu()
		elif state == MENU and not menu.back():      # station aur safe zone ke manzar mein BACK kuch nahi karta
			get_tree().quit()


func _world(on: bool) -> void:
	for n: CanvasItem in [road, road.flames, horde, car, terrain, fx, front, water, _shots, back]:
		n.visible = on
	if not on:
		_haze.visible = false
		_hot.visible = false


func open_garage() -> void:
	state = GARAGE
	Ads.playing = false
	Ads.native_off()
	_set_pause(false)
	hud.visible = false
	menu.visible = false
	Game.dress()
	Areas.also = -1
	Sfx.world(0.0)
	garage.open(_pay, _new_car)
	_pay = 0
	_new_car = false
	_world(false)
	_tone.color = Color.WHITE
	Sfx.quiet()
	Sfx.echo(0.0)
	Sfx.ui("ui_open", -6.0)
	Sfx.mood(0)


func open_menu() -> void:
	state = MENU
	Ads.playing = false
	Ads.native_off()
	_set_pause(false)
	garage.visible = false
	hud.visible = false
	Sfx.quiet()
	Sfx.world(-5.0)
	menu.open()
	_shot = 0
	_scene()


## HOME SCREEN: gaari khud chalti hai, har manzar mein naya ilaqa aur naye garage ki kit
func _scene() -> void:
	var m: float = Game.now.shots[_shot][0]
	_shot_t = 0.0
	Areas.also = -1
	_fresh()
	var kit: int = Game.now.shots[_shot][1]
	Game.borrow(kit, Game.now.shots[_shot][2])
	var x := m * Game.M
	_spawn = x
	from_m = m
	distance = m
	Areas.watch(m)
	car.setup(Vector2(x, terrain.height_at(x) - 46.0))
	car.vel.x = 520.0
	car.set_spin(520.0)
	horde.setup(randi() % 1000, m)
	cam.position = car.pos + Vector2(-190, -22)
	cam.zoom = Vector2.ONE * 1.32
	terrain.view_x = cam.position.x
	_demo_t = 0.0
	menu.scene("LEVEL %d  -  %s" % [Game.stage + 1, Game.KITS[kit]], Areas.LIST[Areas.at(m)].name, Game.KIT_COLOR[kit])


func _demo_step(delta: float) -> void:
	_shot_t += delta
	car.gas = 1.0 if car.vel.x < 600.0 else 0.0
	car.brake = 0.0
	car.tilt = 0.0
	if car.airborne():                     # hawa mein seedhi rehti hai
		var e := wrapf(car.ang + car.omega * 0.25, -PI, PI)
		car.tilt = -1.0 if e > 0.12 else (1.0 if e < -0.12 else 0.0)
	car.nitro = car.nitro_max
	car.boost = car.vel.x < 330.0 or fmod(_shot_t, 5.0) > 2.6 and fmod(_shot_t, 5.0) < 4.2 and car.on[0]
	car.ammo = 99
	car.fire = horde.target(car.gun_pos(), GUN_REACH * 0.8) != null
	car.fuel = car.fuel_max
	car.hp = car.hp_max
	_shake = minf(_shake, 7.0)
	_demo_t = _demo_t + delta if car.vel.x < 60.0 else 0.0
	if _shot_t > SHOT_LEN * 0.5:           # agla manzar parde ke peeche tayyar
		Areas.also = Areas.at(Game.now.shots[(_shot + 1) % Game.now.shots.size()][0])
	menu.dark = maxf(1.0 - _shot_t / 0.6, smoothstep(SHOT_LEN - 0.5, SHOT_LEN, _shot_t))
	if _shot_t > SHOT_LEN or _demo_t > 1.6 or cos(car.ang) < 0.0:
		_shot = (_shot + 1) % Game.now.shots.size()
		_scene()


## START, DRIVE, DRIVE AGAIN aur RESTART
func _play() -> void:
	if Ads.busy:
		return
	Ads.playing = false
	Ads.native_off()
	await Ads.before_match()
	start_run()


## Result page se nikalna (GARAGE, DRIVE AGAIN, NEXT LEVEL, MENU, BACK): pehle 1 ad. Pause wale menu se nikalne par koi ad nahi
func _leave(go: Callable) -> void:
	if Ads.busy:
		return
	if state == OVER and hud.mode == "result":
		Ads.native_off()
		await Ads.after_result()
	go.call()


func start_run() -> void:
	Ads.playing = true
	Ads.native_off()
	garage.visible = false
	menu.visible = false
	hud.visible = true
	Areas.also = -1
	Sfx.world(0.0)
	_fresh()
	state = RUN
	_set_pause(false)
	hud.start()
	Sfx.play("eng_start", -4.0)


## Duniya, gaari aur hisab naye sire se
func _fresh() -> void:
	Game.dress()
	_new_car = false
	_world(true)
	fx.clear()
	water.clear()
	_booms.clear()
	_tracers.clear()
	from_m = Game.start_meter()
	next_check = Game.start
	var x := START if Game.start == 0 else from_m * Game.M + PUMP
	_spawn = x
	_area = -1
	_pump_t = 0.0
	_pump_step = 0
	_pan = 0.0
	road.hose = 0.0
	Areas.watch(x / Game.M)
	car.setup(Vector2(x, terrain.height_at(x) - 46.0))
	road.setup()
	horde.setup(100 + Game.runs, from_m)         # zameen wohi, zombies har run mein alag
	distance = from_m
	kills = 0
	cash = 0
	earned = {"distance": 0.0, "zombies": 0.0, "speed": 0.0, "wheelie": 0.0, "air": 0.0, "check": 0.0}
	count = {"speed": 0.0, "wheelie": 0.0, "air": 0, "check": 0}
	combo = 0
	combo_t = 0.0
	_tip = 0.0
	stop_t = 0.0
	flip_t = 0.0
	fuel_t = 0.0
	_speed_t = 0.0
	_wheelie = 0.0
	_late = 0.0
	_slow = 0.0
	_stop = 0.0
	_shake = 0.0
	_gun_t = 0.0
	_spool = 0.0
	_was_boost = false
	_was_wet = false
	_was_fuel = true
	_zone = -1
	cam.zoom = Vector2.ONE
	cam.position = car.pos + Vector2(260, -90)
	cam.offset = Vector2.ZERO
	cam.reset_smoothing()
	terrain.view_x = cam.position.x


func _set_pause(p: bool) -> void:
	paused = p
	if state == RUN:
		hud.set_mode("pause" if p else "run")
		if p:
			Sfx.quiet()


func _exit_tree() -> void:
	Art.finish()


func _process(real: float) -> void:
	_quality(real)
	real = minf(real, 0.05)
	if state == GARAGE or paused or _still:
		return
	# bari takkar par waqt zara sa rukta hai
	_stop = maxf(_stop - real, 0.0)
	_slow = maxf(_slow - real, 0.0)
	var delta := real * (0.12 if _stop > 0.0 else (0.4 if _slow > 0.0 else 1.0))
	if state == RUN:
		_controls()
	elif state == MENU:
		_demo_step(delta)
	elif state == STATION:
		_station(delta)
		if state == GARAGE:
			return
	elif state == SAFE:
		_arrive(delta)
	else:
		car.gas = 0.0
		car.boost = false
		car.fire = false
		car.tilt = 0.0
		car.brake = 1.0 if car.alive and car.speed() > 40.0 else 0.0
	car.step(delta)
	road.step(delta)
	horde.step(delta)
	_gun(delta)
	for i in 6:                          # ek dhamaka doosra dhamaka chala sakta hai
		if _booms.is_empty():
			break
		var b: Array = _booms.pop_front()
		_explode(b[0], b[1])
	fx.step(delta)
	_rules(delta)
	_camera(real)
	_mood_step(real)
	_sounds(real)
	terrain.view_x = cam.position.x
	water.view_x = cam.position.x
	water.step()
	_shots.queue_redraw()
	if state == OVER and not _result.is_empty():
		_late -= real
		if _late <= 0.0:
			_show_result()


## Nateeja
func _show_result() -> void:
	var r := _result
	_result = {}
	hud.show_result(r)
	Sfx.ui("win" if r.win else "lose", -4.0)


## Keyboard Earn to Die jaisa: W / upar = gas, S / neeche = brake, A / baayein = peeche jhuko, D / daayein = aage jhuko
func _controls() -> void:
	car.gas = _hold("gas", KEY_W, KEY_UP)
	car.brake = _hold("brake", KEY_S, KEY_DOWN)
	car.tilt = _hold("lean", KEY_D, KEY_RIGHT) - _hold("back", KEY_A, KEY_LEFT)
	car.boost = hud.held.has("nitro") or Input.is_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_N)
	car.fire = hud.held.has("fire") or Input.is_key_pressed(KEY_SPACE)


func _hold(button: String, letter: Key, arrow: Key) -> float:
	return 1.0 if hud.held.has(button) or Input.is_physical_key_pressed(letter) or Input.is_key_pressed(arrow) else 0.0


# ------------------------------------------------------------- QAIDE
func _rules(delta: float) -> void:
	combo_t = maxf(combo_t - delta, 0.0)
	_tip_t = maxf(_tip_t - delta, 0.0)
	if _tip > 0.0 and _tip_t <= 0.0:         # bheer ka paisa ek saath likha jata hai, screen par harf ek doosre par nahi charhte
		fx.word(_tip_at + Vector2(10, -60), "+" + Art.cash(int(_tip)), Art.GOLD, 24 if _tip < 4.0 * Game.rate(distance) else 32)
		_tip = 0.0
		_tip_t = 0.22
	if combo_t <= 0.0:
		combo = 0
	if state != RUN:
		return
	# meter: shuru ki jagah se ginti, 100 m tak asal jagah se mil jati hai
	var now := car.pos.x / Game.M - (_spawn / Game.M - from_m) * (1.0 - clampf((car.pos.x - _spawn) / 4000.0, 0.0, 1.0))
	if now > distance:
		earned.distance += (minf(now, Game.ROUTE) - distance) * Game.rate(distance)
		distance = now
	_style(delta)
	if next_check < Game.CHECKPOINTS.size() and distance >= Game.CHECKPOINTS[next_check]:
		_checkpoint()
	cash = _total()
	if distance >= Game.ROUTE:
		_enter_safe()
		return
	if not car.alive:
		_booms.append([car.pos, 1.0])
		Sfx.play("eng_blow", 0.0)
		_finish("CAR WRECKED", false, 1.5)
		return
	# fuel khatam: gaari apne zor par chalti rehti hai. Zara si bhi hile to ginti shuru se, poori ruk jaye to 2 second baad nateeja
	if car.fuel > 0.0 or car.boosting or car.pos.distance_to(_rest_at) > STILL or absf(car.ang - _rest_ang) > 0.05:
		_rest_at = car.pos
		_rest_ang = car.ang
		fuel_t = 0.0
	else:
		fuel_t += delta
	if fuel_t >= FUEL_WAIT:
		_finish("OUT OF FUEL", false, 0.0)
		return
	var v := car.vel.length()
	# ulti gaari: 4 second, is dauran TILT se seedhi ho sakti hai
	if car.upside_down() and v < 190.0:
		flip_t += delta
	elif car.on[0] or car.on[1] or cos(car.ang) > 0.6:
		flip_t = 0.0
	# ruki hui gaari: 5 second, chal pari to ginti khatam
	if flip_t > 0.0:
		stop_t = 0.0
	elif distance > from_m + 1.0 and v < 22.0 and not car.boosting:
		stop_t += delta
	elif v > 48.0:
		stop_t = 0.0
	if flip_t >= FLIP_WAIT:
		_finish("OVERTURNED", false, 0.0)
	elif stop_t >= STOP_WAIT:
		_finish("CAR STOPPED", false, 0.0)


## Raftaar aur ek pahiye ka paisa
func _style(delta: float) -> void:
	var top := Game.top()
	if car.vel.x > top * 0.86 and not car.airborne():
		_speed_t += delta
		count.speed += delta
		earned.speed += Game.PAY_SPEED * Game.rate(distance) * delta
	elif _speed_t > 0.0:
		if _speed_t > 1.2:
			fx.word(car.pos + Vector2(0, -130), "TOP SPEED +%s" % Art.cash(int(_speed_t * Game.PAY_SPEED * Game.rate(distance))), Art.ORANGE, 30)
			Sfx.ui("coin", -8.0)
		_speed_t = 0.0
	# ek pahiye par: peeche (agla pahiya upar) ya aage (pichhla upar). Ek dafa mein 5 second tak paisa
	var lean := wrapf(car.ang - terrain.normal_at(car.pos.x).angle() - PI * 0.5, -PI, PI)
	var back: bool = car.on[0] and not car.on[1] and lean < -0.10 and lean > -1.4
	var nose: bool = car.on[1] and not car.on[0] and lean > 0.10 and lean < 1.4
	if (back or nose) and car.vel.x > 110.0:
		_wheelie += delta
		_nose = nose
	elif _wheelie > 0.0 and (car.on[0] and car.on[1] or not (back or nose) and (car.on[0] or car.on[1])):
		if _wheelie > 0.5:
			var paid := minf(_wheelie, 5.0)
			var pay: float = paid * Game.PAY_WHEELIE * (1.0 + 0.1 * Game.level.wheels) * Game.rate(distance)
			earned.wheelie += pay
			count.wheelie += _wheelie
			fx.word(car.pos + Vector2(0, -130), "%s %.1fs +%s" % ["FRONT WHEELIE" if _nose else "WHEELIE", _wheelie, Art.cash(int(pay))], Art.BLUE, 30)
			Sfx.ui("coin", -8.0, 1.1)
		_wheelie = 0.0


func _checkpoint() -> void:
	var i := next_check
	next_check += 1
	var first := i >= Game.checkpoints
	var gift := roundi(Game.PAY_CHECKPOINT * float(Game.now.pay[i]))
	Game.start = i + 1
	if first:
		Game.checkpoints = i + 1
		earned.check += gift
		count.check += 1
	Game.save_game()
	hud.banner("CHECKPOINT %d" % (i + 1), Game.STATIONS[i] + ("  -  +" + Art.cash(gift) if first else ""), Art.GREEN)
	Sfx.ui("checkpoint", -2.0)
	# yahan se gaari khud station ke pump tak jati hai
	state = STATION
	car.safe = true
	horde.shut(Game.CHECKPOINTS[i] * Game.M - 60.0)
	_pump_t = 0.0
	_pump_step = 0
	hud.set_mode("wait")


## Gaari khud "to" (px) tak ja kar rukti hai. true = khari ho gayi
func _park(to: float, delta: float) -> bool:
	var gap := to - car.pos.x
	var want := clampf(gap * 1.5, 0.0, 420.0)            # aakhir mein aahista
	if gap > 30.0 and car.vel.x < want - 30.0:
		car.gas = 1.0 if car.fuel > 0.0 else 0.0
		car.vel.x += 500.0 * delta if car.fuel <= 0.0 or cos(car.ang) < 0.5 else 0.0    # khali tanki: dhakka
	elif car.vel.x > want + 20.0:
		car.brake = 1.0
		var need := car.vel.x * car.vel.x / (2.0 * maxf(gap, 20.0))
		car.vel.x = maxf(car.vel.x - maxf(need - 600.0, 0.0) * 1.15 * delta, 0.0)
		for k in car.spin.size():
			car.spin[k] = minf(car.spin[k], maxf(car.vel.x, 0.0) + 40.0)
	if gap < 34.0 and car.vel.x < 60.0:
		_pump_t += delta
		car.brake = 1.0
		car.vel.x *= exp(-8.0 * delta)
		if cos(car.ang) < 0.5:                             # ulti gaari: station wale seedha kar dete hain
			car.vel = Vector2(0, -260.0)
			car.omega = 0.0
			car.ang = lerp_angle(car.ang, 0.0, 1.0 - exp(-7.0 * delta))
		elif _pump_t > 0.35 and car.on[0] and car.on[1]:
			_pump_t = 0.0
			return true
	return false


func _hands_off() -> void:
	car.boost = false
	car.fire = false
	car.tilt = 0.0
	car.gas = 0.0
	car.brake = 0.0


## FUEL STATION: gaari khud pump par rukti hai, tanki bharti hai, marammat hoti hai, purane hisse utarte hain, phir garage khulta hai
func _station(delta: float) -> void:
	_hands_off()
	distance = maxf(distance, car.pos.x / Game.M)
	if _pump_step == 0:
		if _park(Game.CHECKPOINTS[Game.start - 1] * Game.M + PUMP, delta):
			_pump_step = 1
			_pump_from = car.fuel
			_off = 0
			Sfx.play("pump_on", -2.0)
			hud.banner("OLD PARTS OFF", "Fit the %s in this garage" % Game.KITS[Game.start], Art.GOLD)
		return
	car.brake = 1.0
	_pump_t += delta
	var u := clampf(_pump_t / PUMP_TIME, 0.0, 1.0)
	car.fuel = lerpf(_pump_from, car.fuel_max, u)
	car.hp = maxf(car.hp, lerpf(car.hp, car.hp_max, 1.0 - exp(-2.4 * delta)))
	Sfx.loop("pump_loop", 0.9 if u < 1.0 else 0.0, 0.9 + 0.35 * u)
	road.hose = minf(_pump_t * 5.0, 1.0) if u < 1.0 else maxf(1.0 - (_pump_t - PUMP_TIME) * 5.0, 0.0)
	if u < 1.0 and randf() < delta * 7.0:                      # welding ki chingari
		var at := car.pos + Vector2(randf_range(-70, 80), randf_range(-26, 18))
		fx.spark(at, Vector2(randf_range(-160, 160), randf_range(-260, -60)), 7)
		if randf() < 0.4:
			Sfx.play("wrench", -9.0)
	if _off < OFF_ORDER.size() and _pump_t > 0.30 + 0.34 * _off:
		_part_off(OFF_ORDER[_off])
		_off += 1
	if u >= 1.0 and _pump_step == 1:
		_pump_step = 2
		car.repair(1.0)
		Sfx.play("pump_off", -2.0)
		Sfx.ui("fuel_up", -4.0)
	hud.fade = smoothstep(PUMP_TIME + 0.55, PUMP_TIME + 0.95, _pump_t)
	if _pump_t > PUMP_TIME + 1.0:
		_pay = _total()
		Game.money += _pay
		Game.runs += 1
		Game.best = maxf(Game.best, distance)
		Game.save_game()
		Sfx.play("garage_door", -3.0, 1.0, 0.0)
		Ads.playing = false
		_still = true
		Sfx.quiet()
		await Ads.checkpoint()              # checkpoint: garage khulne se pehle ek ad
		_still = false
		open_garage()


## Ek purana hissa khul kar girta hai: tasveer wahi jo gaari par lagi thi
func _part_off(part: String) -> void:
	if Game.level[part] == 0:
		return
	var n := Game.art(part)
	var t := Art.car_tex(n)
	var b: Rect2 = CarArt.BOX[n]
	var src := Rect2(Vector2.ZERO, t.get_size())
	if part == "armor" and Game.stage == 0:                      # lambi tasveer mein se sirf agla blade
		var cut := (94.0 - b.position.x) / b.size.x
		src = Rect2(src.size.x * cut, 0.0, src.size.x * (1.0 - cut), src.size.y)
		b = Rect2(94.0, b.position.y, b.end.x - 94.0, b.size.y)
	var spot: Vector2 = Game.CARS[car.model].gun if part == "gun" else Game.fit(part, car.model)
	for i in (car.mount.size() if part == "wheels" else 1):
		var at: Vector2 = car.wheel_pos(i) if part == "wheels" else car.pos + (b.get_center() + spot).rotated(car.ang)
		fx.part(t, src, Rect2(-b.size * 0.5, b.size), at, Vector2(randf_range(-300, 260), randf_range(-520, -400)), car.ang, randf_range(-3.0, 3.0), 3.6, false, false, b.size.y * 0.36)
		fx.spark(at, Vector2(randf_range(-120, 120), -220), 9)
	Game.take_off(part)
	Sfx.play("part", -3.0, randf_range(0.85, 1.1), 0.0)
	Sfx.play("wrench", -5.0, 1.0, 0.0)
	_shake = maxf(_shake, 3.0)


## SAFE ZONE: 5000 m par gaari khud qile ke gate tak jati hai. Pehli dafa bay ka shutter khulta hai aur nayi gaari milti hai
func _enter_safe() -> void:
	state = SAFE
	car.safe = true
	horde.shut(Game.ROUTE * Game.M - 60.0)
	_pump_t = 0.0
	_pump_step = 0
	hud.set_mode("wait")
	hud.clean = true
	hud.banner("LEVEL %d CLEARED" % (Game.stage + 1), "You made it to the " + str(Game.now.end).to_lower(), Art.GREEN)
	Sfx.ui("checkpoint", -2.0)


func _arrive(delta: float) -> void:
	_hands_off()
	if _pump_step == 0:
		if _park(Game.ROUTE * Game.M + Road.PARK, delta):
			_pump_step = 1
			Sfx.play("eng_off", -4.0)
		return
	car.brake = 1.0
	var was := _pump_t
	_pump_t += delta
	if not Game.prize_left() and _pump_step == 1:      # nayi gaari pehle hi mil chuki, ya yeh aakhri level hai
		if _pump_t > 0.7:
			_finish("%s REACHED" % Game.now.end, true, 0.0)
		return
	_pump_step = 2
	_pan = smoothstep(0.2, 1.2, _pump_t)
	if was < 0.6 and _pump_t >= 0.6:
		Sfx.play("garage_door", 0.0, 0.85, 0.0)
	road.door = smoothstep(0.7, 2.6, _pump_t)
	if road.door > 0.0 and road.door < 1.0:
		_shake = maxf(_shake, 2.2)
		if randf() < delta * 22.0:
			fx.dust(road.prize.global_position + Vector2(randf_range(-210, 210), 44), Vector2(randf_range(-60, 60), -30), randf_range(14, 26), 0.35, Color(0.5, 0.46, 0.42))
	if was < 3.0 and _pump_t >= 3.0:                           # self, phir battiyan
		Sfx.play("eng_start", 0.0, 0.9)
	if was < 3.7 and _pump_t >= 3.7:
		road.prize.lit = true
		Game.cars = int(Game.now.prize) + 1
		Game.open = clampi(Game.stage + 2, Game.open, Game.LEVELS)
		if Game.now.prize in Game.now.cars:            # Level 1: nayi gaari isi level mein bhi chalti hai
			Game.car = Game.now.prize
			_new_car = true
		Game.save_game()
		hud.banner("%s UNLOCKED" % Game.CARS[Game.now.prize].name, "Your ride for LEVEL %d" % (Game.stage + 2) if Game.stage + 1 < Game.LEVELS else "", Art.GOLD)
		Sfx.ui("win", -3.0)
		_shake = 7.0
		for k in 3:
			fx.spark(road.prize.global_position + Vector2(-90 + 90 * k, -50), Vector2(0, -260), 9)
	if _pump_t > 7.2:
		_finish("%s REACHED" % Game.now.end, true, 0.0)


func _total() -> int:
	var t := 0.0
	for k: String in earned:
		t += floorf(earned[k])
	return int(t)


func _finish(title: String, win: bool, wait: float) -> void:
	if state != RUN and state != SAFE:
		return
	state = OVER
	Ads.playing = false
	distance = minf(distance, Game.ROUTE)
	if win:
		earned.check += float(Game.now.price[1]) if not Game.cleared else roundf(Game.PAY_CHECKPOINT * Game.rate(distance))      # pehli dafa: agle level ke pehle hisse jitna
	var rows := [
		["Distance", "%d m" % int(distance - from_m), int(earned.distance)],
		["Zombies", str(kills), int(earned.zombies)],
		["Top speed", "%.1f s" % count.speed, int(earned.speed)],
		["Wheelies", "%.1f s" % count.wheelie, int(earned.wheelie)],
		["Jumps and flips", str(count.air), int(earned.air)],
		["Checkpoints" if not win else "Level %d cleared" % (Game.stage + 1), str(count.check) if not win else "", int(earned.check)]]
	var total := _total()
	var best := distance > Game.best + 1.0
	Game.money += total
	Game.runs += 1
	Game.best = maxf(Game.best, distance)
	Game.cleared = Game.cleared or win
	if win:
		Game.open = clampi(Game.stage + 2, Game.open, Game.LEVELS)
	Game.save_game()
	_result = {"car": win and _pump_step == 2, "next": win and Game.stage + 1 < Game.LEVELS, "last": win and Game.stage + 1 == Game.LEVELS, "title": title, "win": win, "rows": rows, "total": total, "at": distance, "record": best}
	_late = wait
	hud.set_mode("wait")
	if not win and car.alive:
		Sfx.play("eng_off", -4.0)


# ------------------------------------------------------------- WAQIAT
func _on_kill(z: Horde.Z, at: Vector2, by: String) -> void:
	Sfx.play("die_" + z.name, -3.0, 0.68 if z.boss >= 0 and Game.stage > 0 else 1.0, 0.05)      # wohi kirdar boss ho to bhaari awaaz
	Sfx.play("bigsplat" if z.kind == "f" or z.kind == "b" else "splat", -5.0, 1.0, 0.04)
	if state != RUN and by != "boom":
		return
	if state == RUN:
		kills += 1
		if z.boss < 0:
			combo += 1
			combo_t = 1.6
			var pay: float = float(Game.PAY_KILL[z.kind])
			if combo >= 5:                   # lamba combo = zyada paisa aur thora nitro
				pay += 0.25 * mini(combo / 5, 4)
				_top_up(0.06)
			pay = maxf(roundf(pay * Game.rate(distance) * float(Game.PAY_CROWD[Game.zone_at(distance)])), 1.0)
			earned.zombies += pay
			_tip += pay
			_tip_at = at
	if by == "car":
		_shake = minf(_shake + (2.0 if z.kind != "f" else 9.0), 16.0)
		if z.kind == "f":
			_stop = 0.06


func _on_boss(z: Horde.Z) -> void:
	hud.banner(z.title, "Ram it at full speed or shoot it down", Art.RED)
	Sfx.play("roar_" + z.name, 0.0)
	_shake = 10.0


func _on_boss_down(z: Horde.Z) -> void:
	hud.banner_off(z.title)
	Sfx.play("explosion", -8.0, 0.7)
	_slow = 0.35
	_shake = 18.0
	if state == RUN:
		var pay: int = roundi(Game.PAY_BOSS * Game.rate(distance))
		earned.zombies += pay
		fx.word(car.pos + Vector2(60, -170), "%s DOWN  +%s" % [z.title, Art.cash(pay)], Art.GOLD, 42)
		fx.word(car.pos + Vector2(60, -128), "CAR REPAIRED +20%", Art.GREEN, 28)
		car.repair(0.2)
		Sfx.ui("coin", 0.0, 0.8)


func _on_zombie_sound(what: String, z: Horde.Z) -> void:
	match what:
		"groan": Sfx.play("groan", -13.0, 0.8 if z.kind == "f" else 1.0)
		"attack": Sfx.play("attack", -7.0 if z.boss < 0 else -1.0, 1.0 if z.boss < 0 else 0.7)
		"roar": Sfx.play("roar_" + z.name, -2.0)
		"spit": Sfx.play("attack", -2.0, 0.6)
		"splat": Sfx.play("bigsplat", -5.0)
		"slam":
			Sfx.play("rock", -3.0)
			_shake = minf(_shake + 6.0, 16.0)
		"bosshit":
			Sfx.play("bosshit", -1.0)
			Sfx.play("metal", -4.0, 0.8)
			_shake = 14.0
		"ram":
			Sfx.play("bosshit", 0.0, 0.85)
			Sfx.play("metal", -3.0)
			_shake = 16.0
			_stop = 0.08


## Combo aur flip se booster. Khali tanki par nahi: warna gaari sirf booster par chalti rahe aur kabhi na ruke
func _top_up(sec: float) -> void:
	if car.fuel > 0.0:
		car.nitro = minf(car.nitro + sec, car.nitro_max)


func _on_pickup(_kind: String, at: Vector2) -> void:
	if state != RUN:
		return
	car.fuel = minf(car.fuel + car.fuel_max * 0.12, car.fuel_max)
	fx.word(at + Vector2(0, -50), "+FUEL", Art.ORANGE, 32)
	Sfx.ui("fuel_up", -3.0)


func _on_broke(kind: String, _at: Vector2) -> void:
	match kind:
		"crate", "crate2": Sfx.play("crate", -4.0, 1.0, 0.05)
		"cone": Sfx.play("part", -10.0, 1.4)
		_: Sfx.play("part", -5.0, 0.8)


func _on_hit(_at: Vector2, power: float) -> void:
	Sfx.play("metal", -9.0 + power * 8.0, 1.0, 0.09)
	_shake = minf(_shake + 10.0 * power, 18.0)


func _on_part(p: String) -> void:
	Sfx.play("part", -1.0)
	if p == "hood":
		Sfx.play("glass", -3.0)


func _on_splash(_at: Vector2, power: float) -> void:
	Sfx.play("splash", -4.0 + power * 8.0)
	_shake = minf(_shake + 8.0 * power, 14.0)


func _on_land(info: Dictionary) -> void:
	var speed: float = info.speed
	if speed > 240.0:
		Sfx.play("land", -10.0 + minf(speed / 130.0, 9.0), 1.0 - minf(speed / 5000.0, 0.2))
		_shake = minf(_shake + speed * 0.013, 17.0)
		for i in car.mount.size():
			for k in 4:
				fx.dust(car.wheel_pos(i) + Vector2(0, 18), Vector2(randf_range(-190, 190), randf_range(-80, -10)), randf_range(18, 32), 0.45, car._dirt())
	if speed > 420.0:
		Sfx.play("squeak", -8.0)
		_stop = maxf(_stop, 0.035)
	if state != RUN or info.air < 0.55:
		return
	var pay: float = info.air * Game.PAY_LAND * (2.0 if info.clean else 1.0) * Game.rate(distance)
	if info.flips > 0:
		pay += Game.PAY_FLIP * info.flips * info.flips * Game.rate(distance)
		_top_up(0.8 * info.flips)
		fx.word(car.pos + Vector2(0, -140), "%sFLIP!  +%s" % ["" if info.flips == 1 else "%dx " % info.flips, Art.cash(int(pay))], Art.BLUE, 42)
		Sfx.ui("flip", -2.0)
	elif info.clean:
		fx.word(car.pos + Vector2(0, -130), "PERFECT LANDING +%s" % Art.cash(int(pay)), Art.GREEN, 32)
		Sfx.ui("coin", -5.0)
	elif info.air > 0.9:
		fx.word(car.pos + Vector2(0, -130), "AIR %.1fs +%s" % [info.air, Art.cash(int(pay))], Art.PAPER, 28)
	else:
		return
	earned.air += floorf(pay)
	count.air += 1


func _explode(at: Vector2, k: float) -> void:
	fx.explosion(at, k)
	Sfx.play("explosion", -8.0 + 8.0 * k, 1.25 - 0.25 * k, 0.05)
	_shake = maxf(_shake, 20.0 * k)
	if k > 0.8:
		_slow = 0.10
	horde.blast(at, 190.0 * k)
	road.blast(at, 170.0 * k)
	var d := car.pos - at
	var near := 1.0 - clampf(d.length() / (240.0 * k), 0.0, 1.0)
	if near > 0.0 and state == RUN:
		var z := Game.zone_at(distance)
		car.hurt((13.0 + 6.0 * z) * near * k * (1.0 - Game.plow() * 0.6), "boom")
		car.push(at.lerp(car.pos, 0.9), Vector2(d.x * 0.4, -270.0 * k) * near)       # uchhalta hai magar ek drum se gaari nahi ulatti


# ------------------------------------------------------------- BANDOOQ
func _gun(delta: float) -> void:
	for i in range(_tracers.size() - 1, -1, -1):
		_tracers[i][2] -= delta
		if _tracers[i][2] <= 0.0:
			_tracers.remove_at(i)
	if Game.level.gun == 0 or not car.alive:
		return
	_gun_t -= delta
	_spool = move_toward(_spool, 1.0 if car.fire and car.ammo > 0 else 0.0, delta * 4.0)
	var from := car.gun_pos()
	var z := horde.target(from, GUN_REACH)
	var drum := road.barrel_near(from, GUN_REACH)
	if drum and z and drum.pos.x > z.x + 60.0:
		drum = null
	var aim := from + Vector2.from_angle(car.ang) * 500.0
	if drum:
		aim = drum.pos + Vector2(0, -22)
	elif z:
		aim = horde.chest(z)
	car.gun_angle = lerp_angle(car.gun_angle, clampf(wrapf((aim - from).angle() - car.ang, -PI, PI), -0.95, 0.95), 1.0 - exp(-16.0 * delta))
	if not car.fire or _gun_t > 0.0:
		return
	if car.ammo <= 0:
		_gun_t = 0.35
		Sfx.play("gun_empty", -5.0)
		return
	var kit := Game.kit("gun")
	if kit == 4 and _spool < 0.6:          # minigun pehle ghoomti hai
		return
	_gun_t = 1.0 / Game.of(Game.RATE, "gun")
	car.ammo -= 1
	car.gun_kick = 6.0 if kit < 3 else 4.0
	var dir := Vector2.from_angle(car.ang + car.gun_angle + randf_range(-0.014, 0.014))
	var tip := from + dir * Car.MUZZLE
	var hit := from + dir * GUN_REACH
	Sfx.play("gun%d" % kit, -6.0, 1.0, 0.0)
	fx.shell(from + dir * 6.0 + Vector2(0, -8), car.vel + Vector2(randf_range(-150, -50), randf_range(-280, -170)))
	if randf() < 0.4:
		Sfx.play("shell", -18.0)
	fx.smoke(tip, car.vel * 0.7 + dir * 60.0, 6.0, 0.5, 0.22, 0.7)
	car.vel -= dir * 5.0                 # bandooq ka dhakka
	var on_aim := absf(wrapf((aim - from).angle() - dir.angle(), -PI, PI)) < 0.17
	if drum and on_aim:
		hit = aim
		Sfx.play("bullet", -8.0, 1.2)
		road.explode(drum)
	elif z and on_aim:
		hit = aim
		Sfx.play("bullet", -9.0)
		horde.shoot(z, Game.of(Game.DAMAGE, "gun"), aim)
	else:
		for k in range(60, int(GUN_REACH), 24):
			var p := from + dir * k
			if p.y > terrain.floor_at(p + Vector2(0, -10)):
				hit = p
				fx.dust(p, Vector2(0, -60), 9.0, 0.5, car._dirt())
				break
	_tracers.append([tip, hit, 0.05])


func _draw_shots() -> void:
	for t: Array in _tracers:
		var a: Vector2 = t[0].lerp(t[1], 0.15)
		_shots.draw_line(a, t[1], Color(1.0, 0.72, 0.30, 0.45), 6.0, true)
		_shots.draw_line(a, t[1], Color(1.0, 0.94, 0.74, 0.95), 2.0, true)


# ------------------------------------------------------------- CAMERA, MAHAUL, AWAZ
func _camera(delta: float) -> void:
	var v := car.vel.length()
	var want := clampf(1.05 - v * 0.00030, 0.70, 1.02)
	if state == MENU:
		want = 1.36 - v * 0.0001
	elif horde.boss:
		want = minf(want, 0.84)
	want = lerpf(want, 1.5, _pan)
	cam.zoom = cam.zoom.lerp(Vector2.ONE * want, 1.0 - exp(-1.5 * delta))
	var wide := get_viewport_rect().size.x / cam.zoom.x
	var goal := car.pos + Vector2(wide * (0.20 if state != MENU else -0.215) + car.vel.x * (0.09 if state != MENU else 0.03), (-112.0 if state != MENU else -22.0) + clampf(car.vel.y * 0.10, -70.0, 90.0))
	if _pan > 0.0:                       # safe zone: nayi gaari screen ke beech
		goal = goal.lerp(road.prize.global_position + Vector2(0, -48), _pan)
	cam.position.x = lerpf(cam.position.x, goal.x, 1.0 - exp(-9.0 * delta))
	cam.position.y = lerpf(cam.position.y, goal.y, 1.0 - exp(-4.6 * delta))
	_shake = maxf(_shake - delta * 32.0, 0.0)
	var jet := 1.6 if car.boosting else 0.0
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (_shake * 0.7 + jet)
	back.cam_pos = cam.position
	front.cam_pos = cam.position


func _mood_step(delta: float) -> void:
	var m := car.pos.x / Game.M
	var i := Areas.at(m)
	var area: Dictionary = Areas.LIST[i]
	_zone = Game.zone_at(m)
	if i != _area:
		if state == RUN:
			hud.zone_title(area.name, i)
			if _area >= 0:
				Sfx.ui("whoosh", -9.0)
		if _area < 0 or area.mood != Areas.LIST[_area].mood:
			Sfx.mood(area.mood)
		_area = i
	Areas.watch(m)
	var dark := terrain.dark(car.pos.x)
	var want: Color = area.tone
	if dark > 0.0:
		want = want.lerp(Color(0.58, 0.56, 0.60), dark)
	_tone.color = _tone.color.lerp(want, 1.0 - exp(-2.2 * delta))
	front.indoor = move_toward(front.indoor, 1.0 if dark > 0.0 else 0.0, delta * 2.5)
	Sfx.echo(clampf(dark * 1.4, 0.0, 1.0))
	# garmi ki lehar
	_haze.visible = Game.rich and car.boosting
	if _haze.visible:
		_haze.position = car.pos + (car.jet_pos(0) + Vector2(-190, -10)).rotated(car.ang)
		_haze.rotation = car.ang
	_hot.visible = Game.rich and area.has("hot")
	if _hot.visible:
		(_hot.material as ShaderMaterial).set_shader_parameter("power", smoothstep(float(area.from), float(area.from) + 90.0, m))


func _sounds(delta: float) -> void:
	var auto := (state == STATION or state == SAFE) and _pump_step == 0      # khud pump ya safe zone tak ja rahi hai
	var run := car.alive and car.fuel > 0.0 and (state == RUN or state == MENU or auto)
	var rev := clampf(maxf(car.spin[0], car.vel.length() * 0.9) / (Game.top() * 1.1), 0.0, 1.0)
	if state == SAFE and road.prize.lit:       # nayi gaari ka engine race hota hai
		rev = 0.14 + 0.62 * pow(maxf(sin((_pump_t - 3.7) * 2.7), 0.0), 2.0)
		run = true
	Sfx.engine(run, rev, car.power, Game.kit("engine"), 1.0 - 0.45 * minf(car.wet * 2.0, 1.0))
	if _was_fuel and car.fuel <= 0.0:
		Sfx.play("eng_off", -3.0)
	_was_fuel = car.fuel > 0.0
	# booster
	if car.boosting != _was_boost:
		Sfx.play("nitro_start" if car.boosting else "nitro_end", -4.0)
		_was_boost = car.boosting
	var jet: bool = Game.kit("nitro") >= 3 or Game.stage > 0 and Game.kit("nitro") > 0
	Sfx.loop("nitro_loop", (0.45 if jet else 0.6) if car.boosting else 0.0)
	Sfx.loop("jet_loop", 0.65 if car.boosting and jet else 0.0, 0.9 + 0.2 * rev)
	Sfx.loop("gun_spin", _spool * 0.5 if Game.kit("gun") == 4 else 0.0, 0.6 + _spool * 0.5)
	# pahiye, sarak, paani
	var ground: bool = car.on[0] or car.on[1]
	var slip := absf(car.spin[0] - car.speed()) if car.on[0] else 0.0
	Sfx.loop("skid_loop", clampf((slip - 110.0) / 420.0, 0.0, 0.5) if car.wet < 0.1 else 0.0, 0.9 + slip * 0.0003)
	Sfx.loop("road_loop", clampf(absf(car.speed()) / 1000.0, 0.0, 1.0) * 0.4 if ground and car.wet < 0.1 else 0.0, 0.7 + absf(car.speed()) * 0.0006)
	# paani: pahiye jitni tez paani kaatein utna shor, aur beech beech mein alag alag chheente
	var stir := clampf(maxf(absf(car.vel.x), absf(car.spin[0]) * 0.6) / 420.0, 0.0, 1.0)
	Sfx.loop("water_loop", (0.24 + 0.52 * stir) if car.wet > 0.02 else 0.0, 0.82 + 0.30 * stir)
	if car.wet > 0.02 and stir > 0.12:
		_wade -= delta * (0.6 + 1.6 * stir)
		if _wade <= 0.0:
			_wade = randf_range(0.28, 0.55)
			Sfx.play("wade", -9.0 + 8.0 * stir, randf_range(0.85, 1.15))
	if _was_wet and car.wet <= 0.0:       # paani se bahar: chheenta aur tapakta paani
		Sfx.play("wade", -3.0, 0.8, 0.0)
		Sfx.play("drip", -6.0)
	_was_wet = car.wet > 0.0
	# mahaul
	var area: Dictionary = Areas.LIST[maxi(_area, 0)]
	var inside := terrain.dark(car.pos.x) > 0.6
	for n: String in Sfx.LOOPS:            # har ilaqe ki apni awaaz (areas.gd), kamre ke andar hawa halki
		if n.begins_with("amb_"):
			var v: float = area.amb.get(n, 0.0)
			Sfx.loop(n, v * (0.35 if inside and n == "amb_wind" else 1.0))
	if car.burn_near(road.terrain.fires):
		Sfx.loop("amb_fire", 0.75)
	if back.bolt:
		Sfx.play("thunder", -4.0, randf_range(0.85, 1.1), 1.0)
	Sfx.loop("fuel_low", 0.5 if run and car.fuel < car.fuel_max * 0.18 else 0.0)
	var gate := 9999.0
	for c: float in Game.CHECKPOINTS:
		gate = minf(gate, absf(car.pos.x / Game.M - c))
	Sfx.loop("siren", clampf(1.0 - gate / 34.0, 0.0, 1.0) * 0.30)
	_drip -= delta
	if _drip <= 0.0:
		_drip = randf_range(0.5, 2.4)
		if inside:
			Sfx.play("drip", randf_range(-16.0, -8.0))
		elif area.has("hot") and randf() < 0.3:
			Sfx.play("rock", -14.0)


## Kamzor phone: 4 second tak FPS kam rahe to bhaari effects khud band
func _quality(real: float) -> void:
	if not Game.rich or state != RUN or paused or DisplayServer.get_name() == "headless":
		return
	_slow_frames = _slow_frames + real if real > 1.0 / 32.0 else maxf(_slow_frames - real * 0.5, 0.0)
	if _slow_frames > 4.0:
		Game.rich = false
		water.clear()
		Game.save_game()
