// SColor for Max/MSP v2 – the grid, the buttons, the number boxes and all the logic.
// Used by the jsui object in SColor.maxpat. Keep this file next to SColor.maxpat.
// Works like SColor v2 for SuperCollider.
// SPDX-License-Identifier: GPL-3.0-or-later
// © 2025 Angelos Thomas Karelias

autowatch = 1;
inlets = 1;
outlets = 1;

mgraphics.init();
mgraphics.relative_coords = 0;
mgraphics.autofill = 0;

// ---------- Settings ----------
var numPerformers = 4;      // Number of performers at start (change it live with the Performers box)
var numCols = 0;            // Number of columns: 0 keeps the grid square, or a number (e.g. 2) to fix it

// ---------- Advanced settings ----------
// Change these only if you need to.
var maxPerformers = 36;     // Highest number the Performers box allows
var autoTime = 0;           // Automatic mode: starting value of the seconds box (0 = random time)
var autoMinTime = 45;       // Seconds box at 0: shortest time between changes (seconds)
var autoMaxTime = 120;      // Seconds box at 0: longest time between changes (seconds)
var autoChances = { tutti: 20, silence: 5, random: 25, reverse: 25, skip: 25 }; // Automatic mode: starting chance of each action (%, scaled to add up to 100)
var fadeTime = 2;           // Fade: starting value of its seconds box (whole change, old colour to new)
var logToFile = false;      // true: save the log as a text file when the patch closes
var palette = [[1, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, 1]]; // red, cyan, white
var paletteNames = ["red", "cyan", "white"];
var keys = { t: "tutti", s: "silence", r: "random", e: "reverse", k: "skip", a: "auto", f: "fade",
    "+": "more", "=": "more", "-": "fewer" };  // Keyboard shortcuts (more/fewer = one performer more/less)
var gridBackground = [0.5, 0.5, 0.5, 1];   // grey behind the boxes
var panelBackground = [0.85, 0.85, 0.85, 1];
var lineColor = [0.15, 0.15, 0.15, 1];     // borders and numbers (light black)
var selectColor = [0.65, 0.8, 1, 1];       // number box while you type in it
var panelWidth = 150;

// ---------- State ----------
var actionNames = ["tutti", "silence", "random", "reverse", "skip"];
var states = [];            // one entry per performer: -1 = empty, otherwise a palette index
var lastTutti = -1;
var autoOn = 0;
var autoDue = 0;            // when the next automatic change happens
var fadeOn = 0;
var fading = false;
var fadeFrom = [];          // colours on the screen when the fade started
var fadeStart = 0;
var fadeLength = 0;         // milliseconds
var log = [];
var startTime = now();
var hitAreas = [];          // button and number box rectangles, filled in by paint()
var ticker = new Task(tick, this);  // runs only while Auto or a fade needs it
ticker.interval = 33;
var ticking = false;

numPerformers = clip(Math.floor(numPerformers), 1, maxPerformers);
for (var n0 = 0; n0 < numPerformers; n0++) states.push(-1);

// ---------- Helpers ----------
function now() { return new Date().getTime(); }
function clip(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }
function round1(v) { return Math.round(v * 10) / 10; }
function randInt(n) { return Math.floor(Math.random() * n); }
function choose(arr) { return arr[randInt(arr.length)]; }
// A palette index (or -1 = empty) different from the given one
function chooseOther(state, lowest) {
    var options = [];
    for (var i = lowest; i < palette.length; i++) if (i != state) options.push(i);
    return choose(options);
}
function colorOf(state) { return state < 0 ? [0, 0, 0, 0] : palette[state]; }
function setColor(c) { mgraphics.set_source_rgba(c[0], c[1], c[2], c[3]); }

// ---------- Actions ----------
// Each action gives the new states.
var actions = {
    tutti: function () {
        // Same colour for everyone, never the same as the previous Tutti
        lastTutti = chooseOther(lastTutti, 0);
        return states.map(function () { return lastTutti; });
    },
    silence: function () { return states.map(function () { return -1; }); },
    random: function () { return states.map(function () { return randInt(palette.length + 1) - 1; }); },
    reverse: function () {
        return states.map(function (s) { return s == -1 ? randInt(palette.length) : -1; });
    },
    // Every box moves to a different state (colour or empty)
    skip: function () { return states.map(function (s) { return chooseOther(s, -1); }); }
};

