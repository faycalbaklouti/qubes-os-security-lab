A compromised qube allowed to call `qubes.OpenInVM` on another qube can send a `*.desktop` file to run a command of its choice as the target's user. I showed this on Qubes OS 4.3.2: with qubes-core-agent 4.3.48, the file's `Exec=` line ran on Fedora 44 and Debian 13 Xfce qubes even with `--view-only`. The target must run Xfce, the default on Fedora and Debian templates. For non-disposable targets, the default policy prompts without showing the file name. Disposable targets need no confirmation, but the command runs only in the new disposable.

`qubes-open` exports `DE=generic`, but `xdg-open` checks the session's `XDG_CURRENT_DESKTOP` first. On Xfce it calls `exo-open`, which runs a local `.desktop` file's `Exec=` line instead of opening the file.

`qubes-open` now rejects `application/x-desktop` files before calling `xdg-open`. Desktop entries are launchers, so the refusal applies to all desktops, including GNOME and KDE, which previously opened them. `*.DESKTOP` and `*.kdelnk` share that MIME type. URLs from `qubes.OpenURL` get an empty MIME type and open as before.

I was wrong about Linux qubes in QubesOS/qubes-issues#11364: Xfce templates are affected.

<details><summary><strong>Testing and verification</strong></summary>

On 12 Dec 2026 I tested this tree on Qubes OS 4.3.2 with `qvm-open-in-vm` from a Fedora 44 Xfce qube to Fedora 44 and Debian 13 Xfce qubes, under an `allow` policy. Fedora ran an RPM built from v4.3.48 plus this commit, and Debian the patched script copied over the packaged one. With 4.3.48 the `Exec=` line ran on both templates, with and without `--view-only`, and with the change the file was refused with the existing "Unable to handle mimetype of the requested file" dialog. `.txt`, `.html`, `.pdf` and `.png` files opened in the same viewers as before. I didn't test GNOME, KDE or Whonix templates, a disposable target or a .deb build, and the full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/21ebf46ad4ce4fd88ffb602ac254e7c7c616fd7a/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md).

</details>

<details><summary>Decisive lines</summary>

The test file's `Exec=` line wrote `id` output to a file in the target's home. `marker=` shows its contents or absence.

```
[stock-fc44]  qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='uid=1000(user) gid=1000(user) groups=1000(user),98(qubes) ...'
[fixed-fc44]    dst dialog: 1117 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-fc44]  qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=32 marker='NO-MARKER'
[stock-deb13] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='uid=1000(user) gid=1000(user) groups=1000(user),989(qubes)'
[fixed-deb13] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='NO-MARKER'
```

</details>

Related to QubesOS/qubes-issues#11364

Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.
