extends RefCounted
## Top ten per mode, plus the initials last entered, kept in a small config file.

const MAX_ENTRIES := 10
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

## Offered next time, so initials only need typing once.
var last_initials := ""

var _path: String
var _file := ConfigFile.new()


func _init(path: String = "user://high_scores.cfg") -> void:
	_path = path
	_file.load(_path)  # a missing file just means no scores yet
	last_initials = _file.get_value("player", "initials", "")


## Best first. Each entry is {initials, score, date}, the date as YYYY-MM-DD.
func entries(mode_name: String) -> Array:
	return _file.get_value("scores", mode_name, [])


func best(mode_name: String) -> int:
	var list := entries(mode_name)
	return 0 if list.is_empty() else list[0].score


func qualifies(mode_name: String, score: int) -> bool:
	var list := entries(mode_name)
	return score > 0 and (list.size() < MAX_ENTRIES or score > list[-1].score)


## Saves a score and returns its place in the table (0 = first), or -1 if it missed.
func add(mode_name: String, initials: String, score: int, date: String) -> int:
	if not qualifies(mode_name, score):
		return -1
	var list := entries(mode_name).duplicate()
	var place := 0
	while place < list.size() and list[place].score >= score:  # earlier score wins a tie
		place += 1
	list.insert(place, { initials = initials, score = score, date = date })
	list.resize(mini(list.size(), MAX_ENTRIES))
	last_initials = initials
	_file.set_value("scores", mode_name, list)
	_file.set_value("player", "initials", initials)
	var error := _file.save(_path)
	if error != OK:
		push_warning("High scores could not be saved: %s" % error_string(error))
	return place


static func today() -> String:
	return Time.get_date_string_from_system()


static func pretty_date(date: String) -> String:
	var parts := date.split("-")
	return "%s %d, %s" % [MONTHS[int(parts[1]) - 1], int(parts[2]), parts[0]]


## Up to three capital letters, whatever was typed.
static func clean_initials(text: String) -> String:
	var out := ""
	for ch in text.to_upper():
		if ch.to_lower() != ch and out.length() < 3:
			out += ch
	return out
