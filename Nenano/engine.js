.pragma library
.import "tables.js" as Tables
.import "glyphs.js" as Glyphs
.import "lang.js" as Lang

// Byzantine engine core (pure JavaScript, no MuseScore calls).
// derive(): neume elements (Neanes JSON model) -> sounding notes, beats, martyriae.
// render(): derived notes -> a Western staff plan (measures, time signatures, notes, graces, marks)
//           following the user's conventions (crotchet = 1 beat, πεταστή as an upper-neighbour figure,
//           ψηφιστόν = accent, βαρεῖα = tenuto, ὁμαλόν = slur, σύνδεσμος = tie/slur).
// Licence: GPL-3.0-only (tables derived from Neanes).
// (0.0.13) Neanes BN's letter of the upper Νη, ν′ (U+E257), which Neanes does not have
(function () { var t = Glyphs.G.NoteIndicator; if (t && t["NoteIndicator.NiHigh"] === undefined) t["NoteIndicator.NiHigh"] = 0xE257; })();

var T = Tables.T;

var NOTE_VALUE = {};
var NOTE_BY_VALUE = {};
var NEUME = {};
(function init() {
    var i;
    for (i = 0; i < T.notes.length; i++) {
        NOTE_VALUE[T.notes[i].key] = T.notes[i].value;
        NOTE_BY_VALUE[T.notes[i].value] = T.notes[i].key;
    }
    for (i = 0; i < T.neumes.quantitative.length; i++) {
        NEUME[T.neumes.quantitative[i].id] = T.neumes.quantitative[i];
    }
})();

var LETTERS = ["D", "E", "F", "G", "A", "B", "C"];          // Πα Βου Γα Δι Κε Ζω Νη
var NAT_SEMITONES = [0, 2, 3, 5, 7, 9, 10];                 // above D
var NAT_TPC = [16, 18, 13, 15, 17, 19, 14];                 // MuseScore tonal pitch classes (C = 14)
var GREEK = ["Πα", "Βου", "Γα", "Δι", "Κε", "Ζω", "Νη"];

function mod(a, n) { return ((a % n) + n) % n; }

function intervalAbove(genus, v) {
    var g = T.genera[genus] || T.genera.Diatonic;
    return g.cycle[mod(v + g.phase_at_Pa, g.cycle_len)];
}

function moriaAbovePa(genus, v) {
    var m = 0, x;
    if (v >= 0) { for (x = 0; x < v; x++) m += intervalAbove(genus, x); }
    else { for (x = v; x < 0; x++) m -= intervalAbove(genus, x); }
    return m;
}

function noteName(v) { return NOTE_BY_VALUE[v] || ("v" + v); }

// ------------------------------------------------------------------ the genera, each in its place (72 moria)
// A degree's place in moria above Πα. The diatonic and the χρόαι keep the tables imported from Neanes. The soft
// chromatic is fixed at Δι, as after 1881: Νη, Βου, Γα, Δι, Ζω, Νη′ as in the diatonic, Κε 4 moria lower, and
// Πα diatonic (its ἕλξις lowers it by 4 where the melody goes on down to Νη). The hard chromatic is that of Πα
// (πλ. β΄): Πα 6 Βου 20 Γα 4 Δι 12 Κε 6 Ζω 20 Νη′ 4 Πα′; the Νενανώ is the same scale with Δι as its base.
// The enharmonic genus is the diatonic with one note altered, which the φθορά sets (see FTHORAI).
// A chromatic genus does not go on for ever (SPANS below): beyond its system the diatonic follows.
var SOFT_CHROMATIC = [0, 10, 18, 30, 38, 52, 60];
function positionOf(genus, v) {
    if (genus === "SoftChromatic") return SOFT_CHROMATIC[mod(v, 7)] + 72 * Math.floor(v / 7);
    if (genus === "Enharmonic") return moriaAbovePa("Diatonic", v);
    return moriaAbovePa(genus, v);
}
// the genus an initial martyria sets (the Νενανώ is the hard chromatic of Πα with Δι as base: no genus of its own)
function genusOf(scale, scaleNote) { return scale || "Diatonic"; }
function isChromatic(genus) { return genus === "SoftChromatic" || genus === "HardChromatic"; }

// ------------------------------------------------------------------ the systems of the chromatic genera
// A chromatic genus holds over a span of degrees; outside it the diatonic steps go on from its ends.
//  - an ἦχος (initial martyria): its main diapason, Πα–Πα′ for the hard chromatic (Πα′ as base: the octave below
//    it), Νη–Νη′ for the soft chromatic (the octave holding the base);
//  - the hard chromatic φθορά of Πα (also of Κε): a pentachord upwards from the note, 6 20 4 12; that of Δι
//    (also of Πα′): a pentachord downwards, 4 20 6 12 (both: πλ. β΄ steps; you, 5 Dec 2026);
//  - a soft chromatic φθορά: the octave Νη–Νη′ holding the note;
//  - a second φθορά of the same genus where the first one's system ends carries it on (the systems join).
// span: { lo, hi, at: { degree: moria above Πα, without the frame } } in sung (virtual) degrees.
var HARD_OCTAVE = [6, 20, 4, 12, 6, 20, 4], HARD_UP = [6, 20, 4, 12], HARD_DOWN = [4, 20, 6, 12];
function diapasonSpan(genus, v) {
    var lo, hi, at = {}, x, m;
    if (genus === "HardChromatic") {
        lo = (v > 0 && mod(v, 7) === 0) ? v - 7 : 7 * Math.floor(v / 7);
        hi = lo + 7; m = positionOf("Diatonic", lo); at[lo] = m;
        for (x = lo; x < hi; x++) { m += HARD_OCTAVE[x - lo]; at[x + 1] = m; }
    } else if (genus === "SoftChromatic") {
        lo = 7 * Math.floor((v + 1) / 7) - 1; hi = lo + 7;
        for (x = lo; x <= hi; x++) at[x] = positionOf("SoftChromatic", x);
    } else if (genus === "Kliton" || genus === "Spathi" || genus === "SpathiGa") {
        lo = (v > 0 && mod(v, 7) === 0) ? v - 7 : 7 * Math.floor(v / 7);
        hi = lo + 7;
        for (x = lo; x <= hi; x++) at[x] = positionOf(genus, x) - positionOf(genus, lo) + positionOf("Diatonic", lo);
    } else return null;
    return { lo: lo, hi: hi, at: at };
}
function pentachordSpan(v, down) {
    var at = {}, m = positionOf("Diatonic", v), x;
    at[v] = m;
    if (!down) { for (x = 0; x < 4; x++) { m += HARD_UP[x]; at[v + x + 1] = m; } return { lo: v, hi: v + 4, at: at }; }
    for (x = 0; x < 4; x++) { m -= HARD_DOWN[x]; at[v - x - 1] = m; }
    return { lo: v - 4, hi: v, at: at };
}
// where a degree stands in a state's genus (moria above the virtual Πα): in its system, or the diatonic beyond it
function positionIn(st, vv) {
    var s = st.span;
    if (!s) return positionOf(st.genus, vv);
    if (vv < s.lo || vv > s.hi) return positionOf("Diatonic", vv);   // outside the system: the natural diatonic place (not pushed by a system that ends off it)
    return s.at[vv];
}
// the genus a degree is sung in: the state's, or the diatonic outside its system
function genusAt(st, vv) {
    if (st.orig) { var e = effState(st, vv - st.shift); if (e !== st) return genusAt(e, vv - st.shift + e.shift); }
    return (st.span && (vv < st.span.lo || vv > st.span.hi)) ? "Diatonic" : st.genus;
}
// two systems of one genus that meet (or overlap) become one
function joinSpans(a, b) {
    if (!a || !b || b.lo > a.hi || b.hi < a.lo) return null;
    var at = {}, x;
    for (x in a.at) at[x] = a.at[x];
    for (x in b.at) if (at[x] !== undefined && at[x] !== b.at[x]) return null; else at[x] = b.at[x];
    return { lo: Math.min(a.lo, b.lo), hi: Math.max(a.hi, b.hi), at: at };
}

// ------------------------------------------------------------------ φθοραί
// Chrysanthos, §.378–385: a φθορά is a passing to another genus, echos or scale; it lasts until another one (its
// resolution, or a new φθορά). §.385 I: "the note on which the sign of the phthora is put is the one considered.
// The analogies of the tonal intervals are based on this note".
//  - On one of its own notes it changes only the genus: the new scale stands in its usual place (and the note
//    itself may move, as Ζω under the enharmonic φθορά).
//  - On any other note it transposes: that note keeps its pitch, is sung as the φθορά's note, and the scale goes
//    on from it (so the voice may drift, §.387).
// note: the note the φθορά names (degree from Πα); own: its own notes (degrees mod 7: Πα 0 … Νη 6).
// provisional: not yet confirmed (to be checked).
var FTHORAI = {
    DiatonicNiLow:    { genus: "Diatonic", note: -1, own: [6] },
    DiatonicPa:       { genus: "Diatonic", note: 0, own: [0] },
    DiatonicVou:      { genus: "Diatonic", note: 1, own: [1] },
    DiatonicGa:       { genus: "Diatonic", note: 2, own: [2] },
    DiatonicThi:      { genus: "Diatonic", note: 3, own: [3] },
    DiatonicKe:       { genus: "Diatonic", note: 4, own: [4] },
    DiatonicZo:       { genus: "Diatonic", note: 5, own: [5] },
    DiatonicNiHigh:   { genus: "Diatonic", note: 6, own: [6] },
    // two signs, each in four variants: the letter says which note the written note is sung as (Δι family: ν Β Δ Ζ;
    // Πα family: π Γ κ ν′); the scale is the same, Νη–Νη′ (you, 6 Dec 2026)
    SoftChromaticThiNi:  { genus: "SoftChromatic", note: -1, own: [6], ext: [0, 4], family: "Thi", letter: "ν" },
    SoftChromaticThiVou: { genus: "SoftChromatic", note: 1, own: [1], ext: [2, 4], family: "Thi", letter: "Β" },
    SoftChromaticThi:    { genus: "SoftChromatic", note: 3, own: [3], ext: [4, 4], family: "Thi", letter: "Δ" },
    SoftChromaticThiZo:  { genus: "SoftChromatic", note: 5, own: [5], ext: [4, 2], family: "Thi", letter: "Ζ" },
    SoftChromaticPa:     { genus: "SoftChromatic", note: 0, own: [0], ext: [1, 4], family: "Pa", letter: "π" },
    SoftChromaticPaGa:   { genus: "SoftChromatic", note: 2, own: [2], ext: [3, 4], family: "Pa", letter: "Γ" },
    SoftChromaticPaKe:   { genus: "SoftChromatic", note: 4, own: [4], ext: [4, 3], family: "Pa", letter: "κ" },
    SoftChromaticPaNiHigh: { genus: "SoftChromatic", note: 6, own: [6], ext: [4, 1], family: "Pa", letter: "ν′" },
    // the hard chromatic φθορά of Πα is also of Κε (a pentachord upwards); that of Δι is also of Πα′ (downwards)
    HardChromaticPa:  { genus: "HardChromatic", note: 0, own: [0, 4], up: [6, 20, 4, 12], dn: [4, 20, 6, 12] },
    HardChromaticThi: { genus: "HardChromatic", note: 3, own: [3], down: true, up: [12, 6, 20, 4], dn: [4, 20, 6, 12] },
    // the χρόαι (Ζυγός, Κλιτόν, Σπάθη), written with their own signs. Ζυγός and Κλιτόν stand only on Δι, Σπάθη on Κε or Γα
    // (on Γα the scale is "SpathiGa"). The intervals and martyria signs are Mike's (7 Dec 2026): CHROA_SCALES.
    // Each holds a pentachord, only in the octave it is placed in; the diatonic follows beyond it, until the next φθορά.
    Zygos:   { chroa: true, genus: "Zygos", note: 3, own: [3] },
    Kliton:  { chroa: true, genus: "Kliton", note: 3, own: [3] },
    Spathi:  { chroa: true, genus: "Spathi", note: 4, own: [4, 2] },
    // the enharmonic φθορά alters one note, in every octave: on Ζω, Ζω −4; on Βου, Βου −4; on Γα, the Βου below +2
    Enharmonic:       { enharmonic: { 5: [5, -4], 1: [1, -4], 2: [1, 2] } },
    // the γενικαί alter one note without changing the genus (§.386), in their own octave only: ὕφεσις on Κε, the Ζω
    // right above −4; δίεσις on Γα, the Βου right below +2. Anywhere else, and the enharmonic φθορά anywhere but
    // on Ζω, Βου or Γα: no effect (marked "not its usual place")
    GeneralFlat:      { general: [1, -4], usual: 4 },
    GeneralSharp:     { general: [-1, 2], usual: 2 }
};
var FTHORA_ORDER = ["DiatonicNiLow", "DiatonicPa", "DiatonicVou", "DiatonicGa", "DiatonicThi", "DiatonicKe", "DiatonicZo", "DiatonicNiHigh",
                    "SoftChromaticThiNi", "SoftChromaticThiVou", "SoftChromaticThi", "SoftChromaticThiZo", "SoftChromaticPa", "SoftChromaticPaGa", "SoftChromaticPaKe", "SoftChromaticPaNiHigh", "HardChromaticPa", "HardChromaticThi", "Enharmonic", "GeneralSharp", "GeneralFlat"];
var CHROA_ORDER = ["Zygos", "Kliton", "Spathi"];
// The χρόαι as Mike gave them (7 Dec 2026): each makes a pentachord whose ends are the diatonic notes; the note it is
// placed on keeps its place. from: the first degree of the pentachord relative to the placed degree; iv: the four
// intervals (moria); signs: the martyria sign of each of the five notes. Σπάθη on Κε runs Γα–Νη′, on Γα Πα–Κε.
// Outside the pentachord, in any octave, the diatonic follows (a χρόα works only in the octave it was placed in).
var CHROA_SCALES = {
    Zygos:    { from: -4, iv: [18, 4, 16, 4],  signs: ["Delta", "Squiggle", "Zygos", "Squiggle", "Zygos"] },
    Kliton:   { from: -4, iv: [12, 14, 12, 4], signs: ["Delta", "Delta", "Alpha", "Legetos", "Nana"] },
    Spathi:   { from: -2, iv: [20, 4, 4, 14],  signs: ["Nana", "Squiggle", "AlphaDotted", "Nana", "DeltaDotted"] },
    SpathiGa: { from: -2, iv: [14, 4, 4, 20],  signs: ["DeltaDotted", "AlphaDotted", "Nana", "Tilt", "Squiggle"] }
};
function chroaSpan(genus, v) {
    var c = CHROA_SCALES[genus], lo = v + c.from, at = {}, signs = {}, m = positionOf("Diatonic", lo), x;
    at[lo] = m; signs[lo] = c.signs[0];
    for (x = 0; x < 4; x++) { m += c.iv[x]; at[lo + x + 1] = m; signs[lo + x + 1] = c.signs[x + 1]; }
    return { lo: lo, hi: lo + 4, at: at, signs: signs };
}
function fthoraKey(name) { return String(name || "").replace(/_(Top|Bottom)(Secondary|Tertiary)?$/, ""); }
function fthoraBelow(name) { return /_Bottom$/.test(String(name || "")); }
// which sounding note of a character the φθορά acts on (orthography rules 16 and 93; Neanes' AnalysisService)
var FTHORA_TOP_SECOND = ["OligonPlusKentemata", "OligonPlusHamiliPlusKentemata", "OligonPlusIsonPlusKentemata", "OligonPlusElaphronPlusKentemata",
                         "OligonPlusApostrophosPlusKentemata", "OligonPlusElaphronPlusApostrophosPlusKentemata", "OligonKentimaMiddleKentimata",
                         "OligonPlusKentemataPlusHypsiliLeft", "OligonPlusKentemataPlusHypsiliRight", "KentemataPlusOligon"];
var FTHORA_BOTTOM_SECOND = ["Hyporoe", "PetastiPlusHyporoe", "OligonPlusHyporoe"];
var FTHORA_ALWAYS_LAST = ["RunningElaphron", "PetastiPlusRunningElaphron", "OligonPlusRunningElaphronPlusKentemata", "OligonPlusHyporoePlusKentemata"];
// 0.0.12.7.cla: the characters on which Neanes has a second place for a φθορά (its "secondary" φθορά, with its own anchor
// in the font): the φθορά written there acts on the note the first one does not (Neanes, AnalysisService)
var SECOND_FTHORA = ["OligonPlusKentemata", "OligonPlusIsonPlusKentemata", "OligonPlusApostrophosPlusKentemata", "OligonPlusElaphronPlusKentemata",
                     "OligonPlusHamiliPlusKentemata", "OligonPlusElaphronPlusApostrophosPlusKentemata", "OligonPlusHyporoePlusKentemata",
                     "OligonPlusRunningElaphronPlusKentemata", "RunningElaphron", "PetastiPlusRunningElaphron",
                     // Neanes BN adds the place on these (0.0.12.7.cla, Mike: every character of two notes)
                     "KentemataPlusOligon", "OligonKentimaMiddleKentimata", "OligonPlusKentemataPlusHypsiliLeft", "OligonPlusKentemataPlusHypsiliRight",
                     "Hyporoe", "OligonPlusHyporoe", "PetastiPlusHyporoe", "DoubleApostrophos", "IsonPlusApostrophos"];
// 0.0.12.7.cla: the note of the κεντήματα in a character of two or more notes (-1 for the others): it is slurred to the note before
function kentimataAtom(neume) {
    var nu = NEUME[neume];
    if (!nu || nu.spread.length < 2 || !/Kentemata|Kentimata/.test(neume)) return -1;
    if (neume === "KentemataPlusOligon") return 0;
    return GORGON_ATOM[neume] !== undefined ? GORGON_ATOM[neume] : nu.spread.length - 1;
}
function hasSecondFthora(neume) { return SECOND_FTHORA.indexOf(neume) >= 0 && NEUME[neume] && NEUME[neume].spread.length >= 2; }
// 0.0.13.cla: on the ὑπορροή (alone or after an ὀλίγον or a πεταστή) the φθορά of its second note is written below the
// character, the one of its first note above: the only φθορά written below (you, 12 Dec 2026)
function secondBelow(neume) { return FTHORA_BOTTOM_SECOND.indexOf(neume) >= 0; }
function secondFthoraAtom(neume) { return fthoraAtom(neume, "x_Top") === 0 ? 1 : 0; }
function fthoraAtom(neume, name) {
    var nu = NEUME[neume], len = nu ? nu.spread.length : 1;
    if (len <= 1) return 0;
    if (FTHORA_ALWAYS_LAST.indexOf(neume) >= 0) return len - 1;
    if (neume === "KentemataPlusOligon") return 1;                 // on the ὀλίγον
    if (FTHORA_TOP_SECOND.indexOf(neume) >= 0) return fthoraBelow(name) ? 0 : 1;
    if (FTHORA_BOTTOM_SECOND.indexOf(neume) >= 0) return fthoraBelow(name) ? 1 : 0;
    return 0;
}
// the state a text is read in: genus, its system (span), transposition (virtual = written degree + shift), frame
// (moria of the virtual Πα above the real Πα) and the one note altered by an enharmonic φθορά (every octave) or a
// γενική (alt.every false: that degree only)
function freshState(genus) { return { genus: genus || "Diatonic", shift: 0, frame: 0, alt: null, fthora: null, span: null }; }
// the state an initial martyria sets: its genus, or the φθορά it carries (some ἦχοι are written with one: the papadic
// γ΄ with the φθορά of Νη on Γα, the pentaphonic πλ. α΄ with the enharmonic φθορά on Ζω …). The φθορά acts on the
// base note standing in its diatonic place: the α΄ tetraphonic soft chromatic sings Κε (A) as the Δι of the soft
// chromatic, the β΄ heirmologic hard chromatic sings Βου as the Πα of the hard chromatic.
// A chromatic ἦχος holds over its main diapason (diapasonSpan), also when its martyria carries the φθορά.
function initialState(genus, scaleNote, templateId, userFthora) {
    var st0 = initialState0(genus, scaleNote, templateId);
    if (!userFthora) return st0;
    // 0.0.12.6.cla: a φθορά or χρόα put on the initial martyria acts on its base, as on a character, for the section
    var v = NOTE_VALUE[scaleNote || "Pa"];
    if (v === undefined) v = 0;
    var r = applyFthora(st0, userFthora, v);
    if (!r.kind) return st0;
    var st = r.st;
    if ((r.kind === "genus" || r.kind === "transposition") && !st.span) {
        var sp = diapasonSpan(st.genus, v + st.shift);
        if (sp) { var keep = baseAt(st, v); st = copyState(st, { span: sp }); st.frame += keep - baseAt(st, v); }
    }
    return st;
}
// 0.0.12.7.cla (Mike): on an initial martyria a χρόα or the enharmonic φθορά goes only where the base is its own note
// (Ζυγός and Κλιτόν on Δι, Σπάθη on Κε or Γα, the enharmonic on Ζω, Βου or Γα); diatonic and chromatic φθοραί on any base
function mkFthoraOffered(mk, key) {
    var f = FTHORAI[fthoraKey(key)];
    if (!f || !(f.chroa || f.enharmonic) || !mk) return true;
    var v = NOTE_VALUE[mk.scaleNote || "Pa"];
    if (v === undefined) v = 0;
    var r = applyFthora(initialState0(mk.scale || "Diatonic", mk.scaleNote, mk.templateId), fthoraKey(key), v);
    return r.kind !== "none" && r.kind !== null;
}
function initialState0(genus, scaleNote, templateId) {
    var t = (templateId !== undefined && templateId !== null) ? templateById(templateId) : null;
    var v = NOTE_VALUE[scaleNote || "Pa"], st;
    if (v === undefined) v = 0;
    if (t && t.fthora) {
        var r = applyFthora(freshState("Diatonic"), t.fthora, v);
        if (r.kind === "genus" || r.kind === "transposition" || r.kind === "alteration") {
            st = r.st;
            var sp = diapasonSpan(st.genus, v + st.shift);
            if (sp) {                                               // the system of the ἦχος, the base keeping its pitch
                var keep = baseAt(st, v);
                st = copyState(st, { span: sp });
                st.frame += keep - baseAt(st, v);
            }
            return st;
        }
    }
    st = freshState(genusOf(genus, scaleNote));
    st.span = diapasonSpan(st.genus, v);
    return st;
}
function copyState(st, over) {
    var out = { genus: st.genus, shift: st.shift, frame: st.frame, alt: st.alt, fthora: st.fthora, span: st.span || null, orig: st.orig || null, anchor: st.anchor };
    for (var k in over) out[k] = over[k];
    return out;
}
function altOf(st, vv) { return (st.alt && (st.alt.every ? st.alt.d === mod(vv, 7) : st.alt.d === vv)) ? st.alt.m : 0; }
function baseAt(st, v) { st = effState(st, v); var vv = v + st.shift; return st.frame + positionIn(st, vv) + altOf(st, vv); }
// the system a φθορά sets around the sung degree v
// (your φθορά sheet, 6 Dec 2026: every φθορά may go both ways, within a limit; beyond it the diatonic)
function intervalSpan(v, dn, up) {
    var at = {}, m = positionOf("Diatonic", v), x;
    at[v] = m;
    for (x = 0; x < up.length; x++) { m += up[x]; at[v + x + 1] = m; }
    m = at[v];
    for (x = 0; x < dn.length; x++) { m -= dn[x]; at[v - x - 1] = m; }
    return { lo: v - dn.length, hi: v + up.length, at: at };
}
function systemOf(f, v) {
    if (f.genus === "HardChromatic") {
        if (mod(v, 7) === mod(f.note, 7)) return intervalSpan(v, f.dn, f.up);          // the sign's own paradigm: both ways
        if (f.note === 0 && mod(v, 7) === 4) return intervalSpan(v, [12, 4, 20, 6], f.up);   // Πα sign on Κε: Κε stays chromatic, both ways (you, 6 Dec 2026)
        return pentachordSpan(v, !!f.down);
    }
    if (f.genus === "SoftChromatic") {
        var e = f.ext || [4, 4], at = {}, x;
        for (x = v - e[0]; x <= v + e[1]; x++) at[x] = positionOf("SoftChromatic", x);
        return { lo: v - e[0], hi: v + e[1], at: at };
    }
    return null;
}
// a diatonic φθορά away from its own note: how far it holds below and above the sung-as note (your φθορά sheet,
// 6 Dec 2026), by the placed-on note (0 Πα … 6 Νη′). Beyond it the notes stay where the scale before the φθορά put them.
var DIATONIC_LIMITS = {
    DiatonicNiLow: { 0: [3, 3], 1: [3, 3], 2: [3, 3], 3: [3, 3], 4: [3, 3], 5: [4, 3] },
    DiatonicPa: { 1: [3, 4], 2: [3, 4], 3: [3, 4], 4: [3, 4], 5: [4, 3], 6: [3, 4] },
    DiatonicVou: { 0: [3, 4], 2: [3, 4], 3: [3, 4], 4: [3, 3], 5: [3, 3], 6: [3, 4] },
    DiatonicGa: { 0: [3, 4], 1: [3, 4], 3: [3, 4], 4: [3, 4], 5: [3, 4], 6: [3, 4] },
    DiatonicThi: { 0: [3, 4], 1: [3, 4], 2: [3, 4], 4: [4, 4], 5: [4, 3], 6: [4, 4] },
    DiatonicKe: { 0: [4, 4], 1: [4, 4], 2: [4, 4], 3: [4, 4], 5: [4, 4], 6: [4, 4] },
    DiatonicZo: { 0: [4, 3], 1: [3, 3], 2: [3, 3], 3: [4, 3], 4: [4, 3], 6: [4, 3] },
    DiatonicNiHigh: { 0: [3, 3], 1: [3, 3], 2: [3, 3], 3: [3, 3], 4: [3, 3], 5: [4, 3] }
};
// the state that decides a written degree: beyond a limited diatonic φθορά, the scale before it
function effState(st, v) {
    var g = 0;
    while (st.orig && st.span && g++ < 64) { var vv = v + st.shift; if (vv >= st.span.lo && vv <= st.span.hi) break; st = st.orig; }
    return st;
}
// a φθορά the palette offers on this note (an enharmonic one, a γενική or the lower Νη away from their notes: no)
function fthoraAvailable(st, name, p) { var r = applyFthora(st || freshState("Diatonic"), name, p); return r.kind !== "none" && r.kind !== null; }
// which φθοραί the palette offers on the character elements[idx] (the state there, without its own φθορά)
function fthoraOffered(elements, idx, dopts, slot) {
    var out = {}, k;
    var ALLF = FTHORA_ORDER.concat(CHROA_ORDER);
    for (k = 0; k < ALLF.length; k++) out[ALLF[k]] = true;
    try {
        var e = elements[idx];
        if (!e || e.elementType !== "Note" || !NEUME[e.quantitativeNeume]) return out;
        var two = slot === 2 && hasSecondFthora(e.quantitativeNeume);
        var els = elements.slice(0, idx + 1), last = {}, q;
        for (q in e) last[q] = e[q];
        // 0.0.12.7.cla: the φθορά acts on the note as written in the character (a staff that does not match it yet
        // must not decide which φθοραί it can take); without the φθορά of this place, and with the other one when it
        // comes first
        delete last._mismatch; delete last._staffV;
        if (two) { delete last.fthora2; if (secondFthoraAtom(e.quantitativeNeume) < fthoraAtom(e.quantitativeNeume, "x_Top")) delete last.fthora; }
        else { delete last.fthora; if (!(hasSecondFthora(e.quantitativeNeume) && secondFthoraAtom(e.quantitativeNeume) < fthoraAtom(e.quantitativeNeume, "x_Top"))) delete last.fthora2; }
        els[idx] = last;
        var d = derive(els, dopts), nt = d.notes[d.notes.length - 1];
        if (!nt) return out;
        for (k = 0; k < ALLF.length; k++) {
            var key = ALLF[k], at = two ? secondFthoraAtom(e.quantitativeNeume) : fthoraAtom(e.quantitativeNeume, key + "_Top"), a = d.atoms[nt.atomStart + Math.min(at, nt.atomCount - 1)];
            if (a) out[key] = fthoraAvailable(a.st, key, a.v);
        }
    } catch (err) {}
    return out;
}
// the letter that a soft chromatic φθορά carries: the note the written note is sung as (you, 6 Dec 2026)
var SOFT_LETTER = { SoftChromaticThiNi: "Ni", SoftChromaticThiVou: "Vou", SoftChromaticThi: "Thi", SoftChromaticThiZo: "Zo",
                    SoftChromaticPa: "Pa", SoftChromaticPaGa: "Ga", SoftChromaticPaKe: "Ke", SoftChromaticPaNiHigh: "NiHigh" };