// "when" is the moment the change belongs to (Auto gives its own; by hand it is now)
function perform(name, when) {
    var before = shownColors();
    states = actions[name]();
    if (fadeOn) startFade(before, when === undefined ? now() : when);
    changed(name);
}

// Messages, so other parts of a patch can trigger the actions too
function tutti() { perform("tutti"); }
function silence() { perform("silence"); }
function random() { perform("random"); }
function reverse() { perform("reverse"); }
function skip() { perform("skip"); }

// Redraw, log, and send the new state out of the outlet: state <action> <box 1> <box 2> ...
function changed(name) {
    logAction(name == "performers" ? "performers " + numPerformers : name);
    outlet(0, ["state", name].concat(stateNames()));
    mgraphics.redraw();
}

function stateNames() {
    return states.map(function (s) { return s == -1 ? "empty" : (paletteNames[s] || "color" + (s + 1)); });
}

// Change the number of performers. Boxes that stay keep their state, new boxes start empty.
function performers(n) {
    n = clip(Math.floor(n), 1, maxPerformers);
    if (n == numPerformers) return;
    numPerformers = n;
    states = states.slice(0, n);
    fadeFrom = fadeFrom.slice(0, n);
    while (states.length < n) states.push(-1);
    while (fadeFrom.length < n) fadeFrom.push(colorOf(-1)); // a running fade carries on
    changed("performers");
}

// 0 = automatic (as square as possible), otherwise always that many columns
function columns(n) {
    numCols = Math.max(0, Math.floor(n));
    mgraphics.redraw();
}

// ---------- Fade ----------
// While on, every change (by hand or automatic) is gradual. A box that changes colour fades out
// in the first half of the fade time and the new colour fades in during the second half. A box that
// comes from empty or goes to empty uses the whole time. Boxes that keep their colour stay as they are.

// Colour of one box at a point of the fade (pos: 0 = start, 1 = end)
function blend(from, to, pos) {
    function withAlpha(c, a) { return [c[0], c[1], c[2], a]; }
    if (to[3] == 0) return withAlpha(from, from[3] * (1 - pos));
    if (from[3] == 0) return withAlpha(to, to[3] * pos);
    if (from[0] == to[0] && from[1] == to[1] && from[2] == to[2]) {
        return withAlpha(to, from[3] + (to[3] - from[3]) * pos);
    }
    if (pos < 0.5) return withAlpha(from, from[3] * (1 - pos * 2));
    return withAlpha(to, to[3] * (pos * 2 - 1));
}

// What is on the screen right now: the box states, or the in-between colours during a fade
function shownColors() {
    var pos = fading ? clip((now() - fadeStart) / fadeLength, 0, 1) : 1;
    return states.map(function (s, i) {
        return pos >= 1 ? colorOf(s) : blend(fadeFrom[i], colorOf(s), pos);
    });
}

function startFade(from, when) {
    var seconds = fadeTime;
    // Never longer than the time between automatic changes, so each colour is reached
    if (autoOn && autoTime > 0) seconds = Math.min(seconds, autoTime);
    fading = seconds > 0;
    fadeFrom = from;
    fadeLength = seconds * 1000;
    fadeStart = when;
    updateTicker();
}

function fade(v) {
    fadeOn = v ? 1 : 0;
    if (!fadeOn) fading = false; // the boxes show their final colours
    updateTicker();
    logAction(fadeOn ? "fadeOn" : "fadeOff");
    mgraphics.redraw();
}

function fadetoggle() { fade(!fadeOn); }

// Counts from the next change
function fadetime(seconds) {
    seconds = round1(Math.max(0, seconds));
    if (seconds == fadeTime) return;
    fadeTime = seconds;
    logAction("fadeTime " + seconds);
    mgraphics.redraw();
}

