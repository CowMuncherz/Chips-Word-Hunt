extends Control
## Draws the board, animates it, and turns clicks and drags into a chain of tiles.

signal path_changed(path: Array)
signal submit_requested
signal stow_requested(tile: Tile)

const Board := preload("res://scripts/board.gd")
const Tile := preload("res://scripts/tile.gd")
const Kind := Tile.Kind

const TILE := 96.0
const GRAVITY := 3400.0
const DRAG_RADIUS := 36.0  ## Drags only catch the middle of a tile, so diagonals stay easy.
const LETTER_SIZE := 54

## Kind: [face, bevel line, rim, glow]
const COLORS := {
	Kind.NORMAL: [Color("cfb06a"), Color("ead873"), Color("e3d6a4"), Color.TRANSPARENT],
	Kind.GREEN: [Color("6fc04a"), Color("b9ee86"), Color("d3efb4"), Color(0.5, 1.0, 0.3, 0.45)],
	Kind.GOLD: [Color("ffc818"), Color("fff27a"), Color("fff6b8"), Color(1.0, 0.93, 0.35, 0.75)],
	Kind.SAPPHIRE: [Color("3f86ec"), Color("9ccbff"), Color("cfe4ff"), Color(0.35, 0.65, 1.0, 0.7)],
	Kind.DIAMOND: [Color("d3f4fb"), Color("ffffff"), Color("ffffff"), Color(0.8, 1.0, 1.0, 0.85)],
	Kind.FIRE: [Color("d8401c"), Color("ff9a3c"), Color("f2a06a"), Color(1.0, 0.35, 0.05, 0.7)],
}
const SELECTED := [Color("f8d592"), Color("fff0a8"), Color("fff8dc"), Color(1.0, 0.95, 0.7, 0.35)]

var board: Board
var path: Array = []  ## Chosen grid tiles, in order.
var using_bookmark := false  ## The next word must include the bookmarked letter.
var enabled := false
var bookmark: Control  ## Dropping a dragged tile here stows it.

var _boxes := {}
var _font: Font
var _title_font: Font = preload("res://fonts/LilitaOne-Regular.ttf")
var _ghosts: Array = []  # {letter, kind, pos, age, burned}
var _sparks: Array = []  # {pos, vel, age, life, color}
var _notes: Array = []  # {text, pos, age, color, size}
var _time := 0.0
var _shake := 0.0
var _doom := 0.0
var _drag_origin: Tile
var _fits: Array = []  ## Ways the bookmarked letter completes `path`, best first.
var _fit := 0  ## Which of them is showing.
var _bookmark_at := -1  ## How many letters were chosen when the player asked for the bookmark.
var _unselect: Tile  ## The last letter, pressed again: lifting without a drag takes it off.
var _dragged := false  ## This press has swept across tiles, so letting go plays the word.


func _ready() -> void:
	clip_contents = true
	_font = ThemeDB.fallback_font
	for kind: int in COLORS:
		_boxes[kind] = _make_boxes(COLORS[kind])
	_boxes["selected"] = _make_boxes(SELECTED)


func show_board(p_board: Board) -> void:
	board = p_board
	_ghosts.clear()
	_sparks.clear()
	_notes.clear()
	_doom = 0.0
	clear()
	refill()


# --- Selection ----------------------------------------------------------------

func set_path(p_path: Array) -> void:
	path = p_path
	using_bookmark = using_bookmark and board.stowed != null
	_fits = board.weaves(path, _bookmark_at) if using_bookmark else []
	_fit = 0
	path_changed.emit(path)


## What would be played right now: empty if the bookmark is in use but fits nowhere.
func word_path() -> Array:
	if not using_bookmark:
		return path
	return [] if _fits.is_empty() else _fits[_fit]


func use_bookmark(on: bool) -> void:
	using_bookmark = on
	_bookmark_at = path.size() if on and not path.is_empty() else -1
	set_path(path)


## Each tap on a full bookmark: use it, then try its other fits in turn, then stop.
func tap_bookmark() -> void:
	if using_bookmark and _fit + 1 < _fits.size():
		_fit += 1
		path_changed.emit(path)
	else:
		use_bookmark(not using_bookmark)


