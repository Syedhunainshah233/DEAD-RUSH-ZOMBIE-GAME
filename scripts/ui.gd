class_name Ui
## UI KA NAAP: har screen isi se banti hai. Sab faasle 8 ke hisab se, sab kinare ek line mein.

const PAD := 24.0                    # screen ke kinare se faasla
const GAP := 16.0                    # do dabbon ke darmiyan
const BACK := Color(0.075, 0.068, 0.062, 0.88)
const LINE := Color(1.0, 0.94, 0.86, 0.14)
const SLOT := Color(1.0, 0.94, 0.86, 0.11)
static var _icons := {}


## Notch wale phone par kinare thore andar
static func area(c: Control) -> Rect2:
	var s := c.size
	var l := PAD
	var r := PAD
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var full := DisplayServer.window_get_size()
		if full.x > 0 and safe.size.x > 0:
			var k := s.x / full.x
			l = maxf(PAD, safe.position.x * k + 8.0)
			r = maxf(PAD, (full.x - safe.end.x) * k + 8.0)
	return Rect2(l, PAD, s.x - l - r, s.y - PAD * 2.0)


static func icon(ci: CanvasItem, n: String, center: Vector2, size: float, col := Color.WHITE) -> void:
	if not _icons.has(n):
		_icons[n] = load("res://assets/ui/%s.svg" % n)
	ci.draw_texture_rect(_icons[n], Rect2(center - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, col)


static func skin(n: String) -> Texture2D:
	if not _icons.has(n):
		_icons[n] = load("res://assets/ui/%s.webp" % n)
	return _icons[n]


## Lohe ki patti 9 hisson mein: kone apne size par rehte hain, sirf beech phailta hai
static func patch(ci: CanvasItem, n: String, r: Rect2, src: float, dst: float, col := Color.WHITE) -> void:
	var t := skin(n)
	var ts := t.get_size()
	dst = minf(dst, minf(r.size.x, r.size.y) * 0.5)
	var sx := [0.0, src, ts.x - src, ts.x]
	var sy := [0.0, src, ts.y - src, ts.y]
	var dx := [r.position.x, r.position.x + dst, r.end.x - dst, r.end.x]
	var dy := [r.position.y, r.position.y + dst, r.end.y - dst, r.end.y]
	for j in 3:
		for i in 3:
			var d := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
			if d.size.x > 0.01 and d.size.y > 0.01:
				ci.draw_texture_rect_region(t, d, Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j]), col)


## Dabba: gehra loha, bolt lage kone. border = halki roshni wali lakeer, back = andar ka rang
static func box(ci: CanvasItem, r: Rect2, border := LINE, back := BACK) -> void:
	var k := clampf(minf(r.size.x, r.size.y) * 0.24, 12.0, 26.0)
	Art.panel(ci, Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.42 * back.a), Color.TRANSPARENT, int(k * 0.8))
	patch(ci, "panel", r, 44.0, k, Color(1, 1, 1, minf(back.a * 1.08, 1.0)))
	if back.r > BACK.r + 0.02:
		Art.panel(ci, r.grow(-k * 0.34), Color(back.r, back.g, back.b, back.a * 0.62), Color.TRANSPARENT, int(k * 0.5))
	if border != LINE:
		Art.panel(ci, r.grow(-k * 0.34), Color.TRANSPARENT, border, int(k * 0.5), 2)


## Bara button: main = peela loha, warna gehra loha
static func button(ci: CanvasItem, r: Rect2, label: String, ic := "", main := false, down := false, fs := 28) -> void:
	Art.panel(ci, Rect2(r.position + Vector2(0, 5), r.size), Color(0, 0, 0, 0.5), Color.TRANSPARENT, 10)
	if down:
		r.position.y += 3.0
	patch(ci, "btn_gold" if main else "btn_dark", r, 50.0, clampf(r.size.y * 0.29, 14.0, 26.0), Color(0.82, 0.82, 0.82) if down else Color.WHITE)
	var w := Art.width(label, fs) if label != "" else 0.0
	var iw := fs * 1.05 if ic != "" else 0.0
	var gap := 12.0 if ic != "" and label != "" else 0.0
	var x := r.get_center().x - (w + iw + gap) * 0.5
	# likhai lohe mein khudi hui: neeche halki, oopar gehri
	for pass_: Array in ([[Vector2(0, 1.6), Color(1.0, 0.93, 0.70, 0.55)], [Vector2.ZERO, Color("1d1408")]] if main else [[Vector2(0, 2), Color(0, 0, 0, 0.75)], [Vector2.ZERO, Art.PAPER]]):
		var c := r.get_center() + (pass_[0] as Vector2)
		if ic != "":
			icon(ci, ic, Vector2(x + iw * 0.5, c.y), iw, pass_[1])
		if label != "":
			Art.text(ci, label, Vector2(x + iw + gap, c.y), fs, pass_[1])


