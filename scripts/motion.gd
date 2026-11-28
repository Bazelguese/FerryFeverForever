extends RefCounted
## Come si muove l'interfaccia: movimento continuo, con un piccolo rimbalzo
## all'arrivo, e posizioni sempre sul pixel intero. La fluidità è una scelta
## di fondo del gioco.


## Da 0 a 1, con un piccolo rimbalzo oltre l'arrivo se richiesto.
static func ease_out(t: float, bounce: bool = true) -> float:
	var back := 1.70158 if bounce else 0.0
	var u := clampf(t, 0.0, 1.0) - 1.0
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
		node.position = (state["from"] as Vector2).lerp(to, ease_out(t, bounce)).round(), 0.0, 1.0, duration)
	return tween


## Raddrizza o inclina un elemento.
static func turn(node: Control, to: float, duration: float, delay: float = 0.0) -> void:
	node.create_tween().tween_property(node, "rotation", to, duration).set_delay(delay) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Fa sparire un elemento in dissolvenza e lo elimina.
static func vanish(node: CanvasItem, duration: float, delay: float = 0.0) -> void:
	var tween := node.create_tween()
	tween.tween_property(node, "modulate:a", 0.0, duration).set_delay(delay)
	tween.tween_callback(node.queue_free)
