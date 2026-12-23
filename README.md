# Corsair Ctrl

A touch panel for the CORSAIR XENEON EDGE 14.5" LCD Touchscreen (2560 × 720), for working at a Mac with less keyboard. It shows which Claude Code sessions need you and opens them, switches apps, controls music, sends a few everyday keys, and carries the Flow Ctrl voice buttons for Wispr Flow. Mac only. Part of the WOODWERD Ctrl family.

![The Corsair Ctrl panel, shown with sample data](docs/panel.png)

Unofficial. Not affiliated with or endorsed by Corsair, Anthropic, Wispr, Spotify, Shottr or Apple. See the [notices](THIRD_PARTY_NOTICES.md).

## The panel, area by area
The panel never takes focus. Whatever app you were working in stays in front, so keys and dictation land there.

**01 Glance.** Clock, date, weather and your next calendar event. **Chat** and **Code** start a new chat or a new Claude Code session in the Claude desktop app. **Settings** opens the settings sheet: theme, which app Grab markup opens in, and status.

**Fold rail.** The narrow strip with the double arrow folds the panel down to Glance alone. The rest of the Corsair then works as a normal screen. Tap it again to bring the panel back.

**02 Agents.** A list of your Claude Code sessions in three groups, modelled on the Tasks tab in Claude Duet. Tap a row to open that session in Claude.

- **Active**: sessions that need you, are working, or have finished and not been opened yet.
- **Parked**: sessions you parked with **Park**. A parked session stays until you tap **Release**, even after it ends, when it reads Closed.
- **History**: idle sessions and finished ones you have opened, newest first. **Dismiss** takes one off the list; it returns if that session does something new.

Five rows show in each group and the rest scroll; the number in the group's header is the full count. A finished session you have not opened reads **Finished** in orange. The panel cannot read Claude Duet's own tasks; Duet itself is the first tile in Apps.

A session is in one of four states:

- **Needs you** (orange): Claude is waiting on a permission or an answer.
- **Working**: Claude is running.
- **Done**: Claude finished and is waiting for your next prompt. Tapping the row sets it back to Idle and moves it to History.
- **Idle**: nothing is happening.

Reviews from WOODWERD Loop, a drawing-review cycle run in Claude, sit in the same list as rows marked **Loop**: Working while Claude works a submission, Revision ready or Needs answer (orange) when it is your turn, Finished for a day after the last markup closes. A tap opens the review's page in the browser. This is off until you name a status repo; see Known limits.

**Key row.** Eight keys under the cards: Esc, Undo, Copy, Paste, Grab area, Grab markup, Prev app, Next app. The first four go to the app in front. Grab area presses your Mac's own shortcut for copying a screen area to the clipboard, whatever it is set to in Keyboard settings: drag an area with the mouse, then paste. Grab markup takes the same kind of capture and opens it for marking up: in [Shottr](https://shottr.cc) or in Preview, as chosen in Settings. Without Shottr it is Preview. Prev app and Next app page through every open app, one per press, most recently used first; pause four seconds and it starts over.

**03 Apps.** Five pinned apps (Duet, Claude, Chrome, Finder and Fusion unless you change them), then every other open app, most recently used first. Tap one to bring it forward. Drag the strip to scroll.

**04 Media Ctrl.** What is playing in Spotify or Apple Music, with previous, play or pause, next, volume, and a **More** view (skip 15 seconds, shuffle, repeat, like, mute). The accent follows the player: green for Spotify, red for Music. With neither playing, the buttons send the system media keys.

**05 Flow Ctrl.** Voice through Wispr Flow. **Hold to talk** dictates while your finger is down. **Hands-free** starts dictation that runs until you stop it. **Send** presses Return, **Send now** presses Command-Return, **Discard** presses Esc, and **Delete** removes one character backwards and repeats while held, for taking back the end of what you just said.

## Works with
- **Display:** the CORSAIR XENEON EDGE 14.5" LCD Touchscreen, at its native 2560 × 720. The panel is drawn for that screen and no other.
- **Computer:** a Mac, macOS 14 or later. Not Windows.
- **Touch:** Corsair's iCUE software does not run on a Mac, so touch comes from the separate driver listed under Needs.
- **Tested on:** one Mac and one XENEON EDGE, the black one. Corsair sells it in other colours; those have not been tried.

The app finds the Corsair by its shape, the very wide screen, not by its name. It has not been tried with any other wide display.

