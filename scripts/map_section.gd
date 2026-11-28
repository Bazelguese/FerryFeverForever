extends Control
## Proposta A: spaccato del pianeta. La superficie in alto, gli strati uno
## sotto l'altro, i binari che scendono verso il fondo. Disegnata a bassa
## griglia del gioco, 480x270.

const MapData := preload("res://scripts/map_data.gd")
const UI := preload("res://scripts/ui.gd")

const W := 480
const H := 270
const SURFACE := 30
## Confini degli strati (y) e loro colori.
const BANDS := [
	{"top": 30, "color": Color("5a3626"), "dark": Color("43261c"), "light": Color("74482f")},
	{"top": 99, "color": Color("46305a"), "dark": Color("332244"), "light": Color("5a3f70")},
	{"top": 160, "color": Color("2c2950"), "dark": Color("1f1c3c"), "light": Color("3d3a68")},
	{"top": 220, "color": Color("131735"), "dark": Color("0b0e2a"), "light": Color("1d2450")},
]

var data: MapData
var time := 0.0
## Nodo sotto il puntatore (-1 se nessuno).
var hover := -1
## Viaggio del carrello da un nodo all'altro: 1 = arrivato.
var travel_from := -1
var travel_t := 1.0


func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	size = Vector2(W, H)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func node_pos(id: int) -> Vector2:
	var node: Dictionary = data.nodes[id]
	return Vector2(roundf(70.0 + float(node["x"]) * 296.0), roundf(43.0 + float(node["row"]) * 29.7))


## Il disegno è nato su una griglia 427x240: queste due funzioni portano le
## sue coordinate su quella attuale.
func X(v: float) -> float:
	return roundf(v * 480.0 / 427.0)


func Y(v: float) -> float:
	return roundf(v * 270.0 / 240.0)


func _h(a: int, b: int) -> float:
	return float(absi(hash(Vector2i(a, b))) % 1000) / 1000.0


func _draw() -> void:
	_draw_surface()
	_draw_strata()
	_draw_rails()
	_draw_nodes()
	_draw_cart()


# --- Superficie: la città mineraria sotto un cielo di polvere ---------------

func _draw_surface() -> void:
	for y in SURFACE:
		var t := float(y) / SURFACE
		draw_rect(Rect2(0, y, W, 1), Color("2a1830").lerp(Color("c9622e"), t * t))
	# Sole basso dietro la polvere.
	draw_circle(Vector2(360, 24), 14, Color("ffb347"))
	draw_circle(Vector2(360, 24), 10, Color("ffd98a"))
	# Profilo della città: capannoni, ciminiere, castelletti dei pozzi.
	var ink := Color("1a1024")
	for b: Array in [[18, 12, 10], [32, 20, 7], [58, 9, 13], [96, 16, 8], [118, 8, 16], [150, 22, 6], [232, 18, 9],
			[256, 10, 14], [286, 24, 7], [352, 12, 11], [370, 20, 8], [398, 14, 12]]:
		var bx := X(b[0])
		draw_rect(Rect2(bx, SURFACE - b[2], b[1], b[2]), ink)
		if b[2] > 8:
			draw_rect(Rect2(bx + 2, SURFACE - b[2] + 3, 1, 1), Color("ffd070"))
			draw_rect(Rect2(bx + b[1] - 4, SURFACE - b[2] + 5, 1, 1), Color("ffd070"))
	for c: Array in [[70, 19], [130, 22], [268, 20]]:
		var cx := X(c[0])
		draw_rect(Rect2(cx, SURFACE - c[1], 3, c[1]), ink)
		for p in 3:
			var drift := fmod(time * 3.0 + p * 4.0, 12.0)
			draw_rect(Rect2(cx + 1 + floorf(drift * 0.6), SURFACE - c[1] - 2 - floorf(drift), 2 + p % 2, 2), Color(0.25, 0.18, 0.25, 0.8 - drift / 16.0))
	# Castelletto sopra il pozzo d'ingresso.
	var shaft := node_pos(0).x
	draw_line(Vector2(shaft - 9, SURFACE), Vector2(shaft - 2, SURFACE - 19), ink, 2)
	draw_line(Vector2(shaft + 9, SURFACE), Vector2(shaft + 2, SURFACE - 19), ink, 2)
	draw_rect(Rect2(shaft - 4, SURFACE - 22, 8, 4), ink)
	draw_rect(Rect2(shaft - 1, SURFACE - 18, 2, 18), Color("3a2a3a"))
	draw_circle(Vector2(shaft, SURFACE - 20), 2, Color("f2b01e"))


