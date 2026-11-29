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
const Hud3DTop := preload("res://scripts/hud3d_top.gd")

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
	return 46.0 if combat != null and combat.use_speed else 40.0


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

## Passa alla plafoniera 3D (vedi hud3d_top.gd) quello che deve mostrare:
## turno, percorso, corsie. Scritte e pedine stanno lì.
func _draw_top() -> void:
	build_objects()
	var arrive := 1.0 - Motion.ease_out(_enter, _leave_wait < 0.0)
	_top_view.position = Vector2(0, -roundf(arrive * 70.0))
	top.running = combat.use_speed
	top.turn = combat.turn
	top.speed = _needle
	top.scroll = _scroll
	if not combat.use_speed:
		return
	top.limit = int(combat.current_segment()["limit"])
	top.overspeed = combat.overspeed_damage()
	var ahead := []
	for i in Hud3DTop.NEXT + 1:
		var segment: Dictionary = Config.TRACK[(combat.turn - 1 + i) % Config.TRACK.size()]
		ahead.append([segment["name"], segment["limit"]])
	top.segments = ahead
	top.player_token = [combat.player_lane, combat.speed, combat.player_size]
	var foes := []
	for i in combat.alive_enemies():
		var e: Dictionary = combat.enemies[i]
		# Chi sta a cavallo dei binari (il ragno a muro) ha una pedina larga
		# quanto tutti, in mezzo.
		var wide := combat.is_wide(i)
		var lane: float = (Config.LANES - 1) / 2.0 if wide else float(e["lane"])
		foes.append([lane, int(e["speed"]), int(e["size"]), hover_target == i, wide])
	top.foe_tokens = foes


## Dove sta, sullo schermo, il binario delle corsie: chi disegna accanto
## (evocazioni, vita del giocatore) gli sta alla larga.
const ROUTE := Rect2(12, 42, 34, 86)


## Uno scossone a tutti i pezzi 3D dell'interfaccia.
func jolt(power: float) -> void:
	for piece: Hud3D in [board, front, top]:
		if piece != null:
			piece.jolt(power)


## Rettangolo sullo schermo della targhetta di una reliquia.
func top_relic_rect(index: int) -> Rect2:
	return top.relic_rect(index)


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
	if enemy_style != 0:
		_draw_enemy_card(i)
		return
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
		elif drive["type"] == "jump":
			move = "SALTA AVANTI %d" % drive["amount"] if int(drive["amount"]) >= 0 else "SALTA INDIETRO %d" % -int(drive["amount"])
		elif drive["type"] == "switch" and combat.is_wide(i):
			move = ""
		if move != "":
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


## Costruisce il cruscotto 3D. Va chiamata una volta, appena questa
## schermata è in scena: da quel momento si sa dove cadono i suoi pezzi.
func build_objects() -> void:
	if board != null:
		return
	var viewport := SubViewport.new()
	viewport.size = Hud3D.SIZE
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	board = Hud3D.new()
	viewport.add_child(board)
	_board_view = TextureRect.new()
	_board_view.texture = viewport.get_texture()
	_board_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_board_view.size = Vector2(Hud3D.SIZE)
	_board_view.position = BOARD_AT
	_board_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_view.show_behind_parent = true
	var cut := ShaderMaterial.new()
	cut.shader = preload("res://shaders/hud_object.gdshader")
	_board_view.material = cut
	add_child(_board_view)
	# La plafoniera in alto: turno, percorso, corsie, reliquie.
	var top_viewport := SubViewport.new()
	top_viewport.size = Hud3DTop.TOP
	top_viewport.own_world_3d = true
	top_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(top_viewport)
	top = Hud3DTop.new()
	top_viewport.add_child(top)
	_top_view = TextureRect.new()
	_top_view.texture = top_viewport.get_texture()
	_top_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_top_view.size = Vector2(Hud3DTop.TOP)
	_top_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_view.show_behind_parent = true
	_top_view.material = cut
	add_child(_top_view)
	# I pezzi davanti alle carte (il bordo del ripiano) sono resi una
	# seconda volta da soli: quell'immagine la mette in scena main.gd, sopra
	# la mano, così le carte stanno infilate nel cruscotto.
	var front_viewport := SubViewport.new()
	front_viewport.size = Hud3D.SIZE
	front_viewport.own_world_3d = true
	front_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(front_viewport)
	front = Hud3D.new()
	front.front_only = true
	front_viewport.add_child(front)
	lip = TextureRect.new()
	lip.texture = front_viewport.get_texture()
	lip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lip.size = Vector2(Hud3D.SIZE)
	lip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lip.material = cut


