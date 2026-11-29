extends RefCounted
## Burattino: uno scheletro umano con animazioni registrate, a cui si appendono
## i pezzi costruiti a codice (kit.gd). Il personaggio resta fatto di solidi
## rigidi, come gli altri modelli, ma gambe, busto, braccia e testa si muovono
## con le animazioni dello scheletro.
##
## Scheletro e animazioni vengono da KayKit "Adventurers" (licenza CC0, vedi
## modelli/LICENZA.txt). Lo scheletro originale è tozzo: qui gli si cambiano
## le misure per farlo combaciare con le proporzioni di ciascun personaggio,
## e le animazioni si adattano di conseguenza.
##
## Le misure ("shape") sono nello spazio del personaggio: x avanti, y in alto,
## z verso la sua destra, a braccia aperte. Quelle di un lato valgono per il
## destro; il sinistro è speculare.
##   {"id": "junkiddo", "hips": Vector3, "spine": Vector3, "chest": Vector3, "head": Vector3,
##    "shoulder": Vector3, "upper_arm": 0.3, "forearm": 0.3,
##    "hip_joint": Vector3, "thigh": 0.33, "shin": 0.37, "arm_tuck": 0.4}
## "arm_tuck" (in radianti) avvicina le braccia ai fianchi in tutte le
## animazioni: nate per un corpo largo, su uno magro le terrebbero troppo aperte.
##
## Per un corpo che non sta dritto come una persona (un mostro gobbo, con le
## zampe piegate all'indietro) si aggiungono:
##   "turns": {osso: Basis}  di quanto è girato a riposo ogni osso, nello
##                           spazio del personaggio, rispetto alla posa a
##                           braccia aperte; dal padre al figlio. Vale in
##                           tutte le animazioni.
##   "ratio": 2.5            quanto si amplifica il su e giù del bacino, se
##                           quello ricavato dalla lunghezza delle gambe non
##                           va bene (gambe piegate: sono più corte di quanto
##                           misurano).

const SOURCE := "res://modelli/scheletro_umano.scn"

## Dallo spazio del personaggio (guarda +x) a quello dello scheletro (guarda +z).
const TO_SKELETON := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
## Animazioni che girano in tondo; le altre si fermano alla fine.
const LOOPS := ["Idle", "Unarmed_Idle", "2H_Melee_Idle", "Walking_A", "Walking_B", "Walking_C", "Walking_Backwards",
	"Running_A", "Running_B", "Running_Strafe_Left", "Running_Strafe_Right", "Blocking", "Spellcasting", "Jump_Idle",
	"Sit_Chair_Idle", "Sit_Floor_Idle", "Lie_Idle", "1H_Ranged_Aiming", "2H_Ranged_Aiming", "2H_Melee_Attack_Spinning"]

## Animazioni già adattate, per ogni personaggio: {id: AnimationLibrary}.
static var _libraries := {}


