extends Node3D
## La scena 3D dello scontro. Due scenari:
##   "rail"  scontro in corsa sui binari, carrello contro trivella;
##   "foot"  scontro a piedi in una sala in rovina, contro un mostro.
## Viene resa a bassa risoluzione e ingrandita (vedi main.gd).

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const ModelsEnemies := preload("res://scripts/models_enemies.gd")
const ModelsRotaia := preload("res://scripts/models_rotaia.gd")
const Sound := preload("res://scripts/sound.gd")
const ModelsAtc := preload("res://scripts/models_atc.gd")
const Roster := preload("res://scripts/roster.gd")
const Tweaks := preload("res://scripts/model_tweaks.gd")
const Data := preload("res://scripts/workshop_data.gd")
const SetProps := preload("res://scripts/set_props.gd")
const SiteSets := preload("res://scripts/site_sets.gd")

const CART_X := -4.1
const ENEMY_X := 4.3
const FOOT_PLAYER := Vector3(-3.6, 0, 0.0)
const FOOT_ENEMY := Vector3(3.4, 0, 0.0)

# Telecamera quasi isometrica: lontana, con campo stretto, e mai del tutto ferma.
const CAM_YAW := -0.44
const CAM_PITCH := 0.56
const CAM_DISTANCE := 44.0
## Altezza inquadrata, in unità di mondo: è una vista senza prospettiva.
const CAM_SIZE := 7.9
## La scena è resa con un pixel di margine per lato: serve a compensare lo
## scatto della telecamera (vedi _update_camera).
const RENDER_SIZE := Vector2i(482, 272)
const MARGIN := Vector2(1, 1)

## Ogni quanto si ripetono lungo il binario gli oggetti di una scenografia.
const SET_PERIOD := 24.0

var k := Kit.new()
var camera: Camera3D

# --- Regolabili da una scenografia (vedi apply_set) ---------------------------
var cam_yaw := CAM_YAW
var cam_pitch := CAM_PITCH
## Moltiplica l'altezza inquadrata: sopra 1 si vede di più.
var cam_zoom := 1.0
## Sposta il centro dell'inquadratura.
var cam_target := Vector3.ZERO
var cart_x := CART_X
var enemy_x := ENEMY_X

# --- Binari affiancati (DESIGN.md §6.2) --------------------------------------
## Distanza tra un binario e l'altro. Il secondo sta verso la telecamera.
const LANE_GAP := 2.6
## Lunghezza di una casella sul binario: la distanza a schermo è sempre
## quella delle caselle. È più corta dei modelli più lunghi, quindi due in
## fila su caselle vicine si compenetrano un po': con caselle più lunghe la
## telecamera doveva allontanarsi troppo.
const CELL_STEP := 2.9
## Alcuni modelli sono più lunghi da una parte: li si sposta di tanto perché
## il loro centro cada sul centro delle loro caselle.
const MODEL_CENTER := {"trivella": -0.7, "esattore": 0.3, "predone": -0.1, "granchio": -0.2, "sfera": 0.0, "ragno": 0.0}
## Grandezza dei modelli dei nemici (1 se non c'è).
## Il ragno ha le zampe più lunghe di una casella: un po' più piccolo, così
## non finisce sopra chi gli sta accanto.
const MODEL_SCALE := {"mostro": 1.2, "custode": 1.25, "larva": 1.3, "ragno": 0.78}
## Altezza, sopra i piedi del modello, del punto da cui partono le scritte.
const MODEL_TOP := {"trivella": 3.3, "esattore": 3.6, "predone": 2.6, "mostro": 3.9, "custode": 4.5, "larva": 2.1,
	"granchio": 2.6, "sfera": 3.0, "ragno": 3.0}
## Raggio dell'anello dello scudo attorno a ogni modello.
const MODEL_SHIELD := {"trivella": 1.3, "esattore": 1.3, "predone": 0.9, "mostro": 1.3, "custode": 1.2, "larva": 0.7,
	"granchio": 1.1, "sfera": 1.1, "ragno": 2.0}
## A piedi, dove sta ogni membro di un gruppo rispetto al punto del nemico
## (quello della scenografia). Uno solo sta sul punto.
const FOOT_FORMATION := {
	1: [Vector3.ZERO],
	2: [Vector3(-0.4, 0, -1.4), Vector3(0.6, 0, 1.4)],
	3: [Vector3(0.3, 0, -2.2), Vector3(1.3, 0, 0.3), Vector3(-0.2, 0, 2.3)],
}
## I nemici in scena, uno per voce. Ognuno ha il suo modello e il suo stato:
##   model, d (le parti del modello), mats, eye_mats, shield, smoke
##   cell, lane, size, block, attacking, dead   (li imposta la schermata)
##   wide                       a cavallo dei due binari (il ragno a muro)
##   jump, jump_from, jump_to   il salto: a che punto è (0-1, 0 a terra) e
##                              da quale casella a quale
##   recoil, flash, lunge, swipe, death         (animazioni)
##   cell_shown, z, at, spot, phase             (dove si trova)
var foes: Array[Dictionary] = []
## Di quanto al massimo si allontana la telecamera: oltre, i modelli
## diventerebbero troppo piccoli per leggerli.
const MAX_LANE_ZOOM := 2.8
## Dove sono giocatore e nemico: casella (la velocità) e binario. Li imposta
## la schermata di scontro; qui i modelli ci scivolano sopra.
var player_cell := 0
var player_lane := 0
var cells := 10
## Limite del tratto: le caselle oltre questo numero sono segnate in rosso.
var limit := -1
var _player_at := Vector2.ZERO  # x e z nella scena
var _player_cell_shown := 0.0   # casella mostrata, che insegue quella vera
var _player_z := 0.0
var _mid := 0.0                 # casella a metà fra tutti: sta al centro
var _lane_zoom := 1.0           # quanto si allarga l'inquadratura
var _lanes_ready := false
var _lane_grid: Node3D
var _danger: Array = []         # per ogni casella, i segni rossi dei due binari
var _danger_flash: Array = []   # le luci ai lati delle caselle rosse


## Dove sta di traverso un nemico: sul suo binario, o in mezzo ai due se ci
## sta a cavallo.
func _foe_z(foe: Dictionary) -> float:
	return LANE_GAP * 0.5 if foe.get("wide", false) else int(foe["lane"]) * LANE_GAP


## Posizione lungo il binario di una casella. Il punto a metà tra i due sta
## sempre al centro della scena: si vede la distanza, e la telecamera si
## allarga quando cresce.
func _cell_x(cell: float) -> float:
	return (cart_x + enemy_x) / 2.0 + (cell - _mid) * CELL_STEP


func _update_lanes(delta: float) -> void:
	# Il centro della scena sta a metà fra chi è più avanti e chi più indietro.
	var low := float(player_cell)
	var high := float(player_cell)
	for foe: Dictionary in foes:
		if not foe["dead"]:
			low = minf(low, int(foe["cell"]) - int(foe["size"]) + 1)
			high = maxf(high, int(foe["cell"]))
	var goal_mid := (low + high) / 2.0
	if not _lanes_ready:
		_mid = goal_mid
		_player_cell_shown = player_cell
		_player_z = player_lane * LANE_GAP
		for foe: Dictionary in foes:
			foe["cell_shown"] = float(foe["cell"])
			foe["z"] = _foe_z(foe)
		_lanes_ready = true
	var step := minf(1.0, delta * 5.0)
	_mid = lerpf(_mid, goal_mid, minf(1.0, delta * 3.0))
	_player_cell_shown = lerpf(_player_cell_shown, player_cell, step)
	_player_z = lerpf(_player_z, player_lane * LANE_GAP, step)
	_player_at = Vector2(_cell_x(_player_cell_shown), _player_z)
	var span_low := _player_at.x
	var span_high := _player_at.x
	for foe: Dictionary in foes:
		if foe["jump_from"] >= 0:
			# In un salto la casella mostrata segue il volo: ferma finché
			# non si stacca, poi d'un fiato fino a dove atterra.
			var flight := smoothstep(0.22, 0.8, float(foe["jump"]))
			foe["cell_shown"] = lerpf(float(foe["jump_from"]), float(foe["jump_to"]), flight)
		else:
			foe["cell_shown"] = lerpf(float(foe["cell_shown"]), float(foe["cell"]), step)
		foe["z"] = lerpf(float(foe["z"]), _foe_z(foe), step)
		foe["at"] = Vector2(_cell_x(float(foe["cell_shown"]) - (int(foe["size"]) - 1) / 2.0), float(foe["z"]))
		if not foe["dead"]:
			span_low = minf(span_low, (foe["at"] as Vector2).x)
			span_high = maxf(span_high, (foe["at"] as Vector2).x)
	# La griglia delle caselle scorre con la finestra; il rosso segue il limite.
	if _lane_grid != null:
		_lane_grid.position.x = _cell_x(0.0)
		for i in _danger.size():
			for mark: Node3D in _danger[i]:
				mark.visible = limit >= 0 and i > limit
		var lit := fmod(time, 0.8) < 0.5
		for flash: Node3D in _danger_flash:
			flash.visible = lit
	# Inquadratura: abbastanza larga da tenere dentro tutti.
	var span := span_high - span_low + 8.0
	var visible := CAM_SIZE * cam_zoom * float(RENDER_SIZE.x) / float(RENDER_SIZE.y) * 0.8
	_lane_zoom = lerpf(_lane_zoom, clampf(span / visible, 1.0, MAX_LANE_ZOOM), minf(1.0, delta * 2.5))


## Le caselle disegnate a terra: una riga tra una e l'altra, i due bordi in
## evidenza, e un segno rosso su quelle oltre il limite.
func _build_lane_grid() -> void:
	_lane_grid = k.group(_rail)
	_danger.clear()
	_danger_flash.clear()
	# Niente righe tra le caselle: si vedono solo quelle dove si prende danno.
	# Ognuna è un riquadro rosso largo quanto il binario con una grande X
	# chiara sopra, che lampeggia.
	var red := Color("c8172a")
	var length := CELL_STEP - 0.14
	var depth := 2.2
	# La X va da un angolo all'altro del riquadro.
	var diagonal := Vector2(length - 0.5, depth - 0.5)
	var arm := diagonal.length()
	var tilt := atan2(diagonal.y, diagonal.x)
	for i in cells:
		var marks: Array = []
		for lane in 2:
			var cell := k.group(_lane_grid, Vector3(i * CELL_STEP, 0, lane * LANE_GAP))
			k.box(cell, Vector3(length, 0.05, depth), Vector3(0, 0.25, 0), red, 0.0, Vector3.ZERO, 1.0)
			var cross := k.group(cell)
			for side: float in [-1.0, 1.0]:
				k.box(cross, Vector3(arm, 0.07, 0.3), Vector3(0, 0.27, 0), Kit.CREAM, 0.0, Vector3(0, side * tilt, 0), 1.0)
			_danger_flash.append(cross)
			cell.visible = false
			marks.append(cell)
		_danger.append(marks)


var foot_player := FOOT_PLAYER
var foot_enemy := FOOT_ENEMY
var parked_pos := Vector3(-6.9, -Models.RAIL_TOP, -1.3)
var parked_yaw := 0.18
## La scenografia in uso (vuota: la scena di partenza) e i suoi oggetti: per
## ogni oggetto, i nodi che lo mostrano (sui binari sono più copie).
var set_data := {}
var set_holders: Array = []

