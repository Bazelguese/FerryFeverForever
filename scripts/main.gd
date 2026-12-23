extends Control
## Schermata di scontro: mette insieme la scena (miniera, carrello, nemico),
## le scritte e la mano di carte. Le regole stanno in combat.gd.

const Combat := preload("res://scripts/combat.gd")
const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")
const Stage3D := preload("res://scripts/stage3d.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const Palette := preload("res://scripts/palette.gd")
const UI := preload("res://scripts/ui.gd")
const HudView := preload("res://scripts/hud_view.gd")
const Motion := preload("res://scripts/motion.gd")
const CardView := preload("res://scripts/card_view.gd")
const PlateButton := preload("res://scripts/plate_button.gd")
const LineButton := preload("res://scripts/line_button.gd")
const Showcase := preload("res://scripts/showcase3d.gd")
const PileView := preload("res://scripts/pile_view.gd")
const Sound := preload("res://scripts/sound.gd")

## Icone segnaposto delle reliquie di partenza, una per personaggio o mezzo.
const RELIC_ICONS := {
	"junkiddo": ["....xx....", "...xoox...", "...xoox...", "..xxxxxx..", "..x.xx.x..", "..x.xx.x..", "..xxxxxx..", "....xx....", "....xx....", "....x....."],
	"junking": ["..........", "x...xx...x", "xx.xoox.xx", "xxxxxxxxxx", "xoxxooxxox", "xxxxxxxxxx", ".xxxxxxxx.", "..........", ".xxxxxxxx.", ".........."],
	"atsniffer42b": ["xxxxxxxxxx", "xooxxxxxxx", "xoxxxxxxxx", "xxxxxxxxxx", "xxxxxxxxxx", ".xxxxxxxx.", ".xxxxxxxx.", "..xxxxxx..", "...xxxx...", "....xx...."],
	"turbodiesel69": ["......x...", ".....xx...", "....xxx.x.", "...xxoxxx.", "..xxooxxx.", "..xxoooxx.", "..xoooxx..", "..xxooxx..", "...xxxx...", ".........."],
	"_": ["..xxxxxx..", ".xxxxxxxx.", "xxxxooxxxx", "xxxoxxoxxx", "xxxxxoxxxx", "xxxxoxxxxx", "xxxxxxxxxx", "xxxxoxxxxx", ".xxxxxxxx.", "..xxxxxx.."],
}
## Mucchio di carte, mucchio rovesciato, carta barrata.
const PILE_ICONS := [
	["..xxxxx", "..x...x", "xxxxx.x", "x...x.x", "x...x.x", "x...xxx", "x...x..", "xxxxx.."],
	["xxxxx..", "x...x..", "x...xxx", "x...x.x", "x...x.x", "xxxxx.x", "..x...x", "..xxxxx"],
	["xxxxxxx", "xx...xx", "x.x.x.x", "x..x..x", "x..x..x", "x.x.x.x", "xx...xx", "xxxxxxx"],
]
const PILE_HELP := ["Le carte ancora da pescare.", "Le carte già giocate o scartate: tornano nel mazzo quando finisce.",
	"Le carte consumate: fuori gioco fino a fine scontro."]
const PixelLabel := preload("res://scripts/pixel_label.gd")
const Roster := preload("res://scripts/roster.gd")
const SelectMenu := preload("res://scripts/select_menu.gd")
const InfoBox := preload("res://scripts/info_box.gd")
const WorkshopData := preload("res://scripts/workshop_data.gd")

const HAND_CENTER_X := 240.0
const HAND_TOP := 203.0
const SCENE_SHIFT := Vector2.ZERO
const DECK_POS := Vector2(410, 280)

var combat: Combat
var speed_visual := 0.0
var deal_next_refresh := false
var scenario := "rail"
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE
## Quando lo scontro è avviato dalla mappa: niente pulsanti di prova, e alla
## fine si avvisa chi l'ha avviato invece di ricominciare.
var embedded := false
var start_hp := -1
## Dalla discesa: mazzo attuale e potenziamenti del mezzo (vedi run.gd).
var run_deck: Array = []
var bonus_speed := 0
var bonus_max_hp := 0
var bonus_impact := 0
## Nome della scenografia dell'officina da usare ("" = scena di partenza).
var scene_set := ""
## Lo scontro (Config.ENCOUNTERS): "" = quello di partenza del tipo.
var encounter := ""
signal combat_finished(victory: bool, player_hp: int)

var stage: Stage3D
var screen: Sprite2D
var hud: HudView
var menu: SelectMenu
var info: InfoBox
var summon_layer: Control
var object_layer: Control
var hand_layer: Control
var fx_layer: Control
var end_turn_button: PlateButton
var pile_buttons: Array[PlateButton] = []
var relic_buttons: Array[PlateButton] = []
var relic_toggle: PlateButton
var pile_view: PileView
var overlay: Control
var overlay_title: PixelLabel
var card_views: Array[CardView] = []
var _art_views: Array[SubViewport] = []
## Carta scelta col clic, in attesa che si scelga il nemico (-1: nessuna).
var _picking := -1
## Il nemico su cui va la carta che si sta giocando (per l'animazione).
var _played_target := -1
## Turno dei nemici: ognuno agisce un po' dopo l'altro. Tutto quello che
## succede durante l'azione di un nemico aspetta il suo turno (_beat secondi).
var _enemy_phase := false
var _acted := 0
var _beat := 0.0
## Quanto aspetta un nemico dopo l'altro.
const ENEMY_BEAT := 0.6


func _ready() -> void:
	_build()
	_build_art()
	if embedded:
		for child in get_children():
			if child is PlateButton and child != end_turn_button and not pile_buttons.has(child):
				child.visible = false
		_new_combat()
	else:
		# Avviato da solo, per prova: prima si sceglie la squadra.
		_show_menu()


func _build() -> void:
	# La scena 3D è resa alla stessa risoluzione di tutto il resto: un pixel
	# della scena è un pixel delle scritte e delle carte.
	var viewport := SubViewport.new()
	viewport.size = Stage3D.RENDER_SIZE
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	stage = Stage3D.new()
	# La scena si aggiorna prima di questa schermata: così lo spostamento
	# dell'immagine e lo scatto della telecamera cadono nello stesso fotogramma.
	stage.process_priority = -10
	viewport.add_child(stage)
	# Uno sprite e non un riquadro dell'interfaccia: i riquadri vengono
	# riportati al pixel intero, e qui serve proprio la frazione.
	screen = Sprite2D.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.centered = false
	screen.position = -Stage3D.MARGIN + SCENE_SHIFT
	var post := ShaderMaterial.new()
	post.shader = POST
	Palette.apply(post)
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

	end_turn_button = LineButton.create("FINE TURNO")
	# Il tasto vero è invisibile: sta sopra quello 3D della plancia, che è
	# ciò che si vede (vedi hud3d_board.gd).
	hud.build_objects()
	add_child(hud.lip)
	var key_rect := hud.board_key_rect()
	end_turn_button.position = key_rect.position
	end_turn_button.size = key_rect.size
	end_turn_button.modulate.a = 0.0
	end_turn_button.sound = "end_turn"
	end_turn_button.pressed.connect(_end_turn)
	add_child(end_turn_button)
	_build_piles()

	fx_layer = Control.new()
	fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
	pile_view = PileView.new()
	add_child(pile_view)
	info = InfoBox.new()
	info.visible = false
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(info)

	# Schermata di fine scontro.
	overlay = ColorRect.new()
	(overlay as ColorRect).color = Color(0.02, 0.02, 0.04, 0.72)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	add_child(overlay)
	overlay_title = PixelLabel.make("", UI.AMBER, UI.MONO_BIG)
	overlay_title.position = Vector2(240, 104)
	overlay.add_child(overlay_title)
	var again: PlateButton = LineButton.create("NUOVO SCONTRO")
	again.position = Vector2(184, 150)
	again.size = Vector2(112, 21)
	again.pressed.connect(_new_combat)
	overlay.add_child(again)
	var other: PlateButton = LineButton.create("CAMBIA SCENARIO")
	other.position = Vector2(184, 176)
	other.size = Vector2(112, 21)
	other.pressed.connect(_switch_scenario)
	overlay.add_child(other)
	var team: PlateButton = LineButton.create("SCEGLI SQUADRA")
	team.position = Vector2(184, 202)
	team.size = Vector2(112, 21)
	team.pressed.connect(_show_menu)
	overlay.add_child(team)

	# Pulsanti di prova, nella barra in alto.
	var switch: PlateButton = LineButton.create("SCENARIO", UI.SMALL)
	switch.position = Vector2(382, 4)
	switch.size = Vector2(44, 12)
	switch.pressed.connect(_switch_scenario)
	add_child(switch)
	move_child(switch, overlay.get_index())
	var pick: PlateButton = LineButton.create("SQUADRA", UI.SMALL)
	pick.position = Vector2(430, 4)
	pick.size = Vector2(44, 12)
	pick.pressed.connect(_show_menu)
	add_child(pick)
	move_child(pick, overlay.get_index())
	# Solo se è presente un pacchetto esterno di prova (cartella Assets/).
	if stage.variant_count() > 1:
		var who: PlateButton = LineButton.create("CAMBIA LAVORATORE", UI.SMALL)
		who.position = Vector2(397, 17)
		who.size = Vector2(77, 12)
		who.pressed.connect(func() -> void:
			stage.player_variant = (stage.player_variant + 1) % stage.variant_count()
			scenario = "foot"
			_new_combat())
		add_child(who)
		move_child(who, overlay.get_index())


## Illustrazioni segnaposto delle carte: il modello di chi le porta, ripreso
## una volta sola da una piccola vetrina fuori schermo e poi tenuto fermo.
func _build_art() -> void:
	var ids: Array = Roster.CHARACTERS.keys()
	ids.append_array(Roster.VEHICLES.keys())
	for id: String in ids:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(96, 80)
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var show := Showcase.new()
		show.pixel_height = 80.0
		show.unit_id = id
		viewport.add_child(show)
		_art_views.append(viewport)
		CardView.art[id] = viewport.get_texture()
	# Il modello cade sulla pedana nei primi istanti: si aspetta che sia fermo.
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		for viewport in _art_views:
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			viewport.get_child(0).process_mode = Node.PROCESS_MODE_DISABLED)


