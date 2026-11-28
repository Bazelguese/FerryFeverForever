extends RefCounted
## Mattoni per costruire i modelli a codice: solidi semplici con il materiale
## a fasce. "grime" (0-1) aggiunge macchie di ruggine e sporco.

const TOON := preload("res://shaders/toon.gdshader")
const GLOW := preload("res://shaders/glow.gdshader")

const NAVY := Color("0b0e2a")
const YELLOW := Color("f2b01e")
const GOLD := Color("c08416")
const RUST := Color("8a4420")
const RUST_DARK := Color("5c2c16")
const IRON := Color("2a2e4a")
const STEEL := Color("7f93c9")
const STEEL_DARK := Color("3a4472")
const CORAL := Color("e2533a")
const CREAM := Color("efe2bf")
const BONE := Color("d9cfae")
const SKIN := Color("c9a27e")
const WOOD := Color("8c5524")
const WOOD_DARK := Color("5e3515")
const CLOTH := Color("6f7b5a")
const CLOTH_DARK := Color("4a5340")
const LEATHER := Color("6b4a2e")
const RUBBER := Color("1c1f30")
const TEAL := Color("35e0b0")
const LAMP := Color("ffb347")
const SHIELD := Color("7fd4ff")
const FLESH := Color("9a56a8")
const FLESH_DARK := Color("5c2f78")
const MAW := Color("c23a4a")
const ROCK := Color("3b2a44")
const ROCK_LIGHT := Color("574060")
const FLOOR := Color("2d2238")
const CONCRETE := Color("4f5068")

const X_AXIS := Vector3(0, 0, PI / 2.0)
const Z_AXIS := Vector3(PI / 2.0, 0, 0)

var _cache := {}
var _seed := 0.0


## Dà a un modello materiali tutti suoi (per farlo lampeggiare quando viene
## colpito senza toccare gli altri oggetti dello stesso colore).
func make_unique(root: Node) -> Array:
	var copies := {}
	_make_unique(root, copies)
	return copies.values()


func _make_unique(node: Node, copies: Dictionary) -> void:
	if node is GeometryInstance3D and node.material_override is ShaderMaterial:
		var original: ShaderMaterial = node.material_override
		if original.shader == TOON:
			if not copies.has(original):
				var copy: ShaderMaterial = original.duplicate()
				# I personaggi sono a piena luce e meno sporchi dello sfondo.
				copy.set_shader_parameter("tone", 1.0)
				copy.set_shader_parameter("grime", float(original.get_shader_parameter("grime")) * 0.5)
				copies[original] = copy
			node.material_override = copies[original]
	for child in node.get_children():
		_make_unique(child, copies)


## Riveste un modello importato con la resa del gioco, tenendo i suoi colori
## (presi dalla sua texture) e, volendo, ritingendoli e sporcandoli.
func toonify(root: Node, grime: float = 0.0, desaturate: float = 0.0, tint: Color = Color.WHITE,
		grime_color: Color = RUST, tone: float = 0.55, palette_snap: float = 0.0) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false) + [root]:
		if not node is MeshInstance3D or node.mesh == null:
			continue
		var source: Material = node.get_active_material(0)
		var m := ShaderMaterial.new()
		m.shader = TOON
		m.set_shader_parameter("grime", grime)
		m.set_shader_parameter("grime_color", grime_color)
		m.set_shader_parameter("desaturate", desaturate)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("tone", tone)
		m.set_shader_parameter("palette_snap", palette_snap)
		_seed += 3.7
		m.set_shader_parameter("seed", _seed)
		if source is BaseMaterial3D and source.albedo_texture != null:
			m.set_shader_parameter("use_tex", true)
			m.set_shader_parameter("tex", source.albedo_texture)
		elif source is BaseMaterial3D:
			m.set_shader_parameter("base", source.albedo_color)
		node.material_override = m
		for i in node.mesh.get_surface_count():
			node.set_surface_override_material(i, null)


func mat(color: Color, grime: float = 0.0, emissive: float = 0.0, grime_color: Color = RUST) -> ShaderMaterial:
	var key := [color, grime, emissive, grime_color]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("base", color)
	m.set_shader_parameter("grime", grime)
	m.set_shader_parameter("grime_color", grime_color)
	m.set_shader_parameter("emissive", emissive)
	_seed += 3.7
	m.set_shader_parameter("seed", _seed)
	_cache[key] = m
	return m


func _add(parent: Node3D, mesh: Mesh, pos: Vector3, rot: Vector3, material: Material, shadow: bool = true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = rot
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, grime: float = 0.0,
		rot: Vector3 = Vector3.ZERO, emissive: float = 0.0, grime_color: Color = RUST) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, pos, rot, mat(color, grime, emissive, grime_color), emissive < 0.5)


func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, grime: float = 0.0,
		rot: Vector3 = Vector3.ZERO, top_radius: float = -1.0, segments: int = 10,
		emissive: float = 0.0, grime_color: Color = RUST) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return _add(parent, mesh, pos, rot, mat(color, grime, emissive, grime_color), emissive < 0.5)


