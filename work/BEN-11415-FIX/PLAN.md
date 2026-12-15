# PLAN: fix for QubesOS/qubes-issues#11415 in QubesOS/qubes-antievilmaid

Problem. Kernel and Xen updates on R4.4 print GRUB deprecation warnings by the dozen when anti-evil-maid is
installed: one per call of `version_find_latest()` and of the two helpers it uses (30 per `grub2-mkconfig` run
with 2 kernels, 102 with 5), which dnf5 repeats on redraws (4,284 lines in the issue's log). GRUB 2.14 removed
the helpers; with them deleted from the 2.12 library, the same script makes `grub2-mkconfig` exit 127.

Where. Branch main (R4.4 builds main; release4.3 is the same commit, c085d77). File
`etc/grub.d/19_linux_xen_tboot`, menu loop at lines 220-292. Its two `version_find_latest` calls (line 222 for
Xen, 234 for kernels) are the only callers in the repository. A stock R4.4 dom0 prints 0 warnings, and an AEM
dom0 with only this script made non-executable prints 0 and writes the stock config.

Duplicate search (15 Dec 10:26 UTC). qubes-antievilmaid: 49 PRs, none about the helpers; the only open one is our
#49 (label validation). The issue's only cross-reference is QubesOS/qubes-linux-pvgrub2#18, which edits a patch
in the pvgrub2 build, not the library dom0's grub2-tools ships, so it doesn't stop these warnings. Our texts
neither mention nor review it. Nothing in our tracker, queue or ACTIONS.md.

Owner note (C1.2).
1. Owner: the menu loop of 19_linux_xen_tboot, which alone decides which Xen file and kernel come first.
2. Existing helper: `version_sort()` from grub-mkconfig_lib, in GRUB 2.06, 2.12 and 2.14 (2.06 drops its
   arguments, 2.12 and 2.14 pass them to `sort`); `tac` from coreutils, which the spec already requires.
3. Sibling: 20_linux_xen in GRUB, the template this script was copied from, sorts both lists once with
   `version_sort -r` and a temporary ' 1'/' 2' marker for '.old' files (upstream 32d97497).
4. Places this patch will change: the two `while` loops (lines 220-222, 233-234) and their two list-shrinking
   lines (286, 291), plus two sort lines and their comment before the loop.

Options (round 1).
A. Port 32d97497 literally. Wrong on GRUB 2.06 (`-r` is ignored, so the oldest kernel becomes the default AEM
   entry in R4.2 and R4.3 builds of main); the marker also stops sort -V from ignoring the .gz/.config
   suffixes, which moves the xen-4.22.gz alias first and changes the AEM block of grub.cfg.
B. A with `version_sort | tac`: right on 2.06; the same Xen reordering as A.
C. A's structure with `tac`, Xen names sorted without the marker: grub.cfg unchanged except when a Xen '.old'
   file exists.
D. Replace only the two calls with an ascending `version_sort | tail -n 1` (marker on kernels only): 2 lines,
   the same Xen '.old' change as C, and the quadratic loop with its regex list shrinking stays.

Choice after round 1: C' (GPT and Gemini chose C; the third slot, which ran as Opus, chose D; see
round-1 RESPONSES.md). Sort both lists once with `version_sort | tac` before the loop, loop with `for` as
upstream does, and mark '.old' files as '~old' while sorting. '~old' sorts before the same name without it, so
a '.old' file comes after its counterpart, and the .gz and .config suffixes still sort as before. Upstream's
structure, no `-r`, no new helper; prototype diff 7 insertions, 8 deletions. Measured on R4.4 with the prototype
bind-mounted: 0 warnings, grub.cfg byte-identical in all seven layouts (installed /boot, five kernels, two Xen
releases with aliases, a '.old' kernel, ~debug Xen, the X.Y alias, a Xen '.old' copy). Order checks against the
old helper: 511/511 subsets of the Xen names Qubes installs, 255/255 Xen and 127/127 kernel lists with '.old'
copies. Known difference: an unversioned /boot/xen.gz, which Xen's `make install` creates and the Qubes Xen
package deletes, moves from first to last.

Commit (author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; unsigned in the lane, the
judge signs the shape-reviewed tree). Subject "Stop using deprecated GRUB version_find_latest". Body: the
warnings and when users see them, GRUB 2.14 as a consequence, the sort-once change with the upstream commit,
why '~old' instead of upstream's marker, why `tac` instead of `-r`, grub.cfg unchanged. Last line
`Fixes QubesOS/qubes-issues#11415`.

Must keep working (C1.5), each checked before and after: the default AEM entry (newest Xen, newest kernel);
a '.old' kernel after its counterpart; two Xen releases newest first; ~debug files; a Xen '.old' copy; no Xen
file at all; grub.cfg outside the AEM block; `grub2-script-check` on every config; GRUB 2.06 (R4.3); the 2.12
library without the helpers; `set -e`; `sh -n` and no new `shellcheck -s sh` finding on the file; the CI
shellcheck commands.

Proof. Build the RPM from the spec at the fix commit in a Fedora 41 container (the control build of c085d77
reproduces the shipped script, sha256 ff12baec...). R4.4 private lab: install it with dnf in an 80x24 pty,
compare warning counts and every grub.cfg byte for byte with the shipped package, rerun the kernel reinstall
from the issue, run the 2.14 library simulation, then reinstall the shipped package (third arm). R4.3 private
lab: the same comparison with GRUB 2.06. Not tested: an AEM boot with TPM and TXT.

PR text (after the shape review): the commit body, one sentence that the warnings come from anti-evil-maid's
script rather than linux-pvgrub2, one verification sentence with one link, folds per run, then the Fixes line,
the models line and `Written with AI assistance.`.

Kind and priority: `[bug:low]` proposed: noise in update output for AEM users on R4.4, which is still a
development release, with no broken boot; the 2.14 failure is future and simulated, and ben asked not to bump
GRUB. The issue carries the template's P: default. The pre-judge decides.

Final choice after rounds 2-4. Round 2 replaced the '~old' marker of C' with reversible markers: every name gets
'.~2' and '.old.~2' becomes '.~1' (upstream's two-marker scheme with markers that sort -V reads as part of the
file suffix), so no name can come back renamed. The two sort pipelines stay inline as in upstream 32d97497 (GPT
asked for a helper function in rounds 2 and 3; Gemini Neon and Carbon and the round-2 Opus slot preferred the
inline form, and the merged upstream code decides). Shape round 4 said ship for tree
448417784ed0aec99668919ade69992e9e74c1d7. Prose round 5 blocked on 10 points, all accepted: the runs were
captured again as transcripts that show each command and its complete output, and the PR text and the commit
message were written again. Prose round 6 blocked on 2 points (R4.3 wording, order claims scoped to the tests),
both accepted. The final commit is 0958ae14d6ebaa700d27f02aa48fac422d98be5a, which changes only the commit
message after the shape round.
