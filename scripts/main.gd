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
const PlateButton := preload("res://scripts/plate_button.gd")

const HAND_CENTER_X := 250.0
const HAND_TOP := 184.0
const DECK_POS := Vector2(20, 280)

var combat: Combat
var speed_visual := 0.0
var deal_next_refresh := false
var scenario := "rail"
## Quando lo scontro è avviato dalla mappa: niente pulsanti di prova, e alla
## fine si avvisa chi l'ha avviato invece di ricominciare.
var embedded := false
var start_hp := -1
signal combat_finished(victory: bool, player_hp: int)

var stage: Stage3D
var hud: HudView
var hand_layer: Control
var fx_layer: Control
var end_turn_button: PlateButton
var overlay: Control
var overlay_title: Label
var card_views: Array[CardView] = []


func _ready() -> void:
	_build()
	if embedded:
		for child in get_children():
			if child is PlateButton and child != end_turn_button:
				child.visible = false
	_new_combat()


func _build() -> void:
	# La scena 3D è resa alla stessa risoluzione di tutto il resto: un pixel
	# della scena è un pixel delle scritte e delle carte.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(UI.SCREEN)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	stage = Stage3D.new()
	viewport.add_child(stage)
	var screen := TextureRect.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.size = UI.SCREEN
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

	end_turn_button = PlateButton.make("FINE TURNO")
	end_turn_button.position = Vector2(400, 242)
	end_turn_button.size = Vector2(74, 21)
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
	overlay_title.position = Vector2(0, 96)
	overlay_title.size = Vector2(480, 40)
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_override("font", UI.medium())
	overlay_title.add_theme_font_size_override("font_size", UI.HUGE)
	overlay_title.add_theme_color_override("font_outline_color", UI.NAVY)
	overlay_title.add_theme_constant_override("outline_size", 4)
	overlay.add_child(overlay_title)
	var again: PlateButton = PlateButton.make("NUOVO SCONTRO")
	again.position = Vector2(184, 150)
	again.size = Vector2(112, 21)
	again.pressed.connect(_new_combat)
	overlay.add_child(again)
	var other: PlateButton = PlateButton.make("CAMBIA SCENARIO")
	other.position = Vector2(184, 176)
	other.size = Vector2(112, 21)
	other.pressed.connect(_switch_scenario)
	overlay.add_child(other)

	var switch: PlateButton = PlateButton.make("CAMBIA SCENARIO", UI.SMALL)
	switch.position = Vector2(397, 6)
	switch.size = Vector2(77, 13)
	switch.pressed.connect(_switch_scenario)
	add_child(switch)
	move_child(switch, overlay.get_index())
	# Solo se è presente un pacchetto esterno di prova (cartella Assets/).
	if stage.variant_count() > 1:
		var who: PlateButton = PlateButton.make("CAMBIA LAVORATORE", UI.SMALL)
		who.position = Vector2(397, 22)
		who.size = Vector2(77, 13)
		who.pressed.connect(func() -> void:
			stage.player_variant = (stage.player_variant + 1) % stage.variant_count()
			scenario = "foot"
			_new_combat())
		add_child(who)
		move_child(who, overlay.get_index())


func _switch_scenario() -> void:
	scenario = "foot" if scenario == "rail" else "rail"
	_new_combat()


func _new_combat() -> void:
	overlay.visible = false
	combat = Combat.new()
	combat.rng.randomize()
	if OS.has_environment("FFF_SEED"):
		combat.rng.seed = int(OS.get_environment("FFF_SEED"))
	combat.logged.connect(_on_logged)
	combat.changed.connect(_refresh)
	combat.turn_started.connect(func(_turn: int) -> void: deal_next_refresh = true)
	combat.card_played.connect(_on_card_played)
	combat.enemy_hit.connect(_on_enemy_hit)
	combat.enemy_acted.connect(_on_enemy_acted)
	combat.player_hit.connect(_on_player_hit)
	combat.ended.connect(_on_ended)
	hud.combat = combat
	stage.set_scenario(scenario)
	combat.start(0, scenario, start_hp)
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
	return stage.screen_position(stage.player_anchor())


func enemy_anchor() -> Vector2:
	var point := stage.screen_position(stage.enemy_anchor())
	# Nome e intenzione stanno sopra questo punto: non devono uscire dallo schermo.
	return Vector2(clampf(point.x, 52.0, 428.0), maxf(point.y, 62.0))


# --- Stato → schermo -------------------------------------------------------

func _refresh() -> void:
	stage.segment = combat.current_segment()["name"]
	stage.player_block = combat.player_block
	stage.enemy_block = combat.enemy_block
	stage.enemy_attacking = combat.current_intent()["type"] == "attack"
	end_turn_button.disabled = combat.finished
	_rebuild_hand(deal_next_refresh)
	deal_next_refresh = false


