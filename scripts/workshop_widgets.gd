extends RefCounted
## Comandi dell'officina disegnati sulla griglia a 480x270: cursore, elenco,
## griglia di colori. Quelli del motore a questa risoluzione vengono troppo
## grandi (vedi plate_button.gd).

const UI := preload("res://scripts/ui.gd")


## Una riga: nome, barra da trascinare, valore. Tasto destro: torna al valore
## di partenza.
class NumberRow extends Control:
	signal changed(value: float)

	const LABEL_W := 44.0
	const VALUE_W := 26.0

	var label := ""
	var min_value := 0.0
	var max_value := 1.0
	var step := 0.01
	var default_value := 0.0
	var decimals := 2
	var value := 0.0:
		set(v):
			if not is_equal_approx(v, value):
				value = v
				queue_redraw()
	## Legge il valore dai dati: l'officina la richiama a ogni fotogramma, così
	## la riga segue anche ciò che si trascina nella scena.
	var getter := Callable()
	var dragging := false
	var _hover := false

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_HSIZE
		mouse_entered.connect(func() -> void:
			_hover = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_hover = false
			queue_redraw())

	func _track() -> Rect2:
		return Rect2(LABEL_W, 1, size.x - LABEL_W - VALUE_W, size.y - 2)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				dragging = event.pressed
				if dragging:
					_set_from(event.position.x)
				queue_redraw()
			elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
				_emit(default_value)
		elif event is InputEventMouseMotion and dragging:
			_set_from(event.position.x)

	func _set_from(x: float) -> void:
		var track := _track()
		var t := clampf((x - track.position.x - 1.0) / maxf(1.0, track.size.x - 2.0), 0.0, 1.0)
		_emit(snappedf(lerpf(min_value, max_value, t), step))

	func _emit(v: float) -> void:
		v = clampf(v, min_value, max_value)
		if not is_equal_approx(v, value):
			value = v
			changed.emit(v)

	func _draw() -> void:
		var small := UI.small()
		var ink := UI.YELLOW if (_hover or dragging) else UI.CREAM
		UI.text(self, small, Rect2(0, 0, LABEL_W - 2, size.y), label, UI.SMALL, ink, HORIZONTAL_ALIGNMENT_LEFT)
		var track := _track()
		draw_rect(track, UI.STEEL_DARK)
		draw_rect(track.grow(-1), UI.NAVY)
		var t := clampf(inverse_lerp(min_value, max_value, value), 0.0, 1.0)
		var inner := track.grow(-1)
		# Il valore di partenza è segnato da una tacca.
		var mark := clampf(inverse_lerp(min_value, max_value, default_value), 0.0, 1.0)
		draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * t), inner.size.y)), UI.GOLD if not dragging else UI.YELLOW)
		draw_rect(Rect2(inner.position.x + roundf((inner.size.x - 1) * mark), track.position.y, 1, track.size.y), UI.CREAM)
		var shown := ("%." + str(decimals) + "f") % value
		UI.text(self, small, Rect2(size.x - VALUE_W + 2, 0, VALUE_W - 2, size.y), shown, UI.SMALL, ink, HORIZONTAL_ALIGNMENT_RIGHT)


