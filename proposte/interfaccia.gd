extends "res://proposte/carte.gd"
## Tavole di proposta per l'identità dell'interfaccia. Non fa parte del gioco.
##
##   godot --path . res://proposte/interfaccia.tscn -- 1s /percorso/uscita.png
##
## Primo carattere: l'identità (1 pratica, 2 quadro comandi, 3 propaganda).
## Secondo: la tavola (s = scontro, k = componenti).

const Stage3D := preload("res://scripts/stage3d.gd")
const POST := preload("res://shaders/pixel_post.gdshader")

const NAMES := {1: "1 — PRATICA D'UFFICIO", 2: "2 — QUADRO COMANDI", 3: "3 — PROPAGANDA"}
const NORMAL := 0
const HOVER := 1
const DOWN := 2
const OFF := 3

var skin := 1
var sheet := "s"

# Tavolozze delle tre identità.
const C1 := {"paper": Color("f2e2c0"), "shade": Color("d8c594"), "ink": Color("1a1210"), "red": Color("c23a2a"),
	"red_dark": Color("7a1f1f"), "blue": Color("2d4a6e"), "hp": Color("ea5139"), "shield": Color("5b86b8"), "bg": Color("2b1d1a")}
const C2 := {"metal": Color("33241f"), "hi": Color("5e4638"), "lo": Color("1a1210"), "cream": Color("f2e2c0"),
	"green": Color("4f9a86"), "green_hi": Color("8fd4b0"), "green_lo": Color("2f5f58"), "hp": Color("ea5139"),
	"amber": Color("f09a3e"), "dim": Color("43302a"), "shield": Color("5b86b8"), "bg": Color("1a1210")}
const C3 := {"night": Color("14102a"), "cream": Color("fff3d6"), "black": Color("0a0814"), "pink": Color("ff5fa2"),
	"pink_lo": Color("b01b6a"), "hp": Color("e02d3c"), "blue": Color("4aa3ff"), "shield": Color("4aa3ff"), "grey": Color("8683a8"),
	"grey_lo": Color("4b4a66"), "violet": Color("3b2a66"), "bg": Color("241a44")}


func _ready() -> void:
	super._ready()
	var code := variant
	variant = "d"
	skin = int(code.substr(0, 1))
	sheet = code.substr(1, 1)
	if sheet == "s":
		var viewport := SubViewport.new()
		viewport.size = Stage3D.RENDER_SIZE
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var stage := Stage3D.new()
		viewport.add_child(stage)
		var screen := Sprite2D.new()
		screen.texture = viewport.get_texture()
		screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		screen.centered = false
		screen.position = -Stage3D.MARGIN
		screen.show_behind_parent = true
		var post := ShaderMaterial.new()
		post.shader = POST
		screen.material = post
		add_child(screen)


# --- mattoni comuni ------------------------------------------------------------

func r(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func frame(rect: Rect2, color: Color) -> void:
	r(rect.position.x, rect.position.y, rect.size.x, 1, color)
	r(rect.position.x, rect.end.y - 1, rect.size.x, 1, color)
	r(rect.position.x, rect.position.y, 1, rect.size.y, color)
	r(rect.end.x - 1, rect.position.y, 1, rect.size.y, color)


## Linea a scalini di un pixel: le linee del motore non starebbero sulla griglia.
func pline(a: Vector2, b: Vector2, color: Color) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / maxf(steps, 1.0))
		r(roundf(p.x), roundf(p.y), 1, 1, color)


