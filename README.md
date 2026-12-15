<p align="center"><img src="site/public/icon-512.png" width="140" alt="Nenano"></p>

# Nenano

**Nenano is a free, AI-assisted plugin for MuseScore Studio 4 that writes Byzantine music notation (the New Method, 72 moria) and staff notation side by side, each following the other as you write.** It was conceived and directed by [Michaïl Chatziasemidis](https://michailchatzias.com), composer and music theorist, who sets its musical rules and tests it; its code was written with AI coding assistants (AI-enabled development).

**Website, manual and download: https://mikechatz.github.io/Nenano/**

Βυζαντινή μουσική · παρασημαντική · ψαλτική · Νέα Μέθοδος · muzică bizantină · psaltică

## What it does

- Byzantine characters and the staff kept in step, live, in both directions.
- The eight echoi with their initial martyriai, phthorai and chroai, yphesis and diesis, the gorgon family, martyriai in the text, isokrates and parallagi letters.
- The pitches of the 72-moria scales, attractions (ἕλξεις) included.
- A palette as in Neanes, and (optionally) your phone or tablet as a palette.
- In English, Ancient Greek and Romanian.

## Install

You need **MuseScore Studio 4** (Windows, macOS or Linux); Nenano does not work in MuseScore 3.

1. Download `Nenano-1.0.zip` from [Releases](../../releases/latest) and unzip it.
2. Move the folder `Nenano` into `Documents/MuseScore4/Plugins`.
3. Install the font `NeanesBN.otf` from that folder, then restart MuseScore.
4. In MuseScore: **Plugins → Manage plugins → Nenano → Enable**.
5. Open a score, then **Plugins → Composing/arranging tools → Nenano**.

The full instructions, the optional phone palette and the manual are on the website. The manual is also in the zip, as PDF, in English, Modern Greek, Ancient Greek and Romanian.

## Found a problem?

Email chatziasemidis@gmail.com with your MuseScore version and operating system, what you did and what happened, and a screenshot or the score if you can. Known issues are listed on the website.

This repository does not accept contributions.

## Credits and licence

Copyright © 2026 [Michaïl Chatziasemidis](https://michailchatzias.com). Nenano is free software under the GNU General Public License v3.0 (see [LICENSE](LICENSE)).

Its font, Neanes BN, is built from [Neanes](https://neanes.github.io/neanes/) by Daniel G. Arthur (GPL-3.0), whose glyphs come from the "EZ" Byzantine Music Font Package of St Anthony's Greek Orthodox Monastery. The scales and rules follow Chrysanthos's New Method and Efthymiadis's *Μαθήματα βυζαντινής εκκλησιαστικής μουσικής*.

The site is in `site/` (VitePress, published by GitHub Actions); the plugin is in `Nenano/`.