## "1 OF 2" while there is a choice of fits, otherwise "".
func fit_label() -> String:
	return "%d OF %d" % [_fit + 1, _fits.size()] if _fits.size() > 1 else ""


func clear() -> void:
	using_bookmark = false
	set_path([])


func undo() -> void:
	if not path.is_empty():
		set_path(path.slice(0, -1))


func _gui_input(event: InputEvent) -> void:
	if not enabled or board == null:
		return
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.canceled:
				pass  # the phone took over the touch (a call, a system gesture): keep the letters
			elif _drag_origin and _over_bookmark(event.position):
				if board.stowed:  # letters dragged onto a full slot: use what's in it
					use_bookmark(true)
					if board.is_playable(word_path()):
						submit_requested.emit()
				else:
					stow_requested.emit(_drag_origin)
			elif _dragged and board.is_playable(word_path()):
				submit_requested.emit()
			elif _unselect and not _dragged and board.tile_at(_cell_at(event.position)) == _unselect:
				undo()
			_unselect = null
			_drag_origin = null
			_dragged = false
			bookmark.drop_hint = false
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			clear()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_dragged = false
			_unselect = null
			_drag_origin = board.tile_at(_cell_at(event.position))
			_press(_drag_origin)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		bookmark.drop_hint = _drag_origin != null and _over_bookmark(event.position)
		var cell := _cell_at(event.position)
		var tile := board.tile_at(cell)
		if tile and event.position.distance_to(_cell_center(cell)) <= DRAG_RADIUS:
			_drag_over(tile)


func _over_bookmark(point: Vector2) -> bool:
	return bookmark.get_global_rect().has_point(get_global_transform() * point)


func _press(tile: Tile) -> void:
	if tile == null:
		return
	var i := path.find(tile)
	if i >= 0 and i == path.size() - 1:
		_unselect = tile  # decided on release, so a drag can carry on from here instead
	elif i >= 0:
		set_path(path.slice(0, i + 1))
	elif _can_extend(tile):
		set_path(path + [tile])
	else:
		set_path([tile])


func _drag_over(tile: Tile) -> void:
	if path.is_empty():
		set_path([tile])
	elif path.size() >= 2 and tile == path[-2]:
		_dragged = true
		undo()
	elif tile not in path and _can_extend(tile):
		_dragged = true
		set_path(path + [tile])


func _can_extend(tile: Tile) -> bool:
	return not path.is_empty() and board.trim_path(path + [tile]).size() == path.size() + 1


static func _column_top(c: int) -> float:
	return 0.0 if Board.column_height(c) == 8 else TILE / 2.0


static func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * TILE, _column_top(cell.x) + (cell.y + 0.5) * TILE)


static func _cell_at(point: Vector2) -> Vector2i:
	var c := floori(point.x / TILE)
	if c < 0 or c >= Board.COLUMNS:
		return Vector2i(-1, -1)
	return Vector2i(c, floori((point.y - _column_top(c)) / TILE))


# --- Reacting to turns --------------------------------------------------------

func animate_word(result: Dictionary) -> void:
	var middle := Vector2.ZERO
	var on_grid: Array = result.cleared.filter(func(i: Dictionary) -> bool: return i.cell.x >= 0)
	for item: Dictionary in on_grid:
		_add_ghost(item, false)
		middle += _cell_center(item.cell) / on_grid.size()
	note("+%d" % result.points, middle, Color("fff3b0"), 52)
	if result.echo > 1.0:
		note("ECHO x%s" % result.echo, middle + Vector2(0, -58), Color("e6b8ff"), 36)
	if result.bonus:
		note("BONUS WORD  +%d" % result.bonus, middle + Vector2(0, 56), Color("8df0ff"), 40)
	if result.reward_tile:
		var spot := size / 2.0 + Vector2(0, -130)
		note(Tile.KIND_NAME[result.reward], spot, COLORS[result.reward][1], 44)
		var cell := board.locate(result.reward_tile)
		_burst(_cell_center(cell), COLORS[result.reward][1], 22)
	if result.level_up:
		note("LEVEL %d" % board.level, size / 2.0, Color("ffd23c"), 84)
	if result.refreshed:
		note("No words left: fresh letters!", size / 2.0 + Vector2(0, 90), Color.WHITE, 36)
	animate_fire(result)


