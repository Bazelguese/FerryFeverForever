extends Control
## Apre uno scontro vero e ne salva un'immagine: serve a controllare l'aspetto
## senza giocare. Non fa parte del gioco.
##
##   godot --path . res://proposte/scatto.tscn -- rail junking turbodiesel69 /percorso/uscita.png [carta]
##
## Il primo argomento è la schermata: rail, foot, menu, mazzo oppure mappa.
## Con l'ultimo il puntatore viene portato sopra la carta indicata.

const Main := preload("res://scripts/main.gd")
const Game := preload("res://scripts/game.gd")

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
	main.scenario = "rail" if args[0] in ["mazzo", "menu"] else args[0]
	main.character = args[1]
	main.vehicle = args[2]
	add_child(main)


func _process(_delta: float) -> void:
	frames += 1
	if frames == 150 and args.size() > 4:
		main.card_views[int(args[4])]._on_hover(true)
	if frames == 150 and args[0] in ["mazzo", "menu"]:
		main.menu.character = args[1]
		main.menu.vehicle = args[2]
		main.menu.rebuild()
		if args[0] == "mazzo":
			main.menu._toggle_deck(true)
	if frames == 60 and args[0] == "mappa":
		main._on_team_confirmed(args[1], args[2], "rail")
	if frames == 200:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[3])
		get_tree().quit()
