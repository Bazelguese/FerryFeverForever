extends Control
## Tutto ciò che si legge sopra la scena: binario in arrivo, vita, intenzione
## del nemico, contatore della velocità, energia.

const Config := preload("res://scripts/config.gd")
const Combat := preload("res://scripts/combat.gd")
const UI := preload("res://scripts/ui.gd")

const SPEED_MAX := 10

var combat: Combat
var time := 0.0
var speed_visual := 0.0
var player_hp_visual := 0.0
var enemy_hp_visual := 0.0
var cart_anchor := Vector2(330, 280)
var enemy_anchor := Vector2(930, 250)


func _process(delta: float) -> void:
	time += delta
	if combat:
		player_hp_visual = lerpf(player_hp_visual, combat.player_hp, minf(1.0, delta * 8.0))
		enemy_hp_visual = lerpf(enemy_hp_visual, combat.enemy_hp, minf(1.0, delta * 8.0))
	queue_redraw()


func _draw() -> void:
	if combat == null:
		return
	if combat.use_speed:
		_draw_top()
		_draw_speed()
	else:
		UI.plate(self, Rect2(20, 18, 150, 40), UI.YELLOW, UI.NAVY)
		UI.text(self, UI.title(), Rect2(20, 18, 150, 40), "TURNO %d" % combat.turn, 30, UI.NAVY)
		UI.plate(self, Rect2(200, 12, 250, 52), UI.CREAM, UI.GOLD)
		UI.text(self, UI.title(), Rect2(200, 12, 250, 52), "SCONTRO A PIEDI", 28, UI.DARK_RED)
	_draw_units()
	_draw_energy()
	UI.text(self, UI.title(), Rect2(1066, 612, 194, 24), "MAZZO %d  SCARTI %d  CONS. %d" % [
		combat.draw_pile.size(), combat.discard_pile.size(), combat.consumed_pile.size()], 18, UI.CREAM,
		HORIZONTAL_ALIGNMENT_RIGHT)
	UI.text(self, UI.title(), Rect2(1070, 514, 190, 22), "OGGETTI DI PARTENZA", 18, UI.STEEL)
	if not combat.summons.is_empty():
		UI.text(self, UI.title(), Rect2(20, 128, 214, 22),
			"PEZZI MONTATI (CARICHE)" if combat.use_speed else "CREATURE (VITA)", 18, UI.YELLOW,
			HORIZONTAL_ALIGNMENT_LEFT)


# --- Fascia alta: turno e binario in arrivo --------------------------------

func _draw_top() -> void:
	var title := UI.title()
	UI.plate(self, Rect2(20, 18, 150, 40), UI.YELLOW, UI.NAVY)
	UI.text(self, title, Rect2(20, 18, 150, 40), "TURNO %d" % combat.turn, 30, UI.NAVY)

	var tile := Vector2(156, 52)
	var gap := 10.0
	var count := 5
	var x0 := 200.0
	for k in count:
		var segment: Dictionary = Config.TRACK[(combat.turn - 1 + k) % Config.TRACK.size()]
		var rect := Rect2(x0 + k * (tile.x + gap), 12.0 if k == 0 else 18.0, tile.x, tile.y if k == 0 else 40.0)
		var current := k == 0
		UI.plate(self, rect, UI.CREAM if current else UI.PANEL, UI.GOLD if current else UI.STEEL_DARK)
		var limit: int = segment["limit"]
		var name_rect := Rect2(rect.position + Vector2(12, 0), Vector2(rect.size.x - 60, rect.size.y))
		var label := str(segment["name"]).to_upper()
		var label_size := 28 if current else 22
		while label_size > 14 and title.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x > name_rect.size.x:
			label_size -= 2
		UI.text(self, title, name_rect, label, label_size,
			UI.DARK_RED if current else UI.STEEL, HORIZONTAL_ALIGNMENT_LEFT)
		var sign := Rect2(rect.end.x - 44, rect.position.y + 6, 38, rect.size.y - 12)
		if limit >= 0:
			UI.plate(self, sign, UI.CORAL if current else UI.DARK_RED, UI.NAVY, 3.0, false)
			UI.text(self, title, sign, str(limit), 30 if current else 22, UI.CREAM)
		else:
			UI.text(self, title, sign, "-", 28, UI.GOLD if current else UI.STEEL_DARK)

	var over := combat.overspeed_damage()
	if over > 0:
		var blink := fmod(time, 0.6) < 0.4
		var rect := Rect2(200, 78, 430, 40)
		UI.plate(self, rect, UI.CORAL if blink else UI.DARK_RED, UI.NAVY)
		UI.text(self, title, rect, "TROPPO VELOCE: -%d VITA A FINE TURNO" % over, 26, UI.CREAM)


