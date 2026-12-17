---
title: Instalare
description: Cum se instalează Nenano, pluginul de notație bizantină, în MuseScore Studio 4 pe Windows, macOS și Linux, și paleta opțională pe telefon.
---

# Instalare

Aveți nevoie de **MuseScore Studio 4** (Windows, macOS sau Linux). Nenano nu funcționează în MuseScore 3.

1. **Descărcați** `Nenano-1.0.2.zip` de pe [pagina de descărcare](__DOWNLOAD__) și dezarhivați-l. Obțineți un folder numit `Nenano`.
2. **Mutați folderul** `Nenano` în folderul de pluginuri al MuseScore:
   - Windows: `Documents\MuseScore4\Plugins`
   - macOS și Linux: `Documents/MuseScore4/Plugins`, în folderul personal
3. **Instalați fontul.** Deschideți folderul `Nenano`, faceți dublu clic pe `NeanesBN.otf` și apăsați **Instalare**. (Linux: copiați-l în `~/.local/share/fonts`.) Apoi reporniți MuseScore.
4. **Activați pluginul.** În MuseScore: **Pluginuri → Gestionează pluginurile**, apăsați **Nenano**, apoi **Activează**.
5. **Deschideți-l.** Deschideți o partitură, apoi **Pluginuri → Composing/arranging tools → Nenano**.

Continuați cu [primii pași](./manual#first-steps).

**Actualizare:** înlocuiți folderul `Nenano` cu cel nou și instalați din nou `NeanesBN.otf` când notele noii versiuni o cer. Setările dvs. și numerele de timpi create de dvs. sunt păstrate în fișierele `byz-settings.json` și `byz-beatcounts.json` din folder; copiați-le în folderul nou pentru a le păstra.

## Paleta pe telefon (opțională) {#phone}

Telefonul, tableta sau alt calculator poate fi o paletă pentru Nenano. Restul funcționează și fără ea. Are nevoie de **Python 3** pe calculatorul pe care rulează MuseScore, iar telefonul trebuie să fie în **aceeași rețea Wi-Fi**.

### Windows

1. Descărcați Python de pe [python.org](https://www.python.org/downloads/) și rulați programul de instalare. Pe primul ecran **bifați „Add python.exe to PATH”**, apoi apăsați **Install Now**.
2. În Nenano, deschideți fila **Paletă la distanță** și apăsați **Pornește**.
3. Prima dată, Windows întreabă dacă Python poate folosi rețeaua: permiteți pe **rețelele private**.
4. Scanați codul QR cu camera telefonului.

Dacă **Pornește** deschide în schimb Microsoft Store: în Windows **Setări → Aplicații → Setări avansate pentru aplicații → Aliasuri de execuție a aplicațiilor**, dezactivați ambele intrări `python.exe` și apăsați din nou **Pornește**.

### macOS

1. Descărcați Python de pe [python.org](https://www.python.org/downloads/) și instalați-l.
2. În Nenano, deschideți fila **Paletă la distanță** și apăsați **Pornește**. Dacă macOS refuză să-l deschidă, mergeți la **Setări sistem → Confidențialitate și securitate** și apăsați **Deschide oricum**.
3. Scanați codul QR cu camera telefonului.

### Linux

1. Python 3 este de obicei deja instalat.
2. În Nenano, deschideți fila **Paletă la distanță** și apăsați **Pornește** (sau rulați `remote/start-remote-palette.sh`).
3. Scanați codul QR.

Pe telefon, **Adăugare pe ecranul principal** păstrează paleta ca aplicație. Lăsați fereastra Nenano deschisă în MuseScore cât timp o folosiți; poate fi minimizată, iar telefonul nu o readuce niciodată.

## Ați găsit o problemă? {#report}

Scrieți-mi la [chatziasemidis@gmail.com](mailto:chatziasemidis@gmail.com?subject=Nenano). Vă rog să spuneți:

- versiunea MuseScore și sistemul de operare (Windows, macOS, Linux),
- ce ați făcut, ce așteptați și ce s-a întâmplat,
- și adăugați o captură de ecran sau partitura, dacă puteți.

Uitați-vă mai întâi la [Experimental și probleme cunoscute](./status).