func _show_menu() -> void:
	if menu == null:
		menu = SelectMenu.new()
		menu.confirmed.connect(_on_team_confirmed)
		add_child(menu)
	menu.character = character
	menu.vehicle = vehicle
	menu.scenario = scenario
	menu.rebuild()
	menu.visible = true
	Sound.ambience("menu")


func _on_team_confirmed(character_id: String, vehicle_id: String, scenario_name: String) -> void:
	character = character_id
	vehicle = vehicle_id
	scenario = scenario_name
	menu.visible = false
	_new_combat()


## Mucchi e fine turno entrano dal basso a inizio scontro ed escono alla fine,
## insieme al resto dell'interfaccia.
func _slide_board(enter: bool) -> void:
	var controls: Array[Control] = [end_turn_button]
	controls.append_array(pile_buttons)
	for control in controls:
		var home: Vector2 = control.get_meta("home", control.position)
		control.set_meta("home", home)
		if enter:
			control.position = home + Vector2(0, 60)
			Motion.fly(control, home, 0.45)
		else:
			Motion.fly(control, home + Vector2(0, 60), 0.35, 0.7, false)


func _switch_scenario() -> void:
	scenario = "foot" if scenario == "rail" else "rail"
	_new_combat()


func _new_combat() -> void:
	overlay.visible = false
	_slide_board(true)
	combat = Combat.new()
	combat.rng.randomize()
	if OS.has_environment("FFF_SEED"):
		combat.rng.seed = int(OS.get_environment("FFF_SEED"))
	combat.logged.connect(_on_logged)
	combat.changed.connect(_refresh)
	combat.turn_started.connect(_on_turn_started)
	combat.card_played.connect(_on_card_played)
	combat.enemy_hit.connect(_on_enemy_hit)
	combat.enemy_acted.connect(_on_enemy_acted)
	combat.enemy_died.connect(_on_enemy_died)
	combat.enemy_jumped.connect(_on_enemy_jumped)
	combat.player_hit.connect(_on_player_hit)
	combat.ended.connect(_on_ended)
	combat.noted.connect(_on_noted)
	_picking = -1
	_enemy_phase = false
	_acted = 0
	_beat = 0.0
	stage.set_team(character, vehicle)
	stage.set_scenario(scenario)
	# I modelli dei nemici di questo scontro, uno per nemico.
	var models: Array = []
	var scales: Array = []
	var plan: Dictionary = Config.ENCOUNTERS[scenario].get(encounter, Config.ENCOUNTERS[scenario][Config.DEFAULT_ENCOUNTER[scenario]])
	for spec: Dictionary in plan["enemies"]:
		models.append(Config.ENEMY_TYPES[spec["type"]]["model"])
		scales.append(Config.ENEMY_TYPES[spec["type"]].get("scale", 1.0))
	stage.set_enemies(models, scales)
	var set_data := WorkshopData.load_set(scene_set) if scene_set != "" else {}
	# Una scenografia vale solo per il tipo di scontro per cui è fatta.
	stage.apply_set(set_data if str(set_data.get("base", scenario)) == scenario else {})
	# La telecamera si sposta fra le inquadrature della scenografia in uso.
	stage.restart_tour()
	if scenario == "foot":
		# Arriva a piedi dal mezzo, appena la scena compare.
		stage.play_walk_in(0.35)
	Sound.ambience(scenario)
	Sound.play("fight")
	combat.run_deck = run_deck
	combat.bonus_max_hp = bonus_max_hp
	combat.bonus_impact = bonus_impact
	hud.combat = combat
	combat.start(bonus_speed, scenario, character, vehicle, start_hp, encounter)
	# Inizio scontro: il nome di chi hai davanti.
	hud.announce("CONTRO " + combat.encounter_name.to_upper(), UI.RED, 1.6)


