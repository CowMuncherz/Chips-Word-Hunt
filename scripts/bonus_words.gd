extends RefCounted
## Words the game asks for by name: all about dogs, and Chip. Edit freely; the tests check they are all playable.

const BY_LENGTH := {
	4: ["chip", "bone", "bark", "paws", "tail", "pups", "wags", "sits", "stay", "walk", "dogs",
		"mutt", "pugs", "howl", "yips", "yaps", "woof", "bowl", "nose", "ears", "lick", "chew",
		"digs", "beds", "toys", "ball", "park", "vets", "yard", "play", "romp", "trot", "pant",
		"heel", "roll", "flea", "tags", "coat", "hunt", "pack", "naps", "herd"],
	5: ["puppy", "pooch", "hound", "fetch", "leash", "treat", "barks", "bones", "tails", "growl", "whine",
		"sniff", "chase", "boxer", "corgi", "husky", "drool", "trick", "stick", "scent", "track", "loyal",
		"snout", "furry", "shake", "speak", "mutts", "yelps", "chews", "bowls", "walks", "heels", "howls",
		"chips"],
	6: ["beagle", "poodle", "collie", "kennel", "collar", "kibble", "canine", "muzzle", "hounds", "growls", "treats",
		"tricks", "setter", "chaser", "digger", "wagged", "licked", "rescue", "cuddle", "snooze", "tracks", "hunter",
		"buried", "doggie", "basset", "barked", "sniffs", "saluki"],
}

## Playable, but the game won't put them forward itself when the bookmark offers a choice.
const NOT_SUGGESTED := ["SLUT", "SLUTS", "SHIT", "SHITS", "CUNT", "CUNTS", "FUCK", "FUCKS", "COCK", "COCKS",
	"DICK", "DICKS", "TITS", "TWAT", "TWATS", "WHORE", "WHORES", "PISS", "RAPE", "RAPES", "RAPED", "TURD", "TURDS"]
