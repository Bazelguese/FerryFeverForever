extends Control
## Tavole di proposta per l'aspetto delle carte. Non fa parte del gioco:
## serve a confrontare le varianti sulla griglia vera, coi caratteri veri.
##
##   godot --path . res://proposte/carte.tscn -- a /percorso/uscita.png

const UI := preload("res://scripts/ui.gd")
const CardDB := preload("res://scripts/card_db.gd")
const Roster := preload("res://scripts/roster.gd")
const Showcase := preload("res://scripts/showcase3d.gd")

const PAPER := Color("f4e6c2")
const PAPER_DARK := Color("d8c594")
const INK := Color("0b0e2a")
const SLATE := Color("1d2238")
const SLATE_LIGHT := Color("3a4160")
const METAL := Color("8b93ad")
## Colore della corporazione: l'unica cosa che cambia da una all'altra.
const ATC := Color("f6b815")
const OTHER := Color("35c9a6")

const ICONS := {
	"pick": [".mmmm..", "m...mm.", "....hm.", "...h.m.", "..h....", ".h.....", "h......"],
	"shield": ["bbbbbbb", "bcccccb", "bcccccb", "bcccccb", ".bcccb.", "..bcb..", "...b..."],
	"speed": ["t..t...", ".t..t..", "..t..t.", "...t..t", "..t..t.", ".t..t..", "t..t..."],
	"draw": ["kkkkk..", "kpppkk.", "kpppkpk", "kpppkpk", "kkkkkpk", "..kpppk", "..kkkkk"],
	"flame": ["...f...", "..ff...", "..fff.f", ".ffyff.", ".fyyyf.", ".fyyyf.", "..fff.."],
	"consume": ["x.....x", ".x...x.", "..x.x..", "...x...", "..x.x..", ".x...x.", "x.....x"],
	"forza": ["...r...", "..rrr..", ".rrrrr.", "rrrrrrr", "..rrr..", "..rrr..", "..rrr.."],
	"fragile": ["ggggggg", "g..g..g", "g.g...g", "gg.g..g", "g..g..g", "g.g...g", "ggggggg"],
	"charge": ["..ggg..", "ggggggg", "g.....g", "g.yyy.g", "g.yyy.g", "g.....g", "ggggggg"],
	"heart": [".rr.rr.", "rrrrrrr", "rrrrrrr", "rrrrrrr", ".rrrrr.", "..rrr..", "...r..."],
	"rail": [".ooooo.", "o..o..o", "o..o..o", "ooooooo", "o..o..o", "o..o..o", ".ooooo."],
	"foot": [".ooo...", ".ooo...", ".ooo...", ".oooo..", ".oooooo", ".oooooo", "......."],
}
const ICON_COLORS := {
	"m": Color("dfe6ff"), "h": Color("b06a2a"), "b": Color("7fd4ff"), "c": Color("3f6fd0"),
	"t": Color("35e0b0"), "k": Color("c98a12"), "p": Color("f4e6c2"), "f": Color("ea5139"),
	"y": Color("f6b815"), "x": Color("ea5139"), "r": Color("ea5139"), "g": Color("9aa3c4"),
}

var variant := "a"
var out_path := ""
var arts := {}
var frames := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		variant = args[0]
	if args.size() > 1:
		out_path = args[1]
	for id: String in ["turbodiesel69", "junkiddo", "junking", "atsniffer42b"]:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(96, 80)
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var show := Showcase.new()
		show.unit_id = id
		show.pixel_height = 80.0
		viewport.add_child(show)
		arts[id] = viewport.get_texture()


func _process(_delta: float) -> void:
	frames += 1
	queue_redraw()
	if frames == 90 and out_path != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_path)
		get_tree().quit()


# --- mattoni -----------------------------------------------------------------

