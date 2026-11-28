extends Control
## Tutto ciò che si legge sopra la scena: percorso, intenzione del nemico,
## vita, energia, velocità. Griglia a 480x270.
##
## Stile: testo a spaziatura fissa con le parole chiave colorate, riquadri
## sottili con una linea che indica l'oggetto, aloni a retinatura attorno a
## ciò che è acceso.

const Config := preload("res://scripts/config.gd")
const Combat := preload("res://scripts/combat.gd")
const UI := preload("res://scripts/ui.gd")

const SPEED_MAX := 10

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
	draw_texture(UI.vignette(), Vector2.ZERO)
	_draw_header()
	_draw_units()
	_draw_energy()
	if combat.use_speed:
		_draw_speed()
	UI.mono_text(self, 400, 219, "MAZZO %d" % combat.draw_pile.size(), UI.DIM)
	UI.mono_text(self, 400, 230, "SCARTI %d" % combat.discard_pile.size(), UI.DIM)
	UI.mono_text(self, 400, 241, "CONSUMATE %d" % combat.consumed_pile.size(),
		UI.DIM if combat.consumed_pile.size() > 0 else UI.FAINT)
	UI.text(self, UI.small(), Rect2(398, 171, 78, 9), "OGGETTI DI PARTENZA", UI.SMALL, UI.DIM)
	if not combat.summons.is_empty():
		UI.text(self, UI.small(), Rect2(6, 84, 90, 9), "PEZZI (CARICHE)" if combat.use_speed else "CREATURE (VITA)", UI.SMALL,
			UI.AMBER, HORIZONTAL_ALIGNMENT_LEFT)


# --- In alto: percorso, turno, intenzione ----------------------------------

func _draw_header() -> void:
	var info := "TURNO %d" % combat.turn
	var y := 20.0
	if combat.use_speed:
		# I prossimi tratti: una fila di rombi. Pieno quello attuale, rossi
		# quelli con un limite.
		for k in 5:
			var segment: Dictionary = Config.TRACK[(combat.turn - 1 + k) % Config.TRACK.size()]
			var limit: int = segment["limit"]
			var center := Vector2(196 + k * 22, 12)
			_diamond(center, k == 0, UI.AMBER if k == 0 else (UI.RED if limit >= 0 else UI.DIM))
			if limit >= 0:
				UI.mono_text(self, center.x - 3, center.y + 15, str(limit), UI.AMBER if k == 0 else UI.DIM)
		for k in 3:
			draw_rect(Rect2(308 + k * 9, 12, 5, 1), UI.FAINT)
		var now := combat.current_segment()
		info += " · %s · %s" % [str(now["name"]).to_upper(), "LIMITE %d" % now["limit"] if int(now["limit"]) >= 0 else "LIBERO"]
		y = 42.0
	else:
		info += " · A PIEDI"
	UI.rich(self, 240, y, [[info, UI.DIM]])
	if combat.finished or combat.enemy_hp <= 0:
		return
	# L'intenzione del nemico è una frase, col numero in evidenza.
	var intent: Dictionary = combat.current_intent()
	var parts: Array = []
	if intent["type"] == "attack":
		var amount := str(combat.enemy_attack_damage(intent))
		if int(intent.get("hits", 1)) > 1:
			amount += " x %d" % intent["hits"]
		parts = [["Attacco in arrivo: ", UI.BONE], [amount, UI.RED]]
		if combat.intent_target_name() != "":
			parts.append([" su ", UI.BONE])
			parts.append([combat.intent_target_name(), UI.AMBER])
	else:
		parts = [["Il nemico si ripara: ", UI.BONE], [str(intent["amount"]), UI.SKY]]
	UI.rich(self, 240, y + 15.0, parts)
	var over := combat.overspeed_damage()
	if over > 0:
		var red := UI.RED if fmod(time, 0.6) < 0.4 else UI.INK_RED
		UI.rich(self, 240, y + 29.0, [["Troppo veloce: ", UI.BONE], ["-%d vita" % over, red], [" a fine turno", UI.BONE]])


func _diamond(center: Vector2, current: bool, color: Color) -> void:
	if current:
		UI.glow(self, center, 11, Color(color, 0.55))
	for i in 4:
		if current:
			draw_rect(Rect2(center.x - i, center.y - 3 + i, i * 2 + 1, 1), color)
			draw_rect(Rect2(center.x - i, center.y + 3 - i, i * 2 + 1, 1), color)
		else:
			for side: int in [-1, 1]:
				draw_rect(Rect2(center.x + side * i, center.y - 3 + i, 1, 1), color)
				draw_rect(Rect2(center.x + side * i, center.y + 3 - i, 1, 1), color)


# --- Vita e stati: una didascalia per parte --------------------------------

