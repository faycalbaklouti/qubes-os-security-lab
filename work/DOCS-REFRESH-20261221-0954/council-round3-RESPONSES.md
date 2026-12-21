# DOCS-REFRESH-20261221-0954, round 3: answers

Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points. This was the last round. `git diff --shortstat`: round 3 artifact 10 files, 76 insertions, 35 deletions; docs.patch the same. docs.patch differs from the round-3 artifact only in the two lines of cuts 4 and 9, and each equals the line of `cut-docs.round3.patch` that the round-3 reader read (council.py renders the cut text for the reader).

## Cuts

1. README rank 1, "In a live nested run with lab-provided root in `sys-usb-dm` ([Trace 23][t23]),": rejected. Older text that isn't stale, and it drops "lab-assisted", the evidence label that section 1 defines for exactly this kind of run.
2. README #11432 row, "A PV domain's kernel can crash Xen 4.19": rejected. No gain over "The kernel of a PV domain", which is the issue's own wording.
3. 00a status row, "Qubes maintainers said they'll apply the official Xen patch when available.": rejected. Older text that isn't stale, and the original stays closer to marmarek's words.
4. Advisory 37, "Neither had a reply. Xen `staging` has no fix.": accepted as written. The table heading now says "State on 21 December 2026", so the date isn't lost.
5. Advisory 48, "The disk-driver RFC had no reply by 21 December 2026, when the audit reported both crashes as": rejected. It drops "to Qubes OS", and it brings back the light-verb form ("had no reply") that style-check flags.
6. UPSTREAM-STATUS opening, "This page lists the audit's confirmed security findings still unfixed upstream, ...": rejected. Older text that isn't stale.
7. UPSTREAM-STATUS opening, "Fixed findings come last.": rejected for the same reason. The cut hit the removed line of the diff, so the reader saw the original sentence anyway.
8. Not rated rows, "The Xen security team privately acknowledged the new reports on 16 December.": rejected. Four sibling rows share that sentence, and council.py applies a cut to the first match only, so taking it would leave the rows inconsistent. Round 1 rejected the same kind of change.
9. UPSTREAM-STATUS #11435 row, "The High ioreq bug above takes a different path. Its patch doesn't fix this one.": accepted as written.
10. UPSTREAM-STATUS bind_pt_irq row, "On 21 December we opened [QubesOS/qubes-issues#11437] (`sec:mid`)": rejected. The row's links follow the label, so the cut would read "we opened [#11437] (`sec:mid`), [xen-devel RFC][r8], [advisory][a2-37-medium]", as if the RFC and the advisory were opened on 21 December.

## Reader

- Answers 1 to 4 restate the change correctly. No edit.
- Answer 5: dates, links and the upstream claims come from the posted texts and the sources in NOTES.md. #11436 doesn't belong on UPSTREAM-STATUS: it is `bug:low`, and the issue says "I haven't reported this to the Xen Project". The "State on 18 December 2026" heading of the xen-qemu patch README is kept on purpose: the corrected 11325 row adds only history that was already true on 18 December (the 2 December report). No edit.
- Answer 6: the check-count sentence stays as the page's freshness note, "The fixed findings follow at the end." is older navigation text, and the model lines are required on each page. No edit.
- Answer 7: not applicable to tracker pages.
