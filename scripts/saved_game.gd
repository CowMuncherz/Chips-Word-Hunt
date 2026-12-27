extends RefCounted
## One saved game in a small file. There are two: the one the player saves by hand, and the
## automatic one that keeps up with the game being played.

const Board := preload("res://scripts/board.gd")
const Lexicon := preload("res://scripts/lexicon.gd")

var _path: String
var _file := ConfigFile.new()


func _init(path: String) -> void:
	_path = path
	_file.load(_path)  # a missing file just means nothing is saved


func exists() -> bool:
	return not _state().is_empty()


## {mode, level, score, date} of the saved game, for the menu.
func summary() -> Dictionary:
	var state := _state()
	return { mode = state.get("mode", 0), level = state.get("level", 1), score = state.get("score", 0), date = _file.get_value("game", "date", "") }


## Whether the save is an earlier moment of this same game, so replacing it loses nothing.
func is_same_game(board: Board) -> bool:
	return _state().get("seed") == board.rng.seed


func write(board: Board, date: String) -> bool:
	_file.set_value("game", "state", board.to_dict())
	_file.set_value("game", "date", date)
	var error := _file.save(_path)
	if error != OK:
		push_warning("The game could not be saved: %s" % error_string(error))
	return error == OK


## Emptied rather than deleted: browsers only store a change when a file is written.
func erase() -> void:
	if exists():
		_file.clear()
		_file.save(_path)


## The saved game, ready to play, or null if there is none or the file is damaged.
func read(lexicon: Lexicon) -> Board:
	return Board.from_dict(lexicon, _state())


func _state() -> Dictionary:
	var state: Variant = _file.get_value("game", "state", {})
	return state if state is Dictionary else {}