## Elenco di righe di testo che scorre con la rotella.
class PickList extends Control:
	signal picked(index: int)

	const ROW := 8.0

	var items: Array = []:
		set(v):
			items = v
			_clamp()
			queue_redraw()
	## Facoltativo: un quadratino di colore davanti a ogni riga.
	var colors: Array = []
	var selected := -1:
		set(v):
			selected = v
			queue_redraw()
	var scroll := 0
	var _hover := -1

	func _ready() -> void:
		clip_contents = true
		mouse_exited.connect(func() -> void:
			_hover = -1
			queue_redraw())

	func rows() -> int:
		return int((size.y - 2.0) / ROW)

	func _clamp() -> void:
		scroll = clampi(scroll, 0, maxi(0, items.size() - rows()))

	## Porta in vista la riga scelta.
	func reveal(index: int) -> void:
		if index < scroll:
			scroll = index
		elif index >= scroll + rows():
			scroll = index - rows() + 1
		_clamp()
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				scroll -= 2
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				scroll += 2
			elif event.button_index == MOUSE_BUTTON_LEFT:
				var index := scroll + int((event.position.y - 1.0) / ROW)
				if index >= 0 and index < items.size():
					picked.emit(index)
			_clamp()
			queue_redraw()
			accept_event()
		elif event is InputEventMouseMotion:
			_hover = scroll + int((event.position.y - 1.0) / ROW)
			queue_redraw()

	func _draw() -> void:
		var small := UI.small()
		draw_rect(Rect2(Vector2.ZERO, size), UI.STEEL_DARK)
		draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), UI.NAVY)
		for r in rows():
			var index := scroll + r
			if index >= items.size():
				break
			var rect := Rect2(1, 1 + r * ROW, size.x - 5, ROW)
			var ink := UI.CREAM
			if index == selected:
				draw_rect(rect, UI.YELLOW)
				ink = UI.NAVY
			elif index == _hover:
				draw_rect(rect, UI.PANEL)
			var indent := 2.0
			if index < colors.size():
				draw_rect(Rect2(rect.position + Vector2(2, 1), Vector2(6, 6)), UI.NAVY)
				draw_rect(Rect2(rect.position + Vector2(3, 2), Vector2(4, 4)), colors[index])
				indent = 10.0
			UI.text(self, small, Rect2(rect.position + Vector2(indent, 0), rect.size - Vector2(indent, 0)), str(items[index]),
				UI.SMALL, ink, HORIZONTAL_ALIGNMENT_LEFT)
		# Barra di scorrimento.
		if items.size() > rows():
			var h := size.y - 2.0
			var bar := maxf(4.0, roundf(h * rows() / items.size()))
			var top := roundf((h - bar) * scroll / maxf(1.0, items.size() - rows()))
			draw_rect(Rect2(size.x - 4, 1 + top, 3, bar), UI.STEEL)


## Griglia di colori da cliccare.
class Swatches extends Control:
	signal picked(index: int)

	var colors: Array = []:
		set(v):
			colors = v
			queue_redraw()
	var selected := -1:
		set(v):
			selected = v
			queue_redraw()
	var cell := 9.0
	var columns := 15

	static func height_for(count: int, columns_count: int, cell_size: float) -> float:
		return ceilf(float(maxi(count, 1)) / columns_count) * cell_size + 1.0

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var index := int(event.position.x / cell) + int(event.position.y / cell) * columns
			if event.position.x < columns * cell and index >= 0 and index < colors.size():
				picked.emit(index)

	func _draw() -> void:
		for i in colors.size():
			var rect := Rect2(Vector2(i % columns, floori(float(i) / columns)) * cell, Vector2(cell + 1, cell + 1))
			draw_rect(rect, UI.CREAM if i == selected else UI.NAVY)
			draw_rect(rect.grow(-1), colors[i])
			if i == selected:
				# Doppia cornice: chiara fuori, scura dentro, così si vede su ogni colore.
				draw_rect(rect.grow(-1), UI.NAVY)
				draw_rect(rect.grow(-2), colors[i])


## Una riga di testo da scrivere: clic per cominciare, Invio per confermare.
## Accetta solo ciò che può stare in un nome di file.
class TextField extends Control:
	signal submitted(text: String)

	var text := "":
		set(v):
			text = v
			queue_redraw()
	var max_length := 24
	var _time := 0.0

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_IBEAM
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _process(delta: float) -> void:
		if has_focus():
			_time += delta
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			accept_event()
		elif event is InputEventKey and event.pressed and has_focus():
			if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
				release_focus()
				submitted.emit(text)
			elif event.keycode == KEY_ESCAPE:
				release_focus()
			elif event.keycode == KEY_BACKSPACE:
				text = text.left(-1)
			elif event.unicode > 0 and text.length() < max_length:
				var ch := char(event.unicode).to_lower()
				if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_":
					text += ch
				elif ch == " " or ch == "-":
					text += "_"
			accept_event()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, UI.YELLOW if has_focus() else UI.STEEL_DARK)
		draw_rect(rect.grow(-1), UI.NAVY)
		var small := UI.small()
		var shown := text.to_upper()
		UI.text(self, small, Rect2(4, 0, size.x - 8, size.y - 1), shown, UI.SMALL, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		if has_focus() and fmod(_time, 1.0) < 0.5:
			draw_rect(Rect2(5 + UI.width(small, shown, UI.SMALL), 2, 1, size.y - 4), UI.YELLOW)
		elif not has_focus():
			UI.text(self, small, Rect2(4, 0, size.x - 8, size.y - 1), "NOME", UI.SMALL, UI.STEEL_DARK, HORIZONTAL_ALIGNMENT_RIGHT)