## Costruisce lo scheletro con le misure date, dentro "parent".
static func build(parent: Node3D, shape: Dictionary) -> Dictionary:
	var scene: Node3D = (load(SOURCE) as PackedScene).instantiate()
	scene.rotation.y = PI / 2.0
	parent.add_child(scene)
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	# Il tempo lo dà chi anima il personaggio (vedi tick): così segue i fermo
	# immagine della scena.
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	# Dove stanno le giunture: prima com'erano, poi con le nuove misure.
	var before := {}
	for i in skeleton.get_bone_count():
		before[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i)
	var at := {}
	for bone: String in ["hips", "spine", "chest", "head"]:
		at[bone] = TO_SKELETON * (shape[bone] as Vector3)
	for side: String in ["l", "r"]:
		var mirror := Vector3(1, 1, 1.0 if side == "r" else -1.0)
		at["upperarm." + side] = TO_SKELETON * ((shape["shoulder"] as Vector3) * mirror)
		_chain(at, before, ["upperarm." + side, "lowerarm." + side, "wrist." + side, "hand." + side, "handslot." + side],
			[float(shape["upper_arm"]), float(shape["forearm"])])
		at["upperleg." + side] = TO_SKELETON * ((shape["hip_joint"] as Vector3) * mirror)
		_chain(at, before, ["upperleg." + side, "lowerleg." + side, "foot." + side, "toes." + side],
			[float(shape["thigh"]), float(shape["shin"])])

	var rest := {"root": before["root"]}
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		if not at.has(bone):
			continue
		var parent_bone := skeleton.get_bone_name(skeleton.get_bone_parent(i))
		rest[bone] = Transform3D((before[bone] as Transform3D).basis, at[bone])
		skeleton.set_bone_rest(i, (rest[parent_bone] as Transform3D).affine_inverse() * rest[bone])
		skeleton.reset_bone_pose(i)

	var legs_before: float = before["upperleg.r"].origin.y - before["foot.r"].origin.y
	var legs_now: float = at["upperleg.r"].y - at["foot.r"].y
	var p := {"scene": scene, "skeleton": skeleton, "player": player, "rest": rest, "frames": {},
		"id": str(shape["id"]), "ratio": float(shape.get("ratio", legs_now / legs_before)),
		"arm_tuck": float(shape.get("arm_tuck", 0.0)), "offsets": {},
		"hips_before": (before["hips"] as Transform3D).origin, "hips_now": at["hips"],
		"idle": "", "last": -1.0, "busy": 0.0}
	# La postura: per ogni osso girato, la rotazione da aggiungere a ogni
	# fotogramma di ogni animazione, nello spazio dell'osso padre.
	var posture := _local_turns(p, shape.get("turns", {}))
	for bone: String in posture:
		var at_rest := skeleton.get_bone_rest(skeleton.find_bone(bone)).basis.get_rotation_quaternion()
		p["offsets"][bone] = (posture[bone] as Quaternion) * at_rest.inverse()
	if not _libraries.has(p["id"]):
		_libraries[p["id"]] = AnimationLibrary.new()
	for name in player.get_animation_library_list():
		p["source"] = player.get_animation_library(name)
		player.remove_animation_library(name)
	player.add_animation_library("", _libraries[p["id"]])
	return p


## Le giunture di un arto: le prime due lunghezze sono date, il resto segue
## la stessa scala. Le direzioni restano quelle dello scheletro originale.
static func _chain(at: Dictionary, before: Dictionary, bones: Array, lengths: Array) -> void:
	var scale := 1.0
	for i in range(1, bones.size()):
		var step: Vector3 = before[bones[i]].origin - before[bones[i - 1]].origin
		if i - 1 < lengths.size():
			scale = float(lengths[i - 1]) / step.length()
		at[bones[i]] = (at[bones[i - 1]] as Vector3) + step * scale


# --- Dove appendere i pezzi --------------------------------------------------

static func _attachment(p: Dictionary, bone: String) -> BoneAttachment3D:
	var node := BoneAttachment3D.new()
	(p["skeleton"] as Skeleton3D).add_child(node)
	node.bone_name = bone
	return node


## Gruppo attaccato a un osso in cui i pezzi si mettono con le coordinate del
## personaggio fermo a braccia aperte: va bene per bacino, busto, testa, gambe
## e piedi, che in quella posa stanno come nel modello di sempre.
static func body(p: Dictionary, bone: String) -> Node3D:
	var key := "body:" + bone
	if not p["frames"].has(key):
		var group := Node3D.new()
		_attachment(p, bone).add_child(group)
		group.transform = (p["rest"][bone] as Transform3D).affine_inverse() * Transform3D(TO_SKELETON, Vector3.ZERO)
		p["frames"][key] = group
	return p["frames"][key]


## Come body, ma con l'origine nella giuntura: per i pezzi che si descrivono
## meglio a partire da lì (un piede dalla caviglia).
static func joint_frame(p: Dictionary, bone: String) -> Node3D:
	var key := "joint:" + bone
	if not p["frames"].has(key):
		var group := Node3D.new()
		body(p, bone).add_child(group)
		group.position = TO_SKELETON.inverse() * (p["rest"][bone] as Transform3D).origin
		p["frames"][key] = group
	return p["frames"][key]