func ball(parent: Node3D, radius: float, pos: Vector3, color: Color, grime: float = 0.0,
		emissive: float = 0.0, height: float = -1.0, grime_color: Color = RUST) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 if height < 0.0 else height
	mesh.radial_segments = 12
	mesh.rings = 6
	return _add(parent, mesh, pos, Vector3.ZERO, mat(color, grime, emissive, grime_color), emissive < 0.5)


func ring(parent: Node3D, radius: float, thickness: float, pos: Vector3, color: Color,
		rot: Vector3 = Vector3.ZERO, emissive: float = 0.0, grime: float = 0.0) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius
	mesh.rings = 16
	mesh.ring_segments = 6
	return _add(parent, mesh, pos, rot, mat(color, grime, emissive), emissive < 0.5)


## Cristallo esagonale appuntito che brilla. "pos" è il suo centro.
func crystal(parent: Node3D, radius: float, height: float, pos: Vector3, rot: Vector3 = Vector3.ZERO,
		color: Color = TEAL) -> MeshInstance3D:
	var h := height / 2.0
	return loft(parent, [[circle(radius * 0.6, 6), -h], [circle(radius, 6), -h + height * 0.2],
		[circle(radius * 0.8, 6), -h + height * 0.72], [circle(0.01, 6), h]], pos, color, 0.0, rot, false, 0.7)


# --- Forme vere: profili, sezioni, tubi ------------------------------------

static func circle(radius: float, segments: int = 12, squash: float = 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in segments:
		var a := i * TAU / segments
		points.append(Vector2(cos(a) * radius, sin(a) * radius * squash))
	return points


## Rettangolo con gli angoli arrotondati (larghezza lungo x, profondità lungo z).
static func rrect(width: float, depth: float, radius: float, steps: int = 3) -> PackedVector2Array:
	var points := PackedVector2Array()
	var hx := width / 2.0 - radius
	var hz := depth / 2.0 - radius
	var corners := [Vector2(hx, hz), Vector2(-hx, hz), Vector2(-hx, -hz), Vector2(hx, -hz)]
	for c in 4:
		for i in steps + 1:
			var a := (c + float(i) / steps) * PI / 2.0
			points.append(corners[c] + Vector2(cos(a), sin(a)) * radius)
	return points


## Ruota dentata vista dall'alto.
static func gear_outline(radius: float, teeth: int, depth: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in teeth:
		var a := i * TAU / teeth
		var step := TAU / teeth
		for q: Array in [[0.0, radius - depth], [0.18, radius], [0.5, radius], [0.68, radius - depth]]:
			var ang: float = a + step * float(q[0])
			points.append(Vector2(cos(ang), sin(ang)) * float(q[1]))
	return points


## Solido che passa per una serie di sezioni [contorno, altezza]: con sezioni
## circolari è un pezzo tornito, con sezioni qualsiasi una carrozzeria.
## Tutti i contorni devono avere lo stesso numero di punti.
func loft(parent: Node3D, sections: Array, pos: Vector3, color: Color, grime: float = 0.0,
		rot: Vector3 = Vector3.ZERO, smooth: bool = true, emissive: float = 0.0, grime_color: Color = RUST,
		cap_start: bool = true, cap_end: bool = true) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for s in sections.size() - 1:
		var a: PackedVector2Array = sections[s][0]
		var b: PackedVector2Array = sections[s + 1][0]
		var ya: float = sections[s][1]
		var yb: float = sections[s + 1][1]
		var m := a.size()
		# "Fuori" si misura dal centro delle due sezioni, non dall'origine.
		var axis := Vector3.ZERO
		for i in m:
			axis += Vector3(a[i].x + b[i].x, 0, a[i].y + b[i].y)
		axis /= m * 2.0
		var face_normals: Array[Vector3] = []
		for i in m:
			var j := (i + 1) % m
			var a0 := Vector3(a[i].x, ya, a[i].y)
			var a1 := Vector3(a[j].x, ya, a[j].y)
			var b0 := Vector3(b[i].x, yb, b[i].y)
			var b1 := Vector3(b[j].x, yb, b[j].y)
			var n := (a1 - a0).cross(b0 - a0)
			if n.length() < 0.000001:
				n = (b1 - b0).cross(b0 - a0)
			n = n.normalized()
			var center := (a0 + a1 + b0 + b1) / 4.0 - axis
			if n.dot(Vector3(center.x, 0, center.z)) < 0.0:
				n = -n
			face_normals.append(n)
		for i in m:
			var j := (i + 1) % m
			var base := verts.size()
			verts.append(Vector3(a[i].x, ya, a[i].y))
			verts.append(Vector3(a[j].x, ya, a[j].y))
			verts.append(Vector3(b[i].x, yb, b[i].y))
			verts.append(Vector3(b[j].x, yb, b[j].y))
			if smooth:
				var n_i := (face_normals[(i - 1 + m) % m] + face_normals[i]).normalized()
				var n_j := (face_normals[i] + face_normals[j]).normalized()
				normals.append_array([n_i, n_j, n_i, n_j])
			else:
				var n := face_normals[i]
				normals.append_array([n, n, n, n])
			indices.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])
	for cap: Array in [[cap_start, 0, Vector3.DOWN], [cap_end, sections.size() - 1, Vector3.UP]]:
		if not cap[0]:
			continue
		var outline: PackedVector2Array = sections[cap[1]][0]
		var y: float = sections[cap[1]][1]
		var tris := Geometry2D.triangulate_polygon(outline)
		var base := verts.size()
		for point in outline:
			verts.append(Vector3(point.x, y, point.y))
			normals.append(cap[2])
		for t in tris:
			indices.append(base + t)
	return _add(parent, _array_mesh(verts, normals, indices), pos, rot, mat(color, grime, emissive, grime_color), emissive < 0.5)


