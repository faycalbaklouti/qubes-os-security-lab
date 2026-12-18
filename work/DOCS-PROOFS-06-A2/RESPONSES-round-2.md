# DOCS-PROOFS-06-A2, council round 2: responses

Round 2 (prose, the exact `docs.patch` after round 1, author Claude Opus 5.5) was clean: GPT 6.3 Astra made 54 cuts, 51 of which the script placed and 3 that it could not, because of escaped quotes. The reader restated the lead with 0 open points and asked three questions. I applied the cuts to the README sources by hand. 52 were taken as written or with a small change, and 2 were taken only in part; each answer gives the page. Because this adds text after a clean round, the final patch goes through round 3.

## Cuts

| Page | Cut | Answer |
|---|---|---|
| qubesdb 89 | "...gave the same result at every step of the same workload" | taken, keeping "The PR build and a build of `main`" as the subject, because "both builds" has no antecedent in the lead |
| qubesdb 89 | the Windows CI item | taken as written |
| vchan 49 | "On today's kernels nothing changed." to "The default setup was unchanged." | taken as "On today's kernels with the default settings, nothing changed.": "unchanged setup" could be read as an unchanged configuration |
| vchan 49 | "Each case is one qube, started and checked as described under" | taken as "Each case used one qube, checked as described under", keeping the link |
| vchan 49 | "The results are the same as with the first variant:" | taken as written |
| vchan 49 | the upstream-kernel item | taken in part: the fact that the ioctl is a lab patch in no upstream kernel stays, in one sentence with the consequence |
| common 83 | "The test template has the menu-items" | taken as "The test's disposable template", because the template is a disposable template |
| common 84 | "stayed unchanged" | taken as written |
| common 84 | the screenshot sentence | taken with one possessive, not two |
| common 84 | the Admin API item | taken as written |
| manager 363 | the stuck row | taken as written |
| manager 363 | the two templates | taken, keeping "as progress" |
| manager 363 | "The PR was backported to `v4.3.26` as commit" | taken as written, also on 365 and 366, which have the same sentence |
| manager 366 | the lead | taken as written |
| manager 366 | the PR caption | taken as written |
| 10754 | the check without the menu | taken without the two possessives ("the widget class", "the user session") |
| device rules | "A second run of the official package after the test build matched the first" | taken, also on 10754 and qmemman, which say "test builds" |
| device rules | "Each commit in `patches/` fixes one row of the table." | taken as written. The base sentence was inaccurate: five commits fix seven rows (`0001` fixes the first two rows, `0002` the two read-only rows) |
| device rules | "Without that boolean check..." | taken as "Without the second part, ...", keeping "drop the option", which is how the device becomes writable |
| device rules | the earlier-patch log | taken as written |
| device rules | "Editing the second device's rule raises `AttributeError`." | taken as "On the official package, editing the rule of the second device prints an `AttributeError`.": the error is printed, and only on the official package |
| qmemman | the script sentence | taken as written; "no pointer or keyboard input" stays in "Not covered" |
| 8753 | the lab notice | taken as written |
| 10896 | "Both rules use device identity" (not placed) | taken as "Both rules match by device identity only" |
| 10896 | the patched result | taken as "With the patch, the log reports `error_rows=0` and `modal_dialogs=0`, and `qubesd` saves all 3 assignments." (a full clause) |
| 10896 | "Stock rows before and after..." | taken as written |
| updater | "The fix connects..." | taken as written; the lead says that the pane then follows the highlighted row |
| xfce4 | "under QEMU/KVM" | taken as written |
| xfce4 | the user's bindings | taken as written |
| xfce4 | the test builds | taken as written |
| r43 LVM | the rescan sentence | taken as written |
| r43 LVM | "Logs in order:" | taken as "The logs, in order:", on both tables |
| ConnectTCP | the lead | taken: "single-port recipe ... every TCP port that listens on localhost", and the next sentence no longer repeats it |
| ConnectTCP | "wrong qube"/"right qube" (not placed) | taken as written |
| ConnectTCP, emergency restore | the Sphinx sentence | taken as written on both pages |
| emergency restore | delete the second "## Result" | taken: my splice had duplicated the heading |
| emergency restore | 55 of 56 runs | taken without the semicolon: "..., and the changed steps in none." |
| emergency restore | delete "Check failed" (not placed) | taken; the reader skipped it too |
| security pages | the re-check sentence | taken, keeping "of a first pass over the same pages" |
| gentoo 41 | "Both parts' raw logs" | taken as written |
| gentoo 41 | "This record tests the overlay's tag check; the later record tests full Portage builds." | replaced by the fix for the reader's first question (below) |
| 280 | the hash and rounds lead-in | taken as written |
| 280 | delete the driver-hash sentence | taken: "the loaded `dummyqbs_drv.so` hash" now says it |
| 280 | the small-numbers item | taken as written |
| x11vnc live | the stock lead-in | taken as written |
| x11vnc live | the dnf hook | taken as written |
| x11vnc container | the backup guard | taken as "With the patch, the start script backs up ...", because without "now" the sentence reads as stock behaviour |
| x11vnc container | delete the container sentence | taken; the lead says it was a container test with real x11vnc and Xvfb |
| Wayland harness | "Version 0.0.1 is not shipped" | taken as "The agent, version 0.0.1, is not shipped in Qubes 4.3." |
| Wayland harness | the container checks | taken as written; ASan/UBSan and `cargo check` are in the lead and the environment line |
| Windows 15 | the stock caption | taken as written |
| Windows 15 | the hash lead-in | taken as written |
| 190 | the copy and paste | taken without the semicolon |
| 190 | the restart | taken as written |

## Reader points

- Question 5, gentoo #41: the lead said that the stock check accepted "a release tag moved to an older signed release", but this record's log has no stock run of the moved tag (case C ran on the earlier draft `6a364048`). This record does show stock accepting an unsigned tag on an older signed commit (case B). The lead and the security paragraph now say exactly that, and say that the moved tag ran on stock only in the later record: there, case `obj` points `v4.2.5` at the signed `v4.2.2` tag object, and the stock eclass accepted it in full Portage builds of `qubes-gui-common` (`QubesOS__qubes-gentoo__41-tagcheck-20261216/README.md`, the Results table). Those are different conditions from this record's direct calls, and the page names them.
- Question 5, security pages: two items are sections of `firewall.rst`, so it is six sections of five pages. The title and the lead now say "six ... sections" and "on five pages". Item 06: the index gives the later rating and says that the README of item 06 still has the first one. That README is not one of the 26 files of this lane; it is listed as a follow-up.
- Question 5, gui-daemon #190: the content was not compared. The source qube logged `rgb_sha=accfe16f1ccde617`, and the target logged only `IMAGE 2560x1600` (`t190.log` lines 50 and 61). The base page said the image arrived "intact"; the lead and the table now say that the target received a 2560x1600 image and showed it, and that the test compared the size, not the bytes.
- Answer 6: the five skipped sentences were deleted (366, emergency restore, the x11vnc container, and two on Wayland 1). The disclosure line stays.
