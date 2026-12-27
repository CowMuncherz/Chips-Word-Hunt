extends RefCounted
## Words the game asks for by name. Edit freely; the tests check they are all playable.

const BY_LENGTH := {
	4: ["yarn", "knot", "loom", "lace", "silk", "wool", "spin", "weft", "warp", "reel", "coil", "cord",
		"rope", "seam", "hook", "tale", "poem", "word", "note", "page", "ring", "leaf", "rain", "star",
		"moon", "lamp", "tree", "bird", "song", "gold", "wind", "road", "gate", "salt", "bell", "corn"],
	5: ["braid", "plait", "twine", "twist", "weave", "skein", "spool", "linen", "satin", "cloth",
		"tress", "strap", "story", "rhyme", "verse", "vowel", "novel", "paper", "stone", "river",
		"ocean", "storm", "flame", "ember", "grape", "olive", "bread", "tiger", "eagle", "piano"],
	6: ["thread", "ribbon", "strand", "tassel", "needle", "bobbin", "cotton", "stitch", "tangle",
		"fabric", "letter", "riddle", "legend", "phrase", "saddle", "garden", "forest",
		"meadow", "silver", "copper", "candle", "basket", "orange", "rabbit", "falcon"],
}

## Playable, but the game won't put them forward itself when the bookmark offers a choice.
const NOT_SUGGESTED := ["SLUT", "SLUTS", "SHIT", "SHITS", "CUNT", "CUNTS", "FUCK", "FUCKS", "COCK", "COCKS",
	"DICK", "DICKS", "TITS", "TWAT", "TWATS", "WHORE", "WHORES", "PISS", "RAPE", "RAPES", "RAPED", "TURD", "TURDS"]