func _process(delta: float) -> void:
	if combat == null:
		return
	if info.visible and _info_owner != null and not is_instance_valid(_info_owner):
		info.visible = false
	# La plancia 3D mostra lo stato dei pulsanti veri, che sono invisibili.
	if hud.board != null:
		hud.board.key_hover = end_turn_button._hover
		hud.board.key_down = end_turn_button._down
		hud.board.key_off = end_turn_button.disabled
		hud.board.pile_hover = -1
		for i in pile_buttons.size():
			if pile_buttons[i]._hover:
				hud.board.pile_hover = i
		hud.top.relic_hover = -1
		hud.top.relic_box_hover = is_instance_valid(relic_toggle) and relic_toggle._hover
		for i in relic_buttons.size():
			if is_instance_valid(relic_buttons[i]) and relic_buttons[i]._hover:
				hud.top.relic_hover = i
		# Le spie del ripiano seguono le carte in mano.
		var slots := []
		hud.board.card_hover = -1
		for view in card_views:
			if is_instance_valid(view) and view.in_hand and not view.dropped:
				if view.hovered or view.dragging:
					hud.board.card_hover = slots.size()
				slots.append(view.rest_position.x + CardView.SIZE.x / 2.0)
		hud.board.card_slots = slots
	var target_speed := float(combat.speed)
	speed_visual = lerpf(speed_visual, target_speed, minf(1.0, delta * 3.0))
	var scroll_speed := 150.0 + speed_visual * 110.0
	if combat.finished and not combat.victory:
		scroll_speed = 0.0
	if scenario == "rail":
		var advance := scroll_speed * delta * 0.045
		stage.scroll += advance
		Sound.roll(advance, speed_visual)
	stage.speed_visual = speed_visual
	hud.speed_visual = speed_visual
	# L'immagine della scena segue la frazione di pixel che la telecamera,
	# muovendosi a scatti, non può rappresentare.
	screen.position = -Stage3D.MARGIN + SCENE_SHIFT + stage.pixel_offset
	(screen.material as ShaderMaterial).set_shader_parameter("cell", stage.snap_cell)
	hud.cart_anchor = cart_anchor()
	_update_enemy_anchors()
	_update_targeting()


## Punti sullo schermo sopra il giocatore e sopra il nemico.
func cart_anchor() -> Vector2:
	var point := stage.screen_position(stage.player_anchor()).round() + SCENE_SHIFT
	# In corsa a sinistra c'è il percorso: la barra della vita gli sta accanto.
	# In corsa il mezzo si sposta lungo i binari: la barra della vita resta
	# fuori dal pannello a sinistra e dalla fascia del percorso in alto.
	if scenario == "rail":
		point.x = clampf(point.x, HudView.ROUTE.end.x + HudView.BAR_W / 2.0 + 6.0, 428.0)
		point.y = maxf(point.y, 44.0)
	return point


## Punto sopra un nemico, dove stanno le sue scritte.
func enemy_anchor(index: int) -> Vector2:
	if index >= 0 and index < hud.enemy_anchors.size():
		return hud.enemy_anchors[index]
	return Vector2(340, 90)


## Il primo nemico ancora in piedi: dove vanno gli effetti senza bersaglio.
func _first_enemy() -> int:
	var alive := combat.alive_enemies()
	return alive[0] if not alive.is_empty() else 0


