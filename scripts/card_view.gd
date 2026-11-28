extends Control
## Una carta, disegnata sulla griglia a 480x270.
##
## La faccia in corsa è scura, quella a piedi è chiara: a colpo d'occhio si
## capisce in che scontro si è. Bordo sottile, numeri nel colore della parola
## chiave (rosso i danni, azzurro lo scudo, ambra velocità e forza).

const CardDB := preload("res://scripts/card_db.gd")
const Roster := preload("res://scripts/roster.gd")
const UI := preload("res://scripts/ui.gd")

signal chosen(view: Control)
## Il puntatore entra o esce: chi mostra la carta può aprire il riquadro con
## entrambe le facce.
signal hover_changed(view: Control, inside: bool)

const SIZE := Vector2(72, 108)
const ART_HEIGHT := 42.0
## Il testo sta a sinistra, entro questa larghezza: in mano le carte si
## coprono, e di ognuna resta visibile solo la parte sinistra.
## In mano la carta è una tessera bassa, con nome e regole: copre poco della
## scena. Sotto il puntatore sale la carta intera.
const TILE_H := 46.0
const TEXT_LEFT := 4.0
const TEXT_WIDTH := 52.0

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
## Segni delle due facce, per la linguetta: ruota (in corsa) e stivale (a piedi).
const FACE_ICONS := {
	"rail": [".ooooo.", "o..o..o", "o..o..o", "ooooooo", "o..o..o", "o..o..o", ".ooooo."],
	"foot": [".ooo...", ".ooo...", ".ooo...", ".oooo..", ".oooooo", ".oooooo", "......."],
}

## Illustrazioni segnaposto: l'immagine del modello di chi porta la carta,
## per identificativo. Le riempie la schermata che mostra le carte; dove
## manca si vede l'icona del tipo di effetto.
static var art := {}

var card_id := ""
## Faccia mostrata: "rail" (in corsa) oppure "foot" (a piedi).
var scenario := "rail"
var cost := 0
var playable := true
var hovered := false
## Dove sta la carta quando è ferma in mano: sotto il puntatore si alza.
var rest_position := Vector2.ZERO
var moving := false
## Vero per le carte in mano: da ferme sono tessere (vedi TILE_H).
var compact := false


func setup(id: String, scenario_name: String, can_play: bool = true, shown_cost: int = -1) -> void:
	card_id = id
	scenario = scenario_name
	cost = CardDB.cost(id, scenario) if shown_cost < 0 else shown_cost
	playable = can_play
	custom_minimum_size = Vector2.ZERO
	size = Vector2(SIZE.x, TILE_H) if compact else SIZE
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	queue_redraw()


## Di quanto si alza sotto il puntatore: abbastanza da uscire per intero dal
## bordo basso dello schermo, linguetta compresa.
func lift() -> float:
	return maxf(10.0, rest_position.y + SIZE.y + 11.0 - UI.SCREEN.y)


func _on_hover(value: bool) -> void:
	hovered = value
	z_index = 10 if value else 0
	if compact:
		# La carta intera prende il posto della tessera e arriva fino al
		# bordo basso, così il puntatore le resta sopra.
		if not moving:
			size = SIZE + Vector2(0, 11) if value else Vector2(SIZE.x, TILE_H)
			position = rest_position - (Vector2(0, lift()) if value else Vector2.ZERO)
	elif not moving:
		position = rest_position + (Vector2(0, -lift()) if value and playable else Vector2.ZERO)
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


