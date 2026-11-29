extends Control
## Tutto ciò che si legge durante lo scontro. Griglia a 480x270.
##
## Regola: la scena si deve vedere. Niente fasce piene; ogni informazione è
## piccola e sta dove serve:
##   - in alto: il turno e, in corsa, il pannello del percorso;
##   - sopra ogni nemico: cosa sta per fare, nome, vita e stati;
##   - sopra il tuo mezzo: vita e stati;
##   - angolo in basso a sinistra: tachimetro ed energia;
##   - angolo in basso a destra: oggetti, mazzo, fine turno;
##   - in basso al centro: la mano.

const Config := preload("res://scripts/config.gd")
const Combat := preload("res://scripts/combat.gd")
const UI := preload("res://scripts/ui.gd")
const Motion := preload("res://scripts/motion.gd")
const Hud3D := preload("res://scripts/hud3d.gd")
const Hud3DBoard := preload("res://scripts/hud3d_board.gd")

const SPEED_MAX := 10
const BAR_W := 64.0
## Barra della vita dei nemici in gruppo: più corta, perché stanno vicini.
const GROUP_BAR_W := 40.0
## Il blocco in basso a destra (vedi _draw_corner_right).
const BOARD := Rect2(390, 229, 88, 40)
## Tachimetro: centro, raggi dell'arco, e l'angolo (in gradi) da cui parte.
## L'arco gira in senso orario per 270 gradi, aperto in basso.
const DIAL := Vector2(31, 237)
const DIAL_IN := 19.0
const DIAL_OUT := 25.0
const DIAL_START := 225.0
const DIAL_SWEEP := 270.0

var combat: Combat
var time := 0.0
var speed_visual := 0.0
var player_hp_visual := 0.0
var cart_anchor := Vector2(120, 100)
## Per ogni nemico (stesso indice di combat.enemies): dove stanno le sue
## scritte, e il riquadro dove lo si sceglie come bersaglio.
var enemy_anchors: Array[Vector2] = []
var enemy_rects: Array[Rect2] = []
## Scelta del bersaglio: i nemici che si possono scegliere (gli altri restano
## spenti) e quello sotto il puntatore, oppure -1.
var targeting := false
var target_choices: Array[int] = []
var hover_target := -1
## Colpo subito: i bordi dello schermo lampeggiano di rosso (1 → 0).
var hit_flash := 0.0
## Colpo dato: la barra del nemico colpito trema (1 → 0), uno per nemico.
var enemy_shake: Array[float] = []

# La vita persa resta chiara per un attimo, poi si ritira.
var _player_ghost := 0.0
var _player_hold := 0.0
var enemy_hp_visual: Array[float] = []
var _enemy_ghost: Array[float] = []
var _enemy_hold: Array[float] = []
# L'intenzione di ogni nemico si scrive lettera per lettera quando cambia.
var _intent_key: Array[String] = []
var _intent_time: Array[float] = []
# Annuncio del turno al centro, per un attimo.
var _turn_seen := 0
var _banner := 0.0
# Scorrimento delle traversine nel pannello del percorso.
var _scroll := 0.0
var _dial_segments: Array = []
var _dial_ring: PackedVector2Array
var _edge: Texture2D
# Piccoli movimenti che rispondono a quello che succede (tutti da 1 a 0).
var _combat_seen: Combat
var _enter := 1.0          # entrata dell'interfaccia a inizio scontro (da 0 a 1)
var _needle := 0.0         # dove punta la lancetta
var _speed_seen := 0
var _dial_kick := 0.0      # la velocità è appena cambiata
var _dial_gain := true
var _energy_seen := 0
var _pip_spend: Array[float] = []   # tacca di energia appena spesa
var _pip_fill: Array[float] = []    # tacca che si sta ricaricando
var _track_slide := 0.0    # i tratti scorrono di un posto al cambio di turno
var _player_bump := 0.0    # la vita è appena cambiata
var _enemy_bump: Array[float] = []
var _player_hp_seen := 0
var _enemy_hp_seen: Array[int] = []
var player_block_seen := 0
var enemy_block_seen: Array[int] = []
var _player_break := 0.0   # lo scudo è appena andato in pezzi
var _enemy_break: Array[float] = []
var _leave_wait := -1.0    # a fine scontro l'interfaccia esce dopo questa attesa


## Colpo forte andato a segno: i bordi lampeggiano di chiaro (1 → 0).
var deal_flash := 0.0
# Onde che si allargano dove un effetto va a segno: {at, color, t, size}.
var _pulses: Array = []
# Scritta grande al centro per i momenti importanti.
var _announce_text := ""
var _announce_color := Color.WHITE
var _announce_time := 0.0
var _announce_len := 1.4


## Un'onda che si allarga da un punto: dove una carta ha avuto effetto.
func pulse(at: Vector2, color: Color, size: float = 1.0) -> void:
	_pulses.append({"at": at.round(), "color": color, "t": 0.0, "size": size})


## Scritta grande al centro, per poco: inizio scontro, limite sforato.
func announce(text: String, color: Color, seconds: float = 1.4) -> void:
	_announce_text = text
	_announce_color = color
	_announce_len = seconds
	_announce_time = seconds
	# L'annuncio del turno le lascerebbe sopra un'altra scritta.
	_banner = 0.0


## Lo scudo è stato appena rotto da un colpo: il tuo, o quello di un nemico.
func break_shield(mine: bool, index: int = -1) -> void:
	if mine:
		_player_break = 1.0
	elif index >= 0 and index < _enemy_break.size():
		_enemy_break[index] = 1.0


## Il nemico colpito trema.
func shake_enemy(index: int, amount: float) -> void:
	if index >= 0 and index < enemy_shake.size():
		enemy_shake[index] = amount


## A fine scontro: dopo `wait` secondi l'interfaccia esce di scena.
func leave(wait: float) -> void:
	_leave_wait = wait


