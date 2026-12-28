extends RefCounted
## All of the game's rules, with no drawing or input, so they can be tested headless.
##
## The board is 7 staggered columns, alternately 7 and 8 tiles tall. Row 0 is the top.
## A tile touches the ones above and below it and two in each neighbouring column.

const Tile := preload("res://scripts/tile.gd")
const Lexicon := preload("res://scripts/lexicon.gd")
const BonusWords := preload("res://scripts/bonus_words.gd")
const Bounties := preload("res://scripts/bounties.gd")
const Kind := Tile.Kind

enum Mode { CLASSIC, ACTION }

const COLUMNS := 7
const MIN_WORD := 3
const BOTTOM_FUSE := 10.0
const FIRST_FIRE_AFTER := 30.0  ## Action: seconds before a new game's first fire; later ones follow spawn_period().
const ECHO_STEP := 0.25
const ECHO_MAX_STREAK := 4
const WEAVE_TURNS := 3
const WEAVE_STEP := 0.25
const TREAT_LENGTH := 5  ## Words this long earn the beagle a treat...
const TREATS_FULL := 4  ## ...and this many buy a dig...
const DIG_TILES := 3  ## ...that swaps up to this many tiles.

## Letter: [frequency weight, dots]. Q always comes as "Qu".
const LETTERS := {
	"A": [9.0, 0], "E": [11.0, 0], "I": [8.0, 0], "O": [7.5, 0], "U": [3.5, 1],
	"B": [2.2, 1], "C": [3.5, 1], "D": [4.0, 1], "G": [3.0, 1], "L": [5.5, 1], "M": [3.0, 1],
	"N": [6.5, 1], "P": [3.0, 1], "R": [7.0, 1], "S": [6.0, 1], "T": [7.0, 1],
	"F": [1.6, 2], "H": [2.5, 2], "K": [1.4, 2], "V": [1.2, 2], "W": [1.5, 2], "Y": [2.0, 2],
	"J": [0.35, 3], "X": [0.35, 3], "Z": [0.4, 3], "Qu": [0.4, 3],
}
## Chameleon letters: both of a pair are useful, so neither is just a wait for the other.
const PAIRS := {
	"S": "R", "R": "S", "A": "E", "E": "A", "D": "T", "T": "D", "L": "N", "N": "L", "I": "O", "O": "I",
}
const CHAMELEON_LEVEL := 2  ## They start here...
const CHAMELEON_PAIR_LEVEL := 5  ## ...and two can share the board from here.
const CHAMELEON_CHANCE := 0.25
const VOWELS := ["A", "E", "I", "O", "U"]
const DOT_POINTS := [10, 30, 50, 80]
const LENGTH_FACTOR := { 3: 2.0, 4: 3.2, 5: 5.0, 6: 7.5, 7: 11.0, 8: 15.0 }

var lexicon: Lexicon
var rng := RandomNumberGenerator.new()
var mode: Mode
var columns: Array = []
## The bookmarked tile. It is off the grid but can be slipped into any point of a word.
var stowed: Tile

var score := 0
var level := 1
var level_points := 0
var words_played := 0
var best_word := ""
var best_word_points := 0
var bonus_word := ""
var bonus_count := 0
var lost := false
var last_word := ""
var echo_streak := 0
var treats := 0
var bounty := {}  ## What Chip wants fetched; see bounties.gd.

var _burn_timer := 0.0
var _spawn_timer := 0.0


func _init(p_lexicon: Lexicon, p_mode: Mode = Mode.CLASSIC, rng_seed: int = -1) -> void:
	lexicon = p_lexicon
	mode = p_mode
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	for c in COLUMNS:
		columns.append([])
	_fill()
	_ensure_playable()
	_pick_bonus_word()
	bounty = Bounties.deal(self)
	_burn_timer = burn_period()
	_spawn_timer = FIRST_FIRE_AFTER


# --- Saving --------------------------------------------------------------------

const SAVE_VERSION := 1
const SAVED := ["score", "level", "level_points", "words_played", "best_word", "best_word_points",
	"bonus_word", "bonus_count", "last_word", "echo_streak", "treats", "_burn_timer", "_spawn_timer"]


