# Round 1 responses (author: Claude Opus 5.5)

Diff of the Markdown files against BASE d91882e6 before round 1: 6 files changed, 333 insertions(+), 19 deletions(-).
After this round: see round 2's input (recorded in round-2/RESPONSES.md). The text grew by the two answers to the reader's
questions below (the console-ring sentence and the scoring script); every other change is a cut.

## Cuts (critic: GPT 6.3 Astra)

| # | Cut | Outcome |
|---|---|---|
| 1 | advisory 77: "The option was also checked by booting ... :" -> "In a Qubes R4.3 Xen 4.19.6-9 VM with an AMD Zen 2 CPU identity," | rejected: the brief asks for the boot-tested line ("booted under KVM with that CPU identity"); the cut drops "booting", and "Xen 4.19.6-9 VM" reads as a Xen guest, not Xen booted in a VM |
| 2 | WORKAROUNDS 15.1: "It was checked by booting ..." -> "On booting ..." | rejected: same reason; the sentence states the evidence tier, and 15.1 and 15.2 stay parallel |
| 3 | WORKAROUNDS 15.2: -> "The boot test used ..." | rejected: "The boot test" has no antecedent in 15.2; kept parallel with 15.1 |
| 4 | review intro: "It is hardening that Linux adopted ..." -> "Linux adopted it ..." | rejected: the cut drops "hardening", which frames eager switching as hardening rather than a fix for a shown attack; the sentence is from the 16 Dec review and not part of this update |
| 5 | review intro: verification pointer | accepted as written; the reader's answer 6 also listed the preceding sentence "This review cites each attack's requirements and results and omits attack steps.", which I deleted |
| 6 | delete "Each row names ..." | accepted |
| 7 | smt=off sentence | accepted as written |
| 8 | "Those checks are under "Live check"." (not found by the tool because of the escaped quotes) | accepted, applied by hand, with the section name as a link |
| 9 | "The verification of 17 December added ..." | accepted as written |
| 10 | "Eager switching closes the one window ..." | accepted as written |
| 11 | verification intro -> "We checked ... The verdicts below supersede any conflicting claims." | accepted in part: the reader then listed both sentences as skippable and "Nothing from it was sent upstream" too. I deleted the "Nothing ... upstream" sentence and the description of how it was checked (the tier table gives it). I kept one statement that the verdict replaces the analysis where they differ, because the brief requires the page to say so; no "we" (D0 W10) |
| 12 | delete "(found during the verification)" in row 14 | rejected: without it the panic reads as a claim of the analysis; the analysis never made it |
| 13 | background paragraph -> "The remaining background topics in row 13 made no claims and received no further checks." | accepted as written; the reader listed it as skippable, but it holds a scope fact (these topics were not checked, so they aren't "found clean") |
| 14 | nested README: "So this shows Xen's own choice ..." | accepted as written |
| 15 | "About half the windows ..." | accepted as written |
| 16 | "For the Intel stock PVH run ..." | accepted as written |
| 17 | KSM row: drop "which merges identical memory pages" | rejected: style-check fails a KSM mention without its memory context (FAIL "KSM outside a timing or memory claim"), and the workspace rules require every proof to state KSM |
| 18 | "Some names were replaced ..." -> "Only these names were replaced ..." | accepted as written |
| 19 | scoring-script sentence | superseded: the script is now included (see reader question 4) |
| 20 | spec README: delete the lead sentence "Three boot options ... version 4.19.6-9." | rejected: it is the point-first sentence and the only place in the lead that names the build tested |
| 21 | "These are Xen's own reports ..." | accepted as written |
| 22 | "Xen parses the command line ..." | accepted as written, plus the answer to reader question 2 |
| 23 | "With the AMD identity, the CPU underneath is still Intel ..." | accepted as written |
| 24 | "Host names, lab paths and the name of the lab ..." | accepted as written |

## Reader (GPT 6.3 Astra)

- Answer 5, question 1 ("every cross-domain CPU attack covered by a Xen advisory" is broader than the tests): rejected for this update. The sentence is the conclusion of the 16 Dec review, which read every advisory from XSA-254 to XSA-552 (its How section says the sources were read, not run); the 17 Dec verification neither tested nor changed it, and nothing in this update rests on it.
- Question 2 (WORKAROUNDS 15.3 trusts an empty `has invalid value` check, while the boot-test record says a rejected option leaves no message): fixed in the boot-test README. Only the serial capture misses early messages. Xen keeps them in its console ring, which `xl dmesg` shows: the nested dom0's `xl dmesg` starts with `Built-in command line`, which none of the serial logs has. The README now says this and links WORKAROUNDS 15.3.
- Question 3 (boot-reported settings versus runtime protection): fixed. Row 6 now says `ibpb=1` adds `IBPB-ctxt` (the reported setting), and the found-clean bullet says the options "turn on the settings our workarounds describe, as Xen reports them at boot". The Not covered list and the boot-test README already state that runtime flushes weren't observed. The only runtime evidence is the nested FPU run, which the pages present as such.
- Question 4 (can the 19-of-19 score be reproduced without the script): fixed. `score_windows.py` (written by Claude Opus 5.5 from the method line in `rx-pattern-scores.txt`) recomputes the scores from the consoles and gives the same six lines (checked line by line; the pattern starts with the sender's AVX second). The README links it and the reproduce block runs it.
- Answer 6 (sentences to skip): "This review cites ..." deleted; "And two to four new hardware bugs arrive each year." (16 Dec intro) kept, because it is the future-risk part of the answer the user asked for, and its repeat in the new section ("New hardware bugs keep coming ...") deleted instead; "Those checks are under ..." folded into a link; the verification intro reduced as in cut 11; the row 13 sentence kept (scope fact).
- Answer 7 (no "Testing and verification" fold): not applicable; these are tracker audit notes and proof READMEs, not a PR body. The tier table and the linked proof pages say which result came from real hardware, a spoofed identity or source.