# --- Regia --------------------------------------------------------------------
## Le inquadrature della scenografia in uso (yaw, pitch, zoom, x, y, e per
## ciascuna "hold" e "move": secondi ferma, e secondi per raggiungere la
## successiva). Con almeno due, durante lo scontro la telecamera resta un po'
## su una, poi scivola piano fino alla successiva. "move" a zero è uno stacco.
## Le riempie apply_set.
var tour: Array = []
## "tondo": dall'ultima torna alla prima. "va_e_vieni": arrivata in fondo torna
## indietro. "fermo": resta sulla prima.
var tour_mode := "tondo"
## Valori di chi non ne ha di suoi.
const TOUR_HOLD := 5.0
const TOUR_MOVE := 8.0
## Quale inquadratura mostra apply_set: l'officina la cambia per lavorarci.
var shot_index := 0
## Officina: fa girare la regia anche a telecamera ferma, o la tiene in pausa
## su un istante scelto.
var tour_preview := false
var tour_paused := false
var _tour_time := 0.0
## I tratti del giro: [{"from", "to", "hold", "move"}].
var _legs: Array = []

# --- Officina -----------------------------------------------------------------
## Telecamera ferma: niente deriva, scossoni o primi piani.
var still := false
## Banco dei modelli: la telecamera inquadra "edit_focus" e si può girare.
var edit_view := false
var edit_focus := Vector3.ZERO
var edit_size := 4.0
var edit_yaw := CAM_YAW
var edit_pitch := 0.42
## Sposta l'immagine di tanti pixel: l'officina ha un pannello di lato.
var view_shift := Vector2.ZERO

var _env: Environment
var _cart_light: OmniLight3D
var _sun: DirectionalLight3D
var _ground_decor: Node3D
var _foot_decor: Node3D
var _rail_set: Node3D
var _rail_set_loop: Node3D
var _foot_set: Node3D
var scenario := "rail"
## Un luogo della mappa ("rest", "forge", "relic", "garage"), oppure "". Un
## luogo è una scena a piedi senza nemico e senza la sala: la riempiono i suoi
## pezzi, che sono oggetti di scena (site_sets.gd).
var site := ""
var _foot_floor: Array = []
var scroll := 0.0
var time := 0.0
var speed_visual := 0.0
var segment := "Rettilineo"
var player_block := 0
## Quanto Turbo e quanto Guasto ha addosso il giocatore: il mezzo li fa vedere.
var player_turbo := 0
var player_fault := 0
var player_dead := false
var shake := 0.0
## Di quanto va spostata l'immagine resa, in pixel della griglia, perché il
## movimento della telecamera risulti fluido anche se questa si muove a scatti.
var pixel_offset := Vector2.ZERO
## Di quanti pixel interi si è spostata la telecamera: serve alla retinatura.
var snap_cell := Vector2.ZERO

var _loops: Array[Dictionary] = []
var _rail: Node3D
var _foot: Node3D
var _ground: Node3D
var _bridge: Node3D
var _tunnel: Node3D
var _curve: Node3D
var _streaks: Node3D
## La squadra mostrata: i modelli di personaggio e mezzo si ricostruiscono
## quando cambia (vedi set_team).
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE
var _parked: Dictionary
var _cart: Dictionary
var _cart_worker: Dictionary
var _walker: Dictionary
## Varianti del lavoratore a piedi: 0 il nostro, 1 pacchetto esterno com'è,
## 2 pacchetto esterno rilavorato. Le ultime due esistono solo se c'è Assets/.
var _walkers: Array[Dictionary] = []
var player_variant := 0
## Modalità confronto: le varianti in fila, senza mostro.
var lineup := false
var _lineup_props: Node3D
var _sparks: CPUParticles3D
var _player_mats: Array = []
var _player_shield: Node3D
var _glyphs: Array = []
var _swing := 0.0
## Contraccolpo di chi è stato appena colpito (da 1 a 0) e quanto forte.
var _player_recoil := 0.0
## Quanto il mezzo del giocatore è in guardia (ha scudo), e quanto è avanti
## la sua resa dopo una sconfitta: tutti e due da 0 a 1.
var _guard := 0.0
var _down := 0.0
## La camminata del personaggio a piedi, da e verso il mezzo fermo: i punti
## sono misurati dal suo posto. "_walk_length" a zero: non sta camminando.
var _walk_from := Vector3.ZERO
var _walk_to := Vector3.ZERO
var _walk_wait := 0.0
var _walk_time := 0.0
var _walk_length := 0.0
var _walk_shown := Vector3.ZERO  # dov'è adesso, rispetto al suo posto
var _walk_yaw := 0.0             # da che parte è girato
var _walking := false
## Dov'era il terreno al fotogramma prima, per sapere quanto è scorso: serve
## alla trivella battuta, che resta indietro.
var _scroll_before := 0.0
## Fermo immagine all'impatto: per questi secondi la scena quasi si ferma.
var _hitstop := 0.0
var _player_flash := 0.0
var _bank := 0.0
var _focus := Vector3.ZERO
var _focus_pull := Vector3.ZERO
var _punch := 0.0
## Rifiniture: lampo di luce sui colpi, schegge, luci che tremolano.
var _hit_light: OmniLight3D
var _hit_color := Color.WHITE
var _hit_energy := 0.0
var _burst_enemy: CPUParticles3D
var _burst_player: CPUParticles3D
var _flicker: Array[Dictionary] = []
var _closeup := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CAM_SIZE
	camera.far = 120.0
	camera.v_offset = -0.1
	add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("161b46")
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("161b46")
	env.fog_depth_begin = CAM_DISTANCE + 2.0
	env.fog_depth_end = CAM_DISTANCE + 22.0
	env.fog_density = 1.0
	camera.environment = env
	_env = env
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-5.5, 10, 7), Vector3.ZERO)

	_add_outline_pass()
	_build_rail()
	_build_foot()
	_hit_light = k.light(self, Vector3.ZERO, Kit.CREAM, 0.0, 6.5)
	_burst_enemy = _burst(Kit.YELLOW, 0.17)
	_burst_player = _burst(Kit.CORAL, 0.15)
	set_scenario("rail")
	_update_camera(1.0)


