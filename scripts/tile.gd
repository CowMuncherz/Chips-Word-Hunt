extends RefCounted
## One letter tile. `kind` decides its colour, score boost and fire resistance.

enum Kind { NORMAL, GREEN, GOLD, SAPPHIRE, DIAMOND, FIRE }

## Turns of burning each kind survives (a fire tile is never burned by another).
const RESISTANCE := {
	Kind.NORMAL: 1, Kind.GREEN: 2, Kind.GOLD: 3, Kind.SAPPHIRE: 4, Kind.DIAMOND: 5, Kind.FIRE: 1,
}
## Fraction of the word's points added for each such tile used.
const BOOST := {
	Kind.NORMAL: 0.0, Kind.GREEN: 0.25, Kind.GOLD: 0.5, Kind.SAPPHIRE: 1.0, Kind.DIAMOND: 2.0, Kind.FIRE: 0.0,
}
const KIND_NAME := {
	Kind.NORMAL: "", Kind.GREEN: "Green tile!", Kind.GOLD: "Gold tile!",
	Kind.SAPPHIRE: "Sapphire tile!", Kind.DIAMOND: "Diamond tile!", Kind.FIRE: "",
}

var letter: String
## Chameleon tiles only: the letter it turns into after the next word. Otherwise "".
var alt := ""
var kind: Kind = Kind.NORMAL:
	set(value):
		kind = value
		resist = RESISTANCE[value]
var resist: int = 1
## Action mode: seconds left once a fire tile sits on the bottom row; < 0 = not lit.
var fuse: float = -1.0

# Animation state, owned by board_view.gd.
var y: float = NAN
var vy: float = 0.0
var turn: float = 0.0  ## Runs from 1 to 0 while a chameleon flips over.


## Swaps a chameleon to its other letter.
func flip() -> void:
	var next := alt
	alt = letter
	letter = next


func _init(p_letter: String) -> void:
	letter = p_letter