func animate_fire(result: Dictionary) -> void:
	for item: Dictionary in result.burned:
		_add_ghost(item, true)
	for tile: Tile in result.new_fires:
		_burst(_cell_center(board.locate(tile)), Color("ff8a2a"), 16)
	refill()


func animate_scramble() -> void:
	for column: Array in board.columns:
		for tile: Tile in column:
			tile.y = NAN
	refill()


func animate_doom() -> void:
	_doom = 0.001
	_shake = 1.0


func reject() -> void:
	_shake = 0.6


func note(text: String, pos: Vector2, color: Color, font_size: int) -> void:
	_notes.append({ text = text, pos = pos, age = 0.0, color = color, size = font_size })


func _add_ghost(item: Dictionary, burned: bool) -> void:
	var tile: Tile = item.tile
	var pos := _cell_center(item.cell)
	_ghosts.append({ letter = tile.letter, kind = tile.kind, pos = pos, age = 0.0, burned = burned })
	_burst(pos, Color("ff7a1a") if burned else Color("ffe9a0"), 14 if burned else 7)


func _burst(pos: Vector2, color: Color, count: int) -> void:
	for i in count:
		_sparks.append({
			pos = pos + Vector2(randf_range(-30, 30), randf_range(-30, 30)),
			vel = Vector2.from_angle(randf() * TAU) * randf_range(60, 260),
			age = 0.0, life = randf_range(0.4, 0.8), color = color,
		})


## New tiles queue up above the board and fall in.
func refill() -> void:
	for c in Board.COLUMNS:
		var below := -TILE * 0.2 * c if board.words_played == 0 else 0.0
		for r in range(board.columns[c].size() - 1, -1, -1):
			var tile: Tile = board.columns[c][r]
			if is_nan(tile.y):
				tile.y = minf(below, 0.0) - TILE
				tile.vy = 0.0
			below = tile.y


func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(_shake - delta * 2.0, 0.0)
	if _doom > 0.0:
		_doom = minf(_doom + delta, 1.0)
	if board:
		for c in Board.COLUMNS:
			for r in board.columns[c].size():
				var tile: Tile = board.columns[c][r]
				var target: float = _column_top(c) + r * TILE
				if tile.y < target:
					tile.vy += GRAVITY * delta
					tile.y = minf(tile.y + tile.vy * delta, target)
				if tile.y >= target:
					tile.y = target
					tile.vy = 0.0
	for list: Array in [_ghosts, _sparks, _notes]:
		for item: Dictionary in list:
			item.age += delta
	for s: Dictionary in _sparks:
		s.vel.y += 500.0 * delta
		s.pos += s.vel * delta
	_ghosts = _ghosts.filter(func(g: Dictionary) -> bool: return g.age < 0.35)
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.age < s.life)
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n.age < 1.5)
	queue_redraw()


# --- Drawing ------------------------------------------------------------------

func _make_boxes(colors: Array) -> Array:
	var outer := StyleBoxFlat.new()
	outer.bg_color = colors[2]
	outer.border_color = colors[2].darkened(0.35)
	outer.border_width_bottom = 4
	outer.border_width_right = 3
	outer.set_corner_radius_all(9)
	var glow := StyleBoxFlat.new()
	glow.bg_color = colors[3]
	glow.set_corner_radius_all(14)
	glow.shadow_color = colors[3]
	glow.shadow_size = 20
	var face := StyleBoxFlat.new()
	face.bg_color = colors[0]
	face.border_color = colors[1]
	face.set_border_width_all(3)
	face.set_corner_radius_all(7)
	return [outer, face, glow if colors[3].a > 0.0 else null]


