extends Control
## Una carta, disegnata a codice nello stile delle targhe.

const CardDB := preload("res://scripts/card_db.gd")
const Roster := preload("res://scripts/roster.gd")
const UI := preload("res://scripts/ui.gd")

signal chosen(view: Control)

const SIZE := Vector2(152, 212)

const ICONS := {
	"damage": [
		"....mmmmm..",
		"..mmm...mm.",
		".mm.....hmm",
		".......hh.m",
		"......hh...",
		".....hh....",
		"....hh.....",
		"...hh......",
		"..hh.......",
		".hh........",
		"hh.........",
	],
	"block": [
		"bbbbbbbbbbb",
		"bcccccccccb",
		"bcwwcccccsb",
		"bcwcccccssb",
		"bcccccccssb",
		"bccccccsssb",
		".bcccccssb.",
		".bccccsssb.",
		"..bccsssb..",
		"...bcssb...",
		"....bbb....",
	],
	"speed": [
		"...........",
		"t..t..t....",
		"tt.tt.tt...",
		".tt.tt.tt..",
		"..tt.tt.tt.",
		"...tt.tt.tt",
		"..tt.tt.tt.",
		".tt.tt.tt..",
		"tt.tt.tt...",
		"t..t..t....",
		"...........",
	],
	"draw": [
		"...........",
		"..kkkkkk...",
		"..kppppkkk.",
		"..kppppkpk.",
		"..kppppkpk.",
		"..kppppkpk.",
		"..kppppkpk.",
		"..kkkkkkpk.",
		"....kppppk.",
		"....kkkkkk.",
		"...........",
	],
}
const ICON_COLORS := {
	"m": Color("dfe6ff"), "h": Color("9a5a22"),
	"b": Color("7fd4ff"), "c": Color("3f6fd0"), "s": Color("2b4a9c"), "w": Color("dff4ff"),
	"t": Color("35e0b0"), "k": Color("c98a12"), "p": Color("f4e6c2"),
}

var card_id := ""
## Faccia mostrata: "rail" (in corsa) oppure "foot" (a piedi).
var scenario := "rail"
var cost := 0
var playable := true
var base_rotation := 0.0
var hovered := false
var _hover_tween: Tween


func setup(id: String, scenario_name: String, can_play: bool = true, shown_cost: int = -1) -> void:
	card_id = id
	scenario = scenario_name
	cost = CardDB.cost(id, scenario) if shown_cost < 0 else shown_cost
	playable = can_play
	# Passando sopra la carta si leggono entrambe le facce.
	tooltip_text = CardDB.describe(id)
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = Vector2(SIZE.x / 2.0, SIZE.y)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	queue_redraw()


func accent() -> Color:
	return UI.STEEL if Roster.is_vehicle(CardDB.get_card(card_id)["owner"]) else UI.YELLOW


## Un nome che non sta su una riga viene diviso allo spazio più centrale.
func _split_name(text: String, font: Font) -> Array[String]:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x <= 106.0 or not text.contains(" "):
		return [text]
	var best := -1
	for i in text.length():
		if text[i] == " " and (best < 0 or absi(i - text.length() / 2) < absi(best - text.length() / 2)):
			best = i
	return [text.substr(0, best), text.substr(best + 1)]


func _on_hover(value: bool) -> void:
	hovered = value
	z_index = 10 if value else 0
	if _hover_tween:
		_hover_tween.kill()
	_hover_tween = create_tween().set_parallel()
	_hover_tween.tween_property(self, "scale", Vector2.ONE * (1.22 if value else 1.0), 0.1)
	_hover_tween.tween_property(self, "rotation", 0.0 if value else base_rotation, 0.1)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if playable:
			chosen.emit(self)
		else:
			var tween := create_tween()
			tween.tween_property(self, "rotation", base_rotation + 0.06, 0.04)
			tween.tween_property(self, "rotation", base_rotation - 0.06, 0.06)
			tween.tween_property(self, "rotation", base_rotation, 0.04)


func _draw() -> void:
	var card := CardDB.get_card(card_id)
	var card_name := CardDB.face_name(card_id, scenario)
	var color := accent()
	var title := UI.title()

	UI.plate(self, Rect2(Vector2.ZERO, SIZE), UI.PANEL, UI.CREAM if hovered and playable else color)

	# Targa del nome e costo. Il costo scontato è in verde.
	draw_rect(Rect2(4, 4, SIZE.x - 8, 30), UI.CREAM)
	draw_rect(Rect2(4, 34, SIZE.x - 8, 4), UI.GOLD)
	# I nomi lunghi vanno su due righe.
	var name_lines := _split_name(card_name.to_upper(), title)
	var name_size := 22 if name_lines.size() == 1 else 16
	for name_line in name_lines:
		while name_size > 10 and title.get_string_size(name_line, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > 106.0:
			name_size -= 2
	var row := 30.0 / name_lines.size()
	for i in name_lines.size():
		UI.text(self, title, Rect2(38, 4 + i * row, 108, row), name_lines[i], name_size, UI.DARK_RED)
	var discounted := cost < CardDB.cost(card_id, scenario)
	UI.plate(self, Rect2(-8, -8, 42, 42), UI.TEAL if discounted else UI.YELLOW, UI.NAVY)
	UI.text(self, title, Rect2(-8, -8, 42, 42), str(cost), 32, UI.NAVY)

	# Illustrazione.
	var art := Rect2(12, 44, SIZE.x - 24, 40)
	draw_rect(art, UI.NAVY)
	var type := CardDB.main_type(card_id, scenario)
	if ICONS.has(type):
		UI.pixel_icon(self, ICONS[type], art.get_center() - Vector2(16.5, 16.5), 3.0, ICON_COLORS)

	var lines := CardDB.face_lines(card_id, scenario)
	for i in lines.size():
		var line := lines[i].to_upper()
		var line_size := 20
		while line_size > 10 and title.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, line_size).x > SIZE.x - 14.0:
			line_size -= 2
		UI.text(self, title, Rect2(6, 90 + i * 19, SIZE.x - 12, 19), line, line_size, UI.CREAM)
	UI.text(self, title, Rect2(0, SIZE.y - 24, SIZE.x, 18), Roster.unit_name(card["owner"]).to_upper(), 16, color)

	if not playable:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(UI.NAVY, 0.62))
