extends Control
## Ties the rules to the screen: panel, menus, high scores and the turn flow.

const Board := preload("res://scripts/board.gd")
const Lexicon := preload("res://scripts/lexicon.gd")
const BoardView := preload("res://scripts/board_view.gd")
const Mascot := preload("res://scripts/mascot.gd")
const Bookmark := preload("res://scripts/bookmark.gd")
const Treats := preload("res://scripts/treats.gd")
const Bounties := preload("res://scripts/bounties.gd")
const BountyCard := preload("res://scripts/bounty_card.gd")
const SpeechBubble := preload("res://scripts/speech_bubble.gd")
const Tile := preload("res://scripts/tile.gd")
const Layout := preload("res://scripts/layout.gd")
const Decor := preload("res://scripts/decor.gd")
const PawMeter := preload("res://scripts/paw_meter.gd")
const HighScores := preload("res://scripts/high_scores.gd")
const CloudScores := preload("res://scripts/cloud_scores.gd")
const SavedGame := preload("res://scripts/saved_game.gd")
const ScreenWake := preload("res://scripts/screen_wake.gd")
const FullScreenButton := preload("res://scripts/full_screen_button.gd")
const Mode := Board.Mode

const AUTOSAVE_EVERY := 5.0  ## Action moves on between words too, so it also saves on the clock.
## Keys that scroll a long card, and by how much of its height.
const SCROLL_KEYS := { KEY_UP: -0.1, KEY_DOWN: 0.1, KEY_PAGEUP: -0.9, KEY_PAGEDOWN: 0.9, KEY_HOME: -100.0, KEY_END: 100.0 }
const MODE_NAME := { Mode.CLASSIC: "Classic", Mode.ACTION: "Action" }

const HELP := """[b][color=#ffd23c]Making words[/color][/b]  Drag across [b]touching tiles[/b] to spell a word of 3 or more letters, and let go to play it. Or click them one by one, then SUBMIT. Click the last letter again to take it off. More dots on a tile means more points. [b]Names[/b] of people and places don't count, unless they are everyday words too, like ROSE.

[b][color=#ffd23c]Bonus tiles[/color][/b]  Longer words earn tiles that boost any word using them: 5 letters [color=#8fe06a]green[/color], 6 [color=#ffd23c]gold[/color], 7 [color=#7ab4ff]sapphire[/color], 8+ [color=#d3f4fb]diamond[/color].

[b][color=#ffd23c]Zig-zag[/color][/b]  Twisty words score more: x1.25 for [b]3 or more turns[/b], and x1.25 for 4 letters in a row that fill a [b]2x2 box[/b]. Do both for x1.5. The arrows turn [color=#ffc81e]gold[/color] when you have it. Running straight across doesn't count as turning.

[b][color=#ffd23c]Echo[/color][/b]  Follow a word with one that [b]starts with the same letter[/b] or [b]ends in the same two letters[/b] and it pays x1.25, then x1.5, up to x2 as you keep it going.

[b][color=#ffd23c]Bookmark[/color][/b]  Drag a tile to the bookmark to save it, even one on fire.

[b][color=#ffd23c]Using it[/color][/b]  [b]Click the bookmark[/b] so it lights up, then spell with the other letters. With S saved, linking L-U-T makes LU[lb]S[rb]T. Click it partway through a word to put the letter right there. Click again to try another spot or to stop using it.

[b][color=#ffd23c]Chameleon[/color][/b]  From level 2, a [color=#f5a8d6]two-color tile[/color] can appear. It switches between two letters after [b]every word[/b], and its corner shows the next one. Bookmark it to lock in the letter it has now.

[b][color=#ffd23c]Fire[/color][/b]  [color=#ff8a4a]Fire tiles[/color] burn down their column. Use them in a word to put them out. If one is on the bottom row, use it in your [b]next word[/b] (Classic) or within [b]10 seconds[/b] (Action), or the game is over. Short words attract fire in Classic.

[b][color=#ffd23c]Treats[/color][/b]  Each word of [b]5 or more letters[/b] earns Chip a bone. With 4 bones, click them, pick up to 3 tiles you don't want, even burning ones, and press DIG to swap them for new letters.

[b][color=#ffd23c]Fetch[/color][/b]  Chip always wants something, shown next to the [b]tennis ball[/b], like a word ending in -ING. Do it for [b]2 bones[/b], and Chip asks for something new. Bones that don't fit pay [b]200 points[/b] each. If it takes more than 10 words, Chip picks something else.

[b][color=#ffd23c]Stuck?[/color][/b]  Click Chip to change the whole board, but it brings a rush of fire.

[b][color=#ffd23c]Saving[/color][/b]  Your game saves itself after every move. If you close it, choose Continue next time. You can also keep one game of your own with Save game in the MENU, and go back to it with Load game.

[b][color=#ffd23c]Keys[/color][/b]  Enter submit   Space use bookmark   D dig   P pause   Backspace undo   Esc clear"""

