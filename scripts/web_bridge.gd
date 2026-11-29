extends Node
## Ponte fra il gioco che gira dentro una pagina web e la pagina stessa.
##
## La pagina (web/officina.html) mostra il gioco vero in un riquadro e, accanto,
## comandi web normali per ritoccare i modelli. Qui il gioco apre subito
## l'officina sul banco dei modelli, senza il suo pannello a pixel, e parla con
## la pagina:
##
## - la pagina chiama window.officinaGodot(testo JSON) con un comando {"op": ...};
## - il gioco chiama window.officinaPagina(testo JSON) con un evento {"ev": ...}.
##
## I ritocchi li tiene la pagina (che li salva nel suo archivio): qui arrivano
## interi a ogni modifica e vengono applicati al modello in scena. Niente viene
## scritto su file.
##
## Si accende solo se la pagina ha messo window.OFFICINA_WEB a vero.

const Data := preload("res://scripts/workshop_data.gd")
const Tweaks := preload("res://scripts/model_tweaks.gd")
const Roster := preload("res://scripts/roster.gd")
const Workshop := preload("res://scripts/workshop.gd")

## I modelli che la pagina fa ritoccare: personaggi e mezzi.
const IDS := ["junkiddo", "junking", "atsniffer42b", "turbodiesel69"]

## game.gd: apre l'officina e avvia gli scontri di prova.
var game: Node
var workshop: Workshop
var _window: JavaScriptObject
var _callback: JavaScriptObject
var _inbox: Array = []
## I ritocchi che il gioco porta con sé (dati/modelli), prima di quelli della pagina.
var _base := {}
var _changed := false
var _fighting := false


static func wanted() -> bool:
	if not OS.has_feature("web"):
		return false
	var window := JavaScriptBridge.get_interface("window")
	return window != null and window.OFFICINA_WEB == true


func _ready() -> void:
	_window = JavaScriptBridge.get_interface("window")
	for id: String in IDS:
		_base[id] = Data.model(id).duplicate(true)
	workshop = game.open_workshop_for_web()
	workshop.model_touched.connect(func() -> void: _changed = true)
	workshop.part_picked.connect(_on_part_picked)
	_callback = JavaScriptBridge.create_callback(_on_message)
	_window.officinaGodot = _callback
	_send({"ev": "ready", "models": _model_list(), "palette": _kit_palette()})


func _process(_delta: float) -> void:
	# I comandi si eseguono qui, non mentre arrivano dal browser.
	while not _inbox.is_empty():
		_run(_inbox.pop_front())
	if _changed:
		_changed = false
		_send({"ev": "data", "id": workshop.model_id, "data": Data.model(workshop.model_id)})
	var fighting: bool = game.testing
	if fighting != _fighting:
		_fighting = fighting
		_send({"ev": "fight", "on": fighting})


func _on_message(args: Array) -> void:
	if args.is_empty():
		return
	var parsed: Variant = JSON.parse_string(str(args[0]))
	if parsed is Dictionary:
		_inbox.append(parsed)


func _send(event: Dictionary) -> void:
	_window.officinaPagina(JSON.stringify(event))


func _run(cmd: Dictionary) -> void:
	var id := str(cmd.get("id", workshop.model_id))
	match str(cmd.get("op", "")):
		"model":
			if IDS.has(id) and not _fighting:
				workshop.model_id = id
				workshop.show_model()
				_send_model()
		"data":
			# I ritocchi di un modello, tutti insieme, come li ha la pagina.
			if IDS.has(id) and cmd.get("data") is Dictionary:
				var data := Data.model(id)
				data.clear()
				data.merge((cmd["data"] as Dictionary).duplicate(true))
				workshop.stage.refresh_models()
				workshop.clamp_selection()
		"tab":
			workshop.model_tab = str(cmd.get("tab", "insieme"))
		"select":
			workshop.part_sel = int(cmd.get("index", -1))
			workshop.clamp_selection()
		"swing":
			workshop.stage.play_swing()
		"run":
			workshop.stage.speed_visual = 6.0 if bool(cmd.get("on", false)) else 0.0
		"view":
			workshop.reset_view()
		"fight":
			if not _fighting:
				game.test_fight("foot" if str(cmd.get("scenario", "rail")) == "foot" else "rail")
		"stop":
			game.stop_test()


func _on_part_picked(index: int, color_index: int) -> void:
	_send({"ev": "pick", "index": index, "color": color_index})


func _model_list() -> Array:
	var out: Array = []
	for id: String in IDS:
		out.append({"id": id, "name": Data.MODEL_NAMES[id], "kind": "vehicle" if Roster.VEHICLES.has(id) else "character"})
	return out


## I colori dei mattoni dei modelli, coi loro nomi.
func _kit_palette() -> Array:
	var out: Array = []
	for i in Workshop.PALETTE.size():
		out.append({"color": Data.hex(Workshop.PALETTE[i]), "name": str(Workshop.PALETTE_NAMES[i])})
	return out


## Tutto ciò che alla pagina serve sapere del modello in scena.
func _send_model() -> void:
	var id := workshop.model_id
	var shown: Dictionary = workshop.stage.model_shown(id)
	var parts: Array = []
	for part: Dictionary in shown.get("parts", []):
		var base: Variant = Tweaks.base_color(part)
		parts.append({"path": part["path"], "label": part["label"], "color": Data.hex(base) if base != null else "",
			"pos": Data.arr(part["pos"]), "rot": Data.arr(part["rot"]), "scale": Data.arr(part["scale"])})
	var palette: Array = []
	for entry: Dictionary in Tweaks.palette(shown):
		palette.append({"color": Data.hex(entry["color"]), "count": entry["count"]})
	var kind := "vehicle" if Roster.VEHICLES.has(id) else "character"
	_send({"ev": "model", "id": id, "name": Data.MODEL_NAMES[id], "kind": kind, "seat": shown.has("seat"),
		"parts": parts, "palette": palette, "anims": Workshop.ANIMS[kind], "data": Data.model(id), "base": _base[id]})
