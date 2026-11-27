extends Node2D
## La miniera che scorre dietro al carrello. Tutto disegnato a codice:
## nessuna immagine esterna, così lo stile si cambia modificando colori e forme.

const W := 1280.0
const H := 720.0
const RAIL_Y := 470.0

const COL_SKY_TOP := Color(0.035, 0.03, 0.07)
const COL_SKY_LOW := Color(0.10, 0.06, 0.13)
const COL_FAR := Color(0.085, 0.07, 0.13)
const COL_MID := Color(0.065, 0.05, 0.095)
const COL_NEAR := Color(0.04, 0.032, 0.06)
const COL_GROUND := Color(0.075, 0.06, 0.085)
const COL_WOOD := Color(0.23, 0.15, 0.10)
const COL_RAIL := Color(0.55, 0.52, 0.50)
const COL_LAMP := Color(1.0, 0.72, 0.32)
const COL_ABYSS := Color(0.25, 0.95, 0.7)

var scroll := 0.0
var time := 0.0
var speed_visual := 0.0
var segment := "Rettilineo"


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var bridge := segment == "Ponte"
	var tunnel := segment == "Galleria"
	var curve := segment == "Curva"

	# Fondo sfumato.
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([COL_SKY_TOP, COL_SKY_TOP, COL_SKY_LOW, COL_SKY_LOW]))

	# Il bagliore che sale dal fondo del pianeta: più forte sul ponte.
	var pulse := 0.5 + 0.5 * sin(time * 0.9)
	var glow_strength := (0.05 if bridge else 0.022) * (0.75 + 0.25 * pulse)
	for i in 7:
		draw_circle(Vector2(W * 0.62, H + 120.0), 620.0 - i * 75.0, Color(COL_ABYSS, glow_strength))

	# Strati di roccia lontani.
	_ridge(scroll * 0.08, 400.0, 190.0, 150.0, COL_FAR, 11, false, 1.0)
	_ridge(scroll * 0.18, 440.0, 150.0, 95.0, COL_MID, 23, false, 1.0)
	_ridge(scroll * 0.12, 0.0, 120.0, 70.0, COL_FAR, 37, true, 2.0)

	if bridge:
		_draw_bridge()
	else:
		# Stalattiti e armature di legno con lanterne.
		_ridge(scroll * 0.35, 20.0, 170.0, 46.0, COL_MID, 51, true, 3.0)
		_draw_supports()
		draw_rect(Rect2(0, RAIL_Y + 6.0, W, H - RAIL_Y), COL_GROUND)
		_ridge(scroll, RAIL_Y + 14.0, 10.0, 26.0, COL_GROUND.lightened(0.05), 71, false, 1.0)

	if tunnel:
		_draw_tunnel()
	if curve:
		_draw_curve_signs()

	_draw_rails()

	# Scie di velocità.
	var streaks := int(clampf(speed_visual - 1.0, 0.0, 8.0) * 5.0)
	for i in streaks:
		var y := 120.0 + _h(i, 5) * 330.0
		var length := 60.0 + _h(i, 6) * 160.0
		var x := W - fposmod(scroll * (1.6 + _h(i, 7)) + _h(i, 8) * 3000.0, W + 400.0)
		draw_line(Vector2(x, y), Vector2(x + length, y), Color(1, 1, 1, 0.05), 2.0)


func _draw_rails() -> void:
	var spacing := 44.0
	var first := int(floor(scroll / spacing))
	for k in int(W / spacing) + 3:
		var x := (first + k) * spacing - scroll
		draw_rect(Rect2(x - 7.0, RAIL_Y + 2.0, 14.0, 10.0), COL_WOOD.darkened(0.25))
		draw_rect(Rect2(x - 7.0, RAIL_Y + 2.0, 14.0, 3.0), COL_WOOD)
	draw_rect(Rect2(0, RAIL_Y - 4.0, W, 6.0), COL_RAIL.darkened(0.45))
	draw_rect(Rect2(0, RAIL_Y - 4.0, W, 2.0), COL_RAIL)


