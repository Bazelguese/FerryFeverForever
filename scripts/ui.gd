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

# Stile dell'interfaccia: fondo nero, righe sottili, pochi accenti. Il rosso è
# il pericolo, l'ambra ciò che è del giocatore, l'azzurro la difesa.
const BLACK := Color("08060c")
const BONE := Color("efe6d0")
const DIM := Color("9a917f")
const FAINT := Color("5a5348")
const RED := Color("e0283a")
const AMBER := Color("f2c14e")
const SKY := Color("8fb8ff")
# Gli stessi accenti, più scuri, per il testo su fondo chiaro.
const INK_RED := Color("b8182a")
const INK_SKY := Color("2a56a8")
const INK_AMBER := Color("8a5c00")

## Dimensioni esatte dei caratteri: a queste i pixel cadono sulla griglia.
const SMALL := 11   # Micro 5: testi fitti, alto 5 pixel
const MEDIUM := 16  # Jersey 15: etichette, numeri, titoli
const HUGE := 32    # Jersey 15 raddoppiato: cifre e titoli grandi
const MONO := 11    # Departure Mono: frasi ed etichette dell'interfaccia
const MONO_BIG := 22  # Departure Mono raddoppiato: cifre grandi

const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static var _fonts := {}
static var _glows := {}
static var _vignette: Texture2D


static func small() -> Font:
	return _font("res://fonts/Micro5.ttf")


static func medium() -> Font:
	return _font("res://fonts/Jersey15.ttf")


static func mono() -> Font:
	return _font("res://fonts/DepartureMono-Regular.otf")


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


# --- Stile dell'interfaccia ---------------------------------------------------

static func mono_width(value: String, font_size: int = MONO) -> float:
	return mono().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Testo a spaziatura fissa; y è la riga di base. Restituisce la x dopo il testo.
## L'ombra di un pixel lo tiene leggibile anche sopra la scena.
static func mono_text(ci: CanvasItem, x: float, y: float, value: String, color: Color, font_size: int = MONO,
		shadow: bool = true) -> float:
	var at := Vector2(roundf(x), roundf(y))
	if shadow:
		ci.draw_string(mono(), at + Vector2(1, 1), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(BLACK, 0.9))
	ci.draw_string(mono(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	return at.x + mono_width(value, font_size)


## Riga centrata fatta di pezzi [testo, colore]: le parole chiave spiccano.
static func rich(ci: CanvasItem, center: float, y: float, parts: Array, font_size: int = MONO) -> void:
	var total := 0.0
	for part: Array in parts:
		total += mono_width(part[0], font_size)
	var x := roundf(center - total / 2.0)
	for part: Array in parts:
		x = mono_text(ci, x, y, part[0], part[1], font_size)


## Riquadro col bordo di un pixel.
static func frame_box(ci: CanvasItem, rect: Rect2, edge: Color, fill: Color = Color(0.031, 0.024, 0.047, 0.84)) -> void:
	ci.draw_rect(rect, fill)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), edge)
	ci.draw_rect(Rect2(rect.position.x, rect.end.y - 1, rect.size.x, 1), edge)
	ci.draw_rect(Rect2(rect.position, Vector2(1, rect.size.y)), edge)
	ci.draw_rect(Rect2(rect.end.x - 1, rect.position.y, 1, rect.size.y), edge)


## Linea a scalini di un pixel: quelle del motore non starebbero sulla griglia.
static func pixel_line(ci: CanvasItem, a: Vector2, b: Vector2, color: Color) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / maxf(steps, 1.0)).round()
		ci.draw_rect(Rect2(p, Vector2(1, 1)), color)


## Alone a retinatura: fitto al centro, rado verso il bordo. L'immagine si
## costruisce una volta per ogni raggio e poi si tinge.
static func glow(ci: CanvasItem, center: Vector2, radius: int, color: Color) -> void:
	if not _glows.has(radius):
		var side := radius * 2 + 1
		var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
		for y in side:
			for x in side:
				var d := Vector2(x - radius, y - radius).length() / radius
				if d < 1.0 and (1.0 - d) * (1.0 - d) * 16.0 > BAYER[(x & 3) + (y & 3) * 4] + 0.5:
					image.set_pixel(x, y, Color.WHITE)
		_glows[radius] = ImageTexture.create_from_image(image)
	# Allineato a multipli di quattro: la trama non scivola quando l'alone si sposta.
	var at := (center - Vector2(radius, radius)).round()
	ci.draw_texture(_glows[radius], Vector2(roundf(at.x / 4.0) * 4.0, roundf(at.y / 4.0) * 4.0), color)


## Scurisce la fascia alta, quella bassa e i bordi: lì sta l'interfaccia, e lo
## sguardo resta sulla scena al centro.
static func vignette() -> Texture2D:
	if _vignette == null:
		var image := Image.create(int(SCREEN.x), int(SCREEN.y), false, Image.FORMAT_RGBA8)
		for y in int(SCREEN.y):
			for x in int(SCREEN.x):
				var edge := maxf(absf(x - 240.0) / 240.0, absf(y - 135.0) / 135.0)
				var top := clampf((84.0 - y) / 60.0, 0.0, 1.0)
				var bottom := clampf((y - 184.0) / 40.0, 0.0, 1.0)
				var dark := maxf(maxf(top, bottom), clampf((edge - 0.86) / 0.14, 0.0, 1.0))
				if dark * 16.0 > BAYER[(x & 3) + (y & 3) * 4] + 0.5:
					image.set_pixel(x, y, Color(BLACK, 0.88))
		_vignette = ImageTexture.create_from_image(image)
	return _vignette