func _draw() -> void:
	if board == null:
		return
	var origin := Vector2(sin(_time * 60.0) * 7.0 * _shake, 0)
	draw_set_transform(origin)
	var special := []
	for c in Board.COLUMNS:
		for tile: Tile in board.columns[c]:
			var center := origin + Vector2((c + 0.5) * TILE, tile.y + TILE / 2.0)
			if tile.kind == Kind.NORMAL and tile not in path:
				_draw_tile(self, center, tile.letter, tile.kind, false)
			else:
				special.append([tile, center])
	for entry: Array in special:  # glowing tiles go on top of plain ones
		_draw_tile(self, entry[1], entry[0].letter, entry[0].kind, entry[0] in path)
	for entry: Array in special:
		if entry[0].kind == Kind.FIRE:
			_draw_fire(self, entry[0], entry[1])
	var from: Tile = null
	var via_bookmark := false
	for tile: Tile in (path if _fits.is_empty() else _fits[_fit]):
		if tile == board.stowed:
			via_bookmark = true
			continue
		if from:  # a violet arrow marks where the bookmarked letter slips in
			_draw_arrow(origin + _cell_center(board.locate(from)), origin + _cell_center(board.locate(tile)),
					Color("c88bff") if via_bookmark else Color("18e02c"))
		from = tile
		via_bookmark = false
	for g: Dictionary in _ghosts:
		var t: float = g.age / 0.35
		var tint := Color(1, 1, 1, 1.0 - t)
		if g.burned:
			tint = Color(1.0 - t * 0.7, 0.6 - t * 0.5, 0.3 - t * 0.3, 1.0 - t)
		_draw_tile(self, g.pos, g.letter, g.kind, not g.burned, (1.0 - 0.5 * t) if g.burned else (1.0 + 0.35 * t), tint)
	draw_set_transform(Vector2.ZERO)
	for s: Dictionary in _sparks:
		var left: float = 1.0 - s.age / s.life
		draw_circle(s.pos, 5.0 * left, Color(s.color, left))
	if _doom > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.25, 0.03, 0.0, 0.65 * _doom))
	for n: Dictionary in _notes:
		_draw_note(n)


## Used by the bookmark slot, which shows its tile exactly as the grid would.
func draw_tile_on(on: CanvasItem, center: Vector2, tile: Tile) -> void:
	_draw_tile(on, center, tile.letter, tile.kind, using_bookmark)
	if tile.kind == Kind.FIRE:
		_draw_fire(on, tile, center)