function softVariant(family, letterNote) {
    for (var k in SOFT_LETTER) if (SOFT_LETTER[k] === letterNote && FTHORAI[k].family === family) return k;
    return null;
}
// the font's sign for a φθορά name: a letter variant is written with its family's sign
function fthoraGlyphName(name) {
    var k = fthoraKey(name), f = FTHORAI[k];
    return (f && f.family) ? "SoftChromatic" + f.family + String(name).slice(k.length) : String(name || "");
}
// the letter in the score: the font's own note indicator, which Neanes places above the character (it has one
// letter per note: the upper Νη is ν too, told apart by the φθορά's family)
function fthoraLetterMark(name) {
    var l = SOFT_LETTER[fthoraKey(name)];
    return l ? (glyphOf("NoteIndicator", "NoteIndicator." + l) || glyphOf("NoteIndicator", "NoteIndicator." + l.replace(/High$/, ""))) : "";
}
function fthoraLetterGlyph(name) { var l = SOFT_LETTER[fthoraKey(name)]; return l ? glyphOf("Note", l) : ""; }
// what a φθορά does at the written degree p; returns { st, kind: "genus" | "transposition" | "alteration", warn }
// kind "none": the sign stands where it does nothing (an enharmonic φθορά or a γενική away from its notes)
function applyFthora(st, name, p) {
    var key = fthoraKey(name), f = FTHORAI[key], vv = p + st.shift, out, warn = null, kind;
    if (!f) return { st: st, kind: null, warn: "unknown" };
    if (f.general) {
        if (mod(vv, 7) !== f.usual) return { st: st, kind: "none", warn: "unusual" };
        out = copyState(st, { genus: st.genus === "Enharmonic" ? "Diatonic" : st.genus, alt: { d: vv + f.general[0], m: f.general[1], every: false }, fthora: key });
        kind = "alteration";
    } else if (f.enharmonic) {
        var e = f.enharmonic[mod(vv, 7)];
        if (!e) return { st: st, kind: "none", warn: "unusual" };
        out = copyState(st, { genus: "Enharmonic", span: null, alt: { d: 7 * Math.floor(vv / 7) + e[0], m: e[1], every: false }, fthora: key });
        kind = "alteration";
    } else if (key === "DiatonicNiLow" && vv >= 6 && mod(vv, 7) === 6) {
        return { st: st, kind: "none", warn: "unusual" };                // the upper Νη has its own φθορά (you, 6 Dec 2026)
    } else if (f.chroa) {
        if (f.own.indexOf(mod(vv, 7)) < 0) return { st: st, kind: "none", warn: "unusual" };     // a χρόα stands only on its own notes
        var cg = (key === "Spathi" && mod(vv, 7) === 2) ? "SpathiGa" : f.genus;
        out = copyState(st, { genus: cg, alt: null, fthora: key, span: chroaSpan(cg, vv), orig: null });
        kind = "genus";
    } else if (f.own.indexOf(mod(vv, 7)) >= 0) {
        // a change of genus: the new scale in its usual place, over its system
        out = copyState(st, { genus: f.genus, alt: null, fthora: key, span: systemOf(f, vv), orig: null, anchor: vv });
        kind = "genus";
        if (out.span && st.genus === f.genus && st.span && st.shift === out.shift && st.frame === out.frame) {
            var j = joinSpans(st.span, out.span);                // a second φθορά carries the system on
            if (j) out.span = j;
        }
    } else {
        // a transposition: the note keeps its pitch and becomes the φθορά's note (in the octave nearest to it)
        var target = f.note + 7 * Math.round((vv - f.note) / 7);
        var pitchNow = baseAt(st, p);
        out = { genus: f.genus, shift: target - p, alt: null, fthora: key, frame: 0, span: systemOf(f, target), anchor: target };
        out.frame = pitchNow - positionIn(out, target);
        // a diatonic φθορά is not limited (you, 7 Dec 2026): it only transposes, and holds until another φθορά or a martyria
        kind = "transposition";
    }
    return { st: out, kind: kind, warn: warn };
}
// the sign under a martyria: that of the note as it is sung (v: sung degree), in the genus it is sung in there.
// Each chromatic genus has two signs, taken in turn from note to note; in a mixed scale the chromatic notes take
// the chromatic signs and the diatonic notes the diatonic ones (Chrysanthos §.252). The enharmonic takes the
// diatonic signs of the system in use (as Neanes chooses them).
function rootSign(genus, v, st) {
    var r;
    if (st && st.span && st.span.signs && st.span.signs[v] !== undefined && (genus === "Zygos" || genus === "Kliton" || genus === "Spathi" || genus === "SpathiGa")) return st.span.signs[v];
    if (genus === "SoftChromatic") r = mod(v, 2) === 0 ? "SoftChromaticPaRootSign" : "SoftChromaticSquiggle";
    else if (genus === "HardChromatic") {
        // the two signs alternate from note to note; with a hard chromatic φθορά the one it is placed on has the sign of its
        // own family (Πα: the curly one, Δι: the other) in every octave, also the upper Πα′ that takes the φθορά of Δι (Mike, 7 Dec 2026)
        var hf = st && st.anchor !== undefined && st.anchor !== null && /^HardChromatic/.test(st.fthora || "");
        r = hf ? ((mod(v - st.anchor, 2) === 0) === (st.fthora === "HardChromaticThi") ? "Tilt" : "Squiggle") : (mod(v, 2) === 0 ? "Squiggle" : "Tilt");
    }
    else {
        r = T.root_signs.diatonic_by_note_value[String(v)];
        return r === undefined ? null : r;
    }
    if (v <= -3) r += "Low";
    return r;
}

// ------------------------------------------------------------------ derive
// which sounding atom of a composite character takes its γοργόν-family sign (as in Neanes' AnalysisService)
var GORGON_ATOM = {
    OligonPlusKentemata: 1, OligonPlusHamiliPlusKentemata: 1, OligonPlusIsonPlusKentemata: 1,
    OligonPlusElaphronPlusKentemata: 1, OligonPlusApostrophosPlusKentemata: 1,
    OligonPlusElaphronPlusApostrophosPlusKentemata: 1, OligonKentimaMiddleKentimata: 1,
    OligonPlusKentemataPlusHypsiliLeft: 1, OligonPlusKentemataPlusHypsiliRight: 1,
    DoubleApostrophos: 1, IsonPlusApostrophos: 1,
    OligonPlusRunningElaphronPlusKentemata: 2, OligonPlusHyporoePlusKentemata: 2
};
// characters with a γοργόν of their own: the συνεχὲς ἐλαφρὸν's ἀπόστροφος is quick, and so is the note before it.
// A γοργόν-family sign written on a συνεχὲς ἐλαφρὸν takes the place of this one (e.g. a δίγοργον: ⅓ ⅓ ⅓).
var IMPLICIT_GORGON = { RunningElaphron: 0, PetastiPlusRunningElaphron: 0, OligonPlusRunningElaphronPlusKentemata: 0 };
// 0.0.12.7.cla (Mike): the ἐλαφρὸν of the συνεχὲς ἐλαφρὸν never takes a sign that divides time (the γοργόν and ἀργόν
// families), only those that multiply it (κλάσμα, ἁπλῆ, διπλῆ …); its ἀπόστροφος takes no time sign at all
var NO_DIVIDING = { RunningElaphron: true, PetastiPlusRunningElaphron: true };
function takesDividing(neume) { return !NO_DIVIDING[neume]; }
var REPLACES_IMPLICIT = {};
// ἕλξις of Ζω: in the diatonic genus Ζω (the one above Κε) is lowered when the melody, without rising above it,
// goes on down to the note given here. reach: "belowDi" (Γα or lower), "toDi", "toKe" (Neanes), "off".
var ZO_REACH = { belowDi: 2, toDi: 3, toKe: 4 };
function zoOptions(dopts) {
    var z = dopts && dopts.zoAttraction;
    if (!z || !ZO_REACH[z.reach] || (z.on && z.on.zo === false)) return null;
    return { limit: ZO_REACH[z.reach], moria: z.moria === undefined ? -4 : z.moria };
}
// ἕλξις of Κε in the Tetartos with Βου as its base, the one written with the Λέγετος sign (template 404; 6 Dec 2026, you):
// Κε is 2 moria lower, which makes Βου–Κε a perfect fourth (30 moria, not 32), when the melody comes up to it and then
// goes back down. If the line goes on above Κε, or comes to it from above, Κε stays in its diatonic place.
var LEGETOS_TEMPLATES = [404, 403];                     // 0.0.12.6.cla: the Δ-sign variant (403) is flattened the same way
function keOptions(dopts) {
    var z = dopts && dopts.zoAttraction, m = (z && z.keMoria !== undefined) ? z.keMoria : -2;
    if (z && z.on && !z.on.ke) return null;                // 0.0.13.1.cla: one tick-box for each ἕλξις (all off but Ζω)
    return m ? { moria: m } : null;
}
function derive(elements, dopts) {
    var reading = (dopts && dopts.dottedGorgon) || "chrysanthos";
    var accMoria = (dopts && dopts.accidentalMoria) || T.settings_defaults.accidentals.moria_per_sign_default;
    var mk = null, mkIdx = -1, i, e;
    for (i = 0; i < elements.length; i++) {
        if (elements[i].elementType === "ModeKey") { mk = elements[i]; mkIdx = i; break; }
    }
    var genus0 = mk && mk.scale ? mk.scale : "Diatonic";
    var st = initialState(genus0, mk && mk.scaleNote, mk && mk.templateId, mk && mk.userFthora);
    var tplId = mk ? mk.templateId : null;
    var secPa = (mk && mk.pa) || null;                       // the section's own Πα (its base written as another note)
    var cur = NOTE_VALUE[mk && mk.scaleNote ? mk.scaleNote : "Pa"];
    var bpm = (mk && mk.bpm) || T.time.default_bpm;
    var atoms = [], notes = [], martyriae = [], gorgons = [], warnings = [], modeKeys = [];
    var n = 0, sec = 0;

    for (i = 0; i < elements.length; i++) {
        e = elements[i];
        if (e.elementType === "ModeKey") {
            if (i === mkIdx) continue;
            // a new initial martyria inside the text: a new ἦχος from here on, and the next character is read
            // from its base (not from the note before it)
            sec++;
            st = initialState(e.scale || st.genus, e.scaleNote, e.templateId, e.userFthora);
            tplId = e.templateId;
            secPa = e.pa || null;
            cur = NOTE_VALUE[e.scaleNote || "Pa"];
            if (cur === undefined) cur = 0;
            modeKeys.push({ afterNote: n, sec: sec, mk: e });
            continue;
        }
        if (e.elementType === "Tempo") {
            bpm = e.bpm || T.tempo_signs_bpm[e.neume] || bpm;
        } else if (e.elementType === "Note") {
            var nu = NEUME[e.quantitativeNeume];
            if (!nu) { warnings.push(M("unknownNeume", e.quantitativeNeume)); continue; }
            var acc = 0, fa = e.fthora ? fthoraAtom(e.quantitativeNeume, e.fthora) : -1, fInfo = null;
            var fa2 = (e.fthora2 && hasSecondFthora(e.quantitativeNeume)) ? secondFthoraAtom(e.quantitativeNeume) : -1, fInfo2 = null;
            if (e.accidental) {
                acc = accMoria[String(e.accidental).replace(/(Secondary|Tertiary)$/, "")];
                if (acc === undefined) { warnings.push(M("unknownAcc", n + 1, e.accidental)); acc = 0; }
            }
            n++;
            cur += nu.step + compoundStep(e);
            var first = atoms.length;
            for (var k = 0; k < nu.spread.length; k++) {
                var beats = (nu.kind === "rest") ? (e._gap && e._gapBeats !== undefined ? e._gapBeats : (nu.rest_beats || 0)) : 1;
                if (e.timeNeume && k === nu.spread.length - 1) beats += (T.time.time_neume_extra_beats[e.timeNeume] || 0);
                // the accidental applies to the note the neume lands on (its last sounding atom)
                var lastK = k === nu.spread.length - 1, av = cur + nu.spread[k];
                if (k === fa2) {                        // 0.0.12.7.cla: the φθορά of the other note of a two-note character
                    var fr2 = applyFthora(st, e.fthora2, av);
                    if (fr2.kind) st = fr2.st;
                    fInfo2 = { name: e.fthora2, key: fthoraKey(e.fthora2), kind: fr2.kind, warn: fr2.warn, atom: k, virtual: av + st.shift, genus: st.genus,
                               span: (fr2.kind === "genus" || fr2.kind === "transposition") && st.span ? [st.span.lo - st.shift, st.span.hi - st.shift] : null };
                }
                if (k === fa) {                         // the φθορά acts on this note: the new state starts with it
                    var fr = applyFthora(st, e.fthora, av);
                    if (fr.kind) st = fr.st;
                    fInfo = { name: e.fthora, key: fthoraKey(e.fthora), kind: fr.kind, warn: fr.warn, atom: k, virtual: av + st.shift, genus: st.genus,
                              span: (fr.kind === "genus" || fr.kind === "transposition") && st.span ? [st.span.lo - st.shift, st.span.hi - st.shift] : null };
                    if (fr.warn === "unknown") warnings.push(M("fthora", n));
                }
                atoms.push({ n: n, v: av, vv: av + st.shift, base: baseAt(st, av), beats: beats, rest: nu.kind === "rest", gap: !!e._gap,
                             acc: lastK ? acc : 0, explicit: lastK && !!e.accidental, noAttraction: !!e.ignoreAttractions,
                             ghost: !!e._ghost, genus: genusAt(st, av + st.shift), sec: sec, st: st, pa: secPa, tpl: tplId });
            }
            if (e._mismatch && e._staffV !== undefined) cur = e._staffV;
            var impl = IMPLICIT_GORGON[e.quantitativeNeume];
            if (impl !== undefined && !(e.gorgonNeume && REPLACES_IMPLICIT[e.quantitativeNeume])) gorgons.push([first + impl, "Gorgon_Top"]);
            if (e.gorgonNeume && takesDividing(e.quantitativeNeume)) {
                // the ἀργόν family counts from the ὀλίγον of ὀλίγον καὶ κεντήματα: the note before and the ὀλίγον ½ + ½,
                // the κεντήματα 2, 3 or 4 beats; the γοργόν family sits where Neanes puts it
                var argonLike = /^(Argon|Hemiolion|Diargon)/.test(e.gorgonNeume);
                var ga = REPLACES_IMPLICIT[e.quantitativeNeume] ? impl : (argonLike ? 0 : (GORGON_ATOM[e.quantitativeNeume] || 0));
                gorgons.push([first + Math.min(ga, nu.spread.length - 1), e.gorgonNeume]);
            }
            var ve = e.vocalExpressionNeume || "";
            notes.push({
                n: n, id: e.id, neume: e.quantitativeNeume, step: nu.step,
                atomStart: first, atomCount: nu.spread.length, fthora: fInfo, fthora2: fInfo2,
                barBefore: !!e.measureBarLeft,
                marks: {
                    vareia: !!e.vareia || ve === "Vareia",
                    psifiston: ve.indexOf("Psifiston") === 0,
                    homalon: ve === "HomalonConnecting",
                    // 0.0.13.1.cla (Mike): the σύνδεσμος (connecting ἕτερον) is a slur; the plain ἕτερον has no mark on the
                    // staff; the ὑφέν (hyphen) is the tie, also over the barline
                    syndesmos: ve === "HeteronConnecting" || ve === "HeteronConnectingLong",
                    syndesmosTie: !!e.tie || (ve.indexOf("Heteron") === 0 && !!e._tieOut),
                    time: e.timeNeume || null,
                    gorgon: e.gorgonNeume || null
                }
            });
        } else if (e.elementType === "Martyria") {
            // a φθορά on a martyria acts on the note it names (the one reached there), as on a character, from there on
            var mf = null;
            if (e.fthora) {
                var frm = applyFthora(st, e.fthora, cur);
                if (frm.kind) st = frm.st;
                mf = { name: e.fthora, key: fthoraKey(e.fthora), kind: frm.kind, warn: frm.warn, note: cur };
                if (frm.warn === "unknown") warnings.push(M("fthora", n));
            }
            martyriae.push({
                afterNote: n,
                // the note as written (as if there were no φθορά), with the sign of the note as it is sung
                computed: { note: noteName(cur), root: rootSign(genusAt(st, cur + st.shift), cur + st.shift, st) },
                stored: { note: e.note || null, root: e.rootSign || null },
                fthora: mf
            });
            // a custom one (written from the tab, or read from the score and not the automatic one): kept as it
            // is, and marked wrong when its letter or octave is not the note reached there
            var mm = martyriae[martyriae.length - 1], spec = e.custom || null;
            if (!spec && e._read && e._read.custom) spec = martyriaSpec(e._read);
            if (spec) { mm.custom = spec; mm.wrong = spec.note !== martLetter(cur) || spec.oct !== martOct(cur); }
        }
    }
    // γοργά: subtract from the previous and the current sounding atoms (AnalysisService.processGorgons)
    for (i = 0; i < gorgons.length; i++) {
        var durs = gorgonSubs(gorgons[i][1], reading);
        var c = gorgons[i][0] - 1;
        if (c === -1) { durs.shift(); c = 0; }
        for (var j = 0; j < durs.length && c < atoms.length; j++, c++) atoms[c].beats -= durs[j];
    }
    // ἕλξις of Ζω (only where no accidental is written on it), in the diatonic: by the note's name in the
    // text's state (after a transposition, the note sung as Ζω). A new initial martyria or φθορά ends what the
    // line can pull, and a Ζω that a γενικὴ ὕφεσις or an enharmonic φθορά already lowers is not pulled again.
    var zo = zoOptions(dopts);
    if (zo) {
        for (i = 0; i < atoms.length; i++) {
            var za = atoms[i];
            if (za.genus !== "Diatonic" || za.rest || za.ghost || mod(za.vv, 7) !== 5 || altOf(za.st, za.vv)) continue;   // Ζω in any octave
            var o7 = za.vv - 5, pulls = false;                                // the limit is in the same octave
            for (var q2 = i + 1; q2 < atoms.length; q2++) {
                var nx = atoms[q2];
                if (nx.sec !== za.sec || nx.st !== za.st) break;
                if (nx.rest || nx.ghost) continue;
                if (nx.vv > za.vv) break;
                if (nx.vv <= zo.limit + o7) { pulls = true; break; }
            }
            if (!pulls) continue;
            za.zoContext = zo.moria;                 // the line pulls this Ζω down
            if (!za.explicit && !za.noAttraction) { za.attraction = zo.moria; za.acc = (za.acc || 0) + zo.moria; }
        }
    }
    // ἕλξις of Κε in the Λέγετος (see LEGETOS_TEMPLATES): only where the melody comes up to it (the sounding note
    // before it, rests and repeats left out, is lower) and then goes down (the next one is lower)
    var ke = keOptions(dopts);
    if (ke) {
        for (i = 0; i < atoms.length; i++) {
            var ka = atoms[i];
            if (LEGETOS_TEMPLATES.indexOf(ka.tpl) < 0 || ka.genus !== "Diatonic" || ka.rest || ka.ghost || mod(ka.vv, 7) !== 4 || altOf(ka.st, ka.vv)) continue;
            var up = false, down2 = false, q4;
            for (q4 = i - 1; q4 >= 0; q4--) {
                var pv = atoms[q4];
                if (pv.sec !== ka.sec || pv.st !== ka.st) break;
                if (pv.rest || pv.ghost || pv.vv === ka.vv) continue;
                up = pv.vv < ka.vv; break;
            }
            if (!up) continue;
            for (q4 = i + 1; q4 < atoms.length; q4++) {
                var nk = atoms[q4];
                if (nk.sec !== ka.sec || nk.st !== ka.st) break;
                if (nk.rest || nk.ghost || nk.vv === ka.vv) continue;
                down2 = nk.vv < ka.vv; break;
            }
            if (!down2) continue;
            ka.keContext = ke.moria;
            if (!ka.explicit && !ka.noAttraction) { ka.attraction = ke.moria; ka.acc = (ka.acc || 0) + ke.moria; }
        }
    }
    // ἕλξις of Πα in the soft chromatic: Πα stays diatonic, and is lowered by 4 moria only where the melody goes
    // on from it down to Νη, inside the soft chromatic's system (another octave only with a soft chromatic φθορά
    // there); Κε is always in its soft chromatic place (SOFT_CHROMATIC)
    for (i = 0; i < atoms.length; i++) {
        var pa = atoms[i];
        if (pa.genus !== "SoftChromatic" || pa.rest || pa.ghost || mod(pa.vv, 7) !== 0) continue;
        if (dopts && dopts.zoAttraction && dopts.zoAttraction.on && !dopts.zoAttraction.on.paSoft) continue;
        var down = false;
        for (var q3 = i + 1; q3 < atoms.length; q3++) {
            var nx3 = atoms[q3];
            if (nx3.sec !== pa.sec || nx3.st !== pa.st) break;
            if (nx3.rest || nx3.ghost) continue;
            if (nx3.vv > pa.vv) break;
            if (nx3.vv < pa.vv) { down = true; break; }
        }
        if (!down) continue;
        pa.paContext = PA_ATTRACTION;
        if (!pa.explicit && !pa.noAttraction) { pa.attraction = PA_ATTRACTION; pa.acc = (pa.acc || 0) + PA_ATTRACTION; }
    }
    // 0.0.13.cla: the ἕλξεις of each ἦχος (ECHOS_ELXEIS), by the ἦχος of the note's section
    if (!(dopts && dopts.zoAttraction && dopts.zoAttraction.elxeis === false)) {
        for (i = 0; i < atoms.length; i++) {
            var ea = atoms[i];
            if (ea.rest || ea.ghost || ea.attraction || ea.zoContext !== undefined || ea.paContext !== undefined || ea.keContext !== undefined) continue;
            var et = ea.tpl !== undefined && ea.tpl !== null ? templateById(ea.tpl) : null;
            if (!et || altOf(ea.st, ea.vv)) continue;
            var rule = null;
            for (var ri = 0; ri < ECHOS_ELXEIS.length && !rule; ri++) {
                var R = ECHOS_ELXEIS[ri];
                if (R.modes.indexOf(et.mode) < 0 || R.genus !== ea.genus) continue;
                if (dopts && dopts.zoAttraction && dopts.zoAttraction.on && !dopts.zoAttraction.on[R.id]) continue;
                if (R.skipTemplates && R.skipTemplates.indexOf(et.id) >= 0) continue;
                if (R.exact ? R.exact.indexOf(ea.vv) < 0 : mod(ea.vv, 7) !== R.note) continue;
                rule = R;
            }
            if (!rule) continue;
            var prevD = null, nextD = null, q5;
            for (q5 = i - 1; q5 >= 0; q5--) {
                var pv5 = atoms[q5];
                if (pv5.sec !== ea.sec || pv5.st !== ea.st) break;
                if (pv5.rest || pv5.ghost || pv5.vv === ea.vv) continue;
                prevD = pv5.vv < ea.vv ? "below" : "above"; break;
            }
            for (q5 = i + 1; q5 < atoms.length; q5++) {
                var nx5 = atoms[q5];
                if (nx5.sec !== ea.sec || nx5.st !== ea.st) break;
                if (nx5.rest || nx5.ghost || nx5.vv === ea.vv) continue;
                nextD = nx5.vv > ea.vv ? "up" : "down"; break;
            }
            var fires = rule.when === "up" ? nextD === "up" : (prevD === "below" && nextD === "down");
            if (!fires) continue;
            ea.elContext = rule.moria;
            if (!ea.explicit && !ea.noAttraction) { ea.attraction = rule.moria; ea.acc = (ea.acc || 0) + rule.moria; }
        }
    }
    var total = 0;
    for (i = 0; i < atoms.length; i++) total += atoms[i].beats;
    return { genus: genus0, bpm: bpm, atoms: atoms, notes: notes, martyriae: martyriae, modeKeys: modeKeys,
             totalBeats: total, warnings: warnings };
}

var PA_ATTRACTION = -4;
// 0.0.13.cla: the ἕλξεις of each ἦχος, from Efthymiadis, Ἡ Ὀκτάηχος (pp. 362–453), besides the Ζω of the diatonic, the
// Πα of the soft chromatic and the Κε of the Λέγετος (above). note: the degree sung (Πα 0 … Νη 6, any octave); exact:
// those degrees only (Πα′ = 7). when "up": the next different note is higher (the melody does not go below it);
// "turn": the melody comes up to it and goes back down (an ascent that does not pass it). By the ἦχος of the section
// (its initial martyria): a μεταβολὴ κατὰ ἦχον by a φθορά does not bring the new ἦχος's ἕλξεις yet (after the beta).
// Left out until you check the pages: Πλ. δ΄ Γα (+4?) and Ζω′ (−2 or −4?) (p. 441), and the Βαρύς ones (pp. 422–423).
// 0.0.13.1.cla (Mike): every ἕλξις has its own tick-box in the Settings tab (cfg "elx_<id>"); all are off but the
// Ζω one, still in development. The Ζω ἕλξις acts in the diatonic genus only (the enharmonic has its Ζω low already).
var ELXEIS_LIST = [
    { id: "zo", on: true, en: "Zo (diatonic): lowered when the melody goes down", grc: "Ζω (διατονικόν)· ταπεινοῦται ὅταν ἡ μελωδία κατέρχεται" },
    { id: "paSoft", on: false, en: "Pa in the soft chromatic: −4 when it goes on down to Ni", grc: "Πα ἐν τῷ μαλακῷ χρωματικῷ· −4 ὅταν κατέρχεται εἰς τὸν Νη" },
    { id: "ke", on: false, en: "Ke in the Legetos: lowered (up to it and back down)", grc: "Κε ἐν τῷ Λεγέτῳ· ταπεινοῦται (ἄνω πρὸς αὐτὸν καὶ πάλιν κάτω)" },
    { id: "bs-ga", on: false, en: "2nd and plagal 2nd (soft chromatic): Ga +4", grc: "Β΄ καὶ πλ. β΄ (μαλακὸν χρωματικόν)· Γα +4" },
    { id: "bs-ke", on: false, en: "2nd (soft chromatic): Ke −2", grc: "Β΄ (μαλακὸν χρωματικόν)· Κε −2" },
    { id: "g-en", on: false, en: "3rd (enharmonic): Vou, Ke, Pa′ +2", grc: "Γ΄ (ἐναρμόνιον)· Βου, Κε, Πα′ +2" },
    { id: "d-pa", on: false, en: "4th: Pa +6", grc: "Δ΄· Πα +6" },
    { id: "pd-pa", on: false, en: "Plagal 4th: Pa +4", grc: "Πλ. δ΄· Πα +4" },
    { id: "pd-vou", on: false, en: "Plagal 4th: Vou +2", grc: "Πλ. δ΄· Βου +2" },
    { id: "pd-ni", on: false, en: "Plagal 4th: Ni +4", grc: "Πλ. δ΄· Νη +4" }
];
function elxeisList() { return ELXEIS_LIST; }
var ECHOS_ELXEIS = [
    { id: "bs-ga", modes: [2, 6], genus: "SoftChromatic", note: 2, moria: 4, when: "up" },          // Β΄, πλ. β΄ (soft): Γα
    { id: "bs-ke", modes: [2], genus: "SoftChromatic", note: 4, moria: -2, when: "turn" },          // Β΄ (soft): Κε
    { id: "g-en", modes: [3], genus: "Enharmonic", exact: [1, 4, 7], moria: 2, when: "up" },       // Γ΄ (enharmonic): Βου, Κε, Πα′
    { id: "d-pa", modes: [4], genus: "Diatonic", note: 0, moria: 6, when: "up", skipTemplates: LEGETOS_TEMPLATES },   // Δ΄: Πα
    { id: "pd-pa", modes: [8], genus: "Diatonic", note: 0, moria: 4, when: "up" },                  // πλ. δ΄: Πα
    { id: "pd-vou", modes: [8], genus: "Diatonic", note: 1, moria: 2, when: "up" },                  // πλ. δ΄: Βου
    { id: "pd-ni", modes: [8], genus: "Diatonic", note: 6, moria: 4, when: "up" }                   // πλ. δ΄: Νη (both)
];
// ------------------------------------------------------------------ pitch mapping
// paMidi: MIDI number written for Πα (D4 = 62); paTpc: how Πα is spelled (MuseScore tonal pitch class,
// D = 16, B♭ = 12, C♯ = 21 ...). The degrees take the letters that follow Πα's letter (Πα = B♭: Βου = C,
// Γα = D ...), each with the accidental its sound needs. microtones: keep cents offsets.
var LETTER_ORDER = "CDEFGAB", LETTER_SEMI = [0, 2, 4, 5, 7, 9, 11], LETTER_TPC = [14, 16, 18, 13, 15, 17, 19];
function paTpcOf(opts) { return (opts && typeof opts.paTpc === "number") ? opts.paTpc : 16; }
function pitchOf(genus, v, opts, attractionMoria) {
    return pitchFromMoria(v, positionOf(genus, v) + (attractionMoria || 0), opts);
}
// the pitch of an atom: its written degree gives the letter, its place in the text's state the sound
function atomPitch(at, opts) {
    var base = at.base !== undefined ? at.base : positionOf(at.genus || "Diatonic", at.v);
    return pitchFromMoria(at.v, base + (at.acc || 0), paOpts(at, opts));
}
// the Πα an atom is read with: its section's own (a base written for that initial martyria), or the text's
function paOpts(at, opts) {
    if (!at || !at.pa) return opts;
    return { paMidi: at.pa.midi, paTpc: at.pa.tpc, microtones: opts ? opts.microtones !== false : true };
}
function pitchFromMoria(v, moria, opts) {
    var idx = mod(v, 7);
    var ptpc = paTpcOf(opts), pli = LETTER_ORDER.indexOf(letterOfTpc(ptpc)), palt = alterOfTpc(ptpc);
    var Lx = pli + v, li = mod(Lx, 7);
    var midiNat = opts.paMidi - palt - LETTER_SEMI[pli] + 12 * Math.floor(Lx / 7) + LETTER_SEMI[li];
    var cents = moria * 1200 / 72;
    var diff = cents - (midiNat - opts.paMidi) * 100;
    var acc = Math.round(diff / 100);
    var offset = diff - acc * 100;
    if (Math.abs(offset) < 1e-9) offset = 0;
    return {
        v: v, greek: GREEK[idx], letter: LETTER_ORDER.charAt(li), accidental: acc,
        midi: midiNat + acc, tpc: LETTER_TPC[li] + 7 * acc,
        cents: opts.microtones ? offset : 0, exactOffset: offset
    };
}
// a pitch by its spelling: B♭3, F♯4, C♯♯5
function spelledName(midi, tpc) {
    var alt = alterOfTpc(tpc);
    var acc = alt < 0 ? new Array(-alt + 1).join("♭") : new Array(alt + 1).join("♯");
    return letterOfTpc(tpc) + acc + (Math.floor((midi - alt) / 12) - 1);
}
// the note Πα is written as, and what the base of an ἦχος then sounds as (for the text by the initial martyria)
var PA_NOTES = [{ name: "A", tpc: 17, pc: 9 }, { name: "B♭", tpc: 12, pc: 10 }, { name: "B", tpc: 19, pc: 11 }, { name: "C", tpc: 14, pc: 0 },
                { name: "C♯", tpc: 21, pc: 1 }, { name: "D", tpc: 16, pc: 2 }, { name: "D♯", tpc: 23, pc: 3 }, { name: "E", tpc: 18, pc: 4 },
                { name: "F", tpc: 13, pc: 5 }, { name: "F♯", tpc: 20, pc: 6 }, { name: "G", tpc: 15, pc: 7 }, { name: "G♯", tpc: 22, pc: 8 },
                // 0.0.10.4: flats too, so that a base written with one gives a Πα that can be written
                { name: "D♭", tpc: 9, pc: 1 }, { name: "E♭", tpc: 11, pc: 3 }, { name: "G♭", tpc: 8, pc: 6 }, { name: "A♭", tpc: 10, pc: 8 }];
