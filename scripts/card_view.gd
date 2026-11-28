extends Control
## Una carta, disegnata sulla griglia a 480x270.

const CardDB := preload("res://scripts/card_db.gd")
const Roster := preload("res://scripts/roster.gd")
const UI := preload("res://scripts/ui.gd")

signal chosen(view: Control)
## Il puntatore entra o esce: chi mostra la carta può aprire il riquadro con
## entrambe le facce.
signal hover_changed(view: Control, inside: bool)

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
## Faccia mostrata: "rail" (in corsa) oppure "foot" (a piedi).
var scenario := "rail"
var cost := 0
var playable := true
var hovered := false
## Dove sta la carta quando è ferma in mano: sotto il puntatore si alza.
var rest_position := Vector2.ZERO
var moving := false


func setup(id: String, scenario_name: String, can_play: bool = true, shown_cost: int = -1) -> void:
	card_id = id
	scenario = scenario_name
	cost = CardDB.cost(id, scenario) if shown_cost < 0 else shown_cost
	playable = can_play
	custom_minimum_size = SIZE
	size = SIZE
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	queue_redraw()


func accent() -> Color:
	return UI.STEEL if Roster.is_vehicle(CardDB.get_card(card_id)["owner"]) else UI.YELLOW


func _on_hover(value: bool) -> void:
	hovered = value
	z_index = 10 if value else 0
	if not moving:
		position = rest_position + (Vector2(0, -10) if value and playable else Vector2.ZERO)
	queue_redraw()
	hover_changed.emit(self, value)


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
	var color := accent()
	var small := UI.small()
	var medium := UI.medium()

	UI.plate(self, Rect2(Vector2.ZERO, SIZE), UI.NAVY, UI.NAVY)
	draw_rect(Rect2(1, 1, SIZE.x - 2, SIZE.y - 2), UI.CREAM if hovered and playable else color)
	draw_rect(Rect2(3, 3, SIZE.x - 6, SIZE.y - 6), UI.PANEL)

	# Nome su una o due righe, su fondo crema.
	var lines := _wrap(CardDB.face_name(card_id, scenario).to_upper(), small, SIZE.x - 22)
	var banner_h := 8.0 * lines.size() + 3.0
	draw_rect(Rect2(3, 3, SIZE.x - 6, banner_h), UI.CREAM)
	draw_rect(Rect2(3, 3 + banner_h, SIZE.x - 6, 1), UI.GOLD)
	for i in lines.size():
		UI.text(self, small, Rect2(16, 3 + i * 8, SIZE.x - 20, 10), lines[i], UI.SMALL, UI.DARK_RED)
	# Costo: gemma che sporge dall'angolo. Verde se la carta è scontata.
	var discounted := cost < CardDB.cost(card_id, scenario)
	UI.plate(self, Rect2(-2, -2, 16, 16), UI.TEAL if discounted else UI.YELLOW, UI.NAVY)
	UI.text(self, medium, Rect2(-2, -2, 17, 15), str(cost), UI.MEDIUM, UI.NAVY)

	# Illustrazione: una fascia stretta, per lasciare posto al testo.
	var art_top := 3.0 + banner_h + 2.0
	var art := Rect2(5, art_top, SIZE.x - 10, 13)
	draw_rect(art, UI.NAVY)
	var type := CardDB.main_type(card_id, scenario)
	if ICONS.has(type):
		UI.pixel_icon(self, ICONS[type], Vector2(art.position.x + roundf((art.size.x - 11.0) / 2.0), art.position.y + 1.0), 1.0, ICON_COLORS)

	# Le righe troppo lunghe vanno a capo invece di uscire dalla carta.
	var rules: Array[String] = []
	for rule in CardDB.face_lines(card_id, scenario):
		rules.append_array(_wrap(rule.to_upper(), small, SIZE.x - 12))
	var room := int((SIZE.y - 3.0 - (art.end.y + 3.0)) / 8.0)
	var rules_top := art.end.y + (5.0 if rules.size() < room else 3.0)
	for i in mini(rules.size(), room):
		UI.text(self, small, Rect2(3, rules_top + i * 8, SIZE.x - 6, 9), rules[i], UI.SMALL, UI.CREAM)

	if not playable:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(UI.NAVY, 0.62))


## Spezza un testo in righe che stanno nella larghezza data.
func _wrap(value: String, font: Font, max_width: float) -> Array[String]:
	var lines: Array[String] = []
	var line := ""
	var words: Array[String] = []
	for word in value.split(" "):
		# Una parola più larga della riga viene spezzata col trattino.
		while UI.width(font, word, UI.SMALL) > max_width and word.length() > 3:
			var cut := word.length() - 1
			while cut > 2 and UI.width(font, word.substr(0, cut) + "-", UI.SMALL) > max_width:
				cut -= 1
			words.append(word.substr(0, cut) + "-")
			word = word.substr(cut)
		words.append(word)
	for word in words:
		var attempt := word if line == "" else line + " " + word
		if UI.width(font, attempt, UI.SMALL) > max_width and line != "":
			lines.append(line)
			line = word
		else:
			line = attempt
	if line != "":
		lines.append(line)
	return lines
