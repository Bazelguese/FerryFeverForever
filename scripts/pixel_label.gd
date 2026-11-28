extends Control
## Scritta con bordo scuro disegnato un pixel alla volta: il contorno dei
## caratteri fatto dal motore verrebbe più fine della griglia.

const UI := preload("res://scripts/ui.gd")

var text := "":
	set(value):
		text = value
		queue_redraw()
var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## UI.SMALL, UI.MEDIUM, UI.HUGE oppure UI.MONO_BIG.
var font_size := UI.MEDIUM
var centered := true


static func make(value: String, tint: Color, label_size: int) -> Control:
	var label: Control = (load("res://scripts/pixel_label.gd") as GDScript).new()
	label.set("text", value)
	label.set("color", tint)
	label.set("font_size", label_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func text_width() -> float:
	return UI.width(_font(), text, font_size)


func _font() -> Font:
	if font_size == UI.MONO_BIG:
		return UI.mono()
	return UI.small() if font_size == UI.SMALL else UI.medium()


func _draw() -> void:
	var font := _font()
	var w := text_width()
	var base := Vector2(roundf(-w / 2.0) if centered else 0.0, roundf(font.get_ascent(font_size)))
	for offset: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]:
		draw_string(font, base + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UI.BLACK)
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
