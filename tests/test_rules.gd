extends SceneTree
## Run: godot --headless --path . -s tests/test_rules.gd

const Board := preload("res://scripts/board.gd")
const Tile := preload("res://scripts/tile.gd")
const Lexicon := preload("res://scripts/lexicon.gd")
const Layout := preload("res://scripts/layout.gd")
const HighScores := preload("res://scripts/high_scores.gd")
const SavedGame := preload("res://scripts/saved_game.gd")
const BonusWords := preload("res://scripts/bonus_words.gd")
const Bounties := preload("res://scripts/bounties.gd")
const SpeechBubble := preload("res://scripts/speech_bubble.gd")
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
	test_dinner_time()
	test_high_scores()
	test_world_scores()
	test_echo()
	test_bookmark()
	test_chameleon()
	test_weave()
	test_treats()
	test_bounties()
	test_saving()
	test_full_games()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


## Every tile becomes `filler`, then `letters` run down column `c` from row `r`.
func rig(board: Board, c: int, r: int, letters: Array) -> Array:
	for column: Array in board.columns:
		for t: Tile in column:
			t.letter = "E"
			t.alt = ""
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
	for w in ["john", "JANE", "Henry", "texas", "japan", "english", "johns", "tammies", "paris"]:
		check(not lex.is_word(w) and lex.is_name(w), w + " is a name")
	for w in ["mark", "rose", "bill", "will", "hope", "jack", "china", "turkey", "polish", "may", "robin", "mars", "tone", "lute"]:
		check(lex.is_word(w) and not lex.is_name(w), w + " still counts")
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
	b.tick(29.9)
	check(b.fires().is_empty(), "no fire in the first 30 seconds")
	b.tick(0.2)
	check(b.fires().size() == 1, "first fire at 30 seconds")
	b.tick(b.spawn_period())
	check(b.fires().size() == 2, "then fires follow the usual clock")


func test_scramble() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 9)
	check(b.scramble().size() == 3 and b.fires().size() == 3, "scramble costs three fires")
	check(not b.find_word().is_empty(), "scrambled board has a word")


func test_bonus() -> void:
	for n: int in BonusWords.BY_LENGTH:
		for w: String in BonusWords.BY_LENGTH[n]:
			check(w.length() == n and lex.is_word(w), "bonus word " + w)
	check("chip" in BonusWords.BY_LENGTH[4] and lex.is_word("CHIP") and not lex.is_name("chip"), "Chip's own name counts")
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
		check(names.size() == 19, "every control placed")
		check(Rect2(Vector2.ZERO, page.size).encloses(page.bubble), device + ": speech bubble on the page")
		for control: String in ["Submit", "Clear", "Bookmark", "Treats", "NewGame", "Pause", "Help", "BoardView", "Mascot"]:
			check(not page.bubble.intersects(page.items[control]), "%s: speech bubble clear of %s" % [device, control])
		check(page.items.Mascot.has_point(page.bubble_tip), device + ": speech bubble points at Chip")
		var wide_menu: Rect2 = page.items.NewGame.merge(page.items.FullScreen)
		check(not wide_menu.intersects(page.items.Help) and not wide_menu.intersects(page.items.Pause), device + ": room for a wide menu button")


func test_dinner_time() -> void:
	for time: Array in [[16, 0], [16, 20], [16, 44]]:
		check(SpeechBubble.is_dinner_time(time[0], time[1]), "dinner at %d:%02d" % time)
	for time: Array in [[15, 59], [16, 45], [17, 10], [4, 20], [0, 0]]:
		check(not SpeechBubble.is_dinner_time(time[0], time[1]), "no dinner at %d:%02d" % time)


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
	var entry: Dictionary = again.entries("Classic")[6]
	check(entry.initials == "MK" and entry.score == 500 and entry.date == "2027-01-02" and entry.id.length() == 16, "entry survives restart")
	check(HighScores.pretty_date("2027-01-02") == "Jan 2, 2027", "date display")
	check([5, 999, 1000, 74460, 1234567].map(HighScores.pretty_score) == ["5", "999", "1,000", "74,460", "1,234,567"], "score display")
	check(HighScores.clean_initials("m1 k-zq") == "MKZ", "initials cleaned")
	DirAccess.remove_absolute(path)