// ---------- Automatic mode ----------
// While on, one of the five actions happens again and again. The seconds box sets the time between changes:
//   above 0: a change every that many seconds
//   0:       a random wait between autoMinTime and autoMaxTime seconds

// Milliseconds to wait before the next automatic change
function autoWait() {
    return 1000 * (autoTime > 0 ? autoTime : autoMinTime + Math.random() * (autoMaxTime - autoMinTime));
}

// Pick the next automatic action by the chances. Gives null (no change) when they are all 0,
// which can only happen if they are all set to 0 in the settings.
function chooseAction() {
    var sum = 0, last = null, i, r;
    for (i = 0; i < actionNames.length; i++) sum += autoChances[actionNames[i]];
    r = Math.random() * sum;
    for (i = 0; i < actionNames.length; i++) {
        var chance = autoChances[actionNames[i]];
        if (chance <= 0) continue;
        last = actionNames[i];
        if (r < chance) return last;
        r -= chance;
    }
    return last;
}

function auto(v) {
    autoOn = v ? 1 : 0;
    autoDue = now() + autoWait();
    updateTicker();
    logAction(autoOn ? "autoOn" : "autoOff");
    mgraphics.redraw();
}

function autotoggle() { auto(!autoOn); }

// If Auto is on, the new time counts from this moment
function autotime(seconds) {
    seconds = round1(Math.max(0, seconds));
    if (seconds == autoTime) return;
    autoTime = seconds;
    autoDue = now() + autoWait();
    logAction("autoTime " + seconds);
    mgraphics.redraw();
}

function automin(s) { autoMinTime = Math.max(1, s); autoMaxTime = Math.max(autoMinTime, autoMaxTime); }
function automax(s) { autoMaxTime = Math.max(autoMinTime, s); }

// chance <action> <percent>. Takes effect from the next automatic change.
// The five chances always add up to 100: the other four share the rest in proportion to their
// values, or equally if they are all 0. The exact values are kept; the boxes show one decimal.
// "base" is the set of chances to work from (a drag gives the ones it started with).
function chance(name, percent, base) {
    if (actionNames.indexOf(name) < 0) return;
    percent = round1(clip(percent, 0, 100));
    if (percent == round1(autoChances[name])) return;
    autoChances = shareChances(name, percent, base || autoChances);
    logAction("chance " + actionNames.map(function (n) { return n + " " + round1(autoChances[n]); }).join(", "));
    mgraphics.redraw();
}

function shareChances(name, percent, from) {
    var others = 0, result = {};
    actionNames.forEach(function (n) { if (n != name) others += from[n]; });
    actionNames.forEach(function (n) {
        if (n == name) result[n] = percent;
        else result[n] = (100 - percent) * (others > 0 ? from[n] / others : 1 / (actionNames.length - 1));
    });
    return result;
}

// Starting values that do not add up to 100 are scaled to fit
function normalizeChances() {
    var sum = 0;
    actionNames.forEach(function (n) { sum += autoChances[n]; });
    if (sum > 0) actionNames.forEach(function (n) { autoChances[n] *= 100 / sum; });
}
normalizeChances();

// ---------- Timer ----------
function updateTicker() {
    var needed = autoOn || fading;
    if (needed && !ticking) { ticking = true; ticker.repeat(); }
    if (!needed && ticking) { ticking = false; ticker.cancel(); }
}

function tick() {
    var t = now();
    if (autoOn && t >= autoDue) {
        var due = autoDue;
        var name = chooseAction();
        autoDue = due + autoWait();
        // After a long pause (e.g. the computer slept) go on from now instead of catching up
        if (autoDue <= t) { due = t; autoDue = t + autoWait(); }
        if (name) perform(name, due);
    }
    if (fading) {
        if (t - fadeStart >= fadeLength) fading = false;
        mgraphics.redraw();
    }
    updateTicker();
}

// ---------- Log ----------
function pad(n) { return (n < 10 ? "0" : "") + n; }

function logAction(name) {
    var d = new Date();
    log.push(pad(d.getHours()) + ":" + pad(d.getMinutes()) + ":" + pad(d.getSeconds()) +
        " (+" + ((now() - startTime) / 1000).toFixed(2) + " s)  " + name + ": " + stateNames().join(" "));
}

