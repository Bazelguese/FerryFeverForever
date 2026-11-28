extends Control
## Apre uno scontro vero e ne salva un'immagine: serve a controllare l'aspetto
## senza giocare. Non fa parte del gioco.
##
##   godot --path . res://proposte/scatto.tscn -- rail junking turbodiesel69 /percorso/uscita.png [carta]
##
## Con l'ultimo argomento il puntatore viene portato sopra la carta indicata.

const Main := preload("res://scripts/main.gd")

var frames := 0
var args: PackedStringArray
var main: Control


func _ready() -> void:
	args = OS.get_cmdline_user_args()
	main = Main.new()
	main.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.embedded = args[0] != "mazzo"
	main.scenario = "rail" if args[0] == "mazzo" else args[0]
	main.character = args[1]
	main.vehicle = args[2]
	add_child(main)


func _process(_delta: float) -> void:
	frames += 1
	if frames == 150 and args.size() > 4:
		main.card_views[int(args[4])]._on_hover(true)
	if frames == 150 and args[0] == "mazzo":
		main.menu.character = args[1]
		main.menu.vehicle = args[2]
		main.menu.rebuild()
		main.menu._toggle_deck(true)
	if frames == 200:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[3])
		get_tree().quit()
