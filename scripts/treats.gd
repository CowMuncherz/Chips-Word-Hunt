extends Control
## The beagle's treat meter: a row of bones that fills up, then can be spent on a dig.

signal pressed

var full := 4
var count := 0:
	set(value):
		if value > count:
			_drop = 1.0
			_settled = count
		count = value
var digging := false

var _drop := 0.0  ## Runs from 1 to 0 while the newest bones fall into place.
var _settled := 0  ## How many were there before them.
var _font: Font = preload("res://fonts/LilitaOne-Regular.ttf")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func _process(delta: float) -> void:
	_drop = maxf(_drop - delta * 2.5, 0.0)
	queue_redraw()


func _draw() -> void:
	var ready := count >= full
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	draw_rect(Rect2(Vector2.ZERO, size), Color("4a2c18") if ready else Color("22120a"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("ffb41e").lerp(Color("fff0a8"), pulse) if ready else Color("8a5a30"),
			false, 5.0 if ready else 3.0)
	var room := size.x * 0.68
	var gap := room / full
	var zoom := minf(gap / 42.0, size.y / 32.0)
	for i in full:
		var at := Vector2(8.0 + gap * (i + 0.5), size.y / 2.0)
		draw_bone(self, at, -0.4, zoom, Color("5c3c24"))
		if i < count:
			var falling := _drop if i >= _settled else 0.0
			draw_bone(self, at - Vector2(0, size.y * 0.8 * falling * falling), -0.4, zoom, Color(Color("fff1d0"), 1.0 - falling * 0.6))
	var text := "STOP" if digging else "DIG!"
	var font_size := int(clampf(minf(size.y * 0.46, (size.x - room) * 0.31), 16.0, 30.0))
	var ink := Color("ffe14a") if ready else Color(1, 0.9, 0.7, 0.3)
	draw_string(_font, Vector2(room + 4.0, size.y / 2.0 + font_size * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, size.x - room - 10.0, font_size, ink)


## A bone 35 units long at `zoom` 1. `grow` fattens it, for an outline behind another.
static func draw_bone(on: CanvasItem, at: Vector2, angle: float, zoom: float, color: Color, grow := 0.0) -> void:
	on.draw_set_transform(at, angle, Vector2.ONE * zoom)
	on.draw_rect(Rect2(-11, -4 - grow, 22, 8 + grow * 2.0), color)
	for end: Vector2 in [Vector2(-12, -4.5), Vector2(-12, 4.5), Vector2(12, -4.5), Vector2(12, 4.5)]:
		on.draw_circle(end, 5.5 + grow, color, true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO)
