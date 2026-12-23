# SColor v2 | A Real-Time Game Notation System

This is the second version of **SColor**. The first version is still available [here](https://github.com/angeloskarelias/SColor/tree/main/SColor%20v1).

## Equipment

* 1 × laptop running the **SuperCollider** programming language
* 1 × projector or monitor connected to the laptop

## What's New in v2

* **Performers box**: change the number of performers during the performance, from the GUI.
* **Automatic columns**: the grid arranges itself to stay roughly square.
* **Auto**: SColor performs the actions by itself, at a fixed or random time.
* **Chances**: set how often each action comes up in Auto.
* **Fade**: colours fade out and in instead of changing at once.
* **Keyboard shortcuts** for every action and button.
* **Resizable window**: the grid and the buttons follow the size of the window.
* **Action log**: every action is recorded and can be saved as a text file.

## Description

**SColor** is an interactive, real-time game notation system designed to organise music ensembles with any number of participants and any kind of instruments. The system is controlled by a conductor through **five buttons**, each assigned to a specific action. In v2, the conductor can also let the system choose the actions by itself, with the **Auto** button. The **Graphical User Interface (GUI)** is visible to both performers and the audience.

At the beginning of the performance, the conductor assigns each performer (or group of performers) to a specific **box** and number. When a box is filled with colour, the performer(s) assigned to that box play according to the specific instruction text tied to that colour; when the box is empty (grey), they stop. Performers must listen to one another—whether playing or not—striving for musical cohesion.

The conductor directs the ensemble by selecting actions through the five buttons. Each of the five actions (**Tutti, Silence, Random, Reverse, Skip**) is also linked to a predefined **hand gesture**, as shown in the images of the [resources](SColor%20v2/resources) folder.

If a performer wishes to alter the course of the performance, they must raise their hand. If the conductor acknowledges them, they perform the corresponding gesture to request an action.

To conclude the performance, the conductor raises their hand. Performers then guide their music to a close, raising their hands once they finish. The performance officially ends when **all performers have raised their hands**.

### Colour Instructions

* **Red — PASSION**
  Play with passion—the passion you feel when you dive deep into a fresh excitement. Let your sound be full of energy, emotion, and thrill.

* **White — FREELY**
  Play as if you have wings on your feet—light and free. Like a child stepping into a new adventure, embrace the endless possibilities of sound.

* **Cyan — FLOATING**
  Play with the calm of floating on your back in the sea, where your thoughts fade into peaceful stillness.

### Actions

* **Tutti**: All boxes are filled with the same colour, different from the previous Tutti.
* **Silence**: All boxes are empty.
* **Random**: Boxes are randomly filled with random colours or become empty.
* **Reverse**: Filled boxes turn empty, and empty boxes are filled with colour.
* **Skip**: Each box changes randomly to a different state: another colour, or empty.

## Example

In this simple example, there are five performers (or, alternatively, five sets of performers). The conductor assigns each performer to a specific box:

* **Performer 1 and 3** plays according to the instructions associated with the colour **red**, keeping in mind the word *PASSION*.
* **Performer 2** plays according to the instructions associated with the colour **cyan**, keeping in mind the word *FLOATING*.
* **Performers 5** play according to the instructions associated with the colour **white**, keeping in mind the word *FREELY*.
* **Performer 4** remains silent for the moment.

![here](SColor%20v2/resources/SColor%20example.png)

If a performer wishes to change the score before the conductor does, they can call one of the five actions (i.e., buttons) by performing the corresponding gesture.

The performers and the conductor may pre-arrange whether one specific colour acts as a **leader** during the performance, with the others accompanying it, always based on the original instructions.

## Conductor

The conductor has control over the following parameters:

* Number of boxes (1 to 36)
* Window size
* Number of columns
* Automatic mode: the time between changes and the chance of each action
* Fade: the length of the colour changes

The conductor leads the performance by clicking the **five buttons** on the right side of the interactive GUI, or with the keyboard. They must pay attention to the performers not only musically, but also visually, watching for gestures requesting a specific action.

To change any number box, type a number and press **Enter**, or drag up and down on it.

### Performers

The **Performers** box sets the number of boxes in the grid, from 1 to 36. Boxes that stay keep their colour, and new boxes start empty. By default, the number of columns follows the number of performers: 4 performers make 2 columns and 2 rows, 5 make 3 columns and 2 rows, 9 make 3 columns and 3 rows.

### Auto

When the **Auto** button is red, SColor performs one of the five actions by itself, again and again. Press it again (white) to stop. The five buttons still work by hand while Auto is on.

* **Seconds**: the box next to Auto sets the time between changes. For example, 10 makes a change every 10 seconds. With **0** (the starting value), each wait is random, between 45 seconds and 2 minutes.
* **Chances (%)**: the box next to each action button sets how often Auto chooses that action. At the start, Silence is 5%, Tutti is 20%, and Random, Reverse and Skip are 25% each. When one changes, the others adjust so that the total stays 100. An action at 0 is never chosen by Auto.

### Fade

When the **Fade** button is red, every change is gradual, whether it is made by hand or by Auto. When it is white, changes are instant.

The box next to it sets the length of the whole change in seconds, starting at **2**: the old colour fades out for the first half, and the new one fades in for the second. A box that starts or ends empty uses the whole time. If the time between automatic changes is shorter than the fade, the fade is shortened to fit.

### Keyboard Shortcuts

| Key | Action |
| --- | --- |
| **T** | Tutti |
| **S** | Silence |
| **R** | Random |
| **E** | Reverse |
| **K** | Skip |
| **A** | Auto on / off |
| **F** | Fade on / off |
| **+** | One more performer |
| **-** | One fewer performer |

The SColor window must be in front for the shortcuts to work.

## File Structure

* Keep **`SColor.scd`** and **`Engine.scd`** in the same folder.
* Open the file **`SColor.scd`** and run it in its entirety.
* The number of performers and the window size can be changed **in real time** from the GUI.
* The starting number of performers, the starting grid size and the number of columns are set in **`SColor.scd`**. Use `\auto` for automatic columns, or a number to fix them. Run the file again to apply the changes; the window restarts with empty boxes.
* **`Engine.scd`** contains the logic of the program and replaces `Config.scd` of the first version. Its **Advanced settings**, at the top, include the colours, borders, keyboard shortcuts and the starting values of Auto and Fade.

### Action Log

SColor records every action with the time and the state of each box. To save the log as a text file next to `Engine.scd` each time the window closes, set `~sc[\logToFile] = true;` in the Advanced settings. To save it at any moment, run `~sc[\saveLog].value`.

## Note

You do **not** need an audio interface to run this program. The system is adaptable to any number of performers and to any type of sound source. It makes no distinction between acoustic instruments and electronics.

The program is designed to be easily configured for any type of ensemble, while leaving ample artistic space for performers to explore their musicality during performance.

## Licence

© 2025 **Angelos Thomas Karelias**

This program is free software: you may redistribute it and/or modify it under the terms of the **GNU General Public License** as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

See the **LICENSE** file for the full text of the GNU General Public License [here](LICENSE).