static var HELP_TOUCH := HELP.replace("Click", "Tap").replace("click", "tap").get_slice("\n\n[b][color=#ffd23c]Keys", 0)

@onready var decor: Decor = %Decor
@onready var stage: Control = %Stage
@onready var clear_button: Button = %Clear
@onready var card: PanelContainer = %Card
@onready var card_center: CenterContainer = %Center
@onready var card_scroll: ScrollContainer = %CardScroll
@onready var view: BoardView = %BoardView
@onready var mascot: Mascot = %Mascot
@onready var bookmark: Bookmark = %Bookmark
@onready var treats: Treats = %Treats
@onready var bounty_card: BountyCard = %Bounty
@onready var speech_bubble: SpeechBubble = %SpeechBubble
@onready var bookmark_label: Label = %BookmarkLabel
@onready var echo_label: Label = %Echo
@onready var level_meter: PawMeter = %PawMeter
@onready var score_label: Label = %Score
@onready var word_label: Label = %Word
@onready var level_label: Label = %Level
@onready var bonus_label: Label = %Bonus
@onready var submit_button: Button = %Submit
@onready var full_screen_button: FullScreenButton = %FullScreen
@onready var overlay: Control = %Overlay
@onready var card_title: Label = %CardTitle
@onready var card_body: RichTextLabel = %CardBody
@onready var card_buttons: HBoxContainer = %CardButtons
@onready var save_buttons: HBoxContainer = %SaveButtons
@onready var minor_buttons: HBoxContainer = %MinorButtons
@onready var entry_row: HBoxContainer = %EntryRow
@onready var initials_edit: LineEdit = %Initials
@onready var entry_score: Label = %EntryScore
@onready var entry_date: Label = %EntryDate

var lexicon := Lexicon.new()
var board: Board
var scores := HighScores.new()
var cloud := CloudScores.new(scores)
var screen_wake := ScreenWake.new()
var saved := SavedGame.new("user://saved_game.cfg")
var autosaved := SavedGame.new("user://autosave.cfg")
var playing := false
var _paused := false  ## The Paused card is open.
var _shown_score := 0.0
var _ending := false
var _moved := false  ## Until the first move, the automatic save still holds the last game.
var _autosave_in := AUTOSAVE_EVERY
var _end_date := ""
var _layout := {}
var _redraw_scores := Callable()  ## Set while a high score table is open.
var _back := Callable()  ## What the Back button (or Esc) does while a card is open.
var _touch := DisplayServer.is_touchscreen_available()
var _screen_scale := 1.0


func _ready() -> void:
	get_tree().quit_on_go_back = false
	get_window().size_changed.connect(_relayout)
	_relayout()
	view.path_changed.connect(_on_path_changed)
	view.submit_requested.connect(submit)
	view.stow_requested.connect(_stow)
	view.bookmark = bookmark
	bookmark.view = view
	bookmark.pressed.connect(_on_bookmark_pressed)
	treats.full = Board.TREATS_FULL
	treats.pressed.connect(_on_treats_pressed)
	bounty_card.pressed.connect(_on_bounty_pressed)
	submit_button.pressed.connect(submit)
	clear_button.pressed.connect(view.clear)
	mascot.pressed.connect(_on_mascot_pressed)
	initials_edit.text_changed.connect(_on_initials_changed)
	initials_edit.text_submitted.connect(func(_text: String) -> void: _save_score())
	cloud.updated.connect(_on_cloud_updated)
	add_child(cloud)
	add_child(screen_wake)
	%NewGame.pressed.connect(_on_panel_button.bind(show_menu))
	%Help.pressed.connect(_on_panel_button.bind(show_help))
	%Pause.pressed.connect(toggle_pause)
	board = Board.new(lexicon)
	view.show_board(board)
	_refresh_panel()
	show_menu()


