extends "res://proposte/carte.gd"
## Tavole di proposta ispirate al video di riferimento: carattere a spaziatura
## fissa, parole chiave colorate, aloni a retinatura, riquadri sottili con la
## linea che indica l'oggetto. Non fa parte del gioco.
##
##   godot --path . res://proposte/riferimento.tscn -- s /percorso/uscita.png
##
## s = scontro sulla scena vera, k = componenti.

const Stage3D := preload("res://scripts/stage3d.gd")
const POST := preload("res://shaders/pixel_post.gdshader")

const BLACK := Color("08060c")
const CREAM := Color("efe6d0")
const DIM := Color("9a917f")
const FAINT := Color("5a5348")
const RED := Color("e0283a")
const GOLD := Color("f2c14e")
const BLUE := Color("8fb8ff")
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

var mono: FontFile
var sheet := "s"


func _ready() -> void:
	super._ready()
	sheet = variant
	variant = "d"
	mono = load("res://proposte/caratteri/DepartureMono-Regular.otf")
	mono.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	mono.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	mono.hinting = TextServer.HINTING_NONE
	if sheet == "s":
		var viewport := SubViewport.new()
		viewport.size = Stage3D.RENDER_SIZE
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		viewport.add_child(Stage3D.new())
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


# --- mattoni --------------------------------------------------------------------