function paMidiFor(noteIdx, octave) { return 12 * (octave + 1) + PA_NOTES[noteIdx].pc; }
function paNoteIndex(tpc) { for (var i = 0; i < PA_NOTES.length; i++) if (PA_NOTES[i].tpc === tpc) return i; return 5; }
function paOctave(midi, tpc) { return Math.floor((midi - alterOfTpc(tpc)) / 12) - 1; }
function basePitch(mk, opts) {
    var v = NOTE_VALUE[(mk && mk.scaleNote) || "Pa"] || 0;
    var st = initialState((mk && mk.scale) || "Diatonic", mk && mk.scaleNote, mk && mk.templateId, mk && mk.userFthora);
    if (mk && mk.pa) return pitchFromMoria(v, baseAt(st, v), { paMidi: mk.pa.midi, paTpc: mk.pa.tpc, microtones: true });
    return pitchFromMoria(v, baseAt(st, v), { paMidi: opts.paMidi || 62, paTpc: paTpcOf(opts), microtones: true });
}
function baseText(mk, opts, l) {
    var p = basePitch(mk, opts), c = Math.round(p.cents);
    return tx("Base: ", "βάσις: ", l) + greekNote((mk && mk.scaleNote) || "Pa", l) + " = " + spelledName(p.midi, p.tpc) + (c ? (c > 0 ? " +" : " −") + Math.abs(c) + "¢" : "");
}

function isPetasti(neume) { return neume.indexOf("Petasti") === 0; }
function petastiParts(beats, timeMark) {
    var extra = timeMark ? (T.time.time_neume_extra_beats[timeMark] || 0) : 0;
    // A lengthening sign leaves the two-note ornament at two eighths; all added time belongs to its final note.
    // Without one, the πεταστή keeps its 1:1:2 ratio, scaled to the duration left after a following γοργόν.
    if (extra > 0) return [0.5, 0.5, Math.max(0, beats - 1)];
    return [beats / 4, beats / 4, beats / 2];
}

// ------------------------------------------------------------------ render to a staff plan
function render(d, options) {
    var opts = { paMidi: 62, microtones: true, maxBarredBeats: 4, beatUnit: 4 };
    if (options) for (var key in options) opts[key] = options[key];
    var events = [], i, k;
    var zoAttr = T.attractions.defaults.Zo_moria;

    // 1. notes -> events (beats, pitch, figure, marks)
    for (i = 0; i < d.notes.length; i++) {
        var nt = d.notes[i];
        var firstEv = events.length;
        if (isPetasti(nt.neume) && nt.atomCount === 1) {
            var a = d.atoms[nt.atomStart];
            // the petastē's note above: Ζω above Κε is pulled down (the line comes back), and so is Πα above
            // Νη in the soft chromatic
            var nb = a.v + 1, ast = a.st || freshState(a.genus || d.genus), nvv = nb + ast.shift;
            var att = (genusAt(ast, nvv) === "Diatonic" && mod(nvv, 7) === 5 && !altOf(ast, nvv)) ? zoAttr
                    : ((genusAt(ast, nvv) === "SoftChromatic" && mod(nvv, 7) === 0) ? PA_ATTRACTION : 0);
            var tgt = atomPitch(a, opts);
            var nbr = pitchFromMoria(nb, baseAt(ast, nb) + att, paOpts(a, opts));
            var pp = petastiParts(a.beats, nt.marks && nt.marks.time);
            events.push({ n: nt.n, beats: pp[0], pitch: tgt, figure: "petasti-start", slurToNext: true });
            events.push({ n: nt.n, beats: pp[1], pitch: nbr, figure: "petasti-mid", slurToNext: pp[2] > 1e-6 });
            if (pp[2] > 1e-6) events.push({ n: nt.n, beats: pp[2], pitch: tgt, figure: "petasti-end" });
        } else {
            for (k = 0; k < nt.atomCount; k++) {
                var at = d.atoms[nt.atomStart + k];
                var pk = at.rest ? null : atomPitch(at, opts);
                if (pk && at.attraction) pk.attracted = true;              // lowered by the ἕλξις of Ζω
                events.push({ n: nt.n, beats: at.beats, rest: at.rest, ghost: at.ghost, pitch: pk });
            }
        }
        var lastEv = events.length - 1;
        if (nt.marks.vareia) events[firstEv].tenuto = true;
        if (nt.marks.psifiston) events[firstEv].accent = true;
        if (nt.marks.homalon) events[lastEv].slurToNext = true;
        if (nt.marks.syndesmos) events[lastEv].syndesmos = true;   // resolved to tie/slur below
        if (nt.marks.syndesmosTie) events[lastEv].tieWanted = true;
    }
    for (i = 0; i < events.length - 1; i++) {
        if (events[i].syndesmos || events[i].tieWanted) {
            if (events[i].pitch && events[i + 1].pitch && events[i].pitch.midi === events[i + 1].pitch.midi) events[i].tieToNext = true;
            else if (events[i].syndesmos) events[i].slurToNext = true;
        }
    }

    // 2. positions and bar boundaries (Byzantine bars + martyriae)
    var pos = 0, noteStart = {}, noteEnd = {};
    for (i = 0; i < events.length; i++) {
        events[i].start = pos;
        if (noteStart[events[i].n] === undefined) noteStart[events[i].n] = pos;
        pos += events[i].beats;
        noteEnd[events[i].n] = pos;
    }
    var total = pos;
    var bounds = [0];
    for (i = 0; i < d.notes.length; i++) if (d.notes[i].barBefore) bounds.push(noteStart[d.notes[i].n]);
    for (i = 0; i < d.martyriae.length; i++) if (d.martyriae[i].afterNote > 0) bounds.push(noteEnd[d.martyriae[i].afterNote]);
    bounds.push(total);
    bounds.sort(function (x, y) { return x - y; });
    var uniq = [];
    for (i = 0; i < bounds.length; i++) if (!uniq.length || Math.abs(uniq[uniq.length - 1] - bounds[i]) > 1e-9) uniq.push(bounds[i]);

    // 3. measures: barred segments keep their length; an unbarred stretch keeps the running
    //    time signature with hidden barlines, and its remainder gets a hidden time signature
    var measures = [], curTs = null, curTsVisible = true;
    function pushMeasure(start, len, leftVisible, tsVisible) {
        var ts = null;
        if (curTs === null || Math.abs(curTs - len) > 1e-9) {
            ts = { n: Math.round(len * 2) % 2 === 0 ? len : len * 2, d: Math.round(len * 2) % 2 === 0 ? 4 : 8, visible: tsVisible };
            curTs = len;
        }
        measures.push({ start: start, beats: len, timesig: ts, leftBarVisible: leftVisible, events: [] });
    }
    for (i = 0; i < uniq.length - 1; i++) {
        var s = uniq[i], L = uniq[i + 1] - uniq[i];
        if (L <= opts.maxBarredBeats + 1e-9 || curTs === null) {
            pushMeasure(s, L, true, true);
        } else {
            var chunk = curTs, p = s, firstChunk = true;
            while (uniq[i + 1] - p > 1e-9) {
                var len = Math.min(chunk, uniq[i + 1] - p);
                pushMeasure(p, len, firstChunk, false);
                firstChunk = false;
                p += len;
            }
        }
    }

    // 4. distribute events into measures, splitting (with ties) where a note crosses a barline
    var mi = 0;
    for (i = 0; i < events.length; i++) {
        var ev = events[i], st = ev.start, rem = ev.beats, part = 0;
        while (rem > 1e-9) {
            while (mi < measures.length - 1 && st >= measures[mi].start + measures[mi].beats - 1e-9) mi++;
            var m = measures[mi];
            var room = m.start + m.beats - st;
            var take = Math.min(rem, room);
            var piece = {};
            for (var f in ev) piece[f] = ev[f];
            piece.beats = take;
            if (part > 0) { piece.graces = null; piece.tenuto = false; piece.accent = false; }
            if (rem - take > 1e-9) { piece.tieToNext = true; piece.slurToNext = false; }
            m.events.push(piece);
            st += take; rem -= take; part++;
        }
    }
    return { measures: measures, totalBeats: total, options: opts };
}

// beats -> duration fraction (numerator, denominator) with a crotchet beat
// beats -> duration fraction; beatUnit = the note value of one beat (4 = crotchet, 8 = quaver, 2 = minim).
// Resolution 1/128 of a whole note; values that need tuplets (e.g. thirds of a beat) are flagged.
function fractionOf(beats, beatUnit) {
    var exact = beats * 128 / (beatUnit || 4);
    var num = Math.round(exact);
    var den = 128;
    var g = gcd(num, den);
    return { n: num / g, d: den / g, exact: Math.abs(exact - num) < 1e-6 };
}
function gcd(a, b) { return b ? gcd(b, a % b) : a; }

function describe(plan) {
    var out = [];
    for (var i = 0; i < plan.measures.length; i++) {
        var m = plan.measures[i], parts = [];
        for (var j = 0; j < m.events.length; j++) {
            var e = m.events[j];
            var nm = e.pitch ? e.pitch.letter + (e.pitch.accidental < 0 ? "b" : e.pitch.accidental > 0 ? "#" : "") : "rest";
            var g = e.graces ? "(" + e.graces.map(function (x) { return x.letter + (x.accidental < 0 ? "b" : ""); }).join("-") + ")" : "";
            parts.push(g + nm + ":" + e.beats + (e.tenuto ? "_ten" : "") + (e.accent ? "_acc" : "") + (e.slurToNext ? "_slur" : "") + (e.tieToNext ? "_tie" : ""));
        }
        out.push("m" + (i + 1) + (m.timesig ? " [" + m.timesig.n + "/" + m.timesig.d + (m.timesig.visible ? "" : " hidden") + "]" : "") +
                 (m.leftBarVisible ? "" : " (hidden bar)") + " " + parts.join(" "));
    }
    return out.join("\n");
}

// ================================================================== 0.0.3: writing palette support

// Greek names: Neanes' names (Greek UI), written polytonic, with the steps each neume makes
var POLY = { "Ίσον": "Ἴσον", "Ολίγον": "Ὀλίγον", "Υψηλή": "Ὑψηλή", "Διπλή": "Διπλῆ", "Τριπλή": "Τριπλῆ",
             "Απόστροφος": "Ἀπόστροφος", "Απόστροφο": "Ἀπόστροφο", "Ελαφρόν": "Ἐλαφρόν", "Υπορροή": "Ὑπορροή",
             "με": "μέ", "και": "καί", "για": "γιά", "Παύση": "Παῦσις", "Συνεχές": "Συνεχές" };
var GRAVE = { "ά": "ὰ", "έ": "ὲ", "ή": "ὴ", "ί": "ὶ", "ό": "ὸ", "ύ": "ὺ", "ώ": "ὼ" };
function polytonic(name) {
    var w = String(name).replace(/,/g, " ,").split(" ").filter(function (x) { return x.length; });
    for (var i = 0; i < w.length; i++) {
        if (POLY[w[i]]) w[i] = POLY[w[i]];
        var next = w[i + 1];
        if (next && next !== ",") {                        // an oxytone before another word takes the grave
            var last = w[i].charAt(w[i].length - 1), prevc = w[i].charAt(w[i].length - 2);
            if (GRAVE[last]) w[i] = w[i].slice(0, -1) + GRAVE[last];
            else if (GRAVE[prevc] && /[νςρ]/.test(last)) w[i] = w[i].slice(0, -2) + GRAVE[prevc] + last;
        }
    }
    return w.join(" ").replace(/ ,/g, ",").replace(/^μὲ /, "Μὲ ");
}
function stepsText(id) {
    var q = NEUME[id];
    if (!q || q.kind !== "pitch") return "";
    var prev = 0, out = [];
    for (var i = 0; i < q.spread.length; i++) {
        var pos = q.step + q.spread[i], d = pos - prev;
        out.push(d > 0 ? "+" + d : (d < 0 ? "−" + (-d) : "0"));
        prev = pos;
    }
    return out.join(" ");
}
// ---------------------------------------------------------------- language: "en" (default), "grc" (the Greek of the
// theory books) or one of the tables in lang.js (Romanian, …), which are keyed by the English text
var LANGS = Lang.LANGS;
var LANG = "en";
function setLang(l) { LANG = Lang.known(l) ? l : "en"; }
function langOf(l) { return Lang.known(l) ? l : LANG; }
function tx(en, grc, l) { var g = langOf(l); return g === "en" ? en : (g === "grc" ? grc : Lang.tr(g, en)); }
// the messages shown under a character (in the window's language)
var MSG = {
    measureEnds:   { en: function () { return "the measure ends inside this beat"; }, grc: function () { return "τὸ μέτρον λήγει ἐντὸς τοῦ χρόνου τούτου"; } },
    tooMany:       { en: function (n) { return n + " notes in one beat: no gorgon sign divides a beat like this; choose a shorter chronos (e.g. a quaver)"; },
                     grc: function (n) { return n + " φθόγγοι ἐν ἑνὶ χρόνῳ· οὐδὲν γοργὸν οὕτω διαιρεῖ τὸν χρόνον· ἔλαττον χρόνον ἐπίλεξον (οἷον ὄγδοον)"; } },
    noExact:       { en: function (a, b) { return "no exact sign for " + a + "; nearest: " + b; }, grc: function (a, b) { return "οὐδὲν σημεῖον ἀκριβὲς διὰ " + a + "· ἐγγύτατον· " + b; } },
    beatAt:        { en: function (t, m) { return "beat at tick " + t + ": " + m; }, grc: function (t, m) { return "χρόνος ἐν " + t + "· " + m; } },
    pauseInexact:  { en: function (a) { return "a pause of " + a + " beats cannot be written exactly"; }, grc: function (a) { return "παῦσις " + a + " χρόνων οὐ γράφεται ἀκριβῶς"; } },
    pauseLong:     { en: function () { return "pause longer than 4 beats: split it"; }, grc: function () { return "παῦσις μακροτέρα τεσσάρων χρόνων· διαίρεσον αὐτήν"; } },
    noPetasti:     { en: function (n) { return "no petastē for a step of " + n; }, grc: function (n) { return "οὐδεμία πεταστὴ διὰ βῆμα " + n; } },
    compound:      { en: function (n) { return "experimental: a leap of " + (n > 0 ? "+" : "") + n + " steps, written as characters stacked one above the other"; },
                     grc: function (n) { return "πειραματικῶς· πήδημα " + (n > 0 ? "+" : "") + n + " φωνῶν, γεγραμμένον ὡς χαρακτῆρες ἐπ’ ἀλλήλων κείμενοι"; } },
    noSingle:      { en: function (n) { return "no single character for a step of " + n; }, grc: function (n) { return "οὐδεὶς ἁπλοῦς χαρακτὴρ διὰ βῆμα " + n; } },
    lengthMisfit:  { en: function (a) { return "a length of " + a + " beats does not fit the signs"; }, grc: function (a) { return "μῆκος " + a + " χρόνων οὐχ ἁρμόζει τοῖς σημείοις"; } },
    heldLong:      { en: function () { return "held longer than 5 beats: the rest needs a further ison"; }, grc: function () { return "κρατεῖται πλέον τῶν πέντε χρόνων· τὸ λοιπὸν ἄλλο ἴσον ζητεῖ"; } },
    pitchOff:      { en: function (m) { return "the pitch differs from the degree by " + m + " moria"; }, grc: function (m) { return "ὁ φθόγγος διαφέρει τῆς βαθμίδος κατὰ " + m + " μόρια"; } },
    r51petasti:    { en: function () { return "rule 51: no gorgon on a petastē"; }, grc: function () { return "κανὼν να΄· οὐ τίθεται γοργὸν ἐπὶ πεταστῆς"; } },
    r53:           { en: function () { return "rule 53: a gorgon with diplē only on an apostrophos"; }, grc: function () { return "κανὼν νγ΄· γοργὸν μετὰ διπλῆς μόνον ἐπ’ ἀποστρόφου"; } },
    r51psifiston:  { en: function () { return "rule 51: no gorgon on an oligon with psēfiston"; }, grc: function () { return "κανὼν να΄· οὐ τίθεται γοργὸν ἐπ’ ὀλίγου μετὰ ψηφιστοῦ"; } },
    paNatural:    { en: function (m) { return "Πα without its ἕλξις: the melody goes on down to Νη, so the text would sound it " + m + " moria lower"; },
                    grc: function (m) { return "Πα ἄνευ τῆς ἕλξεως· τὸ μέλος κατέρχεται εἰς τὸν Νη, ὥστε ὁ χαρακτὴρ βαρύτερον " + m + " μορίοις ἂν ἠχοίη"; } },
    keNatural:     { en: function (m) { return "Ke without its attraction: the melody comes up to it and goes back down, so the text would sound it " + m + " moria lower"; },
                     grc: function (m) { return "Κε ἄνευ τῆς ἕλξεως· τὸ μέλος ἀνέρχεται εἰς αὐτὸν καὶ πάλιν κατέρχεται, ὥστε ὁ χαρακτὴρ βαρύτερον " + m + " μορίοις ἂν ἠχοίη"; } },
    elNatural:     { en: function (n, m) { return n + " without the ἕλξις of its ἦχος: the text would sound it " + (m > 0 ? m + " moria higher" : (-m) + " moria lower"); },
                     grc: function (n, m) { return n + " ἄνευ τῆς ἕλξεως τοῦ ἤχου· ὁ χαρακτὴρ " + (m > 0 ? "ὀξύτερον " + m : "βαρύτερον " + (-m)) + " μορίοις ἂν ἠχοίη"; } },
    zoNatural:     { en: function (m) { return "Zo without its attraction: the line goes down, so the text would sound it " + m + " moria lower"; },
                     grc: function (m) { return "Ζω ἄνευ τῆς ἕλξεως· τὸ μέλος κατέρχεται, ὥστε ὁ χαρακτὴρ βαρύτερον " + m + " μορίοις ἂν ἠχοίη"; } },
    readsBack:     { en: function (a) { return "check: reads back as " + a + " beats"; }, grc: function (a) { return "ἔλεγχος· ἀναγιγνώσκεται ὡς " + a + " χρόνοι"; } },
    notWhole:      { en: function (n, b) { return "note " + n + ": " + b + " beats is not a whole number of ticks"; }, grc: function (n, b) { return "φθόγγος " + n + "· " + b + " χρόνοι οὐκ ἀποδίδονται ἀκριβῶς"; } },
    notTriplet:    { en: function (t) { return "beat at tick " + t + ": these thirds of a beat do not make a triplet; written to the nearest 1/64"; },
                     grc: function (t) { return "χρόνος ἐν " + t + "· τὰ τρίτα ταῦτα τριάδα οὐ ποιεῖ· ἐγράφη κατὰ προσέγγισιν (1/64)"; } },
    approx:        { en: function (n) { return "note " + n + " approximated"; }, grc: function (n) { return "φθόγγος " + n + " κατὰ προσέγγισιν"; } },
    r4546:         { en: function () { return "rules 45/46: haplē instead of klasma here"; }, grc: function () { return "κανόνες με΄ καὶ μστ΄· ἐνταῦθα ἁπλῆ ἀντὶ κλάσματος"; } },
    r8:            { en: function () { return "rule 8: two neighbouring characters cannot both have antikenoma"; }, grc: function () { return "κανὼν η΄· δύο ἐφεξῆς χαρακτῆρες οὐ γράφονται ἀμφότεροι μετ’ ἀντικενώματος"; } },
    r34:           { en: function () { return "rule 34: a character with gorgon is neither preceded nor followed by kentēmata"; }, grc: function () { return "κανὼν λδ΄· χαρακτὴρ μετὰ γοργοῦ οὔτε προηγεῖται οὔτε ἕπεται κεντημάτων"; } },
    noTimeLeft:    { en: function (a) { return "no time left: the gorgon signs around it take more than it has (" + a + " beats)"; },
                     grc: function (a) { return "οὐδεὶς χρόνος λείπεται· τὰ πέριξ γοργὰ πλέον ἀφαιροῦσιν ἢ ἔχει (" + a + " χρόνοι)"; } },
    spellingMismatch: { en: function (n) { return "does not match the staff note (" + n + ")"; },
                        grc: function (n) { return "οὐ συμφωνεῖ τῷ φθόγγῳ τοῦ πενταγράμμου (" + n + ")"; } },
    unknownNeume:  { en: function (x) { return "unknown neume " + x; }, grc: function (x) { return "ἄγνωστος χαρακτὴρ " + x; } },
    fthora:        { en: function (n) { return "N" + n + ": unknown phthora"; }, grc: function (n) { return "Χ" + n + "· ἄγνωστος φθορά"; } },
    unknownAcc:    { en: function (n, a) { return "N" + n + ": unknown accidental " + a; }, grc: function (n, a) { return "Χ" + n + "· ἄγνωστον σημεῖον " + a; } }
};
function M(key, a, b) {
    var m = MSG[key];
    if (!m) return key;
    var f = m[LANG] || (Lang.MSG[LANG] && Lang.MSG[LANG][key]) || m.en;
    return f(a, b);
}

var SHORT = {
    en: { VareiaDotted: "Rest, one beat", VareiaDotted2: "Rest, two beats", VareiaDotted3: "Rest, three beats", VareiaDotted4: "Rest, four beats" },
    grc: { VareiaDotted: "Παῦσις μονόχρονος", VareiaDotted2: "Παῦσις δίχρονος", VareiaDotted3: "Παῦσις τρίχρονος", VareiaDotted4: "Παῦσις τετράχρονος" }
};
// Neanes' Greek names, in the Greek of the theory books: "μετὰ" with the genitive, "ἐπ' ὀλίγου" for the supporting ὀλίγον
var GRC_NOM = { "Απόστροφος": "ἀπόστροφος", "Απόστροφο": "ἀπόστροφος", "Ελαφρόν": "ἐλαφρόν", "Χαμηλή": "χαμηλή", "Ίσον": "ἴσον",
    "Κεντήματα": "κεντήματα", "Κέντημα": "κέντημα", "Ολίγον": "ὀλίγον", "Υψηλή": "ὑψηλή", "Υπορροή": "ὑπορροή", "Πεταστή": "πεταστή",
    "Συνεχές": "συνεχές", "Διπλή": "διπλῆ", "Τριπλή": "τριπλῆ", "Κόμμα": "κόμμα", "Σταυρός": "σταυρός" };
var GRC_GEN = { "Απόστροφος": "ἀποστρόφου", "Απόστροφο": "ἀποστρόφου", "Ελαφρόν": "ἐλαφροῦ", "Χαμηλή": "χαμηλῆς", "Ίσον": "ἴσου",
    "Κεντήματα": "κεντημάτων", "Κέντημα": "κεντήματος", "Ολίγον": "ὀλίγου", "Υψηλή": "ὑψηλῆς", "Υπορροή": "ὑπορροῆς",
    "Συνεχές": "συνεχοῦς", "Διπλή": "διπλῆς", "Τριπλή": "τριπλῆς" };
