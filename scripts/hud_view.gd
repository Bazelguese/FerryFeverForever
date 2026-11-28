extends Control
## Tutto ciò che si legge sopra la scena: binario in arrivo, vita, intenzione
## del nemico, contatore della velocità, energia. Griglia a 480x270.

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
	var small := UI.small()
	UI.plate(self, Rect2(6, 6, 52, 15), UI.YELLOW, UI.NAVY)
	UI.text(self, UI.medium(), Rect2(6, 6, 52, 14), "TURNO %d" % combat.turn, UI.MEDIUM, UI.NAVY)
	if combat.use_speed:
		_draw_track()
		_draw_speed()
	else:
		UI.plate(self, Rect2(64, 4, 96, 19), UI.CREAM, UI.GOLD)
		UI.text(self, UI.medium(), Rect2(64, 4, 96, 18), "SCONTRO A PIEDI", UI.MEDIUM, UI.DARK_RED)
	_draw_units()
	_draw_energy()
	UI.text(self, small, Rect2(398, 220, 78, 9), "MAZZO %d  SCARTI %d" % [combat.draw_pile.size(), combat.discard_pile.size()],
		UI.SMALL, UI.CREAM)
	UI.text(self, small, Rect2(398, 229, 78, 9), "CONSUMATE %d" % combat.consumed_pile.size(), UI.SMALL,
		UI.CREAM if combat.consumed_pile.size() > 0 else UI.STEEL_DARK)
	UI.text(self, small, Rect2(398, 181, 78, 9), "OGGETTI DI PARTENZA", UI.SMALL, UI.STEEL)
	if not combat.summons.is_empty():
		UI.text(self, small, Rect2(6, 44, 90, 9), "PEZZI (CARICHE)" if combat.use_speed else "CREATURE (VITA)", UI.SMALL,
			UI.YELLOW, HORIZONTAL_ALIGNMENT_LEFT)


# --- Il binario in arrivo ---------------------------------------------------

func _draw_track() -> void:
	var small := UI.small()
	var medium := UI.medium()
	var x := 64.0
	for k in 5:
		var segment: Dictionary = Config.TRACK[(combat.turn - 1 + k) % Config.TRACK.size()]
		var current := k == 0
		var w := 66.0 if current else 58.0
		var rect := Rect2(x, 4.0 if current else 6.0, w, 19.0 if current else 15.0)
		UI.plate(self, rect, UI.CREAM if current else UI.PANEL, UI.GOLD if current else UI.STEEL_DARK)
		var limit: int = segment["limit"]
		var label := str(segment["name"]).to_upper()
		UI.text(self, small, Rect2(rect.position.x + 4, rect.position.y, w - 18, rect.size.y - 1), label, UI.SMALL,
			UI.DARK_RED if current else UI.STEEL, HORIZONTAL_ALIGNMENT_LEFT)
		var sign := Rect2(rect.end.x - 16, rect.position.y + 2, 14, rect.size.y - 4)
		if limit >= 0:
			UI.plate(self, sign, UI.CORAL if current else UI.DARK_RED, UI.NAVY, 1.0, false)
			UI.text(self, medium, Rect2(sign.position, sign.size - Vector2(0, 1)), str(limit), UI.MEDIUM, UI.CREAM)
		else:
			draw_rect(Rect2(sign.get_center().x - 3, sign.get_center().y, 6, 1), UI.GOLD if current else UI.STEEL_DARK)
		x += w + 3.0

	var over := combat.overspeed_damage()
	if over > 0:
		var blink := fmod(time, 0.6) < 0.4
		var text := "TROPPO VELOCE: -%d VITA A FINE TURNO" % over
		var rect := Rect2(64, 27, UI.width(small, text, UI.SMALL) + 12, 13)
		UI.plate(self, rect, UI.CORAL if blink else UI.DARK_RED, UI.NAVY)
		UI.text(self, small, rect, text, UI.SMALL, UI.CREAM)


# --- Vita, blocco, intenzione ----------------------------------------------

func _draw_units() -> void:
	var small := UI.small()
	var medium := UI.medium()
	_hp_bar(cart_anchor, 66.0, player_hp_visual, combat.player_max_hp, combat.player_hp, combat.player_block)
	var buffs: Array[String] = []
	if combat.strength > 0:
		buffs.append("FORZA +%d" % combat.strength)
	if combat.turn_damage > 0:
		buffs.append("+%d DANNI ORA" % combat.turn_damage)
	_status_line(cart_anchor, buffs, UI.YELLOW)
	if combat.enemy_hp <= 0:
		return
	_hp_bar(enemy_anchor, 76.0, enemy_hp_visual, combat.enemy_max_hp, combat.enemy_hp, combat.enemy_block)
	var marks: Array[String] = []
	if combat.use_speed:
		marks.append("VEL %d" % combat.enemy_speed)
		if combat.enemy_overspeed_damage() > 0:
			marks.append("TROPPO VELOCE -%d" % combat.enemy_overspeed_damage())
	if combat.enemy_fragile > 0:
		marks.append("FRAGILE %d" % combat.enemy_fragile)
	if combat.enemy_burn > 0:
		marks.append("BRUCIA %d" % combat.enemy_burn)
	_status_line(enemy_anchor, marks, UI.CORAL)
	# Cartellino col nome, come un'etichetta tecnica.
	var name := combat.enemy_name.to_upper()
	var tag := Rect2(roundf(enemy_anchor.x - 38), roundf(enemy_anchor.y - 12), UI.width(small, name, UI.SMALL) + 9, 10)
	draw_rect(tag, UI.CREAM)
	draw_rect(Rect2(tag.position, Vector2(2, tag.size.y)), UI.TEAL)
	UI.text(self, small, Rect2(tag.position + Vector2(5, 0), tag.size - Vector2(5, 0)), name, UI.SMALL, UI.NAVY, HORIZONTAL_ALIGNMENT_LEFT)
	if combat.finished:
		return
	var intent: Dictionary = combat.current_intent()
	var attack: bool = intent["type"] == "attack"
	var text := "DIFESA %d" % intent["amount"]
	if attack:
		text = "ATTACCO %d" % combat.enemy_attack_damage(intent)
		if int(intent.get("hits", 1)) > 1:
			text += " x %d" % intent["hits"]
		if combat.intent_target_name() != "":
			text += " SU " + combat.intent_target_name().to_upper()
	var w := UI.width(medium, text, UI.MEDIUM) + 12.0
	var bob := roundf(sin(time * 3.0))
	var rect := Rect2(clampf(roundf(enemy_anchor.x - w / 2.0), 2.0, UI.SCREEN.x - w - 2.0), roundf(enemy_anchor.y - 33 + bob), w, 17)
	UI.plate(self, rect, UI.CREAM, UI.CORAL if attack else UI.SHIELD)
	UI.text(self, medium, Rect2(rect.position, rect.size - Vector2(0, 1)), text, UI.MEDIUM, UI.DARK_RED if attack else UI.STEEL_DARK)