func _rebuild_hand(deal: bool) -> void:
	for view in card_views:
		view.queue_free()
	card_views.clear()
	var count := combat.hand.size()
	var spacing := minf(56.0, 230.0 / maxf(1.0, count - 1.0))
	for i in count:
		var view := CardView.new()
		hand_layer.add_child(view)
		view.setup(combat.hand[i], combat.can_play(i))
		view.chosen.connect(_on_card_chosen)
		var offset := i - (count - 1) / 2.0
		# Niente rotazioni: a questa risoluzione una carta storta si sgrana.
		var target := Vector2(roundf(HAND_CENTER_X + offset * spacing - CardView.SIZE.x / 2.0), HAND_TOP + roundf(absf(offset)))
		view.rest_position = target
		if deal:
			view.position = DECK_POS
			view.moving = true
			var tween := view.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(view, "position", target, 0.35).set_delay(i * 0.06)
			tween.tween_callback(func() -> void: view.moving = false)
		else:
			view.position = target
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
		view.moving = true
		view.reparent(fx_layer)
		var tween := view.create_tween().set_parallel()
		tween.tween_property(view, "position", Vector2(209, 84), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(view, "modulate:a", 0.0, 0.3).set_delay(0.25)
		tween.chain().tween_callback(view.queue_free)
	var card := CardDB.get_card(id)
	for effect: Dictionary in card["effects"]:
		match effect["type"]:
			"damage":
				stage.play_swing()
			"speed":
				_float_text(Vector2(55, 176), "+%d velocità" % effect["amount"], Color(0.3, 0.95, 0.7), false)
			"block":
				_float_text(cart_anchor() + Vector2(50, 22), "+blocco", Color(0.45, 0.8, 1.0), false)


func _on_enemy_hit(amount: int, absorbed: int) -> void:
	stage.play_enemy_hit()
	stage.shake = maxf(stage.shake, 0.5)
	var where := enemy_anchor() + Vector2(randf_range(-30, 6), 26 + randf_range(-6, 6))
	if amount > 0:
		_float_text(where, "-%d" % amount, Color(1.0, 0.85, 0.3), true)
	elif absorbed > 0:
		_float_text(where, "BLOCCATO", Color(0.45, 0.8, 1.0), false)


func _on_enemy_acted(intent: Dictionary) -> void:
	if intent["type"] == "attack":
		stage.play_lunge()
	else:
		_float_text(enemy_anchor() + Vector2(-14, 16), "+%d blocco" % intent["amount"], Color(0.45, 0.8, 1.0), false)


func _on_player_hit(lost_hp: int, kind: String, speed_loss: int) -> void:
	var where := cart_anchor() + Vector2(0, 18)
	if lost_hp > 0:
		stage.play_player_hit()
		stage.shake = maxf(stage.shake, 1.0 if kind == "attack" else 0.7)
		var label := "-%d" % lost_hp if kind == "attack" else "-%d troppo veloce!" % lost_hp
		_float_text(where, label, Color(1.0, 0.35, 0.25), kind == "attack")
	elif kind == "attack":
		_float_text(where, "BLOCCATO", Color(0.45, 0.8, 1.0), false)
	if speed_loss > 0:
		_float_text(Vector2(55, 176), "-%d velocità" % speed_loss, Color(1.0, 0.55, 0.25), false)


func _on_ended(victory: bool) -> void:
	stage.enemy_dead = victory
	stage.player_dead = not victory
	overlay_title.text = "VITTORIA" if victory else "SCONFITTA"
	overlay_title.add_theme_color_override("font_color",
		UI.YELLOW if victory else UI.CORAL)
	overlay.modulate.a = 0.0
	overlay.visible = true
	if embedded:
		for child in overlay.get_children():
			if child is PlateButton:
				child.visible = false
		get_tree().create_timer(2.6).timeout.connect(func() -> void:
			combat_finished.emit(victory, combat.player_hp))
	create_tween().tween_property(overlay, "modulate:a", 1.0, 0.6).set_delay(1.0)


func _on_logged(_text: String) -> void:
	pass


## Scritta che sale e svanisce. "big" per i danni, il resto più piccolo.
func _float_text(where: Vector2, text: String, color: Color, big: bool) -> void:
	var label := Label.new()
	label.text = text.to_upper()
	label.add_theme_font_override("font", UI.medium() if big else UI.small())
	label.add_theme_font_size_override("font_size", UI.MEDIUM if big else UI.SMALL)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", UI.NAVY)
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(label)
	label.position = (where - Vector2(label.get_minimum_size().x / 2.0, 0)).round()
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 22.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.6)
	tween.chain().tween_callback(label.queue_free)