var ROUGH = "ἁἑἡἱὁὑὡἅἕἥἵὅὕὥἃἓἣἳὃὓὣᾑᾁᾡ";
function upperFirst(w) { return w ? w.charAt(0).toUpperCase() + w.slice(1) : w; }
function grcWords(str, map) { return str.split(" ").filter(function (x) { return x.length; }).map(function (w) { return map[w] || w; }).join(" "); }
function grcList(str, map) {             // "Χαμηλή, Ελαφρόν και Απόστροφο" → "χαμηλῆς, ἐλαφροῦ καὶ ἀποστρόφου"
    var parts = str.split(/, | και /), seps = str.match(/, | και /g) || [], out = "";
    for (var i = 0; i < parts.length; i++) out += grcWords(parts[i], map) + (i < seps.length ? (seps[i] === ", " ? ", " : " καί ") : "");
    return out;
}
function withGraves(text) {              // an oxytone takes the grave before another word (not before punctuation)
    var w = text.split(" ");
    for (var i = 0; i < w.length - 1; i++) {
        var last = w[i].charAt(w[i].length - 1), prevc = w[i].charAt(w[i].length - 2);
        if (GRAVE[last]) w[i] = w[i].slice(0, -1) + GRAVE[last];
        else if (GRAVE[prevc] && /[νςρ]/.test(last)) w[i] = w[i].slice(0, -2) + GRAVE[prevc] + last;
    }
    return w.join(" ");
}
function grcNeumeName(el) {
    var support = "", m = /^(.*) με Ολίγον για Στήριγμα$/.exec(el);
    if (m) { el = m[1]; support = " ἐπ’ ὀλίγου"; }
    m = /^(.*) και Ολίγον για Στήριγμα$/.exec(el);
    if (m) { el = m[1]; support = " ἐπ’ ὀλίγου"; }
    var head = el, rest = "", k = el.indexOf(" με ");
    if (k >= 0) { head = el.slice(0, k); rest = el.slice(k + 4); }
    var out = grcList(head, GRC_NOM);
    if (rest) {
        var g = grcList(rest, GRC_GEN), c = g.charAt(0);
        var prep = ROUGH.indexOf(c) >= 0 ? "μεθ’" : (/[ἀἐἠἰὀὐὠἄἔἤἴὄὔὤἂἒἢἲὂὒὢ]/.test(c) ? "μετ’" : "μετά");
        out += " " + prep + " " + g;
    }
    return upperFirst(withGraves(out + support));
}
function name(id, l) {
    var lang = langOf(l), sh = SHORT[lang] || Lang.SHORT[lang] || {};
    if (sh[id]) return sh[id];
    var e = Glyphs.NAMES_EN.QuantitativeNeume && Glyphs.NAMES_EN.QuantitativeNeume[id];
    if (lang === "en") return e || id;
    if (lang !== "grc") return e ? Lang.neumeName(lang, e) : id;
    var n = Glyphs.NAMES.QuantitativeNeume && Glyphs.NAMES.QuantitativeNeume[id];
    return n ? grcNeumeName(n) : id;
}
function label(id, l) { var st = stepsText(id); return name(id, l) + (st ? " (" + st + ")" : ""); }
var PALETTE = {
    up: ["Ison", "Oligon", "Kentemata", "Petasti", "PetastiWithIson", "OligonPlusKentimaBelow", "PetastiPlusOligon",
         "OligonPlusKentemata", "KentemataPlusOligon", "OligonPlusKentimaAbove", "OligonPlusHypsiliRight", "OligonPlusHypsiliLeft"],
    down: ["Apostrophos", "Elaphron", "ElaphronPlusApostrophos", "RunningElaphron", "Hyporoe", "DoubleApostrophos",
           "Hamili", "PetastiPlusApostrophos", "PetastiPlusElaphron"],
    rests: ["VareiaDotted", "VareiaDotted2", "VareiaDotted3", "VareiaDotted4"]
};
// named by the strokes across the sign (Flat_2 has none, Flat_8 three)
var ACCIDENTAL_MARKS = [
    { key: "Flat_2_Right", en: "Yphesis", grc: "Ὕφεσις" }, { key: "Flat_4_Right", en: "Yphesis monogrammos", grc: "Ὕφεσις μονόγραμμος" },
    { key: "Flat_6_Right", en: "Yphesis digrammos", grc: "Ὕφεσις δίγραμμος" }, { key: "Flat_8_Right", en: "Yphesis trigrammos", grc: "Ὕφεσις τρίγραμμος" },
    { key: "Sharp_2_Left", en: "Diesis", grc: "Δίεσις" }, { key: "Sharp_4_Left", en: "Diesis monogrammos", grc: "Δίεσις μονόγραμμος" },
    { key: "Sharp_6_Left", en: "Diesis digrammos", grc: "Δίεσις δίγραμμος" }, { key: "Sharp_8_Left", en: "Diesis trigrammos", grc: "Δίεσις τρίγραμμος" }
];
var TIME_MARKS = [
    { key: "Klasma", field: "timeNeume", en: "Klasma (+1)", grc: "Κλάσμα (+1)" },
    { key: "Klasma_Bottom", field: "timeNeume", en: "Klasma below (+1)", grc: "Κλάσμα κάτω (+1)" },
    { key: "Hapli", field: "timeNeume", en: "Haplē (+1)", grc: "Ἁπλῆ (+1)" },
    { key: "Dipli", field: "timeNeume", en: "Diplē (+2)", grc: "Διπλῆ (+2)" },
    { key: "Tripli", field: "timeNeume", en: "Triplē (+3)", grc: "Τριπλῆ (+3)" },
    { key: "Tetrapli", field: "timeNeume", en: "Tetraplē (+4)", grc: "Τετραπλῆ (+4)" },
    { key: "Gorgon", field: "gorgonNeume", en: "Gorgon above (½ ½)", grc: "Γοργὸν ἄνω (½ ½)" },
    { key: "Gorgon_Bottom", field: "gorgonNeume", en: "Gorgon below (½ ½)", grc: "Γοργὸν κάτω (½ ½)" },
    { key: "GorgonDottedLeft", field: "gorgonNeume", en: "Gorgon, dot on the left: ♪. ♬ (¾ ¼)", grc: "Γοργόν, στιγμὴ ἐξ ἀριστερῶν: ♪. ♬ (¾ ¼)" },
    { key: "GorgonDottedRight", field: "gorgonNeume", en: "Gorgon, dot on the right: ♬ ♪. (¼ ¾)", grc: "Γοργόν, στιγμὴ ἐκ δεξιῶν: ♬ ♪. (¼ ¾)" },
    { key: "Digorgon", field: "gorgonNeume", en: "Digorgon (⅓ ⅓ ⅓)", grc: "Δίγοργον (⅓ ⅓ ⅓)" },
    { key: "DigorgonDottedLeft1", field: "gorgonNeume", en: "Digorgon, dot below left: ♪ ♬♬ (½ ¼ ¼)", grc: "Δίγοργον, στιγμὴ κάτωθεν ἐξ ἀριστερῶν: ♪ ♬♬ (½ ¼ ¼)" },
    { key: "DigorgonDottedLeft2", field: "gorgonNeume", en: "Digorgon, dot above: ♬ ♪ ♬ (¼ ½ ¼)", grc: "Δίγοργον, στιγμὴ ἄνωθεν: ♬ ♪ ♬ (¼ ½ ¼)" },
    { key: "DigorgonDottedRight", field: "gorgonNeume", en: "Digorgon, dot on the right: ♬♬ ♪ (¼ ¼ ½)", grc: "Δίγοργον, στιγμὴ ἐκ δεξιῶν: ♬♬ ♪ (¼ ¼ ½)" },
    { key: "Trigorgon", field: "gorgonNeume", en: "Trigorgon (¼ ¼ ¼ ¼)", grc: "Τρίγοργον (¼ ¼ ¼ ¼)" },
    // ἀργόν family (on the second of two ascending notes, e.g. ὀλίγον with κεντήματα): the note before and
    // the first ascending note become ½ + ½, the second ascending note gets 2, 3 or 4 beats.
    // Δίαργον = ἡμιόλιον/ἡμιδίαργον in Neanes; τρίαργον = Neanes' δίαργον (Efthymiadis, Panagiotopoulos).
    { key: "Argon", field: "gorgonNeume", en: "Argon (½ ½ 2)", grc: "Ἀργόν (½ ½ 2)" },
    { key: "Hemiolion", field: "gorgonNeume", en: "Diargon (½ ½ 3)", grc: "Δίαργον (½ ½ 3)" },
    { key: "Diargon", field: "gorgonNeume", en: "Triargon (½ ½ 4)", grc: "Τρίαργον (½ ½ 4)" }
];
var EXPRESSION_MARKS = [
    { key: "vareia", en: "Vareia", grc: "Βαρεῖα" },
    { key: "Psifiston", en: "Psēfiston", grc: "Ψηφιστόν" },
    { key: "Antikenoma", en: "Antikenoma", grc: "Ἀντικένωμα" },
    { key: "Homalon", en: "Homalon", grc: "Ὁμαλόν" },
    { key: "HomalonConnecting", en: "Connecting homalon", grc: "Ὁμαλὸν συνδετικόν" },
    { key: "Endofonon", en: "Endofonon", grc: "Ἐνδόφωνον" },
    { key: "HeteronConnecting", en: "Syndesmos (heteron)", grc: "Σύνδεσμος (ἕτερον)",
      tipEn: "On the staff a slur (when slurs are written); never a tie", tipGrc: "Ἐν τῷ πενταγράμμῳ slur (εἰ γράφονται)· οὐδέποτε σύζευξις" },
    { key: "Heteron", en: "Heteron", grc: "Ἕτερον",
      tipEn: "Under one character; nothing is written on the staff", tipGrc: "Ὑπὸ ἕνα χαρακτῆρα· οὐδὲν γράφεται ἐν τῷ πενταγράμμῳ" },
    // 0.0.13.1.cla (Mike): the ὑφέν is the tie (it replaces the σύνδεσμος as a tie)
    { key: "Tie", en: "Hyphen (tie)", grc: "Ὑφέν (σύζευξις)",
      tipEn: "The note is held into the next character (ἴσον, same pitch), also over the barline: written as a tie",
      tipGrc: "Ὁ φθόγγος κρατεῖται εἰς τὸν ἑξῆς χαρακτῆρα (ἴσον, ὁ αὐτὸς φθόγγος), καὶ ὑπὲρ τὴν διαστολήν· γράφεται ὡς σύζευξις" },
    { key: "Cross", en: "Cross (after the character)", grc: "Σταυρὸς (μετὰ τὸν χαρακτῆρα)",
      tipEn: "Written after the character; nothing is written on the staff", tipGrc: "Γράφεται μετὰ τὸν χαρακτῆρα· οὐδὲν γράφεται ἐν τῷ πενταγράμμῳ" },
    { key: "Cross_Top", en: "Cross (above)", grc: "Σταυρὸς (ἄνω)",
      tipEn: "Above the character; nothing is written on the staff", tipGrc: "Ὑπεράνω τοῦ χαρακτῆρος· οὐδὲν γράφεται ἐν τῷ πενταγράμμῳ" },
    { key: "Koronis", en: "Koronis (fermata)", grc: "Κορωνίς (φέρματα)",
      tipEn: "Placed above the character", tipGrc: "Τίθεται ὑπεράνω τοῦ χαρακτῆρος" }
];
// 0.0.13.1.cla (Mike): beat counts, the number of beats of a bar, written by hand only (never counted by the plugin);
// not to be confused with bar numbers. 0.0.13.3.cla: in the line right after a barline (not on a character), in figures
// of the Neanes style (NeanesBN.otf, U+E9C0 on); 2, 3 and 4 shown in the palette, 5 to 8 under "More", and your own
// beat counts (Create +), kept in byz-beatcounts.json in the plugin folder for every score.
var BEAT_COUNTS = ["2", "3", "4", "5", "6", "7", "8"];
var BEAT_COUNT_NAMES = { Two: "2", Three: "3", Four: "4", Five: "5", Six: "6", Seven: "7", Eight: "8" };   // 0.0.13.1/2.cla
var USER_BEAT_COUNTS = [];
function setUserBeatCounts(list) {
    USER_BEAT_COUNTS = [];
    (list || []).forEach(function (x) { x = normBeatCount(x); if (x && BEAT_COUNTS.indexOf(x) < 0 && USER_BEAT_COUNTS.indexOf(x) < 0) USER_BEAT_COUNTS.push(x); });
    return USER_BEAT_COUNTS.slice();
}
function userBeatCounts() { return USER_BEAT_COUNTS.slice(); }
function normBeatCount(x) {
    x = BEAT_COUNT_NAMES[x] || String(x === undefined || x === null ? "" : x).replace(/[^0-9]/g, "").replace(/^0+(?=\d)/, "");
    return x;
}
function isBeatCount(id) { return /^[0-9]+$/.test(String(id)); }
function beatCountMark(id) { return { key: id, en: "Beat count: " + id, grc: "Ἀριθμὸς χρόνων· " + id }; }
function beatCountText(id) { var t = normBeatCount(id), out = ""; for (var q = 0; q < t.length; q++) out += String.fromCharCode(BEAT_DIGIT_CP + parseInt(t.charAt(q))); return out; }
// 0.0.13.1.cla (Mike): the letters of the tab Tones (φθόγγοι): the isokrates' letters (Neanes' ison indicators), the
// letters of the παραλλαγή (Neanes' note indicators), and the γορθμικόν and πελαστικόν. Nothing is written on the staff.
var NOTE_GR = { Ni: "Νη", Pa: "Πα", Vou: "Βου", Ga: "Γα", Thi: "Δι", Ke: "Κε", Zo: "Ζω" };
var NOTE_EN = { Ni: "Ni", Pa: "Pa", Vou: "Vou", Ga: "Ga", Thi: "Di", Ke: "Ke", Zo: "Zo" };
function noteNames(k) {
    var m = /^(Ni|Pa|Vou|Ga|Thi|Ke|Zo)(Low|High)?$/.exec(k);
    if (!m) return { en: k, grc: k };
    return { en: NOTE_EN[m[1]] + (m[2] === "Low" ? " (low)" : m[2] === "High" ? " (high)" : ""), grc: NOTE_GR[m[1]] + (m[2] === "Low" ? " (κάτω)" : m[2] === "High" ? " (ἄνω)" : "") };
}
var ISON_LETTERS = ["Ison.Unison", "Ison.GaLow", "Ison.ThiLow", "Ison.KeLow", "Ison.Zo", "Ison.Ni", "Ison.Pa", "Ison.Vou", "Ison.Ga", "Ison.Thi", "Ison.Ke", "Ison.ZoHigh"];
var PARALLAGI_LETTERS = ["Ni", "Pa", "Vou", "Ga", "Thi", "Ke", "Zo"];
var OTHER_LETTERS = ["Gorthmikon", "Pelastikon"];
var PAR_MARK = "\u2063";                         // (invisible) marks a note indicator as a letter of the παραλλαγή
var LETTER_MARKS = ISON_LETTERS.map(function (k) {
    var b = k.replace("Ison.", ""), nn = b === "Unison" ? { en: "unison", grc: "ταυτοφωνία" } : noteNames(b);
    return { key: k, field: "isonLetter", en: "Isokrates: " + nn.en, grc: "Ἰσοκράτης· " + nn.grc };
}).concat(PARALLAGI_LETTERS.map(function (k) {
    var nn = noteNames(k);
    return { key: k, field: "noteLetter", en: "Parallagi letter: " + nn.en, grc: "Γράμμα παραλλαγῆς· " + nn.grc };
})).concat([{ key: "Gorthmikon", field: "ornLetter", en: "Gorthmikon", grc: "Γορθμικόν" }, { key: "Pelastikon", field: "ornLetter", en: "Pelastikon", grc: "Πελαστικόν" }]);
var BARLINE_MARKS = [
    { key: "MeasureBarRight", en: "Right", grc: "Δεξιά" },
    { key: "MeasureBarRightAbove", en: "Right (above)", grc: "Δεξιά (ἄνω)" },
    { key: "MeasureBarDouble", en: "Double", grc: "Διπλή" },
    { key: "MeasureBarDoubleAbove", en: "Double (above)", grc: "Διπλή (ἄνω)" },
    { key: "MeasureBarTheseos", en: "Theseos", grc: "Θέσεως" },
    { key: "MeasureBarTheseosAbove", en: "Theseos (above)", grc: "Θέσεως (ἄνω)" },
    { key: "MeasureBarTop", en: "Top", grc: "Ἄνω" },
    { key: "MeasureBarTopAbove", en: "Top (above)", grc: "Ἄνω (ὑπεράνω)" },
    { key: "MeasureBarShortDouble", en: "Short Double", grc: "Μικρὰ Διπλή" },
    { key: "MeasureBarShortDoubleAbove", en: "Short Double (above)", grc: "Μικρὰ Διπλή (ἄνω)" },
    { key: "MeasureBarShortTheseos", en: "Short Theseos", grc: "Μικρὰ Θέσεως" },
    { key: "MeasureBarShortTheseosAbove", en: "Short Theseos (above)", grc: "Μικρὰ Θέσεως (ἄνω)" }
];
function markLabel(m, l) { var g = langOf(l); return g === "en" ? m.en : (g === "grc" ? m.grc : Lang.tr(g, m.en)); }
function pauseBeats(el) {               // length of a pause character, in beats
    var q = el && NEUME[el.quantitativeNeume];
    if (!q || q.kind !== "rest") return 0;
    return (q.rest_beats || 1) + (el.timeNeume ? (T.time.time_neume_extra_beats[el.timeNeume] || 0) : 0);
}

function allPitchNeumes() {
    var out = [];
    for (var i = 0; i < T.neumes.quantitative.length; i++) {
        var n = T.neumes.quantitative[i];
        if (n.kind === "pitch" || /^VareiaDotted/.test(n.id)) out.push(n.id);
    }
    return out;
}

function neumeStep(id) { return NEUME[id] ? NEUME[id].step : 0; }

// the characters palette, as MuseScore's palettes: four groups; each shows its common characters, the rest are
// behind "More". Which characters show can be changed (Settings are kept in byz-settings.json).
var PALETTE_COMMON = {
    ison: ["Ison", "PetastiWithIson"],
    barlines: ["MeasureBarRight", "MeasureBarDouble", "MeasureBarTheseos", "MeasureBarTop"],      // 0.0.13.3.cla: the usual ones
    up: ["Oligon", "Kentemata", "Petasti", "OligonPlusKentimaBelow", "PetastiPlusOligon", "OligonPlusKentemata", "KentemataPlusOligon",
         "OligonPlusKentimaAbove", "PetastiPlusKentimaAbove", "OligonPlusHypsiliRight", "PetastiPlusHypsiliRight", "OligonPlusHypsiliLeft"],
    down: ["Apostrophos", "Elaphron", "ElaphronPlusApostrophos", "Hamili", "RunningElaphron", "Hyporoe", "DoubleApostrophos",
           "PetastiPlusApostrophos", "PetastiPlusElaphron"],
    rests: ["VareiaDotted", "VareiaDotted2", "VareiaDotted3", "VareiaDotted4"]
};
var PALETTE_GROUPS = null;
function paletteGroups() {
    if (PALETTE_GROUPS) return PALETTE_GROUPS;
    var g = { ison: [], up: [], down: [], rests: [] }, all = allPitchNeumes(), i;
    for (i = 0; i < all.length; i++) {
        var id = all[i], q = NEUME[id];
        if (/^VareiaDotted/.test(id)) g.rests.push(id);
        else if (q.step === 0) g.ison.push(id);
        else if (q.step > 0) g.up.push(id);
        else g.down.push(id);
    }
    // by size of the step (descending: −1 first), the common ones first among equals
    function rank(id) { var c = PALETTE_COMMON.up.indexOf(id) >= 0 || PALETTE_COMMON.down.indexOf(id) >= 0 || PALETTE_COMMON.ison.indexOf(id) >= 0; return c ? 0 : 1; }
    g.up.sort(function (a, b) { return NEUME[a].step - NEUME[b].step || rank(a) - rank(b) || all.indexOf(a) - all.indexOf(b); });
    g.down.sort(function (a, b) { return NEUME[b].step - NEUME[a].step || rank(a) - rank(b) || all.indexOf(a) - all.indexOf(b); });
    g.ison.sort(function (a, b) { return rank(a) - rank(b) || all.indexOf(a) - all.indexOf(b); });
    PALETTE_GROUPS = [
        { key: "ison", en: "Ison", grc: "Ἴσον", all: g.ison },
        { key: "up", en: "Ascending", grc: "Ἀνιόντες", all: g.up },
        { key: "down", en: "Descending", grc: "Κατιόντες", all: g.down },
        { key: "rests", en: "Rests", grc: "Παύσεις", all: g.rests }
    ];
    return PALETTE_GROUPS;
}
// the other palette tabs, in the same form: time signs, accidentals, φθοραί, expression
var PALETTE_TABS = null;
function paletteSections(tab) {
    if (!PALETTE_TABS) {
        function keys(list, field, value) { return list.filter(function (m) { return !field || m[field] === value; }).map(function (m) { return m.key; }); }
        var gorgons = keys(TIME_MARKS).filter(function (k) { return /gorgon/i.test(k); });
        var argons = keys(TIME_MARKS).filter(function (k) { return /^(Argon|Hemiolion|Diargon)/.test(k); });
        PALETTE_TABS = {
            characters: paletteGroups().concat([
                { key: "isonLetters", en: "Letters of the isokrates", grc: "Γράμματα τοῦ ἰσοκράτου", all: ISON_LETTERS.slice() },
                { key: "parallagi", en: "Letters of the parallagi", grc: "Γράμματα τῆς παραλλαγῆς", all: PARALLAGI_LETTERS.slice() }
                // 0.0.13.3.cla (Mike): the γορθμικόν and the πελαστικόν are letters of the lyrics, not signs beside the characters
            ]),
            time: [
                { key: "long", en: "Time signs that lengthen the time", grc: "Χρονικὰ σημεῖα αὐξάνοντα τὸν χρόνον", all: keys(TIME_MARKS, "field", "timeNeume") },
                { key: "gorgon", en: "Time signs that divide the time", grc: "Χρονικὰ σημεῖα διαιροῦντα τὸν χρόνον", all: gorgons, common: ["Gorgon", "Gorgon_Bottom", "GorgonDottedLeft", "GorgonDottedRight", "Digorgon", "Trigorgon"] },
                { key: "argon", en: "Time signs that lengthen and divide the time at once", grc: "Χρονικὰ σημεῖα ἃ αὐξάνει καὶ διαιρεῖ ἅμα τὸν χρόνον", all: argons }
                ,{ key: "expr", en: "Expression", grc: "Χαρακτῆρες ποιότητος", all: keys(EXPRESSION_MARKS) }
                ,{ key: "barlines", en: "Byzantine barlines", grc: "Βυζαντιναὶ διαστολαί", all: keys(BARLINE_MARKS) }
                // 0.0.13.3.cla (Mike): the beat counts in a palette of their own; yours are added to the ones shown
                ,{ key: "beatCounts", en: "Beat counts", grc: "Ἀριθμοὶ χρόνων", all: BEAT_COUNTS.slice(), common: ["2", "3", "4"], create: true }
            ],
            fthorai: [
                { key: "fthorai", en: "Phthorai", grc: "Φθοραί", all: FTHORA_ORDER.slice() },
                { key: "chroai", en: "Chroai", grc: "Χρόαι", all: CHROA_ORDER.slice() }
            ],
            accidentals: [
                { key: "acc", en: "Yphesis and diesis", grc: "Ὑφέσεις καὶ διέσεις", all: keys(ACCIDENTAL_MARKS) }
            ],
            expression: []
        };
    }
    var bc = PALETTE_TABS.time[PALETTE_TABS.time.length - 1];
    if (bc && bc.key === "beatCounts") { bc.all = BEAT_COUNTS.concat(USER_BEAT_COUNTS); bc.common = ["2", "3", "4"].concat(USER_BEAT_COUNTS); }
    return PALETTE_TABS[tab] || [];
}
function paletteSection(key) {
    var tabs = ["characters", "time", "accidentals", "fthorai"];
    for (var t = 0; t < tabs.length; t++) { var ss = paletteSections(tabs[t]); for (var i = 0; i < ss.length; i++) if (ss[i].key === key) return ss[i]; }
    return null;
}
// what a section shows: the user's choice (custom: { section: [ids] }) or its common ones (all, if none named), in its order
function paletteShown(key, custom) {
    var sec = paletteSection(key);
    if (!sec) return [];
    var want = (custom && custom[key]) ? custom[key] : (PALETTE_COMMON[key] || sec.common || sec.all);
    // 0.0.13.1.cla: a palette chosen before: the σύνδεσμος as a tie is now the ὑφέν, and the new signs show
    var NEW131 = { expr: ["Tie", "Heteron", "Cross", "Cross_Top"] };
    if (custom && custom[key]) {
        want = want.map(function (id) { return id === "HeteronTie" ? "Tie" : id; });
        if (NEW131[key] && !NEW131[key].some(function (id) { return custom[key].indexOf(id) >= 0; })) want = want.concat(NEW131[key]);
    }
    return sec.all.filter(function (id) { return want.indexOf(id) >= 0; });
}
function paletteHidden(key, custom) {
    var sec = paletteSection(key), shown = paletteShown(key, custom);
    return sec ? sec.all.filter(function (id) { return shown.indexOf(id) < 0; }) : [];
}
// the φθοραί by name: in full (palette, tips) and short (under a character)
var FTHORA_NAMES = {
    DiatonicNiLow:    { full: { en: "Diatonic phthora of Ni (low)", grc: "Διατονικὴ φθορὰ τοῦ Νη (κάτω)" }, short: { en: "phth. Ni", grc: "φθ. Νη" } },
    DiatonicPa:       { full: { en: "Diatonic phthora of Pa", grc: "Διατονικὴ φθορὰ τοῦ Πα" }, short: { en: "phth. Pa", grc: "φθ. Πα" } },
    DiatonicVou:      { full: { en: "Diatonic phthora of Vou", grc: "Διατονικὴ φθορὰ τοῦ Βου" }, short: { en: "phth. Vou", grc: "φθ. Βου" } },
    DiatonicGa:       { full: { en: "Diatonic phthora of Ga", grc: "Διατονικὴ φθορὰ τοῦ Γα" }, short: { en: "phth. Ga", grc: "φθ. Γα" } },
    DiatonicThi:      { full: { en: "Diatonic phthora of Di", grc: "Διατονικὴ φθορὰ τοῦ Δι" }, short: { en: "phth. Di", grc: "φθ. Δι" } },
    DiatonicKe:       { full: { en: "Diatonic phthora of Ke", grc: "Διατονικὴ φθορὰ τοῦ Κε" }, short: { en: "phth. Ke", grc: "φθ. Κε" } },
    DiatonicZo:       { full: { en: "Diatonic phthora of Zo", grc: "Διατονικὴ φθορὰ τοῦ Ζω" }, short: { en: "phth. Zo", grc: "φθ. Ζω" } },
    DiatonicNiHigh:   { full: { en: "Diatonic phthora of Ni (high)", grc: "Διατονικὴ φθορὰ τοῦ Νη (ἄνω)" }, short: { en: "phth. Ni′", grc: "φθ. Νη′" } },
    SoftChromaticThi: { full: { en: "Soft chromatic phthora, Di family, letter Δ (Di)", grc: "Φθορὰ τοῦ μαλακοῦ χρωματικοῦ τοῦ Δι" }, short: { en: "phth. soft Di", grc: "φθ. μαλ. Δι" } },
    SoftChromaticThiNi: { full: { en: "Soft chromatic phthora, Di family, letter ν (Ni)", grc: "Φθορὰ τοῦ μαλακοῦ χρωματικοῦ, Δι, γράμμα ν (Νη)" }, short: { en: "phth. soft letter ν (Ni)", grc: "φθ. μαλ. γράμμα ν (Νη)" } },
    SoftChromaticThiVou: { full: { en: "Soft chromatic phthora, Di family, letter Β (Vou)", grc: "Φθορὰ τοῦ μαλακοῦ χρωματικοῦ, Δι, γράμμα Β (Βου)" }, short: { en: "phth. soft letter Β (Vou)", grc: "φθ. μαλ. γράμμα Β (Βου)" } },
    SoftChromaticThiZo: { full: { en: "Soft chromatic phthora, Di family, letter Ζ (Zo)", grc: "Φθορὰ τοῦ μαλακοῦ χρωματικοῦ, Δι, γράμμα Ζ (Ζω)" }, short: { en: "phth. soft letter Ζ (Zo)", grc: "φθ. μαλ. γράμμα Ζ (Ζω)" } },
    SoftChromaticPaGa: { full: { en: "Soft chromatic phthora, Pa family, letter Γ (Ga)", grc: "Φθορὰ τοῦ μαλακοῦ χρωματικοῦ, Πα, γράμμα Γ (Γα)" }, short: { en: "phth. soft letter Γ (Ga)", grc: "φθ. μαλ. γράμμα Γ (Γα)" } },
    SoftChromaticPaKe: { full: { en: "Soft chromatic phthora, Pa family, letter κ (Ke)", grc: "Φθορὰ τοῦ μαλακοῦ χρωματικοῦ, Πα, γράμμα κ (Κε)" }, short: { en: "phth. soft letter κ (Ke)", grc: "φθ. μαλ. γράμμα κ (Κε)" } },
    SoftChromaticPaNiHigh: { full: { en: "Soft chromatic phthora, Pa family, letter ν′ (Ni high)", grc: "Φθορὰ τοῦ μαλακοῦ χρωματικοῦ, Πα, γράμμα ν′ (Νη ἄνω)" }, short: { en: "phth. soft letter ν′ (Ni high)", grc: "φθ. μαλ. γράμμα ν′ (Νη ἄνω)" } },
    SoftChromaticPa:  { full: { en: "Soft chromatic phthora, Pa family, letter π (Pa)", grc: "Φθορὰ τοῦ μαλακοῦ χρωματικοῦ τοῦ Πα" }, short: { en: "phth. soft Pa", grc: "φθ. μαλ. Πα" } },
    HardChromaticPa:  { full: { en: "Hard chromatic phthora of Pa (and Ke)", grc: "Φθορὰ τοῦ σκληροῦ χρωματικοῦ τοῦ Πα (καὶ τοῦ Κε)" }, short: { en: "phth. hard Pa", grc: "φθ. σκλ. Πα" } },
    HardChromaticThi: { full: { en: "Hard chromatic phthora of Di (and Pa above)", grc: "Φθορὰ τοῦ σκληροῦ χρωματικοῦ τοῦ Δι (καὶ τοῦ ἄνω Πα)" }, short: { en: "phth. hard Di", grc: "φθ. σκλ. Δι" } },
    Zygos:            { full: { en: "Zygos (chroa, on Di)", grc: "Ζυγός (χρόα, ἐπὶ τοῦ Δι)" }, short: { en: "Zygos", grc: "Ζυγός" } },
    Kliton:           { full: { en: "Kliton (chroa, on Di)", grc: "Κλιτόν (χρόα, ἐπὶ τοῦ Δι)" }, short: { en: "Kliton", grc: "Κλιτόν" } },
    Spathi:           { full: { en: "Spathi (chroa, on Ke or Ga)", grc: "Σπάθη (χρόα, ἐπὶ τοῦ Κε ἢ Γα)" }, short: { en: "Spathi", grc: "Σπάθη" } },
    Enharmonic:       { full: { en: "Enharmonic phthora", grc: "Ἐναρμόνιος φθορά" }, short: { en: "phth. enharm.", grc: "φθ. ἐναρμ." } },
    GeneralSharp:     { full: { en: "General diesis", grc: "Γενικὴ δίεσις" }, short: { en: "gen. diesis", grc: "γεν. δίεσις" } },
    GeneralFlat:      { full: { en: "General yphesis", grc: "Γενικὴ ὕφεσις" }, short: { en: "gen. yphesis", grc: "γεν. ὕφεσις" } }
};
function fthoraName(name, l) { var r = FTHORA_NAMES[fthoraKey(name)]; return r ? tx(r.full.en, r.full.grc, l) : String(name || ""); }
function fthoraShort(name, l) { var r = FTHORA_NAMES[fthoraKey(name)]; return r ? tx(r.short.en, r.short.grc, l) : ""; }
function fthoraGlyph(key) { return glyphOf("Fthora", fthoraGlyphName(fthoraKey(key) + "_Top")); }
function fthoraProvisional(name) { var f = FTHORAI[fthoraKey(name)]; return !!(f && f.provisional); }
// what the φθορά did at its note (from derive's notes[].fthora), in a sentence
function fthoraEffect(info, l) {
    if (!info || !info.kind) return "";
    var nm = greekNote(noteName(info.virtual), l), out;
    if (info.kind === "none") return tx("no effect here (not its usual place)", "οὐδὲν ἐνταῦθα ποιεῖ (οὐκ ἐν τῇ συνήθει θέσει)", l);
    if (info.kind === "genus") out = tx("change of genus: the scale in its usual place, from this note on", "μεταβολὴ γένους· ἡ κλῖμαξ ἐν τῇ συνήθει θέσει αὐτῆς, ἀπὸ τοῦ φθόγγου τούτου", l);
    else if (info.kind === "transposition") out = tx("transposition: this note keeps its pitch and is sung as " + nm + "; the scale goes on from it", "μετάθεσις· ὁ φθόγγος οὗτος τὸ ὕψος αὐτοῦ φυλάττει καὶ ψάλλεται ὡς " + nm + "· ἡ κλῖμαξ ἀπ’ αὐτοῦ προβαίνει", l);
    else out = tx("one note altered until the next phthora", "εἷς φθόγγος ἀλλοιοῦται μέχρι τῆς ἑξῆς φθορᾶς", l);
    if (info.span) {
        var a = greekNote(noteName(info.span[0]), l), b = greekNote(noteName(info.span[1]), l);
        out += tx("; it holds from " + a + " to " + b + ", the diatonic beyond", "· ἰσχύει ἀπὸ τοῦ " + a + " ἕως τοῦ " + b + ", πέραν δὲ τὸ διατονικόν", l);
    }
    if (fthoraProvisional(info.name)) out += tx(" — provisional: to be confirmed", " — προσωρινόν· πρὸς ἐπιβεβαίωσιν", l);
    return out;
}

// names without accents and breathings, for searching
function plainText(t) {
    var s = String(t || "").toLowerCase();
    try { s = s.normalize("NFD").replace(/[\u0300-\u036f]/g, ""); } catch (e) {}
    return s.replace(/ς/g, "σ");
}
function paletteSearch(text) {
    var q = plainText(text).trim();
    if (!q) return [];
    var gs = paletteGroups(), out = [];
    for (var i = 0; i < gs.length; i++) for (var j = 0; j < gs[i].all.length; j++) {
        var id = gs[i].all[j];
        var hay = id;
        for (var k = 0; k < LANGS.length; k++) hay += " " + label(id, LANGS[k].code);
        hay = plainText(hay);
        if (hay.indexOf(q) >= 0) out.push(id);
    }
    return out;
}

// the κλάσμα below: not on the characters that take it only above (Neanes' tables; the font has no place for it there)
function gorgonBelowAllowed(neumeId) { return T.position_constraints.gorgon_bottom_allowed.indexOf(neumeId) >= 0; }
function klasmaBelowAllowed(neumeId) { return T.position_constraints.klasma_top_only.indexOf(neumeId) < 0; }
// κλάσμα above or below, from Neanes' placement tables
function klasmaFor(neumeId) {
    return T.position_constraints.klasma_bottom_only.indexOf(neumeId) >= 0 ? "Klasma_Bottom" : "Klasma_Top";
}
// γοργόν above or below, rule 50 of the orthography guide:
//  above composite characters; usually below simple ones; always above the ὑπορροή and above an ἀπόστροφος
//  followed by another ἀπόστροφος or a running ἐλαφρόν; below an ἀπόστροφος followed by a ὑπορροή;
//  above simple characters followed by a character with ἀντικένωμα, πεταστή or βαρεῖα.
// next (optional) = { neume, vareia, antikenoma } of the following character.
var SIMPLE = ["Ison", "Oligon", "Kentemata", "Apostrophos", "Elaphron", "Hamili"];
function gorgonFor(neumeId, kind, next, own) {
    if (kind !== "Gorgon") return kind;
    var bottomOk = T.position_constraints.gorgon_bottom_allowed.indexOf(neumeId) >= 0;
    if (!bottomOk || SIMPLE.indexOf(neumeId) < 0) return "Gorgon_Top";
    if (own && own.antikenoma) return "Gorgon_Top";                 // 0.0.13.3.cla (Mike): clear of its own ἀντικένωμα below
    if (next && next.neume) {
        if (neumeId === "Apostrophos" && next.neume === "Hyporoe") return "Gorgon_Bottom";
        if (neumeId === "Apostrophos" && (next.neume === "Apostrophos" || next.neume === "RunningElaphron")) return "Gorgon_Top";
        if (isPetasti(next.neume) || next.vareia || next.antikenoma) return "Gorgon_Top";
    }
    return "Gorgon_Bottom";
}

