extends Control
## The still parts of the scene: wooden cabinet, braided cord and logo.

const TITLE_FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const STRANDS := [Color("d9483b"), Color("f0b63a"), Color("2fa39a")]


var board_rect := Rect2(320, 16, 672, 768)
var logo_rect := Rect2(16, 8, 260, 128)
var braids: Array = []  ## [from, to] pairs that run the full width or height of the window.


func _draw() -> void:
	_draw_planks(Rect2(Vector2.ZERO, size))
	draw_rect(board_rect.grow(6), Color("1c0f07"))
	draw_rect(board_rect, Color("2e1b0e"))
	for c in 7:  # faint channels the tiles slide down
		draw_rect(Rect2(board_rect.position + Vector2(c * 96 + 6, 0), Vector2(84, 768)), Color("3a2413"))
	for braid: Array in braids:
		_draw_braid(braid[0], braid[1])
	_draw_logo()


func _draw_planks(area: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var height := 100.0
	for i in ceili(area.size.y / height):
		var plank := Rect2(area.position + Vector2(0, i * height), Vector2(area.size.x, height))
		draw_rect(plank, Color("5c3820").darkened(rng.randf() * 0.18))
		for g in 7:
			var y := plank.position.y + rng.randf_range(6, height - 6)
			var x := rng.randf_range(0, area.size.x * 0.4)
			draw_line(Vector2(x, y), Vector2(x + rng.randf_range(90, area.size.x * 0.6), y + rng.randf_range(-3, 3)), Color(0.18, 0.09, 0.03, 0.28), 1.5, true)
		draw_line(plank.position, plank.position + Vector2(area.size.x, 0), Color("2b170b"), 3.0)


## Three strands on a figure-eight path, drawn back to front at every step.
func _draw_braid(from: Vector2, to: Vector2) -> void:
	draw_set_transform(from, (to - from).angle())
	var step := 3.0
	var x := 0.0
	while x < from.distance_to(to):
		var pieces := []
		for s in 3:
			var a := x * 0.075 + s * TAU / 3.0
			var b := (x + step + 1.0) * 0.075 + s * TAU / 3.0
			pieces.append([sin(2.0 * a), Vector2(x, 7.5 * sin(a)), Vector2(x + step + 1.0, 7.5 * sin(b)), STRANDS[s]])
		pieces.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		for p: Array in pieces:
			draw_line(p[1], p[2], Color("23130a"), 11.0)
			draw_line(p[1], p[2], p[3].darkened(0.12 - 0.12 * p[0]), 7.5)
		x += step
	draw_set_transform(Vector2.ZERO)


func _draw_logo() -> void:
	_draw_logo_line("CHIP'S", logo_rect.position + Vector2(logo_rect.size.x / 2.0, 62), 68, Color("ffd23c"))
	_draw_logo_line("WORD HUNT", logo_rect.position + Vector2(logo_rect.size.x / 2.0, 114), 54, Color("ff9a3c"))


func _draw_logo_line(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var widths := []
	var total := INF
	while total > logo_rect.size.x - 6.0:  # as big as the space allows
		widths.clear()
		total = 0.0
		for ch in text:
			widths.append(TITLE_FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 2.0)
			total += widths[-1]
		font_size -= 1
	font_size += 1
	for pass_index in 2:  # all outlines first so they never cover a neighbour
		var x := center.x - total / 2.0
		for i in text.length():
			draw_set_transform(Vector2(x, center.y + (3.0 if i % 2 else -3.0)), deg_to_rad(3.0 if i % 2 else -3.0))
			if pass_index == 0:
				draw_string_outline(TITLE_FONT, Vector2(0, 4), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 16, Color("2a1206"))
			else:
				draw_string(TITLE_FONT, Vector2(0, 3), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color.darkened(0.35))
				draw_string(TITLE_FONT, Vector2.ZERO, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
			x += widths[i]
	draw_set_transform(Vector2.ZERO)
