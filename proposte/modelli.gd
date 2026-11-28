extends Control
## Tavole di confronto fra i modi di fare i modelli. Non fa parte del gioco:
## mette nella resa vera (ombre a fasce, contorno, tavolozza) un modello
## costruito a codice accanto a uno importato da file, con scheletro e
## animazioni registrate.
##
##   godot --path . res://proposte/modelli.tscn -- resa /percorso/uscita.png
##
## Il primo argomento è la tavola. Le prime quattro confrontano un modello a
## codice con uno importato: resa, colpo, repertorio, film. Le altre due
## confrontano Junkiddo com'era (mosso da perni) con Junkiddo appeso a uno
## scheletro (puppet.gd): scheletro, film-scheletro.
##   godot --path . --write-movie film.avi --fixed-fps 30 res://proposte/modelli.tscn -- film
##
## I modelli importati di prova NON sono nel repository (la cartella Assets/ è
## esclusa). Sono quattro personaggi di KayKit "Adventurers", licenza CC0, da
## mettere in Assets/prova_cc0/ (Knight.glb e gli altri):
##   https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0
## Senza quei file le tavole mostrano solo il modello a codice.

const UI := preload("res://scripts/ui.gd")
const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const ModelsAtc := preload("res://scripts/models_atc.gd")
const Puppet := preload("res://scripts/puppet.gd")
const Palette := preload("res://scripts/palette.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

const PACK := "res://Assets/prova_cc0/"
## I personaggi del pacchetto sono alti circa il doppio dei nostri.
const PACK_SCALE := 0.62
## Pixel per metro: nella vetrina del menu e nello scontro a piedi.
const SHOWCASE_PPM := 52.0
const COMBAT_PPM := 31.0
## Pezzi del pacchetto da togliere: ne arrivano addosso più d'uno per mano.
const SPARE := ["1H_Sword_Offhand", "Rectangle_Shield", "Round_Shield", "Spike_Shield", "2H_Sword"]
## Le fasi del colpo a codice (vedi play_swing in stage3d.gd).
const SWING_PHASES := [0.0, -0.7, 0.9, 1.9, -0.5]
const CHOP_PHASES := [0.0, 0.22, 0.4, 0.52, 0.8]

var board := "resa"
var out_path := ""
var frames := 0
var k := Kit.new()
## Ogni riga è una scena sua: {"rect", "ppm", "figures"}.
var rows: Array = []
## Scritte da disegnare: [testo, centro x, riga di base, colore]. I titoli
## (color ambra) usano il carattere a spaziatura fissa, le altre quello piccolo.
var notes: Array = []
var film_time := 0.0
var clock := 0.0
var film_label := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		board = args[0]
	if args.size() > 1:
		out_path = args[1]
	match board:
		"colpo":
			_board_strike()
		"repertorio":
			_board_library()
		"film":
			_board_film()
		"scheletro":
			_board_puppet()
		"film-scheletro":
			_board_puppet_film()
		_:
			_board_look()


static func pack_available() -> bool:
	return ResourceLoader.exists(PACK + "Knight.glb")


# --- Le tavole ---------------------------------------------------------------

func _board_look() -> void:
	var kinds := ["codice", "importato", "rilavorato", "ibrido"]
	var names := ["A CODICE (JUNKIDDO)", "IMPORTATO COM'E'", "IMPORTATO, RITINTO", "IMPORTATO + PEZZI A CODICE"]
	notes.append(["STESSA RESA, QUATTRO MODI DI FARE UN PERSONAGGIO", 240.0, 11.0, UI.AMBER])
	var big := _row(Rect2(0, 16, 480, 138), SHOWCASE_PPM, 0.34)
	var small := _row(Rect2(0, 180, 480, 72), COMBAT_PPM, 0.3)
	for i in 4:
		var x := 60.0 + i * 120.0
		_place(big, kinds[i], x)
		_place(small, kinds[i], x)
		notes.append([names[i], x, 165.0, UI.BONE])
	notes.append(["GRANDI COME NELLA VETRINA DEL MENU", 240.0, 176.0, UI.DIM])
	notes.append(["GRANDI COME NELLO SCONTRO A PIEDI", 240.0, 263.0, UI.DIM])


func _board_strike() -> void:
	notes.append(["IL COLPO, FERMATO IN CINQUE MOMENTI", 240.0, 11.0, UI.AMBER])
	var code := _row(Rect2(0, 16, 480, 108), 44.0, 0.36)
	var bones := _row(Rect2(0, 140, 480, 108), 44.0, 0.36)
	for i in 5:
		var x := 48.0 + i * 96.0
		var a := _place(code, "codice", x)
		a["swing"] = SWING_PHASES[i]
		var b := _place(bones, "rilavorato", x)
		_freeze(b, "1H_Melee_Attack_Chop", CHOP_PHASES[i])
	notes.append(["A CODICE: RUOTANO BUSTO, TESTA, BRACCIO, AVAMBRACCIO E ARMA. LE GAMBE RESTANO FERME", 240.0, 135.0, UI.BONE])
	notes.append(["CON SCHELETRO: ANIMAZIONE REGISTRATA SU 41 OSSA, GAMBE E PESO COMPRESI", 240.0, 259.0, UI.BONE])


func _board_library() -> void:
	notes.append(["OTTO DELLE 76 ANIMAZIONI CHE ARRIVANO GIA' FATTE COL PERSONAGGIO", 240.0, 11.0, UI.AMBER])
	var clips := [["Walking_A", 0.3, "CAMMINA"], ["Running_A", 0.2, "CORRE"], ["Hit_A", 0.2, "COLPITO"], ["Block", 0.5, "PARA"],
		["Dodge_Backward", 0.2, "SCHIVA"], ["Throw", 0.45, "LANCIA"], ["Cheer", 0.5, "ESULTA"], ["Death_A", 0.75, "CADE"]]
	for r in 2:
		var row := _row(Rect2(0, 16 + r * 124, 480, 106), 44.0, 0.36)
		for i in 4:
			var clip: Array = clips[r * 4 + i]
			var x := 60.0 + i * 120.0
			var f := _place(row, "rilavorato", x)
			_freeze(f, clip[0], float(clip[1]) * _length(f, clip[0]))
			notes.append([clip[2], x, 133.0 + r * 124.0, UI.BONE])


func _board_film() -> void:
	var row := _row(Rect2(0, 16, 480, 226), 62.0, 0.3)
	_place(row, "codice", 100.0)
	_place(row, "rilavorato", 240.0)
	_place(row, "ibrido", 380.0)
	notes.append(["A CODICE", 100.0, 11.0, UI.BONE])
	notes.append(["IMPORTATO, RITINTO", 240.0, 11.0, UI.BONE])
	notes.append(["IMPORTATO + PEZZI A CODICE", 380.0, 11.0, UI.BONE])


## Junkiddo com'era e Junkiddo sullo scheletro: fermi, e poi nel colpo.
func _board_puppet() -> void:
	notes.append(["JUNKIDDO: GLI STESSI PEZZI, APPESI A UNO SCHELETRO", 240.0, 11.0, UI.AMBER])
	var big := _row(Rect2(0, 16, 190, 138), SHOWCASE_PPM, 0.34)
	_place(big, "codice", 50.0)
	_place(big, "burattino", 140.0)
	notes.append(["PRIMA", 50.0, 163.0, UI.BONE])
	notes.append(["DOPO", 140.0, 163.0, UI.BONE])
	var small := _row(Rect2(0, 172, 190, 80), COMBAT_PPM, 0.3)
	_place(small, "codice", 50.0)
	_place(small, "burattino", 140.0)
	notes.append(["ALLA MISURA DELLO SCONTRO", 95.0, 262.0, UI.DIM])
	var strike := _row(Rect2(194, 16, 286, 112), 44.0, 0.36)
	var other := _row(Rect2(194, 140, 286, 112), 44.0, 0.36)
	var clips := [["Walking_A", 0.3, "CAMMINA"], ["Hit_A", 0.25, "COLPITO"], ["Cheer", 0.5, "ESULTA"], ["Death_A", 0.8, "CADE"]]
	for i in 4:
		var x := 36.0 + i * 71.0
		var a := _place(strike, "burattino", x)
		_freeze(a, "1H_Melee_Attack_Chop", [0.2, 0.4, 0.5, 0.62][i])
		var b := _place(other, "burattino", x)
		_freeze(b, clips[i][0], float(clips[i][1]) * _length(b, clips[i][0]))
		notes.append([clips[i][2], 194.0 + x, 262.0, UI.BONE])
	notes.append(["IL COLPO, DOPO: SI MUOVONO ANCHE GAMBE E BACINO", 337.0, 137.0, UI.BONE])


func _board_puppet_film() -> void:
	var row := _row(Rect2(0, 16, 480, 226), 62.0, 0.3)
	_place(row, "codice", 150.0)
	_place(row, "burattino", 330.0)
	notes.append(["PRIMA: MOSSO DA PERNI", 150.0, 11.0, UI.BONE])
	notes.append(["DOPO: APPESO A UNO SCHELETRO", 330.0, 11.0, UI.BONE])


# --- Una riga: scena, luce, telecamera ---------------------------------------

func _row(rect: Rect2, ppm: float, look_height: float) -> Dictionary:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(rect.size)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 120.0
	camera.size = rect.size.y / ppm
	world.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("161b46")
	camera.environment = env
	var pitch := 0.5
	var target := Vector3(0, camera.size * look_height, 0)
	camera.position = target + Vector3(0, sin(pitch), cos(pitch)) * 30.0
	camera.look_at(target)
	_add_outline_pass(camera)

	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	world.add_child(sun)
	sun.look_at_from_position(Vector3(-5.5, 10, 7), Vector3.ZERO)
	k.box(world, Vector3(60, 0.1, 30), Vector3(0, -0.05, 0), Kit.FLOOR, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	k.light(world, Vector3(-3.0, 2.2, 3.0), Kit.LAMP, 4.0, 12.0)
	k.light(world, Vector3(4.0, 2.6, -2.0), Kit.TEAL, 4.0, 12.0)

	var screen := TextureRect.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.position = rect.position
	screen.size = rect.size
	var post := ShaderMaterial.new()
	post.shader = POST
	Palette.apply(post)
	screen.material = post
	add_child(screen)

	var row := {"rect": rect, "ppm": ppm, "world": world, "figures": []}
	rows.append(row)
	return row


## Rettangolo a tutto schermo che disegna il contorno (vedi outline.gdshader).
func _add_outline_pass(camera: Camera3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.custom_aabb = AABB(Vector3.ONE * -10000.0, Vector3.ONE * 20000.0)
	var material := ShaderMaterial.new()
	material.shader = OUTLINE
	material.render_priority = -100
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 16384.0
	camera.add_child(node)
	node.position = Vector3(0, 0, -1)


# --- I personaggi ------------------------------------------------------------

## Mette un personaggio nella riga, alla colonna "x" (in pixel della tavola).
func _place(row: Dictionary, kind: String, x: float) -> Dictionary:
	var rect: Rect2 = row["rect"]
	var holder := k.group(row["world"], Vector3((x - rect.size.x / 2.0) / float(row["ppm"]), 0, 0))
	# Di tre quarti, girato verso destra come il giocatore nello scontro.
	holder.rotation.y = -0.9
	var f := {"kind": kind, "holder": holder, "swing": 0.0}
	if kind == "codice":
		f["model"] = ModelsAtc.junkiddo_perni(k, holder)
		k.make_unique(f["model"]["root"])
	elif kind == "burattino":
		f["model"] = ModelsAtc.character(k, holder, "junkiddo")
		k.make_unique(f["model"]["root"])
	elif pack_available():
		_imported(f, holder, kind)
	row["figures"].append(f)
	return f


func _imported(f: Dictionary, holder: Node3D, kind: String) -> void:
	var scene: Node3D = load(PACK + "Knight.glb").instantiate()
	scene.scale = Vector3.ONE * PACK_SCALE
	scene.rotation.y = PI / 2.0  # il pacchetto guarda +z, i nostri +x
	holder.add_child(scene)
	var hide: Array = SPARE.duplicate()
	if kind == "ibrido":
		hide.append_array(["Knight_Helmet", "Knight_Cape", "1H_Sword", "Badge_Shield"])
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = not hide.has(String(mesh.name))
	match kind:
		"importato":
			k.toonify(scene, 0.0, 0.0, Color.WHITE, Kit.RUST, 1.0)
		"rilavorato":
			k.toonify(scene, 0.5, 0.6, Color(0.78, 0.88, 1.2), Kit.RUST, 1.0, 0.3)
		"ibrido":
			k.toonify(scene, 0.3, 1.0, Color(1.3, 0.42, 0.3), Kit.RUST_DARK, 1.0, 0.0)
			_gear(scene)
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	for clip: String in ["Idle", "Walking_A"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.play("Idle")
	f["scene"] = scene
	f["player"] = player


## La nostra attrezzatura, costruita a codice e appesa alle ossa del modello
## importato: pentola e occhialoni sulla testa, tanica sulla schiena, piede di
## porco in mano. Si muove con lo scheletro senza altro lavoro.
func _gear(scene: Node3D) -> void:
	var head: Node3D = scene.find_child("head", true, false)
	var chest: Node3D = scene.find_child("chest", true, false)
	var hand: Node3D = scene.find_child("handslot_r", true, false)
	# Pentola per elmetto, col manico.
	k.lathe(head, [Vector2(0.5, 0.0), Vector2(0.51, 0.22), Vector2(0.45, 0.38), Vector2(0.12, 0.43)], Vector3(0, 0.74, -0.04),
		Kit.STEEL, 0.7, Vector3(-0.12, 0, 0), 12)
	k.lathe(head, [Vector2(0.56, 0.0), Vector2(0.56, 0.05)], Vector3(0, 0.74, -0.04), Kit.STEEL_DARK, 0.5, Vector3(-0.12, 0, 0), 12)
	k.cyl(head, 0.045, 0.5, Vector3(0, 0.88, -0.78), Kit.IRON, 0.3, Kit.Z_AXIS)
	# Occhialoni accesi.
	for x: float in [-0.21, 0.21]:
		k.cyl(head, 0.19, 0.14, Vector3(x, 0.5, 0.47), Kit.IRON, 0.2, Kit.Z_AXIS, -1.0, 8)
		k.cyl(head, 0.14, 0.04, Vector3(x, 0.5, 0.55), Kit.TEAL, 0.0, Kit.Z_AXIS, -1.0, 8, 1.0)
	k.glow(head, Vector3(0, 0.5, 0.8), 1.2, Kit.TEAL, 0.25)
	# Tanica sulla schiena con le due fiale.
	k.box(chest, Vector3(0.62, 0.74, 0.34), Vector3(0, 0.1, -0.5), Kit.YELLOW, 0.7)
	k.cyl(chest, 0.08, 0.14, Vector3(0.14, 0.52, -0.5), Kit.CORAL)
	for x: float in [-0.4, 0.4]:
		k.cyl(chest, 0.09, 0.62, Vector3(x, 0.1, -0.5), Kit.TEAL, 0.0, Vector3.ZERO, -1.0, 6, 0.8)
	# Piede di porco.
	k.tube(hand, PackedVector3Array([Vector3(0, -0.35, 0), Vector3(0, 1.3, 0), Vector3(0, 1.5, 0.08), Vector3(0, 1.58, 0.3),
		Vector3(0, 1.45, 0.42)]), [0.055, 0.055, 0.06, 0.055, 0.025], Vector3.ZERO, Kit.YELLOW, 0.6, 5)


func _length(f: Dictionary, clip: String) -> float:
	if f.has("model") and f["model"].has("puppet"):
		return (f["model"]["puppet"]["source"] as AnimationLibrary).get_animation(clip).length
	if not f.has("player"):
		return 1.0
	return (f["player"] as AnimationPlayer).get_animation(clip).length


## Ferma un personaggio importato in un punto preciso di un'animazione.
func _freeze(f: Dictionary, clip: String, at: float) -> void:
	if f.has("model") and f["model"].has("puppet"):
		Puppet.act(f["model"]["puppet"], clip, 1.0, at, 0.0)
		f["frozen"] = true
		return
	if not f.has("player"):
		return
	var player: AnimationPlayer = f["player"]
	player.play(clip)
	player.seek(at, true)
	player.pause()
	f["frozen"] = true


# --- Movimento ---------------------------------------------------------------

func _process(delta: float) -> void:
	frames += 1
	clock += delta
	if board.begins_with("film"):
		_film(delta)
	for row: Dictionary in rows:
		for f: Dictionary in row["figures"]:
			if not f.has("model") or f.has("frozen"):
				continue
			# Le stesse mosse che fa la scena dello scontro a piedi.
			var swing: float = f["swing"]
			var recoil: float = f.get("recoil", 0.0)
			var root: Node3D = f["model"]["root"]
			root.position.x = clampf(swing, -1.0, 1.6) * 0.25 - recoil * 0.45
			root.rotation.z = -clampf(swing, -1.0, 1.6) * 0.12 + recoil * 0.22
			ModelsAtc.pose(f["model"], swing, 1.0 if board == "colpo" else clock, recoil)
	queue_redraw()
	if not board.begins_with("film") and frames == 90 and out_path != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_path)
		get_tree().quit()


## Filmato: le stesse azioni, una dopo l'altra, per tutti i personaggi.
func _film(delta: float) -> void:
	var before := film_time
	film_time += delta
	var cues := [[1.5, "COLPO"], [3.2, "COLPO"], [5.0, "COLPITO"], [7.0, "CAMMINA"], [10.0, "ESULTA"], [12.0, "CADE"]]
	for cue: Array in cues:
		if before < float(cue[0]) and film_time >= float(cue[0]):
			_cue(cue[1])
	for f: Dictionary in rows[0]["figures"]:
		f["recoil"] = lerpf(f.get("recoil", 0.0), 0.0, minf(1.0, delta * 7.0))
	if film_time > 14.5:
		get_tree().quit()


func _cue(action: String) -> void:
	film_label = action
	var clips := {"COLPO": "1H_Melee_Attack_Chop", "COLPITO": "Hit_A", "CAMMINA": "Walking_A", "ESULTA": "Cheer", "CADE": "Death_A"}
	for f: Dictionary in rows[0]["figures"]:
		if f.has("model"):
			# Colpo e contraccolpo arrivano dalla scena, come nello scontro.
			match action:
				"COLPO":
					var tween := create_tween()
					tween.tween_method(func(v: float) -> void: f["swing"] = v, 0.0, -0.7, 0.09)
					tween.tween_method(func(v: float) -> void: f["swing"] = v, -0.7, 2.0, 0.06)
					tween.tween_method(func(v: float) -> void: f["swing"] = v, 2.0, -0.5, 0.1)
					tween.tween_method(func(v: float) -> void: f["swing"] = v, -0.5, 0.0, 0.25)
				"COLPITO":
					f["recoil"] = 0.8
			if not f["model"].has("puppet"):
				continue
			var p: Dictionary = f["model"]["puppet"]
			match action:
				"CAMMINA":
					Puppet.idle(p, "Walking_A")
					get_tree().create_timer(2.4).timeout.connect(func() -> void: Puppet.idle(p, "Idle", 1.4))
				"ESULTA":
					Puppet.act(p, "Cheer")
				"CADE":
					Puppet.act(p, "Death_A", 1.0, 0.0, 0.06, true)
		elif f.has("player"):
			var player: AnimationPlayer = f["player"]
			player.play(clips[action], 0.12)
			if action == "CAMMINA":
				get_tree().create_timer(2.6).timeout.connect(func() -> void: player.play("Idle", 0.2))
			elif action != "CADE":
				player.queue("Idle")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), UI.BLACK)
	for note: Array in notes:
		var value: String = note[0]
		if note[3] == UI.AMBER:
			UI.mono_text(self, float(note[1]) - UI.mono_width(value) / 2.0, note[2], value, note[3])
		else:
			var w := UI.width(UI.small(), value, UI.SMALL)
			draw_string(UI.small(), Vector2(roundf(float(note[1]) - w / 2.0), note[2]), value, HORIZONTAL_ALIGNMENT_LEFT, -1,
				UI.SMALL, note[3])
	if board.begins_with("film"):
		var hint := "FERMI" if film_label == "" else film_label
		if film_label in ["CAMMINA", "ESULTA", "CADE"]:
			hint += "  (PRIMA QUESTA MOSSA NON ESISTEVA)" if board == "film-scheletro" else "  (A CODICE QUESTA MOSSA NON ESISTE)"
		UI.mono_text(self, 240.0 - UI.mono_width(hint) / 2.0, 258.0, hint, UI.BONE)
	if not pack_available():
		var missing := "MANCANO I FILE DI PROVA IN ASSETS/PROVA_CC0: SI VEDE SOLO IL MODELLO A CODICE"
		UI.mono_text(self, 240.0 - UI.mono_width(missing) / 2.0, 22.0, missing, UI.RED)
