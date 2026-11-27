extends Control
## Tutto ciò che si legge sopra la scena: binario in arrivo, vita, intenzione
## del nemico, tachimetro, energia.

const Config := preload("res://scripts/config.gd")
const Combat := preload("res://scripts/combat.gd")

const COL_TEXT := Color(0.93, 0.91, 0.86)
const COL_DIM := Color(0.93, 0.91, 0.86, 0.55)
const COL_PANEL := Color(0.05, 0.045, 0.07, 0.82)
const COL_GOLD := Color(1.0, 0.80, 0.30)
const COL_HP := Color(0.85, 0.22, 0.22)
const COL_BLOCK := Color(0.45, 0.8, 1.0)
const COL_DANGER := Color(1.0, 0.35, 0.25)
const COL_SPEED := Color(0.3, 0.95, 0.7)

const GAUGE_CENTER := Vector2(118, 598)
const GAUGE_RADIUS := 74.0
const GAUGE_MAX := 10.0
const GAUGE_FROM := deg_to_rad(150.0)
const GAUGE_TO := deg_to_rad(390.0)
const ENERGY_CENTER := Vector2(234, 540)

var combat: Combat
var time := 0.0
var speed_visual := 0.0
var player_hp_visual := 0.0
var enemy_hp_visual := 0.0
var messages: Array[String] = []

var _box := StyleBoxFlat.new()


func _process(delta: float) -> void:
	time += delta
	if combat:
		player_hp_visual = lerpf(player_hp_visual, combat.player_hp, minf(1.0, delta * 8.0))
		enemy_hp_visual = lerpf(enemy_hp_visual, combat.enemy_hp, minf(1.0, delta * 8.0))
	queue_redraw()