## Dove stanno le scritte di ogni nemico, e il riquadro dove lo si sceglie.
## Le scritte di due nemici vicini non si coprono: quella più in basso
## scende sotto l'altra.
func _update_enemy_anchors() -> void:
	var n := combat.enemies.size()
	var points: Array[Vector2] = []
	var rects: Array[Rect2] = []
	var group := n > 1
	for i in n:
		var top := stage.screen_position(stage.enemy_anchor(i)).round() + SCENE_SHIFT
		# Sopra questo punto c'è l'intenzione, che non deve finire sul pannello del percorso.
		points.append(Vector2(clampf(top.x, 52.0, 428.0), maxf(top.y, 64.0)))
		# Il riquadro dove lo si sceglie: l'ingombro del modello a schermo, dai
		# piedi alla testa, più la barra della vita.
		var ground := stage.enemy_ground(i)
		var half := stage.enemy_length(i) / 2.0
		var box := Rect2(top, Vector2.ZERO)
		for corner: Vector3 in [Vector3(-half, 0, -0.7), Vector3(half, 0, -0.7), Vector3(-half, 0, 0.7), Vector3(half, 0, 0.7)]:
			box = box.expand(stage.screen_position(ground + corner).round() + SCENE_SHIFT)
		rects.append(box.grow(3.0))
	# Dall'alto in basso: chi si sovrappone a una scritta già messa (o alla tua
	# vita) scende sotto di lei. Il blocco di un nemico va dalla mossa da
	# pilota, sopra, alla prima riga di stati, sotto.
	var bar := HudView.GROUP_BAR_W if group else HudView.BAR_W
	var mine := cart_anchor()
	# La tua barra della vita, col numero accanto.
	var taken: Array[Rect2] = [Rect2(mine.x - HudView.BAR_W / 2.0 - 1.0, mine.y - 1.0, HudView.BAR_W + 32.0, 5.0)]
	var order: Array = range(n)
	order.sort_custom(func(a: int, b: int) -> bool: return points[a].y < points[b].y)
	for i: int in order:
		if not combat.is_alive(i):
			continue
		var block := Rect2(points[i].x - bar / 2.0 - 4.0, points[i].y - 34.0, bar + 40.0, 48.0)
		for other in taken:
			if block.intersects(other):
				block.position.y = other.end.y + 1.0
		points[i].y = block.position.y + 34.0
		taken.append(block)
	for i in n:
		# Anche la barra della vita, ovunque sia finita, sceglie quel nemico.
		rects[i] = rects[i].merge(Rect2(points[i] - Vector2(24, 12), Vector2(48, 18)))
	hud.enemy_anchors = points
	hud.enemy_rects = rects


## Il nemico sotto il puntatore, fra quelli che quella carta può colpire.
func _enemy_at(where: Vector2, hand_index: int) -> int:
	var best := -1
	var best_distance := INF
	for i in combat.alive_enemies():
		if hand_index >= 0 and not combat.can_target(hand_index, i):
			continue
		var on_body := i < hud.enemy_rects.size() and hud.enemy_rects[i].has_point(where)
		var on_info := hand_index < 0 and i < hud.enemy_info_rects.size() and hud.enemy_info_rects[i].has_point(where)
		if not (on_body or on_info):
			continue
		var distance := hud.enemy_rects[i].get_center().distance_to(where)
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## Mentre si sceglie un bersaglio (carta scelta col clic, o trascinata) i
## nemici che si possono colpire si accendono, e quello sotto il puntatore di più.
func _update_targeting() -> void:
	var index := _picking
	if index < 0:
		for i in card_views.size():
			if is_instance_valid(card_views[i]) and card_views[i].dragging:
				index = i
	if combat.finished or index < 0 or not combat.needs_target(index):
		hud.targeting = false
		# Fuori dalla scelta del bersaglio il puntatore sopra un nemico, o
		# sopra le sue informazioni, apre la sua scheda.
		hud.hover_target = -1 if (combat.finished or index >= 0) else _enemy_at(get_local_mouse_position(), -1)
		return
	hud.targeting = true
	var choices: Array[int] = []
	for i in combat.alive_enemies():
		if combat.can_target(index, i):
			choices.append(i)
	hud.target_choices = choices
	hud.hover_target = _enemy_at(get_local_mouse_position(), index)


## Il turno dei nemici: ognuno agisce un po' dopo l'altro (vedi _beat).
func _end_turn() -> void:
	_cancel_pick()
	_enemy_phase = true
	_acted = 0
	_beat = 0.0
	combat.end_turn()
	_enemy_phase = false
	_acted = 0
	_beat = 0.0


## Chiama "action" dopo il turno del nemico che sta agendo, più "extra".
func _later(extra: float, action: Callable) -> void:
	var wait := _beat + extra
	if wait <= 0.0:
		action.call()
	else:
		get_tree().create_timer(wait).timeout.connect(action)


# --- Stato → schermo -------------------------------------------------------

func _refresh() -> void:
	stage.segment = combat.current_segment()["name"]
	stage.limit = combat.current_segment()["limit"]
	stage.player_cell = combat.speed
	stage.player_lane = combat.player_lane
	stage.player_block = combat.player_block
	stage.player_turbo = combat.turbo
	stage.player_fault = combat.guasto
	for i in mini(combat.enemies.size(), stage.foes.size()):
		var e: Dictionary = combat.enemies[i]
		var foe: Dictionary = stage.foes[i]
		foe["size"] = int(e["size"])
		foe["wide"] = bool(e.get("wide", false))
		foe["block"] = int(e["block"])
		foe["attacking"] = combat.current_intent(i)["type"] == "attack"
		# Chi è a terra resta dov'era: è la scena a farlo cadere indietro.
		if combat.is_alive(i):
			foe["cell"] = int(e["speed"])
			foe["lane"] = int(e["lane"])
	hud.enemy_plans = combat.preview_enemies()
	end_turn_button.disabled = combat.finished
	var sizes := [combat.draw_pile.size(), combat.discard_pile.size(), combat.consumed_pile.size()]
	for i in pile_buttons.size():
		pile_buttons[i].text = str(sizes[i])
		pile_buttons[i].muted = sizes[i] == 0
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
		var targeted := false
		for e: Dictionary in combat.enemies:
			targeted = targeted or int(e["target"]) == int(summon["uid"])
		var text := "%s %d" % [str(summon["name"]).to_upper(), summon["charges"]]
		if not combat.use_speed:
			text = "%s %d/%d" % [str(summon["name"]).to_upper(), summon["hp"], summon["max_hp"]]
		var button: PlateButton = LineButton.create(text, UI.SMALL)
		button.muted = not active and not targeted
		button.disabled = not active
		if targeted:
			button.fill_color = UI.CORAL
			button.muted = false
			button.disabled = false
		button.position = Vector2(hud.summons_left(), hud.summons_top() + 10.0 + i * 13)
		button.size = Vector2(80, 12)
		var lines: Array[String] = ["Ogni turno:"]
		lines.append_array(CardDB.effect_lines(summon["effects"]))
		if active:
			lines.append("Premi: %d energia per attivarlo ora." % Config.JUNKING_ACTIVATE_COST)
		elif targeted:
			lines.append("Il nemico sta per colpirlo.")
		# Suona solo se il pezzo si attiva davvero (vedi _on_summon_pressed).
		button.sound = ""
		button.pressed.connect(_on_summon_pressed.bind(i))
		_attach_info(button, [{"title": str(summon["name"]).to_upper(), "lines": lines, "dim": false}])
		summon_layer.add_child(button)


