extends Node
## SFX (autoload): har awaz.   Sfx.play("splat")
## Aik naam ke aage _1 _2 _3 wali files khud mil jati hain aur bari bari chalti hain.

const DIR := "res://assets/sound/"
const STEADY := ["eng_idle", "eng_low", "eng_mid", "eng_high", "eng_growl", "nitro_loop", "jet_loop", "gun_spin", "skid_loop", "road_loop",
	"water_loop", "pump_loop", "fuel_low", "siren"]
var LOOPS: Array = STEADY.duplicate()      # in ke sath har ilaqe ki apni awaaz: amb_... wali sab files khud mil jati hain
var _streams := {}                   # naam -> [AudioStream]
var _pool: Array[AudioStreamPlayer] = []
var _loops := {}
var _want := {}                      # loop -> [volume 0..1, pitch]
var _last := {}
var _turn := {}
var _now := {}                       # musalsal awaz -> abhi ki volume 0..1
var _mood: AudioStreamPlayer
var _echo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.add_bus()                              # duniya ki awazein: surang mein goonj
	AudioServer.set_bus_name(1, "World")
	AudioServer.set_bus_send(1, "Master")
	var r := AudioEffectReverb.new()
	r.room_size = 0.75
	r.wet = 0.0
	r.dry = 1.0
	r.damping = 0.4
	AudioServer.add_bus_effect(1, r)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for f in ResourceLoader.list_directory(DIR):
		if not f.ends_with(".ogg"):
			continue
		var n := f.trim_suffix(".ogg")
		var s: AudioStreamOggVorbis = load(DIR + f)
		var cut := n.rfind("_")
		var base := n
		if cut > 0 and n.substr(cut + 1).is_valid_int():
			base = n.left(cut)
		if not _streams.has(base):
			_streams[base] = []
		_streams[base].append(s)
		if n.begins_with("amb_"):
			LOOPS.append(n)
	for n: String in LOOPS:
		var p := AudioStreamPlayer.new()
		var s: AudioStreamOggVorbis = _streams[n][0]
		s.loop = true
		p.stream = s
		p.volume_db = -80.0
		p.bus = "World"
		add_child(p)
		_loops[n] = p
		_want[n] = [0.0, 1.0]
	for i in 24:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_mood = AudioStreamPlayer.new()
	add_child(_mood)
	AudioServer.set_bus_mute(0, Game.mute)


func has(sound: String) -> bool:
	return _streams.has(sound)


## gap: itne second se pehle wohi awaz dobara nahi. ui = goonj ke baghair
func play(sound: String, volume := 0.0, pitch := 1.0, gap := 0.03, ui := false) -> void:
	if not _streams.has(sound):
		push_warning("awaz nahi mili: " + sound)
		return
	var now := Time.get_ticks_msec() * 0.001
	if now - float(_last.get(sound, -9.0)) < gap:
		return
	_last[sound] = now
	var set_: Array = _streams[sound]
	var k := randi() % set_.size()
	if set_.size() > 1 and k == int(_turn.get(sound, -1)):       # wohi file do dafa lagatar nahi
		k = (k + 1) % set_.size()
	_turn[sound] = k
	var best: AudioStreamPlayer = null
	for p in _pool:
		if not p.playing:
			best = p
			break
	if best == null:                                            # sab masroof: sab se purani awaz ki jagah
		best = _pool[0]
		_pool.push_back(_pool.pop_front())
	best.stream = set_[k]
	best.volume_db = volume
	best.pitch_scale = pitch * (1.0 if ui else randf_range(0.95, 1.05))
	best.bus = "Master" if ui else "World"
	best.play()


func ui(sound: String, volume := 0.0, pitch := 1.0) -> void:
	play(sound, volume, pitch, 0.04, true)


## Musalsal awaz: volume 0..1
func loop(n: String, volume: float, pitch := 1.0) -> void:
	_want[n] = [clampf(volume, 0.0, 1.2), pitch]


func quiet() -> void:
	for n: String in LOOPS:
		_want[n][0] = 0.0


func mood(zone: int) -> void:
	_mood.stream = _streams["mood"][zone]
	_mood.volume_db = -12.0
	_mood.play()


## Duniya ki awazein kitni oonchi (home screen par aahista)
func world(db: float) -> void:
	AudioServer.set_bus_volume_db(1, db)


func echo(k: float) -> void:
	_echo = k


func _process(delta: float) -> void:
	var k := 1.0 - exp(-9.0 * delta)
	for n: String in LOOPS:
		var p: AudioStreamPlayer = _loops[n]
		var w: Array = _want[n]
		var now := lerpf(_now.get(n, 0.0), w[0], k)
		_now[n] = now
		if now < 0.004 and w[0] <= 0.0:
			if p.playing:
				p.stop()
				p.volume_db = -80.0
			continue
		if not p.playing:
			p.play(randf() * 0.4)
		var db := linear_to_db(maxf(now, 0.0001))
		if absf(db - p.volume_db) > 0.25:                       # itna farq kaan ko sunai nahi deta: har frame badalna fazool bojh hai
			p.volume_db = db
		p.pitch_scale = maxf(lerpf(p.pitch_scale, w[1], k), 0.05)
	var r: AudioEffectReverb = AudioServer.get_bus_effect(1, 0)
	r.wet = lerpf(r.wet, 0.30 * _echo, 1.0 - exp(-2.0 * delta))


## rev 0..1 = engine ki raftaar. Chaar asal engine ki awazein ek doosre mein milti hain.
func engine(on: bool, rev: float, load_: float, level: int, open := 1.0) -> void:
	if not on:
		for n: String in ["eng_idle", "eng_low", "eng_mid", "eng_high", "eng_growl"]:
			loop(n, 0.0)
		return
	var v := (0.34 + 0.30 * load_) * open
	var a := [_bell(rev, 0.0, 0.26), _bell(rev, 0.30, 0.30), _bell(rev, 0.60, 0.30), _bell(rev, 1.0, 0.36)]
	var i := 0
	for n: String in ["eng_idle", "eng_low", "eng_mid", "eng_high"]:
		loop(n, a[i] * v, 0.80 + 0.42 * rev + 0.02 * level)
		i += 1
	loop("eng_growl", (0.05 + 0.05 * level) * load_ * open, 0.75 + 0.6 * rev)


func _bell(x: float, c: float, w: float) -> float:
	return clampf(1.0 - absf(x - c) / w, 0.0, 1.0)


func set_mute(m: bool) -> void:
	Game.mute = m
	AudioServer.set_bus_mute(0, m)
	Game.save_game()
