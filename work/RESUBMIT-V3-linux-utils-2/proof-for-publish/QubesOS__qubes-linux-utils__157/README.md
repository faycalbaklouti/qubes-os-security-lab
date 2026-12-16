# qubes-linux-utils#157: official, fixed and reverted receiver

With the commit, the receiving qube names the refused symbolic link in its error. With the official package, and
again after the commit is reverted, it names the target of the link. The copy is refused the same way in all three
cases, with the same exit status.

This record adds a reverted run to the earlier one in `proofs/QubesOS__qubes-issues__10936/`. One receiving qube went
through three package states in a row, on bare metal. The commit under test is `3f04e1ca` from the PR. It changes one
line in `qrexec-lib/unpack.c`. That file is the same in the 4.3.19 release, in 4.3.20 and on main.

## Setup

- Bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-linux` 4.3.26 and `qubes-utils-libs` 4.3.19 in dom0.
- The receiving qube is an AppVM of `fedora-44-xfce` without network. Its `qubes-utils-libs` changed twice with
  `rpm -Uvh` while it ran. First it had the official 4.3.19 package. Then it had a build with the commit on `v4.3.19`.
  Last it had a build with the commit reverted, which has the same tree as `v4.3.19`.
- Both builds came from the RPM spec in a Fedora 44 container. The hashes are in `build/builds.txt`. The release
  labels of the two builds are luw2fix157 and luw2rev157.
- dom0 sent three trees with `qvm-copy-to-vm`. The `user` tree is the one from the report, with an absolute link to a
  regular file in the same copy. In the `bad` tree the target of the link contains the control character 0x01. The
  `ok` tree has a relative link inside the copied directory, which must keep working. `logs/runs.log` lists the trees.

## Result

| Receiver | `user`: absolute link | `bad`: forbidden character in the target | `ok` |
|---|---|---|---|
| official 4.3.19 | `Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy`, exit 67 | `Forbidden character in file or link target. Name might look somewhat like "x_y"`, exit 84 | exit 0, link recreated |
| with the commit | `Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy`, exit 67 | `... Name might look somewhat like "bad/sub/link"`, exit 84 | exit 0, link recreated |
| commit reverted | same as official, exit 67 | same as official, exit 84 | exit 0, link recreated |

In all three runs the regular file behind the absolute link arrived before the copy stopped, as in the report. The
order in which the sender walks the tree decides which entries arrive first.

## Not covered

- A Debian receiver, which builds the same `unpack.c`.
- A refusal because of a bad link name, or because of a link at the top of the copy. Both go through the same changed
  line, as `qubes_pure_validate_symbolic_link_v2()` shows, but neither ran here.

The receiving qube is called `test-x1` in the log. It was removed afterwards.

## Repository tests

The commands of the repository's CI test job ran on main `3272160` and on the PR commit `3f04e1ca` on 16 Dec
2026: the imgconverter unit tests (14 OK), `make -C qrexec-lib check NO_REBUILD_TABLE=1` with the CI coverage
flags and `gptfixer/test.sh`, all with exit status 0, and a clean `make -C qrexec-lib` without warnings. They ran
locally, not in the upstream pipeline, and no unit test reaches the changed line. Log: `unit/ci-per-commit.log`.

Written with AI assistance.
