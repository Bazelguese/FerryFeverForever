extends Control
## Pulsante disegnato sulla griglia: una targa col testo. I pulsanti del motore
## a questa risoluzione vengono troppo grandi, quindi lo disegniamo noi.

const UI := preload("res://scripts/ui.gd")

signal pressed

var text := "":
	set(value):
		text = value
		queue_redraw()
var disabled := false:
	set(value):
		disabled = value
		queue_redraw()
## UI.SMALL oppure UI.MEDIUM.
var font_size := UI.MEDIUM
var _hover := false
var _down := false


static func make(label: String, label_size: int = UI.MEDIUM) -> Control:
	var b: Control = (load("res://scripts/plate_button.gd") as GDScript).new()
	b.set("text", label)
	b.set("font_size", label_size)
	return b


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		_down = false
		queue_redraw())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _gui_input(event: InputEvent) -> void:
	if disabled or not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		_down = true
	elif _down:
		_down = false
		pressed.emit()
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var fill := UI.YELLOW
	if disabled:
		fill = UI.PANEL
	elif _hover:
		fill = UI.CREAM
	var offset := Vector2(1, 1) if _down else Vector2.ZERO
	UI.plate(self, Rect2(rect.position + offset, rect.size), fill, UI.NAVY, 1.0, not _down)
	var font := UI.small() if font_size == UI.SMALL else UI.medium()
	UI.text(self, font, Rect2(offset, size - Vector2(0, 1)), text, font_size, UI.STEEL_DARK if disabled else UI.NAVY)