## Everything needed to carry on later, as plain values. The random state is included, so
## loading again can't be used to fish for better letters.
func to_dict() -> Dictionary:
	var data := {
		version = SAVE_VERSION, mode = mode, seed = rng.seed, random = rng.state,
		columns = columns.map(func(column: Array) -> Array: return column.map(_pack)),
		stowed = _pack(stowed) if stowed else [], bounty = bounty.duplicate(),
	}
	for key: String in SAVED:
		data[key] = get(key)
	return data


## Rebuilds a board from to_dict(), or returns null if the data isn't a sound board.
static func from_dict(p_lexicon: Lexicon, data: Dictionary) -> RefCounted:
	if data.get("version") != SAVE_VERSION or data.get("mode") not in [Mode.CLASSIC, Mode.ACTION]:
		return null
	var grid: Variant = data.get("columns")
	if not grid is Array or grid.size() != COLUMNS or not data.get("stowed") is Array:
		return null
	var rebuilt := []
	for c in COLUMNS:
		if not grid[c] is Array or grid[c].size() != column_height(c):
			return null
		rebuilt.append(grid[c].map(_unpack))
		if null in rebuilt[c]:
			return null
	var board := new(p_lexicon, data.mode)
	for key: String in SAVED:
		if typeof(data.get(key)) != typeof(board.get(key)):
			return null
		board.set(key, data[key])
	if not data.stowed.is_empty():
		board.stowed = _unpack(data.stowed)
		if board.stowed == null:
			return null
	if data.has("bounty"):  # saves from before there were bounties keep the new board's one
		if not Bounties.is_sound(data.bounty):
			return null
		board.bounty = data.bounty.duplicate()
	board.columns = rebuilt
	board.rng.seed = data.get("seed", 0)
	board.rng.state = data.get("random", 0)
	return board


static func _pack(tile: Tile) -> Array:
	return [tile.letter, tile.alt, tile.kind, tile.resist, tile.fuse]


static func _unpack(data: Variant) -> Tile:
	if not data is Array or data.size() != 5 or data[0] not in LETTERS or (data[1] != "" and data[1] not in LETTERS) \
			or data[2] not in Kind.values():
		return null
	var tile := Tile.new(data[0])
	tile.alt = data[1]
	tile.kind = data[2]
	tile.resist = data[3]  # after the kind, which resets it
	tile.fuse = data[4]
	return tile


# --- Geometry -----------------------------------------------------------------

static func column_height(c: int) -> int:
	return 8 if c % 2 == 1 else 7


static func touching(a: Vector2i, b: Vector2i) -> bool:
	if a.x == b.x:
		return absi(a.y - b.y) == 1
	if absi(a.x - b.x) != 1:
		return false
	# Short columns sit half a tile lower, so row r there touches tall rows r and r + 1.
	var short := a if column_height(a.x) == 7 else b
	var tall := b if short == a else a
	return tall.y == short.y or tall.y == short.y + 1


func tile_at(cell: Vector2i) -> Tile:
	if cell.x < 0 or cell.x >= COLUMNS or cell.y < 0 or cell.y >= columns[cell.x].size():
		return null
	return columns[cell.x][cell.y]


func locate(tile: Tile) -> Vector2i:
	for c in COLUMNS:
		var r: int = columns[c].find(tile)
		if r >= 0:
			return Vector2i(c, r)
	return Vector2i(-1, -1)


func is_at_bottom(tile: Tile) -> bool:
	var cell := locate(tile)
	return cell.x >= 0 and cell.y == column_height(cell.x) - 1


func fires() -> Array:
	var out := []
	for column: Array in columns:
		for tile: Tile in column:
			if tile.kind == Kind.FIRE:
				out.append(tile)
	return out


func chameleons() -> Array:
	var out := []
	for column: Array in columns:
		for tile: Tile in column:
			if tile.alt != "":
				out.append(tile)
	return out


func max_chameleons() -> int:
	if level < CHAMELEON_LEVEL: return 0
	return 1 if level < CHAMELEON_PAIR_LEVEL else 2


## Longest leading part of `path` that is still a legal chain.
func trim_path(path: Array) -> Array:
	var out := []
	var last := Vector2i(-1, -1)
	for tile: Tile in path:
		if tile == stowed and tile not in out:
			out.append(tile)  # the chain carries on from the grid tile before it
			continue
		var cell := locate(tile)
		if cell.x < 0 or tile in out or (last.x >= 0 and not touching(last, cell)):
			break
		out.append(tile)
		last = cell
	return out


