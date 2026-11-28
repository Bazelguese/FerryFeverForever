extends Control
## Una carta, disegnata sulla griglia a 480x270.

const CardDB := preload("res://scripts/card_db.gd")
const UI := preload("res://scripts/ui.gd")

signal chosen(view: Control)

const SIZE := Vector2(62, 84)

const ICONS := {
	"damage": [
		"....mmmmm..", "..mmm...mm.", ".mm.....hmm", ".......hh.m", "......hh...", ".....hh....",
		"....hh.....", "...hh......", "..hh.......", ".hh........", "hh.........",
	],
	"block": [
		"bbbbbbbbbbb", "bcccccccccb", "bcwwcccccsb", "bcwcccccssb", "bcccccccssb", "bccccccsssb",
		".bcccccssb.", ".bccccsssb.", "..bccsssb..", "...bcssb...", "....bbb....",
	],
	"speed": [
		"...........", "t..t..t....", "tt.tt.tt...", ".tt.tt.tt..", "..tt.tt.tt.", "...tt.tt.tt",
		"..tt.tt.tt.", ".tt.tt.tt..", "tt.tt.tt...", "t..t..t....", "...........",
	],
	"draw": [
		"...........", "..kkkkkk...", "..kppppkkk.", "..kppppkpk.", "..kppppkpk.", "..kppppkpk.",
		"..kppppkpk.", "..kkkkkkpk.", "....kppppk.", "....kkkkkk.", "...........",
	],
}
const ICON_COLORS := {
	"m": Color("dfe6ff"), "h": Color("9a5a22"),
	"b": Color("7fd4ff"), "c": Color("3f6fd0"), "s": Color("2b4a9c"), "w": Color("dff4ff"),
	"t": Color("35e0b0"), "k": Color("c98a12"), "p": Color("f4e6c2"),
}

var card_id := ""
var playable := true
var hovered := false
## Dove sta la carta quando è ferma in mano: sotto il puntatore si alza.
var rest_position := Vector2.ZERO
var moving := false


func setup(id: String, can_play: bool) -> void:
	card_id = id
	playable = can_play
	custom_minimum_size = SIZE
	size = SIZE
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	queue_redraw()


func accent() -> Color:
	return UI.YELLOW if CardDB.get_card(card_id)["source"] == "Lavoratore" else UI.STEEL


func _on_hover(value: bool) -> void:
	hovered = value
	z_index = 10 if value else 0
	if not moving:
		position = rest_position + (Vector2(0, -10) if value and playable else Vector2.ZERO)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if playable:
			chosen.emit(self)
		elif not moving:
			# Scossa: questa carta ora non si può giocare.
			var tween := create_tween()
			tween.tween_property(self, "position:x", rest_position.x + 2.0, 0.04)
			tween.tween_property(self, "position:x", rest_position.x - 2.0, 0.06)
			tween.tween_property(self, "position:x", rest_position.x, 0.04)


func _draw() -> void:
	var card := CardDB.get_card(card_id)
	var color := accent()
	var small := UI.small()
	var medium := UI.medium()

	UI.plate(self, Rect2(Vector2.ZERO, SIZE), UI.NAVY, UI.NAVY)
	draw_rect(Rect2(1, 1, SIZE.x - 2, SIZE.y - 2), UI.CREAM if hovered and playable else color)
	draw_rect(Rect2(3, 3, SIZE.x - 6, SIZE.y - 6), UI.PANEL)

	# Nome su una o due righe, su fondo crema.
	var lines := _wrap(str(card["name"]).to_upper(), small, SIZE.x - 22)
	var banner_h := 8.0 * lines.size() + 3.0
	draw_rect(Rect2(3, 3, SIZE.x - 6, banner_h), UI.CREAM)
	draw_rect(Rect2(3, 3 + banner_h, SIZE.x - 6, 1), UI.GOLD)
	for i in lines.size():
		UI.text(self, small, Rect2(16, 3 + i * 8, SIZE.x - 20, 10), lines[i], UI.SMALL, UI.DARK_RED)
	# Costo: gemma che sporge dall'angolo.
	UI.plate(self, Rect2(-2, -2, 16, 16), UI.YELLOW, UI.NAVY)
	UI.text(self, medium, Rect2(-2, -2, 17, 15), str(card["cost"]), UI.MEDIUM, UI.NAVY)

	# Illustrazione.
	var art_top := 3.0 + banner_h + 2.0
	var art := Rect2(5, art_top, SIZE.x - 10, 26)
	draw_rect(art, UI.NAVY)
	var type := str(card["effects"][0]["type"])
	if ICONS.has(type):
		UI.pixel_icon(self, ICONS[type], Vector2(art.position.x + (art.size.x - 22.0) / 2.0, art.position.y + 2.0), 2.0, ICON_COLORS)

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
		var w := UI.width(small, badge, UI.SMALL) + 5.0
		var r := Rect2(SIZE.x - 4.0 - w, art.end.y - 5.0, w, 10.0)
		UI.plate(self, r, UI.LCD if needs else UI.CORAL, UI.NAVY, 1.0, false)
		UI.text(self, small, r, badge, UI.SMALL, UI.LCD_INK if needs else UI.CREAM)

	# Le righe troppo lunghe vanno a capo invece di uscire dalla carta.
	var rules: Array[String] = []
	for rule in _rules_lines(card):
		rules.append_array(_wrap(rule.to_upper(), small, SIZE.x - 8))
	var rules_top := art.end.y + (7.0 if rules.size() < 4 else 6.0)
	for i in rules.size():
		UI.text(self, small, Rect2(3, rules_top + i * 8, SIZE.x - 6, 9), rules[i].to_upper(), UI.SMALL, UI.CREAM)

	if not playable:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(UI.NAVY, 0.62))


## Spezza un testo in righe che stanno nella larghezza data.
func _wrap(value: String, font: Font, max_width: float) -> Array[String]:
	var lines: Array[String] = []
	var line := ""
	for word in value.split(" "):
		var attempt := word if line == "" else line + " " + word
		if UI.width(font, attempt, UI.SMALL) > max_width and line != "":
			lines.append(line)
			line = word
		else:
			line = attempt
	if line != "":
		lines.append(line)
	return lines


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