func _on_panel_button(open: Callable) -> void:
	if not _ending:
		open.call()


func start(mode: Mode) -> void:
	_play(Board.new(lexicon, mode))


func _play(p_board: Board) -> void:
	board = p_board
	playing = true
	_moved = false
	_shown_score = board.score
	view.show_board(board)
	_refresh_panel()
	_close_overlay()


## Saves the game in progress, checking first if that would wipe out a different one.
func _save_game(replace: bool = false) -> void:
	if saved.exists() and not saved.is_same_game(board) and not replace:
		_back = show_menu
		_open_overlay("Replace Your Save?", "[center]There is only room for one saved game.\n\n%s\n\nSaving now will replace it.[/center]" % _describe_save(saved, "Saved game"),
				[["Replace it", _save_game.bind(true)], ["Keep it", show_menu]])
		return
	var worked := saved.write(board, HighScores.today())
	_close_overlay()
	view.note("Game saved!" if worked else "Couldn't save the game", view.size / 2.0, Color("8dff9a") if worked else Color("ff9a6a"), 56, 2.0)


## Keeps the automatic save up with the game, so closing the page loses nothing.
func _autosave() -> void:
	_autosave_in = AUTOSAVE_EVERY
	if playing and _moved and not board.lost:
		autosaved.write(board, HighScores.today())


func _made_move() -> void:
	_moved = true
	_autosave()


func _load_game(file: SavedGame) -> void:
	var loaded: Board = file.read(lexicon)
	if loaded:
		_play(loaded)
		_made_move()
		view.note("Welcome back!", view.size / 2.0, Color("8dff9a"), 56, 2.0)
	else:
		_back = show_menu
		_open_overlay("Can't Load It", "[center]The saved game is damaged and can't be opened.[/center]", [["Menu", show_menu]])


func _describe_save(file: SavedGame, label: String) -> String:
	var info := file.summary()
	var text := "%s: [b]%s[/b], level %d, [b]%s[/b] points" % [label, MODE_NAME.get(info.mode, "?"), info.level, HighScores.pretty_score(info.score)]
	return text + (" (%s)" % HighScores.pretty_date(info.date).replace(" ", "\u00a0") if info.date != "" else "")


func submit() -> void:
	if not playing or overlay.visible:
		return
	if view.digging:
		_dig()
		return
	if view.path.is_empty():
		return
	var result := board.play(view.word_path())
	if result.is_empty():
		view.reject()
		return
	view.set_path([])
	view.animate_word(result)
	mascot.cheer()
	_refresh_panel()
	_made_move()
	if not result.bounty.is_empty():
		bounty_card.throw_bones(treats)
	if board.treats == Board.TREATS_FULL and (result.treat or result.bounty.get("treats", 0) > 0):
		view.note("Chip can dig! Tap the bones", view.size / 2.0 + Vector2(0, -190), Color("ffe14a"), 38, 2.5)
	if board.lost:
		_finish()


func _dig() -> void:
	var result := board.dig(view.dig_marks)
	if result.is_empty():
		view.reject()
		return
	view.clear()
	view.animate_dig(result)
	mascot.cheer()
	_refresh_panel()
	_made_move()


## A full meter starts a dig (or calls it off); otherwise say how to fill it.
func _on_treats_pressed() -> void:
	if not playing or overlay.visible:
		return
	if view.digging:
		view.clear()
	elif board.treats >= Board.TREATS_FULL:
		view.start_digging()
	else:
		view.note("Spell 5+ letters to earn a bone", view.size / 2.0, Color("ffe14a"), 38)