func _process(delta: float) -> void:
	queue_redraw()
	time += delta
	hit_flash = maxf(0.0, hit_flash - delta * 2.2)
	deal_flash = maxf(0.0, deal_flash - delta * 3.5)
	_announce_time = maxf(0.0, _announce_time - delta)
	for wave: Dictionary in _pulses:
		wave["t"] = float(wave["t"]) + delta * 2.6
	_pulses = _pulses.filter(func(wave: Dictionary) -> bool: return float(wave["t"]) < 1.0)
	for i in enemy_shake.size():
		enemy_shake[i] = maxf(0.0, enemy_shake[i] - delta * 3.0)
		_intent_time[i] += delta
	_banner = maxf(0.0, _banner - delta)
	_scroll += delta * (6.0 + speed_visual * 9.0)
	_react(delta)
	if combat:
		player_hp_visual = lerpf(player_hp_visual, combat.player_hp, minf(1.0, delta * 8.0))
		for i in enemy_hp_visual.size():
			enemy_hp_visual[i] = lerpf(enemy_hp_visual[i], int(combat.enemies[i]["hp"]), minf(1.0, delta * 8.0))
		if combat.turn != _turn_seen:
			if _turn_seen > 0 and combat.turn > 1:
				_track_slide = 1.0
			_turn_seen = combat.turn
			if _announce_time <= 0.0:
				_banner = 1.5
		# La parte chiara aspetta un momento e poi raggiunge la vita vera.
		if combat.player_hp < _player_ghost - 0.5:
			_player_hold += delta
			if _player_hold > 0.45:
				_player_ghost = move_toward(_player_ghost, combat.player_hp, delta * 40.0)
		else:
			_player_ghost = combat.player_hp
			_player_hold = 0.0
		for i in _enemy_ghost.size():
			var hp := int(combat.enemies[i]["hp"])
			if hp < _enemy_ghost[i] - 0.5:
				_enemy_hold[i] += delta
				if _enemy_hold[i] > 0.45:
					_enemy_ghost[i] = move_toward(_enemy_ghost[i], hp, delta * 40.0)
			else:
				_enemy_ghost[i] = hp
				_enemy_hold[i] = 0.0


## Tiene d'occhio lo scontro e fa partire i piccoli movimenti di risposta.
func _react(delta: float) -> void:
	if combat == null:
		return
	if combat != _combat_seen:
		# Scontro nuovo: l'interfaccia entra da fuori schermo.
		_combat_seen = combat
		_enter = 0.0
		_turn_seen = 0
		_track_slide = 0.0
		_speed_seen = combat.speed
		_energy_seen = 0
		_player_hp_seen = combat.player_hp
		player_hp_visual = combat.player_hp
		_player_ghost = combat.player_hp
		_setup_enemies()
		_pip_spend.clear()
		_pip_fill.clear()
		_leave_wait = -1.0
	if _leave_wait >= 0.0:
		_leave_wait = maxf(0.0, _leave_wait - delta)
		if _leave_wait == 0.0:
			_enter = maxf(0.0, _enter - delta * 3.0)
	else:
		_enter = minf(1.0, _enter + delta * 2.2)
	_player_break = maxf(0.0, _player_break - delta * 2.2)
	player_block_seen = combat.player_block
	for i in _enemy_break.size():
		_enemy_break[i] = maxf(0.0, _enemy_break[i] - delta * 2.2)
		enemy_block_seen[i] = int(combat.enemies[i]["block"])
		_enemy_bump[i] = maxf(0.0, _enemy_bump[i] - delta * 4.0)
		if int(combat.enemies[i]["hp"]) != _enemy_hp_seen[i]:
			_enemy_hp_seen[i] = int(combat.enemies[i]["hp"])
			_enemy_bump[i] = 1.0
	_needle = speed_visual
	_dial_kick = maxf(0.0, _dial_kick - delta * 4.5)
	_track_slide = maxf(0.0, _track_slide - delta * 2.6)
	_player_bump = maxf(0.0, _player_bump - delta * 4.0)
	if combat.speed != _speed_seen:
		_dial_gain = combat.speed > _speed_seen
		_speed_seen = combat.speed
		_dial_kick = 1.0
	if combat.player_hp != _player_hp_seen:
		_player_hp_seen = combat.player_hp
		_player_bump = 1.0
	var slots := maxi(Config.ENERGY_PER_TURN, combat.energy)
	while _pip_spend.size() < slots:
		_pip_spend.append(0.0)
		_pip_fill.append(0.0)
	for i in _pip_spend.size():
		_pip_spend[i] = maxf(0.0, _pip_spend[i] - delta * 3.5)
		_pip_fill[i] = maxf(0.0, _pip_fill[i] - delta * 4.0)
	if combat.energy < _energy_seen:
		for i in range(combat.energy, mini(_energy_seen, _pip_spend.size())):
			_pip_spend[i] = 1.0
	elif combat.energy > _energy_seen:
		# Si ricaricano una dopo l'altra.
		for i in range(_energy_seen, combat.energy):
			_pip_fill[i] = 1.0 + (i - _energy_seen) * 0.45
	_energy_seen = combat.energy


## Uno scontro nuovo: un posto per ogni nemico.
func _setup_enemies() -> void:
	var n := combat.enemies.size()
	enemy_hp_visual.clear()
	_enemy_ghost.clear()
	_enemy_hold.clear()
	enemy_shake.clear()
	_enemy_bump.clear()
	_enemy_hp_seen.clear()
	enemy_block_seen.clear()
	_enemy_break.clear()
	_intent_key.clear()
	_intent_time.clear()
	for e: Dictionary in combat.enemies:
		enemy_hp_visual.append(float(e["hp"]))
		_enemy_ghost.append(float(e["hp"]))
		_enemy_hold.append(0.0)
		enemy_shake.append(0.0)
		_enemy_bump.append(0.0)
		_enemy_hp_seen.append(int(e["hp"]))
		enemy_block_seen.append(int(e["block"]))
		_enemy_break.append(0.0)
		_intent_key.append("")
		_intent_time.append(0.0)
	while enemy_anchors.size() < n:
		enemy_anchors.append(Vector2(340, 90))
	while enemy_rects.size() < n:
		enemy_rects.append(Rect2())


