extends Control
## Pulsante disegnato sulla griglia: una targa col testo. I pulsanti del motore
## a questa risoluzione vengono troppo grandi, quindi lo disegniamo noi.

const UI := preload("res://scripts/ui.gd")
const Sound := preload("res://scripts/sound.gd")

signal pressed

## Il suono che fa quando viene premuto (vedi sound_bank.gd). Vuoto per le
## targhe che mostrano solo un'informazione.
var sound := "click"

var text := "":
	set(value):
		text = value
		queue_redraw()
var disabled := false:
	set(value):
		disabled = value
		queue_redraw()
## Targa scura: una scelta non attiva, oppure un'informazione che non si preme.
var muted := false:
	set(value):
		muted = value
		queue_redraw()
## Colore della targa quando è attiva.
var fill_color := UI.YELLOW:
	set(value):
		fill_color = value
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
		if not disabled:
			Sound.play("hover")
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
		if sound != "":
			Sound.play(sound)
		pressed.emit()
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var fill := fill_color
	var ink := UI.NAVY
	var border := UI.NAVY
	if muted:
		fill = UI.PANEL
		ink = UI.CREAM
		border = UI.STEEL_DARK
	if disabled and not muted:
		fill = UI.PANEL
		ink = UI.STEEL_DARK
	elif _hover and not disabled:
		fill = UI.CREAM
		ink = UI.NAVY
	var offset := Vector2(1, 1) if _down else Vector2.ZERO
	UI.plate(self, Rect2(rect.position + offset, rect.size), fill, border, 1.0, not _down)
	var font := UI.small() if font_size == UI.SMALL else UI.medium()
	UI.text(self, font, Rect2(offset, size - Vector2(0, 1)), text, font_size, ink)
