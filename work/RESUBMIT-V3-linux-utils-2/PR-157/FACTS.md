# FACTS for QubesOS/qubes-linux-utils#157 (D1 fact list; the code is unchanged)

PR: one commit 3f04e1ca on main 3272160, tree cd1730110f24dfa5f99a86127268b8d899b9b833, `qrexec-lib/unpack.c` +1/-1.
Title (unchanged): `qrexec-lib: name the refused symlink, not its target [bug:low]`.
Reader: the package maintainer (marmarek). Kind bug, no security claim.
Do not write a disclosure sentence or a `Fixes` line; the author adds both.

## Symptom (V)
When the receiving qube refuses a symbolic link in a file copy, the sender's error message names the target of the
link instead of the link itself. In QubesOS/qubes-issues#10936 a dom0 `qvm-copy-to-vm` of a home directory stopped
with:

    Cannot verify that link at "/home/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy

In that report the named path is a regular file, and the reporter says it "is correctly copied". The refused link
(an absolute symlink pointing at that file) was elsewhere in the tree, so the message didn't help find it.

## Who hits it (V, one clause at most)
Anyone whose copy contains a link the receiver refuses, for example an absolute link or one pointing out of the
copied directory. Refusing it is intended. The receiver still refuses the same links, with the same exit status.

## Cause (V)
The receiver's `process_one_file_link()` passes the link target to `do_exit()` as the name of the failing file. The
sender prints that name as the location of the link ("Cannot verify that link at ..."). Every other error in that
function already reports the link's path.

## Change (V)
Report the path of the link for a refused link, like the other errors in that function. One argument.

## Why this design (only if needed; probably X)
The name is chosen in the receiver, so the fix is there. The sender already sanitizes the returned name before
printing it. What is accepted or refused, and the error codes, don't change.

## Verification (T: three to five plain sentences, then plain folds with decisive lines only)
- Where: bare-metal Qubes OS 4.3.2. dom0 sent trees with `qvm-copy-to-vm` to one receiving qube (fedora-44-xfce
  AppVM). The qube ran three package states of qubes-utils-libs in a row: the official 4.3.19, 4.3.19 with this
  commit, and 4.3.19 with the commit reverted. Both builds came from the RPM spec.
- Result: official and reverted name the target, with the commit the link; exit status 67 in all three. A link
  whose target has a forbidden character fails with exit 84 in all three. Its "Name might look somewhat like" text
  shows the link (`bad/sub/link`) only with the commit. An allowed relative link copied with exit 0 in all three.
- Repository tests: the CI test job's commands ran locally on main and on this commit (imgconverter tests,
  `make -C qrexec-lib check NO_REBUILD_TABLE=1`, `gptfixer/test.sh`), all passing. No unit test reaches this line;
  `make check` covers only the validators.
- Not tested: a Debian receiver (same `unpack.c`).
- Proof link: PROOF_URL (README, runs.log, traces, CI log).

Decisive lines for the folds (verbatim from logs/runs.log on the proof page):

Before, official qubes-utils-libs-4.3.19-1.fc44:
```
stock user: Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy
stock user: exit status: 67
stock bad: Forbidden character in file or link target. Name might look somewhat like "x_y"
stock ok: exit status: 0
```
After, 4.3.19 with this commit:
```
fixed user: Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy
fixed user: exit status: 67
fixed bad: Forbidden character in file or link target. Name might look somewhat like "bad/sub/link"
fixed ok: exit status: 0
```
Reverted, 4.3.19 with the commit reverted:
```
reverted user: Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy
reverted user: exit status: 67
reverted bad: Forbidden character in file or link target. Name might look somewhat like "x_y"
reverted ok: exit status: 0
```
The test tree: `user/Desktop/Terminal.desktop` is an absolute link to
`/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop`;
`bad/sub/link` points to `x\001y`; `ok/link` points to `sub/f.txt`.

Unit and CI commands on 3f04e1ca (from unit/ci-per-commit.log):
```
$ python3 -m coverage run -m unittest discover -v imgconverter -p test.py
Ran 14 tests in 0.017s
OK
$ CFLAGS="--coverage -DCOVERAGE" LDFLAGS=--coverage make -C qrexec-lib check NO_REBUILD_TABLE=1
exit 0
$ gptfixer/test.sh
exit 0
```

## Limits
- Debian receiver not run (fold only).

## References
- Fixes QubesOS/qubes-issues#10936 (reported by unman).