func test_world_scores() -> void:
	var path := "user://test_world_scores.cfg"
	var old := ConfigFile.new()  # as saved before there was a world table
	old.set_value("scores", "Classic", [{ initials = "OLD", score = 900, date = "2026-12-01" }])
	old.save(path)
	var hs := HighScores.new(path)
	var id: String = hs.unsent()[0].id
	check(hs.unsent().size() == 1 and HighScores.new(path).unsent()[0].id == id, "older scores wait to be sent, and keep their id")
	hs.add("Action", "NEW", 50, "2026-12-27")
	check(hs.unsent().map(func(e: Dictionary) -> String: return e.mode) == ["Classic", "Action"], "new scores wait too")
	check(not hs.has_world() and hs.is_mine(id), "no world table until it is fetched")
	var good := { initials = "ZED", score = 5000.0, date = "2026-12-20", id = "z" }
	var bad := [{ initials = "[b]", score = 1.0, date = "2026-13-01" }, { initials = "A", score = "9", date = "2026-12-01" }, 7, {}]
	hs.mark_sent([id], { Classic = [good] + bad, Action = "nonsense" })
	var again := HighScores.new(path)
	check(again.unsent().size() == 1 and again.unsent()[0].initials == "NEW", "only confirmed scores stop waiting")
	check(again.world("Classic") == [{ initials = "ZED", score = 5000, date = "2026-12-20", id = "z" }] and again.world("Action") == [], "only sound world scores are kept")
	hs.mark_sent([], { Classic = [good, good.merged({ score = 10.0 }, true)], Action = [good.merged({ score = 700.0 }, true), good.merged({ date = "2026-12-19" }, true)] })
	check(hs.world_all().map(func(e: Dictionary) -> Array: return [e.mode, e.score]) == [["Action", 5000], ["Classic", 5000], ["Action", 700], ["Classic", 10]],
			"world scores of both modes make one list, each with its mode")
	var many := func(first: int) -> Array: return range(25).map(func(i: int) -> Dictionary: return good.merged({ score = float(first - 10 * i) }, true))
	hs.mark_sent([], { Classic = many.call(1000), Action = many.call(905) })
	var top := hs.world_all()
	check(top.size() == 20 and top[0].score == 1000 and top[-1].score == 860, "the world list is the best 20 of both modes")
	for i in 10:
		again.add("Action", "TOP", 100 + i, "2026-12-27")
	check(again.unsent().size() == 10, "a score that leaves the top ten isn't sent")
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


func test_saving() -> void:
	var path := "user://test_saved_game.cfg"
	DirAccess.remove_absolute(path)
	var file := SavedGame.new(path)
	check(not file.exists() and file.read(lex) == null, "nothing saved at first")
	for mode: Board.Mode in [Board.Mode.CLASSIC, Board.Mode.ACTION]:
		var b := Board.new(lex, mode, 40 + mode)
		for i in 12:
			b.play(b.find_word(4) if not b.find_word(4).is_empty() else b.find_word())
			for fire: Tile in b.fires():
				fire.kind = Kind.GREEN  # keep the game alive
		b.tile_at(Vector2i(3, 3)).kind = Kind.FIRE
		b.tile_at(Vector2i(2, 4)).kind = Kind.SAPPHIRE
		b.tile_at(Vector2i(2, 4)).resist = 2
		b.tile_at(Vector2i(4, 4)).kind = Kind.NORMAL
		b.tile_at(Vector2i(4, 4)).letter = "S"; b.tile_at(Vector2i(4, 4)).alt = "R"
		b.stow(b.tile_at(Vector2i(6, 6)))
		b.treats = 3
		b.tick(0.5)
		check(file.write(b, "2026-12-27"), "saves")
		var again := SavedGame.new(path)
		check(again.exists() and again.is_same_game(b) and not again.is_same_game(Board.new(lex, mode, 99)), "knows which game it is")
		check(again.summary() == { mode = mode, level = b.level, score = b.score, date = "2026-12-27" }, "summary")
		var c: Board = again.read(lex)
		check(c != null and c.to_dict() == b.to_dict(), "comes back exactly")
		check(c.tile_at(Vector2i(2, 4)).resist == 2 and c.stowed.letter == b.stowed.letter and c.tile_at(Vector2i(4, 4)).alt == "R", "tiles keep their details")
		var cells := b.find_word().map(b.locate)
		var first := b.play(cells.map(b.tile_at))
		var second := c.play(cells.map(c.tile_at))
		again.erase()
		check(not again.exists() and not SavedGame.new(path).exists(), "erased for good")
		check(first.points == second.points and c.to_dict() == b.to_dict(), "and carries on the same way")
	var good := Board.new(lex, Board.Mode.CLASSIC, 50).to_dict()
	check(Board.from_dict(lex, good) != null, "sound data loads")
	var breaks := {
		"version": 99, "mode": 7, "columns": [], "stowed": ["?", "", 0, 1, -1.0], "score": "lots", "treats": null, "bounty": { kind = "walkies" },
	}
	for key: String in breaks:
		var bad := good.duplicate(true)
		bad[key] = breaks[key]
		check(Board.from_dict(lex, bad) == null, "damaged %s is refused" % key)
	var odd := good.duplicate(true)
	odd.columns[3][2] = ["A", "", 42, 1, -1.0]
	check(Board.from_dict(lex, odd) == null and Board.from_dict(lex, {}) == null, "damaged tiles are refused")
	DirAccess.remove_absolute(path)


