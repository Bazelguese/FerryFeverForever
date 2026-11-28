extends Control
## Elenco delle carte di un mucchio (mazzo, scarti, consumate), aperto sopra
## lo scontro. Un clic in qualunque punto lo chiude.
##
## Il mazzo è mostrato in ordine alfabetico, non nell'ordine in cui verrà
## pescato: quello resta nascosto.

const CardDB := preload("res://scripts/card_db.gd")
const UI := preload("res://scripts/ui.gd")
const Sound := preload("res://scripts/sound.gd")

var title := ""
var scenario := "rail"
var note := ""
var rows: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open(pile_title: String, cards: Array, face: String, pile_note: String) -> void:
	title = pile_title
	scenario = face
	note = pile_note
	var counts := {}
	for card: Dictionary in cards:
		counts[card["id"]] = int(counts.get(card["id"], 0)) + 1
	var ids: Array = counts.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return CardDB.face_name(a, face) < CardDB.face_name(b, face))
	rows.clear()
	for id: String in ids:
		rows.append({"id": id, "count": counts[id]})
	visible = true
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Sound.play("close")
		visible = false
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color(UI.BLACK, 0.7))
	var small := UI.small()
	var h := 34.0 + maxf(1.0, rows.size()) * 10.0 + 14.0
	var box := Rect2(70, roundf((UI.SCREEN.y - h) / 2.0), 340, h)
	UI.frame_box(self, box, UI.DIM, UI.BLACK)
	var total := 0
	for row: Dictionary in rows:
		total += int(row["count"])
	var x := UI.mono_text(self, box.position.x + 8.0, box.position.y + 15.0, title, UI.AMBER, UI.MONO, false)
	UI.mono_text(self, x + 7.0, box.position.y + 15.0, "%d carte" % total, UI.DIM, UI.MONO, false)
	draw_rect(Rect2(box.position.x + 8, box.position.y + 21, box.size.x - 16, 1), UI.FAINT)
	var y := box.position.y + 27.0
	if rows.is_empty():
		UI.text(self, small, Rect2(box.position.x + 8, y, 300, 9), "NESSUNA CARTA.", UI.SMALL, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT)
	for row: Dictionary in rows:
		var id: String = row["id"]
		# Quante copie, costo, nome, e le regole su una riga.
		UI.text(self, small, Rect2(box.position.x + 8, y, 14, 9), "%dX" % row["count"], UI.SMALL, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT)
		draw_rect(Rect2(box.position.x + 24, y + 1, 9, 8), UI.AMBER)
		UI.text(self, small, Rect2(box.position.x + 24, y, 10, 9), str(CardDB.cost(id, scenario)), UI.SMALL, UI.BLACK)
		UI.text(self, small, Rect2(box.position.x + 38, y, 110, 9), CardDB.face_name(id, scenario).to_upper(), UI.SMALL, UI.BONE,
			HORIZONTAL_ALIGNMENT_LEFT)
		UI.text(self, small, Rect2(box.position.x + 150, y, 184, 9), ", ".join(CardDB.face_lines(id, scenario)).to_upper(), UI.SMALL,
			UI.DIM, HORIZONTAL_ALIGNMENT_LEFT)
		y += 10.0
	UI.text(self, small, Rect2(box.position.x + 8, box.end.y - 12, box.size.x - 16, 9), note, UI.SMALL, UI.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
