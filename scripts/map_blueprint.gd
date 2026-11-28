extends Control
## Proposta C: schema dei binari. Una carta della compagnia mineraria, con le
## linee come su una piantina della metropolitana.

const MapData := preload("res://scripts/map_data.gd")
const UI := preload("res://scripts/ui.gd")

const PAPER := Rect2(36, 28, 1208, 664)
const INK := Color("1c2150")
const PAPER_COLOR := Color("efe0b8")

var data: MapData
var time := 0.0


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func node_pos(id: int) -> Vector2:
	var node: Dictionary = data.nodes[id]
	return Vector2(roundf(330.0 + float(node["x"]) * 560.0), roundf(104.0 + float(node["row"]) * 76.0))


func _h(a: int, b: int) -> float:
	return float(absi(hash(Vector2i(a, b))) % 1000) / 1000.0


func _draw() -> void:
	var title := UI.title()
	draw_rect(Rect2(0, 0, 1280, 720), Color("0b0e2a"))
	# Il foglio: ombra, carta, macchie, quadrettatura, pieghe, doppia cornice.
	draw_rect(Rect2(PAPER.position + Vector2(8, 8), PAPER.size), Color(0, 0, 0, 0.5))
	draw_rect(PAPER, PAPER_COLOR)
	for s in 46:
		var p := PAPER.position + Vector2(_h(s, 1) * PAPER.size.x, _h(s, 2) * PAPER.size.y)
		var blot := Vector2(40 + _h(s, 3) * 120, 20 + _h(s, 4) * 60)
		draw_rect(Rect2(p, blot).intersection(PAPER), Color(0.55, 0.42, 0.2, 0.05))
	for gx in range(int(PAPER.position.x) + 40, int(PAPER.end.x), 40):
		draw_rect(Rect2(gx, PAPER.position.y, 1, PAPER.size.y), Color(0.11, 0.13, 0.31, 0.08))
	for gy in range(int(PAPER.position.y) + 40, int(PAPER.end.y), 40):
		draw_rect(Rect2(PAPER.position.x, gy, PAPER.size.x, 1), Color(0.11, 0.13, 0.31, 0.08))
	draw_rect(Rect2(640, PAPER.position.y, 2, PAPER.size.y), Color(0.4, 0.3, 0.15, 0.16))
	draw_rect(Rect2(PAPER.position.x, 360, PAPER.size.x, 2), Color(0.4, 0.3, 0.15, 0.16))
	draw_rect(PAPER.grow(-10), INK, false, 4.0)
	draw_rect(PAPER.grow(-18), INK, false, 1.0)
	draw_arc(Vector2(1090, 560), 46, 0.3, TAU - 0.5, 40, Color(0.4, 0.25, 0.1, 0.22), 5.0)

	# Intestazione.
	UI.text(self, title, Rect2(70, 50, 400, 40), "RETE DI ESTRAZIONE", 40, INK, HORIZONTAL_ALIGNMENT_LEFT)
	UI.text(self, title, Rect2(70, 88, 400, 24), "LA DISCESA  -  TAVOLA 1", 22, Color("8f1d1d"), HORIZONTAL_ALIGNMENT_LEFT)
	draw_rect(Rect2(70, 116, 190, 3), INK)

	# Livelli di profondità.
	for row in MapData.ROWS + 2:
		var y := 104.0 + row * 76.0
		draw_rect(Rect2(286, y, 640, 1), Color(0.11, 0.13, 0.31, 0.18))
		if row == 0:
			continue
		UI.text(self, title, Rect2(200, y - 12, 76, 24), "LIV. -%d" % row, 20, Color(0.11, 0.13, 0.31, 0.7), HORIZONTAL_ALIGNMENT_RIGHT)

	# Linee: prima il bordo scuro, poi il colore.
	for pass_index in 2:
		for e: Array in data.edges:
			var path := _route(node_pos(e[0]), node_pos(e[1]))
			var visited := data.is_visited_edge(e)
			var open: bool = e[0] == data.current
			if pass_index == 0:
				draw_polyline(path, INK, 12.0)
			else:
				var color := Color("f2b01e") if visited else (Color("e2533a") if open else Color("8a93c4"))
				draw_polyline(path, color, 6.0)
				if open:
					# Trattini che scorrono lungo i binari percorribili.
					for i in 4:
						var t := fmod(time * 0.5 + i * 0.25, 1.0)
						var p := _along(path, t)
						draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), PAPER_COLOR)

	# Stazioni.
	for node in data.nodes:
		var id: int = node["id"]
		var p := node_pos(id)
		var type: Dictionary = MapData.TYPES[node["type"]]
		var is_current := id == data.current
		var done := id in data.visited and not is_current
		var open := data.is_reachable(id)
		var half := 30.0 if node["type"] == "boss" else 24.0
		var rect := Rect2(p - Vector2(half, half), Vector2(half, half) * 2.0)
		var fill := PAPER_COLOR
		if is_current:
			fill = Color("f2b01e")
		elif done:
			fill = Color("c9b98a")
		draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size), Color(0.11, 0.13, 0.31, 0.35))
		draw_rect(rect, INK)
		draw_rect(rect.grow(-4), fill)
		if open and fmod(time, 0.8) < 0.4:
			draw_rect(rect.grow(5), Color("e2533a"), false, 3.0)
		var cell := 5.0 if node["type"] == "boss" else 4.0
		var ink := INK if not done else Color(0.11, 0.13, 0.31, 0.45)
		UI.pixel_icon(self, type["icon"], p - Vector2(4.5, 4.5) * cell, cell, {"x": ink, "o": Color("8f1d1d") if not done else ink})
		if is_current:
			var tag := Rect2(p.x + half + 10, p.y - 14, 92, 28)
			draw_rect(tag, Color("8f1d1d"))
			UI.text(self, title, tag, "SEI QUI", 22, PAPER_COLOR)

	_draw_legend(title)
	# Timbro della compagnia, storto.
	draw_set_transform(Vector2(1040, 150), -0.14)
	draw_rect(Rect2(-120, -34, 240, 68), Color(0.89, 0.33, 0.23, 0.75), false, 4.0)
	UI.text(self, title, Rect2(-120, -30, 240, 30), "PROPRIETÀ DELLA", 24, Color(0.89, 0.33, 0.23, 0.8))
	UI.text(self, title, Rect2(-120, -2, 240, 30), "CORPORAZIONE", 30, Color(0.89, 0.33, 0.23, 0.8))
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_legend(title: Font) -> void:
	var box := Rect2(70, 400, 190, 262)
	draw_rect(box, INK, false, 3.0)
	UI.text(self, title, Rect2(box.position.x, box.position.y + 6, box.size.x, 26), "LEGENDA", 24, INK)
	draw_rect(Rect2(box.position.x + 12, box.position.y + 36, box.size.x - 24, 2), INK)
	var y := box.position.y + 48.0
	for key: String in ["rail", "foot", "event", "rest", "boss"]:
		var type: Dictionary = MapData.TYPES[key]
		UI.pixel_icon(self, type["icon"], Vector2(box.position.x + 14, y), 3.0, {"x": INK, "o": Color("8f1d1d")})
		var words: PackedStringArray = str(type["name"]).to_upper().split(" ")
		var line := ""
		var line_y := y + (2.0 if words.size() > 2 else 6.0)
		for i in words.size():
			line += words[i] + " "
			if (i == 1 and words.size() > 2) or i == words.size() - 1:
				UI.text(self, title, Rect2(box.position.x + 50, line_y, 136, 18), line.strip_edges(), 16, INK, HORIZONTAL_ALIGNMENT_LEFT)
				line = ""
				line_y += 16.0
		y += 42.0


## Percorso a spigoli come su una piantina: giù, in diagonale, giù.
func _route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var dx := absf(b.x - a.x)
	var mid := (a.y + b.y) / 2.0
	var half := minf(dx / 2.0, (b.y - a.y) / 2.0 - 4.0)
	return PackedVector2Array([a, Vector2(a.x, mid - half), Vector2(b.x, mid + half), b])


func _along(path: PackedVector2Array, t: float) -> Vector2:
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var target := total * t
	for i in path.size() - 1:
		var d := path[i].distance_to(path[i + 1])
		if target <= d and d > 0.0:
			return path[i].lerp(path[i + 1], target / d)
		target -= d
	return path[path.size() - 1]