func test_weave() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 17)
	b.bonus_word = ""
	var shapes := {
		"straight down": [[[1, 0], [1, 1], [1, 2], [1, 3], [1, 4]], "", 1.0],
		"straight across": [[[1, 3], [2, 3], [3, 3], [4, 3], [5, 3]], "", 1.0],
		"slanted": [[[1, 1], [2, 1], [3, 2], [4, 2], [5, 3]], "", 1.0],
		"steps": [[[2, 2], [3, 3], [3, 4], [4, 4], [4, 5]], "ZIG-ZAG", 1.25],
		"box": [[[1, 1], [1, 2], [2, 2], [2, 1]], "BOX", 1.25],
		"box, other way": [[[1, 2], [2, 2], [2, 1], [1, 1]], "BOX", 1.25],
		"box after a tail": [[[4, 2], [3, 2], [3, 3], [2, 2], [2, 1]], "ZIG-ZAG BOX", 1.5],
		"box from the right": [[[2, 1], [1, 1], [1, 2], [2, 2]], "BOX", 1.25],
		"box, crossing over": [[[1, 1], [2, 1], [1, 2], [2, 2]], "BOX", 1.25],
		"two by two, not level": [[[1, 1], [1, 2], [2, 2], [2, 3]], "", 1.0],
		"zig-zag and box": [[[2, 2], [2, 3], [3, 3], [3, 4], [4, 4]], "ZIG-ZAG BOX", 1.5],
		"three letters": [[[1, 1], [2, 1], [1, 2]], "", 1.0],
	}
	for shape: String in shapes:
		rig(b, 0, 0, [])
		var path: Array = shapes[shape][0].map(func(c: Array) -> Tile: return b.tile_at(Vector2i(c[0], c[1])))
		check(b.trim_path(path).size() == path.size(), shape + " is a legal chain")
		check(b.weave_name(path) == shapes[shape][1], "%s: %s" % [shape, b.weave_name(path)])
		check(Board.weave_factor(b.weave_name(path)) == shapes[shape][2], shape + " factor")
		path.reverse()
		check(b.weave_name(path) == shapes[shape][1], shape + " backwards")
	rig(b, 0, 0, [])
	var care := [[1, 1, "C"], [1, 2, "A"], [2, 2, "R"], [2, 1, "E"]].map(func(c: Array) -> Tile:
		var t := b.tile_at(Vector2i(c[0], c[1]))
		t.letter = c[2]
		return t)
	check(b.play_points(care) == int(roundf(Board.word_points(care) * 0.125)) * 10, "box pays x1.25")
	var shown := b.play_points(care)
	var res := b.play(care)
	check(res.points == shown and res.weave == "BOX", "played for what was shown")


func test_treats() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 18)
	b.bonus_word = ""
	check(not b.play(rig(b, 1, 0, ["C", "A", "R", "E"])).treat and b.treats == 0, "four letters earn no treat")
	check(b.dig([b.tile_at(Vector2i(0, 0))]).is_empty(), "no digging without treats")
	for i in Board.TREATS_FULL + 1:
		var res := b.play(rig(b, 1, 0, ["B", "R", "A", "I", "D"]))
		check(res.treat == (i < Board.TREATS_FULL) and b.treats == mini(i + 1, Board.TREATS_FULL), "treat %d" % i)
	rig(b, 0, 0, [])
	var cells := [Vector2i(0, 6), Vector2i(3, 2), Vector2i(6, 0), Vector2i(2, 2)]
	var tiles := cells.map(b.tile_at)
	tiles[0].kind = Kind.FIRE
	tiles[1].kind = Kind.GOLD
	tiles[2].letter = "S"; tiles[2].alt = "R"
	check(b.dig(tiles).is_empty() and b.dig([]).is_empty() and b.dig([tiles[0], tiles[0]]).is_empty() and b.treats == 4, "one to three different tiles")
	var above := b.tile_at(Vector2i(3, 1))
	var words := b.words_played
	var old := tiles.map(func(t: Tile) -> String: return t.letter)
	var res := b.dig(tiles.slice(0, 3))
	check(res.cleared.size() == 3 and b.treats == 0 and b.words_played == words, "dig spends the treats, not a turn")
	for i in 3:
		var t := b.tile_at(cells[i])
		check(t != tiles[i] and t.kind == Kind.NORMAL and t.alt == "" and (res.refreshed or t.letter != old[i]), "tile %d swapped in place" % i)
	check(b.tile_at(Vector2i(3, 1)) == above and b.fires().is_empty(), "nothing else moves, and the fire is out")
	check(not b.find_word().is_empty(), "still playable")
	b.treats = 4
	b.lost = true
	check(b.dig([above]).is_empty(), "not after the game is over")


