extends Button
## Pauses the game. The P key does the same.


## Two upright bars.
func _draw() -> void:
	var tall := minf(size.x, size.y) * 0.42
	var bar := Vector2(tall * 0.32, tall)
	var edge := Vector2.ONE * tall * 0.13
	var color := get_theme_color("font_hover_color" if is_hovered() else "font_color")
	for side: float in [-1.0, 1.0]:
		var corner := size / 2.0 + Vector2(side * tall * 0.33, 0) - bar / 2.0
		draw_rect(Rect2(corner - edge, bar + edge * 2.0), get_theme_color("font_outline_color"))
		draw_rect(Rect2(corner, bar), color)
