# DOCS-REFRESH-20261219-0920: plan

## Problem

Since the last refresh (facts of 19 December to about 03:55 UTC, published as tracker commit `d206d5b5d`), valpackett answered on qubes-issues#11422 at 03:44 UTC: "That patch is probably not going anywhere (as gntdev-dmabuf also requires PVH dom0). I'll make sure to drop it from the branch to avoid further attention." valpackett wrote that patch, commit `625da9654a88` on the QubesOS/linux-next `qubes-dev` branch. UPSTREAM-STATUS.md still lists #11422 under "Low: no reaction yet" with "On 18 December marmarek mentioned valpackett on the issue.", so its row, two section counts and two totals are now wrong. The README mentions #11422 only in its 17 December entry ("#11422 concerns only the unreleased qubes-dev kernel").

Everything else that happened since 03:17 UTC leaves the pages correct or is not tracked on them (details and sources in NOTES.md): ben-grande approved four `perf:low` pull requests (#1046, #1049, #1050, #1051), which only the proof index lists, without states; #1047 (a draft) was revised twice for ben; rust-vmm#1 was rebased and is still a draft; an openQA batch run on #543, #705 and qubes-mgmt-salt#50 stopped with "Installing updates failed, skipping the report!", and the pages already say these fixes are queued for openQA (the label is still set); no lane verdict, retraction, package, bulletin or XSA changed.

## Options

A. UPSTREAM-STATUS.md only: move the #11422 row to "Low: maintainer reaction, no fix" with valpackett's answer, fix the counts (no reaction 53 to 52, maintainer reaction 14 to 15; Low sections 30 to 29 and 3 to 4), and add the 09:13 UTC GitHub check to the header.
B. A, plus two sentences in the README's 19 December entry: what #11422 reports and valpackett's answer, with the exact quote.
C. B, plus entries for ben's approvals and the openQA run, and the answer on the #11422 proof page.

## Trade-offs

- A leaves a README reader of the 17 December entry with no sign that the reported code is going away.
- C adds items the README never tracked (the four perf pull requests are not security work and were never in a README entry) and an infrastructure failure that changes no state; the proof page is a test record without a status line, and the index and issue link it.
- B fixes the only statement that is now wrong and tells front-page readers the one new maintainer answer on a security report, as earlier entries did ("marmarek asked for a regression test, and on 18 December he preferred one in the repository").

## Choice

B. The owner's preference: "Don't touch documents nothing changed for" (the refresh brief); the user asked to "keep them up to date in general"; previous refreshes put maintainer answers on security reports into the README's dated entries and kept UPSTREAM-STATUS.md's counts in step with its sections. The category follows the page's own definition: "Maintainer reaction, no fix: A maintainer answered, but no fix is in progress"; dropping the patch is announced, not done.

Out of scope, with the reason, in SUMMARY.md: the approvals and the #1047 revisions (no page tracks those pull requests), the openQA run (no state changed), the dated package statements that are still true (WORKAROUNDS' 15 December `qubes-core-dom0` note), docs/submissions.md (generated).
