extends Node2D
## Nemico SEGNAPOSTO: una trivella su rotaia con un occhio. L'aspetto è solo
## una proposta visiva, non una decisione sul nemico.

const COL_HULL := Color(0.20, 0.22, 0.27)
const COL_HULL_LIGHT := Color(0.30, 0.33, 0.39)
const COL_STEEL := Color(0.62, 0.63, 0.67)
const COL_IRON := Color(0.13, 0.13, 0.16)
const COL_VEIN := Color(0.25, 0.95, 0.7)
const COL_ATTACK := Color(1.0, 0.35, 0.2)
const COL_DEFEND := Color(0.4, 0.8, 1.0)

var time := 0.0
var speed_visual := 0.0
var wheel_angle := 0.0
var block := 0
var attacking_intent := true
var flash := 0.0
var lunge := 0.0
var dead := false
var death := 0.0


func _process(delta: float) -> void:
	time += delta
	wheel_angle -= (3.0 + speed_visual * 2.2) * delta
	flash = maxf(0.0, flash - delta * 3.5)
	if dead:
		death = minf(1.0, death + delta * 0.8)
	queue_redraw()


func play_hit() -> void:
	flash = 1.0


func play_lunge() -> void:
	var tween := create_tween()
	tween.tween_property(self, "lunge", -150.0, 0.12).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "lunge", 0.0, 0.3).set_trans(Tween.TRANS_QUAD)


func _draw() -> void:
	var tint := Color(1, 1, 1).lerp(Color(2.2, 2.2, 2.2), flash)
	tint.a = 1.0 - death
	var shake := Vector2(randf_range(-4, 4), randf_range(-3, 3)) * flash
	var bob := sin(time * 6.0 + 1.3) * 1.5
	var origin := Vector2(lunge + death * 420.0, bob + death * 30.0) + shake
	draw_set_transform(origin, death * 0.5)

	# Fumo dal camino.
	if not dead:
		for i in 5:
			var t := fmod(time * 0.6 + i * 0.2, 1.0)
			draw_circle(Vector2(52.0 + t * 90.0, -168.0 - t * 70.0), 8.0 + t * 20.0,
				Color(0.5, 0.5, 0.55, 0.22 * (1.0 - t)))

	for wx: float in [-46.0, 46.0]:
		var c := Vector2(wx, -18.0)
		draw_circle(c, 18.0, COL_IRON * tint)
		draw_arc(c, 14.0, 0.0, TAU, 20, COL_STEEL.darkened(0.3) * tint, 3.0)
		for s in 3:
			var a := wheel_angle + s * PI / 3.0
			draw_line(c - Vector2.from_angle(a) * 14.0, c + Vector2.from_angle(a) * 14.0,
				COL_STEEL.darkened(0.4) * tint, 2.0)

	# Camino e scafo.
	draw_rect(Rect2(40.0, -166.0, 24.0, 50.0), COL_IRON * tint)
	draw_rect(Rect2(36.0, -170.0, 32.0, 8.0), COL_HULL_LIGHT * tint)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-62, -124), Vector2(84, -124), Vector2(94, -38), Vector2(-72, -38)]), COL_HULL * tint)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-62, -124), Vector2(84, -124), Vector2(86, -108), Vector2(-64, -108)]), COL_HULL_LIGHT * tint)
	draw_rect(Rect2(-76.0, -40.0, 174.0, 10.0), COL_IRON * tint)
	for rx: float in [-52.0, -16.0, 20.0, 56.0, 80.0]:
		draw_circle(Vector2(rx, -116.0), 2.5, COL_STEEL * tint)
		draw_circle(Vector2(rx, -46.0), 2.5, COL_STEEL.darkened(0.3) * tint)

	# Vene luminose: qualcosa dal fondo del pianeta si è infilato nel metallo.
	var pulse := 0.45 + 0.55 * (0.5 + 0.5 * sin(time * 2.4))
	var vein := Color(COL_VEIN, pulse * tint.a)
	draw_polyline(PackedVector2Array([
		Vector2(90, -44), Vector2(66, -62), Vector2(72, -84), Vector2(50, -100)]), vein, 2.5)
	draw_polyline(PackedVector2Array([
		Vector2(66, -62), Vector2(44, -56), Vector2(34, -68)]), vein, 2.0)
	draw_polyline(PackedVector2Array([
		Vector2(-66, -44), Vector2(-44, -58), Vector2(-48, -74)]), vein, 2.0)

	# Trivella, con le spire che scorrono verso la punta.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-70, -116), Vector2(-178, -80), Vector2(-70, -44)]), COL_STEEL * tint)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-70, -80), Vector2(-178, -80), Vector2(-70, -44)]), COL_STEEL.darkened(0.25) * tint)
	var spin := 0.0 if dead else time * (1.2 + speed_visual * 0.3)
	for i in 6:
		var t := fmod(i / 6.0 + spin, 1.0)
		var x := lerpf(-70.0, -178.0, t)
		var half := (1.0 - t) * 36.0
		draw_line(Vector2(x + 8.0, -80.0 - half), Vector2(x - 8.0, -80.0 + half),
			Color(COL_IRON, 0.8 * tint.a), 3.0)
	draw_rect(Rect2(-76.0, -120.0, 12.0, 80.0), COL_IRON * tint)

	# L'occhio: rosso se sta per attaccare, azzurro se si difende.
	var eye := Vector2(12.0, -84.0)
	var eye_color := COL_ATTACK if attacking_intent else COL_DEFEND
	draw_circle(eye, 20.0, COL_IRON * tint)
	if not dead:
		var glow := 0.6 + 0.4 * sin(time * 4.0)
		for r: float in [44.0, 30.0, 20.0]:
			draw_circle(eye, r, Color(eye_color, 0.07 * glow))
		draw_circle(eye, 12.0, Color(eye_color, 0.95))
		draw_circle(eye + Vector2(-4.0, 0.0), 5.0, Color(0.05, 0.02, 0.02))

	# Scudo del blocco, sul lato della trivella.
	if block > 0 and not dead:
		var p := 0.75 + 0.25 * sin(time * 5.0)
		draw_arc(Vector2(0, -80), 196.0, PI - 0.6, PI + 0.6, 28, Color(COL_DEFEND, 0.75 * p), 5.0, true)
		draw_arc(Vector2(0, -80), 188.0, PI - 0.5, PI + 0.5, 28, Color(COL_DEFEND, 0.25 * p), 10.0, true)

	draw_set_transform(Vector2.ZERO, 0.0)
