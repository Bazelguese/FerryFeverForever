extends Control
## Schermata di scontro: mette insieme la scena (miniera, carrello, nemico),
## le scritte e la mano di carte. Le regole stanno in combat.gd.

const Combat := preload("res://scripts/combat.gd")
const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")
const Stage3D := preload("res://scripts/stage3d.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const UI := preload("res://scripts/ui.gd")
const HudView := preload("res://scripts/hud_view.gd")
const CardView := preload("res://scripts/card_view.gd")
const Roster := preload("res://scripts/roster.gd")
const SelectMenu := preload("res://scripts/select_menu.gd")

## La scena 3D è resa a questa risoluzione e ingrandita senza sfumare.
const LOW_RES := Vector2i(427, 240)
const PIXEL_SCALE := 3.0
const HAND_CENTER_X := 680.0
const HAND_TOP := 500.0
const DECK_POS := Vector2(60, 760)

var combat: Combat
var speed_visual := 0.0
var deal_next_refresh := false
var scenario := "rail"
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE

var menu: SelectMenu
var summon_layer: Control
var object_layer: Control
var stage: Stage3D
var hud: HudView
var hand_layer: Control
var fx_layer: Control
var end_turn_button: Button
var overlay: Control
var overlay_title: Label
var card_views: Array[CardView] = []


func _ready() -> void:
	_build()
	_show_menu()


func _build() -> void:
	var viewport := SubViewport.new()
	viewport.size = LOW_RES
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	stage = Stage3D.new()
	viewport.add_child(stage)
	var screen := TextureRect.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.size = Vector2(LOW_RES) * PIXEL_SCALE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var post := ShaderMaterial.new()
	post.shader = POST
	screen.material = post
	add_child(screen)

	hud = HudView.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)

	hand_layer = Control.new()
	hand_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	hand_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hand_layer)

	# Evocazioni in campo e oggetti di partenza.
	summon_layer = Control.new()
	summon_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	summon_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(summon_layer)
	object_layer = Control.new()
	object_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	object_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(object_layer)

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
	overlay_title.add_theme_font_override("font", UI.title())
	overlay_title.add_theme_font_size_override("font_size", 140)
	overlay.add_child(overlay_title)
	var again := _button("NUOVO SCONTRO", Color(0.95, 0.72, 0.22))
	again.position = Vector2(520, 450)
	again.size = Vector2(240, 56)
	again.pressed.connect(_new_combat)
	overlay.add_child(again)
	var other := _button("CAMBIA SCENARIO", Color.WHITE)
	other.position = Vector2(520, 520)
	other.size = Vector2(240, 56)
	other.pressed.connect(_switch_scenario)
	overlay.add_child(other)
	var team := _button("SCEGLI SQUADRA", Color.WHITE)
	team.position = Vector2(520, 590)
	team.size = Vector2(240, 56)
	team.pressed.connect(_show_menu)
	overlay.add_child(team)

	var switch := _button("CAMBIA SCENARIO", Color.WHITE)
	switch.add_theme_font_size_override("font_size", 22)
	switch.position = Vector2(1070, 18)
	switch.size = Vector2(190, 36)
	switch.pressed.connect(_switch_scenario)
	add_child(switch)
	move_child(switch, overlay.get_index())
	var pick := _button("SCEGLI SQUADRA", Color.WHITE)
	pick.add_theme_font_size_override("font_size", 22)
	pick.position = Vector2(1070, 62)
	pick.size = Vector2(190, 36)
	pick.pressed.connect(_show_menu)
	add_child(pick)
	move_child(pick, overlay.get_index())
	# Solo se è presente un pacchetto esterno di prova (cartella Assets/).
	if stage.variant_count() > 1:
		var who := _button("CAMBIA LAVORATORE", Color.WHITE)
		who.add_theme_font_size_override("font_size", 22)
		who.position = Vector2(1070, 106)
		who.size = Vector2(190, 36)
		who.pressed.connect(func() -> void:
			stage.player_variant = (stage.player_variant + 1) % stage.variant_count()
			scenario = "foot"
			_new_combat())
		add_child(who)
		move_child(who, overlay.get_index())

	menu = SelectMenu.new()
	menu.visible = false
	menu.confirmed.connect(_on_team_confirmed)
	add_child(menu)


