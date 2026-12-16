A compromised qube that the policy lets call `qubes.OpenInVM` on another qube can run a command of its choice in the target qube, as the target's user, by sending a file named `*.desktop`. I showed this on Qubes OS 4.3.2 with qubes-core-agent 4.3.48: `qvm-open-in-vm --view-only report.desktop` ran the file's `Exec=` line in qubes based on the Fedora 44 and Debian 13 Xfce templates. The target has to run an Xfce session, which is the case in the default Fedora and Debian templates. The default policy asks before such a call to a non-disposable qube, but the prompt doesn't show the file name. A disposable target needs no confirmation, but there the command runs only inside the new disposable.

`qubes-open` exports `DE=generic`, but `xdg-open` checks `XDG_CURRENT_DESKTOP` first, and the session sets it. So on Xfce, `xdg-open` hands the file to `exo-open`, which runs the `Exec=` line of a local `.desktop` file instead of opening it. The received file's mode (0600, or 0400 with `--view-only`) makes no difference.

With this change, `qubes-open` refuses any file that `xdg-mime query filetype` reports as `application/x-desktop` before `xdg-open` runs. It prints a line on stderr and exits with status 1. A desktop entry is a launcher, not a document. The refusal applies on every desktop, so on GNOME or KDE a received `.desktop` file is now refused instead of opened. `*.DESKTOP` and `*.kdelnk` files have the same MIME type and are refused too. URLs from `qubes.OpenURL` get an empty MIME type and open as before.

This is the Linux side of QubesOS/qubes-issues#11364. I said there that Linux qubes were not affected, and that was wrong for Xfce templates.

<details><summary><strong>Testing and verification</strong></summary>

On 12 Dec 2026 I made real `qvm-open-in-vm` calls on Qubes OS 4.3.2, from a Fedora 44 Xfce qube to Fedora 44 Xfce and Debian 13 Xfce qubes, with an `allow` policy and this exact tree. On Fedora I used an RPM built from v4.3.48 plus this commit, and on Debian I copied the patched script over the packaged one. With 4.3.48 the `Exec=` line ran on both templates, with and without `--view-only`. With the change the file was refused on both, the target showed the existing "Unable to handle mimetype of the requested file" dialog, and nothing ran, while `.txt`, `.html`, `.pdf` and `.png` files opened in the same viewers as before. I didn't test GNOME, KDE or Whonix templates, a disposable target, or a .deb build, and `./run-tests` and CI's shellcheck line pass. Full logs are on the [proof page](PROOF_URL).

</details>

<details><summary>Decisive lines</summary>

The test file's `Exec=` line wrote the output of `id` to a marker file in the target's home. `marker=` shows what the target had afterwards.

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
