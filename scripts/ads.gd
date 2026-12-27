extends CanvasLayer
## ADS (autoload "Ads"): Google AdMob, "AdMob" plugin (Poing Studios). Sirf Android app mein; PC par yeh sab khamosh rehta hai.
##
##   Home screen .............. banner (oopar daayen, buttons se door)
##   App khulna / wapas aana .. app open, loading screen par
##   Result page ke baad ...... interstitial, HAR BAR: DRIVE AGAIN, GARAGE, NEXT LEVEL, MENU ya BACK dabane par (Ads.after_result)
##   START, DRIVE, RESTART .... koi ad nahi, match foran
##   Checkpoint ............... interstitial, garage khulne se pehle (Ads.checkpoint)
##   Nateeja .................. native ad, aur "DOUBLE MONEY" (rewarded interstitial, khiladi khud dabaye)
##   Garage ................... "FREE CASH" (rewarded, khiladi khud dabaye)
##
## RESULT PAGE KE BAAD WALA AD: SyedTechdevelopers ka faisla (27 Dec 2026, version 3.1.2). Google Play ki "Ads" policy level ke shuru mein poori screen ka ad mana karti hai,
## aur score screen ke baad wale ad ki misaal deti hai. AD_BEFORE_MATCH = true par yehi ad wapas START / DRIVE ke click par aa jata hai (3.1.1 jaisa).
##
## GOOGLE KE BAQI USOOL, in ko mat todna:
##   - Chalte match mein koi ad nahi (playing = true).
##   - Ad se pehle parda aur khaali ungliyan: khiladi GAS dabate dabate ad par click na kar de.
##   - Inaam wala ad sirf khiladi ki marzi se.
##   - Apne ads par khud kabhi click mat karna: AdMob account band ho sakta hai.

const IDS := {
	"open": "ca-app-pub-7604050653942088/1787003463",
	"banner": "ca-app-pub-7604050653942088/7604317252",
	"interstitial": "ca-app-pub-7604050653942088/9937314040",
	"bonus": "ca-app-pub-7604050653942088/7342582477",          # rewarded interstitial
	"rewarded": "ca-app-pub-7604050653942088/3096573527",
	"native": "ca-app-pub-7604050653942088/9049260862",
}
## Google ke apne namoona ads: sirf emulator wali test build mein (export feature "emulator_test")
const SAMPLE_IDS := {
	"open": "ca-app-pub-3940256099942544/9257395921",
	"banner": "ca-app-pub-3940256099942544/6300978111",
	"interstitial": "ca-app-pub-3940256099942544/1033173712",
	"bonus": "ca-app-pub-3940256099942544/5354046379",
	"rewarded": "ca-app-pub-3940256099942544/5224354917",
	"native": "ca-app-pub-3940256099942544/2247696110",
	"native_video": "ca-app-pub-3940256099942544/1044960115",
}
const FULL := ["open", "interstitial", "rewarded", "bonus"]
const MAX_AGE := 3000.0              # itne second purana ad phenk kar naya
const AD_BEFORE_MATCH := false       # true: START / DRIVE ke har click par ad. false: result page ka button dabane par ad
const GAP := 60.0                    # app open aur match ke baad wale ad se pehle kam se kam itne second
const GAP_CHECK := 25.0              # checkpoint
const CALM := 2                      # pehle itne match app khulne par ad nahi
const AWAY := 30.0                   # itne second bahar reh kar aaye to app open
const WAIT := 1.3                    # "PLEASE WAIT" kitni der
const HOLD := 0.5                    # START / DRIVE ke baad ad se pehle parda kitni der
const PATIENCE := 6.0                # ad abhi load ho raha ho to itne second tak intezar, phir match
const FREE_EVERY := 180.0            # FREE CASH kitni der baad dobara
const POLICY := "https://syedhunainshah233.github.io/dead-rush/privacy.html"
const TERMS := "https://syedhunainshah233.github.io/dead-rush/terms.html"

signal _closed