# --- Strati: ognuno è una civiltà sepolta ----------------------------------

func _draw_strata() -> void:
	for i in BANDS.size():
		var band: Dictionary = BANDS[i]
		var bottom: int = BANDS[i + 1]["top"] if i + 1 < BANDS.size() else H
		for x in W:
			var top := int(band["top"]) + int(_h(x / 3, i) * 4.0) - 2
			draw_rect(Rect2(x, top, 1, bottom - top + 3), band["color"])
			# Bordo superiore più chiaro: lo strato si legge come uno scalino.
			draw_rect(Rect2(x, top, 1, 1), band["light"])
		for s in 150:
			var p := Vector2(_h(s, 10 + i) * W, int(band["top"]) + 4 + _h(s, 20 + i) * (bottom - int(band["top"]) - 4))
			draw_rect(Rect2(floorf(p.x), floorf(p.y), 2 + int(_h(s, 30) * 3.0), 1 + int(_h(s, 31) * 2.0)),
				band["dark"] if s % 3 != 0 else band["light"])

	# Strato 1: miniere recenti. Armature di legno, tubi, lanterne.
	for design_x: int in [36, 64, 150, 196, 300, 344, 392]:
		var x := int(X(design_x))
		var y := 46 + int(_h(design_x, 1) * 38.0)
		draw_rect(Rect2(x, y, 1, 9), Color("8c5524"))
		draw_rect(Rect2(x + 9, y, 1, 9), Color("8c5524"))
		draw_rect(Rect2(x - 1, y, 12, 1), Color("a66a30"))
		draw_rect(Rect2(x + 5, y + 2, 1, 1), Color("ffd070") if fmod(time * 2.0 + x, 3.0) > 0.4 else Color("8a5a20"))
	draw_rect(Rect2(0, 68, 64, 1), Color("f2b01e").darkened(0.35))
	draw_rect(Rect2(418, 84, 62, 1), Color("f2b01e").darkened(0.35))

	# Strato 2: una città sepolta, con qualche finestra ancora accesa.
	for b: Array in [[22, 100, 14, 30], [40, 110, 9, 22], [196, 96, 18, 36], [222, 108, 10, 24], [330, 98, 16, 34],
			[352, 112, 12, 20], [396, 102, 13, 30], [118, 112, 12, 20]]:
		var bx := int(X(b[0]))
		var by := int(Y(b[1]))
		draw_rect(Rect2(bx, by, b[2], b[3]), Color("2a1c3a"))
		draw_rect(Rect2(bx, by, b[2], 1), Color("5a3f70"))
		for wy in range(by + 3, by + int(b[3]) - 2, 5):
			for wx in range(bx + 2, bx + int(b[2]) - 2, 4):
				if _h(wx, wy) > 0.45:
					draw_rect(Rect2(wx, wy, 2, 2), Color("35e0b0") if _h(wy, wx) > 0.6 else Color("1b1430"))

	# Strato 3: colonnati e le costole di qualcosa di enorme.
	for group_x: int in [32, 200, 416]:
		for i in 3:
			var x := group_x + i * 18
			draw_rect(Rect2(x, 174, 4, 38), Color("4a4878"))
			draw_rect(Rect2(x - 1, 172, 6, 2), Color("5d5b90"))
			draw_rect(Rect2(x - 1, 212, 6, 2), Color("5d5b90"))
		draw_rect(Rect2(group_x - 4, 168, 48, 3), Color("5d5b90"))
	# Costole: archi disegnati un pixel alla volta, senza sfumature.
	for r in 5:
		var center := Vector2(326 + r * 10, 224)
		var radius := 33.0 - r
		for step in 26:
			var a := PI * 1.06 + (PI * 0.68) * step / 25.0
			var p := (center + Vector2.from_angle(a) * radius).round()
			draw_rect(Rect2(p, Vector2(2, 2)), Color("d9cfae"))

	# Strato 4: il fondo. Le vene salgono da un occhio che guarda in su.
	var core := Vector2(node_pos(data.nodes.size() - 1).x, 284)
	var pulse := 0.6 + 0.4 * sin(time * 2.0)
	for r: float in [78.0, 60.0, 44.0]:
		draw_circle(core, r, Color(0.21, 0.88, 0.69, 0.07 * pulse))
	for v in 9:
		var angle := -PI * 0.5 + (v - 4) * 0.34
		var from := core
		for seg in 5:
			var bend := (_h(v, seg) - 0.5) * 0.5
			var to := (from + Vector2.from_angle(angle + bend) * (15.0 + _h(seg, v) * 9.0)).round()
			draw_line(from, to, Color(0.21, 0.88, 0.69, (0.9 - seg * 0.16) * pulse), 1.0)
			from = to


