extends SceneTree
## Ricava "scheletro_umano.scn" da un personaggio del pacchetto KayKit
## "Adventurers" (licenza CC0): tiene solo lo scheletro e le animazioni, senza
## forme né immagini. Serve solo se si vuole rifare il file.
##
##   godot --headless --path . --script res://modelli/estrai_scheletro.gd -- /percorso/Knight.glb
##
## Il file .glb si prende da
##   https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0

const OUT := "res://modelli/scheletro_umano.scn"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Manca il percorso del file .glb")
		quit(1)
		return
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(args[0], state) != OK:
		push_error("Non riesco a leggere " + args[0])
		quit(1)
		return
	var scene: Node = document.generate_scene(state)
	scene.name = "Scheletro"
	# Via le forme e i loro agganci: restano le ossa e le animazioni.
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false) + scene.find_children("*", "BoneAttachment3D", true, false):
		node.get_parent().remove_child(node)
		node.free()
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	for node: Node in [skeleton.get_parent(), skeleton, player]:
		node.owner = scene
	var packed := PackedScene.new()
	packed.pack(scene)
	var error := ResourceSaver.save(packed, OUT, ResourceSaver.FLAG_COMPRESS)
	print("Scritto ", OUT, " (", error, "): ", skeleton.get_bone_count(), " ossa, ", player.get_animation_list().size(), " animazioni")
	scene.free()
	quit()
