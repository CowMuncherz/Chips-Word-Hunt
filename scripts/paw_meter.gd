extends Control
## Level progress, shown as a trail of paw prints that fills in from left to right.

const PAWS := 10
const PARTS := 5  ## The pad, then four toes.
const TOES := [Vector2(-22, -4), Vector2(-9, -18), Vector2(9, -18), Vector2(22, -4)]

var progress := 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
var _shown := 0.0


func _process(delta: float) -> void:
	if not is_equal_approx(_shown, progress):
		_shown = move_toward(_shown, progress, delta * 1.2)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("22120a"))
	var pitch := (size.x - 14.0) / PAWS
	var zoom := minf(pitch / 56.0, size.y / 122.0)
	for i in PAWS:  # left and right feet by turns, walking towards the next level
		var at := Vector2(7.0 + (i + 0.5) * pitch, size.y * (0.69 if i % 2 else 0.31))
		draw_paw(self, at, PI / 2.0, zoom, Color("4d3120"))
		draw_paw(self, at, PI / 2.0, zoom, Color("ffb93a"), 0.0, _shown * PAWS * PARTS - i * PARTS)
	draw_rect(Rect2(Vector2.ZERO, size), Color("8a5a30"), false, 4.0)


## A paw print about 60 units wide at `zoom` 1, toes upwards. `grow` fattens it, for an
## outline behind another, and `parts` is how much of it to show.
static func draw_paw(on: CanvasItem, at: Vector2, angle: float, zoom: float, color: Color, grow := 0.0, parts := float(PARTS)) -> void:
	on.draw_set_transform(at, angle, Vector2.ONE * zoom)
	for i in PARTS:
		var shown := clampf(parts - i, 0.0, 1.0)
		if shown > 0.0:
			var spot: Vector2 = Vector2(0, 12) if i == 0 else TOES[i - 1]
			on.draw_circle(spot, (16.0 if i == 0 else 7.5) + grow, Color(color, color.a * shown), true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO)