func _draw_units() -> void:
	var mine: Array = []
	if combat.player_block > 0:
		mine.append(["SCUDO %d" % combat.player_block, UI.SKY])
	if combat.strength > 0:
		mine.append(["FORZA +%d" % combat.strength, UI.AMBER])
	if combat.turn_damage > 0:
		mine.append(["+%d DANNI ORA" % combat.turn_damage, UI.AMBER])
	_note(cart_anchor, "VITA", player_hp_visual, combat.player_max_hp, combat.player_hp, mine)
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
	_note(enemy_anchor, combat.enemy_name.to_upper(), enemy_hp_visual, combat.enemy_max_hp, combat.enemy_hp, marks, true)


## Riquadro sottile con nome, vita e stati; una linea arriva fino all'unità.
## Quello del giocatore sta sopra il mezzo; quello del nemico sta di lato, sul
## bordo destro, perché sopra il nemico c'è già il testo in alto.
func _note(anchor: Vector2, title: String, shown: float, maximum: int, value: int, lines: Array, aside: bool = false) -> void:
	var hp := "%d/%d" % [value, maximum]
	var w := maxf(96.0, UI.mono_width(title) + 10.0)
	for line: Array in lines:
		w = maxf(w, UI.mono_width(line[0]) + 10.0)
	var h := 26.0 + lines.size() * 11.0
	var rect := Rect2(clampf(roundf(anchor.x - w / 2.0), 2.0, UI.SCREEN.x - w - 2.0), maxf(76.0, roundf(anchor.y + 8.0 - h)), w, h)
	var target := Vector2(clampf(anchor.x, rect.position.x + 4.0, rect.end.x - 5.0), rect.end.y + 12.0)
	var from := Vector2(target.x, rect.end.y - 1.0)
	if aside:
		rect.position = Vector2(UI.SCREEN.x - w - 4.0, 124.0)
		target = anchor + Vector2(0, 30)
		from = Vector2(clampf(target.x, rect.position.x + 4.0, rect.end.x - 5.0), rect.position.y)
	UI.pixel_line(self, from, target, UI.DIM)
	draw_rect(Rect2(target - Vector2(1, 1), Vector2(3, 3)), UI.BONE)
	UI.frame_box(self, rect, UI.DIM)
	var x := rect.position.x + 5.0
	UI.mono_text(self, x, rect.position.y + 11.0, title, UI.DIM, UI.MONO, false)
	var hp_w := UI.mono_width(hp)
	UI.mono_text(self, rect.end.x - 5.0 - hp_w, rect.position.y + 22.0, hp, UI.BONE, UI.MONO, false)
	var bar_w := w - 14.0 - hp_w
	draw_rect(Rect2(x, rect.position.y + 17.0, bar_w, 2), UI.FAINT)
	draw_rect(Rect2(x, rect.position.y + 17.0, roundf(bar_w * clampf(shown / maximum, 0.0, 1.0)), 2), UI.RED)
	for i in lines.size():
		UI.mono_text(self, x, rect.position.y + 33.0 + i * 11.0, lines[i][0], lines[i][1], UI.MONO, false)


# --- In basso a sinistra: energia e velocità -------------------------------

func _draw_energy() -> void:
	var y := 194.0 if combat.use_speed else 258.0
	UI.mono_text(self, 10, y, "ENERGIA", UI.DIM)
	for i in Config.ENERGY_PER_TURN:
		var center := Vector2(72 + i * 12, y - 4.0)
		if i < combat.energy:
			UI.glow(self, center, 8, Color(UI.AMBER, 0.5))
			draw_rect(Rect2(center - Vector2(2, 2), Vector2(5, 5)), UI.AMBER)
			draw_rect(Rect2(center - Vector2(1, 1), Vector2(2, 2)), UI.BONE)
		else:
			UI.frame_box(self, Rect2(center - Vector2(2, 2), Vector2(5, 5)), UI.FAINT, Color(0, 0, 0, 0))


func _draw_speed() -> void:
	var limit: int = combat.current_segment()["limit"]
	var over := combat.overspeed_damage() > 0
	var x := 10.0
	var y := 212.0
	UI.mono_text(self, x, y, "VELOCITÀ", UI.DIM)
	if over:
		UI.glow(self, Vector2(x + 16, y + 20), 22, Color(UI.RED, 0.4))
	UI.mono_text(self, x, y + 30, "%02d" % combat.speed, UI.RED if over else UI.BONE, UI.MONO_BIG)
	# Barre crescenti: piene fino alla velocità attuale, rosse oltre il limite.
	var shown := int(roundf(clampf(speed_visual, 0.0, SPEED_MAX)))
	for i in SPEED_MAX:
		var color := UI.FAINT
		if i < shown:
			color = UI.RED if limit >= 0 and i >= limit else UI.BONE
		draw_rect(Rect2(x + 40 + i * 5, y + 28 - i * 2, 3, 3 + i * 2), color)
	if limit >= 0:
		draw_rect(Rect2(x + 40 + limit * 5 - 1, y + 6, 1, 26), UI.RED)
	UI.mono_text(self, x, y + 44, "LIMITE %d" % limit if limit >= 0 else "LIBERO", UI.RED if over else UI.DIM)