# --- Words and scoring --------------------------------------------------------

static func spell(path: Array) -> String:
	var word := ""
	for tile: Tile in path:
		word += tile.letter.to_upper()
	return word


func is_playable(path: Array) -> bool:
	var word := spell(path)
	return word.length() >= MIN_WORD and trim_path(path).size() == path.size() and lexicon.is_word(word)


static func dots(letter: String) -> int:
	return LETTERS[letter][1]


static func word_points(path: Array) -> int:
	var letters := 0
	var boost := 1.0
	for tile: Tile in path:
		letters += DOT_POINTS[dots(tile.letter)]
		boost += Tile.BOOST[tile.kind]
	var n := spell(path).length()
	var factor: float = LENGTH_FACTOR[n] if n <= 8 else 15.0 + 5.0 * (n - 8)
	return int(roundf(letters * factor * boost / 10.0)) * 10


## A word echoes the previous one if it starts with the same letter or rhymes with it
## by spelling (same last two letters; one alone would make every plural an echo).
func echoes(word: String) -> bool:
	return last_word != "" and word != last_word \
			and (word[0] == last_word[0] or word.right(2) == last_word.right(2))


func echo_factor(streak: int) -> float:
	return 1.0 + ECHO_STEP * mini(streak, ECHO_MAX_STREAK)


## How tightly the word is woven: "ZIG-ZAG" if it changes direction three or more times,
## "BOX" if four letters in a row fill a 2x2 block, both, or "". The bookmarked letter has
## no place on the grid, so it is skipped.
func weave_name(path: Array) -> String:
	var spots := []
	for tile: Tile in path:
		var cell := locate(tile)
		if cell.x >= 0:  # short columns sit half a tile lower
			spots.append(Vector2(cell.x, cell.y + (0.5 if column_height(cell.x) == 7 else 0.0)))
	var turns := 0
	for i in range(2, spots.size()):
		var before: Vector2 = spots[i - 1] - spots[i - 2]
		var after: Vector2 = spots[i] - spots[i - 1]
		# A run straight across has to wobble up and down, so that is not a turn.
		if before != after and not (before.x != 0.0 and before.x == after.x):
			turns += 1
	var names := []
	if turns >= WEAVE_TURNS:
		names.append("ZIG-ZAG")
	for i in range(4, spots.size() + 1):
		if _is_box(spots.slice(i - 4, i)):
			names.append("BOX")
			break
	return " ".join(names)


static func _is_box(spots: Array) -> bool:
	var x: float = spots.map(func(s: Vector2) -> float: return s.x).min()
	var left: Array = spots.filter(func(s: Vector2) -> bool: return s.x == x)
	var right: Array = spots.filter(func(s: Vector2) -> bool: return s.x == x + 1.0)
	if left.size() != 2 or right.size() != 2:
		return false
	return absf(left[0].y - left[1].y) == 1.0 and absf(right[0].y - right[1].y) == 1.0 \
			and absf(minf(left[0].y, left[1].y) - minf(right[0].y, right[1].y)) == 0.5


static func weave_factor(weave: String) -> float:
	return 1.0 + WEAVE_STEP * (0 if weave == "" else weave.split(" ").size())


## What the word would pay right now, echo and weave included.
func play_points(path: Array) -> int:
	var factor := echo_factor(echo_streak + 1) if echoes(spell(path)) else 1.0
	factor *= weave_factor(weave_name(path))
	return int(roundf(word_points(path) * factor / 10.0)) * 10


static func reward_for_length(n: int) -> Kind:
	if n >= 8: return Kind.DIAMOND
	if n == 7: return Kind.SAPPHIRE
	if n == 6: return Kind.GOLD
	if n == 5: return Kind.GREEN
	return Kind.NORMAL


func level_goal() -> int:
	return 1500 + 1000 * level


func bonus_value() -> int:
	return mini(500 * (bonus_count + 1), 5000)


