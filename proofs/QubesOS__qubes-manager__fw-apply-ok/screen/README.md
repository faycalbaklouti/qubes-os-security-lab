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

`qube-settings-ok-after-apply.mp4` (H.264, 1024x768, 56 s) shows the whole sequence from 11:07:21 to 11:09:19. It is made from 164 root-window frames grabbed by `../raw/rec.sh` (the same `gm import -window root`, one frame about every 0.7 s; the loop could not reach 2 per second). The frames were joined with ffmpeg's concat demuxer, each frame shown for the real time until the next one. Only the 75 s wait (11:07:50 to 11:09:01) plays 10x faster; nothing was drawn on the frames. `qube-settings-ok-after-apply.srt` is the caption file with the step and the matching log time for each part.

`qube-settings-ok-after-apply-key-moments.gif` (768x576, 27 s) has three parts in real time: setting 1 min and clicking Apply (11:07:41 to 11:07:50), the window before and right after OK (11:09:01 to 11:09:09), and the reopened window (11:09:13 to 11:09:19).

## What else is on screen

Another test's dom0 window sits behind Qube Settings: a locked KeePassXC test database in a throwaway qube from a different test on the same machine. It was already open before this run started, and it is not part of this report. It is fully visible in `s0` and `s4`, because Qube Settings is closed at those moments. Its password field is empty and the database is locked. The Qube Settings window was kept above other windows (`wmctrl -b add,above`), so nothing covered it while it was open. Notifications were set to do-not-disturb for the run, and the screensaver/DPMS were off.
