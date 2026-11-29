extends RefCounted
## La rete di binari di uno strato: nodi su più righe, dall'ingresso in alto
## al fondo. Tipi di nodo e proporzioni sono SEGNAPOSTO, non decisioni.

const ROWS := 6
const LANES := 4

## Tipi di nodo: nome mostrato, colore, icona (mappa di caratteri 9x9).
const TYPES := {
	"start": {"name": "Ingresso", "color": Color("f4e6c2"), "icon": [
		"....x....", "....x....", "....x....", "....x....", "x...x...x", ".x..x..x.", "..x.x.x..", "...xxx...", "....x...."]},
	"rail": {"name": "Scontro sui binari", "color": Color("f2b01e"), "icon": [
		".........", "x.......x", "xxxxxxxxx", ".xxxxxxx.", ".xxxxxxx.", "..xxxxx..", ".........", ".oo...oo.", ".oo...oo."]},
	"foot": {"name": "Scontro a piedi", "color": Color("9a56a8"), "icon": [
		"x...x...x", "x...x...x", "x...x...x", "xx.xxx.xx", ".xxxxxxx.", ".xxxxxxx.", "..xxxxx..", "..xxxxx..", "...xxx..."]},
	"event": {"name": "Evento", "color": Color("35e0b0"), "icon": [
		"..xxxxx..", ".xx...xx.", ".......x.", "......xx.", "....xxx..", "....x....", ".........", "....x....", "....x...."]},
	## I quattro luoghi (site_screen.gd). "rest" è l'infermeria: la cura.
	"rest": {"name": "Infermeria", "color": Color("ff7a6b"), "icon": [
		".........", "...xxx...", "...xxx...", "xxxxxxxxx", "xxxxxxxxx", "xxxxxxxxx", "...xxx...", "...xxx...", "........."]},
	"forge": {"name": "Banco da lavoro", "color": Color("ffb347"), "icon": [
		".......oo", "......ooo", ".....oo..", "....oo...", ".........", "xxxxxxxxx", ".xxxxxxx.", "...xxx...", "..xxxxx.."]},
	"relic": {"name": "Deposito", "color": Color("c9a0ff"), "icon": [
		"....o....", "...ooo...", "..ooooo..", "...ooo...", "....o....", ".........", "xxxxxxxxx", "x.......x", "xxxxxxxxx"]},
	"garage": {"name": "Rimessa", "color": Color("8fb8ff"), "icon": [
		"..xxxxx..", ".x.....x.", "x..ooo..x", "x.ooooo.x", "x.ooooo.x", "x..ooo..x", ".x.....x.", "..xxxxx..", "........."]},
	"boss": {"name": "Fondo dello strato", "color": Color("e2533a"), "icon": [
		"...xxx...", ".xxxxxxx.", "xxx...xxx", "xx.ooo.xx", "xx.ooo.xx", "xx.ooo.xx", "xxx...xxx", ".xxxxxxx.", "...xxx..."]},
}

var nodes: Array[Dictionary] = []
var edges: Array = []
var current := 0
var visited: Array[int] = []


func generate(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	nodes.clear()
	edges.clear()
	var index := {}
	var start := _add("start", 0, 1.5)
	var used_edges := {}
	for walker in 6:
		var lane := walker % LANES if walker < LANES else rng.randi_range(0, LANES - 1)
		var previous := start
		for row in range(1, ROWS + 1):
			if row > 1:
				var step := rng.randi_range(-1, 1)
				var target := clampi(lane + step, 0, LANES - 1)
				# Niente incroci: due binari non si scavalcano.
				if used_edges.has([row, target, lane]) and target != lane:
					target = lane
				used_edges[[row, lane, target]] = true
				lane = target
			var key := [row, lane]
			if not index.has(key):
				index[key] = _add(_pick_type(rng, row), row, lane)
			_connect(previous, index[key])
			previous = index[key]
	var boss := _add("boss", ROWS + 1, 1.5)
	for id: int in index.values():
		if nodes[id]["row"] == ROWS:
			_connect(id, boss)
	for node in nodes:
		node["x"] = (float(node["lane"]) + rng.randf_range(-0.12, 0.12)) / (LANES - 1.0)
	nodes[start]["x"] = 0.5
	nodes[boss]["x"] = 0.5

	visited = [start]
	current = start


## Si sposta su un nodo raggiungibile.
func move_to(id: int) -> void:
	current = id
	visited.append(id)


## Fa qualche passo a caso: serve solo alle anteprime.
func example_progress(steps: int) -> void:
	for step in steps:
		var next := children(current)
		if next.is_empty():
			return
		move_to(next[step % next.size()])


func children(id: int) -> Array[int]:
	var result: Array[int] = []
	for e: Array in edges:
		if e[0] == id:
			result.append(e[1])
	return result


func is_reachable(id: int) -> bool:
	return id in children(current)


func is_visited_edge(e: Array) -> bool:
	var a := visited.find(e[0])
	return a >= 0 and a + 1 < visited.size() and visited[a + 1] == e[1]


func _add(type: String, row: int, lane: float) -> int:
	nodes.append({"id": nodes.size(), "type": type, "row": row, "lane": lane, "x": 0.5})
	return nodes.size() - 1


func _connect(a: int, b: int) -> void:
	if not [a, b] in edges:
		edges.append([a, b])


func _pick_type(rng: RandomNumberGenerator, row: int) -> String:
	if row == 1:
		return "rail"
	if row == ROWS:
		return "rest"
	var roll := rng.randf()
	if roll < 0.32:
		return "rail"
	if roll < 0.52:
		return "foot"
	if roll < 0.60:
		return "event"
	if roll < 0.70:
		return "rest"
	if roll < 0.81:
		return "forge"
	if roll < 0.90:
		return "relic"
	return "garage"
