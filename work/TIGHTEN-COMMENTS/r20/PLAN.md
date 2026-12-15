# PLAN r20: our diagnosis comment 7690929767 on QubesOS/qubes-issues#10754

The fold and link decision is in PLAN-shared.md: the three-row table in view, one fold with the widget's own state
lines for both versions (test qubes renamed by role, the renaming said in the summary), the two screenshots linked
through the record. The lead is the posted sentence about the symptom in the title, moved first. "since July" is
dropped (not on the linked record); "the current 4.3.26" is on it ("On 13 Dec 2026, 4.3.26-1 is the newest build in
the 4.3 current and current-testing repositories").

Writer: Claude Opus 5.5 (this lane's session after its fallback from Claude Fable 5.2 at about 17:15 UTC on 14 Dec). Round 1 runs with --author anthropic/claude-opus-5-5, so the critics are GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2.

## Claims
| # | Sentence (short) | Where |
|---|---|---|
| 1 | the widget listed a new disposable template right away in every run, 4.3.24 and 4.3.26 | README.md tables (first row listed on both), the event line |
| 2 | two other symptoms happen with 4.3.24, not 4.3.26: drops out after start and shutdown (#10618); a removed template stays | README.md tables rows 3-4 |
| 3 | #293 fixed both; its commit is in 4.3.25 and later | README.md first paragraph (d1d371d, first tagged in 4.3.25); #293 is that commit (merged 7 Feb 2026, "Fixes QubesOS/qubes-issues#10618") |
| 4 | twice, official packages, Qubes OS 4.3.2 in a KVM virtual machine; a script created the qubes and opened the menu with real pointer input | README.md "Rerun on 14 Dec 2026" and "How it was tested" |
| 5 | the Application Finder symptom wasn't checked | README.md "Not covered" |
| 6 | the fold lines | the posted folds (from logs/report-steps-4.3.24.log and -4.3.26.log), renamed: e2e-u14-dvm5 -> new-dvm, e2e-u14-dvm3 -> dvm-a, e2e-u14-dvm4 -> dvm-b; cut lines marked [...] |

## Model record for the last line
The audit that raised the widget code: lane EXP-U14, Gemini 4 Carbon (its claims about #10754 were refuted later).
Tests, analysis and the posted comment: lane EXP-U14-VER-R2, Claude Opus 5.5 (177 assistant messages in its
transcript, no other model), judged by JQ-EXP-U14-VER-R2 on Claude Opus 5.5. This text: Claude Opus 5.5.

Model record update (after round 4): visible sentences use Claude Fable 5.2's replacement lines word for word, so the closing line names Claude Fable 5.2 as a co-writer of the text. Round 5 is a confirmation round for that one change.