// Save the log as a text file next to the patch, or at the given path
function savelog(path) {
    var d = new Date();
    if (!path) {
        path = this.patcher.filepath.replace(/[^\/]*$/, "") + "SColor log " + d.getFullYear() + "-" +
            pad(d.getMonth() + 1) + "-" + pad(d.getDate()) + " " +
            pad(d.getHours()) + "." + pad(d.getMinutes()) + "." + pad(d.getSeconds()) + ".txt";
    }
    var f = new File(path, "write", "TEXT");
    if (!f.isopen) { error("SColor: could not save the log to " + path + "\n"); return; }
    f.eof = 0;
    for (var i = 0; i < log.length; i++) f.writeline(log[i]);
    f.close();
}

// ---------- Number boxes ----------
// Click a box and type a number, then press Return. Or drag up/down on it, or use the arrow keys.
var fields = {
    autotime: { get: function () { return autoTime; }, set: autotime },
    fadetime: { get: function () { return fadeTime; }, set: fadetime },
    performers: { get: function () { return numPerformers; }, set: performers }
};
actionNames.forEach(function (name) {
    fields["chance " + name] = {
        get: function () { return round1(autoChances[name]); },
        set: function (v) { chance(name, v, dragging && dragging.chances); }
    };
});
var editing = null;         // name of the box you are typing in
var typed = "";
var dragging = null;        // { field, y, value, steps, chances } while the mouse is down on a box

function endEdit(keep) {
    var value = parseFloat(typed);
    var name = editing;
    editing = null;
    typed = "";
    if (keep && name && !isNaN(value)) fields[name].set(value);
    mgraphics.redraw();
}

function step(name, amount) { fields[name].set(fields[name].get() + amount); }

// ---------- Keyboard ----------
// From the key object: character, modifier keys, platform-independent key code
function keypress(character, modifiers, code) {
    if (modifiers & (256 | 4096)) return; // Cmd and Ctrl belong to Max
    var c = String.fromCharCode(character).toLowerCase();
    if (editing) {
        if (code == -4 || character == 13 || character == 3) endEdit(true);        // Return, Enter
        else if (code == -3 || character == 27) endEdit(false);                    // Esc
        else if (code == -7 || code == -6 || character == 8 || character == 127) typed = typed.slice(0, -1);
        else if (code == -9 || code == -10) {                                      // Up, Down
            var name = editing;
            endEdit(true);
            step(name, code == -9 ? 1 : -1);
            editing = name;
        }
        else if (/[0-9.]/.test(c) && typed.length < 5) typed += c;
        mgraphics.redraw();
        return;
    }
    if (keys.hasOwnProperty(c)) press(keys[c]);
}

function press(name) {
    if (name == "auto") autotoggle();
    else if (name == "fade") fadetoggle();
    else if (name == "more") performers(numPerformers + 1);
    else if (name == "fewer") performers(numPerformers - 1);
    else perform(name);
}

// ---------- Drawing ----------
function centeredText(str, x, y, w, h, fontSize) {
    mgraphics.set_font_size(fontSize);
    var m = mgraphics.text_measure(str);
    mgraphics.move_to(x + (w - m[0]) / 2, y + h / 2 + fontSize * 0.35);
    mgraphics.show_text(str);
}

function drawButton(label, rect, fill, textColor) {
    setColor(fill);
    mgraphics.rectangle(rect[0], rect[1], rect[2], rect[3]);
    mgraphics.fill();
    setColor(lineColor);
    mgraphics.set_line_width(1);
    mgraphics.rectangle(rect[0] + 0.5, rect[1] + 0.5, rect[2] - 1, rect[3] - 1);
    mgraphics.stroke();
    setColor(textColor);
    centeredText(label, rect[0], rect[1], rect[2], rect[3], 13);
}

function addButton(name, label, x, y, fill, textColor) {
    var rect = [x, y, 80, 30];
    drawButton(label, rect, fill, textColor);
    hitAreas.push({ button: name, rect: rect });
}

