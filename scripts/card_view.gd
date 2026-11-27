extends Control
## Una carta disegnata a codice.

const CardDB := preload("res://scripts/card_db.gd")

signal chosen(view: Control)

const SIZE := Vector2(150, 208)
const COL_WORKER := Color(0.88, 0.68, 0.34)
const COL_CART := Color(0.45, 0.70, 0.92)
const COL_PAPER := Color(0.12, 0.11, 0.15)
const COL_TEXT := Color(0.92, 0.90, 0.86)

var card_id := ""
var playable := true
var base_rotation := 0.0
var hovered := false
var _frame := StyleBoxFlat.new()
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
	return COL_WORKER if CardDB.get_card(card_id)["source"] == "Lavoratore" else COL_CART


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
	var font := ThemeDB.fallback_font

	_frame.bg_color = COL_PAPER
	_frame.border_color = color.lightened(0.25) if hovered and playable else color
	_frame.set_border_width_all(3)
	_frame.set_corner_radius_all(10)
	_frame.shadow_color = Color(0, 0, 0, 0.45)
	_frame.shadow_size = 8
	draw_style_box(_frame, Rect2(Vector2.ZERO, SIZE))

	# Fascia del nome e gemma del costo.
	draw_rect(Rect2(3.0, 3.0, SIZE.x - 6.0, 34.0), Color(color, 0.16))
	draw_circle(Vector2(22.0, 21.0), 15.0, Color(0.95, 0.75, 0.25))
	draw_circle(Vector2(22.0, 21.0), 11.5, Color(0.25, 0.17, 0.05))
	draw_string(font, Vector2(7.0, 28.0), str(card["cost"]), HORIZONTAL_ALIGNMENT_CENTER, 30.0, 18,
		Color(1.0, 0.9, 0.6))
	var name_size := 12
	while name_size > 8 and font.get_string_size(card["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > 104.0:
		name_size -= 1
	draw_string(font, Vector2(40.0, 26.0), card["name"], HORIZONTAL_ALIGNMENT_CENTER, 104.0, name_size, COL_TEXT)

	# Illustrazione: un'icona per il tipo di effetto principale.
	var art := Rect2(10.0, 43.0, SIZE.x - 20.0, 68.0)
	draw_rect(art, Color(color, 0.10))
	draw_rect(art, Color(color, 0.35), false, 1.0)
	_draw_icon(str(card["effects"][0]["type"]), art.get_center(), color)

	# Etichetta della velocità richiesta o consumata.
	var req: int = card.get("req_speed", 0)
	var use: int = card.get("use_speed", 0)
	var badge := ""
	var badge_color := Color(0.3, 0.9, 0.7)
	if req > 0:
		badge = "VEL %d+" % req
	elif use == CardDB.USE_ALL:
		badge = "VEL −TUTTA"
		badge_color = Color(1.0, 0.55, 0.25)
	elif use > 0:
		badge = "VEL −%d" % use
		badge_color = Color(1.0, 0.55, 0.25)
	if badge != "":
		var w := 16.0 + badge.length() * 6.6
		var r := Rect2(SIZE.x - 8.0 - w, 105.0, w, 18.0)
		draw_rect(r, Color(0.06, 0.06, 0.08))
		draw_rect(r, badge_color, false, 1.5)
		draw_string(font, Vector2(r.position.x, 118.5), badge, HORIZONTAL_ALIGNMENT_CENTER, w, 11, badge_color)

	draw_multiline_string(font, Vector2(9.0, 140.0), _rules_text(card), HORIZONTAL_ALIGNMENT_CENTER,
		SIZE.x - 18.0, 12, 4, COL_TEXT)
	draw_string(font, Vector2(0.0, SIZE.y - 9.0), str(card["source"]).to_upper(),
		HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 9, Color(color, 0.8))

	if not playable:
		_frame.bg_color = Color(0, 0, 0, 0.55)
		_frame.set_border_width_all(0)
		_frame.shadow_size = 0
		draw_style_box(_frame, Rect2(Vector2.ZERO, SIZE))


## Testo breve: la velocità richiesta o consumata è già nell'etichetta.
func _rules_text(card: Dictionary) -> String:
	var lines: Array[String] = []
	for effect: Dictionary in card["effects"]:
		var amount: int = effect.get("amount", 0)
		var per_speed: int = effect.get("per_speed", 0)
		var value := str(amount) if amount > 0 or per_speed == 0 else ""
		if per_speed > 0:
			var scaling := "%d × velocità" % per_speed
			value = scaling if value == "" else "%s + %s" % [value, scaling]
		match effect["type"]:
			"damage":
				var hits: int = effect.get("hits", 1)
				lines.append("%s danni%s" % [value, "" if hits == 1 else " × %d" % hits])
			"block":
				lines.append("%s blocco" % value)
			"speed":
				lines.append("+%d velocità" % amount)
			"draw":
				lines.append("Pesca %d" % amount)
	return "\n".join(lines)


func _draw_icon(type: String, c: Vector2, color: Color) -> void:
	match type:
		"damage":
			draw_line(c + Vector2(-20, 22), c + Vector2(12, -14), Color(0.6, 0.42, 0.25), 5.0)
			draw_polyline(PackedVector2Array([
				c + Vector2(-12, -22), c + Vector2(13, -16), c + Vector2(26, 6)]), Color(0.85, 0.85, 0.9), 6.0)
		"block":
			var shield := PackedVector2Array([
				c + Vector2(-20, -24), c + Vector2(20, -24), c + Vector2(20, 2),
				c + Vector2(0, 26), c + Vector2(-20, 2)])
			draw_colored_polygon(shield, Color(0.45, 0.8, 1.0, 0.35))
			shield.append(shield[0])
			draw_polyline(shield, Color(0.6, 0.88, 1.0), 3.0)
		"speed":
			for i in 3:
				var x := c.x - 26.0 + i * 20.0
				draw_polyline(PackedVector2Array([
					Vector2(x, c.y - 18.0), Vector2(x + 16.0, c.y), Vector2(x, c.y + 18.0)]),
					Color(0.3, 0.95, 0.7, 0.45 + 0.25 * i), 6.0)
		_:
			draw_circle(c, 14.0, color)