// Templates the book (Efthymiadis, Ἡ Ὀκτάηχος, pp. 362-453) does not give as a variant of its ἦχος: they stay in the
// list, below a double line at the end of their ἦχος (6 Dec 2026, you). 503 and 506 are kept above it on weak evidence.
var EXTRA_TEMPLATES = [104, 105, 106, 107, 302, 405, 406, 502, 504, 505, 601, 604, 703, 704, 802, 803, 804, 805];
var _modeTemplates = null;
function modeTemplates() {
    if (_modeTemplates) return _modeTemplates;
    var t = T.modes.templates, i;
    for (i = 0; i < t.length; i++) t[i].extra = EXTRA_TEMPLATES.indexOf(t[i].id) >= 0;
    var idx = t.map(function (x, k) { return k; });
    idx.sort(function (a, b) { return (t[a].mode - t[b].mode) || ((t[a].extra ? 1 : 0) - (t[b].extra ? 1 : 0)) || (a - b); });
    _modeTemplates = idx.map(function (k) { return t[k]; });
    return _modeTemplates;
}
var MODE_KEY = { 1: "first", 2: "second", 3: "third", 4: "fourth", 5: "plagalFirst", 6: "plagalSecond", 7: "grave", 8: "plagalFourth" };
function echosName(mode, l) {
    var g = langOf(l), en = (Glyphs.I18N.en.mode[MODE_KEY[mode]]) || ("Mode " + mode);
    if (g === "en") return en;
    if (g !== "grc") return Lang.tr(g, en);
    return T.modes.echos_names[String(mode)] || ("ἦχος " + mode);
}
var SCALE_GRC = { diatonic: "Διατονικόν", softChromatic: "Μαλακὸν χρωματικόν", hardChromatic: "Σκληρὸν χρωματικόν",
    enharmonicGa: "Ἐναρμόνιον ἀπὸ Γα", enharmonicZoHigh: "Ἐναρμόνιον ἀπὸ τοῦ ἄνω Ζω", enharmonicVou: "Ἐναρμόνιον ἀπὸ Βου",
    enharmonicZo: "Ἐναρμόνιον ἀπὸ Ζω", enharmonicVouHigh: "Ἐναρμόνιον ἀπὸ τοῦ ἄνω Βου", zygos: "Ζυγός", kliton: "Κλιτόν",
    spathi: "Σπάθη", spathiGa: "Σπάθη ἀπὸ Γα" };
function scaleName(scale, l) {
    var key = String(scale || "").charAt(0).toLowerCase() + String(scale || "").slice(1);
    var g = langOf(l);
    if (g === "en") return Glyphs.I18N.en.scale[key] || scale;
    if (g !== "grc") return Lang.tr(g, Glyphs.I18N.en.scale[key] || scale);
    return SCALE_GRC[key] || scale;
}
// the descriptions of the initial martyriae (Neanes), in polytonic Greek
var DESC_GRC_WORDS = { "Εναρμόνιος": "Ἐναρμόνιος", "Ειρμολογικός": "Εἱρμολογικός", "και": "καί", "Αργός": "Ἀργός", "ως": "ὡς", "από": "ἀπό",
    "Επτάφωνος": "Ἑπτάφωνος", "Άγια": "Ἅγια", "Αργός δίφωνος": "Ἀργὸς δίφωνος" };
function templateDesc(t, l) {
    if (!t) return "";
    var g = langOf(l);
    if (g === "en") return t.description_en || "";
    if (g !== "grc") return Lang.tr(g, t.description_en || "");
    var el = Glyphs.I18N.el.initialMartyria[t.description_key];
    if (!el) return t.description_en || "";
    var words = el.split(" ").map(function (w) {
        var pre = "", post = "";
        while (/^[(]/.test(w)) { pre += w.charAt(0); w = w.slice(1); }
        while (/[),]$/.test(w)) { post = w.charAt(w.length - 1) + post; w = w.slice(0, -1); }
        return { pre: pre, w: DESC_GRC_WORDS[w] || w, post: post };
    });
    for (var i = 0; i < words.length - 1; i++) {
        if (words[i].post) continue;                       // punctuation keeps the acute
        var w = words[i].w, last = w.charAt(w.length - 1), prevc = w.charAt(w.length - 2);
        if (GRAVE[last]) words[i].w = w.slice(0, -1) + GRAVE[last];
        else if (GRAVE[prevc] && /[νςρ]/.test(last)) words[i].w = w.slice(0, -2) + GRAVE[prevc] + last;
    }
    return words.map(function (x) { return x.pre + x.w + x.post; }).join(" ");
}
var LATIN_NOTES = ["Pa", "Vou", "Ga", "Di", "Ke", "Zo", "Ni"];
function greekNote(key, l) {
    var v = NOTE_VALUE[key];
    if (v === undefined) return key || "";
    var g = langOf(l);
    return (g === "grc" ? GREEK : (Lang.NOTES[g] || LATIN_NOTES))[mod(v, 7)] + (v >= 5 ? "′" : (v <= -3 ? "₋" : ""));
}

// Linear rendering into MuseScore's own measures: no time signatures, no barlines.
// πεταστή = target, upper neighbour, target in the ratio 1:1:2 of its length.
function renderLinear(d, options) {
    var opts = { paMidi: 62, microtones: true };
    if (options) for (var key in options) opts[key] = options[key];
    var events = [], i, k;
    var zoAttr = T.attractions.defaults.Zo_moria;
    for (i = 0; i < d.notes.length; i++) {
        var nt = d.notes[i];
        var firstEv = events.length;
        if (isPetasti(nt.neume) && nt.atomCount === 1 && !d.atoms[nt.atomStart].rest) {
            var a = d.atoms[nt.atomStart];
            // the petastē's note above: Ζω above Κε is pulled down (the line comes back), and so is Πα above
            // Νη in the soft chromatic
            var nb = a.v + 1, ast = a.st || freshState(a.genus || d.genus), nvv = nb + ast.shift;
            var att = (genusAt(ast, nvv) === "Diatonic" && mod(nvv, 7) === 5 && !altOf(ast, nvv)) ? zoAttr
                    : ((genusAt(ast, nvv) === "SoftChromatic" && mod(nvv, 7) === 0) ? PA_ATTRACTION : 0);
            var tgt = atomPitch(a, opts);
            var nbr = pitchFromMoria(nb, baseAt(ast, nb) + att, paOpts(a, opts));
            // on Ζω both Ζω of the figure take the ἕλξις when the line goes on down after the πεταστή
            if (a.attraction) tgt.attracted = true;
            var pp = petastiParts(a.beats, nt.marks && nt.marks.time);
            events.push({ n: nt.n, beats: pp[0], pitch: tgt, figure: "petasti", slurToNext: true });
            events.push({ n: nt.n, beats: pp[1], pitch: nbr, figure: "petasti", slurToNext: pp[2] > 1e-6 });
            if (pp[2] > 1e-6) events.push({ n: nt.n, beats: pp[2], pitch: tgt, figure: "petasti" });
        } else {
            for (k = 0; k < nt.atomCount; k++) {
                var at = d.atoms[nt.atomStart + k];
                var pk = at.rest ? null : atomPitch(at, opts);
                if (pk && at.attraction) pk.attracted = true;              // lowered by the ἕλξις of Ζω
                events.push({ n: nt.n, beats: at.beats, rest: at.rest, ghost: at.ghost, pitch: pk });
            }
        }
        var lastEv = events.length - 1;
        if (lastEv < firstEv) continue;
        if (nt.marks.vareia) events[firstEv].tenuto = true;
        if (nt.marks.psifiston) events[firstEv].accent = true;
        if (nt.marks.homalon) events[lastEv].slurToNext = true;
        if (nt.marks.syndesmos) events[lastEv].syndesmos = true;
        if (nt.marks.syndesmosTie) events[lastEv].tieWanted = true;      // read from a tie over a barline, or asked for
    }
    for (i = 0; i < events.length - 1; i++) {
        if (events[i].syndesmos || events[i].tieWanted) {
            if (events[i].pitch && events[i + 1].pitch && events[i].pitch.midi === events[i + 1].pitch.midi) events[i].tieToNext = true;
            else if (events[i].syndesmos) events[i].slurToNext = true;
        }
    }
    var pos = 0;
    for (i = 0; i < events.length; i++) { events[i].start = pos; pos += events[i].beats; }
    return { events: events, totalBeats: pos, options: opts };
}

function describeLinear(lin) {
    var parts = [];
    for (var i = 0; i < lin.events.length; i++) {
        var e = lin.events[i];
        var nm = e.pitch ? e.pitch.letter + (e.pitch.accidental < 0 ? "b" : e.pitch.accidental > 0 ? "#" : "") : "rest";
        parts.push(nm + ":" + e.beats + (e.tenuto ? "_ten" : "") + (e.accent ? "_acc" : "") + (e.slurToNext ? "_slur" : "") + (e.tieToNext ? "_tie" : ""));
    }
    return parts.join(" ");
}

// Byzantine bars from the Western measures: a bar before every neume that starts on a measure start
function barsFromMeasures(noteStartTicks, measureStartTicks, firstTick) {
    var set = {}, out = [];
    for (var i = 0; i < measureStartTicks.length; i++) set[measureStartTicks[i]] = true;
    for (var j = 0; j < noteStartTicks.length; j++) out.push(noteStartTicks[j] !== firstTick && set[noteStartTicks[j]] === true);
    return out;
}

// A new, empty Byzantine layer
function newLayer(template) {
    return {
        format: "byz-layer/1",
        anchor: null,                // { staffIdx, tick } — set when writing starts
        settings: { paMidi: 62, microtones: true, beatUnit: 4, accidental: "" },
        writtenBeats: 0,
        elements: [{ elementType: "ModeKey", templateId: template.id, mode: template.mode, scale: template.scale,
                     scaleNote: template.scaleNote, bpm: 120 }]
    };
}

function greekOfValue(v, l) { return greekNote(noteName(v), l); }
function rootGreek(root) {
    var R = { Alpha: "Ἄλφα", Nana: "Νανά", Delta: "Δέλτα", DeltaDotted: "Δέλτα·", AlphaDotted: "Ἄλφα·", Legetos: "Λέγετος", Zo: "Ζω" };
    if (!root) return "";
    var low = root.indexOf("Low") > 0;
    var base = root.replace("Low", "");
    return (R[base] || base) + (low ? "₋" : "");
}
var NOTE_NAMES = ["C", "C♯", "D", "E♭", "E", "F", "F♯", "G", "A♭", "A", "B♭", "B"];
function midiName(m) { return NOTE_NAMES[mod(m, 12)] + (Math.floor(m / 12) - 1); }

// ================================================================== time signs: readings and beat patterns
// Dotted γοργόν. Chrysanthos (Theoretikon, 1832: the theory book of the New Method of the Three Teachers,
// Gregorios Protopsaltes among them) reads it as 3/4 + 1/4. Neanes, Unicode Technical Note 20 and much
// modern teaching read it as 2/3 + 1/3 (a triplet). Subtractions: [previous, current].
var DOTTED_GORGON = {
    chrysanthos: { GorgonDottedLeft: [0.25, 0.75], GorgonDottedRight: [0.75, 0.25] },
    neanes: { GorgonDottedLeft: [1 / 3, 2 / 3], GorgonDottedRight: [2 / 3, 1 / 3] }
};
function gorgonSubs(kind, reading) {
    var base = String(kind).replace("Secondary", "");
    var r = DOTTED_GORGON[reading || "chrysanthos"];
    if (r && r[base]) return r[base].slice();
    return (T.time.gorgon_subtractions[kind] || []).slice();
}
// The element span whose durations a palette γοργόν changes. Keep this in step with derive()'s
// carrier atom selection, including composite neumes whose sign is anchored on a later atom.
function gorgonCoverage(elements, elementIndex, kind, dopts) {
    if (!elements || elementIndex < 0 || elementIndex >= elements.length) return null;
    var e = elements[elementIndex];
    if (!e || e.elementType !== "Note") return null;
    var nu = NEUME[e.quantitativeNeume];
    if (!nu || !nu.spread || !nu.spread.length) return null;
    var implicit = !kind && IMPLICIT_GORGON[e.quantitativeNeume] !== undefined;
    if (!kind) kind = e.gorgonNeume || (implicit ? "Gorgon_Top" : null);
    if (!kind || (!implicit && !takesDividing(e.quantitativeNeume))) return null;
    if (kind === "Gorgon") kind = "Gorgon_Top";
    var subs = gorgonSubs(kind, (dopts && dopts.dottedGorgon) || "chrysanthos");
    if (!subs.length) return null;
    var impl = IMPLICIT_GORGON[e.quantitativeNeume];
    var argonLike = /^(Argon|Hemiolion|Diargon)/.test(kind);
    var ga = REPLACES_IMPLICIT[e.quantitativeNeume] ? impl : (argonLike ? 0 : (GORGON_ATOM[e.quantitativeNeume] || 0));
    if (ga === undefined) ga = 0;
    var anchor = Math.min(ga, nu.spread.length - 1);
    var d = derive(elements, dopts), noteNo = 0, target = null, rawByNote = {};
    for (var i = 0; i < elements.length; i++) {
        if (elements[i].elementType !== "Note" || !NEUME[elements[i].quantitativeNeume]) continue;
        noteNo++;
        rawByNote[noteNo] = i;
        if (i === elementIndex) target = noteNo;
    }
    if (!target) return null;
    var dn = null;
    for (i = 0; i < d.notes.length; i++) if (d.notes[i].n === target) { dn = d.notes[i]; break; }
    if (!dn || !dn.atomCount) return null;
    var c = dn.atomStart + Math.min(anchor, dn.atomCount - 1) - 1;
    if (c < 0) { subs.shift(); c = 0; }
    var count = Math.min(subs.length, d.atoms.length - c);
    if (count <= 0) return null;
    var firstN = d.atoms[c].n, lastN = d.atoms[c + count - 1].n;
    if (rawByNote[firstN] === undefined || rawByNote[lastN] === undefined) return null;
    return { start: rawByNote[firstN], end: rawByNote[lastN], firstAtom: c, lastAtom: c + count - 1 };
}
// Signs that divide ONE beat among 2–4 notes; member 0 is the note sounding when the beat starts,
// member 1 carries the sign. Dotted τρίγοργα are quintuplets (Unicode TN20) and are left out.
var BEAT_SIGNS = ["Gorgon", "GorgonDottedLeft", "GorgonDottedRight", "Digorgon",
                  "DigorgonDottedLeft1", "DigorgonDottedLeft2", "DigorgonDottedRight", "Trigorgon"];
function beatPatterns(reading) {
    var out = [];
    for (var i = 0; i < BEAT_SIGNS.length; i++) {
        var k = BEAT_SIGNS[i];
        var subs = gorgonSubs(k === "Gorgon" ? "Gorgon_Top" : k, reading);
        out.push({ kind: k, parts: subs.map(function (x) { return 1 - x; }) });
    }
    return out;
}
var TIME_BY_EXTRA = [null, "Klasma", "Dipli", "Tripli", "Tetrapli"];
var SIGN_LABEL = {
    grc: { Gorgon: "γοργόν", GorgonDottedLeft: "γοργὸν·ἀρ.", GorgonDottedRight: "γοργὸν·δεξ.", Digorgon: "δίγοργον",
           DigorgonDottedLeft1: "δίγοργον·κάτ. ἀρ.", DigorgonDottedLeft2: "δίγοργον·ἄνω", DigorgonDottedRight: "δίγοργον·δεξ.",
           Trigorgon: "τρίγοργον", Argon: "ἀργόν", Hemiolion: "δίαργον", Diargon: "τρίαργον",
           Klasma: "κλάσμα", Hapli: "ἁπλῆ", Dipli: "διπλῆ", Tripli: "τριπλῆ", Tetrapli: "τετραπλῆ" },
    en: { Gorgon: "gorgon", GorgonDottedLeft: "gorgon·dot L", GorgonDottedRight: "gorgon·dot R", Digorgon: "digorgon",
          DigorgonDottedLeft1: "digorgon·dot low L", DigorgonDottedLeft2: "digorgon·dot up", DigorgonDottedRight: "digorgon·dot R",
          Trigorgon: "trigorgon", Argon: "argon", Hemiolion: "diargon", Diargon: "triargon",
          Klasma: "klasma", Hapli: "haplē", Dipli: "diplē", Tripli: "triplē", Tetrapli: "tetraplē" }
};
function signLabel(k, l) { if (!k) return ""; var b = String(k).replace(/_(Top|Bottom)$/, ""); var g = langOf(l), t = SIGN_LABEL[g] || Lang.SIGNS[g] || SIGN_LABEL.en; return t[k] || t[b] || k; }

// ================================================================== staff pitches
function alterOfTpc(tpc) { return Math.floor((tpc + 1) / 7) - 2; }
function letterOfTpc(tpc) { return "FCGDAEB".charAt(mod(tpc + 1, 7)); }
function diaOf(midi, tpc) {
    var nat = midi - alterOfTpc(tpc);
    return (Math.floor(nat / 12) - 1) * 7 + "CDEFGAB".indexOf(letterOfTpc(tpc));
}

// single-character neumes by step, in table order (index 0 = default spelling)
var SINGLES = {}, PETASTI_BY_STEP = {};
(function () {
    for (var i = 0; i < T.neumes.quantitative.length; i++) {
        var q = T.neumes.quantitative[i];
        if (q.kind !== "pitch" || q.spread.length !== 1) continue;
        if (isPetasti(q.id)) { if (PETASTI_BY_STEP[q.step] === undefined) PETASTI_BY_STEP[q.step] = q.id; continue; }
        if (q.id === "Kentima") continue;                    // written with the ὀλίγον, not alone
        (SINGLES[q.step] = SINGLES[q.step] || []).push(q.id);
    }
})();
var KENTEMATA_FAMILY = ["Kentemata"];