## Needs
- macOS 14 or later, with Xcode or the Command Line Tools.
- The Corsair connected for picture and USB, set to its native 2560 × 720.
- The touch driver: [ajvwhite/MacXeneonEdgeTouchDriver](https://github.com/ajvwhite/MacXeneonEdgeTouchDriver), installed with its `Scripts/install.sh` and allowed under Accessibility and Input Monitoring.
- Wispr Flow, with push to talk set to Ctrl + Opt + T (the same chord as CYD Flow Ctrl).
- For Media Ctrl's track info: Spotify or Apple Music. Anything else gets media keys only.
- For Grab markup: nothing extra. It opens in Preview, or in Shottr if you have it and choose it in Settings.

## Install
Each command, in order:
```
git clone https://github.com/WOODWERD/corsair-ctrl.git ~/Code/corsair-ctrl
bash ~/Code/corsair-ctrl/app/build.sh
open "$HOME/Code/corsair-ctrl/app/build/Corsair Ctrl.app"
```
The first copies the project to `~/Code/corsair-ctrl`. The second compiles and signs the app; nothing is installed outside that folder. The third starts it.

**Signing.** The build signs with the first "Apple Development" certificate in your keychain, or the one named in `CODESIGN_IDENTITY`. With no certificate it signs ad hoc, which works, but macOS then treats every rebuild as a new app and asks for Accessibility again each time.

The panel appears on the Corsair. With no Corsair attached it stays hidden rather than cover another display.

To quit: Settings > Quit on the panel, or `pkill -x CorsairCtrl`.

## First run
1. **Accessibility.** macOS asks to let Corsair Ctrl control the computer. Allow it; the voice buttons and the key row send keys and cannot work without it. Until then Flow Ctrl is disabled and says why.
2. **Session hooks.** Tap **Install session hooks** on the board (or in Settings). This adds seven hooks to `~/.claude/settings.json`, after backing the file up beside it. Sessions already open pick the hooks up when they are next started.
3. **Calendar.** Tap the **Next** row in Glance to connect Apple Calendar.
4. **Media.** The first time Spotify or Music is open, macOS asks to let Corsair Ctrl control it. Allow it to see what is playing. Without it the transport buttons still work as media keys.

## After a reboot
With Start at login on (Settings), the panel comes back by itself, folded or unfolded as you left it. To have one app waiting beside the folded panel, bring that app to the front, open Settings and tap "Open <app> at start". At each launch the panel opens it and moves its window to the right of the fold rail.

## Keeping other windows off the Corsair
macOS opens an app's next window on the display its last one was on, so an app that was once on the Corsair keeps coming back to it. In Settings, turn on **Keep new windows off the Corsair**. From then on a window that newly opens on the Corsair is moved to the middle of your main display, and a strip on the panel says which app it was, with **Undo** and **Allow**. Apps on the allow-list are left alone; it starts with Spotify. To add one, bring it to the front and tap "Allow <app>" in Settings. Windows that were already there, and windows you drag there, are never moved.

One limit: if an app is full screen on the Corsair, a new window can land on the Corsair's desktop behind it, where Corsair Ctrl cannot reach it. Mission Control shows it.

## What it stores and sends
- **Sessions:** for each of the last 24 sessions, and every session you parked, it saves the session id, working folder, state, a short activity line, two times and whether it is parked or closed, in `~/Library/Application Support/CorsairCtrl/sessions.json`. Prompt text and tool input are received from the hook and discarded; neither is written anywhere. Chat names are read from the Claude app when needed and kept in memory only.
- **Log:** `~/Library/Logs/CorsairCtrl/app.log`, kept to about 1 MB, with the stretch before it in `app.log.1`. Event names and folder names only.
- **Weather:** every 15 minutes it asks Open-Meteo for the forecast at the coordinates in `config.json` (Austin by default). Set `weatherEnabled` to `false` to turn it off.
- **Loop reviews:** only if you have named a status repo. Once a minute it asks GitHub, through the `gh` tool and its own login, whether one file in that private repo has changed. Review names are kept in memory only, never in the log. The weather request and this one are the only things the app sends off this Mac.
- **Local listener:** `127.0.0.1:47616`, this Mac only.

## Settings file
`~/Library/Application Support/CorsairCtrl/config.json`, written on first run:
- `apps`: up to five bundle identifiers pinned on the Apps strip, in order.
- `weatherEnabled`, `place`, `latitude`, `longitude`.

Restart the app after editing it.

## What is in the repo
```
corsair-ctrl/
  spec.md             what it is and every decision, newest first
  app/                the app
    Sources/          Swift: panel window, sessions, hooks, keys, apps, media, weather, calendar and Loop reviews
    web/              the panel's face (HTML, CSS, JS, bundled fonts)
    build.sh          builds and signs app/build/Corsair Ctrl.app
  docs/               the screenshot above
  design/             the first mock and design notes; the app has moved on since
  spike/              the test panel that proved the idea; kept for reference
```
Open [app/web/index.html](app/web/index.html) in a browser to see the panel with sample data.

## Known limits
- Grab area needs the Mac's "Copy picture of selected area to the clipboard" shortcut switched on, under Keyboard > Keyboard Shortcuts > Screenshots.
- Grab markup with Shottr: the first time, Shottr asks whether to allow links from other apps, and what happens after the capture is set in Shottr. With Preview: it needs the same Mac shortcut as Grab area, the picture also stays on the clipboard, and Preview comes to the front.
- A row gets its chat name and opens its own session by reading three fields (two ids and the title) from the Claude app's private session records. If a Claude update moves those records, rows show the folder only and fall back to just bringing Claude forward.
- The panel's hands-free state is its own guess. If you stop Wispr from the Mac instead of the panel, tap Discard to reset it.
- The top 34 px are left empty because macOS draws its menu bar there.
- If the Dock moves onto the Corsair, taps stop: the Dock keeps an invisible window over the display it lives on. Corsair Ctrl restarts the Dock when it sees this, at most once in ten minutes, and shows a strip across the top of the panel while taps are off. The log line starts with `[dock]`.
- Loop cards need three things: the `gh` tool signed in, a private GitHub repo holding `loop-status.json`, and its name given once with `defaults write com.woodwerd.corsairctrl loopRepo owner/name`. A public repo is refused. The card shows what the Loop skill last wrote: pressing Submit on the Loop page changes nothing on the board until Claude picks the submission up, so check a card's age. A change can take up to a minute to appear.
- One finger only: tap, hold and drag. No pinch or two-finger gestures.
