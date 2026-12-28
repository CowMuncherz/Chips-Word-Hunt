extends RefCounted
## Top ten per mode, plus the initials last entered, kept in a small config file.
## Also remembers which scores the world table has, and how that table last looked.

const MAX_ENTRIES := 10
const MAX_WORLD := 20  ## The world list is the best of both modes together. cloud/Code.gs sends this many of each.
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

## Offered next time, so initials only need typing once.
var last_initials := ""

var _path: String
var _file := ConfigFile.new()


func _init(path: String = "user://high_scores.cfg") -> void:
	_path = path
	_file.load(_path)  # a missing file just means no scores yet
	last_initials = _file.get_value("player", "initials", "")
	_add_missing_ids()


## Best first. Each entry is {initials, score, date, id}, the date as YYYY-MM-DD, plus
## `sent` once the world table has it.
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
	list.insert(place, { initials = initials, score = score, date = date, id = _new_id() })
	list.resize(mini(list.size(), MAX_ENTRIES))
	last_initials = initials
	_file.set_value("scores", mode_name, list)
	_file.set_value("player", "initials", initials)
	_save()
	return place


## Scores the world table hasn't confirmed yet, each with its mode.
func unsent() -> Array:
	var waiting := []
	for mode_name in _modes():
		for entry: Dictionary in entries(mode_name):
			if not entry.get("sent", false):
				waiting.append({ mode = mode_name, initials = entry.initials, score = entry.score, date = entry.date, id = entry.id })
	return waiting


## The world table has these scores now, and this is how it looks: {mode: entries}.
func mark_sent(ids: Array, world_tables: Dictionary) -> void:
	for mode_name in _modes():
		var list := entries(mode_name).duplicate(true)
		for entry: Dictionary in list:
			if entry.id in ids:
				entry.sent = true
		_file.set_value("scores", mode_name, list)
	for mode_name: String in world_tables:
		_file.set_value("world", mode_name, _clean_table(world_tables[mode_name]))
	_save()


## One mode's best world scores when last seen, in the same form as `entries`.
func world(mode_name: String) -> Array:
	return _file.get_value("world", mode_name, [])


## The world's top 20 over both modes, best first, each entry with its `mode`.
func world_all() -> Array:
	var list := []
	for mode_name: String in _file.get_section_keys("world") if has_world() else PackedStringArray():
		for entry: Dictionary in world(mode_name):
			list.append(entry.merged({ mode = mode_name }))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.score > b.score if a.score != b.score else a.date < b.date)  # earlier score wins a tie
	return list.slice(0, MAX_WORLD)


func has_world() -> bool:
	return _file.has_section("world")


func is_mine(id: String) -> bool:
	return _modes().any(func(mode_name: String) -> bool:
		return entries(mode_name).any(func(entry: Dictionary) -> bool: return entry.id == id))


func _modes() -> Array:
	return Array(_file.get_section_keys("scores")) if _file.has_section("scores") else []


## Scores from before there was a world table get an id now, so they can join it.
func _add_missing_ids() -> void:
	var changed := false
	for mode_name in _modes():
		var list := entries(mode_name).duplicate(true)
		for entry: Dictionary in list:
			if not entry.has("id"):
				entry.id = _new_id()
				changed = true
		_file.set_value("scores", mode_name, list)
	if changed:
		_save()


func _save() -> void:
	var error := _file.save(_path)
	if error != OK:
		push_warning("High scores could not be saved: %s" % error_string(error))


## Lets the world table tell a score sent twice from two equal scores.
static func _new_id() -> String:
	return "%08x%08x" % [randi(), randi()]


## World scores come from strangers, so keep only what is safe to show.
static func _clean_table(raw: Variant) -> Array:
	var list := []
	for entry: Variant in raw if raw is Array else []:
		if not entry is Dictionary:
			continue
		var initials := clean_initials(str(entry.get("initials", "")))
		var date := str(entry.get("date", ""))
		var score: Variant = entry.get("score")
		if initials != "" and _is_date(date) and (score is float or score is int):
			list.append({ initials = initials, score = int(score), date = date, id = str(entry.get("id", "")) })
	return list.slice(0, MAX_WORLD)


static func _is_date(text: String) -> bool:
	var parts := text.split("-")
	return parts.size() == 3 and Array(parts).all(func(part: String) -> bool: return part.is_valid_int()) \
			and int(parts[1]) >= 1 and int(parts[1]) <= 12


static func today() -> String:
	return Time.get_date_string_from_system()


static func pretty_date(date: String) -> String:
	var parts := date.split("-")
	return "%s %d, %s" % [MONTHS[int(parts[1]) - 1], int(parts[2]), parts[0]]


## With commas between the thousands: 12,345.
static func pretty_score(score: int) -> String:
	var text := str(score)
	for i in range(text.length() - 3, 0, -3):
		text = text.insert(i, ",")
	return text


## Up to three capital letters, whatever was typed.
static func clean_initials(text: String) -> String:
	var out := ""
	for ch in text.to_upper():
		if ch.to_lower() != ch and out.length() < 3:
			out += ch
	return out
