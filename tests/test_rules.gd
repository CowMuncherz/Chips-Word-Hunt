extends SceneTree
## Run: godot --headless --path . -s tests/test_rules.gd

const Board := preload("res://scripts/board.gd")
const Tile := preload("res://scripts/tile.gd")
const Lexicon := preload("res://scripts/lexicon.gd")
const Layout := preload("res://scripts/layout.gd")
const HighScores := preload("res://scripts/high_scores.gd")
const BonusWords := preload("res://scripts/bonus_words.gd")
const Kind := Tile.Kind

var failures := 0
var checks := 0
var lex: Lexicon


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func _initialize() -> void:
	lex = Lexicon.new()
	test_lexicon()
	test_geometry()
	test_scoring()
	test_play_and_refill()
	test_rewards()
	test_classic_fire()
	test_action_fire()
	test_scramble()
	test_bonus()
	test_layouts()
	test_high_scores()
	test_echo()
	test_bookmark()
	test_full_games()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


## Every tile becomes `filler`, then `letters` run down column `c` from row `r`.
func rig(board: Board, c: int, r: int, letters: Array) -> Array:
	for column: Array in board.columns:
		for t: Tile in column:
			t.letter = "E"
			t.kind = Kind.NORMAL
	var path := []
	for i in letters.size():
		var t := board.tile_at(Vector2i(c, r + i))
		t.letter = letters[i]
		path.append(t)
	return path


func test_lexicon() -> void:
	check(lex.size() > 100000, "dictionary loads")
	for w in ["lute", "CAT", "zyzzyva", "quit"]:
		check(lex.is_word(w), w + " is a word")
	for w in ["lut", "xqz", "", "zzzz"]:
		check(not lex.is_word(w), w + " is not a word")
	check(lex.has_prefix("BRAI") and not lex.has_prefix("BRX"), "prefix search")


func test_geometry() -> void:
	# The L-U-T-E chain drawn in the reference picture.
	var lute := [Vector2i(4, 0), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 2)]
	for i in 3:
		check(Board.touching(lute[i], lute[i + 1]), "reference link %d" % i)
	check(not Board.touching(Vector2i(4, 0), Vector2i(5, 2)), "gap is not a link")
	check(not Board.touching(Vector2i(0, 0), Vector2i(2, 0)), "columns two apart")
	var cells := []
	for c in 7:
		for r in Board.column_height(c):
			cells.append(Vector2i(c, r))
	check(cells.size() == 52, "52 tiles")
	for a: Vector2i in cells:
		var n := 0
		for b: Vector2i in cells:
			if Board.touching(a, b):
				n += 1
				check(Board.touching(b, a), "touching is symmetric")
				var ya := a.y + (0.0 if a.x % 2 else 0.5)
				var yb := b.y + (0.0 if b.x % 2 else 0.5)
				check(absf(ya - yb) == (1.0 if a.x == b.x else 0.5), "neighbours share an edge")
		check(n >= 2 and n <= 6, "neighbour count")


func test_scoring() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 1)
	var path := rig(b, 1, 0, ["L", "U", "T", "E"])
	check(Board.word_points(path) == 320, "LUTE = 320 as in the reference")
	path[0].kind = Kind.GOLD
	check(Board.word_points(path) == 480, "gold adds half")
	path = rig(b, 1, 0, ["Qu", "I", "T"])
	check(Board.spell(path) == "QUIT" and b.is_playable(path), "Qu counts as two letters")


func test_play_and_refill() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 2)
	var path := rig(b, 1, 3, ["C", "A", "T"])
	var above := b.tile_at(Vector2i(1, 2))
	check(b.play([path[0], path[2]]).is_empty(), "broken chain rejected")
	check(b.play([path[0], path[1]]).is_empty(), "short word rejected")
	check(b.score == 0, "rejected words score nothing")
	var res := b.play(path)
	check(res.word == "CAT" and b.score == res.points + res.bonus, "word scored")
	check(b.locate(above) == Vector2i(1, 5), "tiles above fall")
	for c in 7:
		check(b.columns[c].size() == Board.column_height(c), "column refilled")


func test_rewards() -> void:
	var want := { "BRAID": Kind.GREEN, "THREAD": Kind.GOLD, "BRAIDED": Kind.SAPPHIRE, "THREADED": Kind.DIAMOND }
	for word: String in want:
		var b := Board.new(lex, Board.Mode.CLASSIC, 3)
		var path := rig(b, 1, 0, word.split(""))
		var res := b.play(path)
		check(res.reward == want[word], word + " reward")
		check(res.reward_tile != null and res.reward_tile.kind == want[word], word + " reward placed")
		if word == "BRAID":
			check(b.locate(res.reward_tile).y < 5, "green arrives from the top")


