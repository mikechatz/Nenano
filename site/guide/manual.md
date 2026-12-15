---
title: Manual
description: How to use Nenano, the Byzantine notation plugin for MuseScore Studio 4. Every tab explained, with the ideas of staff notation a Byzantine musician needs.
---

# Manual

<div class="cover">

![Nenano](/icon-512.png)

<p class="cover-title">Nenano</p>
<p class="cover-sub">Manual</p>
<p class="cover-meta">Version 1.0 · for MuseScore Studio 4<br>Michaïl Chatziasemidis<br>mikechatz.github.io/Nenano</p>
</div>

[⬇ Download the manual (PDF)](/manual-en.pdf){.dl-btn target="_blank"}

This manual is for musicians who read Byzantine notation. Where Nenano needs an idea from staff notation (the five lines of Western music), it is explained here in a few words.

## Two notations, one melody {#two-notations}

MuseScore writes music on the **staff**: five lines, where each note has a fixed pitch and a written length. Nenano writes the **Byzantine characters** of the same melody above that staff and keeps the two in step:

- write a character in Nenano and the notes appear on the staff;
- write or change notes on the staff and the characters follow.

MuseScore plays the staff, so what you hear is always what is on the staff. Nenano only makes sure the staff says what the characters say, at the pitches of the scale of the echos (72 moria to the octave).

Two things exist in staff notation that Byzantine notation does not need. Nenano asks you for them once:

- **Which pitch the base of the echos is.** Byzantine notation names the notes relatively (Νη, Πα, Βου…); the staff needs absolute pitches. See [the base of the echos](#echos).
- **Which written note is one beat.** A Byzantine character without a time sign lasts one beat (χρόνος); the staff needs a note value for it. See [the chronos](#chronos).

## First steps {#first-steps}

1. Open a score in MuseScore (or make a new one with one staff).
2. Open Nenano: **Plugins → Composing/arranging tools → Nenano**.
3. In the tab **Instruments**, set the staff to **Byzantine with the staff**.
4. In the tab **Echos**, press **Choose initial martyria…** and choose the echos.
5. Click a note or a rest in the score, then click a character in the tab **Tones**. It is written there, and the next beat is selected, ready for the next character.

You can also simply enter notes in MuseScore as usual: Nenano writes the characters for them.

## The window {#window}

<div class="figure">

![](/img/en-tab0.jpg){.shot}

<p class="caption">The Nenano window, with the apolytikion of St Demetrius written in it.</p>
</div>

- **At the top**: the name of the staff Nenano is working on, and the **text**: one small box for each character, martyria and initial martyria. Click a box to select it (the note is selected in the score too); shift-click to select several.
- **The tabs**, described below.
- **At the bottom**: a line where Nenano says what it did or why it could not, and **Close**.

The window may be minimised while you work. Several windows can be open at once; they follow each other.

**Selecting.** Everything you write goes on what is selected: a box in the text, or notes in the score. You can select several notes by dragging over them in the score, or by Ctrl+clicking them one by one. Barlines, expressions, accidentals, phthorai and chroai then go on each of them; a time sign goes only on the first.

**Nothing is pushed.** A character written over others replaces them, as in MuseScore; what comes after it does not move. A character that takes less time leaves a rest.

**Undo.** MuseScore's Undo (Ctrl+Z) undoes what Nenano wrote, one step at a time.

## Tab Tones {#tones}

<div class="glyph-strip"><span class="eq-label">Some characters of the palette:</span><span class="bz-row"><span class="bz">&#xE000;</span><span class="bz">&#xE001;</span><span class="bz">&#xE004;</span><span class="bz">&#xE040;</span><span class="bz">&#xE021;</span><span class="bz">&#xE001;&#xE0F0;</span><span class="bz">&#xE139;&#xE152;</span></span></div>

The characters of pitch (ποσότητος) and the rests, in sections: **Ison**, **Ascending**, **Descending**, **Rests**, **Letters of the isokrates**, **Letters of the parallagi**. The small figure in each cell is the step it moves (+1, −2…).

- Click a cell to write that character on the selection.
- **More** shows the characters that are less used. Right-click a cell to hide it or show it in the palette.
- **Martyria (automatic)**: writes after the selected character the martyria of the note reached there. Press it again on the same character and the martyria is taken away.
- **Snap to scale**: the notes go back to the scale of the echos (accidentals taken off; the attraction of Zo stays). On the selected characters, or on the whole text.
- **◀ ▶** move the selection; **Delete** takes away the selected character (its time stays as a rest; nothing moves).

## Tab Time · Expression · Bars {#time}

<div class="figure">

![](/img/en-tab1.jpg){.shot}

<p class="caption">Tab Time · Expression · Bars.</p>
</div>

### The chronos {#chronos}

<div class="glyph-eq">
<span class="eq-label">With ison = ♩:</span>
<span><span class="bz">&#xE000;</span> = ♩</span>
<span><span class="bz">&#xE000;&#xE0D0;</span> = ♩‿♩</span>
<span><span class="bz">&#xE001;&#xE021;&#xE0F0;</span> = ♪ ♪</span>
</div>

**Chronos: one beat of the text = (ison = …)** says which written note value is one Byzantine beat. With **ison = ♩**, a character without a time sign is written as a crotchet (quarter note), a klasma makes it a minim, a gorgon two quavers. With **ison = ♪** the same melody is written in quavers.

This does **not** change the speed. The speed is MuseScore's own tempo marking (for example ♩ = 120), and the notes on the staff are never changed by it. Choose the value that matches how the staff is written: if the staff is in quavers, choose ♪.

Choose the note value, then **Write it**. With nothing or the first character selected, it is for the whole text; on another character or beat, from there on. **Show on the score** shows or hides the indication.

### Time signs

**Time signs that lengthen the time** (klasma, apli, dipli…), **that divide the time** (gorgon, digorgon…), and **that lengthen and divide at once** (argon…). Click one to put it on the selected character; click it again to take it off. A sign that adds time writes over what follows; one that takes time away leaves a rest. **No time sign** takes them all off. Signs a character cannot take are greyed.

The upper gorgon button always writes the gorgon above, the lower one below (where the character takes it below).

### Expression

Vareia, psifiston, omalon, the syndesmos (a slur on the staff), the heteron, the koronis (a fermata on the staff), the cross, and the **hyphen**:

- The **hyphen** (ὑφέν) ties a character to the next one of the same pitch: on the staff the two notes are tied, so they sound as one. With several characters selected, it ties each to the next.
- If the two notes have the same name but differ only by an accidental, the hyphen gives the one off the scale the scale's pitch, then ties them.

### Byzantine barlines and beat counts

**Byzantine barlines** are signs in the Byzantine text. They do not change MuseScore's own barlines.

**Beat counts** are the small numbers that say how many beats a bar has. A beat count goes right after a barline, so put a barline first. **Create +** makes a number of your own; it is kept for every score. Right-click a number you made to delete it.

## Tab Accidentals · Phthorai {#accidentals}

<div class="figure">

![](/img/en-tab2.jpg){.shot}

<p class="caption">Tab Accidentals · Phthorai.</p>
</div>

- **Yphesis and diesis**: lower or raise the note by 2, 4, 6 or 8 moria.
- **Phthorai**: change the scale from that note on, until the next phthora or initial martyria. Select a martyria and the phthora goes over it; select the initial martyria and it acts for its whole passage.
- **Chroai**: Zygos and Kliton (on Δι), Spathi (on Κε or Γα), each in its own octave.
- A phthora or chroa the selected note cannot take is greyed. With several notes selected, the notes that cannot take it are skipped.
- **No accidental**, **No phthora** take them off. **Snap to scale** as in tab Tones.

## Tab Custom martyriai {#martyriai}

<div class="figure">

![](/img/en-tab3.jpg){.shot}

<p class="caption">Tab Custom martyriai.</p>
</div>

Build a martyria yourself: its **letter**, its **sign**, its **ticks** (the octave), and whether the letter stands on top of the sign or below it. The preview shows it.

- **Write this martyria** writes it after the selected character. It is kept as you built it; if its letter or octave is not the note reached there, it is underlined.
- **Martyria (automatic)** as in tab Tones: press it again on the same character and the martyria is taken away.
- **Delete martyria** takes away the martyria after the selected character (or the martyria selected).

## Tab Echos {#echos}

<div class="figure">

![](/img/en-dialog.jpg){.shot}
![](/img/en-tab4.jpg){.shot}

<p class="caption">The dialog Choose initial martyria, and the tab Echos below it.</p>
</div>

**Choose initial martyria…** opens the list of the eight echoi, each with its initial martyriai as written. **Show diatonic phthorai** adds the optional phthora to the martyria. **Update** writes it.

**The base of the echos is written as** — two boxes, a note name and an octave number — says which staff pitch the base of the echos is. For example, **D 4** means that the base is written as the D just above middle C. Beside it you see what that means for Πα (for example *Πα = D4 · 293.7 Hz*). Change it and the whole staff moves up or down; the characters stay the same. Choose what suits the voice or instrument.

Where it acts:

- With the initial martyria selected (or nothing, or the first note), a choice changes that martyria.
- With another note or rest selected, a new initial martyria is placed there (a change of echos in the middle of the text).
- With several characters selected, the new echos is for them only.

When you change the echos you choose what stays: **the characters stay, the notes move to the new base**, or **the notes stay, the characters are read again**.

**The text starts at the selected note** moves the start of the Byzantine text (and its initial martyria) to the selected note.

## Tab Instruments {#instruments}

<div class="figure">

![](/img/en-tab5.jpg){.shot}

<p class="caption">Tab Instruments.</p>
</div>

Which staves of the score have Byzantine notation:

- **No Byzantine**: an ordinary staff.
- **Byzantine with the staff**: the characters above the staff.
- **Byzantine only** (experimental): the staff lines and notes are hidden; only the characters show. The notes still play.

**Restore** shows the staff and its notes again. A change here is one Undo step.

## Tab Remote palette {#remote}

<div class="figure">

![](/img/en-tab6.jpg){.shot}
![](/img/phone-en.jpg){.shot .phone}

<p class="caption">Tab Remote palette, and the palette on a phone.</p>
</div>

Use your phone, tablet or another computer on the same Wi-Fi as a palette. Press **Start**, then scan the QR code. The page on the phone has the same tabs as this window (but not this one). Taps on the phone are written into the score; the window can stay minimised and is never brought up by them. **Stop** ends it. Installing it is explained in [Install](./install#phone).

## Tab Settings {#settings}

<div class="figure">

![](/img/en-tab7.jpg){.shot}

<p class="caption">Tab Settings.</p>
</div>

- **Language** of the window: English, Ancient Greek or Romanian. **Window colours**: as MuseScore, light or dark.
- **Microtones**: the 72-moria pitches. **Microtonal accidentals on the staff**: exact (Wyschnegradsky), indicative arrows (Gould), or none (the pitch is still exact; only the sign is left out).
- **Chronos for a text with no tempo indication**: the default of the chronos above.
- **Dotted gorgon**: ¾ + ¼ as Chrysanthos, or as Neanes.
- **A tie on the staff is written with the hyphen**: below or above.
- **Attractions (ἕλξεις)**: the attraction of Zo and how far it reaches, its moria, the Ke of the Legetos, and the attractions of each echos, each on only when ticked.
- **Three notes typed on the staff… become a petasti**: when Nenano reads a petasti from the staff.
- **Rests of the staff**: whether every rest of the staff is written as a Byzantine pause.
- **A character written over others**: whether the notes after it follow the characters or keep their pitch.
- **Phthorai from the staff**: whether Nenano suggests a phthora where many accidentals would otherwise be needed.
- **Sizes and heights** of the characters and martyriai, and whether the base of the echos and its pitch are shown by the initial martyria.
- **Keyboard and window**: whether the keyboard goes back to the score after a click, whether the palette starts note input, whether the window minimises when you work on another instrument.
- **Tenuto, accent, slurs** on the staff: try them on a scratch score first.
- **Accidentals, absolute moria**: the size of each yphesis and diesis.

## Tab Diagnostics {#diagnostics}

<div class="figure">

![](/img/en-tab8.jpg){.shot}

<p class="caption">Tab Diagnostics.</p>
</div>

Tests of what MuseScore lets a plugin do, for a scratch score with one note selected: the 72-moria accidental, tenuto, slur, the window, and the tempo indications (whether the chronos matches the staff and what tempo MuseScore plays). The report below can be copied and sent with a problem report.