# --- Binari e nodi ---------------------------------------------------------

func _draw_rails() -> void:
	for e: Array in data.edges:
		var a := node_pos(e[0])
		var b := node_pos(e[1])
		var visited := data.is_visited_edge(e)
		var open: bool = e[0] == data.current
		draw_line(a, b, Color("0b0e2a"), 3.0)
		var color := Color("f2b01e") if visited else (Color("f4e6c2") if open else Color("6b6f9a"))
		draw_line(a, b, color, 1.0)
		# Traversine: trattini lungo il binario.
		var length := a.distance_to(b)
		var n := int(length / 5.0)
		for i in range(1, n):
			var p := a.lerp(b, float(i) / n)
			if open and int(time * 6.0 + i) % 4 == 0:
				draw_rect(Rect2(roundf(p.x) - 1, roundf(p.y) - 1, 2, 2), Color("ffffff"))


func _draw_nodes() -> void:
	for node in data.nodes:
		var id: int = node["id"]
		var p := node_pos(id)
		var type: Dictionary = MapData.TYPES[node["type"]]
		var is_current := id == data.current
		var done := id in data.visited and not is_current
		var open := data.is_reachable(id)
		var big: bool = node["type"] == "boss"
		var half := 8 if big else 6
		var rect := Rect2(p.x - half, p.y - half, half * 2 + 1, half * 2 + 1)
		var border := Color("0b0e2a")
		if is_current:
			border = Color("f2b01e")
		elif open:
			border = Color("ffffff") if fmod(time, 0.8) < 0.4 else Color("f4e6c2")
		draw_rect(rect.grow(1), border)
		var fill := Color("161c4a")
		if done:
			fill = Color("2a2440")
		elif open or is_current:
			fill = Color("f4e6c2")
		draw_rect(rect, fill)
		var ink: Color = type["color"]
		if done:
			ink = ink.darkened(0.5)
		elif open or is_current:
			ink = Color("8f1d1d") if node["type"] != "event" else Color("0e3a38")
		var cell := 1.0
		var origin := Vector2(p.x - 4, p.y - 4)
		if big:
			origin = Vector2(p.x - 4, p.y - 4)
		UI.pixel_icon(self, type["icon"], origin, cell, {"x": ink, "o": ink.lightened(0.3)})
		if id == hover and open:
			draw_rect(rect.grow(3), Color("f2b01e"), false, 1.0)


func _draw_cart() -> void:
	var p := node_pos(data.current)
	if travel_from >= 0 and travel_t < 1.0:
		p = node_pos(travel_from).lerp(p, travel_t).round()
	var bob := roundf(sin(time * (14.0 if travel_t < 1.0 else 5.0)))
	draw_rect(Rect2(p.x - 5, p.y - 15 + bob, 11, 5), Color("f2b01e"))
	draw_rect(Rect2(p.x - 5, p.y - 11 + bob, 11, 1), Color("e2533a"))
	draw_rect(Rect2(p.x - 4, p.y - 9 + bob, 2, 2), Color("0b0e2a"))
	draw_rect(Rect2(p.x + 3, p.y - 9 + bob, 2, 2), Color("0b0e2a"))
	draw_rect(Rect2(p.x - 1, p.y - 19 + bob, 3, 4), Color("7f93c9"))
	draw_rect(Rect2(p.x - 2, p.y - 20 + bob, 5, 1), Color("f2b01e"))
