A compromised qube allowed to call `qubes.OpenInVM` on another qube can send a `*.desktop` file to run a command of its choice as the target's user. On Qubes OS 4.3.2 with qubes-core-agent 4.3.48, even `--view-only` ran the file's `Exec=` line on Fedora 44 and Debian 13 Xfce qubes. The target must run Xfce, the default on Fedora and Debian templates. For non-disposable targets, the default policy asks for confirmation without showing the file name. Disposable targets need no confirmation, but the command runs only in the new disposable.

`qubes-open` exports `DE=generic`, but `xdg-open` checks the session's `XDG_CURRENT_DESKTOP` first. On Xfce it calls `exo-open`, which runs a local `.desktop` file's `Exec=` line instead of opening the file. The received file's mode (0600, or 0400 with `--view-only`) makes no difference.

Before calling `xdg-open`, `qubes-open` now rejects files that `xdg-mime query filetype` identifies as `application/x-desktop`. It writes to stderr and exits with status 1.  All desktops now reject these files, including GNOME and KDE, which previously opened them. This also covers `*.DESKTOP` and `*.kdelnk`, which share the MIME type. URLs from `qubes.OpenURL` get an empty MIME type and open as before.

I was wrong to say in QubesOS/qubes-issues#11364 that Linux qubes were unaffected: Xfce templates are affected.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#11364

Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests on Qubes OS 4.3.2, with no step done by hand (the proof page names the model for each step).
