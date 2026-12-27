extends Button
## Switches full screen on and off. In a browser this is the browser's own full screen, which
## the player can also leave by other means, so the icon follows the screen and not the clicks.

const ARM := 0.17  ## Length of the icon's lines, as a share of the button's shorter side.

const SUPPORTED := "!!(document.fullscreenEnabled || document.webkitFullscreenEnabled)"
const IS_FULL := "!!(document.fullscreenElement || document.webkitFullscreenElement)"

## Godot would enlarge only its canvas. That leaves out the hidden text box that brings up a
## phone's keyboard, so nobody could type their initials. This enlarges the whole page.
const TOGGLE := """(() => {
	const page = document.documentElement;
	const change = %s ? (document.exitFullscreen || document.webkitExitFullscreen).call(document)
			: (page.requestFullscreen || page.webkitRequestFullscreen).call(page);
	change?.catch(() => {});
})()""" % IS_FULL

var _full := false
var _web := OS.has_feature("web")
var _on_change: JavaScriptObject  ## Kept here because the browser's side doesn't keep it alive.


func _ready() -> void:
	visible = not _web or _ask(SUPPORTED)  # Safari on many iPhones can't do it
	if not visible:
		return
	pressed.connect(_toggle)
	if _web:
		_on_change = JavaScriptBridge.create_callback(func(_event: Array) -> void: _refresh())
		for event: String in ["fullscreenchange", "webkitfullscreenchange"]:
			JavaScriptBridge.get_interface("document").addEventListener(event, _on_change)
	else:
		get_window().size_changed.connect(_refresh)


func _ask(question: String) -> bool:
	return bool(JavaScriptBridge.eval(question, true))  # the answer comes back as a number


func _toggle() -> void:
	if _web:
		JavaScriptBridge.eval(TOGGLE, true)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if _full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _refresh() -> void:
	_full = _ask(IS_FULL) if _web else DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	tooltip_text = "Leave full screen" if _full else "Full screen"
	queue_redraw()


## Four corners, pointing outward to fill the screen or inward to leave it.
func _draw() -> void:
	var arm := minf(size.x, size.y) * ARM
	var color := get_theme_color("font_hover_color" if is_hovered() else "font_color")
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var bend := size / 2.0 + corner * arm * (0.7 if _full else 1.45)
		var reach := corner * arm * (0.9 if _full else -0.9)
		var line := PackedVector2Array([bend + Vector2(reach.x, 0), bend, bend + Vector2(0, reach.y)])
		draw_polyline(line, get_theme_color("font_outline_color"), arm * 0.8)
		draw_polyline(line, color, arm * 0.4)
