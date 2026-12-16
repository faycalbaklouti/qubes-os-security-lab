A compromised qube allowed to call `qubes.OpenInVM` on another qube can send a `*.desktop` file to run a command of its choice as the target's user. With qubes-core-agent 4.3.48, the file's `Exec=` line ran on Fedora 44 and Debian 13 Xfce qubes even with `--view-only`. The target must run Xfce, the default on Fedora and Debian templates. For non-disposable targets, the default policy prompts without showing the file name. Disposable targets need no confirmation, but the command runs only in the new disposable.

`qubes-open` exports `DE=generic`, but `xdg-open` checks the session's `XDG_CURRENT_DESKTOP` first. On Xfce it calls `exo-open`, which runs a local `.desktop` file's `Exec=` line instead of opening the file.

`qubes-open` now rejects `application/x-desktop` files before calling `xdg-open`. Desktop entries are launchers, so the refusal applies to all desktops, including GNOME and KDE, which previously opened them. `*.DESKTOP` and `*.kdelnk` share that MIME type. URLs from `qubes.OpenURL` get an empty MIME type and open as before.

I was wrong about Linux qubes in QubesOS/qubes-issues#11364: Xfce templates are affected.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#11364

Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.
