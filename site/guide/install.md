---
title: Install
description: How to install Nenano, the Byzantine notation plugin, in MuseScore Studio 4 on Windows, macOS and Linux, and its optional phone palette.
---

# Install

You need **MuseScore Studio 4** (Windows, macOS or Linux). Nenano does not work in MuseScore 3.

1. **Download** `Nenano-1.0.1.zip` from the [download page](__DOWNLOAD__) and unzip it. You get a folder named `Nenano`.
2. **Move the folder** `Nenano` into MuseScore's plugin folder:
   - Windows: `Documents\MuseScore4\Plugins`
   - macOS and Linux: `Documents/MuseScore4/Plugins`, in your home folder
3. **Install the font.** Open the folder `Nenano`, double-click `NeanesBN.otf` and click **Install**. (Linux: copy it to `~/.local/share/fonts`.) Then restart MuseScore.
4. **Turn the plugin on.** In MuseScore: **Plugins → Manage plugins**, click **Nenano**, then **Enable**.
5. **Open it.** Open a score, then **Plugins → Composing/arranging tools → Nenano**.

Now go on with the [first steps](./manual#first-steps).

**Updating:** replace the folder `Nenano` with the new one and install `NeanesBN.otf` again when the notes of the new version say so. Your settings and your own beat counts are kept in the files `byz-settings.json` and `byz-beatcounts.json` inside the folder; copy them into the new folder to keep them.

## The phone palette (optional) {#phone}

Your phone, tablet or another computer can be a palette for Nenano. Everything else works without it. It needs **Python 3** on the computer that runs MuseScore, and the phone must be on the **same Wi-Fi**.

### Windows

1. Download Python from [python.org](https://www.python.org/downloads/) and run the installer. On its first screen **tick "Add python.exe to PATH"**, then click **Install Now**.
2. In Nenano, open the tab **Remote palette** and press **Start**.
3. The first time, Windows asks whether Python may use the network: allow it on **private networks**.
4. Scan the QR code with your phone's camera.

If **Start** opens the Microsoft Store instead: Windows **Settings → Apps → Advanced app settings → App execution aliases**, turn off both `python.exe` entries, and press **Start** again.

### macOS

1. Download Python from [python.org](https://www.python.org/downloads/) and install it.
2. In Nenano, open the tab **Remote palette** and press **Start**. If macOS refuses to open it, go to **System Settings → Privacy & Security** and click **Open Anyway**.
3. Scan the QR code with your phone's camera.

### Linux

1. Python 3 is usually already installed.
2. In Nenano, open the tab **Remote palette** and press **Start** (or run `remote/start-remote-palette.sh`).
3. Scan the QR code.

On the phone, **Add to Home Screen** keeps the palette as an app. Keep the Nenano window open in MuseScore while you use it; it may be minimised, and the phone never brings it up.

## Found a problem? {#report}

Email me at [chatziasemidis@gmail.com](mailto:chatziasemidis@gmail.com?subject=Nenano). Please say:

- your MuseScore version and operating system (Windows, macOS, Linux),
- what you did, what you expected and what happened instead,
- and add a screenshot or the score, if you can.

Have a look at [Experimental and known issues](./status) first.
