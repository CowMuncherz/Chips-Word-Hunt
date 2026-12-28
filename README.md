<div align="center">

# Chip's Word Hunt

<a href="https://cowmuncherz.github.io/Chips-Word-Hunt/"><img src="docs/play.svg" width="520" alt="Play Chip's Word Hunt now"></a>

# [▶ Click here to play Chip's Word Hunt](https://cowmuncherz.github.io/Chips-Word-Hunt/)

Free, in your browser. Works on iPhone, Android, tablets and PC, with nothing to install.

<a href="https://cowmuncherz.github.io/Chips-Word-Hunt/"><img src="docs/screenshot.png" width="760" alt="Chip's Word Hunt on a tablet and a phone, with the word LUTE linked across four tiles"></a>

</div>

Chip's Word Hunt is a word puzzle game in the spirit of Bookworm, watched over by Chip the beagle. Link touching letters to spell words, clear them from the board, and put out the burning tiles before they reach the bottom.

## How to play

- **Make words** of three or more letters by dragging across touching tiles, then let go to play the word. Or tap the tiles one by one, then Submit. Tap the last letter again to take it off. Names of people and places don't count, unless they are everyday words too, like ROSE.
- **Go long.** Words of 5, 6, 7 and 8 or more letters earn green, gold, sapphire and diamond tiles, which boost any word that uses them.
- **Watch the fire.** Burning tiles eat down through their column. Use them in a word to put them out. Ignore one on the bottom row and the game is over.
- **Weave tightly.** A word that turns three or more times, or packs four letters in a row into a 2x2 box, scores x1.25, or x1.5 for both. The arrows turn gold when you have it.
- **Echo your last word.** Start with the same letter, or end in the same two, for a multiplier that builds up to x2.
- **Bookmark a tile.** Drag any tile to the slot, even a burning one. To use it, tap the slot so it lights up, then spell with the other letters: with S saved, linking L-U-T makes LU[S]T. Tap it partway through a word to put the letter right there, and tap again to try another spot or stop using it.
- **Time the chameleons.** From level 2, a two-color tile can appear that switches between two letters after every word, with the next one shown in its corner. Use it now, wait a turn, or bookmark it to lock in the letter it has.
- **Feed Chip.** Each word of five or more letters earns a bone. Four bones let Chip dig up any three tiles, even burning ones, and swap them for new letters.
- **Play fetch.** Chip always wants one small thing, shown next to the tennis ball: a word ending in -ING, a six-letter word, two chameleon tiles. Do it for two bones and Chip asks for something new. If the bones don't fit, each one pays 200 points. Anything you haven't managed in ten words is swapped for another.
- **Stuck?** Tap Chip to change the whole board, at the price of more fire.

**Classic** has no clock: fire moves after each word. In **Action** it burns in real time. Press the pause button, or **P** on a keyboard, to take a break. Each mode keeps its own top ten, saved on your device.

The game saves itself after every move, so if you close it, choose **Continue** next time. You can also keep one game of your own: open the **Menu** and choose **Save game**, then **Load game** to go back to it. Saves stay on the device and browser you used.

To make it feel like an app on a phone, open the game in your browser and choose **Add to Home Screen**.

## Running it from source

Open the folder in [Godot 4.8](https://godotengine.org) and press F5. To run the tests:

```
godot --headless --path . -s tests/test_rules.gd
```

Every push to `main` is tested, built and published to the link above.

## Credits

- Word list: ENABLE, public domain, without words best known as names
- Title font: [Lilita One](fonts/LilitaOne-OFL.txt) by Juan Montoreano, SIL Open Font License
- Editor plugin in `addons/godot_ai`: Godot AI, MIT License
