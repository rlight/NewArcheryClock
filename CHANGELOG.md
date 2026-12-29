# Changelog

## 0.1.18

- **Easier-to-read labels on the OBS overlay.** End, Next and the other small labels are now yellow, and AM/PM is
  white; they were a dim grey that was hard to see on a stream.

## 0.1.17

- **Show the clock on a live stream (OBS).** New Start-up → *Streaming (OBS)* card gives an address to paste into
  an OBS **Browser Source**:
  - **Bar** (4:1) or **Box** (square): a compact overlay with a see-through background: traffic light, the time in
    its colour, End number and who is shooting (or Next between ends), plus WALK UP / PAUSED / MATCH STARTS IN /
    STOP / NATIONAL ANTHEM tags; finals show both timers. Options in the address: `sound=1`, `lamps=0`, `bg=0`,
    `clock=0`, `title=…`, `mock=1` for setting up the scene.
  - **Full clock**: the whole display in its theme (`/display/?obs=1`), silent and watch-only.
  - OBS on another computer uses a **stream key** in the address instead of the password. It can only watch the
    clock, never run it; *Make a new stream key* cuts off old addresses.

## 0.1.16

- **Much bigger end number while shooting.** In every theme the End number on the running screen is now
  about a third taller than the detail letters (it used to be about half their height), with a small label,
  so archers can read it from the shooting line. The detail letters move over to make room.
- **Only WALK UP is spelled out.** The phase word no longer says SHOOT or LAST 30 (or Warning / Last n seconds);
  the lights and the digit colour already say that. WALK UP still shows during the walk-up; PAUSED, HOLD and
  NO TIME LIMIT still show because they mean the clock is not counting normally.
- **Retro LED:** a practice end reads "P1" instead of "1P".

## 0.1.15

- **Bigger end number between ends.** On the between-ends screen (time of day on) the End number is now the
  biggest thing beside the clock, so archers can read which end is up next from the line; "Next" is a little
  smaller. Every theme.
- **Time and date between ends is now the default.** New installs used to start with the time of day off, so
  the between-ends screen showed nothing useful. Existing installs that still have it off are switched to
  *Time and date* once, at the first start after updating (Display → Time of day turns it off again).
- **Dedicated Linux clock:** `install.sh --kiosk` installs `fonts-liberation` (without it the digits came out
  too wide) and a new `~/.bash_profile` now reads `~/.profile`.

## 0.1.14

- **Linux (Ubuntu) support.** New `linux/` folder next to `windows/` and `mac/`:
  - `linux/install.sh` installs Node.js (from Ubuntu's packages, or the Snap Store when Ubuntu's own is older
    than 20) or updates it, opens the firewall port when `ufw` is on, and adds an **Archery Clock** launcher.
  - `linux/start-clock.sh` / `stop-clock.sh` start and stop the server and the full-screen display
    (Chrome, Chromium, Edge or Brave).
  - **Dedicated clock:** on a computer with no desktop (Ubuntu Server), `linux/install.sh --kiosk` makes it
    log in by itself and boot straight into the full-screen clock on every connected screen, with sound.
    `linux/autostart-off.sh` undoes it.
  - **Updates** install from the control page on Linux too (`linux/update.sh`), with the same backup and
    roll-back as Windows and Mac.
  - **Music buttons** work on Linux through `playerctl`; "Open Amazon Music" opens the web player.

## 0.1.13

- **Rotate practice ends** (Round → Ends, default off). Practice ends used to start with AB every time,
  as in ArcheryClock 2.4. Turn this on and they rotate like scoring ends: P1 AB-CD, P2 CD-AB, then
  scoring end 1 starts from AB again. This is the 2.6 "Rotate practice end" option. "Start every end
  with AB" still wins when both are on.

## 0.1.12

- **Setup now updates Node.js too.** Re-running `windows\install.bat` or `mac/install.command` on a computer
  that already has Node.js upgrades it to the current LTS (winget on Windows, Homebrew on a Mac) instead of
  leaving the version it was first installed with. The clock itself is updated by the in-app updater; the
  runtime underneath it was not, so security fixes in Node.js (such as CVE-2026-111497, fixed in Node 24.22.1)
  never reached a range PC. After installing this release, run `install.bat` once on the clock computer.

## 0.1.11