func px(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func tw(value: String, size := 11) -> float:
	return mono.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Testo con il carattere a spaziatura fissa; y è la riga di base.
func t(x: float, y: float, value: String, color: Color, size := 11) -> float:
	if color != BLACK:
		draw_string(mono, Vector2(roundf(x) + 1, roundf(y) + 1), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(BLACK, 0.9))
	draw_string(mono, Vector2(roundf(x), roundf(y)), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return x + tw(value, size)


## Riga centrata fatta di pezzi di colore diverso: le parole chiave spiccano.
func rich(center: float, y: float, parts: Array, size := 11) -> void:
	var total := 0.0
	for part: Array in parts:
		total += tw(part[0], size)
	var x := roundf(center - total / 2.0)
	for part: Array in parts:
		# Ombra di un pixel: il testo si legge anche sopra la scena.
		x = t(x, y, part[0], part[1], size)


## Alone a retinatura: fitto al centro, rado verso il bordo.
func glow(center: Vector2, radius: float, color: Color, strength := 1.0) -> void:
	for y in range(int(center.y - radius), int(center.y + radius) + 1):
		for x in range(int(center.x - radius), int(center.x + radius) + 1):
			var d := Vector2(x, y).distance_to(center) / radius
			if d < 1.0 and (1.0 - d) * (1.0 - d) * strength * 16.0 > BAYER[(x & 3) + (y & 3) * 4] + 0.5:
				px(x, y, 1, 1, color)


func line(a: Vector2, b: Vector2, color: Color) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / maxf(steps, 1.0))
		px(roundf(p.x), roundf(p.y), 1, 1, color)


func box(rect: Rect2, edge: Color, fill := Color(BLACK, 0.82)) -> void:
	draw_rect(rect, fill)
	px(rect.position.x, rect.position.y, rect.size.x, 1, edge)
	px(rect.position.x, rect.end.y - 1, rect.size.x, 1, edge)
	px(rect.position.x, rect.position.y, 1, rect.size.y, edge)
	px(rect.end.x - 1, rect.position.y, 1, rect.size.y, edge)


## Nota con la linea che indica l'oggetto, come le didascalie del video.
func note(rect: Rect2, target: Vector2) -> void:
	var from := Vector2(clampf(target.x, rect.position.x, rect.end.x - 1), rect.end.y - 1 if target.y > rect.end.y else rect.position.y)
	line(from, target, DIM)
	px(target.x - 1, target.y - 1, 3, 3, CREAM)
	box(rect, DIM)


func meter(x: float, y: float, w: float, value: float, color: Color) -> void:
	px(x, y, w, 2, FAINT)
	px(x, y, roundf(w * value), 2, color)


## Rombo: pieno e luminoso per il tratto attuale, vuoto per i prossimi.
func diamond(center: Vector2, current: bool, color: Color) -> void:
	if current:
		glow(center, 11.0, Color(color, 0.55))
	for i in 4:
		if current:
			px(center.x - i, center.y - 3 + i, i * 2 + 1, 1, color)
			px(center.x - i, center.y + 3 - i, i * 2 + 1, 1, color)
		else:
			for s: int in [-1, 1]:
				px(center.x + s * i, center.y - 3 + i, 1, 1, color)
				px(center.x + s * i, center.y + 3 - i, 1, 1, color)


func button(rect: Rect2, value: String, state := 0) -> void:
	var edge: Color = [GOLD, CREAM, GOLD, FAINT][state]
	if state == 1:
		glow(rect.get_center(), rect.size.x * 0.55, Color(GOLD, 0.3))
	box(rect, edge, GOLD if state == 2 else Color(BLACK, 0.85))
	t(rect.position.x + roundf((rect.size.x - tw(value)) / 2.0), rect.position.y + roundf(rect.size.y / 2.0) + 4, value,
		BLACK if state == 2 else edge)


func speed(x: float, y: float, value: int, limit: int) -> void:
	var over := value > limit
	t(x, y, "VELOCITÀ", DIM)
	if over:
		glow(Vector2(x + 16, y + 20), 22.0, Color(RED, 0.4))
	t(x, y + 30, "%02d" % value, RED if over else CREAM, 22)
	for i in 10:
		var color: Color = FAINT
		if i < value:
			color = RED if i >= limit else CREAM
		px(x + 40 + i * 5, y + 28 - i * 2, 3, 3 + i * 2, color)
	px(x + 40 + limit * 5 - 1, y + 6, 1, 26, RED)
	t(x, y + 44, "LIMITE %d" % limit, RED if over else DIM)
	if over:
		t(x + 62, y + 44, "-3 VITA", RED)


func energy(x: float, y: float, have: int, top: int) -> void:
	t(x, y, "ENERGIA", DIM)
	for i in top:
		var c := Vector2(x + 62 + i * 12, y - 4)
		if i < have:
			glow(c, 8.0, Color(GOLD, 0.5))
			px(c.x - 2, c.y - 2, 5, 5, GOLD)
			px(c.x - 1, c.y - 1, 2, 2, CREAM)
		else:
			box(Rect2(c.x - 2, c.y - 2, 5, 5), FAINT, Color(0, 0, 0, 0))


func _draw() -> void:
	if sheet == "s":
		_fight()
	else:
		_kit()


func _fight() -> void:
	# La scena si scurisce ai bordi: lo sguardo resta al centro.
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color(BLACK, 0.22))
	for y in 270:
		for x in 480:
			var edge := maxf(absf(x - 240.0) / 240.0, absf(y - 135.0) / 135.0)
			var top := clampf((84.0 - y) / 60.0, 0.0, 1.0)
			var bottom := clampf((y - 184.0) / 40.0, 0.0, 1.0)
			var dark := maxf(maxf(top, bottom), clampf((edge - 0.86) / 0.14, 0.0, 1.0))
			if dark * 16.0 > BAYER[(x & 3) + (y & 3) * 4] + 0.5:
				px(x, y, 1, 1, Color(BLACK, 0.88))
	# Il percorso: una fila di segni, come il contatore del video.
	var limits := [4, 0, 5, 3, 0]
	for i in limits.size():
		var c := Vector2(196 + i * 22, 12)
		diamond(c, i == 0, GOLD if i == 0 else (RED if limits[i] > 0 else DIM))
		if limits[i] > 0:
			t(c.x - 3, c.y + 15, str(limits[i]), GOLD if i == 0 else DIM)
	for i in 3:
		px(308 + i * 9, 12, 5, 1, FAINT)
	rich(240, 42, [["TURNO 2 · CURVA · LIMITE 4", DIM]])
	rich(240, 57, [["La trivella ", CREAM], ["attacca", RED], [" per ", CREAM], ["13", RED], [".", CREAM]])
	rich(240, 71, [["Corri a ", CREAM], ["5", GOLD], [": è ", CREAM], ["troppo", RED], [".", CREAM]])
	# Didascalie con la linea che indica l'oggetto.
	note(Rect2(12, 88, 96, 31), Vector2(96, 132))
	t(17, 99, "VITA", DIM)
	t(52, 99, "80/80", CREAM)
	meter(17, 103, 86, 1.0, RED)
	t(17, 115, "SCUDO 8", BLUE)
	note(Rect2(338, 88, 130, 31), Vector2(318, 128))
	t(343, 99, "TRIVELLA", DIM)
	t(407, 99, "60/60", CREAM)
	meter(343, 103, 120, 1.0, RED)
	t(343, 115, "FRAGILE 2", RED)
	# Braci nell'aria.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 26:
		var p := Vector2(rng.randi_range(120, 380), rng.randi_range(80, 170))
		px(p.x, p.y, 1, 1, GOLD if i % 3 == 0 else RED)
	energy(10, 194, 2, 3)
	speed(10, 212, 5, 4)
	var hand := ["rottamedraco", "frenata", "slancio_in_curva", "carica_euforica", "spinta_frenetica"]
	glow(Vector2(116 + 53 + 34, 212), 58.0, Color(GOLD, 0.4))
	for i in hand.size():
		if i != 1:
			card(Vector2(116 + i * 53, 180), hand[i], "rail", ATC, false, i == 0)
	card(Vector2(116 + 53, 160), hand[1], "rail", ATC, true)
	t(400, 214, "MAZZO 7", DIM)
	t(400, 227, "SCARTI 0", DIM)
	button(Rect2(396, 244, 80, 20), "FINE TURNO")


