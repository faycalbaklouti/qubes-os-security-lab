# Responses to round 5, part A (quBSD, qubes-os-helper, qubes-core-wg)

Three valid critiques: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, with 9 blocking points. Each point was checked against the page, its base page at `9ea4082` and the log it names. The revision is by Claude Opus 5.5.

## Blocking

1. Carbon, quBSD#14 rebased record: "As the installer would, the run also set `DEVFS_RULE="4"` ...". Accepted, fixed. The base page listed the three settings next to `setup-qubsd.sh` without crediting the installer, and the X11-probe record says the tree expects `DEVFS_RULE="4"` without shipping it. Now: "The run also set `DEVFS_RULE="4"` and wrote `/etc/devfs.rules`. It set `kern.racct.enable=1` as well."
2. Neon and Astra, X11 probe: "With `SCHG=none` every file it ran was writable from the jail." Accepted, fixed: "every file in these lists except `/libexec/ld-elf.so.1` was writable from the jail". The list now opens with "The old probe ran or read the files below", because the linker hints are read, not run.
3. Neon, quBSD#13: "items 1, 2, 4 and 5" collide with the test labels. Accepted, fixed. The four bugs upstream fixed are named in words, with a link to the audit's comment that lists them (`#issuecomment-7655564174`). The page says that the paste gate (tests T1a to T1d) is still open and is the one fix left in the rebased pull request, and that the mount options of VM volumes are unchanged and left to the maintainer as hardening.
4. Neon, qubes-os-helper#2 lead: "the same archives and names are refused". Accepted, fixed: "the reserved names are left out of the list, the same archives are refused before anything is extracted".
5. Neon, X11 probe: "root inside the jail" and the trace excerpt that stops before `execve`. Partly accepted. The word "root" is grounded: line 5 of `05-qa-after-ff1a077.txt` prints the fixed probe's code, `jexec -l -U root $CELL /bin/sh -s`, and the page now cites that line. The excerpt of the fixed native probe can't be extended: `06-ktrace-probe-excerpts.txt` has no later lines for it, and the raw trace is not in the folder. So the sentence about the shell, `which` and `pkg` now rests on the probe's code, not on the trace.
6. Astra, X11 probe, the same sentence as point 2. Fixed there.
7. Astra, quBSD#14 first head: "nothing ran on the host". Accepted, fixed: "`id` didn't run on the host" and "rejected, `id` didn't run on the host". `host_exec=no` is about the test command.
8. Astra, quBSD#14 rebased record: "no appjail gets its `schg` flags or its securelevel". Accepted, fixed: "On the earlier head that appjail ran at securelevel `-1`, and neither of its two directories had `schg`." In `poststart-pr14.log`, `jls` shows securelevel `-1`, and `bin` and `etc` carry only `uarch`. The table row is now "earlier head `86d7cc8`".
9. Astra, qubes-core-wg#2: "loses DNS completely" and "DNS gets no answer". Accepted, fixed: the lead says "downstream DNS got no answer within 15 seconds", and the table cell says "accepted, no DNS answer within 15 s".

## Non-blocking

Carbon:

1. Rebased lead, "at any time before". Fixed: "if Ctrl has been pressed and released since the broker started".
2. First head, Upstream line without the state. Fixed: "open on 14 December 2026".
3. First head, repeated outcomes and "the earlier record". Fixed. The paragraph keeps only the mechanisms (`-nocpp`, `jexec -U` after a symlink check, `xrdb -query`). The build sentence is now "This run also had a native Clang `-Werror` build of `xephyr-xclip.c`, but its log is not in this folder." `tested-paragraph.md` doesn't mention that build, so the base page's table is its only source; the claim stays with its limit and is listed as unverified in the lane summary.
4. quBSD#13 title and lead. Fixed: "quBSD: ten harness tests fail before the patch and pass with it (quBSD#13)", and the lead says "fail on quBSD at the commit the issue reports".
5. X11 probe: table labels, the `readelf -d` sentence, the fragment. Fixed: "old probe `341f635`" and "fixed probe `ff1a077`", "old," and "fixed," in the classification table. The alternative is introduced ("Another way to avoid running the jail's files would be to read them from the host with `readelf -d`."). The cells sentence is complete and leads into its table.
6. qubes-os-helper#2: grounds paragraph and "What the table doesn't show". Fixed. The grounds are plain sentences with the source qube as the subject, and the limit covers every result ("The runs show the FIFO in dom0 and the reserved names in the returned list, and no effect beyond that."). The list lead-in is "Details behind the rows:". Outcomes in the bullets stay where they carry the mechanism.
7. qubes-core-wg#2: README, row R, checks in detail, Files. Fixed: "the qubes-core-wg README", the row "R: normal DNS, TCP and UDP", and the three raw scripts listed under Files, one per line. The checks in detail keep their outcomes: each bullet gives the input and the mechanism next to its result, and without the result the bullet would not stand on its own.

