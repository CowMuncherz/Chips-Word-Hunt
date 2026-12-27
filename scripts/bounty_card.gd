extends Control
## The strip that shows what Chip wants fetched, and throws the bones when it's done.

signal pressed

const Treats := preload("res://scripts/treats.gd")
const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const FLIGHT := 0.7  ## Seconds for a bone to reach the meter.
const TALL := 60.0  ## From this height there is room for a heading.

var text := "":
	set(value):
		if value != text:
			_fresh = 1.0
		text = value
var patience := 1.0  ## Share of Chip's patience left, shown as a line that shrinks.
var ready_to_fetch := false  ## The word being spelled would do it.

var _fresh := 0.0  ## Runs from 1 to 0 after the text changes.
var _bones: Array = []  # {to, bend, spin, age}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


## Sends a burst of bones over to `meter`.
func throw_bones(meter: Control) -> void:
	var to := meter.get_rect()
	for i in 9:
		_bones.append({
			to = to.position - position + to.size * Vector2(randf_range(0.1, 0.6), 0.5),
			bend = Vector2(randf_range(0, 130), randf_range(-170, -50)),
			spin = randf_range(-9, 9), age = -0.04 * i,
		})


func _process(delta: float) -> void:
	_fresh = maxf(_fresh - delta * 1.6, 0.0)
	for bone: Dictionary in _bones:
		bone.age += delta
	_bones = _bones.filter(func(b: Dictionary) -> bool: return b.age < FLIGHT)
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	var rim := Color("18e02c").lerp(Color("c9ffcf"), pulse) if ready_to_fetch else Color("8a5a30").lerp(Color("fff0a8"), _fresh)
	draw_rect(Rect2(Vector2.ZERO, size), Color("22120a").lerp(Color("6b4a1c"), _fresh))
	draw_rect(Rect2(4, size.y - 7.0, (size.x - 8.0) * patience, 4), Color("ffb93a", 0.8))
	draw_rect(Rect2(Vector2.ZERO, size), rim, false, 5.0 if ready_to_fetch else 3.0)

	var radius := minf(size.y * 0.3, 18.0)
	var ball := Vector2(radius + 10.0, size.y / 2.0 - 1.0)
	_draw_ball(ball - Vector2(0, absf(sin(_fresh * PI * 2.0)) * _fresh * size.y * 0.2), radius)

	var left := ball.x + radius + 8.0
	var room := size.x - left - 8.0
	var middle := size.y / 2.0 - 1.0
	if size.y >= TALL:
		draw_string(FONT, Vector2(left, size.y * 0.36), "FETCH!", HORIZONTAL_ALIGNMENT_LEFT, room, 20, Color("ffd23c"))
		middle = size.y * 0.64
	var font_size := 28
	while font_size > 12 and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	draw_string(FONT, Vector2(left, middle + font_size * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			Color("8dff9a") if ready_to_fetch else Color("fff1d0"))

	for bone: Dictionary in _bones:
		if bone.age >= 0.0:
			var t: float = ease(bone.age / FLIGHT, -1.6)
			var at: Vector2 = ball.lerp(bone.to, t) + bone.bend * 4.0 * t * (1.0 - t)
			Treats.draw_bone(self, at, bone.spin * t, 0.8, Color("2a1206"), 2.5)
			Treats.draw_bone(self, at, bone.spin * t, 0.8, Color("fff1d0"))


## A tennis ball.
func _draw_ball(at: Vector2, radius: float) -> void:
	draw_circle(at, radius, Color("c8e03c"), true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		var middle := PI if side > 0.0 else 0.0
		draw_arc(at + Vector2(side * radius * 1.25, 0), radius * 0.85, middle - 0.75, middle + 0.75, 10, Color("fbffe0"), 2.0, true)