## Pezzo tornito: "profile" è una lista di punti (raggio, altezza).
func lathe(parent: Node3D, profile: Array, pos: Vector3, color: Color, grime: float = 0.0,
		rot: Vector3 = Vector3.ZERO, segments: int = 12, emissive: float = 0.0, grime_color: Color = RUST) -> MeshInstance3D:
	var sections: Array = []
	for point: Vector2 in profile:
		sections.append([circle(maxf(point.x, 0.005), segments), point.y])
	return loft(parent, sections, pos, color, grime, rot, true, emissive, grime_color)


## Forma organica: anelli ellittici [altezza, raggio x, raggio z, centro x, centro z].
func blob(parent: Node3D, rings: Array, pos: Vector3, color: Color, grime: float = 0.0, rot: Vector3 = Vector3.ZERO,
		segments: int = 10, emissive: float = 0.0, grime_color: Color = RUST, smooth: bool = true) -> MeshInstance3D:
	var sections: Array = []
	for r: Array in rings:
		var outline := circle(maxf(float(r[1]), 0.005), segments, float(r[2]) / maxf(float(r[1]), 0.005))
		for i in outline.size():
			outline[i] += Vector2(float(r[3]), float(r[4]))
		sections.append([outline, float(r[0])])
	return loft(parent, sections, pos, color, grime, rot, smooth, emissive, grime_color)


## Contorno estruso in altezza (ingranaggi, piastre sagomate).
func extrude(parent: Node3D, outline: PackedVector2Array, height: float, pos: Vector3, color: Color,
		grime: float = 0.0, rot: Vector3 = Vector3.ZERO, emissive: float = 0.0) -> MeshInstance3D:
	return loft(parent, [[outline, -height / 2.0], [outline, height / 2.0]], pos, color, grime, rot, false, emissive)


## Tubo lungo un percorso: cavi, molle, tubature con le curve, corna, viticci.
## "radius" può essere un numero o una lista (un raggio per punto).
func tube(parent: Node3D, path: PackedVector3Array, radius: Variant, pos: Vector3, color: Color,
		grime: float = 0.0, segments: int = 6, emissive: float = 0.0, grime_color: Color = RUST) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var up := Vector3.UP
	for p in path.size():
		var tangent := (path[mini(p + 1, path.size() - 1)] - path[maxi(p - 1, 0)]).normalized()
		if absf(tangent.dot(up)) > 0.95:
			up = Vector3.RIGHT
		var side := tangent.cross(up).normalized()
		up = side.cross(tangent).normalized()
		var r: float = radius[p] if radius is Array else radius
		for i in segments:
			var a := i * TAU / segments
			var n := side * cos(a) + up * sin(a)
			verts.append(path[p] + n * r)
			normals.append(n)
	for p in path.size() - 1:
		for i in segments:
			var j := (i + 1) % segments
			var a0 := p * segments + i
			var a1 := p * segments + j
			var b0 := (p + 1) * segments + i
			var b1 := (p + 1) * segments + j
			indices.append_array([a0, a1, b0, a1, b1, b0])
	return _add(parent, _array_mesh(verts, normals, indices), pos, Vector3.ZERO, mat(color, grime, emissive, grime_color), emissive < 0.5)


func _array_mesh(verts: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func glow(parent: Node3D, pos: Vector3, diameter: float, color: Color, strength: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("strength", strength)
	var node := _add(parent, mesh, pos, Vector3.ZERO, m, false)
	node.scale = Vector3(diameter, diameter, 1.0)
	return node


func light(parent: Node3D, pos: Vector3, color: Color, energy: float, radius: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = radius
	l.position = pos
	parent.add_child(l)
	return l


func particles(parent: Node3D, pos: Vector3, color: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	p.mesh = mesh
	p.material_override = mat(color, 0.0, 1.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	parent.add_child(p)
	return p


func group(parent: Node3D, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node