# --- Vita, blocco, intenzione ----------------------------------------------

func _draw_units() -> void:
	var title := UI.title()
	_hp_bar(cart_anchor, 190.0, player_hp_visual, combat.player_max_hp, combat.player_hp, combat.player_block)
	var buffs: Array[String] = []
	if combat.strength > 0:
		buffs.append("FORZA +%d" % combat.strength)
	if combat.turn_damage > 0:
		buffs.append("+%d DANNI QUESTO TURNO" % combat.turn_damage)
	_status_line(cart_anchor, buffs, UI.YELLOW)
	if combat.enemy_hp <= 0:
		return
	_hp_bar(enemy_anchor, 220.0, enemy_hp_visual, combat.enemy_max_hp, combat.enemy_hp, combat.enemy_block)
	var marks: Array[String] = []
	if combat.use_speed:
		marks.append("VELOCITÀ %d" % combat.enemy_speed)
		if combat.enemy_overspeed_damage() > 0:
			marks.append("TROPPO VELOCE -%d" % combat.enemy_overspeed_damage())
	if combat.enemy_fragile > 0:
		marks.append("FRAGILE %d" % combat.enemy_fragile)
	if combat.enemy_burn > 0:
		marks.append("BRUCIATURA %d" % combat.enemy_burn)
	_status_line(enemy_anchor, marks, UI.CORAL)
	# Etichetta con il nome, come un cartellino tecnico.
	var name := combat.enemy_name.to_upper()
	var name_w := title.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 26.0
	var tag := Rect2(enemy_anchor.x - 110.0, enemy_anchor.y - 34.0, name_w, 24.0)
	draw_rect(tag, UI.CREAM)
	draw_rect(Rect2(tag.position, Vector2(6, tag.size.y)), UI.TEAL)
	UI.text(self, title, Rect2(tag.position + Vector2(12, 0), tag.size - Vector2(12, 0)), name, 20, UI.NAVY,
		HORIZONTAL_ALIGNMENT_LEFT)
	if combat.finished:
		return
	# Intenzione.
	var intent: Dictionary = combat.current_intent()
	var attack: bool = intent["type"] == "attack"
	var text := "DIFESA %d" % intent["amount"]
	if attack:
		text = "ATTACCO %d" % combat.enemy_attack_damage(intent)
		if int(intent.get("hits", 1)) > 1:
			text += " x %d" % intent["hits"]
		if combat.intent_target_name() != "":
			text += " SU " + combat.intent_target_name().to_upper()
	var w := title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 36.0
	var bob := roundf(sin(time * 3.0) * 3.0)
	var rect := Rect2(enemy_anchor.x - w / 2.0, enemy_anchor.y - 92.0 + bob, w, 44.0)
	UI.plate(self, rect, UI.CREAM, UI.CORAL if attack else UI.SHIELD)
	UI.text(self, title, rect, text, 32, UI.DARK_RED if attack else UI.STEEL_DARK)