- **New sound: Default (loud).** The same tone as Default, about 4 dB louder. The original
  is already near the maximum level a recording can have, so this version is soft-clipped to stay near
  full volume for its whole length. It sounds a little harsher, like a buzzer, and carries further on an
  outdoor range. Pick it under Sound on the control page. The volume slider still works with it.

## 0.1.10

- **New theme: Archery Range.** An indoor range: panelled wall, warm overhead lights, target-face
  lamps and wooden plaques for the End and detail letters.
- **Between ends, an archer shoots.** On the time screen between ends, an archer on the left takes an
  arrow from his quiver, draws and aims at the target on the right. His aim creeps up, and the arrow
  thunks into the wall above the target. He looks up at it and scratches his head. Up to five arrows
  pile up in the wall before they're cleared. To make room, this theme leaves the date off that screen.

## 0.1.9

- **Halloween: more witch.** She's bigger and now flies back and forth: across the screen, a turn
  off-screen, and back the other way.
- **Halloween: a black cat** pops its head in from the bottom or a side edge every so often, looks
  around and blinks, then ducks away. Like the witch, only on the time-and-date screen between ends.

## 0.1.8

- **Halloween: a witch on her broomstick** (with her black cat) now flies across the screen while the
  clock is idle between ends showing the time and date. She keeps to the lower half, so she never covers
  the time, and she's gone as soon as an end starts.
- **LPYA Sunset: the match-start countdown can no longer spill out of the bottom of its box.** The
  numbers now shrink to fit the box's height as well as its width, whatever font or screen the clock uses.

## 0.1.7

- **Fixes the control page crashing on phones** ("A problem repeatedly occurred") when scrolling the
  Display tab: theme cards now show still pictures instead of nine live copies of the display.

## 0.1.6

- **Three new display themes:**
  - **Arctic Blast** — the winter series look: northern lights over icy mountains, falling snow,
    ice-crystal lamps and navy shield badges.
  - **Christmas** — snowy night, twinkling tree and presents, ornament lamps, gift-tag letters.
  - **Thanksgiving** — harvest evening with drifting leaves, hay bales and a turkey; lantern lamps on a
    wooden board; "Happy Thanksgiving" between ends.
- Halloween: the time between ends no longer risks running into the pumpkin lamps with wider fonts.

## 0.1.5

- **Fixes choosing a theme on the Display tab.** With six themes, the live preview cards used up all the
  connections a browser allows to one server, so the change you picked was never sent. The previews now
  get their updates from the page itself.

## 0.1.4

- **Fixes the Windows "Install update" button.** The installer is now started independently of the clock,
  and the clock only shuts down once the installer reports that it is running; if it doesn't start within
  15 seconds, the update is cancelled and the clock keeps running.
- **Clocks on 0.1.1–0.1.3 on Windows must install 0.1.4 by hand once** (stop the clock, unzip
  NewArcheryClock-0.1.4.zip over the folder, start it). Later updates then work from the button.

## 0.1.3

- **Halloween theme** (Display tab → Theme): haunted night with a full moon, bats, fog, a graveyard and
  jack-o'-lanterns as the traffic light; the big numbers glow in the phase colour. Looks best with the
  "Chiller" font (installed with Microsoft Office on Windows); falls back to Impact.

## 0.1.2

- **Three new display themes** (Display tab → Theme):
  - **LPYA Sunset** — Lower Providence Youth Archery colours: sunset over the mountains, eagle, pines and
    the shield logo, with big white numbers on a panel tinted in the phase colour and a shield-shaped light.
  - **Stadium** — modern sports scoreboard: huge condensed numbers, phase header (WALK UP / SHOOT / LAST 30)
    and a progress bar that drains as time runs out.
  - **Daylight** — the whole screen turns red, green or yellow with giant numbers; the most visible outdoors.
- Themes now know the length of the yellow warning period, so they can say "LAST 30" exactly.

## 0.1.1

- **Updates from the control page.** The clock checks GitHub for new versions; *Start-up & connection →
  Updates* shows what's new with an **Install update** button (between ends only). Settings, rounds and
  the password are kept, the old version is backed up, and it's put back automatically if the new one
  doesn't start. Optional: install waiting updates automatically when the computer starts.

## 0.1.0

- First release: clock engine (target rounds, finals, 25m1P, manual), Classic and Retro LED themes,
  web control page, national anthem, time of day between ends, password for other devices,
  private-range music controls, Windows and Mac scripts.
