extends Control
## Apre uno scontro vero e ne salva un'immagine: serve a controllare l'aspetto
## senza giocare. Non fa parte del gioco.
##
##   godot --path . res://proposte/scatto.tscn -- rail junking turbodiesel69 /percorso/uscita.png [carta]
##
## Il primo argomento è la schermata: rail, foot, menu, mazzo oppure mappa.
## Con l'ultimo il puntatore viene portato sopra la carta indicata.
## "scontro=predoni" (o un altro di Config.ENCOUNTERS) sceglie i nemici;
## "velocita=7" e "carte=sgasata_nera,frenata" mettono quella velocità e quella
## mano, per guardare i numeri del momento sulle carte;
## "mossa=2" fa partire i nemici da quel punto delle loro mosse da pilota;
## "bersaglio" sceglie la prima carta che vuole un bersaglio e mostra la scelta.

const Main := preload("res://scripts/main.gd")
const Game := preload("res://scripts/game.gd")

const UI_SIZE := Vector2(480, 270)

var frames := 0
var args: PackedStringArray
var main: Control


func _ready() -> void:
	args = OS.get_cmdline_user_args()
	if args[0] == "mappa":
		main = Game.new()
		main.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(main)
		return
	main = Main.new()
	main.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.embedded = args[0] not in ["mazzo", "menu"]
	main.scenario = "rail" if args[0] in ["mazzo", "menu", "film"] else args[0]
	main.character = args[1]
	main.vehicle = args[2]
	for arg in args:
		if arg.begins_with("scontro="):
			main.encounter = arg.trim_prefix("scontro=")
	add_child(main)


func _process(_delta: float) -> void:
	frames += 1
	if frames == 140:
		for arg in args:
			if arg.begins_with("velocita="):
				main.combat.speed = int(arg.trim_prefix("velocita="))
			elif arg.begins_with("carte="):
				main.combat.set_hand(Array(arg.trim_prefix("carte=").split(",")))
			elif arg.begins_with("mossa="):
				for enemy: Dictionary in main.combat.enemies:
					enemy["drive_index"] = int(arg.trim_prefix("mossa=")) % maxi(1, (enemy["drive"] as Array).size())
		if main.get("combat") != null:
			main.combat.changed.emit()
	if frames == 150 and args.size() > 4 and args[4].is_valid_int():
		main.card_views[int(args[4])]._on_hover(true)
	if frames > 150 and "sopra" in args and not main.hud.enemy_rects.is_empty():
		# Come se il puntatore fosse sopra un nemico.
		main.hud.peek_enemy = 1
	if frames == 150 and "reliquie" in args:
		main.relic_toggle.pressed.emit()
	if frames == 150 and "bersaglio" in args:
		for i in main.card_views.size():
			if main.combat.needs_target(i) and main.combat.can_play(i):
				main._on_card_chosen(main.card_views[i])
				var alive: Array = main.combat.alive_enemies()
				var rect: Rect2 = main.hud.enemy_rects[alive[alive.size() - 1]]
				Input.warp_mouse(rect.get_center() * 4.0)
				break
	if frames == 150 and args[0] in ["mazzo", "menu"]:
		main.menu.character = args[1]
		main.menu.vehicle = args[2]
		main.menu.rebuild()
		if args[0] == "mazzo":
			main.menu._toggle_deck(true)
	if frames == 60 and args[0] == "mappa":
		main._on_team_confirmed(args[1], args[2], "rail")
	if args[0] == "film":
		_film()
		return
	if frames == 200:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[3])
		get_tree().quit()


## Gioca da solo qualche carta e passa il turno, per riprendere un filmato:
##   godot --path . --write-movie film.avi --fixed-fps 30 res://proposte/scatto.tscn -- film junkiddo atsniffer42b
func _film() -> void:
	var views: Array = main.card_views
	match frames:
		70, 150, 330, 400:
			if not views.is_empty():
				views[mini(1, views.size() - 1)]._on_hover(true)
		105, 185, 365, 435:
			if not views.is_empty():
				main._on_card_chosen(views[mini(1, views.size() - 1)])
		240, 500:
			main.combat.end_turn()
		560:
			main._open_pile(0)
		640:
			main.pile_view.visible = false
		1100:
			get_tree().quit()