func icon(name: String, at: Vector2, tint = null) -> void:
	var colors: Dictionary = ICON_COLORS
	if tint != null:
		colors = {}
		for key: String in "mhbctkpfyxrgo":
			colors[key] = tint
	UI.pixel_icon(self, ICONS[name], at, 1.0, colors)


func small(rect: Rect2, value: String, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	UI.text(self, UI.small(), rect, value.to_upper(), UI.SMALL, color, align)


func big(rect: Rect2, value: String, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	UI.text(self, UI.medium(), rect, value, UI.MEDIUM, color, align)


func fit(value: String, width: float) -> Array[String]:
	return UI.wrap(UI.small(), value.to_upper(), UI.SMALL, width)


func art(id: String, rect: Rect2) -> void:
	var owner_id: String = CardDB.get_card(id)["owner"]
	draw_rect(rect, INK)
	var src := Rect2(Vector2(48, 34) - rect.size / 2.0, rect.size)
	if Roster.is_vehicle(owner_id):
		src.position.y += 6.0
	draw_texture_rect_region(arts[owner_id], rect, src)


func other(face: String) -> String:
	return "foot" if face == "rail" else "rail"


## Effetti ridotti a gettoni: icona, numero grande, eventuale parola piccola.
func chips(id: String, face: String) -> Array:
	var f: Dictionary = CardDB.face(id, face)
	var list: Array = []
	if f.get("consume", false):
		list.append(["consume", "", "consuma"])
	var effects: Array = f["effects"]
	if f.has("summon"):
		var summon: Dictionary = f["summon"]
		if summon.has("charges"):
			list.append(["charge", str(summon["charges"]), ""])
		else:
			list.append(["heart", str(summon["hp"]), ""])
		list.append(["", "", "ogni turno"])
		effects = summon["effects"]
	for e: Dictionary in effects:
		var n: int = e.get("amount", 0)
		match e["type"]:
			"damage":
				list.append(["pick", str(n), "tutti" if e.get("all", false) else ""])
			"damage_per_consumed":
				list.append(["pick", str(n), "+%d/cons." % e["per_consumed"]])
			"block":
				list.append(["shield", "=" if e.get("per_speed", 0) > 0 else str(n), "vel." if e.get("per_speed", 0) > 0 else ""])
			"speed":
				list.append(["speed", "%+d" % n, ""])
			"draw":
				list.append(["draw", str(n), ""])
			"block_to_damage":
				list.append(["shield", "", "in danni" if e.get("ratio", 1.0) >= 1.0 else "metà in danni"])
			"turn_damage":
				list.append(["pick", "%+d" % n, "turno"])
			"status":
				var names := {"fragile": "fragile", "forza": "forza", "bruciatura": "flame"}
				list.append([names[e["status"]], str(n), ""])
			"enemy_speed":
				list.append(["speed", "%+d" % n, "nem."])
			"enemy_block_damage":
				list.append(["shield", "-%d" % n, "nem."])
	return list


func chip_width(chip: Array) -> float:
	var w := 0.0
	if chip[0] != "":
		w += 8.0
	if chip[1] != "":
		w += UI.width(UI.medium(), chip[1], UI.MEDIUM) + 1.0
	if chip[2] != "":
		w += UI.width(UI.small(), str(chip[2]).to_upper(), UI.SMALL) + 1.0
	return w + 2.0


func draw_chip(chip: Array, at: Vector2, text_color: Color, mono = null) -> float:
	var x := at.x
	if chip[0] != "":
		icon(chip[0], Vector2(x, at.y + 3.0), mono)
		x += 8.0
	if chip[1] != "":
		var w := UI.width(UI.medium(), chip[1], UI.MEDIUM)
		big(Rect2(x, at.y, w, 13), chip[1], text_color, HORIZONTAL_ALIGNMENT_LEFT)
		x += w + 1.0
	if chip[2] != "":
		small(Rect2(x, at.y + 2.0, 80, 10), chip[2], text_color, HORIZONTAL_ALIGNMENT_LEFT)
	return at.x + chip_width(chip)


## Dispone i gettoni su righe centrate dentro il rettangolo.
func chip_rows(list: Array, rect: Rect2, text_color: Color, pitch := 13.0, mono = null) -> void:
	var rows: Array = [[]]
	var w := 0.0
	for chip: Array in list:
		var cw := chip_width(chip)
		if w + cw > rect.size.x and not rows[-1].is_empty():
			rows.append([])
			w = 0.0
		rows[-1].append(chip)
		w += cw
	var y := rect.position.y + roundf((rect.size.y - rows.size() * pitch) / 2.0)
	for row: Array in rows:
		var total := 0.0
		for chip: Array in row:
			total += chip_width(chip)
		var x := rect.position.x + roundf((rect.size.x - total) / 2.0)
		for chip: Array in row:
			x = draw_chip(chip, Vector2(x, y), text_color, mono)
		y += pitch


# --- A: bolla di carico ---------------------------------------------------------

const A_SIZE := Vector2(72, 112)

func card_a(at: Vector2, id: String, face: String, corp: Color, hover := false, off := false) -> void:
	draw_set_transform(at)
	var w := A_SIZE.x
	var h := A_SIZE.y
	draw_rect(Rect2(1, 1, w, h), Color(0, 0, 0.03, 0.8))
	draw_rect(Rect2(0, 0, w, h), UI.CREAM if hover else INK)
	draw_rect(Rect2(1, 1, w - 2, h - 2), PAPER)
	# Intestazione nel colore della corporazione, col nome di chi porta la carta.
	draw_rect(Rect2(1, 1, w - 2, 11), corp)
	draw_rect(Rect2(1, 12, w - 2, 1), INK)
	small(Rect2(17, 1, w - 19, 11), Roster.unit_name(CardDB.get_card(id)["owner"]), INK, HORIZONTAL_ALIGNMENT_LEFT)
	art(id, Rect2(4, 15, w - 8, 32))
	draw_rect(Rect2(4, 15, w - 8, 32), INK, false, 1.0)
	var lines := fit(CardDB.face_name(id, face), w - 8)
	for i in lines.size():
		small(Rect2(3, 49 + i * 8 + (4 if lines.size() == 1 else 0), w - 6, 9), lines[i], UI.DARK_RED)
	draw_rect(Rect2(8, 67, w - 16, 1), PAPER_DARK)
	var rules: Array[String] = []
	for rule in CardDB.face_lines(id, face):
		rules.append_array(fit(rule, w - 8))
	var top := 70.0 + (4.0 if rules.size() < 3 else 0.0)
	for i in mini(rules.size(), 3):
		small(Rect2(3, top + i * 8, w - 6, 9), rules[i], INK)
	# Tagliando staccabile: l'altra faccia, in piccolo.
	draw_rect(Rect2(1, 96, w - 2, h - 97), PAPER_DARK)
	for x in range(2, int(w) - 2, 4):
		draw_rect(Rect2(x, 95, 2, 1), INK)
	draw_rect(Rect2(0, 94, 2, 3), INK)
	draw_rect(Rect2(w - 2, 94, 2, 3), INK)
	var back := other(face)
	icon(back, Vector2(4, 100), INK)
	draw_rect(Rect2(13, 99, 9, 10), INK)
	small(Rect2(13, 98, 10, 11), str(CardDB.cost(id, back)), PAPER)
	chip_rows(_short(chips(id, back), w - 28), Rect2(24, 97, w - 26, 13), INK, 13.0, INK)
	# Costo: timbro che sporge dall'angolo.
	draw_rect(Rect2(-3, -3, 18, 18), INK)
	draw_rect(Rect2(-2, -2, 16, 16), PAPER)
	big(Rect2(-2, -2, 17, 15), str(CardDB.cost(id, face)), UI.DARK_RED)
	if off:
		draw_rect(Rect2(-3, -3, w + 4, h + 4), Color(INK, 0.6))
	draw_set_transform(Vector2.ZERO)


## Tiene solo i gettoni che stanno nella larghezza, senza le parole lunghe.
func _short(list: Array, width: float) -> Array:
	var kept: Array = []
	var w := 0.0
	for chip: Array in list:
		if chip[0] == "":
			continue
		var c := [chip[0], chip[1], ""]
		if w + chip_width(c) > width:
			break
		kept.append(c)
		w += chip_width(c)
	return kept


# --- B: due metà ---------------------------------------------------------------

const B_SIZE := Vector2(72, 118)

func card_b(at: Vector2, id: String, face: String, corp: Color, hover := false, off := false) -> void:
	draw_set_transform(at)
	var w := B_SIZE.x
	var h := B_SIZE.y
	draw_rect(Rect2(1, 1, w, h), Color(0, 0, 0.03, 0.8))
	draw_rect(Rect2(0, 0, w, h), INK)
	draw_rect(Rect2(1, 1, w - 2, h - 2), UI.CREAM if hover else METAL)
	draw_rect(Rect2(2, 2, w - 4, h - 4), SLATE)
	art(id, Rect2(2, 2, w - 4, 28))
	draw_rect(Rect2(2, 30, w - 4, 1), INK)
	var lines := fit(CardDB.face_name(id, face), w - 8)
	for i in lines.size():
		small(Rect2(3, 32 + i * 8 + (4 if lines.size() == 1 else 0), w - 6, 9), lines[i], PAPER)
	var rules: Array[String] = []
	for rule in CardDB.face_lines(id, face):
		rules.append_array(fit(rule, w - 8))
	draw_rect(Rect2(2, 50, w - 4, 26), INK)
	var top := 51.0 + (4.0 if rules.size() < 3 else 0.0) + (4.0 if rules.size() < 2 else 0.0)
	for i in mini(rules.size(), 3):
		small(Rect2(3, top + i * 8, w - 6, 9), rules[i], PAPER)
	# Cerniera nel colore della corporazione: sotto c'è l'altra faccia.
	var back := other(face)
	draw_rect(Rect2(1, 76, w - 2, 11), corp)
	draw_rect(Rect2(1, 76, w - 2, 1), INK)
	draw_rect(Rect2(1, 86, w - 2, 1), INK)
	icon(back, Vector2(4, 78), INK)
	small(Rect2(13, 76, 40, 11), CardDB.SCENARIO_LABELS[back], INK, HORIZONTAL_ALIGNMENT_LEFT)
	draw_rect(Rect2(w - 13, 77, 10, 9), INK)
	small(Rect2(w - 13, 76, 11, 11), str(CardDB.cost(id, back)), corp)
	var back_name := CardDB.face_name(id, back)
	var y := 88.0
	if back_name != CardDB.face_name(id, face):
		for line in fit(back_name, w - 8).slice(0, 1):
			small(Rect2(3, y, w - 6, 9), line, METAL)
		y += 8.0
	var back_rules: Array[String] = []
	for rule in CardDB.face_lines(id, back):
		back_rules.append_array(fit(rule, w - 8))
	for i in mini(back_rules.size(), int((h - 3.0 - y) / 8.0)):
		small(Rect2(3, y + i * 8, w - 6, 9), back_rules[i], UI.STEEL)
	# Costo: disco chiaro; il segno della faccia in uso gli sta accanto.
	draw_rect(Rect2(-3, -3, 18, 18), INK)
	draw_rect(Rect2(-2, -2, 16, 16), PAPER)
	big(Rect2(-2, -2, 17, 15), str(CardDB.cost(id, face)), INK)
	draw_rect(Rect2(w - 12, 2, 10, 10), INK)
	icon(face, Vector2(w - 11, 3), PAPER)
	if off:
		draw_rect(Rect2(-3, -3, w + 4, h + 4), Color(INK, 0.6))
	draw_set_transform(Vector2.ZERO)


# --- C: manifesto -----------------------------------------------------------------

const C_SIZE := Vector2(68, 104)

func card_c(at: Vector2, id: String, face: String, corp: Color, hover := false, off := false) -> void:
	draw_set_transform(at)
	var w := C_SIZE.x
	var h := C_SIZE.y
	var vehicle := Roster.is_vehicle(CardDB.get_card(id)["owner"])
	draw_rect(Rect2(1, 1, w, h), Color(0, 0, 0.03, 0.8))
	# Linguetta dell'altra faccia, che sporge sotto.
	var back := other(face)
	draw_rect(Rect2(w - 16, h - 1, 13, 10), INK)
	draw_rect(Rect2(w - 15, h - 1, 11, 9), SLATE_LIGHT)
	icon(back, Vector2(w - 13, h), PAPER)
	draw_rect(Rect2(0, 0, w, h), INK)
	draw_rect(Rect2(1, 1, w - 2, h - 2), UI.CREAM if hover else (METAL if vehicle else PAPER_DARK))
	art(id, Rect2(3, 3, w - 6, 50))
	var paper := variant == "e" or (variant == "f" and face == "foot")
	draw_rect(Rect2(3, 53, w - 6, h - 56), PAPER if paper else SLATE)
	if vehicle:
		# I mezzi hanno la cornice di lamiera, coi rivetti.
		for p: Vector2 in [Vector2(1, 1), Vector2(w - 2, 1), Vector2(1, h - 2), Vector2(w - 2, h - 2), Vector2(1, 48), Vector2(w - 2, 48)]:
			draw_rect(Rect2(p, Vector2(1, 1)), INK)
	# Targa col nome, a cavallo tra illustrazione e regole.
	var lines := fit(CardDB.face_name(id, face), w - 10)
	var plate_h := 8.0 * lines.size() + 3.0
	var plate := Rect2(2, 53 - plate_h + 6, w - 4, plate_h)
	draw_rect(plate.grow(1), INK)
	draw_rect(plate, INK if paper else PAPER)
	for i in lines.size():
		small(Rect2(plate.position.x, plate.position.y + 1 + i * 8, plate.size.x, 9), lines[i], PAPER if paper else UI.DARK_RED)
	if variant == "c":
		chip_rows(chips(id, face), Rect2(4, plate.end.y + 1, w - 8, h - 3 - plate.end.y - 1), PAPER, 12.0)
	else:
		# Regole scritte per esteso, come nella proposta A.
		var rules: Array[String] = []
		for rule in CardDB.face_lines(id, face):
			rules.append_array(fit(rule, w - 8))
		var room := h - 3.0 - plate.end.y - 1.0
		var top := plate.end.y + 1.0 + floorf((room - rules.size() * 8.0) / 2.0)
		for i in rules.size():
			small(Rect2(3, top + i * 8, w - 6, 9), rules[i], INK if paper else PAPER)
	# Costo e bandierina della corporazione.
	draw_rect(Rect2(-3, -3, 18, 18), INK)
	draw_rect(Rect2(-2, -2, 16, 16), PAPER)
	big(Rect2(-2, -2, 17, 15), str(CardDB.cost(id, face)), INK)
	draw_rect(Rect2(w - 12, -2, 9, 13), INK)
	draw_rect(Rect2(w - 11, -1, 7, 11), corp)
	draw_rect(Rect2(w - 8, 9, 1, 1), INK)
	draw_rect(Rect2(w - 9, 10, 3, 1), INK)
	if off:
		draw_rect(Rect2(-3, -3, w + 4, h + 12), Color(INK, 0.6))
	draw_set_transform(Vector2.ZERO)


# --- tavola ---------------------------------------------------------------------------

func card(at: Vector2, id: String, face: String, corp: Color, hover := false, off := false) -> void:
	match variant:
		"a":
			card_a(at, id, face, corp, hover, off)
		"b":
			card_b(at, id, face, corp, hover, off)
		_:
			card_c(at, id, face, corp, hover, off)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color("10142f"))
	var size: Vector2 = {"a": A_SIZE, "b": B_SIZE}.get(variant, C_SIZE)
	var title: String = {"a": "A — BOLLA DI CARICO", "b": "B — DUE METÀ", "c": "C — MANIFESTO", "d": "C+A — TESTO SU FONDO SCURO", "e": "C+A — TESTO SU CARTA", "f": "DUE FACCE, DUE STILI"}[variant]
	big(Rect2(8, 2, 300, 14), "PROPOSTA " + title, PAPER, HORIZONTAL_ALIGNMENT_LEFT)
	if variant == "f":
		_sheet_f()
		return
	var samples := [
		["schianto_in_derapata", "rail", ATC, "mezzo"],
		["vandalismo", "rail", ATC, "personaggio"],
		["rottamedraco", "rail", ATC, "evocazione"],
		["rottamedraco", "foot", ATC, "la stessa, a piedi"],
		["estasi" if variant in ["d", "e"] else "accelerata_appariscente", "foot" if variant in ["d", "e"] else "rail", OTHER, "altra corp. (esempio)"],
	]
	var step := 92.0
	for i in samples.size():
		var s: Array = samples[i]
		var x := 14.0 + i * step
		card(Vector2(x, 29), s[0], s[1], s[2])
		small(Rect2(x - 8, 15, size.x + 16, 9), s[3], UI.STEEL)
	# La mano, come starebbe in fondo allo schermo durante uno scontro.
	var seen: float = {"a": 96.0, "b": 78.0}.get(variant, 100.0)
	var hand_top := 270.0 - seen
	draw_rect(Rect2(0, hand_top - 16, 480, 300), Color("171a3a"))
	small(Rect2(8, hand_top - 13, 200, 9), "in mano", UI.STEEL, HORIZONTAL_ALIGNMENT_LEFT)
	var hand := ["sgasata_nera", "rottamuccello", "inchiodata_emergenza", "rottamante", "schianto_in_derapata", "rottamefante"]
	var spread := size.x - 8.0
	var left := roundf((480.0 - spread * (hand.size() - 1) - size.x) / 2.0)
	for i in hand.size():
		if i != 2:
			card(Vector2(left + i * spread, hand_top), hand[i], "rail", ATC, false, i == 4)
	card(Vector2(left + 2 * spread, 270.0 - size.y - (3 if variant in ["a", "b"] else 12)), hand[2], "rail", ATC, true)


## Ogni carta con le sue due facce affiancate: scura in corsa, chiara a piedi.
func _sheet_f() -> void:
	var ids := ["schianto_in_derapata", "vandalismo", "rottamedraco"]
	for i in ids.size():
		var x := 16.0 + i * 156.0
		for k in 2:
			var face: String = ["rail", "foot"][k]
			card(Vector2(x + k * 74.0, 29), ids[i], face, ATC)
			small(Rect2(x + k * 74.0, 15, 68, 9), CardDB.SCENARIO_LABELS[face], UI.STEEL)
	var hand_top := 170.0
	draw_rect(Rect2(0, hand_top - 16, 238, 300), Color("171a3a"))
	draw_rect(Rect2(242, hand_top - 16, 238, 300), Color("241a2c"))
	small(Rect2(8, hand_top - 13, 200, 9), "mano in uno scontro in corsa", UI.STEEL, HORIZONTAL_ALIGNMENT_LEFT)
	small(Rect2(250, hand_top - 13, 200, 9), "la stessa mano in uno scontro a piedi", UI.STEEL, HORIZONTAL_ALIGNMENT_LEFT)
	var hand := ["sgasata_nera", "rottamuccello", "inchiodata_emergenza"]
	for k in 2:
		for i in hand.size():
			card(Vector2(12.0 + k * 242.0 + i * 74.0, hand_top), hand[i], ["rail", "foot"][k], ATC)