## Il cruscotto e dove sta sullo schermo: in fondo, largo quanto lo schermo.
## I pulsanti veri (invisibili) li mette main.gd sopra i suoi pezzi.
var board: Hud3D
var _board_view: TextureRect
var lip: TextureRect
var front: Hud3D
var top: Hud3DTop
var _top_view: TextureRect
const BOARD_AT := Vector2(0, 174)


func board_pile_rect(index: int) -> Rect2:
	var rect := board.pile_rect(index)
	return Rect2(rect.position + BOARD_AT, rect.size)


func board_key_rect() -> Rect2:
	var rect := board.key_rect()
	return Rect2(rect.position + BOARD_AT, rect.size)


## Passa al cruscotto quello che deve mostrare. Scritte e numeri stanno lì,
## sulle sue superfici: qui non si disegna niente.
func _draw_dial() -> void:
	build_objects()
	var arrive := 1.0 - Motion.ease_out(_enter, _leave_wait < 0.0)
	_board_view.position = BOARD_AT + Vector2(0, roundf(arrive * 100.0))
	lip.position = _board_view.position
	front.running = board.running
	front.speed = board.speed
	front.overspeed = board.overspeed
	front.card_slots = board.card_slots
	front.card_hover = board.card_hover
	board.running = combat.use_speed
	board.speed = _needle
	board.speed_text = "%02d" % combat.speed
	board.limit = int(combat.current_segment()["limit"]) if combat.use_speed else -1
	board.overspeed = combat.overspeed_damage() if combat.use_speed else 0
	board.energy = combat.energy
	board.counts = [combat.draw_pile.size(), combat.discard_pile.size(), combat.consumed_pile.size()]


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


# --- Schede dei nemici --------------------------------------------------------

## Come mostrare le informazioni dei nemici:
##   0  il vecchio modo, scritte sciolte sopra il nemico;
##   1  un cartellino sopra ogni nemico, con l'intenzione in una linguetta;
##   2  schede fisse a destra, e sopra il nemico solo numero e vita;
##   3  sopra il nemico intenzione e vita; il resto esce passandoci sopra.
var enemy_style := 0
## Nemico da mostrare come se avesse il puntatore sopra (serve agli scatti).
var peek_enemy := -1

## Disegni a pixel, 7 per 7.
const ICONS := {
	"attack": [".....xx", "....xxx", "...xxx.", "x.xxx..", ".xxx...", ".xx....", "x..x..."],
	"shield": [".xxxxx.", "xxxxxxx", "xxxxxxx", "xxxxxxx", ".xxxxx.", "..xxx..", "...x..."],
	"up": ["...x...", "..xxx..", ".xxxxx.", "...x...", "..xxx..", ".xxxxx.", "......."],
	"down": [".......", ".xxxxx.", "..xxx..", "...x...", ".xxxxx.", "..xxx..", "...x..."],
	"speed": ["..xxx..", ".x...x.", "x...x.x", "x..x..x", "x.....x", ".x...x.", "..xxx.."],
	"warn": ["...x...", "..xxx..", "..x.x..", ".xx.xx.", ".xxxxx.", "xxx.xxx", "xxxxxxx"],
	"crack": [".xx.xx.", "xxx.xxx", "xx.xxxx", "xxx.xxx", ".xx.xx.", "..x.x..", "......."],
	"flame": ["...x...", "..xx...", "..xxx.x", ".xxxxxx", ".xx.xxx", ".xx.xx.", "..xxx.."],
	"weak": ["..xxx..", "..xxx..", "..xxx..", "xxxxxxx", ".xxxxx.", "..xxx..", "...x..."],
	"faster": ["...x...", "..xxx..", ".xxxxx.", "xxxxxxx", "..xxx..", "..xxx..", "..xxx.."],
	"swap": ["..x....", ".xxxxxx", "..x....", ".......", "....x..", "xxxxxx.", "....x.."],
}