## La tessera: nome e regole in breve, costo su una linguetta che sporge.
func _draw_tile() -> void:
	var w := SIZE.x
	var h := TILE_H
	var light := scenario == "foot"
	var ink := UI.BLACK if light else UI.BONE
	var soft := Color("7a7262") if light else UI.DIM
	var small := UI.small()
	# Linguetta del costo e bandierina della corporazione, sopra il bordo.
	var discounted := cost < CardDB.cost(card_id, scenario)
	draw_rect(Rect2(1, -11, 13, 13), UI.BLACK)
	draw_rect(Rect2(2, -10, 11, 11), UI.TEAL if discounted else UI.AMBER)
	draw_string(UI.mono(), Vector2(4, -1), str(cost), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.MONO, UI.BLACK)
	draw_rect(Rect2(16, -5, 6, 6), UI.BLACK)
	draw_rect(Rect2(17, -4, 4, 4), UI.YELLOW)
	draw_rect(Rect2(-1, -1, w + 2, h + 2), UI.BLACK)
	draw_rect(Rect2(0, 0, w, h), UI.BLACK if light else UI.DIM)
	draw_rect(Rect2(1, 1, w - 2, h - 2), UI.BONE if light else UI.BLACK)
	var y := 2.0
	var name_lines := _wrap(CardDB.face_name(card_id, scenario).to_upper(), small, TEXT_WIDTH)
	for i in name_lines.size():
		UI.text(self, small, Rect2(TEXT_LEFT, y + i * 8, w, 9), name_lines[i], UI.SMALL, ink, HORIZONTAL_ALIGNMENT_LEFT)
	y += 8.0 * name_lines.size() + 2.0
	draw_rect(Rect2(TEXT_LEFT, y, 20, 1), soft)
	var rows: Array = []
	for rule in _tile_rules():
		var key := _key_color(rule, light)
		for piece in _wrap(rule.to_upper(), small, TEXT_WIDTH):
			rows.append([piece, key])
	var fits := int((h - 2.0 - y - 2.0) / 8.0)
	if rows.size() > fits:
		rows = rows.slice(0, fits - 1)
		rows.append(["...", soft])
	for i in rows.size():
		_rule_line(y + 9.0 + i * 8.0, rows[i][0], ink, rows[i][1])
	if not playable:
		draw_rect(Rect2(-1, -11, w + 2, h + 12), Color(UI.BLACK, 0.62))


## Regole in breve per la tessera: le evocazioni stanno su due righe.
func _tile_rules() -> Array[String]:
	var face: Dictionary = CardDB.face(card_id, scenario)
	if not face.has("summon"):
		return CardDB.face_lines(card_id, scenario)
	var summon: Dictionary = face["summon"]
	var lines: Array[String] = ["Pezzo x%d" % summon["charges"] if summon.has("charges") else "Creatura: %d" % summon["hp"]]
	lines.append_array(CardDB.effect_lines(summon["effects"]))
	return lines


