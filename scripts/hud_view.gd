extends Control
## Tutto ciò che si legge durante lo scontro. Griglia a 480x270.
##
## Ogni informazione ha un posto fisso, e la scena resta libera al centro:
##   - barra in alto: turno e percorso;
##   - subito sotto, al centro: cosa sta per fare il nemico;
##   - angolo in alto a sinistra: la tua scheda (vita e stati);
##   - angolo in alto a destra: la scheda del nemico;
##   - pannello in basso: energia e velocità a sinistra, la mano al centro,
##     mazzo, oggetti e fine turno a destra.
## Le due schede sono collegate alle unità da una linea sottile.

const Config := preload("res://scripts/config.gd")
const Combat := preload("res://scripts/combat.gd")
const UI := preload("res://scripts/ui.gd")

const SPEED_MAX := 10
const BAR_H := 22.0
const PANEL_TOP := 176.0
const SHEET_TOP := 26.0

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
	_draw_intent()
	_draw_sheets()
	# Pannello in basso: fondo pieno, così mano e numeri non si leggono sopra la scena.
	draw_rect(Rect2(0, PANEL_TOP, UI.SCREEN.x, UI.SCREEN.y - PANEL_TOP), UI.BLACK)
	draw_rect(Rect2(0, PANEL_TOP, UI.SCREEN.x, 1), UI.FAINT)
	_draw_energy()
	if combat.use_speed:
		_draw_speed()
	var small := UI.small()
	UI.text(self, small, Rect2(398, 179, 78, 9), "OGGETTI DI PARTENZA", UI.SMALL, UI.DIM)
	UI.text(self, small, Rect2(398, 221, 78, 9), "MAZZO %d   SCARTI %d" % [combat.draw_pile.size(), combat.discard_pile.size()],
		UI.SMALL, UI.BONE)
	UI.text(self, small, Rect2(398, 230, 78, 9), "CONSUMATE %d" % combat.consumed_pile.size(), UI.SMALL,
		UI.BONE if combat.consumed_pile.size() > 0 else UI.FAINT)


# --- Barra in alto: turno e percorso ---------------------------------------

func _draw_top() -> void:
	draw_rect(Rect2(0, 0, UI.SCREEN.x, BAR_H), UI.BLACK)
	draw_rect(Rect2(0, BAR_H, UI.SCREEN.x, 1), UI.FAINT)
	UI.mono_text(self, 8, 15, "TURNO %d" % combat.turn, UI.BONE, UI.MONO, false)
	if not combat.use_speed:
		UI.mono_text(self, 96, 15, "A PIEDI", UI.DIM, UI.MONO, false)
		return
	# I prossimi tratti: una fila di rombi, ognuno col suo limite accanto.
	# Pieno quello attuale, rossi quelli con un limite.
	for k in 5:
		var segment: Dictionary = Config.TRACK[(combat.turn - 1 + k) % Config.TRACK.size()]
		var limit: int = segment["limit"]
		var center := Vector2(100 + k * 26, 11)
		_diamond(center, k == 0, UI.AMBER if k == 0 else (UI.RED if limit >= 0 else UI.DIM))
		if limit >= 0:
			UI.mono_text(self, center.x + 6, 15, str(limit), UI.AMBER if k == 0 else UI.DIM, UI.MONO, false)
	var now := combat.current_segment()
	var x := UI.mono_text(self, 236, 15, str(now["name"]).to_upper(), UI.AMBER, UI.MONO, false)
	var limit_now: int = now["limit"]
	x = UI.mono_text(self, x, 15, " · ", UI.FAINT, UI.MONO, false)
	UI.mono_text(self, x, 15, "LIMITE %d" % limit_now if limit_now >= 0 else "LIBERO",
		UI.RED if combat.overspeed_damage() > 0 else UI.DIM, UI.MONO, false)


func _diamond(center: Vector2, current: bool, color: Color) -> void:
	for i in 4:
		if current:
			draw_rect(Rect2(center.x - i, center.y - 3 + i, i * 2 + 1, 1), color)
			draw_rect(Rect2(center.x - i, center.y + 3 - i, i * 2 + 1, 1), color)
		else:
			for side: int in [-1, 1]:
				draw_rect(Rect2(center.x + side * i, center.y - 3 + i, 1, 1), color)
				draw_rect(Rect2(center.x + side * i, center.y + 3 - i, 1, 1), color)


# --- Sotto la barra: cosa sta per fare il nemico ---------------------------

func _draw_intent() -> void:
	if combat.finished or combat.enemy_hp <= 0:
		return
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
	var w := 0.0
	for part: Array in parts:
		w += UI.mono_width(part[0])
	var plate := Rect2(roundf(240.0 - w / 2.0) - 8.0, BAR_H + 1.0, w + 16.0, 15.0)
	draw_rect(plate, Color(UI.BLACK, 0.84))
	draw_rect(Rect2(plate.position.x, plate.end.y, plate.size.x, 1), UI.RED if intent["type"] == "attack" else UI.SKY)
	UI.rich(self, 240, BAR_H + 12.0, parts)


# --- Le due schede: tu a sinistra, il nemico a destra ----------------------

func player_lines() -> Array:
	var lines: Array = []
	if combat.player_block > 0:
		lines.append(["SCUDO %d" % combat.player_block, UI.SKY])
	if combat.strength > 0:
		lines.append(["FORZA +%d" % combat.strength, UI.AMBER])
	if combat.turn_damage > 0:
		lines.append(["+%d DANNI ORA" % combat.turn_damage, UI.AMBER])
	return lines