func _on_bounty_pressed() -> void:
	if not playing or overlay.visible or view.digging:
		return
	view.note("Do this for %d bones!" % Bounties.TREATS, view.size / 2.0, Color("ffe14a"), 44, 2.5)
	view.note("Chip will wait %d more word%s" % [board.bounty.left, "" if board.bounty.left == 1 else "s"],
			view.size / 2.0 + Vector2(0, 48), Color.WHITE, 32, 2.5)


func _stow(tile: Tile) -> void:
	var changing := tile.alt != ""
	if board.stow(tile):
		view.set_path([])
		view.refill()
		view.note("Locked in as %s! Tap it to use it" % tile.letter if changing else "Saved! Tap it to use it", view.size / 2.0, Color("d9b0ff"), 44)
		_refresh_panel()
		_made_move()
	else:
		view.reject()


## Empty slot: put the selected tile away. Full slot: use its letter, or stop using it.
func _on_bookmark_pressed() -> void:
	if not playing or overlay.visible or view.digging:
		return
	if board.stowed:
		view.tap_bookmark()
	elif view.path.size() == 1:
		_stow(view.path[0])


func _on_mascot_pressed() -> void:
	if not playing or overlay.visible or view.digging:
		return
	view.set_path([])
	var lit := board.scramble()
	view.animate_scramble()
	view.animate_fire({ burned = [], new_fires = lit })
	view.note("Scrambled!", view.size / 2.0, Color("d9b0ff"), 60)
	_refresh_panel()
	_made_move()


func _process(delta: float) -> void:
	_shown_score = move_toward(_shown_score, board.score, maxf(absf(board.score - _shown_score) * 6.0, 60.0) * delta)
	score_label.text = str(roundi(_shown_score))
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		_dodge_keyboard(_keyboard_height())
	screen_wake.playing = playing and not overlay.visible
	if not playing or overlay.visible:
		return
	var result := board.tick(minf(delta, 0.1))  # a stall or app switch must not burn the board down
	if not result.burned.is_empty() or not result.new_fires.is_empty():
		view.animate_fire(result)
		var kept := board.trim_path(view.path)
		if kept.size() != view.path.size():
			view.set_path(kept)
		view.check_marks()
		_refresh_panel()
	if board.lost:
		_finish()
	elif board.mode == Mode.ACTION:
		_autosave_in -= delta
		if _autosave_in <= 0.0:
			_autosave()


## A second finger can tap the bookmark while the first is still dragging.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and event.index > 0 \
			and bookmark.get_global_rect().has_point(event.position) and board.stowed:
		_on_bookmark_pressed()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	if event.keycode == KEY_P and not event.is_command_or_control_pressed():
		if not event.is_echo():  # holding the key down must not flicker
			toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if overlay.visible:
		if event.keycode == KEY_ESCAPE and _back.is_valid():
			_back.call()
			get_viewport().set_input_as_handled()
		elif event.keycode in SCROLL_KEYS:
			card_scroll.scroll_vertical += int(SCROLL_KEYS[event.keycode] * card_scroll.size.y)
			get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			submit()
		KEY_BACKSPACE:
			view.undo()
		KEY_SPACE:
			if board.stowed:
				_on_bookmark_pressed()
		KEY_D:
			_on_treats_pressed()
		KEY_ESCAPE:
			view.clear()
		_:
			return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:  # Android's back button or gesture
			if not overlay.visible:
				if not _ending:
					show_menu()
			elif _back.is_valid():
				_back.call()
			else:  # already at the front door
				get_tree().quit()
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_autosave()
		NOTIFICATION_APPLICATION_PAUSED:  # a call came in, or the player switched apps
			_autosave()
			if playing and board.mode == Mode.ACTION and not overlay.visible:
				show_menu()


# --- Fitting the screen -------------------------------------------------------