func want(b: Board, kind: String, wanted := "", need := 1) -> void:
	b.bounty = { kind = kind, want = wanted, need = need, left = Bounties.PATIENCE }


func test_bounties() -> void:
	var b := Board.new(lex, Board.Mode.CLASSIC, 19)
	check(Bounties.is_sound(b.bounty), "one from the start")
	var words := {
		"ending": ["ED", "BAKED", "BRAID"], "starting": ["B", "BRAID", "CRAB"], "length": ["5", "BRAID", "CARE"],
		"vowels": ["3", "ARENA", "BRAID"], "double": ["", "HILL", "BRAID"],
	}
	for kind: String in words:
		for i: int in [2, 1]:
			var fresh := Board.new(lex, Board.Mode.CLASSIC, 20)
			fresh.bonus_word = ""
			want(fresh, kind, words[kind][0])
			var path := rig(fresh, 1, 0, words[kind][i].split(""))
			check(fresh.would_fetch(path) == (i == 1), "%s: foretold for %s" % [kind, words[kind][i]])
			var got: bool = not fresh.play(path).bounty.is_empty()
			check(got == (i == 1), "%s: %s" % [kind, words[kind][i]])
			check((fresh.bounty.kind != kind) == got, kind + ": a new kind follows only a finished one")
	var linked := func() -> Array: return Bounties._offers(b).get("ending", [])
	rig(b, 1, 0, ["I", "N", "G"])
	check("ING" in linked.call() and not "ST" in linked.call(), "endings are asked for when their letters are linked")
	b.tile_at(Vector2i(1, 2)).letter = "E"
	b.tile_at(Vector2i(5, 5)).letter = "G"
	check(not "ING" in linked.call(), "and not when they are scattered")
	b.level = 1
	check(Bounties._offers(b).length == [6], "six letters at first")
	for kind: String in ["fire", "bonus"]:
		want(b, kind)
		var path := rig(b, 1, 0, ["C", "A", "R", "E"])
		check(not b.would_fetch(path), kind + ": plain tiles won't do")
		path[1].kind = Kind.FIRE if kind == "fire" else Kind.GOLD
		check(b.would_fetch(path), kind + ": one is enough")
	var shape := [Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1)]
	rig(b, 0, 0, [])
	var care := []
	for i in 4:
		care.append(b.tile_at(shape[i]))
		care[i].letter = "CARE"[i]
	want(b, "box")
	check(b.would_fetch(care), "box")
	want(b, "zigzag")
	check(not b.would_fetch(care), "a box is not a zig-zag")
	want(b, "echo")
	b.last_word = "CAT"
	check(b.would_fetch(care), "echo")
	b.last_word = "DOG"
	check(not b.would_fetch(care), "no echo")

	# Pay: two bones, or points for those that don't fit.
	for full: int in [0, 3, 4]:
		b = Board.new(lex, Board.Mode.CLASSIC, 21)
		b.bonus_word = ""
		b.treats = full
		want(b, "starting", "C")
		var res := b.play(rig(b, 1, 0, ["C", "A", "R", "E"]))
		var fit := mini(2, 4 - full)
		check(res.bounty == { treats = fit, points = (2 - fit) * 200 } and b.treats == full + fit, "pay with %d bones already" % full)
		check(b.score == res.points + res.bounty.points, "spare bones score")

	# Chameleons count up over several words.
	b = Board.new(lex, Board.Mode.CLASSIC, 22)
	b.bonus_word = ""
	want(b, "chameleon", "", 2)
	check(Bounties.describe(b.bounty) == "Use 2 chameleon tiles", "two asked for")
	for i in 2:
		var path := rig(b, 1, 0, ["C", "A", "R", "E"])
		path[1].alt = "E"
		check(b.would_fetch(path) == (i == 1) and b.play(path).bounty.is_empty() == (i == 0), "chameleon %d" % (i + 1))
		if i == 0:
			check(Bounties.describe(b.bounty) == "Use 1 more chameleon", "one to go")

	# Chip gives up in the end, and nothing is lost by it.
	want(b, "ending", "ING")
	b.treats = 1
	for i in Bounties.PATIENCE:
		check(b.bounty.kind == "ending", "still waiting")
		var res := b.play(rig(b, 1, 0, ["C", "A", "R", "E"]))
		check(res.bounty_swapped == (i == Bounties.PATIENCE - 1) and res.bounty.is_empty(), "patience, word %d" % (i + 1))
	check(b.bounty.kind != "ending" and b.bounty.left == Bounties.PATIENCE and b.treats == 1, "swapped for another")

	var old := b.to_dict()
	old.erase("bounty")
	var loaded: Board = Board.from_dict(lex, old)
	check(loaded != null and Bounties.is_sound(loaded.bounty), "a save from before bounties still loads")
	for kind: String in Bounties.TEXT:
		want(b, kind, "6", 2)
		check(not "%" in Bounties.describe(b.bounty), kind + " described")