function addField(name, x, y) {
    var rect = [x, y, 42, 30];
    var active = editing == name;
    var text = active && typed != "" ? typed : String(fields[name].get());
    drawButton(text, rect, active ? selectColor : [1, 1, 1, 1], [0, 0, 0, 1]);
    hitAreas.push({ field: name, rect: rect });
}

function paint() {
    var w = mgraphics.size[0];
    var h = mgraphics.size[1];
    var side = Math.max(100, Math.min(w - panelWidth, h));   // square grid area
    var cols = numCols > 0 ? numCols : Math.ceil(Math.sqrt(numPerformers));
    var rows = Math.ceil(numPerformers / cols);
    var size = Math.min(side / cols, side / rows);
    var fontSize = Math.min(size / 3, 20);
    var colors = shownColors();
    var black = [0, 0, 0, 1], white = [1, 1, 1, 1], red = [1, 0, 0, 1];
    var i, k;

    // Backgrounds
    setColor(panelBackground);
    mgraphics.rectangle(0, 0, w, h);
    mgraphics.fill();
    setColor(gridBackground);
    mgraphics.rectangle(0, 0, side, side);
    mgraphics.fill();

    // Boxes
    mgraphics.select_font_face("Arial", "normal", "bold");
    for (i = 0; i < numPerformers; i++) {
        var x = (i % cols) * size;
        var y = Math.floor(i / cols) * size;
        if (colors[i][3] > 0) {
            setColor(colors[i]);
            mgraphics.rectangle(x, y, size, size);
            mgraphics.fill();
        }
        setColor(lineColor);
        mgraphics.set_line_width(1);
        mgraphics.rectangle(x + 0.5, y + 0.5, size - 1, size - 1);
        mgraphics.stroke();
        centeredText(String(i + 1), x, y, size, size, fontSize);
    }

    // Top: Auto and Fade (white when off, red when on) and Performers, each with its number box
    var left = side + 20, right = side + 104;
    hitAreas = [];
    addButton("auto", "Auto", left, 20, autoOn ? red : white, autoOn ? white : black);
    addField("autotime", right, 20);
    addButton("fade", "Fade", left, 60, fadeOn ? red : white, fadeOn ? white : black);
    addField("fadetime", right, 60);
    setColor(black);
    centeredText("Performers", left, 100, 80, 30, 13);
    addField("performers", right, 100);

    // Bottom: the five actions (Tutti lowest), each with its chance in Auto
    var labels = ["Tutti", "Silence", "Random", "Reverse", "Skip"];
    for (k = 0; k < labels.length; k++) {
        addButton(actionNames[k], labels[k], left, side - 50 - k * 40, black, white);
        addField("chance " + actionNames[k], right, side - 50 - k * 40);
    }
    setColor(black);
    centeredText("%", right, side - 19, 42, 16, 12);
}

// ---------- Mouse ----------
function onclick(x, y) {
    var hit = null;
    for (var i = 0; i < hitAreas.length; i++) {
        var r = hitAreas[i].rect;
        if (x >= r[0] && x <= r[0] + r[2] && y >= r[1] && y <= r[1] + r[3]) hit = hitAreas[i];
    }
    if (editing) endEdit(true); // clicking anywhere keeps the number you typed
    dragging = null;
    if (!hit) return;
    if (hit.button) { press(hit.button); return; }
    editing = hit.field;
    dragging = { field: hit.field, y: y, value: fields[hit.field].get(), steps: 0, chances: autoChances };
    mgraphics.redraw();
}

function ondrag(x, y, button) {
    if (!dragging) return;
    var steps = Math.round((dragging.y - y) / 5); // 5 pixels = one step
    if (steps != dragging.steps) {
        dragging.steps = steps;
        editing = null; // dragging, not typing
        fields[dragging.field].set(dragging.value + steps);
    }
    if (!button) dragging = null;
}

function onresize(w, h) { mgraphics.redraw(); }

function notifydeleted() {
    ticker.cancel();
    if (logToFile && log.length > 0) savelog();
}
