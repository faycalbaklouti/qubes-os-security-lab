# DOCS-REFRESH-20261218-0912, round 2: responses

Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points. `git diff --shortstat` before this round's edits: 42 files changed, 244 insertions(+), 106 deletions(-); after: 42 files changed, 245 insertions(+), 106 deletions(-). The one added line is the link definition of the new test record (reader point 5b).

Same rule as round 1: a cut is taken when it shortens or clarifies a changed sentence without losing a fact, an anchor or a source; unchanged sentences keep their wording.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | "XSA-552 credits AMD's automated scan." | Rejected: same meaning; "an automated scan run by AMD" is the wording of the retracted index, which the sentence follows. |
| 2 | "The audit reported 12 more findings" | Rejected: "That day" places them on 17 December, and the next paragraph starts "That evening". |
| 3 | "Folder `02` gained nine more reports (83 to 90, with two numbered 87) and folder `04` gained six (05 to 10)." | Rejected: two parentheticals in one sentence (S11). |
| 4 | "QSB-128, QSB-127 and QSB-132 cover issues this audit reported. QSB-129 fixes two bugs described here." | Accepted, with "that" kept: "QSB-128, QSB-127 and QSB-132 cover issues that this audit reported." |
| 5 | "In tests with the fix, `zpool import` neither listed nor imported any pool ..." | Rejected: same meaning; the sentence follows the record's "none listed". |
| 6 | "Three pages cover" | Rejected: "Three of the pages" says they are part of the eleven listed. |
| 7 | "The package in Qubes OS 4.3.2 refuses it." | Rejected: "ships" says it is the released package, as the advisory does ("The shipped package rejected the same input"). |
| 8 | "Earlier community findings are in folder `02` and on the audit pages linked from that index." | Accepted with a change: "Earlier findings in community projects are in folder `02` and on the audit pages linked from that index." |
| 9 | "On 18 December 2026 the stable `current` repository had 4.3.20 for dom0, so a normal update installs it." | Accepted. |
| 10 | Split the exp-u36 sentence on 3,072-byte values | Accepted: the sentence had 38 words (S6). |
| 11 | "The USB report went to" | Rejected: "the report of the USB finding" says which report it is. |
| 12 | "At review time, its cost on AMD ... was unmeasured." | Rejected: same meaning, and the main clause comes first as it is. |

## Reader

| Answer | Outcome |
|---|---|
| 1 to 4 | Summaries; they match the patch. No change. |
| 5a, versions and restarts against the bulletins, with a separate GUI qube | Checked again: QSB-132 lists only "For Qubes 4.3, in dom0: qubes-gui-daemon package, version 4.3.21" and the dom0 logout. QSB-127 and QSB-128 add "any template used for the Interface Qube", which the 4.3.20 lines keep. The pages follow each bulletin. No change. |
| 5b, does the HVM proof cover the new pull requests | Accepted. The proof linked as "Proof" covers the first fix only. The record of #1029's regression tests covers the new ones: "on stock packages `test_116` fails at its last ping after the switch. With the builds of QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 it passes, and on stock packages again it fails." The README 1c row now links "Proof of the first fix" and "Test of the new fix", and WORKAROUNDS 25.3 states that result with the record link. |
| 5c, the review page's claim about every cross-domain CPU attack | That sentence is unchanged text of the review page and outside this refresh. The new sentences claim only what the AMD records show on one Zen 5 host, and say "one". No change. |
| 6, skimmed sentences | Kept: they are the dated record of what was sent and what the folders gained, and the advisory index lists reports by design. The qubes-mcp sentence is unchanged text. |
| 7, no Testing and verification section | Not applicable: tracker pages, not a pull request. The package availability comes from the repository listings named in NOTES.md. |