func _button(text: String, _color: Color) -> Button:
	return UI.make_button(text)


func _show_menu() -> void:
	menu.character = character
	menu.vehicle = vehicle
	menu.scenario = scenario
	menu._rebuild()
	menu.visible = true


func _on_team_confirmed(character_id: String, vehicle_id: String, scenario_name: String) -> void:
	character = character_id
	vehicle = vehicle_id
	scenario = scenario_name
	menu.visible = false
	_new_combat()


func _switch_scenario() -> void:
	scenario = "foot" if scenario == "rail" else "rail"
	_new_combat()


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
	combat.noted.connect(_on_noted)
	hud.combat = combat
	stage.set_scenario(scenario)
	combat.start(0, scenario, character, vehicle)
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
	if scenario == "rail":
		stage.scroll += scroll_speed * delta * 0.045
	stage.speed_visual = speed_visual
	hud.speed_visual = speed_visual
	hud.cart_anchor = cart_anchor()
	hud.enemy_anchor = enemy_anchor()


## Punti sullo schermo sopra il giocatore e sopra il nemico.
func cart_anchor() -> Vector2:
	return stage.screen_position(stage.player_anchor()) * PIXEL_SCALE


func enemy_anchor() -> Vector2:
	var point := stage.screen_position(stage.enemy_anchor()) * PIXEL_SCALE
	# Nome e intenzione stanno sopra questo punto: non devono uscire dallo schermo.
	return Vector2(clampf(point.x, 140.0, 1140.0), maxf(point.y, 174.0))


# --- Stato → schermo -------------------------------------------------------

func _refresh() -> void:
	stage.segment = combat.current_segment()["name"]
	stage.player_block = combat.player_block
	stage.enemy_block = combat.enemy_block
	stage.enemy_attacking = combat.current_intent()["type"] == "attack"
	end_turn_button.disabled = combat.finished
	_rebuild_hand(deal_next_refresh)
	deal_next_refresh = false
	_rebuild_summons()
	_rebuild_objects()


## Creature in campo o pezzi montati: una targa ciascuno, a sinistra.
## Con l'oggetto di Junking in corsa la targa si preme per attivare il pezzo.
func _rebuild_summons() -> void:
	for child in summon_layer.get_children():
		child.queue_free()
	for i in combat.summons.size():
		var summon: Dictionary = combat.summons[i]
		var active := combat.can_activate_summon(i)
		var text := "%s  %d" % [str(summon["name"]).to_upper(), summon["charges"]]
		if not combat.use_speed:
			text = "%s  %d/%d" % [str(summon["name"]).to_upper(), summon["hp"], summon["max_hp"]]
		var button := UI.make_button(text, 22, active)
		if combat.intent_target == int(summon["uid"]):
			UI.style_button(button, true, UI.CORAL, false)
		button.position = Vector2(20, 152 + i * 44)
		button.size = Vector2(214, 38)
		button.disabled = not active
		var lines: Array[String] = ["Ogni turno:"]
		lines.append_array(CardDB.effect_lines(summon["effects"]))
		if combat.use_speed:
			lines.append("Cariche rimaste: %d" % summon["charges"])
			if active:
				lines.append("Premi: spendi %d energia per attivarlo ora." % Config.JUNKING_ACTIVATE_COST)
		elif combat.intent_target == int(summon["uid"]):
			lines.append("Il nemico sta per colpirlo.")
		button.tooltip_text = "\n".join(lines)
		button.pressed.connect(_on_summon_pressed.bind(i))
		summon_layer.add_child(button)


func _on_summon_pressed(index: int) -> void:
	if combat.activate_summon(index):
		stage.play_swing()


## Oggetti di partenza del personaggio e del mezzo: il testo completo si legge
## passandoci sopra.
func _rebuild_objects() -> void:
	for child in object_layer.get_children():
		child.queue_free()
	var ids := [character, vehicle]
	for i in ids.size():
		var unit := Roster.get_unit(ids[i])
		var button := UI.make_button(str(unit["name"]).to_upper(), 20, false)
		button.position = Vector2(1070, 538 + i * 36)
		button.size = Vector2(190, 32)
		button.tooltip_text = "Oggetto di partenza di %s\n%s" % [unit["name"], unit["object"][scenario]]
		object_layer.add_child(button)


