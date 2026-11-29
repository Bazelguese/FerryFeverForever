extends Control
## Tavole di confronto fra un personaggio costruito a codice e uno importato da
## file. Non fa parte del gioco: sono servite a decidere come fare i modelli
## (vedi DA_FARE.md), e restano per rifare la prova con altri file.
##
##   godot --path . res://proposte/modelli.tscn -- resa /percorso/uscita.png
##
## Il primo argomento è la tavola: resa (i personaggi nella resa del gioco) o
## repertorio (alcune delle animazioni che arrivano col personaggio importato).
##
## I modelli importati di prova NON sono nel repository (la cartella Assets/ è
## esclusa). Sono quattro personaggi di KayKit "Adventurers", licenza CC0, da
## mettere in Assets/prova_cc0/ (Knight.glb e gli altri):
##   https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0
## Senza quei file le tavole mostrano solo il modello a codice.
##
## Le altre immagini e i filmati in anteprima/proposte-modelli/ (colpo, film,
## scheletro) mettevano a confronto i personaggi mossi da perni, che non
## esistono più: restano come ricordo e non si possono rifare da qui.

const UI := preload("res://scripts/ui.gd")
const Kit := preload("res://scripts/kit.gd")
const ModelsAtc := preload("res://scripts/models_atc.gd")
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

var board := "resa"
var out_path := ""
var frames := 0
var clock := 0.0
var k := Kit.new()
## Ogni riga è una scena sua: {"rect", "ppm", "world", "figures"}.
var rows: Array = []
## Scritte da disegnare: [testo, centro x, riga di base, colore]. I titoli
## (color ambra) usano il carattere a spaziatura fissa, le altre quello piccolo.
var notes: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		board = args[0]
	if args.size() > 1:
		out_path = args[1]
	if board == "repertorio":
		_board_library()
	else:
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
			if f.has("player"):
				var player: AnimationPlayer = f["player"]
				player.play(clip[0])
				player.seek(float(clip[1]) * player.current_animation_length, true)
				player.pause()
			notes.append([clip[2], x, 133.0 + r * 124.0, UI.BONE])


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
	var f := {"kind": kind, "holder": holder}
	if kind == "codice":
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
	player.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	player.play("Idle")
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


# --- Movimento e scritte -----------------------------------------------------

func _process(delta: float) -> void:
	frames += 1
	clock += delta
	for row: Dictionary in rows:
		for f: Dictionary in row["figures"]:
			if f.has("model"):
				ModelsAtc.pose(f["model"], 0.0, clock)
	queue_redraw()
	if frames == 90 and out_path != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_path)
		get_tree().quit()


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
	if not pack_available():
		var missing := "MANCANO I FILE DI PROVA IN ASSETS/PROVA_CC0: SI VEDE SOLO IL MODELLO A CODICE"
		UI.mono_text(self, 240.0 - UI.mono_width(missing) / 2.0, 22.0, missing, UI.RED)
