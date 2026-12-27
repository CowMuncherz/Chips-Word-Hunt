<div align="center">

# Wordbraid

<a href="https://cowmuncherz.github.io/WordBraid/"><img src="docs/play.svg" width="520" alt="Play Wordbraid now"></a>

# [▶ Click here to play Wordbraid](https://cowmuncherz.github.io/WordBraid/)

Free, in your browser. Works on iPhone, Android, tablets and PC, with nothing to install.

<a href="https://cowmuncherz.github.io/WordBraid/"><img src="docs/screenshot.png" width="760" alt="Wordbraid on a tablet and a phone, with the word LUTE linked across four tiles"></a>

</div>

Wordbraid is a word puzzle game in the spirit of Bookworm. Link touching letters to spell words, clear them from the board, and put out the burning tiles before they reach the bottom.

## How to play

- **Make words** of three or more letters by dragging across touching tiles, then let go to play the word. Or tap the tiles one by one, then Submit. Tap the last letter again to take it off.
- **Go long.** Words of 5, 6, 7 and 8 or more letters earn green, gold, sapphire and diamond tiles, which boost any word that uses them.
- **Watch the fire.** Burning tiles eat down through their column. Use them in a word to put them out. Ignore one on the bottom row and the game is over.
- **Echo your last word.** Start with the same letter, or end in the same two, for a multiplier that builds up to x2.
- **Bookmark a tile.** Drag any tile to the slot, even a burning one. To use it, tap the slot so it lights up, then spell with the other letters: with S saved, linking L-U-T makes LU[S]T. Tap it partway through a word to put the letter right there, and tap again to try another spot or stop using it.
- **Stuck?** Tap the beagle for new letters, at the price of more fire.

**Classic** has no clock: fire moves after each word. In **Action** it burns in real time. Each mode keeps its own top ten, saved on your device.

To make it feel like an app on a phone, open the game in your browser and choose **Add to Home Screen**.

## Running it from source

Open the folder in [Godot 4.8](https://godotengine.org) and press F5. To run the tests:

```
godot --headless --path . -s tests/test_rules.gd
```

Every push to `main` is tested, built and published to the link above.

## Credits

- Word list: ENABLE, public domain
- Title font: [Lilita One](fonts/LilitaOne-OFL.txt) by Juan Montoreano, SIL Open Font License
- Editor plugin in `addons/godot_ai`: Godot AI, MIT License