var live := false                    # plugin maujood hai (Android)
var fake := false                    # PC par jaanch ke liye: MOCK_ADS=1
var playing := false                 # match chal raha hai: koi ad nahi
var busy := false                    # ad ya us ka parda screen par hai
var booted := false                  # app khulne wala hissa ho chuka
var free_at := -FREE_EVERY           # aakhri FREE CASH kab liya
var _started := false
var _up := false                     # AdMob tayyar. Is se pehle ek bhi ad mangi to Google ka hissa game band kar deta hai
var _ids: Dictionary = IDS
var _ads := {}                       # kind -> ad
var _born := {}
var _loading := {}
var _wait := {}                      # kind -> fail hone par kitni der baad dobara
var _again := {}
var _earned := false
var _count := 0
var _last := -999.0                  # aakhri poori screen wala ad kab band hua
var _away := 0.0
var _fingers := {}
var _fps := 60
var _cover: Control
var _banner: AdView
var _banner_want := false
var _banner_ok := false              # banner load ho chuka
var _native: NativeOverlayAd
var _native_ok := false
var _native_drawn := false
var _native_on := false
var _native_tries := 0


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("emulator_test"):
		_ids = SAMPLE_IDS
	get_tree().root.window_input.connect(_finger)
	live = Engine.has_singleton("PoingGodotAdMob")
	fake = not live and OS.has_environment("MOCK_ADS")
	if fake:
		_up = true


func now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Sirf emulator wali test build ki log mein
func _say(s: String) -> void:
	if _ids == SAMPLE_IDS:
		print("ADS %.1f: %s" % [now(), s])


# ------------------------------------------------------------- SHURU: ijazat (GDPR), phir AdMob
## done: ijazat ka sawal nimat gaya
func start() -> void:
	if _started:
		return
	_started = true
	if not live:
		return
	var info := UserMessagingPlatform.consent_information
	info.update(ConsentRequestParameters.new(), func() -> void:
		if info.get_is_consent_form_available() and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
			while playing or busy:               # match ke beech form na khule
				await get_tree().process_frame
			UserMessagingPlatform.load_consent_form(func(form: ConsentForm) -> void:
				form.show(func(_e: FormError) -> void: _init_ads()), func(_e: FormError) -> void: _init_ads())
		else:
			_init_ads(), func(_e: FormError) -> void: _init_ads())


func _init_ads() -> void:
	var conf := RequestConfiguration.new()
	conf.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_T      # game 13+ hai: is se sakht ads nahi
	MobileAds.set_request_configuration(conf)
	var done := OnInitializationCompleteListener.new()
	done.on_initialization_complete = func(_s: InitializationStatus) -> void:
		_up = true
		for kind: String in FULL:
			_load(kind)
		_load_native()
		if _banner_want:
			_show_banner()
	MobileAds.initialize(done)


## Settings mein "AD CHOICES" dikhana hai? (Europe wagaira)
func has_choices() -> bool:
	return live and UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_choices() -> void:
	if live:
		UserMessagingPlatform.show_privacy_options_form()


# ------------------------------------------------------------- LOAD
func _load(kind: String) -> void:
	if not live or not _up or _loading.get(kind, false) or _ads.has(kind) or now() < _again.get(kind, 0.0):
		return
	_loading[kind] = true
	var good := func(ad: Variant) -> void:
		_say(kind + " mila")
		_loading[kind] = false
		_wait[kind] = 0.0
		_ads[kind] = ad
		_born[kind] = now()
	var bad := func(e: LoadAdError) -> void:
		_say(kind + " nahi mila: " + e.message)
		_loading[kind] = false
		_retry(kind, _load.bind(kind))
	var ask := AdRequest.new()
	match kind:
		"open":
			var c := AppOpenAdLoadCallback.new()
			c.on_ad_loaded = good
			c.on_ad_failed_to_load = bad
			AppOpenAdLoader.new().load(_ids.open, ask, c)
		"interstitial":
			var c := InterstitialAdLoadCallback.new()
			c.on_ad_loaded = good
			c.on_ad_failed_to_load = bad
			InterstitialAdLoader.new().load(_ids.interstitial, ask, c)
		"rewarded":
			var c := RewardedAdLoadCallback.new()
			c.on_ad_loaded = good
			c.on_ad_failed_to_load = bad
			RewardedAdLoader.new().load(_ids.rewarded, ask, c)
		"bonus":
			var c := RewardedInterstitialAdLoadCallback.new()
			c.on_ad_loaded = good
			c.on_ad_failed_to_load = bad
			RewardedInterstitialAdLoader.new().load(_ids.bonus, ask, c)