## Rettangolo a tutto schermo che disegna il contorno a partire dalla
## profondità (vedi shaders/outline.gdshader).
func _add_outline_pass() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.custom_aabb = AABB(Vector3.ONE * -10000.0, Vector3.ONE * 20000.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/outline.gdshader")
	# Prima degli aloni, che così si sommano sopra il contorno.
	material.render_priority = -100
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 16384.0
	camera.add_child(node)
	node.position = Vector3(0, 0, -1)


## Cambia personaggio e mezzo: va chiamata prima di set_scenario.
func set_team(character_id: String, vehicle_id: String) -> void:
	if character_id == character and vehicle_id == vehicle:
		return
	character = character_id
	vehicle = vehicle_id
	_build_team()


## Costruisce (o ricostruisce) i modelli della squadra nei due scenari: in
## corsa il personaggio è a bordo del mezzo, a piedi il mezzo è fermo accanto.
func _build_team() -> void:
	for old: Dictionary in [_cart, _parked, _walkers[0] if not _walkers.is_empty() else {}]:
		if not old.is_empty():
			if _sparks != null and _sparks.get_parent() == old["root"]:
				old["root"].remove_child(_sparks)
			old["root"].get_parent().remove_child(old["root"])
			old["root"].queue_free()
	_cart = ModelsAtc.vehicle(k, _rail, vehicle)
	_cart_worker = ModelsAtc.character(k, _cart["body"], character)
	if _sparks != null:
		_cart["root"].add_child(_sparks)
	# Fermo accanto al personaggio, appena dietro: abbassato perché qui non
	# ci sono rotaie sotto le ruote.
	_parked = ModelsAtc.vehicle(k, _foot, vehicle)
	var walker := ModelsAtc.character(k, _foot, character)
	walker["root"].position = foot_player
	_seat_worker()
	_place_actors()
	if _walkers.is_empty():
		_walkers.append(walker)
	else:
		_walkers[0] = walker
	_walker = _walkers[clampi(player_variant, 0, _walkers.size() - 1)]


## Il personaggio a bordo sta seduto sul sedile del mezzo. Se il mezzo è stato
## ingrandito o rimpicciolito in officina, il personaggio resta della sua taglia.
func _seat_worker() -> void:
	var worker: Node3D = _cart_worker["root"]
	worker.scale = Vector3.ONE / maxf(0.05, float(_cart.get("tweak_scale", 1.0)))
	ModelsAtc.board(_cart_worker, _cart)


## Mette al loro posto mezzo in corsa e mezzo fermo.
func _place_actors() -> void:
	if _cart.is_empty() or _parked.is_empty():
		return
	_cart["root"].position = Vector3(cart_x, 0, 0)
	_cart_light.position.x = cart_x + 0.5
	_parked["root"].position = parked_pos
	_parked["root"].rotation.y = parked_yaw


## Cambia scenario. Se i nemici in scena non sono di questo scenario, mette
## quelli di partenza (la trivella o il mostro): chi avvia uno scontro poi li
## sceglie con set_enemies.
func set_scenario(value: String) -> void:
	site = value if SiteSets.is_site(value) else ""
	if site != "":
		value = "foot"
	scenario = value
	_rail.visible = value == "rail"
	_foot.visible = value == "foot"
	for node: Node3D in _foot_floor:
		node.visible = site == ""
	_foot_decor.visible = site == ""
	player_variant = clampi(player_variant, 0, _walkers.size() - 1)
	_walker = _walkers[player_variant]
	for w in _walkers:
		w["root"].visible = w == _walker
	var parent := _rail if value == "rail" else _foot
	if foes.is_empty() or (foes[0]["d"]["root"] as Node3D).get_parent() != parent:
		set_enemies(["trivella" if value == "rail" else "mostro"])
	_unique_materials()
	reset()


## Mette in scena i nemici: un modello per voce (vedi Config.ENEMY_TYPES).
## "scales": a piedi, quanto ognuno è più grande del suo modello normale.
func set_enemies(models: Array, scales: Array = []) -> void:
	for foe: Dictionary in foes:
		var old: Node3D = foe["d"]["root"]
		old.get_parent().remove_child(old)
		old.queue_free()
		(foe["shield"] as Node3D).queue_free()
	foes.clear()
	var parent := _rail if scenario == "rail" else _foot
	for i in models.size():
		var id := str(models[i])
		var d := _build_enemy_model(id, parent)
		Tweaks.apply(k, d, id)
		var foe := {"model": id, "scale": float(scales[i]) if i < scales.size() else 1.0, "d": d, "mats": [], "eye_mats": [], "smoke": null,
			"shield": _shield(self, float(MODEL_SHIELD.get(id, 1.0))),
			"cell": 3, "lane": 1, "size": 1, "block": 0, "attacking": true, "dead": false,
			"recoil": 0.0, "flash": 0.0, "lunge": 0.0, "swipe": 0.0, "rear": 0.0, "death": 0.0, "wreck": 0.0,
			"wide": id == "ragno", "jump": 0.0, "jump_from": -1, "jump_to": -1,
			"cell_shown": 0.0, "z": LANE_GAP, "at": Vector2.ZERO, "spot": Vector3.ZERO, "phase": i * 1.37}
		if d.has("smoke_at"):
			var smoke := k.particles(d["root"], d["smoke_at"], Color("8d93b8"), 0.24)
			smoke.direction = Vector3(1, 1, 0)
			smoke.spread = 15.0
			smoke.initial_velocity_min = 1.2
			smoke.initial_velocity_max = 2.0
			smoke.gravity = Vector3(2.5, 0.6, 0)
			smoke.lifetime = 1.4
			smoke.amount = 9
			smoke.scale_amount_curve = _life_curve(0.35, 0.3)
			foe["smoke"] = smoke
		foes.append(foe)
	_lanes_ready = false
	_place_foes()
	_unique_materials()


func _build_enemy_model(id: String, parent: Node3D) -> Dictionary:
	match id:
		"trivella":
			return Models.drill(k, parent)
		"mostro":
			return Models.monster(k, parent)
		"esattore":
			return ModelsEnemies.collector(k, parent)
		"predone":
			return ModelsEnemies.raider(k, parent)
		"custode":
			return ModelsEnemies.keeper(k, parent)
		"larva":
			return ModelsEnemies.larva(k, parent)
		"granchio", "sfera", "ragno":
			return ModelsRotaia.build(k, parent, id)
	push_error("Modello di nemico sconosciuto: " + id)
	return Models.drill(k, parent)


## A piedi ogni nemico ha il suo posto, attorno al punto della scenografia.
func _place_foes() -> void:
	var formation: Array = FOOT_FORMATION.get(foes.size(), [])
	for i in foes.size():
		var offset: Vector3 = formation[i] if i < formation.size() else Vector3(0, 0, (i - foes.size() / 2.0) * 1.8)
		foes[i]["spot"] = foot_enemy + offset
		if scenario == "foot":
			var root: Node3D = foes[i]["d"]["root"]
			root.position = foes[i]["spot"]
			root.rotation = Vector3(0, PI, 0)
			root.scale = Vector3.ONE * float(MODEL_SCALE.get(foes[i]["model"], 1.0)) * float(foes[i]["scale"])


## Giocatore e nemici hanno materiali tutti loro, per lampeggiare quando
## vengono colpiti.
func _unique_materials() -> void:
	var player_root: Node3D = _cart["root"] if scenario == "rail" else _walker["root"]
	_player_mats = k.make_unique(player_root)
	for foe: Dictionary in foes:
		foe["mats"] = k.make_unique(foe["d"]["root"])
		var eye_mats: Array = []
		for eye: MeshInstance3D in foe["d"]["eyes"]:
			eye_mats.append(eye.material_override)
		foe["eye_mats"] = eye_mats


## Officina: riapplica i ritocchi a tutti i modelli in scena.
func refresh_models() -> void:
	for pair: Array in models_in_scene():
		Tweaks.apply(k, pair[0], pair[1])
	_seat_worker()
	_unique_materials()


## Tutti i modelli costruiti, con il loro nome nei dati: [modello, id].
func models_in_scene() -> Array:
	var out: Array = [[_cart, vehicle], [_parked, vehicle], [_cart_worker, character], [_walkers[0], character]]
	for foe: Dictionary in foes:
		out.append([foe["d"], foe["model"]])
	return out


## Il modello "id" visibile nello scenario attuale (vuoto se non c'è).
func model_shown(id: String) -> Dictionary:
	for foe: Dictionary in foes:
		if foe["model"] == id:
			return foe["d"]
	if id == vehicle:
		return _cart if scenario == "rail" else _parked
	if id == character:
		return _cart_worker if scenario == "rail" else _walkers[0]
	return {}


# === Scenografie ============================================================

## Applica una scenografia dell'officina (workshop_data.gd): telecamera,
## posizione degli attori, luce, oggetti di scena. Con un dizionario vuoto
## torna la scena di partenza. Va chiamata dopo set_scenario. Con "rebuild"
## falso gli oggetti vengono solo rimessi al loro posto, non ricostruiti.
func apply_set(data: Dictionary, rebuild: bool = true) -> void:
	set_data = data
	# Una scenografia vecchia ha una sola inquadratura, sotto "camera".
	tour = data.get("shots", [data.get("camera", {})])
	tour_mode = str(data.get("giro", "tondo"))
	_build_legs()
	_pose_camera(tour[clampi(shot_index, 0, tour.size() - 1)], {}, 0.0)
	var actors: Dictionary = data.get("actors", {})
	cart_x = CART_X
	enemy_x = ENEMY_X
	foot_player = FOOT_PLAYER
	foot_enemy = FOOT_ENEMY
	parked_pos = Vector3(-6.9, -Models.RAIL_TOP, -1.3)
	parked_yaw = 0.18
	if site != "":
		# In un luogo personaggio e mezzo hanno i loro posti di partenza.
		var staging: Dictionary = SiteSets.STAGING[site]
		foot_player = Data.vec(actors.get("player"), staging["player"])
		parked_pos = Data.vec(actors.get("parked"), staging["parked"])
		parked_yaw = float(actors.get("parked_yaw", staging["parked_yaw"]))
	elif str(data.get("base", scenario)) == "rail":
		cart_x = Data.vec(actors.get("player"), Vector3(CART_X, 0, 0)).x
		enemy_x = Data.vec(actors.get("enemy"), Vector3(ENEMY_X, 0, 0)).x
	else:
		foot_player = Data.vec(actors.get("player"), FOOT_PLAYER)
		foot_enemy = Data.vec(actors.get("enemy"), FOOT_ENEMY)
		parked_pos = Data.vec(actors.get("parked"), parked_pos)
		parked_yaw = float(actors.get("parked_yaw", 0.18))
	var light: Dictionary = data.get("light", {})
	var sky := Color(str(light.get("sky", "161b46")))
	_env.background_color = sky
	_env.fog_light_color = sky
	_sun.light_energy = float(light.get("sun", 1.0))
	var decor := bool(data.get("decor", true))
	_ground_decor.visible = decor
	_foot_decor.visible = decor and site == ""
	_place_actors()
	if rebuild or set_holders.size() != (data.get("props", []) as Array).size():
		rebuild_props()
	else:
		for i in set_holders.size():
			place_prop(i)
	_place_foes()


## Ricostruisce gli oggetti della scenografia.
func rebuild_props() -> void:
	for holder: Node3D in [_rail_set, _rail_set_loop, _foot_set]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	set_holders = []
	var rail := str(set_data.get("base", scenario)) == "rail"
	var props: Array = set_data.get("props", [])
	for i in props.size():
		var spec: Dictionary = props[i]
		var copies: Array = []
		if not rail:
			copies.append(SetProps.build(k, _foot_set, spec, i))
		elif SetProps.is_light(spec):
			# Le luci stanno ferme rispetto all'inquadratura.
			copies.append(SetProps.build(k, _rail_set, spec, i))
		else:
			# Gli oggetti scorrono col terreno e si ripetono.
			for copy in 2:
				copies.append(SetProps.build(k, _rail_set_loop, spec, i))
		set_holders.append(copies)
		place_prop(i)


## Rimette un oggetto dove dicono i dati, senza ricostruirlo.
func place_prop(index: int) -> void:
	var spec: Dictionary = set_data["props"][index]
	var copies: Array = set_holders[index]
	for c in copies.size():
		var holder: Node3D = copies[c]
		holder.position = Data.vec(spec.get("pos"), Vector3.ZERO) + Vector3(c * SET_PERIOD, 0, 0)
		holder.rotation = Vector3(0, float(spec.get("yaw", 0.0)), 0)
		holder.scale = Data.vec(spec.get("scale"), Vector3.ONE)


func variant_count() -> int:
	return _walkers.size()


func reset() -> void:
	player_dead = false
	for foe: Dictionary in foes:
		foe["dead"] = false
		foe["block"] = 0
		foe["death"] = 0.0
		foe["lunge"] = 0.0
		foe["swipe"] = 0.0
		foe["rear"] = 0.0
		foe["wreck"] = 0.0
		foe["jump"] = 0.0
		foe["jump_from"] = -1
		foe["jump_to"] = -1
		if foe["smoke"] != null:
			(foe["smoke"] as CPUParticles3D).emitting = true
	_down = 0.0
	if _walking:
		ModelsAtc.walk(_walker, false)
	_walking = false
	_walk_length = 0.0
	_walk_shown = Vector3.ZERO
	_walk_yaw = 0.0
	_place_foes()


func screen_position(world: Vector3) -> Vector2:
	# Coordinate sulla griglia del gioco (480x270), non su quella di resa.
	return camera.unproject_position(world) - MARGIN + pixel_offset


## Punto sopra il giocatore e sopra il nemico, per le scritte.
func player_anchor() -> Vector3:
	if scenario == "rail":
		return Vector3(_player_at.x + 0.3, 3.5, _player_at.y)
	return foot_player + Vector3(0, 2.7, 0)


## Punto sopra un nemico, per le scritte.
func enemy_anchor(index: int) -> Vector3:
	var foe := foes[index]
	var top := float(MODEL_TOP.get(foe["model"], 3.3)) * float(foe["scale"])
	if scenario == "rail":
		return Vector3((foe["at"] as Vector2).x, top, (foe["at"] as Vector2).y)
	return foe["spot"] + Vector3(-0.6 if foe["model"] == "mostro" else 0.0, top, 0)


## Il centro di un nemico a terra: con enemy_anchor dà quanto è alto a schermo.
func enemy_ground(index: int) -> Vector3:
	var foe := foes[index]
	if scenario == "rail":
		return Vector3((foe["at"] as Vector2).x, 0.4, (foe["at"] as Vector2).y)
	return foe["spot"] + Vector3(0, 0.2, 0)


## Quanto è lungo un nemico lungo il binario o a terra, in unità di mondo.
func enemy_length(index: int) -> float:
	var foe := foes[index]
	if scenario == "rail":
		return CELL_STEP * int(foe["size"])
	return 1.8 if foe["model"] == "larva" else 3.0


## Quanto dura la preparazione di un colpo prima che vada a segno: chi mostra
## l'impatto (numeri, scosse) aspetta questo tempo, così tutto cade insieme.
const SWING_HIT := 0.15
const LUNGE_HIT := 0.2


## Il giocatore attacca: si carica all'indietro, scatta, torna.
func play_swing() -> void:
	_pull(Vector3(1.0, 0, 0))
	var tween := create_tween()
	tween.tween_property(self, "_swing", -0.7, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_swing", 2.0, 0.06)
	tween.tween_property(self, "_swing", -0.5, 0.1)
	tween.tween_property(self, "_swing", 0.0, 0.25)


## "power" va da 0 a 1 ed è la forza del colpo: decide lampo, schegge,
## contraccolpo, scossa e durata del fermo immagine.
func play_player_hit(power: float = 0.5) -> void:
	_player_flash = 0.5 + power * 0.5
	_punch = 0.4 + power * 0.6
	_player_recoil = power
	_hitstop = 0.03 + power * 0.09
	shake = maxf(shake, 0.4 + power * 1.3)
	_burst_player.amount = int(6.0 + power * 30.0)
	_impact(_burst_player, player_anchor() - Vector3(0, 1.8, 0), Kit.CORAL, Vector3(-1, 1.2, 0.4), power)


func play_enemy_hit(index: int, power: float = 0.5) -> void:
	if index < 0 or index >= foes.size():
		return
	var foe := foes[index]
	foe["flash"] = 0.5 + power * 0.5
	foe["recoil"] = power
	_punch = maxf(_punch, 0.3 + power * 0.7)
	_hitstop = 0.03 + power * 0.09
	shake = maxf(shake, 0.2 + power * 1.2)
	_burst_enemy.amount = int(6.0 + power * 30.0)
	# Davanti al nemico, non dentro: altrimenti il suo corpo le nasconde.
	var top := float(MODEL_TOP.get(foe["model"], 3.3)) * float(foe["scale"])
	_impact(_burst_enemy, enemy_anchor(index) + Vector3(-0.4, -top * 0.55, 1.4), Kit.CREAM, Vector3(0.6, 1.3, 0.5), power)


## Un nemico è fuori combattimento: cade, si spegne, lascia la scena.
func kill_enemy(index: int) -> void:
	if index >= 0 and index < foes.size():
		foes[index]["dead"] = true


## Il giocatore esulta: una vittoria, una buona scelta in un luogo.
func play_cheer() -> void:
	if scenario == "rail":
		ModelsAtc.cheer(_cart_worker, true)
	else:
		ModelsAtc.cheer(_walker)


## Il personaggio a piedi arriva al suo posto camminando dal mezzo fermo.
## "wait": quanti secondi aspetta prima di muoversi (il tempo che la scena
## compaia).
func play_walk_in(wait: float = 0.0) -> void:
	_start_walk(_beside_vehicle(), Vector3.ZERO, wait)


## Il personaggio a piedi torna al mezzo fermo, e resta lì. Restituisce
## quanti secondi ci mette.
func play_walk_out() -> float:
	return _start_walk(Vector3.ZERO, _beside_vehicle(), 0.0)


## Il punto accanto al mezzo fermo da cui si parte e a cui si torna, misurato
## dal posto del personaggio.
func _beside_vehicle() -> Vector3:
	var toward := Vector3(foot_player.x - parked_pos.x, 0, foot_player.z - parked_pos.z)
	return toward.normalized() * minf(1.7, toward.length() * 0.6) - toward


func _start_walk(from: Vector3, to: Vector3, wait: float) -> float:
	if scenario != "foot" or from.is_equal_approx(to):
		return 0.0
	_walk_from = from
	_walk_to = to
	_walk_wait = wait
	_walk_time = 0.0
	_walk_length = from.distance_to(to) / ModelsAtc.walk_pace(_walker)
	_walk_shown = from
	if not from.is_zero_approx():
		# Parte già girato verso dove va.
		_walk_yaw = atan2(from.z - to.z, to.x - from.x)
	_walking = false
	return wait + _walk_length


## L'ultimo colpo dello scontro: fermo immagine lungo e scossa piena.
func play_finisher() -> void:
	_hitstop = 0.28
	shake = 1.8
	_punch = 1.0


## Un colpo andato a segno: schegge che schizzano via e un lampo di luce
## che per un attimo rischiara chi sta intorno.
func _impact(burst: CPUParticles3D, where: Vector3, color: Color, away: Vector3, power: float = 0.5) -> void:
	burst.initial_velocity_max = 4.0 + power * 6.0
	burst.position = where
	burst.direction = away.normalized()
	burst.restart()
	burst.emitting = true
	_hit_light.position = where + Vector3(0, 0.6, 1.4)
	_hit_color = color
	_hit_energy = 0.5 + power * 0.9


func _burst(color: Color, size: float) -> CPUParticles3D:
	var p := k.particles(self, Vector3.ZERO, color, size)
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 22
	p.lifetime = 0.55
	p.spread = 55.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_curve = _life_curve(1.0, 0.5)
	return p


## Grandezza di una particella lungo la sua vita: parte da `start`, arriva a
## piena misura a `peak` e poi si rimpicciolisce fino a sparire.
func _life_curve(start: float, peak: float) -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, start))
	if peak > 0.0:
		curve.add_point(Vector2(peak, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	return curve


## Una lampada che tremola: luce e alone cambiano insieme, a scatti.
func _add_flicker(light: OmniLight3D, glow: MeshInstance3D, amount: float) -> void:
	_flicker.append({"light": light, "glow": glow, "energy": light.light_energy,
		"strength": glow.material_override.get_shader_parameter("strength") if glow else 0.0,
		"amount": amount, "seed": _flicker.size() * 7.3})


func _update_polish(delta: float) -> void:
	_hit_energy = maxf(0.0, _hit_energy - delta * 5.0)
	_hit_light.light_color = _hit_color
	_hit_light.light_energy = _hit_energy * 9.0
	for f: Dictionary in _flicker:
		# Otto scatti al secondo, ognuno con un'intensità a caso.
		var tick := floorf(time * 8.0) + float(f["seed"])
		var level := 1.0 - float(f["amount"]) * fposmod(sin(tick * 12.9898) * 43758.5453, 1.0)
		(f["light"] as OmniLight3D).light_energy = float(f["energy"]) * level
		if f["glow"]:
			(f["glow"] as MeshInstance3D).material_override.set_shader_parameter("strength", float(f["strength"]) * level)


## Un nemico salterà da una casella a un'altra: finché il salto non parte
## resta dov'era (lo fa partire play_jump).
func hold_jump(index: int, from: int, to: int) -> void:
	if index < 0 or index >= foes.size():
		return
	foes[index]["jump_from"] = from
	foes[index]["jump_to"] = to
	foes[index]["jump"] = 0.0


## Il salto: si raccoglie, si stacca, vola fino alla casella d'arrivo e
## riatterra. Dura JUMP_TIME secondi.
const JUMP_TIME := 1.1

func play_jump(index: int) -> void:
	if index < 0 or index >= foes.size():
		return
	var foe := foes[index]
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: foe["jump"] = v, 0.0, 1.0, JUMP_TIME)
	tween.tween_callback(func() -> void:
		foe["jump"] = 0.0
		foe["jump_from"] = -1
		foe["jump_to"] = -1)
	# L'atterraggio scuote la scena.
	get_tree().create_timer(JUMP_TIME * 0.8).timeout.connect(func() -> void:
		shake = maxf(shake, 1.2)
		_punch = maxf(_punch, 0.6))


## Un nemico attacca: arretra per caricarsi, poi si avventa.
func play_lunge(index: int = 0) -> void:
	if index < 0 or index >= foes.size():
		return
	var foe := foes[index]
	_pull(Vector3(-1.0, 0, 0))
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: foe["lunge"] = v, 0.0, -0.35, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void: foe["lunge"] = v, -0.35, 1.0, 0.08)
	tween.tween_method(func(v: float) -> void: foe["lunge"] = v, 1.0, 0.0, 0.34).set_trans(Tween.TRANS_QUAD)
	var swipe := create_tween()
	swipe.tween_interval(0.12)
	swipe.tween_method(func(v: float) -> void: foe["swipe"] = v, 0.0, 1.0, 0.08)
	swipe.tween_method(func(v: float) -> void: foe["swipe"] = v, 1.0, -0.6, 0.12)
	swipe.tween_method(func(v: float) -> void: foe["swipe"] = v, -0.6, 0.0, 0.3)
	# Mentre arretra carica il colpo: il mostro si impenna e cala le braccia
	# nell'affondo, la trivella si siede indietro e manda la punta su di giri.
	var rear := create_tween()
	rear.tween_method(func(v: float) -> void: foe["rear"] = v, 0.0, 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rear.tween_method(func(v: float) -> void: foe["rear"] = v, 1.0, 0.0, 0.08)


func _pull(direction: Vector3) -> void:
	_focus_pull = direction * 1.2
	_closeup = 1.0


func _process(delta: float) -> void:
	# Fermo immagine: per un istante tutto rallenta quasi a zero.
	if _hitstop > 0.0:
		_hitstop -= delta
		delta *= 0.06
	_player_recoil = lerpf(_player_recoil, 0.0, minf(1.0, delta * 7.0))
	time += delta
	_player_flash = maxf(0.0, _player_flash - delta * 3.5)
	for m: ShaderMaterial in _player_mats:
		m.set_shader_parameter("flash", _player_flash * 0.45)
		m.set_shader_parameter("flash_color", Kit.CORAL)
	for foe: Dictionary in foes:
		foe["recoil"] = lerpf(float(foe["recoil"]), 0.0, minf(1.0, delta * 7.0))
		foe["flash"] = maxf(0.0, float(foe["flash"]) - delta * 6.0)
		for m: ShaderMaterial in foe["mats"]:
			m.set_shader_parameter("flash", float(foe["flash"]) * 0.75)
		if foe["dead"]:
			var before := float(foe["death"])
			foe["death"] = minf(1.0, before + delta * 0.7)
			_foe_lands(foe, before)
	_guard = lerpf(_guard, 1.0 if player_block > 0 else 0.0, minf(1.0, delta * 6.0))
	_down = minf(1.0, _down + delta * 0.8) if player_dead else 0.0
	if scenario == "rail":
		_process_rail(delta)
	else:
		_process_foot(delta)
	_player_shield.visible = player_block > 0
	_player_shield.rotate_object_local(Vector3.UP, delta * 2.0)
	for foe: Dictionary in foes:
		var shield: Node3D = foe["shield"]
		shield.visible = int(foe["block"]) > 0 and not foe["dead"]
		shield.rotate_object_local(Vector3.UP, delta * 2.0)
	_update_polish(delta)
	_update_camera(delta)


func _process_rail(delta: float) -> void:
	for loop in _loops:
		var node: Node3D = loop["node"]
		node.position.x = -fposmod(scroll * float(loop["factor"]), float(loop["period"]))
	var bridge := segment == "Ponte"
	_ground.visible = not bridge
	_bridge.visible = bridge
	_tunnel.visible = segment == "Galleria"
	_curve.visible = segment == "Curva"
	_streaks.visible = speed_visual > 2.5

	# Ognuno sta sulla sua casella, sul suo binario.
	_update_lanes(delta)
	_cart["root"].position = Vector3(_player_at.x + clampf(_swing, -1.0, 2.0) * 0.22 - _player_recoil * 0.55, 0, _player_at.y)
	_cart["root"].rotation.z = _player_recoil * 0.1 - clampf(_swing, 0.0, 2.0) * 0.02
	_cart_light.position = Vector3(_player_at.x + 0.5, 3.2, _player_at.y + 2.4)

	var wheel_spin := (4.0 + speed_visual * 2.5) * delta * (0.0 if player_dead else 1.0)
	ModelsAtc.drive(_cart, {"time": time, "delta": delta, "rolling": true, "speed": speed_visual,
		"bob": Data.anim(vehicle, "bob", 1.0), "sway": Data.anim(vehicle, "sway", 1.0), "swing": _swing,
		"recoil": _player_recoil, "guard": _guard, "turbo": player_turbo, "fault": player_fault, "down": _down})
	ModelsAtc.pose(_cart_worker, _swing, time, _player_recoil, _down, _cart)
	_sparks.emitting = speed_visual > 1.5 and not player_dead
	_sparks.initial_velocity_min = 2.5 + speed_visual * 0.35
	_sparks.initial_velocity_max = 5.0 + speed_visual * 0.7
	_player_shield.position = Vector3(_player_at.x + 1.7, 1.5, _player_at.y)

	for i in foes.size():
		_process_rail_foe(foes[i], wheel_spin, delta)
	_scroll_before = scroll


## Un nemico in corsa: corre nella tua stessa direzione, col muso in avanti;
## quando attacca si butta verso di te, quando è colpito viene spinto via.
## A terra resta indietro rotolando.
func _process_rail_foe(foe: Dictionary, wheel_spin: float, delta: float) -> void:
	var d: Dictionary = foe["d"]
	var id: String = foe["model"]
	var enemy: Node3D = d["root"]
	var at: Vector2 = foe["at"]
	var center := float(MODEL_CENTER.get(id, 0.0))
	var death := float(foe["death"])
	var recoil := float(foe["recoil"])
	var lunge := float(foe["lunge"])
	var drill := id == "trivella"
	if foe["dead"] and drill:
		# La trivella non rotola via: senza più spinta resta indietro, e il
		# terreno se la porta via. Come deraglia lo decide Models.pose_drill.
		foe["wreck"] = float(foe["wreck"]) + (scroll - _scroll_before) * (smoothstep(0.1, 0.5, death) * 0.12
			+ smoothstep(0.62, 1.0, death) * 0.88)
		enemy.position = Vector3(at.x + center - float(foe["wreck"]), 0, at.y)
		enemy.rotation = Vector3(0, PI, 0)
		enemy.visible = float(foe["wreck"]) < 60.0
		if foe["smoke"] != null:
			(foe["smoke"] as CPUParticles3D).emitting = false
	elif foe["dead"]:
		enemy.position = Vector3(at.x + center - death * 9.0, -death * death * 2.0, at.y - death * 2.0)
		enemy.rotation = Vector3(death * 0.8, PI, -death * 0.9)
		enemy.visible = death < 1.0
		if foe["smoke"] != null:
			(foe["smoke"] as CPUParticles3D).emitting = false
		if d.get("smoke") is CPUParticles3D:
			(d["smoke"] as CPUParticles3D).emitting = false
	else:
		enemy.visible = true
		enemy.scale = Vector3.ONE * float(MODEL_SCALE.get(id, 1.0))
		var away := (at - _player_at).normalized()
		var toward := -away * lunge * Data.anim(id, "lunge", 3.0) * 0.5 + away * recoil * 0.7
		# La trivella sobbalza per conto suo, sulle sospensioni.
		var bob := 0.0 if drill else sin(time * 8.0 + 1.0 + float(foe["phase"])) * 0.012 * Data.anim(id, "bob", 1.0)
		enemy.rotation = Vector3(0, PI, recoil * 0.09)
		enemy.position = Vector3(at.x + center + toward.x, bob + recoil * 0.12, at.y + toward.y)
		if ModelsRotaia.IDS.has(id):
			# Cammina avanti o indietro verso la sua casella.
			var walking := clampf((float(foe["cell"]) - float(foe["cell_shown"])) * 2.0, -1.0, 1.0)
			ModelsRotaia.animate(d, {"time": time + float(foe["phase"]), "delta": delta, "speed": speed_visual,
				"charge": float(foe["rear"]), "lunge": lunge, "recoil": recoil, "step": walking, "jump": float(foe["jump"])})
		elif not drill:
			ModelsEnemies.animate(id, d, time, lunge, float(foe["swipe"]), wheel_spin, float(foe["phase"]))
	if drill:
		# Deragliando si rovescia dalla parte opposta a chi l'ha battuta.
		Models.pose_drill(d, time + float(foe["phase"]), delta, speed_visual, Data.anim("trivella", "bob", 1.0),
			Data.anim("trivella", "spin", 1.0), float(foe["rear"]), lunge, 0.0 if foe["dead"] else recoil,
			death if foe["dead"] else 0.0, 1.0 if _player_at.y >= at.y else -1.0)
	(foe["shield"] as Node3D).position = Vector3(at.x, 1.5, at.y + 1.4)
	_set_eyes(foe, Kit.CORAL if foe["attacking"] else Kit.SHIELD)


## Porta avanti la camminata da e verso il mezzo: dove sta il personaggio e
## da che parte è girato. Parte girandosi verso dove va, arriva girandosi di
## nuovo verso il nemico.
func _process_walk(delta: float) -> void:
	if _walk_length <= 0.0:
		_walk_yaw = lerp_angle(_walk_yaw, 0.0, minf(1.0, delta * 12.0)) if _walk_shown.is_zero_approx() else _walk_yaw
		return
	_walk_time += delta
	var done := clampf((_walk_time - _walk_wait) / _walk_length, 0.0, 1.0)
	var way := _walk_to - _walk_from
	_walk_shown = _walk_from + way * done
	if done > 0.0 and done < 1.0 and not _walking:
		_walking = true
		ModelsAtc.walk(_walker, true)
	_walk_yaw = lerp_angle(_walk_yaw, atan2(-way.z, way.x), minf(1.0, delta * 12.0))
	if done >= 1.0:
		_walking = false
		_walk_length = 0.0
		ModelsAtc.walk(_walker, false)


func _process_foot(delta: float) -> void:
	var w: Node3D = _walker["root"]
	_process_walk(delta)
	# Nel colpo avanza e si inclina: i piedi restano a terra (vedi stride).
	var slide := clampf(_swing, -1.0, 1.6) * Data.anim(character, "step", 0.25)
	var tilt := -clampf(_swing, -1.0, 1.6) * 0.12
	# Battuto non saltella più: cade (vedi ModelsAtc.pose).
	w.position = foot_player + _walk_shown + Vector3(slide - _player_recoil * 0.45,
		absf(sin(time * 2.2)) * 0.025 * Data.anim(character, "bounce", 1.0) * (1.0 - _down), 0)
	w.rotation = Vector3(0, _walk_yaw, tilt + _player_recoil * 0.22)
	ModelsAtc.stride(_walker, slide, tilt)
	ModelsAtc.pose(_walker, _swing, time, _player_recoil, _down)
	ModelsAtc.drive(_parked, {"time": time, "delta": delta})
	for variant in _walkers:
		if variant.has("skeleton"):
			Models.synty_pose(variant, _swing if variant == _walker else 0.0)
	_player_shield.position = foot_player + Vector3(1.2, 1.1, 0)
	_lineup_props.visible = lineup or player_variant > 0
	if lineup:
		for i in _walkers.size():
			var other: Node3D = _walkers[i]["root"]
			other.visible = true
			other.position = Vector3(-3.1 + i * 1.6, absf(sin(time * 2.2 + i)) * 0.02, 0.6)
			other.rotation = Vector3(0, -0.6, 0)

	for foe: Dictionary in foes:
		# In un luogo non ci sono nemici.
		foe["d"]["root"].visible = not lineup and site == ""
		_process_foot_foe(foe)
	for i in _glyphs.size():
		var m: ShaderMaterial = _glyphs[i].material_override
		m.set_shader_parameter("emissive", 0.55 + 0.45 * sin(time * 1.2 + i * 0.5))


## Un nemico a piedi: respira, si muove, si avventa; a terra si accascia.
func _process_foot_foe(foe: Dictionary) -> void:
	var d: Dictionary = foe["d"]
	var id: String = foe["model"]
	var root: Node3D = d["root"]
	var spot: Vector3 = foe["spot"]
	var scale := float(MODEL_SCALE.get(id, 1.0)) * float(foe["scale"])
	var death := float(foe["death"])
	var recoil := float(foe["recoil"])
	var lunge := float(foe["lunge"])
	var swipe := float(foe["swipe"])
	var t := time + float(foe["phase"])
	var monster := id == "mostro"
	if foe["dead"] and monster:
		# Il mostro non sprofonda: cade sul posto e resta lì (vedi
		# Models.pose_monster).
		root.position = spot
		root.rotation = Vector3(0, PI, 0)
		root.scale = Vector3.ONE * scale
	elif foe["dead"]:
		root.position = spot + Vector3(0, -death * 1.4, 0)
		root.rotation = Vector3(0, PI, -death * 0.9)
		root.scale = Vector3.ONE * scale * maxf(0.01, 1.0 - death * 0.25)
		root.visible = death < 1.0 and not lineup and site == ""
	else:
		root.position = spot + Vector3(-lunge * Data.anim(id, "lunge", 2.6) + recoil * 0.55, lunge * 0.3, lunge * 0.4)
		root.rotation = Vector3(0, PI, recoil * 0.12)
		root.scale = Vector3.ONE * scale
		if not monster:
			ModelsEnemies.animate(id, d, time, lunge, swipe * Data.anim(id, "swipe", 1.0), 0.0, float(foe["phase"]))
	if monster:
		Models.pose_monster(d, t, Data.anim("mostro", "breath", 1.0), Data.anim("mostro", "tendrils", 1.0), float(foe["rear"]),
			lunge, 0.0 if foe["dead"] else recoil, death if foe["dead"] else 0.0, Data.anim("mostro", "swipe", 1.3))
	(foe["shield"] as Node3D).position = root.position + Vector3(-1.9 * scale if id != "larva" else -1.0, 1.6 if id != "larva" else 0.8, 0)
	if id == "mostro":
		var pulse := 0.7 + 0.3 * sin(t * 2.4)
		d["chest_light"].light_energy = (0.0 if foe["dead"] else 4.0) * pulse
		d["chest_glow"].material_override.set_shader_parameter("strength", (0.0 if foe["dead"] else 0.3) * pulse)
		_set_eyes(foe, Color("ff7a3d") if foe["attacking"] else Color("ffd24a"))
	elif id == "custode" and foe["dead"]:
		d["core_light"].light_energy = 0.0
		d["core_glow"].material_override.set_shader_parameter("strength", 0.0)
		_set_eyes(foe, Color("ffd24a"))
	else:
		_set_eyes(foe, Color("ff7a3d") if foe["attacking"] else Color("ffd24a"))


## Un nemico battuto tocca terra: scossa, un lampo e il suo suono. Vale per
## chi ha una caduta sua (il mostro si rovescia, la trivella deraglia).
func _foe_lands(foe: Dictionary, before: float) -> void:
	var now := float(foe["death"])
	var root: Node3D = foe["d"]["root"]
	if scenario == "foot" and foe["model"] == "mostro" and before < Models.MONSTER_LANDS and now >= Models.MONSTER_LANDS:
		Sound.play("monster_fall")
		shake = maxf(shake, 1.3)
		_punch = maxf(_punch, 0.6)
		_burst_enemy.amount = 30
		_impact(_burst_enemy, root.position + Vector3(0.4, 0.3, 1.2), Kit.ROCK_LIGHT, Vector3(0, 1.0, 0.3), 0.7)
	elif scenario == "rail" and foe["model"] == "trivella" and before < Models.DRILL_LANDS and now >= Models.DRILL_LANDS:
		Sound.play("drill_derail")
		shake = maxf(shake, 1.4)
		_punch = maxf(_punch, 0.6)
		_burst_enemy.amount = 34
		_impact(_burst_enemy, root.position + Vector3(0, 0.4, 0.8), Kit.LAMP, Vector3(-0.6, 1.0, 0.3), 0.8)


## Gli occhi di un nemico: rossi se sta per attaccare, spenti se è a terra.
func _set_eyes(foe: Dictionary, color: Color) -> void:
	var pulse := 0.75 + 0.25 * sin(time * 5.0)
	var off: bool = foe["dead"]
	var d: Dictionary = foe["d"]
	for m: ShaderMaterial in foe["eye_mats"]:
		m.set_shader_parameter("base", Kit.IRON if off else color.lightened(0.25 * pulse))
		m.set_shader_parameter("emissive", 0.0 if off else 1.0)
	# Di solito l'alone è uno; la trivella ne ha due, uno per fianco.
	var glows: Array = d.get("eye_glows", [d.get("eye_glow")])
	for glow: MeshInstance3D in glows:
		if glow:
			glow.material_override.set_shader_parameter("color", color)
			glow.material_override.set_shader_parameter("strength", 0.0 if off else 0.35)
	var light: OmniLight3D = d.get("eye_light")
	if light:
		light.light_color = color
		light.light_energy = 0.0 if off else 3.0 * pulse


# --- Regia --------------------------------------------------------------------

## Ricomincia il giro dalla prima inquadratura.
func restart_tour() -> void:
	_tour_time = 0.0


## Quanto dura un giro completo, in secondi (zero se la telecamera sta ferma).
func tour_length() -> float:
	var total := 0.0
	for leg: Dictionary in _legs:
		total += float(leg["hold"]) + float(leg["move"])
	return total


func _build_legs() -> void:
	_legs = []
	var n := tour.size()
	if n < 2 or tour_mode == "fermo":
		return
	for i in (n if tour_mode == "tondo" else n - 1):
		_legs.append({"from": i, "to": (i + 1) % n, "hold": _shot_time(i, "hold", TOUR_HOLD), "move": _shot_time(i, "move", TOUR_MOVE)})
	if tour_mode == "va_e_vieni":
		# Al ritorno ogni tratto dura quanto all'andata.
		for i in range(n - 1, 0, -1):
			_legs.append({"from": i, "to": i - 1, "hold": _shot_time(i, "hold", TOUR_HOLD), "move": _shot_time(i - 1, "move", TOUR_MOVE)})
	if tour_length() <= 0.0:
		_legs = []


func _shot_time(index: int, key: String, fallback: float) -> float:
	return maxf(0.0, float((tour[index] as Dictionary).get(key, fallback)))


## Mette la telecamera dove sta il giro all'istante "at".
func _pose_tour(at: float) -> void:
	var t := fposmod(at, tour_length())
	for leg: Dictionary in _legs:
		var hold: float = leg["hold"]
		var move: float = leg["move"]
		if t < hold + move:
			# Parte e arriva piano, come un carrello da ripresa.
			var k := 0.0 if move <= 0.0 else smoothstep(0.0, 1.0, clampf((t - hold) / move, 0.0, 1.0))
			_pose_camera(tour[leg["from"]], tour[leg["to"]], k)
			return
		t -= hold + move


## Telecamera tra due inquadrature: k = 0 sulla prima, 1 sulla seconda.
func _pose_camera(from: Dictionary, to: Dictionary, k: float) -> void:
	if k <= 0.0:
		to = from
	cam_yaw = lerp_angle(float(from.get("yaw", CAM_YAW)), float(to.get("yaw", CAM_YAW)), k)
	cam_pitch = lerpf(float(from.get("pitch", CAM_PITCH)), float(to.get("pitch", CAM_PITCH)), k)
	cam_zoom = lerpf(float(from.get("zoom", 1.0)), float(to.get("zoom", 1.0)), k)
	cam_target = Vector3(lerpf(float(from.get("x", 0.0)), float(to.get("x", 0.0)), k),
		lerpf(float(from.get("y", 0.0)), float(to.get("y", 0.0)), k), 0)


## La telecamera non ruota e non scivola liberamente: se lo facesse, a ogni
## fotogramma ogni oggetto cadrebbe su pixel diversi e i bordi "striscerebbero".
## Si sposta invece a scatti di un pixel esatto; il resto del movimento, la
## frazione di pixel, viene restituito spostando l'immagine già resa.
func _update_camera(delta: float) -> void:
	_focus_pull = _focus_pull.lerp(Vector3.ZERO, minf(1.0, delta * 1.6))
	_punch = maxf(0.0, _punch - delta * 3.0)
	_closeup = maxf(0.0, _closeup - delta * 1.1)
	shake = maxf(0.0, shake - delta * 2.2)

	if not _legs.is_empty() and not (edit_view or lineup) and (tour_preview or not still):
		if not tour_paused:
			_tour_time += delta
		_pose_tour(_tour_time)
	var yaw := edit_yaw if edit_view else cam_yaw
	var pitch := edit_pitch if edit_view else cam_pitch
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.position = dir * CAM_DISTANCE
	camera.look_at(Vector3.ZERO)
	_bank = lerpf(_bank, 0.06 if (scenario == "rail" and segment == "Curva") else 0.0, minf(1.0, delta * 2.5))
	camera.rotate_object_local(Vector3.FORWARD, roundf(_bank * 100.0) / 100.0)
	var right := camera.basis.x
	var up := camera.basis.y

	# Un po' sotto il centro della scena: così in basso resta posto per le carte.
	var target := Vector3(0.2, 0.45 if scenario == "foot" else 0.1, 0.0) + cam_target + _focus_pull
	if lineup:
		target = Vector3(-1.5, 0.95, 0.6)
	_focus = _focus.lerp(target, minf(1.0, delta * 3.0))
	if edit_view:
		_focus = edit_focus
	elif still:
		_focus = target - _focus_pull
	# Deriva lenta: la scena scivola piano di lato e in su, non ruota.
	var drift := right * (sin(time * 0.19) * 0.45 + sin(time * 0.43) * 0.12) + up * sin(time * 0.13) * 0.16
	var jolt := (right * randf_range(-shake, shake) + up * randf_range(-shake, shake)) * 0.3
	if still:
		drift = Vector3.ZERO
		jolt = Vector3.ZERO
	var wanted := _focus + drift + jolt + dir * CAM_DISTANCE

	var size := 3.3 if lineup else CAM_SIZE * cam_zoom * (1.11 if scenario == "foot" else 1.0)
	if edit_view:
		size = edit_size
	elif not still:
		size *= 1.0 - smoothstep(0.0, 1.0, _closeup) * 0.14 - _punch * 0.045
		if scenario == "rail":
			size *= 1.0 + minf(speed_visual, 10.0) * 0.006
			# Si allontana quanto serve per tenere dentro entrambi.
			size *= _lane_zoom
	# Altezza inquadrata proporzionale ai pixel resi, margine compreso.
	camera.size = size * float(RENDER_SIZE.y) / 270.0
	var texel := camera.size / float(RENDER_SIZE.y)
	wanted += (-right * view_shift.x + up * view_shift.y) * texel

	var x := wanted.dot(right) / texel
	var y := wanted.dot(up) / texel
	var frac_x := x - roundf(x)
	var frac_y := y - roundf(y)
	camera.position = wanted - right * frac_x * texel - up * frac_y * texel
	pixel_offset = Vector2(-frac_x, frac_y)
	snap_cell = Vector2(roundf(x), -roundf(y))


# === Scenario sui binari ====================================================

func _build_rail() -> void:
	_rail = k.group(self)
	# Due binari affiancati: il secondo sta verso la telecamera.
	var sleepers := _loop(1.0, 1.0, _rail)
	for lane in 2:
		var lane_z := lane * LANE_GAP
		for z: float in [-0.5, 0.5]:
			k.box(_rail, Vector3(160, 0.12, 0.1), Vector3(0, Models.RAIL_TOP - 0.06, lane_z + z), Kit.STEEL, 0.4)
		for i in range(-70, 72):
			k.box(sleepers, Vector3(0.26, 0.1, 1.5), Vector3(i, 0.06, lane_z), Kit.WOOD_DARK, 0.4, Vector3.ZERO, 0.0, Kit.FLOOR)

	_build_rail_ground()
	_build_bridge()
	_build_tunnel()
	_build_curve()

	_build_lane_grid()

	_streaks = k.group(_rail)
	var lines := _loop(24.0, 2.6, _streaks)
	var rng := RandomNumberGenerator.new()
	for copy in 4:
		rng.seed = 3
		for i in 7:
			k.box(lines, Vector3(rng.randf_range(1.5, 4.0), 0.03, 0.03),
				Vector3(rng.randf_range(0, 24) + (copy - 2) * 24.0, rng.randf_range(0.6, 3.6), rng.randf_range(-2.0, 3.0)),
				Kit.CREAM, 0.0, Vector3.ZERO, 1.0)

	_dust(_rail, Vector3(-1.2, 0.05, 0), 1.2)

	# Carrello con il lavoratore dentro.
	# Il mezzo col personaggio a bordo lo costruisce _build_team.
	# Luce calda sul mezzo del giocatore: lo stacca dal fondo della miniera.
	_cart_light = k.light(_rail, Vector3(CART_X + 0.5, 3.2, 2.4), Kit.LAMP, 3.5, 6.0)
	_sparks = k.particles(_rail, Vector3(-0.68, Models.RAIL_TOP, 0.5), Kit.YELLOW, 0.07)
	_rail.remove_child(_sparks)
	_sparks.direction = Vector3(-1, 0.5, 0.15)
	_sparks.spread = 22.0
	_sparks.initial_velocity_min = 3.0
	_sparks.initial_velocity_max = 6.0
	_sparks.gravity = Vector3(0, -9, 0)
	_sparks.lifetime = 0.4
	_sparks.amount = 18
	_sparks.scale_amount_curve = _life_curve(1.0, 0.0)

	_rail_set = k.group(_rail)
	_player_shield = _shield(self, 1.2)


func _build_rail_ground() -> void:
	_ground = k.group(_rail)
	# Largo abbastanza da riempire l'inquadratura anche quando si allontana.
	k.box(_ground, Vector3(160, 1.0, 80), Vector3(0, -0.5, 0), Kit.FLOOR, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	for lane in 2:
		k.box(_ground, Vector3(160, 0.08, 2.4), Vector3(0, 0.03, lane * LANE_GAP), Color("4a3a4c"), 0.5, Vector3.ZERO, 0.0, Kit.FLOOR)
	# Gli oggetti di una scenografia scorrono col terreno.
	_rail_set_loop = _loop(SET_PERIOD, 1.0, _ground)
	# Tutto il resto è arredo: una scenografia può toglierlo.
	_ground_decor = k.group(_ground)
	var decor := _ground_decor
	# Parete di fondo a strati: ogni strato è una civiltà sepolta.
	k.box(decor, Vector3(70, 3.0, 1.2), Vector3(0, 1.5, -5.0), Color("33203c"), 0.5, Vector3.ZERO, 0.0, Kit.FLOOR)
	k.box(decor, Vector3(70, 2.4, 1.0), Vector3(0, 4.2, -5.3), Color("3c2430"), 0.5, Vector3.ZERO, 0.0, Kit.FLOOR)
	k.box(decor, Vector3(70, 6.0, 1.0), Vector3(0, 8.4, -5.7), Color("271a3c"), 0.4, Vector3.ZERO, 0.0, Kit.NAVY)
	# Tubature lungo la parete.
	k.cyl(decor, 0.16, 70, Vector3(0, 2.2, -4.3), Kit.YELLOW, 0.8, Kit.X_AXIS, -1.0, 8)
	k.cyl(decor, 0.1, 70, Vector3(0, 1.75, -4.3), Kit.RUST, 0.4, Kit.X_AXIS, -1.0, 8, 0.0, Kit.RUST_DARK)

	var rng := RandomNumberGenerator.new()
	var period := 24.0
	var wall := _loop(period, 1.0, decor)
	var props := _loop(period, 1.0, decor)
	for copy in 4:
		var ox := (copy - 2) * period
		rng.seed = 21
		# Rovine nella parete: lastre, finestre di una città sepolta, rocce.
		for i in 9:
			k.box(wall, Vector3(rng.randf_range(1.0, 3.0), rng.randf_range(0.6, 2.0), rng.randf_range(0.4, 0.9)),
				Vector3(ox + rng.randf_range(0, period), rng.randf_range(0.4, 6.5), -4.5),
				Kit.ROCK_LIGHT if rng.randf() < 0.4 else Kit.ROCK, 0.5, Vector3.ZERO, 0.0, Kit.FLOOR)
		Models.slab(k, wall, Vector3(ox + 5.0, 3.6, -4.4), Vector3(3.2, 1.6, 0.5), Vector3(0, 0, 0.15))
		Models.slab(k, wall, Vector3(ox + 17.0, 5.2, -4.6), Vector3(2.6, 2.2, 0.5), Vector3(0, 0, -0.2))
		for wdw in 5:
			var wx := ox + 9.0 + wdw * 1.1
			k.box(wall, Vector3(0.7, 1.5, 0.4), Vector3(wx, 5.0, -4.6), Kit.CONCRETE, 0.6, Vector3.ZERO, 0.0, Kit.ROCK)
			k.box(wall, Vector3(0.36, 0.9, 0.42), Vector3(wx, 5.0, -4.56), Kit.TEAL if wdw % 2 == 0 else Kit.NAVY,
				0.0, Vector3.ZERO, 0.7 if wdw % 2 == 0 else 0.0)
		k.light(wall, Vector3(ox + 11.0, 5.0, -3.4), Kit.TEAL, 3.0, 5.0)
		for b in 6:
			k.box(wall, Vector3(0.12, 0.5, 0.2), Vector3(ox + b * 4.0, 2.0, -4.42), Kit.IRON)
		k.ring(wall, 0.26, 0.06, Vector3(ox + 14.0, 2.2, -4.06), Kit.CORAL, Kit.Z_AXIS, 0.0, 0.5)
		# Cavi che pendono tra le armature.
		for c in 12:
			var t := c / 11.0
			k.box(wall, Vector3(0.74, 0.05, 0.05), Vector3(ox + c * 0.727, 4.3 - sin(t * PI) * 0.8, -3.0), Kit.RUBBER,
				0.0, Vector3(0, 0, -cos(t * PI) * 0.35))
		# Armature con lanterna: una su tre è spenta e storta.
		for f in 3:
			Models.lantern_frame(k, props, ox + f * 8.0, f != 1, f == 1)
		# Relitti e scarti lungo la galleria.
		Models.barrel(k, props, Vector3(ox + 2.0, 0, -3.4), Kit.CORAL)
		Models.barrel(k, props, Vector3(ox + 2.7, 0, -3.7), Kit.YELLOW)
		Models.barrel(k, props, Vector3(ox + 3.4, 0, -2.6), Kit.STEEL_DARK, true)
		Models.crate(k, props, Vector3(ox + 10.5, 0, -3.5), 0.8, 0.3)
		Models.crate(k, props, Vector3(ox + 11.3, 0, -3.3), 0.55, -0.4)
		Models.crate(k, props, Vector3(ox + 10.6, 0.8, -3.5), 0.5, 0.8)
		Models.bones(k, props, Vector3(ox + 14.5, 0, -2.2))
		Models.slab(k, props, Vector3(ox + 19.0, 0.3, -2.8), Vector3(2.0, 0.3, 1.4), Vector3(0.1, 0.4, 0.12))
		# Un carrello ribaltato.
		var wreck := k.group(props, Vector3(ox + 21.5, 0.5, -3.0), Vector3(1.4, 0.5, 0.1))
		k.box(wreck, Vector3(1.8, 0.8, 1.1), Vector3.ZERO, Kit.RUST, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
		k.cyl(wreck, 0.28, 0.1, Vector3(0.6, -0.5, 0.5), Kit.STEEL, 0.6, Kit.Z_AXIS)
		k.cyl(wreck, 0.28, 0.1, Vector3(-0.6, -0.5, 0.5), Kit.STEEL, 0.6, Kit.Z_AXIS)
		# Secondo binario abbandonato, a tratti.
		for s in 16:
			if s % 7 != 5:
				k.box(props, Vector3(0.24, 0.08, 1.4), Vector3(ox + s * 1.5, 0.04, 3.4), Kit.WOOD_DARK, 0.5,
					Vector3(0, rng.randf_range(-0.15, 0.15), 0), 0.0, Kit.FLOOR)
		k.box(props, Vector3(9.0, 0.1, 0.09), Vector3(ox + 5.0, 0.13, 2.95), Kit.RUST, 0.5, Vector3.ZERO, 0.0, Kit.RUST_DARK)
		k.box(props, Vector3(6.0, 0.1, 0.09), Vector3(ox + 4.0, 0.13, 3.85), Kit.RUST, 0.5, Vector3(0, 0.03, 0), 0.0, Kit.RUST_DARK)
		k.box(props, Vector3(5.0, 0.1, 0.09), Vector3(ox + 17.0, 0.13, 3.85), Kit.RUST, 0.5, Vector3(0, -0.05, 0.02), 0.0, Kit.RUST_DARK)
		# Crepe luminose e pozze: il pianeta sotto il pavimento.
		for c in 5:
			k.box(props, Vector3(rng.randf_range(0.5, 1.4), 0.02, 0.07),
				Vector3(ox + rng.randf_range(0, period), 0.012, rng.randf_range(1.4, 4.6) * (1.0 if c % 2 == 0 else -0.6)),
				Kit.TEAL, 0.0, Vector3(0, rng.randf_range(0, 3), 0), 0.9)
		k.box(props, Vector3(1.6, 0.02, 1.0), Vector3(ox + 7.0, 0.011, 2.0), Color("1f6b6b"), 0.0, Vector3(0, 0.4, 0), 0.35)
		Models.rubble(k, props, Vector3(ox + 6.0, 0, -2.4), rng, 6, 1.6)
		Models.rubble(k, props, Vector3(ox + 16.0, 0, 2.6), rng, 7, 2.0)
		Models.rubble(k, props, Vector3(ox + 23.0, 0, -2.0), rng, 4, 1.2)


func _build_bridge() -> void:
	_bridge = k.group(_rail)
	k.box(_bridge, Vector3(70, 0.22, 2.2), Vector3(0, -0.1, 0), Kit.WOOD_DARK, 0.4, Vector3.ZERO, 0.0, Kit.FLOOR)
	var trestle := _loop(3.0, 1.0, _bridge)
	for i in range(-11, 13):
		var x := i * 3.0
		for z: float in [-0.95, 0.95]:
			k.box(trestle, Vector3(0.28, 16, 0.28), Vector3(x, -8.2, z), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
			k.box(trestle, Vector3(3.4, 0.16, 0.16), Vector3(x + 1.5, -1.8, z), Kit.WOOD_DARK, 0.0, Vector3(0, 0, 0.75))
			k.box(trestle, Vector3(3.4, 0.16, 0.16), Vector3(x + 1.5, -1.8, z), Kit.WOOD_DARK, 0.0, Vector3(0, 0, -0.75))
			k.box(trestle, Vector3(0.1, 0.9, 0.1), Vector3(x, 0.5, z * 1.2), Kit.RUST, 0.4)
		k.box(trestle, Vector3(0.2, 0.2, 2.2), Vector3(x, -3.2, 0), Kit.WOOD_DARK)
		k.box(trestle, Vector3(3.0, 0.07, 0.07), Vector3(x + 1.5, 0.9, 1.14), Kit.RUBBER, 0.0, Vector3(0, 0, 0.06 * (i % 2)))
		k.box(trestle, Vector3(3.0, 0.07, 0.07), Vector3(x + 1.5, 0.9, -1.14), Kit.RUBBER)
	# Pilastri di roccia lontani e il bagliore che sale dal fondo.
	var pillars := _loop(20.0, 0.35, _bridge)
	var rng := RandomNumberGenerator.new()
	for copy in 5:
		rng.seed = 5
		for i in 4:
			var px := rng.randf_range(0, 20) + (copy - 2) * 20.0
			var pz := rng.randf_range(-16, -6)
			k.box(pillars, Vector3(rng.randf_range(2, 4), 30, rng.randf_range(2, 4)), Vector3(px, rng.randf_range(-8, -2), pz),
				Kit.ROCK, 0.5, Vector3.ZERO, 0.0, Kit.FLOOR)
			k.crystal(pillars, 0.5, 2.4, Vector3(px + 1.2, 6.0, pz + 2.2), Vector3(0.4, 0, -0.5))
	k.glow(_bridge, Vector3(2, -10, -6), 34.0, Kit.TEAL, 0.3)
	k.glow(_bridge, Vector3(-6, -8, 2), 16.0, Kit.TEAL, 0.22)
	k.light(_bridge, Vector3(0, -2.5, 3), Kit.TEAL, 6.0, 9.0)


func _build_tunnel() -> void:
	_tunnel = k.group(_rail)
	var stone := Color("3b4270")
	var ribs := _loop(2.4, 1.0, _tunnel)
	for i in range(-14, 16):
		var x := i * 2.4
		k.box(ribs, Vector3(0.5, 4.4, 0.5), Vector3(x, 2.2, -2.5), stone, 0.5, Vector3.ZERO, 0.0, Kit.FLOOR)
		k.box(ribs, Vector3(0.5, 0.5, 1.6), Vector3(x, 4.5, -1.9), stone.lightened(0.1), 0.5, Vector3(0.5, 0, 0), 0.0, Kit.FLOOR)
		k.box(ribs, Vector3(2.4, 0.5, 0.4), Vector3(x + 1.2, 1.2 + (i % 3) * 1.2, -2.7), stone.darkened(0.25), 0.5,
			Vector3.ZERO, 0.0, Kit.FLOOR)


func _build_curve() -> void:
	_curve = k.group(_rail)
	var signs := _loop(5.0, 1.0, _curve)
	for i in range(-7, 9):
		var x := i * 5.0
		k.box(signs, Vector3(0.14, 2.0, 0.14), Vector3(x, 1.0, -1.9), Kit.IRON, 0.4)
		k.box(signs, Vector3(1.3, 0.85, 0.1), Vector3(x, 2.2, -1.9), Kit.YELLOW, 0.7)
		for c: float in [-0.25, 0.25]:
			k.box(signs, Vector3(0.46, 0.13, 0.12), Vector3(x + c, 2.36, -1.84), Kit.NAVY, 0.0, Vector3(0, 0, -0.8))
			k.box(signs, Vector3(0.46, 0.13, 0.12), Vector3(x + c, 2.04, -1.84), Kit.NAVY, 0.0, Vector3(0, 0, 0.8))


# === Scenario a piedi =======================================================

## Sala in rovina di una civiltà sepolta: il fine corsa del binario, un portale
## con un occhio inciso che pulsa, colonne spezzate, e la tana del mostro.
func _build_foot() -> void:
	_foot = k.group(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	k.box(_foot, Vector3(60, 1.0, 40), Vector3(0, -0.72, 0), Color("17122a"))
	# Pavimento a lastre sconnesse, con qualche buco.
	for ix in range(-7, 8):
		for iz in range(-4, 5):
			if rng.randf() < 0.1:
				continue
			var tone := Kit.FLOOR.lightened(0.06) if (ix + iz) % 2 == 0 else Kit.ROCK
			k.box(_foot, Vector3(1.84, 0.3, 1.84), Vector3(ix * 1.9, -0.15 + rng.randf_range(-0.05, 0.03), iz * 1.9 - 0.4),
				tone, 0.55, Vector3(rng.randf_range(-0.02, 0.02), 0, rng.randf_range(-0.02, 0.02)), 0.0, Kit.FLOOR.darkened(0.3))
	for c in 9:
		k.box(_foot, Vector3(rng.randf_range(0.6, 1.8), 0.03, 0.08),
			Vector3(rng.randf_range(-9, 9), 0.02, rng.randf_range(-5, 5)), Kit.TEAL, 0.0, Vector3(0, rng.randf_range(0, 3), 0), 0.9)

	_foot_floor = _foot.get_children()
	# Tutto il resto è arredo: una scenografia può toglierlo.
	_foot_decor = k.group(_foot)
	_foot_set = k.group(_foot)
	# Parete di blocchi antichi.
	for row in 6:
		for col in range(-8, 9):
			if rng.randf() < 0.12 and row > 2:
				continue
			k.box(_foot_decor, Vector3(2.5, 1.56, 1.0 + rng.randf_range(0.0, 0.5)),
				Vector3(col * 2.6 + (1.3 if row % 2 == 0 else 0.0), 0.8 + row * 1.6, -8.0),
				Color("2f2248") if rng.randf() < 0.6 else Color("3a2a52"), 0.5, Vector3.ZERO, 0.0, Color("1a1430"))
	# Portale con l'occhio inciso.
	k.box(_foot_decor, Vector3(5.2, 8.0, 0.8), Vector3(1.0, 4.0, -7.2), Color("1b1636"), 0.4, Vector3.ZERO, 0.0, Kit.NAVY)
	k.box(_foot_decor, Vector3(6.2, 0.7, 1.2), Vector3(1.0, 8.2, -7.1), Kit.CONCRETE, 0.6, Vector3.ZERO, 0.0, Kit.ROCK)
	for x: float in [-1.9, 3.9]:
		k.box(_foot_decor, Vector3(0.7, 8.0, 1.2), Vector3(x, 4.0, -7.1), Kit.CONCRETE, 0.6, Vector3.ZERO, 0.0, Kit.ROCK)
	_glyphs.append(k.ring(_foot_decor, 1.3, 0.12, Vector3(1.0, 4.6, -6.76), Kit.TEAL, Kit.Z_AXIS, 1.0))
	_glyphs.append(k.ring(_foot_decor, 0.55, 0.14, Vector3(1.0, 4.6, -6.76), Kit.TEAL, Kit.Z_AXIS, 1.0))
	for a in 10:
		var ang := a * TAU / 10.0
		_glyphs.append(k.box(_foot_decor, Vector3(0.7, 0.1, 0.06), Vector3(1.0 + cos(ang) * 1.95, 4.6 + sin(ang) * 1.95, -6.78),
			Kit.TEAL, 0.0, Vector3(0, 0, ang), 1.0))
	for y: float in [1.0, 1.6, 2.2]:
		_glyphs.append(k.box(_foot_decor, Vector3(2.8 - y * 0.6, 0.1, 0.06), Vector3(1.0, y, -6.78), Kit.TEAL, 0.0, Vector3.ZERO, 1.0))
	for m: MeshInstance3D in _glyphs:
		m.material_override = m.material_override.duplicate()
	k.glow(_foot_decor, Vector3(1.0, 4.6, -6.5), 9.0, Kit.TEAL, 0.16)
	k.light(_foot_decor, Vector3(1.0, 4.4, -5.2), Kit.TEAL, 5.0, 9.0)
	k.box(_foot_decor, Vector3(6.0, 0.3, 2.0), Vector3(1.0, 0.15, -6.2), Kit.CONCRETE, 0.6, Vector3.ZERO, 0.0, Kit.ROCK)
	k.box(_foot_decor, Vector3(7.0, 0.16, 2.6), Vector3(1.0, 0.05, -5.8), Kit.CONCRETE.darkened(0.2), 0.6, Vector3.ZERO, 0.0, Kit.ROCK)

	# Colonne: una intera, due spezzate con i rocchi a terra.
	_pillar(Vector3(-5.6, 0, -5.4), 7.5)
	_pillar(Vector3(7.4, 0, -5.2), 2.6)
	_pillar(Vector3(-10.4, 0, -2.0), 4.0)
	k.cyl(_foot_decor, 0.6, 2.4, Vector3(8.6, 0.6, -2.6), Kit.CONCRETE, 0.6, Vector3(PI / 2.0, 0.7, 0), -1.0, 8, 0.0, Kit.ROCK)
	k.cyl(_foot_decor, 0.6, 1.4, Vector3(6.2, 0.6, -3.4), Kit.CONCRETE, 0.6, Vector3(PI / 2.0, -0.3, 0), -1.0, 8, 0.0, Kit.ROCK)

	# Fine corsa del binario, con il carrello parcheggiato.
	for z: float in [-0.5, 0.5]:
		k.box(_foot_decor, Vector3(9.0, 0.12, 0.1), Vector3(-9.6, Models.RAIL_TOP - 0.06, -2.6 + z), Kit.STEEL, 0.5)
	for i in 9:
		k.box(_foot_decor, Vector3(0.26, 0.1, 1.5), Vector3(-13.6 + i, 0.06, -2.6), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
	k.box(_foot_decor, Vector3(0.3, 1.0, 1.5), Vector3(-5.0, 0.5, -2.6), Kit.WOOD_DARK, 0.4)
	k.box(_foot_decor, Vector3(0.1, 0.5, 1.3), Vector3(-5.18, 0.7, -2.6), Kit.CORAL, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	k.box(_foot_decor, Vector3(1.0, 0.14, 0.14), Vector3(-4.6, 0.4, -2.0), Kit.WOOD_DARK, 0.0, Vector3(0, 0, 0.7))
	k.box(_foot_decor, Vector3(1.0, 0.14, 0.14), Vector3(-4.6, 0.4, -3.2), Kit.WOOD_DARK, 0.0, Vector3(0, 0, 0.7))
	Models.barrel(k, _foot_decor, Vector3(-8.6, 0, -0.6), Kit.CORAL)
	Models.barrel(k, _foot_decor, Vector3(-9.3, 0, -0.9), Kit.YELLOW, true)
	Models.crate(k, _foot_decor, Vector3(-7.6, 0, -0.5), 0.7, 0.4)

	# Lampada da campo vicino al lavoratore.
	for a in 3:
		var ang := a * TAU / 3.0
		k.cyl(_foot_decor, 0.03, 1.5, Vector3(-4.6 + cos(ang) * 0.25, 0.7, 2.4 + sin(ang) * 0.25), Kit.IRON, 0.0,
			Vector3(sin(ang) * 0.35, 0, -cos(ang) * 0.35))
	k.box(_foot_decor, Vector3(0.24, 0.32, 0.24), Vector3(-4.6, 1.5, 2.4), Kit.LAMP, 0.0, Vector3.ZERO, 1.0)
	k.box(_foot_decor, Vector3(0.32, 0.06, 0.32), Vector3(-4.6, 1.7, 2.4), Kit.IRON)
	var lamp_glow := k.glow(_foot_decor, Vector3(-4.6, 1.5, 2.7), 2.6, Kit.LAMP, 0.45)
	_add_flicker(k.light(_foot_decor, Vector3(-4.4, 1.9, 2.2), Kit.LAMP, 5.0, 8.0), lamp_glow, 0.3)

	# La tana: cristalli, una gabbia toracica enorme, ossa, catene.
	for c: Array in [[7.2, 2.0, 2.6, 0.5, 0.1], [7.9, 1.3, 3.0, 0.4, -0.4], [6.6, 1.1, 3.3, 0.36, 0.5],
			[8.3, 0.9, 2.2, 0.3, -0.7], [7.4, 0.7, 1.9, 0.26, 0.8], [-1.0, 0.8, -4.6, 0.26, 0.3], [-1.5, 0.5, -4.3, 0.2, -0.5]]:
		k.crystal(_foot_decor, c[3], c[1] * 1.6, Vector3(c[0], c[1] * 0.7, c[2]), Vector3(c[4] * 0.5, 0, c[4]))
	k.light(_foot_decor, Vector3(7.2, 2.2, 3.0), Kit.TEAL, 5.0, 6.5)
	k.glow(_foot_decor, Vector3(7.3, 1.6, 3.2), 5.0, Kit.TEAL, 0.25)
	for i in 5:
		var rx := 4.6 + i * 0.75
		for s: float in [-1.0, 1.0]:
			k.box(_foot_decor, Vector3(0.14, 1.9, 0.16), Vector3(rx, 0.9, -3.6 + s * 1.0), Kit.BONE, 0.5, Vector3(s * 0.25, 0, 0.1), 0.0, Kit.ROCK)
			k.box(_foot_decor, Vector3(0.14, 1.1, 0.16), Vector3(rx + 0.1, 2.0, -3.6 + s * 0.5), Kit.BONE, 0.5, Vector3(s * 1.0, 0, 0.1), 0.0, Kit.ROCK)
	k.cyl(_foot_decor, 0.12, 4.4, Vector3(6.2, 2.4, -3.6), Kit.BONE, 0.5, Kit.X_AXIS, -1.0, 6, 0.0, Kit.ROCK)
	Models.bones(k, _foot_decor, Vector3(4.6, 0, 2.6))
	Models.bones(k, _foot_decor, Vector3(1.4, 0, -3.6))
	Models.bones(k, _foot_decor, Vector3(5.8, 0, 0.9))
	Models.rubble(k, _foot_decor, Vector3(7.6, 0, -4.2), rng, 9, 1.6, Kit.CONCRETE)
	Models.rubble(k, _foot_decor, Vector3(-3.0, 0, -5.4), rng, 7, 1.8, Kit.CONCRETE)
	Models.rubble(k, _foot_decor, Vector3(0.0, 0, 4.4), rng, 6, 3.0)
	Models.slab(k, _foot_decor, Vector3(-7.0, 0.35, 3.4), Vector3(2.2, 0.3, 1.5), Vector3(0.12, 0.5, 0.1))
	for ch: Array in [[-2.5, -4.0, 5.2], [3.6, -5.0, 6.4], [9.0, -1.0, 4.4], [-8.0, -4.6, 6.0]]:
		k.box(_foot_decor, Vector3(0.07, 14.0 - ch[2], 0.07), Vector3(ch[0], ch[2] + (14.0 - ch[2]) / 2.0, ch[1]), Kit.IRON, 0.4)
		k.box(_foot_decor, Vector3(0.24, 0.3, 0.08), Vector3(ch[0] + 0.06, ch[2] - 0.1, ch[1]), Kit.RUST, 0.4)

	_dust(_foot, Vector3(0.15, 0.25, 0.1), 0.35)

	_build_team()
	_lineup_props = k.group(_foot)
	_lineup_props.visible = false
	if Models.synty_available():
		_walkers.append(Models.synty_worker(k, _foot, false))
		_walkers.append(Models.synty_worker(k, _foot, true))
		# Oggetti del pacchetto, rivestiti con la nostra resa e tavolozza.
		Models.synty_prop(k, _lineup_props, "SM_PolygonCity_Veh_Car_Small_01", Vector3(-5.6, 0, 2.8), 0.9, 1.0, 0.8)
		Models.synty_prop(k, _lineup_props, "SM_Generic_TreeDead_01", Vector3(-4.8, 0, -1.2), 0.6, 1.3)
		Models.synty_prop(k, _lineup_props, "SM_Generic_TreeDead_01", Vector3(1.2, 0, -4.2), 2.1, 1.0)
		Models.synty_prop(k, _lineup_props, "SM_Generic_TreeStump_01", Vector3(-0.6, 0, 3.0), 0.0, 1.2)
		Models.synty_prop(k, _lineup_props, "SM_Generic_Small_Rocks_03", Vector3(0.6, 0, -2.2), 0.3, 1.5)
		Models.synty_prop(k, _lineup_props, "SM_Generic_Small_Rocks_01", Vector3(-3.6, 0, 2.6), 1.3, 1.3)
		Models.synty_prop(k, _lineup_props, "SM_Generic_Small_Rocks_05", Vector3(4.6, 0, 2.6), 2.0, 1.5)
		Models.synty_prop(k, _lineup_props, "SM_PolygonPrototype_Prop_Crate_03", Vector3(-1.4, 0, -2.0), 0.5, 1.0)
		Models.synty_prop(k, _lineup_props, "SM_PolygonPrototype_Prop_Crate_03", Vector3(-1.5, 1.0, -2.1), 0.9, 0.8)
	_walker = _walkers[0]


func _pillar(pos: Vector3, height: float) -> void:
	k.box(_foot_decor, Vector3(1.7, 0.5, 1.7), pos + Vector3(0, 0.25, 0), Kit.CONCRETE, 0.6, Vector3.ZERO, 0.0, Kit.ROCK)
	k.cyl(_foot_decor, 0.6, height, pos + Vector3(0, 0.5 + height / 2.0, 0), Kit.CONCRETE, 0.6, Vector3.ZERO, -1.0, 8, 0.0, Kit.ROCK)
	for y in int(height / 1.5):
		k.cyl(_foot_decor, 0.64, 0.1, pos + Vector3(0, 1.4 + y * 1.5, 0), Kit.CONCRETE.darkened(0.2), 0.5, Vector3.ZERO, -1.0, 8, 0.0, Kit.ROCK)
	if height > 6.0:
		k.box(_foot_decor, Vector3(1.8, 0.5, 1.8), pos + Vector3(0, 0.75 + height, 0), Kit.CONCRETE, 0.6, Vector3.ZERO, 0.0, Kit.ROCK)


# === Pezzi comuni ===========================================================

## Macchia scura sotto i personaggi: li tiene ancorati al terreno.
func _shadow(_parent: Node3D, _size: Vector3, _offset: Vector3 = Vector3.ZERO) -> void:
	pass  # le ombre vere bastano; lasciato per poterle rinforzare in futuro


func _shield(parent: Node3D, radius: float) -> Node3D:
	var ring := k.ring(parent, radius, 0.07, Vector3.ZERO, Kit.SHIELD, Kit.X_AXIS, 1.0)
	for a in 6:
		var dir := Vector3(cos(a * TAU / 6.0), 0, sin(a * TAU / 6.0))
		k.box(ring, Vector3(0.18, 0.18, 0.18), dir * (radius - 0.03), Kit.CREAM, 0.0, Vector3.ZERO, 1.0)
	return ring


## Pulviscolo che attraversa la scena.
func _dust(parent: Node3D, drift: Vector3, speed: float) -> void:
	var p := k.particles(parent, Vector3(0, 3.0, 0), Kit.CREAM, 0.05)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, 3, 6)
	p.direction = drift.normalized()
	p.spread = 30.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3.ZERO
	p.lifetime = 7.0
	p.amount = 46
	p.preprocess = 7.0
	p.emitting = true


## Gruppo di oggetti che scorre e si ripete ogni "period" unità.
func _loop(period: float, factor: float, parent: Node3D) -> Node3D:
	var node := k.group(parent)
	_loops.append({"node": node, "period": period, "factor": factor})
	return node