## Riga di stati sotto la barra della vita.
func _status_line(center: Vector2, entries: Array[String], color: Color) -> void:
	if entries.is_empty():
		return
	var small := UI.small()
	var text := "  ".join(entries)
	var w := UI.width(small, text, UI.SMALL) + 8.0
	var rect := Rect2(clampf(roundf(center.x - w / 2.0), 2.0, UI.SCREEN.x - w - 2.0), roundf(center.y + 13.0), w, 10.0)
	draw_rect(rect, UI.NAVY)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), color)
	UI.text(self, small, rect, text, UI.SMALL, UI.CREAM)


func _hp_bar(center: Vector2, width: float, shown: float, maximum: int, value: int, block: int) -> void:
	var rect := Rect2(roundf(center.x - width / 2.0), roundf(center.y), width, 11.0)
	UI.plate(self, rect, UI.NAVY, UI.CREAM)
	var inner := rect.grow(-2.0)
	var fill := clampf(shown / maximum, 0.0, 1.0)
	draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * fill), inner.size.y)), UI.CORAL)
	draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * fill), 1.0)), UI.CORAL.lightened(0.3))
	UI.text(self, UI.small(), Rect2(rect.position, rect.size - Vector2(0, 1)), "%d/%d" % [value, maximum], UI.SMALL, UI.CREAM)
	if block > 0:
		var badge := Rect2(rect.position.x - 17.0, rect.position.y - 2.0, 15.0, 15.0)
		UI.plate(self, badge, UI.SHIELD, UI.NAVY)
		UI.text(self, UI.medium(), Rect2(badge.position, badge.size - Vector2(0, 1)), str(block), UI.MEDIUM, UI.NAVY)


# --- Contatore della velocità ----------------------------------------------

func _draw_speed() -> void:
	var small := UI.small()
	var limit: int = combat.current_segment()["limit"]
	var over := combat.overspeed_damage() > 0
	var panel := Rect2(6, 208, 98, 56)
	UI.plate(self, panel, UI.PANEL, UI.CORAL if over else UI.GOLD)
	draw_rect(Rect2(7, 209, 96, 11), UI.YELLOW)
	UI.text(self, small, Rect2(11, 209, 50, 10), "VELOCITÀ", UI.SMALL, UI.NAVY, HORIZONTAL_ALIGNMENT_LEFT)
	UI.text(self, small, Rect2(52, 209, 48, 10), "MAX %d" % limit if limit >= 0 else "LIBERO", UI.SMALL,
		UI.DARK_RED if limit >= 0 else UI.NAVY, HORIZONTAL_ALIGNMENT_RIGHT)
	# Display a cristalli liquidi.
	var lcd := Rect2(10, 224, 34, 36)
	UI.plate(self, lcd, UI.CORAL if over else UI.LCD, UI.NAVY, 1.0, false)
	UI.text(self, UI.medium(), Rect2(lcd.position, lcd.size - Vector2(0, 2)), "%02d" % combat.speed, UI.HUGE, UI.CREAM if over else UI.LCD_INK)
	# Barre crescenti: piene fino alla velocità attuale, rosse oltre il limite.
	var shown := int(roundf(clampf(speed_visual, 0.0, SPEED_MAX)))
	for i in SPEED_MAX:
		var h := 9.0 + i * 3.0
		var bar := Rect2(49.0 + i * 5.0, 260.0 - h, 3.0, h)
		var beyond := limit >= 0 and i >= limit
		var color := UI.STEEL_DARK
		if i < shown:
			color = UI.CORAL if beyond else UI.CREAM
		elif beyond:
			color = UI.DARK_RED
		draw_rect(bar, color)


func _draw_energy() -> void:
	var top := 190.0 if combat.use_speed else 250.0
	var panel := Rect2(6, top, 98, 15)
	UI.plate(self, panel, UI.PANEL, UI.GOLD)
	UI.text(self, UI.small(), Rect2(11, top, 40, 14), "ENERGIA", UI.SMALL, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	for i in Config.ENERGY_PER_TURN:
		var pip := Rect2(50.0 + i * 17.0, top + 3.0, 13.0, 9.0)
		var full: bool = i < combat.energy
		UI.plate(self, pip, UI.YELLOW if full else UI.STEEL_DARK, UI.NAVY, 1.0, false)
		if full:
			UI.pixel_icon(self, ["..xx", ".xx.", "xxxx", ".xx.", "xx.."], pip.position + Vector2(4, 2), 1.0, {"x": UI.NAVY})