func _draw() -> void:
	if combat == null:
		return
	var font := ThemeDB.fallback_font
	_draw_track(font)
	_draw_units(font)
	_draw_gauge(font)
	_draw_energy(font)

	draw_string(font, Vector2(20, 34), "FERRY FEVER FOREVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_GOLD)
	draw_string(font, Vector2(20, 56), "Turno %d" % combat.turn, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COL_TEXT)
	draw_string(font, Vector2(1040, 628), "Mazzo %d   ·   Scarti %d" % [
		combat.draw_pile.size(), combat.discard_pile.size()], HORIZONTAL_ALIGNMENT_CENTER, 220.0, 13, COL_DIM)

	for i in messages.size():
		var alpha := 0.9 if i == messages.size() - 1 else 0.4
		draw_string(font, Vector2(0, 112.0 + i * 20.0), messages[i], HORIZONTAL_ALIGNMENT_CENTER,
			size.x, 14, Color(COL_TEXT, alpha))


# --- Il binario in arrivo ---------------------------------------------------

func _draw_track(font: Font) -> void:
	var tile := Vector2(150, 58)
	var gap := 8.0
	var count := 5
	var x0 := (size.x - (tile.x * count + gap * (count - 1))) / 2.0
	for k in count:
		var segment: Dictionary = Config.TRACK[(combat.turn - 1 + k) % Config.TRACK.size()]
		var rect := Rect2(x0 + k * (tile.x + gap), 16.0, tile.x, tile.y)
		var current := k == 0
		_panel(rect, COL_PANEL if not current else Color(0.16, 0.12, 0.06, 0.92),
			COL_GOLD if current else Color(1, 1, 1, 0.15), 2 if current else 1)
		draw_string(font, rect.position + Vector2(12, 22), "ORA" if current else "+%d" % k,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_GOLD if current else COL_DIM)
		draw_string(font, rect.position + Vector2(12, 44), segment["name"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, COL_TEXT if current else COL_DIM)
		_limit_sign(font, rect.position + Vector2(tile.x - 30.0, tile.y / 2.0), int(segment["limit"]),
			1.0 if current else 0.6)
		if k < count - 1:
			var ax := rect.end.x + gap / 2.0
			draw_line(Vector2(ax - 3.0, 45.0 - 4.0), Vector2(ax + 2.0, 45.0), COL_DIM, 1.5)
			draw_line(Vector2(ax - 3.0, 45.0 + 4.0), Vector2(ax + 2.0, 45.0), COL_DIM, 1.5)


## Cartello di limite, come quelli stradali.
func _limit_sign(font: Font, c: Vector2, limit: int, alpha: float) -> void:
	if limit < 0:
		draw_arc(c, 17.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25 * alpha), 2.0, true)
		draw_line(c + Vector2(-7, 0), c + Vector2(7, 0), Color(1, 1, 1, 0.35 * alpha), 2.0)
		return
	draw_circle(c, 19.0, Color(0.85, 0.15, 0.12, alpha))
	draw_circle(c, 14.0, Color(0.96, 0.95, 0.92, alpha))
	draw_string(font, c + Vector2(-19.0, 7.0), str(limit), HORIZONTAL_ALIGNMENT_CENTER, 38.0, 18,
		Color(0.08, 0.08, 0.08, alpha))


# --- Vita, blocco, intenzione ----------------------------------------------

func _draw_units(font: Font) -> void:
	_hp_bar(font, Vector2(236, 268), 190.0, player_hp_visual, combat.player_max_hp,
		combat.player_hp, combat.player_block)
	if combat.enemy_hp > 0:
		draw_string(font, Vector2(820, 236), Config.ENEMY_NAME, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 13, COL_DIM)
		_hp_bar(font, Vector2(820, 244), 220.0, enemy_hp_visual, combat.enemy_max_hp,
			combat.enemy_hp, combat.enemy_block)
		if not combat.finished:
			_draw_intent(font, Vector2(930, 176))


func _hp_bar(font: Font, pos: Vector2, width: float, shown: float, maximum: int, value: int, block: int) -> void:
	var rect := Rect2(pos, Vector2(width, 20.0))
	_panel(rect, Color(0.05, 0.04, 0.05, 0.9), Color(1, 1, 1, 0.25), 1)
	var fill := clampf(shown / maximum, 0.0, 1.0)
	if fill > 0.0:
		draw_rect(Rect2(pos + Vector2(2, 2), Vector2((width - 4.0) * fill, 16.0)), COL_HP)
		draw_rect(Rect2(pos + Vector2(2, 2), Vector2((width - 4.0) * fill, 5.0)), COL_HP.lightened(0.25))
	draw_string(font, pos + Vector2(0, 15.5), "%d / %d" % [value, maximum], HORIZONTAL_ALIGNMENT_CENTER,
		width, 13, COL_TEXT)
	if block > 0:
		var c := pos + Vector2(-22.0, 10.0)
		var shield := PackedVector2Array([
			c + Vector2(-15, -16), c + Vector2(15, -16), c + Vector2(15, 2), c + Vector2(0, 18), c + Vector2(-15, 2)])
		draw_colored_polygon(shield, Color(0.12, 0.3, 0.45))
		shield.append(shield[0])
		draw_polyline(shield, COL_BLOCK, 2.5)
		draw_string(font, c + Vector2(-15.0, 5.0), str(block), HORIZONTAL_ALIGNMENT_CENTER, 30.0, 15, COL_TEXT)


func _draw_intent(font: Font, c: Vector2) -> void:
	var intent: Dictionary = combat.current_intent()
	var attack: bool = intent["type"] == "attack"
	var color := COL_DANGER if attack else COL_BLOCK
	var bobbing := c + Vector2(0, sin(time * 3.0) * 4.0)
	var rect := Rect2(bobbing - Vector2(62, 24), Vector2(124, 48))
	_panel(rect, COL_PANEL, color, 2)
	draw_colored_polygon(PackedVector2Array([
		bobbing + Vector2(-9, 24), bobbing + Vector2(9, 24), bobbing + Vector2(0, 35)]), color)
	var icon := bobbing + Vector2(-36, 0)
	var text := str(intent["amount"])
	if attack:
		draw_line(icon + Vector2(-11, 12), icon + Vector2(11, -12), color, 4.0)
		draw_line(icon + Vector2(-11, -12), icon + Vector2(11, 12), color, 4.0)
		if int(intent.get("hits", 1)) > 1:
			text += " × %d" % intent["hits"]
	else:
		var shield := PackedVector2Array([
			icon + Vector2(-11, -13), icon + Vector2(11, -13), icon + Vector2(11, 1),
			icon + Vector2(0, 14), icon + Vector2(-11, 1), icon + Vector2(-11, -13)])
		draw_polyline(shield, color, 3.0)
	draw_string(font, bobbing + Vector2(-16, 9), text, HORIZONTAL_ALIGNMENT_CENTER, 74.0, 24, COL_TEXT)


# --- Tachimetro -------------------------------------------------------------

func _draw_gauge(font: Font) -> void:
	var c := GAUGE_CENTER
	var limit: int = combat.current_segment()["limit"]
	var over := combat.overspeed_damage()
	var pulse := 0.5 + 0.5 * sin(time * 8.0)

	draw_circle(c, GAUGE_RADIUS + 12.0, Color(0.03, 0.03, 0.045, 0.92))
	draw_arc(c, GAUGE_RADIUS + 12.0, 0.0, TAU, 64,
		COL_DANGER.lerp(Color(1, 1, 1), pulse * 0.5) if over > 0 else Color(1, 1, 1, 0.2), 2.5, true)
	draw_arc(c, GAUGE_RADIUS - 6.0, GAUGE_FROM, GAUGE_TO, 48, Color(1, 1, 1, 0.12), 9.0, true)
	# Zona rossa: sopra il limite del tratto attuale.
	if limit >= 0:
		draw_arc(c, GAUGE_RADIUS - 6.0, _gauge_angle(limit), GAUGE_TO, 32,
			Color(COL_DANGER, 0.85), 9.0, true)
	# Parte percorsa.
	var shown := clampf(speed_visual, 0.0, GAUGE_MAX)
	if shown > 0.02:
		var safe_end := shown if limit < 0 else minf(shown, float(limit))
		if safe_end > 0.02:
			draw_arc(c, GAUGE_RADIUS - 6.0, GAUGE_FROM, _gauge_angle(safe_end), 32, COL_SPEED, 9.0, true)
	for i in int(GAUGE_MAX) + 1:
		var dir := Vector2.from_angle(_gauge_angle(i))
		var major := i % 2 == 0
		draw_line(c + dir * (GAUGE_RADIUS - (20.0 if major else 15.0)), c + dir * (GAUGE_RADIUS - 11.0),
			Color(1, 1, 1, 0.75 if major else 0.35), 2.0)
		if major:
			draw_string(font, c + dir * (GAUGE_RADIUS - 31.0) + Vector2(-12, 5), str(i),
				HORIZONTAL_ALIGNMENT_CENTER, 24.0, 11, COL_DIM)
	var needle := Vector2.from_angle(_gauge_angle(shown))
	draw_line(c - needle * 10.0, c + needle * (GAUGE_RADIUS - 14.0), COL_GOLD, 3.5, true)
	draw_circle(c, 7.0, COL_GOLD)

	draw_string(font, c + Vector2(-40, 52), str(combat.speed), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 30,
		COL_DANGER if over > 0 else COL_TEXT)
	draw_string(font, Vector2(c.x - 80.0, c.y + GAUGE_RADIUS + 34.0), "VELOCITÀ",
		HORIZONTAL_ALIGNMENT_CENTER, 160.0, 12, COL_DIM)
	if over > 0:
		var rect := Rect2(c.x - 100.0, c.y - GAUGE_RADIUS - 62.0, 200.0, 40.0)
		_panel(rect, Color(0.25, 0.04, 0.03, 0.92), COL_DANGER.lerp(Color(1, 1, 1), pulse * 0.4), 2)
		draw_string(font, rect.position + Vector2(0, 17), "TROPPO VELOCE", HORIZONTAL_ALIGNMENT_CENTER,
			200.0, 12, COL_DANGER)
		draw_string(font, rect.position + Vector2(0, 34), "−%d vita a fine turno" % over,
			HORIZONTAL_ALIGNMENT_CENTER, 200.0, 13, COL_TEXT)


func _gauge_angle(value: float) -> float:
	return lerpf(GAUGE_FROM, GAUGE_TO, clampf(value / GAUGE_MAX, 0.0, 1.0))


func _draw_energy(font: Font) -> void:
	var c := ENERGY_CENTER
	var has_energy: bool = combat.energy > 0
	for r: float in [44.0, 38.0]:
		draw_circle(c, r, Color(COL_GOLD, 0.06 if has_energy else 0.0))
	draw_circle(c, 31.0, Color(0.95, 0.72, 0.22) if has_energy else Color(0.3, 0.27, 0.22))
	draw_circle(c, 26.0, Color(0.22, 0.14, 0.04) if has_energy else Color(0.1, 0.09, 0.08))
	draw_string(font, c + Vector2(-30, 9), "%d/%d" % [combat.energy, Config.ENERGY_PER_TURN],
		HORIZONTAL_ALIGNMENT_CENTER, 60.0, 21, Color(1.0, 0.92, 0.65) if has_energy else COL_DIM)
	draw_string(font, c + Vector2(-40, -40), "ENERGIA", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 10, COL_DIM)


func _panel(rect: Rect2, fill: Color, border: Color, border_width: int) -> void:
	_box.bg_color = fill
	_box.border_color = border
	_box.set_border_width_all(border_width)
	_box.set_corner_radius_all(7)
	draw_style_box(_box, rect)