func _kit() -> void:
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), BLACK)
	t(8, 16, "STILE DEL RIFERIMENTO — COMPONENTI", CREAM)
	t(8, 34, "Testo", DIM)
	t(8, 48, "ETICHETTA PICCOLA · DATO · LUOGO", DIM)
	rich(110, 62, [["Frase con una ", CREAM], ["parola", GOLD], [" chiave.", CREAM]])
	rich(110, 76, [["Il pericolo è sempre ", CREAM], ["rosso", RED], [".", CREAM]])
	t(8, 104, "05", CREAM, 22)
	t(44, 104, "13", RED, 22)
	t(80, 104, "cifre grandi", DIM)
	t(8, 126, "Pulsanti", DIM)
	for i in 4:
		button(Rect2(8 + i * 58, 134, 54, 18), ["GIOCA", "SOPRA", "PREMUTO", "SPENTO"][i], i)
	t(8, 176, "Finestra", DIM)
	box(Rect2(8, 182, 224, 80), DIM)
	rich(120, 198, [["Scontro ", CREAM], ["vinto", GOLD], [".", CREAM]])
	t(18, 216, "Una carta nuova", CREAM)
	t(18, 229, "12 rottami", CREAM)
	t(18, 242, "Un oggetto dal relitto", CREAM)
	button(Rect2(178, 205, 46, 14), "PRENDI", 1)
	button(Rect2(178, 220, 46, 14), "PRENDI")
	button(Rect2(178, 235, 46, 14), "PRENDI")
	t(250, 34, "Percorso", DIM)
	var limits := [4, 0, 5, 3, 0]
	for i in limits.size():
		var c := Vector2(262 + i * 22, 50)
		diamond(c, i == 0, GOLD if i == 0 else (RED if limits[i] > 0 else DIM))
		if limits[i] > 0:
			t(c.x - 3, c.y + 15, str(limits[i]), GOLD if i == 0 else DIM)
	t(250, 92, "Didascalia con linea", DIM)
	note(Rect2(250, 98, 130, 31), Vector2(420, 150))
	t(255, 109, "TRIVELLA", DIM)
	t(319, 109, "52/60", CREAM)
	meter(255, 113, 120, 0.86, RED)
	t(255, 125, "FRAGILE 2", RED)
	glow(Vector2(420, 150), 16.0, Color(RED, 0.5))
	t(250, 176, "Energia e velocità", DIM)
	energy(250, 196, 2, 3)
	speed(250, 212, 3, 4)
	speed(366, 212, 6, 4)