## Riga di stati sotto la barra della vita.
func _status_line(center: Vector2, entries: Array[String], color: Color) -> void:
	if entries.is_empty():
		return
	var title := UI.title()
	var text := "  ·  ".join(entries)
	var w := title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 20.0
	var rect := Rect2(roundf(center.x - w / 2.0), roundf(center.y + 32.0), w, 24.0)
	draw_rect(rect, UI.NAVY)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3)), color)
	UI.text(self, title, rect, text, 20, UI.CREAM)


func _hp_bar(center: Vector2, width: float, shown: float, maximum: int, value: int, block: int) -> void:
	var rect := Rect2(roundf(center.x - width / 2.0), roundf(center.y), width, 26.0)
	UI.plate(self, rect, UI.NAVY, UI.CREAM)
	var inner := rect.grow(-6.0)
	var fill := clampf(shown / maximum, 0.0, 1.0)
	draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * fill), inner.size.y)), UI.CORAL)
	draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * fill), 4.0)), UI.CORAL.lightened(0.3))
	UI.text(self, UI.title(), rect, "%d/%d" % [value, maximum], 20, UI.CREAM)
	if block > 0:
		var badge := Rect2(rect.position.x - 44.0, rect.position.y - 6.0, 38.0, 38.0)
		UI.plate(self, badge, UI.SHIELD, UI.NAVY)
		UI.text(self, UI.title(), badge, str(block), 28, UI.NAVY)


# --- Contatore della velocità ----------------------------------------------

func _draw_speed() -> void:
	var title := UI.title()
	var limit: int = combat.current_segment()["limit"]
	var over := combat.overspeed_damage() > 0
	var panel := Rect2(20, 548, 262, 152)
	UI.plate(self, panel, UI.PANEL, UI.CORAL if over else UI.GOLD)
	draw_rect(Rect2(24, 552, 254, 30), UI.YELLOW)
	UI.text(self, title, Rect2(34, 552, 150, 30), "VELOCITÀ", 26, UI.NAVY, HORIZONTAL_ALIGNMENT_LEFT)
	UI.text(self, title, Rect2(150, 552, 120, 30),
		"MAX %d" % limit if limit >= 0 else "LIBERO", 22, UI.DARK_RED if limit >= 0 else UI.NAVY,
		HORIZONTAL_ALIGNMENT_RIGHT)

	# Display a cristalli liquidi.
	var lcd := Rect2(34, 594, 84, 92)
	UI.plate(self, lcd, UI.CORAL if over else UI.LCD, UI.NAVY, 4.0, false)
	UI.text(self, title, lcd, "%02d" % combat.speed, 72, UI.CREAM if over else UI.LCD_INK)

	# Barre crescenti: piene fino alla velocità attuale, rosse oltre il limite.
	var shown := int(roundf(clampf(speed_visual, 0.0, SPEED_MAX)))
	for i in SPEED_MAX:
		var h := 22.0 + i * 7.0
		var bar := Rect2(130.0 + i * 14.0, 686.0 - h, 10.0, h)
		var beyond := limit >= 0 and i >= limit
		var lit := i < shown
		var color := UI.STEEL_DARK
		if lit:
			color = UI.CORAL if beyond else UI.CREAM
		elif beyond:
			color = UI.DARK_RED
		draw_rect(bar, color)


func _draw_energy() -> void:
	var title := UI.title()
	var top := 488.0 if combat.use_speed else 654.0
	var panel := Rect2(20, top, 262, 46)
	UI.plate(self, panel, UI.PANEL, UI.GOLD)
	UI.text(self, title, Rect2(34, top, 110, 46), "ENERGIA", 26, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	for i in Config.ENERGY_PER_TURN:
		var pip := Rect2(140.0 + i * 44.0, top + 9.0, 34.0, 28.0)
		var full: bool = i < combat.energy
		UI.plate(self, pip, UI.YELLOW if full else UI.STEEL_DARK, UI.NAVY, 3.0, false)
		if full:
			UI.pixel_icon(self, ["..xx", ".xx.", "xxxx", ".xx.", "xx.."], pip.position + Vector2(11, 4), 4.0,
				{"x": UI.NAVY})
