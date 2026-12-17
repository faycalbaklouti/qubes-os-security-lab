# Round 2 responses (author: Claude Opus 5.5)

Markdown diff against BASE before round 2: 6 files changed, 334 insertions(+), 19 deletions(-) (round 1 added the two
answers to the reader). After this round: recorded in round-3/RESPONSES.md; every change here is a cut or a restored fact.

## Cuts (critic: GPT 6.3 Astra)

| # | Cut | Outcome |
|---|---|---|
| 1 | advisory 77: first record "including its nested Intel Family 15 boot" | accepted as written |
| 2 | advisory 77: boot-test line -> "On Qubes R4.3 Xen 4.19.6-9 under KVM with an AMD Zen 2 identity, ..." | accepted, with "booted" and "spoofed" restored: the brief asks for the boot-tested line, and the reader's question 3 asks whether the evidence is a boot report or a runtime effect |
| 3 | WORKAROUNDS 15.1: same form | accepted, with "booted" and "spoofed" restored (same reasons) |
| 4 | WORKAROUNDS 15.2: same form | accepted, with "booted" restored; the CPU model is set off by commas instead of a second parenthesis (S11) |
| 5 | review intro: "Linux adopted it in 2016 ... Xen 4.22 made it mandatory." | accepted, with "It is hardening." restored as its own sentence: the page's point is that eager switching is hardening, not the fix for a shown attack |
| 6 | plain section first sentence | accepted as written |
| 7 | smt=off sentence | accepted as written |
| 8 | `ept=exec-sp` sentence | accepted as written |
| 9 | "Qubes commit 81eb611 says" | accepted as written |
| 10 | Finding 1: "found no measurable cost ... AMD remains unmeasured." | accepted as written |
| 11 | PVH sentence | accepted as written |
| 12 | spoofed identity sentence | accepted as written; "spoofed" also added to the AMD rows of the table above it (reader question 2) |
| 13 | verification intro -> "These verdicts supersede ..." | accepted, with "These" changed to "The verdicts below", because the sentence comes before the tables it refers to; the reader listed it as skippable, but the brief requires the page to say that the verdict replaces the analysis |
| 14 | recount link | accepted as written |
| 15 | delete "(found during the verification)" | rejected again: without it the family 18 panic reads as a claim of the analysis, which never made it |
| 16 | boot-options bullet -> "Xen's boot reports confirm ..." | accepted as written |
| 17 | LAM bullet | accepted as written |
| 18 | row 13 sentence -> "The other topics in row 13 received no further checks." | accepted as written; kept against the reader's answer 6 because it is a scope fact (not checked, so not "found clean") |
| 19 | Not covered bullet | accepted as written |
| 20 | re-check README: drop "Xen 4.19.6-9" from the sentence | accepted (the heading names it), with "spoofed" added (reader question 2) |
| 21 | "See the runs, setup and limits." | accepted as written |
| 22 | nested README lead | accepted, with "spoofed under KVM" restored in the first sentence (reader question 2: the reader must see at once that no real AMD CPU ran) |
| 23 | 19-of-19 sentence | accepted as written |
| 24 | score_windows.py sentence | accepted as written |
| 25 | "From the AMD runs' meta.txt:" | accepted as written |
| 26 | KSM row without "which merges identical memory pages" | rejected again: style-check fails a KSM mention without its memory context, and the workspace rules require every proof to state KSM |
| 27 | excluded first attempt | accepted as written |
| 28 | spec README lead -> "Xen reported the expected settings for all three workarounds." | accepted as written; the title names the build, and "reported" keeps the boot-report scope (reader question 3) |
| 29 | "Zen 2 identity, stock and with ..." | accepted as written |
| 30 | family 18 sentence | accepted as written |
| 31 | "All 84 applied with --fuzz=0." | accepted as written |

## Reader (GPT 6.3 Astra)

- Question 1 ("every cross-domain CPU attack covered by a Xen advisory"): rejected for this update, as in round 1. It is the 16 Dec review's conclusion from reading the advisories, stated with that scope in its How section; this update neither tested nor changed it.
- Question 2 (can readers tell at once that the AMD result came from Intel hardware with an AMD identity): fixed. "spoofed" now appears in the nested README's first sentence, in the AMD rows of both tables, in the re-check pointer, in advisory 77's lines, in WORKAROUNDS 15.1, and in the plain section's eager-FPU row.
- Question 3 (reported settings versus runtime flushes): the three boot-test lines say "booted" and name the reported line; the spec README's lead says "Xen reported"; the found-clean bullet says "boot reports"; Not covered says the boot tests checked only reported settings. The pre-existing WORKAROUNDS sentence "It makes Xen flush on every switch" describes the option as Xen documents it, and the boot-test line next to it now reads as a boot report.
- Answer 6: "And two to four new hardware bugs arrive each year." kept (the future-risk part of the user's question); "The verdicts below supersede ..." kept (required by the brief); "The issue itself asks for an evaluation of four defaults and carries [feat:mid]." kept, because it is the stated reason for our issue tag being below the maintainers' security label, which the tag rules require; the row 13 sentence kept (scope fact); the three lab-access sentences: "This only applies to the throwaway lab." deleted, the other two kept, because they disclose how the lab dom0 differed from a stock install (a command runner added, the first-run screen masked).
- Answer 7 (no "Testing and verification" fold): not applicable to tracker audit notes and proof READMEs.
