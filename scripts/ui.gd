extends RefCounted
## Tavolozza, caratteri e mattoni grafici condivisi da scritte e carte.
## Regola dello stile: spigoli vivi, bordi da 4 pixel, pochi colori pieni.

const NAVY := Color("0b0e2a")
const PANEL := Color("161c4a")
const CREAM := Color("f4e6c2")
const GOLD := Color("c98a12")
const YELLOW := Color("f6b815")
const CORAL := Color("ea5139")
const DARK_RED := Color("8f1d1d")
const STEEL := Color("7c95d8")
const STEEL_DARK := Color("36406e")
const LCD := Color("a6ecc8")
const LCD_INK := Color("0e3a38")
const TEAL := Color("35e0b0")
const SHIELD := Color("7fd4ff")

static var _title: Font
static var _body: Font


static func title() -> Font:
	if _title == null:
		_title = _pixel_font("res://fonts/Jersey20.ttf")
	return _title


static func body() -> Font:
	if _body == null:
		_body = _pixel_font("res://fonts/PixelifySans.ttf")
	return _body


static func _pixel_font(path: String) -> Font:
	var font: FontFile = load(path)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.hinting = TextServer.HINTING_NONE
	return font


## Targa con bordo pieno e ombra spostata, senza angoli arrotondati.
static func plate(ci: CanvasItem, rect: Rect2, fill: Color, border: Color, width: float = 4.0,
		shadow: bool = true) -> void:
	if shadow:
		ci.draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size), Color(0.01, 0.01, 0.04, 0.75))
	ci.draw_rect(rect, border)
	ci.draw_rect(rect.grow(-width), fill)


## Testo centrato in un rettangolo, anche in verticale.
static func text(ci: CanvasItem, font: Font, rect: Rect2, value: String, font_size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var y := rect.position.y + (rect.size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	ci.draw_string(font, Vector2(rect.position.x, roundf(y)), value, align, rect.size.x, font_size, color)


## Disegna una piccola icona da una mappa di caratteri: un quadrato per lettera.
static func pixel_icon(ci: CanvasItem, rows: Array, top_left: Vector2, cell: float, colors: Dictionary) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var key := row[x]
			if colors.has(key):
				ci.draw_rect(Rect2(top_left + Vector2(x, y) * cell, Vector2(cell, cell)), colors[key])


## Bottone nello stile delle targhe. Con selected = false è una targa scura:
## serve per le scelte non attive e per le evocazioni che non si possono usare.
static func make_button(label: String, font_size: int = 30, selected: bool = true) -> Button:
	var button := Button.new()
	button.text = label
	button.add_theme_font_override("font", title())
	button.add_theme_font_size_override("font_size", font_size)
	style_button(button, selected)
	return button


## dim_disabled = false tiene i colori anche da disattivato: serve per le
## targhe che mostrano qualcosa ma non si premono.
static func style_button(button: Button, selected: bool = true, accent: Color = YELLOW,
		dim_disabled: bool = true) -> void:
	var ink := NAVY if selected else CREAM
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, ink)
	button.add_theme_color_override("font_hover_color", NAVY)
	button.add_theme_color_override("font_disabled_color", STEEL_DARK if selected and dim_disabled else ink)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = accent if selected else PANEL
		if state in ["hover", "pressed"]:
			box.bg_color = CREAM
		elif state == "disabled" and dim_disabled:
			box.bg_color = PANEL
		box.border_color = NAVY if selected else STEEL_DARK
		box.set_border_width_all(4)
		box.anti_aliasing = false
		button.add_theme_stylebox_override(state, box)
