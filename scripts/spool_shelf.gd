extends Control
## Level progress, shown as a shelf that fills with spools of thread.

const SPOOLS := 10
const THREADS := [Color("d9483b"), Color("f08a3a"), Color("f0c63a"), Color("6fb94a"), Color("2fa39a"), Color("4a86dc"), Color("9a5cc8")]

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
	draw_rect(Rect2(0, size.y - 7, size.x, 7), Color("8a5a30"))
	var pitch := (size.x - 8.0) / SPOOLS
	var bottom := size.y - 7.0
	for i in SPOOLS:
		var full := clampf(_shown * SPOOLS - i, 0.0, 1.0)
		var x := 4.0 + i * pitch
		var wood := Color("d9b37a") if full > 0.0 else Color("3d2616")
		draw_rect(Rect2(x + 8, bottom - 42, pitch - 16, 40), wood.darkened(0.25))
		if full > 0.0:
			var tall := 30.0 * full
			var rect := Rect2(x + 4, bottom - 6 - tall, pitch - 8, tall)
			var thread: Color = THREADS[i % THREADS.size()]
			draw_rect(rect, thread)
			var y := rect.position.y + 3.0
			while y < rect.end.y:
				draw_line(Vector2(rect.position.x, y + 1.5), Vector2(rect.end.x, y), thread.darkened(0.3), 1.5)
				y += 5.0
		draw_rect(Rect2(x + 2, bottom - 6, pitch - 4, 6), wood)
		draw_rect(Rect2(x + 2, bottom - 42, pitch - 4, 6), wood)
	draw_rect(Rect2(Vector2.ZERO, size), Color("8a5a30"), false, 4.0)
