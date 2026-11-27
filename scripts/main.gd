extends Control
## Schermata di scontro: mette insieme la scena (miniera, carrello, nemico),
## le scritte e la mano di carte. Le regole stanno in combat.gd.

const Combat := preload("res://scripts/combat.gd")
const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")
const WorldView := preload("res://scripts/world_view.gd")
const CartView := preload("res://scripts/cart_view.gd")
const EnemyView := preload("res://scripts/enemy_view.gd")
const HudView := preload("res://scripts/hud_view.gd")
const CardView := preload("res://scripts/card_view.gd")

const CART_POS := Vector2(330, 470)
const ENEMY_POS := Vector2(930, 470)
const HAND_CENTER_X := 640.0
const HAND_TOP := 506.0
const DECK_POS := Vector2(60, 760)

var combat: Combat
var speed_visual := 0.0
var shake := 0.0
var deal_next_refresh := false

var stage: Node2D
var world: WorldView
var cart: CartView
var enemy: EnemyView
var hud: HudView
var hand_layer: Control
var fx_layer: Control
var end_turn_button: Button
var overlay: Control
var overlay_title: Label
var card_views: Array[CardView] = []


func _ready() -> void:
	_build()
	_new_combat()


func _build() -> void:
	stage = Node2D.new()
	add_child(stage)
	world = WorldView.new()
	stage.add_child(world)
	enemy = EnemyView.new()
	enemy.position = ENEMY_POS
	stage.add_child(enemy)
	cart = CartView.new()
	cart.position = CART_POS
	stage.add_child(cart)

	hud = HudView.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)

	hand_layer = Control.new()
	hand_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	hand_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hand_layer)

	end_turn_button = _button("FINE TURNO", Color(0.95, 0.72, 0.22))
	end_turn_button.position = Vector2(1070, 642)
	end_turn_button.size = Vector2(160, 52)
	end_turn_button.pressed.connect(func() -> void: combat.end_turn())
	add_child(end_turn_button)

	fx_layer = Control.new()
	fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)

	# Schermata di fine scontro.
	overlay = ColorRect.new()
	(overlay as ColorRect).color = Color(0.02, 0.02, 0.04, 0.72)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	add_child(overlay)
	overlay_title = Label.new()
	overlay_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_size_override("font_size", 84)
	overlay.add_child(overlay_title)
	var again := _button("NUOVO SCONTRO", Color(0.95, 0.72, 0.22))
	again.position = Vector2(540, 440)
	again.size = Vector2(200, 56)
	again.pressed.connect(_new_combat)
	overlay.add_child(again)


func _button(text: String, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", color.lightened(0.4))
	button.add_theme_color_override("font_pressed_color", color.lightened(0.4))
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.20, 0.14, 0.06) if state in ["hover", "pressed"] else Color(0.10, 0.08, 0.06, 0.95)
		box.border_color = color if state != "disabled" else Color(color, 0.3)
		box.set_border_width_all(2)
		box.set_corner_radius_all(8)
		button.add_theme_stylebox_override(state, box)
	return button


func _new_combat() -> void:
	overlay.visible = false
	combat = Combat.new()
	combat.rng.randomize()
	combat.logged.connect(_on_logged)
	combat.changed.connect(_refresh)
	combat.turn_started.connect(func(_turn: int) -> void: deal_next_refresh = true)
	combat.card_played.connect(_on_card_played)
	combat.enemy_hit.connect(_on_enemy_hit)
	combat.enemy_acted.connect(_on_enemy_acted)
	combat.player_hit.connect(_on_player_hit)
	combat.ended.connect(_on_ended)
	hud.combat = combat
	hud.messages.clear()
	enemy.dead = false
	enemy.death = 0.0
	cart.dead = false
	combat.start()
	hud.player_hp_visual = combat.player_hp
	hud.enemy_hp_visual = combat.enemy_hp


func _process(delta: float) -> void:
	if combat == null:
		return
	var target_speed := float(combat.speed)
	speed_visual = lerpf(speed_visual, target_speed, minf(1.0, delta * 3.0))
	var scroll_speed := 150.0 + speed_visual * 110.0
	if combat.finished and not combat.victory:
		scroll_speed = 0.0
	world.scroll += scroll_speed * delta
	world.time += delta
	world.speed_visual = speed_visual
	cart.speed_visual = speed_visual
	enemy.speed_visual = speed_visual
	hud.speed_visual = speed_visual

	shake = maxf(0.0, shake - delta * 28.0)
	stage.position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))


# --- Stato → schermo -------------------------------------------------------

func _refresh() -> void:
	world.segment = combat.current_segment()["name"]
	cart.block = combat.player_block
	enemy.block = combat.enemy_block
	enemy.attacking_intent = combat.current_intent()["type"] == "attack"
	end_turn_button.disabled = combat.finished
	_rebuild_hand(deal_next_refresh)
	deal_next_refresh = false


