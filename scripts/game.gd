extends Control
## Ties the rules to the screen: panel, menus, high scores and the turn flow.

const Board := preload("res://scripts/board.gd")
const Lexicon := preload("res://scripts/lexicon.gd")
const BoardView := preload("res://scripts/board_view.gd")
const Skein := preload("res://scripts/skein.gd")
const Bookmark := preload("res://scripts/bookmark.gd")
const Tile := preload("res://scripts/tile.gd")
const SpoolShelf := preload("res://scripts/spool_shelf.gd")
const HighScores := preload("res://scripts/high_scores.gd")
const Mode := Board.Mode

const MODE_NAME := { Mode.CLASSIC: "Classic", Mode.ACTION: "Action" }

const HELP := """[b][color=#ffd23c]Making words[/color][/b]  Click or drag across [b]touching tiles[/b] to link them into a word of 3 or more letters. Click the last tile again, or SUBMIT, to play it. More dots on a tile means more points.

[b][color=#ffd23c]Bonus tiles[/color][/b]  Longer words earn tiles that boost any word using them: 5 letters [color=#8fe06a]green[/color], 6 [color=#ffd23c]gold[/color], 7 [color=#7ab4ff]sapphire[/color], 8+ [color=#d3f4fb]diamond[/color].

[b][color=#ffd23c]Echo[/color][/b]  Follow a word with one that [b]starts with the same letter[/b] or [b]ends in the same two letters[/b] and it pays x1.25, then x1.5, up to x2 as you keep it going.

[b][color=#ffd23c]Bookmark[/color][/b]  Drag a tile to the bookmark (or select it and click the slot) to set it aside, even one on fire. Click it later to slip that letter in anywhere in a word. Only using it frees the slot.

[b][color=#ffd23c]Fire[/color][/b]  [color=#ff8a4a]Fire tiles[/color] burn down their column. Use them in a word to put them out. If one is on the bottom row, use it in your [b]next word[/b] (Classic) or within [b]10 seconds[/b] (Action), or the game is over. Short words attract fire in Classic.

[b][color=#ffd23c]Stuck?[/color][/b]  Click Skein the yarn ball for new letters, but it brings a rush of fire.

[b][color=#ffd23c]Keys[/color][/b]  Enter submit   Backspace undo   Esc clear"""

@onready var view: BoardView = %BoardView
@onready var skein: Skein = %Skein
@onready var bookmark: Bookmark = %Bookmark
@onready var echo_label: Label = %Echo
@onready var shelf: SpoolShelf = %SpoolShelf
@onready var score_label: Label = %Score
@onready var word_label: Label = %Word
@onready var level_label: Label = %Level
@onready var bonus_label: Label = %Bonus
@onready var submit_button: Button = %Submit
@onready var overlay: Control = %Overlay
@onready var card_title: Label = %CardTitle
@onready var card_body: RichTextLabel = %CardBody
@onready var card_buttons: HBoxContainer = %CardButtons
@onready var minor_buttons: HBoxContainer = %MinorButtons
@onready var entry_row: HBoxContainer = %EntryRow
@onready var initials_edit: LineEdit = %Initials
@onready var entry_score: Label = %EntryScore
@onready var entry_date: Label = %EntryDate

var lexicon := Lexicon.new()
var board: Board
var scores := HighScores.new()
var playing := false
var _shown_score := 0.0
var _ending := false
var _end_date := ""


func _ready() -> void:
	view.path_changed.connect(_on_path_changed)
	view.submit_requested.connect(submit)
	view.stow_requested.connect(_stow)
	view.bookmark = bookmark
	bookmark.view = view
	bookmark.pressed.connect(_on_bookmark_pressed)
	submit_button.pressed.connect(submit)
	skein.pressed.connect(_on_skein_pressed)
	initials_edit.text_changed.connect(_on_initials_changed)
	initials_edit.text_submitted.connect(func(_text: String) -> void: _save_score())
	%NewGame.pressed.connect(_on_panel_button.bind(show_menu))
	%Help.pressed.connect(_on_panel_button.bind(show_help))
	board = Board.new(lexicon)
	view.show_board(board)
	_refresh_panel()
	show_menu()