Neon:

1. The undefined `pr14` before What was tested. Fixed: the row is "earlier head `86d7cc8`".
2. No excerpt for the main claim. Fixed: lines 6 and 7 of `clip-main.log` and lines 3 to 7 of `clip-fix.log`, exact.
3. Rebased record, D0 points. Fixed: the sentence that repeated the lead is gone, the run count is not repeated, the title and the build sentence use one tense, the script stays the subject through the test-flow sentences, the polarity jump is gone, the three-identifier setup sentence is split, Not covered says "the paste-gate test", Files says "the check of the two chflags options together", and the Upstream line links the patch file.
4. First head, "the earlier record". Fixed, see Carbon 3.
5. First head, recap and tense. Fixed: the paragraph is condensed, and the table rows use the past tense ("opened in Xephyr").
6. quBSD#13 lead parallelism and the Models line. Fixed: "VM volumes mounted without `nosuid,noexec`", and the Models line says "finding and patch (models not recorded)".
7. X11 probe: labels, "That is", the fragment, the two-clause sentence. Fixed: see Carbon 5; "The shipped rootjails `0gui`, `0net` and `0serv` have `SCHG=none` by default." (W11 stays: the names are the content); the installer sentence is split in two.
8. qubes-os-helper#2, row 3. Fixed: "passed the filter, tar failed".
9. qubes-os-helper#2, limit sentence and the template feel. Fixed, see Carbon 6.
10. qubes-core-wg#2: row R, the `make test` sentence, the tense in T1. Fixed: "Both `make test` runs end with `ALL TESTS PASSED`." and "The extra table survived `qvpn use srv1`."

Astra:

1. qubes-os-helper#2 title and grounds paragraph. The paragraph is fixed, see Carbon 6. The title is kept: the proposed one is about as long on a phone and less exact, because the reserved names were listed as formulas, not accepted.
2. qubes-os-helper#2, row 3. Fixed, see Neon 8.
3. Rebased record, three sentences. Removed.
4. Name the two extra `.log` files. Rejected: the style checker fails any text that contains their names (`e2e-<x>-<y>`), so they stay linked through the folder. This is recorded as a checker follow-up in the lane summary.
5. quBSD#13 title. Fixed, see Carbon 4.
6. X11 probe, `security.jail.jailed` values. Fixed: "A jail check entered the same way, with `chroot`, gives `security.jail.jailed=0`." and "The same jail check through `jexec` gives `security.jail.jailed=1`."
7. X11 probe, "moot" and "real". Removed: "The old probe did a host-root `chroot` into a root that the jail controls."
8. qubes-core-wg#2, README and initramfs wording. Fixed: "the qubes-core-wg README" and "Each gateway used the initramfs built from its qubes-core-wg commit."
9. Keep the shared decisions. No change.

## Checks after the fixes

Fact guard: 0 findings on the six pages. `render_md.py --check`: 0 errors, 0 warnings. `style-check --kind issue`: 0 FAIL; W11 stays on four sentences whose identifiers are their content (rebased record line 78, X11 probe lines 79 and 87, qubes-os-helper#2 line 69), and S6 on the Models lines. Every table fits at 390 px with folds closed and open.