## Ad na mila (net band, ya Google ke paas ad nahi): 15, 30, 60 ... 240 second baad dobara
func _retry(kind: String, again: Callable) -> void:
	_again[kind] = now() + 2.0
	_wait[kind] = clampf(_wait.get(kind, 0.0) * 2.0, 15.0, 240.0)
	get_tree().create_timer(_wait[kind]).timeout.connect(again)


func can(kind: String) -> bool:
	if fake:
		return true
	if not _ads.has(kind):
		return false
	if now() - _born[kind] > MAX_AGE:
		_ads[kind].destroy()
		_ads.erase(kind)
		_load(kind)
		return false
	return true


# ------------------------------------------------------------- KHUD CHALNE WALE ADS
## Sirf jab AD_BEFORE_MATCH = true ho: START, DRIVE ya DRIVE AGAIN par 1 ad, phir match
func before_match() -> void:
	if AD_BEFORE_MATCH:
		await _always("AD, THEN YOUR MATCH STARTS")


## Result page ka button dabane par: har bar 1 ad, phir garage ya agla match
func after_result() -> void:
	if not AD_BEFORE_MATCH:
		await _always("AD, THEN YOU CONTINUE")


## 1 ad. Net band ho ya Google ke paas ad na ho to game foran aage chalti hai, kabhi ruki nahi rehti
func _always(text: String) -> void:
	if busy or playing or not (live or fake):
		return
	busy = true
	var t := now()
	var most := PATIENCE if _ids == IDS else 45.0      # emulator bohat dheema hai
	_load("interstitial")
	if not can("interstitial"):
		_curtain("LOADING")
	while now() - t < most and not can("interstitial") and (not _up or _loading.get("interstitial", false)):
		await get_tree().process_frame
	if can("interstitial"):
		t = now()
		_curtain(text)
		while now() - t < HOLD or (not _fingers.is_empty() and now() - t < PATIENCE):
			await get_tree().process_frame
		await _show("interstitial")
	else:
		_say("ad nahi mila, game aage chali")
	busy = false
	_curtain("")


## Checkpoint par garage khulne se pehle
func checkpoint() -> void:
	if now() - _last >= GAP_CHECK:
		await _between()


func _between() -> void:
	if busy or playing or not (live or fake) or not can("interstitial"):
		return
	await _please_wait()
	await _show("interstitial")
	_curtain("")


## App khulte waqt, loading screen par. Pehli dafa khelne wale ko nahi
func app_open(patience := 5.0) -> void:
	if not (live or fake):
		return
	_curtain("LOADING", true)
	busy = true
	await get_tree().create_timer(0.5, true, false, true).timeout
	start()
	if _ids == SAMPLE_IDS:                   # emulator bohat dheema hai
		patience = 45.0
	if Game.runs > CALM:
		var until := now() + patience
		while now() < until and not can("open"):
			await get_tree().process_frame
		if can("open"):
			await _show("open")
	busy = false
	_curtain("")


## Khiladi ne khud button dabaya. true = inaam mila
func reward(first: String) -> bool:
	var second := "rewarded" if first == "bonus" else "bonus"
	var kind := first if can(first) else second
	if busy or playing or not can(kind):
		return false
	return await _show(kind)


func can_reward() -> bool:
	return not busy and (can("rewarded") or can("bonus"))


func free_left() -> float:
	return maxf(FREE_EVERY - (now() - free_at), 0.0)