## Picks a layout for the window's shape and scales it to fill the usable area.
func _relayout() -> void:
	var window := get_window()
	var pixels := Vector2(window.size)
	if pixels.x < 1.0 or pixels.y < 1.0:
		return
	var safe := _safe_area(pixels)
	var shape := Layout.pick(safe.size)
	_screen_scale = Layout.scale_for(shape, safe.size)
	_layout = Layout.build(shape, minf(safe.size.y / _screen_scale, 1900.0))
	var units := Vector2i((pixels / _screen_scale).ceil())
	if window.content_scale_size != units:
		window.content_scale_size = units
	if not full_screen_button.visible:  # the menu button takes its place
		_layout.items.NewGame = _layout.items.NewGame.merge(_layout.items.FullScreen)
	stage.size = _layout.size
	stage.position = ((safe.position + (safe.size - stage.size * _screen_scale) / 2.0) / _screen_scale).round()
	for item: String in _layout.items:
		var rect: Rect2 = _layout.items[item]
		var node: Control = stage.get_node(item)
		node.position = rect.position
		node.size = rect.size
	for item: String in _layout.fonts:
		stage.get_node(item).add_theme_font_size_override("font_size", _layout.fonts[item])
	speech_bubble.place(_layout.bubble, _layout.bubble_tip)
	clear_button.text = "CLEAR" if clear_button.size.x > 120.0 else "X"

	if board:
		_fit_word()
		_refresh_panel()
	decor.board_rect = Rect2(stage.position + _layout.items.BoardView.position, Layout.BOARD_SIZE)
	decor.logo_rect = Rect2(stage.position + _layout.logo.position, _layout.logo.size)
	decor.bones = _layout.bones.map(_stretch_bones.bind(Vector2(units)))
	decor.queue_redraw()
	_fit_card()


## Notches and rounded corners only cut into the screen on phones and tablets.
func _safe_area(pixels: Vector2) -> Rect2:
	var whole := Rect2(Vector2.ZERO, pixels)
	if not OS.has_feature("mobile"):
		return whole
	var safe := Rect2(DisplayServer.get_display_safe_area()).intersection(whole)
	return safe if safe.has_area() else whole


## Layouts give a row of bones' position along one axis; it runs edge to edge on the other.
func _stretch_bones(row: Array, units: Vector2) -> Array:
	var from: Vector2 = row[0] + stage.position
	return [Vector2(from.x, 0), Vector2(from.x, units.y)] if row[0].x == row[1].x \
			else [Vector2(0, from.y), Vector2(units.x, from.y)]


## Sizes the card's text to the screen, scrolling it if it is still too long.
func _fit_card() -> void:
	card.custom_minimum_size.x = _layout.card_width
	if card_body.get_theme_font_size("normal_font_size") != _layout.body_font:
		for font: String in ["normal_font_size", "bold_font_size"]:
			card_body.add_theme_font_size_override(font, _layout.body_font)
		var text := card_body.text  # a table keeps its old column widths unless it is set afresh
		card_body.text = ""
		card_body.text = text
	for button: Button in card_buttons.get_children():
		if button.theme_type_variation == &"":
			_size_button(button, _layout.button, _layout.button_font)
		else:  # the big mode buttons
			button.custom_minimum_size = Vector2(270, 100)
	for button: Button in save_buttons.get_children() + minor_buttons.get_children():
		_size_button(button, _layout.minor, _layout.minor_font)
	card_body.size.x = _layout.card_width - 84.0
	card_scroll.custom_minimum_size.y = 0.0
	var room: float = _layout.size.y - card.get_combined_minimum_size().y - 24.0
	card_scroll.custom_minimum_size.y = minf(card_body.get_content_height() + 4.0, room)
	card_scroll.scroll_vertical = 0
	card.reset_size()


func _size_button(button: Button, min_size: Vector2, font_size: int) -> void:
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", font_size)


func _keyboard_height() -> int:
	if OS.has_feature("web"):  # browsers don't say how tall it is, so assume just under half
		return int(get_window().size.y * 0.45) if _touch and initials_edit.is_editing() else 0
	return DisplayServer.virtual_keyboard_get_height()


## While an on-screen keyboard is up, keep the initials box visible above it.
func _dodge_keyboard(keyboard_pixels: int) -> void:
	card_scroll.visible = keyboard_pixels <= 0
	card_center.offset_bottom = -keyboard_pixels / _screen_scale


# --- Panel --------------------------------------------------------------------

