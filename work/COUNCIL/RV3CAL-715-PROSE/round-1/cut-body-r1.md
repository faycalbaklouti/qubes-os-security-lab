A compromised qube allowed to call `qubes.OpenInVM` on another qube can send a `*.desktop` file to run a command of its choice as the target's user. On Qubes OS 4.3.2 with qubes-core-agent 4.3.48, even `--view-only` ran the file's `Exec=` line on Fedora 44 and Debian 13 Xfce qubes. The target must run Xfce, the default on Fedora and Debian templates. For non-disposable targets, the default policy asks for confirmation without showing the file name. Disposable targets need no confirmation, but the command runs only in the new disposable.

`qubes-open` exports `DE=generic`, but `xdg-open` checks the session's `XDG_CURRENT_DESKTOP` first. On Xfce it calls `exo-open`, which runs a local `.desktop` file's `Exec=` line instead of opening the file. The received file's mode (0600, or 0400 with `--view-only`) makes no difference.

Before calling `xdg-open`, `qubes-open` now rejects files that `xdg-mime query filetype` identifies as `application/x-desktop`. It writes to stderr and exits with status 1.  All desktops now reject these files, including GNOME and KDE, which previously opened them. This also covers `*.DESKTOP` and `*.kdelnk`, which share the MIME type. URLs from `qubes.OpenURL` get an empty MIME type and open as before.

I was wrong to say in QubesOS/qubes-issues#11364 that Linux qubes were unaffected: Xfce templates are affected.

<details><summary><strong>Testing and verification</strong></summary>

On 12 Dec 2026 I tested this tree on Qubes OS 4.3.2 with `qvm-open-in-vm` from Fedora 44 Xfce to Fedora 44 Xfce and Debian 13 Xfce qubes under an `allow` policy. I installed an RPM built from v4.3.48 plus this commit on Fedora and replaced the packaged script on Debian. With 4.3.48 the `Exec=` line ran on both templates, with and without `--view-only`. With the change the file was refused on both, the target showed the existing "Unable to handle mimetype of the requested file" dialog, and nothing ran, while `.txt`, `.html`, `.pdf` and `.png` files opened in the same viewers as before. I didn't test GNOME, KDE or Whonix templates, a disposable target or a .deb build. `./run-tests` and CI's shellcheck line pass. Full logs are on the [proof page](PROOF_URL).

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

Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests on Qubes OS 4.3.2, with no step done by hand (the proof page names the model for each step).
