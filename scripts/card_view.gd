extends Control
## Una carta, disegnata sulla griglia a 480x270.
##
## La faccia in corsa è scura, quella a piedi è chiara: a colpo d'occhio si
## capisce in che scontro si è. Bordo sottile, numeri nel colore della parola
## chiave (rosso i danni, azzurro lo scudo, ambra velocità e forza).

const CardDB := preload("res://scripts/card_db.gd")
const Roster := preload("res://scripts/roster.gd")
const UI := preload("res://scripts/ui.gd")
const Motion := preload("res://scripts/motion.gd")
const Sound := preload("res://scripts/sound.gd")

signal chosen(view: Control)
## Il puntatore entra o esce: chi mostra la carta può aprire il riquadro con
## entrambe le facce.
signal hover_changed(view: Control, inside: bool)

const SIZE := Vector2(72, 108)
const ART_HEIGHT := 42.0
## Il testo sta a sinistra, entro questa larghezza: in mano le carte si
## coprono, e di ognuna resta visibile solo la parte sinistra.
## Trascinata sopra questa altezza (il centro della carta), viene giocata.
const PLAY_LINE := 172.0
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
## Dove sta la carta quando è ferma: posizione e inclinazione. In mano le
## carte stanno a ventaglio, e sotto il puntatore si alzano e si raddrizzano.
var rest_position := Vector2.ZERO
var rest_rotation := 0.0
var moving := false
## Vero per le carte in mano: si possono prendere e trascinare sulla scena.
var in_hand := false
## Spostamento di lato quando una carta vicina è sotto il puntatore.
var nudge := 0.0
var dragging := false
## Scelta col clic, in attesa del bersaglio: resta alzata e accesa.
var selected := false
## Vero se l'ultima volta è stata giocata trascinandola (e non col clic):
## chi la riceve guarda dove è stata lasciata.
var dropped := false

## Righe coi numeri del momento (Combat.live_lines); vuoto: vale la regola.
var live: Array[String] = []

var _grab := Vector2.ZERO
var _drag_from := Vector2.ZERO
var _motion: Tween


func setup(id: String, scenario_name: String, can_play: bool = true, shown_cost: int = -1) -> void:
	card_id = id
	scenario = scenario_name
	cost = CardDB.cost(id, scenario) if shown_cost < 0 else shown_cost
	playable = can_play
	custom_minimum_size = SIZE
	size = SIZE
	# Le carte ruotano attorno a un punto sotto di loro, come tenute in mano.
	pivot_offset = Vector2(SIZE.x / 2.0, SIZE.y + 60.0)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	queue_redraw()


## Di quanto si alza sotto il puntatore: abbastanza da uscire per intero dal
## bordo basso dello schermo, linguetta compresa.
## Inclinazione in prospettiva delle carte in mano (vedi card_tilt.gdshader):
## appoggiata sul ripiano a riposo, dritta quando la si alza o la si muove.
var tilt := 0.0
var _tilt_material: ShaderMaterial


func _process(delta: float) -> void:
	if not in_hand:
		return
	if _tilt_material == null:
		_tilt_material = ShaderMaterial.new()
		_tilt_material.shader = preload("res://shaders/card_tilt.gdshader")
		_tilt_material.set_shader_parameter("size", SIZE)
		material = _tilt_material
	var flat := hovered or selected or dragging or moving or dropped
	tilt = move_toward(tilt, 0.0 if flat else 1.0, delta * 7.0)
	_tilt_material.set_shader_parameter("tilt", tilt * tilt * (3.0 - 2.0 * tilt))
	_tilt_material.set_shader_parameter("off", position.x + SIZE.x / 2.0 - UI.SCREEN.x / 2.0)


func lift() -> float:
	return maxf(10.0, rest_position.y + SIZE.y + 11.0 - UI.SCREEN.y)


## Porta la carta dove deve stare adesso, con un movimento morbido.
func settle(duration: float = 0.12) -> void:
	if moving or dragging:
		return
	var up := (hovered and (playable or in_hand)) or selected
	var target := rest_position + Vector2(nudge, 0.0)
	if up:
		target = rest_position - Vector2(0.0, lift())
	if _motion:
		_motion.kill()
	_motion = Motion.fly(self, target, duration, 0.0, false)
	Motion.turn(self, 0.0 if up else rest_rotation, duration)