func _on_summon_pressed(index: int) -> void:
	if combat.activate_summon(index):
		stage.play_swing()
		Sound.play("summon", 1.3)


## Oggetti di partenza del personaggio e del mezzo: il testo si legge
## passandoci sopra.
func _rebuild_objects() -> void:
	for child in object_layer.get_children():
		child.queue_free()
	relic_buttons.clear()
	var ids := [character, vehicle]
	# Le reliquie si vedono appese alla plafoniera 3D: i pulsanti veri sono
	# invisibili e stanno sopra le targhette.
	hud.build_objects()
	var icons := []
	for id: String in ids:
		icons.append(RELIC_ICONS.get(id, RELIC_ICONS["_"]))
	hud.top.set_relics(icons)
	for i in ids.size():
		var unit := Roster.get_unit(ids[i])
		var button: PlateButton = LineButton.create("", UI.SMALL)
		button.sound = ""
		var rect := hud.top_relic_rect(i)
		button.position = rect.position
		button.size = rect.size
		button.modulate.a = 0.0
		_attach_info(button, [{"title": "RELIQUIA DI " + str(unit["name"]).to_upper(),
			"lines": [unit["object"][scenario]], "dim": false}])
		button.visible = false
		object_layer.add_child(button)
		relic_buttons.append(button)
	# La targa RELIQUIE fa da tasto: le tira fuori e le ritira.
	hud.top.relics_open = false
	relic_toggle = LineButton.create("", UI.SMALL)
	var box := hud.top.relic_box_rect()
	relic_toggle.position = box.position
	relic_toggle.size = box.size
	relic_toggle.modulate.a = 0.0
	relic_toggle.pressed.connect(func() -> void:
		hud.top.relics_open = not hud.top.relics_open
		for relic in relic_buttons:
			relic.visible = hud.top.relics_open)
	object_layer.add_child(relic_toggle)


## I tre mucchi: mazzo, scarti, consumate. Il numero è quante carte ci sono;
## premendo si apre l'elenco.
func _build_piles() -> void:
	var names := ["MAZZO", "SCARTI", "CONSUMATE"]
	for i in 3:
		var button: PlateButton = LineButton.create("0", UI.SMALL)
		button.icon = PILE_ICONS[i]
		button.sound = "page"
		var pile_rect := hud.board_pile_rect(i)
		button.position = pile_rect.position
		button.modulate.a = 0.0
		button.size = pile_rect.size
		button.pressed.connect(_open_pile.bind(i))
		_attach_info(button, [{"title": names[i], "lines": [PILE_HELP[i]], "dim": false}])
		add_child(button)
		move_child(button, end_turn_button.get_index())
		pile_buttons.append(button)


func _open_pile(index: int) -> void:
	info.visible = false
	var piles: Array = [combat.draw_pile, combat.discard_pile, combat.consumed_pile]
	var notes := ["IN ORDINE ALFABETICO: L'ORDINE DI PESCA RESTA NASCOSTO. CLIC PER CHIUDERE.", "CLIC PER CHIUDERE.",
		"FUORI GIOCO FINO A FINE SCONTRO. CLIC PER CHIUDERE."]
	pile_view.open(["Mazzo", "Scarti", "Consumate"][index], piles[index], scenario, notes[index])


## Il riquadro informativo segue il puntatore: compare sopra il controllo.
var _info_owner: Control

func _attach_info(control: Control, sections: Array) -> void:
	# Il puntatore può trovarsi già sopra il controllo mentre lo scontro si sta
	# ancora costruendo, prima che il riquadro esista: allora non si mostra nulla.
	control.mouse_entered.connect(func() -> void:
		if info == null:
			return
		_info_owner = control
		info.show_sections(sections, Rect2(control.position, control.size)))
	control.mouse_exited.connect(func() -> void:
		if _info_owner == control and info != null:
			info.visible = false)


## La carta sotto il puntatore si alza: le vicine le fanno posto.
func _on_card_hover(view: Control, inside: bool) -> void:
	var index := card_views.find(view)
	for i in card_views.size():
		var other := card_views[i]
		if other == view or not is_instance_valid(other):
			continue
		other.nudge = 0.0
		if inside and index >= 0:
			other.nudge = (14.0 if i > index else -14.0) / maxf(1.0, absf(i - index))
		other.settle()


## La mano sta a ventaglio in fondo allo schermo: di ogni carta si vedono
## costo, illustrazione e nome; il resto esce quando la si alza.
func _rebuild_hand(deal: bool) -> void:
	if combat.finished:
		# A scontro finito la mano non si ricostruisce: la fa uscire _on_ended.
		return
	var wait := 0.0
	for view in card_views:
		if deal and is_instance_valid(view):
			# Turno nuovo: le carte rimaste vanno nel mucchio degli scarti.
			_send_to_pile(view, 1, wait)
			Sound.play("discard", 1.0, wait)
			wait += 0.04
		else:
			view.queue_free()
	card_views.clear()
	if wait > 0.0:
		wait += 0.12
	var count := combat.hand.size()
	var spacing := minf(44.0, 176.0 / maxf(1.0, count - 1.0))
	for i in count:
		var view := CardView.new()
		hand_layer.add_child(view)
		var card: Dictionary = combat.hand[i]
		view.in_hand = true
		view.setup(card["id"], scenario, combat.can_play(i), combat.card_cost(card))
		view.live = combat.live_lines(i)
		if i == _picking:
			view.selected = true
			view.z_index = 10
		view.chosen.connect(_on_card_chosen)
		view.hover_changed.connect(_on_card_hover)
		var offset := i - (count - 1) / 2.0
		# In fila sul ripiano, dritte: a inclinarle ci pensa la prospettiva.
		var target := Vector2(roundf(HAND_CENTER_X + offset * spacing - CardView.SIZE.x / 2.0), HAND_TOP)
		view.rest_position = target
		view.rest_rotation = 0.0
		if deal:
			# Ogni carta arriva dal mazzo, una dopo l'altra.
			view.position = _deck_pos()
			view.rotation = -0.9
			view.moving = true
			var delay := wait + i * 0.07
			Sound.play("deal", 1.0, delay)
			Motion.turn(view, view.rest_rotation, 0.38, delay)
			Motion.fly(view, target, 0.38, delay).tween_callback(func() -> void: view.moving = false)
		else:
			view.position = target
			view.rotation = view.rest_rotation
		card_views.append(view)


