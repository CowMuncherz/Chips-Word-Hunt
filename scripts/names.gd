extends RefCounted
## Words the dictionary allows for some rare meaning but that nearly everyone knows as a name
## (a "john", some "japan"). They don't count in this game. Names that are everyday words as
## well, such as mark, rose, bill or china, are left out of these lists and stay playable.

const PEOPLE := "abigail alan alec alexander alexia alma althea amie anna apollo ariel ava bach bailey
	ben benedict benjamin benny bertha beth billie bonnie brad bree brent britt burton caesar cain carina
	carl carline carmen celeste charley charlie charlotte christie christy cicely cicero clarence cole
	colin colleen corrie cory dalton daphne davy deb devon dexter dominick dominique dona donna einstein
	erica eugenia faraday fay florence flossie franklin galatea garth gemma gilbert ginny gloria gussie
	henry hercules jake jane jehu jenny jerry jess jesse jill joe john johnny jordan joseph judas kay kelly
	kent kerry kirk laura leone lewis logan louie louis lucifer madonna mae magdalen magdalene mamie marc
	marcel margarite marge marguerite maria marshall maryjane matilda matt maud mavis maxwell maya mel
	merle merlin mickey milo mina moira mollie molly monte morgan morris nan nancy napoleon nellie nelly
	nelson nestor nicol omer otto pam pedro perry phoebe pia ralph regina rex riley rolf romeo roscoe ruth
	sabine sade sal saul shawn sheila sherlock shylock spencer stella tammie tammy tarzan ted tiffany
	timothy toby tom tommy tony troy vera veronica victoria wally willy zenaida"

const PLACES := "afghan afghani alaska arabic argentine bangkok basque berlin bermudas bohemia bolivia
	bordeaux boston brazil bristol canton catholic chile christiania colorado congo danish dutch egyptian
	english flemish french geneva genoa german greek guernsey hamburg holland hun japan jesuit jew latino
	manila mongol morocco nazi nubia panama paris quaker roman saxony scot scottie siamese surrey swede
	swiss texas toledo tory turk vichy wales warsaw welsh xerox"


## Every blocked word in lower case, plurals included, as the keys of a dictionary.
static func blocked() -> Dictionary:
	var out := {}
	for name: String in (PEOPLE + " " + PLACES).replace("\n", " ").replace("\t", " ").split(" ", false):
		out[name] = true
		out[name + "s"] = true
		out[name + "es"] = true
		if name.ends_with("y"):
			out[name.left(-1) + "ies"] = true
	return out
