# Nenano — Byzantine Notation for MuseScore Studio — 1.0.2 (candidate; build 0.1.5.gpt)

Byzantine neumes (New Method) and staff notation, kept in step live, in both directions. Pitches follow the 72-moria tables, rhythms the γοργόν family, and the school is Gregorios Protopsaltes.

MuseScore's own time signatures and barlines are never changed. Byzantine barline glyphs are separate score marks.

## What changed in Nenano 1.0.2 (candidate build 0.1.5.gpt)

The engine checks pass. The stand-in window and MuseScore could not be run in this environment.

- Petasti without a multiplying sign keeps its 1:1:2 duration ratio. With a multiplying sign, the first two notes stay eighth notes and all added time belongs to the last note.
- A following gorgon shortens the petasti's total duration without changing its Byzantine spelling. Petasti combinations that still match the staff keep their spelling and slur.
- Palette digorgon and trigorgon fitting covers every note in the group. Their staff notes keep the expected triplet or quadruplet durations.
- The suggestion for an apostrophos with gorgon followed by an apostrophos offers both syneches elaphron and hyporoe with gorgon, with a separate glyph preview for each.


## What changed in Nenano 1.0 (build 0.1.3.cla)

**Install `NeanesBN.otf` again**: the font changed.

- The window's top line names the staff it works on; it said "No Byzantine staff" although a staff was active. The same mistake (the active staff compared as a number) also kept the tab Echos from showing the base of the selected passage's own initial martyria, and kept some "choose a Byzantine staff first" messages from appearing.
- On a leap of more than two octaves (characters stacked one above the other), a time sign below goes on the lowest part and a time sign above on the highest. Before, they all went on the character itself and could collide with the stacked part.

## What changed in Nenano 1.0 (build 0.1.2.cla)