// ================================================================== staff → Byzantine (input mode 1)
// items: the staff's voice-1 chords and rests, in order:
//   { tick, ticks, rest, midi, tpc, tuning, tieBack, lyric, tenuto, accent }
// o: { division, beatUnit, paMidi, measures: [{ tick, ticks, nominal }], inputEnd, dottedGorgon,
//      petastiFigure, genus, startNote, accidentalMoria,
//      sections: [{ tick, templateId, mode, scale, scaleNote }] — new initial martyriae inside the text, by tick }
// A section's first character is read from its base; the result carries a ModeKey element before it.
// Returns { elements (Neanes model + "_" fields for the palette), groups, warnings, pending }.
// Every element is checked by running derive() on the result: _verified says whether the
// Byzantine text gives back exactly the staff's durations and degrees.
function fromStaff(items, o) {
    var i, k;
    var L = Math.round((o.division || 480) * 4 / (o.beatUnit || 4));
    // 0.0.13.cla: a tempo indication (ἴσον = …) changes the beat from its tick on (o.beatChanges: [{ tick, beatUnit }])
    var BC = (o.beatChanges || []).filter(function (x) { return x && x.tick !== undefined && x.beatUnit; }).sort(function (a, b) { return a.tick - b.tick; });
    function Lat(t) { var u = o.beatUnit || 4; for (var q = 0; q < BC.length; q++) if (BC[q].tick <= t) u = BC[q].beatUnit; return Math.round((o.division || 480) * 4 / u); }
    function segAt(t) { var s0 = null; for (var q = 0; q < BC.length; q++) if (BC[q].tick <= t) s0 = BC[q].tick; return s0; }
    var reading = o.dottedGorgon || "chrysanthos";
    var genus = o.genus || "Diatonic", genus0 = genus;
    var secs = (o.sections || []).filter(function (x) { return x && x.tick !== undefined; }).sort(function (a, b) { return a.tick - b.tick; });
    function secBetween(t1, t2) { for (var q = 0; q < secs.length; q++) if (secs[q].tick > t1 && secs[q].tick <= t2) return true; return false; }
    var paMidi0 = o.paMidi || 62, paTpc0 = paTpcOf(o), paMidi, paDia, popt;
    // each section reads the staff with its own Πα (o.pa: the first section's; sections[].pa: the later ones')
    function usePa(p) {
        paMidi = p ? p.midi : paMidi0;
        var tp = p ? p.tpc : paTpc0;
        paDia = diaOf(paMidi, tp);
        popt = { paMidi: paMidi, paTpc: tp, microtones: true };
    }
    usePa(o.pa || null);
    var existing = o.existing || {};
    var barAt = {};
    if (o.measures) for (i = 0; i < o.measures.length; i++) barAt[o.measures[i].tick] = true;
    var warnings = [];

    // 1. what has been entered: merge ties and consecutive rests
    var src = [], lastRaw = 0;
    for (i = 0; i < items.length; i++) {
        var it = items[i];
        if (o.inputEnd !== undefined && o.inputEnd !== null && it.tick >= o.inputEnd) break;
        var pv = src.length ? src[src.length - 1] : null;
        var contiguous = pv && pv.tick + pv.ticks === it.tick;
        var tieIn = false;
        if (contiguous && it.tieBack && !pv.rest && !it.rest && pv.midi === it.midi) {
            // a tie over a barline is a σύνδεσμος: a new character (ἴσον) starts at the barline. Not so when the score
            // already spells the held note as one character (its neume on the first note, none on the tied one):
            // a long character written from the palette that MuseScore had to tie at the barline stays one character.
            // 0.0.13.2.cla (Mike): a tie to a note with a character of its own is the ὑφέν before that character (inside
            // the bar too). A tie inside the bar typed on the staff (no character on the tied note) is still one long
            // character, as staff notation ties over a beat; over the barline it is the ὑφέν and an ἴσον.
            if ((!barAt[it.tick] && !it.byz) || (pv.byz && !it.byz)) { pv.ticks += it.ticks; pv.srcTicks.push(it.tick); lastRaw = it.ticks; continue; }
            pv.tieOut = true;
            tieIn = true;
        }
        var wantP = !!it.rest && (o.autoFillRests || !!it.byz || !!(o.pauses && o.pauses[it.tick]));
        if (contiguous && it.rest && pv.rest && !it.byz && !!pv.wantP === wantP && !barAt[it.tick] && (pv.ticks + it.ticks <= 4 * Lat(pv.tick) || !wantP) && !(segAt(it.tick) !== segAt(pv.tick))) { pv.ticks += it.ticks; pv.srcTicks.push(it.tick); lastRaw = it.ticks; continue; }
        var exq = existing[it.tick] && existing[it.tick].el ? existing[it.tick].el.quantitativeNeume : null;
        var exf = existing[it.tick] && existing[it.tick].el ? existing[it.tick].el.fthora || null : null;
        src.push({ tick: it.tick, ticks: it.ticks, rest: !!it.rest, midi: it.midi, tpc: it.tpc, tuning: it.tuning || 0,
                   lyric: it.lyric || "", tenuto: !!it.tenuto, accent: !!it.accent, srcTicks: [it.tick],
                   byz: !!it.byz, exNeume: exq, exFthora: exf, tieIn: tieIn, wantP: wantP,
                   exMartF: (existing[it.tick] && existing[it.tick].martyriaAfter && existing[it.tick].martyriaAfter.fthora) || null });
        src[src.length - 1].parts = [src[src.length - 1].srcTicks];
        lastRaw = it.ticks;
    }
    if (o.inputEnd === undefined || o.inputEnd === null) {
        while (src.length && src[src.length - 1].rest) src.pop();     // the empty rest of the staff
    }
    if (!src.length) {                                       // 0.1.4.cla: no characters yet: the tempo indications are kept in the text
        var els0 = [];
        if (o.beatBaseAt !== undefined && o.beatBaseAt !== null) els0.push({ elementType: "Tempo", unit: o.beatUnit || 4, base: true, _staffTick: o.beatBaseAt });
        for (var b0 = 0; b0 < BC.length; b0++) els0.push({ elementType: "Tempo", unit: BC[b0].beatUnit, _staffTick: BC[b0].tick, _free: true });
        return { elements: els0, groups: [], warnings: [], pending: false, L: L };
    }

    // 2. the beat grid comes from MuseScore's measures; a pickup measure is aligned to its end
    var meas = o.measures && o.measures.length ? o.measures : [{ tick: 0, ticks: 1e9, nominal: 1e9 }];
    function measureOf(t) {
        var m = meas[0];
        for (var j = 0; j < meas.length; j++) { if (meas[j].tick <= t) m = meas[j]; else break; }
        return m;
    }
    function grid(t) {
        var m = measureOf(t);
        var origin = m.tick;
        var Lg = Lat(t), sg0 = segAt(t);
        if (m === meas[0] && m.nominal && m.ticks < m.nominal) origin = m.tick + m.ticks - Math.ceil(m.ticks / Lg) * Lg;
        if (sg0 !== null && sg0 > origin) origin = sg0;                      // a tempo indication starts its own beats
        var B = origin + Math.floor((t - origin) / Lg) * Lg;
        var end = Math.min(B + Lg, m.tick + m.ticks);
        for (var qb = 0; qb < BC.length; qb++) if (BC[qb].tick > B && BC[qb].tick < end) end = BC[qb].tick;
        return { B: B, end: end, partial: end - B < Lg && m !== meas[meas.length - 1] };
    }

    // 2b. 0.0.12.6.cla: the rests stay apart from the Byzantine text. A rest is a pause character only where you
    //     wrote one, where a note was deleted, or with "fill the rests" on in Settings; a rest of whole beats from a
    //     beat is otherwise a gap: no character, but its time is kept, so nothing moves. (A rest inside a beat with
    //     notes stays a pause: the γοργόν needs it.)
    for (i = 0; i < src.length; i++) {
        var sg = src[i];
        if (!sg.rest || sg.wantP) continue;
        var gg = grid(sg.tick), mo = measureOf(sg.tick);
        if (gg.B === sg.tick && (sg.ticks % Lat(sg.tick) === 0 || sg.tick + sg.ticks === mo.tick + mo.ticks)) sg.gap = true;
    }

    // 3. the unfinished beat: predict its rest with the last value entered (MuseScore keeps the input
    //    duration until it is changed), so the sign can be placed at once and only its kind can change later
    var last = src[src.length - 1];
    var endTick = last.tick + last.ticks;
    var gEnd = grid(endTick);
    var pending = false;
    if (endTick !== gEnd.B) {
        pending = true;
        var room = gEnd.end - endTick, step = lastRaw > 0 ? lastRaw : room, t0 = endTick;
        while (room > 0) {
            var g = Math.min(step, room);
            src.push({ tick: t0, ticks: g, rest: false, ghost: true, srcTicks: [] });
            t0 += g; room -= g;
        }
    }

    // 4. the πεταστή figure: target, upper neighbour, target. New figures are inferred from a 1:1:2 ratio,
    //    starting on a beat and 1–4 beats long. An existing πεταστή is grouped at any supported written length;
    //    mergeSpelling() keeps that spelling only if deriving it gives back the staff's exact notes and durations.
    //    Otherwise, the three notes typed on the staff are grouped only when their size fits
    //    the setting: "beat" = one beat (♬♬♪), "any" = 1 to 4 beats, "off" = never. Notes written as separate
    //    characters (from the palette, or kept from the score) stay separate characters.
    var petMode = o.petastiRead || (o.petastiFigure === false ? "off" : "beat");
    var maxPetastiBeats = 1;
    for (var te in T.time.time_neume_extra_beats) maxPetastiBeats = Math.max(maxPetastiBeats, 1 + (T.time.time_neume_extra_beats[te] || 0));
    var prov = o.provisional || {};                          // ticks whose character the plugin wrote while the beat was not full (0.0.12.6.cla)
    {
        var out4 = [];
        for (i = 0; i < src.length; i++) {
            var a = src[i], b = src[i + 1], c = src[i + 2];
            if (a && b && c && !a.rest && !b.rest && !c.rest && !a.ghost && !b.ghost && !c.ghost &&
                !a.tieOut && !b.tieIn && !b.tieOut && !c.tieIn && !c.tieOut) {
                var tot = a.ticks + b.ticks + c.ticks;
                var nb = tot / Lat(a.tick);
                var aPet = !!(a.exNeume && isPetasti(a.exNeume) && NEUME[a.exNeume] && NEUME[a.exNeume].spread.length === 1);
                var durationFits = aPet ? (nb > 0 && nb <= maxPetastiBeats + 1e-6)
                                        : (nb === Math.round(nb) && nb >= 1 && nb <= 4 && a.ticks * 4 === tot && b.ticks * 4 === tot && c.ticks * 2 === tot);
                var typed = petMode === "any" || (petMode === "beat" && nb === 1);
                if (durationFits &&
                    diaOf(c.midi, c.tpc) === diaOf(a.midi, a.tpc) && Math.abs(c.midi - a.midi) <= 1 && diaOf(b.midi, b.tpc) === diaOf(a.midi, a.tpc) + 1 &&
                    grid(a.tick).B === a.tick && !b.lyric && !c.lyric && Math.abs((b.midi - a.midi)) <= 2 &&
                    !c.byz && (aPet || (typed && (!a.byz || (prov[a.tick] && (!b.byz || prov[b.tick]))))) && !secBetween(a.tick, c.tick)) {
                    out4.push({ tick: a.tick, ticks: tot, rest: false, midi: c.midi, tpc: c.tpc, tuning: c.tuning, lyric: a.lyric,
                                tenuto: a.tenuto, accent: a.accent, srcTicks: a.srcTicks.concat(b.srcTicks, c.srcTicks),
                                figure: "petasti", neighbour: { midi: b.midi, tpc: b.tpc, tuning: b.tuning },
                                parts: [a.srcTicks, b.srcTicks, c.srcTicks] });
                    i += 2;
                    continue;
                }
            }
            if (a && b && c && typed && a.byz && !prov[a.tick] && !c.byz && !a.rest && !b.rest && !c.rest && !a.ghost && !b.ghost && !c.ghost) {
                var tt = a.ticks + b.ticks + c.ticks;
                if (a.ticks * 4 === tt && b.ticks * 4 === tt && c.ticks * 2 === tt && Math.abs(c.midi - a.midi) <= 1 && b.midi > a.midi && b.midi - a.midi <= 2 && grid(a.tick).B === a.tick)
                    a.petAlt = true;                         // your character stays; the πεταστή is offered (0.0.12.6.cla)
            }
            out4.push(a);
        }
        src = out4;
    }

    // 5. γοργά: one sign for every beat that has notes starting inside it
    var patterns = beatPatterns(reading);
    var inner = {}, beats = [];
    for (k = 0; k < src.length; k++) {
        var gk = grid(src[k].tick);
        if (src[k].tick !== gk.B) {
            if (!inner[gk.B]) { inner[gk.B] = []; beats.push(gk.B); }
            inner[gk.B].push(k);
        }
    }
    var groups = [], subsOf = [], role = [];
    for (k = 0; k < src.length; k++) { subsOf.push(0); role.push(null); }
    for (i = 0; i < beats.length; i++) {
        var B = beats[i], ins = inner[B], gB = grid(B);
        var P = -1;
        for (k = ins[0] - 1; k >= 0; k--) { if (src[k].tick <= B && B < src[k].tick + src[k].ticks) { P = k; break; } }
        var portions = [src[ins[0]].tick - B];
        for (k = 0; k < ins.length; k++) {
            var nextT = (k < ins.length - 1) ? src[ins[k + 1]].tick : B + Lat(B);
            portions.push(Math.min(nextT, B + Lat(B)) - src[ins[k]].tick);
        }
        var grp = { B: B, P: P, carrier: ins[0], members: (P >= 0 ? [P] : []).concat(ins), portions: portions,
                    kind: null, exact: false, provisional: false, note: "" };
        var best = null, bestErr = 1e9;
        for (k = 0; k < patterns.length; k++) {
            var pt = patterns[k];
            if (pt.parts.length !== portions.length) continue;
            var err = 0;
            for (var q = 0; q < portions.length; q++) err = Math.max(err, Math.abs(portions[q] - pt.parts[q] * Lat(B)));
            if (err < bestErr) { bestErr = err; best = pt; }
        }
        if (best) { grp.kind = best.kind; grp.exact = bestErr < 0.5; }
        if (gB.partial) grp.note = M("measureEnds");
        if (!best) grp.note = M("tooMany", portions.length);
        else if (!grp.exact) grp.note = M("noExact", portions.map(function (x) { return fracText(x / Lat(B)); }).join("+"), signLabel(best.kind));
        for (k = 0; k < grp.members.length; k++) if (src[grp.members[k]].ghost) grp.provisional = true;
        if (best) {
            var subs = gorgonSubs(best.kind === "Gorgon" ? "Gorgon_Top" : best.kind, reading);
            if (P < 0) subs.shift();                         // nothing before: the first value is skipped (as in Neanes)
            var mem = P < 0 ? ins : [P].concat(ins);
            for (k = 0; k < mem.length && k < subs.length; k++) subsOf[mem[k]] += subs[k];
        }
        if (P >= 0) role[P] = role[P] || "arsis";
        role[ins[0]] = "carrier";
        for (k = 1; k < ins.length; k++) role[ins[k]] = "member";
        groups.push(grp);
        if (grp.note && !grp.provisional) warnings.push(M("beatAt", B, grp.note));
    }

    // 6. neumes, time signs, accidentals
    var cur = NOTE_VALUE[o.startNote || "Pa"];
    if (cur === undefined) cur = 0;
    var els = [], expect = [];
    var carrierIdx = {};
    var keysBefore = {}, secPtr = 0;                          // k → the new initial martyriae before src[k]
    function keyEl(x) { var e = { elementType: "ModeKey", templateId: x.templateId, mode: x.mode, scale: x.scale, scaleNote: x.scaleNote, _staffTick: x.tick }; if (x.pa) e.pa = x.pa; if (x.userFthora) e.userFthora = x.userFthora; return e; }
    for (i = 0; i < groups.length; i++) carrierIdx[groups[i].carrier] = groups[i];
    // the φθοραί written in the score stay, each on the note it acts on (rules 16 and 93); the state they set
    // decides what each note should sound like, so that no accidental is read where the φθορά explains the pitch
    var fthAt = {}, fthMart = {};
    for (k = 0; k < src.length; k++) {                        // a φθορά on a martyria: from the first note after its character on
        if (!src[k].exMartF) continue;
        var mfEnd = k + (NEUME[src[k].exNeume] ? NEUME[src[k].exNeume].spread.length : 1);
        if (mfEnd < src.length) fthMart[mfEnd] = src[k].exMartF;
    }
    for (k = 0; k < src.length; k++) {
        if (!src[k].exFthora) continue;
        var fti = Math.min(src.length - 1, k + fthoraAtom(src[k].exNeume, src[k].exFthora));
        fthAt[fti] = { name: src[k].exFthora, owner: k };
    }
    var fst = initialState(genus0, o.startNote, o.templateId, o.startFthora);
    var rec = [];                                             // per note: degree, sound and state (for the suggestions)
    for (k = 0; k < src.length; k++) {
        var s = src[k];
        while (secPtr < secs.length && s.tick >= secs[secPtr].tick) {
            (keysBefore[k] = keysBefore[k] || []).push(keyEl(secs[secPtr]));
            genus = secs[secPtr].scale || genus;
            fst = initialState(secs[secPtr].scale || genus, secs[secPtr].scaleNote, secs[secPtr].templateId, secs[secPtr].userFthora);
            usePa(secs[secPtr].pa || null);
            cur = NOTE_VALUE[secs[secPtr].scaleNote || "Pa"];
            if (cur === undefined) cur = 0;
            secPtr++;
        }
        var el = { elementType: "Note", _staff: { tick: s.tick, ticks: s.ticks, srcTicks: s.srcTicks }, _parts: s.parts || [s.srcTicks], _role: role[k], _notes: [] };
        if (s.ghost) el._ghost = true;
        var dB = s.ticks / Lat(s.tick), need = dB + subsOf[k];
        if (s.rest && s.gap) {
            el.quantitativeNeume = "VareiaDotted";
            el._gap = true;
            el._gapBeats = dB;
            expect.push({ v: cur, beats: dB, rest: true });
            el._expect = expect[expect.length - 1];
            rec.push({ rest: true, sec: secPtr });
        } else if (s.rest) {
            var nRest = Math.round(need);
            if (Math.abs(need - nRest) > 1e-6 || nRest < 1) { el._inexact = true; el._notes.push(M("pauseInexact", fracText(need))); nRest = Math.max(1, nRest); }
            if (nRest > 4) { el._notes.push(M("pauseLong")); nRest = 4; }
            el.quantitativeNeume = nRest === 1 ? "VareiaDotted" : "VareiaDotted" + nRest;
            expect.push({ v: cur, beats: dB, rest: true });
            el._expect = expect[expect.length - 1];
            rec.push({ rest: true, sec: secPtr });
        } else {
            var v = s.ghost ? cur : diaOf(s.midi, s.tpc) - paDia, st0 = fst;
            if (fthMart[k] && !fthAt[k]) { var frm2 = applyFthora(fst, fthMart[k], cur); if (frm2.kind) fst = frm2.st; st0 = fst; }
            if (fthAt[k]) {                                   // a φθορά acts on this note
                var fr6 = applyFthora(fst, fthAt[k].name, v);
                if (fr6.kind) fst = fr6.st;
                el.fthora = fthAt[k].owner === k && NEUME[s.exNeume] && NEUME[s.exNeume].spread.length > 1 ? fthAt[k].name : fthoraKey(fthAt[k].name) + (fthoraBelow(fthAt[k].name) && fthAt[k].owner === k ? "_Bottom" : "_Top");
            }
            var stepN = v - cur;
            var neume = null;
            if (s.figure === "petasti") {
                neume = PETASTI_BY_STEP[stepN] || null;
                if (!neume) el._notes.push(M("noPetasti", stepN));
                else el._alts = ["(three notes: " + fracText(dB / 4) + " " + fracText(dB / 4) + " " + fracText(dB / 2) + ", " + signLabel("DigorgonDottedRight") + ")"];
            }
            if (!neume) {
                var cand = (SINGLES[stepN] || []).slice();
                // rule 34: a character with γοργόν is neither preceded nor followed by κεντήματα
                var nearCarrier = carrierIdx[k + 1] || carrierIdx[k - 1] || carrierIdx[k];
                if (nearCarrier) cand = cand.filter(function (x) { return KENTEMATA_FAMILY.indexOf(x) < 0; });
                var cpd = cand.length ? null : compoundFor(stepN);
                if (cpd) { neume = cpd.base; el.compound = cpd.parts; el._notes.push(M("compound", stepN)); }
                else if (!cand.length) { el._notes.push(M("noSingle", stepN)); neume = stepN > 0 ? "Oligon" : (stepN < 0 ? "Apostrophos" : "Ison"); el._inexact = true; }
                else { neume = cand[0]; if (cand.length > 1) el._alts = cand.slice(1); }
            }
            el.quantitativeNeume = s.ghost ? "Ison" : neume;
            var extra = need - 1;
            var X = Math.round(extra);
            if (Math.abs(extra - X) > 1e-6) { el._inexact = true; el._notes.push(M("lengthMisfit", fracText(dB))); }
            if (X > 4) { el._notes.push(M("heldLong")); X = 4; el._inexact = true; }
            if (X < 0) { el._inexact = true; X = 0; }
            if (X > 0 && !s.ghost) el.timeNeume = X === 1 ? klasmaFor(neume) : TIME_BY_EXTRA[X];
            if (X > 0 && s.ghost) el._ghostTime = X;
            // accidental: compare the staff pitch with the degree in the current genus
            if (!s.ghost) {
                var expCents = baseAt(fst, v) * 1200 / 72;
                var actual = (s.midi - paMidi) * 100 + (s.tuning || 0);
                var diffMoria;
                if (s.tuning) diffMoria = (actual - expCents) * 72 / 1200;
                else diffMoria = (Math.round(actual / 100) === Math.round(expCents / 100)) ? 0 : (Math.round(actual / 100) * 100 - expCents) * 72 / 1200;
                if (Math.abs(diffMoria) >= 1) {
                    var mo = Math.max(-8, Math.min(8, Math.round(diffMoria / 2) * 2));
                    if (mo !== 0) el.accidental = mo < 0 ? "Flat_" + (-mo) + "_Right" : "Sharp_" + mo + "_Left";
                    if (Math.abs(diffMoria - mo) >= 1) { el._inexact = true; el._notes.push(M("pitchOff", diffMoria.toFixed(1))); }
                }
                if (s.tenuto) el.vareia = true;
                if (s.accent) el.vocalExpressionNeume = "Psifiston";
                if (s.tieOut) { el._tieOut = true; el.tie = o.tieGlyph || "YfenBelow"; }    // tied over the barline: the ὑφέν (0.0.13.1.cla)
                if (s.lyric) el._lyric = s.lyric;
                if (s.petAlt) { el._petAlt = true; el._alts = (el._alts || []).concat(['Petasti']); }
            }
            rec.push(s.ghost ? { ghost: true, sec: secPtr } :
                     { v: v, st0: st0, st1: fst, sec: secPtr, tick: s.tick, midi: s.midi, fth: !!fthAt[k],
                       actual: (s.midi - paMidi) * 100 + (s.tuning || 0), tuned: !!s.tuning });
            expect.push({ v: v, beats: dB, rest: false, figure: s.figure, midi: s.midi, cents: s.tuning || 0, ghost: !!s.ghost });
            el._expect = expect[expect.length - 1];
            cur = v;
        }
        els.push(el);
    }
    // γοργόν signs on their carriers (after the neumes are known, for rule 50 placement)
    for (i = 0; i < groups.length; i++) {
        var gr = groups[i];
        if (!gr.kind) continue;
        var ce = els[gr.carrier];
        var nx = els[gr.carrier + 1];
        var exC = (ce._staff && existing && existing[ce._staff.tick] && existing[ce._staff.tick].el) ? existing[ce._staff.tick].el : null;
        ce.gorgonNeume = gorgonFor(ce.quantitativeNeume, gr.kind, nx ? { neume: nx.quantitativeNeume, vareia: !!nx.vareia } : null,
                                   { antikenoma: !!(exC && exC.vocalExpressionNeume === "Antikenoma") || ce.vocalExpressionNeume === "Antikenoma" });
        if (gr.provisional) {
            ce._provisional = true;
            for (var gm = 0; gm < gr.members.length; gm++) if (els[gr.members[gm]] && !src[gr.members[gm]].ghost) els[gr.members[gm]]._provBeat = true;
        }
        if (!gr.exact) { ce._inexact = true; ce._notes.push(gr.note); }
        if (isPetasti(ce.quantitativeNeume)) ce._notes.push(M("r51petasti"));
        if (ce.timeNeume === "Dipli" && ce.quantitativeNeume !== "Apostrophos") ce._notes.push(M("r53"));
        if (ce.quantitativeNeume === "Oligon" && ce.vocalExpressionNeume === "Psifiston") ce._notes.push(M("r51psifiston"));
    }

    applyHapli(els);
    // 0.0.13.cla: the tempo indications (ἴσον = …) stand in the text before the character they start on
    var tempoBefore = {}, tempoAfter = [];
    for (var bq = 0; bq < BC.length; bq++) {
        var tEl = { elementType: "Tempo", unit: BC[bq].beatUnit, _staffTick: BC[bq].tick };
        var kq = -1;
        for (var sq = 0; sq < src.length; sq++) if (src[sq].tick >= BC[bq].tick) { kq = sq; break; }
        if (kq < 0 || src[kq].rest || src[kq].ghost || src[kq].tick !== BC[bq].tick) tEl._free = true;   // 0.0.13.1.cla: on a beat of its own
        if (kq < 0) tempoAfter.push(tEl); else (tempoBefore[kq] = tempoBefore[kq] || []).push(tEl);
    }
    function withKeys(list) {
        var out = [];
        if (o.beatBaseAt !== undefined && o.beatBaseAt !== null) out.push({ elementType: "Tempo", unit: o.beatUnit || 4, base: true, _staffTick: o.beatBaseAt });
        for (var q = 0; q < list.length; q++) { if (keysBefore[q]) out = out.concat(keysBefore[q]); if (tempoBefore[q]) out = out.concat(tempoBefore[q]); out.push(list[q]); }
        for (var r = secPtr; r < secs.length; r++) out.push(keyEl(secs[r]));      // after the last note: still shown
        return out.concat(tempoAfter);
    }

    // ἕλξις of Ζω. Where the line pulls Ζω down:
    //  - a written ὕφεσις of that size is implied, so it is left out;
    //  - a natural Ζω is read as plain Ζω and the staff follows the line (the note is lowered), unless the plugin
    //    had lowered it before and you put it back (o.zoAuto: tick → the pitch the plugin wrote): then it stays
    //    natural and is marked, as a natural Ζω there cannot be written without a sign.
    // Where the line no longer pulls a Ζω that the plugin had lowered, it goes back up (plain Ζω, natural).
    var mk = { elementType: "ModeKey", scale: genus0, scaleNote: o.startNote || "Pa", templateId: o.templateId };
    if (o.pa) mk.pa = o.pa;
    var dopt = { dottedGorgon: reading, accidentalMoria: o.accidentalMoria, zoAttraction: o.zoAttraction, paMidi: paMidi0, paTpc: paTpc0 };
    var accMoria = o.accidentalMoria || T.settings_defaults.accidentals.moria_per_sign_default;
    // The same for the ἕλξις of Πα in the soft chromatic.
    var zopt = zoOptions(dopt), zoAuto = o.zoAuto || {};
    {
        var dz = derive([mk].concat(withKeys(els)), dopt);
        for (k = 0; k < els.length; k++) {
            if (els[k]._ghost || src[k].rest) continue;
            var zat = dz.atoms.filter(function (x) { return x.n === k + 1; });
            var zl = zat[zat.length - 1];
            if (!zl) continue;
            var ztk = els[k]._staff.tick, zmine = zoAuto[ztk];
            var zctx = zl.zoContext !== undefined ? zl.zoContext : (zl.paContext !== undefined ? zl.paContext : (zl.keContext !== undefined ? zl.keContext : zl.elContext));
            var isPa = zl.zoContext === undefined && zl.paContext !== undefined;
            var isKe = zl.zoContext === undefined && zl.paContext === undefined && zl.keContext !== undefined;
            var isEl = zl.zoContext === undefined && zl.paContext === undefined && zl.keContext === undefined && zl.elContext !== undefined;
            if (zctx !== undefined) {
                if (els[k].accidental && accMoria[els[k].accidental] === zctx) { els[k]._zoImplied = els[k].accidental; delete els[k].accidental; }
                else if (!els[k].accidental) {
                    if (zmine !== undefined && zmine !== src[k].midi) {
                        els[k].ignoreAttractions = true;
                        els[k]._inexact = true;
                        els[k]._notes.push(isEl ? M("elNatural", greekNote(noteName(mod(zl.vv, 7))), zctx) : M(isPa ? "paNatural" : (isKe ? "keNatural" : "zoNatural"), -zctx));
                    } else {
                        var pz = pitchFromMoria(zl.v, zl.base + zctx, paOpts(zl, { paMidi: paMidi0, paTpc: paTpc0, microtones: true }));
                        els[k]._zoRespell = true;
                        expect[k].midi = pz.midi; expect[k].cents = pz.cents;
                    }
                }
            } else if (els[k].accidental && zmine !== undefined && zmine === src[k].midi &&
                       ((zopt && zl.genus === "Diatonic" && mod(zl.vv, 7) === 5 && accMoria[els[k].accidental] === zopt.moria) ||
                        (zl.genus === "SoftChromatic" && mod(zl.vv, 7) === 0 && accMoria[els[k].accidental] === PA_ATTRACTION))) {
                var pn = pitchFromMoria(zl.v, zl.base, paOpts(zl, { paMidi: paMidi0, paTpc: paTpc0, microtones: true }));
                els[k]._zoStale = els[k].accidental;
                delete els[k].accidental;
                expect[k].midi = pn.midi; expect[k].cents = pn.cents;
            }
        }
    }

    // 7. verification: the Byzantine text must give back the staff
    var d = derive([mk].concat(withKeys(els)), dopt);
    var ok = 0, real = 0;
    for (k = 0; k < els.length; k++) {
        var at = d.atoms.filter(function (x) { return x.n === k + 1; });
        var sum = 0;
        for (q = 0; q < at.length; q++) sum += at[q].beats;
        var lastAt = at[at.length - 1];
        var good = Math.abs(sum - expect[k].beats) < 1e-6 && lastAt && (expect[k].rest || lastAt.v === expect[k].v);
        if (els[k]._ghost) continue;
        real++;
        if (good) ok++;
        els[k]._verified = !!good;
        if (!good && !els[k]._provisional) els[k]._notes.push(M("readsBack", fracText(sum)));
    }
    var suggestions = o.suggest ? suggestFthorai(rec, zopt, typeof o.suggest === "object" ? o.suggest : {}) : [];
    return { elements: withKeys(els), groups: groups, warnings: warnings, pending: pending, L: L, verified: ok, real: real, suggestions: suggestions };
}

// ---- φθοραί suggested from the staff: where a passage needs accidentals that one φθορά would make unnecessary.
// A note fits a state when the staff gives the sound of its degree there, read as fromStaff reads it (by the
// semitone when the note is not tuned); a Ζω lowered by its ἕλξις (diatonic) or a Πα lowered by its ἕλξις
// (soft chromatic) fits too.
function staffFits(st, v, r, zopt) {
    var exp = baseAt(st, v) * 1200 / 72, d;
    if (r.tuned) d = (r.actual - exp) * 72 / 1200;
    else d = Math.round(r.actual / 100) === Math.round(exp / 100) ? 0 : (Math.round(r.actual / 100) * 100 - exp) * 72 / 1200;
    if (Math.abs(d) < 1) return true;
    var vv = v + st.shift;
    if (zopt && genusAt(st, vv) === "Diatonic" && !altOf(st, vv) && mod(vv, 7) === 5 && Math.abs(d - zopt.moria) < 1) return true;
    if (genusAt(st, vv) === "SoftChromatic" && mod(vv, 7) === 0 && Math.abs(d - PA_ATTRACTION) < 1) return true;
    return false;
}
// rec: one entry per character (fromStaff step 6). At the first note that does not fit, every φθορά is tried on it
// and on up to three notes before it (the pivot of a transposition comes before the first changed note); a φθορά
// is suggested when, from it on, it explains at least two more notes than the reading without it. The passage
// ends where it explains the most; the search goes on after it. One suggestion per passage.
// so: { skip: { sig: true } (passages not to suggest again), max (how many to find), budget (notes compared) }
//   → [{ p, k, end, tick (of the note that takes the φθορά), firstTick (of the first note that does not fit),
//        key (with _Top), name, kind, gain, provisional, sig }]
var FTHORA_KIND_RANK = { genus: 0, alteration: 1, transposition: 2 };
// a note that drifts visibly from the active ἦχος: further than the staff's tuning allows (12-EDO: 3 moria,
// 24-EDO: 2, 72-EDO: 1; you, 6 Dec 2026). Only from such a note on is a φθορά suggested.
function staffDrifts(st, v, r, zopt) {
    if (staffFits(st, v, r, zopt)) return false;
    var exp = baseAt(st, v) * 1200 / 72, d = (r.actual - exp) * 72 / 1200;
    var tol = !r.tuned ? 3 : (Math.abs(r.actual / 50 - Math.round(r.actual / 50)) < 0.02 ? 2 : 1);
    return Math.abs(d) > tol + 1e-6;
}
function suggestFthorai(rec, zopt, so) {
    so = so || {};
    var out = [], k, j, skip = so.skip || {}, max = so.max || 1e9, budget = so.budget || 400000;
    function real(r) { return r && !r.rest && !r.ghost; }
    for (k = 0; k < rec.length; k++) {
        var r = rec[k];
        if (!real(r) || !staffDrifts(r.st1, r.v, r, zopt) || r.fth) continue;
        var best = null, cands = [];
        for (var p = k, back = 0; p >= 0 && back <= 4; p--) {
            var rp = rec[p];
            if (!rp || rp.sec !== r.sec) break;
            if (!real(rp)) continue;
            if (rp.fth) break;                                   // a φθορά written there already sets the state
            back++;
            for (var f = 0; f < FTHORA_ORDER.length; f++) {
                var key = FTHORA_ORDER[f], ap = applyFthora(rp.st0, key, rp.v);
                if (ap.kind !== "genus" && ap.kind !== "alteration") continue;     // only where the sign belongs (SYSTEMS)
                var cum = 0, bestCum = 0, end = p;
                for (j = p; j < rec.length && j < p + 64; j++) {
                    var rj = rec[j];
                    if (!rj || rj.sec !== rp.sec || (j > p && rj.fth)) break;
                    if (!real(rj)) continue;
                    if (--budget < 0) return out;                // a long text that fits nowhere: no more searching
                    cum += (staffFits(rj.st1, rj.v, rj, zopt) ? 0 : 1) - (staffFits(ap.st, rj.v, rj, zopt) ? 0 : 1);
                    if (cum > bestCum) { bestCum = cum; end = j; }
                    if (cum <= bestCum - 2) break;               // two notes it no longer explains: the passage is over
                }
                if (bestCum < 1 || end < k) continue;
                var vv = rp.v + rp.st0.shift, F = FTHORAI[key];
                var c = { p: p, k: k, end: end, tick: rp.tick, firstTick: r.tick, endTick: rec[end].tick, key: key + "_Top", name: key, kind: ap.kind, gain: bestCum,
                          provisional: !!F.provisional, sig: r.tick + ":" + r.midi,
                          rank: [-bestCum, FTHORA_KIND_RANK[ap.kind], (F.letter && key !== "SoftChromaticThi" && key !== "SoftChromaticPa") ? 1 : 0, F.note !== undefined && mod(vv, 7) === mod(F.note, 7) ? 0 : 1,
                                 F.provisional ? 1 : 0, F.note !== undefined ? Math.abs(Math.round((vv - F.note) / 7)) : 0, k - p] };
                cands.push(c);
                if (bestCum >= 2 && (!best || better(c.rank, best.rank))) best = c;
            }
        }
        if (best) {
            // every φθορά that explains this passage: the equal ones first, then the weaker (one per note and φθορά)
            cands.sort(function (a, b) { return better(a.rank, b.rank) ? -1 : (better(b.rank, a.rank) ? 1 : 0); });
            var seen = {}, alts = [];
            for (var ci = 0; ci < cands.length && alts.length < 10; ci++) {
                var cc = cands[ci], ck = cc.p + "|" + cc.name;
                if (seen[ck] || cc.end < best.k) continue;
                seen[ck] = true;
                alts.push({ p: cc.p, tick: cc.tick, key: cc.key, name: cc.name, kind: cc.kind, gain: cc.gain, endTick: cc.endTick, weaker: cc.gain < best.gain });
            }
            best.alts = alts;
            delete best.rank;
            k = best.end;
            if (skip[best.sig]) continue;                        // declined: not again
            out.push(best);
            if (out.length >= max) break;
        }
    }
    return out;
    function better(a, b) { for (var q = 0; q < a.length; q++) { if (a[q] !== b[q]) return a[q] < b[q]; } return false; }
}

function fracText(x) {
    var den = [1, 2, 3, 4, 6, 8, 12, 16];
    for (var i = 0; i < den.length; i++) {
        var n = x * den[i];
        if (Math.abs(n - Math.round(n)) < 1e-6) return den[i] === 1 ? String(Math.round(n)) : Math.round(n) + "/" + den[i];
    }
    return x.toFixed(3);
}

// ================================================================== writing plan (Byzantine → staff)
// MuseScore's cursor only takes plain or dotted values; anything else is written as a shorter value
// and then lengthened through the chord's duration, which makes MuseScore add the tie itself.
// Beats split into thirds are written as triplets (addTuplet).
function validDur(t, division) {
    for (var k = 0; k <= 7; k++) {
        var base = division * 4 / Math.pow(2, k);
        if (base !== Math.round(base)) break;
        if (t === base) return { n: 1, d: Math.pow(2, k) };
        if (t === base * 1.5) return { n: 3, d: Math.pow(2, k + 1) };
        if (t === base * 1.75) return { n: 7, d: Math.pow(2, k + 2) };
    }
    return null;
}
function largestValid(t, division) {
    for (var x = t; x > 0; x--) { var v = validDur(x, division); if (v) return { ticks: x, n: v.n, d: v.d }; }
    return null;
}
function reduceFrac(n, d) { var g = gcd(n, d); return { n: n / g, d: d / g }; }

