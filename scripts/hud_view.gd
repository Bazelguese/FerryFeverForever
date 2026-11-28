extends Control
## Tutto ciò che si legge durante lo scontro. Griglia a 480x270.
##
## Regola: la scena si deve vedere. Niente fasce né pannelli pieni; ogni
## informazione è piccola e sta dove serve:
##   - una riga in alto: turno e percorso;
##   - sopra il nemico: cosa sta per fare, nome, vita e stati;
##   - sopra il tuo mezzo: vita e stati;
##   - angolo in basso a sinistra: energia e velocità;
##   - angolo in basso a destra: oggetti, mazzo, fine turno;
##   - in basso al centro: la mano, a tessere basse.

const Config := preload("res://scripts/config.gd")
const Combat := preload("res://scripts/combat.gd")
const UI := preload("res://scripts/ui.gd")

const SPEED_MAX := 10
const BAR_W := 64.0

var combat: Combat
var time := 0.0
var speed_visual := 0.0
var player_hp_visual := 0.0
var enemy_hp_visual := 0.0
var cart_anchor := Vector2(120, 100)
var enemy_anchor := Vector2(340, 90)


func _process(delta: float) -> void:
	time += delta
	if combat:
		player_hp_visual = lerpf(player_hp_visual, combat.player_hp, minf(1.0, delta * 8.0))
		enemy_hp_visual = lerpf(enemy_hp_visual, combat.enemy_hp, minf(1.0, delta * 8.0))
	queue_redraw()


func _draw() -> void:
	if combat == null:
		return
	_draw_top()
	_draw_units()
	_draw_corner_left()
	_draw_corner_right()
	if not combat.summons.is_empty():
		_small(6, summons_top(), "PEZZI (CARICHE)" if combat.use_speed else "CREATURE (VITA)", UI.AMBER)


## Testo piccolo con l'ombra di un pixel, per leggerlo sopra la scena.
func _small(x: float, y: float, value: String, color: Color) -> float:
	var font := UI.small()
	var at := Vector2(roundf(x), roundf(y) + 7.0)
	for offset: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(-1, 0), Vector2(0, -1)]:
		draw_string(font, at + offset, value, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, UI.BLACK)
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, color)
	return at.x + UI.width(font, value, UI.SMALL)


