# Round 3 responses (author: Claude Opus 5.5); last round

Markdown diff against BASE before round 3: 6 files changed, 334 insertions(+), 19 deletions(-); after: 331 insertions(+), 18 deletions(-). The text shrank.
This was the last round allowed. The final text is round 3's cut text, with the required facts below restored and the
reader's open questions answered by minimal fixes; nothing else changed after the round.

## Cuts (critic: GPT 6.3 Astra)

| # | Cut | Outcome |
|---|---|---|
| 1 | "Linux adopted this hardening in 2016 ..." | accepted as written (keeps "hardening") |
| 2 | "Microcode and small Xen changes fixed every new hardware bug since 2023 ..." | accepted as written |
| 3 | delete "The nested re-check below used an AMD CPU identity." | accepted; the next paragraph and its table say "spoofed" |
| 4 | "These verdicts supersede conflicting claims in the second, wider analysis." | accepted with two facts restored: "below" (the sentence precedes the tables) and what the analysis is (reader question 4: "made for this audit on 17 December and not published on its own") |
| 5 | "confirmed in the 4.19.6 and staging sources" | accepted as written |
| 6 | delete "(found during the verification)" | rejected, as in rounds 1 and 2: without it the family 18 panic reads as a claim of the analysis |
| 7 | "The issue asks about four defaults and carries [feat:mid]." | accepted as written |
| 8 | nested README: "Spoofing the AMD identity ..." | accepted as written |
| 9 | outer-host row without "which merges identical memory pages" | rejected: style-check FAILs a KSM mention without its memory context; the proof must state KSM |
| 10 | "no memory page merging (KSM off)" -> "KSM off" | rejected for the same reason |
| 11 | delete "The AMD side rests on ..." | accepted |
| 12 | delete the spec README lead "Xen reported the expected settings for all three workarounds." | rejected after style-check: without it the first sentence names code (WARN lead, D2.1/T1). The restored sentence is round 2's reviewed text |
| 13 | "This folder includes sources for the audit verdicts ..." | accepted as written |

## Reader (GPT 6.3 Astra)

- Question 1 ("every cross-domain CPU attack covered by a Xen advisory"): not changed, as in rounds 1 and 2. It is the 16 Dec review's conclusion from reading XSA-254 to XSA-552, with that basis in "What was audited" and "How"; the 17 Dec verification didn't touch it.
- Question 2 (the options table lists the dom0 entry flushes as opt-ins while the verification refutes `=dom0`): fixed. The option cell now names the form that works, plain `spec-ctrl=ibpb-entry` and `bhb-entry`, which include dom0, and says that no `=dom0` form parses (parser excerpt `02-ibpb-and-parser.txt`: the bare name sets PV, HVM and dom0 together).
- Question 3 (runtime flush versus reported setting): fixed in WORKAROUNDS 15.1: "Going by the Xen source, it makes Xen flush on every switch between virtual CPUs" (the context-switch code in `02-ibpb-and-parser.txt`), followed by the boot test, which shows only the reported `IBPB-ctxt`.
- Question 4 (what is the "second, wider analysis"): fixed with cut 4's restoration.
- Question 5 (keep the AMD limitation prominent): already the case. "spoofed" appears in the plain section's eager-FPU row, both tables of Finding 1 and the verdict table, advisory 77, WORKAROUNDS 15.1 and the nested README's first sentence. The page intro keeps "Its cost on AMD ... is unmeasured".
- Answer 6: sentences deleted: the intro pointer "Verification of 17 December 2026 covers every claim ..." (navigation only; the heading is in the page outline). Sentences kept because they hold a required fact:
  - the 16 Dec "first record agrees" cell and "two to four new hardware bugs" (evidence and the future-risk answer);
  - the verdict sentence (brief requirement) and the row 13 scope sentence (not checked, so not "found clean");
  - the two tag sentences (the stated reason for the issue tag under the maintainers' security label);
  - the KSM explanation for the real Zen 4 check (KSM was on there);
  - the two lab-access sentences (how the lab dom0 differed from a stock install);
  - "The first two boots ran the Xen 4.19.5 of the ISO." (explains the 4.19.5 lines in the serial log);
  - the model lines (disclosure).
- Answer 7: no "Testing and verification" fold; not applicable to tracker audit notes and proof READMEs.
