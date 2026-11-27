extends Node2D
## Il carrello con il lavoratore sopra. Origine: punto di contatto col binario.

const COL_BODY := Color(0.46, 0.25, 0.14)
const COL_BODY_DARK := Color(0.30, 0.16, 0.10)
const COL_IRON := Color(0.20, 0.20, 0.23)
const COL_CLOTH := Color(0.42, 0.44, 0.40)
const COL_SKIN := Color(0.85, 0.66, 0.52)
const COL_HELMET := Color(0.90, 0.68, 0.18)
const COL_GOLD := Color(1.0, 0.82, 0.30)

var time := 0.0
var speed_visual := 0.0
var wheel_angle := 0.0
var block := 0
var swing := 0.0
var flash := 0.0
var dead := false


func _process(delta: float) -> void:
	time += delta
	if not dead:
		wheel_angle += (3.0 + speed_visual * 2.2) * delta
	flash = maxf(0.0, flash - delta * 3.0)
	queue_redraw()


func play_swing() -> void:
	var tween := create_tween()
	tween.tween_property(self, "swing", -1.7, 0.08)
	tween.tween_property(self, "swing", 0.9, 0.09)
	tween.tween_property(self, "swing", 0.0, 0.25)


func play_hit() -> void:
	flash = 1.0


func _draw() -> void:
	var bob := sin(time * (7.0 + speed_visual * 1.5)) * (1.0 + speed_visual * 0.25)
	var tilt := sin(time * 3.1) * 0.012 * (1.0 + speed_visual * 0.4)
	var tint := Color(1, 1, 1).lerp(Color(1.0, 0.35, 0.3), flash)

	# Scintille dalle ruote quando si corre.
	if speed_visual > 1.5 and not dead:
		for i in int(speed_visual * 1.5):
			var from := Vector2(-38.0 + randf_range(-6.0, 6.0), -2.0)
			var to := from + Vector2(-randf_range(20.0, 70.0), -randf_range(2.0, 26.0))
			draw_line(from, to, Color(1.0, randf_range(0.6, 0.9), 0.3, 0.8), 1.5)

	for wx: float in [-38.0, 38.0]:
		var c := Vector2(wx, -16.0)
		draw_circle(c, 16.0, COL_IRON * tint)
		draw_arc(c, 13.0, 0.0, TAU, 20, Color(0.5, 0.5, 0.52) * tint, 3.0)
		for s in 4:
			var a := wheel_angle + s * PI / 4.0
			draw_line(c - Vector2.from_angle(a) * 13.0, c + Vector2.from_angle(a) * 13.0,
				Color(0.42, 0.42, 0.45) * tint, 2.0)

	draw_set_transform(Vector2(0, bob), tilt)

	# Bottino che spunta dal cassone.
	for g: Vector2 in [Vector2(-50, -86), Vector2(-34, -94), Vector2(-20, -88), Vector2(-42, -80)]:
		draw_colored_polygon(PackedVector2Array([
			g + Vector2(-9, 6), g + Vector2(0, -10), g + Vector2(10, 5)]), COL_GOLD * tint)
	if fmod(time, 1.6) < 0.15:
		draw_circle(Vector2(-34, -100), 3.0, Color(1, 1, 1, 0.9))

	# Lavoratore.
	draw_rect(Rect2(2.0, -130.0, 28.0, 52.0), COL_CLOTH * tint)
	draw_rect(Rect2(2.0, -106.0, 28.0, 6.0), COL_BODY_DARK * tint)
	draw_circle(Vector2(16.0, -144.0), 12.0, COL_SKIN * tint)
	draw_colored_polygon(PackedVector2Array([
		Vector2(1.0, -146.0), Vector2(5.0, -158.0), Vector2(16.0, -162.0),
		Vector2(27.0, -158.0), Vector2(33.0, -146.0)]), COL_HELMET * tint)
	# Lampada del casco e fascio di luce.
	draw_colored_polygon(PackedVector2Array([
		Vector2(30.0, -153.0), Vector2(420.0, -250.0), Vector2(420.0, -40.0)]),
		Color(1.0, 0.9, 0.6, 0.055))
	draw_circle(Vector2(30.0, -153.0), 4.0, Color(1.0, 0.95, 0.7))

	# Braccio e piccone, ruotano quando si attacca.
	draw_set_transform(Vector2(24.0, -120.0 + bob), tilt + swing - 0.5)
	draw_line(Vector2.ZERO, Vector2(26.0, 0.0), COL_CLOTH.lightened(0.1) * tint, 8.0)
	draw_line(Vector2(22.0, 6.0), Vector2(22.0, -52.0), Color(0.45, 0.30, 0.18) * tint, 4.0)
	draw_polyline(PackedVector2Array([
		Vector2(2.0, -40.0), Vector2(22.0, -54.0), Vector2(44.0, -42.0)]),
		Color(0.72, 0.72, 0.76) * tint, 5.0)

	# Cassone.
	draw_set_transform(Vector2(0, bob), tilt)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-72, -80), Vector2(72, -80), Vector2(56, -30), Vector2(-56, -30)]), COL_BODY * tint)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-72, -80), Vector2(-40, -80), Vector2(-34, -30), Vector2(-56, -30)]), COL_BODY_DARK * tint)
	for px: float in [-10.0, 22.0]:
		draw_line(Vector2(px, -78.0), Vector2(px * 0.82, -32.0), COL_BODY_DARK * tint, 2.0)
	draw_rect(Rect2(-78.0, -88.0, 156.0, 10.0), Color(0.60, 0.36, 0.20) * tint)
	draw_rect(Rect2(-60.0, -32.0, 120.0, 8.0), COL_IRON * tint)
	for rx: float in [-66.0, -30.0, 6.0, 42.0, 66.0]:
		draw_circle(Vector2(rx, -83.0), 2.2, Color(0.85, 0.7, 0.5) * tint)

	draw_set_transform(Vector2.ZERO, 0.0)

	# Scudo del blocco.
	if block > 0:
		var pulse := 0.75 + 0.25 * sin(time * 5.0)
		draw_arc(Vector2(0, -80), 128.0, -0.95, 0.95, 28, Color(0.45, 0.8, 1.0, 0.75 * pulse), 5.0, true)
		draw_arc(Vector2(0, -80), 120.0, -0.85, 0.85, 28, Color(0.45, 0.8, 1.0, 0.25 * pulse), 10.0, true)
