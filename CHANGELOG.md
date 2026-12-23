# Changelog

What changed in Corsair Ctrl, newest first. The reasons behind each change are in [spec.md](https://github.com/WOODWERD/corsair-ctrl/blob/main/spec.md).

## v0.4.18 — 2026-12-23
- Changed: **Saved for later is now Parked**, and its button reads **Park**. Release and Dismiss are unchanged, and sessions already saved stay parked.
- Changed: the three group headers are larger, in full ink over a 2 px rule, so they read as headers.
- New: a group's header turns orange, with a count such as "1 of 3", when a row in it needs you. A parked row or one scrolled out of sight no longer waits unseen.
- Changed: **Claude Duet moved from the list to Apps**, as the first tile. Apps now pins five: Duet, Claude, Chrome, Finder, Fusion. The Active group holds sessions only.
- Changed: on a finished session you have not opened, the word **Finished** is orange.
- Checked in the browser preview and in the log after a restart. Not yet tested by touch on the Corsair.

## v0.4.17 — 2026-12-23
- **New: the Agents board is a list you manage.** Three groups replace the eight cards: Active, Saved for later and History, after the Tasks tab in Claude Duet. Fifteen rows show where eight cards did, and each group scrolls. Tap a row to open its session, as before.
- **New: Save, Release and Dismiss.** Save keeps a session on the board until you release it, even after it ends. Dismiss takes a row out of History until that session does something new.
- **New: a Claude Duet row** at the top of Active brings the Duet app forward. The panel cannot read Duet's own tasks.
- Changed: a row shows its chat name on one line, cut short at about twenty characters. The folder name no longer shows when a chat has a name.
- Checked: in the browser preview at 2560 × 720, rows are 65 px, five show per group, the key row still ends clear of the footer, and Save, Release and Dismiss move sample rows between groups. After a restart the log shows the page ready with no script error and the touch self-check passing. Not yet tested by touch on the Corsair.

## v0.4.16 — 2026-12-23
- **Fixed: the panel re-placed itself and checked its own touch answers about 120 times in a burst, a couple of times a minute.** Each step of an HDR brightness change on the main display set it off. Taps that landed in a burst could be dropped. It now acts only when the panel is hidden or in the wrong place.
- **Fixed: the log erased itself every few minutes.** Those checks filled it, and at 1 MB it was deleted. It now fills slowly, and at 1 MB the old log is kept as `app.log.1`.

## v0.4.15 — 2026-12-07
- **New: keep new windows off the Corsair.** A switch in Settings, off by default. When it is on, a window that newly opens on the Corsair is moved to the middle of the main display, unless its app is on the allow-list, which starts with Spotify. A strip on the panel names the app for eight seconds, with Undo and Allow. Windows already there, and windows you drag there, are left alone.
- Known limit: if an app is full screen on the Corsair, a new window can land on the Corsair's desktop behind it. Corsair Ctrl cannot reach a window there and leaves it; the log says so.
- Settings is three columns wide.
- More detail in the log about taps: `[touch]` lines that say what the touch driver asked the panel and what it was told. No content is logged.

## v0.4.14 — 2026-11-28
- **WOODWERD Loop reviews can show on the Agents board.** Corsair Ctrl reads a small status file from a private GitHub repo once a minute, through `gh`, and shows each open review as a card marked Loop. A tap opens the review's page in the browser. Off until a status repo is named. The Loop skill does not write the file yet, so no real review appears until it does.

## v0.4.13 — 2026-11-28
- Fixed: the key row ran down into the footer after the Keys band was added. The areas now stop where the footer starts, and the Agents cards are 170 px tall to make room for the band.

## v0.4.12 — 2026-11-28
- First step toward showing WOODWERD Loop reviews on the Agents board: the card itself, on made-up sample data. A Loop card looks like a session card with "Loop" at the right of its status line. Nothing is read from anywhere yet, so the board is unchanged unless the sample switch is on.

## v0.4.11 — 2026-11-28
- The Settings icon in Glance is a plain gear.
- The key row under the Agents cards has its own band, "02K Keys", so it reads apart from the cards.

## v0.4.10 — 2026-11-27
- A session started in the Claude app without a folder now shows "No folder" on its card, instead of the name of the temporary space the app makes for it.

## v0.4.9 — 2026-11-23
- The theme switch in Settings shows the same three icons as other WOODWERD tools: a screen for following the Mac, a sun for light, a moon for dark.

## v0.4.8 — 2026-11-23
- **Grab markup works without Shottr.** If Shottr is not installed, the capture opens in Preview as a new picture, ready for its Markup tools. Nothing is saved to disk. With both, choose under Settings > Grab markup opens in.

## v0.4.7 — 2026-11-23
- **Grab markup** replaces Grab window in the key row. It starts an area capture in [Shottr](https://shottr.cc), which opens the image for marking up. Grab area is unchanged: it copies the area to the clipboard as before.

## v0.4.6 — 2026-11-23
- The strip behind the macOS menu bar, at the top of the panel, now follows the Mac's light or dark appearance instead of the panel's theme. With the Mac dark and the panel light, the menu bar's white icons were on a light strip and could not be seen.

## v0.4.5 — 2026-11-22
- **Dock guard.** If the macOS Dock moves onto the Corsair, its invisible window covers the panel and the touch driver rejects every tap. Corsair Ctrl now notices within about ten seconds, restarts the Dock, checks that it came back, and shows a strip across the top of the panel while it does. It restarts the Dock at most once in ten minutes.

## v0.4.4 — 2026-11-21
- **Delete** in Flow Ctrl, beside Hands-free and Discard. A tap deletes one character backwards; hold it to keep deleting. The three buttons are now square, icon over name.

## v0.4.3 — 2026-11-21
- Grab area and Grab window press your Mac's own screenshot shortcut, read from Keyboard settings, so they work when that shortcut has been changed from the default. Screen Recording permission is not needed.

## v0.4.2 — 2026-11-21
- Turning "Open app at start" off puts that app's window back where it was.

## v0.4.1 — 2026-11-21
- The panel comes back from a restart folded or unfolded, as you left it.
- Settings can name one app to open at start. Its window is moved beside the folded panel. A window that is already full screen is left alone.

## v0.4.0 — 2026-11-21
- **Key row.** Eight keys under the Agents board: Esc, Undo, Copy, Paste, Grab area, Grab window, Prev app, Next app. The cards are shorter to make room.
- Media Ctrl's play button and progress bar follow the player: green for Spotify, red for Apple Music.
- Flow Ctrl's talk button has the same corners as Send.
- Settings has a gear icon.

## v0.3.3 — 2026-11-21
- Open apps on the Apps strip are ordered most recently used first.

## v0.3.2 — 2026-11-19
- **Fold rail.** A strip between Glance and Agents folds the panel down to Glance, so the rest of the Corsair works as a normal screen.

## v0.3.1 — 2026-11-19
- **Media Ctrl.** What is playing in Spotify or Apple Music, with transport, volume and a More view.
- A card opens its own session in Claude and shows its chat name.
- New chat and New Code session buttons.
- The Apps strip scrolls and lists every open app under the four pinned ones.

## v0.1.0 — 2026-11-19
- First build: Glance, the Agents board fed by Claude Code hooks, the Apps strip and the Flow Ctrl voice buttons.
