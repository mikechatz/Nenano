// Byzantine Notation for MuseScore Studio 4.6+ — 0.1.5.gpt (candidate 1.0.2)
// Licence: GPL-3.0-only. Tables and font from Neanes (https://github.com/neanes/neanes, GPL-3.0-only).
//
// One live connection between the staff and the Byzantine text, no modes:
//  - the staff (voice 1) holds pitch and rhythm; each character's neume is kept in the score as a lyric above
//    its first note (Neanes font), so your spelling travels with the notes through edits, copy and undo;
//  - the plugin follows the score as you work: when the notes of a Byzantine staff change it brings its neumes,
//    its 72-moria accidentals and (Byzantine only) the hidden staff up to date, as one undo step;
//  - the buttons of this window change the text and write the staff at once;
//  - clicking a note or a neume in the score selects its character here, and the other way round.
// MuseScore's time signatures and barlines are never changed; Byzantine barline glyphs are separate score text.
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import QtQuick.Window 2.15
import MuseScore 3.0
import "engine.js" as Engine

MuseScore {
    id: plugin
    title: "Nenano"
    description: "Nenano 1.0.2 (build 0.1.5.gpt): Byzantine neumes and staff notation kept in step, live, in both directions."
    version: "1.0"
    thumbnailName: "nenano.png"
    categoryCode: "composing-arranging-tools"
    pluginType: "dialog"
    requiresScore: true
    width: 980
    height: 600

    // The window: MuseScore makes a plugin's window as large as the plugin and fixes that size. The plugin frees it
    // (larger or smaller), remembers it, and lays its contents out in the window; its own size stays 980 × 600, so
    // MuseScore has no reason to fix the window again.
    property bool followWindow: true
    property var hostWin: null
    property bool sizeRestored: false
    property int winSettle: 0
    readonly property int paneW: (followWindow && hostWin && hostWin.width > 0) ? hostWin.width : width
    readonly property int paneH: (followWindow && hostWin && hostWin.height > 0) ? hostWin.height : height
    readonly property int minW: 480
    readonly property int minH: 400
    function freeWindow() {
        if (!followWindow) return;
        var w = theWindow();
        if (!w) return;
        if (hostWin !== w) hostWin = w;
        try {
            if (w.maximumWidth < 16777215 || w.maximumHeight < 16777215 || w.minimumWidth !== minW || w.minimumHeight !== minH) {
                w.minimumWidth = minW; w.minimumHeight = minH;
                w.maximumWidth = 16777215; w.maximumHeight = 16777215;
            }
            // the size you left it at: given again while MuseScore settles the new window (it may set its own size
            // more than once), and only then is a new size remembered
            if (!sizeRestored && w.visible) {
                if (cfg.winW && cfg.winH) {
                    var sw = 4000, sh = 3000;
                    try { sw = plugin.Screen.desktopAvailableWidth - 40; sh = plugin.Screen.desktopAvailableHeight - 60; } catch (es) {}
                    var ww = Math.max(minW, Math.min(cfg.winW, sw)), wh = Math.max(minH, Math.min(cfg.winH, sh));
                    if (w.width !== ww) w.width = ww;
                    if (w.height !== wh) w.height = wh;
                }
                if (++winSettle >= 8) sizeRestored = true;
            }
        } catch (e) { crumb("window: " + errText(e)); }
    }
    function saveWinSize() {
        if (!hostWin || !sizeRestored) return;
        var w = hostWin.width, h = hostWin.height;
        if (w < minW || h < minH || (cfg.winW === w && cfg.winH === h)) return;
        var c = {};
        for (var k in cfg) c[k] = cfg[k];
        c.winW = w; c.winH = h;
        cfg = c;
        savePrefs();
    }
    Connections {
        target: plugin.hostWin
        ignoreUnknownSignals: true
        function onWidthChanged() { winSave.restart(); }
        function onHeightChanged() { winSave.restart(); }
    }
    Timer { id: winSave; interval: 800; repeat: false; onTriggered: plugin.saveWinSize() }
    Timer { id: winFree; interval: 200; repeat: true; running: false; property int n: 0; onTriggered: { plugin.freeWindow(); if (++n >= 25) running = false; } }

    property var cfg: defaults()
    property var scfg: ({ format: "byz-score/1", staves: {} })   // per track ("staffIdx:voice"): { show: "with"|"only", templateId, startTick }
    property string act: ""                                      // the active Byzantine track ("staffIdx:voice") shown in this window
    property bool playing: false                                 // started with Space in this window
    property var view: null                                      // { mk, merged, result, read }
    property var chips: []
    property int sel: -2                                         // index into view.merged; -1 = ἦχος; -2 = end of the text
    property int selTo: -3                                       // the other end of a selection of several characters (-3: none)
    property int caretTick: -1                                   // the selected beat when no character sits on it (after the last one, or a beat the text does not start a character on); -1 = none
    property bool joinMode: false                                // the palette joins its character to the selected one (ὑφέν)
    property var palMore: ({})                                   // palettes with "More" open (this session)
    property var palEdit: ({})                                   // palettes being edited (this session)
    property string palSearch: ""
    property var st: ({})                                        // per track: { lastSig, writeHistory, autoAcc, deletedAcc, lastItemsMap, hadStartMartyria, suppressedStart, accBroken }
    property string lastPlaceKey: ""
    property string windowPlaceKey: ""                           // the place this window itself selected in the score
    property var staffRows: []
    property int nstavesSeen: -1
    property bool showAllVoices: false
    property string scoreKey: ""
    property string lastScoreMeta: ""
    property string lastPrefsRaw: ""
    property string instanceId: ""
    property string duplicateTarget: ""
    property int duplicateWaitTicks: 0
    property bool startupFinished: false
    property double undoUntil: 0                                 // timestamp protecting all tracks right after an undo/redo signal
    property bool busy: false
    property bool cmdOpen: false
    property bool whiteStateDirty: false
    property bool stateSignal: false                             // MuseScore tells us about undo/redo
    property bool undoPending: false
    property bool fontInstalled: false
    property string fontSource: ""
    property string status: ""
    property string detail: ""
    property var fthoraAsk: null                                 // a φθορά suggested from the staff: { staff, s, text }
    property string lastPlaceTrack: ""
    property var paUndo: null                                    // the last change of Πα: { pre, post, old, now } (undo/redo follow it)
    property alias tabIndex: tabs.currentIndex
    readonly property string versionText: "1.0.2"                // release candidate; the build is buildText
    readonly property string buildText: "0.1.5.gpt"

    // ---- language: English (default), Greek (grc) or a table in lang.js (Romanian, …)
    function loc(en, grc) { return Engine.tx(en, grc, cfg.lang); }              // English, Greek, or a table in lang.js
    // ---- colours: MuseScore's theme (ui.theme, MuseScore 4) unless light or dark is chosen in the settings
    readonly property bool hasMsTheme: typeof ui !== "undefined" && ui !== null && ui.theme !== undefined && ui.theme !== null
    readonly property bool dark: cfg.theme === "dark" || (cfg.theme !== "light" && hasMsTheme && !!ui.theme.isDark)
    function themed(name, light, darkc) {
        if (cfg.theme !== "light" && cfg.theme !== "dark" && hasMsTheme) { var v = ui.theme[name]; if (v !== undefined && v !== null) return v; }
        return dark ? darkc : light;
    }
    property color cBg: themed("backgroundPrimaryColor", "#f5f5f6", "#2d2d30")
    property color cPanel: themed("backgroundSecondaryColor", "#e8ebee", "#38383c")
    property color cField: themed("textFieldColor", "#ffffff", "#242427")
    property color cText: themed("fontPrimaryColor", "#111132", "#ebebeb")
    property color cStroke: themed("strokeColor", "#c6cbd1", "#4c4c50")
    property color cAccent: themed("accentColor", "#3b8fe0", "#2093fe")
    property color cButton: themed("buttonColor", "#d6dbe1", "#59595c")
    property color cDim: Qt.rgba(cText.r, cText.g, cText.b, 0.65)
    property color cSel: Qt.tint(cField, Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.38))
    property color cModeChip: Qt.tint(cField, Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.12))
    property color cMartChip: Qt.tint(cField, Qt.rgba(0.23, 0.6, 0.23, 0.16))
    property color cPitch: Qt.tint(cText, Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.55))
    property color cBad: dark ? "#ff6b6b" : "#d01c1c"
    // the fills of the main action buttons (white text on them, in both themes)
    property color cMartFill: dark ? "#2e7d3a" : "#2b7a37"
    property color cSnapFill: Qt.darker(cAccent, 1.3)
    property color cDeleteFill: dark ? "#b83232" : "#c62828"
    function whatName(w) {
        var W = { "neume": ["Character", "Χαρακτήρ"], "time sign": ["Time sign", "Σημεῖον χρόνου"], "accidental": ["Accidental", "Ὕφεσις ἢ δίεσις"],
                  "mark": ["Expression", "Σημεῖον ποιότητος"], "barline": ["Barline", "Διαστολή"], "martyria": ["Martyria", "Μαρτυρία"], "delete": ["Delete", "Ἀφαίρεσις"], "example": ["Example", "Παράδειγμα"],
                  "snap": ["Snap to scale", "Προσαρμογὴ εἰς τὴν κλίμακα"], "phthora": ["Phthora", "Φθορά"],
                  "phthora (automatic)": ["Phthora (suggested, written at once)", "Φθορὰ (προταθεῖσα, εὐθὺς γραφεῖσα)"],
                  "phthora (try)": ["Phthora (tried)", "Φθορὰ (δοκιμή)"], "phthora (back)": ["Phthora tried, taken back", "Φθορὰ δοκιμασθεῖσα, ἀναιρεθεῖσα"],
                  "suggestions": ["Suggestions in this score", "Προτάσεις ἐν τῷ ἔργῳ τούτῳ"], "tempo": ["Tempo (ison = …)", "Χρόνος (ἴσον = …)"] };
        return W[w] ? loc(W[w][0], W[w][1]) : w;
    }
    function cmdName(en, grc) { return loc("Byzantine: " + en, "Παρασημαντική· " + grc); }
    function movedError(text) { var e = new Error(text); e.moved = true; return e; }

    // ================================================================== small helpers
    function crumb(msg) { console.warn("[BYZ] " + msg); }
    function errText(e) { return (e && e.message) ? e.message : String(e); }
    function say(stt, name, info) {
        var tag = stt === true ? "PASS  " : (stt === false ? "FAIL  " : "INFO  ");
        var line = tag + name + (info !== undefined && info !== "" ? "  —  " + info : "");
        logArea.append(line);
        crumb("report: " + line);
    }
    function pluginDir() {
        var u = String(Qt.resolvedUrl("."));
        return Qt.platform.os === "windows" ? u.replace("file:///", "") : u.replace("file://", "");
    }
    function begin(name) { curScore.startCmd(name); cmdOpen = true; }
    function commit() { if (whiteStateDirty) { whiteStateDirty = false; saveScoreCfg(scfgCopy()); } cmdOpen = false; curScore.endCmd(); }
    function safeEnd(rollback) { if (!cmdOpen) return; if (rollback) whiteStateDirty = false; else if (whiteStateDirty) { whiteStateDirty = false; saveScoreCfg(scfgCopy()); } cmdOpen = false; try { curScore.endCmd(!!rollback); } catch (e) {} if (rollback) loadScoreCfg(); }
    function trackKey(staffIdx, voice) { return String(staffIdx) + ":" + (voice || 0); }
    function normKey(k) {
        if (k === undefined || k === null || k === "" || k === -1) return "";
        var s = String(k);
        return s.indexOf(":") >= 0 ? s : (s + ":0");
    }
    function parseTrack(k) {
        var s = normKey(k);
        if (!s) return { staffIdx: -1, voice: 0 };
        var p = s.split(":");
        return { staffIdx: parseInt(p[0], 10), voice: parseInt(p[1], 10) || 0 };
    }
    function trackIdx(k) { var t = parseTrack(k); return t.staffIdx * 4 + t.voice; }
    function isTrackEl(el, k) {
        if (!el) return false;
        var t = parseTrack(k);
        if (el.track !== undefined && el.track !== null) return el.track === t.staffIdx * 4 + t.voice;
        return el.staffIdx === t.staffIdx;
    }
    function staffHasOnly(staffIdx) {
        for (var k in scfg.staves) if (parseTrack(k).staffIdx === staffIdx && scfg.staves[k].show === "only") return true;
        return false;
    }
    function voiceUsed(staffIdx, voice) {
        try {
            var c = curScore.newCursor();
            c.staffIdx = staffIdx; c.voice = voice; c.rewind(0);
            var guard = 0;
            while (c.segment && guard < 2000) {
                if (c.element && c.element.type === Element.CHORD) return true;
                c.next(); guard++;
            }
        } catch (e) {}
        return false;
    }
    function cursorAt(k, tick) {
        var t = parseTrack(k);
        var c = curScore.newCursor();
        c.staffIdx = t.staffIdx;
        c.voice = t.voice;
        c.rewindToTick(tick);
        return c;
    }
    function beatTicks() { return Math.round(division * 4 / 4); }
    // 0.0.13.cla: the beat in ticks at a tick of the active text (after the tempo indication before it)
    function beatTicksAt(t) {
        var r = view && view.read ? view.read : null;
        if (!r) return beatTicks();
        var u = tempoBase(r), tl = r.tempi || [];
        for (var q = 0; q < tl.length; q++) if (tl[q].tick > r.t0 && tl[q].tick <= t) u = tl[q].unit;
        return unitTicks(u);
    }
    function tempoBase(read) { var t = (read.tempi || []).filter(function (x) { return x.tick === read.t0; }); return t.length ? t[0].unit : 4; }
    // ---------------------------------------------------------------- 0.0.13.cla: tempo indications (ἴσον = …)
    // A tempo indication says which staff value one beat of the Byzantine text is, from the character it stands before
    // on (the first one: the whole text). It is a staff text of ours, shown or hidden (Time tab), so undo and redo
    // move it with the notes. unit: as the beat unit setting (2 minim, 4 crotchet, 8 quaver, 16 semiquaver; dotted
    // values are 4/3, 8/3, 16/3).
    readonly property var tempoUnits: [
        { unit: 2, sym: "metNoteHalfUp", dot: false, label: "𝅗𝅥" }, { unit: 4 / 3, sym: "metNoteHalfUp", dot: true, label: "𝅗𝅥." },
        { unit: 4, sym: "metNoteQuarterUp", dot: false, label: "♩" }, { unit: 8 / 3, sym: "metNoteQuarterUp", dot: true, label: "♩." },
        { unit: 8, sym: "metNote8thUp", dot: false, label: "♪" }, { unit: 16 / 3, sym: "metNote8thUp", dot: true, label: "♪." },
        { unit: 16, sym: "metNote16thUp", dot: false, label: "𝅘𝅥𝅯" }]
    function tempoOf(unit) { for (var q = 0; q < tempoUnits.length; q++) if (Math.abs(tempoUnits[q].unit - unit) < 1e-6) return tempoUnits[q]; return tempoUnits[2]; }
    function tempoXml(unit) {
        var t = tempoOf(unit);
        return neanesXml(Engine.glyphOf("QuantitativeNeume", "Ison"), Math.round(cfg.neumeSize * 0.8)) + '<font face="Edwin"/> = <sym>' + t.sym + '</sym>' + (t.dot ? "<sym>metAugmentationDot</sym>" : "");
    }
    function tempoText(t) { return t.indexOf('face="Neanes') >= 0 && t.indexOf("<sym>met") >= 0; }
    function isTempo(el) { try { return tempoText(String(el.text)); } catch (e) { return false; } }
    function tempoUnitOf(t) {
        var dot = t.indexOf("metAugmentationDot") >= 0;
        for (var q = 0; q < tempoUnits.length; q++) if (t.indexOf("<sym>" + tempoUnits[q].sym + "</sym>") >= 0 && tempoUnits[q].dot === dot) return tempoUnits[q].unit;
        return 4;
    }
    function tempoLabel(unit) { return tempoOf(unit).label; }
    // the beat in ticks for a unit (the base when none)
    function unitTicks(u) { return Math.round(division * 4 / (u || 4)); }
    // the unit in effect at element index q of els (the base unit when no indication before it)
    function unitAtIdx(els, q) { var u = baseUnit(); for (var k = 0; k <= q && k < els.length; k++) if (els[k].elementType === "Tempo") u = els[k].unit; return u; }
    function baseUnit() {
        var m = view && view.merged ? view.merged : [];
        for (var k = 0; k < m.length; k++) { if (m[k].elementType === "Tempo" && m[k].base) return m[k].unit; if (m[k].elementType === "Note") break; }
        return 4;
    }
    // note number → unit, for writePlan
    function unitByN(els) {
        var out = {}, n = 0, u = 4;
        for (var k = 0; k < els.length; k++) {
            if (els[k].elementType === "Tempo") u = els[k].unit;
            else if (els[k].elementType === "Note") { n++; out[n] = u; }
        }
        return out;
    }
    function baseOf(els) { for (var k = 0; k < els.length; k++) { if (els[k].elementType === "Tempo") return els[k].unit; if (els[k].elementType === "Note") break; } return 4; }
    // write the tempo indications of els (after the notes are written): at the head of the character each stands before
    function placeTempi(i, els, heads, t0, T0) {
        var c = cursorAt(i, T0), guard = 0, old = [];
        while (c.segment && guard < 50000) {
            try { var an = c.segment.annotations; for (var k = 0; k < an.length; k++) if (an[k].type === Element.STAFF_TEXT && isTrackEl(an[k], i) && isTempo(an[k])) old.push(an[k]); } catch (e) {}
            c.next(); guard++;
        }
        for (var q = 0; q < old.length; q++) removeElement(old[q]);
        var nn = 0;
        for (var j = 0; j < els.length; j++) {
            var e = els[j];
            if (e.elementType === "Note") { nn++; continue; }
            if (e.elementType !== "Tempo") continue;
            var at = e.base ? t0 : (heads[nn + 1] !== undefined ? heads[nn + 1] : (e._staffTick !== undefined ? e._staffTick : null));
            if (!e.base && e._free && e._staffTick !== undefined) at = e._staffTick;      // 0.0.13.1.cla: it stays on its own beat
            if (at === null || at < T0) continue;
            var cc = cursorAt(i, at);
            if (cc.tick !== at || !cc.segment) continue;
            var tx = newElement(Element.STAFF_TEXT);
            tx.text = tempoXml(e.unit);
            cc.add(tx);
            try { tx.visible = cfg.showTempo !== false; if (isOnly(i)) tx.autoplace = false; tx.offsetY = -(cfg.raise || 1.5) - 1.5; } catch (ev) {}
        }
    }
    function tieGlyph() { return cfg.tieGlyph === "YfenAbove" ? "YfenAbove" : "YfenBelow"; }      // 0.0.13.1.cla: the ὑφέν of a tie
    function dopts() { return { tieGlyph: tieGlyph(), dottedGorgon: cfg.dottedGorgon, accidentalMoria: cfg.accidentalMoria, paMidi: cfg.paMidi, paTpc: cfg.paTpc, zoAttraction: zoOpts(), marksFollowStaff: !!cfg.articulations }; }
    function popts() { return { paMidi: cfg.paMidi, paTpc: cfg.paTpc, microtones: true }; }
    function sizesFor(i) { return { neume: isOnly(i) ? cfg.neumeSizeOnly : cfg.neumeSize, martyria: cfg.martyriaSize }; }
    function zoOpts() { return { reach: cfg.zoReach, moria: cfg.zoMoria, keMoria: cfg.keMoria === undefined ? -2 : cfg.keMoria, elxeis: cfg.echosElxeis !== false, on: elxOn() }; }
    // 0.0.13.1.cla: one tick-box for each ἕλξις (Settings tab); all off but Ζω
    function elxOn() { var l = Engine.elxeisList(), o = {}; for (var i = 0; i < l.length; i++) { var v = cfg["elx_" + l[i].id]; o[l[i].id] = v === undefined ? l[i].on : !!v; } return o; }
    function defaults() {
        return {
            paMidi: 62, paTpc: 16, microtones: true, accStyle: "gould", dottedGorgon: "chrysanthos",
            petastiRead: "beat", articulations: false, slurs: false, autoWindow: true, echosKeepsNeumes: true,
            paletteInserts: true, keysToScore: true, paletteNoteInput: true, v0091: true, v01002: true, palette: null, palOpen: null, zoReach: "belowDi", zoMoria: -4, keMoria: -2, echosElxeis: true, showTempo: true, lang: "en", theme: "auto",
            fthoraSuggest: "ask", fthoraBelow: false, winW: 0, winH: 0, autoFillRests: false, optFthorai: false, afterWrite: "text",
            neumeSize: 18, neumeSizeOnly: 22, martyriaSize: 20, baseText: true, onlyLower: 0, raise: 1.5, mkRaise: 3.5, v01206: true, v013: true,
            accidentalMoria: { Flat_2_Right: -2, Flat_4_Right: -4, Flat_6_Right: -6, Flat_8_Right: -8,
                               Sharp_2_Left: 2, Sharp_4_Left: 4, Sharp_6_Left: 6, Sharp_8_Left: 8 }
        };
    }
    // a change of a setting: MuseScore's playback is paused first, then every Byzantine track follows it
    function setCfg(key, value) {
        var c = {}, before = cfg[key];
        for (var k in cfg) c[k] = cfg[k];
        c[key] = value;
        cfg = c;
        savePrefs();
        pausePlayback();                                             // any change of a setting stops MuseScore's playback first
        if (key === "lang") { Engine.setLang(value); status = loc("Language: English.", "Γλῶσσα· Ἑλληνική."); }
        if (key === "theme") return;
        if (key === "accStyle") {
            var hadBroken = false;
            for (var sk in st) if (st[sk].accBroken) { st[sk].accBroken = false; hadBroken = true; }
            if (hadBroken) status = loc("Microtonal accidentals: trying again.", "Σημεῖα μορίων· αὖθις πειρώμεθα.");
        }
        var restyle = key === "neumeSize" || key === "neumeSizeOnly" || key === "martyriaSize" || key === "onlyLower" || key === "raise" || key === "mkRaise" || key === "baseText" || key === "optFthorai";
        if (key === "accStyle" && before !== value) accRestyleFrom = before || "";
        try { for (var s in scfg.staves) forceSync(s, restyle); }
        finally { accRestyleFrom = ""; }
    }
    function fileIO() { return Qt.createQmlObject('import FileIO 3.0; FileIO {}', plugin, "fileio"); }
    function loadPrefs() {
        try {
            var f = fileIO();
            f.source = pluginDir() + "byz-settings.json";
            var txt = f.read();
            if (txt && txt.length > 2) {
                lastPrefsRaw = txt;
                var o = JSON.parse(txt), c = defaults();
                for (var k in o) if (c[k] !== undefined) c[k] = o[k];
                if (o.petastiFigure === false && o.petastiRead === undefined) c.petastiRead = "off";     // the 0.0.8 setting
                if (o.onlyLower === 3 && !o.v0091) c.onlyLower = 1.5;                               // 0.0.9 put them too low
                c.v0091 = true;
                if (!o.v01002) c.accStyle = "gould";                                                 // 0.0.10.2: Gould's arrows by default
                c.v01002 = true;
                if (!o.v01206 && o.onlyLower === 1.5) c.onlyLower = 0;                             // 0.0.12.6.cla: five lines again, the text goes up
                c.v01206 = true;
                if (!o.v013 && (o.mkRaise === undefined || o.mkRaise === 3)) c.mkRaise = 3.5;      // 0.0.13.cla: the initial martyria 3.5 spaces up
                c.v013 = true;
                cfg = c;
            }
        } catch (e) { crumb("prefs not read: " + errText(e)); }
    }
    function savePrefs() {
        try { var txt = JSON.stringify(cfg); lastPrefsRaw = txt; var f = fileIO(); f.source = pluginDir() + "byz-settings.json"; f.write(txt); }
        catch (e) { crumb("prefs not written: " + errText(e)); }
    }

    // ================================================================== which staves/voices are Byzantine (kept in the score)
    function loadScoreCfg() {
        scfg = { format: "byz-score/1", staves: {} };
        try {
            var s = curScore.metaTag("byzScore");
            lastScoreMeta = s || "";
            if (s) {
                var o = JSON.parse(s);
                if (o && o.format === "byz-score/1" && o.staves) {
                    var migrated = {};
                    for (var k in o.staves) migrated[normKey(k)] = o.staves[k];
                    o.staves = migrated;
                    scfg = o;
                    return;
                }
            }
            var old = curScore.metaTag("byzLayer");                     // a text from 0.0.3–0.0.5
            if (old) {
                var l = JSON.parse(old);
                if (l && l.anchor && l.elements && l.elements[0]) {
                    var t = templateOf(l.elements[0]);
                    scfg.staves[trackKey(l.anchor.staffIdx, 0)] = { show: "with", templateId: t ? t.id : Engine.modeTemplates()[0].id, startTick: l.anchor.tick };
                }
            }
        } catch (e) { say(false, loc("Byzantine settings in this score could not be read", "Αἱ προαιρέσεις τῆς παρασημαντικῆς ἐν τῷ ἔργῳ τούτῳ οὐκ ἀνεγνώσθησαν"), errText(e)); }
    }
    function saveScoreCfg(o) {            // inside a command
        scfg = o;
        var raw = JSON.stringify(o);
        lastScoreMeta = raw;
        curScore.setMetaTag("byzScore", raw);
    }
    function scfgCopy() { return JSON.parse(JSON.stringify(scfg)); }
    function staffCfg(k) { var nk = normKey(k); return nk ? (scfg.staves[nk] || null) : null; }
    function isByz(k) { return !!staffCfg(k); }
    function isOnly(k) { return isByz(k) && staffCfg(k).show === "only"; }
    function templateOf(mk) {
        var t = (mk && mk.templateId !== undefined) ? Engine.templateById(mk.templateId) : null;
        if (t || !mk) return t;
        var all = Engine.modeTemplates();
        for (var i = 0; i < all.length; i++) if (all[i].mode === mk.mode && all[i].scale === mk.scale && all[i].scaleNote === mk.scaleNote) return all[i];
        return null;
    }
    function modeKeyOf(i) {
        var t = Engine.templateById(staffCfg(i).templateId) || Engine.modeTemplates()[0];
        var k = { elementType: "ModeKey", templateId: t.id, mode: t.mode, scale: t.scale, scaleNote: t.scaleNote, bpm: 120 };
        if (staffCfg(i).pa) k.pa = staffCfg(i).pa;                      // its own base (0.0.10.5)
        if (staffCfg(i).fthora) k.userFthora = staffCfg(i).fthora;      // 0.0.12.6.cla: its φθορά or χρόα
        return k;
    }
    function staffName(k) {
        var t = parseTrack(k), i = t.staffIdx, v = t.voice;
        var base = "Staff " + (i + 1);
        try {
            var s = curScore.staves[i], p = s.part, name = p.longName || p.partName || base;
            var n = p.staves.length;
            if (n > 1) { for (var q = 0; q < n; q++) if (p.staves[q].idx === i) { name += " (" + (q + 1) + ")"; break; } }
            base = name;
        } catch (e) {}
        return (v > 0 || showAllVoices) ? base + " · " + loc("Voice " + (v + 1), "Φωνὴ " + (v + 1)) : base;
    }
    function refreshStaffRows() {
        var rows = [];
        for (var i = 0; i < curScore.nstaves; i++) {
            for (var v = 0; v < 4; v++) {
                var tk = trackKey(i, v), c = staffCfg(tk);
                if (v === 0 || showAllVoices || !!c || voiceUsed(i, v)) {
                    rows.push({ key: tk, idx: i, voice: v, name: staffName(tk), show: c ? c.show : "off" });
                }
            }
        }
        staffRows = rows;
        nstavesSeen = curScore.nstaves;
    }
    function scoreChanged() {             // another score in front: start over with its settings
        scoreKey = curScore ? curScore.scoreName : "";
        st = ({});
        act = ""; view = null; chips = []; sel = -2; lastPlaceKey = ""; windowPlaceKey = "";
        loadScoreCfg();
        refreshStaffRows();
        var first = "";
        for (var s in scfg.staves) { var t = parseTrack(s); if (t.staffIdx >= 0 && t.staffIdx < curScore.nstaves && (!first || s < first)) first = s; }
        var p = selectionPlace();
        if (p && p.key && isByz(p.key)) first = p.key;
        if (first) setActive(first);
        else { status = loc("Tab Instruments: choose which staves read Byzantine notation.", "Ἐν τῷ «Ὄργανα» ἐπίλεξον τίνα πεντάγραμμα τῇ παρασημαντικῇ ἀναγιγνώσκεται."); tabs.currentIndex = 5; }
    }

    // ================================================================== reading a staff
    function isOurs(el) {
        try { var t = String(el.text); return t.indexOf('face="Neanes') >= 0 || t.indexOf("Byzantine Notation") >= 0; } catch (e) { return false; }
    }
    function bare(t) { return Engine.stripTags(t).replace(/\s+/g, ""); }
    // 0.0.12.7.cla: the plugin's own copy of Neanes ("Neanes BN"), which places a φθορά above a κλάσμα, γοργόν or κορωνίς,
    // and the soft chromatic letter above its φθορά; text written with the older "Neanes" is written again with it
    readonly property string fontFace: "Neanes BN"
    function neanesXml(glyphs, size) { return '<font face="' + fontFace + '"/><font size="' + size + '"/>' + glyphs; }
    function accNameOf(v) {
        var keys = Accidental.keys();
        for (var i = 0; i < keys.length; i++) if (Accidental[keys[i]] === v) return keys[i];
        return "";
    }
    function measureList(fromTick) {
        var out = [], m = curScore.firstMeasure;
        while (m) {
            var mt = m.tick.ticks, ml = m.ticks.ticks, nom = ml;
            try { var tn = m.timesigNominal; if (tn && tn.ticks) nom = tn.ticks; } catch (e) {}
            if (mt + ml > fromTick) out.push({ tick: mt, ticks: ml, nominal: nom });
            m = m.nextMeasure;
        }
        return out;
    }
    function elemWhite(e) {
        try {
            if (!e) return false;
            if (e.type === Element.REST) return String(e.color).toLowerCase() === "#ffffff";
            var ns = e.notes;
            if (!ns || !ns.length) return false;
            return String(ns[ns.length - 1].color).toLowerCase() === "#ffffff";
        } catch (err) { return false; }
    }
    function hasRealNotesBefore(items, limitTick) {
        for (var q = 0; q < items.length; q++) if (items[q].tick < limitTick && !items[q].rest) return true;
        return false;
    }
    // voice v of staff i from the start of its text: notes and rests, our neume on each, what is white-painted
    function readStaff(kTrack) {
        var c0 = staffCfg(kTrack), t0 = c0.startTick || 0;
        var items = [], crs = {}, lyr = {}, oldFace = {}, marts = [], fermataTicks = {}, c = cursorAt(kTrack, t0), guard = 0;
        var tenSyms = [SymId.articTenutoAbove, SymId.articTenutoBelow], accSyms = [SymId.articAccentAbove, SymId.articAccentBelow];
        var startMartPresent = false, tempi = [];
        while (c.segment && guard < 50000) {
            var e = c.element;
            try {
                var fa = c.segment.annotations;
                for (var fi = 0; fi < fa.length; fi++) if (fa[fi].type === Element.FERMATA && isTrackEl(fa[fi], kTrack)) fermataTicks[c.tick] = true;
            } catch (ef) {}
            if (c.tick === t0) {
                try {
                    var an0 = c.segment.annotations;
                    for (var a0 = 0; a0 < an0.length; a0++) if (an0[a0].type === Element.STAFF_TEXT && isTrackEl(an0[a0], kTrack) && isOurs(an0[a0])) { if (isTempo(an0[a0])) tempi.push({ tick: c.tick, unit: tempoUnitOf(String(an0[a0].text)) }); else startMartPresent = true; }
                } catch (e0) {}
            }
            if (e && c.tick > t0) {                                // a new initial martyria (staff text) further on
                try {
                    var an = c.segment.annotations;
                    for (var aq = 0; aq < an.length; aq++) if (an[aq].type === Element.STAFF_TEXT && isTrackEl(an[aq], kTrack) && isOurs(an[aq])) { if (isTempo(an[aq])) tempi.push({ tick: c.tick, unit: tempoUnitOf(String(an[aq].text)) }); else marts.push({ tick: c.tick, text: String(an[aq].text) }); }
                } catch (ean) {}
            }
            if (e && c.tick >= t0 && (e.type === Element.CHORD || e.type === Element.REST)) {
                var it = { tick: c.tick, ticks: e.actualDuration.ticks, rest: e.type === Element.REST, vis: e.visible, white: elemWhite(e) };
                crs[c.tick] = true;
                if (!it.rest) {
                    var ns = e.notes, nt = ns[ns.length - 1];               // the top note: Byzantine is one line
                    it.midi = nt.pitch;
                    it.tpc = nt.tpc1;
                    var extra = 0;
                    try { var an2 = accNameOf(nt.accidentalType); if (Engine.ACC_CENTS[an2] !== undefined) { extra = Engine.ACC_CENTS[an2]; it.acc = an2; } } catch (eac) {}
                    it.tuning = nt.tuning + extra;
                    it.tieBack = !!nt.tieBack;
                    it.vis = nt.visible;
                    try {
                        for (var a = 0; a < e.articulations.length; a++) {
                            var sy = e.articulations[a].symbol;
                            if (tenSyms.indexOf(sy) >= 0) it.tenuto = true;
                            if (accSyms.indexOf(sy) >= 0) it.accent = true;
                        }
                    } catch (ea) {}
                }
                try {
                    if (e.tuplet) {
                        var te = e.tuplet.elements[0];
                        it.tupStart = (te.type === Element.CHORD || te.type === Element.REST) ? te.parent.tick : c.tick;
                    }
                } catch (et) {}
                try {
                    for (var l = 0; l < e.lyrics.length; l++) {
                        if (isOurs(e.lyrics[l])) { lyr[c.tick] = Engine.neumeGlyphsOnly(e.lyrics[l].text); it.byz = true; if (String(e.lyrics[l].text).indexOf('face="' + fontFace + '"') < 0) oldFace[c.tick] = true; }
                        else if (!it.lyric) it.lyric = e.lyrics[l].plainText;
                    }
                } catch (el) {}
                items.push(it);
            }
            c.next();
            guard++;
        }
        // detect user-deleted staff accidentals and update lastItemsMap
        var s = stOf(kTrack);
        if (!s.deletedAcc && c0.deletedAcc) { s.deletedAcc = {}; for (var dk in c0.deletedAcc) s.deletedAcc[dk] = c0.deletedAcc[dk]; }
        var curMap = {};
        for (var ii = 0; ii < items.length; ii++) {
            var xit = items[ii];
            if (xit.rest) continue;
            curMap[xit.tick] = { midi: xit.midi, tpc: xit.tpc, acc: xit.acc || "" };
            var prev = s.lastItemsMap ? s.lastItemsMap[xit.tick] : null;
            var auto = s.autoAcc ? s.autoAcc[xit.tick] : null;
            if (prev && prev.acc && !xit.acc && prev.midi === xit.midi && prev.tpc === xit.tpc && auto && auto.midi === xit.midi && auto.tpc === xit.tpc) {
                if (!s.deletedAcc) s.deletedAcc = {};
                s.deletedAcc[xit.tick] = xit.midi + ":" + xit.tpc;
            } else if (s.deletedAcc && s.deletedAcc[xit.tick] && s.deletedAcc[xit.tick] !== xit.midi + ":" + xit.tpc) {
                delete s.deletedAcc[xit.tick];
            }
        }
        if (s.deletedAcc) for (var dt in s.deletedAcc) if (!curMap[dt]) delete s.deletedAcc[dt];
        s.lastItemsMap = curMap;
        // the text ends with its last note, or with a pause written as a character (a rest with its neume);
        // the empty rests after it are not part of it, even when you click one
        var lastNoteEnd = t0;
        for (var k = items.length - 1; k >= 0; k--) {
            if (!items[k].rest) { lastNoteEnd = Math.max(lastNoteEnd, items[k].tick + items[k].ticks); break; }
            if (items[k].byz) {
                var pb = Engine.pauseBeats(Engine.parseNeumeGlyphs(lyr[items[k].tick]).el);
                lastNoteEnd = Math.max(lastNoteEnd, items[k].tick + Math.max(items[k].ticks, Math.round(pb * beatTicks())));
                for (var k2 = k - 1; k2 >= 0; k2--) if (!items[k2].rest) { lastNoteEnd = Math.max(lastNoteEnd, items[k2].tick + items[k2].ticks); break; }
                break;
            }
        }
        var inputEnd = lastNoteEnd;
        var sig = JSON.stringify([items, lyr, fermataTicks, inputEnd, c0, cfg, !!s.accBroken, marts, startMartPresent, tempi]);
        return { i: kTrack, t0: t0, items: items, crs: crs, lyr: lyr, oldFace: oldFace, fermataTicks: fermataTicks, marts: marts, tempi: tempi, startMartPresent: startMartPresent, inputEnd: inputEnd, lastNoteEnd: lastNoteEnd, sig: sig };
    }
    // extra: { tick: φθορά } read as if already written there (a suggestion being accepted)
    function compute(i, read, extra) {
        var mk = modeKeyOf(i), o = dopts();
        var existing = {};
        for (var t in read.lyr) existing[t] = Engine.parseNeumeGlyphs(read.lyr[t]);
        if (extra) for (t in extra) { if (!existing[t]) existing[t] = { el: { elementType: "Note" } }; if (!existing[t].el) existing[t].el = { elementType: "Note" }; existing[t].el.fthora = extra[t]; }
        var changes = echosChanges(i, read);
        var r = Engine.fromStaff(read.items, {
            division: division, beatUnit: tempoBase(read), beatChanges: (read.tempi || []).filter(function (x) { return x.tick > read.t0; }).map(function (x) { return { tick: x.tick, beatUnit: x.unit }; }),
            beatBaseAt: (read.tempi || []).some(function (x) { return x.tick === read.t0; }) ? read.t0 : null,
            paMidi: cfg.paMidi, paTpc: cfg.paTpc, measures: measureList(read.t0),
            inputEnd: read.inputEnd, dottedGorgon: cfg.dottedGorgon, petastiRead: cfg.petastiRead, existing: existing, provisional: provOf(i, read), autoFillRests: !!cfg.autoFillRests, pauses: stOf(i).pauses || {},
            zoAuto: stOf(i).zoAuto || {},
            genus: mk.scale, startNote: mk.scaleNote, templateId: mk.templateId, accidentalMoria: cfg.accidentalMoria, zoAttraction: zoOpts(), tieGlyph: tieGlyph(),
            sections: changes.map(function (x) { return modeKeyFor(x.templateId, x.tick, x.pa, x.fthora); }), pa: mk.pa || null, startFthora: mk.userFthora || null,
            suggest: (cfg.fthoraSuggest === "off" || scfg.suggestOff) ? false : { skip: fthoraSkip(i), max: 1 } });
        var merged = Engine.mergeSpelling(r.elements, existing, mk, o);
        // A fermata entered in staff notation also becomes Koronis on that character.
        for (t in read.fermataTicks) for (var q = 0; q < merged.length; q++) if (merged[q].elementType === "Note" && merged[q]._staff && merged[q]._staff.tick === parseInt(t)) { merged[q].koronis = true; break; }
        // 0.0.12.6.cla: a fermata you deleted from the staff takes its Koronis with it (it is not put back)
        var fseen = stOf(i).ferm || {};
        for (t in fseen) if (!read.fermataTicks[t]) for (var q2 = 0; q2 < merged.length; q2++) if (merged[q2].elementType === "Note" && merged[q2]._staff && merged[q2]._staff.tick === parseInt(t)) { delete merged[q2].koronis; break; }
        return { mk: mk, merged: merged, result: r, read: read, changes: changes };
    }
    // ---- changes of ἦχος inside the text: a new initial martyria (our staff text) at a later note.
    // Where it is comes from the score, so undo and redo move it with the notes; which ἦχος, from the settings
    // (changes: [{ tick, templateId }]), or else from its glyphs and its base.
    function modeKeyFor(templateId, tick, pa, fthora) {
        var t = Engine.templateById(templateId) || Engine.modeTemplates()[0];
        var k = { elementType: "ModeKey", templateId: t.id, mode: t.mode, scale: t.scale, scaleNote: t.scaleNote, bpm: 120 };
        if (tick !== undefined && tick !== null) k.tick = tick;
        if (pa) k.pa = pa;
        if (fthora) k.userFthora = fthora;                              // 0.0.12.6.cla: a φθορά or χρόα on this initial martyria
        return k;
    }
    function changeCopy(x) { var c = { tick: x.tick, templateId: x.templateId }; if (x.pa) c.pa = x.pa; if (x.fthora) c.fthora = x.fthora; return c; }
    function puaOf(t) { return String(t || "").replace(/<[^>]*>/g, "").replace(/[^\uE000-\uF8FF]/g, ""); }
    function echosChanges(i, read) {
        var c0 = staffCfg(i), stored = (c0 && c0.changes) ? c0.changes : [], out = [], used = {}, seenTick = {};
        var marts = read ? read.marts : readStaff(i).marts, all = Engine.modeTemplates();
        for (var q = 0; q < marts.length; q++) {
            var m = marts[q], g = puaOf(m.text), best = -1, bd = 1e12, tid = null;
            if (!g || seenTick[m.tick]) continue;
            for (var k = 0; k < stored.length; k++) {
                if (used[k] || puaOf(Engine.modeKeyGlyphs(stored[k].templateId, { optional: !!cfg.optFthorai, userFthora: stored[k].fthora || null })) !== g) continue;
                var dd = Math.abs(stored[k].tick - m.tick);
                if (dd < bd) { bd = dd; best = k; }
            }
            var pa = null, uf = null;
            if (best >= 0) { used[best] = true; tid = stored[best].templateId; pa = stored[best].pa || null; uf = stored[best].fthora || null; }
            else {                                                      // not in the settings (an undo brought it back)
                var bareText = bare(m.text), pg = Engine.parseModeKeyGlyphs(g);
                if (pg && pg.userFthora) { tid = pg.templateId; uf = pg.userFthora; }
                if (pg && pg.optional) tid = pg.templateId;
                for (k = 0; k < all.length && tid === null; k++) if (puaOf(Engine.modeKeyText(all[k].id)) === g && bare(martyriaStaffText(i, modeKeyFor(all[k].id))) === bareText) tid = all[k].id;
                for (k = 0; k < all.length && tid === null; k++) if (puaOf(Engine.modeKeyText(all[k].id)) === g) tid = all[k].id;
            }
            if (tid === null) continue;
            seenTick[m.tick] = true;
            var oc = { tick: m.tick, templateId: tid };
            if (pa) oc.pa = pa;
            if (uf) oc.fthora = uf;
            out.push(oc);
        }
        out.sort(function (a, b) { return a.tick - b.tick; });
        return out;
    }
    // the section of the text a character is in: 0 before the first change of ἦχος, k after the k-th
    function sectionOfMerged(mi) {
        if (!view) return 0;
        var n = 0;
        for (var q = 0; q <= mi && q < view.merged.length; q++) if (view.merged[q].elementType === "ModeKey") n++;
        return n;
    }
    function sectionMk(sec) {
        if (!view || sec <= 0) return view ? view.mk : null;
        var n = 0;
        for (var q = 0; q < view.merged.length; q++) if (view.merged[q].elementType === "ModeKey" && ++n === sec) return view.merged[q];
        return view.mk;
    }

    // ================================================================== bringing the score up to date
    function displayFor(p, only, style, kTrack) {
        if (!cfg.microtones) return { midi: p.midi, tpc: p.tpc, acc: null, accCents: 0, tuning: 0 };
        var broken = kTrack ? !!stOf(kTrack).accBroken : false;
        return Engine.displayPitch(p, (only || broken) ? "none" : (style || cfg.accStyle));
    }
    property bool snapFixing: false                              // 0.0.11.4: Snap to scale also puts the staff accidentals as the style in Settings writes them
    property string accRestyleFrom: ""                          // the accidental style just left: its notes follow the new one
    // what differs between the score and the text: a list of small jobs, done in one undo step
    function itemKey(it) { return it.tick + (it.rest ? "r" : ":" + it.midi); }
    function plan(i, comp, restyle) {
        var read = comp.read, only = isOnly(i), jobs = [], t, q, sObj = stOf(i), known = sObj.known || {};
        var deletedAcc = sObj.deletedAcc || (staffCfg(i) && staffCfg(i).deletedAcc) || {};
        var mismatchTicks = {};
        for (q = 0; q < comp.merged.length; q++) {
            var mm = comp.merged[q];
            if (mm._mismatch && mm._staff && mm._staff.srcTicks) {
                for (var mj = 0; mj < mm._staff.srcTicks.length; mj++) mismatchTicks[mm._staff.srcTicks[mj]] = true;
            }
        }
        var sn = Engine.scoreNeumes(comp.merged, comp.mk, dopts(), sizesFor(i));
        var inside = {};
        for (q = 0; q < sn.inside.length; q++) inside[sn.inside[q]] = true;
        for (t in read.crs) {
            var ti = parseInt(t);
            if (mismatchTicks[ti] && !restyle) continue;
            var want = (sn.at[t] !== undefined && !inside[t]) ? sn.at[t] : "";
            var have = read.lyr[t];
            if (have === undefined) { if (want !== "") jobs.push({ kind: "neume", tick: ti, glyphs: want }); }
            else if (want === "" || Engine.neumeGlyphsOnly(want) !== have || restyle || (read.oldFace && read.oldFace[t])) jobs.push({ kind: "neume", tick: ti, glyphs: want });
        }
        // Koronis and MuseScore's real fermata are one paired mark. Either can introduce it; when the
        // neume spelling carries Koronis, the staff fermata is kept in sync at the same note.
        var wantedFermatas = {};
        for (q = 0; q < comp.merged.length; q++) {
            var fm = comp.merged[q];
            if (fm.elementType === "Note" && fm._staff && fm.koronis) wantedFermatas[fm._staff.tick] = true;
        }
        // Add missing paired fermatas here. Removing one is handled in the same edit command as the Koronis;
        // unrelated fermatas elsewhere on the staff must never be treated as plugin-owned marks.
        for (t in wantedFermatas) if (!read.fermataTicks[t]) jobs.push({ kind: "fermata", tick: parseInt(t), add: true });
        var targets = Engine.chordTargets(comp.merged, comp.mk, dopts());
        // notes whose letter stays but whose sound the ἕλξις of Ζω changes: the staff note itself is respelled
        var zoJob = {};
        for (q = 0; q < comp.merged.length; q++) {
            var zm = comp.merged[q];
            if (zm._ghost || !(zm._zoRespell || zm._zoStale)) continue;
            var zp = zm._parts || (zm._staff ? [zm._staff.srcTicks] : []);
            for (var zi = 0; zi < zp.length; zi++) for (var zj = 0; zj < zp[zi].length; zj++) zoJob[zp[zi][zj]] = zm._zoRespell ? "respell" : "stale";
        }
        for (q = 0; q < read.items.length; q++) {
            var it = read.items[q];
            if (only && !it.white && (restyle || !known[itemKey(it)])) jobs.push({ kind: "white", tick: it.tick });
            if (it.rest || mismatchTicks[it.tick]) continue;
            var p = targets[it.tick];
            if (!p) continue;
            var dp = displayFor(p, only, null, i);
            var sameLetter = Engine.diaOf(dp.midi, dp.tpc) === Engine.diaOf(it.midi, it.tpc);
            if (!snapFixing && deletedAcc[it.tick] === it.midi + ":" + it.tpc) continue;
            if (accRestyleFrom && !it.tieBack) {                     // written as the old style wrote it: rewrite in the new one
                var odp = displayFor(p, only, accRestyleFrom, i);
                if (odp.midi === it.midi && odp.tpc === it.tpc && (odp.acc || null) === (it.acc || null) && (dp.midi !== it.midi || dp.tpc !== it.tpc || (dp.acc || null) !== (it.acc || null))) {
                    jobs.push({ kind: "pitch", tick: it.tick, p: p, zo: zoJob[it.tick] });
                    continue;
                }
            }
            if (snapFixing && !it.tieBack && (dp.midi !== it.midi || dp.tpc !== it.tpc || (dp.acc || null) !== (it.acc || null) || Math.abs(it.tuning - (dp.tuning + (dp.acc ? dp.accCents : 0))) > 0.05)) {
                jobs.push({ kind: "pitch", tick: it.tick, p: p, zo: zoJob[it.tick] });
                continue;
            }
            // a Ζω seen lowered by its ἕλξις is remembered: if you raise it again by hand, it stays raised
            if (p.attracted && dp.midi === it.midi) { var zs = stOf(i); if (!zs.zoAuto) zs.zoAuto = {}; zs.zoAuto[it.tick] = it.midi; }
            if (zoJob[it.tick] && sameLetter && (dp.midi !== it.midi || dp.tpc !== it.tpc)) {
                jobs.push({ kind: "pitch", tick: it.tick, p: p, zo: zoJob[it.tick] });
            } else if (!it.tieBack && dp.midi === it.midi && dp.tpc === it.tpc) {
                var total = dp.tuning + (dp.acc ? dp.accCents : 0);
                if ((it.acc || null) !== dp.acc || Math.abs(it.tuning - total) > 0.05) jobs.push({ kind: "pitch", tick: it.tick, p: p, zo: zoJob[it.tick] });
            } else {                                                 // your spelling stays; only the cents follow the text
                var cents = cfg.microtones ? (p.midi - it.midi) * 100 + p.cents : 0;
                // a text that is a semitone or more away from the note does not fit it: the note is left alone
                // (it is marked in the window), never tuned to a sound it was not written for
                if (Math.abs(cents) >= 99.5) continue;
                if (it.acc || Math.abs(it.tuning - cents) > 0.05) jobs.push({ kind: "cents", tick: it.tick, cents: cents });
            }
        }
        // the three notes of a πεταστή under one slur (never a σύνδεσμος in the text)
        if (!only) {
            var have = slursOf(i);
            for (q = 0; q < comp.merged.length; q++) {
                var pm = comp.merged[q];
                if (pm._ghost || !pm._parts || pm._parts.length !== 3 || !Engine.isPetasti(pm.quantitativeNeume)) continue;
                var sa = pm._parts[0][0], sc2 = pm._parts[2][0];
                if (!have[sa + ":" + sc2]) jobs.push({ kind: "slur", from: sa, to: sc2 });
            }
        }
        // 0.0.10.2 puts the base under the martyria: a martyria written on one line is rewritten once
        var oneLine = cfg.baseText && !sObj.fmtTried && martyriaOneLine(i, comp);
        if (oneLine) sObj.fmtTried = true;
        if (restyle || oneLine || !martyriaOk(i, comp.mk)) jobs.push({ kind: "martyria" });
        if (comp.changes.length && (restyle || oneLine || !changesOk(i, comp))) jobs.push({ kind: "changes" });
        return jobs;
    }
    // the initial martyria, and after it (if chosen) what the base of the ἦχος sounds as: "Βάσις· Δι = G4"
    function mkGlyphs(mk) { return Engine.modeKeyGlyphs(mk.templateId, { optional: !!cfg.optFthorai, userFthora: mk.userFthora || null }); }
    function martyriaStaffText(i, mk) {
        var t = neanesXml(mkGlyphs(mk), cfg.martyriaSize);
        if (cfg.baseText) t += '\n<font face="FreeSerif"/><font size="7"/><i>' + Engine.baseText(mk, dopts(), cfg.lang) + '</i>';
        return t;
    }
    // Byzantine only: the neumes come down towards the hidden staff line (and go back up with the staff)
    // 0.0.12.6.cla: in both modes the text is raised (Settings, staff spaces), so the martyriai clear the staff lines
    // and, Byzantine only, the white notes don't cover the neumes
    function lowerIfOnly(i, el) {
        var up = cfg.raise === undefined ? 1.5 : cfg.raise;
        try {
            if (isOnly(i)) { el.autoplace = false; el.offsetY = cfg.onlyLower - up; }
            else el.offsetY = -up;
        } catch (e) { crumb("raise: " + errText(e)); }
    }
    function martyriaOneLine(i, comp) {
        var two = /\n|\r|\u2028|\u2029|<br/;
        try {
            var t0 = staffCfg(i).startTick || 0, c = cursorAt(i, t0);
            if (c.tick === t0) {
                var an = c.segment.annotations;
                for (var k = 0; k < an.length; k++) if (an[k].type === Element.STAFF_TEXT && isTrackEl(an[k], i) && isOurs(an[k]) && !isTempo(an[k]) && !two.test(an[k].text)) return true;
            }
            for (var q = 0; q < comp.read.marts.length; q++) if (!two.test(comp.read.marts[q].text)) return true;
        } catch (e) {}
        return false;
    }
    function martyriaOk(i, mk) {
        try {
            var c0 = staffCfg(i), t0 = c0 ? (c0.startTick || 0) : 0, sObj = stOf(i);
            if ((c0 && c0.suppressStart) || sObj.suppressedStart === t0) return true;
            var c = cursorAt(i, t0);
            if (c.tick !== t0) return true;                          // nothing to put it on
            var an = c.segment.annotations, want = bare(martyriaStaffText(i, mk)), found = 0, ok = false;
            for (var k = 0; k < an.length; k++) {
                if (an[k].type === Element.STAFF_TEXT && isTrackEl(an[k], i) && isOurs(an[k]) && !isTempo(an[k])) { found++; ok = bare(an[k].text) === want; }
            }
            return found === 1 && ok;
        } catch (e) { return true; }
    }
    // each new initial martyria inside the text: one staff text, as it should read now (size, base, language)
    function changesOk(i, comp) {
        for (var q = 0; q < comp.changes.length; q++) {
            var ch = comp.changes[q], want = bare(martyriaStaffText(i, modeKeyFor(ch.templateId, null, ch.pa, ch.fthora))), found = 0, ok = false;
            for (var k = 0; k < comp.read.marts.length; k++) if (comp.read.marts[k].tick === ch.tick) { found++; ok = bare(comp.read.marts[k].text) === want; }
            if (found !== 1 || !ok) return false;
        }
        return true;
    }
    function placeMartyria(i, mk) { placeMartyriaAt(i, staffCfg(i).startTick || 0, mk); }
    function removeMartyriaAt(i, tick) { placeMartyriaAt(i, tick, null); }
    // our martyriae of changes of ἦχος between t1 and t2 (t1 included, t2 not)
    function removeChangesIn(i, t1, t2) {
        var c = cursorAt(i, t1), guard = 0, out = [];
        while (c.segment && c.tick < t2 && guard < 50000) {
            if (c.tick >= t1) {
                try {
                    var an = c.segment.annotations;
                    for (var k = 0; k < an.length; k++) if (an[k].type === Element.STAFF_TEXT && isTrackEl(an[k], i) && isOurs(an[k]) && !isTempo(an[k])) out.push(an[k]);
                } catch (e) {}
            }
            c.next(); guard++;
        }
        for (var q = 0; q < out.length; q++) removeElement(out[q]);
    }
    function placeMartyriaAt(i, t0, mk) {
        var c = cursorAt(i, t0);
        if (c.tick !== t0 || !c.segment) return;
        var an = c.segment.annotations, old = [];
        for (var k = 0; k < an.length; k++) if (an[k].type === Element.STAFF_TEXT && isTrackEl(an[k], i) && isOurs(an[k]) && !isTempo(an[k])) old.push(an[k]);
        // 0.0.12.7.cla: a martyria you moved stays where you put it when it is written again (a change of ἦχος, a φθορά on it)
        var s = stOf(i), mine = s.mkSet || (s.mkSet = {}), kept = null;
        try {
            if (old.length) {
                var ox = old[0].offsetX, oy = old[0].offsetY, was = mine[t0];
                var moved = was ? (Math.abs(oy - was.y) > 0.01 || Math.abs((ox || 0) - (was.x || 0)) > 0.01) : Math.abs(oy - mkOffsetY(i)) > 0.01;
                if (moved) kept = { x: ox || 0, y: oy, auto: old[0].autoplace };
            }
        } catch (eo) { crumb("martyria place: " + errText(eo)); }
        for (k = 0; k < old.length; k++) removeElement(old[k]);
        if (!mk) { delete mine[t0]; return; }
        var txt = newElement(Element.STAFF_TEXT);
        var xml = martyriaStaffText(i, mk);
        txt.text = xml;
        c.add(txt);
        ownSize(txt, cfg.martyriaSize, xml);
        try {
            if (kept) { txt.autoplace = kept.auto; txt.offsetX = kept.x; txt.offsetY = kept.y; delete mine[t0]; }
            else { if (isOnly(i)) txt.autoplace = false; txt.offsetY = mkOffsetY(i); mine[t0] = { x: 0, y: txt.offsetY }; }
        } catch (ep) { crumb("martyria raise: " + errText(ep)); }
    }
    // the initial martyria: above the neumes by cfg.mkRaise (0.0.12.7.cla; before, at the neumes' own height, where they met)
    function mkOffsetY(i) {
        var up = cfg.raise === undefined ? 1.5 : cfg.raise, mk = cfg.mkRaise === undefined ? 3.5 : cfg.mkRaise;
        return isOnly(i) ? cfg.onlyLower - up - mk : -up - mk;
    }
    // MuseScore takes a font size written inside a text as its own only when it reads it from a file; set by a
    // plugin it stays "as the style" and the style's size wins. So the size is also set as the element's own
    // property (which marks it as changed by hand), and then the text again, for a martyria at another size inside.
    function ownSize(el, size, xml) {
        try { el.fontSize = size; } catch (e) { crumb("size: " + errText(e)); }
        try { if (xml.indexOf("<font size", 20) >= 0) el.text = xml; } catch (e2) { crumb("size text: " + errText(e2)); }
    }
    function setNeume(i, tick, glyphs) {
        var c = cursorAt(i, tick);
        if (c.tick !== tick || !c.element) return;
        var el = c.element, old = [];
        for (var k = 0; k < el.lyrics.length; k++) if (isOurs(el.lyrics[k])) old.push(el.lyrics[k]);
        for (k = 0; k < old.length; k++) removeElement(old[k]);
        if (!glyphs) return;
        var ly = newElement(Element.LYRICS), size = isOnly(i) ? cfg.neumeSizeOnly : cfg.neumeSize, xml = neanesXml(glyphs, size);
        ly.text = xml;
        ly.placement = Placement.ABOVE;
        c.add(ly);
        ownSize(ly, size, xml);
        lowerIfOnly(i, ly);
    }
    function setFermata(i, tick, add) {
        var c = cursorAt(i, tick);
        if (c.tick !== tick || !c.segment) return;
        var old = [], annotations = c.segment.annotations;
        for (var k = 0; k < annotations.length; k++) if (annotations[k].type === Element.FERMATA && isTrackEl(annotations[k], i)) old.push(annotations[k]);
        if (!add) { for (k = 0; k < old.length; k++) removeElement(old[k]); return; }
        if (old.length) return;
        var f = newElement(Element.FERMATA);
        f.symbol = SymId.fermataAbove;
        try { f.posAbove = true; } catch (e) {}
        c.add(f);
    }
    function syncKoronisMarks(i, els) {
        var ticks = {};
        for (var k = 0; k < els.length; k++) {
            var e = els[k];
            if (e.elementType === "Note" && e._staff) ticks[e._staff.tick] = !!e.koronis;
        }
        for (var t in ticks) setFermata(i, parseInt(t), ticks[t]);
    }
    // a microtonal accidental as its own element: MuseScore keeps the pitch and adds the accidental's cents
    function attachAccidental(note, name) {
        if (note.accidental) note.remove(note.accidental);
        var a = newElement(Element.ACCIDENTAL);
        a.accidentalType = Accidental[name];
        note.add(a);
        return note.accidentalType === Accidental[name];
    }
    function noteAt(i, tick) {
        var c = cursorAt(i, tick);
        if (c.tick !== tick || !c.element || c.element.type !== Element.CHORD) return null;
        var ns = c.element.notes;
        return ns[ns.length - 1];
    }
    // spell and tune one note as the text wants it
    function applyPitch(nt, p, only, tick, i) {
        var dp = displayFor(p, only, null, i);
        if (!(dp.midi >= 0 && dp.midi <= 127) || !(dp.tpc >= -1 && dp.tpc <= 33))
            throw new Error(loc("the note at tick " + tick + " would be out of range (" + dp.midi + ")", "ὁ φθόγγος ἐν τῷ " + tick + " ἐκτὸς ὁρίων ἂν ἦν (" + dp.midi + ")"));
        if (p.attracted && i !== undefined) { var za = stOf(i); if (!za.zoAuto) za.zoAuto = {}; za.zoAuto[tick] = dp.midi; }
        if (nt.pitch !== dp.midi) nt.pitch = dp.midi;
        if (nt.tpc1 !== dp.tpc) { var off = nt.tpc2 - nt.tpc1; nt.tpc1 = dp.tpc; nt.tpc2 = dp.tpc + off; }
        var have = nt.accidental ? accNameOf(nt.accidentalType) : "";
        if (nt.tieBack) {                                            // a tied continuation: no accidental, same sound
            if (have && Engine.ACC_CENTS[have] !== undefined) nt.remove(nt.accidental);
            if (nt.pitch !== dp.midi) throw movedError(loc("removing the accidental moved the note at tick " + tick, "ἡ ἀφαίρεσις τοῦ σημείου τὸν φθόγγον ἐν τῷ " + tick + " μετέθηκεν"));
            nt.tuning = dp.tuning + (dp.acc ? dp.accCents : 0);
            return;
        }
        var sObj = i !== undefined ? stOf(i) : null;
        if (dp.acc) {
            var ok = have === dp.acc;
            if (!ok) { try { ok = attachAccidental(nt, dp.acc); } catch (e) { crumb("accidental: " + errText(e)); ok = false; } }
            if (nt.pitch !== dp.midi) throw movedError(loc("the accidental " + dp.acc + " moved the note at tick " + tick, "τὸ σημεῖον " + dp.acc + " τὸν φθόγγον ἐν τῷ " + tick + " μετέθηκεν"));
            nt.tuning = ok ? dp.tuning : dp.tuning + dp.accCents;
            if (sObj) { if (!sObj.autoAcc) sObj.autoAcc = {}; if (ok) sObj.autoAcc[tick] = { midi: dp.midi, tpc: dp.tpc, acc: dp.acc }; }
        } else {
            if (have && Engine.ACC_CENTS[have] !== undefined) {
                nt.remove(nt.accidental);
                if (nt.pitch !== dp.midi) throw movedError(loc("removing the accidental moved the note at tick " + tick, "ἡ ἀφαίρεσις τοῦ σημείου τὸν φθόγγον ἐν τῷ " + tick + " μετέθηκεν"));
            }
            if (sObj && sObj.autoAcc) delete sObj.autoAcc[tick];
            nt.tuning = dp.tuning;
        }
    }
    function lookOf(obj) {
        if (!obj) return null;
        var s = {};
        try { if (obj.color !== undefined) s.color = String(obj.color); } catch (e) {}
        try { if (obj.visible !== undefined) s.visible = !!obj.visible; } catch (e2) {}
        return s;
    }
    function setLook(obj, s) {
        if (!obj || !s) return;
        try { if (s.color !== undefined) obj.color = s.color; } catch (e) {}
        try { if (s.visible !== undefined) obj.visible = s.visible; } catch (e2) {}
    }
    function whiteSnapshot(el) {
        var s = { root: lookOf(el), notes: [], articulations: [], stem: lookOf(el.stem), hook: lookOf(el.hook), beam: lookOf(el.beam), tuplet: lookOf(el.tuplet) };
        try { for (var n = 0; n < el.notes.length; n++) { var nt = el.notes[n], q = { note: lookOf(nt), accidental: lookOf(nt.accidental), dots: [], tieForward: lookOf(nt.tieForward), tieBack: lookOf(nt.tieBack) }; for (var d = 0; d < nt.dots.length; d++) q.dots.push(lookOf(nt.dots[d])); s.notes.push(q); } } catch (e) {}
        try { for (var a = 0; a < el.articulations.length; a++) s.articulations.push(lookOf(el.articulations[a])); } catch (e2) {}
        return s;
    }
    function restoreWhiteSnapshot(el, s) {
        setLook(el, s.root); setLook(el.stem, s.stem); setLook(el.hook, s.hook); setLook(el.beam, s.beam); setLook(el.tuplet, s.tuplet);
        try { for (var n = 0; n < el.notes.length && n < s.notes.length; n++) { var nt = el.notes[n], q = s.notes[n]; setLook(nt, q.note); setLook(nt.accidental, q.accidental); setLook(nt.tieForward, q.tieForward); setLook(nt.tieBack, q.tieBack); for (var d = 0; d < nt.dots.length && d < q.dots.length; d++) setLook(nt.dots[d], q.dots[d]); } } catch (e) {}
        try { for (var a = 0; a < el.articulations.length && a < s.articulations.length; a++) setLook(el.articulations[a], s.articulations[a]); } catch (e2) {}
    }
    function setWhite(i, tick, white) {
        var c = cursorAt(i, tick);
        if (c.tick !== tick || !c.element) return false;
        var e = c.element, col = white ? "#ffffff" : "#000000";
        var cfgTrack = staffCfg(i), saved = cfgTrack && cfgTrack.whiteState ? cfgTrack.whiteState[String(tick)] : null;
        if (white) {
            // Save the complete pre-mode appearance in score metadata so closing/reopening the plugin does not lose it.
            var current = lookOf(e), painted = current && String(current.color || "").toLowerCase() === "#ffffff";
            if (!saved || !painted) {
                if (!cfgTrack.whiteState) cfgTrack.whiteState = {};
                cfgTrack.whiteState[String(tick)] = whiteSnapshot(e);
                whiteStateDirty = true;
            }
        } else if (saved) {
            restoreWhiteSnapshot(e, saved);
            delete cfgTrack.whiteState[String(tick)];
            whiteStateDirty = true;
            return true;
        }
        if (e.type === Element.REST) {
            e.visible = true;
            try { e.color = col; } catch (er) {}
        } else {
            try { e.visible = true; } catch (e0) {}
            try { e.color = col; } catch (ec) {}
            for (var k = 0; k < e.notes.length; k++) {
                var n = e.notes[k];
                n.visible = true;
                try { n.color = col; } catch (en) {}
                try { if (n.accidental) { n.accidental.visible = true; n.accidental.color = col; } } catch (e1) {}
                try { for (var d = 0; d < n.dots.length; d++) { n.dots[d].visible = true; n.dots[d].color = col; } } catch (e2) {}
                try { if (n.tieForward) { n.tieForward.visible = true; n.tieForward.color = col; } } catch (e3) {}
                try { if (n.tieBack) { n.tieBack.visible = true; n.tieBack.color = col; } } catch (e3b) {}
            }
            try { for (var a = 0; a < e.articulations.length; a++) { e.articulations[a].visible = true; e.articulations[a].color = col; } } catch (e4) {}
            try { if (e.stem) { e.stem.visible = true; e.stem.color = col; } } catch (e6) {}
            try { if (e.hook) { e.hook.visible = true; e.hook.color = col; } } catch (e7) {}
            try { if (e.beam) { e.beam.visible = true; e.beam.color = col; } } catch (e8) {}
        }
        try { if (e.tuplet) { e.tuplet.visible = true; e.tuplet.color = col; } } catch (e5) {}
        return true;
    }
    function paintTrack(i, white) {
        var all = chordsIn(i, 0, 1e9);
        for (var k = 0; k < all.length; k++) setWhite(i, all[k].tick, white);
    }
    // how many notes and rests of a track/staff are hidden or white
    function hiddenCount(i) {
        var all = chordsIn(i, 0, 1e9), n = 0;
        for (var k = 0; k < all.length; k++) {
            var e = all[k].el;
            if (e.type === Element.REST) { if (!e.visible) n++; }
            else for (var q = 0; q < e.notes.length; q++) if (!e.notes[q].visible) { n++; break; }
        }
        return n;
    }
    function runJobs(i, jobs, comp) {
        var only = isOnly(i);
        for (var k = 0; k < jobs.length; k++) {
            var j = jobs[k], nt;
            if (j.kind === "neume") setNeume(i, j.tick, j.glyphs);
            else if (j.kind === "white") setWhite(i, j.tick, true);
            else if (j.kind === "fermata") setFermata(i, j.tick, j.add);
            else if (j.kind === "martyria") placeMartyria(i, comp.mk);
            else if (j.kind === "changes") { for (var cq = 0; cq < comp.changes.length; cq++) placeMartyriaAt(i, comp.changes[cq].tick, modeKeyFor(comp.changes[cq].templateId, null, comp.changes[cq].pa, comp.changes[cq].fthora)); }
            else if (j.kind === "slur") addSlur(i, j.from, j.to);
            else if (j.kind === "pitch") {
                nt = noteAt(i, j.tick);
                if (nt) applyPitch(nt, j.p, only, j.tick, i);
                if (j.zo === "stale" && stOf(i).zoAuto) delete stOf(i).zoAuto[j.tick];
            }
            else if (j.kind === "cents") {
                nt = noteAt(i, j.tick);
                if (!nt) continue;
                var pitch = nt.pitch, have = nt.accidental ? accNameOf(nt.accidentalType) : "";
                if (have && Engine.ACC_CENTS[have] !== undefined) nt.remove(nt.accidental);
                if (nt.pitch !== pitch) throw movedError(loc("removing the accidental moved the note at tick " + j.tick, "ἡ ἀφαίρεσις τοῦ σημείου τὸν φθόγγον ἐν τῷ " + j.tick + " μετέθηκεν"));
                nt.tuning = j.cents;
            }
        }
    }
    function stOf(k) { var nk = normKey(k); if (!st[nk]) st[nk] = { lastSig: "", lastWrite: null, writeHistory: [] }; return st[nk]; }
    function recordWrite(s, pre, post) {
        s.lastWrite = { pre: pre, post: post };
        if (!s.writeHistory) s.writeHistory = [];
        s.writeHistory.push({ pre: pre, post: post });
        if (s.writeHistory.length > 25) s.writeHistory.shift();
    }
    function hasPreInHistory(s, sig) {
        if (s.lastWrite && s.lastWrite.pre === sig) return true;
        if (s.writeHistory) for (var i = s.writeHistory.length - 1; i >= 0; i--) if (s.writeHistory[i].pre === sig) return true;
        return false;
    }
    // 0.0.12.6.cla: the characters the plugin wrote while their beat was not full yet. While they stay as written,
    // they don't stop a figure being read (typing ♬♬♪ one note at a time still gives one πεταστή).
    function notePlugProv(s, comp, jobs, after) {
        var pb = {}, q;
        if (!s.prov) s.prov = {};
        for (q = 0; q < comp.merged.length; q++) { var e = comp.merged[q]; if (e._staff && e._provBeat) pb[e._staff.tick] = true; }
        for (q = 0; q < jobs.length; q++) {
            var j = jobs[q];
            if (j.kind !== "neume") continue;
            if (pb[j.tick] && after.lyr[j.tick] !== undefined) s.prov[j.tick] = after.lyr[j.tick];
            else delete s.prov[j.tick];
        }
    }
    // 0.0.12.6.cla: a note deleted in the middle of the text leaves a Byzantine pause where it was (the rest that
    // MuseScore puts there). A measure emptied altogether (one rest for the whole measure) leaves no pauses.
    // 0.0.13.cla: what the plugin just wrote is the new "known" staff: a rest it wrote where a note was (a gap, a tempo
    // indication that shortens the notes) is not a note you deleted, so it does not become a pause
    function knownNow(i) {
        try {
            var rd = readStaff(i), s = stOf(i);
            s.known = {};
            for (var k = 0; k < rd.items.length; k++) { s.known[itemKey(rd.items[k])] = true; if (rd.items[k].rest && s.pauses && !rd.lyr[rd.items[k].tick]) delete s.pauses[rd.items[k].tick]; }
        } catch (e) { crumb("known: " + errText(e)); }
    }
    function notePauses(i, s, read) {
        if (!s.pauses) s.pauses = {};
        var had = {}, k, it, lastNote = -1, ms = measureList(read.t0);
        for (k in (s.known || {})) { var pp = k.split(":"); if (pp.length === 2) had[parseInt(pp[0])] = true; }
        for (k = 0; k < read.items.length; k++) if (!read.items[k].rest) lastNote = Math.max(lastNote, read.items[k].tick);
        for (k = 0; k < read.items.length; k++) {
            it = read.items[k];
            if (!it.rest) { delete s.pauses[it.tick]; continue; }
            var whole = false;
            for (var q = 0; q < ms.length; q++) if (ms[q].tick === it.tick && it.ticks >= ms[q].ticks) whole = true;
            if (whole) {                                       // the whole measure was emptied: no pauses in it
                for (var t in s.pauses) if (parseInt(t) >= it.tick && parseInt(t) < it.tick + it.ticks) delete s.pauses[t];
                continue;
            }
            if (had[it.tick] && it.tick < lastNote) s.pauses[it.tick] = true;
        }
    }
    function provOf(i, read) {
        var s = stOf(i), out = {};
        if (s.prov) for (var t in s.prov) if (read.lyr[t] !== undefined && read.lyr[t] === s.prov[t]) out[t] = true;
        return out;
    }
    function forceSync(i, restyle) { var nk = normKey(i); if (!nk) return; stOf(nk).lastSig = ""; sync(nk, restyle, true); }
    // read, show, and write only what differs; never redo what an undo took back
    function sync(i, restyle, force) {
        i = normKey(i);
        if (busy || !curScore || !isByz(i) || parseTrack(i).staffIdx >= curScore.nstaves) return;
        busy = true;
        var s = stOf(i), read = null, retry = false;
        try {
            read = readStaff(i);
            if (read.sig === s.lastSig && !restyle) return;
            // track user deletion of measure-1 initial martyria (e.g., ossia measures)
            if (s.hadStartMartyria && !read.startMartPresent) {
                var firstMart = read.marts.length ? read.marts[0].tick : 1e12;
                if (!hasRealNotesBefore(read.items, firstMart)) s.suppressedStart = read.t0;
            } else if (s.suppressedStart === read.t0) {
                var firstMart2 = read.marts.length ? read.marts[0].tick : 1e12;
                if (read.marts.length && hasRealNotesBefore(read.items, firstMart2)) s.suppressedStart = -1;
            }
            s.hadStartMartyria = read.startMartPresent;
            // 0.0.12.6.cla: only a real undo/redo counts as one (MuseScore's signal; without it, only the step the plugin
            // just wrote). A note typed again where it was, or right after an undo, is written as usual.
            var fromUndo = stateSignal ? undoPending : !!(s.lastWrite && read.sig === s.lastWrite.pre);
            if (!fromUndo) notePauses(i, s, read);
            var comp = compute(i, read);
            if (i === act) show(comp);
            if (fromUndo && !force) { s.ferm = read.fermataTicks; s.lastSig = read.sig; s.known = {}; for (var ku = 0; ku < read.items.length; ku++) s.known[itemKey(read.items[ku])] = true; return; }
            var jobs = plan(i, comp, restyle);
            s.known = {};
            for (var kk = 0; kk < read.items.length; kk++) s.known[itemKey(read.items[kk])] = true;
            if (!jobs.length) { s.ferm = read.fermataTicks; s.lastSig = read.sig; return; }
            crumb("track " + i + ": " + jobs.length + " changes");
            begin(cmdName("neumes", "χαρακτῆρες"));
            runJobs(i, jobs, comp);
            commit();
            var after = readStaff(i);
            notePlugProv(s, comp, jobs, after);
            s.ferm = after.fermataTicks;
            if (s.pauses) for (var pq = 0; pq < after.items.length; pq++) if (after.items[pq].rest && after.items[pq].byz) delete s.pauses[after.items[pq].tick];
            recordWrite(s, read.sig, after.sig);
            s.lastSig = after.sig;
            if (i === act) show(compute(i, after));
        } catch (e) {
            safeEnd(true);
            var msg = errText(e);
            if (e && e.moved && !s.accBroken) {
                s.accBroken = true;
                retry = true;
                status = loc("MuseScore moved a note when a microtonal accidental was attached, so nothing was changed. Until MuseScore is restarted the plugin tunes the notes without microtonal accidentals.",
                           "Τὸ MuseScore φθόγγον μετέθηκε προστεθέντος σημείου μορίων· διὸ οὐδὲν μετεβλήθη. Ἕως ἂν αὖθις ἀνοιχθῇ τὸ MuseScore, ἡ προσθήκη ἁρμόζει τοὺς φθόγγους ἄνευ σημείων μορίων.");
                say(false, loc("72-moria accidental", "Σημεῖον μορίων"), msg);
            } else {
                status = loc("Could not keep " + staffName(i) + " in step: ", "Τὸ «" + staffName(i) + "» οὐ συνεφωνήθη· ") + msg;
                say(false, loc("Keeping " + staffName(i) + " in step", "Συμφωνία τοῦ " + staffName(i)), msg);
            }
            if (read) s.lastSig = read.sig;
        } finally {
            busy = false;
        }
        if (retry) forceSync(i);
    }

    // ================================================================== the text in this window
    function show(comp) {
        view = comp;
        var els = comp.merged, out = [], i;
        var o = dopts(), d = Engine.derive([comp.mk].concat(els), o);
        var mstarts = {}, ml = measureList(comp.read.t0);
        for (i = 0; i < ml.length; i++) mstarts[ml[i].tick] = true;
        var checks = Engine.quickChecks(els), tprob = Engine.timeProblems(d);
        var t = templateOf(comp.mk);
        out.push({ idx: -1, type: "ModeKey", glyph: t ? mkGlyphs(comp.mk) : "", top: Engine.echosName(comp.mk.mode), mid: Engine.scaleName(comp.mk.scale) + (comp.mk.userFthora ? " · " + Engine.fthoraShort(comp.mk.userFthora, cfg.lang) : ""), low: Engine.baseText(comp.mk, dopts(), cfg.lang), ghost: false, prov: false, bad: false, bar: false, tip: loc("initial martyria: change it in tab Echos", "ἀρχικὴ μαρτυρία· ἀλλάσσεται ἐν τῷ «Ἦχος»") });
        var n = 0, mi = 0, first = true;
        for (i = 0; i < els.length; i++) {
            var e = els[i];
            var c = { idx: i, type: e.elementType, glyph: "", top: "", mid: "", low: "", ghost: !!e._ghost, prov: !!e._provisional, bad: false, bar: false, tip: "" };
            if (e.elementType === "Tempo") {                       // 0.0.13.cla: a tempo indication
                c.glyph = Engine.neumeText({ elementType: "Note", quantitativeNeume: "Ison" });
                c.top = loc("tempo", "χρόνος");
                c.mid = "= " + tempoLabel(e.unit);
                c.low = e.base ? loc("whole text", "ἀρχή") : "";
                c.tip = loc("Tempo indication: one beat of the Byzantine text is this staff value, from here on. Change it or Delete it in tab Time (the characters stay; their notes change length).",
                            "Ἔνδειξις χρόνου· εἷς χρόνος τῆς παρασημαντικῆς ἰσοῦται ταύτῃ τῇ ἀξίᾳ τοῦ πενταγράμμου, ἀπὸ τοῦδε. Ἀλλάσσεται ἢ ἀφαιρεῖται ἐν τῷ «Χρόνος» (οἱ χαρακτῆρες μένουσιν).");
                out.push(c);
                continue;
            }
            if (e.elementType === "ModeKey") {                     // a new initial martyria: a change of ἦχος
                c.glyph = Engine.templateById(e.templateId) ? mkGlyphs(e) : "";
                c.top = Engine.echosName(e.mode);
                c.mid = Engine.scaleName(e.scale) + (e.userFthora ? " · " + Engine.fthoraShort(e.userFthora, cfg.lang) : "");
                c.low = Engine.baseText(e, dopts(), cfg.lang);
                c.tip = loc("new initial martyria (change of echos): its echos is chosen in tab Echos; Delete removes it (the notes stay)",
                            "νέα ἀρχικὴ μαρτυρία (μεταβολὴ ἤχου)· ὁ ἦχος αὐτῆς ἐπιλέγεται ἐν τῷ «Ἦχος»· ἡ Ἀφαίρεσις ἀφαιρεῖ αὐτήν (οἱ φθόγγοι μένουσιν)");
                out.push(c);
                continue;
            }
            if (e.elementType === "Martyria") {
                var m = d.martyriae[mi++];
                c.top = m && m.custom ? (m.wrong ? loc("custom ✗", "ἰδία ✗") : loc("custom", "ἰδία")) : loc("martyria", "μαρτυρία");
                c.glyph = m ? (m.custom ? Engine.customMartyriaHtml(m.custom, 34) : Engine.martyriaText(m.computed.note, m.computed.root)) + (m.fthora ? Engine.martyriaFthoraText(m.fthora.name) : "") : "";
                c.low = m ? Engine.greekNote(m.computed.note) : "";
                if (m && m.fthora) {
                    c.mid = Engine.fthoraShort(m.fthora.name, cfg.lang);
                    c.tip = Engine.fthoraName(m.fthora.name, cfg.lang) + loc(" (on the martyria: it acts on the note reached here, until the next phthora)", " (ἐπὶ τῆς μαρτυρίας· ἐνεργεῖ ἐπὶ τοῦ ἐνταῦθα φθόγγου, μέχρι τῆς ἑξῆς φθορᾶς)");
                }
                if (m && m.wrong) c.tip = (c.tip ? c.tip + "\n" : "") + loc("This martyria does not show the note reached here (", "Αὕτη ἡ μαρτυρία οὐ δεικνύει τὸν ἐνταῦθα φθόγγον (") + Engine.greekNote(m.computed.note) + ").";
                out.push(c);
                continue;
            }
            n++;
            var ats = d.atoms.filter(function (a) { return a.n === n; });
            c.top = e._ghost ? "·" : Engine.compoundName(e);
            c.glyph = e._ghost ? "" : Engine.neumeText(e);
            if (e._gap) {                                          // 0.0.12.6.cla: a rest of the staff left out of the text
                c.top = loc("gap", "κενόν"); c.glyph = ""; c.gap = true;
                c.mid = Engine.fracText ? Engine.fracText(e._gapBeats || 0) : String(e._gapBeats || "");
                c.tip = loc("A rest of the staff that is not written in the Byzantine text (its time is kept). A character put here fills it.",
                            "Παῦσις τοῦ πενταγράμμου μὴ γραφομένη ἐν τῇ παρασημαντικῇ (ὁ χρόνος αὐτῆς φυλάττεται). Χαρακτὴρ τεθεὶς ἐνταῦθα πληροῖ αὐτήν.");
                out.push(c);
                continue;
            }
            var marks = [];
            if (e.timeNeume) marks.push(Engine.signLabel(e.timeNeume)); else if (e._ghostTime) marks.push("+" + e._ghostTime);
            if (e.koronis) marks.push(loc("koronis", "κορωνίς"));
            if (e.gorgonNeume) marks.push(Engine.signLabel(e.gorgonNeume) + (e._provisional ? "?" : ""));
            if (e.accidental) marks.push(Engine.accLabel(e.accidental));
            if (e.fthora) marks.push(Engine.fthoraShort(e.fthora, cfg.lang));
            if (e.fthora2) marks.push(Engine.fthoraShort(e.fthora2, cfg.lang) + " ²");
            if (e.measureBarRight) { var bm = markOf(Engine.BARLINE_MARKS, e.measureBarRight); if (bm) marks.push(loc(bm.en, bm.grc)); }
            c.mid = marks.join(" · ");
            var fi = (d.notes[n - 1] && d.notes[n - 1].fthora) || null;
            if (ats.length && !e._ghost) {
                var at = ats[ats.length - 1];
                if (at.rest) c.low = loc("rest", "παῦσις");
                else c.low = Engine.greekOfValue(at.vv !== undefined ? at.vv : at.v) + (at.attraction ? "↓" : "") + "  " + Engine.westernName(Engine.atomPitch(at, popts()));
            }
            if (e._staff) { if (!first && mstarts[e._staff.tick]) c.bar = true; first = false; }
            var notes = (e._notes || []).concat(checks[i] || []);
            if (ats.length && tprob[n]) notes.push(tprob[n]);
            c.bad = !e._ghost && !e._provisional && (!!e._inexact || e._verified === false || notes.length > 0);
            var tip = [Engine.label(e.quantitativeNeume)];
            if (e._fromScore) tip.push(loc("your spelling, kept from the score", "ἡ σὴ ὀρθογραφία, ἐκ τοῦ ἔργου φυλαχθεῖσα"));
            if (ats.length && ats[ats.length - 1].attraction) {
                var aa = ats[ats.length - 1], isPa = aa.paContext !== undefined && aa.zoContext === undefined;
                var isKe = aa.keContext !== undefined && aa.zoContext === undefined && aa.paContext === undefined;
                if (isKe) tip.push(loc("attraction of Ke (Legetos): " + aa.attraction + " moria (the melody comes up to it and goes back down)", "ἕλξις τοῦ Κε (Λέγετος)· " + aa.attraction + " μόρια (τὸ μέλος ἀνέρχεται εἰς αὐτὸν καὶ πάλιν κατέρχεται)"));
                else tip.push(isPa ? loc("attraction of Pa: " + aa.attraction + " moria (the melody goes down to Ni)", "ἕλξις τοῦ Πα· " + aa.attraction + " μόρια (τὸ μέλος εἰς τὸν Νη κατέρχεται)")
                              : loc("attraction of Zo: " + aa.attraction + " moria (the melody goes down)", "ἕλξις τοῦ Ζω· " + aa.attraction + " μόρια (τὸ μέλος κατέρχεται)"));
            }
            if (e.fthora) tip.push(Engine.fthoraName(e.fthora, cfg.lang) + (fi ? ": " + Engine.fthoraEffect(fi, cfg.lang) : ""));
            if (e._provisional) tip.push(loc("provisional: the beat is not full yet", "προσωρινόν· ὁ χρόνος οὔπω πεπλήρωται"));
            for (var q = 0; q < notes.length; q++) tip.push(notes[q]);
            if (e._alts && e._alts.length) tip.push("———  " + loc("also possible: ", "δυνατὰ καὶ ταῦτα· ") + e._alts.map(function (x) { return Engine.label(x) + (x === "Hyporoe" ? loc(" with gorgon", " μετὰ γοργοῦ") : ""); }).join(", "));
            c.tip = tip.join("\n");
            out.push(c);
        }
        out.push({ idx: -2, type: "End", glyph: "", top: "＋", mid: "", low: loc("end", "τέλος"), ghost: false, prov: false, bad: false, bar: false, tip: loc("the end of the text: new characters go here", "τὸ τέλος τοῦ κειμένου· ἐνταῦθα γράφονται οἱ νέοι χαρακτῆρες") });
        chips = out;
        if (sel >= els.length) sel = -2;
        showDetail();
        revealSel();
        syncEchosBox();
        considerFthora(comp);
        considerRunning(comp);
    }
    // A συνεχὲς ἐλαφρόν and a ὑπορροή with γοργόν can express the same staff durations.
    property var runAsk: null
    function runSkip(i) { var sc = staffCfg(i); return (sc && sc.runNo) ? sc.runNo : []; }
    function considerRunning(comp) {
        runAsk = null;
        if (!comp || scfg.suggestOff) return;
        var skip = runSkip(act);
        for (var q = 0; q < comp.merged.length; q++) {
            var e = comp.merged[q];
            if (e._runAlt === undefined || !e._staff) continue;
            var key = e._staff.tick + ":" + e._runAlt;
            if (skip.indexOf(key) >= 0) continue;
            var n = charNoAt(comp, e._staff.tick);
            var g = e.gorgonNeume || "Gorgon_Top";
            if (g === "Gorgon_Bottom" && !Engine.gorgonBelowAllowed("Hyporoe")) g = "Gorgon_Top";
            runAsk = { staff: act, tick: e._staff.tick, key: key, n: n,
                       text: loc("Characters " + n + " and " + (n + 1) + " have the same staff durations when written as either one syneches elaphron or a hyporoe with a gorgon.",
                                 "Οἱ χαρακτῆρες " + n + " καὶ " + (n + 1) + " ἔχουν τοὺς αὐτοὺς χρόνους ἐν τῷ πενταγράμμῳ, ἐὰν γραφῶσιν ἢ ὡς ἓν συνεχὲς ἐλαφρὸν ἢ ὡς ὑπορροὴ μετὰ γοργοῦ."),
                       alternatives: [
                           { id: "RunningElaphron", gorgon: "", label: loc("Syneches elaphron", "Συνεχὲς ἐλαφρόν") },
                           { id: "Hyporoe", gorgon: g, label: loc("Hyporoe with gorgon", "Ὑπορροὴ μετὰ γοργοῦ") }
                       ] };
            return;
        }
    }
    function acceptRunning(neume) {
        var a = runAsk;
        if (!a || busy || a.staff !== act) return;
        var choice = neume === "Hyporoe" ? "Hyporoe" : "RunningElaphron";
        edit(choice === "Hyporoe" ? "hyporoe with gorgon" : "syneches elaphron", function (els) {
            for (var q = 0; q + 1 < els.length; q++) {
                if (els[q].elementType !== "Note" || !els[q]._staff || els[q]._staff.tick !== a.tick) continue;
                if (!Engine.runningPair(els[q], els[q + 1])) return null;
                var repl = choice === "Hyporoe" ? Engine.hyporoeFromRunning(els[q], els[q + 1], els[q + 2])
                                                  : Engine.runningFrom(els[q], els[q + 1], els[q + 2]);
                els.splice(q, 2, repl);
                return { els: els, from: q, select: q };
            }
            return null;
        });
    }
    function declineRunning() {
        var a = runAsk;
        if (!a || busy) return;
        runAsk = null;
        busy = true;
        try {
            begin(cmdName("syneches elaphron not suggested here", "συνεχὲς ἐλαφρὸν οὐ προτείνεται ἐνταῦθα"));
            var o = scfgCopy(), sc = o.staves[normKey(a.staff)];
            if (sc) sc.runNo = (sc.runNo || []).filter(function (x) { return x !== a.key; }).concat([a.key]).slice(-200);
            saveScoreCfg(o);
            commit();
        } catch (e) { safeEnd(true); crumb("syneches no: " + errText(e)); }
        busy = false;
        status = loc("Kept as written.", "Ἐφυλάχθη ὡς ἐγράφη.");
    }
    // ---- φθοραί suggested from the staff (Settings: ask, write at once, or never). A passage you declined is not
    // suggested again: its signature (the first note that needs the φθορά, and its pitch) is kept with the staff.
    function fthoraSkip(i) {
        var out = {}, c = staffCfg(i), q, s = stOf(i).fthoraNo || {};
        if (c && c.fthoraNo) for (q = 0; q < c.fthoraNo.length; q++) out[c.fthoraNo[q]] = true;
        for (var k in s) out[k] = true;
        return out;
    }
    function considerFthora(comp) {
        if (fthoraAsk && fthoraAsk.snap) return;                        // being tried: stays open until Agree or Disagree
        var sg = (comp && comp.result && comp.result.suggestions) || [], skip = fthoraSkip(act), pick = null;
        for (var q = 0; q < sg.length && !pick; q++) if (!skip[sg[q].sig]) pick = sg[q];
        if (!pick || cfg.fthoraSuggest === "off" || scfg.suggestOff) { fthoraAsk = null; return; }
        if (fthoraAsk && fthoraAsk.staff === act && fthoraAsk.s.sig === pick.sig && fthoraAsk.s.key === pick.key && fthoraAsk.s.gain === pick.gain) return;
        var nNo = 0, nFrom = 0, nTo = 0;
        for (q = 0; q < comp.merged.length; q++) {
            var me = comp.merged[q];
            if (me.elementType !== "Note" || me._ghost) continue;
            nNo++;
            if (me._staff && me._staff.tick === pick.tick) nFrom = nNo;
            if (me._staff && me._staff.tick <= (pick.endTick !== undefined ? pick.endTick : pick.tick)) nTo = nNo;
        }
        var nm = Engine.fthoraName(pick.key, cfg.lang);
        var text = loc("The notes from character " + nFrom + " on fit the " + nm + " (written on character " + nFrom + "): " + pick.gain + " accidentals fewer.",
                       "Οἱ φθόγγοι ἀπὸ τοῦ χαρακτῆρος " + nFrom + " ἁρμόζουσι τῇ «" + nm + "» (ἐπὶ τοῦ χαρακτῆρος " + nFrom + ")· " + pick.gain + " σημεῖα ὀλιγώτερα.")
                 + (pick.provisional ? loc(" Provisional: its effect is still to be confirmed.", " Προσωρινόν· τὸ ἀποτέλεσμα αὐτῆς πρὸς ἐπιβεβαίωσιν.") : "");
        var alts = (pick.alts && pick.alts.length ? pick.alts : [pick]).map(function (x) {
            var o = {}; for (var kk in x) o[kk] = x[kk];
            o.n = charNoAt(comp, x.tick);
            return o;
        });
        fthoraAsk = { staff: act, s: pick, text: text, n: nFrom, alts: alts, tried: -1, snap: null };
        if (cfg.fthoraSuggest === "auto") fthoraAutoTimer.restart();
    }
    function fthoraNoWith(o, i, sig) {
        var sc = o.staves[normKey(i)];
        if (sc) sc.fthoraNo = (sc.fthoraNo || []).filter(function (x) { return x !== sig; }).concat([sig]).slice(-200);
        return o;
    }
    function charNoAt(comp, tick) {
        var nNo = 0;
        for (var q = 0; q < comp.merged.length; q++) {
            var me = comp.merged[q];
            if (me.elementType !== "Note" || me._ghost) continue;
            nNo++;
            if (me._staff && me._staff.tick === tick) return nNo;
        }
        return nNo;
    }
    // write staff i as the snapshot (the passage as you wrote it) reads with ex ({ tick: φθορά }, or none), whatever
    // is in the score now: each Try starts again from your writing, and Disagree gives it back. One command.
    function writeFromSnap(i, snap, ex, what, cfgFn) {
        pausePlayback();
        busy = true;
        try {
            var now = readStaff(i), mix = {}, k;
            for (k in now) mix[k] = now[k];
            mix.items = snap.items; mix.lyr = snap.lyr;
            var comp = compute(i, mix, ex);
            comp.read = now;
            var jobs = plan(i, comp, false);
            begin(cmdName(what, whatName(what)));
            runJobs(i, jobs, comp);
            if (cfgFn) saveScoreCfg(cfgFn(scfgCopy()));
            commit();
            var after = readStaff(i), s = stOf(i);
            s.lastWrite = { pre: now.sig, post: after.sig };
            s.lastSig = after.sig;
            busy = false;
            show(compute(i, after));
            return true;
        } catch (e) {
            safeEnd(true);
            loadScoreCfg();
            busy = false;
            status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(e);
            say(false, whatName(what), errText(e));
            return false;
        }
    }
    // Try: the φθορά is written for a playback test; the suggestion stays open, another one can be tried
    function tryFthora(idx) {
        var a = fthoraAsk;
        if (!a || !view || a.staff !== act || busy || !a.alts[idx]) return;
        if (!a.snap) a.snap = readStaff(a.staff);
        var c = a.alts[idx], ex = {};
        ex[c.tick] = c.key;
        if (!writeFromSnap(a.staff, a.snap, ex, "phthora (try)")) return;
        var b = {}; for (var k in a) b[k] = a[k];
        b.tried = idx;
        fthoraAsk = b;
        status = Engine.fthoraName(c.key, cfg.lang) + loc(" tried on character " + c.n + ": play it (Space); try another, or Agree / Disagree.",
                                                          " ἐδοκιμάσθη ἐπὶ τοῦ χαρακτῆρος " + c.n + "· ἄκουσον (Space)· δοκίμασον ἄλλην, ἢ Συμφωνῶ / Διαφωνῶ.");
    }
    // Agree: the φθορά tried stays (or the first one is written, if none was tried); the suggestion closes
    function agreeFthora() {
        var a = fthoraAsk;
        if (!a || busy) return;
        if (a.tried < 0) { acceptFthora(false); return; }
        fthoraAsk = null;
        var s = stOf(a.staff);
        if (!s.fthoraNo) s.fthoraNo = {};
        s.fthoraNo[a.s.sig] = true;
        busy = true;
        try { begin(cmdName("phthora kept", "φθορὰ φυλαχθεῖσα")); saveScoreCfg(fthoraNoWith(scfgCopy(), a.staff, a.s.sig)); commit(); }
        catch (e) { safeEnd(true); crumb("agree not kept: " + errText(e)); }
        busy = false;
        status = loc("Kept.", "Ἐφυλάχθη.");
    }
    // Disagree: what you wrote comes back (if something was tried) and the passage is not suggested again
    function disagreeFthora() {
        var a = fthoraAsk;
        if (!a || busy) return;
        if (a.tried < 0 || !a.snap) { declineFthora(); return; }
        fthoraAsk = null;
        var s = stOf(a.staff);
        if (!s.fthoraNo) s.fthoraNo = {};
        s.fthoraNo[a.s.sig] = true;
        if (writeFromSnap(a.staff, a.snap, null, "phthora (back)", function (o) { return fthoraNoWith(o, a.staff, a.s.sig); }))
            status = loc("Your writing is back; this passage is not suggested again.", "Ἡ γραφή σου ἐπανῆλθεν· τοῦτο τὸ μέρος οὐκέτι προταθήσεται.");
    }
    // suggestions on or off for this score only (kept in the score)
    function setScoreSuggest(on) {
        if (busy || !curScore) return;
        busy = true;
        try { begin(cmdName("suggestions", whatName("suggestions"))); var o = scfgCopy(); if (on) delete o.suggestOff; else o.suggestOff = true; saveScoreCfg(o); commit(); }
        catch (e) { safeEnd(true); loadScoreCfg(); crumb("suggestions switch: " + errText(e)); }
        busy = false;
        if (!on) fthoraAsk = null;
        Qt.callLater(function () { if (act !== "") forceSync(act); });
    }
    function acceptFthora(auto) {
        var a = fthoraAsk;
        if (!a || !view || a.staff !== act || busy) return;
        fthoraAsk = null;
        var s = stOf(a.staff);
        if (!s.fthoraNo) s.fthoraNo = {};
        s.fthoraNo[a.s.sig] = true;                                  // asked once: whatever happens later (undo), not again
        // the notes stay as you wrote them; the characters are read again with the φθορά (their accidentals go,
        // the cents follow the new scale), all in one undo step
        var i = a.staff, what = auto ? "phthora (automatic)" : "phthora", ex = {};
        ex[a.s.tick] = a.s.key;
        pausePlayback();
        busy = true;
        try {
            var read = readStaff(i), comp = compute(i, read, ex), jobs = plan(i, comp, false);
            begin(cmdName(what, whatName(what)));
            runJobs(i, jobs, comp);
            saveScoreCfg(fthoraNoWith(scfgCopy(), i, a.s.sig));
            commit();
            var after = readStaff(i);
            s.lastWrite = { pre: read.sig, post: after.sig };
            s.lastSig = after.sig;
            busy = false;
            show(compute(i, after));
        } catch (e) {
            safeEnd(true);
            loadScoreCfg();
            busy = false;
            status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(e);
            say(false, whatName(what), errText(e));
            return;
        }
        status = auto ? a.text + loc(" Written: Undo takes it back, and it is not suggested again.", " Ἐγράφη· ἡ Ἀναίρεσις ἀναιρεῖ αὐτήν, καὶ οὐκέτι προταθήσεται.")
                      : whatName(what) + loc(": written; the notes stay, the characters are read with it.", "· ἐγράφη· οἱ φθόγγοι μένουσιν, οἱ χαρακτῆρες μετ’ αὐτῆς ἀναγιγνώσκονται.");
    }
    function declineFthora() {
        var a = fthoraAsk;
        if (!a) return;
        fthoraAsk = null;
        var s = stOf(a.staff);
        if (!s.fthoraNo) s.fthoraNo = {};
        s.fthoraNo[a.s.sig] = true;
        if (busy) return;
        busy = true;
        try { begin(cmdName("phthora not suggested again", "φθορὰ οὐκέτι προτεινομένη")); saveScoreCfg(fthoraNoWith(scfgCopy(), a.staff, a.s.sig)); commit(); }
        catch (e) { safeEnd(true); crumb("decline not kept: " + errText(e)); }
        busy = false;
        status = loc("Not suggested again for this passage.", "Οὐκέτι προταθήσεται διὰ τοῦτο τὸ μέρος.");
    }
    function showFthoraAsk() {
        var a = fthoraAsk;
        if (!a || !view) return;
        for (var q = 0; q < view.merged.length; q++) if (view.merged[q]._staff && view.merged[q]._staff.tick === a.s.tick) { selectChip(q); return; }
    }
    function showDetail() {
        detail = "";
        if (rangeOf()) { detail = loc(selCount() + " characters selected: the palette, accidentals, marks, time signs, Delete and Snap act on all of them.",
                                      selCount() + " χαρακτῆρες ἐπιλελεγμένοι· ἡ παλέτα, τὰ σημεῖα, οἱ χρόνοι, ἡ Ἀφαίρεσις καὶ ἡ Προσαρμογὴ ἐπὶ πάντων ἐνεργοῦσιν."); return; }
        for (var i = 0; i < chips.length; i++) if (chips[i].idx === sel) detail = chips[i].top + "   " + chips[i].mid + "   " + chips[i].low + (chips[i].tip ? "\n" + chips[i].tip.split("\n").join("   ·   ") : "");
    }
    function headTickOf(idx) {
        if (!view || idx < 0 || idx >= view.merged.length) return null;
        var e = view.merged[idx];
        return e._staff ? e._staff.tick : (e._staffTick !== undefined ? e._staffTick : null);
    }
    // several characters: from sel to selTo (indices into view.merged), both included
    function rangeOf() {
        if (selTo < 0 || sel < 0 || selTo === sel || !view) return null;
        return [Math.min(sel, selTo), Math.min(Math.max(sel, selTo), view.merged.length - 1)];
    }
    function inSel(idx) { var r = rangeOf(); return r ? (idx >= r[0] && idx <= r[1]) : idx === sel; }
    function selCount() { var r = rangeOf(); return r ? r[1] - r[0] + 1 : (sel >= 0 ? 1 : 0); }
    // shift-click: select from the selected character to this one, here and in the score
    function extendChip(idx) {
        if (sel < 0 || idx < 0 || !view) { selectChip(idx); return; }
        selTo = idx;
        showDetail();
        var r = rangeOf();
        if (!r || !act) return;
        var a = headTickOf(r[0]), last = view.merged[r[1]], b = null;
        if (last._staff) b = last._staff.tick + last._staff.ticks;
        for (var q = r[1]; b === null && q >= r[0]; q--) if (view.merged[q]._staff) b = view.merged[q]._staff.tick + view.merged[q]._staff.ticks;
        if (a === null || b === null) return;
        var at = parseTrack(act);
        try { curScore.selection.selectRange(a, b, at.staffIdx, at.staffIdx + 1); lastPlaceKey = windowPlaceKey = act + ":" + a + "-" + b; } catch (e) { crumb("select range: " + errText(e)); }
    }
    // click in this window: select the note in the score too (a selection is not a command: no undo step)
    function selectChip(idx, shift) {
        if (shift) { extendChip(idx); return; }
        selTo = -3;
        caretTick = -1;
        sel = idx;
        // the note in the score first, so that nothing the window does afterwards can keep it from being selected
        var t = idx === -2 ? null : headTickOf(idx);
        if (t !== null && act) selectInScore(t);
        try { showDetail(); } catch (e1) { crumb("detail: " + errText(e1)); }
        revealSel();
        try { syncEchosBox(); } catch (e2) { crumb("echos box: " + errText(e2)); }
        if (idx === -1) { tabs.currentIndex = 4; return; }
        if (view && view.merged[idx] && view.merged[idx].elementType === "ModeKey") tabs.currentIndex = 4;
    }
    // select the note (or rest) at tick t of the active track in the score; if MuseScore does not take a single
    // selection, the chord's range is selected instead. The place is remembered as the window's own choice.
    function selectInScore(t) {
        try {
            var c = cursorAt(act, t), target = null, at = parseTrack(act);
            if (c.tick === t && c.element) { var el = c.element; target = el.type === Element.CHORD ? el.notes[el.notes.length - 1] : el; }
            lastPlaceKey = windowPlaceKey = act + ":" + t;
            if (target) curScore.selection.select(target, false);
            var s = curScore.selection, ok = !!target && s.elements && s.elements.length > 0;
            if (!ok) {
                var end = (c.element && c.element.duration) ? t + Math.max(1, Math.round(c.element.duration.ticks || 1)) : t + 1;
                curScore.selection.selectRange(t, end, at.staffIdx, at.staffIdx + 1);
                crumb("select in score: single selection not taken at tick " + t + "; range selected");
            } else showSelection(c);
            var p = selectionPlace();                   // what MuseScore reports now is the window's own choice
            if (p) lastPlaceKey = windowPlaceKey = p.key + ":" + p.tick + (p.endTick !== undefined ? "-" + p.endTick : "");
        } catch (e) { crumb("select in score: " + errText(e)); }
    }
    // a range selected in the score: its characters (those whose first note is inside it)
    // MuseScore 4 redraws a selection a plugin makes only at its next command. A command that changes nothing would
    // still leave an undo step, so the selection is moved one note on and back (as the arrow keys do): it ends on the
    // same note, now drawn. c: the cursor on that note.
    function showSelection(c) {
        try {
            var probe = cursorAt(act, c.tick), hasNext = false;
            if (probe.next()) hasNext = !!probe.element;
            if (hasNext) { cmd("notation-move-right"); cmd("notation-move-left"); }
            else { cmd("notation-move-left"); cmd("notation-move-right"); }
        } catch (e) { crumb("show selection: " + errText(e)); }
    }
    function selectRangeTo(endTick) {
        if (!view || sel < 0) return;
        var last = -3;
        for (var i = sel; i < view.merged.length; i++) {
            var h = headTickOf(i);
            if (h === null) { if (last >= 0) last = i; continue; }
            if (h >= endTick) break;
            last = i;
        }
        selTo = last > sel ? last : -3;
        showDetail();
    }
    function selectAtTick(t) {
        if (!view) return;
        selTo = -3;
        for (var i = 0; i < view.merged.length; i++) {
            var e = view.merged[i];
            if (!e._parts && !e._staff) continue;
            var parts = e._parts || [e._staff.srcTicks];
            for (var p = 0; p < parts.length; p++) if (parts[p].indexOf(t) >= 0) { sel = i; caretTick = -1; showDetail(); revealSel(); syncEchosBox(); return; }
        }
        sel = -2;
        caretTick = t;
        showDetail();
        revealSel();
        syncEchosBox();
    }
    // scroll the text so that the selected character is in sight
    function revealSel() { Qt.callLater(plugin.revealNow); }
    function chipScrollX() { return chipScroll.contentX; }
    function revealNow() {
        try {
            var k = -1;
            for (var q = 0; q < chips.length; q++) if (chips[q].idx === sel) { k = q; break; }
            if (k < 0) return;
            chipRow.forceLayout();                          // positions are only known after the Row has laid out
            var it = chipRep.itemAt(k), fl = chipScroll;
            if (!it) return;
            var x = it.x, w = it.width, left = fl.contentX, vis = fl.width;
            if (x < left) fl.contentX = Math.max(0, x - 8);
            else if (x + w > left + vis) fl.contentX = Math.min(Math.max(0, fl.contentWidth - vis), x + w - vis + 8);
        } catch (e) { crumb("reveal: " + errText(e)); }
    }
    // the mouse wheel scrolls the characters sideways
    function wheelChips(dx, dy) {
        var d = Math.abs(dx) > Math.abs(dy) ? dx : dy;
        var maxX = Math.max(0, chipScroll.contentWidth - chipScroll.width);
        chipScroll.contentX = Math.max(0, Math.min(maxX, chipScroll.contentX - d));
    }
    // arrow keys in this window do what they do in the score: move from note to note (Ctrl: by measure,
    // Shift: extend the selection), Up/Down change the pitch
    function arrowKey(ev) {
        var ctrl = (ev.modifiers & Qt.ControlModifier) !== 0, shift = (ev.modifiers & Qt.ShiftModifier) !== 0, name = "";
        if (ev.key === Qt.Key_Right) name = shift ? (ctrl ? "select-next-measure" : "select-next-chord") : (ctrl ? "notation-move-right-quickly" : "notation-move-right");
        else if (ev.key === Qt.Key_Left) name = shift ? (ctrl ? "select-prev-measure" : "select-prev-chord") : (ctrl ? "notation-move-left-quickly" : "notation-move-left");
        else if (ev.key === Qt.Key_Up) name = ctrl ? "pitch-up-octave" : "pitch-up";
        else if (ev.key === Qt.Key_Down) name = ctrl ? "pitch-down-octave" : "pitch-down";
        else if (ev.key === Qt.Key_N && !ctrl && !shift) name = "note-input";                 // N: note input on / off, as in the score
        else if (ev.key === Qt.Key_Space && !ctrl && !shift) name = playing ? "stop" : "play"; // Space: play / stop
        if (!name) return false;
        ev.accepted = true;
        // MuseScore does not tell a plugin whether it is playing: the window keeps count of its own Space presses
        try { cmd(name); if (name === "play") playing = true; else if (name === "stop") playing = false; } catch (e) { crumb("key " + name + ": " + errText(e)); }
        Qt.callLater(plugin.tick);
        return true;
    }
    // a character written from the palette: note input starts right after it, so the next note typed on the staff
    // follows it. MuseScore does not tell a plugin whether note input is on, so two of its commands are used:
    // "by duration" then "by note name" always end in note input by note name (each starts it, switches to its own
    // method, or, if that method is already on, turns it off, and the other then starts it again).
    function noteInputAfter(n) {
        if (!cfg.paletteNoteInput || !act || !view) return;
        try {
            var mi = mergedOf(n);
            if (mi === null) return;
            var e = view.merged[mi];
            if (!e._staff) return;
            var t = e._staff.tick + e._staff.ticks, c = cursorAt(act, t);
            if (c.tick !== t || !c.element) return;
            var el = c.element, target = el.type === Element.CHORD ? el.notes[el.notes.length - 1] : el;
            lastPlaceKey = windowPlaceKey = act + ":" + t;   // the window keeps the character just written selected
            curScore.selection.select(target, false);         // MuseScore's input position follows the selection
            cmd("note-input-by-duration");
            cmd("note-input-by-note-name");
        } catch (err) { crumb("note input: " + errText(err)); }
    }
    // after a click on the palette the keyboard goes back to the score (note input, arrows, shortcuts)
    function giveKeyboardBack() {
        if (!cfg.keysToScore) return;
        try { var w = theWindow(); if (w && w.transientParent) w.transientParent.requestActivate(); } catch (e) { crumb("keyboard: " + errText(e)); }
    }

    // ================================================================== following the score & cross-window sync
    function selectionPlace() {
        try {
            var s = curScore.selection;
            if (s.isRange && s.startSegment) {
                var vR = (act && parseTrack(act).staffIdx === s.startStaff) ? parseTrack(act).voice : 0;
                var kR = trackKey(s.startStaff, vR);
                var rc = cursorAt(kR, s.startSegment.tick);
                var endT = s.endSegment ? s.endSegment.tick : curScore.lastSegment.tick + 1;
                return { staffIdx: s.startStaff, voice: vR, key: kR, tick: rc.tick, el: rc.element, endTick: endT };
            }
            if (s.elements.length > 0) {
                var e = s.elements[0];
                var v0 = (e.voice !== undefined && e.voice !== null) ? e.voice : ((e.track !== undefined && e.track !== null) ? (e.track % 4) : 0);
                if (e.type === Element.STAFF_TEXT && isOurs(e)) return { staffIdx: e.staffIdx, voice: v0, key: trackKey(e.staffIdx, v0), tick: -1, el: e };
                var cr = (e.type === Element.NOTE || e.type === Element.LYRICS) ? e.parent : e;
                if (cr && cr.type === Element.NOTE) cr = cr.parent;
                if (cr && (cr.type === Element.CHORD || cr.type === Element.REST)) {
                    var vc = (cr.voice !== undefined && cr.voice !== null) ? cr.voice : ((cr.track !== undefined && cr.track !== null) ? (cr.track % 4) : 0);
                    return { staffIdx: cr.staffIdx, voice: vc, key: trackKey(cr.staffIdx, vc), tick: cr.parent.tick, el: cr };
                }
                return { staffIdx: e.staffIdx, voice: v0, key: trackKey(e.staffIdx, v0), tick: -3, el: e };
            }
        } catch (e2) { crumb("selection: " + errText(e2)); }
        return null;
    }
    function theWindow() { try { return plugin.Window.window; } catch (e) { return null; } }
    function restoreWindow(force) {
        var w = theWindow();
        if (!w) return;
        if (!force && (!cfg.autoWindow || w.visibility !== Window.Minimized)) return;
        if (!force && remote.running) return;     // 0.1.0 (Mike): with the remote palette, a minimised window stays so until you bring it back
        try {
            w.showNormal();
            if (force) { w.raise(); w.requestActivate(); }
            else if (w.transientParent) w.transientParent.requestActivate();        // the keyboard stays in the score
        } catch (e) { crumb("restore window: " + errText(e)); }
    }
    function minimizeWindow() {
        var w = theWindow();
        if (!w || !cfg.autoWindow || w.visibility === Window.Minimized || w.visibility === Window.Hidden) return;
        try { w.showMinimized(); } catch (e) { crumb("minimise window: " + errText(e)); }
    }
    function setActive(i) {
        act = normKey(i);
        sel = -2;
        syncEchosBox();
        if (act) forceSync(act);
    }
    function readInstanceFile() {
        try {
            var f = fileIO();
            f.source = pluginDir() + "byz-instance.json";
            var txt = f.read();
            if (txt && txt.length > 2) return JSON.parse(txt);
        } catch (e) {}
        return null;
    }
    function writeInstanceFile(o) {
        try { var f = fileIO(); f.source = pluginDir() + "byz-instance.json"; f.write(JSON.stringify(o)); } catch (e) {}
    }
    // 0.0.13.2.cla (Mike): every time the plugin is opened it opens its own window; no window waits for another any more
    // (that made a new window quit when an older one answered). Several windows read the same score and the same
    // settings, so each shows what the others write.
    function claimWindow() {
        instanceId = String(Date.now()) + "-" + String(Math.floor(Math.random() * 1000000000));
        return true;
    }
    function continueStartup() {
        if (startupFinished) return;
        startupFinished = true;
        fontInstalled = Qt.fontFamilies().indexOf(fontFace) >= 0;
        fontSource = "NeanesBN.otf";
        loadPrefs();
        loadBeatCounts();                                          // 0.0.13.3.cla: your own beat counts
        Engine.setLang(cfg.lang);
        logArea.text = loc("Report — Nenano ", "Ἀναφορὰ — Νενανῶ ") + versionText + " (build " + buildText + ")\n";
        scoreChanged();
        if (!fontInstalled) status += loc("  To see the neumes in the score without this plugin and in PDFs, install NeanesBN.otf from the plugin folder (right-click → Install) and restart MuseScore.",
                                        "  Ἵνα οἱ χαρακτῆρες καὶ ἄνευ τῆς προσθήκης καὶ ἐν τοῖς PDF φαίνωνται, ἐγκατάστησον τὸ NeanesBN.otf ἐκ τοῦ φακέλου τῆς προσθήκης (τῷ δεξιῷ πλήκτρῳ → Install) καὶ αὖθις ἄνοιξον τὸ MuseScore.");
        ticker.running = true;
        winFree.running = true;
        Qt.callLater(function () { try { mainPane.forceActiveFocus(); } catch (e) {} });
    }
    function retryWindowClaim() {
        var now = Date.now(), cur = readInstanceFile();
        if (cur && cur.id === duplicateTarget && cur.ack === instanceId) {
            instanceHandshake.stop();
            try { quit(); } catch (e) {}
            return;
        }
        if (cur && cur.id === duplicateTarget && now - (cur.ts || 0) < 3000) {
            writeInstanceFile({ id: duplicateTarget, ts: now, wake: true, from: instanceId });
            if (++duplicateWaitTicks < 40) return;
        } else if (++duplicateWaitTicks < 4) return;
        instanceHandshake.stop();
        writeInstanceFile({ id: instanceId, ts: now });
        continueStartup();
    }
    // 0.0.12.6.cla: a window you closed (not minimised) gives up its claim, so the plugin menu opens a new one.
    // Before, the closed window kept the claim alive and answered for the new one, which then quit: nothing
    // opened until MuseScore was restarted.
    property bool winSeen: false
    property bool released: false
    function windowClosed() {
        if (!followWindow || !startupFinished) return false;
        var w = theWindow();
        if (!w) return false;
        var shown = false;
        try { shown = w.visible && w.visibility !== Window.Hidden; } catch (e) { shown = true; }
        if (shown) { winSeen = true; return false; }
        return winSeen;
    }
    function releaseWindow() {
        if (released) return;
        released = true;
        ticker.running = false;
        try { saveWinSize(); } catch (e) {}
        instanceId = "";
        crumb("window closed: the plugin can be opened again");
        try { quit(); } catch (e2) {}
    }
    // 0.0.13.2.cla (Mike): a window closed with its ✕ ends, as the Close button does (Windows' own button minimises)
    function pollInstance() {
        if (!instanceId || released) return;
        if (windowClosed()) releaseWindow();
    }
    function pollExternalSync() {
        try {
            var rawMeta = curScore.metaTag("byzScore") || "";
            if (rawMeta !== lastScoreMeta) {
                loadScoreCfg();
                refreshStaffRows();
                if (act && !isByz(act)) { act = ""; view = null; chips = []; }
                if (act) { syncEchosBox(); forceSync(act, true); }
            }
            var f = fileIO();
            f.source = pluginDir() + "byz-settings.json";
            var pt = f.read();
            if (pt && pt.length > 2 && pt !== lastPrefsRaw) {
                loadPrefs();
                Engine.setLang(cfg.lang);
                if (act) forceSync(act, true);
            }
            loadBeatCounts();                                      // 0.0.13.3.cla: a beat count made in another window
        } catch (e) {}
    }
    function tick() {
        freeWindow();
        pollInstance();
        if (released) return;
        try { remotePoll(); } catch (er) { crumb("remote: " + errText(er)); }
        if (!curScore || busy) return;
        if (curScore.scoreName !== scoreKey) { scoreChanged(); return; }
        pollExternalSync();
        if (undoPending) checkPaUndo();
        if (curScore.nstaves !== nstavesSeen) refreshStaffRows();
        var p = selectionPlace();
        var key = p ? p.key + ":" + p.tick + (p.endTick !== undefined ? "-" + p.endTick : "") : "";
        if (key !== lastPlaceKey) {
            lastPlaceKey = key;
            if (key !== windowPlaceKey) { windowPlaceKey = ""; fthoraPick = { sel: -9, slot: 1 }; }       // you chose this place in the score (0.0.12.7.cla: it also decides the φθορά's note again)
            if (p) {
                if (isByz(p.key)) {
                    if (act !== p.key) setActive(p.key);
                    if (p.tick >= 0) selectAtTick(p.tick);
                    if (p.tick >= 0 && p.endTick !== undefined) selectRangeTo(p.endTick);
                    else if (p.tick === -1) { sel = -1; showDetail(); }
                    restoreWindow(false);
                } else if (p.el && p.key !== lastPlaceTrack) minimizeWindow();
                lastPlaceTrack = p.key;
            }
        }
        if (act) sync(act);
        for (var s in scfg.staves) { if (s !== act) sync(s); }
        undoPending = false;
    }
    Timer { id: ticker; interval: 400; repeat: true; running: false; onTriggered: plugin.tick() }
    Timer { id: instanceHandshake; interval: 100; repeat: true; onTriggered: plugin.retryWindowClaim() }
    Timer { id: fthoraAutoTimer; interval: 150; repeat: false; onTriggered: { if (plugin.busy) restart(); else plugin.acceptFthora(true); } }
    onScoreStateChanged: function (info) {
        stateSignal = true;
        if (busy) return;
        if (info && info.undoRedo) undoPending = true;
        Qt.callLater(plugin.tick);
    }

    // ================================================================== edits from this window
    function needText() {
        if (!act || !view) { status = loc("Choose a Byzantine staff first (tab Instruments), then click one of its notes.", "Ἐπίλεξον πρῶτον πεντάγραμμον παρασημαντικῆς (ἐν τῷ «Ὄργανα»), εἶτα φθόγγον αὐτοῦ."); tabs.currentIndex = 5; return false; }
        return true;
    }
    function currentEls() {
        var out = [];
        for (var i = 0; i < view.merged.length; i++) if (!view.merged[i]._ghost) out.push(JSON.parse(JSON.stringify(view.merged[i])));
        return out;
    }
    function ghostFree(mi) {             // a view.merged index in the ghost-free copy, or -1
        if (!view || mi < 0 || mi >= view.merged.length || view.merged[mi]._ghost) return -1;
        var n = -1;
        for (var i = 0; i <= mi; i++) if (!view.merged[i]._ghost) n++;
        return n;
    }
    function selIndices() {              // all the selected characters in the ghost-free copy
        var r = rangeOf(), out = [];
        if (!r) { var lk = listIndices(); if (lk.length > 1) return lk; var k = selIndexIn(); return k >= 0 ? [k] : []; }
        for (var q = r[0]; q <= r[1]; q++) { var g = ghostFree(q); if (g >= 0) out.push(g); }
        return out;
    }
    // 0.1.2.cla (Mike): several notes picked one by one in the score (Ctrl+click, a list, not a range): every
    // character they belong to, on the active staff and voice, in the order of the text
    function listIndices() {
        var out = [];
        try {
            var s = curScore.selection;
            if (!view || !act || s.isRange || !s.elements || s.elements.length < 2) return out;
            var pt = parseTrack(act), ticks = [];
            for (var i = 0; i < s.elements.length; i++) {
                var e = s.elements[i], cr = (e.type === Element.NOTE || e.type === Element.LYRICS) ? e.parent : e;
                if (cr && cr.type === Element.NOTE) cr = cr.parent;
                if (!cr || (cr.type !== Element.CHORD && cr.type !== Element.REST)) continue;
                var v = (cr.voice !== undefined && cr.voice !== null) ? cr.voice : (cr.track % 4);
                if (cr.staffIdx !== pt.staffIdx || v !== pt.voice) continue;
                ticks.push(cr.parent.tick);
            }
            if (ticks.length < 2) return out;
            for (var q = 0, n = -1; q < view.merged.length; q++) {
                var m = view.merged[q];
                if (m._ghost) continue;
                n++;
                if (m.elementType !== "Note" || !m._staff) continue;
                var parts = m._parts ? [].concat.apply([], m._parts) : (m._staff.srcTicks || []), hit = false;
                for (var t = 0; t < ticks.length && !hit; t++)
                    if (parts.indexOf(ticks[t]) >= 0 || (ticks[t] >= m._staff.tick && ticks[t] < m._staff.tick + m._staff.ticks)) hit = true;
                if (hit) out.push(n);
            }
        } catch (er) { crumb("list selection: " + errText(er)); }
        return out;
    }
    function mergedOf(n) {               // a ghost-free index back to view.merged
        for (var q = 0, nn = -1; view && q < view.merged.length; q++) { if (!view.merged[q]._ghost) nn++; if (nn === n) return q; }
        return null;
    }
    function selIndexIn() {              // the selected character in the ghost-free copy, or -1
        if (sel < 0 || sel >= view.merged.length || view.merged[sel]._ghost) return -1;
        var n = -1;
        for (var i = 0; i <= sel; i++) if (!view.merged[i]._ghost) n++;
        return n;
    }
    // apply fn to a copy of the text, then write: in place when the rhythm is unchanged, else the rest of the text
    function edit(what, fn) {
        if (!needText()) return;
        var els = currentEls(), k = selIndexIn(), ks = selIndices(), viaCaret = -1;
        if (k < 0 && what !== "neume" && what !== "tempo" && sel === -2 && caretTick >= 0) {      // 0.0.13.3.cla: a martyria too
            // the cursor is on the beat after the last character written: a time sign, accidental or other mark goes to that character
            for (var cq = 0; cq < els.length; cq++) if (els[cq].elementType === "Note" && els[cq]._staff && els[cq]._staff.tick + els[cq]._staff.ticks === caretTick) viaCaret = cq;
            // 0.0.13.cla: but a note selected in the score before its character was read (the note you just entered) is that
            // character: before, a φθορά or a time sign went to the character before it
            for (cq = 0; cq < els.length; cq++) {
                var ce = els[cq];
                if (ce.elementType !== "Note" || ce._gap || !(ce._parts || ce._staff)) continue;
                var cps = ce._parts || [ce._staff.srcTicks], hit = false;
                for (var cp = 0; cp < cps.length; cp++) if (cps[cp].indexOf(caretTick) >= 0) hit = true;
                if (hit) { viaCaret = cq; break; }
            }
            if (viaCaret >= 0) { k = viaCaret; ks = [viaCaret]; }
        }
        var res = fn(els, k, ks);
        if (!res) return;
        if (viaCaret >= 0) { res.select = viaCaret + 1; res.after = viaCaret; res.selectTo = null; if (els[viaCaret] && els[viaCaret]._staff && els[viaCaret]._staff.tick + els[viaCaret]._staff.ticks !== caretTick) res.select = viaCaret; }
        var o = dopts(), oldEls = currentEls(), pre = view.read.sig;
        var tp = Engine.timeProblems(Engine.derive([view.mk].concat(res.els), o));
        for (var bn in tp) { status = loc("Not written: character " + bn + ": ", "Οὐκ ἐγράφη· ὁ χαρακτὴρ " + bn + "· ") + tp[bn] + "."; return; }
        busy = true;
        try {
            if (res.span && res.span.only) { pausePlayback(); writeSpan(res.els, res.span.start, res.span.end, what, true); }   // the notes after it keep their pitch
            else if (Engine.sameRhythm(oldEls, res.els, view.mk, o) && Engine.tieSig(oldEls) === Engine.tieSig(res.els) && JSON.stringify(unitByN(oldEls)) === JSON.stringify(unitByN(res.els)) && !res.els.some(function (x) { return x.elementType === "Tempo"; }) === !oldEls.some(function (x) { return x.elementType === "Tempo"; })) writeInPlace(res.els, what);
            else if (res.span) { pausePlayback(); writeSpan(res.els, res.span.start, res.span.end, what); }
            else { pausePlayback(); writeTail(res.els, Math.max(0, res.from), what); }
        } catch (e) {
            safeEnd(true);
            busy = false;
            status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(e);
            say(false, whatName(what), errText(e));
            return;
        }
        busy = false;
        var s = stOf(act), after = readStaff(act);
        recordWrite(s, pre, after.sig);
        forceSync(act);
        giveKeyboardBack();
        if (res.select !== undefined && res.select !== null && view) {
            var hs = mergedOf(res.select);
            // 0.0.13.1.cla: the next element is a tempo indication on a later beat of its own: the beat right after the
            // character written is selected, not the indication (the next character goes before it)
            if (hs !== null && res.after !== undefined && view.merged[hs] && view.merged[hs].elementType === "Tempo" && view.merged[hs]._free) {
                var la0 = mergedOf(res.after);
                if (la0 !== null && view.merged[la0]._staff && view.merged[la0]._staff.tick + view.merged[la0]._staff.ticks < view.merged[hs]._staffTick) hs = null;
            }
            selectChip(hs !== null ? hs : -2);
            if (hs === null && res.after !== undefined) {                // after the last character: the selected beat is the one right after it
                var la = mergedOf(res.after);
                if (la !== null && view.merged[la]._staff) caretTick = view.merged[la]._staff.tick + view.merged[la]._staff.ticks;
            }
            if (res.selectTo !== undefined && res.selectTo !== null && res.selectTo !== res.select) { var he = mergedOf(res.selectTo); if (he !== null) extendChip(he); }
            else if (what === "neume") noteInputAfter(res.after !== undefined ? res.after : res.select);
        }
        if (res.count > 1) status = whatName(what) + loc(": " + res.count + " characters.", "· " + res.count + " χαρακτῆρες.");
    }
    function writeInPlace(els, what) {
        begin(cmdName(what, whatName(what)));
        inPlace(act, els, view.mk);
        commit();
        status = whatName(what) + loc(": done.", "· ἐγένετο.");
    }
    function inPlace(i, els, mk) {        // same notes, new pitches and neumes (inside a command)
        var only = isOnly(i), targets = Engine.chordTargets(els, mk, dopts());
        for (var t in targets) { var nt = noteAt(i, parseInt(t)); if (nt) applyPitch(nt, targets[t], only, parseInt(t), i); }
        var sn = Engine.scoreNeumes(els, mk, dopts(), sizesFor(i));
        for (var h in sn.at) setNeume(i, parseInt(h), sn.at[h]);
        for (var q = 0; q < sn.inside.length; q++) setNeume(i, sn.inside[q], "");
        if (cfg.articulations && !only) {
            for (var k = 0; k < els.length; k++) {
                var e = els[k];
                if (e.elementType === "Note" && e._staff) setMarks(i, e._staff.tick, !!e.vareia, /^Psifiston/.test(e.vocalExpressionNeume || ""));
            }
        }
        syncKoronisMarks(i, els);
        kentimataSlurs(i);
    }
    // βαρεῖα = tenuto, ψηφιστόν = accent on the first note of a character
    function setMarks(i, tick, tenuto, accent) {
        var c = cursorAt(i, tick);
        if (c.tick !== tick || !c.element || c.element.type !== Element.CHORD) return;
        var ch = c.element, want = [[tenuto, [SymId.articTenutoAbove, SymId.articTenutoBelow]], [accent, [SymId.articAccentAbove, SymId.articAccentBelow]]];
        for (var w = 0; w < want.length; w++) {
            var found = null;
            for (var a = 0; a < ch.articulations.length; a++) if (want[w][1].indexOf(ch.articulations[a].symbol) >= 0) found = ch.articulations[a];
            if (want[w][0] && !found) { var art = newElement(Element.ARTICULATION); art.symbol = want[w][1][0]; ch.add(art); }
            else if (!want[w][0] && found) removeElement(found);
        }
    }
    function chordsIn(i, t0, t1) {
        var out = [], c = cursorAt(i, t0), guard = 0;
        while (c.segment && c.tick < t1 && guard < 50000) {
            var e = c.element;
            if (e && c.tick >= t0 && (e.type === Element.CHORD || e.type === Element.REST)) out.push({ tick: c.tick, el: e });
            c.next();
            guard++;
        }
        return out;
    }
    function tickOf(f) { return (f && f.ticks !== undefined) ? f.ticks : Number(f); }
    // slurs of this staff that start or end where the staff is about to be rewritten (they would point at
    // notes that are no longer there)
    function removeSlursIn(i, t0, t1) {
        var del = [];
        try {
            var sp = curScore.spanners;
            for (var k = 0; k < sp.length; k++) {
                var s = sp[k];
                if (s.type !== Element.SLUR || !isTrackEl(s, i)) continue;
                var a = tickOf(s.spannerTick), b = a + tickOf(s.spannerTicks);
                if ((a >= t0 && a < t1) || (b >= t0 && b < t1)) del.push(s);
            }
        } catch (e) { crumb("slurs: " + errText(e)); }
        for (var q = 0; q < del.length; q++) removeElement(del[q]);
        return del.length;
    }
    // rests from t0 to t1, measure by measure, in values MuseScore writes as they are (never across a barline)
    function clearRange(i, t0, t1) {
        var old = chordsIn(i, t0, t1), gone = 0;
        for (var k = 0; k < old.length; k++) {
            var tu = old[k].el.tuplet;
            if (tu) { removeElement(tu); gone++; old = chordsIn(i, t0, t1); k = -1; }
            if (gone > 500) throw new Error(loc("could not clear the old triplets", "αἱ παλαιαὶ τριάδες οὐκ ἀφῃρέθησαν"));
        }
        var ms = measureList(t0), guard = 0;
        for (var q = 0; q < ms.length && ms[q].tick < t1; q++) {
            var a = Math.max(t0, ms[q].tick), b = Math.min(t1, ms[q].tick + ms[q].ticks);
            while (a < b) {
                var fv = Engine.largestValid(b - a, division);
                if (!fv || ++guard > 20000) throw new Error(loc("no rest value for " + (b - a) + " ticks", "οὐκ ἔστι παύσεως διάρκεια " + (b - a) + " ticks"));
                var c = cursorAt(i, a);
                if (c.tick !== a) throw new Error(loc("cursor reached tick " + c.tick + " instead of " + a, "ὁ δρομεὺς εἰς τὸ " + c.tick + " ἀφίκετο ἀντὶ τοῦ " + a));
                c.setDuration(fv.n, fv.d);
                c.addRest();
                a += fv.ticks;
            }
        }
    }
    // after writing: every measure from t0 to t1 must still be full on this staff and keep its length,
    // or the change is taken back whole (a corrupted measure is what makes MuseScore offer to revert)
    function checkMeasures(i, t0, t1, before) {
        var len = {};
        for (var k = 0; k < before.length; k++) len[before[k].tick] = before[k].ticks;
        var ms = measureList(t0);
        for (k = 0; k < ms.length && ms[k].tick < t1; k++) {
            var m = ms[k];
            if (len[m.tick] !== undefined && len[m.tick] !== m.ticks)
                throw new Error(loc("the measure at tick " + m.tick + " changed its length", "τὸ μέτρον ἐν τῷ " + m.tick + " τὸ μῆκος ἤλλαξεν"));
            var all = chordsIn(i, m.tick, m.tick + m.ticks), sum = 0;
            for (var q = 0; q < all.length; q++) sum += all[q].el.actualDuration.ticks;
            if (Math.abs(sum - m.ticks) > 1)
                throw new Error(loc("the measure at tick " + m.tick + " would hold " + sum + " ticks instead of " + m.ticks, "τὸ μέτρον ἐν τῷ " + m.tick + " " + sum + " ticks ἂν εἶχεν ἀντὶ " + m.ticks));
        }
    }
    function ensureRoom(endTick) {        // inside a command
        var lm = curScore.lastMeasure, scoreEnd = lm.tick.ticks + lm.ticks.ticks;
        if (scoreEnd < endTick) curScore.appendMeasures(Math.ceil((endTick - scoreEnd) / lm.ticks.ticks));
    }
    // where to start rewriting: an op boundary of the new plan that is also a clean boundary of the old staff
    function startOfRewrite(wp, rel, read, t0) {
        function snap(r) {
            for (var q = 0; q < wp.ops.length; q++) if (wp.ops[q].tick <= r && r < wp.ops[q].tick + wp.ops[q].ticks) return wp.ops[q].tick;
            return r;
        }
        rel = snap(rel);
        for (var round = 0; round < 12 && rel > 0; round++) {
            var T = t0 + rel, hit = null, hk = -1;
            for (var k = 0; k < read.items.length; k++) { var it = read.items[k]; if (it.tick <= T && T < it.tick + it.ticks) { hit = it; hk = k; break; } }
            if (!hit) return rel;                                      // past the old notes
            if (hit.tick === T && (hit.tupStart === undefined || hit.tupStart >= T) && !hit.tieBack) return rel;
            var back = hit.tupStart !== undefined ? Math.min(hit.tupStart, hit.tick) : hit.tick;
            if (hit.tieBack) {                                         // never start inside a tied note: from its first part
                var hb = hk;
                while (hb > 0 && read.items[hb].tieBack) hb--;
                back = Math.min(back, read.items[hb].tick);
            }
            var nr = snap(Math.max(0, back - t0));
            if (nr >= rel) return 0;
            rel = nr;
        }
        return rel > 0 ? rel : 0;
    }
    // the measure starts from t0 on, relative to t0, continued past the end of the score with its last measure
    function barTicksFrom(t0, upto) {
        var ms = measureList(t0), out = [], last = null;
        for (var k = 0; k < ms.length; k++) { if (ms[k].tick >= t0) out.push(ms[k].tick - t0); last = ms[k]; }
        if (last && last.ticks > 0) { var t = last.tick + last.ticks; while (t < t0 + upto) { out.push(t - t0); t += last.ticks; } }
        return out;
    }
    // rewrite ONLY [spanStart, spanEnd) on the staff without touching any note or measure position after spanEnd
    function writeSpan(els, spanStart, spanEnd, what, settle) {
        var i = act, t0 = staffCfg(i).startTick || 0, only = isOnly(i), o = dopts();
        var d = Engine.derive([view.mk].concat(els), o);
        var lin = Engine.renderLinear(d, popts());
        var barRel = barTicksFrom(t0, Math.max(spanEnd - t0, 0) + division * 8);
        var wp = Engine.writePlan(lin, { division: division, beatUnit: baseOf(els), unitByN: unitByN(els), barTicks: barRel });
        var rel0 = spanStart - t0, rel1 = spanEnd - t0;
        var before = measureList(spanStart);
        begin(cmdName(what, whatName(what)));
        ensureRoom(spanEnd);                     // 0.0.13.cla: no bar added when the text ends where the score does
        removeSlursIn(i, spanStart, spanEnd);
        clearRange(i, spanStart, spanEnd);
        var za = stOf(i).zoAuto;
        if (za) for (var zt in za) { var zti = parseInt(zt); if (zti >= spanStart && zti < spanEnd) delete za[zt]; }
        var k, j, c;
        for (k = 0; k < wp.ops.length; k++) {
            var op = wp.ops[k];
            if (op.tick < rel0 || op.tick >= rel1) continue;
            var tk = t0 + op.tick;
            c = cursorAt(i, tk);
            if (c.tick !== tk) throw new Error(loc("cursor reached tick " + c.tick + " instead of " + tk, "ὁ δρομεὺς εἰς τὸ " + c.tick + " ἀφίκετο ἀντὶ τοῦ " + tk));
            if (op.type === "tuplet") {
                c.addTuplet(fraction(op.ratio.n, op.ratio.d), fraction(op.total.n, op.total.d));
                for (j = 0; j < op.notes.length; j++) {
                    var tn = op.notes[j];
                    c.setDuration(tn.nominal.n, tn.nominal.d);
                    if (tn.ev && tn.ev.e.pitch) c.addNote(midiFor(tn.ev.e.pitch, only, tk), false); else c.addRest();
                }
                continue;
            }
            c.setDuration(op.first.n, op.first.d);
            if (op.type === "note") c.addNote(midiFor(op.ev.e.pitch, only, tk), false); else c.addRest();
            if (op.full) { var c2 = cursorAt(i, tk); if (c2.tick !== tk || !c2.element) throw new Error(loc("no note at " + tk + " to lengthen", "οὐκ ἔστι φθόγγος ἐν τῷ " + tk + " πρὸς ἔκτασιν")); c2.element.duration = fraction(op.full.n, op.full.d); }
        }
        var chords = chordsIn(i, spanStart, spanEnd), ci = 0, heads = {};
        for (k = 0; k < lin.events.length; k++) if (heads[lin.events[k].n] === undefined) heads[lin.events[k].n] = t0 + wp.spans[k][0];
        for (k = 0; k < lin.events.length; k++) {
            var ev = lin.events[k], s0 = t0 + wp.spans[k][0], s1 = t0 + wp.spans[k][1];
            if (s0 < spanStart || s0 >= spanEnd) continue;
            var mine = [];
            while (ci < chords.length && chords[ci].tick < s1) { if (chords[ci].tick >= s0) mine.push(chords[ci]); ci++; }
            if (ev.pitch) {
                for (j = 0; j < mine.length; j++) if (mine[j].el.type === Element.CHORD) applyPitch(mine[j].el.notes[0], ev.pitch, only, mine[j].tick, i);
                if (!only && cfg.articulations && mine.length && mine[0].el.type === Element.CHORD && (ev.tenuto || ev.accent)) {
                    try { var art = newElement(Element.ARTICULATION); art.symbol = ev.tenuto ? SymId.articTenutoAbove : SymId.articAccentAbove; mine[0].el.add(art); } catch (eart) {}
                }
            }
            if (only) for (j = 0; j < mine.length; j++) setWhite(i, mine[j].tick, true);
        }
        var sz = sizesFor(i), nNo = 0;
        for (k = 0; k < els.length; k++) {
            var e = els[k];
            if (e.elementType !== "Note") continue;
            nNo++;
            var ht = heads[nNo];
            if (ht !== undefined && ht >= spanStart && ht < spanEnd) setNeume(i, ht, e._gap ? "" : Engine.neumeText(e));   // a gap: its rest has no sign
        }
        checkMeasures(i, spanStart, spanEnd, before);
        if (settle) settleInCommand(i);
        kentimataSlurs(i);
        commit();
        writeTies(i, wp, t0, rel0);
        status = whatName(what) + loc(": done.", "· ἐγένετο.");
    }
    // 0.0.12.7.cla: the notes after a character written over others keep their pitch, so the characters after it are read
    // again from the staff, in the same command (one Undo takes back the whole change)
    function settleInCommand(i) {
        var read = readStaff(i), comp = compute(i, read), jobs = plan(i, comp, false);
        if (jobs.length) runJobs(i, jobs, comp);
    }
    // rewrite the staff from the character before `from` to the end of the text, in one undo step.
    // Everything after the change moves to make room (or closes up); if MuseScore cannot take it, nothing is changed.
    function writeTail(els, from, what) {
        var i = act, t0 = staffCfg(i).startTick || 0, only = isOnly(i), o = dopts();
        var d = Engine.derive([view.mk].concat(els), o);
        var lin = Engine.renderLinear(d, popts());
        var wp0 = Engine.writePlan(lin, { division: division, beatUnit: baseOf(els), unitByN: unitByN(els) });
        var barRel = barTicksFrom(t0, wp0.totalTicks + division * 8);
        var wp = Engine.writePlan(lin, { division: division, beatUnit: baseOf(els), unitByN: unitByN(els), barTicks: barRel });
        // a triplet cannot cross a barline: refuse before touching the score
        var barSet = {};
        for (var q = 0; q < barRel.length; q++) barSet[barRel[q]] = true;
        for (q = 0; q < wp.ops.length; q++) {
            if (wp.ops[q].type !== "tuplet") continue;
            for (var bt = wp.ops[q].tick + 1; bt < wp.ops[q].tick + wp.ops[q].ticks; bt++) if (barSet[bt])
                throw new Error(loc("a triplet would cross the barline at tick " + (t0 + bt), "τριὰς τὴν διαστολὴν ἐν τῷ " + (t0 + bt) + " ὑπερέβαινεν ἄν"));
        }
        // the note before the change: a γοργόν or an ἀργόν takes time from it
        var noteNo = 0;
        for (q = 0; q < els.length && q < from; q++) if (els[q].elementType === "Note") noteNo++;
        var fromNote = Math.max(1, noteNo);
        var ev0 = lin.events.length;
        for (q = 0; q < lin.events.length; q++) if (lin.events[q].n >= fromNote) { ev0 = q; break; }
        var rel = ev0 < lin.events.length ? wp.spans[ev0][0] : wp.totalTicks;
        // the old staff must agree with the plan up to there, or the whole text is written again
        var oldHead = null, nn = 0;
        for (q = 0; q < view.merged.length; q++) {
            var me = view.merged[q];
            if (me.elementType !== "Note" || me._ghost) continue;
            nn++;
            if (nn === fromNote) { oldHead = me._staff ? me._staff.tick : null; break; }
        }
        if (oldHead !== null && oldHead !== t0 + rel) rel = 0;
        rel = startOfRewrite(wp, rel, view.read, t0);
        var T0 = t0 + rel, newEnd = t0 + wp.totalTicks, oldEnd = Math.max(view.read.lastNoteEnd, T0);
        var end = Math.max(oldEnd, newEnd), before = measureList(T0);
        begin(cmdName(what, whatName(what)));
        ensureRoom(end);
        removeSlursIn(i, T0, end + 1);
        removeChangesIn(i, Math.max(T0, t0 + 1), end + 1);       // placed again below, where their characters now are
        if (end > T0) clearRange(i, T0, end);
        var za = stOf(i).zoAuto;
        if (za) for (var zt in za) if (parseInt(zt) >= T0) delete za[zt];
        var c, k, j;
        for (k = 0; k < wp.ops.length; k++) {
            var op = wp.ops[k];
            if (op.tick < rel) continue;
            var tk = t0 + op.tick;
            c = cursorAt(i, tk);
            if (c.tick !== tk) throw new Error(loc("cursor reached tick " + c.tick + " instead of " + tk, "ὁ δρομεὺς εἰς τὸ " + c.tick + " ἀφίκετο ἀντὶ τοῦ " + tk));
            if (op.type === "tuplet") {
                c.addTuplet(fraction(op.ratio.n, op.ratio.d), fraction(op.total.n, op.total.d));
                for (j = 0; j < op.notes.length; j++) {
                    var tn = op.notes[j];
                    c.setDuration(tn.nominal.n, tn.nominal.d);
                    if (tn.ev && tn.ev.e.pitch) c.addNote(midiFor(tn.ev.e.pitch, only, tk), false); else c.addRest();
                }
                continue;
            }
            c.setDuration(op.first.n, op.first.d);
            if (op.type === "note") c.addNote(midiFor(op.ev.e.pitch, only, tk), false); else c.addRest();
            if (op.full) { var c2 = cursorAt(i, tk); if (c2.tick !== tk || !c2.element) throw new Error(loc("no note at " + tk + " to lengthen", "οὐκ ἔστι φθόγγος ἐν τῷ " + tk + " πρὸς ἔκτασιν")); c2.element.duration = fraction(op.full.n, op.full.d); }
        }
        // spelling, accidentals and marks of what was written
        var chords = chordsIn(i, T0, newEnd), ci = 0, heads = {};
        for (k = 0; k < lin.events.length; k++) if (heads[lin.events[k].n] === undefined) heads[lin.events[k].n] = t0 + wp.spans[k][0];
        for (k = 0; k < lin.events.length; k++) {
            var ev = lin.events[k], s0 = t0 + wp.spans[k][0], s1 = t0 + wp.spans[k][1];
            if (s0 < T0) continue;
            var mine = [];
            while (ci < chords.length && chords[ci].tick < s1) { if (chords[ci].tick >= s0) mine.push(chords[ci]); ci++; }
            if (ev.pitch) {
                for (j = 0; j < mine.length; j++) {
                    if (mine[j].el.type !== Element.CHORD) continue;
                    applyPitch(mine[j].el.notes[0], ev.pitch, only, mine[j].tick, i);
                }
                if (!only && cfg.articulations && mine.length && mine[0].el.type === Element.CHORD && (ev.tenuto || ev.accent)) {
                    try { var art = newElement(Element.ARTICULATION); art.symbol = ev.tenuto ? SymId.articTenutoAbove : SymId.articAccentAbove; mine[0].el.add(art); } catch (eart) {}
                }
            }
            if (only) for (j = 0; j < mine.length; j++) setWhite(i, mine[j].tick, true);
        }
        // notes before the rewritten part whose sound the change alters (the ἕλξις of Ζω looks ahead)
        var targets = Engine.chordTargets(els, view.mk, o);
        for (var tt in targets) {
            var tk2 = parseInt(tt);
            if (tk2 >= T0) continue;
            var pn = noteAt(i, tk2);
            if (!pn) continue;
            var hv = pn.accidental ? accNameOf(pn.accidentalType) : "", tp = targets[tt];
            var nowCents = (pn.pitch - cfg.paMidi) * 100 + pn.tuning + (Engine.ACC_CENTS[hv] || 0);
            var wantCents = (tp.midi - cfg.paMidi) * 100 + (cfg.microtones ? tp.cents : 0);
            if (Math.abs(nowCents - wantCents) > 1) applyPitch(pn, tp, only, tk2, i);
        }
        // neumes: one per character, on its first note; a martyria goes after the character before it
        var sz = sizesFor(i), pre = "", mi = 0, nNo = 0, lastHead = null, texts = {}, lastBefore = null;
        for (k = 0; k < els.length; k++) {
            var e = els[k];
            if (e.elementType === "Tempo") continue;              // 0.0.13.cla: written by placeTempi
            if (e.elementType === "Martyria") {
                var m = d.martyriae[mi++];
                if (!m) continue;
                var mg = Engine.martyriaGlyphs(m, sz);
                if (lastHead !== null) texts[lastHead] += " " + mg; else pre += mg + " " + Engine.backToNeume(sz);
                continue;
            }
            if (e.elementType !== "Note") continue;
            nNo++;
            var ht = heads[nNo];
            if (ht === undefined) { lastHead = null; pre = ""; continue; }
            if (e._gap) { texts[ht] = pre ? pre.replace(/ *$/, "") : ""; pre = ""; lastHead = null; if (ht < T0) lastBefore = ht; continue; }   // 0.0.13.cla: a gap keeps its rest without a sign
            texts[ht] = pre + Engine.neumeText(e);
            pre = "";
            lastHead = ht;
            if (ht < T0) lastBefore = ht;
        }
        for (var h in texts) { var hh = parseInt(h); if (hh >= T0 || hh === lastBefore) setNeume(i, hh, texts[h]); }
        // a new initial martyria stands before the character after it: where that character now starts
        var chg = [], nn2 = 0;
        for (k = 0; k < els.length; k++) {
            var ek = els[k];
            if (ek.elementType === "Note") { nn2++; continue; }
            if (ek.elementType !== "ModeKey") continue;
            var at2 = heads[nn2 + 1];
            if (at2 === undefined) at2 = ek._staffTick !== undefined ? ek._staffTick : null;
            if (at2 === null || at2 <= t0) continue;
            if (at2 >= T0) placeMartyriaAt(i, at2, ek);
            if (!chg.length || chg[chg.length - 1].tick !== at2) chg.push({ tick: at2, templateId: ek.templateId });
        }
        var occ = scfgCopy();
        occ.staves[normKey(i)].changes = chg;
        saveScoreCfg(occ);
        checkMeasures(i, T0, end, before);
        placeTempi(i, els, heads, t0, T0);                       // 0.0.13.cla: the tempo indications at their characters
        knownNow(i);
        kentimataSlurs(i);
        if (cfg.slurs && !only) writeSlurs(i, lin, wp, t0, rel);   // 0.0.13.cla: in the same command (one Undo), as the κεντήματα slurs
        commit();
        writeTies(i, wp, t0, rel);
        status = whatName(what) + loc(": written" + (rel > 0 ? " from tick " + T0 : " from the start of the text"), "· ἐγράφη" + (rel > 0 ? " ἀπὸ τοῦ " + T0 : " ἐξ ἀρχῆς τοῦ κειμένου")) + (wp.problems.length ? "  (" + wp.problems.join("; ") + ")" : "") + ".";
    }
    function midiFor(p, only, tick) {
        var m = displayFor(p, only).midi;
        if (!(m >= 0 && m <= 127)) throw new Error(loc("the note at tick " + tick + " would be out of range (" + m + ")", "ὁ φθόγγος ἐν τῷ " + tick + " ἐκτὸς ὁρίων ἂν ἦν (" + m + ")"));
        return m;
    }
    // 0.0.12.7.cla (Mike): the κεντήματα of a character of two notes are sung in one breath with the note before them: on the
    // staff a slur from that note to the note of the κεντήματα. Written inside the command that wrote the notes, and only
    // where slurs are written at all (Settings, after the slur test in Diagnostics); taken away when the character changes.
    function kentimataSlurs(i) {
        if (!cfg.slurs || isOnly(i)) return;
        var read = readStaff(i), comp = compute(i, read), want = {}, prevTick = null, q, k;
        for (q = 0; q < comp.merged.length; q++) {
            var e = comp.merged[q];
            if (e.elementType !== "Note" || e._ghost || !e._staff) continue;
            var ticks = e._atomTicks && e._atomTicks.length ? e._atomTicks : [e._staff.tick];
            var ka = Engine.kentimataAtom(e.quantitativeNeume);
            if (ka >= 0 && ka < ticks.length) {
                var a = ka > 0 ? ticks[ka - 1] : prevTick;
                if (a !== null && a < ticks[ka]) want[a + ":" + ticks[ka]] = true;
            }
            prevTick = ticks[ticks.length - 1];
        }
        var s = stOf(i), mine = s.kSlurs || (s.kSlurs = {}), have = slursOf(i);
        for (k in mine) if (!want[k] && have[k]) { try { removeElement(have[k]); } catch (er) { crumb("slur off: " + errText(er)); } delete mine[k]; }
        for (k in want) {
            if (have[k]) { mine[k] = true; continue; }
            var ab = k.split(":");
            try { addSlur(i, parseInt(ab[0]), parseInt(ab[1])); mine[k] = true; } catch (ea) { crumb("slur: " + errText(ea)); }
        }
    }
    function slursOf(i) {
        var out = {};
        try {
            var sp = curScore.spanners;
            for (var k = 0; k < sp.length; k++) {
                var s = sp[k];
                if (s.type !== Element.SLUR || !isTrackEl(s, i)) continue;
                var a = tickOf(s.spannerTick);
                out[a + ":" + (a + tickOf(s.spannerTicks))] = s;
            }
        } catch (e) { crumb("slurs: " + errText(e)); }
        return out;
    }
    // A plugin can add a slur only through a cursor, and MuseScore then keeps the cursor's segment as the slur's
    // parent (a slur has none of its own). The segment of the slur's first note is removed whenever the plugin
    // rewrites those notes, and the slur would keep pointing at it; the first segment of the staff stays.
    function slurCursor(i) { return cursorAt(i, 0); }
    function addSlur(i, a, b) {
        var sl = newElement(Element.SLUR);
        sl.spannerTick = fractionFromTicks(a);
        sl.spannerTicks = fractionFromTicks(b - a);
        slurCursor(i).add(sl);
    }
    // Byzantine only: slurs are hidden with the notes, and shown again with them
    function slursVisible(i, vis) {
        var sp = slursOf(i);
        for (var k in sp) { try { if (sp[k].visible !== vis) sp[k].visible = vis; } catch (e) { crumb("slur visible: " + errText(e)); } }
    }
    // 0.0.13.2.cla (Mike): the ὑφέν is a tie between the notes of two characters, each with its own note. The plugin
    // API cannot make a tie itself, so MuseScore's own "tie" action is used on the first note (the next note has the
    // same pitch, so MuseScore ties the two). It is a second step in Undo.
    function writeTies(i, wp, t0, rel) {
        if (!wp.tieAt || !wp.tieAt.length) return;
        var done = 0, k, missed = null, lost = [];
        // 0.1.2.cla: in note input MuseScore's tie command writes a new tied note over the next one (its character is
        // lost and the two read as one longer character). Note input is left first; the two notes stay as they are.
        try { cmd("escape"); } catch (e0) { crumb("tie: escape: " + errText(e0)); }
        for (k = 0; k < wp.tieAt.length; k++) {
            var ek = wp.tieAt[k], sp = wp.spans[ek];
            if (!sp || sp[0] < rel) continue;
            var ch = chordsIn(i, t0 + sp[0], t0 + sp[1]), last = null;
            for (var q = 0; q < ch.length; q++) if (ch[q].el.type === Element.CHORD) last = ch[q].el;
            if (!last || !last.notes || !last.notes.length) continue;
            var nt = last.notes[0];
            if (nt.tieForward) continue;
            try { curScore.selection.select(nt, false); cmd("tie"); if (!nt.tieForward) cmd("chord-tie"); } catch (e) { crumb("tie: " + errText(e)); }
            if (nt.tieForward) done++; else missed = nt;
            var nx = chordsIn(i, t0 + sp[1], t0 + sp[1] + 1), had = false;          // the next note keeps its character?
            for (var r = 0; r < nx.length; r++) if (nx[r].el.type === Element.CHORD && nx[r].el.lyrics) for (var ly = 0; ly < nx[r].el.lyrics.length; ly++) if (isOurs(nx[r].el.lyrics[ly])) had = true;
            if (!had) lost.push(t0 + sp[1]);
        }
        if (lost.length) {
            crumb("tie: the character after the tie was lost at " + lost.join(", "));
            tieMissed = loc("MuseScore wrote over the note after the tie: press Ctrl+Z on the computer, then add the hyphen again.",
                            "Τὸ MuseScore ἔγραψεν ἐπὶ τοῦ μετὰ τὴν σύζευξιν φθόγγου· πίεσον Ctrl+Z ἐν τῷ ὑπολογιστῇ καὶ πρόσθες πάλιν τὸ ὑφέν.");
        }
        if (done && !missed) { try { curScore.selection.clear(); } catch (e2) {} }
        if (done) knownNow(i);
        // MuseScore 4 can refuse its tie command to a plugin window: the note is left selected, T on the computer ties it
        if (missed) {
            crumb("tie: MuseScore did not make it");
            tieMissed = loc("MuseScore did not make the tie from the plugin. The note is selected: press T on the computer to tie it.",
                            "Τὸ MuseScore οὐκ ἐποίησε τὴν σύζευξιν ἐκ τοῦ πρόσθετου. Ὁ φθόγγος ἐπιλελεγμένος· πίεσον T ἐν τῷ ὑπολογιστῇ.");
        }
    }
    function writeSlurs(i, lin, wp, t0, rel) {
        var runs = [], s0 = -1, k;
        for (k = 0; k < lin.events.length; k++) {
            // 0.1.2.cla: a hyphen is a tie (writeTies), never a slur
            var hy = wp.tieAt && wp.tieAt.indexOf(k) >= 0;
            var link = (lin.events[k].slurToNext || (lin.events[k].tieToNext && !hy)) && !(wp.tiedAfter && wp.tiedAfter[k]);
            if (link && s0 < 0) s0 = k;
            if (!link && s0 >= 0) { runs.push([s0, k]); s0 = -1; }
        }
        runs = runs.filter(function (r) { return wp.spans[r[0]][0] >= rel; });
        if (!runs.length) return;
        for (k = 0; k < runs.length; k++) {                     // inside the caller's command
            try {
                var a = t0 + wp.spans[runs[k][0]][0], b = t0 + wp.spans[runs[k][1]][0];
                var sl = newElement(Element.SLUR);
                sl.spannerTick = fractionFromTicks(a);
                sl.spannerTicks = fractionFromTicks(b - a);
                slurCursor(i).add(sl);
            } catch (e) { say(false, "Slur", errText(e)); }
        }
    }

    // the palette
    // ================================================================== the palettes (as MuseScore's)
    function setCfgQuiet(key, value) { var c = {}; for (var k in cfg) c[k] = cfg[k]; c[key] = value; cfg = c; savePrefs(); }
    function palIsOpen(key) { return !(cfg.palOpen && cfg.palOpen[key] === false); }
    function palSetOpen(key, v) { var o = {}, c = cfg.palOpen || {}; for (var k in c) o[k] = c[k]; o[key] = v; setCfgQuiet("palOpen", o); }
    function palSetMore(key, v) { var o = {}; for (var k in palMore) o[k] = palMore[k]; o[key] = v; palMore = o; }
    function palSetEdit(key, v) { var o = {}; for (var k in palEdit) o[k] = palEdit[k]; o[key] = v; palEdit = o; if (v) palSetOpen(key, true); }
    function palKind(key) {
        if (key === "ison" || key === "up" || key === "down" || key === "rests") return "neume";
        if (key === "long" || key === "gorgon" || key === "argon") return "time";
        if (key === "barlines") return "barline";
        if (key === "beatCounts") return "beatcount";
        if (key === "isonLetters" || key === "parallagi" || key === "letters") return "letter";
        if (key === "acc" || key === "flat" || key === "sharp") return "acc";
        if (key === "fthorai" || key === "chroai" || key === "fdia" || key === "fchrom" || key === "fenh" || key === "fgen") return "fthora";
        return "expr";
    }
    function markOf(list, id) { for (var i = 0; i < list.length; i++) if (list[i].key === id) return list[i]; return null; }
    function palItem(key, id) {
        var kind = palKind(key), m;
        if (kind === "neume") {
            var rest = /^VareiaDotted/.test(id);
            return { id: id, glyph: Engine.neumeText({ elementType: "Note", quantitativeNeume: id }), tip: Engine.label(id, cfg.lang),
                     small: rest ? (id.replace("VareiaDotted", "") || "1") : Engine.stepsText(id) };
        }
        if (kind === "time") {
            m = markOf(Engine.TIME_MARKS, id);
            var nm = loc(m.en, m.grc), par = /\(([^)]*)\)\s*$/.exec(m.en);
            return { id: id, tip: nm, small: par ? par[1] : "",
                     glyph: Engine.neumeText(m.field === "timeNeume" ? { elementType: "Note", quantitativeNeume: id === "Klasma_Bottom" ? "Petasti" : "Oligon", timeNeume: id === "Klasma" ? "Klasma_Top" : id }
                                                                   : { elementType: "Note", quantitativeNeume: "Oligon", gorgonNeume: id === "Gorgon" ? "Gorgon_Top" : id }) };
        }
        if (kind === "letter") {
            m = markOf(Engine.LETTER_MARKS, id);
            var le = { elementType: "Note", quantitativeNeume: "Ison" };
            le[m.field] = id;
            return { id: id, tip: loc(m.en, m.grc) + loc("\nNothing is written on the staff.", "\nΟὐδὲν γράφεται ἐν τῷ πενταγράμμῳ."), small: "", glyph: Engine.neumeText(le) };
        }
        if (kind === "beatcount") {                                    // 0.0.13.3.cla: a plain number, as it stands after the barline
            return { id: id, tip: loc("Beat count: ", "Ἀριθμὸς χρόνων· ") + id + loc("\nIt goes right after the barline of the selected character (or of the one before it). Written by hand only; nothing is written on the staff.",
                                                       "\nΤίθεται εὐθὺς μετὰ τὴν διαστολὴν τοῦ ἐπιλελεγμένου χαρακτῆρος (ἢ τοῦ πρὸ αὐτοῦ). Γράφεται μόνον ὑπὸ σοῦ· οὐδὲν γράφεται ἐν τῷ πενταγράμμῳ."),
                     small: "", glyph: Engine.beatCountText(id) };
        }
        if (kind === "barline") {
            m = markOf(Engine.BARLINE_MARKS, id);
            return { id: id, tip: loc(m.en, m.grc), small: "", glyph: Engine.neumeText({ elementType: "Note", quantitativeNeume: "Oligon", measureBarRight: id }) };
        }
        if (kind === "acc") {
            m = markOf(Engine.ACCIDENTAL_MARKS, id);
            var mo = cfg.accidentalMoria[id], ms = (mo > 0 ? "+" : "") + mo;
            return { id: id, glyph: Engine.neumeText({ elementType: "Note", quantitativeNeume: "Ison", accidental: id }), tip: loc(m.en, m.grc) + " (" + ms + ")", small: ms };
        }
        if (kind === "fthora") {
            var F = Engine.FTHORAI[id], fn = F && F.note !== undefined ? Engine.greekNote(Engine.noteName(F.note), cfg.lang).replace(/[′″]/g, "") + (id === "DiatonicNiHigh" ? "′" : "") : "";
            var fsm = /^SoftChromatic/.test(id) ? loc("soft " + F.letter, "μαλ. " + F.letter) : (/^HardChromatic/.test(id) ? loc("hard " + fn, "σκλ. " + fn)
                    : (id === "GeneralSharp" ? "+2" : (id === "GeneralFlat" ? "−4" : fn)));
            return { id: id, glyph: Engine.fthoraGlyph(id), mark: true, letter: Engine.fthoraLetterGlyph(id), tip: Engine.fthoraName(id, cfg.lang) + "\n" + fthoraTip(id), small: fsm };
        }
        m = markOf(Engine.EXPRESSION_MARKS, id);
        return { id: id, small: "", tip: loc(m.en, m.grc) + (m.tipEn ? "\n" + loc(m.tipEn, m.tipGrc) : ""),
                 glyph: Engine.neumeText(id === "vareia" ? { elementType: "Note", quantitativeNeume: "Oligon", vareia: true }
                                         : (id === "Koronis" ? { elementType: "Note", quantitativeNeume: "Oligon", koronis: true }
                                         : (id === "Tie" ? { elementType: "Note", quantitativeNeume: "Oligon", tie: tieGlyph() }
                                         : (id === "Cross" ? { elementType: "Note", quantitativeNeume: "Oligon", cross: true }
                                                              : { elementType: "Note", quantitativeNeume: "Oligon", vocalExpressionNeume: m.glyphKey || id })))) };
    }
    function palItems(key, shown) {
        var rev = beatRev;                                             // 0.0.13.3.cla: your beat counts change the palette
        var ids = shown ? Engine.paletteShown(key, cfg.palette) : Engine.paletteHidden(key, cfg.palette);
        return ids.map(function (id) { return palItem(key, id); });
    }
    function palSearchItems() {
        var ids = Engine.paletteSearch(palSearch), out = [];
        for (var i = 0; i < ids.length; i++) out.push(palItem("up", ids[i]));
        return out;
    }
    function palAct(key, id) {
        var kind = palKind(key);
        if (kind === "neume") putNeume(id);
        else if (kind === "time") setTime(id);
        else if (kind === "beatcount") setBeatCount(id);
        else if (kind === "barline") setBarline(id);
        else if (kind === "letter") setLetter(id);
        else if (kind === "acc") setAccidental(id);
        else if (kind === "fthora") setFthora(id);
        else toggleExpr(id);
    }
    // a φθορά the selected note does not take (an enharmonic one away from Ζω, Βου, Γα; the γενικὴ ὕφεσις away
    // from Κε, the δίεσις away from Γα; the lower Νη on the upper Νη): its button is greyed
    property var offeredCache: ({ key: "", map: null })              // filled in place (no change signal: no binding loop)
    function palOff(key, id) {
        if (!view) return false;
        var mkSel = sel === -1 ? view.mk : ((sel >= 0 && sel < view.merged.length && view.merged[sel].elementType === "ModeKey") ? view.merged[sel] : null);
        if (mkSel) return palKind(key) === "fthora" && !Engine.mkFthoraOffered(mkSel, id);    // 0.0.12.7.cla: χρόαι and the enharmonic by the base
        if (sel < 0 || sel >= view.merged.length) return false;
        var e = view.merged[sel], mi = sel;
        if (e && e.elementType === "Martyria" && palKind(key) === "fthora") {      // a φθορά or χρόα on a martyria acts on the note it names: the character before it
            for (mi = sel - 1; mi >= 0 && !(view.merged[mi].elementType === "Note" && !view.merged[mi]._ghost); mi--) ;
            if (mi < 0) return false;
            e = view.merged[mi];
        }
        if (!e || e.elementType !== "Note") return false;
        if (palKind(key) === "time") {
            if ((key === "gorgon" || key === "argon") && !Engine.takesDividing(e.quantitativeNeume)) return true;   // 0.0.12.7.cla: not on the συνεχὲς ἐλαφρόν
            if (id === "Gorgon_Bottom") return !Engine.gorgonBelowAllowed(e.quantitativeNeume);
            return id === "Klasma_Bottom" && !Engine.klasmaBelowAllowed(e.quantitativeNeume);
        }
        if (palKind(key) !== "fthora") return false;
        var slot = mi === sel ? fthoraSlot() : 1;
        var ck = mi + "|" + slot + "|" + (view.read ? view.read.sig : "") + "|" + JSON.stringify(e) + "|" + JSON.stringify(view.mk);   // 0.0.12.7.cla: and the initial martyria, and the place
        if (offeredCache.key !== ck) { offeredCache.map = Engine.fthoraOffered([view.mk].concat(view.merged), mi + 1, dopts(), slot); offeredCache.key = ck; }
        return offeredCache.map ? offeredCache.map[id] === false : false;
    }
    function palLit(key, id) {
        var mke = (sel === -1 && view) ? view.mk : ((view && sel >= 0 && sel < view.merged.length && view.merged[sel].elementType === "ModeKey") ? view.merged[sel] : null);
        if (mke) return palKind(key) === "fthora" && String(mke.userFthora || "").replace(/_Top$/, "") === id;
        var e = selEl();
        if (e && e.elementType === "Martyria") return palKind(key) === "fthora" && String(e.fthora || "").replace(/_(Top|Bottom)(Secondary|Tertiary)?$/, "") === id;
        if (!e || e.elementType !== "Note") return false;
        var kind = palKind(key);
        if (kind === "neume") return e.quantitativeNeume === id;
        if (kind === "time") { var m = markOf(Engine.TIME_MARKS, id); return /_Bottom$/.test(id) ? String(e[m.field] || "") === id : String(e[m.field] || "").replace(/_Top$/, "") === id; }
        if (kind === "barline") return e.measureBarRight === id;
        if (kind === "acc") return e.accidental === id;
        if (kind === "fthora") return String((fthoraSlot() === 2 ? e.fthora2 : e.fthora) || "").replace(/_(Top|Bottom)(Secondary|Tertiary)?$/, "") === id;
        return hasExpr(e, id);
    }
    // show or hide one cell; "More" keeps the rest
    function palToggle(key, id) {
        var shown = Engine.paletteShown(key, cfg.palette), c = {}, k;
        if (cfg.palette) for (k in cfg.palette) c[k] = cfg.palette[k];
        var at = shown.indexOf(id);
        if (at >= 0) shown.splice(at, 1); else shown.push(id);
        c[key] = shown;
        setCfgQuiet("palette", c);
    }
    function palReset(key) {
        var c = {};
        if (cfg.palette) for (var k in cfg.palette) if (k !== key) c[k] = cfg.palette[k];
        setCfgQuiet("palette", c);
    }
    function palShowAll(key) {
        var c = {}, sec = Engine.paletteSection(key);
        if (cfg.palette) for (var k in cfg.palette) c[k] = cfg.palette[k];
        c[key] = sec ? sec.all.slice() : [];
        setCfgQuiet("palette", c);
    }
    function palCellMenuFor(key, id, shown) { palCellMenu.key = key; palCellMenu.cid = id; palCellMenu.shown = shown; palCellMenu.popup(); }
    function palHeadMenuFor(key, item) { palHeadMenu.key = key; palHeadMenu.popup(item, 0, item.height); }

    function putNeume(id) {
        edit("neume", function (els, k, ks) {
            if (!Engine.NEUME[id]) return null;
            // join to the selected character with a ὑφέν (experimental: leaps beyond the single characters)
            if (joinMode) {
                var je = selected(els, k);
                if (!je) { status = loc("Select the character to join to first.", "Ἐπίλεξον πρῶτον τὸν χαρακτῆρα πρὸς ὃν ἑνωθήσεται."); return null; }
                var jq = Engine.NEUME[id];
                if (jq.kind !== "pitch" || jq.spread.length !== 1 || Engine.NEUME[je.quantitativeNeume].spread.length !== 1) {
                    status = loc("Only characters of one note can be joined.", "Μόνον χαρακτῆρες ἑνὸς φθόγγου ἑνοῦνται."); return null;
                }
                je.compound = (je.compound || []).concat([id]);
                return { els: els, from: k, select: k };
            }
            var notes = ks.filter(function (q) { return els[q] && els[q].elementType === "Note"; });
            if (!notes.length && sel === -2 && caretTick >= 0) { var cq = chipAtTick(els, caretTick); if (cq >= 0) notes = [cq]; }
            if (notes.length) {
                if (Engine.NEUME[id].kind === "rest") {                  // a pause: its own rule (the following pauses stay; one pause for the rest)
                    var lastNw = null;
                    for (var n = notes.length - 1; n >= 0; n--) { var w = overwriteChar(els, notes[n], id); if (!lastNw) lastNw = w; }
                    var li = els.indexOf(lastNw);
                    return { els: els, from: notes[0], select: li + 1, after: li, count: notes.length };
                }
                // 0.0.12.7.cla: a character is written over the time it takes, from the first selected one, as MuseScore
                // writes over notes: two notes selected and a character of two notes of the same length replace them;
                // with other lengths it replaces what it reaches, and what is left of the last one it reaches becomes a pause
                var ov = overwriteSpan(els, notes[0], id), lo = els.indexOf(ov.nw);
                var r = { els: els, from: notes[0], select: lo + 1, after: lo };
                if (ov.timeKept && cfg.afterWrite === "staff") r.span = { start: ov.start, end: ov.end, only: true };
                return r;
            }
            var at = insertAt(ks.length ? ks[ks.length - 1] : k);
            var gp = gapBefore(els, at);
            els.splice(at, 0, { elementType: "Note", quantitativeNeume: id });
            if (gp) { els.splice(gp.at, 0, gp.el); at++; }
            return { els: els, from: gp ? gp.at : at, select: at + 1, after: at };
        });
    }
    // 0.0.13.cla: a character written on a beat past the end of the text (or right after an initial martyria placed
    // there) starts on that beat: the rests before it are kept as a gap, nothing is drawn back to the last character.
    // Returns { at, el } (the gap to put in at index at) or null.
    function gapBefore(els, at) {
        var target = -1, gapAt = at;
        if (sel === -2 && caretTick >= 0 && caretOnRest()) target = caretTick;
        var pk = els[at - 1];
        if (pk && pk.elementType === "ModeKey" && pk._staffTick !== undefined && pk._staffTick !== null) { target = pk._staffTick; gapAt = at - 1; }
        if (target < 0) return null;
        for (var j = at; j < els.length; j++) if (els[j].elementType === "Note") return null;   // only at the end of the text
        var prevEnd = (staffCfg(act) && staffCfg(act).startTick) || 0, any = false;
        for (var q = 0; q < gapAt; q++) {
            var e = els[q];
            if (e.elementType !== "Note") continue;
            any = true;
            if (e._staff) prevEnd = e._staff.tick + e._staff.ticks;
            else return null;                                            // the text before it is not on the staff yet
        }
        if (!any || target <= prevEnd) return null;
        return { at: gapAt, el: { elementType: "Note", quantitativeNeume: "VareiaDotted", _gap: true, _gapBeats: (target - prevEnd) / beatTicksAt(prevEnd) } };
    }
    function insertAt(k) {
        if (k >= 0) return k + 1;
        if (sel === -1) return 0;
        var els = view.merged.filter(function (e) { return !e._ghost; });
        if (caretTick < 0) return els.length;
        var n = 0;
        for (var i = 0; i < els.length; i++) {
            var tk = els[i]._staff ? els[i]._staff.tick : (els[i]._staffTick !== undefined ? els[i]._staffTick : null);
            if (tk !== null && (tk < caretTick || (els[i].elementType === "Tempo" && tk === caretTick))) n = i + 1;   // 0.0.13.1.cla: after an indication on that beat
        }
        return n;
    }
    // the character of the ghost-free copy that holds tick t (it starts there or is sounding over it), or -1
    function chipAtTick(els, t) {
        for (var i = 0; i < els.length; i++) {
            var e = els[i];
            if (e.elementType !== "Note" || !e._staff) continue;
            if (t >= e._staff.tick && t < e._staff.tick + e._staff.ticks) return i;
        }
        return -1;
    }
    function isPause(e) { var n = e && Engine.NEUME[e.quantitativeNeume]; return !!(n && n.kind === "rest"); }
    // the length of a character in beats: as it stands on the staff, or as it would be written
    function beatsOfChar(e) {
        if (e._staff) return e._staff.ticks / beatTicksAt(e._staff.tick);
        try {
            var d = Engine.derive([view.mk, e], dopts()), sum = 0;
            for (var i = 0; i < d.atoms.length; i++) if (!d.atoms[i].ghost) sum += d.atoms[i].beats;
            return sum > 0 ? sum : 1;
        } catch (x) { return 1; }
    }
    function whole(x) { return Math.abs(x - Math.round(x)) < 1e-6; }
    // a pause of n beats: one character up to 4 beats, more characters above that; none when n is not a whole number of beats
    function pausesFor(n) {
        var out = [];
        if (!whole(n) || n < 0.5) return out;
        n = Math.round(n);
        while (n > 0) { var m = Math.min(4, n); out.push({ elementType: "Note", quantitativeNeume: m === 1 ? "VareiaDotted" : "VareiaDotted" + m }); n -= m; }
        return out;
    }
    // write character id over the character q: it takes the place of the old one with the old one's time sign, accidental, φθορά
    // and expression; what is left of the old one's time becomes ONE pause; what the new one needs more is taken from the pauses
    // right after it (a pause chosen too long steps down to the next shorter that fits); other characters are pushed, not overwritten
    // 0.0.13.3.cla (Mike): a γοργόν above stays above and one below stays below (where the character takes it below)
    function gorgonKept(g, id) { return g === "Gorgon_Bottom" && !Engine.gorgonBelowAllowed(id) ? "Gorgon_Top" : g; }
    function overwriteChar(els, q, id) {
        var old = els[q], nw = { elementType: "Note", quantitativeNeume: id };
        var newPause = Engine.NEUME[id].kind === "rest";
        if (!newPause) {
            if (old.timeNeume) nw.timeNeume = /^Klasma/.test(old.timeNeume) ? Engine.klasmaFor(id) : old.timeNeume;
            if (old.gorgonNeume) nw.gorgonNeume = gorgonKept(old.gorgonNeume, id);
            if (old.accidental) nw.accidental = old.accidental;
            if (old.fthora) nw.fthora = old.fthora;
            if (old.vareia) nw.vareia = true;
            if (old.vocalExpressionNeume) nw.vocalExpressionNeume = old.vocalExpressionNeume;
        }
        if (old.koronis) nw.koronis = true;
        if (old.measureBarRight) nw.measureBarRight = old.measureBarRight;
        var O = beatsOfChar(old), N = beatsOfChar(nw), j, avail = 0;     // (nw has no place on the staff yet: its length is what it would take)
        if (newPause && N > O + 1e-6) {                                  // too long a pause: the next shorter that fits
            for (j = q + 1; j < els.length && isPause(els[j]); j++) avail += beatsOfChar(els[j]);
            var m = Math.round(N);
            while (m > 1 && m - O > avail + 1e-6) m--;
            if (m < Math.round(O)) m = Math.max(1, Math.round(O));
            nw.quantitativeNeume = m === 1 ? "VareiaDotted" : "VareiaDotted" + m;
            N = m;
        }
        // Keep only the score position/mapping. A palette choice is a new spelling, so do not inherit
        // the old character's _mismatch/_fromScore diagnostics that would prevent staff pitches being rewritten.
        for (var key in old) if (["_staff", "_role", "_parts", "_atomTicks"].indexOf(key) >= 0) nw[key] = old[key];
        var put = [nw];
        if (N < O - 1e-6) put = put.concat(pausesFor(O - N));            // what is left of the old time: ONE pause
        else if (N > O + 1e-6 && !newPause && isPause(old)) {            // a note over a short rest replaces the next needed beats too
            var need = N - O;
            for (j = q + 1; need > 1e-6 && j < els.length; ) {
                if (els[j].elementType === "ModeKey") break;
                var span = beatsOfChar(els[j]);
                if (span <= need + 1e-6) { need -= span; els.splice(j, 1); }
                else { var remainder = pausesFor(span - need); need = 0; Array.prototype.splice.apply(els, [j, 1].concat(remainder)); }
            }
        } else if (N > O + 1e-6) {                                       // more time: only following pauses give it
            var need = N - O;
            for (j = q + 1; need > 1e-6 && j < els.length && isPause(els[j]); ) {
                var bj = beatsOfChar(els[j]);
                if (bj <= need + 1e-6) { need -= bj; els.splice(j, 1); }
                else { var rest = pausesFor(bj - need); need = 0; Array.prototype.splice.apply(els, [j, 1].concat(rest)); j += rest.length; }
            }
        }
        Array.prototype.splice.apply(els, [q, 1].concat(put));
        return nw;
    }
    // 0.0.12.7.cla: write character id from the character q on, over as many beats as it takes (the characters it reaches are
    // replaced; what is left of the last one becomes ONE pause; nothing after it moves). It keeps the accidental, φθορά and
    // expression of the character it starts on, and that one's time sign only when both have the same number of notes.
    // 0.0.13.cla: the time it takes from the character before it (a syneches elaphron, a gorgon) is counted too.
    // Returns { nw, start, end, timeKept }: the ticks written over, and whether the rest of the text keeps its place.
    function overwriteSpan(els, q, id) {
        var old = els[q], nw = { elementType: "Note", quantitativeNeume: id };
        var same = Engine.NEUME[old.quantitativeNeume] && Engine.NEUME[old.quantitativeNeume].spread.length === Engine.NEUME[id].spread.length;
        if (!isPause(old)) {
            if (same && old.timeNeume) nw.timeNeume = /^Klasma/.test(old.timeNeume) ? Engine.klasmaFor(id) : old.timeNeume;
            if (same && old.gorgonNeume && Engine.takesDividing(id)) nw.gorgonNeume = gorgonKept(old.gorgonNeume, id);
            if (old.accidental) nw.accidental = old.accidental;
            if (old.fthora) nw.fthora = old.fthora;
            if (same && old.fthora2 && Engine.hasSecondFthora(id)) nw.fthora2 = old.fthora2;
            if (old.vareia) nw.vareia = true;
            if (old.vocalExpressionNeume) nw.vocalExpressionNeume = old.vocalExpressionNeume;
        }
        if (old.koronis) nw.koronis = true;
        if (old.measureBarRight) nw.measureBarRight = old.measureBarRight;
        for (var key in old) if (["_staff", "_role", "_parts", "_atomTicks"].indexOf(key) >= 0) nw[key] = old[key];
        els[q] = nw;
        var a = q;
        for (var pq = q - 1; pq >= 0; pq--) { if (els[pq].elementType === "ModeKey") break; if (els[pq].elementType === "Note") { if (els[pq]._staff) a = pq; break; } }
        var f = fitTime(els, a, q);
        if (!f) return { nw: nw, start: -1, end: -1, timeKept: false };
        return { nw: nw, start: f.start, end: f.end, timeKept: f.kept };
    }
    // a rest of x beats: pauses for whole beats, otherwise a gap (a rest with no sign)
    function restsFor(x) {
        if (x < 1e-6) return [];
        if (whole(x)) return pausesFor(x);
        return [{ elementType: "Note", quantitativeNeume: "VareiaDotted", _gap: true, _gapBeats: x }];
    }
    // the beats the characters a..b of els take, in that text
    function beatsRange(els, a, b) {
        var n0 = 0, n1 = 0, k;
        for (k = 0; k <= b; k++) if (els[k].elementType === "Note") { if (k < a) n0++; n1++; }
        var d = Engine.derive([view.mk].concat(els), dopts()), sum = 0;
        for (k = 0; k < d.atoms.length; k++) if (d.atoms[k].n > n0 && d.atoms[k].n <= n1 && !d.atoms[k].ghost) sum += d.atoms[k].beats;
        return sum;
    }
    // 0.0.13.cla: the characters a..b were changed (a time sign, a character written over them): everything after them keeps
    // its place. Time they no longer take becomes pauses (a gap where it is not whole beats); time they take more is taken
    // from the characters after them, which are written over (what is left of the last one becomes a pause). A martyria in
    // the way stays; an initial martyria stops it. Returns { start, end, kept } (the ticks rewritten) or null when the
    // characters are not on the staff.
    function fitTime(els, a, b, span) {
        var start = null, end = null, q;
        if (span) { start = span.start; end = span.end; }
        else for (q = a; q <= b; q++) {
            var e = els[q];
            if (e.elementType !== "Note") continue;
            if (!e._staff) return null;
            if (start === null) start = e._staff.tick;
            end = e._staff.tick + e._staff.ticks;
        }
        if (start === null) return null;
        var bt = beatTicksAt(start);
        for (var round = 0; round < 64; round++) {
            var O = (end - start) / bt, N = beatsRange(els, a, b);
            if (Math.abs(N - O) < 1e-6) return { start: start, end: end, kept: true };
            if (N < O) {
                var r = restsFor(O - N), lastBar = els[b].measureBarRight;
                if (lastBar && r.length) { delete els[b].measureBarRight; r[r.length - 1].measureBarRight = lastBar; }
                Array.prototype.splice.apply(els, [b + 1, 0].concat(r));
                return { start: start, end: end, kept: true };
            }
            var j = b + 1;
            while (j < els.length && els[j].elementType === "Martyria") j++;
            if (j >= els.length || els[j].elementType !== "Note" || !els[j]._staff) return { start: start, end: end, kept: false };
            var nx = els[j], bj = nx._staff.ticks / bt, need = N - O;
            end = nx._staff.tick + nx._staff.ticks;
            if (nx.measureBarRight) els[b].measureBarRight = nx.measureBarRight;
            els.splice(j, 1);
            if (bj > need + 1e-6) {                                       // only part of it is needed: the rest of it a pause
                var rem = restsFor(bj - need);
                if (rem.length && els[b].measureBarRight) { rem[rem.length - 1].measureBarRight = els[b].measureBarRight; delete els[b].measureBarRight; }
                Array.prototype.splice.apply(els, [j, 0].concat(rem));
                return { start: start, end: end, kept: true };
            }
        }
        return { start: start, end: end, kept: false };
    }
    // the beats character q of els takes, in that text
    function beatsAt(els, q) {
        try {
            var n = 0, k;
            for (k = 0; k <= q; k++) if (els[k].elementType === "Note") n++;
            var d = Engine.derive([view.mk].concat(els), dopts()), sum = 0;
            for (k = 0; k < d.atoms.length; k++) if (d.atoms[k].n === n && !d.atoms[k].ghost) sum += d.atoms[k].beats;
            return sum;
        } catch (x) { return beatsOfChar(els[q]); }
    }
    function selected(els, k) { return (k >= 0 && els[k] && els[k].elementType === "Note") ? els[k] : null; }
    // the selected characters (notes, not martyriae); a message when there are none
    function selectedNotes(els, ks) {
        var out = ks.filter(function (q) { return els[q] && els[q].elementType === "Note"; });
        if (!out.length) status = loc("Select a character first.", "Ἐπίλεξον πρῶτον χαρακτῆρα.");
        return out;
    }
    function nextNote(els, q) { for (var j = q + 1; j < els.length; j++) if (els[j].elementType === "Note") return els[j]; return null; }
    // on several characters: if all of them already have it, it is taken off all of them, otherwise put on all
    function setTime(key) {
        var refused = false, firstOnly = false;
        edit("time sign", function (els, k, ks) {
            var qs = selectedNotes(els, ks);
            if (!qs.length) return null;
            // 0.1.2.cla (Mike): with several notes selected only the first takes the time sign (a failsafe)
            if (qs.length > 1) { qs = [qs[0]]; ks = [qs[0]]; firstOnly = true; }
            var T = null, q, e, v;
            for (var i = 0; i < Engine.TIME_MARKS.length; i++) if (Engine.TIME_MARKS[i].key === key) T = Engine.TIME_MARKS[i];
            var gOld = Engine.gorgonCoverage(els, qs[0], null, dopts());
            function want(e2, q3) {
                if (T.field === "timeNeume") return (key === "Klasma" || (key === "Klasma_Bottom" && !Engine.klasmaBelowAllowed(e2.quantitativeNeume))) ? Engine.klasmaFor(e2.quantitativeNeume) : key;
                // 0.0.13.3.cla (Mike): the γοργόν goes where you chose it: the upper button above, the lower one below
                // (below only where the character takes it below; the font has no place for it under the others)
                if (key === "Gorgon") return "Gorgon_Top";
                if (key === "Gorgon_Bottom") { if (Engine.gorgonBelowAllowed(e2.quantitativeNeume)) return "Gorgon_Bottom"; refused = true; return "Gorgon_Top"; }
                return key;
            }
            var all = key !== "none";
            for (q = 0; all && q < qs.length; q++) { e = els[qs[q]]; if (e[T.field] !== want(e, qs[q])) all = false; }
            for (q = 0; q < qs.length; q++) {
                e = els[qs[q]];
                if (key === "none") { delete e.timeNeume; delete e.gorgonNeume; continue; }
                if (T.field === "gorgonNeume" && !Engine.takesDividing(e.quantitativeNeume)) { delete e.gorgonNeume; continue; }   // 0.0.12.7.cla
                if (all) delete e[T.field]; else e[T.field] = want(e, qs[q]);
            }
            // A γοργόν-family sign can divide time across the carrier and several following notes. Include its full
            // old and new span so fitting preserves the score's later positions (including an incoming implicit γοργόν).
            var a = qs[0];
            for (var pq = qs[0] - 1; pq >= 0; pq--) { if (els[pq].elementType === "ModeKey") break; if (els[pq].elementType === "Note") { if (els[pq]._staff) a = pq; break; } }
            var b = qs[qs.length - 1], gNew = Engine.gorgonCoverage(els, qs[0], null, dopts()), gc;
            function includeGorgon(cov) { if (cov) { a = Math.min(a, cov.start); b = Math.max(b, cov.end); } }
            includeGorgon(gOld);
            includeGorgon(gNew);
            for (var gi = qs[0] + 1; gi < els.length; gi++) {
                if (els[gi].elementType === "ModeKey") break;
                if (els[gi].elementType !== "Note") continue;
                gc = Engine.gorgonCoverage(els, gi, null, dopts());
                if (gc && gc.start <= qs[0] && gc.end >= qs[0]) includeGorgon(gc);
                break;
            }
            var n0 = els.length, f = fitTime(els, a, b);
            var r = { els: els, from: a, select: ks[0], selectTo: ks[ks.length - 1], count: qs.length };
            if (f && f.kept && cfg.afterWrite === "staff") r.span = { start: f.start, end: f.end, only: true };
            return r;
        });
        if (firstOnly) status += loc("  Several notes were selected: only the first takes the time sign.", "  Πλειόνων φθόγγων ἐπιλελεγμένων· μόνον ὁ πρῶτος λαμβάνει τὸ σημεῖον χρόνου.");
        if (refused) status += loc("  This character takes the γοργόν only above: written above.", "  Ὁ χαρακτὴρ οὗτος δέχεται τὸ γοργὸν μόνον ἄνω· ἐγράφη ἄνω.");
    }
    function setBarline(key) {
        edit("barline", function (els, k, ks) {
            var qs = selectedNotes(els, ks);
            if (!qs.length) return null;
            var all = true;
            for (var q = 0; q < qs.length; q++) if (els[qs[q]].measureBarRight !== key) all = false;
            for (q = 0; q < qs.length; q++) {
                if (all) delete els[qs[q]].measureBarRight;
                else els[qs[q]].measureBarRight = key;
            }
            return { els: els, from: qs[0], select: ks[0], selectTo: ks[ks.length - 1], count: qs.length };
        });
    }
    // 0.0.13.3.cla (Mike): the beat count of a bar goes right after a barline, not on a character: on the selected
    // character when it carries the barline, or else on the character before it that does (the barline before the
    // selected one). Written by hand only; the plugin never counts. The same number again takes it away.
    function setBeatCount(key) {
        key = Engine.normBeatCount(key);
        if (!key) return;
        edit("barline", function (els, k, ks) {
            var qs = selectedNotes(els, ks);
            if (!qs.length) return null;
            var on = [], q, p;
            for (q = 0; q < qs.length; q++) if (els[qs[q]].measureBarRight) on.push(qs[q]);
            if (!on.length) {
                for (p = qs[0] - 1; p >= 0; p--) {
                    if (els[p].elementType === "ModeKey") break;
                    if (els[p].elementType === "Note") { if (els[p].measureBarRight) on.push(p); break; }
                }
            }
            if (!on.length) { status = loc("A beat count goes right after a barline: put a barline first.", "Ὁ ἀριθμὸς τῶν χρόνων τίθεται εὐθὺς μετὰ τὴν διαστολήν· θὲς πρῶτον διαστολήν."); return null; }
            var all = true;
            for (q = 0; q < on.length; q++) if (els[on[q]].beatCount !== key) all = false;
            for (q = 0; q < on.length; q++) { if (all) delete els[on[q]].beatCount; else els[on[q]].beatCount = key; }
            return { els: els, from: on[0], select: ks[0], selectTo: ks[ks.length - 1], count: on.length };
        });
    }
    // 0.0.13.3.cla: your own beat counts, for every score: byz-beatcounts.json in the plugin folder (nothing else is in it)
    property int beatRev: 0
    property string beatRaw: ""
    function beatFile() { return pluginDir() + "byz-beatcounts.json"; }
    function loadBeatCounts() {
        var txt = "";
        try { var f = fileIO(); f.source = beatFile(); txt = f.read() || ""; } catch (e) { txt = ""; }
        if (txt === beatRaw && beatRev > 0) return;
        beatRaw = txt;
        var list = [];
        try { if (txt && txt.length > 2) { var o = JSON.parse(txt); list = o.counts || []; } } catch (e2) { crumb("beat counts not read: " + errText(e2)); }
        Engine.setUserBeatCounts(list);
        beatRev++;
    }
    function saveBeatCounts() {
        var txt = JSON.stringify({ format: "byz-beatcounts/1", counts: Engine.userBeatCounts() });
        try { var f = fileIO(); f.source = beatFile(); f.write(txt); beatRaw = txt; } catch (e) { crumb("beat counts not written: " + errText(e)); }
    }
    function palCanCreate(key) { return key === "beatCounts"; }
    function palCreate(key) { if (key === "beatCounts") { beatDialog.text = ""; beatDialog.open(); } }
    function createBeatCount(text) {
        var id = Engine.normBeatCount(text);
        if (!id || id === "0") { status = loc("Type a number of beats (1 or more).", "Γράψον ἀριθμὸν χρόνων (1 ἢ πλείονας)."); return false; }
        var list = Engine.userBeatCounts();
        if (Engine.BEAT_COUNTS.indexOf(id) < 0 && list.indexOf(id) < 0) { list.push(id); Engine.setUserBeatCounts(list); saveBeatCounts(); }
        // it shows in the palette, also when you chose what the palette shows
        if (cfg.palette && cfg.palette.beatCounts && cfg.palette.beatCounts.indexOf(id) < 0) {
            var pal = {}, kk;
            for (kk in cfg.palette) pal[kk] = cfg.palette[kk];
            pal.beatCounts = cfg.palette.beatCounts.concat([id]);
            setCfgQuiet("palette", pal);
        }
        beatRev++;
        status = loc("Beat count added to the palette: ", "Ὁ ἀριθμὸς χρόνων προσετέθη εἰς τὴν παλέταν· ") + id + ".";
        return true;
    }
    // 0.1.0 (Mike): only the beat counts you made can be deleted (from the palette and from every score's palette);
    // the ones already written in a score stay there
    function isUserBeatCount(id) { var r = beatRev; return Engine.userBeatCounts().indexOf(String(id)) >= 0; }
    function deleteBeatCount(id) {
        id = String(id);
        var list = Engine.userBeatCounts(), k = list.indexOf(id);
        if (k < 0) { status = loc("Only the beat counts you made can be deleted.", "Μόνον οἱ ἀριθμοὶ χρόνων οὓς ἐποίησας διαγράφονται."); return false; }
        list.splice(k, 1); Engine.setUserBeatCounts(list); saveBeatCounts();
        if (cfg.palette && cfg.palette.beatCounts && cfg.palette.beatCounts.indexOf(id) >= 0) {
            var pal = {}, kk;
            for (kk in cfg.palette) pal[kk] = cfg.palette[kk];
            pal.beatCounts = cfg.palette.beatCounts.filter(function (x) { return x !== id; });
            setCfgQuiet("palette", pal);
        }
        beatRev++;
        status = loc("Beat count deleted from the palette: " + id + ". Where it is already written in a score, it stays.",
                     "Ὁ ἀριθμὸς χρόνων διεγράφη ἐκ τῆς παλέτας· " + id + ". Ὅπου ἤδη γέγραπται ἐν παρτιτούρᾳ, μένει.");
        return true;
    }
    // ================================================================== 0.1.0: the remote palette
    // A phone, tablet or another computer on the same Wi-Fi as a palette. The helper remote/byz-remote.py serves the
    // page and hands its taps over through files in the plugin folder: byz-remote.json (the helper: its address and
    // QR code, "still running"), byz-remote-in.json (the taps), byz-remote-pal.json and byz-remote-live.json (written
    // here: the palettes as in this window; what the plugin says, the taps done, Stop). The window is never brought up
    // by it (Mike): a minimised window stays minimised.
    property var remote: ({ running: false, url: "", address: "", qr: [], devices: 0, taps: 0 })
    property var remoteIO: null
    property string remoteRaw: ""
    property string remoteSession: ""
    property int remoteApplied: 0
    property string remotePalKey: ""
    property int remotePalRev: 0
    property string remoteLiveBody: ""
    property double remoteLiveAt: 0
    property double remoteStopAt: 0
    property int remoteN: 0
    function rio() { if (!remoteIO) remoteIO = fileIO(); return remoteIO; }
    function remoteRead(name) { var f = rio(); f.source = pluginDir() + name; var t = f.read(); return t ? String(t) : ""; }
    function remoteWrite(name, text) { var f = rio(); f.source = pluginDir() + name; try { f.write(text); } catch (e) { crumb("remote write: " + errText(e)); } }
    function remotePoll() {
        remoteN++;
        if (!remote.running && remoteN % 3 !== 0) return;           // not running: looked at every 1.2 s
        var raw = remoteRead("byz-remote.json"), info = null;
        if (raw) { try { info = JSON.parse(raw); } catch (e) { info = null; } }
        var on = !!(info && info.running && Date.now() - (info.alive || 0) < 7000);
        if (on && remoteStopAt && info.started < remoteStopAt) on = false;      // stopped from here: not running any more
        if (!on && remoteStopAt && Date.now() - remoteStopAt > 15000) remoteStopAt = 0;
        var r = on ? { running: true, url: info.url || "", address: info.address || "", qr: info.qr || [], devices: info.devices || 0, taps: info.taps || 0 }
                   : { running: false, url: "", address: "", qr: [], devices: 0, taps: 0 };
        var rs = JSON.stringify(r);
        if (rs !== remoteRaw) { remoteRaw = rs; remote = r; if (on) remotePalKey = ""; }
        if (!on) { if (remoteStopAt) remoteLive(); return; }
        if (remoteUndoCheck && !busy) remoteUndoCheckNow();
        if (curScore && !busy) remoteTaps();
        remotePal();
        if (remote.devices > 0 && remoteN % 2 === 0) { try { remoteForms(); } catch (ef) { crumb("remote forms: " + errText(ef)); } }
        remoteLive();
    }
    // the taps of the page, in their order; one older than 10 s is dropped (the plugin was busy or not open)
    function remoteTaps() {
        var raw = remoteRead("byz-remote-in.json"), q = null;
        if (!raw) return;
        try { q = JSON.parse(raw); } catch (e) { return; }
        if (!q || !q.cmds) return;
        if (q.session !== remoteSession) { remoteSession = q.session || ""; remoteApplied = 0; }
        for (var i = 0; i < q.cmds.length; i++) {
            var c = q.cmds[i];
            if (!c || !(c.seq > remoteApplied)) continue;
            remoteApplied = c.seq;
            if (Date.now() - (c.at || 0) > 10000) continue;
            try { remoteDo(c); } catch (e2) { crumb("remote tap: " + errText(e2)); }
            if (busy) break;
        }
    }
    function remoteSectionOk(key, id) {
        var tabsK = ["characters", "time", "accidentals", "fthorai"];
        for (var t = 0; t < tabsK.length; t++) {
            var ss = Engine.paletteSections(tabsK[t]);
            for (var k = 0; k < ss.length; k++) if (ss[k].key === key) return ss[k].all.indexOf(id) >= 0;
        }
        return false;
    }
    // 0.1.2.cla: Undo and Redo go through MuseScore's cmd(); MuseScore 4 can refuse it to a plugin window. Checked on
    // the next tick: if the score did not change, the page is told so.
    property var remoteUndoCheck: null
    function remoteUndoCheckNow() {
        var u = remoteUndoCheck; remoteUndoCheck = null;
        if (!u || !act) return;
        var now = ""; try { now = readStaff(act).sig; } catch (e) { return; }
        if (now === u.sig) status = u.redo ? loc("MuseScore did not carry out Redo from the plugin. Use Ctrl+Y on the computer.", "Τὸ MuseScore οὐκ ἐξετέλεσε τὴν Ἐπανάληψιν ἐκ τοῦ πρόσθετου. Χρῆσαι Ctrl+Y ἐν τῷ ὑπολογιστῇ.")
                                           : loc("MuseScore did not carry out Undo from the plugin. Use Ctrl+Z on the computer.", "Τὸ MuseScore οὐκ ἐξετέλεσε τὴν Ἀναίρεσιν ἐκ τοῦ πρόσθετου. Χρῆσαι Ctrl+Z ἐν τῷ ὑπολογιστῇ.");
        crumb("remote " + (u.redo ? "redo" : "undo") + (now === u.sig ? ": the score did not change" : ": done"));
    }
    function remoteDo(c) {
        crumb("remote tap: " + JSON.stringify(c));
        if (c.a === "pal") {
            if (!remoteSectionOk(c.sec, c.id)) return;
            if (palOff(c.sec, c.id)) { status = loc("This sign is not offered on the selected note.", "Τὸ σημεῖον τοῦτο οὐ προσφέρεται ἐπὶ τοῦ ἐπιλελεγμένου φθόγγου."); return; }
            palAct(c.sec, c.id);
        } else if (c.a === "beat") createBeatCount(String(c.n));
        else if (c.a === "ctl") remoteCtl(c);
        else if (c.a === "echos") remoteEchos(c);
        else if (c.a === "tempo") { var tu = Number(c.unit); if (tempoUnits.some(function (u) { return Math.abs(u.unit - tu) < 1e-6; })) { tempoPick = tu; setTempo(tu); } }
        else if (c.a === "tempoPick") { var tp = Number(c.unit); if (tempoUnits.some(function (u) { return Math.abs(u.unit - tp) < 1e-6; })) tempoPick = tp; }
        else if (c.a === "tempoShow") setTempoShown(!!c.on);
        else if (c.a === "act") {
            var w = c.what;
            if (w === "martyria") addMartyria();
            else if (w === "snap") snapToScale();
            else if (w === "prev") moveSel(-1);
            else if (w === "next") moveSel(1);
            else if (w === "delete") deleteSel();
            else if (w === "undo" || w === "redo") {
                var sig0 = ""; try { sig0 = act ? readStaff(act).sig : ""; } catch (e0) {}
                cmd(w);
                remoteUndoCheck = { sig: sig0, redo: w === "redo" };
            }
            else if (w === "notime") setTime("none");
            else if (w === "noacc") setAccidental("none");
            else if (w === "nofthora") setFthora("none");
        }
    }
    // the palettes as in this window (tabs Tones, Time · Expression · Bars, Accidentals · Phthorai): written again
    // only when something they show changes
    function remotePal() {
        var key = [cfg.lang, JSON.stringify(cfg.palette || {}), JSON.stringify(cfg.palOpen || {}), beatRev, JSON.stringify(cfg.accidentalMoria || {}),
                   cfg.tieGlyph, act, sel, chips.length, view ? view.merged.length : 0, tempoPick, cfg.showTempo].join("|");
        if (key === remotePalKey) return;
        remotePalKey = key;
        var secs = function (tabKeys) {
            var out = [];
            for (var t = 0; t < tabKeys.length; t++) {
                var ss = Engine.paletteSections(tabKeys[t]);
                for (var k = 0; k < ss.length; k++) {
                    var sk = ss[k].key;
                    var conv = function (it) { return { id: it.id, g: it.glyph || "", s: it.small || "", tip: it.tip || "", l: it.letter || "", m: !!it.mark, off: palOff(sk, it.id) }; };
                    out.push({ key: sk, title: loc(ss[k].en, ss[k].grc), open: palIsOpen(sk), create: !!ss[k].create,
                               shown: palItems(sk, true).map(conv), hidden: palItems(sk, false).map(conv) });
                }
            }
            return out;
        };
        var snapA = { what: "snap", icon: "♮", text: loc("Snap to scale", "Προσαρμογὴ εἰς τὴν κλίμακα") };
        var pal = { format: "byz-remote-pal/1", rev: ++remotePalRev, lang: cfg.lang,
            ui: { more: loc("More", "Πλείονα"), less: loc("Less", "Ἐλάσσονα"), create: loc("Create +", "Νέος +"), createAsk: loc("Beat count (a number):", "Ἀριθμὸς χρόνων (ἀριθμός)·"),
                  undo: loc("Undo", "Ἀναίρεσις"), redo: loc("Redo", "Ἐπανάληψις"),
                  noLink: loc("Not connected to the computer. Is the remote palette still running there, and is this device on the same Wi-Fi?", "Οὐ συνδεδεμένον μετὰ τοῦ ὑπολογιστοῦ. Ἔτι τρέχει ἐκεῖ ἡ παλέτα ἐξ ἀποστάσεως, καὶ εἶναι ἡ συσκευὴ αὕτη ἐν τῷ αὐτῷ Wi-Fi;"),
                  closed: loc("The plugin window is closed in MuseScore. Open it (it may stay minimised).", "Τὸ παράθυρον τοῦ πρόσθετου εἶναι κεκλεισμένον ἐν τῷ MuseScore. Ἄνοιξον αὐτό (δύναται νὰ μείνῃ ἐλαχιστοποιημένον)."),
                  token: loc("This link is not valid any more. Scan the QR code again (the plugin's Remote palette tab).", "Ὁ σύνδεσμος οὗτος οὐκ ἰσχύει πλέον. Σάρωσον πάλιν τὸν κώδικα QR (καρτέλα «Παλέτα ἐξ ἀποστάσεως»)."),
                  waitPal: loc("Waiting for the plugin… Keep its window open in MuseScore.", "Ἀναμονὴ τοῦ πρόσθετου… Κράτει τὸ παράθυρον αὐτοῦ ἀνοικτὸν ἐν τῷ MuseScore."),
                  sent: loc("Sent…", "Ἐστάλη…") },
            tabs: [
                { title: loc("Tones", "Φθόγγοι"), sections: secs(["characters"]),
                  actions: [{ what: "martyria", glyph: true, icon: Engine.martyriaText("Thi", "Delta"), text: loc("Martyria (automatic)", "Μαρτυρία (αὐτομάτη)") }, snapA,
                            { what: "prev", icon: "◀" }, { what: "next", icon: "▶" }, { what: "delete", icon: "✕", text: loc("Delete", "Ἀφαίρεσις") }] },
                { title: loc("Time · Expression · Bars", "Χρόνος · Ποιότης · Διαστολαί"), sections: secs(["time"]),
                  tempo: { title: loc("Chronos: one beat of the text = (ison = …)", "Ὁ χρόνος· εἷς χρόνος τοῦ κειμένου = (ἴσον = …)"),
                           ison: Engine.neumeText({ elementType: "Note", quantitativeNeume: "Ison" }),
                           units: tempoUnits.map(function (u) { return { unit: u.unit, label: u.label }; }), pick: tempoPick,
                           write: loc("Write it", "Γράψον"), show: loc("Show on the score", "Ὁρατὸν ἐν τῇ παρτιτούρᾳ"), shown: cfg.showTempo !== false,
                           hint: loc("With nothing or the first character selected: for the whole text. On another character: from that character on. On a beat with no character: from that beat on.",
                                     "Μηδενὸς ἢ τοῦ πρώτου χαρακτῆρος ἐπιλελεγμένου· δι’ ὅλου τοῦ κειμένου. Ἐπ’ ἄλλου χαρακτῆρος· ἀπ’ ἐκείνου. Ἐπὶ χρόνου ἄνευ χαρακτῆρος· ἀπ’ ἐκείνου.") },
                  actions: [{ what: "notime", text: loc("No time sign", "Ἄνευ σημείου χρόνου") }] },
                { title: loc("Accidentals · Phthorai", "Ἀλλοιώσεις · Φθοραί"), sections: secs(["accidentals", "fthorai"]),
                  actions: [snapA, { what: "noacc", text: loc("No accidental", "Ἄνευ ὑφέσεως καὶ διέσεως") }, { what: "nofthora", text: loc("No phthora", "Ἄνευ φθορᾶς") }] }
            ] };
        remoteWrite("byz-remote-pal.json", JSON.stringify(pal));
        remoteLiveAt = 0;
    }
    // what the page shows at the bottom, the taps done, and Stop; every 2 s at least ("the plugin is open")
    function remoteLive() {
        var body = JSON.stringify({ format: "byz-remote-live/1", palRev: remotePalRev, formsRev: remoteFormsRev, applied: remoteApplied, appliedSession: remoteSession,
                                    status: status, staff: act ? staffName(act) : "", stop: !!remoteStopAt, stopAt: remoteStopAt });
        if (body === remoteLiveBody && Date.now() - remoteLiveAt < 2000) return;
        remoteLiveBody = body; remoteLiveAt = Date.now();
        remoteWrite("byz-remote-live.json", body.replace(/^\{/, '{"t":' + remoteLiveAt + ","));
    }
    // 0.1.1.cla: the other tabs on the page (Custom martyriai, Echos, Instruments, Settings, Diagnostics), read from
    // the window's own controls, so the page shows what the window shows. A control is found again by its path from
    // its tab and must still be of the same kind. Read only while a device has the page open.
    readonly property var remoteFormTabs: [3, 4, 5, 7, 8]
    property string remoteFormsBody: ""
    property int remoteFormsRev: 0
    function rfType(o) {
        var t = String(o), m = /^([A-Za-z]+?)(?:_QMLTYPE_\d+|_QML_\d+)?[(_]/.exec(t);
        return (m ? m[1] : t).replace(/^QQuick/, "");             // "QQuickButton" or a style's own "Button"
    }
    function rfKind(o) {
        var t = rfType(o);
        if (o.objectName === "echosDialogButton" || /^noRemote/.test(o.objectName || "")) return "skip";
        if (t === "CheckBox" || t === "Switch" || t === "CheckDelegate") return "check";
        if (t === "RadioButton" || t === "RadioDelegate") return "radio";
        if (t === "ComboBox" || t === "LocCombo") return "combo";
        if (t === "SpinBox") return "spin";
        if (t === "PartPicker") return "pick";
        if (t === "ActionButton" || t === "Button" || t === "ToolButton" || t === "RoundButton" || t === "DelayButton") return "button";
        if (t === "TextField") return "field";
        if (t === "TextArea") return "log";
        if (t === "Label" || t === "Text") return "label";
        if (t === "RowLayout" || t === "Row" || t === "Flow") return "row";
        if (t === "Canvas" || t === "Image" || t === "ScrollBar" || t === "PaletteCell" || t === "MarkGlyph" || t === "ColorImage" || t === "Repeater" || t === "ToolTip") return "skip";
        return "box";
    }
    function rfNode(o, path) {
        var k = rfKind(o);
        if (k === "skip") return null;
        // a tab not shown is not visible, nor anything in it: only what is hidden inside a visible parent is left out
        if (o.visible === false && path !== "0" && o.objectName !== "modeBox" && !(o.parent && o.parent.visible === false)) return null;
        var en = o.enabled !== false;
        if (k === "label") {
            var tx = String(o.text || "");
            if (!tx.trim()) return null;
            var fam = o.font ? String(o.font.family) : "";
            if (fam && fam === String(neanesFont.name)) return { k: o.textFormat === Text.RichText || tx.indexOf("<") >= 0 ? "html" : "glyph", t: tx, size: Math.min(80, o.font.pixelSize || 30) };
            if (o.textFormat === Text.RichText) tx = tx.replace(/<[^>]*>/g, "");
            return { k: "label", t: tx, b: !!(o.font && o.font.bold), dim: o.opacity < 0.95 };
        }
        if (k === "check" || k === "radio") return { k: k, p: path, t: String(o.text || ""), on: !!o.checked, en: en };
        if (k === "combo") {
            var names = [], n = o.count || 0;
            for (var i = 0; i < n; i++) names.push(o.names && o.names.length > i ? String(o.names[i]) : String(o.textAt(i)));
            return { k: "combo", p: path, opts: names, cur: o.currentIndex, br: o.breaks || [], en: en };
        }
        if (k === "spin") return { k: "spin", p: path, t: o.textFromValue ? String(o.textFromValue(o.value, o.locale)) : String(o.value), lo: o.value <= o.from, hi: o.value >= o.to, en: en };
        if (k === "pick") return { k: "pick", p: path, t: String(o.title || ""), g: (o.glyphs || []).map(String), tips: (o.tips || []).map(String), cur: o.current };
        if (k === "button") return { k: "button", p: path, t: String(o.text || ""), icon: o.icon !== undefined && typeof o.icon === "string" ? o.icon : "", iconHtml: rfType(o) === "ActionButton" && !!o.iconFamily, en: en, tip: o.tip ? String(o.tip) : "" };
        if (k === "field") return { k: "field", p: path, t: String(o.text || ""), ro: !!o.readOnly, ph: String(o.placeholderText || ""), en: en };
        if (k === "log") { var lt = String(o.text || ""); return { k: "log", t: lt.length > 20000 ? lt.slice(lt.length - 20000) : lt }; }
        var items = [], ch = o.children || [];
        for (var c = 0; c < ch.length; c++) { var r = rfNode(ch[c], path + "." + c); if (!r) continue; if (r.k === "box") items = items.concat(r.items); else items.push(r); }
        if (!items.length) return null;
        return { k: k === "row" ? "row" : "box", items: items };
    }
    function rfFind(tab, path) {
        var o = tabStack.children[tab];
        var parts = String(path).split(".");
        for (var i = 1; i < parts.length && o; i++) o = (o.children || [])[parseInt(parts[i])];
        return o || null;
    }
    function remoteForms() {
        var titles = [loc("Custom martyriai", "Ἴδιαι μαρτυρίαι"), loc("Echos", "Ἦχος"), loc("Instruments", "Ὄργανα"), loc("Settings", "Προαιρέσεις"), loc("Diagnostics", "Δοκιμασίαι")];
        var out = [];
        for (var q = 0; q < remoteFormTabs.length; q++) {
            var r = rfNode(tabStack.children[remoteFormTabs[q]], "0");
            out.push({ tab: remoteFormTabs[q], title: titles[q], items: r ? (r.k === "box" ? r.items : [r]) : [] });
        }
        out[1].dialog = remoteEchosDialog();                           // 0.1.2.cla: the initial martyria dialog, on the page
        var body = JSON.stringify(out);
        if (body === remoteFormsBody) return;
        remoteFormsBody = body;
        remoteFormsRev++;
        remoteWrite("byz-remote-forms.json", '{"format":"byz-remote-forms/1","rev":' + remoteFormsRev + ',"tabs":' + body + "}");
        remoteLiveAt = 0;
    }
    // 0.1.2.cla (Mike): the dialog "Choose initial martyria" on the page too: the eight echoi, each with its initial
    // martyriai (as in the window's dialog, with or without the diatonic phthorai), and Update
    function remoteEchosDialog() {
        var cur = Engine.modeTemplates()[Math.max(0, modeBox.currentIndex)], modes = [];
        for (var m = 1; m <= 8; m++) {
            modes.push({ n: m, name: Engine.echosName(m, cfg.lang), t: Engine.templatesOfMode(m).map(function (t) {
                return { id: t.id, g: Engine.modeKeyGlyphs(t.id, { optional: false }), go: Engine.modeKeyGlyphs(t.id, { optional: true }), d: Engine.templateDesc(t, cfg.lang) };
            }) });
        }
        return { pick: cur ? cur.id : 100, mode: cur ? cur.mode : 1, opt: !!cfg.optFthorai, modes: modes,
                 ui: { open: loc("Choose initial martyria…", "Ἐπιλογὴ ἀρχικῆς μαρτυρίας…"), title: loc("Choose initial martyria", "Ἐπιλογὴ ἀρχικῆς μαρτυρίας"),
                       hint: loc("Choose an initial martyria.", "Ἐπίλεξον ἀρχικὴν μαρτυρίαν."), opt: loc("Show diatonic phthorai", "Δεῖξον τὰς διατονικὰς φθοράς"),
                       cancel: loc("Cancel", "Ἀκύρωσις"), ok: "✓ " + loc("Update", "Ἐπικύρωσις") } };
    }
    function remoteEchos(c) {
        var id = parseInt(c.id), ix = Engine.templateIndex(id);
        if (ix < 0) return;
        if (!!c.opt !== !!cfg.optFthorai) setCfg("optFthorai", !!c.opt);
        modeBox.currentIndex = ix;
        setEchos(ix);
        remoteFormsBody = "";
    }
    function remoteCtl(c) {
        if (remoteFormTabs.indexOf(c.tab) < 0) return;
        var o = rfFind(c.tab, c.p);
        if (!o || rfKind(o) !== c.kind || o.enabled === false) { status = loc("That control has changed on the computer; try again.", "Τὸ στοιχεῖον τοῦτο μετεβλήθη ἐν τῷ ὑπολογιστῇ· δοκίμασον πάλιν."); remoteFormsBody = ""; return; }
        var k = c.kind;
        if (k === "button") o.clicked();
        else if (k === "check") { o.toggle(); o.toggled(); o.clicked(); }
        else if (k === "radio") { if (!o.checked) { o.checked = true; o.toggled(); } o.clicked(); }
        else if (k === "combo") { var v = parseInt(c.v); if (v >= 0 && v < o.count) { o.currentIndex = v; o.activated(v); } }
        else if (k === "spin") { if (c.v > 0) o.increase(); else o.decrease(); o.valueModified(); }
        else if (k === "pick") { var pv = parseInt(c.v); if (pv >= 0 && pv < (o.glyphs || []).length) o.chosen(pv); }
        else if (k === "field" && !o.readOnly) { o.text = String(c.v); o.editingFinished(); o.accepted(); }
        remoteFormsBody = "";                                      // read again on the next tick
    }
    function remoteScript() {
        var os = Qt.platform.os;
        return os === "windows" ? "start-remote-palette.bat" : ((os === "osx" || os === "macos") ? "start-remote-palette.command" : "start-remote-palette.sh");
    }
    function remoteStart() {
        remoteStopAt = 0;
        Qt.openUrlExternally(Qt.resolvedUrl("remote/" + remoteScript()));
        remoteN = 2;                                               // looked at again on the next tick
        status = loc("Starting the remote palette… If nothing starts, open the folder remote in the plugin folder and double-click " + remoteScript() + ".",
                     "Ἐκκίνησις τῆς παλέτας ἐξ ἀποστάσεως… Ἐὰν μηδὲν ἐκκινήσῃ, ἄνοιξον τὸν φάκελον remote ἐν τῷ φακέλῳ τοῦ πρόσθετου καὶ κλίκαρε δὶς τὸ " + remoteScript() + ".");
    }
    function remoteStop() {
        remoteStopAt = Date.now();
        remoteLive();
        remoteRaw = ""; remote = { running: false, url: "", address: "", qr: [], devices: 0, taps: 0 };
        status = loc("The remote palette is stopped.", "Ἡ παλέτα ἐξ ἀποστάσεως ἐπαύθη.");
    }
    // 0.0.13.1.cla: the letters of the tab Tones (isokrates, παραλλαγή, γορθμικόν and πελαστικόν)
    function setLetter(key) {
        var m = markOf(Engine.LETTER_MARKS, key);
        if (!m) return;
        edit("mark", function (els, k, ks) {
            var qs = selectedNotes(els, ks);
            if (!qs.length) return null;
            var all = true, q;
            for (q = 0; q < qs.length; q++) if (els[qs[q]][m.field] !== key) all = false;
            for (q = 0; q < qs.length; q++) { if (all) delete els[qs[q]][m.field]; else els[qs[q]][m.field] = key; }
            return { els: els, from: qs[0], select: ks[0], selectTo: ks[ks.length - 1], count: qs.length };
        });
    }
    function setAccidental(key) {
        edit("accidental", function (els, k, ks) {
            var qs = selectedNotes(els, ks);
            if (!qs.length) return null;
            var all = key !== "none", q;
            for (q = 0; all && q < qs.length; q++) if (els[qs[q]].accidental !== key) all = false;
            for (q = 0; q < qs.length; q++) { var e = els[qs[q]]; if (key === "none" || all) delete e.accidental; else e.accidental = key; }
            return { els: els, from: qs[0], select: ks[0], selectTo: ks[ks.length - 1], count: qs.length };
        });
    }
    // a φθορά lasts until the next one: one click puts it on the selected character (again: takes it off)
    // 0.0.12.6.cla: a φθορά or χρόα on an initial martyria (the first one, or a change of ἦχος in the text): kept with
    // the staff's settings, written above the note of the base, acting for its section. The same button again takes it off.
    function setMkFthora(key) {
        if (!act || !view) return false;
        var e = (sel >= 0 && sel < view.merged.length && view.merged[sel].elementType === "ModeKey") ? view.merged[sel] : null;
        if (sel !== -1 && !e) return false;
        var want = key === "none" ? null : key + "_Top";
        if (want && !Engine.mkFthoraOffered(e || view.mk, key)) {
            status = loc("Not written: a chroa or the enharmonic phthora goes on an initial martyria only when the base is its own note.", "Οὐκ ἐγράφη· χρόα ἢ ἡ ἐναρμόνιος φθορὰ τίθεται ἐπὶ ἀρχικῆς μαρτυρίας μόνον ὅταν ἡ βάσις ᾖ ὁ ἴδιος αὐτῆς φθόγγος.");
            return true;
        }
        pausePlayback();
        var o = scfgCopy(), sc = o.staves[act], tk = e ? (e._staffTick !== undefined ? e._staffTick : e.tick) : null, mkNew = null;
        if (!e) {
            if (!want || sc.fthora === want) delete sc.fthora; else sc.fthora = want;
        } else {
            var chs = (view.changes || []).map(changeCopy), hit = null;
            for (var q = 0; q < chs.length; q++) if (chs[q].tick === tk) hit = chs[q];
            if (!hit) return false;
            if (!want || hit.fthora === want) delete hit.fthora; else hit.fthora = want;
            sc.changes = chs;
            mkNew = modeKeyFor(hit.templateId, null, hit.pa, hit.fthora);
        }
        var els = currentEls();                                 // the characters stay; the notes take the new sound
        if (e) for (var qe = 0; qe < els.length; qe++) if (els[qe].elementType === "ModeKey" && (els[qe]._staffTick === tk || els[qe].tick === tk)) {
            if (mkNew.userFthora) els[qe].userFthora = mkNew.userFthora; else delete els[qe].userFthora;
        }
        busy = true;
        try {
            begin(cmdName("phthora on the initial martyria", "φθορὰ ἐπὶ τῆς ἀρχικῆς μαρτυρίας"));
            saveScoreCfg(o);
            if (e) placeMartyriaAt(act, tk, mkNew); else placeMartyria(act, modeKeyOf(act));
            inPlace(act, els, modeKeyOf(act));
            commit();
        } catch (err) {
            safeEnd(true); busy = false; loadScoreCfg();
            status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(err);
            return true;
        }
        busy = false;
        forceSync(act);
        status = (want && (e ? hit.fthora : sc.fthora)) ? Engine.fthoraName(want, cfg.lang) + loc(" on the initial martyria: it acts on the base, for its section.", " ἐπὶ τῆς ἀρχικῆς μαρτυρίας· ἐνεργεῖ ἐπὶ τῆς βάσεως, διὰ τὸ τμῆμα αὐτῆς.")
                                                         : loc("The initial martyria has no phthora now.", "Ἡ ἀρχικὴ μαρτυρία οὐκέτι ἔχει φθοράν.");
        return true;
    }
    function setFthora(key) {
        if (setMkFthora(key)) return;
        var suffix = fthoraSuffix(key), skippedF = 0;
        edit("phthora", function (els, k, ks) {
            // martyriae in the text (not characters): the φθορά goes over the martyria and acts on the note it names
            var ms = ks.filter(function (q) { return els[q] && els[q].elementType === "Martyria"; });
            if (ms.length && ms.length === ks.length) {
                var wantM = key === "none" ? null : key + "_Top", allM = !!wantM, qm;
                for (qm = 0; allM && qm < ms.length; qm++) if (els[ms[qm]].fthora !== wantM) allM = false;
                for (qm = 0; qm < ms.length; qm++) { var em = els[ms[qm]]; if (!wantM || allM) delete em.fthora; else em.fthora = wantM; }
                return { els: els, from: ms[0], select: ks[0], selectTo: ks[ks.length - 1], count: ms.length };
            }
            var qs = selectedNotes(els, ks);
            if (!qs.length) return null;
            // 0.1.2.cla (Mike): on several notes, a note that does not take this φθορά or χρόα is skipped
            if (qs.length > 1 && key !== "none") {
                var okQs = qs.filter(function (q0) {
                    var mi0 = mergedOf(q0);
                    if (mi0 === null) return true;
                    var mp = Engine.fthoraOffered([view.mk].concat(view.merged), mi0 + 1, dopts(), 1);
                    return !(mp && mp[key] === false);
                });
                skippedF = qs.length - okQs.length;
                if (!okQs.length) { status = loc("None of the selected notes takes this phthora.", "Οὐδεὶς τῶν ἐπιλελεγμένων φθόγγων δέχεται ταύτην τὴν φθοράν."); return null; }
                qs = okQs;
            }
            // 0.0.12.7.cla: on a character of two notes with a second place, the φθορά of the note chosen (fthoraSlot)
            var fld = function (e2) { return (qs.length === 1 && fthoraSlot() === 2 && Engine.hasSecondFthora(e2.quantitativeNeume)) ? "fthora2" : "fthora"; };
            var want = key === "none" ? null : key + suffix, all = !!want, q;
            for (q = 0; all && q < qs.length; q++) if (els[qs[q]][fld(els[qs[q]])] !== want) all = false;
            for (q = 0; q < qs.length; q++) { var e = els[qs[q]], f2 = fld(e); if (!want || all) delete e[f2]; else e[f2] = want; }
            return { els: els, from: qs[0], select: ks[0], selectTo: ks[ks.length - 1], count: qs.length };
        });
        if (skippedF) status += loc("  " + skippedF + " selected note(s) do not take this phthora: skipped.", "  " + skippedF + " ἐπιλελεγμένοι φθόγγοι οὐ δέχονται ταύτην τὴν φθοράν· παρελείφθησαν.");
    }
    // above or below: on a character of several notes, the note you selected on the staff (also a hidden one, in
    // Byzantine only) decides, by rules 16 and 93; otherwise the choice in the tab
    // 0.0.12.7.cla (Mike): canonically a φθορά goes above the character only
    function fthoraSuffix(key) { return "_Top"; }
    // 0.0.12.7.cla: which φθορά of the selected character the palette works on: 1, or 2 = the second place of a character
    // of two notes (Neanes's "secondary" φθορά, on the note the first does not act on). The note selected on the staff
    // decides; chosen in this window, the buttons above the φθοραί decide (the first place until then).
    property var fthoraPick: ({ sel: -9, slot: 1 })
    function fthoraSlot() {
        try {
            if (!view || sel < 0 || selTo >= 0 && selTo !== sel) return 1;
            var e = view.merged[sel];
            if (!e || e.elementType !== "Note" || !Engine.hasSecondFthora(e.quantitativeNeume)) return 1;
            if (fthoraPick.sel === sel) return fthoraPick.slot;
            var p = selectionPlace();
            if (!e._atomTicks || !p || p.tick < 0 || p.key !== act || windowPlaceKey === act + ":" + p.tick) return 1;
            return e._atomTicks.indexOf(p.tick) === Engine.secondFthoraAtom(e.quantitativeNeume) ? 2 : 1;
        } catch (err) { return 1; }
    }
    function pickFthoraSlot(slot) { fthoraPick = { sel: sel, slot: slot }; offeredCache = { key: "", map: null }; }
    // the two notes of the selected character, by place: [{ slot, name }] (empty unless it has a second place)
    function fthoraPlaces() {
        if (!view || sel < 0 || sel >= view.merged.length) return [];
        var e = view.merged[sel];
        if (!e || e.elementType !== "Note" || !Engine.hasSecondFthora(e.quantitativeNeume)) return [];
        var out = [], a1 = Engine.fthoraAtom(e.quantitativeNeume, "x_Top"), a2 = Engine.secondFthoraAtom(e.quantitativeNeume);
        try {
            var d = Engine.derive([view.mk].concat(view.merged.slice(0, sel + 1)), dopts()), nt = d.notes[d.notes.length - 1];
            var nm = function (k) { var a = d.atoms[nt.atomStart + k]; return a ? Engine.greekNote(Engine.noteName(a.v)) : ""; };
            out.push({ slot: a1 < a2 ? 1 : 2, atom: Math.min(a1, a2), name: nm(Math.min(a1, a2)) });
            out.push({ slot: a1 < a2 ? 2 : 1, atom: Math.max(a1, a2), name: nm(Math.max(a1, a2)) });
        } catch (x) {}
        return out;
    }
    function fthoraTip(key) {
        var f = Engine.FTHORAI[key];
        if (!f) return "";
        var t;
        if (f.general) t = key === "GeneralSharp" ? loc("On Ga: the Vou below is raised by 2 moria, until the next phthora.", "Ἐπὶ τοῦ Γα· ὁ ὑποκάτω Βου ὀξύνεται κατὰ β΄ μόρια, μέχρι τῆς ἑξῆς φθορᾶς.")
                                                  : loc("On Ke: the Zo above is lowered by 4 moria, until the next phthora.", "Ἐπὶ τοῦ Κε· ὁ ὑπεράνω Ζω βαρύνεται κατὰ δ΄ μόρια, μέχρι τῆς ἑξῆς φθορᾶς.");
        else if (f.chroa) t = loc("A chroa: it stands only on " + f.own.map(function (x) { return Engine.greekNote(Engine.noteName(x)); }).join(" or ") + " (greyed elsewhere). The note keeps its sound; its scale is a pentachord whose ends are diatonic notes, in that octave only, until the next phthora or initial martyria.",
                                                "Χρόα· ἵσταται μόνον ἐπὶ τοῦ " + f.own.map(function (x) { return Engine.greekNote(Engine.noteName(x)); }).join(" ἢ ") + " (ἀμαυροῦται ἀλλαχοῦ). Ὁ φθόγγος μένει· ἡ κλῖμαξ πεντάχορδον ὧν τὰ ἄκρα διατονικά, ἐν τῇ διαπασῶν ταύτῃ μόνον, μέχρι τῆς ἑξῆς φθορᾶς ἢ ἀρχικῆς μαρτυρίας.");
        else if (f.enharmonic) t = loc("On Zo: Zo −4 moria; on Vou: Vou −4; on Ga: the Vou below +2. Until the next phthora.", "Ἐπὶ τοῦ Ζω· ὁ Ζω −δ΄· ἐπὶ τοῦ Βου· ὁ Βου −δ΄· ἐπὶ τοῦ Γα· ὁ ὑποκάτω Βου +β΄. Μέχρι τῆς ἑξῆς φθορᾶς.");
        else {
            var own = f.own.map(function (x) { return Engine.greekNote(Engine.noteName(x)); }).join(", ");
            t = loc("On " + own + ": the scale changes there (change of genus). On another note: that note keeps its sound and is sung as " + Engine.greekNote(Engine.noteName(f.note)) + " (transposition).",
                    "Ἐπὶ τοῦ " + own + "· ἡ κλῖμαξ ἐκεῖ μεταβάλλεται (μεταβολὴ γένους). Ἐπ’ ἄλλου φθόγγου· ὁ φθόγγος τὸν ἦχον αὐτοῦ φυλάττει καὶ ψάλλεται ὡς " + Engine.greekNote(Engine.noteName(f.note)) + " (μετάθεσις).");
        }
        if (f.provisional) t += loc("\nProvisional: to be confirmed.", "\nΠροσωρινόν· πρὸς ἐπιβεβαίωσιν.");
        return t;
    }
    function hasExpr(e, key) {
        if (key === "vareia") return !!e.vareia;
        if (key === "Koronis") return !!e.koronis;
        if (key === "Tie") return !!e.tie;
        if (key === "Cross") return !!e.cross;
        return e.vocalExpressionNeume === key;
    }
    // 0.0.13.3.cla: the ὑφέν ties a note to the next one of the same pitch (an ἴσον): is the next character's note the same?
    property string tieMissed: ""
    function sameAsNext(els, q) {
        var d = Engine.derive([view.mk].concat(els), dopts()), nNo = 0, k;
        for (k = 0; k <= q; k++) if (els[k].elementType === "Note") nNo++;
        var a = d.atoms.filter(function (at) { return at.n === nNo; }), b = d.atoms.filter(function (at) { return at.n === nNo + 1; });
        if (!a.length || !b.length || a[a.length - 1].rest || b[0].rest) return false;
        var po = popts(), pa = Engine.atomPitch(a[a.length - 1], po), pb = Engine.atomPitch(b[0], po);
        return pa.midi === pb.midi && Math.abs((pa.cents || 0) - (pb.cents || 0)) < 0.01;
    }
    // 0.1.2.cla (Mike): two notes of the same name that differ only by an accidental: the hyphen gives the one off the
    // scale the scale's pitch (its yphesis or diesis taken away, an attraction not applied to it), then ties them
    function tieFix(els, q) {
        var d = Engine.derive([view.mk].concat(els), dopts()), nNo = 0, k, idx = {};
        for (k = 0; k < els.length; k++) if (els[k].elementType === "Note") { nNo++; idx[nNo] = k; if (k === q) break; }
        var n1 = nNo, n2 = nNo + 1;
        for (k = q + 1; k < els.length; k++) if (els[k].elementType === "Note") { idx[n2] = k; break; }
        var a = d.atoms.filter(function (at) { return at.n === n1; }), b = d.atoms.filter(function (at) { return at.n === n2; });
        if (!a.length || !b.length || idx[n2] === undefined) return false;
        var la = a[a.length - 1], fb = b[0];
        if (la.rest || fb.rest || la.v !== fb.v || (la.genus || "") !== (fb.genus || "")) return false;
        var fixed = false;
        [[la, idx[n1]], [fb, idx[n2]]].forEach(function (x) {
            var at = x[0], e = els[x[1]];
            if (!at.acc) return;
            if (e.accidental) { delete e.accidental; fixed = true; }
            if (at.attraction && !e.ignoreAttractions) { e.ignoreAttractions = true; fixed = true; }
        });
        return fixed && sameAsNext(els, q);
    }
    function toggleExpr(key) {
        var noTie = false;
        edit("mark", function (els, k, ks) {
            var qs = selectedNotes(els, ks);
            if (!qs.length) return null;
            var all = true, q;
            // 0.0.13.2.cla (Mike): the ὑφέν joins the selected characters: it goes on each but the last one
            var on = (key === "Tie" && qs.length > 1) ? qs.slice(0, qs.length - 1) : qs;
            for (q = 0; q < on.length; q++) if (!hasExpr(els[on[q]], key)) all = false;
            for (q = 0; q < on.length; q++) {
                var e = els[on[q]];
                if (key === "vareia") { if (all) delete e.vareia; else e.vareia = true; }
                else if (key === "Koronis") { if (all) delete e.koronis; else e.koronis = true; }
                else if (key === "Tie") { if (all) { delete e.tie; delete e._tieOut; } else if (sameAsNext(els, on[q]) || tieFix(els, on[q])) e.tie = tieGlyph(); else noTie = true; }   // the ὑφέν
                else if (key === "Cross") { if (all) delete e.cross; else e.cross = true; }
                else if (all) delete e.vocalExpressionNeume;
                else e.vocalExpressionNeume = key;
            }
            return { els: els, from: qs[0], select: ks[0], selectTo: ks[ks.length - 1], count: qs.length };
        });
        if (tieMissed) { status = tieMissed; tieMissed = ""; }
        if (noTie) status += loc("  The hyphen ties a note to the next one of the same pitch (an ison); the next character here is not one, so there is nothing to tie.",
                                 "  Τὸ ὑφὲν συζευγνύει φθόγγον μετὰ τοῦ ἑξῆς ὁμοφώνου (ἴσου)· ἐνταῦθα ὁ ἑξῆς χαρακτὴρ οὐκ ἔστι τοιοῦτος, οὐδὲν οὖν συζευγνύεται.");
    }
    // the custom martyria being built in its tab
    property bool cmTop: true
    property string cmNote: "Pa"
    property int cmOct: 0
    property string cmRoot: "Alpha"
    function cmSpec(note, root) { return { note: note || cmNote, oct: cmOct, top: cmTop, root: root || cmRoot }; }
    // 0.0.13.3.cla (Mike): a martyria goes right after the character or staff note you have selected. The plugin's own
    // idea of the selection could be behind MuseScore's (a note just entered, not yet read; a selection index that a
    // new character had moved): it put the martyria after the character before. Now the staff is read and MuseScore's
    // selection taken again right before the martyria is placed.
    function selectionNow() {
        if (busy || !curScore) return;
        var m0 = view && sel >= 0 && sel < view.merged.length ? view.merged[sel] : null;
        if (sel === -1 || (m0 && m0.elementType !== "Note")) return;          // the initial martyria, a martyria or a tempo chip
        try { if (act) sync(act); } catch (e) { crumb("selection now: " + errText(e)); }
        var p = selectionPlace();
        if (!p || !isByz(p.key) || p.tick < 0) return;
        if (act !== p.key) setActive(p.key);
        selectAtTick(p.tick);
        if (p.endTick !== undefined) selectRangeTo(p.endTick);
        lastPlaceKey = p.key + ":" + p.tick + (p.endTick !== undefined ? "-" + p.endTick : "");
    }
    // 0.1.1.cla (Mike): the automatic martyria (tabs Tones and Custom martyriai), pressed on a character that already has a
    // martyria after it (or with that martyria selected), take it away. "Delete martyria" only takes it away.
    function martyriaHere(els, k, ks) {
        if (k >= 0 && els[k] && els[k].elementType === "Martyria") return k;
        var at = insertAt(ks.length ? ks[ks.length - 1] : k);
        return els[at] && els[at].elementType === "Martyria" ? at : -1;
    }
    property bool martyriaGone: false
    function dropMartyria(els, m) {
        els.splice(m, 1);
        martyriaGone = true;
        return { els: els, from: Math.max(0, Math.min(m, els.length - 1)), select: Math.max(0, m - 1) };
    }
    function martyriaEdit(make) {
        martyriaGone = false;
        selectionNow();
        edit("martyria", function (els, k, ks) {
            var m = martyriaHere(els, k, ks);
            if (m >= 0) return dropMartyria(els, m);
            if (!make) { status = loc("There is no martyria after the selected character.", "Οὐκ ἔστι μαρτυρία μετὰ τὸν ἐπιλελεγμένον χαρακτῆρα."); return null; }
            var at = insertAt(ks.length ? ks[ks.length - 1] : k);
            els.splice(at, 0, make);
            return { els: els, from: at, select: at };
        });
        if (martyriaGone) status = loc("Martyria deleted.", "Ἡ μαρτυρία ἀφῃρέθη.");
    }
    function addCustomMartyria() {                                  // always writes (Mike: no toggle here)
        var spec = cmSpec();
        selectionNow();
        edit("martyria", function (els, k, ks) {
            var at = insertAt(ks.length ? ks[ks.length - 1] : k);
            els.splice(at, 0, { elementType: "Martyria", custom: spec });
            return { els: els, from: at, select: at };
        });
    }
    function addMartyria() { martyriaEdit({ elementType: "Martyria", auto: true }); }
    function deleteMartyria() { martyriaEdit(null); }
    // ἴσον = unit. 0.0.13.3.cla (Mike): the staff is respected. The indication is written on its beat and the notes stay
    // exactly as they are (no note or rest lengthened, shortened or moved); only the characters are read again with the
    // new value. On a tempo indication selected: its value. On a character: on that character's beat (the first
    // character, or nothing selected: the start of the text, for the whole text). On a beat with no character: there.
    property real tempoPick: 4
    function tempoTickOf(e) {
        var t0 = (staffCfg(act) || {}).startTick || 0;
        if (!e) return t0;
        if (e.elementType === "Tempo") return e.base ? t0 : (e._staffTick !== undefined ? e._staffTick : t0);
        return e._staff ? e._staff.tick : t0;
    }
    function setTempo(unit) {
        if (!needText()) return;
        if (sel === -2 && caretTick >= 0) { tempoOnBeat(caretTick, unit); return; }
        var m = view.merged, e = (sel >= 0 && m[sel]) ? m[sel] : null, first = null;
        for (var q = 0; q < m.length; q++) if (m[q].elementType === "Note" && !m[q]._ghost) { first = m[q]; break; }
        if (e && e.elementType !== "Tempo" && (e === first || !e._staff)) e = null;     // the whole text
        tempoOnBeat(tempoTickOf(e), unit);
    }
    // 0.0.13.3.cla: tempo indications deleted: only their texts are taken away; the notes stay, the characters are read again
    function tempoRemove(ticks) {
        var i = act;
        try {
            begin(cmdName("delete", "ἀφαίρεσις"));
            for (var q = 0; q < ticks.length; q++) {
                var c = cursorAt(i, ticks[q]);
                if (!c.segment || c.tick !== ticks[q]) continue;
                var an = c.segment.annotations, old = [];
                for (var k = 0; k < an.length; k++) if (an[k].type === Element.STAFF_TEXT && isTrackEl(an[k], i) && isTempo(an[k])) old.push(an[k]);
                for (k = 0; k < old.length; k++) removeElement(old[k]);
            }
            settleInCommand(i);
            commit();
        } catch (e) { safeEnd(true); status = loc("Not deleted: ", "Οὐκ ἀφῃρέθη· ") + errText(e); return; }
        forceSync(i);
        status = loc("Tempo indication deleted.", "Ἡ ἔνδειξις χρόνου ἀφῃρέθη.");
    }
    // 0.0.13.1.cla: a tempo indication on a beat of the staff (one there already is replaced); the notes stay as they are
    function tempoOnBeat(tick, unit) {
        var i = act;
        try {
            begin(cmdName("tempo", "χρόνος"));
            var c = cursorAt(i, tick);
            if (!c.segment || c.tick !== tick) throw new Error(loc("no beat at tick ", "οὐδεὶς χρόνος εἰς ") + tick);
            try { var an = c.segment.annotations, old = []; for (var k = 0; k < an.length; k++) if (an[k].type === Element.STAFF_TEXT && isTrackEl(an[k], i) && isTempo(an[k])) old.push(an[k]); for (k = 0; k < old.length; k++) removeElement(old[k]); } catch (e0) {}
            var tx = newElement(Element.STAFF_TEXT);
            tx.text = tempoXml(unit);
            c.add(tx);
            try { tx.visible = cfg.showTempo !== false; if (isOnly(i)) tx.autoplace = false; tx.offsetY = -(cfg.raise || 1.5) - 1.5; } catch (ev) {}
            settleInCommand(i);                                   // 0.0.13.3.cla: the characters read again, in the same Undo step
            commit();
        } catch (e) { safeEnd(true); status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(e); return; }
        forceSync(i);
        status = whatName("tempo") + loc(": on tick " + tick + ".", "· εἰς τὸ " + tick + ".");
    }
    // the text from index a (a tempo indication, or -1: the start) to the next indication: if it is shorter on the staff
    // than it was, a gap before the next indication keeps that one where it is
    function tempoPad(els, a, from) {
        var nt = -1, q;
        for (q = Math.max(from, 0); q < els.length; q++) if (els[q].elementType === "Tempo" && !els[q].base) { nt = q; break; }
        if (nt < 0) return;
        var st = null, en = null;
        for (q = Math.max(a + 1, 0); q < nt; q++) if (els[q].elementType === "Note" && els[q]._staff) { if (st === null) st = els[q]._staff.tick; en = els[q]._staff.tick + els[q]._staff.ticks; }
        if (st === null) return;
        var u = a >= 0 ? els[a].unit : baseOf(els), L = unitTicks(u);
        var beats = beatsRange(els, Math.max(a + 1, 0), nt - 1), now = beats * L, was = en - st;
        if (now < was - 0.5) els.splice(nt, 0, { elementType: "Note", quantitativeNeume: "VareiaDotted", _gap: true, _gapBeats: (was - now) / L });
    }
    function setTempoShown(on) {
        setCfgQuiet("showTempo", on);
        var i = act;
        if (!i || !curScore) return;
        try {
            begin(cmdName("tempo", "χρόνος"));
            var c = cursorAt(i, staffCfg(i).startTick || 0), guard = 0;
            while (c.segment && guard < 50000) {
                try { var an = c.segment.annotations; for (var k = 0; k < an.length; k++) if (an[k].type === Element.STAFF_TEXT && isTrackEl(an[k], i) && isTempo(an[k])) an[k].visible = on; } catch (e) {}
                c.next(); guard++;
            }
            commit();
        } catch (e2) { safeEnd(true); }
    }
    function deleteSel() {
        if (view && sel >= 0) {
            var r0 = rangeOf() || [sel, sel], keys = [], others = 0;
            for (var q0 = r0[0]; q0 <= r0[1]; q0++) {
                var e0 = view.merged[q0];
                if (!e0) continue;
                if (e0.elementType === "ModeKey" && e0._staffTick !== undefined) keys.push(e0._staffTick); else others++;
            }
            if (keys.length && !others) { removeEchosChanges(keys); return; }
        }
        if (sel >= 0) {                                                  // 0.0.13.3.cla: tempo indications only: the texts go, the notes stay
            var tsel = [], tall = true;
            for (var tq0 = Math.min(sel, selTo >= 0 ? selTo : sel); tq0 <= Math.max(sel, selTo >= 0 ? selTo : sel); tq0++) {
                var te = view.merged[tq0];
                if (!te) continue;
                if (te.elementType === "Tempo") tsel.push(tempoTickOf(te)); else tall = false;
            }
            if (tsel.length && tall) { tempoRemove(tsel); return; }
        }
        edit("delete", function (els, k, ks) {
            if (!ks.length) { status = loc("Select a character to delete it.", "Ἐπίλεξον τὸν ἀφαιρετέον χαρακτῆρα."); return null; }
            if (ks.every(function (x) { return els[x].elementType === "Tempo"; })) {      // 0.0.13.cla: tempo indications
                for (var tq = ks.length - 1; tq >= 0; tq--) els.splice(ks[tq], 1);
                var tp0 = ks[0] - 1;
                while (tp0 > 0 && els[tp0] && els[tp0].elementType !== "Tempo") tp0--;
                tempoPad(els, tp0 >= 0 && els[tp0] && els[tp0].elementType === "Tempo" ? tp0 : -1, ks[0]);
                return { els: els, from: Math.max(0, Math.min(ks[0], els.length - 1)), select: Math.min(ks[0], els.length - 1), count: ks.length };
            }
            // 0.0.13.cla: as Delete in MuseScore, a character deleted leaves its time as a pause (or a gap): nothing after it
            // moves. Only at the end of the text is it taken away.
            var first = ks[0], last = ks[ks.length - 1], tail = true, st0 = null, en0 = null, q;
            for (q = last + 1; q < els.length; q++) if (els[q].elementType === "Note") tail = false;
            for (q = first; q <= last; q++) if (els[q].elementType === "Note" && els[q]._staff) { if (st0 === null) st0 = els[q]._staff.tick; en0 = els[q]._staff.tick + els[q]._staff.ticks; }
            if (tail || st0 === null) {
                for (q = ks.length - 1; q >= 0; q--) els.splice(ks[q], 1);
                return { els: els, from: first, select: Math.min(first, els.length - 1), count: ks.length };
            }
            var a = first;
            for (var pq = first - 1; pq >= 0; pq--) { if (els[pq].elementType === "ModeKey") break; if (els[pq].elementType === "Note") { if (els[pq]._staff) { a = pq; st0 = Math.min(st0, els[pq]._staff.tick); } break; } }
            for (q = ks.length - 1; q >= 0; q--) if (els[ks[q]].elementType !== "ModeKey") els.splice(ks[q], 1);
            var b = first - 1, f = null;
            if (a < first) f = fitTime(els, a, b, { start: st0, end: en0 });
            else {                                                         // the first character of the text: only rests
                var rr = restsFor((en0 - st0) / beatTicksAt(st0));
                Array.prototype.splice.apply(els, [first, 0].concat(rr));
                f = { start: st0, end: en0, kept: true };
            }
            var r = { els: els, from: a, select: Math.min(first, els.length - 1), count: ks.length };
            if (f && f.kept && cfg.afterWrite === "staff") r.span = { start: f.start, end: f.end, only: true };
            return r;
        });
    }
    // the notes go to the scale of the ἦχος: accidentals are taken off, and (0.0.11.4) the staff accidentals (arrows, twelfth-tones or none, as chosen in Settings) are written again for every note (the ἕλξις of Ζω stays, as the line asks).
    // On the selected characters, or (with none or one selected) on the whole text.
    function snapToScale() {
        snapFixing = true;
        try { snapToScale2(); } finally { snapFixing = false; }
    }
    function snapToScale2() {
        edit("snap", function (els, k, ks) {
            var qs = ks.length > 1 ? ks : els.map(function (e, q) { return q; });
            var n = 0;
            for (var q = 0; q < qs.length; q++) {
                var e = els[qs[q]];
                if (!e || e.elementType !== "Note") continue;
                if (e.accidental || e.ignoreAttractions) n++;
                delete e.accidental; delete e.ignoreAttractions; delete e._inexact; delete e._zoImplied;
            }
            return { els: els, from: qs[0] || 0, select: ks.length > 1 ? ks[0] : null, selectTo: ks.length > 1 ? ks[ks.length - 1] : null, count: Math.max(n, 1) };
        });
    }
    function moveSel(dx) {
        if (!view) return;
        selTo = -3;
        var n = view.merged.length, cur = sel === -2 ? n : sel;
        cur = Math.max(0, Math.min(n, cur + dx));
        selectChip(cur === n ? -2 : cur);
    }
    function selEl() { return (view && sel >= 0 && sel < view.merged.length) ? view.merged[sel] : null; }

    // ================================================================== ἦχος, start of the text, instruments
    // a new ἦχος: the neumes stay and the notes move to the new base (default), or the notes stay and are read again
    function setEchos(index, keepNeumes) {
        var tpl = Engine.modeTemplates()[index];
        if (!act) { status = Engine.echosName(tpl.mode) + loc(" chosen: now choose a Byzantine staff in tab Instruments.", " ᾑρέθη· νῦν ἐπίλεξον πεντάγραμμον παρασημαντικῆς ἐν τῷ «Ὄργανα»."); return; }
        if (keepNeumes === undefined) keepNeumes = cfg.echosKeepsNeumes;
        var where = echosTarget();
        if (where.kind === "new") { newEchosAt(where, tpl, keepNeumes); return; }
        pausePlayback();
        var o = scfgCopy(), keep = keepNeumes && view && view.merged.length > 0;
        var els = keep ? currentEls() : null;
        var sec = where.kind === "change" ? where.sec : 0, ch = (sec > 0 && view && view.changes[sec - 1]) ? view.changes[sec - 1] : null;
        if (ch) {                                                    // a later initial martyria: from it to the next one
            var chs = view.changes.map(changeCopy);
            chs[sec - 1].templateId = tpl.id;
            o.staves[String(act)].changes = chs;
            if (keep) {
                var nk = 0, nm = modeKeyFor(tpl.id, ch.tick, ch.pa);
                for (var q = 0; q < els.length; q++) if (els[q].elementType === "ModeKey" && ++nk === sec) {
                    els[q].templateId = nm.templateId; els[q].mode = nm.mode; els[q].scale = nm.scale; els[q].scaleNote = nm.scaleNote;
                }
            }
        } else o.staves[String(act)].templateId = tpl.id;
        busy = true;
        try {
            begin(cmdName("echos", "ἦχος"));
            saveScoreCfg(o);
            if (ch) placeMartyriaAt(act, ch.tick, modeKeyFor(tpl.id, null, ch.pa));
            else placeMartyria(act, modeKeyOf(act));
            if (keep) inPlace(act, els, modeKeyOf(act));
            commit();
        } catch (e) { safeEnd(true); loadScoreCfg(); say(false, loc("Echos", "Ἦχος"), errText(e)); status = loc("Echos not changed: ", "Ὁ ἦχος οὐ μετεβλήθη· ") + errText(e); busy = false; return; }
        busy = false;
        status = Engine.echosName(tpl.mode) + loc(" from ", " ἀπὸ ") + Engine.greekNote(tpl.scaleNote) + " · " + staffName(act)
               + (keep ? loc(": the characters stay, the notes moved.", "· οἱ χαρακτῆρες μένουσιν, οἱ δὲ φθόγγοι μετετέθησαν.")
                       : loc(": the notes stay, the characters were read again.", "· οἱ φθόγγοι μένουσιν, οἱ δὲ χαρακτῆρες αὖθις ἀνεγνώσθησαν."));
        forceSync(act);
    }
    // Πα written as another note: the text stays, every Byzantine staff moves (one undo step)
    function paText() {
        var m = cfg.paMidi, hz = 440 * Math.pow(2, (m - 69) / 12);
        return Engine.spelledName(m, cfg.paTpc) + "  ·  MIDI " + m + "  ·  " + hz.toFixed(1) + " Hz";
    }
    // the ἦχος in the Echos box, and where its base is written now: the section of the selection (from its initial
    // martyria to the next), with its own base if it has one (0.0.10.5)
    function echosMk() {
        if (view && act) { var sm = sectionMk(sel >= 0 ? sectionOfMerged(sel) : 0); if (sm) return sm; }
        var t = Engine.modeTemplates()[Math.max(0, modeBox.currentIndex)];
        return { elementType: "ModeKey", scale: t.scale, scaleNote: t.scaleNote, templateId: t.id };
    }
    function baseBoxes() {
        var bp = Engine.basePitch(echosMk(), popts());
        return { note: Engine.paNoteIndex(bp.tpc), oct: Math.max(1, Math.min(7, Engine.paOctave(bp.midi, bp.tpc))), midi: bp.midi, tpc: bp.tpc };
    }
    function paOfMk(mk) { return (mk && mk.pa) ? mk.pa : { midi: cfg.paMidi, tpc: cfg.paTpc }; }
    function paTextOf(p) { var hz = 440 * Math.pow(2, (p.midi - 69) / 12); return Engine.spelledName(p.midi, p.tpc) + "  ·  MIDI " + p.midi + "  ·  " + hz.toFixed(1) + " Hz"; }
    function baseCompareText() {
        var mk = echosMk();
        return Engine.greekNote(mk.scaleNote, cfg.lang) + loc(" (the base) · Pa = ", " (ἡ βάσις) · Πα = ") + paTextOf(paOfMk(mk));
    }
    // the Πα that puts the base of mk on the note written (midi, tpc), or null (a spelling MuseScore has not)
    function paForBase(mk, midi, tpc) {
        var cur = paOfMk(mk), bp = Engine.basePitch(mk, popts());
        var p = { midi: midi - (bp.midi - cur.midi), tpc: tpc - (bp.tpc - cur.tpc) };
        if (p.tpc < -1 || p.tpc > 33 || p.midi < 12 || p.midi > 108) return null;
        return p;
    }
    // the base written as another note, for the section of the selection only (from its initial martyria to just
    // before the next), as the choice below says: the characters stay and the notes move, or the notes stay and the
    // characters are read again. With several characters selected: for that passage only, with a new initial
    // martyria at its start and, right after it, the one in force before (0.0.10.5).
    function setBase(noteIdx, octave) {
        if (!act || !view) { status = loc("Choose a Byzantine staff first (tab Instruments).", "Ἐπίλεξον πρῶτον πεντάγραμμον παρασημαντικῆς (ἐν τῷ «Ὄργανα»)."); return; }
        var midi = Engine.paMidiFor(noteIdx, octave), tpc = Engine.PA_NOTES[noteIdx].tpc, keep = cfg.echosKeepsNeumes;
        if (rangeOf()) { baseForPassage(rangeOf(), midi, tpc, keep); return; }
        var sec = sel >= 0 ? sectionOfMerged(sel) : 0, mk = sectionMk(sec) || modeKeyOf(act), pa = paForBase(mk, midi, tpc);
        if (!pa) { status = loc("Pa would then be spelled in a way MuseScore cannot write; choose another base.", "Ὁ Πα τότε οὐ γράφεται ἐν τῷ MuseScore· ἐπίλεξον ἄλλην βάσιν."); return; }
        pausePlayback();
        var o = scfgCopy(), els = (keep && view.merged.length > 0) ? currentEls() : null, ch = null;
        if (sec > 0) {
            var chs = o.staves[String(act)].changes || [];
            ch = view.changes[sec - 1];
            for (var q = 0; q < chs.length; q++) if (chs[q].tick === ch.tick) chs[q].pa = pa;
            o.staves[String(act)].changes = chs;
            if (els) { var nk = 0; for (q = 0; q < els.length; q++) if (els[q].elementType === "ModeKey" && ++nk === sec) els[q].pa = pa; }
        } else o.staves[String(act)].pa = pa;
        busy = true;
        try {
            begin(cmdName("base of the echos", "βάσις τοῦ ἤχου"));
            saveScoreCfg(o);
            if (ch) placeMartyriaAt(act, ch.tick, modeKeyFor(ch.templateId, null, pa, ch.fthora)); else placeMartyria(act, modeKeyOf(act));
            if (els) inPlace(act, els, modeKeyOf(act));
            commit();
        } catch (e) { safeEnd(true); loadScoreCfg(); busy = false; status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(e); return; }
        busy = false;
        status = Engine.greekNote(mk.scaleNote) + loc(" written as ", " γράφεται ὡς ") + Engine.spelledName(midi, tpc) + loc(", Pa = ", ", Πα = ") + Engine.spelledName(pa.midi, pa.tpc)
               + (els ? loc(": the characters stay, the notes moved.", "· οἱ χαρακτῆρες μένουσιν, οἱ δὲ φθόγγοι μετετέθησαν.") : loc(": the notes stay, the characters were read again.", "· οἱ φθόγγοι μένουσιν, οἱ δὲ χαρακτῆρες αὖθις ἀνεγνώσθησαν."));
        forceSync(act);
    }
    function baseForPassage(r, midi, tpc, keep) {
        var t = headTickOf(r[0]), t0 = staffCfg(act).startTick || 0;
        if (t === null) return;
        var secS = sectionOfMerged(r[0]), mkS = sectionMk(secS) || modeKeyOf(act), pa = paForBase(mkS, midi, tpc);
        if (!pa) { status = loc("Pa would then be spelled in a way MuseScore cannot write; choose another base.", "Ὁ Πα τότε οὐ γράφεται ἐν τῷ MuseScore· ἐπίλεξον ἄλλην βάσιν."); return; }
        // right after the passage: the next character, read again with the initial martyria in force before
        var tAfter = null, qAfter = -1, q;
        for (q = r[1] + 1; q < view.merged.length; q++) { var e = view.merged[q]; if (e.elementType === "Note" && !e._ghost && e._staff) { tAfter = e._staff.tick; qAfter = q; break; } }
        var mkE = sectionMk(sectionOfMerged(r[1])) || modeKeyOf(act);
        pausePlayback();
        var o = scfgCopy(), chs = (o.staves[String(act)].changes || []).slice(), els = (keep && view.merged.length > 0) ? currentEls() : null;
        function changeAt(tk) { for (var k = 0; k < chs.length; k++) if (chs[k].tick === tk) return chs[k]; return null; }
        var atStart = t <= t0;
        if (atStart) o.staves[String(act)].pa = pa;
        else { var cs = changeAt(t); if (cs) cs.pa = pa; else chs.push({ tick: t, templateId: mkS.templateId, pa: pa }); }
        var restore = tAfter !== null && !changeAt(tAfter);
        if (restore) chs.push(changeCopy({ tick: tAfter, templateId: mkE.templateId, pa: mkE.pa, fthora: mkE.userFthora }));
        chs.sort(function (a, b) { return a.tick - b.tick; });
        o.staves[String(act)].changes = chs;
        if (els) {
            // the initial martyriai in the text itself: the one after the passage first (the indices stay right)
            // after the passage the notes stay as they are (its characters are read again from the initial martyria
            // put back there): only the characters up to it are written
            if (restore) { var ga = ghostFree(qAfter); if (ga >= 0) els = els.slice(0, ga); }
            if (!atStart) {
                var found = false;
                for (q = 0; q < els.length; q++) if (els[q].elementType === "ModeKey" && els[q]._staffTick === t) { els[q].pa = pa; found = true; }
                if (!found) { var gs = ghostFree(r[0]); if (gs >= 0) { var ns = modeKeyFor(mkS.templateId, t, pa); ns._staffTick = t; els.splice(gs, 0, ns); } }
            }
        }
        busy = true;
        try {
            begin(cmdName("base of the echos", "βάσις τοῦ ἤχου"));
            saveScoreCfg(o);
            if (atStart) placeMartyria(act, modeKeyOf(act)); else placeMartyriaAt(act, t, modeKeyFor(mkS.templateId, null, pa));
            if (restore) placeMartyriaAt(act, tAfter, modeKeyFor(mkE.templateId, null, mkE.pa, mkE.userFthora));
            if (els) inPlace(act, els, modeKeyOf(act));
            commit();
        } catch (e2) { safeEnd(true); loadScoreCfg(); busy = false; status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(e2); return; }
        busy = false;
        status = loc("This passage: ", "Τοῦτο τὸ μέρος· ") + Engine.greekNote(mkS.scaleNote) + loc(" written as ", " γράφεται ὡς ") + Engine.spelledName(midi, tpc)
               + (restore ? loc("; after it, the initial martyria before it again.", "· μετ’ αὐτό, ἡ πρὸ αὐτοῦ ἀρχικὴ μαρτυρία πάλιν.") : ".");
        forceSync(act);
    }
    function setPa(noteIdx, octave) {
        var tpc = Engine.PA_NOTES[noteIdx].tpc, midi = Engine.paMidiFor(noteIdx, octave);
        if (midi < 12 || midi > 108) { status = loc("Pa cannot be written that low or high.", "Ὁ Πα οὐ γράφεται οὕτω βαρὺς ἢ ὀξύς."); return; }
        if (tpc === cfg.paTpc && midi === cfg.paMidi) return;
        pausePlayback();
        var texts = [];
        for (var s in scfg.staves) {
            var i = parseInt(s);
            if (i >= curScore.nstaves) continue;
            var comp = compute(i, readStaff(i)), els = [];
            for (var q = 0; q < comp.merged.length; q++) if (!comp.merged[q]._ghost) els.push(JSON.parse(JSON.stringify(comp.merged[q])));
            texts.push({ i: i, els: els, mk: comp.mk, changes: comp.changes });
        }
        var preSig = {};
        for (var t0 = 0; t0 < texts.length; t0++) preSig[texts[t0].i] = noteSig(texts[t0].i);
        var old = { paMidi: cfg.paMidi, paTpc: cfg.paTpc }, c = {};
        for (var k in cfg) c[k] = cfg[k];
        c.paMidi = midi; c.paTpc = tpc;
        cfg = c;
        busy = true;
        try {
            begin(cmdName("Pa = " + Engine.spelledName(midi, tpc), "Πα = " + Engine.spelledName(midi, tpc)));
            for (var t = 0; t < texts.length; t++) {
                inPlace(texts[t].i, texts[t].els, texts[t].mk);
                if (staffCfg(texts[t].i)) placeMartyria(texts[t].i, texts[t].mk);
                for (var tc = 0; tc < texts[t].changes.length; tc++) placeMartyriaAt(texts[t].i, texts[t].changes[tc].tick, modeKeyFor(texts[t].changes[tc].templateId, null, texts[t].changes[tc].pa, texts[t].changes[tc].fthora));
            }
            commit();
        } catch (e) {
            safeEnd(true);
            c = {}; for (k in cfg) c[k] = cfg[k];
            c.paMidi = old.paMidi; c.paTpc = old.paTpc; cfg = c;
            busy = false;
            status = loc("Pa not changed: ", "Ὁ Πα οὐ μετεβλήθη· ") + errText(e);
            say(false, loc("Pa is written as", "Ὁ Πα γράφεται ὡς"), errText(e));
            return;
        }
        busy = false;
        savePrefs();
        var postSig = {};
        for (t = 0; t < texts.length; t++) postSig[texts[t].i] = noteSig(texts[t].i);
        paUndo = { pre: preSig, post: postSig, old: old, now: { paMidi: midi, paTpc: tpc } };
        status = loc("Pa is written as ", "Ὁ Πα γράφεται ὡς ") + Engine.spelledName(midi, tpc) + (texts.length ? loc(": the notes of the Byzantine staves moved with it.", "· οἱ φθόγγοι τῶν πενταγράμμων τῆς παρασημαντικῆς συμμετετέθησαν.") : ".");
        for (s in scfg.staves) forceSync(parseInt(s));
    }
    function noteSig(i) { var r = readStaff(i); return JSON.stringify([r.items, r.lyr]); }
    // MuseScore's undo takes the notes back but not the setting: after an undo or redo of a change of Πα,
    // Πα follows the notes
    function checkPaUndo() {
        if (!paUndo) return;
        var allPre = true, allPost = true, any = false;
        for (var s in paUndo.pre) {
            var i = parseInt(s);
            if (i >= curScore.nstaves || !isByz(i)) continue;
            var ns = noteSig(i);
            any = true;
            if (ns !== paUndo.pre[s]) allPre = false;
            if (ns !== paUndo.post[s]) allPost = false;
        }
        if (!any) return;
        var want = allPre ? paUndo.old : (allPost ? paUndo.now : null);
        if (!want || (want.paMidi === cfg.paMidi && want.paTpc === cfg.paTpc)) return;
        var c = {};
        for (var k in cfg) c[k] = cfg[k];
        c.paMidi = want.paMidi; c.paTpc = want.paTpc;
        cfg = c;
        savePrefs();
        status = loc("Pa is written as ", "Ὁ Πα γράφεται ὡς ") + Engine.spelledName(cfg.paMidi, cfg.paTpc) + loc(" again (undo).", " πάλιν (ἀναίρεσις).");
    }
    // where a choice of ἦχος goes: the selected initial martyria (the first one when nothing is selected, or the
    // start of the text); a character or rest selected anywhere else: a new initial martyria right there
    // the selected beat is a rest of the staff (not a note still being written)
    function caretOnRest() {
        try {
            var p = selectionPlace();
            if (!p || p.key !== normKey(act) || p.tick !== caretTick) return false;
            var c = cursorAt(act, caretTick);
            return c.tick === caretTick && !!c.element && c.element.type === Element.REST;
        } catch (e) { return false; }
    }
    function echosTarget() {
        if (view && act && sel === -2 && caretTick >= 0 && caretOnRest()) {   // 0.0.13.cla: a rest you selected with no character on it (past the end of the text)
            var ct0 = (staffCfg(act) && staffCfg(act).startTick) || 0;
            if (caretTick > ct0) {
                for (var cq = 0; cq < view.changes.length; cq++) if (view.changes[cq].tick === caretTick) return { kind: "change", sec: cq + 1, tick: caretTick };
                return { kind: "new", tick: caretTick, mi: -1 };
            }
        }
        if (!view || sel < 0 || !act) return { kind: "first" };
        var r = rangeOf(), mi = r ? r[0] : sel, e = view.merged[mi];
        if (!e) return { kind: "first" };
        if (e.elementType === "ModeKey") {
            var sk = sectionOfMerged(mi);
            return (sk > 0 && view.changes[sk - 1]) ? { kind: "change", sec: sk, tick: view.changes[sk - 1].tick } : { kind: "first" };
        }
        var t = headTickOf(mi), t0 = (staffCfg(act) && staffCfg(act).startTick) || 0;
        if (t === null || t <= t0 || e._ghost) return { kind: "first" };
        for (var q = 0; q < view.changes.length; q++) if (view.changes[q].tick === t) return { kind: "change", sec: q + 1, tick: t };
        return { kind: "new", tick: t, mi: mi };
    }
    // a new initial martyria at the selected character, with the ἦχος chosen: the ones before and after it stay.
    // The characters stay and the notes move (or the notes stay and the characters are read again), as set above.
    function newEchosAt(where, tpl, keepNeumes) {
        if (!needText()) return;
        var t = where.tick, keep = keepNeumes && view && view.merged.length > 0, els = null;
        pausePlayback();
        var o = scfgCopy(), chs = view.changes.map(changeCopy);
        chs.push({ tick: t, templateId: tpl.id });
        chs.sort(function (a, b) { return a.tick - b.tick; });
        o.staves[String(act)].changes = chs;
        if (keep) {
            els = currentEls();
            var gi = ghostFree(where.mi), nm = modeKeyFor(tpl.id, t);
            nm._staffTick = t;
            if (gi < 0) keep = false; else els.splice(gi, 0, nm);
        }
        busy = true;
        try {
            begin(cmdName("new initial martyria", "νέα ἀρχικὴ μαρτυρία"));
            saveScoreCfg(o);
            placeMartyriaAt(act, t, modeKeyFor(tpl.id));
            if (keep) inPlace(act, els, modeKeyOf(act));
            commit();
        } catch (err) { safeEnd(true); busy = false; loadScoreCfg(); status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(err); return; }
        busy = false;
        forceSync(act);
        for (var q = 0; view && q < view.merged.length; q++) if (view.merged[q].elementType === "ModeKey" && view.merged[q]._staffTick === t) { selectChip(q); break; }
        syncEchosBox();
        status = loc("New initial martyria: ", "Νέα ἀρχικὴ μαρτυρία· ") + Engine.echosName(tpl.mode) + loc(" from ", " ἀπὸ ") + Engine.greekNote(tpl.scaleNote)
               + (keep ? loc(": the characters stay, the notes moved.", "· οἱ χαρακτῆρες μένουσιν, οἱ δὲ φθόγγοι μετετέθησαν.")
                       : loc(": the notes stay, the characters after it are read from its base.", "· οἱ φθόγγοι μένουσιν, οἱ δὲ μετ’ αὐτὴν χαρακτῆρες ἀπὸ τῆς βάσεως αὐτῆς ἀναγιγνώσκονται."));
    }
    // a new initial martyria at the selected character: a change of ἦχος from there on. The notes stay and the
    // characters after it are read from its base; it starts with the ἦχος it is in, to be chosen in the box above.
    function addEchosChange() {
        if (!needText()) return;
        var e = (sel >= 0 && view.merged[sel]) ? view.merged[sel] : null;
        if (!e || e.elementType !== "Note" || e._ghost || !e._staff) {
            status = loc("Select the character where the new echos begins.", "Ἐπίλεξον τὸν χαρακτῆρα ἀφ’ οὗ ἄρχεται ὁ νέος ἦχος.");
            return;
        }
        var t = e._staff.tick, t0 = staffCfg(act).startTick || 0;
        if (t <= t0) { status = loc("The text starts here: its echos is the one above.", "Ἐνταῦθα ἄρχεται τὸ κείμενον· ὁ ἦχος αὐτοῦ ὁ ἄνωθεν."); return; }
        for (var q = 0; q < view.changes.length; q++) if (view.changes[q].tick === t) { status = loc("There is already an initial martyria here.", "Ἤδη ἐνταῦθα ἀρχικὴ μαρτυρία."); return; }
        var cur = sectionMk(sectionOfMerged(sel));
        pausePlayback();
        var o = scfgCopy(), chs = view.changes.map(changeCopy);
        chs.push(changeCopy({ tick: t, templateId: cur.templateId, pa: cur.pa }));
        chs.sort(function (a, b) { return a.tick - b.tick; });
        o.staves[String(act)].changes = chs;
        busy = true;
        try {
            begin(cmdName("new initial martyria", "νέα ἀρχικὴ μαρτυρία"));
            saveScoreCfg(o);
            placeMartyriaAt(act, t, modeKeyFor(cur.templateId, null, cur.pa));
            commit();
        } catch (err) { safeEnd(true); busy = false; loadScoreCfg(); status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(err); return; }
        busy = false;
        forceSync(act);
        for (q = 0; view && q < view.merged.length; q++) if (view.merged[q].elementType === "ModeKey" && view.merged[q]._staffTick === t) { selectChip(q); break; }
        syncEchosBox();
        status = loc("New initial martyria: the notes stay, the characters after it are read from its base. Now choose its echos in the box above.",
                     "Νέα ἀρχικὴ μαρτυρία· οἱ φθόγγοι μένουσιν, οἱ δὲ μετ’ αὐτὴν χαρακτῆρες ἀπὸ τῆς βάσεως αὐτῆς ἀναγιγνώσκονται. Νῦν ἐπίλεξον τὸν ἦχον αὐτῆς ἄνωθεν.");
    }
    function removeEchosChanges(ticks) {
        if (!needText() || !ticks.length) return;
        pausePlayback();
        var o = scfgCopy();
        o.staves[String(act)].changes = view.changes.filter(function (x) { return ticks.indexOf(x.tick) < 0; }).map(changeCopy);
        busy = true;
        try {
            begin(cmdName("initial martyria removed", "ἀρχικὴ μαρτυρία ἀφῃρέθη"));
            for (var q = 0; q < ticks.length; q++) removeMartyriaAt(act, ticks[q]);
            saveScoreCfg(o);
            commit();
        } catch (err) { safeEnd(true); busy = false; loadScoreCfg(); status = loc("Not written: ", "Οὐκ ἐγράφη· ") + errText(err); return; }
        busy = false;
        sel = -2;
        forceSync(act);
        syncEchosBox();
        status = loc("Initial martyria removed: the notes stay, the characters are read again.", "Ἡ ἀρχικὴ μαρτυρία ἀφῃρέθη· οἱ φθόγγοι μένουσιν, οἱ δὲ χαρακτῆρες αὖθις ἀναγιγνώσκονται.");
    }
    function removeCurrentChange() {
        var sec = currentSection();
        if (sec <= 0 || !view.changes[sec - 1]) { status = loc("Select a character after a later initial martyria first (the first one stays).", "Ἐπίλεξον πρῶτον χαρακτῆρα μετὰ ὑστέραν ἀρχικὴν μαρτυρίαν (ἡ πρώτη μένει)."); return; }
        removeEchosChanges([view.changes[sec - 1].tick]);
    }
    // MuseScore's playback is paused before the plugin changes the score in large ways (a change while it plays
    // was followed by a crash); "pause" does nothing that matters when nothing plays
    function pausePlayback() { try { cmd("pause"); } catch (e) { crumb("pause: " + errText(e)); } }
    // the section of the text the selection is in (0: from the start, k: from the k-th change of ἦχος)
    function currentSection() {
        if (!view || sel < 0) return 0;
        var r = rangeOf();
        return sectionOfMerged(r ? r[0] : sel);
    }
    // what a choice in the echos box will do now
    function echosWhere() {
        if (!view || !act) return "";
        var w = echosTarget(), n = view.changes ? view.changes.length + 1 : 1;
        if (w.kind === "new") return loc("A choice here places a new initial martyria at the selected note.", "Ἡ ἐπιλογὴ νέαν ἀρχικὴν μαρτυρίαν τίθησιν εἰς τὸν ἐπιλελεγμένον φθόγγον.");
        if (w.kind === "change") return loc("A choice here changes initial martyria " + (w.sec + 1) + " of " + n + ".", "Ἡ ἐπιλογὴ ἀλλάσσει τὴν ἀρχικὴν μαρτυρίαν " + (w.sec + 1) + " ἐκ τῶν " + n + ".");
        return loc("A choice here changes the first initial martyria.", "Ἡ ἐπιλογὴ ἀλλάσσει τὴν πρώτην ἀρχικὴν μαρτυρίαν.");
    }
    function sectionInfo() {
        if (!view || !view.changes || !view.changes.length) return "";
        var sec = currentSection();
        return sec === 0 ? loc("The echos from the start of the text (" + (view.changes.length + 1) + " initial martyriai in the text).",
                               "Ὁ ἦχος ἀπ’ ἀρχῆς τοῦ κειμένου (" + (view.changes.length + 1) + " ἀρχικαὶ μαρτυρίαι ἐν τῷ κειμένῳ).")
                         : loc("The echos from initial martyria " + (sec + 1) + " of " + (view.changes.length + 1) + " on.",
                               "Ὁ ἦχος ἀπὸ τῆς ἀρχικῆς μαρτυρίας " + (sec + 1) + " ἐκ τῶν " + (view.changes.length + 1) + " καὶ ἑξῆς.");
    }
    function findDialog() { return echosDialog; }
    function findBeatDialog() { return beatDialog; }                 // (for the stand-in's checks)
    function reportText() { return logArea.text; }
    function openEchosDialog() {
        var t = Engine.modeTemplates()[Math.max(0, modeBox.currentIndex)];
        echosDialog.mode = t ? t.mode : 1;
        echosDialog.pick = t ? t.id : 100;
        echosDialog.opt = !!cfg.optFthorai;
        echosDialog.open();
        Qt.callLater(revealEchosPick);
    }
    function revealEchosPick() {
        var ts = Engine.templatesOfMode(echosDialog.mode);
        for (var q = 0; q < ts.length; q++) if (ts[q].id === echosDialog.pick) { try { echosTemplates.positionViewAtIndex(q, ListView.Contain); } catch (e) {} }
    }
    function acceptEchosDialog() {
        var id = echosDialog.pick, opt = echosDialog.opt;
        echosDialog.close();
        if (opt !== !!cfg.optFthorai) setCfg("optFthorai", opt);
        var ix = Engine.templateIndex(id);
        if (ix < 0) return;
        modeBox.currentIndex = ix;
        setEchos(ix);
    }
    function syncEchosBox() {
        if (!act || !staffCfg(act)) return;
        var w = echosTarget(), sec = w.kind === "change" ? w.sec : (w.kind === "new" ? currentSection() : 0);
        var ch = (sec > 0 && view && view.changes[sec - 1]) ? view.changes[sec - 1] : null;
        var all = Engine.modeTemplates(), id = ch ? ch.templateId : staffCfg(act).templateId;
        for (var i = 0; i < all.length; i++) if (all[i].id === id) { modeBox.currentIndex = i; return; }
    }
    function startHere() {
        var p = selectionPlace();
        if (!p || !isByz(p.key) || p.tick < 0) { status = loc("Select the note of a Byzantine staff where its text should start.", "Ἐπίλεξον τὸν φθόγγον πενταγράμμου παρασημαντικῆς, ἀφ’ οὗ ἄρξεται τὸ κείμενον."); return; }
        pausePlayback();
        var o = scfgCopy(), i = p.key;
        try {
            begin(cmdName("start of the text", "ἀρχὴ τοῦ κειμένου"));
            placeMartyria(i, null);
            var kept = [], olds = echosChanges(i);
            for (var oc = 0; oc < olds.length; oc++) { if (olds[oc].tick <= p.tick) removeMartyriaAt(i, olds[oc].tick); else kept.push(olds[oc]); }
            o.staves[String(i)].changes = kept;
            var all = chordsIn(i, 0, p.tick);
            for (var k = 0; k < all.length; k++) {
                for (var l = all[k].el.lyrics.length - 1; l >= 0; l--) if (isOurs(all[k].el.lyrics[l])) removeElement(all[k].el.lyrics[l]);
                if (isOnly(i)) setHidden(i, all[k].tick, false);
            }
            o.staves[String(i)].startTick = p.tick;
            saveScoreCfg(o);
            placeMartyria(i, modeKeyOf(i));
            commit();
        } catch (e) { safeEnd(true); say(false, loc("Start of the text", "Ἀρχὴ τοῦ κειμένου"), errText(e)); }
        act = i;
        forceSync(i);
    }
    function measureAt(tick) {
        var m = curScore.firstMeasure;
        while (m) { if (m.tick.ticks <= tick && tick < m.tick.ticks + m.ticks.ticks) return m; m = m.nextMeasure; }
        return null;
    }
    // the staff type changes this plugin made on a staff (five lines, invisible, stemless), wherever they are
    function ourStaffTypeChanges(i) {
        var out = [], m = curScore.firstMeasure;
        while (m) {
            try {
                for (var k = 0; k < m.elements.length; k++) {
                    var e = m.elements[k];
                    if (e.type === Element.STAFFTYPE_CHANGE && e.staffIdx === i && (e.staffLines === 1 || e.staffLines >= 5) && e.staffInvisible) out.push(e);
                }
            } catch (ex) {}
            m = m.nextMeasure;
        }
        return out;
    }
    // Byzantine only: keep five staff lines but make them invisible; remove ledger lines, stems, clef,
    // key and time signature. The staff's barlines remain independent of the Byzantine bar marks.
    function setOnlyLook(i, on, t0) {
        if (on) {
            if (ourStaffTypeChanges(i).length) return;
            var m = measureAt(t0), c = cursorAt(i, m ? m.tick.ticks : 0);
            var stc = newElement(Element.STAFFTYPE_CHANGE);
            c.add(stc);
            stc.staffLines = 5; stc.staffInvisible = true; stc.staffShowLedgerlines = false; stc.staffStemless = true;
            stc.staffGenClef = false; stc.staffGenTimesig = false; stc.staffGenKeysig = false; stc.staffShowBarlines = true;
            return;
        }
        // back to a normal staff: the properties first (MuseScore keeps a change's staff type at the very start
        // of the score even after the change is deleted), then the change itself
        var all = ourStaffTypeChanges(i);
        for (var k = 0; k < all.length; k++) {
            var s2 = all[k];
            s2.staffLines = 5; s2.staffInvisible = false; s2.staffShowLedgerlines = true; s2.staffStemless = false;
            s2.staffGenClef = true; s2.staffGenTimesig = true; s2.staffGenKeysig = true;
            removeElement(s2);
        }
    }
    function showAll(i) {               // every note and rest of the staff visible again
        var all = chordsIn(i, 0, 1e9), n = 0;
        for (var k = 0; k < all.length; k++) { try { if (setHidden(i, all[k].tick, false)) n++; } catch (e) { crumb("show " + all[k].tick + ": " + errText(e)); } }
        return n;
    }
    // what the staff looks like now, in words (for the status line)
    function staffLook(i) {
        var staffIndex = parseTrack(i).staffIdx;
        var t0 = staffCfg(i) ? (staffCfg(i).startTick || 0) : 0, out = [];
        try { var sf = curScore.staves[staffIndex], f = fractionFromTicks(t0); out.push(sf.lines(f) + loc(" lines", " γραμμαί") + (sf.isLinesInvisible(f) ? loc(", invisible", ", ἀόρατοι") : "")); } catch (e) {}
        out.push(hiddenCount(i) + loc(" hidden notes or rests", " φθόγγοι ἢ παύσεις κεκρυμμένοι"));
        return out.join(", ");
    }
    function setStaffShow(i, show) {
        i = normKey(i);
        var staffIndex = parseTrack(i).staffIdx;
        var was = staffCfg(i) ? staffCfg(i).show : "off";
        if (was === show) return;
        pausePlayback();
        var o = scfgCopy(), t0 = was === "off" ? 0 : (staffCfg(i).startTick || 0), step = "start";
        busy = true;
        try {
            begin(cmdName(staffName(i) + " — " + show, staffName(i) + " — " + show));
            if (show === "off") delete o.staves[i];
            else if (was === "off") o.staves[i] = { show: show, templateId: Engine.modeTemplates()[Math.max(0, modeBox.currentIndex)].id, startTick: 0 };
            else o.staves[i].show = show;
            var anotherVoiceOnly = false;
            for (var sk in o.staves) if (sk !== i && parseTrack(sk).staffIdx === staffIndex && o.staves[sk].show === "only") anotherVoiceOnly = true;
            if (was === "only" && show !== "only") {                    // restore this voice; keep the staff type if another voice still needs it
                if (!anotherVoiceOnly) { step = "staff lines"; setOnlyLook(staffIndex, false, t0); }
                step = "notes"; paintTrack(i, false);
                if (o.staves[i]) delete o.staves[i].whiteState;
                if (!anotherVoiceOnly) { step = "slurs"; slursVisible(i, true); }
            }
            if (show === "off") {
                step = "neumes";
                var all = chordsIn(i, 0, 1e9);
                for (var k = 0; k < all.length; k++) {
                    var e = all[k].el;
                    for (var l = e.lyrics.length - 1; l >= 0; l--) if (isOurs(e.lyrics[l])) removeElement(e.lyrics[l]);
                }
                step = "martyria"; placeMartyria(i, null);
                var olds2 = echosChanges(i);
                for (var oc2 = 0; oc2 < olds2.length; oc2++) removeMartyriaAt(i, olds2[oc2].tick);
            }
            if (show === "only") { step = "staff type"; setOnlyLook(staffIndex, true, t0); step = "slurs"; slursVisible(i, false); step = "notes"; paintTrack(i, true); if (staffCfg(i) && staffCfg(i).whiteState) o.staves[i].whiteState = staffCfg(i).whiteState; }
            step = "settings"; saveScoreCfg(o);
            commit();
        } catch (e2) {
            safeEnd(true); busy = false; loadScoreCfg(); refreshStaffRows();
            status = staffName(i) + loc(": not changed (" + step + ": " + errText(e2) + "). Try Restore in tab Instruments.",
                                      "· οὐ μετεβλήθη (" + step + "· " + errText(e2) + "). Πειράθητι τῆς «Ἐπαναφορᾶς» ἐν τῷ «Ὄργανα».");
            say(false, loc("Instrument ", "Ὄργανον ") + staffName(i) + " → " + show + " (" + step + ")", errText(e2));
            return;
        }
        busy = false;
        refreshStaffRows();
        if (show === "off") { if (act === i) { act = ""; view = null; chips = []; sel = -2; } }
        else { act = i; syncEchosBox(); forceSync(i, true); }
        status = staffName(i) + ": " + (show === "off" ? loc("no Byzantine notation", "ἄνευ παρασημαντικῆς") : (show === "with" ? loc("Byzantine notation with the staff", "παρασημαντικὴ μετὰ πενταγράμμου") : loc("Byzantine notation only (experimental)", "μόνη ἡ παρασημαντική (πειραματικόν)")))
               + (was === "only" ? " — " + staffLook(i) : "") + ".";
    }
    // repair: a normal, fully visible staff, whatever happened before (the Byzantine text and its neumes stay)
    function restoreStaff(i) {
        i = normKey(i);
        var staffIndex = parseTrack(i).staffIdx;
        pausePlayback();
        var o = scfgCopy(), n = 0;
        busy = true;
        try {
            begin(cmdName(staffName(i) + " — staff restored", staffName(i) + " — ἐπαναφορά"));
            var otherOnly = false;
            for (var sk in scfg.staves) if (sk !== i && parseTrack(sk).staffIdx === staffIndex && scfg.staves[sk].show === "only") otherOnly = true;
            if (!otherOnly) setOnlyLook(staffIndex, false, 0);
            paintTrack(i, false);
            n = chordsIn(i, 0, 1e9).length;
            if (o.staves[i] && o.staves[i].show === "only") { o.staves[i].show = "with"; delete o.staves[i].whiteState; saveScoreCfg(o); }
            commit();
        } catch (e) { safeEnd(true); busy = false; status = staffName(i) + loc(": could not be restored: ", "· οὐκ ἐδυνήθη ἐπανελθεῖν· ") + errText(e); say(false, loc("Restore staff ", "Ἐπαναφορὰ πενταγράμμου ") + (i + 1), errText(e)); return; }
        busy = false;
        refreshStaffRows();
        if (isByz(i)) forceSync(i, true);
        status = staffName(i) + loc(" restored: ", " ἐπανῆλθεν· ") + staffLook(i) + ".";
        say(hiddenCount(i) === 0, loc("Restore staff ", "Ἐπαναφορὰ πενταγράμμου ") + (i + 1), staffLook(i));
    }

    // ================================================================== diagnostics
    function selectedChord() {
        var p = selectionPlace();
        if (!p || !p.el || p.el.type !== Element.CHORD) { say(false, loc("Select one note first (on a scratch score)", "Ἐπίλεξον πρῶτον ἕνα φθόγγον (ἐν δοκιμαστικῷ ἔργῳ)")); return null; }
        return p;
    }
    function yesNo(b) { return b ? loc("yes", "ναί") : loc("no", "οὔ"); }
    function anyAccBroken() { for (var k in st) if (st[k] && st[k].accBroken) return true; return false; }
    function diagApi() {
        logArea.append("=== API ===");
        say(null, "MuseScore", mscoreVersion + ", OS " + Qt.platform.os + loc(", plugin folder ", ", φάκελος ") + pluginDir() + ", " + division + loc(" ticks per crotchet", " ticks ἐν τετάρτῳ"));
        var c = curScore.newCursor();
        say(typeof c.addTuplet === "function", "Cursor.addTuplet", typeof c.addTuplet);
        say(Accidental.TWO_TWELFTH_FLAT !== undefined, loc("72-EDO accidentals (Wyschnegradsky)", "Σημεῖα μορίων οβ΄ (Wyschnegradsky)"), "TWO_TWELFTH_FLAT = " + Accidental.TWO_TWELFTH_FLAT);
        say(SymId.articTenutoAbove !== undefined, loc("Articulation symbols", "Σημεῖα ἀρθρώσεως"));
        say(Placement.ABOVE !== undefined, loc("Lyric placement", "Θέσις τῶν lyrics"), "ABOVE = " + Placement.ABOVE);
        say(Element.STAFFTYPE_CHANGE !== undefined, loc("Staff type changes (for Byzantine only)", "Μεταβολαὶ τύπου πενταγράμμου (διὰ τὴν μόνην παρασημαντικήν)"));
        say(stateSignal, loc("MuseScore reports undo/redo to the plugin", "Τὸ MuseScore ἀγγέλλει τὰς ἀναιρέσεις τῇ προσθήκῃ"),
            stateSignal ? yesNo(true) : loc("not seen yet (make any change and test again)", "οὔπω ἑωράθη (μετάβαλέ τι καὶ αὖθις δοκίμασον)"));
        say(hasMsTheme, loc("MuseScore's colours reachable", "Τὰ χρώματα τοῦ MuseScore προσιτά"), hasMsTheme ? (ui.theme.isDark ? loc("dark theme", "σκοτεινά") : loc("light theme", "φωτεινά")) : yesNo(false));
        var w = theWindow();
        say(!!w, loc("Plugin window reachable (to minimise/restore it)", "Τὸ παράθυρον προσιτόν (εἰς συστολὴν καὶ ἐπαναφοράν)"), w ? loc("visibility ", "ὄψις ") + w.visibility : yesNo(false));
        say(fontInstalled, loc("Neanes BN font installed in the system", "Ἡ γραφὴ Neanes BN ἐγκατεστημένη ἐν τῷ συστήματι"),
            fontInstalled ? yesNo(true) : loc("no: install Neanes.otf so the score shows the neumes without the plugin and in PDFs", "οὔ· ἐγκατάστησον τὸ Neanes.otf, ἵνα τὸ ἔργον καὶ ἄνευ τῆς προσθήκης καὶ ἐν τοῖς PDF τοὺς χαρακτῆρας δεικνύῃ"));
        say(!anyAccBroken(), loc("72-moria accidentals keep the pitch", "Τὰ σημεῖα τῶν μορίων τὸν φθόγγον φυλάττουσιν"),
            anyAccBroken() ? loc("no: tuning only until MuseScore is restarted", "οὔ· μόνη ἡ ἁρμογή, ἕως ἂν αὖθις ἀνοιχθῇ τὸ MuseScore") : loc("no problem seen", "οὐδὲν πρόβλημα ἑωράθη"));
        say(null, loc("Byzantine staves", "Πεντάγραμμα παρασημαντικῆς"), JSON.stringify(scfg.staves));
    }
    function diagAccidental() {           // attach a 72-EDO accidental to the selected note, check, then undo it
        logArea.append(loc("=== 72-moria accidental on the selected note (undone at once) ===", "=== Σημεῖον μορίων ἐπὶ τοῦ ἐπιλελεγμένου φθόγγου (εὐθὺς ἀναιρεῖται) ==="));
        var p = selectedChord(); if (!p) return;
        var nt = p.el.notes[p.el.notes.length - 1], pitch = nt.pitch, ok = false, kept = false;
        try {
            begin(cmdName("test", "δοκιμασία"));
            ok = attachAccidental(nt, "TWO_TWELFTH_FLAT");
            kept = nt.pitch === pitch;
            safeEnd(true);
            say(ok && kept, loc("TWO_TWELFTH_FLAT attached", "TWO_TWELFTH_FLAT προσετέθη"),
                loc("type ", "εἶδος ") + (ok ? loc("ok", "ὀρθόν") : loc("not set", "οὐκ ἐτέθη")) + loc(", pitch ", ", φθόγγος ") + (kept ? loc("kept", "ἐφυλάχθη") : pitch + " → " + nt.pitch));
        } catch (e) { safeEnd(true); say(false, loc("Accidental", "Σημεῖον"), errText(e)); }
    }
    function diagArticulation() {
        logArea.append(loc("=== Tenuto on the selected note ===", "=== Tenuto ἐπὶ τοῦ ἐπιλελεγμένου φθόγγου ==="));
        var p = selectedChord(); if (!p) return;
        try {
            var before = p.el.articulations.length;
            begin(cmdName("test", "δοκιμασία"));
            var a = newElement(Element.ARTICULATION);
            a.symbol = SymId.articTenutoAbove;
            p.el.add(a);
            commit();
            var ok = p.el.articulations.length === before + 1;
            say(ok, loc("Tenuto added", "Τὸ tenuto προσετέθη"), before + " → " + p.el.articulations.length);
            if (ok) setCfg("articulations", true);
        } catch (e) { safeEnd(true); say(false, "Tenuto", errText(e)); }
    }
    function diagSlur() {
        logArea.append(loc("=== Slur from the selected note to the next one ===", "=== Slur ἀπὸ τοῦ ἐπιλελεγμένου φθόγγου εἰς τὸν ἑξῆς ==="));
        var p = selectedChord(); if (!p) return;
        try {
            var c = cursorAt(p.staffIdx, p.tick); c.next();
            if (!c.element) { say(false, loc("There is no next note", "Οὐκ ἔστιν ἑξῆς φθόγγος")); return; }
            var t1 = c.tick, n0 = curScore.spanners.length;
            begin(cmdName("test", "δοκιμασία"));
            var sl = newElement(Element.SLUR);
            sl.spannerTick = fractionFromTicks(p.tick);
            sl.spannerTicks = fractionFromTicks(t1 - p.tick);
            slurCursor(p.staffIdx).add(sl);
            commit();
            var n1 = curScore.spanners.length, attached = sl.startElement !== null && sl.endElement !== null;
            say(n1 === n0 + 1, loc("Slur added", "Τὸ slur προσετέθη"), "spanners " + n0 + " → " + n1 + loc(", attached: ", ", συνῆπται: ") + yesNo(attached));
            if (n1 === n0 + 1 && attached) setCfg("slurs", true);
        } catch (e) { safeEnd(true); say(false, "Slur", errText(e)); }
    }
    // 0.0.13.3.cla (Mike): what the ἴσον = … indications of the staff mean on the staff, and the tempo MuseScore plays there
    function diagTempo() {
        logArea.append(loc("=== Tempo indications (ἴσον = …) and MuseScore's tempo ===", "=== Ἐνδείξεις χρόνου (ἴσον = …) καὶ ὁ χρόνος τοῦ MuseScore ==="));
        if (!act || !view) { say(false, loc("No Byzantine staff selected", "Οὐδὲν βυζαντινὸν πεντάγραμμον ἐπιλελεγμένον")); return; }
        var read = readStaff(act), t0 = read.t0, list = [];
        var base = (read.tempi || []).filter(function (x) { return x.tick === t0; });
        list.push({ tick: t0, unit: base.length ? base[0].unit : 4, written: base.length > 0 });
        (read.tempi || []).forEach(function (x) { if (x.tick !== t0) list.push({ tick: x.tick, unit: x.unit, written: true }); });
        list.sort(function (a, b) { return a.tick - b.tick; });
        for (var q = 0; q < list.length; q++) {
            var it = list[q], one = unitTicks(it.unit), nm = tempoOf(it.unit).label;
            var bpm = null;
            try { var c = cursorAt(act, it.tick); if (c && c.tempo !== undefined && c.tempo !== null && c.tempo > 0) bpm = Math.round(c.tempo * 60 * 100) / 100; } catch (e) {}
            // the first character after it without a time sign: how long its note is on the staff
            var seen = "";
            for (var k = 0; k < view.merged.length && !seen; k++) {
                var e2 = view.merged[k];
                if (e2.elementType !== "Note" || e2._ghost || !e2._staff || e2._staff.tick < it.tick) continue;
                if (q + 1 < list.length && e2._staff.tick >= list[q + 1].tick) break;
                if (e2.timeNeume || e2.gorgonNeume || (Engine.NEUME[e2.quantitativeNeume] && Engine.NEUME[e2.quantitativeNeume].spread.length !== 1)) continue;
                seen = loc("; the character at tick " + e2._staff.tick + " (one beat) has a note of " + e2._staff.ticks + " ticks", "· ὁ χαρακτὴρ εἰς τὸ " + e2._staff.tick + " (εἷς χρόνος) ἔχει φθόγγον " + e2._staff.ticks + " ticks");
                say(e2._staff.ticks === one, loc("ἴσον = " + nm + (it.written ? "" : " (from Settings)") + " at tick " + it.tick, "ἴσον = " + nm + (it.written ? "" : " (ἐκ τῶν προαιρέσεων)") + " εἰς τὸ " + it.tick),
                    loc("one beat = " + one + " ticks", "εἷς χρόνος = " + one + " ticks") + seen +
                    (bpm !== null ? loc("; MuseScore plays ♩ = " + bpm + " here", "· τὸ MuseScore παίζει ♩ = " + bpm + " ἐνταῦθα") : loc("; MuseScore's tempo here could not be read", "· ὁ χρόνος τοῦ MuseScore ἐνταῦθα οὐκ ἀνεγνώσθη")));
            }
            if (!seen) say(null, loc("ἴσον = " + nm + " at tick " + it.tick, "ἴσον = " + nm + " εἰς τὸ " + it.tick),
                           loc("one beat = " + one + " ticks; no character of one beat after it", "εἷς χρόνος = " + one + " ticks· οὐδεὶς χαρακτὴρ ἑνὸς χρόνου μετ’ αὐτήν") +
                           (bpm !== null ? loc("; MuseScore plays ♩ = " + bpm + " here", "· τὸ MuseScore παίζει ♩ = " + bpm + " ἐνταῦθα") : ""));
        }
    }
    function diagWindow() {
        logArea.append(loc("=== Minimise and restore this window ===", "=== Συστολὴ καὶ ἐπαναφορὰ τοῦ παραθύρου ==="));
        var w = theWindow();
        if (!w) { say(false, loc("The plugin window is not reachable", "Τὸ παράθυρον οὐκ ἔστι προσιτόν")); return; }
        var was = w.visibility;
        try { w.showMinimized(); } catch (e) { say(false, "showMinimized", errText(e)); return; }
        var now = w.visibility;
        windowBack.start();
        say(now === Window.Minimized, loc("Minimised", "Συνεστάλη"), loc("visibility ", "ὄψις ") + was + " → " + now + loc(" (it comes back in 2 seconds)", " (ἐπανέρχεται μετὰ δύο δευτερόλεπτα)"));
    }
    Timer { id: windowBack; interval: 2000; repeat: false; onTriggered: { var w = plugin.theWindow(); if (w) { w.showNormal(); plugin.say(w.visibility !== Window.Minimized, plugin.loc("Restored", "Ἐπανῆλθεν"), plugin.loc("visibility ", "ὄψις ") + w.visibility); } } }
    FontLoader { id: neanesFont; source: plugin.fontSource }

    // ================================================================== UI
    // colours: MuseScore's own theme (ui.theme), or light/dark if chosen in the settings
    Pane {
        id: mainPane
        x: 0
        y: 0
        width: plugin.paneW
        height: plugin.paneH
        padding: 10
        palette.window: plugin.cBg
        palette.windowText: plugin.cText
        palette.base: plugin.cField
        palette.alternateBase: plugin.cPanel
        palette.text: plugin.cText
        palette.button: plugin.cButton
        palette.buttonText: plugin.cText
        palette.brightText: plugin.cText
        palette.highlight: plugin.cAccent
        palette.highlightedText: "#ffffff"
        palette.light: Qt.lighter(plugin.cButton, 1.2)
        palette.midlight: Qt.lighter(plugin.cButton, 1.1)
        palette.mid: plugin.cStroke
        palette.dark: Qt.darker(plugin.cBg, plugin.dark ? 1.5 : 1.15)
        palette.shadow: "#000000"
        palette.placeholderText: plugin.cDim
        palette.toolTipBase: plugin.cPanel
        palette.toolTipText: plugin.cText
        palette.link: plugin.cAccent
        background: Rectangle { color: plugin.cBg }
        focus: true
        focusPolicy: Qt.ClickFocus
        Keys.onPressed: function (event) { plugin.arrowKey(event); }
        Menu {
            id: palCellMenu
            property string key: ""
            property string cid: ""
            property bool shown: true
            MenuItem {
                text: palCellMenu.shown ? plugin.loc("Hide from the palette (it stays under More)", "Ἀπόκρυψις ἐκ τῆς παλέτας (μένει ἐν τοῖς Πλείοσι)")
                                        : plugin.loc("Show in the palette", "Προσθήκη εἰς τὴν παλέταν")
                onTriggered: plugin.palToggle(palCellMenu.key, palCellMenu.cid)
            }
            MenuItem { text: plugin.loc("Edit this palette", "Διόρθωσις ταύτης τῆς παλέτας"); onTriggered: plugin.palSetEdit(palCellMenu.key, true) }
            // 0.1.0 (Mike): a beat count you made can be deleted; Neanes's 2 to 8 cannot
            MenuItem {
                objectName: "beatDelete"
                visible: palCellMenu.key === "beatCounts" && plugin.isUserBeatCount(palCellMenu.cid)
                height: visible ? implicitHeight : 0
                text: plugin.loc("Delete this beat count", "Διαγραφὴ τούτου τοῦ ἀριθμοῦ χρόνων")
                onTriggered: plugin.deleteBeatCount(palCellMenu.cid)
            }
        }
        Menu {
            id: palHeadMenu
            property string key: ""
            MenuItem { text: plugin.loc("Edit palette", "Διόρθωσις παλέτας"); onTriggered: plugin.palSetEdit(palHeadMenu.key, true) }
            MenuItem { text: plugin.loc("Show all its characters", "Δεῖξον πάντας τοὺς χαρακτῆρας αὐτῆς"); onTriggered: plugin.palShowAll(palHeadMenu.key) }
            MenuItem { text: plugin.loc("Back to the default", "Ἐπαναφορὰ εἰς τὰ ἀρχικά"); onTriggered: plugin.palReset(palHeadMenu.key) }
        }
    ColumnLayout {
        anchors.fill: parent
        spacing: 6

        RowLayout {
            Image { objectName: "appIcon"; source: "nenano.png"; sourceSize.width: 56; sourceSize.height: 56; Layout.preferredWidth: 28; Layout.preferredHeight: 28; smooth: true; mipmap: true }      // 0.1.0: the plugin's icon
            Label { text: plugin.loc("Nenano", "Νενανῶ") + "  " + plugin.versionText; font.bold: true; font.pixelSize: 16 }
            Item { Layout.fillWidth: true }
            Label {
                opacity: 0.85
                text: plugin.act !== ""
                      ? plugin.staffName(plugin.act) + (plugin.isOnly(plugin.act) ? plugin.loc(" · Byzantine only (experimental)", " · μόνη ἡ παρασημαντική (πειραματικόν)") : plugin.loc(" · Byzantine with the staff", " · παρασημαντικὴ μετὰ πενταγράμμου"))
                      : plugin.loc("No Byzantine staff", "Οὐδὲν πεντάγραμμον παρασημαντικῆς")
            }
        }

        // the Byzantine text of the staff in this window: one line, scrolled sideways (also with the mouse wheel)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 124
            color: plugin.cPanel
            border.color: plugin.cStroke
            radius: 4
            Flickable {
                id: chipScroll
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                flickableDirection: Flickable.HorizontalFlick
                contentWidth: Math.max(chipRow.width, width)
                contentHeight: height
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.horizontal: ScrollBar { policy: chipScroll.contentWidth > chipScroll.width ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded }
                Row {
                    id: chipRow
                    spacing: 4
                    Label {
                        visible: plugin.chips.length === 0
                        width: chipScroll.width
                        wrapMode: Text.WordWrap
                        text: plugin.loc("Tab Instruments: choose which staves read Byzantine notation. Then click a note of such a staff, or write on it.",
                                       "Ἐν τῷ «Ὄργανα» ἐπίλεξον τίνα πεντάγραμμα τῇ παρασημαντικῇ ἀναγιγνώσκεται· εἶτα ἐπίλεξον φθόγγον αὐτῶν ἢ γράφε ἐν αὐτοῖς.")
                        color: plugin.cDim
                    }
                    Repeater {
                        id: chipRep
                        model: plugin.chips
                        delegate: Row {
                            spacing: 3
                            Rectangle { visible: modelData.bar; width: 2; height: 104; color: plugin.cText }
                            Rectangle {
                                width: Math.max(62, chipCol.implicitWidth + 12)
                                height: 104
                                radius: 4
                                color: plugin.inSel(modelData.idx) ? plugin.cSel : (modelData.type === "ModeKey" ? plugin.cModeChip : ((modelData.type === "Martyria" || modelData.type === "Tempo") ? plugin.cMartChip : (modelData.type === "End" ? plugin.cPanel : plugin.cField)))
                                border.color: plugin.inSel(modelData.idx) ? plugin.cAccent : plugin.cStroke
                                opacity: modelData.ghost ? 0.5 : 1.0
                                Column {
                                    id: chipCol
                                    anchors.centerIn: parent
                                    spacing: 1
                                    Item {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: Math.max(glyphText.implicitWidth, 10)
                                        height: 46
                                        Text { id: glyphText; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.glyph; font.family: neanesFont.name; font.pixelSize: 34; color: plugin.cText }
                                    }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.top; font.bold: !modelData.glyph; font.pixelSize: modelData.glyph ? 11 : 13; color: plugin.cText }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.mid; font.pixelSize: 10; font.italic: modelData.prov; color: plugin.cDim }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.low; font.pixelSize: 11; color: plugin.cPitch }
                                }
                                Rectangle {
                                    visible: modelData.bad
                                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                                    anchors.leftMargin: 4; anchors.rightMargin: 4; anchors.bottomMargin: 3
                                    height: 2
                                    color: plugin.cBad
                                }
                                MouseArea { anchors.fill: parent; onClicked: function (mouse) { plugin.selectChip(modelData.idx, (mouse.modifiers & Qt.ShiftModifier) !== 0); } }
                            }
                        }
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: function (wheel) { plugin.wheelChips(wheel.angleDelta.x, wheel.angleDelta.y); wheel.accepted = true; }
            }
        }
        Label { Layout.fillWidth: true; text: plugin.detail; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight }
        // a φθορά suggested from the staff: one line, never in the way (the work goes on without an answer)
        Rectangle {
            objectName: "fthoraAskBar"
            Layout.fillWidth: true
            visible: plugin.fthoraAsk !== null && plugin.cfg.fthoraSuggest === "ask"
            implicitHeight: askRow.implicitHeight + 10
            radius: 4
            color: Qt.rgba(plugin.cAccent.r, plugin.cAccent.g, plugin.cAccent.b, 0.14)
            border.color: plugin.cAccent
            ColumnLayout {
                id: askRow
                anchors.fill: parent
                anchors.margins: 5
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label { Layout.fillWidth: true; text: plugin.fthoraAsk ? plugin.fthoraAsk.text : ""; wrapMode: Text.WordWrap }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Show", "Δεῖξον"); onClicked: plugin.showFthoraAsk() }
                }
                // every φθορά that fits: the equal ones first, the weaker ones below
                Repeater {
                    model: plugin.fthoraAsk ? plugin.fthoraAsk.alts : []
                    delegate: RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        opacity: modelData.weaker ? 0.75 : 1
                        MarkGlyph {
                            Layout.preferredWidth: 44; Layout.preferredHeight: 30
                            glyph: Engine.fthoraGlyph(modelData.name)
                            family: neanesFont.name; size: 44; color: plugin.cText
                        }
                        Text { text: Engine.fthoraLetterGlyph(modelData.name); font.family: neanesFont.name; font.pixelSize: 22; color: plugin.cText; Layout.preferredWidth: 16 }
                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            font.bold: plugin.fthoraAsk && plugin.fthoraAsk.tried === index
                            text: Engine.fthoraName(modelData.key, plugin.cfg.lang) + plugin.loc(", on character " + modelData.n + ": " + modelData.gain + " notes fit better", ", ἐπὶ τοῦ χαρακτῆρος " + modelData.n + "· " + modelData.gain + " φθόγγοι ἁρμόζουσι κάλλιον")
                                  + (modelData.weaker ? plugin.loc(" (weaker)", " (ἀσθενεστέρα)") : "")
                        }
                        Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Try", "Δοκίμασον"); highlighted: plugin.fthoraAsk && plugin.fthoraAsk.tried === index; onClicked: plugin.tryFthora(index) }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Item { Layout.fillWidth: true }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("No suggestions in this score", "Ἄνευ προτάσεων ἐν τῷ ἔργῳ τούτῳ"); onClicked: plugin.setScoreSuggest(false) }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Agree", "Συμφωνῶ"); highlighted: true; onClicked: plugin.agreeFthora() }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Disagree", "Διαφωνῶ"); onClicked: plugin.disagreeFthora() }
                }
            }
        }

        // Equivalent running-elaphron and hyporoe-with-gorgon spellings, shown with their own previews
        Rectangle {
            objectName: "runAskBar"
            Layout.fillWidth: true
            visible: plugin.runAsk !== null
            Layout.minimumHeight: runContent.implicitHeight + 10
            implicitHeight: runContent.implicitHeight + 10
            radius: 4
            color: Qt.rgba(plugin.cAccent.r, plugin.cAccent.g, plugin.cAccent.b, 0.14)
            border.color: plugin.cAccent
            ColumnLayout {
                id: runContent
                anchors.fill: parent
                anchors.margins: 5
                spacing: 4
                Label { Layout.fillWidth: true; text: plugin.runAsk ? plugin.runAsk.text : ""; wrapMode: Text.WordWrap }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Text {
                        Layout.preferredWidth: 74; Layout.minimumWidth: 74
                        Layout.preferredHeight: 46; Layout.minimumHeight: 46
                        text: Engine.neumeText({ elementType: "Note", quantitativeNeume: "RunningElaphron" })
                        font.family: neanesFont.name; font.pixelSize: 42; color: plugin.cText; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    }
                    Label { Layout.fillWidth: true; text: plugin.loc("Syneches elaphron", "Συνεχὲς ἐλαφρόν"); wrapMode: Text.WordWrap }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Write it", "Γράψον"); highlighted: true; onClicked: plugin.acceptRunning("RunningElaphron") }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Text {
                        Layout.preferredWidth: 74; Layout.minimumWidth: 74
                        Layout.preferredHeight: 46; Layout.minimumHeight: 46
                        text: Engine.neumeText({
                            elementType: "Note", quantitativeNeume: "Hyporoe",
                            gorgonNeume: plugin.runAsk && plugin.runAsk.alternatives && plugin.runAsk.alternatives.length > 1
                                          ? plugin.runAsk.alternatives[1].gorgon : "Gorgon_Top"
                        })
                        font.family: neanesFont.name; font.pixelSize: 42; color: plugin.cText; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    }
                    Label { Layout.fillWidth: true; text: plugin.loc("Hyporoe with gorgon", "Ὑπορροὴ μετὰ γοργοῦ"); wrapMode: Text.WordWrap }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Write it", "Γράψον"); onClicked: plugin.acceptRunning("Hyporoe") }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("No", "Οὔ"); onClicked: plugin.declineRunning() }
                }
            }
        }

        // the tabs: on a narrow window they go on to a second line
        Flow {
            id: tabs
            objectName: "tabFlow"
            property int currentIndex: 0
            Layout.fillWidth: true
            spacing: 2
            Repeater {
                model: [plugin.loc("Tones", "Φθόγγοι"), plugin.loc("Time · Expression · Bars", "Χρόνος · Ποιότης · Διαστολαί"), plugin.loc("Accidentals · Phthorai", "Ἀλλοιώσεις · Φθοραί"),
                        plugin.loc("Custom martyriai", "Ἴδιαι μαρτυρίαι"), plugin.loc("Echos", "Ἦχος"), plugin.loc("Instruments", "Ὄργανα"),
                        plugin.loc("Remote palette", "Παλέτα ἐξ ἀποστάσεως"), plugin.loc("Settings", "Προαιρέσεις"), plugin.loc("Diagnostics", "Δοκιμασίαι")]
                delegate: TabButton {
                    focusPolicy: Qt.NoFocus
                    checkable: false
                    checked: tabs.currentIndex === index
                    text: modelData
                    width: implicitWidth + 10
                    onClicked: tabs.currentIndex = index
                }
            }
        }
        StackLayout {
            id: tabStack
            objectName: "tabStack"
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: tabs.currentIndex

            // characters
            ScrollView {
                clip: true
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 4
                    // the main actions, large and coloured; Delete apart from the others
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        ActionButton {
                            text: plugin.loc("Martyria (automatic)", "Μαρτυρία (αὐτομάτη)")
                            icon: Engine.martyriaText("Thi", "Delta")
                            iconFamily: neanesFont.name
                            iconSize: 24
                            iconShift: -10
                            fill: plugin.cMartFill
                            tip: plugin.loc("Automatic recognition and placement of martyria: writes after the selected character the martyria of the note reached there.",
                                            "Αὐτομάτη ἀναγνώρισις καὶ θέσις μαρτυρίας· γράφει μετὰ τὸν ἐπιλελεγμένον χαρακτῆρα τὴν μαρτυρίαν τοῦ φθόγγου εἰς ὃν ἐφθάσαμεν.")
                            onClicked: plugin.addMartyria()
                        }
                        ActionButton {
                            text: plugin.loc("Snap to scale", "Προσαρμογὴ εἰς τὴν κλίμακα")
                            icon: "♮"
                            iconSize: 20
                            fill: plugin.cSnapFill
                            tip: plugin.loc("The notes go to the scale of the echos: accidentals are taken off, the ἕλξις of Ζω stays. On the selected characters (shift-click, or a range in the score), or on the whole text.",
                                            "Οἱ φθόγγοι εἰς τὴν κλίμακα τοῦ ἤχου· τὰ σημεῖα ἀφαιροῦνται, ἡ ἕλξις τοῦ Ζω μένει. Ἐπὶ τῶν ἐπιλελεγμένων (shift ἢ περιοχὴ ἐν τῷ ἔργῳ) ἢ ἐφ’ ὅλου τοῦ κειμένου.")
                            onClicked: plugin.snapToScale()
                        }
                        Button { focusPolicy: Qt.NoFocus; implicitWidth: 48; implicitHeight: 40; text: "◀"; onClicked: plugin.moveSel(-1) }
                        Button { focusPolicy: Qt.NoFocus; implicitWidth: 48; implicitHeight: 40; text: "▶"; onClicked: plugin.moveSel(1) }
                        Item { width: 18; height: 40 }
                        ActionButton {
                            text: plugin.loc("Delete", "Ἀφαίρεσις")
                            icon: "✕"
                            iconSize: 16
                            fill: plugin.cDeleteFill
                            tip: plugin.loc("Deletes the selected characters (shift-click selects several).",
                                            "Ἀφαιρεῖ τοὺς ἐπιλελεγμένους χαρακτῆρας (shift-κλὶκ ἐπιλέγει πλείονας).")
                            onClicked: plugin.deleteSel()
                        }
                    }
                    TextField {
                        id: palSearchField
                        Layout.fillWidth: true
                        placeholderText: plugin.loc("Search characters (English, Greek or Romanian)", "Ἀναζήτησις χαρακτήρων (ἑλληνιστί, ἀγγλιστὶ ἢ ῥουμανιστί)")
                        onTextChanged: plugin.palSearch = text
                        Keys.onEscapePressed: { text = ""; mainPane.forceActiveFocus(); }
                    }
                    Repeater {
                        model: plugin.palSearch.length ? [] : Engine.paletteSections("characters")
                        delegate: PaletteSection { host: plugin; key: modelData.key; title: plugin.loc(modelData.en, modelData.grc); family: neanesFont.name; Layout.fillWidth: true }
                    }
                    Label {
                        visible: plugin.palSearch.length > 0
                        text: plugin.palSearchItems().length + plugin.loc(" found", " εὑρέθησαν")
                        color: plugin.cDim
                    }
                    Flow {
                        visible: plugin.palSearch.length > 0
                        Layout.fillWidth: true
                        spacing: 0
                        Repeater {
                            model: plugin.palSearch.length ? plugin.palSearchItems() : []
                            delegate: PaletteCell {
                                family: neanesFont.name; glyph: modelData.glyph; tip: modelData.tip; small: modelData.small
                                lit: plugin.palLit("up", modelData.id)
                                textColor: plugin.cText; strokeColor: plugin.cStroke; hoverColor: plugin.cSel; accentColor: plugin.cAccent
                                onActivated: plugin.putNeume(modelData.id)
                            }
                        }
                    }
                }
            }

            // time
            ScrollView {
                clip: true
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 4
                    Label {
                        text: plugin.loc("On the selected character. A gorgon-family sign divides one beat: it sits on the 2nd note of the group and takes time from the note before it.",
                                       "Ἐπὶ τοῦ ἐπιλελεγμένου χαρακτῆρος. Τὰ γοργὰ ἕνα χρόνον διαιροῦσιν· τίθενται ἐπὶ τοῦ δευτέρου φθόγγου τῆς ὁμάδος καὶ χρόνον ἀφαιροῦσι τοῦ προηγουμένου.")
                        wrapMode: Text.WordWrap; Layout.fillWidth: true; opacity: 0.8
                    }
                    // 0.0.13.cla: the χρόνος (moved here from Settings) and the tempo indications
                    Label { text: plugin.loc("Chronos: one beat of the text = (ison = …)", "Ὁ χρόνος· εἷς χρόνος τοῦ κειμένου = (ἴσον = …)"); font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Label {
                        text: plugin.loc("With nothing or the first character selected: for the whole text. On another character: from that character on (a tempo indication before it). On a beat with no character (a rest, the beat after the text, an empty staff): on that beat. On a tempo indication: its value. The notes on the staff stay exactly as they are; only the characters are read again with the new value. Delete removes a selected indication.",
                                       "Μηδενὸς ἢ τοῦ πρώτου χαρακτῆρος ἐπιλελεγμένου· δι’ ὅλου τοῦ κειμένου. Ἐπ’ ἄλλου χαρακτῆρος· ἀπ’ αὐτοῦ καὶ ἑξῆς. Ἐπὶ χρόνου ἄνευ χαρακτῆρος (παύσεως, τοῦ χρόνου μετὰ τὸ κείμενον, κενοῦ πενταγράμμου)· ἐπ’ αὐτοῦ. Ἐπ’ ἐνδείξεως χρόνου· ἡ ἀξία αὐτῆς. Οἱ φθόγγοι τοῦ πενταγράμμου μένουσιν ὡς ἔχουσιν· μόνον οἱ χαρακτῆρες ἀναγιγνώσκονται πάλιν μὲ τὴν νέαν ἀξίαν.")
                        wrapMode: Text.WordWrap; Layout.fillWidth: true; opacity: 0.8
                    }
                    RowLayout {
                        spacing: 10
                        Flow {
                            Layout.fillWidth: true; spacing: 4
                            Repeater {
                                model: plugin.tempoUnits
                                delegate: Button {
                                    objectName: "tempoBtn" + index
                                    focusPolicy: Qt.NoFocus
                                    text: modelData.label
                                    font.pixelSize: 18
                                    implicitWidth: 44
                                    highlighted: Math.abs(plugin.tempoPick - modelData.unit) < 1e-6
                                    onClicked: plugin.tempoPick = modelData.unit
                                }
                            }
                        }
                        Column {
                            spacing: 2
                            Text { text: plugin.loc("Preview", "Προεπισκόπησις"); font.pixelSize: 13; font.bold: true; color: plugin.cText }
                            Row {
                                spacing: 4
                                Text { text: Engine.neumeText({ elementType: "Note", quantitativeNeume: "Ison" }); font.family: neanesFont.name; font.pixelSize: 44; color: plugin.cText; anchors.verticalCenter: parent.verticalCenter }
                                Text { objectName: "tempoPreview"; text: "= " + plugin.tempoLabel(plugin.tempoPick); font.pixelSize: 26; color: plugin.cText; anchors.verticalCenter: parent.verticalCenter }
                            }
                        }
                    }
                    RowLayout {
                        Button { objectName: "tempoSet"; focusPolicy: Qt.NoFocus; text: plugin.loc("Write it", "Γράψον"); onClicked: plugin.setTempo(plugin.tempoPick) }
                        CheckBox { objectName: "tempoShow"; text: plugin.loc("Show on the score", "Ὁρατὸν ἐν τῇ παρτιτούρᾳ"); checked: plugin.cfg.showTempo !== false; onToggled: plugin.setTempoShown(checked) }
                    }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("No time sign", "Ἄνευ σημείου χρόνου"); onClicked: plugin.setTime("none") }
                    Repeater {
                        model: Engine.paletteSections("time")
                        delegate: PaletteSection { host: plugin; key: modelData.key; title: plugin.loc(modelData.en, modelData.grc); family: neanesFont.name; Layout.fillWidth: true }
                    }
                    Label {
                        text: plugin.loc("On the staff: vareia = tenuto, psēfiston = accent (when switched on in Settings); connecting homalon and syndesmos = slur; hyphen = tie (also over the barline: a tie over a barline on the staff is read as hyphen + ison). Antikenoma, homalon, endofonon, the plain heteron, the crosses, the beat counts and the letters have no staff sign: they are kept in the neume.",
                                       "Ἐν τῷ πενταγράμμῳ ἡ μὲν βαρεῖα γίνεται tenuto, τὸ δὲ ψηφιστὸν accent (εἰ ἐνεργὰ ταῦτα ἐν ταῖς Προαιρέσεσιν), τὸ δὲ συνδετικὸν ὁμαλὸν καὶ ὁ σύνδεσμος slur, τὸ δὲ ὑφὲν σύζευξις (καὶ ἐπὶ διαστολῆς· σύζευξις ἐπὶ διαστολῆς ἐν τῷ πενταγράμμῳ ἀναγιγνώσκεται ὡς ὑφὲν καὶ ἴσον). Τὸ ἀντικένωμα, τὸ ὁμαλόν, τὸ ἐνδόφωνον, τὸ ἁπλοῦν ἕτερον, οἱ σταυροί, οἱ ἀριθμοὶ τῶν χρόνων καὶ τὰ γράμματα σημεῖον ἐν τῷ πενταγράμμῳ οὐκ ἔχουσιν, ἀλλ’ ἐν τῷ χαρακτῆρι φυλάττονται.")
                        wrapMode: Text.WordWrap; Layout.fillWidth: true; opacity: 0.8
                    }
                }
            }

            // accidentals and φθοραί
            ScrollView {
                clip: true
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 4
                    Label { text: plugin.loc("Accidentals on the selected character (absolute moria; the values are in Settings)", "Ὑφέσεις καὶ διέσεις ἐπὶ τοῦ ἐπιλελεγμένου χαρακτῆρος (μόρια ἀπόλυτα· αἱ τιμαὶ ἐν ταῖς Προαιρέσεσιν)"); font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    ActionButton {
                        text: plugin.loc("Snap to scale", "Προσαρμογὴ εἰς τὴν κλίμακα")
                        icon: "♮"
                        iconSize: 20
                        fill: plugin.cSnapFill
                        tip: plugin.loc("The notes go to the scale of the echos: accidentals are taken off, the ἕλξις of Ζω stays. On the selected characters (shift-click, or a range in the score), or on the whole text.",
                                        "Οἱ φθόγγοι εἰς τὴν κλίμακα τοῦ ἤχου· τὰ σημεῖα ἀφαιροῦνται, ἡ ἕλξις τοῦ Ζω μένει. Ἐπὶ τῶν ἐπιλελεγμένων (shift ἢ περιοχὴ ἐν τῷ ἔργῳ) ἢ ἐφ’ ὅλου τοῦ κειμένου.")
                        onClicked: plugin.snapToScale()
                    }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("No accidental", "Ἄνευ ὑφέσεως καὶ διέσεως"); onClicked: plugin.setAccidental("none") }
                    Repeater {
                        model: Engine.paletteSections("accidentals")
                        delegate: PaletteSection { host: plugin; key: modelData.key; title: plugin.loc(modelData.en, modelData.grc); family: neanesFont.name; Layout.fillWidth: true }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.topMargin: 10; Layout.bottomMargin: 6; Layout.preferredHeight: 1; color: plugin.cText; opacity: 0.25 }
                    Label {
                        text: plugin.loc("A phthora on the selected character. It lasts until the next phthora (or a new initial martyria); an accidental lasts for one note only.",
                                       "Φθορὰ ἐπὶ τοῦ ἐπιλελεγμένου χαρακτῆρος. Διαρκεῖ μέχρι τῆς ἑξῆς φθορᾶς (ἢ νέας ἀρχικῆς μαρτυρίας)· ἡ δὲ ὕφεσις καὶ ἡ δίεσις ἑνὸς μόνου φθόγγου εἰσίν.")
                        font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Button { focusPolicy: Qt.NoFocus; text: plugin.loc("No phthora", "Ἄνευ φθορᾶς"); onClicked: plugin.setFthora("none") }
                        // 0.0.12.7.cla: a character of two notes with a second place: which of its notes
                        Repeater {
                            objectName: "fthoraPlaces"
                            model: { var _d = plugin.sel + plugin.chips.length + plugin.fthoraPick.slot; return plugin.fthoraPlaces(); }
                            delegate: Button {
                                focusPolicy: Qt.NoFocus
                                highlighted: plugin.fthoraSlot() === modelData.slot
                                text: plugin.loc("On its " + (modelData.atom === 0 ? "first" : "second") + " note (" + modelData.name + ")", "Ἐπὶ τοῦ " + (modelData.atom === 0 ? "πρώτου" : "δευτέρου") + " φθόγγου (" + modelData.name + ")")
                                onClicked: plugin.pickFthoraSlot(modelData.slot)
                            }
                        }
                    }
                    Repeater {
                        model: Engine.paletteSections("fthorai")
                        delegate: PaletteSection { host: plugin; key: modelData.key; title: plugin.loc(modelData.en, modelData.grc); family: neanesFont.name; Layout.fillWidth: true }
                    }
                    Label {
                        text: plugin.loc("On its own note a phthora changes the genus there (μεταβολὴ γένους); on another note that note keeps its sound and is sung as the phthora's note (transposition, Chrysanthos §385). Each phthora holds a limited system below and above that note: a hard chromatic one a pentachord each way; a soft chromatic one as far as its letter's notes go (the letter above it is the note the written note is sung as); a diatonic one is not limited: it only transposes, and holds until another phthora or an initial martyria. Beyond the other systems the diatonic follows, each note in its natural place. The general diesis (on Ga), the general yphesis (on Ke) and the enharmonic phthora (on Zo, Vou or Ga) alter one note in their own octave only; elsewhere their buttons are greyed. The martyriai after a phthora show the written note with the sign of the note sung. The chroai come later.",
                                       "Ἐπὶ τοῦ ἰδίου φθόγγου ἡ φθορὰ τὸ γένος ἐκεῖ μεταβάλλει· ἐπ’ ἄλλου, ὁ φθόγγος τὸν ἦχον αὐτοῦ φυλάττει καὶ ψάλλεται ὡς ὁ φθόγγος τῆς φθορᾶς (μετάθεσις, Χρύσανθος §385). Ἑκάστη φθορὰ σύστημα ὡρισμένον κατέχει ὑποκάτω καὶ ὑπεράνω τοῦ φθόγγου τούτου· ἡ σκληρὰ χρωματικὴ πεντάχορδον ἑκατέρωθεν· ἡ μαλακὴ χρωματικὴ μέχρις ὅπου τὰ τοῦ γράμματος αὐτῆς φθάνει (τὸ ἐπ’ αὐτῆς γράμμα ἐστὶν ὁ φθόγγος ὡς ὃν ψάλλεται ὁ γεγραμμένος)· ἡ διατονικὴ ἀπεριόριστος· μόνον μετατίθησι, καὶ κρατεῖ μέχρι ἄλλης φθορᾶς ἢ ἀρχικῆς μαρτυρίας. Πέραν τῶν ἄλλων συστημάτων τὸ διατονικὸν ἕπεται, ἕκαστος φθόγγος ἐν τῇ φυσικῇ αὐτοῦ θέσει. Ἡ γενικὴ δίεσις (ἐπὶ τοῦ Γα), ἡ γενικὴ ὕφεσις (ἐπὶ τοῦ Κε) καὶ ἡ ἐναρμόνιος φθορὰ (ἐπὶ τοῦ Ζω, Βου ἢ Γα) ἕνα φθόγγον ἀλλοιοῦσιν ἐν τῇ ἰδίᾳ διαπασῶν μόνον· ἀλλαχοῦ τὰ κομβία αὐτῶν ἀμαυροῦνται. Αἱ μετὰ φθορὰν μαρτυρίαι τὸν γεγραμμένον φθόγγον δεικνύουσι μετὰ τοῦ σημείου τοῦ ψαλλομένου. Αἱ χρόαι ὕστερον.")
                        wrapMode: Text.WordWrap; Layout.fillWidth: true; opacity: 0.8
                    }
                }
            }

            // custom martyriae: the letter, its octave (ticks), the sign, and the letter on top of the sign or below it
            ScrollView {
                clip: true
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 6
                    Label {
                        text: plugin.loc("Build a martyria of your own and write it after the selected character. It is kept as you built it; if its letter or octave is not the note reached there, it is underlined. (Its sign is not checked yet.)",
                                       "Σύνθες ἰδίαν μαρτυρίαν καὶ γράψον αὐτὴν μετὰ τὸν ἐπιλελεγμένον χαρακτῆρα. Φυλάττεται ὡς συνετέθη· εἰ τὸ γράμμα ἢ ἡ διαπασῶν αὐτῆς οὐκ ἔστιν ὁ ἐνταῦθα φθόγγος, ὑπογραμμίζεται. (Τὸ σημεῖον αὐτῆς οὔπω ἐλέγχεται.)")
                        wrapMode: Text.WordWrap; Layout.fillWidth: true; opacity: 0.8
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        ActionButton {
                            text: plugin.loc("Write this martyria", "Γράφω ταύτην τὴν μαρτυρίαν")
                            icon: Engine.customMartyriaHtml(plugin.cmSpec(), 24)
                            iconFamily: neanesFont.name
                            iconSize: 24
                            iconShift: -10
                            fill: plugin.cMartFill
                            tip: plugin.loc("Writes the martyria built below right after the selected character.", "Γράφει τὴν κάτωθι συντεθεῖσαν μαρτυρίαν εὐθὺς μετὰ τὸν ἐπιλελεγμένον χαρακτῆρα.")
                            onClicked: plugin.addCustomMartyria()
                        }
                        ActionButton {
                            text: plugin.loc("Martyria (automatic)", "Μαρτυρία (αὐτομάτη)")
                            icon: Engine.martyriaText("Thi", "Delta")
                            iconFamily: neanesFont.name
                            iconSize: 24
                            iconShift: -10
                            fill: plugin.cMartFill
                            tip: plugin.loc("Automatic recognition and placement of martyria: writes after the selected character the martyria of the note reached there.",
                                            "Αὐτομάτη ἀναγνώρισις καὶ θέσις μαρτυρίας· γράφει μετὰ τὸν ἐπιλελεγμένον χαρακτῆρα τὴν μαρτυρίαν τοῦ φθόγγου εἰς ὃν ἐφθάσαμεν.")
                            onClicked: plugin.addMartyria()
                        }
                        ActionButton {
                            objectName: "deleteMartyria"
                            text: plugin.loc("Delete martyria", "Ἀφαίρεσις μαρτυρίας")
                            icon: "✕"
                            iconSize: 18
                            fill: "#b5534a"
                            tip: plugin.loc("Takes away the martyria after the selected character (or the martyria selected).", "Ἀφαιρεῖ τὴν μαρτυρίαν τὴν μετὰ τὸν ἐπιλελεγμένον χαρακτῆρα (ἢ τὴν ἐπιλελεγμένην μαρτυρίαν).")
                            onClicked: plugin.deleteMartyria()
                        }
                    }
                    // one large button for each part (the letter alone, the sign alone, the ticks alone); a click drops down
                    // its choices. Letter on top: ticks, letter, sign from the top down; letter below: sign, letter, ticks.
                    // The whole martyria, larger still, on the right.
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Label { text: plugin.loc("The letter", "Τὸ γράμμα"); height: 30; verticalAlignment: Text.AlignVCenter; font.bold: true }
                        RadioButton { focusPolicy: Qt.NoFocus; text: plugin.loc("on top of the sign", "ὑπεράνω τοῦ σημείου"); checked: plugin.cmTop; onClicked: plugin.cmTop = true }
                        RadioButton { focusPolicy: Qt.NoFocus; text: plugin.loc("below the sign", "ὑποκάτω τοῦ σημείου"); checked: !plugin.cmTop; onClicked: plugin.cmTop = false }
                    }
                    Row {
                        spacing: 30
                        Column {
                            spacing: 8
                            Repeater {
                                model: plugin.cmTop ? ["ticks", "letter", "sign"] : ["sign", "letter", "ticks"]
                                delegate: PartPicker {
                                    property string part: modelData
                                    host: plugin
                                    family: neanesFont.name
                                    under: part === "sign" ? Engine.glyphOf("Note", "Pa") : ""
                                    glyphSize: part === "ticks" ? 60 : 90
                                    title: part === "letter" ? plugin.loc("Letter", "Γράμμα") : (part === "sign" ? plugin.loc("Sign", "Σημεῖον") : plugin.loc("Ticks (octave)", "Κεραῖαι (διαπασῶν)"))
                                    glyphs: part === "letter" ? Engine.MART_LETTERS.map(function (x) { return Engine.glyphOf("Note", x); })
                                          : (part === "sign" ? Engine.martRootKeys().map(function (x) { return Engine.glyphOf("RootSign", x); })
                                                             : [-3, -2, -1, 0, 1, 2, 3].map(function (o) { return Engine.martyriaTicksHtml(o, 70); }))
                                    tips: part === "letter" ? Engine.MART_LETTERS.map(function (x) { return Engine.greekNote(x); })
                                        : (part === "sign" ? Engine.martRootKeys() : ["−3", "−2", "−1", plugin.loc("none", "οὐδεμία"), "+1", "+2", "+3"])
                                    current: part === "letter" ? Engine.MART_LETTERS.indexOf(plugin.cmNote) : (part === "sign" ? Engine.martRootKeys().indexOf(plugin.cmRoot) : plugin.cmOct + 3)
                                    onChosen: function (index) {
                                        if (part === "letter") plugin.cmNote = Engine.MART_LETTERS[index];
                                        else if (part === "sign") plugin.cmRoot = Engine.martRootKeys()[index];
                                        else plugin.cmOct = index - 3;
                                    }
                                }
                            }
                        }
                        Column {
                            spacing: 2
                            Text { text: plugin.loc("Preview", "Προεπισκόπησις"); font.pixelSize: 13; font.bold: true; color: plugin.cText }
                            Item {
                                width: 220; height: 300
                                Text {
                                    anchors.centerIn: parent
                                    textFormat: Text.RichText
                                    text: Engine.customMartyriaHtml(plugin.cmSpec(), 130)
                                    font.family: neanesFont.name; font.pixelSize: 130; color: plugin.cText
                                }
                            }
                        }
                    }
                }
            }

            // echos (scrolls when the window is small)
            ScrollView {
                clip: true
                contentWidth: availableWidth
            ColumnLayout {
                width: parent.width
                spacing: 6
                // 0.0.12.6.cla: the initial martyria is chosen in a dialog like Neanes's (the list below stays for the rest of the plugin)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 74
                    radius: 6; color: plugin.cModeChip; border.color: plugin.cStroke
                    RowLayout {
                        anchors.fill: parent; anchors.margins: 8; spacing: 12
                        Text {
                            font.family: neanesFont.name; font.pixelSize: 34; color: plugin.cText
                            text: { var t = Engine.modeTemplates()[Math.max(0, modeBox.currentIndex)]; return t ? Engine.modeKeyGlyphs(t.id, { optional: !!plugin.cfg.optFthorai }) : ""; }
                        }
                        Column {
                            Layout.fillWidth: true
                            Text { color: plugin.cText; font.pixelSize: 15; font.bold: true; text: { var t = Engine.modeTemplates()[Math.max(0, modeBox.currentIndex)]; return t ? Engine.echosName(t.mode, plugin.cfg.lang) : ""; } }
                            Text { color: plugin.cDim; font.pixelSize: 13; text: { var t = Engine.modeTemplates()[Math.max(0, modeBox.currentIndex)]; return t ? Engine.templateDesc(t, plugin.cfg.lang) : ""; } }
                        }
                        Button {
                            objectName: "echosDialogButton"
                            focusPolicy: Qt.NoFocus
                            text: plugin.loc("Choose initial martyria…", "Ἐπιλογὴ ἀρχικῆς μαρτυρίας…")
                            onClicked: plugin.openEchosDialog()
                        }
                    }
                }
                LocCombo {
                    id: modeBox
                    objectName: "modeBox"
                    visible: false
                    Layout.fillWidth: true
                    model: Engine.modeTemplates().length
                    names: {
                        var t = Engine.modeTemplates(), out = [], lg = plugin.cfg.lang;
                        for (var i = 0; i < t.length; i++)
                            out.push(Engine.echosName(t[i].mode, lg) + " — " + Engine.templateDesc(t[i], lg) + " (" + Engine.greekNote(t[i].scaleNote, lg) + ", " + Engine.scaleName(t[i].scale, lg) + ")");
                        return out;
                    }
                    breaks: {
                        var t = Engine.modeTemplates(), out = [];
                        for (var i = 0; i < t.length; i++)
                            if (t[i].extra && (i === 0 || !t[i - 1].extra || t[i - 1].mode !== t[i].mode)) out.push(i);
                        return out;
                    }
                    onActivated: plugin.setEchos(currentIndex)
                }
                // the base of the ἦχος written as: the same two boxes as before; Πα follows from them (shown beside)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Label { text: plugin.loc("The base of the echos is written as", "Ἡ βάσις τοῦ ἤχου γράφεται ὡς"); wrapMode: Text.WordWrap; font.pixelSize: 15; font.bold: true }
                    ComboBox {
                        focusPolicy: Qt.NoFocus
                        id: baseNoteBox
                        objectName: "baseNoteBox"
                        Layout.preferredWidth: 150; Layout.preferredHeight: 46; font.pixelSize: 20
                        model: Engine.PA_NOTES.map(function (x) { return x.name; })
                        currentIndex: plugin.baseBoxes().note
                        onActivated: plugin.setBase(currentIndex, baseOctBox.currentIndex + 1)
                    }
                    ComboBox {
                        focusPolicy: Qt.NoFocus
                        id: baseOctBox
                        objectName: "baseOctBox"
                        Layout.preferredWidth: 120; Layout.preferredHeight: 46; font.pixelSize: 20
                        model: ["1", "2", "3", "4", "5", "6", "7"]
                        currentIndex: plugin.baseBoxes().oct - 1
                        onActivated: plugin.setBase(baseNoteBox.currentIndex, currentIndex + 1)
                    }
                    Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: plugin.baseCompareText(); opacity: 0.85 }
                }
                Label {
                    text: plugin.loc("For the passage of the selected initial martyria only, up to the next one; with several characters selected, for them only (a new initial martyria at their start, and the one before it again right after them). The choice below decides whether the characters or the notes stay.",
                                   "Διὰ τὸ μέρος τῆς ἐπιλελεγμένης ἀρχικῆς μαρτυρίας μόνον, μέχρι τῆς ἑξῆς· πλειόνων χαρακτήρων ἐπιλελεγμένων, δι’ αὐτοὺς μόνους (νέα ἀρχικὴ μαρτυρία ἐν τῇ ἀρχῇ αὐτῶν, καὶ ἡ πρὸ αὐτῶν πάλιν εὐθὺς μετ’ αὐτούς). Ἡ κάτωθι ἐπιλογὴ ὁρίζει εἰ οἱ χαρακτῆρες ἢ οἱ φθόγγοι μένουσιν.")
                    wrapMode: Text.WordWrap; Layout.fillWidth: true; opacity: 0.8
                }
                Label {
                    text: plugin.loc("With an initial martyria selected (or nothing, or the first note of the text), a choice here changes that martyria. With any other note or rest selected, a new initial martyria goes right there; the ones before and after it stay. Delete on a later martyria's chip removes it.",
                                   "Ἐπιλελεγμένης ἀρχικῆς μαρτυρίας (ἢ μηδενός, ἢ τοῦ πρώτου φθόγγου τοῦ κειμένου), ἡ ἐνταῦθα ἐπιλογὴ τὴν μαρτυρίαν ἐκείνην ἀλλάσσει. Ἐπιλελεγμένου δὲ ἄλλου φθόγγου ἢ παύσεως, νέα ἀρχικὴ μαρτυρία αὐτόθι τίθεται· αἱ πρὸ αὐτῆς καὶ μετ’ αὐτὴν μένουσιν. Ἡ Ἀφαίρεσις ἐπὶ τοῦ χαρακτῆρος ὑστέρας μαρτυρίας ἀφαιρεῖ αὐτήν.")
                    wrapMode: Text.WordWrap; Layout.fillWidth: true; opacity: 0.8
                }
                Label { text: plugin.echosWhere(); visible: text.length > 0; font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                RadioButton { focusPolicy: Qt.NoFocus; text: plugin.loc("The characters stay, the notes move to the new base", "Οἱ χαρακτῆρες μένουσιν, οἱ δὲ φθόγγοι εἰς τὴν νέαν βάσιν μετατίθενται"); checked: plugin.cfg.echosKeepsNeumes; onClicked: plugin.setCfg("echosKeepsNeumes", true) }
                RadioButton { focusPolicy: Qt.NoFocus; text: plugin.loc("The notes stay, the characters are read again", "Οἱ φθόγγοι μένουσιν, οἱ δὲ χαρακτῆρες αὖθις ἀναγιγνώσκονται"); checked: !plugin.cfg.echosKeepsNeumes; onClicked: plugin.setCfg("echosKeepsNeumes", false) }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("The text starts at the selected note", "Ἀρχὴ τοῦ κειμένου ὁ ἐπιλελεγμένος φθόγγος"); onClicked: plugin.startHere() }
                    Label { text: plugin.loc("(the initial martyria moves there)", "(ἐκεῖσε μετατίθεται ἡ ἀρχικὴ μαρτυρία)"); opacity: 0.8; height: 32; verticalAlignment: Text.AlignVCenter }
                }
            }
            }

            // instruments
            ScrollView {
                clip: true
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 4
                    Label {
                        text: plugin.loc("Which staves read Byzantine notation. A change goes into the score at once (one undo step).",
                                       "Τίνα πεντάγραμμα τῇ παρασημαντικῇ ἀναγιγνώσκεται. Πᾶσα μεταβολὴ εὐθὺς εἰς τὸ ἔργον εἰσέρχεται (ἓν βῆμα ἀναιρέσεως).")
                        wrapMode: Text.WordWrap; Layout.fillWidth: true; opacity: 0.8
                    }
                    Repeater {
                        model: plugin.staffRows
                        delegate: RowLayout {
                            Layout.fillWidth: true
                            Label { text: (modelData.idx + 1) + ". " + modelData.name; Layout.preferredWidth: 300; Layout.minimumWidth: 40; Layout.fillWidth: true; Layout.maximumWidth: 300; elide: Text.ElideRight }
                            LocCombo {
                                objectName: "staffShowBox"
                                Layout.preferredWidth: 300; Layout.minimumWidth: 170; Layout.maximumWidth: 300; Layout.fillWidth: true
                                model: 3
                                names: [plugin.loc("No Byzantine", "Ἄνευ παρασημαντικῆς"), plugin.loc("Byzantine with the staff", "Παρασημαντικὴ μετὰ πενταγράμμου"), plugin.loc("Byzantine only (experimental)", "Μόνη ἡ παρασημαντική (πειραματικόν)")]
                                currentIndex: ["off", "with", "only"].indexOf(modelData.show)
                                onActivated: plugin.setStaffShow(modelData.key, ["off", "with", "only"][currentIndex])
                            }
                            Button {
                                focusPolicy: Qt.NoFocus
                                text: plugin.loc("Restore", "Ἐπαναφορά")
                                ToolTip.visible: hovered
                                ToolTip.delay: 400
                                ToolTip.text: plugin.loc("Shows every note and rest of this staff again and gives it back its five lines (the neumes stay)",
                                                       "Πάντας τοὺς φθόγγους καὶ τὰς παύσεις τούτου τοῦ πενταγράμμου αὖθις δείκνυσι καὶ τὰς πέντε γραμμὰς ἀποδίδωσιν· οἱ χαρακτῆρες μένουσιν.")
                                onClicked: plugin.restoreStaff(modelData.key)
                            }
                        }
                    }
                    Label {
                        text: plugin.loc("Byzantine only is experimental. It paints the notes and their notation white and hides the five staff lines; notes continue to play. Switching back restores the staff and notation.",
                                       "Ἡ «μόνη παρασημαντικὴ» εἶναι πειραματική. Λευκαίνει τοὺς φθόγγους καὶ τὰ σημεῖα αὐτῶν καὶ κρύπτει τὰς πέντε γραμμάς· οἱ φθόγγοι ἔτι ἠχοῦσιν. Ὅταν δὲ ἐπανέλθῃς, ἀποκαθίστανται τὸ πεντάγραμμον καὶ ἡ σημειογραφία.")
                        wrapMode: Text.WordWrap; Layout.fillWidth: true; opacity: 0.8
                    }
                }
            }

            // 0.1.0: the remote palette: a phone, tablet or another computer on the same Wi-Fi
            ScrollView {
                clip: true
                contentWidth: availableWidth
                ColumnLayout {
                    width: parent.width
                    spacing: 8
                    Label {
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                        text: plugin.loc("A phone, tablet or another computer on the same Wi-Fi as a palette: start it here, then scan the QR code with the device's camera (or open the address in its browser). Keep this window open; it may be minimised, and it stays so: the remote palette never brings it up.",
                                         "Κινητόν, ταμπλέτα ἢ ἄλλος ὑπολογιστὴς ἐν τῷ αὐτῷ Wi-Fi ὡς παλέτα· ἐκκίνησον αὐτὴν ἐνταῦθα, εἶτα σάρωσον τὸν κώδικα QR διὰ τῆς φωτογραφικῆς μηχανῆς τῆς συσκευῆς (ἢ ἄνοιξον τὴν διεύθυνσιν ἐν τῷ περιηγητῇ αὐτῆς). Κράτει τὸ παράθυρον τοῦτο ἀνοικτόν· δύναται νὰ ἐλαχιστοποιηθῇ, καὶ μένει οὕτως· ἡ παλέτα ἐξ ἀποστάσεως οὐδέποτε ἐπαναφέρει αὐτό.")
                    }
                    RowLayout {
                        spacing: 8
                        Button { objectName: "remoteStart"; focusPolicy: Qt.NoFocus; enabled: !plugin.remote.running; text: plugin.loc("Start", "Ἔναρξις"); onClicked: plugin.remoteStart() }
                        Button { objectName: "remoteStop"; focusPolicy: Qt.NoFocus; enabled: plugin.remote.running; text: plugin.loc("Stop", "Παῦσις"); onClicked: plugin.remoteStop() }
                    }
                    Label {
                        objectName: "remoteState"
                        Layout.fillWidth: true; wrapMode: Text.WordWrap; font.bold: true
                        text: plugin.remote.running
                              ? plugin.loc("Running at " + plugin.remote.address + " · devices: " + plugin.remote.devices + " · taps: " + plugin.remote.taps,
                                           "Τρέχει εἰς " + plugin.remote.address + " · συσκευαί· " + plugin.remote.devices + " · πατήματα· " + plugin.remote.taps)
                              : plugin.loc("Not running.", "Οὐ τρέχει.")
                    }
                    Rectangle {
                        visible: plugin.remote.running && plugin.remote.qr.length > 0
                        Layout.preferredWidth: 264; Layout.preferredHeight: 264
                        color: "white"; radius: 4
                        Canvas {
                            id: remoteQr
                            objectName: "remoteQr"
                            anchors.fill: parent
                            property var rows: plugin.remote.qr
                            onRowsChanged: requestPaint()
                            onPaint: {
                                var c = getContext("2d"), n = rows ? rows.length : 0;
                                c.fillStyle = "white"; c.fillRect(0, 0, width, height);
                                if (!n) return;
                                var m = Math.floor(width / (n + 8)), o = Math.floor((width - m * n) / 2);
                                c.fillStyle = "black";
                                for (var y = 0; y < n; y++) for (var x = 0; x < n; x++) if (rows[y].charAt(x) === "1") c.fillRect(o + x * m, o + y * m, m, m);
                            }
                        }
                    }
                    TextField {
                        objectName: "remoteUrl"
                        visible: plugin.remote.running
                        Layout.fillWidth: true; readOnly: true; selectByMouse: true
                        text: plugin.remote.url
                    }
                    Label {
                        Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.8
                        text: plugin.loc("The first time: install Python 3 (python.org; on Windows tick \"Add python.exe to PATH\"). If Start does nothing, open the folder remote in the plugin folder and double-click " + plugin.remoteScript() + ". Windows asks once whether Python may use the network: allow it on private networks. On the device, \"Add to Home Screen\" keeps the palette as an app. Only devices that scanned the code can tap.",
                                         "Τὴν πρώτην φοράν· ἐγκατάστησον τὴν Python 3 (python.org· ἐν Windows σημείωσον \"Add python.exe to PATH\"). Ἐὰν τὸ «Ἔναρξις» μηδὲν πράξῃ, ἄνοιξον τὸν φάκελον remote ἐν τῷ φακέλῳ τοῦ πρόσθετου καὶ κλίκαρε δὶς τὸ " + plugin.remoteScript() + ". Τὰ Windows ἐρωτῶσιν ἅπαξ εἰ ἡ Python δύναται νὰ χρησιμοποιῇ τὸ δίκτυον· ἐπίτρεψον ἐν ἰδιωτικοῖς δικτύοις. Ἐν τῇ συσκευῇ, τὸ «Add to Home Screen» κρατεῖ τὴν παλέταν ὡς ἐφαρμογήν. Μόνον συσκευαὶ αἳ ἐσάρωσαν τὸν κώδικα δύνανται νὰ πατῶσιν.")
                    }
                }
            }
            // settings
            ScrollView {
                clip: true
                contentWidth: availableWidth
                GridLayout {
                    width: parent.width
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 4
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Language", "Γλῶσσα"); font.bold: true }
                    ComboBox { id: langBox; focusPolicy: Qt.NoFocus; Layout.preferredWidth: 330; Layout.minimumWidth: 180; Layout.maximumWidth: 330; Layout.fillWidth: true; model: Engine.LANGS.map(function (x) { return x.name; }); currentIndex: Engine.LANGS.map(function (x) { return x.code; }).indexOf(plugin.cfg.lang) < 0 ? 0 : Engine.LANGS.map(function (x) { return x.code; }).indexOf(plugin.cfg.lang); onActivated: plugin.setCfg("lang", Engine.LANGS[currentIndex].code) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Window colours", "Χρώματα τοῦ παραθύρου") }
                    LocCombo {
                        Layout.preferredWidth: 330; Layout.minimumWidth: 180; Layout.maximumWidth: 330; Layout.fillWidth: true
                        model: 3
                        names: [plugin.loc("As MuseScore", "Ὡς τὸ MuseScore") + (plugin.hasMsTheme ? "" : plugin.loc(" (not available)", " (οὐ διαθέσιμον)")), plugin.loc("Light", "Φωτεινά"), plugin.loc("Dark", "Σκοτεινά")]
                        currentIndex: Math.max(0, ["auto", "light", "dark"].indexOf(plugin.cfg.theme))
                        onActivated: plugin.setCfg("theme", ["auto", "light", "dark"][currentIndex])
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Microtones (72 moria to the octave)", "Τὰ μόρια (οβ΄ ἐν τῇ διαπασῶν)") }
                    CheckBox { focusPolicy: Qt.NoFocus; checked: plugin.cfg.microtones; onClicked: plugin.setCfg("microtones", checked) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Microtonal accidentals on the staff", "Σημεῖα μορίων ἐν τῷ πενταγράμμῳ"); enabled: plugin.cfg.microtones }
                    LocCombo {
                        enabled: plugin.cfg.microtones; Layout.preferredWidth: 330; Layout.minimumWidth: 180; Layout.maximumWidth: 330; Layout.fillWidth: true
                        model: 3
                        names: [plugin.loc("Wyschnegradsky: exact 72-EDO (1 moria = 1/12 tone)", "Wyschnegradsky· ἀκριβῆ (ἓν μόριον = 1/12 τόνου)"), plugin.loc("Gould arrows (indicative)", "Βέλη τοῦ Gould (κατὰ προσέγγισιν)"), plugin.loc("None (tuning only)", "Οὐδέν (μόνη ἡ ἁρμογή)")]
                        currentIndex: ["wyschnegradsky", "gould", "none"].indexOf(plugin.cfg.accStyle)
                        onActivated: plugin.setCfg("accStyle", ["wyschnegradsky", "gould", "none"][currentIndex])
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Dotted gorgon", "Γοργὸν μετὰ στιγμῆς") }
                    LocCombo {
                        Layout.preferredWidth: 330; Layout.minimumWidth: 180; Layout.maximumWidth: 330; Layout.fillWidth: true
                        model: 2
                        names: [plugin.loc("¾ + ¼ (Chrysanthos, 1832)", "¾ + ¼ (Χρύσανθος, 1832)"), "⅔ + ⅓ (Neanes, Unicode TN20)"]
                        currentIndex: plugin.cfg.dottedGorgon === "neanes" ? 1 : 0
                        onActivated: plugin.setCfg("dottedGorgon", currentIndex === 1 ? "neanes" : "chrysanthos")
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("A tie on the staff (also over the barline) is written with the hyphen", "Σύζευξις ἐν τῷ πενταγράμμῳ (καὶ ὑπὲρ τὴν διαστολήν) γράφεται μὲ τὸ ὑφέν") }
                    LocCombo {
                        objectName: "tieGlyphBox"
                        Layout.preferredWidth: 330; Layout.minimumWidth: 180; Layout.maximumWidth: 330; Layout.fillWidth: true
                        model: 2
                        names: [plugin.loc("below", "κάτω"), plugin.loc("above", "ἄνω")]
                        currentIndex: plugin.cfg.tieGlyph === "YfenAbove" ? 1 : 0
                        onActivated: plugin.setCfg("tieGlyph", currentIndex === 1 ? "YfenAbove" : "YfenBelow")
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Attraction of Zo (diatonic): lowered when the melody goes down", "Ἕλξις τοῦ Ζω (διατονικόν)· ὑφίεται, ὅταν τὸ μέλος κατέλθῃ") }
                    LocCombo {
                        Layout.preferredWidth: 330; Layout.minimumWidth: 180; Layout.maximumWidth: 330; Layout.fillWidth: true
                        model: 4
                        names: [plugin.loc("below Di (to Ga or lower)", "ὑπὸ τὸν Δι (εἰς τὸν Γα ἢ κατωτέρω)"), plugin.loc("to Di", "εἰς τὸν Δι"), plugin.loc("to Ke (as Neanes plays it)", "εἰς τὸν Κε (ὡς ἐν τῷ Neanes)"), plugin.loc("never", "οὐδέποτε")]
                        currentIndex: Math.max(0, ["belowDi", "toDi", "toKe", "off"].indexOf(plugin.cfg.zoReach))
                        onActivated: plugin.setCfg("zoReach", ["belowDi", "toDi", "toKe", "off"][currentIndex])
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Attraction of Zo, moria", "Ἕλξις τοῦ Ζω, μόρια") }
                    SpinBox { from: -12; to: 0; value: plugin.cfg.zoMoria; onValueChanged: if (value !== plugin.cfg.zoMoria) plugin.setCfg("zoMoria", value) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Attraction of Ke in the Legetos (Βου–Κε a perfect fourth), moria; 0 = none", "Ἕλξις τοῦ Κε ἐν τῷ Λεγέτῳ (Βου–Κε τετάρτη τέλεια), μόρια· 0 = οὐδεμία") }
                    SpinBox { from: -12; to: 0; value: plugin.cfg.keMoria === undefined ? -2 : plugin.cfg.keMoria; onValueChanged: if (value !== (plugin.cfg.keMoria === undefined ? -2 : plugin.cfg.keMoria)) plugin.setCfg("keMoria", value) }
                    Label { Layout.columnSpan: 2; Layout.fillWidth: true; Layout.topMargin: 6; wrapMode: Text.WordWrap; font.bold: true
                            text: plugin.loc("Attractions (ἕλξεις), in development: each acts only when ticked", "Ἕλξεις (ἐν ἀναπτύξει)· ἑκάστη ἐνεργεῖ μόνον σημειωθεῖσα") }
                    Repeater {
                        model: Engine.elxeisList()
                        delegate: RowLayout {
                            Layout.columnSpan: 2; Layout.fillWidth: true
                            Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc(modelData.en, modelData.grc) }
                            CheckBox { objectName: "elx_" + modelData.id; focusPolicy: Qt.NoFocus; checked: plugin.elxOn()[modelData.id]; onClicked: plugin.setCfg("elx_" + modelData.id, checked) }
                        }
                    }
                    Label { text: plugin.loc("Three notes typed on the staff, up and back (1:1:2), become a petastē", "Τρεῖς φθόγγοι γραφέντες ἐν τῷ πενταγράμμῳ, ἄνω καὶ πάλιν (1:1:2), γίνονται πεταστή"); wrapMode: Text.WordWrap; Layout.fillWidth: true; Layout.minimumWidth: 80 }
                    LocCombo {
                        Layout.preferredWidth: 330; Layout.minimumWidth: 180; Layout.maximumWidth: 330; Layout.fillWidth: true
                        model: 3
                        names: [plugin.loc("within one beat (♬♪)", "ἐν ἑνὶ χρόνῳ (♬♪)"), plugin.loc("1 to 4 beats", "ἀπὸ ἑνὸς ἕως τεσσάρων χρόνων"), plugin.loc("never", "οὐδέποτε")]
                        currentIndex: Math.max(0, ["beat", "any", "off"].indexOf(plugin.cfg.petastiRead))
                        onActivated: plugin.setCfg("petastiRead", ["beat", "any", "off"][currentIndex])
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Rests of the staff: write a Byzantine pause for every rest (off: only where you wrote one or deleted a note; the other rests are gaps)", "Αἱ παύσεις τοῦ πενταγράμμου· παῦσις τῆς παρασημαντικῆς γράφεται δι᾽ ἑκάστην (ἄνευ τούτου· μόνον ὅπου σὺ ἔγραψας ἢ φθόγγον ἀφεῖλες· αἱ λοιπαὶ μένουσι κεναί)") }
                    CheckBox { objectName: "autoFillRestsBox"; focusPolicy: Qt.NoFocus; checked: !!plugin.cfg.autoFillRests; onClicked: plugin.setCfg("autoFillRests", checked) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("A character written over others from the palette: the notes after it", "Χαρακτὴρ γραφεὶς ἐκ τῆς παλέτας ἐπ᾽ ἄλλων· οἱ μετ᾽ αὐτὸν φθόγγοι") }
                    LocCombo {
                        objectName: "afterWriteBox"
                        Layout.preferredWidth: 330; Layout.minimumWidth: 180; Layout.maximumWidth: 330; Layout.fillWidth: true
                        model: 2
                        names: [plugin.loc("follow the Byzantine characters", "ἀκολουθοῦσι τοῖς χαρακτῆρσι"), plugin.loc("keep their pitch on the staff (the characters after it are read again)", "φυλάττουσι τὸ ὕψος αὐτῶν ἐν τῷ πενταγράμμῳ (οἱ ἑξῆς χαρακτῆρες ἀναγινώσκονται ἐκ νέου)")]
                        currentIndex: plugin.cfg.afterWrite === "staff" ? 1 : 0
                        onActivated: plugin.setCfgQuiet("afterWrite", currentIndex === 1 ? "staff" : "text")
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Phthorai from the staff: when a passage needs accidentals that one phthora would make unnecessary", "Φθοραὶ ἐκ τοῦ πενταγράμμου· ὅταν μέρος τι σημείων χρῄζῃ, ἃ μία φθορὰ περιττὰ ἂν ἐποίει") }
                    LocCombo {
                        objectName: "fthoraSuggestBox"
                        Layout.preferredWidth: 330; Layout.minimumWidth: 180; Layout.maximumWidth: 330; Layout.fillWidth: true
                        model: 3
                        names: [plugin.loc("ask (Accept / Decline)", "ἐρώτησις (Ναί / Οὔ)"), plugin.loc("write it at once (Undo takes it back)", "εὐθὺς γράφεται (ἡ Ἀναίρεσις ἀναιρεῖ)"), plugin.loc("never", "οὐδέποτε")]
                        currentIndex: Math.max(0, ["ask", "auto", "off"].indexOf(plugin.cfg.fthoraSuggest))
                        onActivated: plugin.setCfg("fthoraSuggest", ["ask", "auto", "off"][currentIndex])
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("In this score", "Ἐν τῷ ἔργῳ τούτῳ") }
                    CheckBox {
                        objectName: "scoreSuggestBox"
                        focusPolicy: Qt.NoFocus
                        text: plugin.loc("suggest phthorai (kept in the score)", "προτάσεις φθορῶν (φυλάττεται ἐν τῷ ἔργῳ)")
                        checked: !plugin.scfg.suggestOff
                        onClicked: plugin.setScoreSuggest(checked)
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Neume size: with the staff / Byzantine only (pt)", "Μέγεθος χαρακτήρων· μετὰ πενταγράμμου / μόνης παρασημαντικῆς (pt)") }
                    RowLayout {
                        SpinBox { from: 8; to: 40; value: plugin.cfg.neumeSize; onValueChanged: if (value !== plugin.cfg.neumeSize) plugin.setCfg("neumeSize", value) }
                        SpinBox { from: 8; to: 48; value: plugin.cfg.neumeSizeOnly; onValueChanged: if (value !== plugin.cfg.neumeSizeOnly) plugin.setCfg("neumeSizeOnly", value) }
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Martyria size, initial and in the text (pt)", "Μέγεθος μαρτυριῶν, ἀρχικῆς τε καὶ τῶν ἐν τῷ κειμένῳ (pt)") }
                    SpinBox { from: 8; to: 48; value: plugin.cfg.martyriaSize; onValueChanged: if (value !== plugin.cfg.martyriaSize) plugin.setCfg("martyriaSize", value) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Show the base of the echos and its pitch by the initial martyria", "Δείκνυται ἡ βάσις τοῦ ἤχου καὶ ὁ φθόγγος αὐτῆς παρὰ τὴν ἀρχικὴν μαρτυρίαν") }
                    CheckBox { focusPolicy: Qt.NoFocus; checked: plugin.cfg.baseText; onClicked: plugin.setCfg("baseText", checked) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Raise the neumes and martyriai above the staff (staff spaces)", "Ἀνύψωσις τῶν χαρακτήρων καὶ τῶν μαρτυριῶν ὑπὲρ τὸ πεντάγραμμον (διαστήματα γραμμῶν)") }
                    SpinBox {
                        from: 0; to: 80; stepSize: 5
                        value: Math.round((plugin.cfg.raise === undefined ? 1.5 : plugin.cfg.raise) * 10)
                        textFromValue: function (v) { return (v / 10).toFixed(1); }
                        valueFromText: function (t) { return Math.round(parseFloat(t) * 10); }
                        onValueChanged: if (value / 10 !== plugin.cfg.raise) plugin.setCfg("raise", value / 10)
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Initial martyriai: this much higher than the neumes (staff spaces); one you moved yourself stays where you put it", "Αἱ ἀρχικαὶ μαρτυρίαι· τοσοῦτον ὑψηλότεραι τῶν χαρακτήρων (διαστήματα γραμμῶν)· ἣν αὐτὸς μετέθηκας, μένει ὅπου ἔθηκας") }
                    SpinBox {
                        objectName: "mkRaiseBox"
                        from: 0; to: 100; stepSize: 5
                        value: Math.round((plugin.cfg.mkRaise === undefined ? 3.5 : plugin.cfg.mkRaise) * 10)
                        textFromValue: function (v) { return (v / 10).toFixed(1); }
                        valueFromText: function (t) { return Math.round(parseFloat(t) * 10); }
                        onValueChanged: if (value / 10 !== plugin.cfg.mkRaise) plugin.setCfg("mkRaise", value / 10)
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Byzantine only (experimental): bring the neumes down towards the hidden line (staff spaces)", "Μόνη ἡ παρασημαντική (πειραματικόν)· κατάγονται οἱ χαρακτῆρες πρὸς τὴν κεκρυμμένην γραμμήν (διαστήματα γραμμῶν)") }
                    SpinBox {
                        from: -40; to: 100; stepSize: 5
                        value: Math.round(plugin.cfg.onlyLower * 10)
                        textFromValue: function (v) { return (v / 10).toFixed(1); }
                        valueFromText: function (t) { return Math.round(parseFloat(t) * 10); }
                        onValueChanged: if (value / 10 !== plugin.cfg.onlyLower) plugin.setCfg("onlyLower", value / 10)
                    }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("After a click on the palette the keyboard goes back to the score", "Μετὰ τὴν ἐπιλογὴν χαρακτῆρος τὸ πληκτρολόγιον εἰς τὸ ἔργον ἐπανέρχεται") }
                    CheckBox { focusPolicy: Qt.NoFocus; checked: plugin.cfg.keysToScore; onClicked: plugin.setCfg("keysToScore", checked) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("A character written from the palette starts note input right after it", "Χαρακτὴρ γραφεὶς ἐκ τῆς παλέτας ἄρχεται τῆς εἰσαγωγῆς φθόγγων εὐθὺς μετ’ αὐτόν") }
                    CheckBox { focusPolicy: Qt.NoFocus; checked: plugin.cfg.paletteNoteInput; onClicked: plugin.setCfg("paletteNoteInput", checked) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Minimise this window when I work on another instrument", "Συστέλλεται τὸ παράθυρον, ὅταν ἐν ἄλλῳ ὀργάνῳ ἐργάζωμαι") }
                    CheckBox { focusPolicy: Qt.NoFocus; checked: plugin.cfg.autoWindow; onClicked: plugin.setCfg("autoWindow", checked) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Write tenuto / accent (test first)", "Γράφεται tenuto καὶ accent (δοκίμασον πρότερον)") }
                    CheckBox { focusPolicy: Qt.NoFocus; checked: plugin.cfg.articulations; onClicked: plugin.setCfg("articulations", checked) }
                    Label { Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Write slurs (test first)", "Γράφεται slur (δοκίμασον πρότερον)") }
                    CheckBox { focusPolicy: Qt.NoFocus; checked: plugin.cfg.slurs; onClicked: plugin.setCfg("slurs", checked) }
                    Label { Layout.columnSpan: 2; Layout.fillWidth: true; Layout.minimumWidth: 80; wrapMode: Text.WordWrap; text: plugin.loc("Accidentals, absolute moria", "Ὑφέσεις καὶ διέσεις, μόρια ἀπόλυτα"); font.bold: true }
                    Flow {                                  // two to a line, or one on a narrow window
                        Layout.columnSpan: 2
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: Engine.ACCIDENTAL_MARKS
                            delegate: Row {
                                spacing: 6
                                Text { width: 34; anchors.verticalCenter: parent.verticalCenter; text: Engine.neumeText({ elementType: "Note", quantitativeNeume: "Ison", accidental: modelData.key }); font.family: neanesFont.name; font.pixelSize: 22; color: plugin.cText }
                                Label { width: 150; anchors.verticalCenter: parent.verticalCenter; text: plugin.loc(modelData.en, modelData.grc); elide: Text.ElideRight }
                                SpinBox {
                                    from: -24; to: 24
                                    value: plugin.cfg.accidentalMoria[modelData.key]
                                    onValueModified: { var m = {}; for (var k in plugin.cfg.accidentalMoria) m[k] = plugin.cfg.accidentalMoria[k]; m[modelData.key] = value; plugin.setCfg("accidentalMoria", m); }
                                }
                            }
                        }
                    }
                }
            }

            // diagnostics
            ColumnLayout {
                spacing: 4
                Label {
                    text: plugin.loc("Run the tests on a scratch score, with one note selected. Save your work before testing slurs.",
                                   "Αἱ δοκιμασίαι ἐν δοκιμαστικῷ ἔργῳ γίγνονται, ἑνὸς φθόγγου ἐπιλελεγμένου. Πρὸ τῆς τῶν slur δοκιμασίας φύλαξον τὸ ἔργον σου.")
                    color: "#e07a3a"; font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true
                }
                Flow {
                    Layout.fillWidth: true; spacing: 4
                    Button { focusPolicy: Qt.NoFocus; text: "API"; onClicked: plugin.diagApi() }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("72-moria accidental", "Σημεῖον μορίων"); onClicked: plugin.diagAccidental() }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Tenuto", "Tenuto"); onClicked: plugin.diagArticulation() }
                    Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Slur", "Slur"); onClicked: plugin.diagSlur() }
                    Button { objectName: "noRemoteWin"; focusPolicy: Qt.NoFocus; text: plugin.loc("Minimise / restore", "Συστολὴ καὶ ἐπαναφορά"); onClicked: plugin.diagWindow() }
                    Button { objectName: "diagTempo"; focusPolicy: Qt.NoFocus; text: plugin.loc("Tempo indications", "Ἐνδείξεις χρόνου"); onClicked: plugin.diagTempo() }
                    Button { objectName: "noRemoteCopy"; focusPolicy: Qt.NoFocus; text: plugin.loc("Copy report", "Ἀντίγραψον τὴν ἀναφοράν"); onClicked: { logArea.selectAll(); logArea.copy(); logArea.deselect(); } }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: plugin.cField
                    border.color: plugin.cStroke
                    radius: 3
                    ScrollView {
                        anchors.fill: parent
                        anchors.margins: 4
                        clip: true
                        TextArea { id: logArea; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; font.family: "Consolas"; font.pixelSize: 12; color: plugin.cText; text: "" }
                    }
                }
            }
        }

        RowLayout {
            Label { Layout.fillWidth: true; text: plugin.status; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight }
            Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Close", "Κλεῖσον"); onClicked: { ticker.running = false; plugin.saveWinSize(); quit(); } }
        }
    }
    }

    // 0.0.13.3.cla: Create + in the beat counts' palette
    Popup {
        id: beatDialog
        objectName: "beatDialog"
        property alias text: beatField.text
        modal: true; focus: true
        closePolicy: Popup.CloseOnEscape
        width: 340
        x: Math.round((plugin.paneW - width) / 2); y: Math.round((plugin.paneH - height) / 3)
        padding: 16
        background: Rectangle { color: plugin.cBg; border.color: plugin.cStroke; radius: 8 }
        onOpened: beatField.forceActiveFocus()
        contentItem: ColumnLayout {
            spacing: 10
            Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; font.bold: true; text: plugin.loc("A new beat count", "Νέος ἀριθμὸς χρόνων") }
            Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; color: plugin.cDim
                    text: plugin.loc("The number of beats of a bar. It is added to the beat counts shown in the palette and kept for every score.",
                                     "Ὁ ἀριθμὸς τῶν χρόνων τοῦ μέτρου. Προστίθεται εἰς τοὺς δεικνυμένους ἐν τῇ παλέτᾳ καὶ φυλάσσεται δι’ ὅλα τὰ ἔργα.") }
            TextField {
                id: beatField
                objectName: "beatField"
                Layout.preferredWidth: 120
                validator: RegularExpressionValidator { regularExpression: /[0-9]{0,3}/ }
                placeholderText: "12"
                onAccepted: { if (plugin.createBeatCount(text)) beatDialog.close(); }
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Cancel", "Ἀκύρωσις"); onClicked: beatDialog.close() }
                Button { objectName: "beatCreate"; focusPolicy: Qt.NoFocus; highlighted: true; text: plugin.loc("Create", "Δημιουργία")
                         onClicked: { if (plugin.createBeatCount(beatField.text)) beatDialog.close(); } }
            }
        }
    }
    // 0.0.12.6.cla: choosing the initial martyria, as in Neanes: the eight ἦχοι on the left, the initial martyriai
    // of the chosen ἦχος on the right (as they are written), the optional diatonic φθοραί, Cancel / Update
    Popup {
        id: echosDialog
        objectName: "echosDialog"
        property int mode: 1
        property int pick: 100
        property bool opt: false
        modal: true; focus: true
        closePolicy: Popup.CloseOnEscape
        width: Math.max(420, Math.min(plugin.paneW - 30, 780))
        height: Math.max(360, Math.min(plugin.paneH - 30, 660))
        x: Math.round((plugin.paneW - width) / 2); y: Math.round((plugin.paneH - height) / 2)
        padding: 16
        background: Rectangle { color: plugin.cBg; border.color: plugin.cStroke; radius: 8 }
        contentItem: ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Column {
                    Layout.fillWidth: true
                    Text { text: plugin.loc("Choose initial martyria", "Ἐπιλογὴ ἀρχικῆς μαρτυρίας"); color: plugin.cText; font.pixelSize: 17; font.bold: true }
                    Text { text: plugin.loc("Choose an initial martyria.", "Ἐπίλεξον ἀρχικὴν μαρτυρίαν."); color: plugin.cDim; font.pixelSize: 14 }
                }
                ToolButton { text: "✕"; focusPolicy: Qt.NoFocus; onClicked: echosDialog.close() }
            }
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: 14
                Rectangle {
                    Layout.preferredWidth: 230; Layout.fillHeight: true
                    color: plugin.cPanel; radius: 4
                    ListView {
                        id: echosModes
                        objectName: "echosModes"
                        anchors.fill: parent; anchors.margins: 4
                        clip: true; spacing: 2
                        model: 8
                        delegate: Rectangle {
                            width: echosModes.width; height: modeLabel.implicitHeight + 16
                            radius: 4
                            color: echosDialog.mode === index + 1 ? plugin.cSel : "transparent"
                            border.color: echosDialog.mode === index + 1 ? plugin.cStroke : "transparent"
                            Text {
                                id: modeLabel
                                anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; anchors.margins: 10
                                wrapMode: Text.WordWrap
                                text: ["①", "②", "③", "④", "⑤", "⑥", "⑦", "⑧"][index] + "  " + Engine.echosName(index + 1, plugin.cfg.lang)
                                color: echosDialog.mode === index + 1 ? plugin.cText : plugin.cDim
                                font.pixelSize: 15; font.bold: echosDialog.mode === index + 1
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    echosDialog.mode = index + 1;
                                    var ts = Engine.templatesOfMode(index + 1), keep = false;
                                    for (var q = 0; q < ts.length; q++) if (ts[q].id === echosDialog.pick) keep = true;
                                    if (!keep && ts.length) echosDialog.pick = ts[0].id;
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    color: "transparent"; border.color: plugin.cStroke; radius: 2
                    ListView {
                        id: echosTemplates
                        objectName: "echosTemplates"
                        anchors.fill: parent; anchors.margins: 1
                        clip: true
                        model: Engine.templatesOfMode(echosDialog.mode)
                        ScrollBar.vertical: ScrollBar {}
                        delegate: Rectangle {
                            width: echosTemplates.width; height: tplCol.implicitHeight + 24
                            color: echosDialog.pick === modelData.id ? plugin.cModeChip : "transparent"
                            border.color: echosDialog.pick === modelData.id ? plugin.cText : "transparent"
                            Column {
                                id: tplCol
                                anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; anchors.margins: 16
                                spacing: 6
                                Text {
                                    text: Engine.modeKeyGlyphs(modelData.id, { optional: echosDialog.opt })
                                    font.family: neanesFont.name; font.pixelSize: 36
                                    color: echosDialog.pick === modelData.id ? plugin.cText : plugin.cDim
                                }
                                Text {
                                    width: parent.width; wrapMode: Text.WordWrap
                                    text: Engine.templateDesc(modelData, plugin.cfg.lang)
                                    color: echosDialog.pick === modelData.id ? plugin.cText : plugin.cDim
                                    font.pixelSize: 15
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: echosDialog.pick = modelData.id
                                onDoubleClicked: { echosDialog.pick = modelData.id; plugin.acceptEchosDialog(); }
                            }
                        }
                    }
                }
            }
            CheckBox {
                objectName: "echosOptFthorai"
                focusPolicy: Qt.NoFocus
                text: plugin.loc("Show diatonic phthorai", "Δεῖξον τὰς διατονικὰς φθοράς")
                checked: echosDialog.opt
                onClicked: echosDialog.opt = checked
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button { focusPolicy: Qt.NoFocus; text: plugin.loc("Cancel", "Ἀκύρωσις"); onClicked: echosDialog.close() }
                Button { objectName: "echosUpdate"; focusPolicy: Qt.NoFocus; text: "✓ " + plugin.loc("Update", "Ἐπικύρωσις"); highlighted: true; onClicked: plugin.acceptEchosDialog() }
            }
        }
    }

    Component.onDestruction: {
        ticker.running = false;
        try { saveWinSize(); } catch (e) {}
    }

    onRun: {
        crumb("plugin opened, version " + versionText + ", build " + buildText);
        if (claimWindow()) continueStartup();
    }
}
