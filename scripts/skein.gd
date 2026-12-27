extends Control
## Skein, the ball of yarn who minds the board. Clicking it scrambles the letters.

signal pressed

const YARN := Color("8a4fc0")
const NEEDLE := Color("d9b37a")

var worried := false
var enabled := true

var _time := 0.0
var _hop := 0.0
var _blink := 3.0


func cheer() -> void:
	_hop = 1.0


func _gui_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		cheer()
		pressed.emit()


func _process(delta: float) -> void:
	_time += delta
	_hop = maxf(_hop - delta * 1.6, 0.0)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(2.0, 5.0)
	queue_redraw()


func _draw() -> void:
	# Niche with a sill for Skein to sit on.
	draw_rect(Rect2(Vector2.ZERO, size), Color("22120a"))
	draw_rect(Rect2(14, 10, size.x - 28, size.y - 50), Color("3a2212"))
	for x: float in [7.0, size.x - 7.0]:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color("8a5a30"), 14.0)
		draw_line(Vector2(x - 3, 0), Vector2(x - 3, size.y), Color("a87440"), 3.0)
	draw_rect(Rect2(0, size.y - 44, size.x, 44), Color("8a5a30"))
	draw_rect(Rect2(0, size.y - 44, size.x, 5), Color("b98350"))
	draw_rect(Rect2(0, 0, size.x, 10), Color("8a5a30"))

	var r := 74.0
	var fit := minf((size.x - 38.0) / 150.0, (size.y - 62.0) / 200.0)
	var hop := absf(sin(_hop * PI * 2.0)) * 26.0 * _hop
	var breathe := 1.0 + 0.015 * sin(_time * 2.2)
	var shiver := sin(_time * 38.0) * 1.6 if worried else 0.0
	var center := Vector2(size.x / 2.0 + shiver, size.y - 44.0 - (r + hop) * fit)
	draw_set_transform(center, 0.0, Vector2.ONE * fit)

	for side: float in [-1.0, 1.0]:  # needles behind
		var tip := Vector2(side * 62, -104)
		draw_line(Vector2(side * -40, 40), tip, NEEDLE.darkened(0.2), 8.0, true)
		draw_circle(tip, 10.0, Color("d9483b"), true, -1.0, true)

	var tail := PackedVector2Array()  # loose end trailing along the sill
	for i in 24:
		tail.append(Vector2(30 + i * 2.2, r + hop - 5.0 - 7.0 * sin(i * 0.55 + _time * 1.5) * (i / 24.0)))
	draw_polyline(tail, YARN.darkened(0.1), 6.0, true)

	draw_set_transform(center, 0.0, Vector2(breathe, 2.0 - breathe) * fit)
	draw_circle(Vector2.ZERO, r + 3.0, YARN.darkened(0.6), true, -1.0, true)
	draw_circle(Vector2.ZERO, r, YARN, true, -1.0, true)
	for wrap: Array in [[0.5, 0.0], [2.2, 0.1], [3.9, 0.0]]:  # bands of wound yarn
		for k in 5:
			_draw_strand(wrap[0], (k - 2) * 0.17 + wrap[1], r, YARN.lightened(0.22) if k % 2 else YARN.darkened(0.25))

	var look := (get_local_mouse_position() - center).limit_length(240.0) / 240.0 * 8.0
	for side: float in [-1.0, 1.0]:
		var eye := Vector2(side * 26, -12)
		draw_circle(eye, 23.0, YARN.darkened(0.6), true, -1.0, true)
		if _blink < 0.0:
			draw_circle(eye, 20.5, YARN.lightened(0.15), true, -1.0, true)
			draw_line(eye + Vector2(-17, 2), eye + Vector2(17, 2), YARN.darkened(0.6), 4.0, true)
		else:
			draw_circle(eye, 20.5, Color.WHITE, true, -1.0, true)
			draw_circle(eye + look, 7.0 if worried else 10.0, Color("1d1026"), true, -1.0, true)
			draw_circle(eye + look + Vector2(-3, -4), 3.0, Color.WHITE, true, -1.0, true)
	if worried:
		draw_arc(Vector2(0, 42), 13.0, PI * 1.15, PI * 1.85, 16, Color("1d1026"), 5.0, true)
	else:
		draw_arc(Vector2(0, 20), 18.0, PI * 0.15, PI * 0.85, 16, Color("1d1026"), 5.0, true)
	draw_set_transform(Vector2.ZERO)


## An arc across the ball: a line at `offset` from the middle, bowed and rotated.
func _draw_strand(angle: float, offset: float, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	var half := sqrt(1.0 - offset * offset) * (r - 3.0)
	for i in 17:
		var t := i / 8.0 - 1.0
		var p := Vector2(t * half, offset * r + 16.0 * (1.0 - t * t))
		points.append(p.limit_length(r - 2.0).rotated(angle))
	draw_polyline(points, color, 4.0, true)
