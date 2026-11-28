extends "res://proposte/carte.gd"
## Tavole di proposta ispirate al video di riferimento: carattere a spaziatura
## fissa, parole chiave colorate, aloni a retinatura, riquadri sottili con la
## linea che indica l'oggetto. Non fa parte del gioco.
##
##   godot --path . res://proposte/riferimento.tscn -- s /percorso/uscita.png
##
## s = scontro sulla scena vera, k = componenti, a = carte col carattere nuovo,
## b = carte col carattere piccolo per i testi.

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
	elif sheet == "k":
		_kit()
	else:
		_cards(sheet == "a")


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


# --- carte nello stile del riferimento ---------------------------------------------------

const INK_RED := Color("b8182a")
const INK_BLUE := Color("2a56a8")
const INK_GOLD := Color("8a5c00")


## Colore della parola chiave di una riga di regole: 0 rosso, 1 azzurro, 2 oro.
func key_color(rule: String, light: bool) -> Color:
	var low := rule.to_lower()
	var pick := -1
	if low.contains("dann") or low.contains("bruc") or low.contains("fragile") or low.contains("consuma"):
		pick = 0
	elif low.contains("scudo"):
		pick = 1
	elif low.contains("vel") or low.contains("forza") or low.contains("pesca"):
		pick = 2
	if pick < 0:
		return BLACK if light else CREAM
	return [INK_RED, INK_BLUE, INK_GOLD][pick] if light else [RED, BLUE, GOLD][pick]


func fit_mono(value: String, width: float) -> Array[String]:
	var lines: Array[String] = []
	var current := ""
	for word in value.split(" "):
		var attempt := word if current == "" else current + " " + word
		if tw(attempt) > width and current != "":
			lines.append(current)
			current = word
		else:
			current = attempt
	if current != "":
		lines.append(current)
	return lines


## Una riga centrata: i numeri prendono il colore della parola chiave.
func rule_line(center: float, y: float, value: String, base: Color, key: Color, wide: bool) -> void:
	var words := value.split(" ")
	var total := tw(value) if wide else UI.width(UI.small(), value.to_upper(), UI.SMALL)
	var x := roundf(center - total / 2.0)
	for i in words.size():
		var word: String = words[i] + (" " if i < words.size() - 1 else "")
		var color := key if (words[i].is_valid_int() or words[i].begins_with("+") or words[i].begins_with("-")
			or words[i].trim_suffix(":").trim_suffix(",").is_valid_int()) else base
		if wide:
			draw_string(mono, Vector2(x, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
			x += tw(word)
		else:
			draw_string(UI.small(), Vector2(x, y), word.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, color)
			x += UI.width(UI.small(), word.to_upper(), UI.SMALL)


func card_size(wide: bool) -> Vector2:
	return Vector2(100, 140) if wide else Vector2(72, 108)


## Carta: scura in corsa, chiara a piedi. Bordo sottile, parole chiave colorate.
func card_r(at: Vector2, id: String, face: String, wide: bool, hover := false, off := false) -> void:
	var size := card_size(wide)
	var w := size.x
	var h := size.y
	var light := face == "foot"
	var paper: Color = CREAM if light else BLACK
	var ink: Color = BLACK if light else CREAM
	var soft: Color = Color("7a7262") if light else DIM
	if hover:
		glow(at + size / 2.0, w * 0.85, Color(GOLD, 0.45))
	draw_set_transform(at)
	# Linguetta dell'altra faccia.
	var back := other(face)
	px(w - 17, h - 1, 13, 10, BLACK if light else DIM)
	px(w - 16, h - 1, 11, 9, BLACK if light else CREAM)
	icon(back, Vector2(w - 14, h), CREAM if light else BLACK)
	px(-1, -1, w + 2, h + 2, BLACK)
	px(0, 0, w, h, CREAM if hover else (BLACK if light else DIM))
	px(1, 1, w - 2, h - 2, paper)
	var art_h := 48.0 if wide else 42.0
	art(id, Rect2(3, 3, w - 6, art_h))
	px(3, 3 + art_h, w - 6, 1, ink if light else FAINT)
	# Nome.
	var name := CardDB.face_name(id, face)
	var y := 3.0 + art_h + 3.0
	if wide:
		var lines := fit_mono(name, w - 8)
		for i in lines.size():
			draw_string(mono, Vector2(roundf((w - tw(lines[i])) / 2.0), y + 9 + i * 12), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
		y += 12.0 * lines.size() + 3.0
	else:
		var lines := fit(name, w - 8)
		for i in lines.size():
			small(Rect2(3, y + i * 8, w - 6, 9), lines[i], ink)
		y += 8.0 * lines.size() + 3.0
	px(roundf(w / 2.0) - 10, y, 20, 1, soft)
	# Regole.
	var rows: Array = []
	for rule in CardDB.face_lines(id, face):
		var key := key_color(rule, light)
		var pieces: Array[String] = fit_mono(rule, w - 8) if wide else fit(rule, w - 8)
		for piece in pieces:
			rows.append([piece, key])
	var pitch := 12.0 if wide else 8.0
	var room := h - 4.0 - y
	var top := y + 3.0 + maxf(0.0, floorf((room - 3.0 - rows.size() * pitch) / 2.0))
	for i in rows.size():
		rule_line(w / 2.0, top + (9 if wide else 7) + i * pitch, rows[i][0], ink, rows[i][1], wide)
	# Costo: cifra grande sull'illustrazione. Bandierina della corporazione.
	px(2, 2, 17, 21, BLACK)
	px(2, 23, 17, 1, DIM)
	px(19, 2, 1, 22, DIM)
	draw_string(mono, Vector2(4, 20), str(CardDB.cost(id, face)), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GOLD)
	px(w - 12, -2, 9, 13, BLACK)
	px(w - 11, -1, 7, 11, ATC)
	px(w - 8, 9, 1, 1, BLACK)
	px(w - 9, 10, 3, 1, BLACK)
	if off:
		px(-1, -1, w + 2, h + 11, Color(BLACK, 0.62))
	draw_set_transform(Vector2.ZERO)


func _cards(wide: bool) -> void:
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color("0e0b14"))
	var size := card_size(wide)
	t(8, 13, "CARTE — " + ("TUTTO COL CARATTERE NUOVO" if wide else "CARATTERE PICCOLO PER I TESTI"), CREAM)
	var samples := [["schianto_in_derapata", "rail"], ["schianto_in_derapata", "foot"], ["rottamedraco", "rail"], ["rottamedraco", "foot"]]
	var step := size.x + (8.0 if wide else 12.0)
	if wide:
		samples = [["schianto_in_derapata", "rail"], ["schianto_in_derapata", "foot"], ["rottamedraco", "foot"]]
	for i in samples.size():
		card_r(Vector2(12 + i * step, 22), samples[i][0], samples[i][1], wide)
	# La mano in corsa, con una carta sotto il puntatore e una non giocabile.
	var hand := ["sgasata_nera", "rottamuccello", "accelerata_appariscente", "rottamante", "inchiodata_emergenza"]
	var spread := size.x - (40.0 if wide else 14.0)
	var left := 16.0 if wide else 20.0
	var hand_top := 270.0 - (68.0 if wide else 70.0)
	for i in hand.size():
		if i != 4:
			card_r(Vector2(left + i * spread, hand_top), hand[i], "rail", wide, false, i == 1)
	card_r(Vector2(left + 4 * spread + (116.0 if wide else 20.0), 270.0 - size.y - 12.0), hand[4], "rail", wide, true)