func _on_panel_button(open: Callable) -> void:
	if not _ending:
		open.call()


func start(mode: Mode) -> void:
	board = Board.new(lexicon, mode)
	playing = true
	_shown_score = 0.0
	view.show_board(board)
	_refresh_panel()
	_close_overlay()


func submit() -> void:
	if not playing or overlay.visible or view.path.is_empty():
		return
	var result := board.play(view.path)
	if result.is_empty():
		view.reject()
		return
	view.set_path([])
	view.animate_word(result)
	skein.cheer()
	_refresh_panel()
	if board.lost:
		_finish()


func _stow(tile: Tile) -> void:
	if board.stow(tile):
		view.set_path([])
		view.refill()
		_refresh_panel()
	else:
		view.reject()


## Empty slot: put the selected tile away. Full slot: use its letter as the next one.
func _on_bookmark_pressed() -> void:
	if not playing or overlay.visible:
		return
	if board.stowed:
		view.press(board.stowed)
	elif view.path.size() == 1:
		_stow(view.path[0])


func _on_skein_pressed() -> void:
	if not playing or overlay.visible:
		return
	view.set_path([])
	var lit := board.scramble()
	view.animate_scramble()
	view.animate_fire({ burned = [], new_fires = lit })
	view.note("Scrambled!", view.size / 2.0, Color("d9b0ff"), 60)
	_refresh_panel()


func _process(delta: float) -> void:
	_shown_score = move_toward(_shown_score, board.score, maxf(absf(board.score - _shown_score) * 6.0, 60.0) * delta)
	score_label.text = str(roundi(_shown_score))
	if not playing or overlay.visible:
		return
	var result := board.tick(delta)
	if not result.burned.is_empty() or not result.new_fires.is_empty():
		view.animate_fire(result)
		var kept := board.trim_path(view.path)
		if kept.size() != view.path.size():
			view.set_path(kept)
		_refresh_panel()
	if board.lost:
		_finish()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or overlay.visible:
		return
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			submit()
		KEY_BACKSPACE:
			view.undo()
		KEY_ESCAPE:
			view.set_path([])
		_:
			return
	get_viewport().set_input_as_handled()


# --- Panel --------------------------------------------------------------------

func _on_path_changed(path: Array) -> void:
	var word := Board.spell(path)
	var good := board.is_playable(path)
	word_label.text = "%s = %d" % [word, board.play_points(path)] if good else word
	word_label.modulate = Color.WHITE if good else Color(1, 1, 1, 0.55)
	submit_button.disabled = not good


func _refresh_panel() -> void:
	level_label.text = "LEVEL %d" % board.level
	shelf.progress = float(board.level_points) / board.level_goal()
	bonus_label.text = "%s  +%d" % [board.bonus_word, board.bonus_value()]
	if board.last_word == "":
		echo_label.text = "ECHO\n-"
	else:
		echo_label.text = "ECHO x%s\n%s...\n...%s" % [
			board.echo_factor(board.echo_streak + 1), board.last_word[0], board.last_word.right(2)]
	skein.worried = board.fires().any(board.is_at_bottom)


# --- Overlay ------------------------------------------------------------------

func show_menu() -> void:
	var best := ""
	for mode: Mode in MODE_NAME:
		best += "\n%s best: [b]%d[/b]" % [MODE_NAME[mode], scores.best(MODE_NAME[mode])]
	var modes := [["Classic", start.bind(Mode.CLASSIC), &"ClassicButton"], ["Action", start.bind(Mode.ACTION), &"ActionButton"]]
	var minor := [["High scores", show_scores.bind(Mode.CLASSIC)], ["How to play", show_help]]
	if playing:
		minor.append(["Back to game", _close_overlay])
	_open_overlay("New Game", "[center]Link touching letters into words, and don't let the fire reach the bottom.\n\n[b]Classic[/b]: no clock. Fire burns down after each word.\n[b]Action[/b]: fire burns down in real time.\n%s[/center]" % best, modes, minor)