## Plays a word and runs the turn. Returns everything the view needs to animate it,
## or an empty dictionary if the path is not a legal word.
func play(path: Array) -> Dictionary:
	if lost or not is_playable(path):
		return {}
	var word := spell(path)
	var points := play_points(path)
	echo_streak = echo_streak + 1 if echoes(word) else 0
	last_word = word
	var result := {
		word = word, points = points, bonus = 0, cleared = _snapshot(path), burned = [],
		reward = Kind.NORMAL, reward_tile = null, new_fires = [], level_up = false, refreshed = false,
		echo = echo_factor(echo_streak), flipped = [], chameleon = null, weave = weave_name(path), treat = false,
		bounty = {}, bounty_swapped = false,
	}
	if word == bonus_word:
		result.bonus = bonus_value()
		bonus_count += 1
		_pick_bonus_word()
	words_played += 1
	if word.length() >= TREAT_LENGTH and treats < TREATS_FULL:
		treats += 1
		result.treat = true
	result.bounty = _work_on_bounty(word, path, result.weave, echo_streak > 0)
	if points > best_word_points:
		best_word_points = points
		best_word = word
	result.level_up = _add_points(points + result.bonus + result.bounty.get("points", 0))

	# A fire already on the bottom row had to be used by this very word.
	var old_fires := fires().filter(func(f: Tile) -> bool: return f not in path)
	if mode == Mode.CLASSIC and old_fires.any(is_at_bottom):
		lost = true

	for tile: Tile in path:
		if tile == stowed:
			stowed = null
		else:
			columns[locate(tile).x].erase(tile)
	var arrivals := _fill()
	if lost:
		return result

	result.flipped = chameleons()
	for tile: Tile in result.flipped:
		tile.flip()
	if mode == Mode.CLASSIC:
		result.burned = _burn(old_fires, arrivals)
	_give_reward(reward_for_length(word.length()), arrivals, result)
	if mode == Mode.CLASSIC and rng.randf() < fire_chance(word.length()):
		var plain := arrivals.filter(func(t: Tile) -> bool: return t.kind == Kind.NORMAL)
		if not plain.is_empty():
			var fire: Tile = plain[rng.randi() % plain.size()]
			fire.kind = Kind.FIRE
			result.new_fires.append(fire)
	result.chameleon = _add_chameleon(arrivals)
	result.refreshed = _ensure_playable()
	if bounty.need <= 0 or bounty.left <= 0:  # dealt last, to suit the board the player will see
		result.bounty_swapped = bounty.need > 0
		bounty = Bounties.deal(self)
	return result


## Whether playing `path` now would finish the bounty.
func would_fetch(path: Array) -> bool:
	var word := spell(path)
	return is_playable(path) and Bounties.matches(bounty, word, path, weave_name(path), echoes(word)) >= bounty.need


## Counts a word towards the bounty. Finishing it returns {treats, points}: bones, and points
## for any that don't fit in the meter.
func _work_on_bounty(word: String, path: Array, weave: String, echo: bool) -> Dictionary:
	bounty.need -= Bounties.matches(bounty, word, path, weave, echo)
	bounty.left -= 1
	if bounty.need > 0:
		return {}
	var fit := mini(Bounties.TREATS, TREATS_FULL - treats)
	treats += fit
	return { treats = fit, points = (Bounties.TREATS - fit) * Bounties.SPARE_POINTS }


## Moves a grid tile, burning or not, to the bookmark. It costs no turn, but the slot
## holds one tile and only empties when that tile is used in a word.
func stow(tile: Tile) -> bool:
	var cell := locate(tile)
	if lost or stowed != null or cell.x < 0:
		return false
	columns[cell.x].erase(tile)
	stowed = tile
	tile.fuse = -1.0
	tile.alt = ""  # a saved chameleon keeps the letter it was showing
	_fill()
	_ensure_playable()
	return true


## Spends a full treat meter to swap up to three grid tiles, burning or not, for new plain
## ones in the same places. It costs no turn. Returns {} if it isn't allowed.
func dig(tiles: Array) -> Dictionary:
	if lost or treats < TREATS_FULL or tiles.is_empty() or tiles.size() > DIG_TILES:
		return {}
	for i in tiles.size():
		if locate(tiles[i]).x < 0 or tiles.find(tiles[i]) != i:
			return {}
	treats = 0
	var result := { cleared = _snapshot(tiles), fresh = [], refreshed = false }
	for item: Dictionary in result.cleared:
		var tile := Tile.new("")
		columns[item.cell.x][item.cell.y] = tile
		while tile.letter in ["", item.tile.letter]:
			tile.letter = _random_letter()
		result.fresh.append(tile)
	result.refreshed = _ensure_playable()
	return result