## Paimana: lohe ka khana, andar chamakte sheeshe ke tukre
static func bar(ci: CanvasItem, r: Rect2, v: float, col: Color) -> void:
	v = clampf(v, 0.0, 1.0)
	if r.size.y < 9.0:                    # patli lakeer
		var rad := int(r.size.y * 0.5)
		Art.panel(ci, r, Color(0, 0, 0, 0.65), Color.TRANSPARENT, rad)
		if v * r.size.x >= r.size.y:
			Art.panel(ci, Rect2(r.position, Vector2(r.size.x * v, r.size.y)), col, Color.TRANSPARENT, rad)
		return
	patch(ci, "slot", r.grow(4.0), 28.0, minf(r.size.y * 0.5 + 2.0, 14.0))
	var n := maxi(roundi(r.size.x / 11.0), 4)
	var w := r.size.x / n
	var full := v * n
	for i in n:
		var a := clampf(full - i, 0.0, 1.0)
		var c := col.lerp(Color.WHITE, 0.10) if a > 0.0 else Color(col.r * 0.25, col.g * 0.25, col.b * 0.25)
		c.a = lerpf(0.35, 1.0, a) if a > 0.0 else 0.30
		ci.draw_texture_rect(skin("seg"), Rect2(r.position.x + i * w + 1.0, r.position.y, w - 2.0, r.size.y), false, c)


## Ghoomne wale number, purane meter ki tarah. right = daayan kinara, wapas: kitni chaurai li
static func drums(ci: CanvasItem, right: Vector2, n: float, least: int, h: float) -> float:
	var count := maxi(least, str(int(n)).length())
	var w := h * 0.62
	var t := skin("digits")
	var ch := t.get_height() / 11.0
	var roll := smoothstep(0.72, 1.0, fposmod(n, 1.0))        # pahiya ginti par ruk kar agle par ghoomta hai
	var x := right.x
	Art.panel(ci, Rect2(x - count * w - 3.0, right.y - h * 0.5 - 3.0, count * w + 6.0, h + 6.0), Color(0.02, 0.018, 0.016), Color(1, 1, 1, 0.13), 4, 1)
	var whole := int(n)
	for i in count:
		var d := whole % 10
		x -= w
		var dim := 1.0 if whole > 0 or i == 0 else 0.42
		ci.draw_texture_rect_region(t, Rect2(x + 0.5, right.y - h * 0.5, w - 1.0, h), Rect2(0, (d + roll) * ch, t.get_width(), ch), Color(dim, dim, dim))
		ci.draw_texture_rect(skin("drum"), Rect2(x, right.y - h * 0.5, w, h), false)
		roll = roll if d == 9 else 0.0                       # agla tabhi ghoomta hai jab pichla 9 se guzre
		whole /= 10
	return count * w


static func money(ci: CanvasItem, r: Rect2, n: float) -> void:
	box(ci, r)
	var h := 32.0
	var count := maxi(5, str(int(n)).length())
	var w := count * h * 0.62 + 46.0
	var x := r.get_center().x + w * 0.5
	drums(ci, Vector2(x, r.get_center().y), n, 5, h)
	ci.draw_texture_rect(skin("coin"), Rect2(x - w - 2.0, r.get_center().y - 18.0, 36.0, 36.0), false)


## Chhota keyboard ka button
static func key(ci: CanvasItem, c: Vector2, label: String, fs := 15) -> void:
	var w := maxf(Art.width(label, fs) + 12.0, 24.0)
	var r := Rect2(c.x - w * 0.5, c.y - 11.0, w, 22.0)
	Art.panel(ci, Rect2(r.position + Vector2(0, 2), r.size), Color(0, 0, 0, 0.7), Color.TRANSPARENT, 5)
	Art.panel(ci, r, Color(0.86, 0.83, 0.76), Color(1, 1, 1, 0.8), 5, 1)
	Art.text(ci, label, c, fs, Art.INK, 1)


static func toggle(ci: CanvasItem, r: Rect2, name_: String, on: bool, yes: String, no: String) -> void:
	box(ci, r, Color(Art.GREEN, 0.7) if on else LINE, Color(0.13, 0.12, 0.11, 0.95))
	Art.text(ci, name_, Vector2(r.get_center().x, r.position.y + 24), 18, Art.DIM, 1)
	Art.text(ci, yes if on else no, Vector2(r.get_center().x, r.position.y + 48), 24, Art.GREEN if on else Art.PAPER, 1)