# ------------------------------------------------------------- DIKHANA
func _show(kind: String) -> bool:
	busy = true
	_count += 1
	_earned = false
	_cards(false)
	var was := get_tree().paused
	get_tree().paused = true
	_rest(true)
	AudioServer.set_bus_mute(0, true)
	var gift := kind == "rewarded" or kind == "bonus"
	if fake:
		await _pretend(kind)
	else:
		var ad: Variant = _ads[kind]
		_ads.erase(kind)
		var c: FullScreenContentCallback = ad.full_screen_content_callback
		c.on_ad_dismissed_full_screen_content = func() -> void: _closed.emit()
		c.on_ad_failed_to_show_full_screen_content = func(_e: AdError) -> void: _closed.emit()
		if gift:
			var l := OnUserEarnedRewardListener.new()
			l.on_user_earned_reward = func(_r: RewardedItem) -> void: _earned = true
			ad.show(l)
		else:
			_earned = true
			ad.show()
		await _closed
		if gift and not _earned:                # kabhi inaam ki khabar ad band hone ke zara baad aati hai
			await get_tree().create_timer(0.4, true, false, true).timeout
		ad.destroy()
		_load(kind)
	AudioServer.set_bus_mute(0, Game.mute)
	_rest(false)
	get_tree().paused = was
	busy = false
	_fingers = {}
	_last = now()
	_cards(true)
	return _earned


## Ad ke peeche game har frame dobara nahi banti: phone ki poori taqat ad ko milti hai, ad foran khulta aur band hota hai
func _rest(on: bool) -> void:
	if fake:
		return
	if on:
		_fps = Engine.max_fps
	Engine.max_fps = 15 if on else _fps
	OS.low_processor_usage_mode = on
	if is_instance_valid(_cover):
		_cover.set_process(not on)


func _finger(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed: _fingers[e.index] = true
		else: _fingers.erase(e.index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_away = now()
		_fingers = {}
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if live and _up and not busy and not playing and Game.runs > CALM and _away > 0.0 and now() - _away > AWAY and now() - _last > GAP and can("open"):
			_show.call_deferred("open")
		_away = 0.0
		if live and busy:                        # ad ja chuka magar khabar na aaye: game kabhi na atke
			var which := _count
			await get_tree().create_timer(3.0, true, false, true).timeout
			if busy and which == _count:
				_closed.emit()


# ------------------------------------------------------------- PARDA
## Ad se pehle zara ruko: ungliyan button se uth jayein
func _please_wait() -> void:
	busy = true
	_curtain("PLEASE WAIT")
	var t := now()
	while now() - t < WAIT or (not _fingers.is_empty() and now() - t < WAIT + 2.0):
		await get_tree().process_frame


func _curtain(text: String, splash := false) -> void:
	if is_instance_valid(_cover):
		_cover.queue_free()
	_cover = null
	if text == "":
		return
	_cover = Curtain.new()
	_cover.text = text
	_cover.splash = splash
	add_child(_cover)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


class Curtain extends Control:
	var text := ""
	var splash := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.03, 1.0 if splash else minf(_t * 5.0, 0.86)))
		var c := size * 0.5
		if splash:
			var t: Texture2D = Ui.skin("logo")
			var k := minf(size.x * 0.55 / t.get_width(), size.y * 0.55 / t.get_height())
			draw_texture_rect(t, Rect2(c - t.get_size() * k * 0.5 - Vector2(0, 60), t.get_size() * k), false)
			c.y = size.y - 120.0
		Art.text(self, text, c, 30, Art.PAPER, 1)
		var w := 260.0
		Art.panel(self, Rect2(c.x - w * 0.5, c.y + 32.0, w, 8.0), Color(1, 1, 1, 0.12), Color.TRANSPARENT, 4)
		var u := fposmod(_t * 0.8, 1.0)
		var a := maxf(u * 1.4 - 0.4, 0.0) * w
		var b := minf(u * 1.4, 1.0) * w
		if b - a > 8.0:
			Art.panel(self, Rect2(c.x - w * 0.5 + a, c.y + 32.0, b - a, 8.0), Art.GOLD, Color.TRANSPARENT, 4)


# ------------------------------------------------------------- BANNER (home) aur NATIVE (nateeja)
## Home screen har frame bulati hai
func banner(on: bool) -> void:
	if on == _banner_want:
		return
	_banner_want = on
	if on and _up and not busy:
		_show_banner()
	elif _banner:
		_banner.hide()