## Da dove partono le carte distribuite: dal mucchio del mazzo sul cruscotto.
func _deck_pos() -> Vector2:
	if pile_buttons.is_empty():
		return DECK_POS
	var button := pile_buttons[0]
	return button.position + button.size / 2.0 - CardView.SIZE / 2.0


## Una carta lascia la mano e finisce in uno dei mucchi (0 mazzo, 1 scarti,
## 2 consumate), che dà un colpetto quando la riceve.
func _send_to_pile(view: CardView, pile: int, delay: float) -> void:
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.moving = true
	view.z_index = 0
	view.reparent(fx_layer)
	var button := pile_buttons[pile]
	var target := button.position + button.size / 2.0 - CardView.SIZE / 2.0 + Vector2(0, 30)
	view.rotation = 0.0
	view.pivot_offset = CardView.SIZE / 2.0
	view.create_tween().tween_property(view, "scale", Vector2(0.45, 0.45), 0.22).set_delay(delay)
	Motion.fly(view, target, 0.22, delay, false).tween_callback(func() -> void:
		_bump(button)
		view.queue_free())


## Colpetto: l'elemento scende di due pixel e torna su.
func _bump(control: Control) -> void:
	var home: Vector2 = control.get_meta("home", control.position)
	control.set_meta("home", home)
	control.position = home + Vector2(0, 2)
	Motion.fly(control, home, 0.16)


## Una carta è stata scelta, col clic o trascinandola sulla scena. Se colpisce
## un nemico solo e ce n'è più d'uno: trascinata, vale il nemico su cui è stata
## lasciata (altrimenti torna in mano); col clic resta alzata finché non si
## clicca il nemico.
func _on_card_chosen(view: Control) -> void:
	var index := card_views.find(view)
	if index < 0:
		return
	if not combat.needs_target(index):
		_cancel_pick()
		_play(index, -1)
		return
	var card := view as CardView
	if card.dropped:
		var target := _enemy_at(get_local_mouse_position(), index)
		if target >= 0:
			_cancel_pick()
			_play(index, target)
		else:
			card.cancel_drop()
			_float_text(get_local_mouse_position() + Vector2(-40, -20), "Lasciala su un nemico", UI.AMBER, false)
		return
	if _picking == index:
		_cancel_pick()
		return
	_cancel_pick()
	_picking = index
	card.set_selected(true)
	Sound.play("card_grab")


func _play(index: int, target: int) -> void:
	_played_target = target if target >= 0 else combat.default_target(index)
	combat.play_card(index, target)


## Lascia andare la carta scelta col clic.
func _cancel_pick() -> void:
	if _picking >= 0 and _picking < card_views.size() and is_instance_valid(card_views[_picking]):
		card_views[_picking].set_selected(false)
	_picking = -1


## Con una carta scelta: un clic su un nemico la gioca su di lui, un clic
## altrove (o il tasto destro) la lascia andare.
func _gui_input(event: InputEvent) -> void:
	if _picking < 0 or not (event is InputEventMouseButton) or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		var target := _enemy_at(get_local_mouse_position(), _picking)
		if target >= 0:
			var index := _picking
			_cancel_pick()
			_play(index, target)
		else:
			_cancel_pick()
			Sound.play("card_back")
		accept_event()
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_pick()
		Sound.play("card_back")
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if _picking >= 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_pick()
		Sound.play("card_back")
	elif _picking >= 0 and event.is_action_pressed("ui_cancel"):
		_cancel_pick()
		Sound.play("card_back")


# --- Animazioni ------------------------------------------------------------

## Forza di un colpo da 0 a 1, dal danno: decide quanto si sente.
func _power(amount: int) -> float:
	return clampf(amount / 18.0, 0.12, 1.0)


## Dove va a finire sullo schermo una carta giocata, e di che colore è
## l'onda che lascia: sul nemico se fa danno, su di te se difende, sul
## tachimetro se tocca la velocità.
func _card_target(face: Dictionary) -> Array:
	if face.has("summon"):
		return [Vector2(hud.summons_left() + 40.0, hud.summons_top() + 16.0), UI.AMBER]
	var kinds := {}
	for effect: Dictionary in face["effects"]:
		if effect["type"] == "brake":
			# Uno scarico è quello che fa coi punti bruciati.
			kinds["damage" if effect.has("damage_per") else ("block" if effect.has("block_per") else "speed")] = true
		kinds[effect["type"]] = true
	for kind: String in ["damage", "damage_per_consumed", "block_to_damage", "status", "enemy_speed", "enemy_block_damage"]:
		if kinds.has(kind) and not (kind == "status" and str(face["effects"][0].get("status", "")) == "forza"):
			return [enemy_anchor(_played_target if _played_target >= 0 else _first_enemy()) + Vector2(0, 30), UI.RED]
	if kinds.has("block"):
		return [cart_anchor() + Vector2(0, 30), UI.SKY]
	if kinds.has("speed") and combat.use_speed:
		return [HudView.DIAL, UI.AMBER]
	return [cart_anchor() + Vector2(0, 30), UI.AMBER]