func test_classic_fire() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 4)
	var path := rig(b, 0, 0, ["C", "A", "T"])
	var fire := b.tile_at(Vector2i(5, 5))
	fire.kind = Kind.FIRE
	b.tile_at(Vector2i(5, 6)).kind = Kind.GREEN
	b.play(path)
	check(b.locate(fire) == Vector2i(5, 5), "green survives one burn")
	b.play(rig_keep(b, 0, ["C", "A", "T"]))
	check(b.locate(fire) == Vector2i(5, 6), "then gives way")
	b.play(rig_keep(b, 0, ["C", "A", "T"]))
	check(b.is_at_bottom(fire) and not b.lost, "reaching the bottom is a warning")
	b.play(rig_keep(b, 0, ["C", "A", "T"]))
	check(b.lost, "ignoring it loses")

	b = Board.new(lex, Board.Mode.CLASSIC, 5)
	path = rig(b, 1, 5, ["C", "A", "T"])
	path[2].kind = Kind.FIRE
	b.play(path)
	check(not b.lost, "using the bottom fire saves the game")

	b = Board.new(lex, Board.Mode.CLASSIC, 6)
	path = rig(b, 0, 0, ["C", "A", "T"])
	var upper := b.tile_at(Vector2i(3, 2))
	var lower := b.tile_at(Vector2i(3, 3))
	upper.kind = Kind.FIRE
	lower.kind = Kind.FIRE
	b.play(path)
	check(b.locate(lower).y == 4 and b.locate(upper).y == 3, "stacked fires move together")


## Overwrites the top of a column without touching the rest of the board.
func rig_keep(b: Board, c: int, letters: Array) -> Array:
	var path := []
	for i in letters.size():
		var t := b.tile_at(Vector2i(c, i))
		t.letter = letters[i]
		t.kind = Kind.NORMAL
		path.append(t)
	return path


func test_action_fire() -> void:
	var b := Board.new(lex, Board.Mode.ACTION, 7)
	rig(b, 0, 0, ["C", "A", "T"])
	var fire := b.tile_at(Vector2i(2, 5))
	fire.kind = Kind.FIRE
	b.tick(b.burn_period() + 0.01)
	check(b.is_at_bottom(fire), "fire burns down on the clock")
	b.tick(5.0)
	check(not b.lost, "ten second grace")
	b.tick(5.1)
	check(b.lost, "then it is over")
	b = Board.new(lex, Board.Mode.ACTION, 8)
	b.tick(b.spawn_period() + 0.01)
	check(b.fires().size() == 1, "fires appear on the clock")


func test_scramble() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 9)
	check(b.scramble().size() == 3 and b.fires().size() == 3, "scramble costs three fires")
	check(not b.find_word().is_empty(), "scrambled board has a word")


func test_bonus() -> void:
	for n: int in BonusWords.BY_LENGTH:
		for w: String in BonusWords.BY_LENGTH[n]:
			check(w.length() == n and lex.is_word(w), "bonus word " + w)
	var b := Board.new(lex, Board.Mode.CLASSIC, 10)
	b.bonus_word = "YARN"
	var res := b.play(rig(b, 1, 0, ["Y", "A", "R", "N"]))
	check(res.bonus == 500 and b.bonus_value() == 1000, "bonus paid and raised")
	check(b.bonus_word != "YARN", "new bonus word")


func test_layouts() -> void:
	var devices := {
		"small phone": [Vector2(720, 1280), Layout.Shape.PORTRAIT],
		"tall phone": [Vector2(1080, 2400), Layout.Shape.PORTRAIT],
		"phone sideways": [Vector2(2400, 1080), Layout.Shape.WIDE],
		"4:3 tablet": [Vector2(1536, 2048), Layout.Shape.PORTRAIT],
		"4:3 tablet sideways": [Vector2(2048, 1536), Layout.Shape.LANDSCAPE],
		"16:10 tablet": [Vector2(1600, 2560), Layout.Shape.PORTRAIT],
		"16:10 tablet sideways": [Vector2(2560, 1600), Layout.Shape.LANDSCAPE],
		"default window": [Vector2(1000, 800), Layout.Shape.LANDSCAPE],
		"full HD": [Vector2(1920, 1080), Layout.Shape.WIDE],
	}
	for device: String in devices:
		var screen: Vector2 = devices[device][0]
		var shape := Layout.pick(screen)
		check(shape == devices[device][1], device + " layout")
		var page := Layout.build(shape, screen.y / Layout.scale_for(shape, screen))
		var names: Array = page.items.keys()
		for i in names.size():
			var rect: Rect2 = page.items[names[i]]
			check(Rect2(Vector2.ZERO, page.size).encloses(rect), "%s: %s on the page" % [device, names[i]])
			for k in range(i + 1, names.size()):
				check(not rect.intersects(page.items[names[k]]), "%s: %s clear of %s" % [device, names[i], names[k]])
		check(names.size() == 15, "every control placed")