## Tutto quello che c'è da dire di un nemico, già ridotto a icone e numeri.
## "marks" sono gli stati: [icona, numero, colore, nome per esteso].
func _enemy_info(i: int) -> Dictionary:
	var e: Dictionary = combat.enemies[i]
	var marks: Array = []
	if int(e["block"]) > 0:
		marks.append(["shield", str(e["block"]), UI.SKY, "SCUDO"])
	if int(e["strength"]) > 0:
		marks.append(["up", "+%d" % e["strength"], UI.RED, "FORZA"])
	if combat.use_speed:
		marks.append(["speed", str(e["speed"]), UI.DIM, "VELOCITA'"])
		if combat.enemy_overspeed_damage(i) > 0:
			marks.append(["warn", "-%d" % combat.enemy_overspeed_damage(i), UI.RED, "TROPPO VELOCE"])
	if int(e["fragile"]) > 0:
		marks.append(["crack", str(e["fragile"]), UI.RED, "FRAGILE"])
	if int(e["burn"]) > 0:
		marks.append(["flame", str(e["burn"]), UI.RED, "BRUCIA"])
	if int(e["fiacco"]) > 0:
		marks.append(["weak", str(e["fiacco"]), UI.SKY, "FIACCO"])
	var info := {"marks": marks, "name": str(e["name"]).to_upper(), "hp": int(e["hp"]), "max": int(e["max_hp"]),
		"intent": [], "note": "", "drive": []}
	if combat.finished:
		return info
	var intent: Dictionary = combat.current_intent(i)
	match str(intent["type"]):
		"attack":
			var amount := str(combat.enemy_attack_damage(i, intent))
			if int(intent.get("hits", 1)) > 1:
				amount += "x%d" % intent["hits"]
			info["intent"] = ["attack", amount, UI.RED]
			if combat.intent_target_name(i) != "":
				info["note"] = "SU " + combat.intent_target_name(i).to_upper()
		"block":
			info["intent"] = ["shield", str(intent["amount"]), UI.SKY]
		"buff":
			info["intent"] = ["up", "+%d" % intent["amount"], UI.RED]
			if intent.get("all", false):
				info["note"] = "A TUTTI"
		"debuff":
			info["intent"] = ["down", str(intent["amount"]), UI.RED]
			info["note"] = str(intent["status"]).to_upper() + " A TE"
	var drive: Dictionary = combat.current_drive(i)
	if not drive.is_empty():
		if drive["type"] != "speed":
			info["drive"] = ["swap", ""]
		elif int(drive["amount"]) >= 0:
			info["drive"] = ["faster", "+%d" % drive["amount"]]
		else:
			info["drive"] = ["weak", str(drive["amount"])]
	return info


func _icon(x: float, y: float, id: String, color: Color) -> void:
	UI.pixel_icon(self, ICONS[id], Vector2(roundf(x), roundf(y)), 1.0, {"x": color})


