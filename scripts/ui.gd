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