## Every word made by slipping the bookmarked letter somewhere into `path`, as full paths,
## best first. A fit at position `wanted` (where the player asked for it) leads; then more
## points or the bonus word; and a rude word never leads if there is another choice.
func weaves(path: Array, wanted: int = -1) -> Array:
	var fits := []
	if stowed == null or path.is_empty():
		return fits
	for i in path.size() + 1:
		var trial := path.duplicate()
		trial.insert(i, stowed)
		if not is_playable(trial):
			continue
		var word := spell(trial)
		var rank := play_points(trial) + (bonus_value() if word == bonus_word else 0)
		if word in BonusWords.NOT_SUGGESTED:
			rank -= 1000000
		if i == wanted:
			rank += 10000000
		fits.append([rank, -i, trial])
	fits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	return fits.map(func(f: Array) -> Array: return f[2])


## New letters everywhere, at the price of a rush of fire tiles along the top.
func scramble() -> Array:
	if lost:
		return []
	for column: Array in columns:
		for tile: Tile in column:
			tile.letter = ""
			tile.alt = ""
	for column: Array in columns:
		for tile: Tile in column:
			tile.letter = _random_letter()
	var lit := _light_top_tiles(mini(3 + level / 4, COLUMNS))
	_ensure_playable()
	return lit


# --- Fire ---------------------------------------------------------------------

## Classic: chance that a word brings a fire tile. Short words are the risky ones.
func fire_chance(word_length: int) -> float:
	var ramp := 0.025 * (level - 1)
	if word_length <= 3: return minf(0.35 + ramp, 0.9)
	if word_length == 4: return minf(0.15 + ramp, 0.7)
	return minf(0.03 + ramp * 0.5, 0.4)


func burn_period() -> float:
	return maxf(6.0 - 0.3 * (level - 1), 2.5)


func spawn_period() -> float:
	return maxf(15.0 - 0.9 * (level - 1), 5.0)


## Action mode clock. Returns {burned, new_fires}.
func tick(delta: float) -> Dictionary:
	var result := { burned = [], new_fires = [] }
	if mode != Mode.ACTION or lost:
		return result
	for fire: Tile in fires():
		if not is_at_bottom(fire):
			continue
		if fire.fuse < 0.0:
			fire.fuse = BOTTOM_FUSE
		fire.fuse -= delta
		if fire.fuse <= 0.0:
			fire.fuse = 0.0
			lost = true
			return result
	_burn_timer -= delta
	if _burn_timer <= 0.0:
		_burn_timer += burn_period()
		result.burned = _burn(fires(), [])
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer += spawn_period()
		result.new_fires = _light_top_tiles(1)
	if not result.burned.is_empty():
		_ensure_playable()
	return result


## Each fire scorches the tile beneath it, dropping a row once that tile gives way.
func _burn(burning: Array, arrivals: Array) -> Array:
	var burned := []
	for i in range(burning.size() - 1, -1, -1):  # lowest first within a column
		var cell := locate(burning[i])
		var below := tile_at(cell + Vector2i.DOWN)
		if below == null or below.kind == Kind.FIRE:
			continue
		below.resist -= 1
		if below.resist <= 0:
			burned.append_array(_snapshot([below]))
			columns[cell.x].erase(below)
			arrivals.append_array(_fill())
	return burned


func _light_top_tiles(count: int) -> Array:
	var plain := []
	for column: Array in columns:
		if column[0].kind == Kind.NORMAL and column[0].alt == "":
			plain.append(column[0])
	var lit := []
	while lit.size() < count and not plain.is_empty():
		var tile: Tile = plain.pop_at(rng.randi() % plain.size())
		tile.kind = Kind.FIRE
		lit.append(tile)
	return lit


# --- Internals ----------------------------------------------------------------

func _snapshot(tiles: Array) -> Array:
	return tiles.map(func(t: Tile) -> Dictionary: return { tile = t, cell = locate(t) })


