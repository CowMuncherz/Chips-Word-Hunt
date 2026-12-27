extends Control
## Chip, the beagle who minds the board. A click on the beagle scrambles the letters.
##
## Its frames come from the clips in assets/animations, cut out and packed into sheets.
## mascot.mp4's ends don't match, so it plays forwards then backwards to loop smoothly.
## mascot-treat.mp4, for when a dig is ready, was trimmed to a stretch that loops as it is.

signal pressed

const SHEET := preload("res://assets/mascot/beagle.webp")
const TREAT_SHEET := preload("res://assets/mascot/beagle_treat.webp")
const FRAME := Vector2(224, 316)
const SHEET_COLUMNS := 18
const FRAMES := 96
const TREAT_FRAMES := 71
const FPS := 12.0
const SILL := 40.0
const NAME := "Chip"
const NAME_HEIGHT := 24.0  ## Room for his name: under the niche, or on the sill of a wide one.
const NAME_FONT := preload("res://fonts/LilitaOne-Regular.ttf")

var worried := false
var enabled := true
## Bouncing with a bone, while there is a dig to use.
var treating := false:
	set(value):
		if value != treating:
			_clip_time = 0.0
		treating = value

var _time := 0.0
var _clip_time := 0.0
var _hop := 0.0

@onready var _caption: Label = $ScrambleLabel


func _ready() -> void:
	resized.connect(_place_caption)
	_place_caption()


func cheer() -> void:
	_hop = 1.0


func _gui_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		cheer()
		pressed.emit()


func _process(delta: float) -> void:
	_time += delta
	_clip_time += delta
	_hop = maxf(_hop - delta * 1.6, 0.0)
	queue_redraw()


## Short, wide niches put the caption beside the beagle so it can use the full height.
func _is_wide() -> bool:
	return size.x > size.y * 1.2


## Where the wooden niche ends; his name goes below.
func _bottom() -> float:
	return size.y if _is_wide() else size.y - NAME_HEIGHT


func _place_caption() -> void:
	if _is_wide():
		_caption.position = Vector2(size.x * 0.46, 10.0)
		_caption.size = Vector2(size.x * 0.54 - 14.0, size.y - 10.0 - NAME_HEIGHT)
	else:
		_caption.position = Vector2(0, _bottom() - SILL + 5.0)
		_caption.size = Vector2(size.x, SILL - 5.0)


func _draw() -> void:
	# Niche with a sill for the beagle to stand on.
	var bottom := _bottom()
	var sill := NAME_HEIGHT if _is_wide() else SILL
	draw_rect(Rect2(0, 0, size.x, bottom), Color("22120a"))
	draw_rect(Rect2(14, 10, size.x - 28, bottom - 10 - sill), Color("4a2c18"))
	for x: float in [7.0, size.x - 7.0]:
		draw_line(Vector2(x, 0), Vector2(x, bottom), Color("8a5a30"), 14.0)
		draw_line(Vector2(x - 3, 0), Vector2(x - 3, bottom), Color("a87440"), 3.0)
	draw_rect(Rect2(0, bottom - sill, size.x, sill), Color("8a5a30"))
	draw_rect(Rect2(0, bottom - sill, size.x, 5), Color("b98350"))
	draw_rect(Rect2(0, 0, size.x, 10), Color("8a5a30"))

	var room := Vector2(size.x * 0.46 if _is_wide() else size.x - 12.0, bottom - sill - 14.0)
	var fit := minf(room.x / FRAME.x, room.y / FRAME.y)
	var drawn := FRAME * fit
	var left := 12.0 if _is_wide() else (size.x - drawn.x) / 2.0
	var hop := absf(sin(_hop * PI * 2.0)) * 0.1 * drawn.y * _hop
	hop = minf(hop, bottom - sill - drawn.y - 2.0)  # keep its head inside the niche
	var shiver := sin(_time * 38.0) * 1.6 if worried else 0.0
	var feet := bottom - sill + 3.0
	draw_set_transform(Vector2(left + drawn.x * 0.5, feet), 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, drawn.x * 0.34, Color(0, 0, 0, 0.3), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(TREAT_SHEET if treating else SHEET, Rect2(Vector2(left + shiver, feet - drawn.y - maxf(hop, 0.0)), drawn), _frame_rect())
	var middle := left + drawn.x / 2.0
	var base := Vector2(middle - 60.0, bottom - 5.0 if _is_wide() else size.y - 4.0)
	draw_string_outline(NAME_FONT, base, NAME, HORIZONTAL_ALIGNMENT_CENTER, 120, 21, 7, Color("2a1206"))
	draw_string(NAME_FONT, base, NAME, HORIZONTAL_ALIGNMENT_CENTER, 120, 21, Color("ffd23c"))


func _frame_rect() -> Rect2:
	var index := floorf(_clip_time * FPS)
	index = fmod(index, TREAT_FRAMES) if treating else pingpong(index, FRAMES - 1)
	return Rect2(Vector2(int(index) % SHEET_COLUMNS, int(index) / SHEET_COLUMNS) * FRAME, FRAME)
