extends RefCounted
## The dictionary: a sorted word list searched by bisection, so a single array
## answers both "is this a word?" and "does any word start like this?".

const WORDS_PATH := "res://data/words.json"

var _words: PackedStringArray


func _init() -> void:
	var json: JSON = load(WORDS_PATH)
	_words = PackedStringArray(json.data)


func size() -> int:
	return _words.size()


func is_word(text: String) -> bool:
	var w := text.to_lower()
	var i := _words.bsearch(w)
	return i < _words.size() and _words[i] == w


func has_prefix(text: String) -> bool:
	var w := text.to_lower()
	var i := _words.bsearch(w)
	return i < _words.size() and _words[i].begins_with(w)
