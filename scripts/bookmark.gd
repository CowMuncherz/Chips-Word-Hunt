extends Control
## The holding slot beside the board. The view draws the tile so it matches the grid.

signal pressed

const BoardView := preload("res://scripts/board_view.gd")

var view: BoardView
var drop_hint := false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("22120a"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("ffe14a") if drop_hint else Color("8a5a30"), false, 5.0)
	if view == null or view.board == null:
		return
	if view.board.stowed:
		view.draw_tile_on(self, size / 2.0, view.board.stowed)
	else:  # an empty ribbon bookmark
		var x := size.x / 2.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 20, 18), Vector2(x + 20, 18), Vector2(x + 20, 90), Vector2(x, 72), Vector2(x - 20, 90),
		]), Color("8a4fc0", 0.45))
