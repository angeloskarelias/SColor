# SColor for Max/MSP | A Real-Time Game Notation System

**SColor** is an interactive, real-time game notation system for music ensembles with any number of participants and any kind of instruments. A conductor directs the ensemble through five actions (**Tutti, Silence, Random, Reverse, Skip**), and each performer plays according to the colour of their box.

This is the **Max/MSP** version of SColor v2, which was first written in SuperCollider. Both versions work in the same way. The instructions for the performers and the conductor, the colours, the actions, Auto, Fade and the keyboard shortcuts are all explained in the [SColor v2 README](../README.md).

![SColor running in Max](resources/SColor%20Max%20Example.png)

## Equipment

* 1 × laptop running **Max** (version 8 or later)
* 1 × projector or monitor connected to the laptop

## How to Run

* Keep **`SColor.maxpat`** and **`SColor.js`** in the same folder.
* Open the file **`SColor.maxpat`** in Max.
* If the clicks do not work, lock the patch with **Cmd + E** (**Ctrl + E** on Windows).

## What Is Different in Max

### Settings

The starting number of performers, the number of columns, the colours, the keyboard shortcuts and the starting values of Auto and Fade are at the top of **`SColor.js`**. For the columns, `numCols = 0` keeps the grid roughly square, and any other number fixes them.

To change the size of the display, unlock the patch with **Cmd + E** and drag the edge of the SColor display. The grid and the buttons follow its size.

### Messages

The SColor display can be controlled by other parts of a patch. Send these messages to its inlet:

| Message | Result |
| --- | --- |
| `tutti`, `silence`, `random`, `reverse`, `skip` | Performs the action |
| `auto 1`, `auto 0` | Auto on / off |
| `autotime 10` | Seconds between automatic changes (0 = random time) |
| `chance silence 5` | Chance (%) of an action in Auto |
| `fade 1`, `fade 0` | Fade on / off |
| `fadetime 2` | Length of the fade in seconds |
| `performers 8` | Number of performers (1 to 36) |
| `columns 2` | Number of columns (0 = automatic) |
| `savelog` | Saves the action log as a text file next to the patch |

After every action, its outlet sends the word `state`, the name of the action and the state of each box, for example `state tutti red red red red`. It does the same when the number of performers changes, for example `state performers red red empty`. The outlet is not connected to anything in this patch, so you can use it to control sound or other patches.

To save the log every time the patch closes, set `logToFile = true` in **`SColor.js`**.

## Licence

© 2025 **Angelos Thomas Karelias**

This program is free software: you may redistribute it and/or modify it under the terms of the **GNU General Public License** as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

See the **LICENCE** file for the full text of the GNU General Public License [here](../LICENSE).