func _draw_tile(on: CanvasItem, center: Vector2, letter: String, kind: int, selected: bool, zoom := 1.0, tint := Color.WHITE) -> void:
	# Selecting a special tile brightens it but keeps its colour readable.
	var boxes: Array = _boxes["selected"] if selected and kind == Kind.NORMAL else _boxes[kind]
	var ci := on.get_canvas_item()
	on.draw_set_transform(center, 0.0, Vector2.ONE * zoom)
	var half := TILE / 2.0
	if tint == Color.WHITE:
		if boxes[2]:
			boxes[2].draw(ci, Rect2(-half + 2, -half + 2, TILE - 4, TILE - 4))
		boxes[0].draw(ci, Rect2(-half + 1, -half + 1, TILE - 2, TILE - 2))
		boxes[1].draw(ci, Rect2(-half + 8, -half + 7, TILE - 18, TILE - 18))
	else:
		on.draw_rect(Rect2(-half + 2, -half + 2, TILE - 4, TILE - 4), boxes[0].bg_color * tint)
		on.draw_rect(Rect2(-half + 8, -half + 7, TILE - 18, TILE - 18), boxes[1].bg_color * tint)
	if selected and kind != Kind.NORMAL:
		on.draw_rect(Rect2(-half + 8, -half + 7, TILE - 18, TILE - 18), Color(1, 1, 1, 0.22 * tint.a))

	var ink := Color("1d150b")
	if selected or kind == Kind.FIRE:
		ink = Color.WHITE
	ink *= tint
	var font_size := LETTER_SIZE if letter.length() == 1 else 44
	var width := _font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var base := Vector2(-width / 2.0 - 2.0, font_size * 0.33)
	if selected:  # white on pale needs an edge to stay legible
		on.draw_string_outline(_font, base, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 7, Color(Color("a06a1c"), tint.a))
	on.draw_string(_font, base, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	_draw_dots(on, Board.dots(letter), Color(Color("7a4a10"), tint.a) if selected else ink)
	on.draw_set_transform(Vector2.ZERO)


func _draw_dots(on: CanvasItem, count: int, ink: Color) -> void:
	var at := Vector2(TILE / 2.0 - 19, TILE / 2.0 - 20)
	if count >= 1:
		on.draw_circle(at, 2.8, ink, true, -1.0, true)
	if count >= 2:
		on.draw_circle(at - Vector2(9, 0), 2.8, ink, true, -1.0, true)
	if count >= 3:
		on.draw_circle(at - Vector2(4.5, 8), 2.8, ink, true, -1.0, true)


func _draw_arrow(from: Vector2, to: Vector2, color: Color) -> void:
	var middle := (from + to) / 2.0
	draw_set_transform(middle, (to - from).angle())
	var shape := PackedVector2Array([
		Vector2(-19, -8), Vector2(-1, -8), Vector2(-1, -19), Vector2(20, 0),
		Vector2(-1, 19), Vector2(-1, 8), Vector2(-19, 8),
	])
	draw_colored_polygon(shape, color)
	shape.append(shape[0])
	draw_polyline(shape, color.darkened(0.7), 3.0, true)
	draw_set_transform(Vector2.ZERO)


func _draw_fire(on: CanvasItem, tile: Tile, center: Vector2) -> void:
	var top := center + Vector2(0, -TILE / 2.0 + 14)
	for layer: Array in [[Color("ff5a12"), 1.0], [Color("ffc02e"), 0.58]]:
		for i in 5:
			var phase := _time * 7.0 + i * 1.9 + center.x * 0.13
			var x := (i - 2) * 18.0
			var tall: float = (24.0 + 9.0 * sin(phase)) * layer[1]
			var wide: float = 12.0 * layer[1]
			var lean := 4.0 * sin(phase * 0.7)
			on.draw_colored_polygon(PackedVector2Array([
				top + Vector2(x - wide, 0), top + Vector2(x - wide * 0.55 + lean * 0.4, -tall * 0.5),
				top + Vector2(x + lean, -tall), top + Vector2(x + wide * 0.65 + lean * 0.4, -tall * 0.45),
				top + Vector2(x + wide, 0), top + Vector2(x, 6),
			]), layer[0])
	if not board.is_at_bottom(tile):
		return
	# Last chance: this tile ends the game if it is not used.
	var pulse := 0.5 + 0.5 * sin(_time * 9.0)
	on.draw_rect(Rect2(center - Vector2.ONE * (TILE / 2.0 - 3), Vector2.ONE * (TILE - 6)), Color(1.0, 0.95, 0.3, 0.35 + 0.65 * pulse), false, 6.0)
	if tile.fuse >= 0.0:
		var spot := center + Vector2(-TILE / 2.0 + 20, TILE / 2.0 - 20)
		on.draw_circle(spot, 16.0, Color("2a0d05"), true, -1.0, true)
		on.draw_string(_title_font, spot + Vector2(-16, 8), str(ceili(tile.fuse)), HORIZONTAL_ALIGNMENT_CENTER, 32, 22, Color("ffe14a"))


func _draw_note(n: Dictionary) -> void:
	var t: float = n.age / 1.5
	var fade := 1.0 - smoothstep(0.65, 1.0, t)
	var width := _title_font.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.size).x
	var x := clampf(n.pos.x - width / 2.0, 10.0, maxf(size.x - width - 10.0, 10.0))
	var at := Vector2(x, clampf(n.pos.y, 70.0, size.y - 20.0) - 50.0 * ease(t, 0.4))
	draw_string_outline(_title_font, at, n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.size, 14, Color(0.16, 0.07, 0.02, fade))
	draw_string(_title_font, at, n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.size, Color(n.color, fade))
