extends RefCounted
## Come si muove l'interfaccia. Due stili, per scegliere:
##   - fluido: movimento continuo, con un piccolo rimbalzo all'arrivo,
##     rotazioni e dissolvenze morbide;
##   - a scatti: pochi fotogrammi netti (12 al secondo), niente rotazioni in
##     volo, niente dissolvenze: le cose spariscono lampeggiando.
## In entrambi le posizioni cadono sempre sul pixel intero.
## Per provare lo stile a scatti: variabile d'ambiente FFF_ANIM=steps.

const FPS := 12.0

static var stepped := OS.get_environment("FFF_ANIM") == "steps"


## Tempo che avanza a gradini nello stile a scatti.
static func clock(t: float) -> float:
	return floorf(t * FPS) / FPS if stepped else t


## Da 0 a 1 con un piccolo rimbalzo oltre l'arrivo.
static func ease_out(t: float, duration: float, bounce: bool = true) -> float:
	if stepped:
		var frames := maxf(2.0, roundf(duration * FPS))
		t = minf(1.0, ceilf(t * frames - 0.001) / frames)
	var back := 1.70158 if bounce else 0.0
	var u := t - 1.0
	return 1.0 + (back + 1.0) * u * u * u + back * u * u


## Sposta un elemento fino a `to`.
static func fly(node: Control, to: Vector2, duration: float, delay: float = 0.0, bounce: bool = true) -> Tween:
	var tween := node.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	var state := {}
	tween.tween_method(func(t: float) -> void:
		if not state.has("from"):
			state["from"] = node.position
		node.position = (state["from"] as Vector2).lerp(to, ease_out(t, duration, bounce)).round(), 0.0, 1.0, duration)
	return tween


## Raddrizza o inclina: morbido nello stile fluido, di colpo in quello a scatti.
static func turn(node: Control, to: float, duration: float, delay: float = 0.0) -> void:
	var tween := node.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	if stepped:
		tween.tween_callback(func() -> void: node.rotation = to)
	else:
		tween.tween_property(node, "rotation", to, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Fa sparire un elemento e lo elimina: dissolvenza, oppure lampeggio.
static func vanish(node: CanvasItem, duration: float, delay: float = 0.0) -> void:
	var tween := node.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	if stepped:
		tween.tween_method(func(t: float) -> void:
			node.visible = int(t * duration * FPS) % 2 == 0, 0.0, 1.0, duration)
	else:
		tween.tween_property(node, "modulate:a", 0.0, duration)
	tween.tween_callback(node.queue_free)