func test_chameleon() -> void:
	for letter: String in Board.PAIRS:
		check(Board.PAIRS[Board.PAIRS[letter]] == letter and letter in Board.LETTERS, "pair for " + letter)
	for mode: Board.Mode in [Board.Mode.CLASSIC, Board.Mode.ACTION]:
		var b := Board.new(lex, mode, 13)
		b.bonus_word = ""
		var path := rig(b, 0, 0, ["C", "A", "T"])
		var tile := b.tile_at(Vector2i(4, 3))
		tile.letter = "S"; tile.alt = "R"
		var res := b.play(path)
		check(tile.letter == "R" and tile.alt == "S" and res.flipped == [tile], "flips after a word")
		b.play(rig_keep(b, 0, ["C", "A", "T"]))
		check(tile.letter == "S", "and back again")
		check(b.play([tile]).is_empty() and tile.letter == "S", "a rejected word doesn't flip it")
		check(b.stow(b.tile_at(Vector2i(2, 2))) and tile.letter == "S", "nor does using the bookmark")
		# used in a word, it counts as the letter it shows
		path = rig_keep(b, 0, ["C", "A", "T"])
		path[2].alt = "D"
		check(b.play(path).word == "CAT", "plays as the letter showing")

		b = Board.new(lex, mode, 14)
		path = rig(b, 0, 0, ["C", "A", "T"])
		tile = b.tile_at(Vector2i(4, 3))
		tile.letter = "S"; tile.alt = "R"
		b.stow(tile)
		b.play(path)
		check(b.stowed == tile and tile.letter == "S" and tile.alt == "", "bookmarking locks the letter")
	var c := Board.new(lex, Board.Mode.CLASSIC, 15)
	for column: Array in c.columns:
		column[0].letter = "S"; column[0].alt = "R"
	check(c._light_top_tiles(3).is_empty(), "never set alight")
	c.scramble()
	check(c.chameleons().is_empty(), "scramble clears them")
	check([1, 2, 4, 5].map(func(l: int) -> int: c.level = l; return c.max_chameleons()) == [0, 1, 1, 2], "limits by level")


## A bot plays whole games; the board must stay consistent throughout.
func test_full_games() -> void:
	for length: int in [3, 5]:
		var turns := []
		var scores := []
		var seen := 0
		for s in 12:
			var b := Board.new(lex, Board.Mode.CLASSIC, 100 + s)
			while not b.lost and b.words_played < 150:
				var path := b.find_word(length)
				if path.is_empty():
					path = b.find_word()
				var before := {}
				for t: Tile in b.chameleons():
					before[t] = [t.letter, t.alt]
				var res := b.play(path)
				if res.is_empty():
					check(false, "bot word accepted")
					break
				for c in 7:
					if b.columns[c].size() != Board.column_height(c):
						check(false, "column height")
				if res.chameleon:
					seen += 1
				if b.chameleons().size() > b.max_chameleons():
					check(false, "too many chameleons")
				for t: Tile in b.chameleons():
					if t.kind != Kind.NORMAL or Board.PAIRS.get(t.letter) != t.alt:
						check(false, "chameleon stays plain and paired")
					if not b.lost and (t != res.chameleon) != (before.get(t) == [t.alt, t.letter]):
						check(false, "every older chameleon flips, the new one doesn't")
				if not b.lost and b.find_word().is_empty():
					check(false, "always a word to play")
			turns.append(b.words_played)
			scores.append(b.score)
		check(seen > 0, "chameleons turn up")
		print("bot (%d+ letters, ignores fire): turns %s, scores %s, chameleons %d" % [length, turns, scores, seen])