// lin: renderLinear() result; o: { division, beatUnit, barTicks: [ticks from the start of the text where a measure starts] }
// Returns ops to write in order, and spans[i] = [start, end) in ticks where event i ends up.
// A σύνδεσμος that is a tie (tieWanted) over a barline, to the same pitch, is written as one long note:
// MuseScore splits it at the barline and ties it, and the next character's neume goes on the tied note.
// A beat cut into thirds becomes a triplet at once; if its group is not complete yet (a δίγοργον
// still waiting for its third note), the empty place stays a triplet rest. Lengths that are
// neither binary nor in a whole triplet are approximated to 1/64 and reported, never sent to
// MuseScore as an impossible duration.
function writePlan(lin, o) {
    var division = o.division || 480;
    var L = Math.round(division * 4 / (o.beatUnit || 4));
    var grain = division / 16;                    // 1/64 note: the finest binary value used here
    var ops = [], problems = [], spans = [], pos = 0, i, j;
    var ev = [];
    // 0.0.13.cla: a tempo indication changes the beat from its character on (o.unitByN: note number → beat unit); the
    // beats of a new tempo are counted from where it starts
    var curL = L, segS = 0, lastU = o.beatUnit || 4;
    for (i = 0; i < lin.events.length; i++) {
        var uN = (o.unitByN && o.unitByN[lin.events[i].n] !== undefined) ? o.unitByN[lin.events[i].n] : (o.beatUnit || 4);
        if (uN !== lastU) { lastU = uN; curL = Math.round(division * 4 / uN); segS = pos; }
        var t = lin.events[i].beats * curL;
        var tr = Math.round(t);
        if (Math.abs(t - tr) > 1e-6) problems.push(M("notWhole", i + 1, lin.events[i].beats));
        ev.push({ i: i, start: pos, ticks: tr, e: lin.events[i], L: curL, seg: segS });
        pos += tr;
    }
    function onThird(t, Lx, sx) { var r = t - sx, third = Lx / 3, quarter = Lx / 4; return r % Lx !== 0 && Math.abs(r % third) < 1e-6 && Math.abs(r % quarter) > 1e-6; }
    function winAt(x) { return x.seg + Math.floor((x.start - x.seg) / x.L) * x.L; }
    function q(t) { return Math.round(t / grain) * grain; }
    function tripletAt(i0) {
        var Lx = ev[i0].L, sx = ev[i0].seg, W0 = winAt(ev[i0]);
        for (var j0 = i0; j0 < ev.length && ev[j0].start < W0 + Lx && ev[j0].seg === sx; j0++) if (onThird(ev[j0].start, Lx, sx) || onThird(ev[j0].start + ev[j0].ticks, Lx, sx)) return true;
        return false;
    }
    var bars = {}, tiedAfter = {};
    if (o.barTicks) for (i = 0; i < o.barTicks.length; i++) bars[o.barTicks[i]] = true;
    // 0.0.13.2.cla (Mike): the ὑφέν joins two characters, each keeps its own note: no long note any more; the
    // plugin ties the two notes afterwards (tieAt). tiesOn stays for what it checks, but joins nothing.
    var tieAt = [];
    function tiesOn(a, b) { return false; }
    function hyphenTie(a, b) {
        return a.e.tieWanted && a.e.tieToNext && b && b.e.pitch && a.e.pitch && a.start + a.ticks === b.start &&
               a.e.pitch.midi === b.e.pitch.midi && Math.abs((a.e.pitch.cents || 0) - (b.e.pitch.cents || 0)) < 0.01;
    }
    i = 0;
    while (i < ev.length) {
        var Lw = ev[i].L, W = winAt(ev[i]);
        var inW = [];
        for (j = i; j < ev.length && ev[j].start < W + Lw && ev[j].seg === ev[i].seg; j++) inW.push(ev[j]);
        var isTriplet = tripletAt(i);
        if (isTriplet && Lw / 3 === Math.round(Lw / 3)) {
            var lastEnd = inW[inW.length - 1].start + inW[inW.length - 1].ticks;
            var fits = inW[0].start === W && lastEnd <= W + Lw;
            var notes = [];
            for (j = 0; j < inW.length && fits; j++) {
                var nom = validDur(inW[j].ticks * 3 / 2, division);
                if (!nom) fits = false;
                notes.push({ ev: inW[j], nominal: nom });
            }
            if (fits && lastEnd < W + Lw) {
                var nomR = validDur((W + Lw - lastEnd) * 3 / 2, division);
                if (nomR) notes.push({ ev: null, nominal: nomR, rest: true }); else fits = false;
            }
            if (fits) {
                ops.push({ type: "tuplet", tick: W, ticks: Lw, ratio: { n: 3, d: 2 }, total: reduceFrac(Lw, division * 4), notes: notes });
                for (j = 0; j < inW.length; j++) spans[inW[j].i] = [inW[j].start, inW[j].start + inW[j].ticks];
                i += inW.length;
                continue;
            }
            problems.push(M("notTriplet", W));
        }
        var e = ev[i];
        var s0 = q(e.start), s1 = q(e.start + e.ticks);
        if (s0 !== e.start || s1 !== e.start + e.ticks) problems.push(M("approx", e.i + 1));
        if (s1 <= s0) { spans[e.i] = [s0, s0]; i++; continue; }
        spans[e.i] = [s0, s1];
        var used = 1;
        if (s0 === e.start && s1 === e.start + e.ticks) {
            while (i + used < ev.length && tiesOn(ev[i + used - 1], ev[i + used])) {
                var nx = ev[i + used];
                tiedAfter[ev[i + used - 1].i] = true;
                spans[nx.i] = [nx.start, nx.start + nx.ticks];
                s1 = nx.start + nx.ticks;
                used++;
            }
        }
        var len = s1 - s0;
        var v = validDur(len, division);
        var first = v ? { ticks: len, n: v.n, d: v.d } : largestValid(len, division);
        ops.push({ type: e.e.pitch ? "note" : "rest", tick: s0, ticks: len, ev: e,
                   first: first, full: v ? null : reduceFrac(len, division * 4), tied: used > 1 });
        i += used;
    }
    for (i = 0; i + 1 < ev.length; i++) if (hyphenTie(ev[i], ev[i + 1])) tieAt.push(ev[i].i);
    return { ops: ops, problems: problems, spans: spans, totalTicks: pos, L: L, tiedAfter: tiedAfter, tieAt: tieAt };
}

// ================================================================== how a pitch is shown on the staff
// style "wyschnegradsky": exact 72-EDO accidentals (twelfth-tones = moria); "gould": arrows; "none": tuning only.
// MuseScore adds a microtonal accidental's own cent offset to the note's tuning, so tuning = wanted - offset.
var WYSCH = [null, "ONE", "TWO", "THREE", "FOUR", "FIVE", null, "SEVEN", "EIGHT", "NINE", "TEN", "ELEVEN"];
var WYSCH_CENTS = [0, 17, 33, 50, 67, 83, 0, 117, 133, 150, 167, 183];   // as stored in MuseScore 4.7
function displayPitch(p, style) {
    var natMidi = p.midi - p.accidental, natTpc = p.tpc - 7 * p.accidental;
    var total = p.accidental * 100 + p.cents;                  // cents above the natural letter
    if (style === "wyschnegradsky") {
        var k = Math.round(total * 6 / 100);
        var rest = total - k * 100 / 6;
        if (k === 0 || Math.abs(k) === 6 || Math.abs(k) === 12) {
            var a = Math.round(k / 6);
            return { midi: natMidi + a, tpc: natTpc + 7 * a, acc: null, accCents: 0, tuning: total - a * 100 };
        }
        if (Math.abs(k) < 12) {
            var name = WYSCH[Math.abs(k)] + "_TWELFTH_" + (k < 0 ? "FLAT" : "SHARP");
            var ac = (k < 0 ? -1 : 1) * WYSCH_CENTS[Math.abs(k)];
            return { midi: natMidi, tpc: natTpc, acc: name, accCents: ac, tuning: total - ac };
        }
    }
    if (style === "gould" && p.cents !== 0 && Math.abs(p.accidental) <= 1) {
        var down = p.cents < 0;
        var G = { "-1": down ? ["FLAT_ARROW_DOWN", -150] : ["FLAT_ARROW_UP", -50],
                  "0": down ? ["NATURAL_ARROW_DOWN", -50] : ["NATURAL_ARROW_UP", 50],
                  "1": down ? ["SHARP_ARROW_DOWN", 50] : ["SHARP_ARROW_UP", 150] }[String(p.accidental)];
        return { midi: natMidi, tpc: natTpc, acc: G[0], accCents: G[1], tuning: total - G[1] };
    }
    return { midi: p.midi, tpc: p.tpc, acc: null, accCents: 0, tuning: p.cents };
}

// cents that MuseScore 4.7 adds for the microtonal accidentals this plugin writes (to read them back)
var ACC_CENTS = {
    NATURAL_ARROW_DOWN: -50, NATURAL_ARROW_UP: 50, FLAT_ARROW_UP: -50, FLAT_ARROW_DOWN: -150,
    SHARP_ARROW_DOWN: 50, SHARP_ARROW_UP: 150
};
(function () {
    for (var k = 1; k < 12; k++) {
        if (!WYSCH[k]) continue;
        ACC_CENTS[WYSCH[k] + "_TWELFTH_FLAT"] = -WYSCH_CENTS[k];
        ACC_CENTS[WYSCH[k] + "_TWELFTH_SHARP"] = WYSCH_CENTS[k];
    }
})();

// Light orthography checks that concern the time signs (the full checker comes later). Red underline only.
function quickChecks(els) {
    var out = [], idx = [], i;
    for (i = 0; i < els.length; i++) { out.push([]); if (els[i].elementType === "Note" && !els[i]._ghost) idx.push(i); }
    for (var j = 0; j < idx.length; j++) {
        var e = els[idx[j]];
        if ((e.timeNeume === "Klasma_Top" || e.timeNeume === "Klasma_Bottom") &&
            extraOneSign(e, j > 0 ? els[idx[j - 1]] : null, j < idx.length - 1 ? els[idx[j + 1]] : null) === "Hapli")
            out[idx[j]].push(M("r4546"));
        if (e.vocalExpressionNeume === "Antikenoma" && j > 0 && els[idx[j - 1]].vocalExpressionNeume === "Antikenoma")
            out[idx[j]].push(M("r8"));
        if (!e.gorgonNeume) continue;
        var q = e.quantitativeNeume;
        if (isPetasti(q)) out[idx[j]].push(M("r51petasti"));
        if (q === "Oligon" && /^Psifiston/.test(e.vocalExpressionNeume || "")) out[idx[j]].push(M("r51psifiston"));
        if (e.timeNeume === "Dipli" && q !== "Apostrophos") out[idx[j]].push(M("r53"));
        var pv = j > 0 ? els[idx[j - 1]] : null, nx = j < idx.length - 1 ? els[idx[j + 1]] : null;
        if ((pv && KENTEMATA_FAMILY.indexOf(pv.quantitativeNeume) >= 0) || (nx && KENTEMATA_FAMILY.indexOf(nx.quantitativeNeume) >= 0))
            out[idx[j]].push(M("r34"));
    }
    return out;
}

// Byzantine-first writing: how many notes the last γοργόν-family sign still expects after its carrier
function missingMembers(els, reading) {
    var last = -1, i;
    for (i = els.length - 1; i >= 0; i--) if (els[i].elementType === "Note" && els[i].gorgonNeume) { last = i; break; }
    if (last < 0) return { count: 0 };
    var subs = gorgonSubs(els[last].gorgonNeume, reading);
    var needed = subs.length - 2;
    if (needed <= 0 || subs[subs.length - 1] < 0) return { count: 0 };     // ἀργόν family lengthens instead
    var after = 0;
    for (i = last + 1; i < els.length; i++) if (els[i].elementType === "Note") after++;
    return { count: Math.max(0, needed - after), kind: els[last].gorgonNeume, carrier: last };
}

// strip what only the palette needs (placeholders, provisional flags) before writing a layer
function cleanForWrite(els) {
    var out = [];
    for (var i = 0; i < els.length; i++) {
        if (els[i]._ghost) continue;
        var c = {};
        for (var k in els[i]) if (k.charAt(0) !== "_") c[k] = els[i][k];
        out.push(c);
    }
    return out;
}
function westernName(p) {
    var c = Math.round(p.cents);
    return (typeof p.tpc === "number" ? spelledName(p.midi, p.tpc) : midiName(p.midi)) + (c ? (c > 0 ? " +" : " −") + Math.abs(c) + "¢" : "");
}
function accLabel(a, l) {
    var key = String(a || "").replace(/(Secondary|Tertiary)$/, "");
    for (var i = 0; i < ACCIDENTAL_MARKS.length; i++) if (ACCIDENTAL_MARKS[i].key === key) return markLabel(ACCIDENTAL_MARKS[i], l);
    return a || "";
}

// characters left with no time of their own (γοργόν signs around them take more than they have)
function timeProblems(d) {
    var bad = {};
    for (var i = 0; i < d.atoms.length; i++) {
        if (d.atoms[i].beats <= 1e-9) bad[d.atoms[i].n] = M("noTimeLeft", fracText(d.atoms[i].beats));
    }
    return bad;
}

// ================================================================== neume glyphs (Neanes font)
// One string per character: the base glyph followed by its marks; the font's own mark positioning
// (GPOS mark/mkmk) puts κλάσμα, γοργόν, ψηφιστόν, accidentals in place. Βαρεῖα stands before the neume.
function glyphOf(enumName, val) {
    var t = Glyphs.G[enumName];
    return (t && val !== undefined && val !== null && t[val] !== undefined) ? String.fromCharCode(t[val]) : "";
}
// characters stacked one above the other (experimental; 0.0.13.2.cla, before joined by a ὑφέν): the parts' steps add to the first character's
function compoundStep(e) {
    var s = 0;
    if (e && e.compound) for (var i = 0; i < e.compound.length; i++) { var q = NEUME[e.compound[i]]; if (q) s += q.step; }
    return s;
}
var SINGLE_MAX = null, SINGLE_MIN = null;
function compoundFor(step) {
    if (SINGLE_MAX === null) { SINGLE_MAX = 0; SINGLE_MIN = 0; for (var k in SINGLES) { var n = parseInt(k); if (n > SINGLE_MAX) SINGLE_MAX = n; if (n < SINGLE_MIN) SINGLE_MIN = n; } }
    if (step <= SINGLE_MAX && step >= SINGLE_MIN) return null;
    var big = step > 0 ? SINGLE_MAX : SINGLE_MIN, rest = step, list = [];
    while ((step > 0 && rest > SINGLE_MAX) || (step < 0 && rest < SINGLE_MIN)) { list.push(SINGLES[big][0]); rest -= big; }
    if (rest === 1 && NEUME.Kentemata) list.push("Kentemata");                 // κεντήματα: no second ὀλίγον
    else if (rest !== 0) list.push(SINGLES[rest][0]);
    return { base: list[0], parts: list.slice(1) };
}
function compoundName(e, l) {
    var out = name(e.quantitativeNeume, l);
    if (e.compound) for (var i = 0; i < e.compound.length; i++) out += " / " + name(e.compound[i], l);      // 0.0.13.2.cla: stacked (the ‿ is the ὑφέν, the tie)
    return out;
}
// 0.0.12.7.cla: no longer used for writing. The font's "_TopSecondary" φθοραί have no anchor on these characters (they are
// meant for the second part of a compound character), so MuseScore drew them at the right edge, high above the character
// (Mike's screenshot of 11 Dec 2026). A φθορά is written with its "_Top" glyph, which the font anchors on its character.
// The table stays for reading older scores (a raised φθορά reads as the same φθορά above).
var FTHORA_LIFT = {
    Ison: ["Dipli", "Hapli", "Klasma_Top", "Koronis", "Tetrapli", "Tripli", "Argon", "Diargon", "Digorgon", "DigorgonDottedLeft1", "DigorgonDottedLeft2", "GorgonDottedLeft", "GorgonDottedRight", "Gorgon_Top", "Hemiolion"],
    Oligon: ["Klasma_Top", "Koronis", "Argon", "Diargon", "Digorgon", "DigorgonDottedLeft1", "DigorgonDottedLeft2", "GorgonDottedLeft", "GorgonDottedRight", "Gorgon_Top", "Hemiolion"],
    OligonPlusKentimaBelow: ["Klasma_Top", "Koronis", "Argon", "Diargon", "Digorgon", "DigorgonDottedLeft1", "DigorgonDottedLeft2", "GorgonDottedLeft", "GorgonDottedRight", "Gorgon_Top", "Hemiolion"],
    Apostrophos: ["Klasma_Top"],
    Elaphron: ["Klasma_Top", "Koronis", "Argon", "Diargon", "GorgonDottedLeft", "GorgonDottedRight", "Gorgon_Top", "Hemiolion"],
    ElaphronPlusApostrophos: ["Klasma_Top", "Koronis", "Argon", "Diargon", "GorgonDottedLeft", "GorgonDottedRight", "Gorgon_Top", "Hemiolion"],
    OligonPlusKentima: ["Klasma_Top", "Koronis", "Argon", "Diargon", "Digorgon", "DigorgonDottedLeft1", "DigorgonDottedLeft2", "DigorgonDottedRight", "GorgonDottedLeft", "GorgonDottedRight", "Gorgon_Top", "Hemiolion", "Trigorgon", "TrigorgonDottedLeft1", "TrigorgonDottedLeft2", "TrigorgonDottedRight"]
};
function fthoraShown(e) {
    var f = String(e.fthora || "");
    // a raised one from an older version is written above, on its character
    if (/_Top(Secondary|Tertiary)$/.test(f) && NEUME[e.quantitativeNeume] && NEUME[e.quantitativeNeume].spread.length <= 1) return fthoraKey(f) + "_Top";
    return f;
}
function neumeText(e) {
    if (!e) return "";
    if (e.elementType === "Note") {
        var base = glyphOf("QuantitativeNeume", e.quantitativeNeume);
        if (!base) return "";
        var s = e.vareia ? glyphOf("VocalExpressionNeume", "Vareia") : "";
        s += base;
        // 0.0.12.7.cla: the time signs below the character first, then those above it (the κορωνίς last, it is the
        // highest); the φθορά right after them, so that the font (Neanes BN) sets it on top of the last one; the soft
        // chromatic letter right after the φθορά, which sets it on top of the φθορά
        var below = "", above = "";
        if (e.timeNeume) { if (/^Klasma_Top$/.test(e.timeNeume)) above += glyphOf("TimeNeume", e.timeNeume); else below += glyphOf("TimeNeume", e.timeNeume); }
        if (e.gorgonNeume && takesDividing(e.quantitativeNeume)) { if (e.gorgonNeume === "Gorgon_Bottom") below += glyphOf("GorgonNeume", e.gorgonNeume); else above += glyphOf("GorgonNeume", e.gorgonNeume); }
        if (e.koronis) above += glyphOf("TimeNeume", "Koronis");
        // 0.1.3.cla (Mike): on a leap stacked over more than two octaves, a time sign below goes on the lowest part and one
        // above on the highest: the signs on the character itself are written before the stack, the others after it
        // (Neanes BN sets a sign written after a stacked part on that part)
        if (e.compound && e.compound.length) {
            var cUp = (NEUME[e.quantitativeNeume] || { step: 1 }).step >= 0, stk = "";
            for (var ci = 0; ci < e.compound.length; ci++) stk += stackGlyph(e.compound[ci], cUp);
            s += cUp ? below + stk + above : above + stk + below;
        } else s += below + above;
        if (e.fthora) s += glyphOf("Fthora", fthoraGlyphName(fthoraShown(e))) + fthoraLetterMark(e.fthora);
        // 0.0.12.7.cla: the φθορά of the other note, in the font's second place (its "Secondary" glyph), with its letter
        if (e.fthora2 && hasSecondFthora(e.quantitativeNeume)) s += glyphOf("Fthora", fthoraGlyphName(fthoraKey(e.fthora2) + (secondBelow(e.quantitativeNeume) ? "_Bottom" : "_TopSecondary"))) + fthoraLetterMark(e.fthora2);
        if (e.accidental) s += glyphOf("Accidental", e.accidental);
        if (e.vocalExpressionNeume && e.vocalExpressionNeume !== "Vareia") s += glyphOf("VocalExpressionNeume", e.vocalExpressionNeume);
        // 0.0.13.3.cla: the signs that sit on the character (marks) come before anything that takes room in the line,
        // so that the font sets them on the character and not on a barline or a cross written after it
        if (e.isonLetter) s += glyphOf("Ison", e.isonLetter);              // 0.0.13.1.cla: the letters of the tab Tones
        if (e.noteLetter && PARALLAGI_LETTERS.indexOf(e.noteLetter) >= 0) s += String.fromCharCode(PAR_CP + PARALLAGI_LETTERS.indexOf(e.noteLetter));   // 0.0.13.3.cla: above, a little to the left
        if (e.tie) s += glyphOf("Tie", e.tie);                            // 0.0.13.1.cla: the ὑφέν
        if (e.ornLetter) s += glyphOf("Letter", e.ornLetter);              // (older versions; no longer in the palette)
        if (e.cross) s += glyphOf("QuantitativeNeume", "Cross");          // 0.0.13.1.cla: the σταυρός after the character
        if (e.measureBarRight) s += glyphOf("MeasureBar", e.measureBarRight);
        if (e.beatCount) s += beatCountText(e.beatCount);                // 0.0.13.3.cla: right after the barline, in the line
        return s;
    }
    return "";
}
function martyriaText(note, root) { return glyphOf("Note", note) + glyphOf("RootSign", root); }

// the initial martyria of a template, in the Neanes font
function modeKeyText(templateId) {
    var seq = Glyphs.MODE_KEYS[String(templateId)] || [];
    var out = "";
    for (var i = 0; i < seq.length; i++) out += String.fromCharCode(seq[i]);
    return out;
}
// 0.0.12.6.cla: Neanes's "optional diatonic phthorai" of the initial martyriai (shown above the note of the base;
// they confirm the base and change nothing in the sound)
var OPTIONAL_FTHORAI = { 100: "DiatonicPa_Top", 101: "DiatonicKe_Top", 300: "DiatonicGa_Top", 301: "DiatonicGa_Top", 302: "DiatonicGa_Top",
                         400: "DiatonicThi_Top", 402: "DiatonicPa_Top", 500: "DiatonicPa_Top", 700: "DiatonicGa_Top", 800: "DiatonicNiLow_Top" };
// the initial martyria as written: the template, with the optional diatonic φθορά (o.optional) or a φθορά/χρόα of
// your own (o.userFthora, which takes its place) above the note of the base
function modeKeyGlyphs(templateId, o) {
    o = o || {};
    var seq = Glyphs.MODE_KEYS[String(templateId)] || [], out = "", at = -1, i;
    for (i = 0; i < seq.length; i++) if (seq[i] >= 0xE2E0 && seq[i] <= 0xE2EF) at = i;    // the note of the base
    var mark = o.userFthora ? martyriaFthoraText(o.userFthora) : (o.optional && OPTIONAL_FTHORAI[templateId] ? glyphOf("Fthora", fthoraGlyphName(OPTIONAL_FTHORAI[templateId])) : "");
    for (i = 0; i < seq.length; i++) { out += String.fromCharCode(seq[i]); if (i === at) out += mark; }
    if (at < 0) out += mark;
    return out;
}
// read an initial martyria back from its glyphs: { templateId, userFthora, optional } or null
var _mkParse = null;
function parseModeKeyGlyphs(g) {
    if (!_mkParse) {
        _mkParse = {};
        var t = T.modes.templates, keys = Object.keys(FTHORAI);
        var i, id;
        for (i = t.length - 1; i >= 0; i--) {                 // a template's own glyphs win over one with a φθορά added
            id = t[i].id;
            for (var k = 0; k < keys.length; k++) _mkParse[modeKeyGlyphs(id, { userFthora: keys[k] + "_Top" })] = { templateId: id, userFthora: keys[k] + "_Top" };
        }
        for (i = t.length - 1; i >= 0; i--) { id = t[i].id; if (OPTIONAL_FTHORAI[id]) _mkParse[modeKeyGlyphs(id, { optional: true })] = { templateId: id, optional: true }; }
        for (i = t.length - 1; i >= 0; i--) { id = t[i].id; _mkParse[modeKeyText(id)] = { templateId: id }; }
    }
    return _mkParse[g] || null;
}
// the templates of one ἦχος in Neanes's order (for the initial martyria dialog)
function templatesOfMode(mode) { return T.modes.templates.filter(function (t) { return t.mode === mode; }); }
function templateIndex(id) { var all = modeTemplates(); for (var i = 0; i < all.length; i++) if (all[i].id === id) return i; return -1; }
function templateById(id) {
    var t = T.modes.templates;
    for (var i = 0; i < t.length; i++) if (t[i].id === id) return t[i];
    return null;
}

// one extra beat: ἁπλῆ instead of κλάσμα (orthography rules 45 and 46)
//  46: when the next character has a βαρεῖα;
//  45 (its examples): on an ἀπόστροφος that follows another ἀπόστροφος, or an ὀλίγον with βαρεῖα.
function extraOneSign(el, prev, next) {
    if (next && next.vareia) return "Hapli";
    if (el.quantitativeNeume === "Apostrophos" && prev &&
        (prev.quantitativeNeume === "Apostrophos" || (prev.quantitativeNeume === "Oligon" && prev.vareia))) return "Hapli";
    return klasmaFor(el.quantitativeNeume);
}
function realNotes(els) {
    var idx = [];
    for (var i = 0; i < els.length; i++) if (els[i].elementType === "Note" && !els[i]._ghost) idx.push(i);
    return idx;
}
function applyHapli(els) {
    var idx = realNotes(els);
    for (var j = 0; j < idx.length; j++) {
        var e = els[idx[j]];
        if (e.timeNeume !== "Klasma_Top" && e.timeNeume !== "Klasma_Bottom") continue;
        e.timeNeume = extraOneSign(e, j > 0 ? els[idx[j - 1]] : null, j < idx.length - 1 ? els[idx[j + 1]] : null);
    }
}