## Dove comincia l'elenco delle evocazioni: subito sotto la tua scheda.
func summons_top() -> float:
	return SHEET_TOP + 20.0 + player_lines().size() * 9.0 + 5.0


func _draw_sheets() -> void:
	_sheet(cart_anchor, "VITA", player_hp_visual, combat.player_max_hp, combat.player_hp, player_lines(), false)
	if not combat.summons.is_empty():
		UI.text(self, UI.small(), Rect2(6, summons_top(), 90, 9), "PEZZI (CARICHE)" if combat.use_speed else "CREATURE (VITA)",
			UI.SMALL, UI.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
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
	_sheet(enemy_anchor, combat.enemy_name.to_upper(), enemy_hp_visual, combat.enemy_max_hp, combat.enemy_hp, marks, true)


## Scheda compatta con nome, vita e stati, in un angolo: occupa poco, così
## copre il meno possibile della scena. Una linea la collega all'unità.
func _sheet(anchor: Vector2, title: String, shown: float, maximum: int, value: int, lines: Array, right: bool) -> void:
	var small := UI.small()
	var hp := "%d/%d" % [value, maximum]
	var hp_w := UI.mono_width(hp)
	var w := maxf(104.0, UI.width(small, title, UI.SMALL) + hp_w + 18.0)
	var rect := Rect2(UI.SCREEN.x - w - 4.0 if right else 4.0, SHEET_TOP, w, 20.0 + lines.size() * 9.0)
	# La linea parte dall'angolo interno della scheda e si ferma poco sopra l'unità.
	var from := Vector2(rect.position.x + 8.0 if right else rect.end.x - 9.0, rect.end.y - 1.0)
	var target := Vector2(anchor.x, clampf(anchor.y + 22.0, rect.end.y + 6.0, PANEL_TOP - 12.0))
	UI.pixel_line(self, from, target, UI.DIM)
	draw_rect(Rect2(target - Vector2(1, 1), Vector2(3, 3)), UI.BONE)
	UI.frame_box(self, rect, UI.DIM, Color(UI.BLACK, 0.9))
	var x := rect.position.x + 5.0
	UI.text(self, small, Rect2(x, rect.position.y + 2.0, w, 9), title, UI.SMALL, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT)
	UI.mono_text(self, rect.end.x - 5.0 - hp_w, rect.position.y + 11.0, hp, UI.BONE, UI.MONO, false)
	draw_rect(Rect2(x, rect.position.y + 14.0, w - 10.0, 2), UI.FAINT)
	draw_rect(Rect2(x, rect.position.y + 14.0, roundf((w - 10.0) * clampf(shown / maximum, 0.0, 1.0)), 2), UI.RED)
	for i in lines.size():
		UI.text(self, small, Rect2(x, rect.position.y + 18.0 + i * 9.0, w, 9), lines[i][0], UI.SMALL, lines[i][1], HORIZONTAL_ALIGNMENT_LEFT)


# --- Pannello in basso, a sinistra: energia e velocità ---------------------

func _draw_energy() -> void:
	var y := 192.0
	UI.mono_text(self, 8, y, "ENERGIA", UI.DIM, UI.MONO, false)
	for i in Config.ENERGY_PER_TURN:
		var center := Vector2(70 + i * 12, y - 4.0)
		if i < combat.energy:
			UI.glow(self, center, 8, Color(UI.AMBER, 0.5))
			draw_rect(Rect2(center - Vector2(2, 2), Vector2(5, 5)), UI.AMBER)
			draw_rect(Rect2(center - Vector2(1, 1), Vector2(2, 2)), UI.BONE)
		else:
			UI.frame_box(self, Rect2(center - Vector2(2, 2), Vector2(5, 5)), UI.FAINT, Color(0, 0, 0, 0))


func _draw_speed() -> void:
	var limit: int = combat.current_segment()["limit"]
	var over := combat.overspeed_damage()
	var x := 8.0
	var y := 207.0
	UI.mono_text(self, x, y, "VELOCITÀ", UI.DIM, UI.MONO, false)
	if over > 0:
		UI.glow(self, Vector2(x + 16, y + 20), 22, Color(UI.RED, 0.4))
	UI.mono_text(self, x, y + 30, "%02d" % combat.speed, UI.RED if over > 0 else UI.BONE, UI.MONO_BIG, false)
	# Barre crescenti: piene fino alla velocità attuale, rosse oltre il limite.
	var shown := int(roundf(clampf(speed_visual, 0.0, SPEED_MAX)))
	for i in SPEED_MAX:
		var color := UI.FAINT
		if i < shown:
			color = UI.RED if limit >= 0 and i >= limit else UI.BONE
		draw_rect(Rect2(x + 40 + i * 5, y + 28 - i * 2, 3, 3 + i * 2), color)
	if limit >= 0:
		draw_rect(Rect2(x + 40 + limit * 5 - 1, y + 6, 1, 26), UI.RED)
	UI.mono_text(self, x, y + 44, "LIMITE %d" % limit if limit >= 0 else "LIBERO", UI.RED if over > 0 else UI.DIM, UI.MONO, false)
	if over > 0 and fmod(time, 0.6) < 0.4:
		UI.text(self, UI.small(), Rect2(x, y + 47, 96, 9), "-%d VITA A FINE TURNO" % over, UI.SMALL, UI.RED, HORIZONTAL_ALIGNMENT_LEFT)
