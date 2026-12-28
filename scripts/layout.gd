extends RefCounted
## Where everything goes for each screen shape. Sizes are in design units; game.gd scales
## the whole page to fit the screen, so a tile is always 96 units wide.
##
## PORTRAIT:  phone or tablet held upright. Board in the middle, controls under the thumbs.
## LANDSCAPE: tablets on their side and ordinary PC windows. One panel left of the board.
## WIDE:      phones on their side and widescreen monitors. A roomier, two-column left panel.

enum Shape { PORTRAIT, LANDSCAPE, WIDE }

const BOARD_SIZE := Vector2(672, 768)
const DESIGN := {
	Shape.PORTRAIT: Vector2(720, 1272),
	Shape.LANDSCAPE: Vector2(1000, 800),
	Shape.WIDE: Vector2(1360, 800),
}


static func scale_for(shape: Shape, screen: Vector2) -> float:
	var design: Vector2 = DESIGN[shape]
	return minf(screen.x / design.x, screen.y / design.y)


## The shape that shows the biggest tiles; WIDE when the roomier panel fits at no cost.
static func pick(screen: Vector2) -> Shape:
	var wide := scale_for(Shape.WIDE, screen)
	var landscape := scale_for(Shape.LANDSCAPE, screen)
	if scale_for(Shape.PORTRAIT, screen) > landscape:
		return Shape.PORTRAIT
	return Shape.WIDE if wide >= landscape * 0.999 else Shape.LANDSCAPE


## Returns {size, items: {node name: Rect2}, fonts: {node name: size}, logo: Rect2,
## bones: [[from, to]], bubble: Rect2, bubble_tip: where its tail meets Chip} plus the
## sizes used on cards, where phones need thumb-sized buttons. `height` only matters in portrait, where
## tall phones have room to spare.
static func build(shape: Shape, height: float = 0.0) -> Dictionary:
	match shape:
		Shape.PORTRAIT:
			return _portrait(maxf(height, DESIGN[shape].y))
		Shape.WIDE:
			return _wide()
	return _landscape()


static func _landscape() -> Dictionary:
	return {
		size = DESIGN[Shape.LANDSCAPE],
		items = {
			BoardView = Rect2(Vector2(320, 16), BOARD_SIZE),
			Score = Rect2(16, 136, 260, 46),
			Word = Rect2(16, 186, 208, 42), Clear = Rect2(230, 186, 46, 42),
			Submit = Rect2(16, 232, 260, 50),
			Level = Rect2(16, 283, 260, 24), PawMeter = Rect2(16, 307, 260, 46),
			BonusTitle = Rect2(16, 354, 260, 22), Bonus = Rect2(16, 376, 260, 38),
			Mascot = Rect2(16, 420, 148, 222),
			BookmarkLabel = Rect2(168, 416, 112, 22), Bookmark = Rect2(170, 438, 108, 108),
			Echo = Rect2(170, 552, 108, 90), Bounty = Rect2(16, 648, 260, 40), Treats = Rect2(16, 692, 260, 46),
			NewGame = Rect2(16, 744, 92, 46), FullScreen = Rect2(116, 744, 48, 46), Pause = Rect2(172, 744, 48, 46), Help = Rect2(228, 744, 48, 46),
		},
		fonts = { Score = 36, Word = 26, Submit = 30, Bonus = 24, Echo = 19, NewGame = 22 },
		logo = Rect2(16, 8, 260, 128),
		bubble = Rect2(20, 344, 252, 74), bubble_tip = Vector2(96, 444),
		bones = [[Vector2(303, -1), Vector2(303, 1)]],
		card_width = 920.0, body_font = 19,
		button = Vector2(150, 54), button_font = 24, minor = Vector2(120, 38), minor_font = 18,
	}