func _draw_supports() -> void:
	var spacing := 470.0
	var offset := scroll * 0.75
	var first := int(floor(offset / spacing))
	for k in 5:
		var i := first + k - 1
		var x := i * spacing - offset
		draw_rect(Rect2(x, 150.0, 20.0, RAIL_Y - 144.0), COL_WOOD.darkened(0.2))
		draw_rect(Rect2(x + 300.0, 150.0, 20.0, RAIL_Y - 144.0), COL_WOOD.darkened(0.2))
		draw_rect(Rect2(x - 22.0, 138.0, 364.0, 20.0), COL_WOOD)
		draw_line(Vector2(x + 20.0, 215.0), Vector2(x + 78.0, 158.0), COL_WOOD.darkened(0.1), 9.0)
		draw_line(Vector2(x + 300.0, 215.0), Vector2(x + 242.0, 158.0), COL_WOOD.darkened(0.1), 9.0)
		# Lanterna appesa, con tremolio.
		var lamp := Vector2(x + 160.0, 200.0 + sin(time * 2.0 + i) * 3.0)
		draw_line(Vector2(x + 160.0, 158.0), lamp, Color(0.1, 0.1, 0.1), 2.0)
		var flicker := 0.85 + 0.15 * sin(time * 9.0 + i * 1.7)
		for step in 14:
			draw_circle(lamp, 170.0 - step * 11.0, Color(COL_LAMP, 0.014 * flicker))
		draw_rect(Rect2(lamp.x - 7.0, lamp.y - 3.0, 14.0, 18.0), Color(0.12, 0.1, 0.08))
		draw_rect(Rect2(lamp.x - 4.0, lamp.y, 8.0, 12.0), Color(COL_LAMP, flicker))


func _draw_bridge() -> void:
	# Niente terreno: il binario corre su un traliccio sopra il vuoto.
	var spacing := 150.0
	var first := int(floor(scroll / spacing))
	for k in int(W / spacing) + 3:
		var x := (first + k) * spacing - scroll
		draw_line(Vector2(x, RAIL_Y + 12.0), Vector2(x, H), COL_WOOD.darkened(0.25), 12.0)
		draw_line(Vector2(x, RAIL_Y + 12.0), Vector2(x + spacing, RAIL_Y + 130.0), COL_WOOD.darkened(0.4), 6.0)
		draw_line(Vector2(x + spacing, RAIL_Y + 12.0), Vector2(x, RAIL_Y + 130.0), COL_WOOD.darkened(0.4), 6.0)
	draw_rect(Rect2(0, RAIL_Y + 8.0, W, 12.0), COL_WOOD.darkened(0.1))
	draw_rect(Rect2(0, RAIL_Y + 124.0, W, 8.0), COL_WOOD.darkened(0.35))


func _draw_tunnel() -> void:
	# Volta bassa e centine: lo spazio si chiude.
	_ridge(scroll * 0.9, 60.0, 70.0, 60.0, COL_NEAR, 91, true, 1.0)
	var spacing := 240.0
	var first := int(floor(scroll / spacing))
	for k in int(W / spacing) + 3:
		var x := (first + k) * spacing - scroll
		draw_rect(Rect2(x, 0.0, 26.0, RAIL_Y + 6.0), COL_NEAR.lightened(0.04))
		draw_rect(Rect2(x, 0.0, 5.0, RAIL_Y + 6.0), COL_NEAR.lightened(0.10))
	draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.22))


func _draw_curve_signs() -> void:
	var spacing := 330.0
	var first := int(floor(scroll / spacing))
	for k in int(W / spacing) + 3:
		var x := (first + k) * spacing - scroll
		draw_rect(Rect2(x + 26.0, 392.0, 8.0, RAIL_Y - 386.0), Color(0.15, 0.13, 0.12))
		draw_rect(Rect2(x, 352.0, 60.0, 44.0), Color(0.95, 0.75, 0.15))
		draw_rect(Rect2(x, 352.0, 60.0, 44.0), Color(0.08, 0.07, 0.06), false, 3.0)
		for c in 2:
			var cx := x + 14.0 + c * 20.0
			draw_polyline(PackedVector2Array([
				Vector2(cx, 360.0), Vector2(cx + 14.0, 374.0), Vector2(cx, 388.0)]),
				Color(0.08, 0.07, 0.06), 5.0)


## Profilo di roccia infinito e ripetibile: l'altezza dipende solo dall'indice.
func _ridge(offset: float, base_y: float, amp: float, step: float, color: Color,
		seed_value: int, from_top: bool, power: float) -> void:
	var first := int(floor(offset / step))
	var edge := 0.0 if from_top else H
	var points := PackedVector2Array()
	var x := 0.0
	points.append(Vector2(-step * 2.0, edge))
	for k in int(W / step) + 4:
		var i := first + k - 1
		x = i * step - offset
		var height := pow(_h(i, seed_value), power) * amp
		points.append(Vector2(x, base_y + height if from_top else base_y - height))
	points.append(Vector2(x, edge))
	draw_colored_polygon(points, color)


func _h(i: int, seed_value: int) -> float:
	return float(absi(hash(Vector2i(i, seed_value))) % 10007) / 10007.0
