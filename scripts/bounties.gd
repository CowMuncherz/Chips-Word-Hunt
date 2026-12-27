extends RefCounted
## Chip's "Fetch" bounties: one small side-objective at a time, paid in bones.
## A bounty is {kind, want, need, left}: what to do, how many more times, and how many words
## Chip will wait before asking for something else.

const Tile := preload("res://scripts/tile.gd")

const TREATS := 2  ## Bones for each one.
const SPARE_POINTS := 200  ## Paid for each bone that doesn't fit in the meter.
const PATIENCE := 10  ## Words before an unfinished one is swapped, so nobody is stuck with it.

const TEXT := {
	"ending": "Word ending in -%s", "starting": "Word starting with %s", "length": "Word of %s+ letters",
	"vowels": "Word with %s+ vowels", "double": "Word with a double letter", "zigzag": "Make a zig-zag word",
	"box": "Fill a 2x2 box", "echo": "Echo your last word", "fire": "Use a burning tile",
	"bonus": "Use a bonus tile", "chameleon": "Use %d chameleon tiles",
}
const ENDINGS := ["ING", "ED", "ER", "EN", "AL", "LE", "LY", "ST", "TH", "CH"]
const LONG_LEVEL := 4  ## Seven-letter words are asked for from here.
const STARTS := ["B", "C", "D", "F", "G", "H", "L", "M", "P", "R", "S", "T", "W"]
const VOWELS := "AEIOU"


## A new bounty that suits the board as it stands, of a different kind from the last one.
static func deal(board: RefCounted) -> Dictionary:
	var offers := _offers(board)
	offers.erase(board.bounty.get("kind", ""))
	var kind: String = offers.keys()[board.rng.randi() % offers.size()]
	var wants: Array = offers[kind]
	return {
		kind = kind, want = str(wants[board.rng.randi() % wants.size()]),
		need = 2 if kind == "chameleon" else 1, left = PATIENCE,
	}


## {kind: [choices]} of everything that could be asked for now.
static func _offers(board: RefCounted) -> Dictionary:
	var letters := {}
	var bonus := false
	for column: Array in board.columns:
		for tile: Tile in column:
			letters[tile.letter.to_upper()] = true
			bonus = bonus or Tile.BOOST[tile.kind] > 0.0
	var offers := {
		"length": [6] if board.level < LONG_LEVEL else [6, 7], "vowels": [4], "double": [""], "zigzag": [""], "box": [""],
		"ending": ENDINGS.filter(_is_linked.bind(board)),
		"starting": STARTS.filter(func(l: String) -> bool: return l in letters),
		"echo": [""] if board.last_word != "" else [],
		"fire": [""] if not board.fires().is_empty() else [],
		"bonus": [""] if bonus else [],
		"chameleon": [""] if not board.chameleons().is_empty() else [],
	}
	if "ING" in offers.ending:  # seldom linked, so it goes first when it is
		offers.ending = ["ING"]
	for kind: String in offers.keys():
		if offers[kind].is_empty():
			offers.erase(kind)
	return offers


## Whether touching tiles already spell `ending`. Without that start most take far too long.
static func _is_linked(ending: String, board: RefCounted) -> bool:
	var tips := [Vector2i(-1, -1)]
	for letter in ending:
		var next := []
		for c in board.columns.size():
			for r in board.columns[c].size():
				var cell := Vector2i(c, r)
				if board.columns[c][r].letter == letter and tips.any(func(t: Vector2i) -> bool: return t.x < 0 or board.touching(t, cell)):
					next.append(cell)
		tips = next
	return not tips.is_empty()


static func describe(bounty: Dictionary) -> String:
	var text: String = TEXT[bounty.kind]
	if bounty.kind == "chameleon":
		return text % bounty.need if bounty.need > 1 else "Use 1 more chameleon"
	return text % bounty.want if "%" in text else text


## How many times over the word does what was asked. `weave` and `echo` are what it earned.
static func matches(bounty: Dictionary, word: String, path: Array, weave: String, echo: bool) -> int:
	match bounty.kind:
		"ending": return int(word.ends_with(bounty.want))
		"starting": return int(word.begins_with(bounty.want))
		"length": return int(word.length() >= int(bounty.want))
		"vowels": return int(Array(word.split("")).filter(func(l: String) -> bool: return l in VOWELS).size() >= int(bounty.want))
		"double": return int(range(1, word.length()).any(func(i: int) -> bool: return word[i] == word[i - 1]))
		"zigzag": return int("ZIG-ZAG" in weave)
		"box": return int("BOX" in weave)
		"echo": return int(echo)
		"fire": return int(path.any(func(t: Tile) -> bool: return t.kind == Tile.Kind.FIRE))
		"bonus": return int(path.any(func(t: Tile) -> bool: return Tile.BOOST[t.kind] > 0.0))
		"chameleon": return path.filter(func(t: Tile) -> bool: return t.alt != "").size()
	return 0


## Whether a loaded one can be trusted.
static func is_sound(bounty: Variant) -> bool:
	return bounty is Dictionary and bounty.get("kind") in TEXT and bounty.get("want") is String \
			and bounty.get("need") is int and bounty.get("left") is int