func _rebuild_hand(deal: bool) -> void:
	for view in card_views:
		view.queue_free()
	card_views.clear()
	var count := combat.hand.size()
	var spacing := minf(142.0, 660.0 / maxf(1.0, count - 1.0))
	for i in count:
		var view := CardView.new()
		hand_layer.add_child(view)
		view.setup(combat.hand[i], combat.can_play(i))
		view.chosen.connect(_on_card_chosen)
		var offset := i - (count - 1) / 2.0
		var target := Vector2(
			HAND_CENTER_X + offset * spacing - CardView.SIZE.x / 2.0,
			HAND_TOP + absf(offset) * absf(offset) * 3.0)
		view.base_rotation = offset * 0.035
		if deal:
			view.position = DECK_POS
			view.rotation = -0.6
			var tween := view.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(view, "position", target, 0.35).set_delay(i * 0.06)
			tween.tween_property(view, "rotation", view.base_rotation, 0.35).set_delay(i * 0.06)
		else:
			view.position = target
			view.rotation = view.base_rotation
		card_views.append(view)


func _on_card_chosen(view: Control) -> void:
	var index := card_views.find(view)
	if index >= 0:
		combat.play_card(index)


# --- Animazioni ------------------------------------------------------------

func _on_card_played(id: String, hand_index: int) -> void:
	# La carta giocata vola verso il centro e svanisce.
	if hand_index < card_views.size():
		var view := card_views[hand_index]
		card_views.remove_at(hand_index)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.reparent(fx_layer)
		var tween := view.create_tween().set_parallel()
		tween.tween_property(view, "position", Vector2(565, 230), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(view, "rotation", 0.0, 0.2)
		tween.tween_property(view, "modulate:a", 0.0, 0.3).set_delay(0.25)
		tween.chain().tween_callback(view.queue_free)
	var card := CardDB.get_card(id)
	for effect: Dictionary in card["effects"]:
		match effect["type"]:
			"damage":
				cart.play_swing()
			"speed":
				_float_text(Vector2(118, 470), "+%d velocità" % effect["amount"], Color(0.3, 0.95, 0.7), 20)
			"block":
				_float_text(CART_POS + Vector2(150, -150), "+blocco", Color(0.45, 0.8, 1.0), 20)


func _on_enemy_hit(amount: int, absorbed: int) -> void:
	enemy.play_hit()
	shake = maxf(shake, 5.0)
	var where := ENEMY_POS + Vector2(randf_range(-70, 30), -150 + randf_range(-20, 20))
	if amount > 0:
		_float_text(where, "−%d" % amount, Color(1.0, 0.85, 0.3), 34)
	elif absorbed > 0:
		_float_text(where, "Bloccato", Color(0.45, 0.8, 1.0), 22)


func _on_enemy_acted(intent: Dictionary) -> void:
	if intent["type"] == "attack":
		enemy.play_lunge()
	else:
		_float_text(ENEMY_POS + Vector2(-40, -200), "+%d blocco" % intent["amount"], Color(0.45, 0.8, 1.0), 22)


func _on_player_hit(lost_hp: int, kind: String, speed_loss: int) -> void:
	var where := CART_POS + Vector2(-10, -190)
	if lost_hp > 0:
		cart.play_hit()
		shake = maxf(shake, 9.0 if kind == "attack" else 6.0)
		var label := "−%d" % lost_hp if kind == "attack" else "−%d troppo veloce!" % lost_hp
		_float_text(where, label, Color(1.0, 0.35, 0.25), 34 if kind == "attack" else 24)
	elif kind == "attack":
		_float_text(where, "Bloccato", Color(0.45, 0.8, 1.0), 24)
	if speed_loss > 0:
		_float_text(Vector2(118, 470), "−%d velocità" % speed_loss, Color(1.0, 0.55, 0.25), 20)


func _on_ended(victory: bool) -> void:
	enemy.dead = victory
	cart.dead = not victory
	overlay_title.text = "VITTORIA" if victory else "SCONFITTA"
	overlay_title.add_theme_color_override("font_color",
		Color(1.0, 0.82, 0.3) if victory else Color(0.9, 0.3, 0.25))
	overlay.modulate.a = 0.0
	overlay.visible = true
	create_tween().tween_property(overlay, "modulate:a", 1.0, 0.6).set_delay(1.0)


func _on_logged(text: String) -> void:
	if text.begins_with("  ") or text.begins_with("—"):
		return
	hud.messages.append(text)
	while hud.messages.size() > 2:
		hud.messages.pop_front()


func _float_text(where: Vector2, text: String, color: Color, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(label)
	label.position = where - Vector2(label.get_minimum_size().x / 2.0, 0)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 70.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.6)
	tween.chain().tween_callback(label.queue_free)