func _on_path_changed(path: Array) -> void:
	treats.digging = view.digging
	bounty_card.ready_to_fetch = not view.digging and board.would_fetch(view.word_path())
	submit_button.text = "DIG" if view.digging else "SUBMIT"
	if view.digging:
		var picked := view.dig_marks.size()
		word_label.text = "PICK UP TO %d" % Board.DIG_TILES if picked == 0 else "%d OF %d PICKED" % [picked, Board.DIG_TILES]
		_fit_word()
		word_label.modulate = Color.WHITE
		submit_button.disabled = picked == 0
		clear_button.disabled = false
		return
	var full := view.word_path()
	var good := board.is_playable(full)
	if good:
		word_label.text = "%s = %d" % [_spell_marked(full), board.play_points(full)]
	elif view.using_bookmark:
		word_label.text = ("%s + [%s]" % [Board.spell(path), board.stowed.letter.to_upper()]).strip_edges()
	elif lexicon.is_name(Board.spell(path)):
		word_label.text = "%s: NO NAMES" % Board.spell(path)
	else:
		word_label.text = Board.spell(path)
	_fit_word()
	word_label.modulate = Color.WHITE if good else Color(1, 1, 1, 0.55)
	submit_button.disabled = not good
	clear_button.disabled = path.is_empty() and not view.using_bookmark
	_label_bookmark()


## The word with the bookmarked letter in brackets, so its place is clear.
func _spell_marked(path: Array) -> String:
	var text := ""
	for tile: Tile in path:
		text += "[%s]" % tile.letter.to_upper() if tile == board.stowed else tile.letter.to_upper()
	return text