## Gruppo attaccato a un osso lungo, con l'origine nella giuntura e il pezzo
## che pende verso -y, come un braccio lungo il fianco: x resta "avanti".
static func limb(p: Dictionary, bone: String, toward: String) -> Node3D:
	var key := "limb:" + bone
	if not p["frames"].has(key):
		var from: Vector3 = TO_SKELETON.inverse() * (p["rest"][bone] as Transform3D).origin
		var to: Vector3 = TO_SKELETON.inverse() * (p["rest"][toward] as Transform3D).origin
		var y := -(to - from).normalized()
		var x := (Vector3.RIGHT - y * Vector3.RIGHT.dot(y)).normalized()
		var frame := Transform3D(Basis(x, y, x.cross(y)), from)
		var group := Node3D.new()
		_attachment(p, bone).add_child(group)
		group.transform = (p["rest"][bone] as Transform3D).affine_inverse() * Transform3D(TO_SKELETON, Vector3.ZERO) * frame
		p["frames"][key] = group
	return p["frames"][key]


## Gruppo nel palmo di una mano ("l" o "r"): ciò che si impugna cresce lungo y.
static func grip(p: Dictionary, side: String) -> Node3D:
	var key := "grip:" + side
	if not p["frames"].has(key):
		p["frames"][key] = _attachment(p, "handslot." + side)
	return p["frames"][key]


# --- Animazioni --------------------------------------------------------------

## L'animazione con quel nome, adattata alle misure di questo personaggio: le
## ossa tengono le loro nuove lunghezze, e il bacino sale e scende in
## proporzione alle gambe (così i piedi restano a terra).
static func _clip(p: Dictionary, name: String) -> bool:
	var library: AnimationLibrary = _libraries[p["id"]]
	if library.has_animation(name):
		return true
	var source: AnimationLibrary = p["source"]
	if not source.has_animation(name):
		push_warning("Burattino: animazione sconosciuta " + name)
		return false
	var clip: Animation = source.get_animation(name).duplicate()
	var ratio: float = p["ratio"]
	for track in range(clip.get_track_count() - 1, -1, -1):
		if clip.track_get_type(track) != Animation.TYPE_POSITION_3D:
			continue
		var bone := str(clip.track_get_path(track)).get_slice(":", 1)
		if bone == "hips" or bone == "root":
			var before: Vector3 = p["hips_before"] if bone == "hips" else Vector3.ZERO
			var now: Vector3 = p["hips_now"] if bone == "hips" else Vector3.ZERO
			for key in clip.track_get_key_count(track):
				var value: Vector3 = clip.track_get_key_value(track, key)
				clip.track_set_key_value(track, key, now + (value - before) * ratio)
		else:
			clip.remove_track(track)
	# Qualche osso (polsi, mani) in certe animazioni non ha una traccia sua:
	# gliela si dà, ferma a riposo, così ogni animazione comanda tutte le ossa
	# e non resta in giro la posa di quella precedente.
	var skeleton: Skeleton3D = p["skeleton"]
	var prefix := str(clip.track_get_path(0)).get_slice(":", 0) + ":"
	var moved := {}
	for track in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			moved[str(clip.track_get_path(track)).get_slice(":", 1)] = true
	for bone: String in p["rest"]:
		if moved.has(bone):
			continue
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath(prefix + bone))
		clip.rotation_track_insert_key(track, 0.0, skeleton.get_bone_rest(skeleton.find_bone(bone)).basis.get_rotation_quaternion())
	var offsets: Dictionary = p["offsets"]
	if not offsets.is_empty():
		for track in clip.get_track_count():
			if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
				continue
			var bone := str(clip.track_get_path(track)).get_slice(":", 1)
			if not offsets.has(bone):
				continue
			for key in clip.track_get_key_count(track):
				clip.track_set_key_value(track, key, (offsets[bone] as Quaternion) * (clip.track_get_key_value(track, key) as Quaternion))
	var tuck: float = p["arm_tuck"]
	if tuck != 0.0:
		for track in clip.get_track_count():
			if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
				continue
			var bone := str(clip.track_get_path(track)).get_slice(":", 1)
			if not bone.begins_with("upperarm."):
				continue
			# Il busto, a riposo, non è girato: l'asse "avanti" è z per entrambi.
			var turn := Quaternion(Vector3(0, 0, 1), tuck if bone.ends_with(".r") else -tuck)
			for key in clip.track_get_key_count(track):
				clip.track_set_key_value(track, key, turn * (clip.track_get_key_value(track, key) as Quaternion))
	clip.loop_mode = Animation.LOOP_LINEAR if LOOPS.has(name) else Animation.LOOP_NONE
	library.add_animation(name, clip)
	return true