**Icon**
- New icon: the oligon with kentima and the hard chromatic phthora of Di, from the Nenano initial martyria (as the Neanes icon uses the Second Mode's). In the window, MuseScore's plugin list and the remote palette's home-screen icon.

**Several notes selected** (dragged as a range, or picked one by one with Ctrl+click)
- Barlines, expressions, accidentals, phthorai and chroai go on every selected note. Before, notes picked one by one got it only on the first.
- A note that does not take that phthora or chroa is skipped, and the plugin says how many.
- A time sign goes only on the first selected note: a failsafe against a crash.

**Hyphen (ὑφέν)**
- It makes a tie only, never a slur.
- It no longer turns the two characters into one longer one. MuseScore's tie command, run while note input was on, wrote a new tied note over the second note; note input is now left first.
- Two notes of the same name that differ only by an accidental (a yphesis or diesis, or an attraction): the hyphen gives the note that is off the scale the scale's pitch, then ties them.
- If MuseScore does not make the tie, the plugin says so and leaves the note selected: T on the computer ties it.

**Remote palette**
- The Echos tab has the dialog "Choose initial martyria", as in the window: the eight echoi, each echos's initial martyriai with their signs, "Show diatonic phthorai", Cancel and Update.
- The Time tab has the chronos (ison = …), as in the window: the note values, the preview, Write it, Show on the score.
- Undo and Redo: if MuseScore does not carry them out from the plugin, the page says so.

## What changed in Nenano 1.0 (build 0.1.1.cla)

Checked in the stand-in (light and dark, all checks pass), in the engine tests, and with the page in a phone-sized browser. Not tried in MuseScore or on a real phone.

**Martyriai**
- The automatic martyria button (in Tones and in Custom martyriai), pressed on a character that already has a martyria after it, takes that martyria away. With the martyria itself selected, it takes it away too. Write this martyria always writes.
- New button **Delete martyria** in Custom martyriai: it only takes the martyria away. With none there, nothing changes and the plugin says so.
- Both work from the window and from the remote palette.

**Remote palette**
- The page now has the window's other tabs too: Custom martyriai, Echos, Instruments, Settings, Diagnostics. Only Remote palette is left out.
- The page reads them from the window's own controls, so it always shows what the window shows, and a change made on either side shows on the other.
- Left out on the page: the button that opens the initial-martyria dialog (the page has the full list instead), and Diagnostics' Minimise / restore and Copy report. The report text can be selected and copied on the device.

## What changed in Nenano 1.0 (build 0.1.0)

The plugin is now called **Nenano**. The window shows the release, 1.0; the build is 0.1.0. The folder is still `ByzantineNotation` and the settings files keep their names, so your settings carry over. Checked in the stand-in (light and dark, all checks pass), in the engine tests, and with the page in a phone-sized and a tablet-sized browser. Not tried in MuseScore or on a real phone.

**New**
- **Remote palette.** A phone, tablet or another computer on the same Wi-Fi works as a palette, by touch or mouse. It has the same three palette tabs as the window (Tones; Time · Expression · Bars; Accidentals · Phthorai), with the same buttons and the same shown and hidden cells, plus Undo and Redo.
  - Start it in the new tab **Remote palette** and scan the QR code. If Start does nothing, double-click `remote/start-remote-palette.bat` (macOS: `.command`).
  - It needs Python 3 on the computer (python.org).
  - The plugin window must stay open; it may be minimised. While the remote palette runs, the window is never brought up on its own: not by a tap, and not by selecting a note in the score.
  - On the device, "Add to Home Screen" keeps it as an app.
  - Local network only. Only a device that scanned the code can tap.
- Delete a beat count you made: right-click it → Delete this beat count. Neanes's 2 to 8 cannot be deleted. Where a deleted count is already written in a score, it stays.
- The plugin's icon, in the window and in MuseScore's plugin list.

## What changed in 0.0.13.3.cla

Checked in the stand-in (light and dark, all checks pass) and in the engine tests. Not tried in MuseScore. **Install `NeanesBN.otf` again**: it has the parallagi letters' new place and the figures of the beat counts.

**Fixes**
- **The tempo indication (ἴσον = …) does not touch the staff.** Setting, changing or deleting one only writes or takes away its text; the characters are read again against the notes already there. No note or rest is lengthened, shortened or moved, playback is not changed, and MuseScore's tempo markings are never touched. One Undo step each.
- **Half speed with ἴσον = ♩.** In 0.0.13 to 0.0.13.2, setting a ἴσον = … wrote the staff notes again at the new value's length (from ♪ to ♩ every note was doubled, so the music played at half speed under the same ♩ = 120). That rewriting is gone. Diagnostics has a new check, "Tempo indications": at each indication, the length of a one-beat character's note and the tempo MuseScore plays there.
- **The γοργόν goes where you put it.** The upper button writes it above, the lower button below (where the character takes it below; otherwise above, and you are told). Your choice stays when the note is spelled again or the character is changed. Placed by the plugin, it goes above a character that has its own ἀντικένωμα.
- **What you wrote stays when the plugin spells a note again**: the κέντημα on the right of the ὀλίγον, κεντήματα instead of an ὀλίγον, κλάσμα or ἁπλῆ, the γοργόν's place, and the signs with nothing on the staff (letters, crosses, ἕτερον, ἀντικένωμα, beat count). Before, a note anywhere in the text that could not be spelled exactly (a rhythm with no exact spelling) made the plugin give up your spelling around it, or everywhere. Characters of one note only; the πεταστή, its compounds and characters of two or more notes are not covered.
- **The martyria goes right after the selected character or staff note.** The plugin now reads the staff and MuseScore's selection right before placing it. Before, a note just entered, or a selection a new character had moved, put it after the character before.
- **The hyphen is only where the staff has the tie.** A tie taken away on the staff takes the hyphen with it; a hyphen with no ἴσον after it is not written, and you are told why.
- **The signs that sit on a character come before a barline or cross written after it**, so the font sets them on the character.

**New**
- **Tab "Tones" (Φθόγγοι):** the γορθμικόν and the πελαστικόν are taken out (they are letters of the lyrics).
- **The letters of the παραλλαγή stand above the character and a little to the left**, just clear of the character's own outline there, so a tall character lifts them.
- **Barlines and beat counts in separate palettes** in the tab Time · Expression · Bars. Barlines shown: right, double, θέσεως and top; the rest under "More". Beat counts shown: 2, 3 and 4; 5 to 8 under "More".
- **A beat count goes right after a barline**, in the line, not on a character. Select the character that carries the barline or the one after it. The previews are the numbers themselves.
- **"Create +" beside "More"** in the beat counts' palette makes a beat count of your own, with a preview like the others. It joins the ones shown and is kept for every score in its own file, `byz-beatcounts.json`, in the plugin folder (it stays when you unzip a new version over the folder). It replaces the box of 0.0.13.1.
- **The figures 0 to 9 of the beat counts are in the font**: 2 to 8 are Neanes' own, 0, 1 and 9 are drawn in the same style.
- Beat counts and parallagi letters written by 0.0.13.1 and 0.0.13.2 are read and written the new way.

## What changed in 0.0.13.2.cla

Checked in the stand-in (389 checks, all pass, light and dark) and in the engine tests. Not tried in MuseScore. **Install `NeanesBN.otf` again**: it has the stacked characters.

**Fixes**
- **The hyphen (ὑφέν) is a tie between two characters, each with its own note.** Before, a character with the hyphen and the ἴσον after it were written as one long note and read back as one character with a δίπλη. Now the two notes stay, and MuseScore's own tie joins them (inside the bar and over the barline). Taking the hyphen away takes the tie away.
- **With several characters selected, the hyphen goes on each but the last**, so it joins them and does not hang on to the character after them.
- **The plugin window opens every time.** Each opening gets its own window; a new one no longer waits for an older one and quits. Several windows show the same score and settings, so each follows what the others write.
- **A window closed with its ✕ ends**, as the Close button does; the minimise button minimises it.
- **A tie on the staff to a note that has a character of its own reads as hyphen + that character**, inside the bar too. A tie typed on the staff inside a bar, to a note without a character, is still one longer character, as staff notation ties over a beat.

**New**
- **Leaps of more than two octaves are stacked**: the next character above the one before (leaps up) or below it (leaps down), no longer joined by a hyphen. The hyphen is kept for the tie. Characters joined by a hyphen in an older version are still read as one. In the window their names are joined by " / ".

## What changed in 0.0.13.1.cla

Checked in the stand-in (386 checks, all pass) and in the engine tests. Not tried in MuseScore.

**Fixes**
- **What you wrote stays when a note is spelled again.** A κέντημα on the right of the ὀλίγον, κεντήματα instead of an ὀλίγον, a κλάσμα or an ἁπλῆ are kept when the note's length changes (longer or shorter), when a note near them is corrected, when a martyria is added, or after a paste. This covers characters of one note; the πεταστή, its compounds and characters of two or more notes are not covered.
- **A martyria no longer moves notes you did not touch.** In the plagal fourth on Γα (template 801), adding one raised F and G through the Νη ἕλξις. The ἕλξεις of each ἦχος are now off unless you tick them (below).
- **Tempo indications can go on any beat.** On a rest, on the beat after the text or on an empty staff, the indication is written on that beat; no text is needed first. A second indication no longer changes the first one. A character written after an indication on its own beat follows it.

**New**
- **Ἕλξεις, one tick-box each** (Settings, "Attractions, in development"): Ζω, Πα in the soft chromatic, Κε in the Λέγετος, and each rule of the ἦχοι (Β΄/πλ. β΄ Γα, Β΄ Κε, Γ΄ enharmonic, Δ΄ Πα, πλ. δ΄ Πα, Βου, Νη). All are off except Ζω. The Ζω ἕλξις acts in the diatonic genus only.
- **The hyphen (ὑφέν) is the tie.** It replaces "σύνδεσμος as a tie"; a tie over a barline on the staff is read as hyphen + ἴσον. Below by default; above in Settings. Palettes chosen before show the hyphen in place of the old button.
- **The σύνδεσμος (connecting ἕτερον) is a slur only.**
- **The plain ἕτερον** (under one character). Nothing is written on the staff.
- **Two crosses**: the cross after the character and the cross above it. Nothing is written on the staff.
- **Beat counts** (the number of beats of a bar, not bar numbers): Neanes' 2 to 8 in "Byzantine barlines and beat counts", and any number of your own in figures below it. Written by hand only. The Neanes font has no figures, so your own numbers are shown in another font.
- **Tab "Tones" (Φθόγγοι, Sunete)**, the former "Characters": the letters of the isokrates, the letters of the παραλλαγή, and the γορθμικόν and πελαστικόν. Nothing is written on the staff.
- **Tab "Time · Expression · Bars"**, the former "Time · Expression". The expression buttons show the new signs.

## What changed in 0.0.13.cla

Checked in the stand-in (362 checks, all pass, light and dark) and in the engine tests. Not tried in MuseScore. **Install `NeanesBN.otf` again**: it has a new letter (ν′) and new placements.

**Writing where you select**
- **A character from the palette goes on the rest you select**, in any bar. The rests before it stay as a gap with no sign. Before, it was drawn back to the end of the text.
- **An initial martyria goes on any rest of the same voice**, in any bar and on any beat. The character you write next goes right after it.
- **A note you have just entered and still have selected is that note's character.** Before, a φθορά or time sign from the palette went to the character before it. This looked like "some φθοραί cannot go on Γα".

**Nothing moves after a change**
- **Time signs never push or pull what follows.** A sign that adds time writes over the characters after it. A sign that takes time away leaves a pause, or a rest with no sign when it is not a whole beat.
- **The same rule applies to overwriting.** A syneches elaphron (or any character) written over selected notes counts the time it takes from the character before it.
- **A character deleted with the plugin's Delete leaves a pause**, as MuseScore's Delete does. At the end of the text it is taken away.
- **"The notes after it keep their pitch" now covers more edits**: time signs, deleting and overwriting. A passage pasted into the score already kept its pitches.
- **Accepting the syneches elaphron suggestion no longer adds a bar** at the end of the score.
- **A homalon or syndesmos slur goes into the same undo step as its notes**: one Undo for one edit.

**Tempo indications (ἴσον = …)**
- **The chronos is in tab Time.** Pick a value (𝅗𝅥, 𝅗𝅥., ♩, ♩., ♪, ♪., 𝅘𝅥𝅯) and watch the preview, then press "Write it":
  - with nothing or the first character selected, it applies to the whole text;
  - on another character, it applies from that character on (mid-score);
  - on a tempo indication, it changes that indication's value.
- **The characters stay and their notes take the new length on the spot.** Two-note characters stay two-note characters.
  - If the part up to the next indication gets shorter, rests fill it, so nothing after that indication moves.
  - If it gets longer, what follows moves on.
- **On the score it is a staff text "ἴσον = ♩".** "Show on the score" hides or shows these texts. Delete removes a selected indication, and the characters after it go back to the earlier value.
- The Settings box is now only the chronos for a text with no indication.

**Signs**
- **The soft chromatic φθορά of the upper Νη has its tick**, with the letter ν′.
- **ὑπορροή**: the φθορά of its first note goes above, the one of its second note goes below. This is the one exception to "φθοραί above". It also applies to the ὀλίγον and πεταστή with ὑπορροή.
- **The initial martyria is raised 3.5 staff spaces** (it was 3).
- The κλάσμα on the πεταστή was already written below only (Neanes's rule), so it is unchanged.

**The ἕλξεις of each ἦχος** (Efthymiadis, *Ἡ Ὀκτάηχος*), besides Ζω, the soft chromatic Πα and the Λέγετος Κε:
- Β΄ and πλ. β΄ (soft chromatic): Γα +4 when the melody goes up from it.
- Β΄: Κε −2 at the top of an ascent.
- Γ΄ (enharmonic): Βου, Κε, Πα′ +2 going up.
- Δ΄: Πα +6 going up (not in the Λέγετος).
- πλ. δ΄: Πα +4, Βου +2, Νη +4 going up.

They follow the ἦχος of the section. A box in Settings switches them off. Left out until you check the pages: πλ. δ΄ Γα and Ζω′ (p. 441) and the Βαρύς ones (pp. 422–423).

## What changed in 0.0.12.7.cla

Built on 0.0.12.6.cla. Checked with the engine tests (all pass) and the stand-in (335 checks, all pass, light and dark); not tried in MuseScore. **Install NeanesBN.otf** from the plugin folder for this version.

- **A character you wrote stays when the notes around it change.** When a note no longer fit its character, the plugin used to give up your spelling for the three characters before it as well, so transposing the notes after an ὀλίγον with κεντήματα turned it into two ὀλίγα. Now only the character that no longer fits is read again; its neighbours only if that is not enough.
- **The palette writes over, as MuseScore does.** A character chosen with notes or characters selected starts at the first of them and writes over as many beats as it lasts: two notes selected and a character of two notes of the same length replace them; with other lengths it replaces what it reaches, and what is left of the last one becomes one pause. Nothing after it is pushed. A pause chosen from the palette keeps its own rule.
- **New setting: after a character written over others, the notes after it** either follow the Byzantine characters (as before, the default) or keep their pitch on the staff, and then the characters after it are read again. Either way it is one undo step.
- **The συνεχὲς ἐλαφρόν is suggested, not written for you.** Where an ἀπόστροφος with a γοργόν is followed by an ἀπόστροφος (a quick step down, then a step down), a bar above the tabs offers it: "Write it" writes one συνεχὲς ἐλαφρόν (one undo step; the time sign of the second ἀπόστροφος goes on its ἐλαφρόν, an ἁπλῆ becoming a κλάσμα), "No" keeps the two ἀπόστροφοι and that place is not suggested again. Its ἐλαφρόν never takes a sign that divides time (γοργόν, ἀργόν families: greyed in the palette, and not written), only the ones that multiply it (κλάσμα, ἁπλῆ, διπλῆ …); its ἀπόστροφος takes none.
- **A φθορά stands on its character, above the time signs.** Written after a κλάσμα, γοργόν, ἀργόν or κορωνίς above the character, it now sits on top of that sign, centred on it, and the letter of a soft chromatic φθορά sits on top of the φθορά, a little smaller. Before, the φθορά was drawn far to the right and high (the font's raised glyph has no anchor on simple characters), and the letter on the other side. This needs the plugin's own copy of the font, **Neanes BN** (`NeanesBN.otf`): **install it** (see "The Neanes BN font"). Scores written before are written again with it when the plugin reads them.
- **A φθορά goes above the character only** (canonical). The setting "written above / below" is gone; a φθορά below in an older score is kept as it is.
- **The γοργόν below** the character is in the palette (Time · Expression, "Time signs that divide the time"), greyed on characters that do not take it. The γοργόν stays where you put it when a φθορά is added.
- **A φθορά on each note of a character of two notes** (as Neanes's second φθορά): the note you select on the staff decides, or, with the character selected in this window, the buttons "On its first note (…)" / "On its second note (…)" above the φθοραί. The second one is written above, in its own place. On ὀλίγον καὶ κεντήματα the first place is the κεντήματα's note and the second the ὀλίγον's, so e.g. a γενικὴ ὕφεσις on the ὀλίγον's Κε and an enharmonic φθορά on the κεντήματα's Ζω can stand together. Neanes has this place on the characters with κεντήματα above and the συνεχὲς ἐλαφρόν; Neanes BN adds it on all the others of two notes (κεντήματα below, with ὑψηλή, the ὑπορροή, two ἀπόστροφοι, ἴσον with ἀπόστροφος), beside the note it acts on. The φθοραί offered are worked out from the note as written (a staff that does not match it yet no longer greys them).
- **Every combination with κεντήματα slurs its κεντήματα** to the note before them (one breath): within the character, or, for the κεντήματα below the ὀλίγον, to the character before. Written in the same undo step as the notes, where slurs are written at all (Settings "slurs", after the slur test in Diagnostics), and taken away when the character changes.
- **The initial martyria: χρόαι and the enharmonic φθορά only where the base is their own note** (Ζυγός and Κλιτόν on Δι, Σπάθη on Κε or Γα, the enharmonic on Ζω, Βου or Γα); diatonic and chromatic φθοραί on any base.
- **The initial martyriai stand higher than the neumes** (new setting, 3 staff spaces above them), and one you moved yourself stays where you put it when the ἦχος changes or a φθορά is put on it.
- The φθοραί greyed in the palette are worked out again when the initial martyria changes (they could stay as for the previous ἦχος).
- Translations: the Romanian of the new strings; Greek: Ἀκύρωσις / Ἐπικύρωσις in the dialog, and other wording.

## What changed in 0.0.12.6.cla

Built on 0.0.12.5.gpt. Checked with the engine tests (all pass) and the stand-in (304 checks, all pass); not tried in MuseScore.

- **Typed ♬♬♪ is one πεταστή again.** The characters the plugin writes while a beat is still unfinished no longer stop the figure. A character you placed yourself on the first note stays as written, and the πεταστή is shown under it as "also possible".
- **Undo:** only MuseScore's own undo/redo signal counts as an undo (without that signal, only the step the plugin just wrote). A note typed again where you deleted it, or typed right after Ctrl+Z, gets its character and time signs at once.
- **Κε in the Λέγετος** is lowered on template 403 (Δ sign) as on 404.
- **Rests stay apart from the Byzantine text.** A staff rest of whole beats is a gap: no pause is written, and its time is kept, so nothing moves. A Byzantine pause is written only where you write one, where a note was deleted in the middle of the text, or with the new setting "write a Byzantine pause for every rest" (off by default). Emptying a whole measure leaves no pauses in it. A rest inside a beat that has notes stays a pause, because the γοργόν needs it.
- **Koronis ⇄ fermata** in both directions: putting either on gives the other, and taking either off removes the other. A fermata deleted on the staff is not put back.
- **The text is raised** above the staff in both modes (new setting, 1.5 staff spaces by default), so the martyriai clear the staff lines. In Byzantine only, the old 1.5 lowering becomes 0, since the staff has five lines again.
- **A closed window opens again** from the Plugins menu. A closed window used to keep its claim and answer in place of the new one, so nothing opened until MuseScore was restarted.
- **A φθορά or χρόα on the initial martyria**, the first one or a change of ἦχος in the text. Select it and click a φθορά or χρόα: it is written above the note of the base and acts for its section. The characters stay and the notes take the new sound. The same button takes it off. It is kept in the score, and Undo works.
- **Choosing the initial martyria** in a dialog like Neanes's: the eight ἦχοι on the left, their initial martyriai as written on the right, the "Show diatonic phthorai" option, and Cancel / Update (double-click also chooses). The Echos tab shows the current one, with a button that opens the dialog.
- Diagnostics: the report no longer stops at the 72-moria check.

## What changed in 0.0.12.5.gpt

This version restores the staff-to-text matching rule from 0.0.11.5: a written character is retained while it still reproduces the staff pitches and durations. When a staff edit makes it stop matching, the Byzantine character and time signs are recalculated from the staff. Selecting a palette character replaces the selected character, then recomputes the staff pitches for it and the following text. This build has not been run in MuseScore or the bundled stand-in.

- The Time tab now displays and handles the Byzantine barlines category. All 12 MeasureBar glyphs from the bundled font are available. They are text marks and never alter MuseScore barlines.
- Staff edits re-evaluate both character shapes and timing signs; a compound character stays when it still accounts for the staff exactly.
- Selecting a character from the palette replaces the selected character and recomputes staff pitches across the remaining Byzantine text.
- Koronis/fermata pairing, reversible Byzantine-only appearance, per-voice configuration, rest overwrite handling, and single-window wake-up from 0.0.12.anti.gpt remain in this version.

## What changed in 0.0.12.anti.gpt

This build continues the unfinished 0.0.12.anti work found in the Antigravity folder. It has not been run in MuseScore or in the stand-in after these changes; the behaviour below needs checking in MuseScore before release.

- Fermata (Koronis) is available in the Expression palette and is paired with a real MuseScore fermata: adding either mark creates the other at the same note.
- Byzantine barline glyphs are in their own category inside the Time tab. They are score text marks and do not change MuseScore barlines.
- Byzantine only paints staff notes and their notation white, hides the staff lines while retaining five lines in the staff type, and saves the previous note appearance in score metadata for restoration.
- Instrument rows identify voices separately, so a voice's Byzantine text and initial martyria can be configured independently. The staff-line display remains shared by voices on the same staff.
- Reopening the plugin while its window is minimized requests the existing window to restore instead of immediately starting a second instance. Notes overwritten by a longer character placed on a short rest are consumed only for the duration needed; any leftover part of a longer note becomes a pause.
- The Petasti reading option now shows one sixteenth-note symbol and one eighth-note symbol.
- The score remains the source of the neume spelling. Existing glyphs, including compound characters, fermata, time signs, accidentals and Byzantine barline marks, are read back from the score; spelling mismatches are presented in the plugin window.

### Known limits for this build

- The bundled stand-in and engine checks predate 0.0.12.anti.gpt and do not verify these changes.
- Exact restoration of note colours depends on the stored per-voice score metadata. Scores already painted white by the unfinished 0.0.12.anti build have no saved pre-change colour snapshot, so their original colours cannot be inferred.
- The instance wake-up hand-off and mode switching across multiple voices have not been verified in MuseScore.
- The existing README sections below still describe earlier 0.0.11 behaviour and historical features; use the version-specific notes above for this build.

## What changed in 0.0.11.5

- **The box "Intervals ±2 octaves (experimental)" is gone** from the palette. It did nothing useful; it will come back when we have a way to do it. (The joining code is still in the plugin, with no button.)

## What changed in 0.0.11.4

Tested in the stand-in (280 checks), not in MuseScore.

- **Snap to scale now also checks the accidentals on the staff.** Besides taking the accidentals off the text, it writes every note of the staff again as the accidental style in Settings writes it (Gould's arrows, Wyschnegradsky's twelfth-tones, or none), so a staff that was written in another style, or by hand, ends up with the right sharps and flats with arrows. It acts on the whole staff, from either Snap button. Notes inside a tie are left alone.

## What changed in 0.0.11.3

Tested in Node and in the stand-in, not in MuseScore.

- **A χρόα on a martyria inside the text** (not on an initial martyria yet). Select the martyria and click Ζυγός, Κλιτόν or Σπάθη: it goes after the martyria, acts from the note the martyria names, and the martyria itself shows the sign that note has in the χρόα. The same rules as on a character: Ζυγός and Κλιτόν only where the martyria names Δι, Σπάθη on Κε or Γα (greyed otherwise); "No phthora" or the same button again takes it off.
- **The martyria signs of the hard chromatic φθορά:** the note that takes the hard chromatic φθορά of Πα has the curly sign, the next the other, and so on, alternating. The note that takes that of Δι has the other sign, then the curly one, and so on. This holds in every octave: with the φθορά of Δι on the upper Πα′, Πα′ now has the Δι sign and the signs go on alternating from there. (Before, the sign came from the note's place in the octave, which flipped it in the upper octave.) Scales that come from an initial martyria are unchanged.
- The notes themselves are unchanged: a φθορά of Δι on Πα′ still reads Πα′ as Δι′.

## What changed in 0.0.11.2

Tested in Node and in the stand-in, not in MuseScore.

- **The χρόαι: Ζυγός, Κλιτόν, Σπάθη**, with the intervals and martyria signs as Mike gave them (checked by Panagiotopoulos and Paschalidis). They are in the **Accidentals · Phthorai** tab, in a section "Chroai" below the φθοραί. Each is written over a character like a φθορά (above or below, as the φθορά setting says) and is read back from the score.
  - **Ζυγός** stands only on **Δι**; the pentachord is Νη–Δι: Νη (Δ) 18 Πα (curly hard chromatic) 4 Βου (Ζυγός) 16 Γα (curly hard chromatic) 4 Δι (Ζυγός).
  - **Κλιτόν** stands only on **Δι**: Νη (Δ) 12 Πα (Δ) 14 Βου (Α) 12 Γα (Λέγετος) 4 Δι (Νανά).
  - **Σπάθη on Κε**: Γα (Νανά) 20 Δι (curly hard chromatic) 4 Κε (dotted Α, the Σ) 4 Ζω (Νανά) 14 Νη′ (dotted Δ, one tick).
  - **Σπάθη on Γα**: Πα (dotted Δ) 14 Βου (dotted Α) 4 Γα (Νανά, the Σ) 4 Δι (the other hard chromatic sign) 20 Κε (curly hard chromatic).
  - On any other note the button is greyed. The ends of every pentachord are the diatonic notes, and the note the χρόα stands on keeps its place.
  - A χρόα works **only in the octave it was placed in**: for the upper Δι it has to be placed on the upper Δι. Beyond its pentachord the diatonic follows. It lasts until the next φθορά or initial martyria; a φθορά (or "No phthora") takes it off. The martyriai inside it show the signs above.
  - A χρόα on a martyria: 0.0.11.3. Not built: on an initial martyria.
- **"Snap to scale" is also in the Accidentals · Phthorai tab**, at the top, with the same action and tooltip as the one in the Characters tab.

## What changed in 0.0.11.1

Tested in Node and in the stand-in, not in MuseScore.

- **Diatonic φθοραί are not limited any more.** A diatonic φθορά on another note only transposes: the note keeps its sound and is sung as the φθορά's note, and the scale goes on from there for as long as the text goes, until another φθορά or an initial martyria. It no longer returns to the scale before it after a few notes. Nothing else changed: hard chromatic, soft chromatic and enharmonic φθοραί keep their systems, and the general diesis and yphesis their one note.

## What changed in 0.0.11

Tested in Node (the engine) and in the plugin's stand-in for MuseScore (the window's logic). Not yet tested in MuseScore itself; this is the first version with the new way of writing, so test that part first.

- **The ἦχος list (Echos tab) has a double line in each ἦχος.** Above it, the variants Efthymiadis (*Ἡ Ὀκτάηχος*, pp. 362–453) gives; below it, the Neanes variants he does not give (templates 104–107, 302, 405, 406, 502, 504, 505, 601, 604, 703, 704, 802–805). Nothing is hidden or removed: the lower ones are still selectable and work as before.
- **The ἕλξις of Κε in the Λέγετος** (template 404, the Λέγετος sign; the Δέλτα sign, 403, is untouched for now). Κε is lowered 2 moria, so that Βου–Κε is a perfect fourth (30 moria, not 32), only where the melody comes up to Κε and then goes back down. If the line goes on above Κε, or Κε is reached from above (Ζω → Κε → Δι), Κε keeps its diatonic place. A repeated Κε does not break the rule (the notes before and after it that differ decide). A written accidental or "no attraction" on the Κε switches it off, as for Ζω.
  - Settings has a box for the amount (default −2, 0 = no attraction), under the one for Ζω.
  - The tooltip says "attraction of Ke (Legetos)", and a note says what the text would sound without it.
- **A new way of writing characters from the palette.** The selected beat is where the next character goes, as in MuseScore's note input.
  - A character clicked in the palette is written **on** the selected beat, over the character there; it is no longer inserted after it. It keeps the marks of the character it replaces (time sign, γοργόν, accidental, φθορά, βαρεῖα). Over a character of the same length nothing else moves. A character of two notes written over one pushes the rest of the text one beat later (the martyriae go with their characters).
  - After it is written, the selection is on the next beat. After the last character the cursor stands on the beat after it (it is shown as a "+" chip), and the next character goes there.
  - With the initial martyria selected, the character goes at the start.
  - **Pauses:** a shorter pause over a longer one leaves the rest of the time as one pause; a note over a pause leaves what is left of the pause as one pause; a longer pause takes the pauses after it, and the note after them stays; a pause too long for the room there steps down to what fits.
  - A time sign, accidental, φθορά or other mark clicked while the cursor stands on the beat after the last character goes to that last character.
  - The two choices "Write the next / Change the selected" are gone, because the selected beat now decides. The box **"Intervals ±2 octaves (experimental)"** is what is left of the options: the next character you click is added to the selected one, joined by a ὑφέν.
- **A φθορά on a martyria inside the text.** Select a martyria and click a φθορά in the palette: it goes over the martyria, shows on its chip, and acts on the note the martyria names from there on, as the same φθορά on that character would. The martyria's own sign follows it (a martyria inside a soft chromatic φθορά takes the soft chromatic sign). The notes after it change on the staff. The same φθορά again, or "No phthora", takes it off. Read back from the score, the φθορά belongs to the martyria and the character before it is not given one. It is always written above; the "above or below" choice is for characters.
- **Romanian is complete.** Every string of the window now has its Romanian text (the 60 that were left in English are done).
- **The Neanes font and its installation are described from scratch** in this README (section "The Neanes font"), and a section "Known differences from the books" lists what the plugin does otherwise than the sources (Tritos and ordinary Βαρύς, the ἦχος list, the ἑλξεις, the Λέγετος).
- **`CHANGELOG.md`** is in the plugin folder: every version since 0.0.1.
- **Clicking a character while the score is playing: not changed.** From MuseScore's source the selection should move the playback position, as the arrow keys do, unless loop playback is on. I could not check this in MuseScore. If clicking during playback does not follow, tell me exactly what you see.
- **Not built, still planned for this version's line:** the χρόαι (ζυγός, κλιτόν, σπάθη) and martyriai that carry one (waiting for your list of intervals and signs, which was lost and has to be sent again); a φθορά on the initial martyria (the one that begins a text or a new ἦχος); staff rests shown as gaps in the Byzantine text, with an optional automatic filling of rests (they are still shown as pause chips); a pause that stops at the barline.

## What changed in 0.0.10.5

Tested against the plugin's stand-in for MuseScore, not yet in MuseScore itself.

- **The base of the ἦχος belongs to its own initial martyria.** "The base of the echos is written as" (Echos tab) acts on the passage of the selected initial martyria only, up to the next one; the other initial martyriai and their passages are not touched. The choice below it decides: the characters stay and the notes move, or the notes stay and the characters are read again. Each initial martyria keeps its own base in the score, and its base line shows it.
- **With several characters selected**, the base changes for them only: a new initial martyria with the new base at their start, and right after them the initial martyria in force before (the notes after the passage stay as they were).
- **Clicking a character in the window selects its note in the score, visibly.** MuseScore 4 draws a selection a plugin makes only at its next command, and a command that changes nothing still leaves an undo step; so the selection is moved one note on and back, as the arrow keys do. It ends on the note you clicked.
- **The underline of a wrong custom martyria** no longer runs through its lower ticks (only the letter and sign are underlined).
- **The letters of the soft chromatic φθοραί in the palette** are on the left, where the font puts them in the score.

## What changed in 0.0.10.4

Tested against the plugin's stand-in for MuseScore, not yet in MuseScore itself.

- **Clicking a character in the window selects its note in the score** again. The note is now selected before anything else the window does; if MuseScore does not take the selection of a single note, the chord is selected as a range, and the Diagnostics report says so.
- **κλάσμα below**: greyed on the characters that take the κλάσμα only above (Neanes' tables: the ὀλίγον, the ἴσον, the ἀπόστροφος and others), where the font has no place for it below. Its button is drawn on a πεταστή.
- **Custom martyriai, the ticks**: the ticks above are the font's own tick, the same size as the one on its "high" letters. The ticks below are lowered and smaller, on the left; they reach the lower part of a letter that stands below its sign (MuseScore cannot put a character lower than that).
- **The base of the ἦχος, in the Echos tab**: "The base of the echos is written as" with the two boxes (note and octave); Πα follows and is shown beside them. "Πα is written as" is gone from Settings. Flats were added to the notes (D♭, E♭, G♭, A♭).
- **The base line in the score in Greek**: "βάσις: …".

## What changed in 0.0.10.3

Made from your φθορά sheet and your answers of 5–6 December. Tested against the plugin's stand-in for MuseScore, not yet in MuseScore itself.

- **Every chromatic φθορά holds a limited system, below and above the note it is sung as; a diatonic one is not limited.**
  - Hard chromatic: a pentachord each way. The sign of Πα: 6 20 4 12 up, 4 20 6 12 down. The sign of Δι (the top of a tetrachord): 12 6 20 4 up, 4 20 6 12 down. On a written Πα the sign of Δι is read as Δι. The sign of Πα on Κε: Κε stays Κε, chromatic both ways.
  - Soft chromatic: within Νη–Νη′, as far as your rows go for each letter (ν: 4 notes up; Β: 2 down, 4 up; Δ: 4 and 4; Ζ: 4 down, 2 up; π: 1 down, 4 up; Γ: 3 down, 4 up; κ: 4 down, 3 up; ν′: 4 down, 1 up). The ἕλξις of Πα is applied as before, when the line goes down to Νη.
  - Diatonic: **not limited** (0.0.11.1). It only transposes, and holds until another φθορά or an initial martyria.
- **Beyond a system, each note keeps its natural diatonic place**, also where the system ends off it (e.g. the sign of Πα on Κε: Κε–Βου′ is 42 moria, the diatonic 40; Γα′ stays where the diatonic puts it).
- **The soft chromatic φθοραί, eight of them, with their letter**: ν, Β, Δ, Ζ (the sign of Δι) and π, Γ, κ, ν′ (the sign of Πα). The letter names the note the written note is sung as. In the score it is the font's own note indicator, which Neanes places above the character (it has one ν, so ν′ is told apart by the sign). All eight are offered on any note. Scores from before 0.0.10.3 read their soft chromatic φθοραί as Δ and π.
- **Buttons greyed where the sign does nothing**: the enharmonic φθορά outside Ζω, Βου, Γα; the γενικὴ ὕφεσις outside Κε; the γενικὴ δίεσις outside Γα; the φθορά of the lower Νη on the upper Νη.
- **The enharmonic φθορά, the κλιτόν and the σπάθη alter only their own octave.** (To be revisited.)
- **Suggestions**:
  - only where a note drifts visibly from the active ἦχος: more than 3 moria on a 12-EDO staff, 2 on a 24-EDO one, 1 on a 72-EDO one;
  - every φθορά that fits is listed, the equal ones first, the weaker ones below;
  - **Try** writes it for a playback test and keeps the suggestion open; another Try starts again from what you wrote;
  - **Agree** keeps what was tried (or writes the first one); **Disagree** gives back what you wrote. Either closes it, and the passage is not suggested again;
  - each Try is one undo step of its own;
  - suggestions can be switched off for one score (Settings, or the button in the suggestion).
- **New tab: Custom martyriai.** One large button for each part (ticks, letter, sign; from the top down when the letter is on top, the other way when it is below), each dropping down its own choices, and a large preview on the right. "Write this martyria" puts it right after the selected character. It is kept as built; if its letter or octave is not the note reached there, it is underlined (the sign is not checked yet). The ticks: one per octave above, on the right; one per octave below, on the left and low.
- **"Martyria (automatic)"**: the martyria button, in the Characters tab and in the new tab.
- **κλάσμα below**: its own button in the time signs.
- **Time and Expression in one tab.**
- **The example passage is gone from the Diagnostics tab** (and its file from the plugin).
- **Keys in the window**: Space plays and stops; N turns note input on and off, as in the score. Esc is no longer taken by the window.

## What changed in 0.0.10.2

Made from your answers to the list of open items. Tested against the plugin's stand-in for MuseScore, not yet in MuseScore itself.

- **Each genus holds in its system; the diatonic follows beyond it** (your answers 3 and 5).
  - The soft chromatic holds in its diapason Νη–Νη′.
  - The hard chromatic φθορά of Πα is also that of Κε. It makes a pentachord upwards (6, 20, 4, 12); above it the diatonic follows (Κε 10 Ζω 8 Νη′ 12 Πα′), with the ἕλξις of Ζω.
  - The hard chromatic φθορά of Δι is also that of the upper Πα. It makes a pentachord downwards.
  - The πλ. β΄ (hard chromatic) ἦχοι hold in the diapason Πα–Πα′.
  - A second φθορά of the same genus where the first one ends carries the system on (for example the hijazkar).
  - The ἕλξις of Πα applies in another octave only where a soft chromatic φθορά sets that octave's system.
- **Νενανώ** has no φθορά or scale of its own: the πλ. β΄ scale from Δι, without transposition (Δι 12 Κε 6 Ζω 20 Νη′ 4 Πα′). The φθορά that was "hard chromatic of Δι (Nenano)" is now the hard chromatic φθορά of Δι (and upper Πα).
- **The γενικαί** (your answers 11 and 12):
  - They alter the Βου below Γα, or the Ζω above Κε, in the octave where they are written only, and keep the genus.
  - Off their note they do nothing, and the chip says so. The enharmonic φθορά off its notes does nothing either.
- **The martyriai** (your answer 13) show the note as written, with the sign of the note it is sung as, in the genus that holds there: chromatic signs inside a chromatic system, diatonic signs beyond it (Chrysanthos §252). In the enharmonic the signs are diatonic.
- **φθοραί suggested from the staff** (your item 30): only where the φθορά is on one of its own notes, or alters its note, up to four notes back. A transposition is never suggested, so the hijazkar from D in the βαρύς now gets the hard chromatic φθορά on D.
- **A φθορά and a κλάσμα or γοργόν on an ὀλίγον** no longer overlap: the φθορά is written higher. This was measured on the Neanes glyphs for every character of one note.
- **On a character of two notes, the note you select on the staff decides where the φθορά goes** (your item 14). This covers ὀλίγον with κεντήματα and its family, ὑπορροή and its compounds, and the running ἐλαφρόν. Selected in this window, the character takes the place chosen in the tab.
- **The Echos tab is simpler** (your item 21):
  - With an initial martyria selected (or nothing, or the first note of the text), a choice in the box changes that martyria.
  - With any other note or rest selected, a new initial martyria goes right there, and the others stay.
  - The section about a change of echos inside the text is gone.
- **"Base: …" is under the initial martyria**, smaller and in italics (your item 22). Martyriai written by 0.0.10.1 on one line are rewritten once.
- **The accidentals are in one section, and the φθοραί with the γενικαί in one** (your item 25).
- **Any change of a setting pauses MuseScore's playback first.** A new accidental style rewrites the staff at once (your item 20): before, the setting changed but the notes kept the old signs. Notes you spelled yourself keep their spelling.
- **Gould's arrows are the default accidentals.** Your setting is switched to them once, and you can change it back in Settings.
- **The window** (your item 19):
  - It remembers its size after you close and reopen it. Before, the saved size was thrown away when the settings were read.
  - The tabs go on to a second line on a narrow window, and the window can now be as narrow as 480 pixels.
  - The Settings and Instruments rows shrink with the window.
- **Keys in this window** (your extra note):
  - **Space** plays and pauses, as in the score.
  - **N** always turns note input on. It never turns it off, because after a character from the palette note input is already on. N in the score turns it off then, which is why it seemed to need two presses.
  - **Esc** works as in the score.
  - The drop-down boxes no longer take the keyboard.

### Item 6 sheet

`Item 6 initial martyriai with a phthora 0.0.10.2.md` (sent with this version) has one table for each of the 11 ἦχοι whose initial martyria carries a φθορά, with the 0.0.10.1 numbers beside them. It is generated by `scripts/martyria_fthora_sheet.js`.

## What changed in 0.0.10.1

- **Accidentals and φθοραί share one tab**, "Accidentals · Phthorai": the ὑφέσεις and διέσεις first, then the φθοραί with their above/below choice. **Expression** (βαρεῖα, ψηφιστόν, ὁμαλόν, …) has its own tab next to it. The tabs after them did not move.
- The review sheet says plainly which note its moria are counted from (Πα), and gives the steps of the γ΄ papadic one by one.

## What changed in 0.0.10: φθοραί

Nothing here has been tried in a real MuseScore yet; it was tested against the plugin's stand-in for MuseScore.
Items marked *provisional* wait for confirmation (see "Review sheet" below).

- **The φθοραί.** A new tab, **Φθοραί**, after Accidentals · Expression (in 0.0.10.1 they moved into the Accidentals tab): the 8 diatonic, the 4 chromatic (soft and hard chromatic of Πα and of Δι), the enharmonic, and the γενικὴ δίεσις and ὕφεσις.
  1. Select a character (or several) and click a φθορά. The same φθορά again takes it off; **No phthora** takes off any φθορά.
  2. **Written above / below the character.** On a character of two notes this decides which note the φθορά acts on (rules 16 and 93). For example, ὀλίγον with κεντήματα: below, the ὀλίγον; above, the κεντήματα.
  - A φθορά lasts until the next φθορά or a new initial martyria. An accidental (ὕφεσις, δίεσις) still lasts for its own note only.
  - **On its own note** a φθορά changes the genus there; the new scale stands in its usual place (μεταβολὴ γένους).
  - **On another note** it transposes: that note keeps its pitch, is sung as the φθορά's note, and the scale goes on from it (Chrysanthos §385). This covers the changes of ἦχος, system, note and scale.
  - **The enharmonic φθορά:** on Ζω, Ζω −4 moria; on Βου, Βου −4; on Γα, the Βου below +2.
  - **The γενικὴ δίεσις** (on Γα) raises the Βου below by 2 moria. **The γενικὴ ὕφεσις** (on Κε) lowers the Ζω above by 4. Both keep the genus. Put elsewhere, they act the same way and the character is marked "not its usual place".
  - The martyriai after a φθορά show the note as it is sung, with the sign of its genus.
  - The chips show the φθορά under the character and what it does in the tooltip ("change of genus", "transposition: this note keeps its pitch and is sung as …"). They also show the note as it is sung after a transposition.
  - *Provisional:* the chromatic φθοραί (which notes are their own) and the scale of the hard chromatic of Δι (νενανώ).
- **The soft chromatic in its place.** It is fixed at Δι, as you described the β΄ ἦχος: Κε 4 moria below the diatonic Κε, the other notes as in the diatonic. Before, it was placed from Πα and came out wrong.
- **The ἕλξις of Πα** (soft chromatic). Πα is diatonic and is lowered by 4 moria only where the melody goes on down to Νη. Κε is always at its soft chromatic place. *Provisional:* it applies in every octave.
- **φθοραί suggested from the staff.** When notes typed on the staff need accidentals that one φθορά would make unnecessary, a line above the tabs offers it: **Show**, **Accept**, **Decline**. You can go on working without answering.
  - **Accept** writes the φθορά in one undo step. The notes stay as you wrote them, and the characters are read again with it: their accidentals go, and the cents follow the new scale.
  - **Decline** (or Undo after Accept) means that passage is not offered again. This is kept with the staff in the score.
  - Settings → "Phthorai from the staff": **ask** (default), **write it at once** (Undo takes it back), or **never**.
  - How a suggestion is chosen: at the first note that does not fit, every φθορά is tried on it and on up to three notes before it. One is offered when it explains at least two more notes than the reading without it. A Ζω lowered by its ἕλξις, or a Πα by its ἕλξις, fits and needs nothing.
- **The φθορά of an initial martyria now acts**, like any φθορά. Before, it was ignored. It acts on the base note standing in its diatonic place. This changes the γ΄ papadic and πλ. δ΄ heirmologic (Γα sung as Νη), the πλ. α΄ "as from Pa", pentaphonic and minor ἦχοι, the βαρὺς enharmonic and pentaphonic, the πλ. δ΄ from Πα, the α΄ tetraphonic soft chromatic (Κε stays A4) and the β΄ heirmologic from Βου (Βου stays E4 −33¢). The "Base:" line follows. *To be confirmed.*
- A φθορά written in the score is kept when the score's own spelling of the character is kept.
- Romanian: everything new is translated (ftoră, ftorale, diez general, ifes general).

### Review sheet

`Review 0.0.10.2 scales and phthorai.md` (sent with 0.0.10.2; first sent as 0.0.10.1) lists every scale, every ἦχος and what each φθορά does on each note, as the plugin computes them, with the open questions. It is generated from the engine by `scripts/review_sheet.js`.

## What changed in 0.0.9.3

- **A new initial martyria inside the text (a change of echos).** Echos tab → "A change of echos inside the text":
  1. Select the character where the new echos begins (in the window or in the score).
  2. Click **New initial martyria at the selected note**. A martyria is written in the score at that note; the first one is not touched. The notes stay, and the characters after it are read from its base.
  3. Choose its echos in the box at the top of the Echos tab. The box always works on the part of the text where the selection is, from its initial martyria to the next one. "The characters stay / the notes stay" applies as for the first one.
  - Each initial martyria has its own chip in the text. Selecting it opens the Echos tab; **Delete** on it (or **Remove the initial martyria of this part**) removes it, and the notes stay.
  - Each part is read in its own scale, and the ἕλξις of Ζω looks no further than the next initial martyria.
  - When the plugin rewrites the notes before it, the martyria moves with its character. Undo and redo move it too, because its place is read from the score.
  - If you change the notes before it in MuseScore itself, the change of echos is wherever MuseScore leaves its martyria in the score; check it after such edits. A martyria you delete in the score removes the change.
- **The window can be resized.** Drag its edges; it can be made larger, or smaller down to 720 × 440, and it reopens at the size you left it.
  - MuseScore fixes a plugin's window at the plugin's size. The plugin frees the size of its own window when it opens, and lays itself out in it.
  - The Echos tab now scrolls, and the labels in Settings wrap, so a small window shows the status line and Close.
- **Playback and the crash when switching to Byzantine only.** The MuseScore log of the crash ends at the switch, with no error message, so the exact cause is not known. Two changes:
  - MuseScore's playback is paused before the plugin changes the score in large ways (Byzantine only on or off, Restore, echos, Πα, start of the text, the initial martyriai) and before it rewrites the rest of a text. Pausing does nothing that matters when nothing plays.
  - The log also showed MuseScore complaining each time the plugin wrote the slur of a petastē. A plugin can add a slur only through a cursor, and MuseScore then keeps the cursor's place as the slur's parent. That place was the segment of the slur's first note, which the plugin removes whenever it rewrites those notes; the slur was left pointing at a removed segment, a likely source of crashes. Slurs are now added through the first segment of the staff, which stays.
- The Martyria button no longer logs "Unable to assign [undefined] to QString".
- A Ζω that the plugin had lowered and that is no longer pulled is now checked against its own octave when the staff is read (it was checked against the Ζω above Πα).

## What changed in 0.0.9.2

- **Languages: English, Ἑλληνική, Română.** Choose in Settings → Language. The window, the palettes, the names of the characters, the echoi, the scales, the initial martyriai, the time signs and the messages under the characters follow it.
  - The Greek is now called plainly **Ἑλληνική** (it was "Ἀρχαία Ἑλληνική"). Its code stays `grc`, so a modern Greek can come later as `el` beside it.
  - **Română** is new. The Romanian psaltic terms (glas, mărturie, ison, oligon, petasti, chentimata, apostrof, iporoi, gorgon, clasma, apli, dipli …) need checking by a Romanian psaltic musician; corrections are welcome (see "Languages" below).
  - Search in the Characters tab finds a character by its English, Greek or Romanian name.
- **Martyria, Snap to scale and Delete are large, coloured buttons** at the top of the Characters tab (green, blue, red), with Delete set apart from the others.
- **A change of language no longer resets the drop-down boxes.** Before, after switching language, the Instruments box could show "No Byzantine" for a Byzantine staff, and the Echos box could jump to the first echos. A staff switched on after that could then get the first echos instead of the one chosen.

## Languages

English is the source. The Greek sits beside each English text in the code. Every other language is a table in `lang.js`, keyed by the English text, and you can edit it by hand:

- `%1`, `%2` … stand for the parts that vary (a number, a name); keep them in the translation.
- A text with no entry stays in English.
- The neume names are built from the English ones: whole phrases first ("Running Elaphron" → "Sinehes elafron"), then word by word.
- The messages under the characters, the rests, the note names and the short names of the time signs are at the end of `lang.js`.
- To add a language, add a row to `LANGS` and a table with its code.

## What changed in 0.0.9.1

- **Πεταστή on Ζω.** Both Ζω of the figure take the ἕλξις when the line goes on down after it (B♭, C, B♭).
- **The ἕλξις of Ζω in every octave.** Before, only the Ζω just above Κε was lowered; Ζω' an octave up and the low Ζω never were.
- **The three notes of a πεταστή are always under one slur**, even with "Write slurs" off. Slurs are never read as σύνδεσμος. In Byzantine-only mode the slurs are hidden with the notes and shown again with them.
- **Sizes work.** MuseScore takes a font size written inside a text as its own only when it reads it from a file; set by a plugin, the style's size wins. The size is now also set on each neume and martyria as its own property. This affects:
  - the neume sizes, with the staff and Byzantine only;
  - the martyria size.

  The number boxes in Settings now apply on any change: arrows, typing or the wheel.
- **Byzantine only** is marked experimental: the spacing and alignment of the neumes are not right yet and will be fixed in a later version. It brings the neumes down by 1.5 staff spaces by default; it was 3, which put them below the line. The setting now applies as you change it.
- **Leaps beyond the characters** (more than +14 or −12 steps, e.g. a passage moved by two or three octaves) are written experimentally as characters joined by a ὑφέν ‿. Their steps add up: +21 = ὀλίγον with κέντημα and three ὑψηλαί ‿ ὀλίγον with ὑψηλή and κέντημα. They are read back as one character.
  - Before, such a leap was spelled as a plain ὀλίγον or ἀπόστροφος and marked red. Every pitch after it was then computed from the wrong note, and the plugin tuned those notes to match. That is how a passage moved back to its octave ended up a semitone off, with stray accidentals.
  - The palette has a third mode, "Intervals ±2 octaves (experimental)": the next character you click is joined to the selected one with a ὑφέν.
- **A note that is a semitone or more away from its text is left alone.** It is marked, never tuned to a sound it was not written for.
- **Snap to scale** (tab Characters) takes the accidentals off and puts the notes back on the scale of the ἦχος. The ἕλξις of Ζω stays, as the line asks. It acts on the selected characters, or on the whole text when nothing or one character is selected.
- **Several characters at once.** Shift-click a second character in the window, or select a range in the score. Then the following act on all of them in one undo step:
  - the palette in "Change the selected";
  - accidentals, marks and time signs (if all of them already have the sign, it comes off all of them);
  - Delete and Snap to scale.
- Changing "Microtonal accidentals on the staff" gives the microtonal accidentals another try after MuseScore had moved a note.
- **Note input from the window.** **N** in the plugin window turns note input on or off, as N does in the score.
  - A character written from the palette starts note input right after it. The next note you type on the staff follows it, and the window keeps the new character selected (for a time sign or an accidental on it).
  - MuseScore does not tell a plugin whether note input is on, so the plugin uses two of MuseScore's commands that always end in note input "by note name". If you were in "by duration", you are switched to "by note name".
  - Settings can switch this off.
- **Palettes as in MuseScore.** The Characters, Time and Accidentals · Expression tabs are now made of palettes, drawn like MuseScore's:
  - a header that opens and closes each palette (the choice is kept);
  - cells that show the sign alone, with its steps or values small in the corner and its name when you point at it;
  - "More" for the rest.

  The Time tab has three palettes:
  - time signs that lengthen the time (κλάσμα … τετραπλῆ);
  - time signs that divide it (the γοργόν family);
  - time signs that lengthen and divide it at once (ἀργόν, ἡμιόλιον, δίαργον).

  In Greek these are «Χρονικὰ σημεῖα αὐξάνοντα τὸν χρόνον», «… διαιροῦντα τὸν χρόνον» and «… ἃ αὐξάνει καὶ διαιρεῖ ἅμα τὸν χρόνον». Accidentals · Expression has Ὑφέσεις, Διέσεις and Χαρακτῆρες ποιότητος.

  The characters are in four palettes: Ison, Ascending, Descending and Rests. Each shows the most common characters; all the others are under More.
  - **Your own palettes:** right-click a cell to hide it, or right-click a cell under More to show it in the palette. The ⋯ menu of a palette has:
    - "Edit palette" (− hides a cell, + shows one, ✓ ends);
    - "Show all its characters";
    - "Back to the default".

    Your choices are kept in the settings.
  - **Search:** type a name in English or Greek, accents not needed (e.g. "χαμηλη", "petasti").

## What changed in 0.0.9

- **Πα can be written as any note.** Settings → "Pa is written as" now has two boxes, a note name (A, B♭, B, C, C♯, D, D♯, E, F, F♯, G, G♯) and an octave (1–7), and shows the full pitch beside them (e.g. "B♭3 · MIDI 58 · 233.1 Hz").
  - The degrees take the letters after Πα's letter. With Πα = B♭3: Βου = C, Γα = D♭, Δι = E♭, Κε = F, Ζω = G, Νη = A♭.
  - Changing it keeps the text and moves the notes of every Byzantine staff, in one undo step. Undo and redo bring the setting back with the notes.
- **The base of the ἦχος by the initial martyria.** A short text after the initial martyria says what the base sounds as, e.g. "Base: Di = G4" or "Βάσις· Δι = G4". It follows Πα, the ἦχος and the language. Settings can switch it off.
- **Arrow keys.** In the plugin window the arrows do what they do in the score:
  - ← → move from note to note; Ctrl moves by measure; Shift extends the selection.
  - ↑ ↓ change the pitch; Ctrl changes it by an octave.

  After a click on the palette the keyboard goes back to the score (Settings can switch this off).
- **The characters are shown in one row** that scrolls sideways, also with the mouse wheel, so the window can be much lower.
- **Πεταστή.** Three notes up and back in 1:1:2 become one πεταστή:
  - when you type them on the staff and they fill one beat (♬♬♪); Settings can allow 1 to 4 beats, or switch this off;
  - when the score already spells them as a πεταστή.

  Characters written from the palette stay as you wrote them. For example, ὀλίγον καὶ κεντήματα with γοργόν followed by an ἀπόστροφος no longer turns into a πεταστή with κλάσμα.
- **Ἕλξις τοῦ Ζω while you type.** A B typed after Κε is lowered to B♭ by itself as soon as the line goes on down far enough, and goes back up if the line no longer does. If you raise it again by hand, it stays raised (marked, since a natural Ζω there needs a sign).
- **A tie over a barline is a σύνδεσμος.** A note held over a barline on the staff is read as σύνδεσμος + ἴσον, so values longer than a τετραπλῆ can be written.
  - A long character written from the palette that MuseScore has to tie at the barline stays one character.
  - A σύνδεσμος is not always a tie. The plain σύνδεσμος button gives a slur on the staff (when slurs are written), never a tie. The new "Syndesmos as a tie" button writes the tie: same pitch, held over a barline into an ἴσον.
- **Martyriai follow the character before them.** They are stored after that character's neume, at their own size. Settings → "Martyria size" now sizes these martyriai as well as the initial one; before, it only sized the initial one. Scores from 0.0.8 are moved over by themselves.
- **Byzantine only: the neumes come down** towards the hidden staff line, by 3 staff spaces (Settings), and go back to their place when the staff is shown again.
- **Safer writing**, after the crashes you reported. When the plugin rewrites part of a staff:
  - it first removes the slurs of that part. A πεταστή's slur that pointed at rewritten notes is the most likely cause of the crash with ἀπόστροφος after a πεταστή, when "Write slurs" is on.
  - It never starts inside a tied note.
  - It fills the cleared part with rests one measure at a time, never across a barline.
  - It refuses a triplet that would cross a barline.
  - It checks afterwards that every measure is still full and keeps its length. If not, the whole change is taken back with a message, so no corrupted measure reaches the score.
  - Inserting at the start of a long text moves everything after it, as before.

## What changed in 0.0.8

- **Βαρεῖα and ψηφιστόν stay.** Before, they were taken off again as soon as the plugin read the staff.
  - They are now kept in the neume.
  - With "Write tenuto / accent" switched on (after its test), they also put a tenuto or an accent on the note, and taking them off removes it.
- **A martyria after the very last note** is added and kept: it is stored after the last neume in the score. Characters you write after it go after it.
- **The selected character comes into sight.** Clicking a note or a neume in the score scrolls the text in the window to its character. So does clicking a character or moving with ◀ ▶.

## What changed in 0.0.7.1

- **The window takes MuseScore's colours**, light or dark, and changes with them. Settings → Window colours can force light or dark instead.
- **One language at a time:** English (the default) or Ancient Greek, chosen in Settings → Language.
  - Everything in the window follows the choice: tabs, buttons, names of the characters, messages and the test report.
  - In Ancient Greek the composite characters are named as in the theory books, e.g. "Ἐλαφρὸν μετ’ ἀποστρόφου", "Πεταστὴ μεθ’ ὑψηλῆς", "Ἀπόστροφος ἐπ’ ὀλίγου".
  - In English the names are Neanes' own (Oligon, Petastē, Running Elaphron …), and the accidentals are Yphesis / Diesis (monogrammos, digrammos, trigrammos).
- **Ἕλξις τοῦ Ζω, Settings:** four choices for how far down the melody must go:
  - below Δι (the default);
  - to Δι;
  - to Κε, which is what Neanes does (Neanes has only this rule, with −4 moria by default);
  - never.

## What changed in 0.0.7

- **The palette writes the next character.** A click puts the symbol after the selected character and selects it, so you can click one symbol after another. "Ἀλλάζω τὸν ἐπιλεγμένο" (above the palette) switches to replacing the selected character instead.
- **Clicking an empty rest no longer turns it into a pause.** The text ends with its last note or with a pause you wrote. Clicking a rest after it only points to the end of the text.
- **Παύσεις have their own buttons:** μονόχρονος, δίχρονος, τρίχρονος and τετράχρονος (1–4 beats). Two pauses in a row stay two characters.
- **Accidental names:** ὕφεσις, ὕφεσις μονόγραμμος, δίγραμμος and τρίγραμμος, and the same for δίεσις. The names follow the strokes across the sign, everywhere in the window.
- **New marks:**
  - Ὁμαλόν under one character.
  - Ἀντικένωμα.
  - Ἐνδόφωνον.

  The old ὁμαλόν is now called ὁμαλὸν συνδετικόν. The three new marks have no staff sign; they are kept in the neume.
- **Συνεχὲς ἐλαφρόν**, timed as follows:
  - Its ἀπόστροφος and the note before it are ♪ ♪.
  - Its ἐλαφρόν is ♩. A κλάσμα or ἁπλῆ makes it a minim; a διπλῆ makes it a dotted minim.
  - A γοργόν on the next character makes its ἐλαφρόν ♪.
  - A γοργόν-family sign written on it replaces its own γοργόν (a δίγοργον gives ⅓ ⅓ ⅓).
- **Where a γοργόν sits inside a two-note character.** It now follows Neanes: the κεντήματα of ὀλίγον καὶ κεντήματα, the second ἀπόστροφος of διπλῆ ἀπόστροφος. The ἀργόν family still counts from the ὀλίγον.
- **Ἕλξις τοῦ Ζω.** In the diatonic genus, Ζω is lowered when the melody goes on down below Δι without rising above Ζω. With Πα = D it sounds and is written B♭, with no ὕφεσις in the text. Settings let you choose:
  - how far down the melody must go: below Δι (the default), to Δι, to Κε (as Neanes plays it), or never;
  - how many moria (−4 by default).

  A B natural that you write in such a line is kept, tuned as natural Ζω, and underlined in red, because the text cannot show it without a sign.
- **Byzantine only → back.** Switching back now gives the staff its five lines and shows every note and rest again. The status line then says how many lines the staff has and how many notes are still hidden.
  - A note you make visible yourself in Byzantine-only mode stays visible.
  - If a staff is ever left hidden or with one line, press **Ἐπαναφορά** next to it in tab Ὄργανα.
- **The window minimises only when you move to another instrument.** Clicking around on the same non-Byzantine staff leaves it alone.

## What changed in 0.0.6

- **No more modes, no more Keep/Read buttons.** The staff and the Byzantine text are one thing now:
  - Write on the staff in any way (mouse, keyboard, MIDI, copy and paste). The neumes in the score and in the window follow at once.
  - Press a button in the window. The staff is written at once.
- **Selection both ways.** Clicking a note, or its neume in the score, selects its character in the window. Clicking a character in the window selects its note in the score. Clicking the initial martyria opens the ἦχος.
- **Tab Ὄργανα.** For every staff, choose one of:
  - Χωρὶς βυζαντινή (no Byzantine notation)
  - Βυζαντινὴ καὶ πεντάγραμμο (Byzantine with the staff)
  - Μόνο βυζαντινή (Byzantine only)

  The score changes at once.
- **The window comes and goes.** It comes back when you click or write on a Byzantine staff, and it minimises when you work on another instrument. Settings can switch this off.
- **Palette buttons show the symbols.** Each button shows the neume itself, with its name and its steps, e.g. "Ἐλαφρὸν μὲ Ἀπόστροφο (−3)". **Συνεχὲς ἐλαφρὸν (−1 −1)** has its own button.
- **Ἀλλοιώσεις.** ὕφεσις and δίεσις 2, 4, 6 and 8 are in tab Ἀλλοιώσεις · Ἔκφρασις, with their symbols and their values in moria.
- **Undo is respected.** When you undo, the plugin does not write again what you took back, so redo still works.

## Install (Windows)

1. Close MuseScore Studio.
2. Copy the folder `ByzantineNotation` into `Documents\MuseScore4\Plugins`, replacing the old one.
3. Open MuseScore Studio and go to **Home → Plugins**. The plugin is called **Byzantine Notation**. Switch it on if it is off.
4. Install the font once (see **The Neanes font** below). It is recommended: without it the neumes show in the score only while the plugin is open, and not in PDFs.

## The Neanes BN font

The Byzantine signs in the score are drawn with **Neanes BN**, the plugin's own copy of the Neanes font (`NeanesBN.otf` in the plugin folder). It is Neanes with placement rules added, one letter added (ν′, the upper Νη of the soft chromatic φθορά) and a new name; the other glyphs are Neanes's own. It changed in 0.0.13, so **install it again for this version** (the older `Neanes.otf` can stay installed, it is not used any more).

What it adds (0.0.12.7): a φθορά written after a κλάσμα, γοργόν, ἀργόν or κορωνίς above a character is set on top of that sign, instead of running into it; and the letter of a soft chromatic φθορά, a little smaller, is set on top of its φθορά. In Neanes all of these sit on the same place of the character, and MuseScore cannot move one sign of a text by itself. Scores written with an earlier version are written again with Neanes BN the first time the plugin reads them (one undo step).

**Why install it.** While the plugin is open, it lends MuseScore its own copy of the font, so the signs show in that session. A score opened without the plugin, a PDF exported from it, and a computer that has never run the plugin all need the font installed in the system. Anyone who opens or prints your score without the plugin needs it too.

**Windows**
1. Close MuseScore Studio.
2. Open the plugin folder: `Documents\MuseScore4\Plugins\ByzantineNotation`.
3. Right-click `NeanesBN.otf` and choose **Install**. (If Windows offers **Install for all users**, that works too.) If you do not see Install, choose **Show more options** first (Windows 11).
4. Start MuseScore Studio again. A running MuseScore does not see a font installed after it started.

**macOS and Linux** (not tested by the author; the plugin has only been run on Windows)
- macOS: double-click `NeanesBN.otf` and press **Install Font** in Font Book, then restart MuseScore.
- Linux: copy `NeanesBN.otf` to `~/.local/share/fonts/`, run `fc-cache -f`, then restart MuseScore.

**Check that it worked.** Open the plugin, go to the Diagnostics tab and read the line "Neanes BN font installed in the system": it says yes when the font is installed. The window's status line also tells you when it is not.

**If the signs still look like empty boxes or ordinary letters:** the font is not installed in the system yet, or MuseScore was not restarted after the installation.

**Licence.** `NeanesBN.otf` is a modified Neanes.otf from the Neanes project (© Daniel G. Arthur) and falls under that project's GPL-3.0; see the **Files** section.

## Known differences from the books

These are places where the plugin does something other than what the sources give. None of them is a bug that was not noticed: each is a decision to leave it until after the beta.

- **Tritos and the ordinary Βαρύς.** Efthymiadis (*Ἡ Ὀκτάηχος*) gives them an enharmonic scale (tetrachord system). The plugin's templates for them (300, 301, 302 and 700) are diatonic, so the pitches of the ordinary scale differ from the book. The enharmonic φθορά and the enharmonic Βαρύς with Ζω (template 702) are there.
- **The ἦχος list.** The templates below the double line in each ἦχος are the Neanes variants that Efthymiadis does not give (see 0.0.11). They are kept and work, but the book does not confirm them.
- **Ἑλξεις.** Only three are modelled: Ζω in the diatonic, Πα in the soft chromatic, and Κε in the Λέγετος (template 404). The book gives many more, each specific to its ἦχος. The Κε rule is not applied to the template with the Δέλτα sign (403).
- **Λέγετος.** It is the Tetartos on Βου with the same diatonic scale; the Neanes mirror table for it is not used.

## Opening the plugin

- MuseScore cannot start a plugin by itself. Open it once per session from the **Plugins** menu.
- You can give it a keyboard shortcut in **Home → Plugins** (select it → Edit shortcut).
- Keep the window open, or let it minimise. Closing it stops the live connection until you open it again. Nothing is lost: the neumes are in the score.

## Getting started

1. Open the plugin. Go to tab **Ὄργανα** and set the chanter's staff to *Βυζαντινὴ καὶ πεντάγραμμο* or *Μόνο βυζαντινή*.
2. Go to tab **Ἦχος** and choose the mode. Its initial martyria appears at the start of the staff.
3. Write. Either:
   - write notes on that staff as usual (voice 1), or
   - press buttons in the window. Each click writes the next character after the selected one. Click the ἦχος box first to write at the very beginning.
4. To start the text later than the first note, select that note and press **The text starts at the selected note** (tab Ἦχος).

## Where the text lives

- Each character's neume is a lyric line *above* its first note, in the Neanes font. A martyria in the text is stored after the neume of the character before it.
- The initial martyria is a staff text, followed (if chosen) by the base of the ἦχος and its pitch.
- Which staves are Byzantine, and their ἦχος, is stored in the score (Score properties).
- Your spelling travels with the notes. If you choose a different neume that sounds the same (e.g. a different κλάσμα position, or ἁπλῆ), the plugin keeps your choice for as long as it matches the notes.
- If you change a note so that its neume no longer fits, the neume and its neighbours are read again from the staff.

## Byzantine only (experimental)

- The staff gets one invisible line, no ledger lines, no stems, and no clef, key or time signature. Barlines stay, as the Byzantine bars.
- Notes and rests are hidden. They still play, so playback is exact.
- Neumes are written larger and brought down towards the hidden line (both in Settings).
- MuseScore draws hidden things in grey while **View → Show → Show invisible** is ticked. Untick it to see the page as it prints.
- Switching back to *Βυζαντινὴ καὶ πεντάγραμμο* shows everything again.

## Changing the ἦχος

Two ways (tab Ἦχος):

- **Οἱ χαρακτῆρες μένουν** (default): the neumes stay and the notes move to the new base. This is the Byzantine way of reading the same text in another mode.
- **Οἱ νότες μένουν**: the melody stays and the neumes are read again from the new base.

## Undo

- Every change the plugin makes is one undo step, named "Byzantine: …".
- Writing a note on a Byzantine staff usually makes two steps: your note, then its neumes. Press Ctrl+Z twice to take back both.
- After an undo or redo the plugin does not write anything. It writes again at your next change.
- Πα is a setting, not part of the score, so MuseScore's undo cannot take it back. The plugin notices an undo or redo of a change of Πα and sets Πα back itself (in the same session).

## Rhythm: γοργά

- A γοργόν-family sign divides **one beat**. It sits on the **second** note of the group and takes time from the note before it.
- A row of 16ths therefore gets one τρίγοργον per beat (on notes 2, 6, 10 …).
- **While you write**, the sign appears as soon as the first 16th of a beat is entered. It is shown in grey and marked "?" until the beat is full, and it is already in the score.
- The sign never moves. If the beat ends differently, it changes kind:
  - 16-16-8 → δίγοργον with the dot on the right
  - 16 + dotted 8th → dotted γοργόν
- The 8 ways of filling a beat with 16ths:
  - ♩: nothing
  - 3+1: γοργόν, dot left
  - 1+3: γοργόν, dot right
  - 2+2: γοργόν
  - 2+1+1: δίγοργον, dot below left
  - 1+2+1: δίγοργον, dot above
  - 1+1+2: δίγοργον, dot right
  - 1+1+1+1: τρίγοργον
- Triplet 8ths give a δίγοργον.
- **Dotted γοργόν** (Settings):
  - ¾ + ¼ is Chrysanthos (1832), the default.
  - ⅔ + ⅓ is Neanes and Unicode TN20.
- **Χρόνος** (Settings): one beat = crotchet, quaver or minim.
- Time signs: Κλάσμα, Ἁπλῆ, Διπλῆ, Τριπλῆ, Τετραπλῆ, and the ἀργόν family: Ἀργόν (½ ½ 2), Δίαργον (½ ½ 3), Τρίαργον (½ ½ 4).
- **What gets refused or marked red:**
  - Anything that has no exact sign is underlined in red and never written silently wrong.
  - A sign that would leave a note no time of its own is refused with the reason, and the staff is left as it was.

## Pitch and accidentals

- Πα = D4 by default (Settings: any note name and octave).
- Microtones are on by default. Βου sounds E − 33.3 cents.
- Accidentals on the staff (Settings):
  - **Wyschnegradsky** (default): exact 72-EDO, 1 moria = 1/12 tone. Βου shows as E with a 2/12-tone flat.
  - **Gould arrows**: indicative.
  - **None**: tuning only.
- The plugin adds these accidentals by itself to the notes you write. If a note is spelled differently from the Byzantine reading (e.g. F♯ where the text says G♭), your spelling stays and only the tuning follows the text.
- The written accidentals are, by the strokes across the sign:
  - ὕφεσις / δίεσις (no stroke): 2 moria
  - μονόγραμμος (one stroke): 4 moria
  - δίγραμμος (two strokes): 6 moria
  - τρίγραμμος (three strokes): 8 moria

  These are absolute moria and can be edited in Settings.
- Ἕλξις τοῦ Ζω: see "What changed in 0.0.7". Ἕλξις τοῦ Πα (soft chromatic): see "What changed in 0.0.10".
- φθοραί: see "What changed in 0.0.10".
- If MuseScore ever moves a note while an accidental is attached, the plugin undoes that step at once. It then tunes the notes without microtonal accidentals until you restart MuseScore, and tells you.

## Staff conventions

- πεταστή: target, upper neighbour, target, in the ratio 1:1:2, with one slur over the three notes.
- βαρεῖα = tenuto; ψηφιστόν = accent; ὁμαλὸν συνδετικόν = slur; σύνδεσμος = slur (a tie comes in a later version).
- ὁμαλόν (under one character), ἀντικένωμα and ἐνδόφωνον have no staff sign. They are kept in the neume above the note.
- Reading the staff, a 1:1:2 upper-neighbour figure that starts on a beat becomes a πεταστή (Settings can switch this off).

## Diagnostics: do this once

Tenuto, accent and slurs are switched **off** until their test has passed on your MuseScore.

1. Open a scratch score, write two notes and select the first one.
2. In **Διαγνωστικά**, press **72-moria accidental**, **Tenuto**, then **Slur**. Each passing test switches its feature on. The accidental test undoes itself.
3. **Minimise / restore** checks that MuseScore lets the plugin minimise its window.
4. Save your work before you test slurs.

**Copy report** copies the results.

## Still planned in 0.0.12.5.gpt

- Ticks fully under a letter that stands below its sign (needs a copy of the font with a tick below).

- The letter of a soft chromatic φθορά directly above it, at a size of your choice (now the font's note indicator).
- Checking the sign of a custom martyria (only its letter and octave are checked).
- The enharmonic scale as you teach it, the γενικαί and the Echoi table (to be filled).
- More microtonal staff accidentals (Gould, Wyschnegradsky, 24-EDO, Turkish).

- Changing the χρόνος mid-score.
- A χρόα on an initial martyria (on a martyria inside the text it is in 0.0.11.3).
- A φθορά on the initial martyria (a φθορά on a martyria inside the text is there).
- Staff rests shown as gaps in the Byzantine text, an optional automatic filling of rests, and a pause that stops at the barline.
- The full orthography checker. Only these rules are checked now:
  - the γοργόν rules 34, 50, 51 and 53;
  - the ἁπλῆ rules 45 and 46;
  - rule 8: no ἀντικένωμα on two neighbouring characters.
- Choosing between two ἀπόστροφοι, συνεχὲς ἐλαφρὸν and ἔγγοργη ὑπορροή when reading the staff. The choice depends on the syllables (rule 84), so the staff is read as ἀπόστροφοι. A συνεχὲς ἐλαφρὸν written from the palette is kept.
- Other attractions (ἕλξεις) than those of Ζω, Πα and, in the Λέγετος, Κε. The ἕλξεις are specific to each ἦχος, and the new ἦχος keeps its own ἕλξεις after a change by φθορά (planned for after the beta).
- Exact placement of each neume over its note (they follow MuseScore's lyric placement).
- Hearing a symbol when you click it.
- Voices 2–4 and chords (the top note of voice 1 is read).

## Files

- `ByzantineNotation.qml`: the plugin window and the MuseScore side.
- `PaletteSection.qml`, `PaletteCell.qml`: the palettes, drawn like MuseScore's.
- `ActionButton.qml`: the large coloured buttons (Martyria, Snap to scale, Delete).
- `MarkGlyph.qml`: draws a φθορά on its own (in the palette and the suggestion line).
- `PartPicker.qml`: one part of a custom martyria (a large cell that drops down its choices).
- `LocCombo.qml`: a drop-down box whose entries follow the window's language without losing the choice.
- `lang.js`: the languages other than English and Greek (Romanian), keyed by the English text.
- `engine.js`: the Byzantine engine (pitch, time signs, staff ↔ neumes). It makes no MuseScore calls.
- `tables.js`: tables generated from Neanes. Do not edit them by hand.
- `glyphs.js`: neume → glyph table, generated from Neanes. Do not edit it by hand.
- `NeanesBN.otf`: the Neanes font, © 2022 Daniel G. Arthur, from the Neanes project (0.5.59), with placement rules and signs added (0.0.12.7 to 0.0.13.3: φθοραί on time signs, the letter ν′, stacked characters, the parallagi letters' place, the beat counts' figures) and renamed "Neanes BN" for this plugin (made by `tools/build_neanes_bn.py` in the stand-in, from the original `Neanes.otf` kept there). It falls under that project's GPL-3.0: the Neanes README lists the fonts it puts under the SIL OFL instead, and Neanes.otf is not one of them. Neanes credits the "EZ" Byzantine Music Font Package of St Anthony's Greek Orthodox Monastery. Font sources: https://github.com/neanes/neanes
- `CHANGELOG.md`: what changed in every version so far.
- `LICENSE`: GPL-3.0.

## Sources

- Chrysanthos of Madytos, *Great Theory of Music* (English translation, 2nd edition).
- Ευθυμιάδης, *Μαθήματα Βυζαντινής Εκκλησιαστικής Μουσικής*, and *Ἡ Ὀκτάηχος* (bases, initial martyriai and ἕλξεις of each ἦχος; the list of ἦχοι templates follows it).
- Δ. Γ. Παναγιωτόπουλος, *Θεωρία και Πράξις της Βυζαντινής Εκκλησιαστικής Μουσικής*.
- Ζαχαρίας Πασχαλίδης, *Εκκλησιαστική Βυζαντινή Μουσική — Σύντομη Θεωρία και Πράξη*.
- The Neanes project (tables, glyphs and font): https://github.com/neanes/neanes

Licence: GPL-3.0-only. The tables are derived from Neanes (https://github.com/neanes/neanes, GPL-3.0-only).