func _draw() -> void:
	if compact and not hovered:
		_draw_tile()
		return
	var w := SIZE.x
	var h := SIZE.y
	var light := scenario == "foot"
	var paper := UI.BONE if light else UI.BLACK
	var ink := UI.BLACK if light else UI.BONE
	var soft := Color("7a7262") if light else UI.DIM
	var lit := hovered and (playable or compact)
	if lit:
		UI.glow(self, SIZE / 2.0, 60, Color(UI.AMBER, 0.45))

	# Linguetta dell'altra faccia, che sporge sotto.
	draw_rect(Rect2(w - 17, h - 1, 13, 10), UI.BLACK if light else UI.DIM)
	draw_rect(Rect2(w - 16, h - 1, 11, 9), UI.BLACK if light else UI.BONE)
	UI.pixel_icon(self, FACE_ICONS["rail" if light else "foot"], Vector2(w - 14, h), 1.0, {"o": UI.BONE if light else UI.BLACK})

	draw_rect(Rect2(-1, -1, w + 2, h + 2), UI.BLACK)
	draw_rect(Rect2(0, 0, w, h), UI.BONE if lit else (UI.BLACK if light else UI.DIM))
	draw_rect(Rect2(1, 1, w - 2, h - 2), paper)
	_draw_art(Rect2(3, 3, w - 6, ART_HEIGHT))
	draw_rect(Rect2(3, 3 + ART_HEIGHT, w - 6, 1), ink if light else UI.FAINT)

	var small := UI.small()
	var y := 3.0 + ART_HEIGHT + 3.0
	var name_lines := _wrap(CardDB.face_name(card_id, scenario).to_upper(), small, TEXT_WIDTH)
	for i in name_lines.size():
		UI.text(self, small, Rect2(TEXT_LEFT, y + i * 8, w - 6, 9), name_lines[i], UI.SMALL, ink, HORIZONTAL_ALIGNMENT_LEFT)
	y += 8.0 * name_lines.size() + 3.0
	draw_rect(Rect2(TEXT_LEFT, y, 20, 1), soft)

	# Regole: le righe troppo lunghe vanno a capo; i numeri prendono il
	# colore della parola chiave della riga.
	var rows: Array = []
	for rule in CardDB.face_lines(card_id, scenario):
		var key := _key_color(rule, light)
		for piece in _wrap(rule.to_upper(), small, TEXT_WIDTH):
			rows.append([piece, key])
	# Partono subito sotto il nome: in mano la parte bassa della carta è
	# fuori dallo schermo.
	var top := y + 3.0
	# Se non ci stanno tutte, le ultime si leggono nel riquadro sotto il puntatore.
	var fits := int((h - 3.0 - top) / 8.0)
	if rows.size() > fits:
		rows = rows.slice(0, fits - 1)
		rows.append(["...", soft])
	for i in rows.size():
		_rule_line(top + 7.0 + i * 8.0, rows[i][0], ink, rows[i][1])

	# Costo: cifra grande sull'illustrazione. Verde se la carta è scontata.
	var discounted := cost < CardDB.cost(card_id, scenario)
	draw_rect(Rect2(2, 2, 17, 21), UI.BLACK)
	draw_rect(Rect2(2, 23, 17, 1), UI.DIM)
	draw_rect(Rect2(19, 2, 1, 22), UI.DIM)
	draw_string(UI.mono(), Vector2(4, 20), str(cost), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.MONO_BIG, UI.TEAL if discounted else UI.AMBER)
	# Bandierina nel colore della corporazione.
	draw_rect(Rect2(w - 12, -2, 9, 13), UI.BLACK)
	draw_rect(Rect2(w - 11, -1, 7, 11), UI.YELLOW)
	draw_rect(Rect2(w - 8, 9, 1, 1), UI.BLACK)
	draw_rect(Rect2(w - 9, 10, 3, 1), UI.BLACK)

	if not playable:
		draw_rect(Rect2(-1, -1, w + 2, h + 11), Color(UI.BLACK, 0.62))


func _draw_art(rect: Rect2) -> void:
	draw_rect(rect, Color("131735"))
	var holder: String = CardDB.get_card(card_id)["owner"]
	var texture: Texture2D = art.get(holder)
	if texture != null:
		var from := Rect2(Vector2(texture.get_size()) / 2.0 - rect.size / 2.0, rect.size)
		from.position.y += 2.0 if Roster.is_vehicle(holder) else -6.0
		draw_texture_rect_region(texture, rect, Rect2(from.position.round(), from.size))
		return
	var type := CardDB.main_type(card_id, scenario)
	if ICONS.has(type):
		UI.pixel_icon(self, ICONS[type], (rect.get_center() - Vector2(5, 5)).round(), 1.0, ICON_COLORS)


## Colore dei numeri di una riga, dalla sua parola chiave.
func _key_color(rule: String, light: bool) -> Color:
	var low := rule.to_lower()
	if low.contains("dann") or low.contains("bruc") or low.contains("fragile") or low.contains("consuma"):
		return UI.INK_RED if light else UI.RED
	if low.contains("scudo"):
		return UI.INK_SKY if light else UI.SKY
	if low.contains("vel") or low.contains("forza") or low.contains("pesca"):
		return UI.INK_AMBER if light else UI.AMBER
	return UI.BLACK if light else UI.BONE


func _rule_line(y: float, value: String, base: Color, key: Color) -> void:
	var small := UI.small()
	var words := value.split(" ")
	var x := TEXT_LEFT
	for i in words.size():
		var word: String = words[i]
		var bare := word.trim_suffix(":").trim_suffix(",")
		var numeric := bare.is_valid_int() or word.begins_with("+") or (word.begins_with("-") and bare.length() > 1)
		var shown := word + (" " if i < words.size() - 1 else "")
		draw_string(small, Vector2(x, y), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, key if numeric else base)
		x += UI.width(small, shown, UI.SMALL)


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
