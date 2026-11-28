extends "res://scripts/plate_button.gd"
## Pulsante nello stile dell'interfaccia di scontro: solo un bordo sottile.
## Sotto il puntatore si accende, premuto si riempie.


static func create(label: String, label_size: int = UI.MEDIUM) -> Control:
	var b: Control = (load("res://scripts/line_button.gd") as GDScript).new()
	b.set("text", label)
	b.set("font_size", label_size)
	return b


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var edge := UI.AMBER
	if fill_color == UI.CORAL:
		edge = UI.RED
	var ink := edge
	if muted:
		edge = UI.FAINT
		ink = UI.DIM
	if disabled and not muted:
		edge = UI.FAINT
		ink = UI.FAINT
	var active := not disabled
	if _hover and active:
		UI.glow(self, size / 2.0, int(size.x * 0.55), Color(UI.AMBER, 0.3))
		edge = UI.BONE
		ink = UI.BONE
	elif _hover:
		ink = UI.BONE
	var pressed_in := _down and active
	UI.frame_box(self, rect, edge, edge if pressed_in else Color(UI.BLACK, 0.85))
	if pressed_in:
		ink = UI.BLACK
	if font_size == UI.SMALL:
		UI.text(self, UI.small(), Rect2(Vector2.ZERO, size - Vector2(0, 1)), text, UI.SMALL, ink)
	else:
		var w := UI.mono_width(text)
		UI.mono_text(self, (size.x - w) / 2.0, roundf(size.y / 2.0) + 4.0, text, ink, UI.MONO, false)
