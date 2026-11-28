extends RefCounted
## Tavolozza, caratteri e mattoni grafici condivisi da scritte, carte e mappa.
##
## Tutto il gioco è disegnato su una griglia di 480x270 pixel, ingrandita
## quattro volte fino a 1920x1080. Regole dello stile: spigoli vivi, bordi da
## un pixel, pochi colori pieni, e ogni carattere usato solo alla dimensione
## in cui i suoi pixel cadono esatti sulla griglia.

const SCREEN := Vector2(480, 270)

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

## Dimensioni esatte dei caratteri: a queste i pixel cadono sulla griglia.
const SMALL := 11   # Micro 5: testi fitti, alto 5 pixel
const MEDIUM := 16  # Jersey 15: etichette, numeri, titoli
const HUGE := 32    # Jersey 15 raddoppiato: cifre e titoli grandi

static var _fonts := {}


static func small() -> Font:
	return _font("res://fonts/Micro5.ttf")


static func medium() -> Font:
	return _font("res://fonts/Jersey15.ttf")


static func _font(path: String) -> Font:
	if not _fonts.has(path):
		var font: FontFile = load(path)
		font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		font.hinting = TextServer.HINTING_NONE
		font.force_autohinter = false
		_fonts[path] = font
	return _fonts[path]


## Targa con bordo pieno e ombra spostata di un pixel.
static func plate(ci: CanvasItem, rect: Rect2, fill: Color, border: Color, width: float = 1.0,
		shadow: bool = true) -> void:
	if shadow:
		ci.draw_rect(Rect2(rect.position + Vector2(1, 1), rect.size), Color(0.01, 0.01, 0.04, 0.8))
	ci.draw_rect(rect, border)
	ci.draw_rect(rect.grow(-width), fill)


## Testo centrato in un rettangolo, anche in verticale.
static func text(ci: CanvasItem, font: Font, rect: Rect2, value: String, font_size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var y := rect.position.y + (rect.size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	ci.draw_string(font, Vector2(roundf(rect.position.x), roundf(y)), value, align, roundf(rect.size.x), font_size, color)


static func width(font: Font, value: String, font_size: int) -> float:
	return font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Spezza un testo in righe che stanno nella larghezza data.
static func wrap(font: Font, value: String, font_size: int, max_width: float) -> Array[String]:
	var lines: Array[String] = []
	var line := ""
	for word in value.split(" "):
		var attempt := word if line == "" else line + " " + word
		if width(font, attempt, font_size) > max_width and line != "":
			lines.append(line)
			line = word
		else:
			line = attempt
	if line != "":
		lines.append(line)
	return lines


## Disegna una piccola icona da una mappa di caratteri: un quadrato per lettera.
static func pixel_icon(ci: CanvasItem, rows: Array, top_left: Vector2, cell: float, colors: Dictionary) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var key := row[x]
			if colors.has(key):
				ci.draw_rect(Rect2(top_left + Vector2(x, y) * cell, Vector2(cell, cell)), colors[key])