func _add_points(points: int) -> bool:
	score += points
	level_points += points
	var before := level
	while level_points >= level_goal():
		level_points -= level_goal()
		level += 1
	return level > before


## Green rewards drop in from the top; better ones transform a tile already in play.
func _give_reward(kind: Kind, arrivals: Array, result: Dictionary) -> void:
	if kind == Kind.NORMAL:
		return
	var pool := []
	for column: Array in columns:
		for tile: Tile in column:
			if tile.kind == Kind.NORMAL and tile.alt == "" and (tile in arrivals) == (kind == Kind.GREEN):
				pool.append(tile)
	if pool.is_empty():
		return
	var tile: Tile = pool[rng.randi() % pool.size()]
	tile.kind = kind
	result.reward = kind
	result.reward_tile = tile


## Now and then one of the new plain tiles gets a second letter. Its first letter stays as
## drawn, so chameleons don't upset the mix of letters.
func _add_chameleon(arrivals: Array) -> Tile:
	if chameleons().size() >= max_chameleons() or rng.randf() >= CHAMELEON_CHANCE:
		return null
	var pool := arrivals.filter(func(t: Tile) -> bool:
		return t.kind == Kind.NORMAL and t.letter in PAIRS and locate(t).x >= 0)
	if pool.is_empty():
		return null
	var tile: Tile = pool[rng.randi() % pool.size()]
	tile.alt = PAIRS[tile.letter]
	return tile


func _fill() -> Array:
	var added := []
	for c in COLUMNS:
		while columns[c].size() < column_height(c):
			var tile := Tile.new(_random_letter())
			columns[c].push_front(tile)
			added.append(tile)
	return added


## Weighted draw that steers toward ~40% vowels and away from repeats.
func _random_letter() -> String:
	var counts := {}
	var total := 0
	var vowels := 0
	for column: Array in columns:
		for tile: Tile in column:
			if tile.letter == "":
				continue
			counts[tile.letter] = counts.get(tile.letter, 0) + 1
			total += 1
			if tile.letter in VOWELS:
				vowels += 1
	var vowel_bias := 1.0
	if total > 6:
		var ratio := float(vowels) / total
		vowel_bias = 2.0 if ratio < 0.36 else (0.5 if ratio > 0.46 else 1.0)
	var weights := {}
	var sum := 0.0
	for letter: String in LETTERS:
		var w: float = LETTERS[letter][0] / (1.0 + 0.3 * counts.get(letter, 0))
		if letter in VOWELS:
			w *= vowel_bias
		weights[letter] = w
		sum += w
	var pick := rng.randf() * sum
	for letter: String in weights:
		pick -= weights[letter]
		if pick <= 0.0:
			return letter
	return "E"


func _pick_bonus_word() -> void:
	var n := clampi(4 + bonus_count / 3, 4, 6)
	var pool: Array = BonusWords.BY_LENGTH[n]
	var previous := bonus_word
	while bonus_word == previous:
		bonus_word = pool[rng.randi() % pool.size()].to_upper()


## Never leave the player stuck: redraw plain letters until some word exists.
func _ensure_playable() -> bool:
	var refreshed := false
	while find_word().is_empty():
		refreshed = true
		for column: Array in columns:
			for tile: Tile in column:
				tile.letter = _random_letter()
				tile.alt = ""
	return refreshed


## A path spelling some word of at least `min_length` letters, or [] if none exists.
func find_word(min_length: int = MIN_WORD) -> Array:
	for c in COLUMNS:
		for r in column_height(c):
			var found := _search([columns[c][r]], Vector2i(c, r), min_length)
			if not found.is_empty():
				return found
	return []


func _search(path: Array, cell: Vector2i, min_length: int) -> Array:
	var word := spell(path)
	if not lexicon.has_prefix(word):
		return []
	if word.length() >= min_length and lexicon.is_word(word):
		return path
	for dc in range(-1, 2):
		for dr in range(-1, 2):
			var next := cell + Vector2i(dc, dr)
			var tile := tile_at(next)
			if tile == null or tile in path or not touching(cell, next):
				continue
			var found := _search(path + [tile], next, min_length)
			if not found.is_empty():
				return found
	return []