func _draw() -> void:
	if combat == null:
		return
	if hit_flash > 0.0:
		draw_texture(_edge_texture(), Vector2.ZERO, Color(UI.RED, minf(1.0, hit_flash)))
	if deal_flash > 0.0:
		draw_texture(_edge_texture(), Vector2.ZERO, Color(UI.BONE, minf(1.0, deal_flash)))
	_draw_pulses()
	# Entrata: la parte alta scende, il tachimetro sale.
	var arrive := 1.0 - Motion.ease_out(_enter, _leave_wait < 0.0)
	draw_set_transform(Vector2(0, -roundf(arrive * 40.0)))
	_draw_top()
	draw_set_transform(Vector2.ZERO)
	if _enter >= 1.0:
		_draw_units()
	draw_set_transform(Vector2(0, roundf(arrive * 60.0)))
	_draw_dial()
	_draw_corner_right()
	draw_set_transform(Vector2.ZERO)
	_draw_targets()
	if not combat.summons.is_empty():
		_small(summons_left(), summons_top(), "PEZZI (CARICHE)" if combat.use_speed else "CREATURE (VITA)", UI.AMBER)
	_draw_banner()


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
		draw_string(UI.mono(), at + offset, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(UI.BLACK, color.a))
	draw_string(UI.mono(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	return at.x + UI.mono_width(value, font_size)


## Dove comincia l'elenco delle evocazioni, a sinistra.
func summons_top() -> float:
	return 24.0 if combat != null and combat.use_speed else 40.0


## In corsa a sinistra c'è il percorso: le evocazioni gli stanno accanto.
func summons_left() -> float:
	return ROUTE.end.x + 4.0 if combat != null and combat.use_speed else 6.0


## Cornice rossa a retinatura lungo i bordi dello schermo.
func _edge_texture() -> Texture2D:
	if _edge == null:
		var image := Image.create(int(UI.SCREEN.x), int(UI.SCREEN.y), false, Image.FORMAT_RGBA8)
		for y in int(UI.SCREEN.y):
			for x in int(UI.SCREEN.x):
				var near := minf(minf(x, UI.SCREEN.x - 1 - x), minf(y, UI.SCREEN.y - 1 - y))
				var amount := clampf(1.0 - near / 34.0, 0.0, 1.0)
				if amount * amount * 16.0 > UI.BAYER[(x & 3) + (y & 3) * 4] + 0.5:
					image.set_pixel(x, y, Color.WHITE)
		_edge = ImageTexture.create_from_image(image)
	return _edge


# --- In alto: turno e pannello del percorso --------------------------------

func _draw_top() -> void:
	var turn := Rect2(4, 3, 70, 15)
	UI.frame_box(self, turn, UI.FAINT, Color(UI.BLACK, 0.86))
	UI.mono_text(self, turn.position.x + 6.0, turn.position.y + 11.0, "TURNO %d" % combat.turn, UI.BONE, UI.MONO, false)
	if not combat.use_speed:
		_small(turn.end.x + 6.0, 6, "SCONTRO A PIEDI", UI.DIM)
		return
	# Il percorso: una striscia di binario divisa in tratti. Quello in cui
	# sei è grande, a sinistra; gli altri arrivano da destra. Ogni tratto
	# dice il suo nome e la velocità massima consentita.
	var panel := Rect2(78, 3, 300, 30)
	UI.frame_box(self, panel, UI.FAINT, Color(UI.BLACK, 0.86))
	var small := UI.small()
	# Al cambio di turno i tratti scorrono di un posto verso sinistra.
	var slide := roundf((1.0 - Motion.ease_out(1.0 - _track_slide, false)) * 54.0)
	var x := panel.position.x + 3.0 + slide
	for k in 5:
		var segment: Dictionary = Config.TRACK[(combat.turn - 1 + k) % Config.TRACK.size()]
		var limit: int = segment["limit"]
		var current := k == 0
		var w := 78.0 if current else 51.0
		var tile := Rect2(x, panel.position.y + 3.0, w, 18.0)
		# Quello che esce dal pannello a destra non si disegna.
		if tile.end.x > panel.end.x - 2.0:
			break
		var over := current and combat.overspeed_damage() > 0
		if current:
			var pulse := 0.5 + 0.5 * sin(time * 4.0)
			draw_rect(tile, Color(UI.RED if over else UI.AMBER, 0.14 + 0.08 * pulse))
			UI.frame_box(self, tile, UI.RED if over else UI.AMBER, Color(0, 0, 0, 0))
		else:
			UI.frame_box(self, tile, UI.FAINT, Color(0, 0, 0, 0))
		# Riga sopra: quando ci arrivi. Riga sotto: il nome del tratto.
		UI.text(self, small, Rect2(tile.position.x + 4, tile.position.y, 40, 9), "SEI QUI" if current else "TRA %d" % k, UI.SMALL,
			UI.AMBER if current else UI.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
		UI.text(self, small, Rect2(tile.position.x + 4, tile.position.y + 8, w - 6, 9), str(segment["name"]).to_upper(), UI.SMALL,
			UI.BONE if current else UI.DIM, HORIZONTAL_ALIGNMENT_LEFT)
		# Cartello del limite: disco rosso col numero, come sulla strada.
		var sign := Vector2(tile.end.x - 7.0, tile.position.y + 6.0)
		if limit >= 0:
			var blink := over and fmod(time, 0.5) < 0.25
			_disc(sign, 5, UI.BONE if blink else UI.RED)
			_disc(sign, 3, UI.RED if blink else UI.BONE)
			UI.text(self, small, Rect2(sign.x - 6, sign.y - 5, 13, 9), str(limit), UI.SMALL, UI.BLACK)
		else:
			draw_rect(Rect2(sign.x - 3, sign.y, 7, 1), UI.FAINT)
		x += w + 3.0
	# Il binario sotto i tratti: le traversine scorrono più in fretta se corri.
	var rail_y := panel.end.y - 6.0
	draw_rect(Rect2(panel.position.x + 3, rail_y, panel.size.x - 6, 1), UI.DIM)
	draw_rect(Rect2(panel.position.x + 3, rail_y + 3, panel.size.x - 6, 1), UI.DIM)
	var shift := fmod(_scroll, 8.0)
	var sx := panel.end.x - 4.0 - shift
	while sx > panel.position.x + 3.0:
		draw_rect(Rect2(roundf(sx), rail_y - 1, 2, 6), UI.FAINT)
		sx -= 8.0
	# Il tuo mezzo sul binario, sotto il tratto in cui sei.
	# Sobbalza sulle traversine, e fa un salto quando cambia tratto.
	var hop := roundf(sin(_track_slide * PI) * 4.0) + (1.0 if fmod(_scroll, 16.0) < 2.0 else 0.0)
	var cart := Vector2(panel.position.x + 42.0, rail_y - hop)
	draw_rect(Rect2(cart.x - 5, cart.y - 3, 11, 4), UI.AMBER)
	draw_rect(Rect2(cart.x - 4, cart.y + 1, 2, 2), UI.BONE)
	draw_rect(Rect2(cart.x + 3, cart.y + 1, 2, 2), UI.BONE)
	_draw_lanes()


## I binari affiancati, in verticale a sinistra: una colonna di caselle per
## binario, e si corre verso l'alto. Chi ha più velocità sta più in alto.
## Le caselle oltre il limite del tratto fanno danno a fine turno; chi viene
## spinto oltre il fondo prende danno. Tu sei la pedina ambra, il nemico la
## rossa.
const ROUTE := Rect2(4, 21, 25, 106)
const CELL_H := 10.0

func _draw_lanes() -> void:
	var panel := ROUTE
	UI.frame_box(self, panel, UI.FAINT, Color(UI.BLACK, 0.86))
	var cells := Config.TRACK_CELLS
	var top := panel.position.y + 3.0
	var bottom := top + cells * CELL_H
	var limit: int = combat.current_segment()["limit"]
	var lane_w := 9.0
	var left := panel.position.x + 3.0
	# Le traversine scorrono verso il basso, più in fretta se corri.
	var shift := fmod(_scroll, 5.0)
	for lane in Config.LANES:
		var x := left + lane * (lane_w + 1.0)
		for i in cells:
			var cell := Rect2(x, bottom - (i + 1) * CELL_H, lane_w, CELL_H - 1.0)
			var danger := limit >= 0 and i > limit
			if danger:
				draw_rect(cell, Color(UI.RED, 0.2 + 0.1 * sin(time * 4.0 + i)))
			UI.frame_box(self, cell, UI.RED if danger else UI.FAINT, Color(0, 0, 0, 0))
		var sy := top + shift
		while sy < bottom - 1.0:
			draw_rect(Rect2(x + 3.0, roundf(sy), lane_w - 6.0, 1), Color(UI.FAINT, 0.6))
			sy += 5.0
	_lane_token(left, lane_w, bottom, combat.player_lane, combat.speed, combat.player_size, UI.AMBER)
	for i in combat.alive_enemies():
		var e: Dictionary = combat.enemies[i]
		var lit := hover_target == i and (targeting or hover_target >= 0)
		_lane_token(left, lane_w, bottom, int(e["lane"]), int(e["speed"]), int(e["size"]), UI.BONE if lit else UI.RED)


## "cell" è la casella del muso; chi è più lungo occupa anche quelle dietro.
func _lane_token(left: float, lane_w: float, bottom: float, lane: int, cell: int, length: int, color: Color) -> void:
	var rect := Rect2(left + lane * (lane_w + 1.0) + 1.0, bottom - (cell + 1) * CELL_H + 1.0, lane_w - 2.0,
		CELL_H * length - 3.0)
	draw_rect(rect, color)
	draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 2.0, rect.size.x - 4.0, 2), UI.BLACK)


func _disc(center: Vector2, radius: int, color: Color) -> void:
	for y in range(-radius, radius + 1):
		var half := int(floorf(sqrt(radius * radius - y * y + 0.5)))
		draw_rect(Rect2(center.x - half, center.y + y, half * 2 + 1, 1), color)


## Anelli che si allargano e si assottigliano: prima pieni, poi a tratti.
func _draw_pulses() -> void:
	for wave: Dictionary in _pulses:
		var t: float = wave["t"]
		var at: Vector2 = wave["at"]
		var radius := (6.0 + Motion.ease_out(t, false) * 22.0) * float(wave["size"])
		var color: Color = wave["color"]
		UI.glow(self, at, int(radius), Color(color, (1.0 - t) * 0.6))
		var steps := int(radius * 6.0)
		for i in steps:
			# Verso la fine l'anello perde pezzi invece di sfumare.
			if t > 0.45 and (i / 3) % 2 == 0:
				continue
			var angle := TAU * i / steps
			draw_rect(Rect2((at + Vector2(cos(angle), sin(angle)) * radius).round(), Vector2(1, 1)), color)


func _draw_announce() -> void:
	if _announce_time <= 0.0:
		return
	var age := _announce_len - _announce_time
	var shown := _announce_text.substr(0, int(age * 40.0) + 1)
	var alpha := clampf(_announce_time * 3.0, 0.0, 1.0)
	var w := UI.mono_width(_announce_text, UI.MONO_BIG)
	var x := roundf(240.0 - w / 2.0)
	draw_rect(Rect2(0, 92, UI.SCREEN.x, 30), Color(UI.BLACK, 0.55 * alpha))
	_mono(x, 114, shown, Color(_announce_color, alpha), UI.MONO_BIG)
	draw_rect(Rect2(x, 119, roundf(w * clampf(age * 4.0, 0.0, 1.0)), 1), Color(_announce_color, alpha))


func _draw_banner() -> void:
	_draw_announce()
	if _banner <= 0.0 or combat.finished or _announce_time > 0.0:
		return
	var text := "TURNO %d" % combat.turn
	var shown := text.substr(0, int((1.5 - _banner) * 26.0) + 1)
	var alpha := clampf(_banner * 2.5, 0.0, 1.0)
	var w := UI.mono_width(text, UI.MONO_BIG)
	_mono(240.0 - w / 2.0, 112, shown, Color(UI.BONE, alpha), UI.MONO_BIG)
	draw_rect(Rect2(240.0 - w / 2.0, 117, roundf(w * clampf((1.5 - _banner) * 3.0, 0.0, 1.0)), 1), Color(UI.AMBER, alpha))


# --- Sopra le unità: vita, stati, intenzione -------------------------------

func _draw_units() -> void:
	var mine: Array = []
	if combat.player_block > 0:
		mine.append(["SCUDO %d" % combat.player_block, UI.SKY])
	if combat.strength > 0:
		mine.append(["FORZA +%d" % combat.strength, UI.AMBER])
	if combat.turn_damage > 0:
		mine.append(["+%d DANNI ORA" % combat.turn_damage, UI.AMBER])
	if combat.turbo > 0:
		mine.append(["TURBO %d" % combat.turbo, UI.AMBER])
	if combat.guasto > 0:
		mine.append(["GUASTO %d" % combat.guasto, UI.RED])
	_bump_now = _player_bump
	_break_now = _player_break
	_life(cart_anchor, "", player_hp_visual, _player_ghost, combat.player_max_hp, combat.player_hp, mine)
	for i in combat.alive_enemies():
		if i < enemy_anchors.size():
			_draw_enemy(i)


## Sopra un nemico: cosa farà (mossa da pilota e azione), nome, vita, stati.
## In un gruppo la barra è più corta e il nome si accorcia.
func _draw_enemy(i: int) -> void:
	var e: Dictionary = combat.enemies[i]
	var group := combat.enemies.size() > 1
	var anchor: Vector2 = enemy_anchors[i]
	var marks: Array = []
	if int(e["block"]) > 0:
		marks.append(["SCUDO %d" % e["block"], UI.SKY])
	if int(e["strength"]) > 0:
		marks.append(["FORZA +%d" % e["strength"], UI.RED])
	if combat.use_speed:
		marks.append(["VEL %d" % e["speed"], UI.DIM])
		if combat.enemy_overspeed_damage(i) > 0:
			marks.append(["TROPPO VELOCE -%d" % combat.enemy_overspeed_damage(i), UI.RED])
	if int(e["fragile"]) > 0:
		marks.append(["FRAGILE %d" % e["fragile"], UI.RED])
	if int(e["burn"]) > 0:
		marks.append(["BRUCIA %d" % e["burn"], UI.RED])
	if int(e["fiacco"]) > 0:
		marks.append(["FIACCO %d" % e["fiacco"], UI.SKY])
	var jolt := Vector2(roundf(sin(time * 70.0) * 3.0 * enemy_shake[i]), 0.0)
	_bump_now = _enemy_bump[i]
	_break_now = _enemy_break[i]
	var title := str(e["name"]).to_upper()
	if group:
		# Nel gruppo basta il nome corto: "CARRELLO", "LARVA".
		title = title.get_slice(" ", 0)
	var lit := targeting and hover_target == i
	_life(anchor + jolt, title, enemy_hp_visual[i], _enemy_ghost[i], int(e["max_hp"]), int(e["hp"]), marks,
		GROUP_BAR_W if group else BAR_W, UI.BONE if lit else UI.DIM)
	if combat.finished:
		return
	# L'intenzione sta sopra il nome: una riga, col numero in evidenza.
	var intent: Dictionary = combat.current_intent(i)
	var parts: Array = []
	match str(intent["type"]):
		"attack":
			var amount := str(combat.enemy_attack_damage(i, intent))
			if int(intent.get("hits", 1)) > 1:
				amount += " x %d" % intent["hits"]
			parts = [["ATTACCO ", UI.BONE], [amount, UI.RED]]
			if combat.intent_target_name(i) != "":
				parts.append([" SU " + combat.intent_target_name(i).to_upper(), UI.AMBER])
		"block":
			parts = [["DIFESA ", UI.BONE], [str(intent["amount"]), UI.SKY]]
		"buff":
			parts = [["FORZA ", UI.BONE], ["+%d" % intent["amount"], UI.RED]]
			if intent.get("all", false):
				parts.append([" A TUTTI", UI.BONE])
		"debuff":
			parts = [[str(intent["status"]).to_upper() + " ", UI.BONE], [str(intent["amount"]), UI.RED], [" A TE", UI.BONE]]
	# Sopra l'azione, la mossa da pilota: accelera, frena o cambia binario.
	var drive: Dictionary = combat.current_drive(i)
	if not drive.is_empty():
		var move := "CAMBIA BINARIO"
		if drive["type"] == "speed":
			move = "ACCELERA +%d" % drive["amount"] if int(drive["amount"]) >= 0 else "FRENA %d" % drive["amount"]
		move = ("" if group else "PILOTA: ") + move
		var move_w := UI.width(UI.small(), move, UI.SMALL)
		_small(roundf(clampf(anchor.x, move_w / 2.0 + 4.0, UI.SCREEN.x - move_w / 2.0 - 4.0) - move_w / 2.0),
			anchor.y - 34.0, move, UI.AMBER)
	var w := 0.0
	var key := ""
	for part: Array in parts:
		w += UI.mono_width(part[0])
		key += part[0]
	if key != _intent_key[i]:
		_intent_key[i] = key
		_intent_time[i] = 0.0
	# Si scrive lettera per lettera ogni volta che cambia.
	var budget := int(_intent_time[i] * 34.0) + 1
	var x := roundf(clampf(anchor.x, w / 2.0 + 4.0, UI.SCREEN.x - w / 2.0 - 4.0) - w / 2.0)
	for part: Array in parts:
		var piece: String = part[0]
		if budget <= 0:
			break
		_mono(x, anchor.y - 15.0 + roundf(sin(time * 3.0 + i)), piece.substr(0, budget), part[1])
		x += UI.mono_width(piece)
		budget -= piece.length()


## Scelta del bersaglio: angoli attorno a ogni nemico che si può scegliere,
## pieni e chiari su quello sotto il puntatore.
func _draw_targets() -> void:
	if not targeting or combat == null or combat.finished:
		return
	for i in target_choices:
		if i >= enemy_rects.size():
			continue
		var rect := enemy_rects[i]
		var on := hover_target == i
		var pulse := 0.5 + 0.5 * sin(time * 6.0)
		var color := UI.BONE if on else Color(UI.AMBER, 0.55 + 0.45 * pulse)
		var arm := 6.0 if on else 4.0
		var grow := 2.0 if on else roundf(pulse)
		var r := rect.grow(grow)
		for corner: Vector2 in [r.position, Vector2(r.end.x - 1, r.position.y), Vector2(r.position.x, r.end.y - 1), r.end - Vector2.ONE]:
			var sx := 1.0 if corner.x <= r.position.x else -1.0
			var sy := 1.0 if corner.y <= r.position.y else -1.0
			draw_rect(Rect2(corner.x - (0.0 if sx > 0 else arm - 1.0), corner.y, arm, 1), color)
			draw_rect(Rect2(corner.x, corner.y - (0.0 if sy > 0 else arm - 1.0), 1, arm), color)
		if on:
			UI.glow(self, r.get_center(), int(minf(r.size.x, r.size.y) * 0.5), Color(UI.AMBER, 0.18))


var _bump_now := 0.0
var _break_now := 0.0

## Vita di un'unità: nome, barra sottile con il numero accanto, stati sotto.
## Niente riquadro: solo testo con l'ombra e una barra di tre pixel. La vita
## appena persa resta chiara per un attimo.
func _life(anchor: Vector2, title: String, shown: float, ghost: float, maximum: int, value: int, marks: Array,
		bar_w: float = BAR_W, title_color: Color = UI.DIM) -> void:
	var left := clampf(roundf(anchor.x - bar_w / 2.0), 4.0, UI.SCREEN.x - bar_w - 34.0)
	var y := roundf(anchor.y)
	if title != "":
		_small(roundf(anchor.x - UI.width(UI.small(), title, UI.SMALL) / 2.0), y - 11.0, title, title_color)
	# Appena la vita cambia, il bordo lampeggia e il numero salta.
	var struck := _bump_now > 0.55
	draw_rect(Rect2(left - 1, y - 1, bar_w + 2, 5), UI.BONE if struck else UI.BLACK)
	draw_rect(Rect2(left, y, bar_w, 3), UI.FAINT)
	draw_rect(Rect2(left, y, roundf(bar_w * clampf(ghost / maximum, 0.0, 1.0)), 3), UI.BONE)
	draw_rect(Rect2(left, y, roundf(bar_w * clampf(shown / maximum, 0.0, 1.0)), 3), UI.RED)
	_small(left + bar_w + 4.0, y - 3.0 - roundf(_bump_now * 3.0), "%d/%d" % [value, maximum], UI.RED if struck else UI.BONE)
	var x := left
	for mark: Array in marks:
		# In un gruppo gli stati vanno a capo invece di finire sul vicino.
		var w := UI.width(UI.small(), mark[0], UI.SMALL)
		if x > left and x + w > left + bar_w + 30.0:
			x = left
			y += 8.0
		x = _small(x, y + 5.0, mark[0], mark[1]) + 6.0
	if _break_now > 0.0:
		# Scudo rotto: la scritta cade e le schegge schizzano ai lati.
		var gone := 1.0 - _break_now
		var fade := Color(UI.BONE if _break_now > 0.8 else UI.SKY, minf(1.0, _break_now * 2.0))
		_small(x, y + 5.0 + roundf(gone * gone * 14.0), "SCUDO ROTTO", fade)
		for shard in 6:
			var side := (shard - 2.5) * 5.0
			var at := Vector2(x + 20.0 + side * (1.0 + gone * 2.2), y + 8.0 - sin(gone * PI) * (5.0 + shard % 3 * 3.0) + gone * gone * 16.0)
			draw_rect(Rect2(at.round(), Vector2(2, 2)), fade)


# --- Angolo in basso a sinistra: tachimetro ed energia ---------------------

## I pixel di ogni tacca dell'arco, calcolati una volta sola.
func _build_dial() -> void:
	_dial_segments.clear()
	for i in SPEED_MAX:
		_dial_segments.append(PackedVector2Array())
	_dial_ring = PackedVector2Array()
	var reach := int(DIAL_OUT) + 4
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var r := Vector2(x, y).length()
			# Angolo misurato in senso orario a partire da DIAL_START.
			var along := fposmod(DIAL_START - rad_to_deg(atan2(-y, x)), 360.0)
			if along > DIAL_SWEEP:
				continue
			if r >= DIAL_OUT + 1.5 and r < DIAL_OUT + 2.5:
				_dial_ring.append(Vector2(x, y))
			if r < DIAL_IN or r >= DIAL_OUT:
				continue
			var slot := along / (DIAL_SWEEP / SPEED_MAX)
			if slot - floorf(slot) < 0.14 or slot - floorf(slot) > 0.86:
				continue
			_dial_segments[mini(int(slot), SPEED_MAX - 1)].append(Vector2(x, y))


## Lo strumento vero (tachimetro ed energia fatti di pezzi 3D) e l'immagine
## che lo mostra. L'immagine sta dietro alle scritte di questa schermata.
var _gauge: Hud3D
var _gauge_view: TextureRect
var _gauge_shadow: Control


## Mette in campo un oggetto 3D dell'interfaccia: lo rende a parte e ne
## mostra l'immagine ritagliata, dietro alle scritte di questa schermata e
## con un'ombra a retinatura che lo stacca dalla scena.
func _add_object(node: Node3D, pixels: Vector2i, shadow: Rect2) -> Array:
	var viewport := SubViewport.new()
	viewport.size = pixels
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	viewport.add_child(node)
	var shade := Control.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.show_behind_parent = true
	shade.draw.connect(func() -> void:
		for y in int(shadow.size.y):
			for x in int(shadow.size.x):
				# Rettangolo dagli angoli smussati, a scacchiera fitta.
				var corner := minf(minf(x, shadow.size.x - 1 - x), 6.0) + minf(minf(y, shadow.size.y - 1 - y), 6.0)
				if corner >= 6.0 and (x + y) % 2 == 0:
					shade.draw_rect(Rect2(x, y, 1, 1), Color(UI.BLACK, 0.85)))
	add_child(shade)
	var view := TextureRect.new()
	view.texture = viewport.get_texture()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.size = Vector2(pixels)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.show_behind_parent = true
	var cut := ShaderMaterial.new()
	cut.shader = preload("res://shaders/hud_object.gdshader")
	view.material = cut
	add_child(view)
	return [view, shade]


## Costruisce gli oggetti 3D dell'interfaccia. Va chiamata una volta, appena
## questa schermata è in scena: da quel momento si sa dove cadono i pezzi.
func build_objects() -> void:
	if _gauge != null:
		return
	_gauge = Hud3D.new()
	var made := _add_object(_gauge, Hud3D.SIZE, Rect2(0, 0, 60, 76))
	_gauge_view = made[0]
	_gauge_shadow = made[1]
	board = Hud3DBoard.new()
	made = _add_object(board, Hud3DBoard.BOARD_SIZE, Rect2(0, 0, 94, 50))
	_board_view = made[0]
	_board_shadow = made[1]
	_board_view.position = BOARD_AT
	_board_shadow.position = BOARD_AT + Vector2(9, 13)


## La plancia 3D in basso a destra e dove sta sullo schermo. I pulsanti veri
## (invisibili) li mette main.gd sopra i suoi pezzi: vedi board_pile_rect.
var board: Hud3DBoard
var _board_view: TextureRect
var _board_shadow: Control
const BOARD_AT := Vector2(374, 200)
## Scritta sul tasto di fine turno e quanto è affondato, impostati da main.gd.
var board_shift := Vector2.ZERO


func board_pile_rect(index: int) -> Rect2:
	var rect := board.pile_rect(index)
	return Rect2(rect.position + BOARD_AT, rect.size)


func board_key_rect() -> Rect2:
	var rect := board.key_rect()
	return Rect2(rect.position + BOARD_AT, rect.size)


func _draw_dial() -> void:
	build_objects()
	var running := combat.use_speed
	var limit: int = combat.current_segment()["limit"] if running else -1
	var over := combat.overspeed_damage() if running else 0
	# Lo strumento segue l'entrata e l'uscita dell'interfaccia.
	var arrive := 1.0 - Motion.ease_out(_enter, _leave_wait < 0.0)
	var at := Vector2(38, 208)
	_gauge_view.position = (at - _gauge.face_center()).round() + Vector2(0, roundf(arrive * 90.0))
	_gauge_shadow.position = at + Vector2(-20, -18) + Vector2(0, roundf(arrive * 90.0))
	_draw_board()
	_gauge.speed = _needle if running else 0.0
	_gauge.limit = limit
	_gauge.energy = combat.energy
	_gauge.overspeed = over > 0
	if not running:
		# A piedi il mezzo è fermo: lo strumento resta, spento, e mostra solo l'energia.
		_mono(at.x - UI.mono_width("--", UI.MONO_BIG) / 2.0, at.y + 6.0, "--", UI.FAINT, UI.MONO_BIG)
		return
	var digits3 := "%02d" % combat.speed
	var ink3 := UI.RED if over > 0 else UI.BONE
	if _dial_kick > 0.5:
		ink3 = UI.AMBER if _dial_gain else UI.SKY
	_mono(at.x - UI.mono_width(digits3, UI.MONO_BIG) / 2.0, at.y + 4.0 - roundf(_dial_kick * 4.0), digits3, ink3, UI.MONO_BIG)
	# Dentro il quadrante, sotto le cifre: il limite del tratto, o quanta vita
	# perdi se lo stai sforando.
	var note := "LIBERO"
	var note_ink := UI.DIM
	if over > 0:
		note = "-%d VITA" % over
		note_ink = UI.RED if fmod(time, 0.6) < 0.4 else UI.INK_RED
	elif limit >= 0:
		note = "MAX %d" % limit
		note_ink = UI.AMBER
	_small(roundf(at.x - UI.width(UI.small(), note, UI.SMALL) / 2.0), at.y + 7.0, note, note_ink)


## Le scritte sopra la plancia 3D: quante carte in ogni mucchio, e il nome
## del tasto, che scende col tasto quando lo premi.
func _draw_board() -> void:
	var arrive := 1.0 - Motion.ease_out(_enter, _leave_wait < 0.0)
	var slide := Vector2(0, roundf(arrive * 90.0)) + board_shift
	_board_view.position = BOARD_AT + slide
	_board_shadow.position = BOARD_AT + Vector2(8, 16) + slide
	board.counts = [combat.draw_pile.size(), combat.discard_pile.size(), combat.consumed_pile.size()]
	for i in 3:
		var rect := board_pile_rect(i)
		var count := str(board.counts[i])
		_mono(rect.get_center().x - UI.mono_width(count) / 2.0 + slide.x, rect.position.y + 11.0 + slide.y - mini(board.counts[i], 12) * 0.5,
			count, UI.BONE if board.counts[i] > 0 else UI.FAINT)
	var key := board_key_rect()
	var label := "FINE TURNO"
	var down := 2.0 if (board.key_down or board.key_off) else 0.0
	draw_string(UI.mono(), Vector2(roundf(key.get_center().x - UI.mono_width(label) / 2.0 + slide.x), roundf(key.get_center().y + 3.0 + down + slide.y)),
		label, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.MONO, Color("5a5464") if board.key_off else UI.BLACK)


## Il tachimetro piatto di prima: non più usato, tenuto per confronto.
func _draw_dial_flat() -> void:
	_draw_energy(combat.use_speed)
	if not combat.use_speed:
		return
	if _dial_segments.is_empty():
		_build_dial()
	var limit: int = combat.current_segment()["limit"]
	var over := combat.overspeed_damage()
	# Fondo scuro tondo: il quadrante si legge anche sopra la scena.
	_disc(DIAL, int(DIAL_OUT) + 5, Color(UI.BLACK, 0.8))
	if over > 0:
		UI.glow(self, DIAL, 34, Color(UI.RED, 0.35 + 0.25 * sin(time * 9.0)))
	for p in _dial_ring:
		draw_rect(Rect2(DIAL + p, Vector2(1, 1)), UI.FAINT)
	# Tacche: accese fino alla velocità, rosse oltre il limite del tratto.
	var shown := clampf(_needle, 0.0, SPEED_MAX)
	for i in SPEED_MAX:
		var beyond := limit >= 0 and i >= limit
		var color := Color("3a1418") if beyond else UI.FAINT
		if i < int(roundf(shown)):
			color = UI.RED if beyond else UI.AMBER
		for p in _dial_segments[i]:
			draw_rect(Rect2(DIAL + p, Vector2(1, 1)), color)
	# Lancetta: una riga dal centro verso la velocità attuale.
	var angle := deg_to_rad(DIAL_START - shown * DIAL_SWEEP / SPEED_MAX)
	var dir := Vector2(cos(angle), -sin(angle))
	UI.pixel_line(self, DIAL + dir * DIAL_IN, DIAL + dir * (DIAL_OUT + 2.0), UI.BONE)
	# Segno del limite, fuori dall'arco.
	if limit >= 0:
		var la := deg_to_rad(DIAL_START - limit * DIAL_SWEEP / SPEED_MAX)
		var ld := Vector2(cos(la), -sin(la))
		UI.pixel_line(self, DIAL + ld * (DIAL_OUT + 1.0), DIAL + ld * (DIAL_OUT + 5.0), UI.RED)
	var digits := "%02d" % combat.speed
	# Quando la velocità cambia le cifre saltano e si accendono per un attimo.
	var ink := UI.RED if over > 0 else UI.BONE
	if _dial_kick > 0.5:
		ink = UI.AMBER if _dial_gain else UI.SKY
	_mono(DIAL.x - UI.mono_width(digits, UI.MONO_BIG) / 2.0, DIAL.y + 8.0 - roundf(_dial_kick * 4.0), digits, ink, UI.MONO_BIG)
	UI.text(self, UI.small(), Rect2(DIAL.x - 20, DIAL.y + 14, 41, 9), "VEL", UI.SMALL, UI.DIM)
	# Accanto al quadrante: limite del tratto, avviso, energia.
	var x := DIAL.x + DIAL_OUT + 9.0
	if over > 0:
		if fmod(time, 0.6) < 0.4:
			_small(x, 224, "TROPPO VELOCE", UI.RED)
			_small(x, 233, "PERDI %d VITA" % over, UI.RED)
	else:
		_small(x, 233, "LIMITE %d" % limit if limit >= 0 else "NESSUN LIMITE", UI.DIM)


# --- Angolo in basso a destra: mucchi e fine turno -------------------------
## I tre mucchi e il pulsante di fine turno sono pulsanti (li mette main.gd):
## qui c'è solo il fondo scuro che li tiene leggibili sopra la scena.

func _draw_corner_right() -> void:
	pass


# --- Energia: attaccata al tachimetro, o da sola negli scontri a piedi -----

## Una linguetta che esce dal quadrante, con lo stesso fondo e lo stesso
## bordo: tachimetro ed energia si leggono come un solo strumento.
func _draw_energy(with_dial: bool) -> void:
	var tab := Rect2(DIAL.x + 8.0 if with_dial else 4.0, 250.0, 88.0 if with_dial else 72.0, 16.0)
	draw_rect(tab, Color(UI.BLACK, 0.8))
	draw_rect(Rect2(tab.position.x, tab.position.y, tab.size.x, 1), UI.FAINT)
	draw_rect(Rect2(tab.position.x, tab.end.y - 1, tab.size.x, 1), UI.FAINT)
	draw_rect(Rect2(tab.end.x - 1, tab.position.y, 1, tab.size.y), UI.FAINT)
	if not with_dial:
		draw_rect(Rect2(tab.position.x, tab.position.y, 1, tab.size.y), UI.FAINT)
	var x := tab.position.x + (24.0 if with_dial else 5.0)
	UI.text(self, UI.small(), Rect2(x, tab.position.y + 4, 40, 9), "ENERGIA", UI.SMALL, UI.AMBER if combat.energy > 0 else UI.DIM,
		HORIZONTAL_ALIGNMENT_LEFT)
	var pulse := int(roundf(8.0 + sin(time * 5.0)))
	for i in Config.ENERGY_PER_TURN:
		var center := Vector2(x + 38.0 + i * 10.0, tab.position.y + 8.0)
		var filling := _pip_fill[i] if i < _pip_fill.size() else 0.0
		var spent := _pip_spend[i] if i < _pip_spend.size() else 0.0
		if i < combat.energy and filling <= 1.0:
			UI.glow(self, center, pulse, Color(UI.AMBER, 0.5))
			if filling > 0.0:
				# Appena ricaricata: più grande e chiara per un istante.
				var grow := roundf(filling * 2.0)
				draw_rect(Rect2(center - Vector2(3 + grow, 3 + grow), Vector2(7 + grow * 2, 7 + grow * 2)), UI.BONE)
			else:
				draw_rect(Rect2(center - Vector2(3, 3), Vector2(7, 7)), UI.AMBER)
				draw_rect(Rect2(center - Vector2(2, 2), Vector2(3, 3)), UI.BONE)
		else:
			UI.frame_box(self, Rect2(center - Vector2(3, 3), Vector2(7, 7)), UI.DIM, Color(0, 0, 0, 0))
			if spent > 0.0:
				# Appena spesa: un riquadro che si allarga e si spegne.
				var reach := 3.0 + roundf((1.0 - spent) * 6.0)
				var tint := Color(UI.BONE if spent > 0.66 else UI.AMBER, spent)
				UI.frame_box(self, Rect2(center - Vector2(reach, reach), Vector2(reach * 2 + 1, reach * 2 + 1)), tint, Color(0, 0, 0, 0))
