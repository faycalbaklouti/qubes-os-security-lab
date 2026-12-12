# Screen captures: Qube Settings, OK after Apply (run 2, 12 Dec 2026)

Everything here is the whole dom0 screen (root window of `:0`, 1024x768) on the bare-metal Qubes OS 4.3.2 machine, during the run logged in `../raw/run2-issue.log` and `../raw/run2-full-run.log`. Nothing is cropped or rendered off screen. Times are UTC and match the logs.

## Screenshots

Each was taken with `timeout 15 gm import -window root png:-`, run as the desktop user with the session's XAUTHORITY.

| File | Time | Shows |
|---|---|---|
| `s0-desktop-before.png` | 11:07:24 | desktop before Qube Settings is opened |
| `s1-ticked-1-minute-before-apply.png` | 11:07:43 | Qube Settings of `work-test`, Firewall rules tab, "Allow full access for" ticked, 1 min, before Apply |
| `s2-after-apply.png` | 11:07:49 | the same window after Apply; `qvm-firewall` at 11:07:47 shows the new rule with `+55s` |
| `s3-window-open-75s-after-apply.png` | 11:09:02 | the window still open 75 s later, box still ticked; `qvm-firewall` at 11:09:01 shows the rule has expired |
| `s4-right-after-ok.png` | 11:09:06 | right after OK: the window has closed; `qvm-firewall` at 11:09:08 shows a new rule with `+53s` |
| `s5-reopened.png` | 11:09:16 | Qube Settings reopened: "Allow full access for" ticked, "0 min" |

## Video

`qube-settings-ok-after-apply-restarts-full-access.webm` (VP9, 1024x768, 57.5 s) shows the whole sequence from 11:07:21 to 11:09:19. It is made from 164 root-window frames grabbed by `../raw/rec.sh` (the same `gm import -window root`, one frame about every 0.7 s; the loop could not reach 2 per second). Each frame is shown for the real time until the next one, except the 75 s wait (11:07:50 to 11:09:01), which plays 10x faster. A 2 s title card, "75 s wait, 10x speed", comes before the wait, and a small "75 s wait, 10x speed" label stays in the bottom-left corner while it plays. It plays inline on GitHub from the issue. `qube-settings-ok-after-apply.srt` has the step and the matching log time for each part; it was timed for the earlier MP4 of the same frames, which ran about 1 s longer at the end.

An earlier H.264 MP4 and a GIF of the key moments were replaced by this WebM; they remain in the tracker history (commit 59a0e09). For the WebM the overlay was drawn again with the same `../raw/overlay.py` from the same frames, with DejaVu Sans instead of Noto Sans as the caption font.

### Cursor, click and key overlay

`gm import` does not capture the mouse pointer. So the pointer, the clicks and the keys were drawn onto the real frames afterwards by `../raw/overlay.py`, using only the run's own log, `../raw/run2-full-run.log`. The frames themselves are unchanged apart from these marks.

| Log line (UTC) | Drawn as |
|---|---|
| `11:07:36 click at window+(29,558) tick 'Allow full access for'` | ring at (109,618), "left click: Allow full access for" |
| `11:07:38 click at window+(189,559) click into the minutes box` | ring at (269,619), "left click: minutes box" |
| `11:07:40 key ctrl+a` | "key: Ctrl+A" |
| `11:07:41 key 1` | "typed: 1" |
| `11:07:43 click at window+(780,641) Apply` | ring at (860,701), "left click: Apply" |
| `11:09:03 click at window+(613,641) OK` | ring at (693,701), "left click: OK" |
| `11:09:17 click at window+(699,641) Cancel` | ring at (779,701), "left click: Cancel" |

Each click line is the logged `xdotool mousemove --window <id> X Y click 1` command. The screen position is the window position from the log's "window ... open" line, (80,60), plus the logged X,Y. These positions match the buttons in the captured frames.

In each frame the arrow cursor is drawn at the position of the last logged pointer move before that frame. The test moves the pointer only together with a click. Before its first click (11:07:36) the pointer position isn't logged, so no cursor is drawn and a corner note says so. A red ring marked "L" (left button) stays at the click point for 1.2 s. A caption at the bottom names the click or key for 1.6 s.

The log times have one-second resolution and are written right after each action. So a ring or caption can start up to about a second before the matching change shows on screen.

## What else is on screen

Another test's dom0 window sits behind Qube Settings: a locked KeePassXC test database in a throwaway qube from a different test on the same machine. It was already open before this run started, and it is not part of this report. It is fully visible in `s0` and `s4`, because Qube Settings is closed at those moments. Its password field is empty and the database is locked. The Qube Settings window was kept above other windows (`wmctrl -b add,above`), so nothing covered it while it was open. Notifications were set to do-not-disturb for the run, and the screensaver/DPMS were off.