## La rotazione rispetto al padre di ogni osso girato. "turns" è {osso: Basis}:
## di quanto è girato, nello spazio del personaggio, rispetto alla posa a
## braccia aperte. Un figlio elencato dopo il padre tiene conto del suo giro.
static func _local_turns(p: Dictionary, turns: Dictionary) -> Dictionary:
	var skeleton: Skeleton3D = p["skeleton"]
	var turned := {}
	var local := {}
	for bone: String in turns:
		var turn: Basis = TO_SKELETON * (turns[bone] as Basis) * TO_SKELETON.inverse()
		turned[bone] = turn * (p["rest"][bone] as Transform3D).basis
		var parent_bone := skeleton.get_bone_name(skeleton.get_bone_parent(skeleton.find_bone(bone)))
		var parent_basis: Basis = turned[parent_bone] if turned.has(parent_bone) else (p["rest"][parent_bone] as Transform3D).basis
		local[bone] = (parent_basis.inverse() * (turned[bone] as Basis)).get_rotation_quaternion()
	return local


## Cambia un'animazione per questo personaggio: le ossa indicate restano
## ferme in una posa sua (per esempio l'arma appoggiata alla spalla), il
## resto continua a muoversi. "turns" è {osso: Basis}: di quanto è girato
## quell'osso, nello spazio del personaggio, rispetto a quando sta a braccia
## aperte. Vanno elencati dal padre al figlio.
static func hold(p: Dictionary, name: String, turns: Dictionary) -> void:
	if not _clip(p, name):
		return
	var clip: Animation = (_libraries[p["id"]] as AnimationLibrary).get_animation(name)
	if clip.has_meta("held"):
		return
	clip.set_meta("held", true)
	var local := _local_turns(p, turns)
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := str(clip.track_get_path(track)).get_slice(":", 1)
		if not local.has(bone):
			continue
		while clip.track_get_key_count(track) > 1:
			clip.track_remove_key(track, clip.track_get_key_count(track) - 1)
		clip.track_set_key_value(track, 0, local[bone])


## L'animazione di fondo, che riprende dopo ogni azione. Con "now" interrompe
## quello che il personaggio sta facendo (per rialzarlo dopo una caduta).
static func idle(p: Dictionary, name: String, speed: float = 1.0, now: bool = false) -> void:
	if not _clip(p, name):
		return
	p["idle"] = name
	p["idle_speed"] = speed
	if now:
		p["busy"] = 0.0
		p["stay"] = false
	if p["busy"] <= 0.0:
		(p["player"] as AnimationPlayer).play(name, 0.2, speed)


## Un'azione: parte subito, poi si torna all'animazione di fondo. "from" salta
## l'inizio (in secondi dell'animazione), "speed" la accelera. Con "stay" il
## personaggio resta dov'è arrivato (una caduta).
static func act(p: Dictionary, name: String, speed: float = 1.0, from: float = 0.0, blend: float = 0.06,
		stay: bool = false) -> void:
	if not _clip(p, name):
		return
	var player: AnimationPlayer = p["player"]
	player.play(name, blend, speed)
	if from > 0.0:
		player.seek(from, true)
	p["busy"] = (player.current_animation_length - from) / speed
	p["stay"] = stay


## Fa avanzare le animazioni fino al tempo "time" della scena.
static func tick(p: Dictionary, time: float) -> void:
	var delta := 0.0 if p["last"] < 0.0 else clampf(time - float(p["last"]), 0.0, 0.25)
	p["last"] = time
	var player: AnimationPlayer = p["player"]
	if p["busy"] > 0.0:
		p["busy"] = float(p["busy"]) - delta
		if p["busy"] <= 0.0 and p["idle"] != "" and not bool(p.get("stay", false)):
			player.play(p["idle"], 0.18, float(p.get("idle_speed", 1.0)))
	player.advance(delta)


## Dove si trova una giuntura adesso, nello spazio del gruppo che contiene lo
## scheletro (lo stesso in cui sono date le misure).
static func joint(p: Dictionary, bone: String) -> Vector3:
	var skeleton: Skeleton3D = p["skeleton"]
	return TO_SKELETON.inverse() * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
