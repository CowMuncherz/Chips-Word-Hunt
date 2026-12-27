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
	var rim := Color("8a5a30")
	if drop_hint:
		rim = Color("ffe14a")
	elif view and view.using_bookmark:  # lit while its letter is in use
		rim = Color("18e02c").lerp(Color("c9ffcf"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))
	draw_rect(Rect2(Vector2.ZERO, size), rim, false, 7.0 if view and view.using_bookmark else 5.0)
	if view == null or view.board == null:
		return
	if view.board.stowed:
		view.draw_tile_on(self, size / 2.0, view.board.stowed)
	else:  # an empty ribbon bookmark
		draw_set_transform(size / 2.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-20, -36), Vector2(20, -36), Vector2(20, 36), Vector2(0, 18), Vector2(-20, 36),
		]), Color("8a4fc0", 0.45))