func _on_card_played(id: String, hand_index: int) -> void:
	var face := CardDB.face(id, scenario)
	var aim := _card_target(face)
	var target: Vector2 = aim[0]
	# La carta giocata vola sul suo bersaglio rimpicciolendosi, e dove arriva
	# parte un'onda del colore dell'effetto.
	if hand_index < card_views.size():
		var view := card_views[hand_index]
		card_views.remove_at(hand_index)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.moving = true
		view.reparent(fx_layer)
		view.pivot_offset = CardView.SIZE / 2.0
		view.z_index = 0
		Motion.turn(view, 0.25, 0.16)
		Motion.fly(view, target - CardView.SIZE / 2.0, 0.16, 0.0, false)
		view.create_tween().tween_property(view, "scale", Vector2(0.3, 0.3), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		Motion.vanish(view, 0.06, 0.13)
	get_tree().create_timer(0.14).timeout.connect(func() -> void: hud.pulse(target, aim[1]))
	info.visible = false
	Sound.play("card_play")
	if face.get("consume", false):
		_float_text(Vector2(240, 150), "Consumata", UI.CORAL, false)
		Sound.play("consume", 1.0, 0.12)
	if face.has("summon"):
		_float_text(Vector2(hud.summons_left() + 40.0, hud.summons_top()), "Evocato" if scenario == "foot" else "Montato", UI.AMBER, false)
		Sound.play("summon", 1.0, 0.08)
	for effect: Dictionary in face["effects"]:
		match effect["type"]:
			"damage", "damage_per_consumed", "block_to_damage":
				stage.play_swing()
			"speed":
				var amount: int = effect["amount"]
				_float_text(Vector2(96, 214), "%s%d velocità" % ["+" if amount >= 0 else "", amount],
					Color(0.3, 0.95, 0.7) if amount >= 0 else Color(1.0, 0.55, 0.25), false)
				if combat.use_speed and amount != 0:
					Sound.play("speed_up" if amount > 0 else "speed_down", 1.0, 0.06)
			"brake":
				# La carta è annunciata prima dei suoi effetti: la velocità è
				# ancora tutta lì, quindi si sa quanta ne brucerà.
				if effect.has("damage_per"):
					stage.play_swing()
				_float_text(Vector2(96, 214), "-%d velocità" % combat.brake_amount(effect), Color(1.0, 0.55, 0.25), false)
				Sound.play("speed_down", 1.0, 0.06)
				if effect.has("block_per"):
					_float_text(cart_anchor() + Vector2(50, 22), "+scudo", Color(0.45, 0.8, 1.0), false)
					Sound.play("shield", 1.0, 0.06)
			"block":
				_float_text(cart_anchor() + Vector2(50, 22), "+scudo", Color(0.45, 0.8, 1.0), false)
				Sound.play("shield", 1.0, 0.06)


## Il nemico è stato colpito. L'effetto aspetta l'istante in cui il colpo
## va a segno, ed è grande quanto il danno.
func _on_enemy_hit(index: int, amount: int, absorbed: int) -> void:
	var broke := index < hud.enemy_block_seen.size() and hud.enemy_block_seen[index] > 0 and int(combat.enemies[index]["block"]) == 0
	_later(Stage3D.SWING_HIT, func() -> void:
		if broke:
			hud.break_shield(false, index)
		var power := _power(amount) if amount > 0 else 0.1
		stage.play_enemy_hit(index, power)
		hud.shake_enemy(index, 0.35 + power * 0.65)
		if power > 0.5:
			hud.deal_flash = power
		var where := enemy_anchor(index) + Vector2(randf_range(-30, 6), 26 + randf_range(-6, 6))
		if amount > 0:
			_damage_number(where, amount, Color(1.0, 0.85, 0.3))
			# Più il colpo è forte, più il suono è grave.
			Sound.play("hit", clampf(1.2 - amount * 0.02, 0.75, 1.2))
		elif absorbed > 0:
			_float_text(where, "BLOCCATO", Color(0.45, 0.8, 1.0), false)
		if absorbed > 0:
			Sound.play("clang", 1.0, 0.0, 1.0 if amount <= 0 else 0.6))


## Un nemico fa la sua azione. Nel turno dei nemici ognuno aspetta che
## l'altro abbia finito: da qui in poi, fino alla prossima azione, tutto quello
## che succede (colpi, numeri, avvisi) arriva con lui.
func _on_enemy_acted(index: int, intent: Dictionary) -> void:
	if _enemy_phase:
		_beat = _acted * ENEMY_BEAT
		_acted += 1
	_later(0.0, _show_enemy_action.bind(index, intent))


func _show_enemy_action(index: int, intent: Dictionary) -> void:
	match str(intent["type"]):
		"attack":
			stage.play_lunge(index)
			Sound.play("lunge_rail" if scenario == "rail" else "lunge_foot")
		"block":
			hud.pulse(enemy_anchor(index) + Vector2(0, 30), UI.SKY)
			_float_text(enemy_anchor(index) + Vector2(-14, 16), "+%d scudo" % intent["amount"], Color(0.45, 0.8, 1.0), false)
			Sound.play("enemy_shield")
		"buff", "debuff":
			hud.pulse(enemy_anchor(index) + Vector2(0, 30), UI.RED)
			Sound.play("debuff", 0.8)


## Un nemico salta: resta fermo finché non tocca a lui, poi vola e atterra.
func _on_enemy_jumped(index: int, from: int, to: int) -> void:
	stage.hold_jump(index, from, to)
	_later(0.0, func() -> void:
		stage.play_jump(index)
		Sound.play("lunge_rail", 0.6)
		Sound.play("crash", 1.2, Stage3D.JUMP_TIME * 0.8))


## Un nemico è a terra: il suo modello cade, e il bersaglio scelto si libera.
func _on_enemy_died(index: int) -> void:
	_later(Stage3D.SWING_HIT, func() -> void:
		stage.kill_enemy(index)
		if not combat.finished:
			hud.pulse(enemy_anchor(index) + Vector2(0, 30), UI.AMBER, 1.4)
			Sound.play("explode", 1.3))
	if _picking >= 0 and not combat.needs_target(_picking):
		_cancel_pick()


func _on_player_hit(lost_hp: int, kind: String, speed_loss: int) -> void:
	var broke := kind == "attack" and hud.player_block_seen > 0 and combat.player_block == 0
	# Un attacco arriva quando il nemico finisce di avventarsi; il resto subito.
	var wait := Stage3D.LUNGE_HIT if kind == "attack" else 0.01
	_later(wait, func() -> void:
		if broke:
			hud.break_shield(true)
		var where := cart_anchor() + Vector2(0, 18)
		if lost_hp > 0:
			var power := _power(lost_hp)
			stage.play_player_hit(power)
			hud.jolt(power)
			hud.hit_flash = 0.4 + power * 0.8
			if kind == "attack":
				_damage_number(where, lost_hp, Color(1.0, 0.35, 0.25))
			else:
				var label := "-%d" % lost_hp
				match kind:
					"overspeed":
						label += " troppo veloce!"
						hud.announce("FUORI LIMITE", UI.RED, 1.0)
					"edge":
						label += " seminato!"
					"ram":
						label += " scontro!"
					"wall":
						label += " contro il muro!"
				_float_text(where, label, Color(1.0, 0.35, 0.25), false)
			# Un colpo, un tamponamento o l'ultima casella fanno male allo stesso
			# modo; la troppa velocità ha il suo allarme.
			Sound.play("overspeed" if kind == "overspeed" else "hurt")
		elif kind == "attack":
			hud.pulse(where + Vector2(0, 12), UI.SKY, 0.8)
			_float_text(where, "BLOCCATO", Color(0.45, 0.8, 1.0), false)
			Sound.play("clang")
		if speed_loss > 0:
			_float_text(Vector2(96, 214), "-%d velocità" % speed_loss, Color(1.0, 0.55, 0.25), false)
			Sound.play("speed_down", 1.0, 0.15))


func _on_noted(text: String, side: String, index: int) -> void:
	_later(0.0, func() -> void:
		if side == "enemy":
			_float_text(enemy_anchor(index) + Vector2(0, 36), text, UI.CORAL, false)
			Sound.play("debuff", 1.0, 0.1)
		else:
			_float_text(cart_anchor() + Vector2(0, 34), text, UI.SHIELD, false)
			# Fra gli avvisi del giocatore ce n'è uno brutto: un'evocazione persa.
			var lost := text.contains("distrutto") or text.contains("para il colpo")
			Sound.play("summon_lost" if lost else "buff", 1.0, 0.1))


func _on_ended(victory: bool) -> void:
	_cancel_pick()
	stage.player_dead = not victory
	var last := _played_target if _played_target >= 0 else _first_enemy()
	# L'ultimo colpo: fermo immagine lungo, lampo e onda grande.
	_later(Stage3D.SWING_HIT if victory else Stage3D.LUNGE_HIT, func() -> void:
		stage.play_finisher()
		if victory:
			hud.deal_flash = 1.0
			hud.pulse(enemy_anchor(last) + Vector2(0, 30), UI.AMBER, 2.0)
		else:
			hud.hit_flash = 1.6
			hud.pulse(cart_anchor() + Vector2(0, 30), UI.RED, 2.0))
	if victory:
		# Finito il colpo, esulta.
		_later(0.75, stage.play_cheer)
	overlay_title.text = "VITTORIA" if victory else "SCONFITTA"
	overlay_title.color = UI.AMBER if victory else UI.RED
	overlay.modulate.a = 0.0
	overlay.visible = true
	# Prima lo schianto, poi il motivetto. Alla vittoria la schermata si
	# scurisce più tardi: prima si vede esultare, fino all'arma alzata.
	var dark := 2.5 if victory else 1.3
	Sound.play("explode" if victory else "crash")
	Sound.play("victory" if victory else "defeat", 1.0, 1.0)
	# L'interfaccia esce di scena: la mano cade, i pannelli rientrano nei bordi.
	hud.leave(0.7)
	_slide_board(false)
	for i in card_views.size():
		var view := card_views[i]
		if is_instance_valid(view):
			view.set_meta("leaving", true)
			view.moving = true
			view.mouse_filter = Control.MOUSE_FILTER_IGNORE
			view.reparent(fx_layer)
			Motion.fly(view, view.position + Vector2(0, 130), 0.3, 0.7 + i * 0.04, false).tween_callback(view.queue_free)
	card_views.clear()
	if embedded:
		for child in overlay.get_children():
			if child is PlateButton:
				child.visible = false
		get_tree().create_timer(dark + 1.3).timeout.connect(func() -> void:
			combat_finished.emit(victory, combat.player_hp))
	create_tween().tween_property(overlay, "modulate:a", 1.0, 0.6).set_delay(dark)


func _on_logged(_text: String) -> void:
	pass


## Numero del danno: più grande e più lento a sparire se il colpo è forte.
## Compare ingrandito e torna alla sua misura, come un timbro.
func _damage_number(where: Vector2, amount: int, color: Color) -> void:
	if amount < 5:
		_float_text(where, "-%d" % amount, color, false)
		return
	var label: PixelLabel = PixelLabel.make("-%d" % amount, color, UI.MONO_BIG)
	fx_layer.add_child(label)
	label.position = where.round()
	var size := 2.0 if amount >= 15 else 1.0
	label.scale = Vector2.ONE * size * 1.8
	label.create_tween().tween_property(label, "scale", Vector2.ONE * size, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var stay := 0.5 + _power(amount) * 0.6
	Motion.fly(label, label.position - Vector2(0, 14.0 + 12.0 * size), 0.5 + stay, 0.0, false)
	Motion.vanish(label, 0.35, stay)


## Turno nuovo: le carte vengono distribuite, e suona l'avviso. Aspetta un
## attimo, perché prima si senta l'inizio dello scontro o la mossa del nemico.
func _on_turn_started(turn: int) -> void:
	deal_next_refresh = true
	Sound.play("turn", 1.0, 0.5 if turn <= 1 else 0.35)


## Scritta che sale e svanisce. "big" per i danni, il resto più piccolo.
func _float_text(where: Vector2, text: String, color: Color, big: bool) -> void:
	var label: PixelLabel = PixelLabel.make(text.to_upper(), color, UI.MONO_BIG if big else UI.SMALL)
	fx_layer.add_child(label)
	label.position = where.round()
	Motion.fly(label, label.position - Vector2(0, 22), 0.9, 0.0, false)
	Motion.vanish(label, 0.4, 0.6)