## Shrinks long words to stay inside their box.
func _fit_word() -> void:
	var font := word_label.get_theme_font("font")
	var font_size: int = _layout.fonts.Word
	while font_size > 12 and font.get_string_size(word_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > word_label.size.x - 20.0:
		font_size -= 1
	word_label.add_theme_font_size_override("font_size", font_size)


func _label_bookmark() -> void:
	bookmark_label.text = "BOOKMARK" if board.stowed == null else "TAP TO USE"
	if view.using_bookmark:
		bookmark_label.text = view.fit_label() if view.fit_label() != "" else "IN USE"
	bookmark_label.modulate = Color("8dff9a") if view.using_bookmark else Color.WHITE


func _refresh_panel() -> void:
	_label_bookmark()
	treats.count = board.treats
	bounty_card.text = Bounties.describe(board.bounty)
	bounty_card.patience = float(board.bounty.left) / Bounties.PATIENCE
	mascot.treating = board.treats >= Board.TREATS_FULL
	level_label.text = "LEVEL %d" % board.level
	level_meter.progress = float(board.level_points) / board.level_goal()
	bonus_label.text = "%s  +%d" % [board.bonus_word, board.bonus_value()]
	if board.last_word == "":
		echo_label.text = "ECHO\n-"
	else:
		var side_by_side := echo_label.size.x > echo_label.size.y * 2.5
		echo_label.text = ("ECHO x%s\n%s...  or  ...%s" if side_by_side else "ECHO x%s\n%s...\n...%s") % [
			board.echo_factor(board.echo_streak + 1), board.last_word[0], board.last_word.right(2)]
	mascot.worried = board.fires().any(board.is_at_bottom)


# --- Overlay ------------------------------------------------------------------

func show_menu() -> void:
	var best := ""
	for mode: Mode in MODE_NAME:
		best += "\n%s best: [b]%s[/b]" % [MODE_NAME[mode], HighScores.pretty_score(scores.best(MODE_NAME[mode]))]
	var modes := [["Classic", start.bind(Mode.CLASSIC), &"ClassicButton"], ["Action", start.bind(Mode.ACTION), &"ActionButton"]]
	var minor := [["High scores", show_scores.bind(Mode.CLASSIC)], ["How to play", show_help]]
	if playing:
		minor.append(["Back to game", _close_overlay])
	var saves := []
	if playing:
		saves.append(["Save game", _save_game])
	elif autosaved.exists():
		saves.append(["Continue", _load_game.bind(autosaved), &""])  # a full button: it's what most will want
		best += "\n\n" + _describe_save(autosaved, "Last game")
	if saved.exists():
		saves.append(["Load game", _load_game.bind(saved)])
		best += ("\n" if autosaved.exists() and not playing else "\n\n") + _describe_save(saved, "Saved game")
	_back = _close_overlay if playing else Callable()
	_open_overlay("Menu" if playing else "New Game", "[center]Link touching letters into words, and don't let the fire reach the bottom.\n\n[b]Classic[/b]: no clock. Fire burns down after each word.\n[b]Action[/b]: fire burns down in real time.\n%s[/center]" % best, modes, minor, saves)


## The clock stops while any card is open, so pausing only takes a card of its own.
func toggle_pause() -> void:
	if _paused:
		_close_overlay()
	elif playing and not overlay.visible:
		_autosave()
		bookmark.drop_hint = false  # P can be pressed in the middle of a drag
		_back = _close_overlay
		_open_overlay("Paused", "[center]%s[/center]" % ("Take your time." if _touch else "Press [b]P[/b] to carry on."),
				[["Resume", _close_overlay]], [["Menu", show_menu]])
		_paused = true


func show_help() -> void:
	_back = _close_overlay if playing else show_menu
	_open_overlay("How to Play", HELP_TOUCH if _touch else HELP, [["Got it", _back]])


## `world` shows everyone's scores, both modes together, instead of the ones set on this device.
## `mode` is then only what "My scores" goes back to.
func show_scores(mode: Mode, highlight: int = -1, world: bool = false) -> void:
	if world:
		cloud.sync()
	_draw_scores(mode, highlight, world)


func _draw_scores(mode: Mode, highlight: int, world: bool) -> void:
	var mode_name: String = MODE_NAME[mode]
	var list := scores.world_all() if world else scores.entries(mode_name)
	var body := "[center]"
	if not list.is_empty():
		body += "[table=%d]" % (5 if world else 4)
		for i in list.size():
			var cells := ["%d." % (i + 1), "[b]%s[/b]" % list[i].initials, HighScores.pretty_score(list[i].score), HighScores.pretty_date(list[i].date)]
			if world:
				cells.insert(2, list[i].mode)
			for text: String in cells:
				if scores.is_mine(list[i].id) if world else i == highlight:
					text = "[color=#ffd23c]%s[/color]" % text
				body += "[cell padding=%d,3,%d,3]%s[/cell]" % ([8, 8, text] if world else [18, 18, text])
		body += "[/table]"
	elif not world or scores.has_world():
		body += "No scores yet. Go set one!" if world else "No %s scores yet. Go set one!" % mode_name
	var note := _cloud_note(highlight >= 0, world)
	if note != "":
		body += ("\n\n" if body != "[center]" else "") + note
	body += "[/center]"
	var other := Mode.ACTION if mode == Mode.CLASSIC else Mode.CLASSIC
	var buttons := [["Menu", show_menu]]
	if not world:
		buttons.push_front(["%s scores" % MODE_NAME[other], show_scores.bind(other)])
	if highlight >= 0:
		buttons.push_front(["Play again", start.bind(mode)])
	var minor := []
	if cloud.is_on():
		minor.append(["My scores" if world else "World scores", show_scores.bind(mode, highlight, not world)])
	_back = show_menu
	var title := "World High Scores" if world else ("My %s Scores" if cloud.is_on() else "%s High Scores") % mode_name
	_open_overlay(title, body, buttons, minor)
	_redraw_scores = _draw_scores.bind(mode, highlight, world)


## A line under the table saying how things stand with the world scores.
func _cloud_note(just_scored: bool, world: bool) -> String:
	if not cloud.is_on():
		return ""
	if world:
		if cloud.busy:
			return "Getting the latest scores..."
		if cloud.failed:
			return "Can't get the latest scores right now." if scores.has_world() else "Can't reach the world scores right now."
		return ""
	if not scores.unsent().is_empty():
		return "Adding to the world scores..." if cloud.busy else "Saved here. It will join the world scores next time you open the game online."
	return "Added to the world scores!" if just_scored else ""


func _on_cloud_updated() -> void:
	if overlay.visible and _redraw_scores.is_valid():
		var place := card_scroll.scroll_vertical
		_redraw_scores.call()
		await get_tree().process_frame  # the new list needs its size before it can be scrolled
		card_scroll.scroll_vertical = place


func _finish() -> void:
	playing = false
	autosaved.erase()
	_ending = true  # the panel buttons wait, so a score is never skipped past
	view.enabled = false
	view.clear()
	view.animate_doom()
	_end_date = HighScores.today()
	await get_tree().create_timer(1.4).timeout
	_ending = false
	_show_game_over(scores.qualifies(MODE_NAME[board.mode], board.score))


func _show_game_over(ask_initials: bool) -> void:
	var mode_name: String = MODE_NAME[board.mode]
	var body := "[center]The fire got through.\n\n"
	if ask_initials:
		body += "[color=#ffd23c]%s[/color]" % ("New %s record!" % mode_name if board.score > scores.best(mode_name) else "You made the %s top ten!" % mode_name)
		if cloud.is_on():
			body += "\nSaving also shares it with the world scores."
	else:
		body += "[font_size=44][b]%s[/b][/font_size]\n%s best: %s" % [HighScores.pretty_score(board.score), mode_name, HighScores.pretty_score(scores.best(mode_name))]
	body += "\n\nLevel %d   Words %d" % [board.level, board.words_played]
	if board.best_word != "":
		body += "\nBest word: [b]%s[/b] (%d)" % [board.best_word, board.best_word_points]
	body += "[/center]"
	# A stray Back must not throw away an unsaved score: only the buttons do.
	_back = (func() -> void: pass) if ask_initials else show_menu
	if not ask_initials:
		_open_overlay("Game Over", body, [["Play again", start.bind(board.mode)], ["High scores", show_scores.bind(board.mode)], ["Menu", show_menu]])
		return
	_open_overlay("Game Over", body, [["Save score", _save_score], ["Skip", _show_game_over.bind(false)]])
	entry_score.text = HighScores.pretty_score(board.score)
	entry_date.text = HighScores.pretty_date(_end_date)
	initials_edit.text = scores.last_initials
	entry_row.show()
	_fit_card()
	if not _touch or scores.last_initials == "":  # don't pop up a keyboard nobody needs
		initials_edit.grab_focus()
		initials_edit.select_all()  # Enter accepts the usual initials, typing replaces them
	_update_save_button()


func _save_score() -> void:
	if initials_edit.text == "":
		return
	var place := scores.add(MODE_NAME[board.mode], initials_edit.text, board.score, _end_date)
	cloud.sync()
	show_scores(board.mode, place)


func _on_initials_changed(text: String) -> void:
	var caret := initials_edit.caret_column
	initials_edit.text = HighScores.clean_initials(text)
	initials_edit.caret_column = mini(caret, initials_edit.text.length())
	_update_save_button()


func _update_save_button() -> void:
	(card_buttons.get_child(0) as Button).disabled = initials_edit.text == ""


## Buttons are [text, action] or, for the big mode buttons, [text, action, theme style].
## `minor` ones go in a quieter row underneath, below any for saving and loading.
func _open_overlay(title: String, body: String, buttons: Array, minor: Array = [], saves: Array = []) -> void:
	_redraw_scores = Callable()
	_paused = false
	entry_row.hide()
	card_title.text = title
	card_body.text = body
	_fill_buttons(card_buttons, buttons, &"")
	_fill_buttons(minor_buttons, minor, &"MinorButton")
	minor_buttons.visible = not minor.is_empty()
	_fill_buttons(save_buttons, saves, &"MinorButton")
	save_buttons.visible = not saves.is_empty()
	overlay.show()
	view.enabled = false
	_fit_card()


func _fill_buttons(row: HBoxContainer, specs: Array, style: StringName) -> void:
	for old in row.get_children():
		row.remove_child(old)
		old.queue_free()
	for spec: Array in specs:
		var button := Button.new()
		button.text = spec[0]
		button.focus_mode = Control.FOCUS_NONE
		button.theme_type_variation = spec[2] if spec.size() > 2 else style
		button.pressed.connect(spec[1])
		row.add_child(button)


func _close_overlay() -> void:
	overlay.hide()
	_paused = false
	view.enabled = playing
