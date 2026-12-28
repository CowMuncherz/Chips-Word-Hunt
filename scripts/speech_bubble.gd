extends Control
## A cartoon balloon in which Chip calls everyone to dinner. It shows while the device's
## clock is in the dinner window, and a press on it puts it away until the next day.

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const TEXT := "Time for dinner!"
const DINNER_FROM := 16 * 60  ## 4:00 PM, in minutes after midnight.
const DINNER_UNTIL := 16 * 60 + 45  ## Gone once the clock reads 4:45 PM.
const POP_TIME := 0.25  ## Seconds to pop up or away.
const TAIL_WIDTH := 30.0
const INK := Color("2a1206")
const PAPER := Color("fffaf0")

var _tip := Vector2.ZERO  ## Where the tail ends, by Chip's mouth.
var _tail := PackedVector2Array()  ## Its two corners on the balloon, with the tip between them.
var _pop := 0.0  ## 0 is hidden, 1 is full size.
var _put_away_on := ""  ## The date of the last press.
var _box := StyleBoxFlat.new()


func _ready() -> void:
	_box.bg_color = PAPER
	_box.border_color = INK
	_box.set_border_width_all(4)
	_box.set_corner_radius_all(28)
	hide()


static func is_dinner_time(hour: int, minute: int) -> bool:
	var now := hour * 60 + minute
	return now >= DINNER_FROM and now < DINNER_UNTIL


## Puts the balloon at `rect` with its tail reaching to `tip`, both in the parent's space.
func place(rect: Rect2, tip: Vector2) -> void:
	position = rect.position
	size = rect.size
	_tip = tip - rect.position
	pivot_offset = _tip  # it grows out of Chip's mouth
	# The tail leaves from whichever edge faces the tip, tucked under the outline.
	var half := TAIL_WIDTH / 2.0
	if _tip.x <= size.x:
		var x := clampf(_tip.x, 28.0 + half, size.x - 28.0 - half)
		_tail = [Vector2(x - half, size.y - 4.0), _tip, Vector2(x + half, size.y - 4.0)]
	else:
		var y := size.y / 2.0
		_tail = [Vector2(size.x - 4.0, y - half), _tip, Vector2(size.x - 4.0, y + half)]
	queue_redraw()


## The tail counts too, or a press on it would land on Chip and scramble the board.
func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point) or Geometry2D.is_point_in_polygon(point, _tail)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_put_away_on = Time.get_date_string_from_system()
		accept_event()


func _process(delta: float) -> void:
	var now := Time.get_datetime_dict_from_system()
	var wanted := is_dinner_time(now.hour, now.minute) and _put_away_on != Time.get_date_string_from_system()
	_pop = move_toward(_pop, 1.0 if wanted else 0.0, delta / POP_TIME)
	visible = _pop > 0.0
	if visible:
		scale = Vector2.ONE * maxf(_pop * (1.0 + 0.6 * (1.0 - _pop)), 0.01)  # overshoots a little


func _draw() -> void:
	draw_style_box(_box, Rect2(Vector2.ZERO, size))
	draw_colored_polygon(_tail, PAPER)
	draw_polyline(_tail, INK, 4.0, true)
	var room := size.x - 36.0
	var font_size := 40
	while font_size > 12 and FONT.get_string_size(TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	draw_string(FONT, Vector2(18.0, size.y / 2.0 + font_size * 0.34), TEXT, HORIZONTAL_ALIGNMENT_CENTER, room, font_size, INK)