## Testo a spaziatura fissa col contorno scuro tutto intorno: sta sopra la
## scena senza un fondo, e si deve leggere su qualunque colore.
func _mono(x: float, y: float, value: String, color: Color, font_size: int = UI.MONO) -> float:
	var at := Vector2(roundf(x), roundf(y))
	for offset: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		draw_string(UI.mono(), at + offset, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UI.BLACK)
	draw_string(UI.mono(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	return at.x + UI.mono_width(value, font_size)


## Dove comincia l'elenco delle evocazioni, a sinistra.
func summons_top() -> float:
	return 22.0


# --- Una riga in alto: turno e percorso ------------------------------------

func _draw_top() -> void:
	var x := _mono(6, 12, "TURNO %d" % combat.turn, UI.BONE)
	if not combat.use_speed:
		_mono(x + 14.0, 12, "A PIEDI", UI.DIM)
		return
	# I prossimi tratti: una fila di rombi, ognuno col suo limite accanto.
	# Pieno quello attuale, rossi quelli con un limite.
	x += 18.0
	for k in 5:
		var segment: Dictionary = Config.TRACK[(combat.turn - 1 + k) % Config.TRACK.size()]
		var limit: int = segment["limit"]
		var center := Vector2(x, 8)
		draw_rect(Rect2(center - Vector2(5, 5), Vector2(11, 11)), Color(UI.BLACK, 0.7))
		_diamond(center, k == 0, UI.AMBER if k == 0 else (UI.RED if limit >= 0 else UI.DIM))
		x += 8.0
		if limit >= 0:
			x = _mono(x, 12, str(limit), UI.AMBER if k == 0 else UI.DIM) + 2.0
		x += 9.0
	var now := combat.current_segment()
	var limit_now: int = now["limit"]
	x = _mono(x + 6.0, 12, str(now["name"]).to_upper(), UI.AMBER)
	_mono(x + 7.0, 12, "LIMITE %d" % limit_now if limit_now >= 0 else "LIBERO",
		UI.RED if combat.overspeed_damage() > 0 else UI.DIM)


func _diamond(center: Vector2, current: bool, color: Color) -> void:
	for i in 4:
		if current:
			draw_rect(Rect2(center.x - i, center.y - 3 + i, i * 2 + 1, 1), color)
			draw_rect(Rect2(center.x - i, center.y + 3 - i, i * 2 + 1, 1), color)
		else:
			for side: int in [-1, 1]:
				draw_rect(Rect2(center.x + side * i, center.y - 3 + i, 1, 1), color)
				draw_rect(Rect2(center.x + side * i, center.y + 3 - i, 1, 1), color)


# --- Sopra le unità: vita, stati, intenzione -------------------------------

func _draw_units() -> void:
	var mine: Array = []
	if combat.player_block > 0:
		mine.append(["SCUDO %d" % combat.player_block, UI.SKY])
	if combat.strength > 0:
		mine.append(["FORZA +%d" % combat.strength, UI.AMBER])
	if combat.turn_damage > 0:
		mine.append(["+%d DANNI ORA" % combat.turn_damage, UI.AMBER])
	_life(cart_anchor, "", player_hp_visual, combat.player_max_hp, combat.player_hp, mine)
	if combat.enemy_hp <= 0:
		return
	var marks: Array = []
	if combat.enemy_block > 0:
		marks.append(["SCUDO %d" % combat.enemy_block, UI.SKY])
	if combat.use_speed:
		marks.append(["VEL %d" % combat.enemy_speed, UI.DIM])
		if combat.enemy_overspeed_damage() > 0:
			marks.append(["TROPPO VELOCE -%d" % combat.enemy_overspeed_damage(), UI.RED])
	if combat.enemy_fragile > 0:
		marks.append(["FRAGILE %d" % combat.enemy_fragile, UI.RED])
	if combat.enemy_burn > 0:
		marks.append(["BRUCIA %d" % combat.enemy_burn, UI.RED])
	_life(enemy_anchor, combat.enemy_name.to_upper(), enemy_hp_visual, combat.enemy_max_hp, combat.enemy_hp, marks)
	if combat.finished:
		return
	# L'intenzione sta sopra il nome: una riga, col numero in evidenza.
	var intent: Dictionary = combat.current_intent()
	var parts: Array = []
	if intent["type"] == "attack":
		var amount := str(combat.enemy_attack_damage(intent))
		if int(intent.get("hits", 1)) > 1:
			amount += " x %d" % intent["hits"]
		parts = [["ATTACCO ", UI.BONE], [amount, UI.RED]]
		if combat.intent_target_name() != "":
			parts.append([" SU " + combat.intent_target_name().to_upper(), UI.AMBER])
	else:
		parts = [["DIFESA ", UI.BONE], [str(intent["amount"]), UI.SKY]]
	var w := 0.0
	for part: Array in parts:
		w += UI.mono_width(part[0])
	var x := roundf(clampf(enemy_anchor.x, w / 2.0 + 4.0, UI.SCREEN.x - w / 2.0 - 4.0) - w / 2.0)
	for part: Array in parts:
		x = _mono(x, enemy_anchor.y - 15.0 + roundf(sin(time * 3.0)), part[0], part[1])


## Vita di un'unità: nome, barra sottile con il numero accanto, stati sotto.
## Niente riquadro: solo testo con l'ombra e una barra di due pixel.
func _life(anchor: Vector2, title: String, shown: float, maximum: int, value: int, marks: Array) -> void:
	var left := clampf(roundf(anchor.x - BAR_W / 2.0), 4.0, UI.SCREEN.x - BAR_W - 34.0)
	var y := roundf(anchor.y)
	if title != "":
		_small(roundf(anchor.x - UI.width(UI.small(), title, UI.SMALL) / 2.0), y - 11.0, title, UI.DIM)
	draw_rect(Rect2(left - 1, y - 1, BAR_W + 2, 5), UI.BLACK)
	draw_rect(Rect2(left, y, BAR_W, 3), UI.FAINT)
	draw_rect(Rect2(left, y, roundf(BAR_W * clampf(shown / maximum, 0.0, 1.0)), 3), UI.RED)
	_small(left + BAR_W + 4.0, y - 3.0, "%d/%d" % [value, maximum], UI.BONE)
	var x := left
	for mark: Array in marks:
		x = _small(x, y + 5.0, mark[0], mark[1]) + 6.0


# --- Angolo in basso a sinistra: energia e velocità ------------------------

func _draw_corner_left() -> void:
	var top := 216.0 if combat.use_speed else 254.0
	draw_rect(Rect2(0, top, 100, UI.SCREEN.y - top), Color(UI.BLACK, 0.72))
	var x := _small(5, top + 3.0, "ENERGIA", UI.DIM)
	for i in Config.ENERGY_PER_TURN:
		var center := Vector2(x + 9.0 + i * 11.0, top + 7.0)
		if i < combat.energy:
			UI.glow(self, center, 8, Color(UI.AMBER, 0.5))
			draw_rect(Rect2(center - Vector2(2, 2), Vector2(5, 5)), UI.AMBER)
			draw_rect(Rect2(center - Vector2(1, 1), Vector2(2, 2)), UI.BONE)
		else:
			UI.frame_box(self, Rect2(center - Vector2(2, 2), Vector2(5, 5)), UI.DIM, Color(0, 0, 0, 0))
	if not combat.use_speed:
		return
	var limit: int = combat.current_segment()["limit"]
	var over := combat.overspeed_damage()
	_small(5, top + 15.0, "VELOCITÀ", UI.DIM)
	if over > 0:
		if fmod(time, 0.6) < 0.4:
			_small(46, top + 15.0, "-%d VITA A FINE TURNO" % over, UI.RED)
	else:
		_small(46, top + 15.0, "LIMITE %d" % limit if limit >= 0 else "LIBERO", UI.DIM)
	if over > 0:
		UI.glow(self, Vector2(21, 256), 20, Color(UI.RED, 0.4))
	_mono(5, 266, "%02d" % combat.speed, UI.RED if over > 0 else UI.BONE, UI.MONO_BIG)
	# Barre crescenti: piene fino alla velocità attuale, rosse oltre il limite.
	var shown := int(roundf(clampf(speed_visual, 0.0, SPEED_MAX)))
	for i in SPEED_MAX:
		var color := UI.FAINT
		if i < shown:
			color = UI.RED if limit >= 0 and i >= limit else UI.BONE
		draw_rect(Rect2(44 + i * 5, 263 - i * 2, 3, 3 + i * 2), color)
	if limit >= 0:
		draw_rect(Rect2(44 + limit * 5 - 1, 244, 1, 22), UI.RED)


# --- Angolo in basso a destra: mazzo (oggetti e fine turno sono pulsanti) --

func _draw_corner_right() -> void:
	draw_rect(Rect2(394, 204, 86, 66), Color(UI.BLACK, 0.72))
	var small := UI.small()
	UI.text(self, small, Rect2(398, 232, 78, 9), "MAZZO %d   SCARTI %d" % [combat.draw_pile.size(), combat.discard_pile.size()],
		UI.SMALL, UI.BONE)
	UI.text(self, small, Rect2(398, 240, 78, 9), "CONSUMATE %d" % combat.consumed_pile.size(), UI.SMALL,
		UI.BONE if combat.consumed_pile.size() > 0 else UI.FAINT)