func _on_hover(value: bool) -> void:
	if dragging:
		return
	hovered = value
	z_index = 10 if value or selected else 0
	if value:
		Sound.play("card_hover")
	settle()
	queue_redraw()
	hover_changed.emit(self, value)


## In mano la carta si prende e si trascina: lasciata sopra la linea di gioco
## viene giocata, altrimenti torna al suo posto. Vale anche il clic semplice.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if not playable:
				Sound.play("denied")
				if not moving:
					# Scossa: questa carta ora non si può giocare.
					var tween := create_tween()
					tween.tween_property(self, "position:x", position.x + 2.0, 0.04)
					tween.tween_property(self, "position:x", position.x - 2.0, 0.06)
					tween.tween_property(self, "position:x", position.x, 0.04)
			elif in_hand and not moving:
				dragging = true
				Sound.play("card_grab")
				if _motion:
					_motion.kill()
				rotation = 0.0
				_grab = get_global_mouse_position() - global_position
				_drag_from = get_global_mouse_position()
				z_index = 20
				queue_redraw()
			elif not in_hand:
				chosen.emit(self)
		elif dragging:
			dragging = false
			var moved := get_global_mouse_position().distance_to(_drag_from)
			dropped = moved >= 4.0
			if moved < 4.0 or over_play_line():
				chosen.emit(self)
			else:
				cancel_drop()
	elif event is InputEventMouseMotion and dragging:
		var target := get_global_mouse_position() - _grab
		# La carta si inclina nel verso in cui la tiri.
		rotation = lerpf(rotation, clampf(event.relative.x * 0.03, -0.25, 0.25), 0.3)
		global_position = target
		queue_redraw()


## Torna al suo posto in mano: lasciata troppo in basso, o dove non c'era un
## bersaglio.
func cancel_drop() -> void:
	dragging = false
	Sound.play("card_back")
	hovered = get_global_rect().has_point(get_global_mouse_position())
	z_index = 10 if hovered or selected else 0
	settle(0.18)
	queue_redraw()


## Scelta col clic in attesa del bersaglio, o lasciata andare.
func set_selected(value: bool) -> void:
	selected = value
	z_index = 10 if value or hovered else 0
	settle()
	queue_redraw()


## Vero se la carta è stata portata abbastanza in alto da essere giocata.
func over_play_line() -> bool:
	return global_position.y + SIZE.y / 2.0 < PLAY_LINE


func _draw() -> void:
	var w := SIZE.x
	var h := SIZE.y
	var light := scenario == "foot"
	var paper := UI.BONE if light else UI.BLACK
	var ink := UI.BLACK if light else UI.BONE
	var soft := Color("7a7262") if light else UI.DIM
	var lit := (hovered and (playable or in_hand)) or dragging or selected
	if dragging and over_play_line():
		# Pronta: lasciandola adesso viene giocata.
		UI.glow(self, SIZE / 2.0, 72, Color(UI.AMBER, 0.7))
	elif lit:
		UI.glow(self, SIZE / 2.0, 60, Color(UI.AMBER, 0.45))

	# Linguetta dell'altra faccia, che sporge sotto.
	draw_rect(Rect2(w - 17, h - 1, 13, 10), UI.BLACK if light else UI.DIM)
	draw_rect(Rect2(w - 16, h - 1, 11, 9), UI.BLACK if light else UI.BONE)
	UI.pixel_icon(self, FACE_ICONS["rail" if light else "foot"], Vector2(w - 14, h), 1.0, {"o": UI.BONE if light else UI.BLACK})

	if in_hand:
		# Ombra sul ripiano: la carta è un oggetto appoggiato lì.
		draw_rect(Rect2(1, 2, w + 3, h + 1), Color(0, 0, 0, 0.45))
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
	for rule in (live if not live.is_empty() else CardDB.face_lines(card_id, scenario)):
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
	if not live.is_empty():
		# Sopra il numero del momento; in fondo, spenta, la regola che lo dà.
		# In mano questa parte si vede solo alzando la carta.
		var rule_rows: Array[String] = []
		for rule in CardDB.face_lines(card_id, scenario):
			# Qui in basso non c'è la bandierina: si scrive quasi fino al bordo.
			rule_rows.append_array(_wrap(rule.to_upper(), small, w - TEXT_LEFT - 3.0))
		var base := h - 4.0 - 8.0 * rule_rows.size()
		for i in rule_rows.size():
			draw_string(small, Vector2(TEXT_LEFT, base + 7.0 + i * 8.0), rule_rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, soft)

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
