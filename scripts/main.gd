extends Control
## Schermata di scontro del prototipo: solo forme e testo.
## Le regole stanno in combat.gd, i numeri in config.gd.

const Combat := preload("res://scripts/combat.gd")
const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")

const COLOR_WARNING := Color(1.0, 0.45, 0.35)
const COLOR_WORKER := Color(0.85, 0.72, 0.45)
const COLOR_CART := Color(0.55, 0.75, 0.9)

var combat: Combat

var enemy_label: Label
var intent_label: Label
var track_label: Label
var warning_label: Label
var player_label: Label
var piles_label: Label
var log_box: RichTextLabel
var hand_box: HBoxContainer
var end_turn_button: Button
var restart_button: Button


func _ready() -> void:
	_build_ui()
	_new_combat()


func _new_combat() -> void:
	log_box.clear()
	combat = Combat.new()
	combat.rng.randomize()
	combat.logged.connect(_on_logged)
	combat.changed.connect(_refresh)
	combat.start()
	_refresh()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.09, 0.09, 0.11)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# Riga alta: nemico a sinistra, binario a destra.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)

	var enemy_box := _panel(top, "NEMICO")
	enemy_label = _label(enemy_box, 20)
	intent_label = _label(enemy_box, 16)

	var track_box := _panel(top, "BINARIO")
	track_label = _label(track_box, 16)
	warning_label = _label(track_box, 16)
	warning_label.add_theme_color_override("font_color", COLOR_WARNING)

	# Riga centrale: giocatore a sinistra, cronaca a destra.
	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", 10)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(middle)

	var player_box := _panel(middle, "LAVORATORE + CARRETTO")
	player_label = _label(player_box, 20)
	piles_label = _label(player_box, 14)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	player_box.add_child(buttons)
	end_turn_button = Button.new()
	end_turn_button.text = "Fine turno"
	end_turn_button.custom_minimum_size = Vector2(140, 40)
	end_turn_button.pressed.connect(func() -> void: combat.end_turn())
	buttons.add_child(end_turn_button)
	restart_button = Button.new()
	restart_button.text = "Nuovo scontro"
	restart_button.custom_minimum_size = Vector2(140, 40)
	restart_button.pressed.connect(_new_combat)
	buttons.add_child(restart_button)

	var log_panel := _panel(middle, "CRONACA")
	log_box = RichTextLabel.new()
	log_box.scroll_following = true
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.add_theme_font_size_override("normal_font_size", 14)
	log_panel.add_child(log_box)

	# Riga bassa: la mano.
	var hand_scroll := ScrollContainer.new()
	hand_scroll.custom_minimum_size = Vector2(0, 230)
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(hand_scroll)
	hand_box = HBoxContainer.new()
	hand_box.add_theme_constant_override("separation", 8)
	hand_scroll.add_child(hand_box)


func _panel(parent: Control, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _box(Color(0.14, 0.14, 0.17), Color(0.3, 0.3, 0.35)))
	parent.add_child(panel)
	var inner := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(inner)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	inner.add_child(box)
	var heading := _label(box, 12)
	heading.text = title
	heading.modulate = Color(1, 1, 1, 0.55)
	return box


func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(8)
	return box


func _label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _on_logged(text: String) -> void:
	log_box.add_text(text + "\n")


func _refresh() -> void:
	enemy_label.text = "%s\nVita %d / %d    Blocco %d" % [
		Config.ENEMY_NAME, combat.enemy_hp, combat.enemy_max_hp, combat.enemy_block]
	intent_label.text = "Intenzione: " + _intent_text(combat.current_intent())

	track_label.text = "Turno %d\nTratto attuale: %s\nProssimo tratto: %s" % [
		combat.turn, _segment_text(combat.current_segment()), _segment_text(combat.next_segment())]
	var overspeed := combat.overspeed_damage()
	warning_label.text = "" if overspeed == 0 else \
		"Troppo veloce: a fine turno subirai %d danni." % overspeed

	player_label.text = "Vita %d / %d    Blocco %d\nEnergia %d / %d    Velocità %d" % [
		combat.player_hp, combat.player_max_hp, combat.player_block,
		combat.energy, Config.ENERGY_PER_TURN, combat.speed]
	piles_label.text = "Mazzo %d    Scarti %d" % [combat.draw_pile.size(), combat.discard_pile.size()]
	end_turn_button.disabled = combat.finished

	for child in hand_box.get_children():
		hand_box.remove_child(child)
		child.queue_free()
	for i in combat.hand.size():
		hand_box.add_child(_card_button(i))


func _card_button(hand_index: int) -> Button:
	var id := combat.hand[hand_index]
	var card := CardDB.get_card(id)
	var button := Button.new()
	button.custom_minimum_size = Vector2(170, 215)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", 14)
	button.text = "%s\nEnergia %d\n\n%s\n\n[%s]" % [
		card["name"], card["cost"], CardDB.describe(id), card["source"]]
	var color := COLOR_WORKER if card["source"] == "Lavoratore" else COLOR_CART
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", color.lightened(0.3))
	button.add_theme_color_override("font_pressed_color", color.lightened(0.3))
	button.add_theme_color_override("font_disabled_color", Color(color, 0.35))
	button.add_theme_stylebox_override("normal", _box(Color(0.17, 0.17, 0.21), color))
	button.add_theme_stylebox_override("hover", _box(Color(0.23, 0.23, 0.28), color.lightened(0.3)))
	button.add_theme_stylebox_override("pressed", _box(Color(0.27, 0.27, 0.33), color.lightened(0.3)))
	button.add_theme_stylebox_override("disabled", _box(Color(0.12, 0.12, 0.14), Color(color, 0.25)))
	button.disabled = not combat.can_play(hand_index)
	button.pressed.connect(func() -> void: combat.play_card(hand_index))
	return button


func _segment_text(segment: Dictionary) -> String:
	var limit: int = segment["limit"]
	if limit < 0:
		return "%s (nessun limite)" % segment["name"]
	return "%s (limite di velocità %d)" % [segment["name"], limit]


func _intent_text(intent: Dictionary) -> String:
	match intent["type"]:
		"attack":
			var hits: int = intent.get("hits", 1)
			if hits > 1:
				return "attacco da %d danni, %d volte" % [intent["amount"], hits]
			return "attacco da %d danni" % intent["amount"]
		"block":
			return "difesa, %d blocco" % intent["amount"]
	return "?"
