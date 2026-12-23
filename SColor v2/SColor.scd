// SColor
// Starting here by evaluating the entire code.

(
~sc = Dictionary.new;
"Engine.scd".loadRelative;

~sc[\numPerformers] = 4; // Number of performers at start (change it live with the Performers box, 1-36)
~sc[\gridSize] = 700;    // Size of the grid (width and height in pixels)
~sc[\cols] = \auto;      // Number of columns: \auto keeps the grid square, or a number (e.g. 2) to fix it

~sc[\calculateGrid].value;
~sc[\initializeWindow].value;
)

//*******************************************************************************************

/*
Tutti: All the boxes are filled with the same randomly chosen color
Silence: All the boxes are set to empty
Random: Each box is either filled with a randomly chosen color or left empty
Reverse: The filled boxes turns empty and the empty one filled with color
Skip: Each color changes randomly to a different one.

Performers box (below Fade): type a number and press Enter, or drag up/down on it,
to change how many performer boxes are shown. Existing boxes keep their colour.

Auto: Automatic mode. When the button is red, a random action happens
by itself again and again. Press it again (white) to stop.
The number box next to Auto sets the seconds between changes: type a number
and press Enter. With 0, each wait is random, from 45 seconds to 2 minutes.
The number box next to each action button is the chance (%) of that action in Auto.
When you change one, the others adjust so that the total stays 100.

Fade: When the button is red, the colours fade out and in instead of changing at once.
The number box next to it is the length of the whole change in seconds (2 at the start).

Keyboard: T = Tutti, S = Silence, R = Random, E = Reverse, K = Skip, A = Auto, F = Fade,
+ = one more performer, - = one fewer performer
*/


// SPDX-License-Identifier: GPL-3.0-or-later
// © 2025 Angelos Thomas Karelias