static func _wide() -> Dictionary:
	return {
		size = DESIGN[Shape.WIDE],
		items = {
			BoardView = Rect2(Vector2(672, 16), BOARD_SIZE),
			Score = Rect2(16, 146, 296, 66),
			Level = Rect2(16, 224, 296, 28), PawMeter = Rect2(16, 254, 296, 58),
			BonusTitle = Rect2(16, 334, 296, 24), Bonus = Rect2(16, 360, 296, 58),
			Echo = Rect2(16, 430, 296, 78),
			Bounty = Rect2(16, 518, 296, 78), Treats = Rect2(16, 606, 296, 84),
			NewGame = Rect2(16, 700, 104, 84), FullScreen = Rect2(128, 700, 56, 84), Pause = Rect2(192, 700, 56, 84), Help = Rect2(256, 700, 56, 84),
			Word = Rect2(332, 16, 296, 70),
			Submit = Rect2(332, 98, 296, 120), Clear = Rect2(332, 230, 296, 74),
			BookmarkLabel = Rect2(332, 330, 296, 26), Bookmark = Rect2(416, 360, 128, 128),
			Mascot = Rect2(380, 498, 200, 290),
		},
		fonts = { Score = 44, Word = 34, Submit = 46, Bonus = 30, Echo = 24, NewGame = 26 },
		logo = Rect2(16, 10, 296, 128),
		bubble = Rect2(24, 426, 318, 88), bubble_tip = Vector2(424, 530),
		bones = [[Vector2(652, -1), Vector2(652, 1)]],
		card_width = 1000.0, body_font = 24,
		button = Vector2(200, 76), button_font = 28, minor = Vector2(170, 64), minor_font = 24,
	}


static func _portrait(height: float) -> Dictionary:
	var spare := height - DESIGN[Shape.PORTRAIT].y
	var footer := 152.0 + minf(spare, 110.0)  # The mascot grows first,
	var gap := minf((spare - (footer - 152.0)) / 5.0, 60.0)  # then the bands spread out,
	var top := maxf(spare - (footer - 152.0) - gap * 3.0, 0.0) / 2.0  # then it all centres.
	var bonus := top + 162.0 + gap * 0.5
	var board := top + 234.0 + gap
	var word := board + 796.0 + gap
	var foot := word + 78.0 + gap
	var slot := 124.0
	return {
		size = Vector2(720, height),
		items = {
			Score = Rect2(290, top + 8, 160, 60),
			NewGame = Rect2(458, top + 8, 100, 60), FullScreen = Rect2(566, top + 8, 62, 60), Help = Rect2(636, top + 8, 60, 60),
			Level = Rect2(290, top + 70, 338, 26), PawMeter = Rect2(290, top + 96, 338, 58), Pause = Rect2(636, top + 94, 60, 60),
			BonusTitle = Rect2(24, bonus, 112, 44), Bonus = Rect2(140, bonus, 214, 44),
			Bounty = Rect2(364, bonus, 332, 44),
			BoardView = Rect2(Vector2(24, board), BOARD_SIZE),
			Word = Rect2(24, word, 344, 68), Clear = Rect2(378, word, 68, 68),
			Submit = Rect2(456, word, 240, 68),
			BookmarkLabel = Rect2(24, foot, slot, 24), Bookmark = Rect2(24, foot + 26, slot, slot),
			Echo = Rect2(168, foot, 278, 74), Treats = Rect2(168, foot + 80, 278, 70),
			Mascot = Rect2(456, foot, 240, footer),
		},
		fonts = { Score = 36, Word = 34, Submit = 36, Bonus = 24, Echo = 23, NewGame = 22 },
		logo = Rect2(20, top + 8, 256, 140),
		bubble = Rect2(164, foot - 4.0, 280, 80), bubble_tip = Vector2(486.0 + (footer - 152.0) * 0.3, foot + 56.0),
		bones = [[Vector2(-1, board - 14), Vector2(1, board - 14)], [Vector2(-1, board + 782), Vector2(1, board + 782)]],
		card_width = 680.0, body_font = 26,
		button = Vector2(180, 76), button_font = 26, minor = Vector2(150, 64), minor_font = 24,
	}