func test_high_scores() -> void:
	var path := "user://test_high_scores.cfg"
	DirAccess.remove_absolute(path)
	var hs := HighScores.new(path)
	check(hs.last_initials == "" and hs.best("Classic") == 0, "starts empty")
	check(not hs.qualifies("Classic", 0), "zero never qualifies")
	for i in 10:
		hs.add("Classic", "AAA", 100 * (i + 1), "2026-12-27")
	check(hs.entries("Classic").size() == 10 and hs.best("Classic") == 1000, "ten kept, best first")
	check(not hs.qualifies("Classic", 100) and hs.qualifies("Classic", 110), "must beat tenth place")
	check(hs.add("Classic", "MK", 500, "2027-01-02") == 6, "a tie goes below the earlier score")
	check(hs.entries("Classic").size() == 10 and hs.entries("Classic")[-1].score == 200, "lowest drops off")
	check(hs.entries("Action").is_empty(), "modes are separate")
	var again := HighScores.new(path)
	check(again.last_initials == "MK", "initials remembered after restart")
	check(again.entries("Classic")[6] == { initials = "MK", score = 500, date = "2027-01-02" }, "entry survives restart")
	check(HighScores.pretty_date("2027-01-02") == "Jan 2, 2027", "date display")
	check(HighScores.clean_initials("m1 k-zq") == "MKZ", "initials cleaned")
	DirAccess.remove_absolute(path)


func test_echo() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 11)
	b.bonus_word = ""
	var plays := [["CAT", 1.0], ["CAB", 1.25], ["DAB", 1.5], ["DAB", 1.0], ["DEN", 1.25], ["RAT", 1.0]]
	for p: Array in plays:
		var path := rig(b, 1, 0, p[0].split(""))
		var base := Board.word_points(path)
		var res := b.play(path)
		check(res.echo == p[1], "echo factor for " + p[0])
		check(res.points == int(roundf(base * p[1] / 10.0)) * 10, "echo points for " + p[0])
	check(b.echo_factor(9) == 2.0, "echo is capped")


func test_bookmark() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 12)
	b.bonus_word = ""
	var path := rig(b, 1, 5, ["C", "A", "T"])
	var fire: Tile = path[2]
	fire.kind = Kind.FIRE
	check(b.stow(fire) and b.stowed == fire and b.locate(fire).x == -1, "burning tile stowed")
	check(b.columns[1].size() == 8 and b.fires().is_empty(), "gap refilled")
	check(not b.stow(path[0]), "only one bookmark")
	path = rig(b, 0, 0, ["C", "A", "E"])
	fire.letter = "R"
	var care := [path[0], path[1], fire, path[2]]
	check(b.is_playable(care), "bookmark slips into the middle of a word")
	check(b.is_playable([fire, path[1], path[0], path[2]]) == false, "still needs a real word")
	var cae: Array = [path[0], path[1], path[2]]
	check(b.weaves(cae)[0] == care, "weave finds the place in the middle")
	check(b.weaves([path[0], path[1]])[0].back() == fire, "weave finds the end")
	check(b.weaves([path[0]]).is_empty() and b.weaves([]).is_empty(), "nothing fits")
	var spells := func(wanted: int = -1) -> Array: return b.weaves(cae, wanted).map(Board.spell)
	fire.letter = "S"
	path[0].letter = "T"; path[1].letter = "O"; path[2].letter = "P"
	check(spells.call(0) == ["STOP", "TOPS"] and spells.call(3) == ["TOPS", "STOP"], "the asked-for place leads")
	b.bonus_word = "TOPS"
	check(spells.call() == ["TOPS", "STOP"], "otherwise the bonus word leads")
	b.bonus_word = ""
	path[0].letter = "L"; path[1].letter = "U"; path[2].letter = "T"
	check(spells.call()[0] in ["LUST", "LUTS"], "a rude word is not put forward")
	fire.letter = "R"
	path[0].letter = "C"; path[1].letter = "A"; path[2].letter = "E"
	var far := b.tile_at(Vector2i(6, 6))
	check(b.trim_path([path[0], fire, far]).size() == 2, "bookmark is not a bridge")
	var res := b.play(care)
	check(res.word == "CARE" and b.stowed == null and b.fires().size() == res.new_fires.size(), "using it frees the slot")


## A bot plays whole games; the board must stay consistent throughout.
func test_full_games() -> void:
	for length: int in [3, 5]:
		var turns := []
		var scores := []
		for s in 12:
			var b := Board.new(lex, Board.Mode.CLASSIC, 100 + s)
			while not b.lost and b.words_played < 150:
				var path := b.find_word(length)
				if path.is_empty():
					path = b.find_word()
				var res := b.play(path)
				if res.is_empty():
					check(false, "bot word accepted")
					break
				for c in 7:
					if b.columns[c].size() != Board.column_height(c):
						check(false, "column height")
				if not b.lost and b.find_word().is_empty():
					check(false, "always a word to play")
			turns.append(b.words_played)
			scores.append(b.score)
		print("bot (%d+ letters, ignores fire): turns %s, scores %s" % [length, turns, scores])