// ================================================================== the score as the store of the spelling
// Each character's neume is kept in the score (a lyric above its first note, Neanes font). Reading it back:
// 0.0.13.2.cla (Mike): the parts of a leap of more than two octaves are stacked, the next above the one before (leaps up)
// or below it (leaps down), on code points of NeanesBN.otf (U+E900 on, U+E940 on), in the order of the single characters
var STACK_UP = 0xE900, STACK_DN = 0xE940, STACK_IDS = [];
// 0.0.13.3.cla: the letters of the παραλλαγή above and a little to the left of the character (U+E980 on: Νη Πα Βου Γα Δι
// Κε Ζω), and the figures of a beat count, in the line right after the barline (U+E9C0 on: 0 to 9)
var PAR_CP = 0xE980, BEAT_DIGIT_CP = 0xE9C0;
(function () { for (var i = 0; i < T.neumes.quantitative.length; i++) { var q = T.neumes.quantitative[i]; if (q.kind === "pitch" && q.spread.length === 1) STACK_IDS.push(q.id); } })();
function stackGlyph(id, up) { var k = STACK_IDS.indexOf(id); return k < 0 ? "" : String.fromCharCode((up ? STACK_UP : STACK_DN) + k); }
var REV = {};
(function () {
    var order = ["QuantitativeNeume", "TimeNeume", "GorgonNeume", "Accidental", "Fthora", "VocalExpressionNeume", "MeasureBar", "Note", "RootSign", "Tie", "NoteIndicator", "MeasureNumber", "Ison", "Letter"];
    for (var i = 0; i < order.length; i++) {
        var t = Glyphs.G[order[i]] || {};
        for (var k in t) if (REV[t[k]] === undefined) REV[t[k]] = [order[i], k];
    }
    for (var s = 0; s < STACK_IDS.length; s++) { REV[STACK_UP + s] = ["StackUp", STACK_IDS[s]]; REV[STACK_DN + s] = ["StackDown", STACK_IDS[s]]; }
    for (s = 0; s < PARALLAGI_LETTERS.length; s++) REV[PAR_CP + s] = ["Parallagi", PARALLAGI_LETTERS[s]];
    for (s = 0; s < 10; s++) REV[BEAT_DIGIT_CP + s] = ["BeatDigit", String(s)];
})();
function stripTags(t) { return String(t || "").replace(/<[^>]*>/g, ""); }
// the glyphs of a character's lyric, with the ticks of a custom martyria and its underline (\u0001 … \u0002)
function neumeGlyphsOnly(t) {
    var s = stripTags(String(t || "").replace(/<u>/g, "\u0001").replace(/<\/u>/g, "\u0002")), out = "";
    for (var i = 0; i < s.length; i++) {
        var ch = s.charAt(i);
        if (REV[s.charCodeAt(i)] !== undefined || ch === MART_UP || ch === MART_UP_OLD || ch === MART_DOWN || ch === MART_CUSTOM || ch === "\u0001" || ch === "\u0002" || ch === PAR_MARK || (ch >= "0" && ch <= "9")) out += ch;
    }
    return out;
}
// ------------------------------------------------------------------ custom martyriae (tab "Custom martyriai")
// { note: "Pa" …, oct: −3 … 3, top: letter above the sign (true) or below it, root: a sign of the font }.
// The ticks (κεραῖαι): one per octave above, on the right (the font's own tick for the first, when the letter is
// on top); one per octave below, on the left and low (you, 6 Dec 2026).
// ticks above: the font's own tick (martyriaTick, U+E145), the same as the one in its "high" letters; ticks below:
// the Greek lower numeral sign in FreeSerif, lowered (subscript: smaller, under the line; the font has no tick below)
var MART_UP = "\ue145", MART_UP_OLD = "\u0374", MART_DOWN = "\u0375", MART_CUSTOM = "\u2060", MART_DOWN_SIZE = 0.55;   // a word joiner (invisible) marks a custom one
var MART_LETTERS = ["Ni", "Pa", "Vou", "Ga", "Thi", "Ke", "Zo"];
function martOct(v) { return Math.floor((v + 2) / 7); }
function martLetter(v) { return String(noteName(v)).replace(/(High|Low)$/, ""); }
function martRootBase(r) { return String(r || "").replace(/Low$/, ""); }
function martRootKeys() { var out = [], k; for (k in Glyphs.G.RootSign) if (!/Low$/.test(k)) out.push(k); return out; }
// the parts of a custom martyria: ticks below (on the left, lowered), the letter with its sign, ticks above
// (on the right, raised). The ticks are lowered or raised text, so they come out small, like the font's own tick.
function customMartyriaParts(c) {
    var top = c.top !== false, oct = c.oct || 0, rb = martRootBase(c.root);
    var n = top ? (oct >= 1 ? c.note + "High" : c.note) : c.note + "Low";
    var r = (!top && Glyphs.G.RootSign[rb + "Low"] !== undefined) ? rb + "Low" : rb;
    var up = oct > 0 ? (top ? oct - 1 : oct) : 0, dn = oct < 0 ? -oct : 0, k, pre = "", post = "";
    for (k = 0; k < dn; k++) pre += MART_DOWN;
    for (k = 0; k < up; k++) post += MART_UP;
    return { pre: pre, core: glyphOf("Note", n) + glyphOf("RootSign", r), post: post };
}
// in the score (MuseScore's text). sizes: { martyria } in points, when known
function customMartyriaGlyphs(c, sizes, wrong) {
    var q = customMartyriaParts(c), pre = "";
    // lowered (MuseScore makes lowered text smaller by itself), on the left: under the letter when it is below
    if (q.pre) pre = '<sub><font face="FreeSerif"/>' + q.pre + '<font face="Neanes BN"/></sub>';
    // a wrong one is underlined under its letter and sign only: a line under the lowered ticks would cross them
    return MART_CUSTOM + pre + (wrong ? "<u>" + q.core + "</u>" : q.core) + q.post;
}
// in the window (Qt's rich text); px: the size the text is drawn at
function customMartyriaHtml(c, px) {
    var q = customMartyriaParts(c);
    return (q.pre ? lowTicksHtml(q.pre, px) : "") + q.core + q.post;
}
function lowTicksHtml(t, px) { return "<sub>" + t + "</sub>"; }
function martyriaTicksHtml(oct, px) {
    var k, t = "";
    if (oct > 0) { for (k = 0; k < oct; k++) t += MART_UP; return t; }
    if (oct < 0) { for (k = 0; k < -oct; k++) t += MART_DOWN; return lowTicksHtml(t, px); }
    return "";
}
// a martyria read from the score as a custom one: { note, oct, top, root }
function martyriaSpec(read) {
    if (!read || !read.note) return null;
    var top = !/Low$/.test(read.note);
    return { note: String(read.note).replace(/(High|Low)$/, ""), top: top, root: martRootBase(read.root),
             oct: (top && /High$/.test(read.note) ? 1 : 0) + (read.up || 0) - (read.dn || 0) };
}
function parseNeumeGlyphs(text) {
    var letter = null, letter2 = null, lastF = 0;                                   // the note indicator of a soft chromatic φθορά
    var s = stripTags(text), el = { elementType: "Note" }, base = false, mNote = null, mRoot = null, aNote = null, aRoot = null, join = false;
    var mUp = 0, mDn = 0, aUp = 0, aDn = 0, mC = false, aC = false, tieSeen = null, parNext = false;
    var lm = "", mfth = { m: null, a: null }, mlet = { m: null, a: null };        // after a martyria's letter and sign: a φθορά there belongs to the martyria
    for (var i = 0; i < s.length; i++) {
        var ch = s.charAt(i);
        if (ch === MART_CUSTOM) { if (base) aC = true; else mC = true; continue; }
        if (ch === PAR_MARK) { parNext = true; continue; }
        if (ch === MART_UP || ch === MART_UP_OLD) { if (base) aUp++; else mUp++; continue; }
        if (ch === MART_DOWN) { if (base) aDn++; else mDn++; continue; }
        var r = REV[s.charCodeAt(i)];
        if (!r && base && ch >= "0" && ch <= "9") { el.beatCount = (el.beatCount || "") + ch; continue; }   // 0.0.13.1/2.cla: a beat count in figures
        if (!r) continue;
        if (r[0] === "BeatDigit") { if (base) el.beatCount = (el.beatCount || "") + r[1]; continue; }        // 0.0.13.3.cla
        if (r[0] === "Parallagi") { if (base) el.noteLetter = r[1]; continue; }                                 // 0.0.13.3.cla
        if (r[0] === "Tie") { if (base) { join = true; tieSeen = r[1]; } continue; }
        if (r[0] === "StackUp" || r[0] === "StackDown") { if (base) (el.compound = el.compound || []).push(r[1]); continue; }   // 0.0.13.2.cla
        if (r[0] === "QuantitativeNeume") {
            lm = "";
            if (!base) { el.quantitativeNeume = r[1]; base = true; }
            else if (r[1] === "Cross") el.cross = true;                // (a ὑφέν before it stays a ὑφέν)
            else if (join && NEUME[r[1]] && NEUME[r[1]].spread.length === 1) { (el.compound = el.compound || []).push(r[1]); tieSeen = null; }   // older versions: joined by a ὑφέν
            join = false;
        }
        else if (r[0] === "TimeNeume") { lm = ""; if (r[1] === "Koronis") el.koronis = true; else el.timeNeume = r[1]; }
        else if (r[0] === "GorgonNeume") { lm = ""; el.gorgonNeume = r[1]; }
        else if (r[0] === "Accidental") { lm = ""; el.accidental = r[1]; }
        else if (r[0] === "Fthora") {
            if (lm) mfth[lm] = r[1];
            else if (base && (/_TopSecondary$/.test(r[1]) || (/_Bottom$/.test(r[1]) && secondBelow(el.quantitativeNeume))) && hasSecondFthora(el.quantitativeNeume)) { el.fthora2 = fthoraKey(r[1]) + "_Top"; lastF = 2; }
            else if (base) { el.fthora = r[1]; lastF = 1; }
        }
        else if (r[0] === "VocalExpressionNeume") { lm = ""; if (r[1] === "Vareia") el.vareia = true; else el.vocalExpressionNeume = r[1]; }
        else if (r[0] === "MeasureBar") { lm = ""; if (base) el.measureBarRight = r[1]; }
        else if (r[0] === "MeasureNumber") { if (base) el.beatCount = BEAT_COUNT_NAMES[r[1]] || r[1]; }   // 0.0.13.1/2.cla
        else if (r[0] === "NoteIndicator" && parNext) { parNext = false; if (base) el.noteLetter = r[1].replace("NoteIndicator.", ""); }
        else if (r[0] === "Ison") { if (base) el.isonLetter = r[1]; }
        else if (r[0] === "Letter") { if (base) el.ornLetter = r[1]; }
        else if (r[0] === "NoteIndicator") { if (lm) mlet[lm] = r[1].replace("NoteIndicator.", ""); else if (base && lastF === 2) letter2 = r[1].replace("NoteIndicator.", ""); else if (base) letter = r[1].replace("NoteIndicator.", ""); }
        else if (r[0] === "Note") { lm = base ? "a" : "m"; if (base) aNote = r[1]; else mNote = r[1]; }
        else if (r[0] === "RootSign") { lm = base ? "a" : "m"; if (base) aRoot = r[1]; else mRoot = r[1]; }
    }
    if (base && tieSeen) el.tie = tieSeen;                                          // 0.0.13.1.cla: a ὑφέν not joining a character
    // a φθορά raised out of the way of a κλάσμα or γοργόν (fthoraShown) is the same φθορά written above
    if (base && el.fthora && /_Top(Secondary|Tertiary)$/.test(el.fthora) && NEUME[el.quantitativeNeume] && NEUME[el.quantitativeNeume].spread.length <= 1)
        el.fthora = fthoraKey(el.fthora) + "_Top";
    if (base && el.fthora && letter && /^SoftChromatic(Thi|Pa)_/.test(el.fthora)) {
        var fam = /^SoftChromaticThi/.test(el.fthora) ? "Thi" : "Pa", vk = softVariant(fam, letter) || softVariant(fam, letter + "High");
        if (vk) el.fthora = vk + el.fthora.slice(fthoraKey(el.fthora).length);
    }
    if (base && el.fthora2 && letter2 && /^SoftChromatic(Thi|Pa)_/.test(el.fthora2)) {
        var fam2 = /^SoftChromaticThi/.test(el.fthora2) ? "Thi" : "Pa", vk2 = softVariant(fam2, letter2) || softVariant(fam2, letter2 + "High");
        if (vk2) el.fthora2 = vk2 + "_Top";
    }
    function softOf(f, lt) {
        if (f && lt && /^SoftChromatic(Thi|Pa)_/.test(f)) {
            var fam2 = /^SoftChromaticThi/.test(f) ? "Thi" : "Pa", vk2 = softVariant(fam2, lt) || softVariant(fam2, lt + "High");
            if (vk2) return vk2 + f.slice(fthoraKey(f).length);
        }
        return f;
    }
    // a martyria before the neume belongs before the character; one after it (the end of the text) after it
    return { el: base ? el : null, martyria: mNote ? { note: mNote, root: mRoot, up: mUp, dn: mDn, custom: mC, fthora: softOf(mfth.m, mlet.m) } : null,
             martyriaAfter: aNote ? { note: aNote, root: aRoot, up: aUp, dn: aDn, custom: aC, fthora: softOf(mfth.a, mlet.a) } : null };
}

function martEl(tick, after, read) {
    var m = { elementType: "Martyria", auto: true, _staffTick: tick, _read: read };
    if (after) m._after = true;
    if (read && read.fthora) m.fthora = read.fthora;
    return m;
}
function sameAtom(at, ex, genus, o) {
    if (!at) return false;
    if (Math.abs(at.beats - ex.beats) > 1e-6) return false;
    if (ex.rest) return !!at.rest;
    if (at.rest || at.v !== ex.v) return false;
    if (ex.midi === undefined || ex.midi === null) return true;
    var p = atomPitch(at, { paMidi: o.paMidi || 62, paTpc: paTpcOf(o), microtones: true });
    var want = (p.midi - (o.paMidi || 62)) * 100 + p.cents;
    var have = (ex.midi - (o.paMidi || 62)) * 100 + (ex.cents || 0);
    if (ex.cents) return Math.abs(want - have) < 10;
    return Math.round(want / 100) === Math.round(have / 100);
}

// defs: fromStaff() elements; existing: { tick: parseNeumeGlyphs(...) } read from the score.
// Keep a stored character only while its written notes, pitches and durations still match the staff.
// When staff edits invalidate it, derive the neume and time signs again from the staff.
// 0.0.12.7.cla (Mike): an ἀπόστροφος with a γοργόν followed by an ἀπόστροφος (a quick step down, then a step down) can be
// written as a συνεχὲς ἐλαφρόν. It is only suggested, never written by itself: the first of the two gets _runAlt
// (the window offers it; "also possible" in its tip).
function runningPair(a, b) {
    return !!(a && b && a.elementType === "Note" && b.elementType === "Note" && !a._ghost && !b._ghost && a._staff && b._staff &&
              a.quantitativeNeume === "Apostrophos" && b.quantitativeNeume === "Apostrophos" && /^Gorgon_(Top|Bottom)$/.test(a.gorgonNeume || "") &&
              !b.gorgonNeume && !a.timeNeume && !a.accidental && !b.accidental && !a.fthora && !b.vareia && !a.compound && !b.compound);
}
function markRunning(list) {
    for (var q = 0; q + 1 < list.length; q++) {
        if (!runningPair(list[q], list[q + 1])) continue;
        list[q]._runAlt = list[q + 1]._staff.tick;
        list[q]._alts = list[q]._alts || [];
        if (list[q]._alts.indexOf("RunningElaphron") < 0) list[q]._alts.push("RunningElaphron");
        if (list[q]._alts.indexOf("Hyporoe") < 0) list[q]._alts.push("Hyporoe");
    }
    return list;
}
// the συνεχὲς ἐλαφρόν that replaces the pair: the time sign of the second goes on its ἐλαφρόν (an ἁπλῆ becomes a κλάσμα)
function runningFrom(a, b, next) {
    var m = { elementType: "Note", quantitativeNeume: "RunningElaphron" };
    if (b.timeNeume) m.timeNeume = b.timeNeume === "Hapli" && !(next && next.vareia) ? klasmaFor("RunningElaphron") : b.timeNeume;
    if (b.fthora) m.fthora = b.fthora;
    if (a.vareia) m.vareia = true;
    if (b.vocalExpressionNeume) m.vocalExpressionNeume = b.vocalExpressionNeume;
    if (b.measureBarRight) m.measureBarRight = b.measureBarRight;
    if (a.koronis || b.koronis) m.koronis = true;
    var keys = ["_staff", "_role", "_parts", "_atomTicks"];
    for (var k = 0; k < keys.length; k++) if (a[keys[k]] !== undefined) m[keys[k]] = a[keys[k]];
    return m;
}
// The same two-note duration can also be written as ὑπορροή with a γοργόν.
function hyporoeFromRunning(a, b, next) {
    var m = runningFrom(a, b, next), g = a.gorgonNeume || "Gorgon_Top";
    m.quantitativeNeume = "Hyporoe";
    if (g === "Gorgon_Bottom" && !gorgonBelowAllowed("Hyporoe")) g = "Gorgon_Top";
    m.gorgonNeume = g;
    return m;
}
// 0.0.13.1.cla (Mike): when a character you wrote no longer fits the staff (its length changed, a note near it was
// corrected, a martyria was added) and the plugin spells that note again, it keeps what you wrote wherever it still
// means the same: a character of one note with the same step (ὀλίγον with κέντημα on the right, κεντήματα, ...) and the
// same kind of one extra beat (κλάσμα stays κλάσμα, ἁπλῆ stays ἁπλῆ). Not for the πεταστή and its compounds, nor for
// characters of two or more notes.
var ONE_EXTRA = ["Klasma_Top", "Klasma_Bottom", "Hapli"];
function keepVariant(d, exEl) {
    if (!exEl || d.elementType !== "Note" || d._ghost || !d.quantitativeNeume) return d;
    var a = NEUME[d.quantitativeNeume], b = NEUME[exEl.quantitativeNeume];
    if (!a || !b || a.spread.length !== 1 || b.spread.length !== 1 || a.kind !== b.kind) return d;
    var out = null, q;
    var copy = function () { if (!out) { out = {}; for (q in d) out[q] = d[q]; } return out; };
    if (b.id !== a.id && a.step === b.step && !isPetasti(a.id) && !isPetasti(b.id) && !(d._expect && d._expect.figure === "petasti")) {
        copy().quantitativeNeume = b.id;
        if (out.timeNeume === "Klasma_Bottom" && !klasmaBelowAllowed(b.id)) out.timeNeume = "Klasma_Top";
        if (out.gorgonNeume && /_Bottom$/.test(out.gorgonNeume) && !gorgonBelowAllowed(b.id)) out.gorgonNeume = out.gorgonNeume.replace(/_Bottom$/, "_Top");
    }
    var nq = (out || d).quantitativeNeume, tn = (out || d).timeNeume;
    if (tn && exEl.timeNeume && tn !== exEl.timeNeume && ONE_EXTRA.indexOf(tn) >= 0 && ONE_EXTRA.indexOf(exEl.timeNeume) >= 0)
        copy().timeNeume = (exEl.timeNeume === "Klasma_Bottom" && !klasmaBelowAllowed(nq)) ? "Klasma_Top" : exEl.timeNeume;
    // 0.0.13.3.cla (Mike): the γοργόν stays where you put it (above or below)
    var gn = (out || d).gorgonNeume;
    if (gn && exEl.gorgonNeume && gn !== exEl.gorgonNeume && /^Gorgon_(Top|Bottom)$/.test(gn) && /^Gorgon_(Top|Bottom)$/.test(exEl.gorgonNeume) &&
        (exEl.gorgonNeume === "Gorgon_Top" || gorgonBelowAllowed(nq))) copy().gorgonNeume = exEl.gorgonNeume;
    return out || d;
}
// 0.0.13.3.cla (Mike): after the merge, whatever way it ended (a note the spelling cannot match makes it give up your
// spelling around that note, or everywhere), every character spelled again gets back what you wrote on that note where
// it means the same: a variant of one note with the same step, the same kind of one extra beat, the γοργόν's place, and
// the signs that put nothing on the staff. The pitches and lengths are checked: if anything would change, nothing is
// kept (a variant never changes them).
function sameAtoms(a, b, o) {
    if (a.length !== b.length) return false;
    var po = { paMidi: (o && o.paMidi) || 62, paTpc: paTpcOf(o), microtones: true };
    for (var q = 0; q < a.length; q++) {
        if (a[q].n !== b[q].n || !!a[q].rest !== !!b[q].rest || Math.abs(a[q].beats - b[q].beats) > 1e-6) return false;
        if (a[q].rest) continue;
        var pa = atomPitch(a[q], po), pb = atomPitch(b[q], po);
        if (pa.midi !== pb.midi || Math.abs((pa.cents || 0) - (pb.cents || 0)) > 0.01) return false;
    }
    return true;
}
var QUIET_EXPR = /^(Heteron|Cross_Top|Antikenoma|Homalon|HomalonConnecting|Endofonon)$/;
function keepWritten(list, existing, mk, o) {
    var res = [], changed = false;
    for (var q = 0; q < list.length; q++) {
        var e = list[q];
        var exm = (e.elementType === "Note" && !e._ghost && !e._fromScore && e._staff) ? existing[e._staff.tick] : null;
        if (!exm || !exm.el) { res.push(e); continue; }
        var x = exm.el, n = keepVariant(e, x), c = null, k;
        var cp = function () { if (!c) { c = {}; for (k in n) c[k] = n[k]; } return c; };
        if (x.koronis && !n.koronis) cp().koronis = true;
        if (x.cross && !n.cross) cp().cross = true;
        ["beatCount", "isonLetter", "noteLetter", "ornLetter", "measureBarRight"].forEach(function (f) { if (x[f] && !(c || n)[f]) cp()[f] = x[f]; });
        if (!(c || n).vocalExpressionNeume && QUIET_EXPR.test(x.vocalExpressionNeume || "")) cp().vocalExpressionNeume = x.vocalExpressionNeume;
        if (x.tie && (c || n).tie && (c || n).tie !== x.tie) cp().tie = x.tie;        // the ὑφέν above or below, as written
        var r = c || n;
        if (r !== e) changed = true;
        res.push(r);
    }
    if (!changed) return list;
    var a = derive([mk].concat(list), o).atoms, b = derive([mk].concat(res), o).atoms;
    return sameAtoms(a, b, o) ? res : list;
}
function mergeSpelling(defs, existing, mk, o) {
    return keepWritten(mergeLoop(defs, existing, mk, o), existing || {}, mk, o);
}
function mergeLoop(defs, existing, mk, o) {
    var useEx = [], i, j, k, iter, tries = {};
    for (i = 0; i < defs.length; i++) useEx.push(true);
    for (iter = 0; iter < 40; iter++) {
        var merged = [], cover = [];
        i = 0;
        while (i < defs.length) {
            var d = defs[i];
            if (d.elementType === "ModeKey" || d.elementType === "Tempo") { merged.push(d); i++; continue; }
            var ex = (!d._ghost && useEx[i] && d._staff) ? existing[d._staff.tick] : null;
            var exm = (!d._ghost && d._staff) ? existing[d._staff.tick] : null;      // martyriae stay whatever the spelling
            if (exm && exm.martyria) merged.push(martEl(d._staff.tick, false, exm.martyria));
            if (ex && ex.el && NEUME[ex.el.quantitativeNeume]) {
                var nu = NEUME[ex.el.quantitativeNeume];
                k = nu.spread.length;
                var ok = i + k <= defs.length;
                for (j = i; ok && j < i + k; j++) if (defs[j]._ghost || !defs[j]._expect || !!defs[j]._expect.rest !== (nu.kind === "rest")) ok = false;
                for (j = i + 1; ok && j < i + k; j++) if (defs[j].elementType === "ModeKey" || defs[j].elementType === "Tempo") ok = false;      // never across a new martyria or a tempo indication
                // a πεταστή figure on the staff is spelled with a πεταστή, and a πεταστή is a figure on the staff
                if (ok && (d._expect.figure === "petasti") !== (k === 1 && isPetasti(ex.el.quantitativeNeume))) ok = false;
                if (ok) {
                    var m = { elementType: "Note", quantitativeNeume: ex.el.quantitativeNeume, _fromScore: true, _role: d._role, _notes: [] };
                    if (ex.el.timeNeume) m.timeNeume = ex.el.timeNeume;
                    if (ex.el.koronis) m.koronis = true;
                    if (ex.el.cross) m.cross = true;
                    if (ex.el.beatCount) m.beatCount = ex.el.beatCount;
                    if (ex.el.isonLetter) m.isonLetter = ex.el.isonLetter;
                    if (ex.el.noteLetter) m.noteLetter = ex.el.noteLetter;
                    if (ex.el.ornLetter) m.ornLetter = ex.el.ornLetter;
                    if (ex.el.gorgonNeume && takesDividing(ex.el.quantitativeNeume)) m.gorgonNeume = ex.el.gorgonNeume;
                    if (ex.el.compound) m.compound = ex.el.compound.slice();
                    if (ex.el.fthora) m.fthora = ex.el.fthora;                 // the φθορά stays with its character
                    if (ex.el.fthora2) m.fthora2 = ex.el.fthora2;
                    else if (k === 1 && d.fthora) m.fthora = d.fthora;
                    // an ὕφεσις that the ἕλξις of Ζω now implies is left out (it was needed while the line was being written)
                    if (ex.el.accidental && !(k === 1 && d._zoImplied === ex.el.accidental)) m.accidental = ex.el.accidental;
                    if (ex.el.measureBarRight) m.measureBarRight = ex.el.measureBarRight;
                    // βαρεῖα and ψηφιστόν: when the staff carries them (tenuto, accent written), they follow the staff;
                    // otherwise they are kept as written in the neume, like the other marks
                    if (o && o.marksFollowStaff) {
                        if (d.vareia) m.vareia = true;
                        if (d.vocalExpressionNeume) m.vocalExpressionNeume = d.vocalExpressionNeume;
                        else if (ex.el.vocalExpressionNeume && !/^Psifiston/.test(ex.el.vocalExpressionNeume)) m.vocalExpressionNeume = ex.el.vocalExpressionNeume;
                    } else {
                        if (d.vareia || ex.el.vareia) m.vareia = true;
                        if (ex.el.vocalExpressionNeume) m.vocalExpressionNeume = ex.el.vocalExpressionNeume;
                        else if (d.vocalExpressionNeume) m.vocalExpressionNeume = d.vocalExpressionNeume;
                    }
                    var lastD = defs[i + k - 1];
                    // 0.0.13.3.cla: the ὑφέν is the tie: it stays where the staff has the tie (above or below as written)
                    if (lastD._tieOut) {                                  // the tie over the barline: the ὑφέν (0.0.13.1.cla)
                        if (m.vocalExpressionNeume === "HeteronConnecting" && !ex.el.tie) delete m.vocalExpressionNeume;   // a tie of an older version
                        m.tie = ex.el.tie || lastD.tie || (o && o.tieGlyph) || "YfenBelow"; m._tieOut = true;
                    }
                    if (k === 1 && d._zoRespell) m._zoRespell = true;
                    if (k === 1 && d._zoStale) m._zoStale = d._zoStale;
                    m._staff = { tick: d._staff.tick, ticks: lastD._staff.tick + lastD._staff.ticks - d._staff.tick, srcTicks: [] };
                    m._parts = [];
                    m._atomTicks = [];
                    for (j = i; j < i + k; j++) { m._staff.srcTicks = m._staff.srcTicks.concat(defs[j]._staff.srcTicks); m._parts = m._parts.concat(defs[j]._parts || [defs[j]._staff.srcTicks]); m._atomTicks.push(defs[j]._staff.tick); }
                    if (d._lyric) m._lyric = d._lyric;
                    if (d._petAlt) m._alts = ["Petasti"];                       // the three notes could be one πεταστή (0.0.12.6.cla)
                    for (j = i; j < i + k; j++) { if (defs[j]._provisional) m._provisional = true; if (defs[j]._provBeat) m._provBeat = true; }   // the beat is not full yet
                    if (k === 1 && d.ignoreAttractions && !m.accidental) { m.ignoreAttractions = true; m._notes = (d._notes || []).slice(); m._inexact = true; }
                    var cv = [];
                    for (j = i; j < i + k; j++) cv.push(j);
                    merged.push(m);
                    cover.push(cv);
                    if (exm && exm.martyriaAfter) merged.push(martEl(d._staff.tick, true, exm.martyriaAfter));
                    i += k;
                    continue;
                }
            }
            merged.push(d);
            if (exm && exm.el) {
                if (exm.el.koronis) d.koronis = true;
                // 0.0.13.1.cla: the signs that put nothing on the staff stay with the note spelled again
                if (exm.el.cross) d.cross = true;
                if (exm.el.beatCount) d.beatCount = exm.el.beatCount;
                if (exm.el.isonLetter) d.isonLetter = exm.el.isonLetter;
                if (exm.el.noteLetter) d.noteLetter = exm.el.noteLetter;
                if (exm.el.ornLetter) d.ornLetter = exm.el.ornLetter;
                if (!d.vocalExpressionNeume && /^(Heteron|Cross_Top)$/.test(exm.el.vocalExpressionNeume || "")) d.vocalExpressionNeume = exm.el.vocalExpressionNeume;
                if (exm.el.measureBarRight) d.measureBarRight = exm.el.measureBarRight;
            }
            cover.push([i]);
            if (exm && exm.martyriaAfter) merged.push(martEl(d._staff.tick, true, exm.martyriaAfter));
            i++;
        }
        var dd = derive([mk].concat(merged), o);
        var bad = -1, badCov = null, noteNo = 0;
        for (var q = 0; q < merged.length && bad < 0; q++) {
            if (merged[q].elementType !== "Note") continue;
            noteNo++;
            var ats = dd.atoms.filter(function (a) { return a.n === noteNo; });
            var cov = cover[noteNo - 1];
            if (ats.length !== cov.length) { bad = cov[0]; badCov = cov; break; }
            for (j = 0; j < cov.length; j++) {
                var de = defs[cov[j]];
                if (de._ghost || !de._expect) continue;
                if (!sameAtom(ats[j], de._expect, ats[j].genus || dd.genus, o)) { bad = cov[j]; badCov = cov; break; }
            }
        }
        if (bad < 0) return markRunning(merged);
        // 0.0.12.7.cla: give up as little of your spelling as possible. First only the character that does not
        // fit any more; only if that is not enough, its neighbours (a two-note character before it), and only
        // then the wider window and the characters after it (the ἕλξις of Ζω looks ahead). Before, the three
        // characters before it were dropped at once, so transposing the notes after a character you wrote
        // (an ὀλίγον with κεντήματα) turned that character into the plain spelling.
        var stage = tries[bad] || 0, changed = false;
        while (!changed && stage < 4) {
            var lo, hi;
            if (stage === 0) { lo = badCov[0]; hi = badCov[badCov.length - 1]; }
            else if (stage === 1) { lo = bad - 1; hi = bad + 1; }
            else if (stage === 2) { lo = bad - 3; hi = bad + 2; }
            else { lo = bad + 3; hi = defs.length - 1; }
            for (j = Math.max(0, lo); j <= Math.min(defs.length - 1, hi); j++) if (useEx[j]) { useEx[j] = false; changed = true; }
            stage++;
        }
        tries[bad] = stage;
        if (!changed) return markRunning(merged);              // the default spelling itself does not fit: already marked red
    }
    return markRunning(defs);
}

// a martyria inside a character's lyric, at its own size (sizes: { neume, martyria } in points, optional)
// the φθορά of a martyria, directly above it (as the font draws the φθορά over a character)
function martyriaFthoraText(name) { return name ? glyphOf("Fthora", fthoraGlyphName(fthoraKey(name) + "_Top")) + fthoraLetterMark(name) : ""; }
function martyriaGlyphs(m, sizes) {
    var g = m.custom ? customMartyriaGlyphs(m.custom, sizes, m.wrong) : martyriaText(m.computed.note, m.computed.root);
    if (m.fthora) g += martyriaFthoraText(m.fthora.name);
    return sizes ? '<font size="' + sizes.martyria + '"/>' + g : g;
}
function backToNeume(sizes) { return sizes ? '<font size="' + sizes.neume + '"/>' : ""; }
// what the score should carry: { tick: glyphs } for each character's first note, and the ticks of
// notes inside a character (2nd note of a two-note neume, the πεταστή figure) that carry no neume.
// A martyria follows the character before it (in that character's lyric, after the neume); one before the
// first character goes in front of it.
function scoreNeumes(merged, mk, o, sizes) {
    var d = derive([mk].concat(merged), o), out = {}, inside = [], pre = "", mi = 0, lastTick = null;
    for (var i = 0; i < merged.length; i++) {
        var e = merged[i];
        if (e.elementType === "Martyria") {
            var m = d.martyriae[mi++];
            if (!m) continue;
            if (lastTick !== null) out[lastTick] += " " + martyriaGlyphs(m, sizes);
            else pre += martyriaGlyphs(m, sizes) + " " + backToNeume(sizes);
            continue;
        }
        if (e.elementType !== "Note" || e._ghost || !e._staff) continue;
        if (e._gap) { for (var gq = 0; gq < e._staff.srcTicks.length; gq++) inside.push(e._staff.srcTicks[gq]); continue; }   // a gap: nothing written
        out[e._staff.tick] = pre + neumeText(e);
        pre = "";
        lastTick = e._staff.tick;
        for (var j = 1; j < e._staff.srcTicks.length; j++) inside.push(e._staff.srcTicks[j]);
    }
    return { at: out, inside: inside };
}
// the σύνδεσμοι that are ties over a barline, as a string (a change in them rewrites the staff)
function tieSig(els) {
    return els.filter(function (e) { return e.elementType === "Note" && !e._ghost; })
              .map(function (e) { return (e.tie || (e._tieOut && /^Heteron/.test(e.vocalExpressionNeume || ""))) ? "1" : "0"; }).join("");
}

// the pitch each staff note should have: { tick: pitch } (tied continuations included)
function chordTargets(merged, mk, o) {
    var els = [];
    for (var i = 0; i < merged.length; i++) if (!merged[i]._ghost) els.push(merged[i]);
    var d = derive([mk].concat(els), o);
    var lin = renderLinear(d, { paMidi: o.paMidi || 62, paTpc: paTpcOf(o), microtones: true });
    var byN = {};
    for (i = 0; i < lin.events.length; i++) (byN[lin.events[i].n] = byN[lin.events[i].n] || []).push(lin.events[i]);
    var out = {}, n = 0;
    for (i = 0; i < els.length; i++) {
        var e = els[i];
        if (e.elementType !== "Note") continue;
        n++;
        if (e._mismatch) continue;
        var evs = byN[n] || [], parts = e._parts || (e._staff ? [e._staff.srcTicks] : []);
        if (evs.length !== parts.length) continue;
        for (var j = 0; j < evs.length; j++) {
            if (!evs[j].pitch) continue;
            for (var t = 0; t < parts[j].length; t++) out[parts[j][t]] = evs[j].pitch;
        }
    }
    return out;
}
// do two texts make the same rhythm note for note? (then a change can be made in place, without moving notes)
function sameRhythm(a, b, mk, o) {
    var da = derive([mk].concat(a), o), db = derive([mk].concat(b), o);
    if (da.atoms.length !== db.atoms.length) return false;
    for (var i = 0; i < da.atoms.length; i++) {
        if (Math.abs(da.atoms[i].beats - db.atoms[i].beats) > 1e-9 || !!da.atoms[i].rest !== !!db.atoms[i].rest) return false;
    }
    var na = a.filter(function (e) { return e.elementType === "Note"; }), nb = b.filter(function (e) { return e.elementType === "Note"; });
    if (na.length !== nb.length) return false;
    for (i = 0; i < na.length; i++) {
        var qa = NEUME[na[i].quantitativeNeume], qb = NEUME[nb[i].quantitativeNeume];
        if (!qa || !qb || qa.spread.length !== qb.spread.length || isPetasti(na[i].quantitativeNeume) !== isPetasti(nb[i].quantitativeNeume)) return false;
    }
    return true;
}
