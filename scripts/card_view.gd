extends Control
## Una carta, disegnata a codice nello stile delle targhe.

const CardDB := preload("res://scripts/card_db.gd")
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
var playable := true
var base_rotation := 0.0
var hovered := false
var _hover_tween: Tween


func setup(id: String, can_play: bool) -> void:
	card_id = id
	playable = can_play
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = Vector2(SIZE.x / 2.0, SIZE.y)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	queue_redraw()


func accent() -> Color:
	return UI.YELLOW if CardDB.get_card(card_id)["source"] == "Lavoratore" else UI.STEEL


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
	var color := accent()
	var title := UI.title()

	UI.plate(self, Rect2(Vector2.ZERO, SIZE), UI.PANEL, UI.CREAM if hovered and playable else color)

	# Targa del nome e costo.
	draw_rect(Rect2(4, 4, SIZE.x - 8, 30), UI.CREAM)
	draw_rect(Rect2(4, 34, SIZE.x - 8, 4), UI.GOLD)
	var name_size := 22
	while name_size > 12 and title.get_string_size(card["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > 106.0:
		name_size -= 2
	UI.text(self, title, Rect2(38, 4, 108, 30), str(card["name"]).to_upper(), name_size, UI.DARK_RED)
	UI.plate(self, Rect2(-8, -8, 42, 42), UI.YELLOW, UI.NAVY)
	UI.text(self, title, Rect2(-8, -8, 42, 42), str(card["cost"]), 32, UI.NAVY)

	# Illustrazione.
	var art := Rect2(12, 46, SIZE.x - 24, 68)
	draw_rect(art, UI.NAVY)
	var type := str(card["effects"][0]["type"])
	if ICONS.has(type):
		UI.pixel_icon(self, ICONS[type], art.get_center() - Vector2(27.5, 27.5), 5.0, ICON_COLORS)

	# Velocità richiesta o consumata.
	var req: int = card.get("req_speed", 0)
	var use: int = card.get("use_speed", 0)
	var badge := ""
	var needs := true
	if req > 0:
		badge = "VEL %d+" % req
	elif use == CardDB.USE_ALL:
		badge = "VEL -TUTTA"
		needs = false
	elif use > 0:
		badge = "VEL -%d" % use
		needs = false
	if badge != "":
		var w := 18.0 + title.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var r := Rect2(SIZE.x - 8.0 - w, 104, w, 24)
		UI.plate(self, r, UI.LCD if needs else UI.CORAL, UI.NAVY, 3.0, false)
		UI.text(self, title, r, badge, 18, UI.LCD_INK if needs else UI.CREAM)

	var lines := _rules_lines(card)
	for i in lines.size():
		UI.text(self, title, Rect2(6, 132 + i * 22, SIZE.x - 12, 22), lines[i].to_upper(), 20, UI.CREAM)
	UI.text(self, title, Rect2(0, SIZE.y - 26, SIZE.x, 20), str(card["source"]).to_upper(), 16, color)

	if not playable:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(UI.NAVY, 0.62))


## Testo breve: la velocità richiesta o consumata è già nell'etichetta.
func _rules_lines(card: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for effect: Dictionary in card["effects"]:
		var amount: int = effect.get("amount", 0)
		var per_speed: int = effect.get("per_speed", 0)
		var value := str(amount) if amount > 0 or per_speed == 0 else ""
		if per_speed > 0:
			var scaling := "%d x VEL" % per_speed
			value = scaling if value == "" else "%s + %s" % [value, scaling]
		match effect["type"]:
			"damage":
				var hits: int = effect.get("hits", 1)
				lines.append("%s danni%s" % [value, "" if hits == 1 else " x %d" % hits])
			"block":
				lines.append("%s blocco" % value)
			"speed":
				lines.append("+%d velocità" % amount)
			"draw":
				lines.append("Pesca %d" % amount)
	return lines
