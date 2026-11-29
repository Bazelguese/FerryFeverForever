extends "res://scripts/hud3d.gd"
## La plancia in basso a destra, fatta di pezzi veri: tre mucchi di carte
## (mazzo, scarti, consumate) che si alzano e si abbassano con le carte che
## contengono, e sotto un grosso tasto per finire il turno, che affonda
## quando lo premi. È vista dal lato opposto rispetto al tachimetro.

const BOARD_SIZE := Vector2i(104, 70)
const STACK_X := [-5.4, 0.0, 5.4]
const STACK_Z := -1.9
const KEY_Z := 1.9

## Stato da mostrare, impostato da fuori.
var counts := [0, 0, 0]
var pile_hover := -1
var key_hover := false
var key_down := false
var key_off := false

var _stacks: Array = []    # per ogni mucchio: [corpo, carta in cima, cornice accesa]
var _key: Node3D
var _key_caps: Array = []  # normale, acceso, spento
var _key_light: OmniLight3D


func _init() -> void:
	# In basso a destra: lo si guarda da destra e da sotto, così la faccia
	# pende a sinistra e in alto, verso il centro dello schermo.
	view_dir = Vector3(0.4, 1.0, 0.42)
	view_target = Vector3(0.0, 0.5, 0.0)
	view_distance = 29.0


func _build() -> void:
	# Base di lamiera, come quella del tachimetro.
	k.extrude(self, Kit.rrect(17.6, 8.6, 0.8), 1.0, Vector3(0, -0.5, 0), Kit.STEEL_DARK, 0.8)
	k.extrude(self, Kit.rrect(17.0, 8.0, 0.7), 0.14, Vector3(0, 0.07, 0), Kit.IRON, 0.6)
	for corner: Vector2 in [Vector2(-8.0, -3.5), Vector2(8.0, -3.5), Vector2(-8.0, 3.5), Vector2(8.0, 3.5)]:
		k.cyl(self, 0.22, 0.16, Vector3(corner.x, 0.2, corner.y), Kit.CREAM, 0.5, Vector3.ZERO, -1.0, 6)
	# I tre mucchi, ognuno nella sua vaschetta.
	var tops := [Kit.STEEL, Kit.BONE, Kit.CORAL]
	for i in 3:
		var at := Vector3(STACK_X[i], 0.14, STACK_Z)
		k.box(self, Vector3(4.2, 0.16, 3.0), at, Color("14111c"), 0.3)
		var lit := k.box(self, Vector3(4.4, 0.12, 3.2), at + Vector3(0, -0.02, 0), Kit.LAMP, 0.0, Vector3.ZERO, 1.0)
		var body := k.box(self, Vector3(3.5, 1.0, 2.4), at, Kit.CREAM, 0.35)
		# La carta in cima dice che mucchio è: dorso scuro, carta chiara
		# buttata di traverso, carta bruciata.
		var top := k.box(self, Vector3(3.5, 0.08, 2.4), at, tops[i], 0.2, Vector3(0, [0.0, 0.14, -0.1][i], 0))
		_stacks.append([body, top, lit])
	# Il tasto: una barra larga in tre versioni (normale, accesa, spenta).
	k.box(self, Vector3(16.4, 0.3, 3.3), Vector3(0, 0.2, KEY_Z), Kit.RUST_DARK, 0.6)
	_key = k.group(self, Vector3(0, 0.35, KEY_Z))
	var cap := Vector3(15.8, 1.0, 2.7)
	_key_caps = [
		k.box(_key, cap, Vector3(0, 0.5, 0), Kit.GOLD, 0.45),
		k.box(_key, cap, Vector3(0, 0.5, 0), Kit.YELLOW, 0.15, Vector3.ZERO, 0.6),
		k.box(_key, cap, Vector3(0, 0.5, 0), Color("4a4458"), 0.5),
	]
	_key_light = k.light(self, Vector3(0, 2.6, KEY_Z + 1.0), Kit.LAMP, 0.0, 8.0)


func _process(delta: float) -> void:
	time += delta
	for i in 3:
		var n: int = counts[i]
		var height := clampf(n * 0.14, 0.0, 1.9)
		var body: MeshInstance3D = _stacks[i][0]
		var top: MeshInstance3D = _stacks[i][1]
		body.visible = n > 0
		top.visible = n > 0
		body.scale.y = maxf(0.05, height)
		body.position.y = 0.22 + height / 2.0
		top.position.y = 0.26 + height
		_stacks[i][2].visible = pile_hover == i
	var pick := 2 if key_off else (1 if key_hover else 0)
	for i in 3:
		_key_caps[i].visible = i == pick
	# Il tasto affonda quando è premuto, e sta giù del tutto se non si può usare.
	var want := -0.55 if (key_down or key_off) else 0.0
	_key.position.y = lerpf(_key.position.y, 0.35 + want, minf(1.0, delta * 30.0))
	_key_light.light_energy = 2.0 if key_hover and not key_off else 0.0


## Rettangolo sullo schermo dell'oggetto (in pixel della sua immagine) di un
## pezzo, per metterci sopra il pulsante vero e le scritte.
func screen_rect(center: Vector3, size: Vector3) -> Rect2:
	var rect := Rect2(camera.unproject_position(center), Vector2.ZERO)
	for sx: float in [-0.5, 0.5]:
		for sz: float in [-0.5, 0.5]:
			rect = rect.expand(camera.unproject_position(center + Vector3(size.x * sx, size.y * 0.5, size.z * sz)))
	return Rect2(rect.position.floor(), rect.size.ceil())


func pile_rect(index: int) -> Rect2:
	return screen_rect(Vector3(STACK_X[index], 0.6, STACK_Z), Vector3(4.2, 1.2, 3.0))


func key_rect() -> Rect2:
	return screen_rect(Vector3(0, 0.85, KEY_Z), Vector3(15.8, 1.0, 2.7))
