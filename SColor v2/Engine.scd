// SPDX-License-Identifier: GPL-3.0-or-later
// © 2025 Angelos Thomas Karelias
(
// SColor engine: all the logic.
// The basic settings (performers, grid size, columns) are in SColor.scd.
// In this update the number of performers can also be changed live with the Performers box.
// Includes the automatic mode and the fade of the Automatic version.

// ---------- Advanced settings ----------
// Change these only if you need to.
~sc[\palette] = [Color.red, Color.cyan, Color.white]; // Colours a box can take (besides empty)
~sc[\background] = Color.grey;         // Background behind the boxes
~sc[\borderColor] = Color.grey(0.15);  // Colour of the box borders (0 = black, 1 = white)
~sc[\borderWidth] = 1;                 // Width of the box borders in pixels
~sc[\textColor] = Color.grey(0.15);    // Colour of the performer numbers (0 = black, 1 = white)
~sc[\keys] = (tutti: $t, silence: $s, random: $r, reverse: $e, skip: $k, auto: $a, fade: $f,
    more: $+, fewer: $-);              // Keyboard shortcuts (more/fewer = one performer more/less)
~sc[\maxPerformers] = 36;             // Highest number the Performers box allows
~sc[\autoTime] = 0;                    // Automatic mode: starting value of the seconds box (0 = random time)
~sc[\autoMinTime] = 45;                // Seconds box at 0: shortest time between changes (seconds)
~sc[\autoMaxTime] = 120;               // Seconds box at 0: longest time between changes (seconds)
~sc[\autoChances] = (tutti: 20, silence: 5, random: 25, reverse: 25, skip: 25); // Automatic mode: starting chance of each action (%)
~sc[\fadeTime] = 2;                    // Fade: starting value of its seconds box (whole change, old colour to new)
~sc[\logToFile] = false;               // true: save the log as a text file when the window closes

~sc[\dir] = thisProcess.nowExecutingPath !? { |p| p.dirname } ?? { Platform.userHomeDir };

// ---------- Helpers ----------

// All states a box can take: the palette plus empty
~sc[\allStates] = { ~sc[\palette] ++ [Color.clear] };

// Readable name of a box state (used by the log)
~sc[\colorName] = { |c|
    var known = [[Color.clear, "empty"], [Color.red, "red"], [Color.cyan, "cyan"],
        [Color.white, "white"], [Color.blue, "blue"], [Color.green, "green"],
        [Color.yellow, "yellow"], [Color.black, "black"]];
    var hit = known.detect { |pair| pair[0] == c };
    if(hit.notNil) { hit[1] } { "color" ++ ((~sc[\palette].indexOfEqual(c) ? -1) + 1) };
};

// Helvetica Bold where it exists (macOS), otherwise the system's bold sans-serif
~sc[\hasHelvetica] = Font.availableFonts.any { |f| f.asString == "Helvetica" };
~sc[\makeFont] = { |size|
    if(~sc[\hasHelvetica]) {
        Font("Helvetica", size, bold: true)
    } {
        Font.sansSerif(size, bold: true)
    }
};

// ---------- Grid ----------

~sc[\calculateGrid] = {
    // \auto: as many columns as needed for a square layout (5 performers -> 3 columns, 2 rows)
    // A number: always that many columns
    var cols = (if(~sc[\cols] == \auto) {
        ~sc[\numPerformers].sqrt.ceil.asInteger
    } {
        ~sc[\cols].asInteger
    }).max(1);
    var rows = (~sc[\numPerformers] / cols).ceil.asInteger.max(1);
    ~sc[\gridCols] = cols; // columns in use now (~sc[\cols] keeps the setting)
    ~sc[\rows] = rows;
    // Square boxes that fit both across and down
    ~sc[\boxSize] = min(~sc[\gridSize] / cols, ~sc[\gridSize] / rows);
};

~sc[\drawGrid] = {
    var size = ~sc[\boxSize];
    var states = ~sc[\shownStates].value;
    Pen.use {
        ~sc[\numPerformers].do { |i|
            var col = i % ~sc[\gridCols];
            var row = i div: ~sc[\gridCols];
            var rect = Rect(col * size, row * size, size, size);

            // Box
            Pen.fillColor = states[i];
            Pen.fillRect(rect);

            // Border
            Pen.strokeColor = ~sc[\borderColor];
            Pen.width = ~sc[\borderWidth];
            Pen.strokeRect(rect);

            // Performer number, centred in the box
            Pen.stringCenteredIn((i + 1).asString, rect, ~sc[\font], ~sc[\textColor]);
        }
    }
};

// ---------- Actions ----------
// Each action takes the current states and returns the new ones.

~sc[\actions] = IdentityDictionary[
    \tutti -> { |states|
        // Same colour for everyone, never the same as the previous Tutti
        var c = ~sc[\palette].reject { |x| x == ~sc[\lastTutti] }.choose;
        ~sc[\lastTutti] = c;
        List.fill(~sc[\numPerformers], { c })
    },
    \silence -> { |states|
        List.fill(~sc[\numPerformers], { Color.clear })
    },
    \random -> { |states|
        List.fill(~sc[\numPerformers], { ~sc[\allStates].value.choose })
    },
    \reverse -> { |states|
        states.collect { |c| if(c == Color.clear) { ~sc[\palette].choose } { Color.clear } }
    },
    \skip -> { |states|
        // Every box moves to a different state (colour or empty)
        states.collect { |c| ~sc[\allStates].value.reject { |x| x == c }.choose }
    }
];

~sc[\perform] = { |name|
    var before = ~sc[\shownStates].value;
    ~sc[\boxStates] = ~sc[\actions][name].value(~sc[\boxStates]);
    if(~sc[\fadeOn] == true) { ~sc[\startFade].value(before) };
    ~sc[\refresh].value;
    ~sc[\logAction].value(name);
};

// Change the number of performers. Boxes that stay keep their state, new boxes start empty.
~sc[\setPerformers] = { |n|
    var old = ~sc[\boxStates];
    n = n.asInteger.clip(1, ~sc[\maxPerformers]);
    if(n != ~sc[\numPerformers]) {
        ~sc[\numPerformers] = n;
        ~sc[\boxStates] = List.fill(n, { |i| old[i] ?? { Color.clear } });
        // A running fade carries on with the new number of boxes
        ~sc[\fadeTask] !? { ~sc[\fadeFrom] = List.fill(n, { |i| ~sc[\fadeFrom][i] ?? { Color.clear } }) };
        if(~sc[\win].notNil and: { ~sc[\win].isClosed.not }) { ~sc[\layout].value } { ~sc[\calculateGrid].value };
        ~sc[\logAction].value("performers " ++ n);
    };
    // Keep the box in sync when the change came from a key or from code
    if(~sc[\playerBox].notNil and: { ~sc[\playerBox].isClosed.not }) { ~sc[\playerBox].value = n };
};

// ---------- Fade ----------
// While on, every change (by hand or automatic) is gradual. A box that changes colour fades out
// in the first half of the fade time and the new colour fades in during the second half. A box that
// comes from empty or goes to empty uses the whole time. Boxes that keep their colour stay as they are.

// Colour of one box at a point of the fade (pos: 0 = start, 1 = end)
~sc[\blend] = { |from, to, pos|
    case
    { to.alpha == 0 } { from.copy.alpha_(from.alpha * (1 - pos)) }
    { from.alpha == 0 } { to.copy.alpha_(to.alpha * pos) }
    { from.copy.alpha_(1) == to.copy.alpha_(1) } { to.copy.alpha_(from.alpha + ((to.alpha - from.alpha) * pos)) }
    { pos < 0.5 } { from.copy.alpha_(from.alpha * (1 - (pos * 2))) }
    { to.copy.alpha_(to.alpha * (pos * 2 - 1)) }
};

// What is on the screen right now: the box states, or the in-between colours during a fade
~sc[\shownStates] = {
    var pos;
    if(~sc[\fadeTask].isNil) {
        ~sc[\boxStates]
    } {
        pos = ((Main.elapsedTime - ~sc[\fadeStart]) / ~sc[\fadeLength]).clip(0, 1);
        ~sc[\boxStates].collect { |to, i| ~sc[\blend].value(~sc[\fadeFrom][i], to, pos) }
    }
};

// Fade from the given colours to the current box states
~sc[\startFade] = { |from|
    var length = ~sc[\fadeTime];
    // Never longer than the time between automatic changes, so each colour is reached
    if(~sc[\autoTask].notNil and: { ~sc[\autoTime] > 0 }) { length = min(length, ~sc[\autoTime]) };
    ~sc[\stopFade].value;
    if(length > 0) {
        ~sc[\fadeFrom] = from;
        ~sc[\fadeLength] = length;
        ~sc[\fadeStart] = Main.elapsedTime;
        ~sc[\fadeTask] = Routine {
            while { (Main.elapsedTime - ~sc[\fadeStart]) < length } {
                ~sc[\refresh].value;
                (1/30).wait;
            };
            ~sc[\fadeTask] = nil;
            ~sc[\refresh].value;
        }.play(AppClock);
    };
};

// End a running fade; the boxes show their final colours
~sc[\stopFade] = {
    ~sc[\fadeTask] !? { |task| task.stop };
    ~sc[\fadeTask] = nil;
};

// Called by the Fade button (value 1 = on, 0 = off)
~sc[\setFade] = { |on|
    ~sc[\fadeOn] = on;
    if(on.not) { ~sc[\stopFade].value; ~sc[\refresh].value };
    ~sc[\logAction].value(if(on) { \fadeOn } { \fadeOff });
};

// Called by the fade seconds box. Counts from the next change.
~sc[\setFadeTime] = { |seconds|
    seconds = seconds.max(0).round(0.1);
    if(seconds != ~sc[\fadeTime]) {
        ~sc[\fadeTime] = seconds;
        ~sc[\logAction].value("fadeTime " ++ seconds);
    };
    // Keep the box in sync when the change came from code
    if(~sc[\fadeBox].notNil and: { ~sc[\fadeBox].isClosed.not }) { ~sc[\fadeBox].value = seconds };
};

// ---------- Automatic mode ----------
// While on, a random action (Tutti, Silence, Random, Reverse or Skip) happens
// again and again. The seconds box next to the Auto button sets the time between changes:
//   above 0: a change every that many seconds
//   0:       a random wait between autoMinTime and autoMaxTime seconds

// Seconds to wait before the next automatic change
~sc[\autoWait] = {
    if(~sc[\autoTime] > 0) { ~sc[\autoTime] } { rrand(~sc[\autoMinTime], ~sc[\autoMaxTime]) }
};

// Pick the next automatic action by the chances. Gives nil (no change) when they are all 0.
~sc[\chooseAction] = {
    var names = [\tutti, \silence, \random, \reverse, \skip];
    var chances = names.collect { |name| ~sc[\autoChances][name] };
    if(chances.sum > 0) { names.wchoose(chances.normalizeSum) } { nil }
};

~sc[\startAuto] = {
    ~sc[\stopAuto].value;
    ~sc[\autoTask] = Routine {
        loop {
            ~sc[\autoWait].value.wait;
            ~sc[\chooseAction].value !? { |name| ~sc[\perform].value(name) };
        }
    }.play(AppClock);
};

~sc[\stopAuto] = {
    ~sc[\autoTask] !? { |task| task.stop };
    ~sc[\autoTask] = nil;
};

// Called by the Auto button (value 1 = on, 0 = off)
~sc[\setAuto] = { |on|
    if(on) { ~sc[\startAuto].value } { ~sc[\stopAuto].value };
    ~sc[\logAction].value(if(on) { \autoOn } { \autoOff });
};

// Called by the seconds box. If Auto is on, the new time counts from this moment.
~sc[\setAutoTime] = { |seconds|
    seconds = seconds.max(0).round(0.1); // one decimal, so the shortest time is 0.1 s
    if(seconds != ~sc[\autoTime]) {
        ~sc[\autoTime] = seconds;
        if(~sc[\autoTask].notNil) { ~sc[\startAuto].value };
        ~sc[\logAction].value("autoTime " ++ seconds);
    };
    // Keep the box in sync when the change came from code
    if(~sc[\autoBox].notNil and: { ~sc[\autoBox].isClosed.not }) { ~sc[\autoBox].value = seconds };
};

// Called by the % boxes. The changed action keeps the given value and the other four share the rest
// in proportion to their current values (equally if they are all 0), so the total stays 100.
// Takes effect from the next automatic change.
~sc[\setChance] = { |name, percent|
    var chances = ~sc[\autoChances];
    var others = chances.keys.asArray.reject { |x| x == name };
    // While dragging, work from the values at the start of the drag, so that going up to 100
    // and back down brings the old proportions back
    var base = ~sc[\dragChances] ? chances;
    var othersSum = others.collect { |x| base[x] }.sum;
    percent = percent.clip(0, 100).round(0.1);
    // Pressing Return without changing the shown number does nothing
    if(percent != chances[name].round(0.1)) {
        others.do { |x|
            chances[x] = (100 - percent) * if(othersSum > 0) { base[x] / othersSum } { 1 / others.size };
        };
        chances[name] = percent;
        ~sc[\logAction].value("chance % %".format(name, percent));
    };
    ~sc[\showChances].value;
};

// Scale the chances so that they add up to 100 (for starting values that do not)
~sc[\fitChances] = {
    var chances = ~sc[\autoChances];
    var sum = chances.values.sum;
    if(sum > 0) { chances.keys.asArray.do { |x| chances[x] = chances[x] / sum * 100 } };
};

// Show the current chances in the % boxes
~sc[\showChances] = {
    ~sc[\chanceBoxes] !? { |boxes|
        boxes.keysValuesDo { |name, box| if(box.isClosed.not) { box.value = ~sc[\autoChances][name] } }
    };
};

~sc[\refresh] = {
    defer { if(~sc[\uv].notNil and: { ~sc[\uv].isClosed.not }) { ~sc[\uv].refresh } };
};

// ---------- Log ----------

~sc[\logAction] = { |name|
    var elapsed = (Main.elapsedTime - ~sc[\startTime]).round(0.01);
    var states = ~sc[\boxStates].collect { |c| ~sc[\colorName].value(c) }.asArray.join(" ");
    var line = "% (+% s)  %: %".format(Date.getDate.format("%H:%M:%S"), elapsed, name, states);
    ~sc[\log].add(line);
};

~sc[\saveLog] = { |path|
    path = path ?? { ~sc[\dir] +/+ ("SColor log " ++ Date.getDate.stamp ++ ".txt") };
    File.use(path, "w", { |f| ~sc[\log].do { |line| f.write(line ++ "\n") } });
};

// ---------- Keyboard ----------

~sc[\keyAction] = { |view, char, modifiers|
    var name;
    if(char.notNil and: { modifiers.isCmd.not } and: { modifiers.isCtrl.not }) {
        if(char == $=) { char = $+ }; // + also works without Shift
        name = ~sc[\keys].findKeyForValue(char.toLower);
    };
    case
    { name.isNil } { nil }
    { name == \more } { ~sc[\setPerformers].value(~sc[\numPerformers] + 1); true }
    { name == \fewer } { ~sc[\setPerformers].value(~sc[\numPerformers] - 1); true }
    { name == \auto } {
        // Pressing A flips the Auto button, which runs its action
        ~sc[\autoButton].valueAction = 1 - ~sc[\autoButton].value;
        true
    }
    { name == \fade } {
        ~sc[\fadeButton].valueAction = 1 - ~sc[\fadeButton].value;
        true
    }
    { ~sc[\perform].value(name); true }
};

// ---------- Window ----------

~sc[\createButtons] = { |win|
    // Bottom to top: Tutti, Silence, Random, Reverse, Skip
    ~sc[\buttons] = [[\tutti, "Tutti"], [\silence, "Silence"], [\random, "Random"],
        [\reverse, "Reverse"], [\skip, "Skip"]].collect { |pair|
        Button(win, Rect(0, 0, 80, 30))
            .states_([[pair[1], Color.white, Color.black]])
            .action_({ ~sc[\perform].value(pair[0]) })
            .keyDownAction_(~sc[\keyAction]);
    };

    // Automatic mode button: white when off, red when on
    ~sc[\autoButton] = Button(win, Rect(0, 0, 80, 30))
        .states_([["Auto", Color.black, Color.white], ["Auto", Color.white, Color.red]])
        .action_({ |b| ~sc[\setAuto].value(b.value == 1) })
        .keyDownAction_(~sc[\keyAction]);

    // Seconds between automatic changes (0 = random time)
    ~sc[\autoBox] = NumberBox(win, Rect(0, 0, 42, 30))
        .clipLo_(0)
        .maxDecimals_(1)
        .align_(\center)
        .toolTip_("Seconds between automatic changes (0 = random)")
        .value_(~sc[\autoTime])
        .action_({ |nb|
            ~sc[\setAutoTime].value(nb.value);
            ~sc[\uv].focus(true); // give the keys back to the score
        });

    // Fade button: white when off, red when on
    ~sc[\fadeButton] = Button(win, Rect(0, 0, 80, 30))
        .states_([["Fade", Color.black, Color.white], ["Fade", Color.white, Color.red]])
        .action_({ |b| ~sc[\setFade].value(b.value == 1) })
        .keyDownAction_(~sc[\keyAction]);

    // Length of the fade in seconds
    ~sc[\fadeBox] = NumberBox(win, Rect(0, 0, 42, 30))
        .clipLo_(0)
        .maxDecimals_(1)
        .align_(\center)
        .toolTip_("Length of the fade in seconds")
        .value_(~sc[\fadeTime])
        .action_({ |nb|
            ~sc[\setFadeTime].value(nb.value);
            ~sc[\uv].focus(true); // give the keys back to the score
        });

    // Chance (%) of each action in automatic mode, next to its button
    ~sc[\fitChances].value;
    ~sc[\chanceBoxes] = IdentityDictionary.new;
    [\tutti, \silence, \random, \reverse, \skip].do { |name|
        ~sc[\chanceBoxes][name] = NumberBox(win, Rect(0, 0, 42, 30))
            .clipLo_(0).clipHi_(100)
            .maxDecimals_(1)
            .align_(\center)
            .toolTip_("Chance of % in Auto (%)".format(name, "%"))
            .value_(~sc[\autoChances][name])
            .mouseDownAction_({ ~sc[\dragChances] = ~sc[\autoChances].copy; nil })
            .mouseUpAction_({ ~sc[\dragChances] = nil; nil })
            .action_({ |nb|
                ~sc[\setChance].value(name, nb.value);
                ~sc[\uv].focus(true); // give the keys back to the score
            });
    };
    ~sc[\chanceLabel] = StaticText(win, Rect(0, 0, 42, 16)).string_("%").align_(\center);
};

// "Performers" label and number box, below Auto and Fade
~sc[\createPerformerBox] = { |win|
    ~sc[\playerLabel] = StaticText(win, Rect(0, 0, 80, 20))
        .string_("Performers")
        .font_(~sc[\makeFont].value(13))
        .align_(\center);
    ~sc[\playerBox] = NumberBox(win, Rect(0, 0, 42, 30))
        .clipLo_(1).clipHi_(~sc[\maxPerformers])
        .decimals_(0).step_(1).scroll_step_(1)
        .align_(\center)
        .value_(~sc[\numPerformers])
        .action_({ |nb|
            ~sc[\setPerformers].value(nb.value);
            ~sc[\uv].focus(true); // give the keys back to the score
        });
};

// Fit the grid and buttons to the current window size (called on start and on every resize)
~sc[\layout] = {
    var bounds = ~sc[\win].view.bounds;
    var size = min(bounds.width - 150, bounds.height).max(100);
    ~sc[\gridSize] = size;
    ~sc[\calculateGrid].value;
    ~sc[\font] = ~sc[\makeFont].value((~sc[\boxSize] / 3).min(20));
    ~sc[\uv].bounds = Rect(0, 0, size, size);
    // Same positions as the original, relative to the grid
    ~sc[\buttons].do { |button, k|
        button.bounds = Rect(size + 20, size - 50 - (k * 40), 80, 30);
    };
    // Chance boxes next to their buttons, with a % sign below the column
    [\tutti, \silence, \random, \reverse, \skip].do { |name, k|
        ~sc[\chanceBoxes][name].bounds = Rect(size + 104, size - 50 - (k * 40), 42, 30);
    };
    ~sc[\chanceLabel].bounds = Rect(size + 104, size - 19, 42, 16);
    // Auto button in the top right corner, with the seconds box next to it
    ~sc[\autoButton].bounds = Rect(size + 20, 20, 80, 30);
    ~sc[\autoBox].bounds = Rect(size + 104, 20, 42, 30);
    // Fade button and its seconds box below them
    ~sc[\fadeButton].bounds = Rect(size + 20, 60, 80, 30);
    ~sc[\fadeBox].bounds = Rect(size + 104, 60, 42, 30);
    // Performers box below them
    ~sc[\playerLabel].bounds = Rect(size + 20, 100, 80, 30);
    ~sc[\playerBox].bounds = Rect(size + 104, 100, 42, 30);
    ~sc[\uv].refresh;
};

~sc[\initializeWindow] = {
    var win;
    var sc = ~sc; // the settings this window belongs to

    // Close a previous SColor window if one is open. Other windows are left alone.
    if(~scolorWindow.notNil and: { ~scolorWindow.isClosed.not }) { ~scolorWindow.close };

    ~sc[\numPerformers] = ~sc[\numPerformers].asInteger.clip(1, ~sc[\maxPerformers]);
    ~sc[\boxStates] = List.fill(~sc[\numPerformers], { Color.clear });
    ~sc[\lastTutti] = nil;
    ~sc[\fadeOn] = false;
    ~sc[\log] = List.new;
    ~sc[\startTime] = Main.elapsedTime;

    // Resizable: drag the window edges and the grid follows
    win = Window("SColor", Rect(100, 100, ~sc[\gridSize] + 150, ~sc[\gridSize]), resizable: true);
    ~sc[\win] = win;
    ~scolorWindow = win;

    ~sc[\uv] = UserView(win, Rect(0, 0, ~sc[\gridSize], ~sc[\gridSize]))
        .background_(~sc[\background])
        .drawFunc_({ ~sc[\drawGrid].value })
        .keyDownAction_(~sc[\keyAction]);

    ~sc[\createButtons].value(win);
    ~sc[\createPerformerBox].value(win);
    win.view.keyDownAction = ~sc[\keyAction];
    // 350 high so the Performers box never overlaps the top button
    win.view.minSize = Size(500, 350);
    win.view.onResize = { ~sc[\layout].value };
    ~sc[\layout].value;

    win.onClose = {
        // When SColor is evaluated again, ~sc already belongs to the new window:
        // switch back to this window's own settings while cleaning up.
        var current = ~sc;
        ~sc = sc;
        ~sc[\stopAuto].value;
        ~sc[\stopFade].value;
        if(~sc[\logToFile] and: { ~sc[\log].notEmpty }) { ~sc[\saveLog].value };
        ~sc = current;
    };

    win.front;
    ~sc[\uv].refresh;
};
)