func _show_banner() -> void:
	if not live:
		return
	if _banner == null:
		_banner = AdView.new(_ids.banner, AdSize.BANNER, AdPosition.TOP_RIGHT)
		_banner.ad_listener.on_ad_loaded = func() -> void:
			_banner_ok = true
			if not _banner_want or busy:
				_banner.hide()
		_banner.ad_listener.on_ad_failed_to_load = func(_e: LoadAdError) -> void:
			_retry("banner", func() -> void: _banner.load_ad(AdRequest.new()))
		_banner.load_ad(AdRequest.new())
	_banner.show()


## Banner ne home screen ke oopar kitni jagah li (screen ke apne naap mein)
func banner_space() -> float:
	if fake:
		return 90.0 if _banner_want else 0.0
	return 50.0 * unit() if _banner_want and _banner_ok else 0.0


## 1 dp = kitne game pixel
func unit() -> float:
	var win := DisplayServer.window_get_size()
	if fake or win.x <= 0:
		return 1.8
	return DisplayServer.screen_get_dpi() / 160.0 * get_viewport().get_visible_rect().size.x / win.x


func _load_native() -> void:
	if not live or not _up or _native != null or _loading.get("native", false):
		return
	_loading.native = true
	_native_tries += 1                       # emulator: Google ka namoona kabhi khaali aata hai, to doosra namoona
	var id: String = _ids.native if _native_tries % 2 == 1 or not _ids.has("native_video") else _ids.native_video
	_say("native manga " + id.right(10))
	NativeOverlayAd.load(id, AdRequest.new(), NativeAdOptions.new(), func(ad: NativeOverlayAd, e: LoadAdError) -> void:
		_loading.native = false
		_say("native mila" if ad else "native nahi mila: " + (e.message if e else "?"))
		if ad == null:
			_retry("native", _load_native)
			return
		_wait.native = 0.0
		_native = ad
		_native_ok = true
		_native_drawn = false)


func has_native() -> bool:
	return _native_ok or fake


## Nateeje ke daayen khaali jagah mein. r = jagah, screen ke apne naap mein
func native(r: Rect2) -> void:
	if not _native_ok or _native_on:
		return
	_native_on = true
	_native_drawn = true
	var u := unit()
	var style := NativeTemplateStyle.new()
	style.template_id = NativeTemplateStyle.MEDIUM
	style.main_background_color = Color("201d1a")
	style.primary_text = _words(Color("f2ead9"), 15)
	style.secondary_text = _words(Color("b9ae9c"), 12)
	style.tertiary_text = _words(Color("b9ae9c"), 12)
	style.call_to_action_text = _words(Color("1d1408"), 15, Color("f0b429"))
	_say("native dikhao %s u %.2f" % [r, u])
	_native.on_template_rendered = func() -> void: _say("native bana %d x %d" % [_native.get_template_width_in_pixels(), _native.get_template_height_in_pixels()])
	_native.render_template(style, AdPosition.custom(int(r.position.x / u), int(r.position.y / u)), AdSize.new(int(r.size.x / u), int(r.size.y / u)))


func _words(col: Color, fs: int, back: Variant = null) -> NativeTemplateTextStyle:
	var t := NativeTemplateTextStyle.new()
	t.text_color = col
	t.font_size = fs
	if back != null:
		t.background_color = back
	return t


## Ek dafa dekha hua native ad phenk do, agle nateeje ke liye naya
func native_off() -> void:
	if not _native_on:
		return
	_native_on = false
	_native.destroy()
	_native = null
	_native_ok = false
	_load_native()


## Poori screen ka ad aaye to chhote ads chhup jayein
func _cards(on: bool) -> void:
	if _banner:
		if on and _banner_want: _banner.show()
		else: _banner.hide()
	if _native and _native_drawn:
		if on and _native_on: _native.show()
		else: _native.hide()


# ------------------------------------------------------------- PC PAR JAANCH (MOCK_ADS=1)
func _pretend(kind: String) -> void:
	_curtain("TEST AD: " + kind.to_upper())
	await get_tree().create_timer(1.0, true, false, true).timeout
	_earned = true
	_curtain("")