## Icona e numero, uno accanto all'altro. Rende dove finisce.
func _chip(x: float, y: float, id: String, value: String, color: Color) -> float:
	_icon(x, y, id, color)
	if value == "":
		return x + 8.0
	draw_string(UI.small(), Vector2(roundf(x) + 9.0, roundf(y) + 7.0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, color)
	return x + 9.0 + UI.width(UI.small(), value, UI.SMALL)


func _chip_width(value: String) -> float:
	return 8.0 if value == "" else 9.0 + UI.width(UI.small(), value, UI.SMALL)


## Barra della vita: il pezzo appena perso resta chiaro un momento.
func _bar(rect: Rect2, i: int, maximum: int) -> void:
	var struck: bool = _enemy_bump[i] > 0.55
	draw_rect(rect.grow(1), UI.BONE if struck else UI.BLACK)
	draw_rect(rect, UI.FAINT)
	draw_rect(Rect2(rect.position, Vector2(roundf(rect.size.x * clampf(_enemy_ghost[i] / maximum, 0.0, 1.0)), rect.size.y)), UI.BONE)
	draw_rect(Rect2(rect.position, Vector2(roundf(rect.size.x * clampf(enemy_hp_visual[i] / maximum, 0.0, 1.0)), rect.size.y)), UI.RED)


## La linguetta dell'intenzione: cosa farà il nemico (icona e numero, in
## grande) e, dopo la sbarretta, la sua mossa da pilota. Centrata su "cx",
## col fondo a "bottom". Rende il rettangolo occupato.
func _intent_tab(cx: float, bottom: float, info: Dictionary, i: int) -> Rect2:
	var intent: Array = info["intent"]
	if intent.is_empty():
		return Rect2(cx, bottom, 0, 0)
	var drive: Array = info["drive"]
	var note: String = info["note"]
	var w := 5.0 + 9.0 + UI.mono_width(intent[1]) + 4.0
	if note != "":
		w += UI.width(UI.small(), note, UI.SMALL) + 4.0
	if not drive.is_empty():
		w += 5.0 + _chip_width(drive[1]) + 2.0
	var rect := Rect2(roundf(clampf(cx - w / 2.0, 36.0, UI.SCREEN.x - w - 4.0)), roundf(bottom) - 15.0, roundf(w), 15.0)
	# Quando l'intenzione cambia, la linguetta lampeggia.
	var key := str(intent) + str(drive) + note
	if key != _intent_key[i]:
		_intent_key[i] = key
		_intent_time[i] = 0.0
	var fresh: bool = _intent_time[i] < 0.25
	UI.frame_box(self, rect, UI.BONE if fresh else intent[2], Color(UI.BLACK, 0.9))
	var x := rect.position.x + 5.0
	_icon(x, rect.position.y + 4.0, intent[0], intent[2])
	x = UI.mono_text(self, x + 9.0, rect.position.y + 11.0, intent[1], intent[2], UI.MONO, false) + 4.0
	if note != "":
		draw_string(UI.small(), Vector2(x, rect.position.y + 11.0), note, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, UI.AMBER)
		x += UI.width(UI.small(), note, UI.SMALL) + 4.0
	if not drive.is_empty():
		draw_rect(Rect2(x, rect.position.y + 3.0, 1, 9), UI.FAINT)
		_chip(x + 4.0, rect.position.y + 4.0, drive[0], drive[1], UI.AMBER)
	return rect


## Il cartellino: nome e vita, barra, stati. Rende il rettangolo occupato.
## Con "words" gli stati sono scritti per esteso, uno per riga.
func _enemy_plate(at: Vector2, w: float, info: Dictionary, i: int, lit: bool, words: bool = false) -> Rect2:
	var marks: Array = info["marks"]
	var rows := 0
	if words:
		rows = marks.size()
	elif not marks.is_empty():
		rows = 1
		var run := 4.0
		for mark: Array in marks:
			var cw := _chip_width(mark[1]) + 5.0
			if run + cw > w - 2.0 and run > 4.0:
				rows += 1
				run = 4.0
			run += cw
	var rect := Rect2(roundf(at.x), roundf(at.y), w, 19.0 + rows * 9.0 + (1.0 if rows > 0 else 0.0))
	UI.frame_box(self, rect, UI.BONE if lit else UI.FAINT, Color(UI.BLACK, 0.9))
	var small := UI.small()
	var hp := "%d/%d" % [info["hp"], info["max"]]
	var hp_w := UI.width(small, hp, UI.SMALL)
	var struck: bool = _enemy_bump[i] > 0.55
	draw_string(small, Vector2(rect.end.x - 4.0 - hp_w, rect.position.y + 9.0 - roundf(_enemy_bump[i] * 2.0)), hp,
		HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, UI.RED if struck else UI.BONE)
	# Il nome si accorcia finché sta accanto alla vita.
	var title: String = info["name"]
	while title.length() > 3 and UI.width(small, title, UI.SMALL) > w - hp_w - 12.0:
		title = title.substr(0, title.length() - 1)
	draw_string(small, Vector2(rect.position.x + 4.0, rect.position.y + 9.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL,
		UI.BONE if lit else UI.DIM)
	_bar(Rect2(rect.position.x + 4.0, rect.position.y + 12.0, w - 8.0, 3.0), i, info["max"])
	var x := rect.position.x + 4.0
	var y := rect.position.y + 19.0
	for mark: Array in marks:
		if words:
			var end := _chip(x, y, mark[0], mark[1], mark[2])
			draw_string(small, Vector2(end + 4.0, y + 7.0), mark[3], HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, UI.DIM)
			y += 9.0
			continue
		var cw := _chip_width(mark[1]) + 5.0
		if x + cw > rect.end.x - 2.0 and x > rect.position.x + 4.0:
			x = rect.position.x + 4.0
			y += 9.0
		_chip(x, y, mark[0], mark[1], mark[2])
		x += cw
	return rect


## Dove mettere, in orizzontale, i cartellini larghi "w" perché non si
## accavallino: ognuno sta sopra il suo nemico finché c'è posto.
func _plate_left(i: int, w: float) -> float:
	var order: Array = []
	for k in combat.alive_enemies():
		if k < enemy_anchors.size():
			order.append(k)
	order.sort_custom(func(a: int, b: int) -> bool: return enemy_anchors[a].x < enemy_anchors[b].x)
	var lefts := {}
	var floor_x := 36.0
	for k: int in order:
		lefts[k] = maxf(floor_x, roundf(enemy_anchors[k].x - w / 2.0))
		floor_x = lefts[k] + w + 2.0
	# Se l'ultimo esce a destra, si stringono tutti verso sinistra.
	var ceiling := UI.SCREEN.x - 4.0
	for n in range(order.size() - 1, -1, -1):
		var k: int = order[n]
		lefts[k] = minf(lefts[k], ceiling - w)
		ceiling = lefts[k] - 2.0
	return lefts.get(i, 36.0)


func _draw_enemy_card(i: int) -> void:
	var info := _enemy_info(i)
	var group := combat.enemies.size() > 1
	var jolt := Vector2(roundf(sin(time * 70.0) * 3.0 * enemy_shake[i]), 0.0)
	var anchor: Vector2 = enemy_anchors[i] + jolt
	var lit := hover_target == i or peek_enemy == i
	match enemy_style:
		1:
			var w := 62.0 if group else 80.0
			var left := _plate_left(i, w) + jolt.x
			var top := maxf(60.0, anchor.y - 12.0)
			_enemy_plate(Vector2(left, top), w, info, i, lit)
			_intent_tab(left + w / 2.0, top - 1.0, info, i)
		2:
			# Sopra il nemico: il suo numero e una barra corta.
			var order := combat.alive_enemies().find(i)
			var badge := Rect2(roundf(anchor.x - 19.0), roundf(anchor.y) - 3.0, 9, 9)
			UI.frame_box(self, badge, UI.BONE if lit else UI.AMBER, Color(UI.BLACK, 0.9))
			draw_string(UI.small(), badge.position + Vector2(3, 8), str(order + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, UI.AMBER)
			_bar(Rect2(badge.end.x + 3.0, badge.position.y + 3.0, 26.0, 3.0), i, info["max"])
			# A destra: la scheda completa, col numero che la lega al nemico.
			var w := 96.0
			var at := Vector2(UI.SCREEN.x - w - 4.0, 46.0 + order * 46.0)
			var plate := _enemy_plate(at + Vector2(0, 16.0), w, info, i, lit)
			var tab := _intent_tab(at.x + w / 2.0 + 6.0, at.y + 15.0, info, i)
			var tag := Rect2(at.x, at.y, 11, 15)
			UI.frame_box(self, tag, UI.BONE if lit else UI.AMBER, Color(UI.BLACK, 0.9))
			draw_string(UI.small(), tag.position + Vector2(4, 11), str(order + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, UI.AMBER)
			if tab.size.x == 0.0 and plate.size.x == 0.0:
				return
		3:
			# Sopra il nemico: intenzione, barra, e gli stati solo come icone.
			var w := 44.0 if group else 64.0
			var left := _plate_left(i, w + 4.0) + 2.0 + jolt.x
			var y := maxf(64.0, roundf(anchor.y))
			_bar(Rect2(left, y, w, 3.0), i, info["max"])
			var x := left
			for mark: Array in info["marks"]:
				draw_rect(Rect2(x - 1.0, y + 5.0, 9, 9), Color(UI.BLACK, 0.85))
				_icon(x, y + 6.0, mark[0], mark[2])
				x += 10.0
			_intent_tab(left + w / 2.0, y - 3.0, info, i)
			if lit:
				# Col puntatore sopra: la scheda con tutto scritto per esteso.
				var plate_w := 92.0
				var px := clampf(left + w + 6.0, 36.0, UI.SCREEN.x - plate_w - 4.0)
				_enemy_plate(Vector2(px, y - 10.0), plate_w, info, i, true, true)
