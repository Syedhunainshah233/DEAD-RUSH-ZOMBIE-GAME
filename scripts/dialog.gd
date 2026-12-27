class_name Dialog
extends Control
## "SAB MITA DEIN?" wala sawal. Hamesha apni screen ka AAKHRI child hai, is liye gaari ya koi aur cheez is ke oopar nahi aati.

signal erased


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open() -> void:
	visible = true
	Sfx.ui("ui_open", -8.0)
	queue_redraw()


func rects() -> Dictionary:
	var p := _box()
	return {"erase": Rect2(p.position.x + 32, p.end.y - 96, 200, 64), "keep": Rect2(p.end.x - 232, p.end.y - 96, 200, 64)}


func _box() -> Rect2:
	return Rect2(roundf(size.x * 0.5 - 256), roundf(size.y * 0.5 - 128), 512, 256)


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or Ads.busy:
		return
	if e is InputEventScreenTouch and e.pressed:
		get_viewport().set_input_as_handled()                # pehle, kyun ke ERASE poora manzar naya bana deta hai
		var all := rects()
		for n: String in all:
			if all[n].has_point(e.position):
				_press(n)
				return
	elif e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		if e.keycode == KEY_ESCAPE:
			_press("keep")


func _press(n: String) -> void:
	visible = false
	Sfx.ui("ui_click", -4.0)
	if n == "erase":
		var was := Game.stage
		Game.reset()
		if was != 0:                           # LEVEL 1 ki duniya naye sire se banani hai
			Game.go = "garage" if get_parent() is Garage else ""
			Sfx.quiet()
			Areas.also = -1
			get_tree().reload_current_scene()
		erased.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.02, 0.78))
	var q := _box()
	Ui.box(self, q, Color(Art.RED, 0.6), Color(0.075, 0.068, 0.062, 1.0))
	Art.text(self, "ERASE ALL PROGRESS?", Vector2(size.x * 0.5, q.position.y + 56), 38, Art.PAPER, 1)
	Art.text(self, "Money, upgrades and checkpoints will be lost.", Vector2(size.x * 0.5, q.position.y + 106), 22, Art.DIM, 1, Art.TEXT)
	var r := rects()
	Ui.button(self, r.erase, "ERASE", "trash")
	Ui.button(self, r.keep, "KEEP", "check", true)