func show_help() -> void:
	_open_overlay("How to Play", HELP, [["Got it", _close_overlay if playing else show_menu]])


func show_scores(mode: Mode, highlight: int = -1) -> void:
	var mode_name: String = MODE_NAME[mode]
	var list := scores.entries(mode_name)
	var body := "[center]No %s scores yet. Go set one![/center]" % mode_name
	if not list.is_empty():
		body = "[center][table=4]"
		for i in list.size():
			var cells := ["%d." % (i + 1), "[b]%s[/b]" % list[i].initials, str(list[i].score), HighScores.pretty_date(list[i].date)]
			for text: String in cells:
				if i == highlight:
					text = "[color=#ffd23c]%s[/color]" % text
				body += "[cell padding=18,3,18,3]%s[/cell]" % text
		body += "[/table][/center]"
	var other := Mode.ACTION if mode == Mode.CLASSIC else Mode.CLASSIC
	var buttons := [["%s scores" % MODE_NAME[other], show_scores.bind(other)], ["Menu", show_menu]]
	if highlight >= 0:
		buttons.push_front(["Play again", start.bind(mode)])
	_open_overlay("%s High Scores" % mode_name, body, buttons)


func _finish() -> void:
	playing = false
	_ending = true  # the panel buttons wait, so a score is never skipped past
	view.enabled = false
	view.set_path([])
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
	else:
		body += "[font_size=44][b]%d[/b][/font_size]\n%s best: %d" % [board.score, mode_name, scores.best(mode_name)]
	body += "\n\nLevel %d   Words %d" % [board.level, board.words_played]
	if board.best_word != "":
		body += "\nBest word: [b]%s[/b] (%d)" % [board.best_word, board.best_word_points]
	body += "[/center]"
	if not ask_initials:
		_open_overlay("Game Over", body, [["Play again", start.bind(board.mode)], ["High scores", show_scores.bind(board.mode)], ["Menu", show_menu]])
		return
	_open_overlay("Game Over", body, [["Save score", _save_score], ["Skip", _show_game_over.bind(false)]])
	entry_score.text = str(board.score)
	entry_date.text = HighScores.pretty_date(_end_date)
	initials_edit.text = scores.last_initials
	entry_row.show()
	initials_edit.grab_focus()
	initials_edit.select_all()  # Enter accepts the usual initials, typing replaces them
	_update_save_button()


func _save_score() -> void:
	if initials_edit.text == "":
		return
	var place := scores.add(MODE_NAME[board.mode], initials_edit.text, board.score, _end_date)
	show_scores(board.mode, place)


func _on_initials_changed(text: String) -> void:
	var caret := initials_edit.caret_column
	initials_edit.text = HighScores.clean_initials(text)
	initials_edit.caret_column = mini(caret, initials_edit.text.length())
	_update_save_button()


func _update_save_button() -> void:
	(card_buttons.get_child(0) as Button).disabled = initials_edit.text == ""


## Buttons are [text, action] or, for the big mode buttons, [text, action, theme style].
## `minor` ones go in a quieter row underneath.
func _open_overlay(title: String, body: String, buttons: Array, minor: Array = []) -> void:
	entry_row.hide()
	card_title.text = title
	card_body.text = body
	_fill_buttons(card_buttons, buttons, &"", Vector2(150, 54))
	_fill_buttons(minor_buttons, minor, &"MinorButton", Vector2(120, 38))
	minor_buttons.visible = not minor.is_empty()
	overlay.show()
	view.enabled = false


func _fill_buttons(row: HBoxContainer, specs: Array, style: StringName, min_size: Vector2) -> void:
	for old in row.get_children():
		row.remove_child(old)
		old.queue_free()
	for spec: Array in specs:
		var button := Button.new()
		button.text = spec[0]
		button.focus_mode = Control.FOCUS_NONE
		button.theme_type_variation = spec[2] if spec.size() > 2 else style
		button.custom_minimum_size = Vector2(270, 100) if spec.size() > 2 else min_size
		button.pressed.connect(spec[1])
		row.add_child(button)


func _close_overlay() -> void:
	overlay.hide()
	view.enabled = playing