func label(rect: Rect2, value: String, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if rect.size.y >= 16:
		big(Rect2(rect.position, rect.size - Vector2(0, 1)), value, color, align)
	else:
		small(rect, value, color, align)


func huge(rect: Rect2, value: String, color: Color) -> void:
	UI.text(self, UI.medium(), rect, value, UI.HUGE, color)


func sw(value: String) -> float:
	return UI.width(UI.small(), value.to_upper(), UI.SMALL)


## Strisce diagonali a scalini dentro un rettangolo.
func stripes(rect: Rect2, a: Color, b: Color, step := 4) -> void:
	for y in int(rect.size.y):
		for x in int(rect.size.x):
			r(rect.position.x + x, rect.position.y + y, 1, 1, a if (x + y) / step % 2 == 0 else b)


# --- 1: pratica d'ufficio -----------------------------------------------------------

func panel1(rect: Rect2, title := "") -> void:
	r(rect.position.x + 1, rect.position.y + 1, rect.size.x, rect.size.y, Color(0, 0, 0, 0.6))
	draw_rect(rect, C1.paper)
	frame(rect, C1.ink)
	# Fori da raccoglitore e orecchia piegata.
	r(rect.position.x + 3, rect.position.y + roundf(rect.size.y * 0.3), 2, 2, C1.ink)
	r(rect.position.x + 3, rect.position.y + roundf(rect.size.y * 0.7), 2, 2, C1.ink)
	for i in 5:
		r(rect.end.x - 1 - i, rect.end.y - 5 + i, i + 1, 1, C1.shade)
		r(rect.end.x - 1 - i, rect.end.y - 5 + i, 1, 1, C1.ink)
	if title != "":
		small(Rect2(rect.position.x + 9, rect.position.y + 1, rect.size.x - 12, 10), title, C1.ink, HORIZONTAL_ALIGNMENT_LEFT)
		r(rect.position.x + 8, rect.position.y + 11, rect.size.x - 12, 1, C1.ink)


## Timbro: doppio bordo rosso.
func button1(rect: Rect2, value: String, state := NORMAL) -> void:
	if state == DOWN:
		rect.position += Vector2(1, 1)
	else:
		r(rect.position.x + 1, rect.position.y + 1, rect.size.x, rect.size.y, Color(0, 0, 0, 0.6))
	var edge: Color = C1.shade if state == OFF else C1.red
	var fill: Color = C1.paper
	var ink: Color = edge
	if state == HOVER:
		fill = C1.red
		ink = C1.paper
	elif state == DOWN:
		fill = C1.red_dark
		ink = C1.paper
	draw_rect(rect, fill)
	frame(rect, edge)
	if rect.size.y >= 13:
		frame(rect.grow(-2), ink)
	label(rect, value, ink)


func bar1(rect: Rect2, value: int, top: int, name: String, color: Color) -> void:
	var tab := sw(name) + 6.0
	r(rect.position.x, rect.position.y, tab, rect.size.y, C1.ink)
	small(Rect2(rect.position.x, rect.position.y - 1, tab, rect.size.y + 1), name, C1.paper)
	var field := Rect2(rect.position.x + tab, rect.position.y, rect.size.x - tab, rect.size.y)
	draw_rect(field, C1.paper)
	r(field.position.x + 1, field.position.y + 1, roundf((field.size.x - 2) * value / top), field.size.y - 2, color)
	frame(field, C1.ink)
	small(Rect2(field.position.x, field.position.y - 1, field.size.x, field.size.y + 1), "%d/%d" % [value, top], C1.ink)


## Cartellino legato con lo spago.
func chip1(at: Vector2, value: String, color = null) -> float:
	var w := sw(value) + 11.0
	r(at.x + 1, at.y + 1, w, 10, Color(0, 0, 0, 0.6))
	r(at.x, at.y, w, 10, C1.paper)
	frame(Rect2(at.x, at.y, w, 10), C1.ink)
	r(at.x + 2, at.y + 4, 2, 2, C1.ink if color == null else color)
	small(Rect2(at.x + 6, at.y - 1, w - 7, 11), value, C1.ink, HORIZONTAL_ALIGNMENT_LEFT)
	return w + 3.0


## Biglietto con la perforazione: un tratto del percorso.
func segment1(rect: Rect2, name: String, limit: int, current: bool) -> void:
	r(rect.position.x + 1, rect.position.y + 1, rect.size.x, rect.size.y, Color(0, 0, 0, 0.6))
	draw_rect(rect, C1.paper if current else C1.shade)
	frame(rect, C1.ink)
	for y in range(1, int(rect.size.y) - 1, 2):
		r(rect.end.x - 13, rect.position.y + y, 1, 1, C1.ink)
	small(Rect2(rect.position.x + 4, rect.position.y - 1, rect.size.x - 18, rect.size.y + 1), name, C1.ink, HORIZONTAL_ALIGNMENT_LEFT)
	if limit > 0:
		r(rect.end.x - 11, rect.position.y + 2, 9, rect.size.y - 4, C1.red)
		small(Rect2(rect.end.x - 11, rect.position.y - 1, 10, rect.size.y + 1), str(limit), C1.paper)
	else:
		small(Rect2(rect.end.x - 11, rect.position.y - 1, 10, rect.size.y + 1), "-", C1.ink)


## Tessera da obliterare: i fori sono l'energia spesa.
func energy1(at: Vector2, have: int, top: int) -> void:
	var w := 44.0 + top * 11.0
	panel1(Rect2(at.x, at.y, w, 14))
	small(Rect2(at.x + 9, at.y, 36, 14), "energia", C1.ink, HORIZONTAL_ALIGNMENT_LEFT)
	for i in top:
		var x := at.x + 42.0 + i * 11.0
		if i < have:
			r(x, at.y + 3, 8, 8, C1.ink)
			icon("speed", Vector2(x + 1, at.y + 4), C1.paper)
		else:
			frame(Rect2(x, at.y + 3, 8, 8), C1.shade)
			r(x + 3, at.y + 6, 2, 2, C1.ink)


## Verbale di velocità, col timbro dell'infrazione.
func speed1(rect: Rect2, value: int, limit: int) -> void:
	panel1(rect, "verbale di velocità")
	huge(Rect2(rect.position.x + 6, rect.position.y + 13, 36, 30), "%02d" % value, C1.red if value > limit else C1.ink)
	small(Rect2(rect.position.x + 44, rect.position.y + 15, 50, 9), "limite %d" % limit, C1.ink, HORIZONTAL_ALIGNMENT_LEFT)
	for i in 10:
		var color: Color = C1.shade
		if i < value:
			color = C1.red if i >= limit else C1.ink
		r(rect.position.x + 44 + i * 5, rect.position.y + 37 - i, 3, 4 + i, color)
	if value > limit:
		var stamp := Rect2(rect.position.x + 8, rect.end.y - 17, rect.size.x - 16, 13)
		frame(stamp, C1.red)
		frame(stamp.grow(-2), C1.red)
		small(stamp, "troppo veloce: -3 vita", C1.red)


func intent1(rect: Rect2, value: String) -> void:
	panel1(rect, "avviso di servizio")
	big(Rect2(rect.position.x, rect.position.y + 12, rect.size.x, rect.size.y - 13), value, C1.red)


# --- 2: quadro comandi -----------------------------------------------------------------

func panel2(rect: Rect2, title := "") -> void:
	r(rect.position.x + 1, rect.position.y + 1, rect.size.x, rect.size.y, Color(0, 0, 0, 0.6))
	draw_rect(rect, C2.lo)
	draw_rect(rect.grow(-1), C2.metal)
	r(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, 1, C2.hi)
	r(rect.position.x + 1, rect.position.y + 1, 1, rect.size.y - 2, C2.hi)
	for p: Vector2 in [Vector2(3, 3), Vector2(rect.size.x - 4, 3), Vector2(3, rect.size.y - 4), rect.size - Vector2(4, 4)]:
		r(rect.position.x + p.x, rect.position.y + p.y, 1, 1, C2.hi)
		r(rect.position.x + p.x, rect.position.y + p.y + 1, 1, 1, C2.lo)
	if title != "":
		var w := sw(title) + 10.0
		r(rect.position.x + 7, rect.position.y + 3, w, 9, C2.cream)
		r(rect.position.x + 8, rect.position.y + 7, 1, 1, C2.lo)
		r(rect.position.x + 5 + w, rect.position.y + 7, 1, 1, C2.lo)
		small(Rect2(rect.position.x + 7, rect.position.y + 2, w, 10), title, C2.lo)


## Pulsante fisico: il cappuccio scende quando lo premi.
func button2(rect: Rect2, value: String, state := NORMAL) -> void:
	draw_rect(rect, C2.lo)
	var cap := Rect2(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, rect.size.y - 4)
	var fill: Color = C2.green
	var ink: Color = C2.lo
	if state == HOVER:
		fill = C2.green_hi
	elif state == OFF:
		fill = C2.hi
		ink = C2.dim
	if state == DOWN:
		cap.position.y += 2
	else:
		r(cap.position.x, cap.end.y, cap.size.x, 2, C2.dim if state == OFF else C2.green_lo)
	draw_rect(cap, fill)
	if state != OFF:
		r(cap.position.x, cap.position.y, cap.size.x, 1, C2.cream if state == HOVER else C2.green_hi)
	label(cap, value, ink)


## Spia a segmenti.
func bar2(rect: Rect2, value: int, top: int, name: String, color: Color) -> void:
	var tab := sw(name) + 6.0
	r(rect.position.x, rect.position.y, tab, rect.size.y, C2.cream)
	small(Rect2(rect.position.x, rect.position.y - 1, tab, rect.size.y + 1), name, C2.lo)
	var field := Rect2(rect.position.x + tab, rect.position.y, rect.size.x - tab, rect.size.y)
	draw_rect(field, C2.lo)
	var count := int((field.size.x - 2) / 4.0)
	for i in count:
		r(field.position.x + 2 + i * 4, field.position.y + 2, 3, field.size.y - 4, color if float(i) / count < float(value) / top else C2.dim)
	var vw := sw("%d/%d" % [value, top]) + 4.0
	r(field.position.x + roundf((field.size.x - vw) / 2.0), field.position.y + 1, vw, field.size.y - 2, C2.lo)
	small(Rect2(field.position.x, field.position.y - 1, field.size.x, field.size.y + 1), "%d/%d" % [value, top], C2.cream)


func chip2(at: Vector2, value: String, color = null) -> float:
	var w := sw(value) + 13.0
	r(at.x, at.y, w, 10, C2.lo)
	r(at.x + 1, at.y + 1, w - 2, 8, C2.metal)
	r(at.x + 1, at.y + 1, w - 2, 1, C2.hi)
	r(at.x + 3, at.y + 3, 4, 4, C2.amber if color == null else color)
	r(at.x + 4, at.y + 4, 1, 1, C2.cream)
	small(Rect2(at.x + 9, at.y - 1, w - 10, 11), value, C2.cream, HORIZONTAL_ALIGNMENT_LEFT)
	return w + 3.0


## Targa di tratto col cartello di limite.
func segment2(rect: Rect2, name: String, limit: int, current: bool) -> void:
	panel2(rect)
	if current:
		frame(rect, C2.cream)
		r(rect.position.x + 4, rect.position.y + roundf(rect.size.y / 2.0) - 2, 4, 4, C2.green_hi)
	else:
		r(rect.position.x + 4, rect.position.y + roundf(rect.size.y / 2.0) - 2, 4, 4, C2.dim)
	small(Rect2(rect.position.x + 11, rect.position.y - 1, rect.size.x - 24, rect.size.y + 1), name, C2.cream if current else C2.hi, HORIZONTAL_ALIGNMENT_LEFT)
	if limit > 0:
		var x := rect.end.x - 14.0
		var y := rect.position.y + roundf((rect.size.y - 11.0) / 2.0)
		r(x + 2, y, 7, 11, C2.hp)
		r(x, y + 2, 11, 7, C2.hp)
		r(x + 1, y + 1, 9, 9, C2.hp)
		r(x + 2, y + 2, 7, 7, C2.cream)
		small(Rect2(x, y, 12, 11), str(limit), C2.lo)


func energy2(at: Vector2, have: int, top: int) -> void:
	var w := 46.0 + top * 11.0
	panel2(Rect2(at.x, at.y, w, 14))
	small(Rect2(at.x + 7, at.y, 36, 14), "energia", C2.cream, HORIZONTAL_ALIGNMENT_LEFT)
	for i in top:
		var x := at.x + 42.0 + i * 11.0
		r(x, at.y + 3, 8, 8, C2.lo)
		r(x + 1, at.y + 4, 6, 6, C2.amber if i < have else C2.dim)
		if i < have:
			r(x + 2, at.y + 5, 2, 2, C2.cream)


## Tachimetro a lancetta con la zona rossa oltre il limite.
func speed2(rect: Rect2, value: int, limit: int) -> void:
	panel2(rect, "velocità")
	var center := Vector2(rect.position.x + 34, rect.end.y - 12)
	for i in 11:
		var a := PI - i * PI / 10.0
		var dir := Vector2(cos(a), -sin(a))
		var color: Color = C2.hp if i > limit else C2.cream
		pline(center + dir * 24.0, center + dir * (28.0 if i % 5 == 0 or i > limit else 26.0), color)
	var na := PI - value * PI / 10.0
	pline(center, center + Vector2(cos(na), -sin(na)) * 21.0, C2.amber)
	r(center.x - 2, center.y - 2, 5, 5, C2.lo)
	r(center.x - 1, center.y - 1, 3, 3, C2.hi)
	var lcd := Rect2(rect.end.x - 38, rect.end.y - 32, 32, 26)
	draw_rect(lcd, C2.lo)
	draw_rect(lcd.grow(-1), UI.LCD)
	huge(Rect2(lcd.position.x, lcd.position.y - 1, lcd.size.x, lcd.size.y), "%02d" % value, UI.LCD_INK)
	if value > limit:
		r(rect.end.x - 38, rect.position.y + 4, 32, 9, C2.hp)
		small(Rect2(rect.end.x - 38, rect.position.y + 3, 32, 10), "-3 vita", C2.cream)
	else:
		small(Rect2(rect.end.x - 38, rect.position.y + 3, 32, 10), "max %d" % limit, C2.cream)


func intent2(rect: Rect2, value: String) -> void:
	panel2(rect)
	r(rect.position.x + 6, rect.position.y + roundf(rect.size.y / 2.0) - 4, 8, 8, C2.lo)
	r(rect.position.x + 7, rect.position.y + roundf(rect.size.y / 2.0) - 3, 6, 6, C2.hp)
	r(rect.position.x + 8, rect.position.y + roundf(rect.size.y / 2.0) - 2, 2, 2, C2.cream)
	big(Rect2(rect.position.x + 14, rect.position.y, rect.size.x - 16, rect.size.y - 1), value, C2.cream)


# --- 3: propaganda -----------------------------------------------------------------------

func panel3(rect: Rect2, title := "") -> void:
	r(rect.position.x + 2, rect.position.y + 2, rect.size.x, rect.size.y, C3.pink)
	draw_rect(rect, C3.black)
	draw_rect(rect.grow(-2), C3.cream)
	if title != "":
		r(rect.position.x, rect.position.y, rect.size.x, 13, C3.black)
		small(Rect2(rect.position.x + 6, rect.position.y + 1, rect.size.x - 30, 11), title, C3.cream, HORIZONTAL_ALIGNMENT_LEFT)
		stripes(Rect2(rect.end.x - 26, rect.position.y + 2, 24, 9), C3.pink, C3.black)


func button3(rect: Rect2, value: String, state := NORMAL) -> void:
	if state == DOWN:
		rect.position += Vector2(2, 2)
	else:
		r(rect.position.x + 2, rect.position.y + 2, rect.size.x, rect.size.y, C3.black)
	draw_rect(rect, C3.black)
	var fill: Color = C3.pink
	var ink: Color = C3.black
	if state == HOVER:
		fill = C3.cream
	elif state == DOWN:
		fill = C3.pink_lo
		ink = C3.cream
	elif state == OFF:
		fill = C3.grey
		ink = C3.grey_lo
	draw_rect(rect.grow(-2), fill)
	label(rect, value, ink)


func bar3(rect: Rect2, value: int, top: int, name: String, color: Color) -> void:
	var tab := sw(name) + 6.0
	draw_rect(rect, C3.black)
	small(Rect2(rect.position.x, rect.position.y - 1, tab, rect.size.y + 1), name, C3.cream)
	var field := Rect2(rect.position.x + tab, rect.position.y + 2, rect.size.x - tab - 2, rect.size.y - 4)
	draw_rect(field, C3.violet)
	r(field.position.x, field.position.y, roundf(field.size.x * value / top), field.size.y, color)
	small(Rect2(field.position.x, rect.position.y - 1, field.size.x, rect.size.y + 1), "%d/%d" % [value, top], C3.cream)


func chip3(at: Vector2, value: String, color = null) -> float:
	var w := sw(value) + 8.0
	r(at.x + 1, at.y + 1, w, 10, C3.black)
	r(at.x, at.y, w, 10, C3.black)
	r(at.x + 1, at.y + 1, w - 2, 8, C3.cream if color == null else color)
	small(Rect2(at.x, at.y - 1, w, 11), value, C3.black)
	return w + 3.0


## Freccia segnaletica: i tratti si incastrano uno nell'altro.
func segment3(rect: Rect2, name: String, limit: int, current: bool) -> void:
	var fill: Color = C3.pink if current else C3.violet
	var h := int(rect.size.y)
	for y in h:
		var tip := float(mini(y, h - 1 - y))
		r(rect.position.x + tip, rect.position.y + y, rect.size.x, 1, C3.black)
		if y > 0 and y < h - 1:
			r(rect.position.x + tip + 2, rect.position.y + y, rect.size.x - 4, 1, fill)
	small(Rect2(rect.position.x + 11, rect.position.y - 1, rect.size.x - 24, rect.size.y + 1), name, C3.black if current else C3.cream, HORIZONTAL_ALIGNMENT_LEFT)
	if limit > 0:
		r(rect.end.x - 10, rect.position.y + 2, 10, rect.size.y - 4, C3.black)
		small(Rect2(rect.end.x - 10, rect.position.y - 1, 11, rect.size.y + 1), str(limit), C3.cream)


func energy3(at: Vector2, have: int, top: int) -> void:
	r(at.x, at.y, 40, 14, C3.black)
	small(Rect2(at.x, at.y, 40, 14), "energia", C3.cream)
	for i in top:
		var x := at.x + 42.0 + i * 15.0
		r(x + 2, at.y + 2, 13, 14, C3.black)
		r(x, at.y, 13, 14, C3.black)
		r(x + 2, at.y + 2, 9, 10, C3.pink if i < have else C3.grey_lo)
		icon("speed", Vector2(x + 3, at.y + 4), C3.black if i < have else C3.grey)


## Cifra enorme con lo slogan sotto: la velocità è la star.
func speed3(rect: Rect2, value: int, limit: int) -> void:
	panel3(rect, "velocità")
	var over := value > limit
	huge(Rect2(rect.position.x + 4, rect.position.y + 13, 40, 30), "%02d" % value, C3.hp if over else C3.black)
	for i in 10:
		var color: Color = C3.grey
		if i < value:
			color = C3.hp if i >= limit else C3.black
		r(rect.position.x + 46 + i * 5, rect.position.y + 38 - i * 2, 4, 4 + i * 2, color)
	var band := Rect2(rect.position.x + 2, rect.end.y - 15, rect.size.x - 4, 13)
	draw_rect(band, C3.hp if over else C3.black)
	small(band, "rallenta! -3 vita" if over else "più veloce = più profitto", C3.cream)


## Fumetto a denti di sega.
func intent3(rect: Rect2, value: String) -> void:
	for x in range(0, int(rect.size.x), 4):
		r(rect.position.x + x, rect.position.y - 2, 2, 2, C3.black)
		r(rect.position.x + x + 2, rect.end.y, 2, 2, C3.black)
	draw_rect(rect, C3.black)
	draw_rect(rect.grow(-2), C3.hp)
	big(Rect2(rect.position.x, rect.position.y, rect.size.x, rect.size.y - 1), value, C3.cream)


# --- smistamento ------------------------------------------------------------------------

func panel(rect: Rect2, title := "") -> void:
	call("panel%d" % skin, rect, title)


func button(rect: Rect2, value: String, state := NORMAL) -> void:
	call("button%d" % skin, rect, value, state)


func bar(rect: Rect2, value: int, top: int, name: String, kind := "hp") -> void:
	call("bar%d" % skin, rect, value, top, name, pal()[kind])


func chip(at: Vector2, value: String, color = null) -> float:
	return call("chip%d" % skin, at, value, color)


func pal() -> Dictionary:
	return [C1, C2, C3][skin - 1]


func text_color() -> Color:
	return [C1.ink, C2.cream, C3.black][skin - 1]


func _draw() -> void:
	if sheet == "s":
		_fight()
	else:
		_kit()


## Schermata di scontro in corsa, con la scena vera dietro.
func _fight() -> void:
	button(Rect2(6, 5, 46, 14), "turno 2", OFF if skin != 1 else NORMAL)
	var segments := [["curva", 4], ["rettilineo", 0], ["galleria", 5], ["ponte", 3], ["rettilineo", 0]]
	for i in segments.size():
		call("segment%d" % skin, Rect2(60 + i * (62 if skin != 3 else 60), 5, 60 if skin != 3 else 64, 14), segments[i][0], segments[i][1], i == 0)
	button(Rect2(432, 5, 42, 14), "menu")
	# Pezzi montati.
	chip(Vector2(6, 40), "rottamante 3")
	chip(Vector2(6, 53), "rottamefante 2")
	bar(Rect2(64, 62, 86, 10), 80, 80, "vita")
	chip(Vector2(64, 75), "scudo 8", pal().shield)
	call("intent%d" % skin, Rect2(236, 22, 94, 26 if skin == 1 else 18), "ATTACCO 13")
	var ey := 52.0 if skin == 1 else 46.0
	bar(Rect2(236, ey, 94, 10), 60, 60, "trivella")
	var x := 236.0
	x += chip(Vector2(x, ey + 13), "vel 5")
	chip(Vector2(x, ey + 13), "fragile 2", pal().hp)
	call("energy%d" % skin, Vector2(6, 184), 2, 3)
	call("speed%d" % skin, Rect2(6, 204, 100, 62), 5, 4)
	var hand := ["rottamedraco", "frenata", "slancio_in_curva", "carica_euforica", "spinta_frenetica"]
	for i in hand.size():
		if i != 1:
			card(Vector2(108 + i * 56, 178), hand[i], "rail", ATC, false, i == 0)
	card(Vector2(108 + 56, 158), hand[1], "rail", ATC, true)
	chip(Vector2(408, 212), "mazzo 7")
	chip(Vector2(408, 225), "scarti 0")
	button(Rect2(400, 241, 74, 23), "FINE TURNO")


## Tavola dei componenti.
func _kit() -> void:
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), pal().bg)
	big(Rect2(8, 2, 300, 14), "INTERFACCIA " + NAMES[skin], Color("f2e2c0"), HORIZONTAL_ALIGNMENT_LEFT)
	var note := Color("a9abb8")
	var states := ["normale", "puntatore sopra", "premuto", "spento"]
	for i in 4:
		small(Rect2(8 + i * 84, 20, 76, 9), states[i], note)
		button(Rect2(8 + i * 84, 31, 76, 23), "FINE TURNO", i)
		button(Rect2(8 + i * 84, 60, 44, 14), "menu", i)
		button(Rect2(56 + i * 84, 60, 28, 14), "x2", i)
	# Finestra di fine scontro.
	panel(Rect2(8, 84, 216, 112), "scontro vinto")
	var ink := text_color()
	big(Rect2(8, 100, 216, 16), "SCEGLI LA RICOMPENSA", ink)
	var rows := ["una carta nuova per il mazzo", "12 rottami", "un oggetto dal relitto"]
	for i in rows.size():
		small(Rect2(26, 120 + i * 13, 150, 10), rows[i], ink, HORIZONTAL_ALIGNMENT_LEFT)
		button(Rect2(178, 119 + i * 13, 36, 11), "prendi", HOVER if i == 0 else NORMAL)
	button(Rect2(26, 166, 80, 21), "PROSEGUI")
	button(Rect2(134, 166, 80, 21), "SALTA", OFF)
	# Riquadro informativo.
	panel(Rect2(8, 204, 216, 58), "oggetto di junking")
	var tip := UI.wrap(UI.small(), "UNA VOLTA PER TURNO: SPENDI 1 ENERGIA PER ATTIVARE SUBITO UN PEZZO MONTATO, CONSUMANDO UNA SUA CARICA.", UI.SMALL, 196)
	for i in tip.size():
		small(Rect2(18, 219 + i * 8, 200, 9), tip[i], ink, HORIZONTAL_ALIGNMENT_LEFT)
	# Barre, stati, percorso.
	small(Rect2(344, 20, 128, 9), "barre e stati", note, HORIZONTAL_ALIGNMENT_LEFT)
	bar(Rect2(344, 31, 128, 10), 52, 80, "vita")
	bar(Rect2(344, 45, 128, 10), 60, 60, "trivella")
	var x := 344.0
	x += chip(Vector2(x, 60), "scudo 8", pal().shield)
	x += chip(Vector2(x, 60), "fragile 2", pal().hp)
	chip(Vector2(x, 60), "forza +2")
	small(Rect2(236, 84, 236, 9), "il percorso: tratto attuale e prossimi", note, HORIZONTAL_ALIGNMENT_LEFT)
	var segments := [["curva", 4], ["rettilineo", 0], ["galleria", 5]]
	for i in segments.size():
		call("segment%d" % skin, Rect2(236 + i * 66, 95, 64, 14), segments[i][0], segments[i][1], i == 0)
	small(Rect2(236, 116, 236, 9), "intenzione del nemico", note, HORIZONTAL_ALIGNMENT_LEFT)
	call("intent%d" % skin, Rect2(236, 128, 94, 26 if skin == 1 else 18), "ATTACCO 13")
	call("energy%d" % skin, Vector2(344, 128), 2, 3)
	small(Rect2(236, 160, 236, 9), "velocità: sotto il limite e oltre", note, HORIZONTAL_ALIGNMENT_LEFT)
	call("speed%d" % skin, Rect2(236, 171, 100, 62), 3, 4)
	call("speed%d" % skin, Rect2(346, 171, 100, 62), 6, 4)
	x = 236.0
	x += chip(Vector2(x, 242), "mazzo 7")
	x += chip(Vector2(x, 242), "scarti 0")
	chip(Vector2(x, 242), "consumate 2")
