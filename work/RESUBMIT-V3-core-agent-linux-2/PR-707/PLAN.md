# PLAN: QubesOS/qubes-core-agent-linux#707 (bring to the 15 Dec standard)

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. The posted commit 584cd300 has no recorded author session
(RESUBMIT-ATTRIB: patch "unknown"), so every changed line is written again here.

## Problem

Debian templates install system-config-printer (qubes-core-agent recommends it), whose XDG autostart entry
`print-applet.desktop` starts the printer tray applet, a Python process of about 39 MiB RSS, in every qube with a GUI
session, also where the `cups` service is off (the default) and no local CUPS runs. init/control-printer-icon.sh was
meant to hide the applet then, but under systemd it runs only as `ExecStartPost` of cups.service, so never when the
service is off. Kind `perf:low`.

## Code: options

A. Add the drop-in `autostart-dropins/print-applet.desktop` with `AutostartCondition=if-exists
   /run/qubes-service/cups`, the same flag cups.service uses. 1 new file, 2 lines. No packaging change: the
   Makefile installs `*.desktop` and all three packagings take `*.desktop.d/30_qubes.conf` by glob.
B. A plus the posted test: a new 64-line module that loads app-menu/qubes-session-autostart by path, installs the
   drop-ins into a temporary directory and checks `entry_should_be_started()` with and without the flag, plus its
   RPM %files line. In its own commit after the fix.
C. Make control-printer-icon.sh also run at session start. It rewrites a file under /etc/xdg on every boot and needs
   a new hook; more code for the same result.

Evidence for the choice: every earlier drop-in of this kind went in without a test, by maintainers and contributors
alike: 507337f4 (marmarek, nm-applet), dc666a8a (marmarek, blueman), 7be910e4 (marmarek, geoclue), 1a3ffa04 (Ali
Mirjamali, volumeicon and pasystray), d06b5044 (evolution-alarm-notify, the model for this one). The test in B checks
the existing `AutostartCondition` logic of qubes-session-autostart with a two-line data file; it adds a module and a
spec line for the maintainer to carry.

Preferred: A, one commit. The drop-in is byte for byte the posted file (there is one way to write it), so the
published live run (Debian 13 qubes on bare-metal Qubes OS 4.3.2: applet running on 4.3.48, not running with the
drop-in, running again with the cups service on) covers the runtime change; I'll record the blob hash. If the round
prefers B, the test is written again here at about half the size and goes in its own commit after the fix.

## Text: options

1. Short body: what runs needlessly and where (Debian templates, cups off), why the existing script doesn't help,
   the change; the bold Testing and verification fold (the live table in a few sentences, what wasn't run: Fedora,
   remote CUPS through a user's own autostart copy); one plain fold with the decisive `pgrep` lines; the AI
   disclosure sentence. No issue line: no issue exists.
2. The commit body as the description: lacks the verification fold.

Preferred: 1. Title unchanged: `Start the printer applet only if the cups service is enabled [perf:low]`.

## Decision (after the plan round)

To be filled from round 1.