func _rebuild_hand(deal: bool) -> void:
	for view in card_views:
		view.queue_free()
	card_views.clear()
	var count := combat.hand.size()
	var spacing := minf(146.0, 600.0 / maxf(1.0, count - 1.0))
	for i in count:
		var view := CardView.new()
		hand_layer.add_child(view)
		var card: Dictionary = combat.hand[i]
		view.setup(card["id"], scenario, combat.can_play(i), combat.card_cost(card))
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
	var face := CardDB.face(id, scenario)
	if face.get("consume", false):
		_float_text(Vector2(640, 420), "Consumata", UI.CORAL, 20)
	if face.has("summon"):
		_float_text(Vector2(127, 120), "Evocato" if scenario == "foot" else "Montato", UI.YELLOW, 20)
	for effect: Dictionary in face["effects"]:
		match effect["type"]:
			"damage", "damage_per_consumed", "block_to_damage":
				stage.play_swing()
			"speed":
				var amount: int = effect["amount"]
				_float_text(Vector2(150, 440), "%s%d velocità" % ["+" if amount >= 0 else "", amount],
					Color(0.3, 0.95, 0.7) if amount >= 0 else Color(1.0, 0.55, 0.25), 20)
			"block":
				_float_text(cart_anchor() + Vector2(150, 60), "+scudo", Color(0.45, 0.8, 1.0), 20)


func _on_enemy_hit(amount: int, absorbed: int) -> void:
	stage.play_enemy_hit()
	stage.shake = maxf(stage.shake, 0.5)
	var where := enemy_anchor() + Vector2(randf_range(-90, 10), 70 + randf_range(-20, 20))
	if amount > 0:
		_float_text(where, "-%d" % amount, Color(1.0, 0.85, 0.3), 34)
	elif absorbed > 0:
		_float_text(where, "Bloccato", Color(0.45, 0.8, 1.0), 22)


func _on_enemy_acted(intent: Dictionary) -> void:
	if intent["type"] == "attack":
		stage.play_lunge()
	else:
		_float_text(enemy_anchor() + Vector2(-40, 40), "+%d scudo" % intent["amount"], Color(0.45, 0.8, 1.0), 22)


func _on_player_hit(lost_hp: int, kind: String, speed_loss: int) -> void:
	var where := cart_anchor() + Vector2(0, 50)
	if lost_hp > 0:
		stage.play_player_hit()
		stage.shake = maxf(stage.shake, 1.0 if kind == "attack" else 0.7)
		var label := "-%d" % lost_hp if kind == "attack" else "-%d troppo veloce!" % lost_hp
		_float_text(where, label, Color(1.0, 0.35, 0.25), 34 if kind == "attack" else 24)
	elif kind == "attack":
		_float_text(where, "Bloccato", Color(0.45, 0.8, 1.0), 24)
	if speed_loss > 0:
		_float_text(Vector2(150, 440), "-%d velocità" % speed_loss, Color(1.0, 0.55, 0.25), 20)


func _on_noted(text: String, side: String) -> void:
	if side == "enemy":
		_float_text(enemy_anchor() + Vector2(0, 110), text, UI.CORAL, 20)
	else:
		_float_text(cart_anchor() + Vector2(0, 100), text, UI.SHIELD, 20)


func _on_ended(victory: bool) -> void:
	stage.enemy_dead = victory
	stage.player_dead = not victory
	overlay_title.text = "VITTORIA" if victory else "SCONFITTA"
	overlay_title.add_theme_color_override("font_color",
		UI.YELLOW if victory else UI.CORAL)
	overlay.modulate.a = 0.0
	overlay.visible = true
	create_tween().tween_property(overlay, "modulate:a", 1.0, 0.6).set_delay(1.0)


func _on_logged(_text: String) -> void:
	pass


func _float_text(where: Vector2, text: String, color: Color, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", UI.title())
	label.add_theme_font_size_override("font_size", font_size + 10)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", UI.NAVY)
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(label)
	label.position = where - Vector2(label.get_minimum_size().x / 2.0, 0)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 70.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.6)
	tween.chain().tween_callback(label.queue_free)
