extends Control
## Riquadro informativo che compare passando sopra una carta, un oggetto o
## un'evocazione. I suggerimenti del motore a questa risoluzione vengono
## troppo grandi, quindi lo disegniamo noi.
##
## sections: lista di colonne {"title": String, "lines": Array, "dim": bool}.

const UI := preload("res://scripts/ui.gd")
const CardDB := preload("res://scripts/card_db.gd")

const COLUMN := 92.0

var sections: Array = []


## Mostra entrambe le facce di una carta; quella in uso è in evidenza.
func show_card(id: String, scenario: String, anchor: Rect2) -> void:
	var list: Array = []
	for face: String in ["rail", "foot"]:
		var lines: Array[String] = [CardDB.face_name(id, face).to_upper(), "COSTO %d" % CardDB.cost(id, face)]
		lines.append_array(CardDB.face_lines(id, face))
		list.append({"title": str(CardDB.SCENARIO_LABELS[face]).to_upper(), "lines": lines, "dim": face != scenario})
	show_sections(list, anchor)


## Mostra solo l'altra faccia: quella in uso si legge già sulla carta.
func show_other_face(id: String, scenario: String, anchor: Rect2) -> void:
	var face := "foot" if scenario == "rail" else "rail"
	var lines: Array[String] = [CardDB.face_name(id, face).to_upper(), "COSTO %d" % CardDB.cost(id, face)]
	lines.append_array(CardDB.face_lines(id, face))
	show_sections([{"title": str(CardDB.SCENARIO_LABELS[face]).to_upper(), "lines": lines, "dim": true}], anchor)


func show_text(title: String, text: String, anchor: Rect2) -> void:
	show_sections([{"title": title.to_upper(), "lines": [text], "dim": false}], anchor)


## anchor: il rettangolo dell'oggetto descritto; il riquadro gli sta sopra, o
## sotto se sopra non c'è posto.
func show_sections(list: Array, anchor: Rect2) -> void:
	sections = []
	var rows := 0
	for section: Dictionary in list:
		var wrapped: Array[String] = []
		for line: String in section["lines"]:
			wrapped.append_array(UI.wrap(UI.small(), line.to_upper(), UI.SMALL, COLUMN - 8.0))
		sections.append({"title": section["title"], "lines": wrapped, "dim": section["dim"]})
		rows = maxi(rows, wrapped.size())
	size = Vector2(COLUMN * sections.size() + 1.0, 15.0 + rows * 8.0 + 3.0)
	var x := clampf(roundf(anchor.get_center().x - size.x / 2.0), 2.0, UI.SCREEN.x - size.x - 2.0)
	var y := anchor.position.y - size.y - 3.0
	if y < 2.0:
		y = anchor.end.y + 3.0
	position = Vector2(x, roundf(y))
	visible = true
	queue_redraw()


func _draw() -> void:
	UI.frame_box(self, Rect2(Vector2.ZERO, size), UI.DIM, UI.BLACK)
	var small := UI.small()
	for i in sections.size():
		var section: Dictionary = sections[i]
		var x := 1.0 + i * COLUMN
		var dim: bool = section["dim"]
		draw_rect(Rect2(x + 3.0, 11, COLUMN - 7.0, 1), UI.FAINT if dim else UI.AMBER)
		UI.text(self, small, Rect2(x, 1, COLUMN - 1.0, 9), section["title"], UI.SMALL, UI.FAINT if dim else UI.AMBER)
		if i > 0:
			draw_rect(Rect2(x - 1.0, 1, 1, size.y - 2.0), UI.FAINT)
		var lines: Array = section["lines"]
		for k in lines.size():
			UI.text(self, small, Rect2(x + 4.0, 13 + k * 8, COLUMN - 8.0, 9), lines[k], UI.SMALL,
				UI.DIM if dim else UI.BONE, HORIZONTAL_ALIGNMENT_LEFT)
